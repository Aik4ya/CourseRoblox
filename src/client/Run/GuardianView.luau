--!strict
-- Gardien provisoire (IMP-043) : blocs simples, visibles seulement par le coureur. Client uniquement.
-- Squelette : GuardianRig ; marche rampante : GuardianGait (IMP-097). Ici : place du gardien, tête, cou et bras.
--
-- Sa position est la vraie distance de GuardianPursuit, mesurée au bout des mains, quand l'une se pose. Les bras passent de
-- chaque côté du joueur, bas (ils ne cachent pas les voies devant) ; le corps reste toujours derrière la
-- caméra (ARM > recul maximal de la caméra). Bifurcation : il garde la piste choisie par le joueur
-- jusqu'à ce qu'il en sorte lui-même.
--
-- Tête (IMP-045) : quand il est tout près (LUNGE_GAP), elle se penche en avant d'un côté du joueur,
-- tournée vers lui, au-dessus de la hauteur de la caméra : elle ne cache que le ciel et le décor. Elle
-- choisit le côté du centre de la piste (jamais dans les arbres) et repasse par l'arrière pour en changer.
--
-- Joueur en Jetpack (IMP-139) : la tête se lève et le suit du regard.
--
-- Bifurcation (IMP-087) : la caméra suit le joueur avec un retrait vers le centre du monde, donc la tête se retrouvait
-- presque au milieu de l'écran. Elle y garde au moins FORK_CLEAR studs de côté avec la caméra.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fork = require(ReplicatedStorage.Shared.Run.Fork)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local GuardianGait = require(script.Parent.GuardianGait)
local GuardianRig = require(script.Parent.GuardianRig)

local GuardianView = {}
GuardianView.__index = GuardianView

export type GuardianView = typeof(setmetatable(
	{} :: {
		X: number,
		Zone: number, -- zone dont il a l'apparence
		_rig: GuardianRig.GuardianRig,
		_gait: GuardianGait.GuardianGait,
		_lunge: number, -- 0 = tête au repos, 1 = penchée
		_lean: number, -- côté de la tête, -1 → 1
		_leanTo: number,
		_flight: number, -- hauteur de vol du joueur, lissée
		_push: number, -- studs ajoutés sur le côté (bifurcation)
		_zone: Fork.Zone?, -- bifurcation suivie
		_side: number,
		_time: number,
	},
	GuardianView
))

local ARM = 26 -- longueur des bras devant le corps
local MAX_OFFSET = 12 -- suit le joueur sur le côté, sans sortir du couloir libre
local HEAD_REST = Vector3.new(0, 21, ARM + 6)
-- Plus loin devant la caméra et tournée entre le joueur et elle (IMP-099) : en (20, 18, 12), la tête sortait à moitié de l'écran.
local HEAD_LUNGE = Vector3.new(18, 19, 2)
local HEAD_LOOK = Vector3.new(0, 9, 12)
local FLIGHT_LOOK = Vector3.new(0, 1.1, -0.4) -- par stud de hauteur de vol : regard…
local FLIGHT_HEAD = Vector3.new(0.4, 0.3, 0) -- …et tête, écartée pour ne pas cacher les voies
local NECK_BOW = Vector3.new(14, 6, 0) -- le cou passe par l'extérieur, pas devant le visage
local FORK_CLEAR = 18 -- studs entre la caméra et la tête ; 18 à 23 hors bifurcation
local PUSH_SPEED = 30 -- studs/s
local NECK_FROM = Vector3.new(0, 13, ARM + 5)
local LUNGE_GAP = { 20, 6 } -- studs : début et fin du mouvement
local SIDE_SPEED = 30 -- studs/s au plus sur le côté
local TORSO = CFrame.new(0, 8, ARM + 7)
local SHOULDER = Vector3.new(12.5, 7, ARM + 6)
local ELBOW = Vector3.new(0.7, 0.7, 0.2) -- sens du coude : dehors, haut, arrière
-- Bras du côté où la caméra s'écarte (bifurcation, changement de voie rapide) : il se couche au sol et passe dessous.
local DUCK_AT = { 5, 9 } -- studs entre le gardien et la caméra : début et fin du mouvement
local SHOULDER_DUCK = Vector3.new(12.5, 4, ARM + 6)
local ELBOW_DUCK = Vector3.new(1, 0, 0)

-- `redEyes` : yeux rouges toute la course (NO MERCY, IMP-114).
function GuardianView.new(parent: Instance, redEyes: boolean?): GuardianView
	local self = setmetatable({ X = 0, Zone = 0, _rig = GuardianRig.new(parent, redEyes == true), _gait = GuardianGait.new(), _lunge = 0, _lean = 1, _leanTo = 1, _flight = 0, _push = 0, _zone = nil, _side = 0, _time = 0 }, GuardianView)
	self:setZone(1)
	return self
end

-- Apparence du gardien de la zone (IMP-098).
function GuardianView.setZone(self: GuardianView, zone: number)
	if zone ~= self.Zone then
		self.Zone = zone
		self._rig:setZone(zone)
	end
end

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- `body` : mouvement du corps ; la tête en suit une partie, sans tourner avec lui (regard stable).
function GuardianView._poseHead(self: GuardianView, dt: number, base: CFrame, body: CFrame, pose: GuardianRig.Pose, gap: number, offset: number)
	local lunge = smooth((LUNGE_GAP[1] - gap) / (LUNGE_GAP[1] - LUNGE_GAP[2]))
	self._lunge += (lunge - self._lunge) * math.min(1, dt * 5)
	if math.abs(offset) > 8 then
		self._leanTo = -math.sign(offset)
	end
	self._lean += math.clamp(self._leanTo - self._lean, -4 * dt, 4 * dt)
	local u = self._lunge * smooth(math.abs(self._lean))
	local side = if self._lean < 0 then -1 else 1
	local push = 0
	if self._zone then
		push = math.max(0, FORK_CLEAR - side * (base.X + side * HEAD_LUNGE.X - workspace.CurrentCamera.CFrame.X))
	end
	-- Tête à l'arrière (changement de côté) : bonne place tout de suite, rien ne se voit.
	self._push = if u < 0.1 then push else self._push + math.clamp(push - self._push, -PUSH_SPEED * dt, PUSH_SPEED * dt)
	local position = HEAD_REST:Lerp(Vector3.new(side * (HEAD_LUNGE.X + self._push + self._flight * FLIGHT_HEAD.X), HEAD_LUNGE.Y + self._flight * FLIGHT_HEAD.Y, HEAD_LUNGE.Z), u)
	local look = (position + Vector3.new(0, 0, -20)):Lerp(HEAD_LOOK + FLIGHT_LOOK * self._flight, u)
	local sway = body.Position * Vector3.new(0.5, 0.6, 0.4)
	pose.Head = base * (CFrame.lookAt(position, look) + sway)
	local from = body * NECK_FROM
	for k = 1, 3 do -- tournés vers la tête
		local t = (k - 0.5) / 3
		local bow = NECK_BOW * Vector3.new(side, 1, 1) * u
		local at = from:Lerp(position + sway, t) + bow * (4 * t * (1 - t))
		pose["Neck" .. k] = base * CFrame.lookAt(at, at + (position + sway - from) + bow * (4 - 8 * t), Vector3.zAxis)
	end
end

-- Épaule, coude et poignet : la main est déjà placée, le bras s'adapte.
local function poseArm(pose: GuardianRig.Pose, side: number, socket: CFrame, hand: CFrame, pole: Vector3)
	local U, F = GuardianRig.UpperArm, GuardianRig.Forearm
	local name = if side < 0 then "Left" else "Right"
	local shoulder = socket.Position
	local wrist = (hand * CFrame.new(0, 0, GuardianRig.Hand.Z / 2)).Position
	local reach = wrist - shoulder
	local length = math.clamp(reach.Magnitude, 1, U + F - 0.05)
	local along = reach.Unit
	pole = (pole - along * pole:Dot(along)).Unit
	local a = (U * U - F * F + length * length) / (2 * length)
	local elbow = shoulder + along * a + pole * math.sqrt(math.max(0, U * U - a * a))
	pose[name .. "Hand"] = hand
	pose[name .. "Shoulder"] = socket
	pose[name .. "UpperArm"] = CFrame.lookAt((shoulder + elbow) / 2, elbow, pole)
	pose[name .. "Forearm"] = CFrame.lookAt((elbow + wrist) / 2, wrist, pole)
end

function GuardianView._poseArms(self: GuardianView, base: CFrame, body: CFrame, pose: GuardianRig.Pose)
	local size = GuardianRig.Hand
	for _, hand in self._gait.Hands do
		local mirror = Vector3.new(hand.Side, 1, 1)
		local duck = smooth((hand.Side * (workspace.CurrentCamera.CFrame.X - base.X) - DUCK_AT[1]) / (DUCK_AT[2] - DUCK_AT[1]))
		local socket = base * body * CFrame.new(SHOULDER:Lerp(SHOULDER_DUCK, duck) * mirror)
		local wrist = hand.Position + Vector3.new(0, size.Y / 2 + GuardianGait.lift(hand), size.Z)
		local tip = CFrame.new(wrist) * CFrame.Angles(math.rad(-25) * hand.Air, 0, 0) * CFrame.new(0, 0, -size.Z / 2)
		poseArm(pose, hand.Side, socket, tip, ELBOW:Lerp(ELBOW_DUCK, duck) * mirror)
	end
end

-- Pose libre (scène de capture, IMP-123) : tête et mains dans le monde, cou et bras suivent.
function GuardianView.pose(self: GuardianView, base: CFrame, body: CFrame, head: CFrame, left: CFrame, right: CFrame, mood: GuardianRig.Mood)
	local chest = base * body
	local pose: GuardianRig.Pose = { Torso = chest * TORSO, Head = head }
	local from = chest * NECK_FROM
	local to = (head * CFrame.new(0, 0, 4)).Position
	for k = 1, 3 do -- cou en arc
		local t = (k - 0.5) / 3
		local at = from:Lerp(to, t) + Vector3.new(0, 10 * t * (1 - t), 0)
		pose["Neck" .. k] = CFrame.lookAt(at, at + to - from + Vector3.new(0, 10 - 20 * t, 0), Vector3.zAxis)
	end
	for side, hand in { [-1] = left, [1] = right } do
		local mirror = Vector3.new(side, 1, 1)
		poseArm(pose, side, chest * CFrame.new(SHOULDER * mirror), hand, ELBOW * mirror)
	end
	self._rig:apply(base, pose)
	self._rig:animate(mood)
end

-- Pendant la course (IMP-124) : gueule qui respire, pupilles vers le joueur, doigts qui se replient à chaque pas.
function GuardianView._animate(self: GuardianView, dt: number)
	self._time += dt
	local t, near = self._time, self._lunge
	local grips = {}
	for _, hand in self._gait.Hands do
		grips[hand.Side] = { Curl = 22 * hand.Air, Reach = 0 }
	end
	self._rig:animate({
		Time = t, Jaw = 0.12 + 0.12 * math.sin(t * 3) + 0.15 * near, Flare = 0.1 + 0.1 * math.sin(t * 1.3) + 0.2 * near, Tremble = 0, Anger = 0.3 + 0.5 * near,
		Look = Vector2.new(0.3 * math.sin(t * 0.9) * (1 - near), (-0.25 + 0.5 * math.min(1, self._flight / 10)) * near), Left = grips[-1], Right = grips[1],
	})
end

-- `flight` : hauteur du joueur en Jetpack, 0 sinon. `z` : avant du gardien ; `runnerX` / `runnerCenter` : position du joueur et centre de sa piste.
function GuardianView.update(self: GuardianView, dt: number, z: number, runnerZ: number, runnerX: number, runnerCenter: number, forkSide: number, flight: number?)
	self._flight += ((flight or 0) - self._flight) * math.min(1, dt * 8)
	if forkSide ~= 0 then
		self._zone = Fork.zoneAt(RunConfig.StartLineZ - runnerZ) or self._zone
		self._side = forkSide
	end
	local center = 0
	local zone = self._zone
	if zone then
		local dist = RunConfig.StartLineZ - z
		if dist > zone.End then
			self._zone = nil
		else
			center = self._side * Fork.offsetAt(zone, dist)
		end
	end
	local target = center + math.clamp(runnerX - runnerCenter, -MAX_OFFSET, MAX_OFFSET)
	local step = SIDE_SPEED * dt
	self.X += math.clamp(target - self.X, -step, step)
	local base = CFrame.new(self.X, RunConfig.FloorTop, z)
	local body = self._gait:update(dt, base.Position)
	local pose: GuardianRig.Pose = { Torso = base * body * TORSO }
	self:_poseHead(dt, base, body, pose, z - runnerZ, runnerX - runnerCenter)
	self:_poseArms(base, body, pose)
	self._rig:apply(base, pose)
	self:_animate(dt)
end

function GuardianView.Destroy(self: GuardianView)
	self._rig:Destroy()
end

return GuardianView
