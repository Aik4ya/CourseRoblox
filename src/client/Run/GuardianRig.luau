--!strict
-- Squelette commun des 20 gardiens (IMP-097). Client uniquement.
--
-- 14 pièces reliées par 13 Motor6D. Noms, hiérarchie et longueurs des bras : identiques pour tous les gardiens.
--   Root → Torso → Neck1 → Neck2 → Neck3 → Head
--                → LeftShoulder → LeftUpperArm → LeftForearm → LeftHand (idem Right)
--
-- Apparence d'un gardien (setSkin, GuardianSkins, IMP-098) : chaque morceau est soudé à la pièce du même nom, sans
-- collision et Massless ; les blocs provisoires du squelette sont alors cachés. Avant = -Z. Le centre d'une pièce est le
-- milieu de son os. GuardianView place les pièces par Motor6D.C0 ; Transform reste libre pour de futures animations
-- (rugissement, attaque).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local GuardianSkins = require(script.Parent.GuardianSkins)

local GuardianRig = {}
GuardianRig.__index = GuardianRig

GuardianRig.UpperArm = 15 -- longueur des os du bras (studs)
GuardianRig.Forearm = 15
GuardianRig.Hand = Vector3.new(5, 3.6, 6)

local BARK, DARK, EYE = Color3.fromRGB(96, 66, 44), Color3.fromRGB(64, 44, 32), Color3.fromRGB(255, 80, 50)
local RED_EYE = Color3.fromRGB(255, 0, 0) -- NO MERCY (IMP-114)

-- Nom, pièce parente, taille, couleur. Un parent est toujours avant ses enfants.
local BONES: { { any } } = {
	{ "Torso", "Root", Vector3.new(22, 16, 14), BARK },
	{ "Neck1", "Torso", Vector3.new(7, 7, 7), BARK },
	{ "Neck2", "Neck1", Vector3.new(7, 7, 7), BARK },
	{ "Neck3", "Neck2", Vector3.new(7, 7, 7), BARK },
	{ "Head", "Neck3", Vector3.new(14, 10, 12), DARK },
}
for _, side in { "Left", "Right" } do
	table.insert(BONES, { side .. "Shoulder", "Torso", Vector3.new(6, 6, 6), BARK })
	table.insert(BONES, { side .. "UpperArm", side .. "Shoulder", Vector3.new(4.2, 4.2, GuardianRig.UpperArm + 2), BARK })
	table.insert(BONES, { side .. "Forearm", side .. "UpperArm", Vector3.new(3.5, 3, GuardianRig.Forearm + 2), BARK })
	table.insert(BONES, { side .. "Hand", side .. "Forearm", GuardianRig.Hand, DARK })
end

export type Pose = { [string]: CFrame } -- pièce → position dans le monde

export type GuardianRig = typeof(setmetatable(
	{} :: {
		Model: Model,
		Root: BasePart,
		_motors: { [string]: Motor6D },
		_parts: { [string]: BasePart },
		_blocks: { BasePart }, -- blocs provisoires
		_skin: Model?,
		_redEyes: boolean,
	},
	GuardianRig
))

local function bone(name: string, size: Vector3, color: Color3, into: Instance): BasePart
	local part = PartUtil.makeDecor({ Name = name, Size = size, CFrame = CFrame.identity, Color = color }, into)
	part.Massless = true
	return part
end

local function attach(to: BasePart, name: string, size: Vector3, color: Color3, glow: boolean, offset: CFrame, into: Instance): BasePart
	local part = bone(name, size, color, into)
	if glow then
		part.Material = Enum.Material.Neon
	end
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1, weld.C0 = to, part, offset
	weld.Parent = part
	part.Anchored = false
	return part
end

function GuardianRig.new(parent: Instance, redEyes: boolean): GuardianRig
	local model = Instance.new("Model")
	model.Name = "Guardian"
	local root = bone("Root", Vector3.one, DARK, model)
	root.Transparency = 1
	model.PrimaryPart = root
	local parts: { [string]: BasePart } = { Root = root }
	local motors = {}
	local blocks = {}
	for _, b in BONES do
		local part = bone(b[1], b[3], b[4], model)
		local motor = Instance.new("Motor6D")
		motor.Name = b[1]
		motor.Part0, motor.Part1 = parts[b[2]], part
		motor.Parent = part
		parts[b[1]], motors[b[1]] = part, motor
		table.insert(blocks, part)
		part.Anchored = false -- seule la racine est ancrée : tout le squelette la suit
	end
	for _, s in { -1, 1 } do
		table.insert(blocks, attach(parts.Head, "Eye", Vector3.new(3, 3, 1), if redEyes then RED_EYE else EYE, true, CFrame.new(s * 3.5, 1, -6), parts.Head))
	end
	model.Parent = parent
	return setmetatable({ Model = model, Root = root, _motors = motors, _parts = parts, _blocks = blocks, _skin = nil, _redEyes = redEyes }, GuardianRig)
end

-- Remplace l'apparence. nil = blocs provisoires.
function GuardianRig.setSkin(self: GuardianRig, skin: GuardianSkins.Skin?)
	if self._skin then
		self._skin:Destroy()
		self._skin = nil
	end
	for _, part in self._blocks do
		part.Transparency = if skin then 1 else 0
	end
	if not skin then
		return
	end
	local model = Instance.new("Model")
	model.Name = "Skin"
	local function dress(boneName: string, list: { { number } }, mirror: number, color: Color3?)
		for _, b in list do
			local turn = CFrame.Angles(math.rad(b[8] or 0), math.rad(b[9] or 0) * mirror, math.rad(b[10] or 0) * mirror)
			attach(self._parts[boneName], boneName, Vector3.new(b[4], b[5], b[6]), color or skin.Palette[b[7]], color ~= nil or skin.Glow[b[7]] == true, CFrame.new(b[1] * mirror, b[2], b[3]) * turn, model)
		end
	end
	dress("Head", skin.Eyes, 1, if self._redEyes then RED_EYE else nil)
	for name, list in skin.Bones do
		if name == "Neck" then
			for k = 1, 3 do
				dress("Neck" .. k, list, 1)
			end
		elseif self._parts[name] then
			dress(name, list, 1)
		else
			dress("Right" .. name, list, 1)
			dress("Left" .. name, list, -1)
		end
	end
	model.Parent = self.Model
	self._skin = model
end

-- `pose` contient les 13 pièces articulées.
function GuardianRig.apply(self: GuardianRig, base: CFrame, pose: Pose)
	self.Root.CFrame = base
	for _, b in BONES do
		local from = if b[2] == "Root" then base else pose[b[2]]
		self._motors[b[1]].C0 = from:ToObjectSpace(pose[b[1]])
	end
end

function GuardianRig.Destroy(self: GuardianRig)
	self.Model:Destroy()
end

return GuardianRig
