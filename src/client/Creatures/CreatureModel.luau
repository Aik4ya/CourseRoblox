--!strict
-- Modèle 3D d'une créature (IMP-050), construit chez chaque client. Seul endroit à changer pour brancher
-- les modèles définitifs : PROVISOIRE, un corps en blocs aux couleurs de l'espèce avec deux yeux.
-- Purement visuel : aucune collision, aucun contact, aucune masse. Pivot au sol, au centre, face vers -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)

local CreatureModel = {}

local function block(model: Model, size: Vector3, at: Vector3, color: Color3, material: Enum.Material): BasePart
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = CFrame.new(at)
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.Massless = true
	p.Parent = model
	return p
end

-- Modèle de `height` studs de haut, pièces ancrées.
function CreatureModel.new(species: string, height: number): Model
	local def = CreatureConfig.Species[species]
	local rarity = CreatureConfig.Rarities[def.Rarity]
	local model = Instance.new("Model")
	model.Name = species
	local h = height
	block(model, Vector3.new(0.7, 0.8, 0.6) * h, Vector3.new(0, 0.4 * h, 0), def.Color, Enum.Material.SmoothPlastic)
	block(model, Vector3.new(0.4, 0.2, 0.35) * h, Vector3.new(0, 0.9 * h, 0), rarity.Color, Enum.Material.SmoothPlastic)
	for _, side in { -1, 1 } do
		block(model, Vector3.new(0.12, 0.16, 0.04) * h, Vector3.new(side * 0.16 * h, 0.52 * h, -0.31 * h), def.Eyes, Enum.Material.Neon)
	end
	model.WorldPivot = CFrame.new()
	return model
end

-- Hauteur réelle d'un exemplaire, sur le parcours et dans l'enclos.
function CreatureModel.heightOf(species: string, size: number): number
	return CreatureConfig.Species[species].Height * CreatureConfig.Sizes[size].Scale
end

-- Nom, taille et rareté au-dessus du modèle (provisoire).
function CreatureModel.label(model: Model, species: string, size: number, height: number, maxDistance: number)
	local def = CreatureConfig.Species[species]
	local rarity = CreatureConfig.Rarities[def.Rarity]
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(9, 2.2)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height * 0.6 + 1.6, 0)
	gui.MaxDistance = maxDistance
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = rarity.Color
	text.TextStrokeTransparency = 0
	text.Text = `{def.Name}\n{rarity.Name} · {CreatureConfig.Sizes[size].Name}`
	text.Parent = gui
	gui.Parent = model:FindFirstChildWhichIsA("BasePart")
end

return CreatureModel
