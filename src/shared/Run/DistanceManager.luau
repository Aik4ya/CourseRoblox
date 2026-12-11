--!strict
-- Distance réellement parcourue pendant une course (IMP-008). Partagé client / serveur.
--
-- Le parcours est rectiligne (axe -Z) : la distance est la progression le long de cet axe depuis
-- la ligne de départ. Les changements de voie (axe X) et les sauts ne comptent pas, et la distance
-- ne recule jamais (pas d'erreur si le personnage est repoussé ou recalé).
--
-- Signaux (LihFolk Signal) :
--   Changed(meters)                 à chaque mètre entier franchi
--   HundredCrossed(meters)          100, 200, 300…
--   BiomeChanged(newInfo, oldInfo)  entrée dans un nouveau biome (BiomeManager.Info)
--   NextBiomeExpected(entry)        le biome suivant devrait commencer mais n'est pas construit
--   ThresholdCrossed(meters, tag)   seuils ajoutés avec addThreshold (futurs checkpoints, gardiens…)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.LihFolk.Signal)
local BiomeManager = require(script.Parent.BiomeManager)
local RunConfig = require(script.Parent.RunConfig)

local DistanceManager = {}
DistanceManager.__index = DistanceManager

export type Threshold = { Meters: number, Tag: string, Done: boolean }

export type DistanceManager = typeof(setmetatable(
	{} :: {
		Meters: number,
		Biome: BiomeManager.Info,
		Changed: Signal.Signal,
		HundredCrossed: Signal.Signal,
		BiomeChanged: Signal.Signal,
		NextBiomeExpected: Signal.Signal,
		ThresholdCrossed: Signal.Signal,
		_lastWhole: number,
		_thresholds: { Threshold },
		_expectedFired: boolean,
	},
	DistanceManager
))

-- `start` : mètres au départ (départ au choix, P-004) ; rien n'est signalé pour la distance déjà derrière.
function DistanceManager.new(start: number?): DistanceManager
	local meters = start or 0
	local self = setmetatable({
		Meters = meters,
		Biome = BiomeManager.getInfo(meters),
		Changed = Signal.new(),
		HundredCrossed = Signal.new(),
		BiomeChanged = Signal.new(),
		NextBiomeExpected = Signal.new(),
		ThresholdCrossed = Signal.new(),
		_lastWhole = math.floor(meters),
		_thresholds = {},
		_expectedFired = false,
	}, DistanceManager)
	return self
end

-- Seuil personnalisé (ex. futur checkpoint à 500 m).
function DistanceManager.addThreshold(self: DistanceManager, meters: number, tag: string)
	table.insert(self._thresholds, { Meters = meters, Tag = tag, Done = self.Meters >= meters })
	table.sort(self._thresholds, function(a, b)
		return a.Meters < b.Meters
	end)
end

-- Met à jour depuis la position z du coureur sur le parcours.
function DistanceManager.updateFromZ(self: DistanceManager, z: number)
	self:setMeters(RunConfig.metersAt(z))
end

function DistanceManager.setMeters(self: DistanceManager, meters: number)
	if meters <= self.Meters then
		return -- la distance ne recule jamais
	end
	self.Meters = meters

	local whole = math.floor(meters)
	if whole > self._lastWhole then
		-- Centaines franchies (plusieurs si un grand pas a eu lieu).
		for hundred = math.floor(self._lastWhole / 100) + 1, math.floor(whole / 100) do
			self.HundredCrossed:Fire(hundred * 100)
		end
		self._lastWhole = whole
		self.Changed:Fire(whole)
	end

	for _, t in self._thresholds do
		if not t.Done and meters >= t.Meters then
			t.Done = true
			self.ThresholdCrossed:Fire(t.Meters, t.Tag)
		end
	end

	local info = BiomeManager.getInfo(meters)
	if info.Index ~= self.Biome.Index then
		local old = self.Biome
		self.Biome = info
		self.BiomeChanged:Fire(info, old)
	end
	if info.NextExpected and not self._expectedFired then
		self._expectedFired = true
		self.NextBiomeExpected:Fire(info.Entry)
	end
end

function DistanceManager.Destroy(self: DistanceManager)
	self.Changed:DisconnectAll()
	self.HundredCrossed:DisconnectAll()
	self.BiomeChanged:DisconnectAll()
	self.NextBiomeExpected:DisconnectAll()
	self.ThresholdCrossed:DisconnectAll()
end

return DistanceManager
