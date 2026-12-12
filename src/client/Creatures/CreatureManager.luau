--!strict
-- Créatures sur le parcours (IMP-050), côté client : affichage et capture automatique. Depuis IMP-183, chacune est
-- enfermée dans un bloc scellé (BlockModel), qui ne montre que sa zone.
-- Le serveur annonce l'espèce et la taille de chaque rencontre (announce) ; la place vient de CoinGenerator.
-- Toucher une créature l'enlève du parcours et prévient le serveur, qui seul remplit le sac.
-- Sac trop plein : la créature reste en place, puis disparaît après un court délai.
-- Créature capturée : elle bondit du parcours jusque sur la pile du sac (IMP-135, BagView.expect et landing).
-- Créature perdue (drop, IMP-107) : elle saute du sac, rebondit à côté du joueur et roule derrière lui.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CoinGenerator = require(ReplicatedStorage.Shared.Run.CoinGenerator)
local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local BagView = require(script.Parent.BagView)
local BlockModel = require(script.Parent.BlockModel)
local Fork = require(ReplicatedStorage.Shared.Run.Fork)
local Net = require(ReplicatedStorage.LihFolk.Net)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local Signal = require(ReplicatedStorage.LihFolk.Signal)
local SkyPath = require(ReplicatedStorage.Shared.Run.SkyPath)
local RunnerController = require(script.Parent.Parent.Run.RunnerController)
local SegmentManager = require(script.Parent.Parent.Run.SegmentManager)

local DRAW_RANGE = 900
local SKY_RANGE = 450 -- comme les îlots : au-delà de l'horizon
local FULL_DELAY = 0.6 -- s avant de disparaître quand le sac est plein

local LEAP_TIME = 0.45 -- s
local LEAP_ARC = 5 -- studs au-dessus de la ligne droite

local DROP_TIME = 1.5 -- s
local DROP_HEIGHT = 2.6 -- studs, un peu plus grand que sur le sac
local DROP_FROM = Vector3.new(0, 5, 1.35) -- par rapport au joueur, depuis le sol
local DROP_SIDE, DROP_BACK = 6.5, 24 -- studs sur le côté, puis vers l'arrière (elle passe à côté de la caméra)
local DROP_BOUNCES = { { 0, 0.6, 3 }, { 0.6, 1, 1.8 }, { 1, 1.25, 0.6 } } -- début, fin (s), hauteur (studs)

type Drop = { Model: Model, Height: number, Side: number, Start: number }
type Leap = { Model: Model, From: Vector3, Scale: number, Shrink: number, Start: number } -- From : par rapport au joueur
type Spot = { Id: number, X: number, Z: number, Model: Model?, Sky: boolean? } -- Sky : récompense de la voie céleste (IMP-180)

local CreatureManager = {}
CreatureManager.__index = CreatureManager

export type CreatureManager = typeof(setmetatable(
	{} :: {
		Full: Signal.Signal, -- capture refusée : sac trop plein
		Reward: CreatureConfig.Carried?, -- récompense de voie céleste touchée, pas encore vue dans le sac
		_container: Folder,
		_seed: number?,
		_spots: { [number]: { Spot } }, -- par segment chargé
		_rolls: { [number]: CreatureConfig.Carried },
		_gone: { [number]: number }, -- segment → heure de disparition (os.clock)
		_drops: { Drop },
		_leaps: { Leap },
	},
	CreatureManager
))

function CreatureManager.new(parent: Instance): CreatureManager
	local container = Instance.new("Folder")
	container.Name = "RunCreatures"
	container.Parent = parent
	return setmetatable({ Full = Signal.new(), Reward = nil, _container = container, _seed = nil, _spots = {}, _rolls = {}, _gone = {}, _drops = {}, _leaps = {} }, CreatureManager)
end

-- `seed` nil : fin de course.
function CreatureManager.startRun(self: CreatureManager, seed: number?)
	self._container.Parent = workspace
	self._seed = seed
	self.Reward = nil
	self._container:ClearAllChildren()
	table.clear(self._spots)
	table.clear(self._rolls)
	table.clear(self._gone)
	table.clear(self._drops)
	table.clear(self._leaps)
end

-- Tombe du côté du centre de la piste, jamais dans le décor.
function CreatureManager.drop(self: CreatureManager, c: CreatureConfig.Carried, runner: RunnerController.RunnerController)
	local model = BlockModel.new(c.Species, DROP_HEIGHT, nil, c.Sky)
	BlockModel.outline(model)
	model.Parent = self._container
	local side = if runner.X - runner:centerXAt(runner.Z) > 1 then -1 else 1
	table.insert(self._drops, { Model = model, Height = DROP_HEIGHT, Side = side, Start = os.clock() })
end

-- Trajectoire suivie par rapport au joueur : visible même pendant un recul.
function CreatureManager._updateDrops(self: CreatureManager, runner: RunnerController.RunnerController, now: number)
	for i = #self._drops, 1, -1 do
		local drop = self._drops[i]
		local t = now - drop.Start
		if t >= DROP_TIME then
			drop.Model:Destroy()
			table.remove(self._drops, i)
			continue
		end
		local y = math.max(0, DROP_FROM.Y * (1 - (t / DROP_BOUNCES[1][2]) ^ 2))
		for _, b in DROP_BOUNCES do
			local u = (t - b[1]) / (b[2] - b[1])
			if u > 0 and u < 1 then
				y += b[3] * 4 * u * (1 - u)
			end
		end
		local x = drop.Side * DROP_SIDE * math.min(1, t / 0.8)
		local z = DROP_FROM.Z + DROP_BACK * (t / DROP_TIME) ^ 3
		local half = drop.Height / 2
		local center = Vector3.new(runner.X + x, RunConfig.FloorTop + half + y, runner.Z + z)
		drop.Model:PivotTo(CFrame.new(center) * CFrame.Angles(t * 7, math.pi, 0) * CFrame.new(0, -half, 0))
	end
end

-- Le modèle quitte le parcours. Le sac, lui, n'est rempli que par le serveur.
function CreatureManager._leap(self: CreatureManager, spot: Spot, runner: RunnerController.RunnerController, now: number)
	local model = spot.Model :: Model
	spot.Model = nil
	local shrink = BagView.expect(now + LEAP_TIME) / BlockModel.Height
	table.insert(self._leaps, { Model = model, From = Vector3.new(spot.X - runner.X, -runner.Y, spot.Z - runner.Z), Scale = model:GetScale(), Shrink = shrink, Start = now })
end

function CreatureManager._updateLeaps(self: CreatureManager, runner: RunnerController.RunnerController, now: number)
	for i = #self._leaps, 1, -1 do
		local leap = self._leaps[i]
		local u = (now - leap.Start) / LEAP_TIME
		local goal = BagView.landing()
		if u >= 1 or not goal then
			leap.Model:Destroy()
			table.remove(self._leaps, i)
			continue
		end
		local from = Vector3.new(runner.X, RunConfig.FloorTop + runner.Y, runner.Z) + leap.From
		local at = from:Lerp(goal.Position, u) + Vector3.yAxis * LEAP_ARC * 4 * u * (1 - u)
		leap.Model:ScaleTo(leap.Scale * math.lerp(1, leap.Shrink, u))
		leap.Model:PivotTo(CFrame.new(at) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(-2 * math.pi * u * u * (3 - 2 * u), 0, 0))
	end
end

-- Scène de capture (IMP-123) : aucune créature devant la caméra. Rendues par startRun.
function CreatureManager.hide(self: CreatureManager)
	self._container.Parent = nil
end

function CreatureManager.announce(self: CreatureManager, segment: number, species: string, size: number, variant: string?, odds: number?)
	self._rolls[segment] = { Species = species, Size = size, Variant = variant, Odds = odds }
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

-- Créature garantie au bout d'une voie céleste : visible et capturable seulement de là-haut.
function CreatureManager.addReward(self: CreatureManager, path: SkyPath.Path)
	local segment = SkyPath.rewardSegment(path)
	local lane = path.Rows[#path.Rows].Main
	self._spots[segment] = { { Id = segment * 1000, X = RunConfig.laneX(lane), Z = RunConfig.StartLineZ - SkyPath.rewardAt(path), Model = nil, Sky = true } }
end

local function clearSpots(spots: { Spot })
	for _, spot in spots do
		if spot.Model then
			spot.Model:Destroy()
			spot.Model = nil
		end
	end
end

-- Prochain bloc à prendre sur la piste du coureur, à moins de `range` studs (repère du tutoriel, IMP-220).
function CreatureManager.nextSpot(self: CreatureManager, runner: RunnerController.RunnerController, range: number): Vector3?
	local best: Spot? = nil
	for index, spots in self._spots do
		if not self._rolls[index] or self._gone[index] then
			continue
		end
		for _, spot in spots do
			local ahead = runner.Z - spot.Z
			local reachable = math.abs(spot.X - runner:centerXAt(spot.Z)) < RunConfig.trackHalfWidth()
			if not spot.Sky and reachable and ahead > 0 and ahead < range and (not best or spot.Z > best.Z) then
				best = spot
			end
		end
	end
	return if best then Vector3.new(best.X, RunConfig.FloorTop, best.Z) else nil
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
	self:_updateDrops(runner, now)
	self:_updateLeaps(runner, now)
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
			if spot.Sky and not runner.Sky then
				clearSpots(spots)
				continue
			end
			local ahead = runner.Z - spot.Z
			if ahead < -15 or ahead > (if spot.Sky then SKY_RANGE else DRAW_RANGE) then
				continue
			end
			if not spot.Model then
				local model = BlockModel.new(roll.Species, BlockModel.Height, nil, spot.Sky)
				BlockModel.outline(model)
				model.Parent = self._container
				spot.Model = model
			end
			local model = spot.Model :: Model
			model:PivotTo(bendCFrame(CFrame.new(spot.X, RunConfig.FloorTop + (if spot.Sky then SkyPath.Height else 0), spot.Z) * CFrame.Angles(0, math.pi, 0), runner.Z))
			local reach = if spot.Sky then SkyPath.RewardReach else CreatureConfig.CaptureHalfWidth
			if not gone and (spot.Sky or not runner.Flying) and math.abs(ahead) < CreatureConfig.CaptureDepth and math.abs(spot.X - runner.X) < reach then
				local player = Players.LocalPlayer
				local used = CreatureConfig.usedSlots(CreatureConfig.decodeBag(player:GetAttribute("RunBag")))
				local capacity = player:GetAttribute("BagCapacity")
				if not spot.Sky and used + CreatureConfig.slots(roll.Size) > (if type(capacity) == "number" then capacity else CreatureConfig.BagBase) then
					self._gone[index] = now + FULL_DELAY
					self.Full:Fire()
				else
					self._gone[index] = now
					if spot.Sky then
						self.Reward = { Species = roll.Species, Size = roll.Size, Variant = roll.Variant, Odds = roll.Odds, Sky = true }
					end
					self:_leap(spot, runner, now)
					Net.Send("RunCreaturePickup", spot.Id)
				end
				break
			end
		end
	end
end

return CreatureManager
