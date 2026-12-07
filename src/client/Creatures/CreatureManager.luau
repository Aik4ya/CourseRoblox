--!strict
-- Créatures sur le parcours (IMP-050), côté client : affichage et capture automatique.
-- Le serveur annonce l'espèce et la taille de chaque rencontre (announce) ; la place vient de CoinGenerator.
-- Toucher une créature l'enlève du parcours et prévient le serveur, qui seul remplit le sac.
-- Sac trop plein : la créature reste en place, puis disparaît après un court délai.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CoinGenerator = require(ReplicatedStorage.Shared.Run.CoinGenerator)
local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local CreatureModel = require(script.Parent.CreatureModel)
local Fork = require(ReplicatedStorage.Shared.Run.Fork)
local Net = require(ReplicatedStorage.LihFolk.Net)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local Signal = require(ReplicatedStorage.LihFolk.Signal)
local RunnerController = require(script.Parent.Parent.Run.RunnerController)
local SegmentManager = require(script.Parent.Parent.Run.SegmentManager)

local DRAW_RANGE = 900
local LABEL_PIXELS = Vector2.new(110, 42) -- nom et revenu lisibles avant d'arriver sur la créature
local FULL_DELAY = 0.6 -- s avant de disparaître quand le sac est plein

type Spot = { Id: number, X: number, Z: number, Model: Model? }

local CreatureManager = {}
CreatureManager.__index = CreatureManager

export type CreatureManager = typeof(setmetatable(
	{} :: {
		Full: Signal.Signal, -- capture refusée : sac trop plein
		_container: Folder,
		_seed: number?,
		_spots: { [number]: { Spot } }, -- par segment chargé
		_rolls: { [number]: CreatureConfig.Carried },
		_gone: { [number]: number }, -- segment → heure de disparition (os.clock)
	},
	CreatureManager
))

function CreatureManager.new(parent: Instance): CreatureManager
	local container = Instance.new("Folder")
	container.Name = "RunCreatures"
	container.Parent = parent
	return setmetatable({ Full = Signal.new(), _container = container, _seed = nil, _spots = {}, _rolls = {}, _gone = {} }, CreatureManager)
end

-- `seed` nil : fin de course.
function CreatureManager.startRun(self: CreatureManager, seed: number?)
	self._seed = seed
	self._container:ClearAllChildren()
	table.clear(self._spots)
	table.clear(self._rolls)
	table.clear(self._gone)
end

function CreatureManager.announce(self: CreatureManager, segment: number, species: string, size: number)
	self._rolls[segment] = { Species = species, Size = size }
end

function CreatureManager.load(self: CreatureManager, segment: SegmentManager.Segment)
	local seed = self._seed
	if not seed then
		return
	end
	local plan = segment.Plan
	local L = RunConfig.segmentLength()
	local spots: { Spot } = {}
	for _, c in CoinGenerator.layout(seed, plan).Creatures do
		local shift = if c.Side and plan.Fork then c.Side * Fork.offsetAt(plan.Fork, plan.Index * L + c.Offset) else 0
		table.insert(spots, { Id = c.Id, X = RunConfig.laneX(c.Lane) + shift, Z = RunConfig.segmentStartZ(plan.Index) - c.Offset, Model = nil })
	end
	if #spots > 0 then
		self._spots[plan.Index] = spots
	end
end

local function clearSpots(spots: { Spot })
	for _, spot in spots do
		if spot.Model then
			spot.Model:Destroy()
			spot.Model = nil
		end
	end
end

function CreatureManager.unload(self: CreatureManager, segment: SegmentManager.Segment)
	local index = segment.Plan.Index
	local spots = self._spots[index]
	if spots then
		clearSpots(spots)
		self._spots[index] = nil
	end
end

-- À appeler chaque image pendant la course, après le monde courbé.
function CreatureManager.update(self: CreatureManager, runner: RunnerController.RunnerController, bendCFrame: (CFrame, number) -> CFrame)
	local now = os.clock()
	for index, spots in self._spots do
		local roll = self._rolls[index]
		local gone = self._gone[index]
		if not roll then
			continue
		elseif gone and now >= gone then
			clearSpots(spots)
			continue
		end
		for _, spot in spots do
			local ahead = runner.Z - spot.Z
			if ahead < -15 or ahead > DRAW_RANGE then
				continue
			end
			if not spot.Model then
				local height = CreatureModel.heightOf(roll.Species, roll.Size)
				local model = CreatureModel.new(roll.Species, height)
				CreatureModel.label(model, roll.Species, roll.Size, height, 260, LABEL_PIXELS)
				CreatureModel.outline(model, roll.Species)
				model.Parent = self._container
				spot.Model = model
			end
			local model = spot.Model :: Model
			model:PivotTo(bendCFrame(CFrame.new(spot.X, RunConfig.FloorTop, spot.Z) * CFrame.Angles(0, math.pi, 0), runner.Z))
			if not gone and not runner.Flying and math.abs(ahead) < CreatureConfig.CaptureDepth and math.abs(spot.X - runner.X) < CreatureConfig.CaptureHalfWidth then
				local player = Players.LocalPlayer
				local used = CreatureConfig.usedSlots(CreatureConfig.decodeBag(player:GetAttribute("RunBag")))
				local capacity = player:GetAttribute("BagCapacity")
				if used + CreatureConfig.slots(roll.Size) > (if type(capacity) == "number" then capacity else CreatureConfig.BagBase) then
					self._gone[index] = now + FULL_DELAY
					self.Full:Fire()
				else
					self._gone[index] = now
					Net.Send("RunCreaturePickup", spot.Id)
				end
				break
			end
		end
	end
end

return CreatureManager
