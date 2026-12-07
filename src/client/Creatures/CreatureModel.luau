--!strict
-- Modèle 3D d'une créature (IMP-050, voxel en IMP-052), construit chez chaque client : copie du modèle fusionné
-- par le serveur (CreatureTemplates), ou blocs de CreatureProps s'il n'est pas disponible.
-- Purement visuel : aucune collision, aucun contact, aucune masse. Pivot au sol, au centre, face vers -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local CreatureProps = require(ReplicatedStorage.Shared.Creatures.CreatureProps)
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)

local CreatureModel = {}

-- Modèle de `height` studs de haut, pièces ancrées, pivot à l'origine.
function CreatureModel.new(species: string, height: number): Model
	local templates = ReplicatedStorage:FindFirstChild("CreatureTemplates")
	local template = templates and templates:FindFirstChild(species)
	if template and template:IsA("Model") and template:FindFirstChild("Body") and template:FindFirstChild("Glow") then
		local model = template:Clone()
		model:ScaleTo(height / (template:GetAttribute("Height") :: number))
		return model
	end
	local data = (CreatureProps :: { [string]: VoxelModel.VoxelData })[species]
	local model = VoxelModel.build(data, height / data.Size.Y, CFrame.new(), Instance.new("Folder"), { CanCollide = false })
	model.Parent = nil
	return model
end

local extentsCache: { [string]: { Width: number, Bottom: number } } = {}

-- Largeur du modèle et vide sous ses pieds (la Graine errante flotte), pour 1 stud de haut. Calculés depuis les
-- blocs : la position d'une pièce fusionnée est celle de son premier bloc, GetBoundingBox serait décalé.
function CreatureModel.extents(species: string): { Width: number, Bottom: number }
	local cached = extentsCache[species]
	if cached then
		return cached
	end
	local data = (CreatureProps :: { [string]: VoxelModel.VoxelData })[species]
	local side, bottom = 0, math.huge
	for b = 1, #data.Boxes, 7 do
		side = math.max(side, -data.Boxes[b], data.Boxes[b] + data.Boxes[b + 3])
		bottom = math.min(bottom, data.Boxes[b + 1])
	end
	local extents = { Width = side * 2 / data.Size.Y, Bottom = bottom / data.Size.Y }
	extentsCache[species] = extents
	return extents
end

-- Hauteur réelle d'un exemplaire, sur le parcours et dans l'enclos.
function CreatureModel.heightOf(species: string, size: number): number
	return CreatureConfig.Species[species].Height * CreatureConfig.Sizes[size].Scale
end

-- Contour à la couleur de la rareté, caché par les obstacles. Réservé aux créatures du parcours (peu nombreuses) :
-- un Highlight coûte cher, il n'y en a ni dans l'enclos ni dans la pile.
function CreatureModel.outline(model: Model, species: string)
	local highlight = Instance.new("Highlight")
	highlight.FillTransparency = 1
	highlight.OutlineColor = CreatureConfig.Rarities[CreatureConfig.Species[species].Rarity].Color
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Adornee = model
	highlight.Parent = model
end

-- Nom, rareté, taille et revenu au-dessus du modèle (provisoire). Accroché au sommet réel : la position d'une
-- pièce fusionnée est celle de son premier bloc. `minPixels` : taille ajoutée à l'écran, pour rester lisible de loin.
function CreatureModel.label(model: Model, species: string, size: number, height: number, maxDistance: number, minPixels: Vector2?)
	local def = CreatureConfig.Species[species]
	local rarity = CreatureConfig.Rarities[def.Rarity]
	local body = model:FindFirstChildWhichIsA("BasePart")
	if not body then
		return
	end
	local top = Instance.new("Attachment")
	top.Name = "LabelTop"
	top.CFrame = body.CFrame:ToObjectSpace(model:GetPivot() * CFrame.new(0, height, 0))
	top.Parent = body
	local gui = Instance.new("BillboardGui")
	local pixels = minPixels or Vector2.zero
	gui.Size = UDim2.new(9, pixels.X, 3.3, pixels.Y)
	gui.SizeOffset = Vector2.new(0, 0.5) -- le bas du texte reste au-dessus de la tête
	gui.StudsOffsetWorldSpace = Vector3.new(0, 0.4, 0)
	gui.MaxDistance = maxDistance
	gui.Adornee = top
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.RichText = true
	text.TextColor3 = rarity.Color
	text.TextStrokeTransparency = 0
	local income = string.gsub(string.format("%g", CreatureConfig.income(species, size)), "%.", ",")
	text.Text = `{def.Name}\n{rarity.Name} · {CreatureConfig.Sizes[size].Name}\n<font color="#FFD63C">+{income} pièces/min</font>`
	text.Parent = gui
	gui.Parent = model
end

return CreatureModel
