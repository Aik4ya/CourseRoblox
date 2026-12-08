--!strict
-- Génération progressive du parcours devant le coureur (IMP-008). Client uniquement.
--
-- Garde construits les segments [courant - SegmentsBehind, courant + SegmentsAhead] et rend les
-- autres à SegmentManager. Au plus UN segment est installé par image (le plus proche d'abord) :
-- pas de pic de travail, et avec 4 segments d'avance (40 s de course) le coureur ne peut jamais
-- atteindre une partie non construite.
--
-- Hors course (dans le hub), les PreviewSegments premiers segments sont affichés, sans obstacle :
-- on voit la forêt loin derrière la ligne de départ (un seul segment avant IMP-012).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BiomeManager = require(ReplicatedStorage.Shared.Run.BiomeManager)
local ObstacleGenerator = require(ReplicatedStorage.Shared.Run.ObstacleGenerator)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local RunRules = require(ReplicatedStorage.Shared.Run.RunRules)
local SegmentManager = require(script.Parent.SegmentManager)

type Segment = SegmentManager.Segment
type ActiveObstacle = SegmentManager.ActiveObstacle

local TrackGenerator = {}
TrackGenerator.__index = TrackGenerator

export type TrackGenerator = typeof(setmetatable(
	{} :: {
		Segments: SegmentManager.SegmentManager,
		Active: { [number]: Segment },
		-- Appelés après l'installation / avant le retrait d'un segment (monde courbé, IMP-009).
		OnLoad: ((Segment) -> ())?,
		OnUnload: ((Segment) -> ())?,
		_seed: number?,
		_rules: RunRules.Rules,
		_faded: { [Model]: boolean }, -- obstacles franchis rendus transparents (IMP-045)
	},
	TrackGenerator
))

function TrackGenerator.new(segments: SegmentManager.SegmentManager): TrackGenerator
	return setmetatable({ Segments = segments, Active = {}, OnLoad = nil, OnUnload = nil, _seed = nil, _rules = RunRules.Normal, _faded = {} }, TrackGenerator)
end

function TrackGenerator._load(self: TrackGenerator, index: number, seed: number, withObstacles: boolean)
	local segment = self.Segments:load(ObstacleGenerator.planSegment(seed, index, self._rules), withObstacles)
	self.Active[index] = segment
	if self.OnLoad then
		self.OnLoad(segment)
	end
end

function TrackGenerator._fade(self: TrackGenerator, model: Model, on: boolean)
	if (self._faded[model] == true) == on then
		return
	end
	self._faded[model] = if on then true else nil
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = if on then 0.85 else 0
		end
	end
end

-- Caméra reculée (gardien proche, IMP-045) : murs et arches déjà franchis presque transparents, pour ne
-- pas cacher le joueur. Les obstacles à sauter ou au sol, sous la caméra, restent visibles. Visuel
-- seulement. Obstacles et Hitboxes d'un segment sont dans le même ordre (SegmentManager.load).
function TrackGenerator.fadePassed(self: TrackGenerator, z: number, active: boolean)
	if not active then
		for model in self._faded do
			self:_fade(model, false)
		end
		return
	end
	local index = TrackGenerator.indexAt(z)
	for i = index - 1, index do
		local segment = self.Active[i]
		if segment then
			for k, model in segment.Obstacles do
				local box = segment.Hitboxes[k]
				if box and box.Kind ~= "Low" then
					self:_fade(model, box.BackZ > z + 2)
				end
			end
		end
	end
end

-- Scène de capture (IMP-123) : obstacles autour du joueur cachés. fadePassed(z, false) les rend.
function TrackGenerator.hideAround(self: TrackGenerator, z: number, ahead: number, behind: number)
	local index = TrackGenerator.indexAt(z)
	for i = index - 1, index + 1 do
		local segment = self.Active[i]
		if segment then
			for k, model in segment.Obstacles do
				local box = segment.Hitboxes[k]
				if box and box.FrontZ > z - ahead and box.BackZ < z + behind then
					self._faded[model] = true
					for _, d in model:GetDescendants() do
						if d:IsA("BasePart") then
							d.LocalTransparencyModifier = 1
						end
					end
				end
			end
		end
	end
end

function TrackGenerator._unload(self: TrackGenerator, index: number)
	local segment = self.Active[index]
	for _, model in segment.Obstacles do
		self:_fade(model, false)
	end
	if self.OnUnload then
		self.OnUnload(segment)
	end
	self.Segments:unload(segment)
	self.Active[index] = nil
end

function TrackGenerator._clear(self: TrackGenerator)
	for index in self.Active do
		self:_unload(index)
	end
end

-- Libère la mémoire des biomes quittés (IMP-037). Le premier biome est toujours gardé : il sert à
-- l'aperçu du hub et à chaque nouveau départ.
function TrackGenerator._trim(self: TrackGenerator)
	local keep = { [BiomeManager.Order[1].Id] = true }
	for _, segment in self.Active do
		keep[segment.Plan.BiomeId] = true
		if segment.Plan.DecorBiome then
			keep[segment.Plan.DecorBiome] = true
		end
	end
	self.Segments:trim(keep)
end

-- Mode hub : premiers segments, sans obstacle.
function TrackGenerator.showPreview(self: TrackGenerator)
	self:_clear()
	self._seed = nil
	self._rules = RunRules.Normal
	for index = 0, RunConfig.PreviewSegments - 1 do
		self:_load(index, 0, false)
	end
	self:_trim()
end

-- Nouvelle course : le parcours de cette graine remplace l'aperçu.
function TrackGenerator.startRun(self: TrackGenerator, seed: number, rules: RunRules.Rules)
	self:_clear()
	self._seed = seed
	self._rules = rules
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
	local removed = false
	for index in self.Active do
		if index < first or index > last then
			self:_unload(index)
			removed = true
		end
	end
	if removed then
		self:_trim()
	end
	for index = current, last do
		if not self.Active[index] then
			self:_load(index, seed, true)
			return true -- un seul par image
		end
	end
	if current > 0 and first < current and not self.Active[first] then
		self:_load(first, seed, true)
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

-- Obstacles actifs dont la profondeur recoupe [z - range, z + range]. `progressZ` (z le plus avancé
-- atteint, IMP-030) pilote les rochers roulants : un recul ne les fait jamais revenir en arrière.
function TrackGenerator.hitboxesNear(self: TrackGenerator, z: number, range: number, out: { ActiveObstacle }, progressZ: number?): { ActiveObstacle }
	local progress = progressZ or z
	table.clear(out)
	local index = TrackGenerator.indexAt(z)
	for i = index - 1, index + 1 do
		local segment = self.Active[i]
		if segment then
			-- Rochers roulants : position fonction de celle du joueur (IMP-014).
			for _, dyn in segment.Dynamics do
				if dyn.Kind == "Roll" then
					local box = dyn.Box
					local depth = box.FrontZ - box.BackZ
					box.FrontZ = (box.RestFrontZ :: number) + SegmentManager.rollShiftAt(box, progress)
					box.BackZ = box.FrontZ - depth
				end
			end
			for _, box in segment.Hitboxes do
				if box.BackZ <= z + range and box.FrontZ >= z - range then
					table.insert(out, box)
				end
			end
		end
	end
	return out
end

-- Animation des obstacles du désert (IMP-014), à appeler chaque image APRÈS le monde courbé :
--   * rocher roulant : avance et tourne selon la position du joueur, puis reçoit la même courbure
--     que le reste du parcours (`bendCFrame`), car il est exclu de WorldBend ;
--   * geyser : le jet apparaît quand le joueur est à EruptDistance studs, et reste visible.
-- `z` : position du joueur (courbure) ; `progressZ` : z le plus avancé atteint (IMP-030). Les
-- animations suivent la progression : pendant un recul elles s'arrêtent, sans jamais revenir en arrière.
function TrackGenerator.animate(self: TrackGenerator, z: number, bendCFrame: (CFrame, number) -> CFrame, progressZ: number?)
	local p = progressZ or z
	for _, segment in self.Active do
		for _, dyn in segment.Dynamics do
			local box = dyn.Box
			if dyn.Kind == "Roll" then
				local shift = SegmentManager.rollShiftAt(box, p)
				local rest = box.RestFrontZ :: number
				local depth = box.FrontZ - box.BackZ
				local flat = CFrame.new(dyn.X, RunConfig.FloorTop + dyn.Radius, rest + shift - depth / 2) * CFrame.Angles(shift / dyn.Radius, 0, 0)
				dyn.Model:PivotTo(bendCFrame(flat, z))
				-- Poussière pendant qu'il roule (IMP-045, émetteur posé par le biome s'il en a un).
				local d = dyn :: any
				if d.Dust == nil then
					d.Dust = dyn.Model:FindFirstChild("RollDust", true) or false
				end
				if d.Dust then
					d.Dust.Enabled = shift > 0 and shift < (box.RollMax :: number)
				end
			elseif dyn.Kind == "Fall" then
				-- Roche qui tombe (IMP-018) : le cercle d'alerte reste au sol (courbé comme le parcours) ;
				-- la roche descend selon la position du joueur et touche le sol à Fall.Land studs.
				local fall = (BiomeManager.getDef(segment.Plan.BiomeId) :: any).Fall
				dyn.Model:PivotTo(bendCFrame(CFrame.new(dyn.X, RunConfig.FloorTop, box.FrontZ), z))
				local rock = dyn.Rock :: Model
				local k = box.Scale or 1 -- mêmes temps d'alerte à toute vitesse (IMP-019)
				local h = math.clamp((p - box.FrontZ - fall.Land * k) * fall.Rate / k, 0, fall.Height)
				if h >= fall.Height then
					rock:PivotTo(RunConfig.ParkingCFrame) -- encore hors de vue
				else
					local depth = box.FrontZ - box.BackZ
					local flat = CFrame.new(dyn.X, RunConfig.FloorTop + dyn.Radius + h, box.FrontZ - depth / 2) * CFrame.Angles(h / 6, h / 9, 0)
					rock:PivotTo(bendCFrame(flat, z))
				end
			elseif dyn.Kind == "Emerge" then
				-- Rocher qui émerge (IMP-020) : la bosse reste au sol (courbée comme le parcours) ; le
				-- rocher sort selon la position du joueur et est entièrement sorti à Emerge.Land studs.
				local emerge = (BiomeManager.getDef(segment.Plan.BiomeId) :: any).Emerge
				dyn.Model:PivotTo(bendCFrame(CFrame.new(dyn.X, RunConfig.FloorTop, box.FrontZ), z))
				local rock = dyn.Rock :: Model
				local k = box.Scale or 1 -- mêmes temps d'alerte à toute vitesse (IMP-019)
				local sink = math.clamp((p - box.FrontZ - emerge.Land * k) * emerge.Rate / k, 0, emerge.Sink)
				if sink >= emerge.Sink then
					rock:PivotTo(RunConfig.ParkingCFrame) -- encore sous la bosse
				else
					local depth = box.FrontZ - box.BackZ
					local flat = CFrame.new(dyn.X, RunConfig.FloorTop + dyn.Radius - sink, box.FrontZ - depth / 2) * CFrame.Angles(0, sink * 0.06, 0)
					rock:PivotTo(bendCFrame(flat, z))
				end
			else
				local def = BiomeManager.getDef(segment.Plan.BiomeId) :: any
				local ahead = p - box.FrontZ
				local k = box.Scale or 1 -- mêmes temps d'alerte à toute vitesse (IMP-019)
				local erupt = ahead <= (def.EruptDistance or 0) * k
				if erupt ~= dyn.Erupted then
					dyn.Erupted = erupt
					for _, jet in dyn.Jets do
						jet.Transparency = if erupt then 0 else 1
						for _, child in jet:GetChildren() do -- gerbe de sable du désert (IMP-045)
							if child:IsA("ParticleEmitter") then
								child.Enabled = erupt
							end
						end
					end
				end
				-- Phase de préparation (volcan) : l'évent rougeoie / la lave affleure avant le jet.
				local preps = dyn.Preps
				if preps and #preps > 0 then
					local prep = ahead <= (def.PrepDistance or 0) * k
					if prep ~= dyn.Prepped then
						dyn.Prepped = prep
						for _, part in preps do
							part.Transparency = if prep then 0 else 1
						end
					end
				end
			end
		end
	end
end

function TrackGenerator.Destroy(self: TrackGenerator)
	self:_clear()
end

return TrackGenerator
