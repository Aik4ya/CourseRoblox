--!strict
-- Posture de sprinter avant le départ (IMP-009). Client uniquement, visuel.
--
-- Aucun asset d'animation n'est ajouté : la posture est obtenue en pliant les articulations
-- du personnage, avec un dosage `alpha` de 0 (posture normale) à 1 (posture complète).
-- Deux sortes d'articulations existent sur Roblox : Motor6D (on décale C0) et AnimationConstraint
-- (nouvelles articulations des avatars, C0 en lecture seule : on décale leur Attachment0, ce qui
-- revient au même). Les animations jouées par-dessus (course) s'ajoutent à ce décalage : la posture
-- est ramenée à 0 pendant l'élan. Les C0 d'origine sont toujours restaurés (restore).
--
-- Respiration et prise d'élan (IMP-137) : le buste monte et descend, puis le corps se ramasse juste avant de partir.
-- Posture : genoux fléchis, buste penché en avant, jambe gauche devant, bras opposés armés.

local StartPose = {}
StartPose.__index = StartPose

-- Rotation (degrés, axe X du joint : positif = vers l'avant pour une jambe ou un bras) et
-- décalage vertical, par nom de joint. R15 puis R6.
local POSE: { [string]: { Pitch: number, Drop: number?, Breath: number? } } = {
	-- R15
	Root = { Pitch = -22, Drop = -0.9, Breath = 1.5 }, -- bassin : abaissé, penché vers l'avant
	Waist = { Pitch = -12, Breath = 5 },
	Neck = { Pitch = 18, Breath = -5 }, -- regard vers l'avant malgré le buste penché
	LeftHip = { Pitch = 55 },
	LeftKnee = { Pitch = -60 },
	RightHip = { Pitch = -10 },
	RightKnee = { Pitch = -45 },
	LeftShoulder = { Pitch = -35, Breath = 5 },
	LeftElbow = { Pitch = 30 },
	RightShoulder = { Pitch = 55, Breath = -5 },
	RightElbow = { Pitch = 45 },
	-- R6 (pas de genoux ni de coudes)
	RootJoint = { Pitch = -20, Drop = -0.6 },
	["Left Hip"] = { Pitch = 35 },
	["Right Hip"] = { Pitch = -20 },
	["Left Shoulder"] = { Pitch = -35 },
	["Right Shoulder"] = { Pitch = 50 },
}

export type StartPose = typeof(setmetatable(
	{} :: {
		_joints: { { Set: (CFrame) -> (), Alive: () -> boolean, Original: CFrame, Pitch: number, Drop: number, Breath: number } },
	},
	StartPose
))

function StartPose.new(character: Model): StartPose
	local joints = {}
	for _, d in character:GetDescendants() do
		local spec = POSE[d.Name]
		if not spec then
			continue
		end
		if d:IsA("Motor6D") then
			local motor = d
			table.insert(joints, {
				Set = function(cf: CFrame)
					motor.C0 = cf
				end,
				Alive = function()
					return motor.Parent ~= nil
				end,
				Original = motor.C0,
				Pitch = math.rad(spec.Pitch),
				Drop = spec.Drop or 0, Breath = math.rad(spec.Breath or 0),
			})
		elseif d:IsA("AnimationConstraint") and d.Attachment0 then
			local attachment = d.Attachment0 :: Attachment
			table.insert(joints, {
				Set = function(cf: CFrame)
					attachment.CFrame = cf
				end,
				Alive = function()
					return attachment.Parent ~= nil
				end,
				Original = attachment.CFrame,
				Pitch = math.rad(spec.Pitch),
				Drop = spec.Drop or 0, Breath = math.rad(spec.Breath or 0),
			})
		end
	end
	return setmetatable({ _joints = joints }, StartPose)
end

-- Les jambes et bras R15/R6 pivotent autour de l'axe X de leur joint ; le signe est choisi pour
-- qu'un angle positif porte le membre vers l'avant (-Z du personnage).
-- `breath` : -1 → 1.
function StartPose.apply(self: StartPose, alpha: number, breath: number?)
	for _, joint in self._joints do
		if joint.Alive() then
			joint.Set(joint.Original * CFrame.new(0, joint.Drop * alpha, 0) * CFrame.Angles(joint.Pitch * alpha + joint.Breath * (breath or 0), 0, 0))
		end
	end
end

function StartPose.restore(self: StartPose)
	for _, joint in self._joints do
		if joint.Alive() then
			joint.Set(joint.Original)
		end
	end
end

return StartPose
