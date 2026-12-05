--!strict
-- Deux boutiques de part et d'autre de l'allée nord (IMP-004), dans Map.Shops.
-- Visuel uniquement : aucun système de vente, aucune interaction.
--   * Boutique 1 (ouest) : échoppe à auvent rayé, comptoir et étagères.
--   * Boutique 2 (est) : kiosque à toit pointu en tuiles 2 tons, gradins de présentation, lanternes.
-- Repère local d'une boutique : origine au sol au centre, -Z = face comptoir tournée vers l'allée.
-- Les emplacements de présentation vides (Display) sont nommés pour y poser des objets plus tard.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)

local makePart = PartUtil.makePart

local ShopBuilder = {}

type Props = PartUtil.PartProps

local function part(model: Instance, origin: CFrame, name: string, size: Vector3, offset: CFrame, color: Color3, extra: { [string]: any }?): Part
	local props: Props = { Name = name, Size = size, CFrame = origin * offset, Color = color }
	if extra then
		for k, v in extra do
			(props :: any)[k] = v
		end
	end
	return makePart(props, model)
end

local function buildSign(model: Instance, origin: CFrame, text: string, y: number, z: number, color: Color3, accent: Color3)
	local cfg = MapConfig.Shops
	local board = part(model, origin, "SignBoard", Vector3.new(cfg.Width - 6, 3.6, 0.8), CFrame.new(0, y, z), color)
	part(model, origin, "SignTrim", Vector3.new(cfg.Width - 5, 4.4, 0.6), CFrame.new(0, y, z + 0.5), accent)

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
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Text = text
	label.Parent = gui
end

-- Socle à studs + comptoir (corps bois, bandeau coloré, plateau clair).
local function buildBase(model: Instance, origin: CFrame, accent: Color3)
	local cfg = MapConfig.Shops
	local W, D = cfg.Width, cfg.Depth
	part(model, origin, "Platform", Vector3.new(W + 2, 0.6, D + 2), CFrame.new(0, 0.3, 0), cfg.PlatformColor, { Studs = true })
	local cz = -D / 2 + 1.5
	part(model, origin, "Counter", Vector3.new(W - 2, 3.5, 2.5), CFrame.new(0, 0.6 + 1.75, cz), cfg.WoodColor)
	part(model, origin, "CounterBand", Vector3.new(W - 2, 1, 0.3), CFrame.new(0, 2.4, cz - 1.35), accent)
	part(model, origin, "CounterTop", Vector3.new(W - 1.4, 0.5, 3.1), CFrame.new(0, 4.35, cz), Color3.fromRGB(245, 225, 190))
	-- Trois emplacements de présentation sur le comptoir.
	for _, x in { -6, 0, 6 } do
		part(model, origin, "Display", Vector3.new(2, 0.6, 2), CFrame.new(x, 4.9, cz), Color3.new(1, 1, 1), { CanCollide = false })
	end
end

local function buildShop1(origin: CFrame, parent: Instance)
	local cfg = MapConfig.Shops
	local s = cfg.Shop1
	local W, D = cfg.Width, cfg.Depth
	local model = Instance.new("Model")
	model.Name = "Shop1"
	buildBase(model, origin, s.Accent)

	-- Mur du fond et étagères vides.
	part(model, origin, "BackWall", Vector3.new(W, 9, 1), CFrame.new(0, 0.6 + 4.5, D / 2 - 0.5), cfg.WoodColor)
	for i, y in { 3.5, 6.5 } do
		part(model, origin, "Shelf" .. i, Vector3.new(W - 3, 0.5, 2), CFrame.new(0, y, D / 2 - 2), Color3.fromRGB(245, 225, 190))
	end

	-- Poteaux.
	for _, x in { -W / 2 + 0.5, W / 2 - 0.5 } do
		part(model, origin, "Post", Vector3.new(1, 7.8, 1), CFrame.new(x, 0.6 + 3.9, -D / 2 + 0.5), s.Accent) -- sous l'auvent
	end

	-- Auvent rayé incliné vers l'avant, avec lambrequin.
	local stripes = 7
	local span = W + 2
	local stripeW = span / stripes
	local run = D + 2 -- du fond au bord avant (débord de 2)
	local drop = 2.5
	local slope = math.atan2(drop, run)
	local len = math.sqrt(run * run + drop * drop)
	local midZ = (D / 2) - run / 2
	for i = 0, stripes - 1 do
		local x = -span / 2 + (i + 0.5) * stripeW
		local color = if i % 2 == 0 then s.StripeA else s.StripeB
		part(model, origin, "Awning", Vector3.new(stripeW, 0.6, len), CFrame.new(x, 10 + 0.6 - drop / 2, midZ) * CFrame.Angles(-slope, 0, 0), color)
		part(model, origin, "Valance", Vector3.new(stripeW, 1.4, 0.3), CFrame.new(x, 10 + 0.6 - drop - 0.6, D / 2 - run), color, { CanCollide = false })
	end

	buildSign(model, origin, s.Sign, 12.6, D / 2 - 1, s.StripeA, s.Accent) -- posée sur le haut de l'auvent
	model.Parent = parent
end

local function buildShop2(origin: CFrame, parent: Instance)
	local cfg = MapConfig.Shops
	local s = cfg.Shop2
	local W, D = cfg.Width, cfg.Depth
	local model = Instance.new("Model")
	model.Name = "Shop2"
	buildBase(model, origin, s.Accent)

	-- Gradins de présentation vides au fond (3 marches).
	for i = 0, 2 do
		part(model, origin, "DisplayStep" .. (i + 1), Vector3.new(W - 4, 1.4, 2), CFrame.new(0, 0.6 + 0.7 + i * 1.4, D / 2 - 1.5 - (2 - i) * 2), if i % 2 == 0 then s.RoofB else s.Accent)
	end

	-- Poteaux épais dorés aux quatre coins.
	for _, x in { -W / 2 + 0.75, W / 2 - 0.75 } do
		for _, z in { -D / 2 + 0.75, D / 2 - 0.75 } do
			part(model, origin, "Post", Vector3.new(1.5, 9.4, 1.5), CFrame.new(x, 0.6 + 4.7, z), s.RoofB)
		end
	end

	-- Toit à deux pans (WedgeParts) en tuiles alternées, faîtage doré.
	local roofBase = 10
	local roofH = 4.5
	local halfDepth = (D + 3) / 2
	local tiles = 3
	local tileW = (W + 3) / tiles
	for side = 0, 1 do
		for t = 0, tiles - 1 do
			local wedge = Instance.new("WedgePart")
			wedge.Name = "Roof"
			wedge.Anchored = true
			wedge.CanTouch = false
			wedge.Material = Enum.Material.Plastic
			wedge.TopSurface = Enum.SurfaceType.Smooth
			wedge.BottomSurface = Enum.SurfaceType.Smooth
			wedge.Size = Vector3.new(tileW, roofH, halfDepth)
			wedge.Color = if (t + side) % 2 == 0 then s.RoofA else s.RoofB
			-- La face verticale d'un WedgePart est en +Z : le pan avant monte vers le centre ; le pan arrière est tourné de 180°.
			local x = -(W + 3) / 2 + (t + 0.5) * tileW
			local z = if side == 0 then -halfDepth / 2 else halfDepth / 2
			wedge.CFrame = origin * CFrame.new(x, roofBase + roofH / 2, z) * CFrame.Angles(0, if side == 0 then 0 else math.pi, 0)
			wedge.Parent = model
		end
	end
	part(model, origin, "Ridge", Vector3.new(W + 4, 0.8, 0.8), CFrame.new(0, roofBase + roofH + 0.2, 0), s.RoofB)

	-- Lanternes aux coins avant (néon, sans ombre).
	for _, x in { -W / 2 + 0.75, W / 2 - 0.75 } do
		part(model, origin, "Lantern", Vector3.new(1.2, 1.6, 1.2), CFrame.new(x, roofBase - 1.2, -D / 2 - 0.2), Color3.fromRGB(255, 220, 90), {
			Material = Enum.Material.Neon,
			CanCollide = false,
			CastShadow = false,
		})
	end

	buildSign(model, origin, s.Sign, roofBase + roofH + 2.6, 0, s.RoofA, s.RoofB)
	model.Parent = parent
end

function ShopBuilder.build(map: Instance): Folder
	local cfg = MapConfig.Shops
	local folder = Instance.new("Folder")
	folder.Name = "Shops"
	local x = MapConfig.RunEntrance.AvenueWidth / 2 + cfg.Clearance + cfg.Depth / 2
	-- Ouest : comptoir tourné vers +X (l'allée). Est : vers -X.
	local west = Vector3.new(-x, 0, cfg.Z)
	local east = Vector3.new(x, 0, cfg.Z)
	buildShop1(CFrame.lookAt(west, west + Vector3.xAxis), folder)
	buildShop2(CFrame.lookAt(east, east - Vector3.xAxis), folder)
	folder.Parent = map
	return folder
end

return ShopBuilder
