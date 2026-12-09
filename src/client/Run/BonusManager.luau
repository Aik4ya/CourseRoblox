--!strict
-- Bonus temporaires côté client (IMP-035) : objets sur la piste, ramassage, minuteurs, effets.
-- Client uniquement. Réglages : BonusConfig.
--
-- Les bonus d'un segment sont calculés par CoinGenerator.layout (identiques sur le serveur) et
-- affichés avec le segment : objet coloré qui tourne et flotte dans une bulle, courbé comme le
-- parcours. Au contact : annonce au serveur (RunBonusPickup), qui valide et remplit l'emplacement
-- (IMP-067). Le joueur l'active (use → RunBonusUse) ; l'effet commence à la réponse du serveur (activate).
-- Un objet du type déjà stocké est masqué ; il ne réapparaît pas à moins de RevealDistance du joueur.
--
-- Chaque bonus actif a son propre minuteur ; plusieurs bonus différents coexistent ; réactiver un bonus
-- actif remet sa durée au maximum. Le bouclier disparaît dès qu'il a absorbé une collision.
-- Visuels sur le personnage : aimant au-dessus de la tête, bulle de bouclier, Jetpack sur le dos.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.LihFolk.Net)
local Signal = require(ReplicatedStorage.LihFolk.Signal)
local BonusConfig = require(ReplicatedStorage.Shared.Run.BonusConfig)
local CoinGenerator = require(ReplicatedStorage.Shared.Run.CoinGenerator)
local Fork = require(ReplicatedStorage.Shared.Run.Fork)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local SegmentManager = require(script.Parent.SegmentManager)

type Segment = SegmentManager.Segment

type Item = {
	Id: number,
	Kind: string,
	Model: Model,
	X: number,
	Z: number,
	Taken: boolean,
	Hidden: boolean, -- même type que le bonus stocké (IMP-067)
}

export type Slot = { Id: number, Kind: string, Remaining: number }

local BonusManager = {}
BonusManager.__index = BonusManager

export type Runner = {
	X: number,
	Y: number,
	Z: number,
	Sliding: boolean,
	Shield: number, -- charges
	Locked: boolean, -- checkpoint : minuteurs en pause (IMP-042)
	startJetpack: (any, number) -> (),
	gesture: (any, string) -> (),
	jetRemaining: (any) -> number,
}

export type BonusManager = typeof(setmetatable(
	{} :: {
		Active: { [string]: number }, -- temps restant par bonus actif
		Total: { [string]: number }, -- durée pleine (affichage)
		Changed: Signal.Signal, -- (kind, remaining?, total?) : nil = terminé
		Slot: Slot?, -- bonus stocké, tenu par le serveur
		SlotChanged: Signal.Signal, -- (kind?, remaining) : nil = vide
		_useUntil: number, -- demande d'activation en attente de réponse jusque-là
		_container: Folder,
		_pools: { [string]: { Model } },
		_bySegment: { [Segment]: { Item } },
		_taken: { [number]: boolean },
		_seed: number?,
		_time: number,
		_fx: { [string]: Model },
	},
	BonusManager
))

local function part(parent: Instance, size: Vector3, color: Color3, material: Enum.Material?, shape: Enum.PartType?, transparency: number?): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Transparency = transparency or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

-- Pièces d'un modèle placées relativement à son pivot (CFrame d'origine = pivot).
local function place(model: Model, p: BasePart, rel: CFrame)
	p.CFrame = rel
	p:SetAttribute("Rel", true)
	local _ = model
end

-- Aimant en fer à cheval (rouge, pointes argentées).
local function magnetShape(model: Model, k: number)
	local red, silver = BonusConfig.Colors.Magnet, Color3.fromRGB(225, 230, 240)
	place(model, part(model, Vector3.new(2.2, 0.6, 0.7) * k, red), CFrame.new(0, -0.9 * k, 0))
	place(model, part(model, Vector3.new(0.6, 1.8, 0.7) * k, red), CFrame.new(-0.8 * k, 0, 0))
	place(model, part(model, Vector3.new(0.6, 1.8, 0.7) * k, red), CFrame.new(0.8 * k, 0, 0))
	place(model, part(model, Vector3.new(0.62, 0.5, 0.72) * k, silver), CFrame.new(-0.8 * k, 1.1 * k, 0))
	place(model, part(model, Vector3.new(0.62, 0.5, 0.72) * k, silver), CFrame.new(0.8 * k, 1.1 * k, 0))
end

-- Écusson de bouclier (bleu, bord clair).
local function shieldShape(model: Model, k: number)
	local blue, light = BonusConfig.Colors.Shield, Color3.fromRGB(220, 245, 255)
	place(model, part(model, Vector3.new(2.0, 1.4, 0.4) * k, light), CFrame.new(0, 0.35 * k, 0))
	place(model, part(model, Vector3.new(1.7, 1.2, 0.5) * k, blue), CFrame.new(0, 0.35 * k, 0))
	place(model, part(model, Vector3.new(1.2, 0.7, 0.5) * k, blue), CFrame.new(0, -0.55 * k, 0))
	place(model, part(model, Vector3.new(0.6, 0.5, 0.5) * k, blue), CFrame.new(0, -1.05 * k, 0))
	place(model, part(model, Vector3.new(0.3, 1.0, 0.56) * k, light), CFrame.new(0, 0.1 * k, 0))
end

-- Jetpack : deux réservoirs, sangle, flammes.
local function jetShape(model: Model, k: number, flames: boolean)
	local grey, dark = Color3.fromRGB(170, 176, 190), Color3.fromRGB(80, 86, 100)
	place(model, part(model, Vector3.new(0.7, 2.0, 0.7) * k, grey, nil, Enum.PartType.Cylinder), CFrame.new(-0.45 * k, 0, 0) * CFrame.Angles(0, 0, math.pi / 2))
	place(model, part(model, Vector3.new(0.7, 2.0, 0.7) * k, grey, nil, Enum.PartType.Cylinder), CFrame.new(0.45 * k, 0, 0) * CFrame.Angles(0, 0, math.pi / 2))
	place(model, part(model, Vector3.new(1.6, 0.5, 0.6) * k, dark), CFrame.new(0, 0.3 * k, 0))
	if flames then
		local flame = Color3.fromRGB(255, 170, 40)
		local a = part(model, Vector3.new(0.45, 0.9, 0.45) * k, flame, Enum.Material.Neon)
		a.Name = "Flame"
		place(model, a, CFrame.new(-0.45 * k, -1.45 * k, 0))
		local b = part(model, Vector3.new(0.45, 0.9, 0.45) * k, flame, Enum.Material.Neon)
		b.Name = "Flame"
		place(model, b, CFrame.new(0.45 * k, -1.45 * k, 0))
	end
end

-- Objet posé sur la piste : symbole du bonus dans une bulle colorée.
local function buildItem(kind: string): Model
	local model = Instance.new("Model")
	model.Name = "Bonus" .. kind
	local bubble = part(model, Vector3.new(4.2, 4.2, 4.2), BonusConfig.Colors[kind], Enum.Material.Neon, Enum.PartType.Ball, 0.78)
	bubble.Name = "Bubble"
	place(model, bubble, CFrame.new())
	if kind == "Magnet" then
		magnetShape(model, 1)
	elseif kind == "Shield" then
		shieldShape(model, 1)
	else
		jetShape(model, 1, true)
	end
	model.WorldPivot = CFrame.new()
	return model
end

-- Visuels portés par le personnage.
local function buildFx(kind: string): Model
	local model = Instance.new("Model")
	model.Name = "Fx" .. kind
	if kind == "Magnet" then
		magnetShape(model, 0.6)
	elseif kind == "Shield" then
		local bubble = part(model, Vector3.new(7.5, 7.5, 7.5), BonusConfig.Colors.Shield, Enum.Material.ForceField, Enum.PartType.Ball, 0.2)
		place(model, bubble, CFrame.new())
	else
		jetShape(model, 0.75, true)
	end
	model.WorldPivot = CFrame.new()
	return model
end

function BonusManager.new(parent: Instance): BonusManager
	local container = Instance.new("Folder")
	container.Name = "RunBonuses"
	container.Parent = parent
	return setmetatable({
		Active = {},
		Total = {},
		Changed = Signal.new(),
		Slot = nil,
		SlotChanged = Signal.new(),
		_useUntil = 0,
		_container = container,
		_pools = {},
		_bySegment = {},
		_taken = {},
		_seed = nil,
		_time = 0,
		_fx = {},
	}, BonusManager)
end

function BonusManager.startRun(self: BonusManager, seed: number?)
	self:clear()
	self._seed = seed
	self:setSlot(nil)
	table.clear(self._taken)
	for kind in self.Active do
		self.Changed:Fire(kind, nil, nil)
	end
	table.clear(self.Active)
	table.clear(self.Total)
	for _, fx in self._fx do
		fx:PivotTo(RunConfig.ParkingCFrame)
	end
end

function BonusManager.load(self: BonusManager, segment: Segment)
	local seed = self._seed
	if not seed or self._bySegment[segment] then
		return
	end
	local plan = segment.Plan
	local L = RunConfig.segmentLength()
	local items = {}
	for _, b in CoinGenerator.layout(seed, plan).Bonuses do
		if self._taken[b.Id] then
			continue
		end
		local pool = self._pools[b.Kind]
		local model = pool and table.remove(pool)
		if not model then
			model = buildItem(b.Kind)
			model.Parent = self._container
		end
		local shift = if b.Side and plan.Fork then b.Side * Fork.offsetAt(plan.Fork, plan.Index * L + b.Offset) else 0
		table.insert(items, {
			Id = b.Id,
			Kind = b.Kind,
			Model = model :: Model,
			X = RunConfig.laneX(b.Lane) + shift,
			Z = RunConfig.segmentStartZ(plan.Index) - b.Offset,
			Taken = false,
			Hidden = false,
		})
	end
	self._bySegment[segment] = items
end

function BonusManager.unload(self: BonusManager, segment: Segment)
	local items = self._bySegment[segment]
	if not items then
		return
	end
	self._bySegment[segment] = nil
	for _, item in items do
		item.Model:PivotTo(RunConfig.ParkingCFrame)
		local pool = self._pools[item.Kind]
		if not pool then
			pool = {}
			self._pools[item.Kind] = pool
		end
		table.insert(pool, item.Model)
	end
end

function BonusManager.clear(self: BonusManager)
	for segment in self._bySegment do
		self:unload(segment)
	end
end

local function level(): number
	local value = Players.LocalPlayer:GetAttribute("BonusDurationLevel")
	return if type(value) == "number" then value else 0
end

-- Contenu de l'emplacement annoncé par le serveur (nil : vide). Répond aussi à une demande d'activation.
function BonusManager.setSlot(self: BonusManager, slot: Slot?)
	self.Slot = slot
	self._useUntil = 0
	self.SlotChanged:Fire(if slot then slot.Kind else nil, if slot then slot.Remaining else 0)
end

-- Demande l'activation du bonus stocké. Une seule demande à la fois.
function BonusManager.use(self: BonusManager)
	local slot = self.Slot
	if slot and slot.Remaining > 0 and os.clock() >= self._useUntil then
		self._useUntil = os.clock() + 1
		Net.Send("RunBonusUse", slot.Id)
	end
end

-- Active (ou remet au maximum) le bonus `kind`.
function BonusManager.activate(self: BonusManager, kind: string, runner: Runner)
	local duration = BonusConfig.durationFor(kind, level())
	if kind == "Jetpack" then
		runner:startJetpack(duration)
		local total = runner:jetRemaining()
		self.Active.Jetpack, self.Total.Jetpack = total, total
	else
		self.Active[kind], self.Total[kind] = duration, duration
		if kind == "Shield" then
			local resistance = Players.LocalPlayer:GetAttribute("ShieldLevel")
			runner.Shield = BonusConfig.shieldCharges(if type(resistance) == "number" then resistance else 1)
		end
	end
	runner:gesture(kind)
	self.Changed:Fire(kind, self.Active[kind], self.Total[kind])
end

function BonusManager._expire(self: BonusManager, kind: string, runner: Runner)
	self.Active[kind] = nil
	self.Total[kind] = nil
	if kind == "Shield" then
		runner.Shield = 0
	end
	local fx = self._fx[kind]
	if fx then
		fx:PivotTo(RunConfig.ParkingCFrame)
	end
	self.Changed:Fire(kind, nil, nil)
end

function BonusManager._fxModel(self: BonusManager, kind: string): Model
	local fx = self._fx[kind]
	if not fx then
		fx = buildFx(kind)
		fx.Parent = self._container
		self._fx[kind] = fx
	end
	return fx :: Model
end

export type Effects = { MagnetRadius: number, ShowAir: boolean }

-- À appeler chaque image pendant la course, après le monde courbé. `root` : CFrame du personnage.
function BonusManager.update(self: BonusManager, dt: number, runner: Runner, root: CFrame, bendCFrame: (CFrame, number) -> CFrame, effects: Effects)
	self._time += dt
	local t = self._time
	local z0 = runner.Z
	local floor = RunConfig.FloorTop
	local top = runner.Y + RunConfig.StandHeight + BonusConfig.PickupRadius
	local slot = self.Slot
	if slot and not runner.Locked then -- en pause au checkpoint, comme côté serveur
		slot.Remaining = math.max(0, slot.Remaining - dt)
		self.SlotChanged:Fire(slot.Kind, slot.Remaining)
	end
	-- Objets sur la piste : rotation, flottement, ramassage.
	for _, items in self._bySegment do
		for _, item in items do
			if item.Taken then
				continue
			end
			local ahead = z0 - item.Z
			if slot and slot.Kind == item.Kind then
				item.Hidden = true
			elseif ahead > BonusConfig.RevealDistance then
				item.Hidden = false
			end
			if item.Hidden or ahead < -12 or ahead > 900 then
				item.Model:PivotTo(RunConfig.ParkingCFrame)
				continue
			end
			local y = BonusConfig.Height + math.sin(t * 3 + item.Id) * 0.35
			if math.abs(ahead) < RunConfig.CharacterHalfDepth + BonusConfig.PickupRadius + 1
				and math.abs(item.X - runner.X) < RunConfig.CharacterHalfWidth + BonusConfig.PickupRadius + 1
				and y < top and y > runner.Y - BonusConfig.PickupRadius - 1
			then
				item.Taken = true
				self._taken[item.Id] = true
				item.Model:PivotTo(RunConfig.ParkingCFrame)
				Net.Send("RunBonusPickup", item.Id)
				continue
			end
			item.Model:PivotTo(bendCFrame(CFrame.new(item.X, floor + y, item.Z) * CFrame.Angles(0, t * 2, 0), z0))
		end
	end
	-- Minuteurs.
	for kind, remaining in self.Active do
		if kind == "Jetpack" then
			remaining = runner:jetRemaining()
		elseif not runner.Locked then
			remaining -= dt
		end
		if remaining <= 0 or (kind == "Shield" and runner.Shield <= 0) then
			self:_expire(kind, runner)
		else
			self.Active[kind] = remaining
			self.Changed:Fire(kind, remaining, self.Total[kind])
		end
	end
	effects.MagnetRadius = if self.Active.Magnet then BonusConfig.MagnetRadius else 0
	effects.ShowAir = self.Active.Jetpack ~= nil
	-- Visuels portés.
	local flat = CFrame.new(root.Position) -- sans l'inclinaison de la glissade
	if self.Active.Magnet then
		self:_fxModel("Magnet"):PivotTo(flat * CFrame.new(0, 3.6 + math.sin(t * 5) * 0.2, 0) * CFrame.Angles(0, t * 3, 0))
	end
	if self.Active.Shield then
		self:_fxModel("Shield"):PivotTo(flat * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, t, 0))
	end
	if self.Active.Jetpack then
		local fx = self:_fxModel("Jetpack")
		fx:PivotTo(root * CFrame.new(0, 0.3, 0.9))
		for _, p in fx:GetChildren() do
			if p.Name == "Flame" and p:IsA("BasePart") then
				p.Transparency = if math.floor(t * 20) % 2 == 0 then 0 else 0.35
				-- Grandes flammes au décollage et à l'atterrissage (IMP-138).
				local length = if runner.Y < BonusConfig.JetHeight - 0.1 then 2.4 else 0.7
				p.Size = Vector3.new(p.Size.X, length, p.Size.Z)
				p.CFrame = fx:GetPivot() * CFrame.new(if p.CFrame.X < fx:GetPivot().X then -0.34 else 0.34, -0.75 - length / 2, 0)
			end
		end
	end
end

function BonusManager.finish(self: BonusManager, runner: Runner?)
	for kind in self.Active do
		if runner then
			self:_expire(kind, runner)
		end
	end
	self:startRun(nil)
end

function BonusManager.Destroy(self: BonusManager)
	self:clear()
	self.Changed:DisconnectAll()
	self.SlotChanged:DisconnectAll()
	self._container:Destroy()
end

return BonusManager
