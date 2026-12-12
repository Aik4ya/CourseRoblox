--!strict
-- Corps du coureur (IMP-119, IMP-120) : mêmes animations pour tous les avatars R15, jouées chez chaque client.
-- Le coureur local donne son état exact (RunnerController) ; celui des autres est déduit de leur mouvement (RunnersView).
-- Affichage seulement : la position et les collisions restent à RunnerController.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Clip = require(script.Parent.Clip)
local Moves = require(script.Parent.Clips.PlayerMoves)
local Cosmetics = require(ReplicatedStorage.Shared.Shop.Cosmetics)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local RunStyle = require(script.Parent.RunStyle)

local RunnerPose = {}
RunnerPose.__index = RunnerPose

export type State = "Run" | "Jump" | "Slide" | "Rise" | "Hit" | "Fly" | "Fall" | "Roll" | "Caught"

local CLIPS: { [State]: Clip.Clip } = {
	Run = Clip.load(require(script.Parent.Clips.PlayerRun).Run),
	Jump = Clip.load(Moves.Jump),
	Slide = Clip.load(Moves.Slide),
	Rise = Clip.load(Moves.SlideOut), -- se relève d'une glissade (IMP-126)
	Hit = Clip.load(Moves.Hit),
	Fly = Clip.load(Moves.Fly),
	Fall = Clip.load(Moves.Jump), -- chute des îlots (IMP-182) : pose calculée dans step
	Roll = Clip.load(Moves.Jump),
	Caught = Clip.load(Moves.Caught),
}
local SLIDE_IN = Clip.load(Moves.SlideIn)
local LAND = Clip.load(Moves.Land)
local WALK = Clip.load(Moves.Walk)
local WALK_SPEED = 6 -- studs/s du clip
local WALK_RANGE = { 8, 16 } -- studs/s : marche en dessous, course au-dessus, mélange entre les deux
local FADE: { [State]: number } = { Run = 0.12, Jump = 0.07, Slide = 0.06, Rise = 0.05, Hit = 0.05, Fly = 0.2, Fall = 0.1, Roll = 0.07, Caught = 0.1 } -- s de fondu à l'entrée
local LAND_TIME = 0.2
local LAND_WEIGHT = 0.7
local LEAN = math.rad(16) -- inclinaison pendant un changement de voie
local LEAN_SPEED = 14
local LOAD_LEAN = math.rad(12) -- buste penché quand le sac est plein
local BAG_FOLLOW = 0.5 -- part de la rotation du buste suivie par le sac : la pile ne bascule pas sur la tête
local BAG_HIP = CFrame.new(0, -1, 0)
local GLANCE_TIME, GLANCE_EVERY = 0.9, 3.5 -- s : coup d'œil en arrière, puis intervalle (IMP-135)
local GLANCE_HEAD, GLANCE_BODY = CFrame.Angles(0, math.rad(78), 0) * CFrame.Angles(math.rad(12), 0, 0), CFrame.Angles(0, math.rad(32), 0)
local HIP_HEIGHT = 2.19 -- avatar standard, sur lequel les clips sont réglés

-- Gestes des bonus et vol (IMP-138), par-dessus le clip en cours. Angles en degrés, comme dans art/animations/player_moves.py.
local function limbs(right: Vector3?, left: Vector3?, part: string, last: string): { [string]: CFrame }
	local out = {}
	for side, v in { Right = right, Left = left } :: { [string]: Vector3 } do
		local s = if side == "Right" then 1 else -1
		out[side .. "Upper" .. part] = CFrame.Angles(math.rad(v.X), 0, math.rad(v.Y * s))
		out[side .. last] = CFrame.Angles(math.rad(v.Z), 0, 0)
	end
	return out
end
local function arms(right: Vector3?, left: Vector3?): { [string]: CFrame }
	return limbs(right, left, "Arm", "LowerArm") -- (avant, écart, coude)
end
local function body(arm: Vector3, rightLeg: Vector3, leftLeg: Vector3, head: number): { [string]: CFrame }
	local out = arms(arm, arm)
	for name, cf in limbs(rightLeg, leftLeg, "Leg", "LowerLeg") do -- (cuisse, écart, genou)
		out[name] = cf
	end
	out.Head = CFrame.Angles(math.rad(head), 0, 0)
	return out
end
type Overlay = { [string]: CFrame }
local GESTURES: { [string]: { Overlay } } = { -- deux poses, l'une après l'autre
	Shield = { arms(Vector3.new(88, -32, 95), Vector3.new(72, -32, 95)), arms(Vector3.new(55, 88, 12), Vector3.new(55, 88, 12)) }, -- bras croisés, puis ouverts d'un coup
	Magnet = { arms(Vector3.new(60, 10, 110), nil), arms(Vector3.new(172, 6, 4), nil) }, -- bras tendu vers l'aimant
}
local GESTURE_TIME, GESTURE_SWITCH = 0.9, 0.3 -- s
local TUCK = body(Vector3.new(-45, 20, 40), Vector3.new(75, 2, -105), Vector3.new(60, 2, -105), 10) -- ramassé avant la poussée
local ROCKET = body(Vector3.new(-12, 8, 4), Vector3.new(-6, 1, -4), Vector3.new(-10, 1, -10), 32) -- tendu vers le ciel
local DESCENT = body(Vector3.new(15, 105, 15), Vector3.new(48, 8, -40), Vector3.new(30, 8, -50), -14) -- bras en balancier, pieds vers le sol
local TUCK_TIME = 0.16
-- Chute des îlots (IMP-182) : bras et jambes battent l'air, puis roulade, roulé en boule.
local FLAIL_SPEED = 22 -- rad/s
local function flail(time: number): { [string]: CFrame }
	local a, b = math.sin(time * FLAIL_SPEED), math.sin(time * FLAIL_SPEED + 2)
	local out = arms(Vector3.new(110 + 60 * a, 55 + 20 * b, 25), Vector3.new(110 - 60 * a, 55 - 20 * b, 25))
	for name, cf in limbs(Vector3.new(40 * b, 14, -50 + 30 * a), Vector3.new(-40 * b, 14, -50 - 30 * a), "Leg", "LowerLeg") do
		out[name] = cf
	end
	out.Head = CFrame.Angles(math.rad(35), math.rad(18 * a), 0)
	out.UpperTorso = CFrame.Angles(math.rad(12), math.rad(14 * a), 0)
	return out
end
local BALL = body(Vector3.new(70, -8, 80), Vector3.new(112, 2, -120), Vector3.new(105, 2, -120), -38)
BALL.UpperTorso = CFrame.Angles(math.rad(-38), 0, 0)
local STYLE_ATTRIBUTE = Cosmetics.attribute("Anim")
local JET_CLIMB = 20 -- studs/s : montée ou descente franche

type Joint = Motor6D | AnimationConstraint

export type RunnerPose = typeof(setmetatable(
	{} :: {
		Lift: CFrame, -- corps porté par le gardien (IMP-123), par rapport à sa place normale
		Wary: boolean, -- gardien tout proche : coups d'œil en arrière
		Weight: number, -- part de la pose, le reste vient des animations de Roblox (HubStyle, IMP-213)
		Style: string?, -- style d'animation imposé (aperçu) ; sinon celui que le joueur a équipé (IMP-211)
		_player: Player?,
		_glance: number,
		_gesture: string?,
		_gestureTime: number,
		_jet: number, -- -1 descend, 1 monte
		_character: Model,
		_joints: { [string]: Joint },
		_state: State?,
		_time: number,
		_run: number, -- la foulée continue pendant les autres mouvements
		_walk: number,
		_blend: number,
		_from: { [string]: CFrame },
		_shown: { [string]: CFrame },
		_land: number,
		_lean: number,
		_scale: number,
	},
	RunnerPose
))

function RunnerPose.new(character: Model, humanoid: Humanoid): RunnerPose
	local joints: { [string]: Joint } = {}
	local shown: { [string]: CFrame } = {}
	for name in CLIPS.Run.Joints do
		local part = character:FindFirstChild(name)
		local joint = part and (part:FindFirstChildOfClass("AnimationConstraint") or part:FindFirstChildOfClass("Motor6D"))
		if joint then
			joints[name] = joint :: Joint
			shown[name] = (joint :: Joint).Transform
		end
	end
	return setmetatable({
		Lift = CFrame.identity,
		Wary = false,
		Weight = 1,
		Style = nil :: string?,
		_player = Players:GetPlayerFromCharacter(character),
		_glance = 0,
		_gesture = nil :: string?,
		_gestureTime = 0,
		_jet = 0,
		_character = character,
		_joints = joints,
		_state = nil :: State?,
		_time = 0,
		_run = 0,
		_walk = 0,
		_blend = 1,
		_from = shown,
		_shown = shown,
		_land = 0,
		_lean = 0,
		_scale = if humanoid.HipHeight > 0 then humanoid.HipHeight / HIP_HEIGHT else 1,
	}, RunnerPose)
end

-- Bonus activé : "Shield" ou "Magnet".
function RunnerPose.gesture(self: RunnerPose, kind: string)
	if GESTURES[kind] then
		self._gesture, self._gestureTime = kind, 0
	end
end

-- À appeler dans PreSimulation. `side` : -1 vers la gauche, 1 vers la droite, 0 tout droit. `climb` : vitesse verticale.
function RunnerPose.step(self: RunnerPose, dt: number, state: State, speed: number, side: number, climb: number)
	if state ~= self._state then
		if (self._state == "Jump" or self._state == "Fly") and state == "Run" then
			self._land = LAND_TIME
		end
		self._state = state
		self._time, self._blend = 0, 0
		self._from = table.clone(self._shown)
	end
	self._time += dt
	self._run += dt * math.max(0.3, speed / RunConfig.Speed) / self._scale
	local slow = if state == "Run" then math.clamp((WALK_RANGE[2] - speed) / (WALK_RANGE[2] - WALK_RANGE[1]), 0, 1) else 0
	-- Même phase que la course pendant le mélange : les jambes ne se croisent pas.
	self._walk = if slow < 1 then self._run / CLIPS.Run.Length * WALK.Length else self._walk + dt * speed / WALK_SPEED / self._scale
	if slow >= 1 then
		self._run = self._walk / WALK.Length * CLIPS.Run.Length
	end
	self._blend = math.min(1, self._blend + dt / FADE[state])
	self._land = math.max(0, self._land - dt)
	self._lean += (side * LEAN - self._lean) * math.min(1, LEAN_SPEED * dt)
	local bag = self._character:FindFirstChild("MagicBag")
	local load = if state == "Run" and bag then (bag:GetAttribute("Load") :: number?) or 0 else 0

	local clip = if state == "Slide" and self._time < SLIDE_IN.Length then SLIDE_IN else CLIPS[state]
	local time = if state == "Run"
		then self._run
		elseif state == "Jump" then clip.Length * math.clamp(0.5 - climb / (2 * RunConfig.JumpVelocity), 0, 1)
		elseif clip.Loop and state == "Slide" then self._time - SLIDE_IN.Length
		else self._time
	local style = if state == "Run" or state == "Jump"
		then RunStyle.get(self.Style or (self._player and self._player:GetAttribute(STYLE_ATTRIBUTE) :: string?))
		else nil
	local styled: Overlay? = nil
	local stride = 1
	if style then
		if state == "Run" then
			local cycles = RunStyle.beat(style, self._run / clip.Length)
			time = cycles * clip.Length
			styled = style.Run(cycles % 1, self._run)
			stride = 1 + ((style.Stride or 1) - 1) * (1 - slow)
		else
			styled = style.Jump(time / clip.Length, self._time)
		end
	end
	-- Seulement en courant tout droit ; un coup d'œil interrompu par une action reprend après.
	self._glance = if not self.Wary then 0 elseif state == "Run" or self._glance >= GLANCE_TIME then (self._glance + dt) % GLANCE_EVERY else 0
	local glance = if state == "Run" and self._glance < GLANCE_TIME then math.min(1, 1.6 * math.sin(self._glance / GLANCE_TIME * math.pi)) else 0
	-- Vol : décollage ramassé puis tendu, descente pieds en avant.
	local jet = if state ~= "Fly" or math.abs(climb) < JET_CLIMB then 0 else math.sign(climb)
	self._jet += (jet - self._jet) * math.min(1, 12 * dt)
	local flight = if state == "Fall" then flail(self._time) elseif state == "Roll" then BALL elseif state ~= "Fly" then nil elseif self._jet < 0 then DESCENT elseif self._time < TUCK_TIME then TUCK else ROCKET
	local flightWeight = if state ~= "Fly" or flight == TUCK then 1 else math.abs(self._jet)
	self._gestureTime += dt
	local gesture: Overlay? = nil
	local gestureWeight = 0
	if self._gesture and self._gestureTime < GESTURE_TIME and state ~= "Hit" and state ~= "Caught" and state ~= "Slide" then
		local poses = GESTURES[self._gesture]
		local t = self._gestureTime
		gesture = poses[1]
		if t >= GESTURE_SWITCH then
			gesture = {}
			for name, cf in poses[2] do
				(gesture :: Overlay)[name] = poses[1][name]:Lerp(cf, math.min(1, (t - GESTURE_SWITCH) / 0.1))
			end
		end
		gestureWeight = math.min(1, t / 0.1, (GESTURE_TIME - t) / 0.15)
	end
	local squash = LAND_WEIGHT * math.sin(self._land / LAND_TIME * math.pi)
	local lean = self._lean
	local shown = self._shown
	for name, joint in self._joints do
		local pose = Clip.sample(clip, name, time) or CFrame.identity
		if slow > 0 then
			pose = pose:Lerp(Clip.sample(WALK, name, self._walk) or CFrame.identity, slow)
		end
		if styled and styled[name] then
			pose = styled[name]
		elseif stride ~= 1 and (name == "RightUpperLeg" or name == "LeftUpperLeg") then
			pose = CFrame.identity:Lerp(pose, stride)
		end
		if squash > 0 and state == "Run" then
			pose = pose:Lerp(Clip.sample(LAND, name, 0) or CFrame.identity, squash)
		end
		if flight and flight[name] then
			pose = pose:Lerp(flight[name], flightWeight)
		end
		if gesture and gesture[name] then
			pose = pose:Lerp(gesture[name], gestureWeight)
		end
		if name == "LowerTorso" then
			pose = CFrame.Angles(0, -lean * 0.5, -lean * 0.4) * (pose.Rotation + pose.Position * self._scale)
			if state == "Caught" then
				pose = self.Lift * pose
			end
		elseif name == "UpperTorso" then
			pose = CFrame.Angles(-LOAD_LEAN * load, 0, -lean * 0.6) * CFrame.identity:Lerp(GLANCE_BODY, glance) * pose
		elseif name == "Head" then
			pose = CFrame.Angles(LOAD_LEAN * load, 0, lean * 0.7) * CFrame.identity:Lerp(GLANCE_HEAD, glance) * pose
		end
		if self._blend < 1 and self._from[name] and not (state == "Caught" and name == "LowerTorso") then
			pose = self._from[name]:Lerp(pose, self._blend)
		end
		shown[name] = pose
		joint.Transform = if self.Weight < 1 then joint.Transform:Lerp(pose, self.Weight) else pose
	end

	local pivot = bag and bag:FindFirstChild("Pivot")
	local weld = pivot and pivot:FindFirstChildOfClass("Weld")
	if weld and shown.LowerTorso and shown.UpperTorso then
		local hips = shown.LowerTorso
		local turn = CFrame.identity:Lerp(hips.Rotation * shown.UpperTorso.Rotation, BAG_FOLLOW)
		weld.C0 = BAG_HIP * (turn + hips.Position) * BAG_HIP:Inverse()
	end
end

return RunnerPose
