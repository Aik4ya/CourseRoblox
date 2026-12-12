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
CreatureTemplates.Scale = SCALE
CreatureTemplates.First = "HollowGuardian" -- guide du tutoriel (IMP-219) : il doit être prêt dès l'arrivée

local function merge(parts: { BasePart }, name: string, material: Enum.Material): BasePart
	local first = table.remove(parts, 1) :: BasePart
	local part = first
	if #parts > 0 then
		local union = GeometryService:UnionAsync(first, parts, {
			CollisionFidelity = Enum.CollisionFidelity.Box,
			RenderFidelity = Enum.RenderFidelity.Automatic,
			SplitApart = false,
		})[1] :: PartOperation
		union.UsePartColor = false -- garde la couleur de chaque bloc
		part = union
	end
	part.Name = name
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Smooth -- bloc seul : sans les studs de VoxelModel
	part.Anchored, part.Massless = true, true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	return part
end

-- Corps (Body) et lueur (Glow) fusionnés. Un modèle sans bloc de l'une des deux sortes n'a pas la pièce correspondante.
function CreatureTemplates.fuse(data: VoxelModel.VoxelData): Model
	local source = VoxelModel.build(data, SCALE, CFrame.new(), Instance.new("Folder"), { CanCollide = false })
	local body, glow = {}, {}
	for _, p in source:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(if p.Material == Enum.Material.Neon then glow else body, p)
		end
	end
	local model = Instance.new("Model")
	model.Name = data.Name
	if #body > 0 then
		merge(body, "Body", Enum.Material.SmoothPlastic).Parent = model
	end
	if #glow > 0 then
		merge(glow, "Glow", Enum.Material.Neon).Parent = model
	end
	model.WorldPivot = CFrame.new()
	return model
end

local settled: { [string]: Model | false } = {} -- false : fusion ratée

-- Modèle fusionné, ou nil : créature à construire en blocs.
function CreatureTemplates.get(species: string): Model?
	return settled[species] or nil
end

-- Variantes teintées (IMP-170) : fusionnées à la première demande, une à la fois. nil tant que ce n'est pas prêt
-- (l'appelant construit alors la créature en blocs, avec les mêmes données).
local tinted: { [string]: Model | false } = {}
local tintQueue: { { Key: string, Data: VoxelModel.VoxelData } } = {}
local tintRunning = false

function CreatureTemplates.getTinted(key: string, data: VoxelModel.VoxelData): Model?
	local done = tinted[key]
	if done ~= nil then
		return done or nil
	end
	tinted[key] = false -- en cours (ou raté) : jamais demandée deux fois
	table.insert(tintQueue, { Key = key, Data = data })
	if not tintRunning then
		tintRunning = true
		task.spawn(function()
			while #tintQueue > 0 do
				local job = table.remove(tintQueue, 1) :: { Key: string, Data: VoxelModel.VoxelData }
				local ok, result = pcall(CreatureTemplates.fuse, job.Data)
				if ok then
					result:SetAttribute("Height", job.Data.Size.Y * SCALE)
					tinted[job.Key] = result
				else
					warn(`[CreatureTemplates] {job.Key} : {result}`)
				end
			end
			tintRunning = false
		end)
	end
	return nil
end

-- Fusion terminée, réussie ou non.
function CreatureTemplates.isSettled(species: string): boolean
	return settled[species] ~= nil
end

-- Ordre de préparation : le guide, puis les zones dans l'ordre.
function CreatureTemplates.order(): { string }
	local order = {}
	for species in CreatureConfig.Species do
		table.insert(order, species)
	end
	table.sort(order, function(a: string, b: string): boolean
		if a == CreatureTemplates.First or b == CreatureTemplates.First then
			return a == CreatureTemplates.First and b ~= a
		end
		local za, zb = CreatureConfig.Species[a].Zone, CreatureConfig.Species[b].Zone
		return if za == zb then a < b else za < zb
	end)
	return order
end

-- Une créature à la fois, pour étaler le travail.
function CreatureTemplates.start()
	task.spawn(function()
		for _, species in CreatureTemplates.order() do
			local data = (CreatureProps :: { [string]: VoxelModel.VoxelData })[species]
			local ok, result = pcall(CreatureTemplates.fuse, data)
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
