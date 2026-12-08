--!strict
-- Corps du coureur (IMP-119, IMP-120) : mêmes animations pour tous les avatars R15, jouées chez chaque client.
-- Le coureur local donne son état exact (RunnerController) ; celui des autres est déduit de leur mouvement (RunnersView).
-- Affichage seulement : la position et les collisions restent à RunnerController.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Clip = require(script.Parent.Clip)
local Moves = require(script.Parent.Clips.PlayerMoves)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)

local RunnerPose = {}
RunnerPose.__index = RunnerPose

export type State = "Run" | "Jump" | "Slide" | "Rise" | "Hit" | "Fly" | "Caught"

local CLIPS: { [State]: Clip.Clip } = {
	Run = Clip.load(require(script.Parent.Clips.PlayerRun).Run),
	Jump = Clip.load(Moves.Jump),
	Slide = Clip.load(Moves.Slide),
	Rise = Clip.load(Moves.SlideOut), -- se relève d'une glissade (IMP-126)
	Hit = Clip.load(Moves.Hit),
	Fly = Clip.load(Moves.Fly),
	Caught = Clip.load(Moves.Caught),
}
local SLIDE_IN = Clip.load(Moves.SlideIn)
local LAND = Clip.load(Moves.Land)
local WALK = Clip.load(Moves.Walk)
local WALK_SPEED = 6 -- studs/s du clip
local WALK_RANGE = { 8, 16 } -- studs/s : marche en dessous, course au-dessus, mélange entre les deux
local FADE: { [State]: number } = { Run = 0.12, Jump = 0.07, Slide = 0.06, Rise = 0.05, Hit = 0.05, Fly = 0.2, Caught = 0.1 } -- s de fondu à l'entrée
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

type Joint = Motor6D | AnimationConstraint

export type RunnerPose = typeof(setmetatable(
	{} :: {
		Lift: CFrame, -- corps porté par le gardien (IMP-123), par rapport à sa place normale
		Wary: boolean, -- gardien tout proche : coups d'œil en arrière
		_glance: number,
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
		_glance = 0,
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

-- À appeler dans PreSimulation. `side` : -1 vers la gauche, 1 vers la droite, 0 tout droit. `climb` : vitesse verticale.
function RunnerPose.step(self: RunnerPose, dt: number, state: State, speed: number, side: number, climb: number)
	if state ~= self._state then
		if self._state == "Jump" and state == "Run" then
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
	-- Seulement en courant tout droit ; un coup d'œil interrompu par une action reprend après.
	self._glance = if not self.Wary then 0 elseif state == "Run" or self._glance >= GLANCE_TIME then (self._glance + dt) % GLANCE_EVERY else 0
	local glance = if state == "Run" and self._glance < GLANCE_TIME then math.min(1, 1.6 * math.sin(self._glance / GLANCE_TIME * math.pi)) else 0
	local squash = LAND_WEIGHT * math.sin(self._land / LAND_TIME * math.pi)
	local lean = self._lean
	local shown = self._shown
	for name, joint in self._joints do
		local pose = Clip.sample(clip, name, time) or CFrame.identity
		if slow > 0 then
			pose = pose:Lerp(Clip.sample(WALK, name, self._walk) or CFrame.identity, slow)
		end
		if squash > 0 and state == "Run" then
			pose = pose:Lerp(Clip.sample(LAND, name, 0) or CFrame.identity, squash)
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
		joint.Transform = pose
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
