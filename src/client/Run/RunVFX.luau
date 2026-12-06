--!strict
-- Effets visuels de la course côté client (IMP-036), recettes dans Shared/Run/VfxPresets :
--   * ambiance de la forêt : lucioles, pollen magique, feuilles et pétales qui tombent, rayons de soleil, dans une
--     boîte qui suit le coureur (hors de la courbure du monde : elle reste près de lui, là où le monde est plat) ;
--   * effets du coureur : poussière au saut et à l'atterrissage, anneau d'atterrissage, traînée et étincelles de
--     glissade, bouffée au changement de voie, étincelles et éclat à chaque collision.
-- Tout est local (sous la caméra), rafales par Emit, rien qui reste allumé hors de la forêt.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local VfxPresets = require(ReplicatedStorage.Shared.Run.VfxPresets)

local AMBIENT_BIOMES = { Forest = true } -- biomes qui ont une ambiance (les autres viendront avec leur refonte)
local AMBIENT = { "Firefly", "Pollen", "Leaf", "PinkPetal" }
local AMBIENT_BOX = Vector3.new(80, 24, 120) -- autour de la piste, devant le coureur
local AMBIENT_AHEAD = 50 -- centre de la boîte, en studs devant le coureur
local SHAFT_BOX = Vector3.new(110, 6, 140)
local SLIDE_DUST_RATE = 45 -- particules par seconde pendant la glissade
local SLIDE_SPARK_RATE = 25

local RunVFX = {}
RunVFX.__index = RunVFX

type Runner = {
	X: number,
	Y: number,
	Z: number,
	Lane: number,
	Sliding: boolean,
	Phase: string,
	Hit: any,
}

export type RunVFX = typeof(setmetatable(
	{} :: {
		_runner: Runner,
		_folder: Folder,
		_ambient: BasePart,
		_shafts: BasePart,
		_feet: BasePart,
		_front: BasePart,
		_emitters: { [string]: ParticleEmitter },
		_ambientOn: boolean,
		_air: boolean,
		_lane: number,
		_slideDust: number,
		_slideSpark: number,
		_hitConnection: any,
	},
	RunVFX
))

local function anchor(name: string, size: Vector3, parent: Instance): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

function RunVFX.new(runner: Runner): RunVFX
	local folder = Instance.new("Folder")
	folder.Name = "RunVFX"
	folder.Parent = workspace.CurrentCamera -- local au joueur
	local self = setmetatable({
		_runner = runner,
		_folder = folder,
		_ambient = anchor("Ambient", AMBIENT_BOX, folder),
		_shafts = anchor("Shafts", SHAFT_BOX, folder),
		_feet = anchor("Feet", Vector3.new(1.5, 0.2, 1), folder),
		_front = anchor("Front", Vector3.new(2, 2, 0.5), folder),
		_emitters = {},
		_ambientOn = true,
		_air = false,
		_lane = runner.Lane,
		_slideDust = 0,
		_slideSpark = 0,
		_hitConnection = nil,
	}, RunVFX)
	for _, name in AMBIENT do
		self._emitters[name] = VfxPresets.emitter(name, self._ambient)
	end
	self._emitters.Shaft = VfxPresets.emitter("Shaft", self._shafts)
	for _, name in { "Dust", "LandRing", "SlideTrail", "SlideSpark", "LanePuff" } do
		self._emitters[name] = VfxPresets.emitter(name, self._feet)
	end
	for _, name in { "HitSpark", "HitFlash", "HitDebris" } do
		self._emitters[name] = VfxPresets.emitter(name, self._front)
	end
	self:_setAmbient(false)
	self._hitConnection = runner.Hit:Connect(function(_box, category: string?)
		self:_hit(category or "Physical")
	end)
	return self
end

function RunVFX._setAmbient(self: RunVFX, on: boolean)
	if self._ambientOn == on then
		return
	end
	self._ambientOn = on
	for _, name in AMBIENT do
		self._emitters[name].Enabled = on
	end
	self._emitters.Shaft.Enabled = on
end

-- Collision : éclat (1 image), étincelles projetées vers l'arrière et les côtés, éclats de bois ou de terre.
function RunVFX._hit(self: RunVFX, category: string)
	local r = self._runner
	self._front.CFrame = CFrame.new(r.X, RunConfig.FloorTop + 2.5, r.Z - 1.5)
	local e = self._emitters
	if category == "Ground" then
		e.Dust:Emit(VfxPresets.count(12))
		e.HitDebris:Emit(VfxPresets.count(6))
	else
		e.HitFlash:Emit(1)
		e.HitSpark:Emit(VfxPresets.count(14))
		e.HitDebris:Emit(VfxPresets.count(8))
	end
end

function RunVFX.update(self: RunVFX, dt: number, biomeId: string)
	local r = self._runner
	local floor = RunConfig.FloorTop
	self:_setAmbient(AMBIENT_BIOMES[biomeId] == true)
	if self._ambientOn then
		self._ambient.CFrame = CFrame.new(r.X * 0.5, floor + AMBIENT_BOX.Y / 2, r.Z - AMBIENT_AHEAD)
		self._shafts.CFrame = CFrame.new(r.X * 0.5, floor + 16, r.Z - 70)
	end
	self._feet.CFrame = CFrame.new(r.X, floor + 0.2, r.Z)

	local e = self._emitters
	local air = r.Y > 0
	if air and not self._air then
		e.Dust:Emit(VfxPresets.count(6)) -- appel du saut
	elseif not air and self._air then
		e.Dust:Emit(VfxPresets.count(12)) -- atterrissage
		e.LandRing:Emit(1)
	end
	self._air = air

	if r.Sliding then
		self._slideDust += dt * SLIDE_DUST_RATE * VfxPresets.Quality
		self._slideSpark += dt * SLIDE_SPARK_RATE * VfxPresets.Quality
		local dust, spark = math.floor(self._slideDust), math.floor(self._slideSpark)
		if dust > 0 then
			e.SlideTrail:Emit(dust)
			self._slideDust -= dust
		end
		if spark > 0 then
			e.SlideSpark:Emit(spark)
			self._slideSpark -= spark
		end
	end

	if r.Lane ~= self._lane then
		if r.Phase == "Run" then
			e.LanePuff:Emit(VfxPresets.count(5))
		end
		self._lane = r.Lane
	end
end

function RunVFX.Destroy(self: RunVFX)
	if self._hitConnection then
		self._hitConnection:Disconnect()
		self._hitConnection = nil
	end
	self._folder:Destroy()
end

return RunVFX
