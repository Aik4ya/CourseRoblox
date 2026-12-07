--!strict
-- Fusionne une fois, au démarrage du serveur, les blocs de chaque créature (IMP-052) : un corps et une lueur au
-- lieu d'une quarantaine de pièces. Les clients clonent ces modèles (CreatureModel). Si une fusion échoue,
-- les clients construisent la créature en blocs.

local GeometryService = game:GetService("GeometryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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

function CreatureTemplates.start()
	local folder = Instance.new("Folder")
	folder.Name = "CreatureTemplates"
	folder.Parent = ReplicatedStorage
	for name, data in CreatureProps :: { [string]: VoxelModel.VoxelData } do
		task.spawn(function()
			local ok, result = pcall(build, data)
			if ok then
				result:SetAttribute("Height", data.Size.Y * SCALE)
				result.Parent = folder
			else
				warn(`[CreatureTemplates] {name} : {result}`)
			end
		end)
	end
end

return CreatureTemplates
