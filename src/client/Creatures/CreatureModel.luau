--!strict
-- Modèle 3D d'une créature (IMP-050, voxel en IMP-052), construit chez chaque client : copie du modèle fusionné
-- (CreatureTemplates), ou blocs de CreatureProps s'il n'est pas disponible.
-- Purement visuel : aucune collision, aucun contact, aucune masse. Pivot au sol, au centre, face vers -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local Toy = require(ReplicatedStorage.Shared.UI.Toy)
local CreatureProps = require(ReplicatedStorage.Shared.Creatures.CreatureProps)
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)
local CreatureTemplates = require(script.Parent.CreatureTemplates)
local CreatureVariants = require(script.Parent.CreatureVariants)
local SecretFx = require(script.Parent.SecretFx)

local CreatureModel = {}

-- Modèle de `height` studs de haut, pièces ancrées, pivot à l'origine. `variant` : apparence de la variante (IMP-170).
function CreatureModel.new(species: string, height: number, variant: string?): Model
	local data = CreatureVariants.data(species, variant)
	local template = if data == (CreatureProps :: any)[species] then CreatureTemplates.get(species) else CreatureTemplates.getTinted(`{species}:{variant}`, data)
	local model
	if template then
		model = template:Clone()
		model:ScaleTo(height / (template:GetAttribute("Height") :: number))
	else
		model = VoxelModel.build(data, height / data.Size.Y, CFrame.new(), Instance.new("Folder"), { CanCollide = false })
		model.Parent = nil
	end
	CreatureVariants.apply(model, variant, height)
	if CreatureConfig.Species[species].Rarity == "Secret" then
		SecretFx.attach(model, species, height)
	end
	return model
end

-- Back : hauteur du dos, où une autre créature peut se poser (IMP-136).
type Extents = { Width: number, Depth: number, Bottom: number, Back: number }
local extentsCache: { [string]: Extents } = {}
local BACK_WINDOW, BACK_CELLS = 0.3, 8 -- part de la hauteur autour du centre, cases par côté
local BACK_MIN = 0.72 -- au moins cette part de la créature reste visible sous la suivante

-- Hauteur médiane du dessus autour du centre : ni les cornes ni les ailes dressées ne comptent.
local function backOf(data: VoxelModel.VoxelData): number
	local tops = {}
	local step = 2 * BACK_WINDOW * data.Size.Y / BACK_CELLS
	for i = 0, BACK_CELLS ^ 2 - 1 do
		local x = (i % BACK_CELLS + 0.5 - BACK_CELLS / 2) * step
		local z = (i // BACK_CELLS + 0.5 - BACK_CELLS / 2) * step
		local top = 0
		for b = 1, #data.Boxes, 7 do
			if x >= data.Boxes[b] and x <= data.Boxes[b] + data.Boxes[b + 3] and z >= data.Boxes[b + 2] and z <= data.Boxes[b + 2] + data.Boxes[b + 5] then
				top = math.max(top, data.Boxes[b + 1] + data.Boxes[b + 4])
			end
		end
		table.insert(tops, top)
	end
	table.sort(tops)
	return tops[#tops // 2] / data.Size.Y
end

-- Largeur du modèle et vide sous ses pieds (la Graine errante flotte), pour 1 stud de haut. Calculés depuis les
-- blocs : la position d'une pièce fusionnée est celle de son premier bloc, GetBoundingBox serait décalé.
function CreatureModel.extents(species: string): Extents
	local cached = extentsCache[species]
	if cached then
		return cached
	end
	local data = (CreatureProps :: { [string]: VoxelModel.VoxelData })[species]
	local side, bottom, front, back = 0, math.huge, math.huge, -math.huge
	for b = 1, #data.Boxes, 7 do
		side = math.max(side, -data.Boxes[b], data.Boxes[b] + data.Boxes[b + 3])
		bottom = math.min(bottom, data.Boxes[b + 1])
		front, back = math.min(front, data.Boxes[b + 2]), math.max(back, data.Boxes[b + 2] + data.Boxes[b + 5])
	end
	local extents = { Width = side * 2 / data.Size.Y, Depth = (back - front) / data.Size.Y, Bottom = bottom / data.Size.Y, Back = 0 }
	extents.Back = math.max(extents.Bottom + BACK_MIN * (1 - extents.Bottom), backOf(data))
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
	local existing = model:FindFirstChildWhichIsA("Highlight") -- reflet d'une variante Rainbow : le même sert au contour
	local highlight = existing or Instance.new("Highlight")
	if not existing then
		highlight.FillTransparency = 1
	end
	highlight.OutlineColor = CreatureConfig.Rarities[CreatureConfig.Species[species].Rarity].Color
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Adornee = model
	highlight.Parent = model
end

-- Étiquette au-dessus du modèle, accrochée au sommet réel (la position d'une pièce fusionnée est celle de son
-- premier bloc). IMP-169 : nom en couleur de rareté, puis « Rareté — Taille — Variante » (chacune à sa couleur), puis
-- le nombre de rareté en grand (« 1 IN 265K », CreatureConfig.shownOdds). Dans l'enclos, le revenu suit. `compact` :
-- tout sauf le nom masqué au départ (enclos, IMP-082), à montrer avec CreatureModel.showDetail. Style Folk Stud.
local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local function line(parent: Instance, name: string, text: string, height: number, order: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, height)
	l.LayoutOrder = order
	l.FontFace = FONT
	l.TextScaled = true
	l.RichText = true
	l.TextColor3 = color
	l.Text = text
	local stroke = Instance.new("UIStroke")
	stroke.Name = "UIStroke"
	stroke.Thickness = 2
	stroke.LineJoinMode = Enum.LineJoinMode.Bevel
	stroke.Parent = l
	l.Parent = parent
	return l
end

local function hex(color: Color3): string
	return "#" .. color:ToHex()
end

-- Couleurs des tailles sur l'étiquette (le système des tailles n'en a pas).
local SIZE_COLORS = { Color3.fromRGB(120, 220, 255), Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 140, 60) }

-- Texte « 1 IN 265K » d'une créature (course, enclos, menus).
function CreatureModel.oddsText(c: CreatureConfig.Carried): string
	local odds = c.Odds or CreatureConfig.defaultOdds(c.Species, c.Size, c.Variant)
	return `1 IN {CreatureConfig.formatOdds(CreatureConfig.shownOdds(c.Species, odds))}`
end

-- « Rareté — Taille — Variante », chacune à sa couleur (texte enrichi).
function CreatureModel.traitsText(c: CreatureConfig.Carried): string
	local rarity = CreatureConfig.Rarities[CreatureConfig.Species[c.Species].Rarity]
	local variant = CreatureConfig.variant(c.Variant)
	local size = CreatureConfig.Sizes[c.Size]
	return `<font color="{hex(rarity.Color)}">{Toy.upper(rarity.Name)}</font> — <font color="{hex(SIZE_COLORS[c.Size] or Color3.new(1, 1, 1))}">{string.upper(size.Name)}</font> — <font color="{hex(variant.Color)}">{string.upper(variant.Name)}</font>`
end

function CreatureModel.label(model: Model, c: CreatureConfig.Carried, height: number, maxDistance: number, compact: boolean?): BillboardGui?
	local def = CreatureConfig.Species[c.Species]
	local rarity = CreatureConfig.Rarities[def.Rarity]
	local body = model:FindFirstChildWhichIsA("BasePart")
	if not body then
		return nil
	end
	local top = Instance.new("Attachment")
	top.Name = "LabelTop"
	top.CFrame = body.CFrame:ToObjectSpace(model:GetPivot() * CFrame.new(0, height, 0))
	top.Parent = body
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromScale(11, if compact then 4.6 else 4)
	gui.SizeOffset = Vector2.new(0, 0.5) -- le bas du texte reste au-dessus de la tête
	gui.StudsOffsetWorldSpace = Vector3.new(0, 0.4, 0)
	gui.MaxDistance = maxDistance
	gui.Adornee = top
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.VerticalAlignment = Enum.VerticalAlignment.Bottom
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Parent = gui
	local detail = Instance.new("Frame")
	detail.Name = "Detail"
	detail.BackgroundTransparency = 1
	detail.Size = UDim2.fromScale(1, 0.72)
	detail.LayoutOrder = 2
	local inner = Instance.new("UIListLayout")
	inner.SortOrder = Enum.SortOrder.LayoutOrder
	inner.VerticalAlignment = Enum.VerticalAlignment.Bottom
	inner.HorizontalAlignment = Enum.HorizontalAlignment.Center
	inner.Parent = detail
	line(gui, "Name", def.Name, 0.28, 1, rarity.Color)
	line(detail, "Traits", CreatureModel.traitsText(c), if compact then 0.24 else 0.3, 1, Color3.new(1, 1, 1))
	line(detail, "Odds", CreatureModel.oddsText(c), if compact then 0.48 else 0.7, 2, Color3.new(1, 1, 1))
	if compact then
		local income = string.gsub(string.format("%g", CreatureConfig.income(c.Species, c.Size, c.Variant)), "%.", ",")
		line(detail, "Income", `{income} pièces/min`, 0.28, 3, Color3.fromRGB(255, 214, 60))
	end
	detail.Visible = not compact
	detail.Parent = gui
	gui.Parent = model
	return gui
end

function CreatureModel.showDetail(gui: BillboardGui?, on: boolean)
	local detail = gui and gui:FindFirstChild("Detail")
	if detail then
		(detail :: GuiObject).Visible = on
	end
end

return CreatureModel
