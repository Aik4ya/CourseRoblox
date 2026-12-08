--!strict
-- Version articulée d'une créature (IMP-111) : une pièce par os de CreatureBones, reliées par des Motor6D de même nom.
-- Prête pour les animations (Animator, éditeur d'animation). Trop de pièces pour un enclos plein : à réserver aux
-- créatures proches, les autres gardent le modèle fusionné de CreatureModel. Pas encore utilisée en jeu.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureBones = require(script.Parent.CreatureBones)
local CreatureProps = require(ReplicatedStorage.Shared.Creatures.CreatureProps)
local CreatureTemplates = require(script.Parent.CreatureTemplates)
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)

local CreatureRig = {}

local SCALE = CreatureTemplates.Scale

local function build(species: string, bones: { CreatureBones.Bone }): Model
	local data = (CreatureProps :: { [string]: VoxelModel.VoxelData })[species]
	local lists: { { number } } = {}
	for i in bones do
		lists[i] = {}
	end
	for index, bone in CreatureBones.assign(species, data.Boxes) do
		table.move(data.Boxes, index * 7 - 6, index * 7, #lists[bone] + 1, lists[bone])
	end

	local model = Instance.new("Model")
	model.Name = species
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one * 0.2
	root.CFrame = CFrame.identity
	root.Transparency = 1
	root.Anchored, root.CanCollide, root.CanTouch, root.CanQuery = true, false, false, false
	root.Parent = model
	model.PrimaryPart = root

	local parts: { [string]: BasePart } = {}
	for i, bone in bones do
		assert(#lists[i] > 0, `{species}.{bone.Name} : os sans bloc`)
		local pieces = CreatureTemplates.fuse({ Name = bone.Name, Size = data.Size, Palette = data.Palette, Glow = data.Glow, Boxes = lists[i] })
		local glow = pieces:FindFirstChild("Glow") :: BasePart?
		local part = (pieces:FindFirstChild("Body") or glow) :: BasePart
		part.Name = bone.Name
		part.Anchored = false
		part.Parent = model
		if glow and glow ~= part then
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = part, glow
			weld.Parent = glow
			glow.Anchored = false
			glow.Parent = part
		end
		local parent = if bone.Parent then parts[bone.Parent] else root
		assert(parent, `{species}.{bone.Name} : parent {bone.Parent} absent ou déclaré après`)
		local pivot = CFrame.new(bone.Pivot * SCALE)
		local motor = Instance.new("Motor6D")
		motor.Name = bone.Name
		motor.Part0, motor.Part1 = parent, part
		motor.C0, motor.C1 = parent.CFrame:ToObjectSpace(pivot), part.CFrame:ToObjectSpace(pivot)
		motor.Parent = part
		parts[bone.Name] = part
	end
	local controller = Instance.new("AnimationController")
	Instance.new("Animator").Parent = controller
	controller.Parent = model
	return model
end

local templates: { [string]: Model } = {}

-- Modèle articulé de `height` studs de haut, seule la racine est ancrée. nil : pas de squelette. La première demande
-- d'une espèce attend la fusion de ses pièces.
function CreatureRig.new(species: string, height: number): Model?
	local bones = CreatureBones.get(species)
	if not bones then
		return nil
	end
	local template = templates[species] or build(species, bones)
	templates[species] = template
	local model = template:Clone()
	model:ScaleTo(height / ((CreatureProps :: any)[species].Size.Y * SCALE))
	return model
end

return CreatureRig
