--!strict
-- Génération progressive du parcours devant le coureur (IMP-008). Client uniquement.
--
-- Garde construits les segments [courant - SegmentsBehind, courant + SegmentsAhead] et rend les
-- autres à SegmentManager. Au plus UN segment est installé par image (le plus proche d'abord) :
-- pas de pic de travail, et avec 4 segments d'avance (40 s de course) le coureur ne peut jamais
-- atteindre une partie non construite.
--
-- Hors course (dans le hub), seul le segment 0 est affiché, sans obstacle : on voit la forêt
-- derrière la ligne de départ.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ObstacleGenerator = require(ReplicatedStorage.Shared.Run.ObstacleGenerator)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local SegmentManager = require(script.Parent.SegmentManager)

type Segment = SegmentManager.Segment
type ActiveObstacle = SegmentManager.ActiveObstacle

local TrackGenerator = {}
TrackGenerator.__index = TrackGenerator

export type TrackGenerator = typeof(setmetatable(
	{} :: {
		Segments: SegmentManager.SegmentManager,
		Active: { [number]: Segment },
		_seed: number?,
	},
	TrackGenerator
))

function TrackGenerator.new(segments: SegmentManager.SegmentManager): TrackGenerator
	return setmetatable({ Segments = segments, Active = {}, _seed = nil }, TrackGenerator)
end

function TrackGenerator._clear(self: TrackGenerator)
	for index, segment in self.Active do
		self.Segments:unload(segment)
		self.Active[index] = nil
	end
end

-- Mode hub : segment 0 seul, sans obstacle.
function TrackGenerator.showPreview(self: TrackGenerator)
	self:_clear()
	self._seed = nil
	self.Active[0] = self.Segments:load(ObstacleGenerator.planSegment(0, 0), false)
end

-- Nouvelle course : le parcours de cette graine remplace l'aperçu.
function TrackGenerator.startRun(self: TrackGenerator, seed: number)
	self:_clear()
	self._seed = seed
end

function TrackGenerator.indexAt(z: number): number
	return math.max(0, math.floor((RunConfig.StartLineZ - z) / RunConfig.segmentLength()))
end

-- À appeler à chaque image pendant la course avec la position z du coureur.
-- Renvoie true si un segment a été installé cette image.
function TrackGenerator.update(self: TrackGenerator, z: number): boolean
	local seed = self._seed
	if not seed then
		return false
	end
	local current = TrackGenerator.indexAt(z)
	local first = math.max(0, current - RunConfig.SegmentsBehind)
	local last = current + RunConfig.SegmentsAhead
	for index, segment in self.Active do
		if index < first or index > last then
			self.Segments:unload(segment)
			self.Active[index] = nil
		end
	end
	for index = current, last do
		if not self.Active[index] then
			self.Active[index] = self.Segments:load(ObstacleGenerator.planSegment(seed, index), true)
			return true -- un seul par image
		end
	end
	if current > 0 and first < current and not self.Active[first] then
		self.Active[first] = self.Segments:load(ObstacleGenerator.planSegment(seed, first), true)
		return true
	end
	return false
end

-- Segments construits devant le coureur, sans trou (pour les tests).
function TrackGenerator.builtAhead(self: TrackGenerator, z: number): number
	local index = TrackGenerator.indexAt(z)
	local count = 0
	while self.Active[index + count] do
		count += 1
	end
	return count
end

-- Obstacles actifs dont la profondeur recoupe [z - range, z + range].
function TrackGenerator.hitboxesNear(self: TrackGenerator, z: number, range: number, out: { ActiveObstacle }): { ActiveObstacle }
	table.clear(out)
	local index = TrackGenerator.indexAt(z)
	for i = index - 1, index + 1 do
		local segment = self.Active[i]
		if segment then
			for _, box in segment.Hitboxes do
				if box.BackZ <= z + range and box.FrontZ >= z - range then
					table.insert(out, box)
				end
			end
		end
	end
	return out
end

function TrackGenerator.Destroy(self: TrackGenerator)
	self:_clear()
end

return TrackGenerator
