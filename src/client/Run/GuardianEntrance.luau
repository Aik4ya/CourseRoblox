--!strict
-- Arrivée du gardien (IMP-137, demande du propriétaire du 2026-12-09). Client uniquement, affichage seulement : la vraie
-- distance reste à GuardianPursuit.
-- Course lancée ou reprise après un checkpoint : il surgit du décor loin devant, d'un côté de la piste, charge vers le joueur
-- en rampant à toute vitesse hors des voies (IMP-148, à la place des bonds), le dépasse, puis revient derrière lui
-- à sa vraie distance. Il laisse une traînée de fumée continue, de la couleur du sol de la zone (IMP-139).
-- Au checkpoint, l'ancien gardien s'éloigne derrière le joueur ; celui de la zone suivante arrive à la reprise.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local VfxPresets = require(ReplicatedStorage.Shared.Run.VfxPresets)
local GuardianView = require(script.Parent.GuardianView)

local GuardianEntrance = {}
GuardianEntrance.__index = GuardianEntrance

type Bend = (CFrame, number) -> CFrame

export type GuardianEntrance = typeof(setmetatable(
	{} :: {
		Away: number, -- studs ajoutés derrière lui
		Time: number?, -- s depuis le début de la charge
		_guardian: GuardianView.GuardianView,
		_bend: Bend,
		_side: number,
		_waiting: boolean,
		_stroke: number, -- appuis de mains terminés
		_ground: Part,
		_dust: ParticleEmitter,
	},
	GuardianEntrance
))

local TIME = 1.8 -- s de charge
local AWAY = 60 -- studs : plus rien de lui à l'écran
local LEAVE_SPEED, JOIN_SPEED = 70, 110 -- studs/s
-- Trajet (côté, distance devant le joueur) : courbe de Bézier.
local FROM, VIA, TO = Vector2.new(95, 165), Vector2.new(36, 75), Vector2.new(42, 0)
local STROKES = 7 -- cycles de bras pendant la charge (chaque main tire une fois par cycle)
local DELAY = 0.35 -- s : au départ, les falaises de l'île le cacheraient
local LOW = -1.5 -- studs : corps plaqué au sol
local STROKE = 22 -- studs parcourus par une main, de l'avant (z = 3) vers l'arrière
local TRAIL = 70 -- particules par seconde de la traînée
local PUFF = 10 -- particules à chaque appui de main
local DUST_COLORS = { -- par zone
	Color3.fromRGB(190, 155, 110), Color3.fromRGB(240, 210, 150), Color3.fromRGB(120, 105, 105), Color3.fromRGB(175, 172, 178), Color3.fromRGB(200, 190, 175),
	Color3.fromRGB(190, 180, 150), Color3.fromRGB(245, 250, 255), Color3.fromRGB(215, 240, 255), Color3.fromRGB(205, 205, 195), Color3.fromRGB(190, 175, 130),
}

local function buildDust(): (Part, ParticleEmitter)
	local ground = Instance.new("Part")
	ground.Name = "GuardianDust"
	ground.Anchored, ground.CanCollide, ground.CanQuery, ground.CanTouch, ground.CastShadow = true, false, false, false, false
	ground.Transparency = 1
	ground.Size = Vector3.new(30, 1, 22)
	ground.CFrame = RunConfig.ParkingCFrame
	local dust = Instance.new("ParticleEmitter")
	dust.Enabled = false
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 7), NumberSequenceKeypoint.new(0.25, 14), NumberSequenceKeypoint.new(1, 20) })
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.25), NumberSequenceKeypoint.new(1, 1) })
	dust.Lifetime = NumberRange.new(0.9, 1.4)
	dust.Speed = NumberRange.new(4, 14) -- lente : le gardien file devant et la fumée reste en traînée
	dust.SpreadAngle = Vector2.new(60, 60)
	dust.Drag = 2
	dust.Rotation, dust.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-60, 60)
	dust.LightInfluence = 0.5
	dust.Parent = ground
	ground.Parent = workspace
	return ground, dust
end

-- Premier gardien de la course : à gauche, là où regarde la caméra qui passe derrière le joueur.
function GuardianEntrance.new(guardian: GuardianView.GuardianView, bend: Bend): GuardianEntrance
	local ground, dust = buildDust()
	return setmetatable({ _stroke = 0, _ground = ground, _dust = dust, Away = AWAY, Time = -DELAY :: number?, _guardian = guardian, _bend = bend, _side = -1, _waiting = false }, GuardianEntrance)
end

function GuardianEntrance._charge(self: GuardianEntrance, t: number, runnerX: number, runnerZ: number)
	local u = math.max(0, t) / TIME
	local at = FROM:Lerp(VIA, u):Lerp(VIA:Lerp(TO, u), u)
	local cycle = u * STROKES
	local v = cycle % 1
	local position = Vector3.new(self._side * at.X, RunConfig.FloorTop, runnerZ - at.Y)
	local facing = Vector3.new(runnerX, RunConfig.FloorTop, runnerZ + 25)
	local foot = self._bend(CFrame.lookAt(position, facing), runnerZ)
	-- Traînée : derrière le corps, un peu vers l'extérieur pour ne pas couvrir les voies.
	local color = ColorSequence.new(DUST_COLORS[self._guardian.Zone] or DUST_COLORS[1])
	self._ground.CFrame = foot.Rotation + foot * Vector3.new(0, 1, 30) + Vector3.new(self._side * 5, 0, 0)
	if not self._dust.Enabled then
		self._dust.Color = color
		self._dust.Rate = TRAIL * VfxPresets.Quality
		self._dust.Enabled = true
	end
	-- Une main se plante devant à chaque demi-cycle : petite bouffée de plus.
	local stroke = math.floor(cycle * 2)
	if stroke > self._stroke then
		self._dust:Emit(VfxPresets.count(PUFF))
	end
	self._stroke = stroke
	-- Le corps ondule de gauche à droite, du côté de la main qui tire.
	local sway = math.sin(2 * math.pi * cycle)
	local base = foot * CFrame.new(sway * 1.5, LOW + 0.6 * math.abs(math.sin(2 * math.pi * cycle)), 0)
	-- Main : au sol de l'avant vers l'arrière pendant 60 % du cycle (elle tire), puis levée et ramenée devant.
	local function hand(side: number, phase: number): (CFrame, number)
		local w = (v + phase) % 1
		local z, lift
		if w < 0.6 then
			local k = w / 0.6
			z, lift = 3 + STROKE * k, 0
		else
			local k = (w - 0.6) / 0.4
			k = k * k * (3 - 2 * k)
			z, lift = 3 + STROKE * (1 - k), math.sin(math.pi * k)
		end
		return base * CFrame.new(side * 14, 1.8 + 4 * lift, z) * CFrame.Angles(math.rad(-30) * lift, 0, 0), lift
	end
	local left, liftL = hand(-1, 0)
	local right, liftR = hand(1, 0.5)
	local head = base * Vector3.new(sway * 2, 17, 14) -- tête basse, projetée vers le joueur
	self._guardian:pose(base, CFrame.Angles(math.rad(-6), 0, math.rad(4) * sway), CFrame.lookAt(head, Vector3.new(runnerX, RunConfig.FloorTop + 6, runnerZ + 10)), left, right, {
		Time = t, Jaw = 0.75 + 0.25 * math.sin(t * 9), Flare = 0.8, Tremble = 0.3, Anger = 1, Look = Vector2.new(0, -0.2),
		Left = { Curl = 30 - 40 * liftL, Reach = 0.5 }, Right = { Curl = 30 - 40 * liftR, Reach = 0.5 },
	})
end

-- `locked` : décision de checkpoint en cours. `z` : vraie place du gardien (GuardianPursuit).
function GuardianEntrance.update(self: GuardianEntrance, dt: number, locked: boolean, z: number, runnerZ: number, runnerX: number, runnerCenter: number, forkSide: number, flight: number)
	local time = self.Time
	if time then
		time += dt
		self.Time = if time < TIME then time else nil
		if self.Time then
			self:_charge(time, runnerX, runnerZ)
			return
		end
		self._dust.Enabled = false -- fin de la charge : la traînée s'arrête
		self._stroke = 0
	end
	if locked then
		self._waiting = true
	end
	if self._waiting then
		self.Away = math.min(AWAY, self.Away + LEAVE_SPEED * dt)
		if not locked and self.Away >= AWAY then
			self._waiting = false
			self._side = -self._side
			self.Time = 0
		end
	else
		self.Away = math.max(0, self.Away - JOIN_SPEED * dt)
	end
	self._guardian:update(dt, z + self.Away, runnerZ, runnerX, runnerCenter, forkSide, flight)
end

function GuardianEntrance.Destroy(self: GuardianEntrance)
	self._ground:Destroy()
end

return GuardianEntrance
