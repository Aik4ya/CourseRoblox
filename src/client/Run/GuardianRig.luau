--!strict
-- Squelette commun des 20 gardiens (IMP-097). Client uniquement.
--
-- 14 pièces reliées par 13 Motor6D. Noms, hiérarchie et longueurs des bras : identiques pour tous les gardiens.
--   Root → Torso → Neck1 → Neck2 → Neck3 → Head
--                → LeftShoulder → LeftUpperArm → LeftForearm → LeftHand (idem Right)
--
-- Apparence d'un gardien (setZone, GuardianSkins, IMP-098) : chaque morceau est soudé à la pièce du même nom, sans
-- collision et Massless ; les blocs provisoires du squelette sont alors cachés. Avant = -Z. Le centre d'une pièce est le
-- milieu de son os. GuardianView place les pièces par Motor6D.C0.
--
-- Os détaillés (IMP-124, GuardianBones) : mâchoire, sourcils, doigts, ornements… Chacun est une petite pièce invisible qui
-- porte ses blocs ; `animate` les fait bouger par Motor6D.Transform.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local GuardianBones = require(script.Parent.GuardianBones)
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

-- Expression des os détaillés. Valeurs de 0 à 1 sauf indication.
export type Grip = { Curl: number, Reach: number } -- flexion de chaque phalange (degrés), allongement des doigts
export type Mood = {
	Time: number, -- s
	Jaw: number, -- gueule ouverte
	Flare: number, -- ornements déployés
	Tremble: number, -- vibration (rugissement, coup de gong)
	Anger: number, -- sourcils
	Look: Vector2, -- pupilles, studs
	Burst: number?, -- cristaux et rayons sortis (zone 6)
	Left: Grip,
	Right: Grip,
	ThumbIn: boolean?, -- pouces de l'autre côté des mains (prise à deux mains)
}

local JAW = math.rad(30)
local SWAY = 2.4 -- rad/s
local BURST: { [string]: Vector3 } = { Crystal = Vector3.new(1, 7, 0), Ray = Vector3.new(0, 0, -1.3) } -- studs (x : écartement des cristaux)
local rad = math.rad

export type GuardianRig = typeof(setmetatable(
	{} :: {
		Model: Model,
		Root: BasePart,
		_motors: { [string]: Motor6D },
		_parts: { [string]: BasePart },
		_blocks: { BasePart }, -- blocs provisoires
		_skin: Model?,
		_bones: { { Bone: GuardianBones.Bone, Motor: Motor6D, Kind: string, Phase: number } },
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
	return setmetatable({ Model = model, Root = root, _motors = motors, _parts = parts, _blocks = blocks, _skin = nil, _bones = {}, _redEyes = redEyes }, GuardianRig)
end

local function kindOf(name: string): string
	for _, kind in { "Jaw", "Brow", "Pupil", "Finger", "Thumb" } do
		if string.find(name, kind, 1, true) then
			return kind
		end
	end
	return "Detail"
end

-- Remplace l'apparence et les os détaillés. Zone sans apparence = blocs provisoires.
function GuardianRig.setZone(self: GuardianRig, zone: number)
	local skin = GuardianSkins[zone]
	table.clear(self._bones)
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
	local details = GuardianBones.get(zone)
	local carriers: { [string]: BasePart } = {}
	local pivots: { [string]: Vector3 } = {}
	for k, b in details do
		local carrier = bone(b.Name, Vector3.one * 0.2, DARK, model)
		carrier.Transparency = 1
		local motor = Instance.new("Motor6D")
		motor.Name = b.Name
		motor.Part0, motor.Part1 = carriers[b.Parent] or self._parts[b.Parent], carrier
		motor.C0 = CFrame.new(b.Pivot - (pivots[b.Parent] or Vector3.zero))
		motor.Parent = carrier
		carrier.Anchored = false
		carriers[b.Name], pivots[b.Name] = carrier, b.Pivot
		table.insert(self._bones, { Bone = b, Motor = motor, Kind = kindOf(b.Name), Phase = (k % 7) * 0.5 - b.Depth * 0.9 })
	end
	local colors: { [string]: Color3 } = {} -- couleur du premier bloc de chaque os
	local function dress(boneName: string, list: { { number } }, mirror: number, color: Color3?)
		for _, b in list do
			local turn = CFrame.Angles(math.rad(b[8] or 0), math.rad(b[9] or 0) * mirror, math.rad(b[10] or 0) * mirror)
			local center = Vector3.new(b[1] * mirror, b[2], b[3])
			local detail = GuardianBones.find(details, boneName, center)
			local to, paint = self._parts[boneName], color or skin.Palette[b[7]]
			if detail then
				to = carriers[detail.Name]
				colors[detail.Name] = colors[detail.Name] or paint
				center -= detail.Pivot
			end
			attach(to, boneName, Vector3.new(b[4], b[5], b[6]), paint, color ~= nil or skin.Glow[b[7]] == true, CFrame.new(center) * turn, model)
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
	for _, b in details do
		if b.Fill then
			-- Au repos, la phalange est dans celle du parent, devant son articulation.
			attach(carriers[b.Name], b.Part, b.Fill, colors[b.Parent] or DARK, false, CFrame.new(0, 0, -1.1), model)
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

-- Doigts et pouces. `joint` : A, B ou C.
local function finger(bone: GuardianBones.Bone, joint: string, thumb: boolean, grip: Grip, thumbIn: boolean?): CFrame
	local r, curl = grip.Reach, -rad(grip.Curl)
	if thumb then
		if joint == "A" then
			return CFrame.new(if thumbIn then -2 * bone.Pivot.X else 0, 0, -0.6 * r) * CFrame.Angles(curl * 0.8, 0, 0)
		end
		return CFrame.new(0, 0, -1.9 * r) * CFrame.Angles(curl, 0, 0)
	elseif joint == "A" then
		return CFrame.new(0, 0, -0.7 * r) * CFrame.Angles(curl, 0, 0)
	elseif joint == "B" then
		return CFrame.new(0, 0, -2 * r) * CFrame.Angles(curl, 0, 0)
	end
	return CFrame.new(0, 0.8 * r, -0.3 * r) * CFrame.Angles(curl, 0, 0)
end

function GuardianRig.animate(self: GuardianRig, mood: Mood)
	local t = mood.Time
	for _, entry in self._bones do
		local bone, name = entry.Bone, entry.Bone.Name
		local transform: CFrame
		if entry.Kind == "Jaw" then
			transform = CFrame.Angles(-JAW * mood.Jaw + math.sin(t * 46) * 0.03 * mood.Tremble, 0, 0)
		elseif entry.Kind == "Brow" then
			transform = CFrame.new(0, -0.5 * mood.Anger, 0) * CFrame.Angles(0, 0, rad(9) * bone.Side * mood.Anger)
		elseif entry.Kind == "Pupil" then
			transform = CFrame.new(mood.Look.X, mood.Look.Y, 0)
		elseif entry.Kind == "Finger" or entry.Kind == "Thumb" then
			local grip = if string.sub(name, 1, 1) == "L" then mood.Left else mood.Right
			transform = finger(bone, string.sub(name, -1), entry.Kind == "Thumb", grip, mood.ThumbIn)
		else
			local wave = math.sin(t * SWAY + entry.Phase)
			local shake = math.sin(t * 44 + entry.Phase * 3) * 0.05 * mood.Tremble
			local a = bone.Sway * wave + bone.Flare * mood.Flare
			transform = CFrame.Angles(a.X + shake, a.Y, a.Z + shake)
			local out = BURST[string.match(name, "^(%a+)Burst") or ""]
			if out then
				transform += out * Vector3.new(bone.Pivot.X, 1, 1) * (mood.Burst or 0)
			end
		end
		entry.Motor.Transform = transform
	end
end

function GuardianRig.Destroy(self: GuardianRig)
	self.Model:Destroy()
end

return GuardianRig
