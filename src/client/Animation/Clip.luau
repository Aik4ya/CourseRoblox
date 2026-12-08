--!strict
-- Lecture d'une animation en données (IMP-119). Les clips sont générés par Blender (art/animations) dans Clips/ :
-- rien à publier sur Roblox, le même code tourne dans Studio et en ligne.
-- À appliquer dans PreSimulation, après l'Animator, sur Motor6D, AnimationConstraint ou Bone (Transform).

export type Source = { Length: number, Loop: boolean, Joints: { [string]: { Move: boolean, Data: { number } } } }
export type Clip = { Length: number, Loop: boolean, Joints: { [string]: { CFrame } } }

local Clip = {}

local cache: { [Source]: Clip } = {}

function Clip.load(source: Source): Clip
	local known = cache[source]
	if known then
		return known
	end
	local joints: { [string]: { CFrame } } = {}
	for name, joint in source.Joints do
		local frames: { CFrame } = {}
		local data = joint.Data
		for i = 1, #data, if joint.Move then 6 else 3 do
			local turn = Vector3.new(data[i], data[i + 1], data[i + 2]) * math.rad(0.1)
			local offset = if joint.Move then Vector3.new(data[i + 3], data[i + 4], data[i + 5]) / 100 else Vector3.zero
			table.insert(frames, (if turn.Magnitude > 0 then CFrame.fromAxisAngle(turn.Unit, turn.Magnitude) else CFrame.identity) + offset)
		end
		joints[name] = frames
	end
	local clip = { Length = source.Length, Loop = source.Loop, Joints = joints }
	cache[source] = clip
	return clip
end

-- Pose d'une articulation au temps `time` ; nil si le clip ne l'anime pas.
function Clip.sample(clip: Clip, joint: string, time: number): CFrame?
	local frames = clip.Joints[joint]
	if not frames then
		return nil
	end
	local u = if clip.Loop then time / clip.Length % 1 else math.clamp(time / clip.Length, 0, 1)
	local at = u * (#frames - 1)
	local i = math.min(math.floor(at), #frames - 2)
	return frames[i + 1]:Lerp(frames[i + 2], at - i)
end

return Clip
