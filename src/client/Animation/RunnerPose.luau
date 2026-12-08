--!strict
-- Course du joueur (IMP-119) : même animation pour tous les avatars R15, par-dessus celle de l'Animator.
-- Elle s'efface en fondu (saut, glissade, vol, recul, départ) : les animations précédentes reprennent alors la main.

local Clip = require(script.Parent.Clip)
local RunConfig = require(game:GetService("ReplicatedStorage").Shared.Run.RunConfig)

local RunnerPose = {}
RunnerPose.__index = RunnerPose

local RUN = Clip.load(require(script.Parent.Clips.PlayerRun).Run)
local FADE = 10 -- vitesse du fondu, par seconde
local LEAN = math.rad(16) -- inclinaison pendant un changement de voie
local LEAN_SPEED = 14
local HIP_HEIGHT = 2.19 -- avatar standard, sur lequel le clip est réglé

type Joint = Motor6D | AnimationConstraint

export type RunnerPose = typeof(setmetatable({} :: { _joints: { [string]: Joint }, _time: number, _weight: number, _lean: number, _scale: number }, RunnerPose))

function RunnerPose.new(character: Model, humanoid: Humanoid): RunnerPose
	local joints: { [string]: Joint } = {}
	for name in RUN.Joints do
		local part = character:FindFirstChild(name)
		local joint = part and (part:FindFirstChildOfClass("AnimationConstraint") or part:FindFirstChildOfClass("Motor6D"))
		if joint then
			joints[name] = joint :: Joint
		end
	end
	local scale = if humanoid.HipHeight > 0 then humanoid.HipHeight / HIP_HEIGHT else 1
	return setmetatable({ _joints = joints, _time = 0, _weight = 0, _lean = 0, _scale = scale }, RunnerPose)
end

-- À appeler dans PreSimulation. `side` : -1 vers la gauche, 1 vers la droite, 0 tout droit.
function RunnerPose.step(self: RunnerPose, dt: number, running: boolean, speed: number, side: number)
	self._time += dt * math.max(0.3, speed / RunConfig.Speed) / self._scale
	self._weight = math.clamp(self._weight + (if running then dt else -dt) * FADE, 0, 1)
	self._lean += (side * LEAN - self._lean) * math.min(1, LEAN_SPEED * dt)
	if self._weight <= 0 then
		return
	end
	for name, joint in self._joints do
		local pose = Clip.sample(RUN, name, self._time) :: CFrame
		if name == "LowerTorso" then
			pose = CFrame.Angles(0, -self._lean * 0.5, -self._lean * 0.4) * (pose.Rotation + pose.Position * self._scale)
		elseif name == "UpperTorso" then
			pose = CFrame.Angles(0, 0, -self._lean * 0.6) * pose
		elseif name == "Head" then
			pose = CFrame.Angles(0, 0, self._lean * 0.7) * pose
		end
		joint.Transform = joint.Transform:Lerp(pose, self._weight)
	end
end

return RunnerPose
