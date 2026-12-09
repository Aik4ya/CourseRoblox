--!strict
-- Arrivée du gardien (IMP-137, demande du propriétaire du 2026-12-09). Client uniquement, affichage seulement : la vraie
-- distance reste à GuardianPursuit.
-- Course lancée ou reprise après un checkpoint : il surgit du décor loin devant, d'un côté de la piste, charge vers le joueur
-- par grands bonds en restant hors des voies, le dépasse, puis revient derrière lui à sa vraie distance.
-- Au checkpoint, l'ancien gardien s'éloigne derrière le joueur ; celui de la zone suivante arrive à la reprise.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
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
	},
	GuardianEntrance
))

local TIME = 1.8 -- s de charge
local AWAY = 60 -- studs : plus rien de lui à l'écran
local LEAVE_SPEED, JOIN_SPEED = 70, 110 -- studs/s
-- Trajet (côté, distance devant le joueur) : courbe de Bézier.
local FROM, VIA, TO = Vector2.new(95, 165), Vector2.new(36, 75), Vector2.new(42, 0)
local BOUNDS = 4
local DELAY = 0.35 -- s : au départ, les falaises de l'île le cacheraient
local HOP = { 28, 12 } -- studs : premier et dernier bond
local STROKE = 22

-- Premier gardien de la course : à gauche, là où regarde la caméra qui passe derrière le joueur.
function GuardianEntrance.new(guardian: GuardianView.GuardianView, bend: Bend): GuardianEntrance
	return setmetatable({ Away = AWAY, Time = -DELAY :: number?, _guardian = guardian, _bend = bend, _side = -1, _waiting = false }, GuardianEntrance)
end

function GuardianEntrance._charge(self: GuardianEntrance, t: number, runnerX: number, runnerZ: number)
	local u = math.max(0, t) / TIME
	local at = FROM:Lerp(VIA, u):Lerp(VIA:Lerp(TO, u), u)
	local v = u * BOUNDS % 1
	local position = Vector3.new(self._side * at.X, RunConfig.FloorTop, runnerZ - at.Y)
	local facing = Vector3.new(runnerX, RunConfig.FloorTop, runnerZ + 25)
	local air = math.sin(math.pi * v)
	local base = self._bend(CFrame.lookAt(position, facing), runnerZ) * CFrame.new(0, math.lerp(HOP[1], HOP[2], u) * air, 0)
	local reach = math.clamp(v * 1.3, 0, 1)
	local z = STROKE * (1 - reach * reach * (3 - 2 * reach)) + 3
	local function hand(side: number): CFrame
		return base * CFrame.new(side * 14, 1.8 + 5 * air, z) * CFrame.Angles(math.rad(-25) * air, 0, 0)
	end
	local grip = { Curl = 22 * air - 10, Reach = 0.5 }
	local head = base * Vector3.new(0, 20, 16)
	self._guardian:pose(base, CFrame.Angles(math.rad(5) * math.cos(2 * math.pi * v), 0, 0), CFrame.lookAt(head, Vector3.new(runnerX, RunConfig.FloorTop + 6, runnerZ + 10)), hand(-1), hand(1), {
		Time = t, Jaw = 0.75 + 0.25 * math.sin(t * 9), Flare = 0.8, Tremble = 0.3, Anger = 1, Look = Vector2.new(0, -0.2), Left = grip, Right = grip,
	})
end

-- `locked` : décision de checkpoint en cours. `z` : vraie place du gardien (GuardianPursuit).
function GuardianEntrance.update(self: GuardianEntrance, dt: number, locked: boolean, z: number, runnerZ: number, runnerX: number, runnerCenter: number, forkSide: number)
	local time = self.Time
	if time then
		time += dt
		self.Time = if time < TIME then time else nil
		if self.Time then
			self:_charge(time, runnerX, runnerZ)
			return
		end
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
	self._guardian:update(dt, z + self.Away, runnerZ, runnerX, runnerCenter, forkSide)
end

return GuardianEntrance
