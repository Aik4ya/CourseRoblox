--!strict
-- Deux boutiques de part et d'autre de l'allée nord (IMP-004), dans Map.Shops. Voxel à studs depuis IMP-024
-- (art/blender/shop_props.py) ; seules les enseignes restent des pièces Roblox (texte en SurfaceGui).
-- Visuel uniquement : aucun système de vente, aucune interaction.
--   * Boutique 1 (ouest) : échoppe à auvent rayé, étagères de potions, poteaux sucre d'orge.
--   * Boutique 2 (est) : kiosque à toit pyramidal en tuiles violettes et dorées, gradins de gemmes, lanternes.
-- Repère local d'une boutique : origine au sol au centre, -Z = face comptoir tournée vers l'allée.
-- Les emplacements de présentation vides (Display, invisibles) sont nommés pour y poser des objets plus tard.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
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
	label.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy) -- police des menus (IMP-082)
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Text = def.Sign
	label.Parent = gui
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
