--!strict
-- Briques d'interface communes aux fenêtres de créatures (sanctuaire IMP-051, Bestiaire IMP-153) :
-- couleur Folk de chaque rareté, et vignette 3D d'une créature (modèle fusionné, immobile).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local CreatureModel = require(script.Parent.CreatureModel)

local CreatureViews = {}

-- Couleur Folk de chaque rareté (toujours vive).
CreatureViews.RARITY = {
	Common = UI.COLOR.green,
	Uncommon = UI.COLOR.sky,
	Rare = UI.COLOR.blue,
	Epic = UI.COLOR.purple,
	Legendary = UI.COLOR.gold,
	Secret = UI.COLOR.pink, -- nébuleuse rose et violette
} :: { [string]: { Color3 } }

-- Caméra qui cadre la créature de `species` (hauteur `h`) : `dir` part de la créature vers la caméra, `margin` ≥ 1.
function CreatureViews.camera(species: string, h: number, dir: Vector3, margin: number): Camera
	-- GetBoundingBox est décalé sur les pièces fusionnées, d'où CreatureModel.extents.
	local extents = CreatureModel.extents(species)
	local span = math.max(h, extents.Width * h, extents.Depth * h * 0.6) -- une créature très longue (Tuilangolin) tient aussi
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local target = Vector3.new(0, h * (0.5 + extents.Bottom), 0)
	local dist = (span / 2) / math.tan(math.rad(camera.FieldOfView / 2)) * margin
	camera.CFrame = CFrame.lookAt(target + dir.Unit * dist, target)
	return camera
end

-- Créature en 3D dans une vignette (vue de trois quarts, face à la caméra). `silhouette` : toute noire. `variant` :
-- apparence d'une variante (IMP-171 ; ni lumière ni particules dans une vignette, seulement couleurs et matériau).
function CreatureViews.preview(parent: Instance, species: string, x: number, y: number, size: number, z: number, silhouette: boolean?, variant: string?): ViewportFrame
	local vp = UI.new("ViewportFrame", {
		Name = "Preview", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), ZIndex = z,
		Ambient = Color3.fromRGB(200, 200, 200), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-1, -1, 1),
		ImageColor3 = if silhouette then Color3.new(0, 0, 0) else Color3.new(1, 1, 1),
	}, parent)
	local h = 4
	local model = CreatureModel.new(species, h, variant)
	model.Parent = vp
	-- Cadrage serré : la plus grande dimension remplit environ 85 % de la vignette.
	local camera = CreatureViews.camera(species, h, Vector3.new(1.4, 0.6, -2.6), 1.15)
	camera.Parent = vp
	vp.CurrentCamera = camera
	return vp
end

return CreatureViews
