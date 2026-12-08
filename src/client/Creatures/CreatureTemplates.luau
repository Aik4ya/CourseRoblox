--!strict
-- Fusionne une fois, à l'arrivée du joueur, les blocs de chaque créature (IMP-052) : un corps et une lueur au lieu de
-- centaines de pièces. CreatureModel clone ces modèles. Si une fusion échoue, la créature est construite en blocs.
-- Chez chaque client depuis IMP-109 : fusionnée par le serveur, la forme n'arrivait parfois jamais (créature invisible).

local GeometryService = game:GetService("GeometryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local CreatureProps = require(ReplicatedStorage.Shared.Creatures.CreatureProps)
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)

local CreatureTemplates = {}

local SCALE = 0.25 -- studs par brique

local function merge(parts: { BasePart }, name: string, material: Enum.Material): BasePart
	local first = table.remove(parts, 1) :: BasePart
	local result = GeometryService:UnionAsync(first, parts, {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Automatic,
		SplitApart = false,
	})
	local part = result[1] :: PartOperation
	part.Name = name
	part.Material = material
	part.UsePartColor = false -- garde la couleur de chaque bloc
	part.Anchored, part.Massless = true, true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	return part
end

local function build(data: VoxelModel.VoxelData): Model
	local source = VoxelModel.build(data, SCALE, CFrame.new(), Instance.new("Folder"), { CanCollide = false })
	local body, glow = {}, {}
	for _, p in source:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(if p.Material == Enum.Material.Neon then glow else body, p)
		end
	end
	local model = Instance.new("Model")
	model.Name = data.Name
	merge(body, "Body", Enum.Material.SmoothPlastic).Parent = model
	merge(glow, "Glow", Enum.Material.Neon).Parent = model
	model.WorldPivot = CFrame.new()
	return model
end

local settled: { [string]: Model | false } = {} -- false : fusion ratée

-- Modèle fusionné, ou nil : créature à construire en blocs.
function CreatureTemplates.get(species: string): Model?
	return settled[species] or nil
end

-- Fusion terminée, réussie ou non.
function CreatureTemplates.isSettled(species: string): boolean
	return settled[species] ~= nil
end

-- Une créature à la fois, dans l'ordre des zones, pour étaler le travail.
function CreatureTemplates.start()
	local order = {}
	for species in CreatureConfig.Species do
		table.insert(order, species)
	end
	table.sort(order, function(a: string, b: string): boolean
		local za, zb = CreatureConfig.Species[a].Zone, CreatureConfig.Species[b].Zone
		return if za == zb then a < b else za < zb
	end)
	task.spawn(function()
		for _, species in order do
			local data = (CreatureProps :: { [string]: VoxelModel.VoxelData })[species]
			local ok, result = pcall(build, data)
			if ok then
				result:SetAttribute("Height", data.Size.Y * SCALE)
				settled[species] = result
			else
				settled[species] = false
				warn(`[CreatureTemplates] {species} : {result}`)
			end
		end
	end)
end

return CreatureTemplates
