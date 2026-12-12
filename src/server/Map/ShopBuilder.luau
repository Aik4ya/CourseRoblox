--!strict
-- Deux boutiques de part et d'autre de l'allée nord (IMP-004), dans Map.Shops. Voxel à studs depuis IMP-024
-- (art/blender/shop_props.py) ; seules les enseignes restent des pièces Roblox (texte en SurfaceGui).
-- Visuel uniquement : le cercle lumineux (Pad) devant chaque comptoir ouvre la boutique côté client (HubHud, IMP-215).
--   * Boutique 1 (ouest) : échoppe à auvent rayé, étagères de potions, poteaux sucre d'orge.
--   * Boutique 2 (est) : kiosque à toit pyramidal en tuiles violettes et dorées, gradins de gemmes, lanternes.
-- Repère local d'une boutique : origine au sol au centre, -Z = face comptoir tournée vers l'allée.
-- Les emplacements de présentation vides (Display, invisibles) sont nommés pour y poser des objets plus tard.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local VoxelModel = require(script.Parent.VoxelModel)

local makePart = PartUtil.makePart

local MODELS: { [string]: VoxelModel.VoxelData } = {
	ShopStall = require(script.Parent.VoxelProps.ShopStall),
	MarketKiosk = require(script.Parent.VoxelProps.MarketKiosk),
}

local ShopBuilder = {}

type ShopDef = typeof(MapConfig.Shops.Shop1)

local function buildSign(model: Instance, origin: CFrame, def: ShopDef)
	local cfg = MapConfig.Shops
	local cf = origin * CFrame.new(0, def.SignY, def.SignZ)
	local board = makePart({ Name = "SignBoard", Size = cfg.SignSize, CFrame = cf, Color = def.SignColor }, model)
	makePart({ Name = "SignTrim", Size = cfg.SignSize + Vector3.new(1, 0.8, -0.2), CFrame = cf * CFrame.new(0, 0, 0.5), Color = def.SignTrim }, model)

	local gui = Instance.new("SurfaceGui")
	gui.Name = "SignGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Active = false
	gui.Parent = board

	local label = Instance.new("TextLabel")
	label.Name = "Title"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	UI.worldText(label, 7) -- style Folk Stud (IMP-176)
	label.Text = def.Sign
	label.Parent = gui
end

-- Cercle lumineux : anneau néon sur l'allée, halo qui monte, étincelles et flèche qui tourne (HubAmbience).
local function buildPad(model: Instance, origin: CFrame, def: ShopDef)
	local cfg = MapConfig.Shops
	local floor = origin * CFrame.new(0, MapConfig.RunEntrance.AvenueTop, cfg.PadZ)
	local function disc(name: string, radius: number, height: number, color: Color3, material: Enum.Material): Part
		return makePart({ Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new(height, radius * 2, radius * 2), CFrame = floor * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = material, CanCollide = false, CastShadow = false }, model)
	end
	local pad = disc("Pad", cfg.PadRadius, 0.25, def.PadColor, Enum.Material.Neon)
	disc("PadInside", cfg.PadRadius - 0.8, 0.3, def.PadColor:Lerp(Color3.new(1, 1, 1), 0.65), Enum.Material.SmoothPlastic)
	disc("PadCore", cfg.PadRadius - 2.6, 0.35, def.PadColor, Enum.Material.Neon)

	for i = 1, 4 do -- halo en paliers, de plus en plus transparent
		local glow = disc("Halo", cfg.PadRadius - 0.1 * i, 1.4, def.PadColor, Enum.Material.Neon)
		glow.CFrame = floor * CFrame.new(0, 1.4 * i - 0.6, 0) * CFrame.Angles(0, 0, math.rad(90))
		glow.Transparency = 0.6 + 0.09 * i
	end
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "Sparks"
	sparks.Color = ColorSequence.new(def.PadColor:Lerp(Color3.new(1, 1, 1), 0.5))
	sparks.Size = NumberSequence.new(0.5, 0)
	sparks.Lifetime = NumberRange.new(1.2, 2)
	sparks.Speed = NumberRange.new(3, 5)
	sparks.Rate = 10
	sparks.EmissionDirection = Enum.NormalId.Right -- axe du cylindre : vers le haut
	sparks.LightEmission = 0.6
	sparks.Parent = pad

	local arrow = Instance.new("Model")
	arrow.Name = "Arrow"
	local at = floor * CFrame.new(0, 10, 0)
	for _, b in { { 4.6, 2.4, 3.6 }, { 2, 6.4, 1.6 }, { 0.4, 4.4, 1.6 }, { -1.2, 2.2, 1.6 } } do -- hauteur, largeur, épaisseur des étages
		makePart({ Name = "Step", Size = Vector3.new(b[2], b[3], 2), CFrame = at * CFrame.new(0, b[1], 0), Color = def.PadColor, Material = Enum.Material.Neon, CanCollide = false }, arrow)
	end
	arrow.WorldPivot = at
	arrow:SetAttribute("SpinSpeed", 1.5)
	arrow:SetAttribute("BobHeight", 0.6)
	CollectionService:AddTag(arrow, MapConfig.HubAmbience.Tag)
	arrow.Parent = model
end

local function buildShop(name: string, def: ShopDef, origin: CFrame, parent: Instance)
	local cfg = MapConfig.Shops
	local model = VoxelModel.build(MODELS[def.Model], 1, origin, parent)
	model.Name = name
	-- Trois emplacements de présentation sur le comptoir (dessus du plateau voxel à y = 5).
	for _, x in { -6, 0, 6 } do
		makePart({
			Name = "Display",
			Size = Vector3.new(2, 0.6, 2),
			CFrame = origin * CFrame.new(x, cfg.CounterTop + 0.3, cfg.CounterZ),
			Color = Color3.new(1, 1, 1),
			Transparency = 1,
			CanCollide = false,
		}, model)
	end
	buildSign(model, origin, def)
	buildPad(model, origin, def)
end

function ShopBuilder.build(map: Instance): Folder
	local cfg = MapConfig.Shops
	local folder = Instance.new("Folder")
	folder.Name = "Shops"
	local x = MapConfig.RunEntrance.AvenueWidth / 2 + cfg.Clearance + cfg.Depth / 2
	-- Ouest : comptoir tourné vers +X (l'allée). Est : vers -X.
	local west = Vector3.new(-x, 0, cfg.Z)
	local east = Vector3.new(x, 0, cfg.Z)
	buildShop("Shop1", cfg.Shop1, CFrame.lookAt(west, west + Vector3.xAxis), folder)
	buildShop("Shop2", cfg.Shop2, CFrame.lookAt(east, east - Vector3.xAxis), folder)
	folder.Parent = map
	return folder
end

return ShopBuilder
