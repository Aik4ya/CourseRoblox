--!strict
-- Créature en maillage à os (IMP-119) : un maillage pour le corps, un pour la lueur, au lieu d'une
-- pièce par os (CreatureRig). Chaque bloc suit un seul os de CreatureBones : il reste parfaitement cubique.
-- Construit en mémoire avec EditableMesh, sans asset. En jeu publié, il faut activer « Allow Mesh / Image APIs ».
-- Utilisé par CreatureAnimator.

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureBones = require(script.Parent.CreatureBones)
local CreatureProps = require(ReplicatedStorage.Shared.Creatures.CreatureProps)
local CreatureTemplates = require(script.Parent.CreatureTemplates)
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)

local CreatureMesh = {}

local SCALE = CreatureTemplates.Scale

-- Faces d'un bloc : axe, sens, puis quatre coins (bits x, y, z) dans le sens inverse des aiguilles d'une montre.
local FACES = {
	{ 1, 1, 1, 3, 7, 5 },
	{ 1, -1, 0, 4, 6, 2 },
	{ 2, 1, 2, 6, 7, 3 },
	{ 2, -1, 0, 1, 5, 4 },
	{ 3, 1, 4, 5, 7, 6 },
	{ 3, -1, 0, 2, 3, 1 },
}
local NORMALS = { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis }

-- Face entièrement cachée par un autre bloc du même os : inutile de la dessiner.
local function covered(boxes: { number }, owner: { number }, glow: { [number]: boolean }, b: number, axis: number, sign: number): boolean
	local i = (b + 6) / 7
	local plane = boxes[b + axis - 1] + (if sign > 0 then boxes[b + axis + 2] else 0)
	local u, v = axis % 3 + 1, (axis + 1) % 3 + 1
	for h = 1, #boxes, 7 do
		if h ~= b and owner[(h + 6) / 7] == owner[i] and not glow[boxes[h + 6]] then
			local low, high = boxes[h + axis - 1], boxes[h + axis - 1] + boxes[h + axis + 2]
			local deep = if sign > 0 then low <= plane + 0.001 and high > plane + 0.001 else high >= plane - 0.001 and low < plane - 0.001
			if
				deep
				and boxes[h + u - 1] <= boxes[b + u - 1] + 0.001
				and boxes[h + u - 1] + boxes[h + u + 2] >= boxes[b + u - 1] + boxes[b + u + 2] - 0.001
				and boxes[h + v - 1] <= boxes[b + v - 1] + 0.001
				and boxes[h + v - 1] + boxes[h + v + 2] >= boxes[b + v - 1] + boxes[b + v + 2] - 0.001
			then
				return true
			end
		end
	end
	return false
end

local function buildPart(name: string, data: VoxelModel.VoxelData, bones: { CreatureBones.Bone }, owner: { number }, lit: boolean): MeshPart?
	local mesh = assert(AssetService:CreateEditableMesh(), `{data.Name} : mémoire de maillage épuisée`)
	local glow: { [number]: boolean } = {}
	for _, i in data.Glow do
		glow[i] = true
	end
	local ids: { [string]: number } = {}
	local list: { number } = {}
	for i, bone in bones do
		list[i] = mesh:AddBone({ Name = bone.Name, ParentId = if bone.Parent then ids[bone.Parent] else nil, CFrame = CFrame.new(bone.Pivot * SCALE), Virtual = false })
		ids[bone.Name] = list[i]
	end
	local normals = {}
	for f, face in FACES do
		normals[f] = mesh:AddNormal(NORMALS[face[1]] * face[2])
	end
	local colors: { [number]: number } = {}
	local boxes = data.Boxes
	local faces = 0
	for b = 1, #boxes, 7 do
		local color = boxes[b + 6]
		if (glow[color] == true) ~= lit then
			continue
		end
		colors[color] = colors[color] or mesh:AddColor(data.Palette[color], 1)
		local corners: { [number]: number } = {}
		for f, face in FACES do
			if covered(boxes, owner, glow, b, face[1], face[2]) then
				continue
			end
			local quad = {}
			for k = 1, 4 do
				local bits = face[k + 2]
				if not corners[bits] then
					local at = Vector3.new(boxes[b] + (bits % 2) * boxes[b + 3], boxes[b + 1] + (bits // 2 % 2) * boxes[b + 4], boxes[b + 2] + (bits // 4) * boxes[b + 5])
					corners[bits] = mesh:AddVertex(at * SCALE)
					mesh:SetVertexBones(corners[bits], { list[owner[(b + 6) / 7]] })
					mesh:SetVertexBoneWeights(corners[bits], { 1 })
				end
				quad[k] = corners[bits]
			end
			for _, t in { { quad[1], quad[2], quad[3] }, { quad[1], quad[3], quad[4] } } do
				local id = mesh:AddTriangle(t[1], t[2], t[3])
				mesh:SetFaceNormals(id, { normals[f], normals[f], normals[f] })
				mesh:SetFaceColors(id, { colors[color], colors[color], colors[color] })
				faces += 1
			end
		end
	end
	if faces == 0 then
		mesh:Destroy()
		return nil
	end
	local center = mesh:GetCenter()
	-- Contenu figé : la mémoire réservée aux maillages modifiables est très limitée chez un client.
	local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
	mesh:Destroy()
	assert(result == Enum.CreateContentResult.Success, `{data.Name} : maillage refusé ({result})`)
	local part = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.Name = name
	part.Color = Color3.new(1, 1, 1) -- multiplie les couleurs du maillage
	part.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Anchored, part.Massless = true, true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.CFrame = CFrame.new(center) -- Roblox recentre le maillage sur sa boîte
	local made: { [string]: Bone } = {}
	for _, bone in bones do
		local joint = Instance.new("Bone")
		joint.Name = bone.Name
		local parent = bone.Parent and made[bone.Parent]
		local pivot = bone.Pivot * SCALE
		joint.CFrame = CFrame.new(if parent then pivot - (parent:GetAttribute("Pivot") :: Vector3) else pivot - center)
		joint:SetAttribute("Pivot", pivot)
		joint.Parent = parent or part
		made[bone.Name] = joint
	end
	for _, joint in made do
		joint:SetAttribute("Pivot", nil)
	end
	return part
end

-- `data` : données teintes d'une variante (IMP-170) ; par défaut celles de l'espèce.
function CreatureMesh.build(species: string, data: VoxelModel.VoxelData?): Model
	local data = data or (CreatureProps :: { [string]: VoxelModel.VoxelData })[species]
	local bones = assert(CreatureBones.get(species), `{species} : pas de squelette`)
	local owner = CreatureBones.assign(species, data.Boxes)
	local model = Instance.new("Model")
	model.Name = species
	for _, lit in { false, true } do
		local part = buildPart(if lit then "Glow" else "Body", data, bones, owner, lit)
		if part then
			part.Parent = model
		end
	end
	model.WorldPivot = CFrame.identity
	return model
end

return CreatureMesh
