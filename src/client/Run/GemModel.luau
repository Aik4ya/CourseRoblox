--!strict
-- Diamant violet cubique (IMP-075) : modèle du parcours et icône de l'interface, faits des mêmes blocs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(ReplicatedStorage.Shared.UI.FolkStud)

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

local function view(parent: Instance, name: string, x: number, y: number, size: number, z: number): ViewportFrame
	local v = UI.new("ViewportFrame", {
		Name = name, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(size, size), ZIndex = z, Ambient = Color3.new(1, 1, 1), LightColor = Color3.new(0, 0, 0),
	}, parent)
	GemModel.new().Parent = v
	local camera = Instance.new("Camera")
	camera.FieldOfView = 5
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 0, 36), Vector3.zero)
	camera.Parent = v
	v.CurrentCamera = camera
	return v
end

-- Icône centrée en (cx, cy), construite comme UI.sticker : copies noires décalées (contour et ombre) sous le diamant.
function GemModel.icon(parent: Instance, name: string, cx: number, cy: number, size: number, z: number): Frame
	local holder = UI.new("Frame", { Name = name, BackgroundTransparency = 1, Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(0, 0), ZIndex = z }, parent)
	for _, d in { { 0, 6, 0.5 }, { -3, 0 }, { 3, 0 }, { 0, -3 }, { 0, 3 } } do
		local ink = view(holder, "Ink", d[1], d[2], size, z)
		ink.ImageColor3 = Color3.new(0, 0, 0)
		ink.ImageTransparency = d[3] or 0
	end
	view(holder, "Art", 0, 0, size, z)
	return holder
end

return GemModel
