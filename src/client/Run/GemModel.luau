--!strict
-- Diamant violet cubique (IMP-075) : modèle du parcours. Icône de l'interface : image du pack FOLK (IMP-081).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)

local GemModel = {}

-- Étages de haut en bas : largeur, hauteur du centre, couleur.
local STEP = 0.5
local LAYERS = {
	{ 1.5, 1, Color3.fromRGB(236, 196, 255) },
	{ 2.5, 0.5, Color3.fromRGB(205, 125, 255) },
	{ 2, 0, Color3.fromRGB(176, 84, 246) },
	{ 1.3, -0.5, Color3.fromRGB(148, 58, 222) },
	{ 0.6, -1, Color3.fromRGB(120, 40, 190) },
}

local function block(model: Model, size: Vector3, at: Vector3, color: Color3)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.Color = color
	p.Position = at
	p.Parent = model
end

-- Centre du diamant à l'origine du modèle.
function GemModel.new(): Model
	local model = Instance.new("Model")
	model.Name = "Gem"
	for _, l in LAYERS do
		block(model, Vector3.new(l[1], STEP, l[1]), Vector3.new(0, l[2], 0), l[3])
	end
	model.WorldPivot = CFrame.new()
	return model
end

-- Icône de l'interface (IMP-081) : gemme violette du pack FOLK, contour et ombre de UI.sticker, centrée en (cx, cy).
function GemModel.icon(parent: Instance, name: string, cx: number, cy: number, size: number, z: number): Frame
	return UI.sticker(parent, name, Assets.Gem, cx, cy, size, z)
end

return GemModel
