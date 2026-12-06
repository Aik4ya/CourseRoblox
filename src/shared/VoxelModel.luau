--!strict
-- Construit un modèle voxel (données générées dans VoxelProps/ par art/blender/voxel_to_luau.py) en blocs Roblox
-- à studs (IMP-020). Pas de mesh importé : tout reste dans Git et se régénère depuis les scripts Blender.
-- Partagé client / serveur depuis IMP-034 : le hub (serveur) et la course (client) construisent leurs props voxel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartUtil = require(ReplicatedStorage.Shared.PartUtil)

export type VoxelData = {
	Name: string,
	Size: Vector3,
	Palette: { Color3 },
	Glow: { number },
	Boxes: { number },
}

export type Options = {
	CanCollide: boolean?, -- défaut true (les blocs lumineux n'ont jamais de collision)
	CastShadow: boolean?, -- défaut false : petits blocs, ombres coûteuses
	Accent: Color3?, -- remplace la couleur ACCENT (magenta) des données : couleur du terrain, de l'amélioration…
}

local VoxelModel = {}

local ACCENT = Color3.fromRGB(255, 0, 255) -- couleur réservée dans les scripts Blender (plot_props.py)

-- Les blocs lumineux (Neon) vont dans un sous-modèle « Glow » : on peut les animer ou les éclairer à part.
-- pivot = bas du modèle, au centre ; l'avant du modèle (-Z) suit le LookVector du pivot.
function VoxelModel.build(data: VoxelData, scale: number, pivot: CFrame, parent: Instance, options: Options?): Model
	local opts: Options = options or {}
	local canCollide = if opts.CanCollide == nil then true else opts.CanCollide
	local castShadow = opts.CastShadow == true

	local glowIndex: { [number]: boolean } = {}
	for _, i in data.Glow do
		glowIndex[i] = true
	end

	local model = Instance.new("Model")
	model.Name = data.Name
	local glow: Model? = nil

	local boxes = data.Boxes
	assert(#boxes % 7 == 0, `VoxelModel {data.Name} : données incomplètes`)
	for b = 1, #boxes, 7 do
		local x0, y0, z0 = boxes[b], boxes[b + 1], boxes[b + 2]
		local sx, sy, sz = boxes[b + 3], boxes[b + 4], boxes[b + 5]
		local colorIndex = boxes[b + 6]
		local color = data.Palette[colorIndex]
		assert(color, `VoxelModel {data.Name} : couleur {colorIndex} absente`)
		if color == ACCENT then
			color = opts.Accent or color
		end
		local cframe = pivot * CFrame.new((x0 + sx / 2) * scale, (y0 + sy / 2) * scale, (z0 + sz / 2) * scale)
		local size = Vector3.new(sx, sy, sz) * scale
		if glowIndex[colorIndex] then
			if not glow then
				local g = Instance.new("Model")
				g.Name = "Glow"
				g.Parent = model
				glow = g
			end
			local part = PartUtil.makeDecor({
				Name = "Glow",
				Size = size,
				CFrame = cframe,
				Color = color,
				Material = Enum.Material.Neon,
			}, glow :: Model)
			part.CastShadow = false
		else
			local part = PartUtil.makePart({
				Name = "Brick",
				Size = size,
				CFrame = cframe,
				Color = color,
				Studs = true,
				CanCollide = canCollide,
				CastShadow = castShadow,
			}, model)
			if not canCollide then
				part.CanQuery = false
			end
		end
	end
	model.WorldPivot = pivot
	if glow then
		glow.WorldPivot = pivot -- axe vertical du modèle : le cristal du totem tourne autour
	end
	model.Parent = parent
	return model
end

return VoxelModel
