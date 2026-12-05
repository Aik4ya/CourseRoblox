--!strict
-- Couloir vers la forêt enchantée (IMP-003), dans Map.ForestGate.
-- Prolonge l'allée au-delà du portail, hors de l'île : sol à studs entre deux murs en damier terracotta
-- coiffés d'herbe, une arche « FORÊT ENCHANTÉE », puis une lisière d'arbres qui ferme le couloir
-- en attendant le parcours (étape 3). L'île elle-même reste ouverte.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PartUtil = require(script.Parent.PartUtil)
local VegetationBuilder = require(script.Parent.VegetationBuilder)

local makePart = PartUtil.makePart

local ForestGateBuilder = {}

local function buildWall(side: number, cfg: typeof(MapConfig.ForestGate), parent: Instance)
	local cliff = MapConfig.Cliff
	local x = side * (MapConfig.RunEntrance.AvenueWidth / 2 + cfg.WallThickness / 2)
	local endZ = cfg.StartZ - cfg.Length
	local midZ = (cfg.StartZ + endZ) / 2
	local visibleBottom = cfg.WallHeight - 2 * cfg.CheckRowHeight

	-- Pied du mur, sous l'eau, d'un seul bloc.
	makePart({
		Name = "WallBase",
		Size = Vector3.new(cfg.WallThickness, visibleBottom - cfg.BaseY, cfg.Length),
		CFrame = CFrame.new(x, (cfg.BaseY + visibleBottom) / 2, midZ),
		Color = cliff.ColorB,
	}, parent)

	-- Deux rangées de damier visibles.
	local count = math.floor(cfg.Length / cfg.CheckLength)
	for i = 0, count - 1 do
		for row = 0, 1 do
			local z = cfg.StartZ - (i + 0.5) * cfg.CheckLength
			makePart({
				Name = "WallBlock",
				Size = Vector3.new(cfg.WallThickness, cfg.CheckRowHeight, cfg.CheckLength),
				CFrame = CFrame.new(x, visibleBottom + (row + 0.5) * cfg.CheckRowHeight, z),
				Color = if (i + row) % 2 == 0 then cliff.ColorA else cliff.ColorB,
			}, parent)
		end
	end

	-- Couronne d'herbe à studs, un peu plus large que le mur.
	makePart({
		Name = "WallCap",
		Size = Vector3.new(cfg.WallThickness + 1, 2, cfg.Length),
		CFrame = CFrame.new(x, cfg.WallHeight + 1, midZ),
		Color = cliff.CapColor,
		Studs = true,
	}, parent)
end

local function buildSign(cfg: typeof(MapConfig.ForestGate), z: number, parent: Instance)
	local width = MapConfig.RunEntrance.AvenueWidth + cfg.WallThickness * 2
	local board = makePart({
		Name = "ForestSign",
		Size = Vector3.new(width, 7, 2),
		CFrame = CFrame.new(0, cfg.WallHeight + 5.5, z),
		Color = cfg.SignColor,
	}, parent)

	local gui = Instance.new("SurfaceGui")
	gui.Name = "SignGui"
	gui.Face = Enum.NormalId.Back -- +Z : face tournée vers le hub
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0
	gui.Parent = board

	local label = Instance.new("TextLabel")
	label.Name = "Title"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = cfg.SignTextColor
	label.TextStrokeTransparency = 0
	label.Text = cfg.SignText
	label.Parent = gui
end

function ForestGateBuilder.build(map: Instance): Folder
	local cfg = MapConfig.ForestGate
	local folder = Instance.new("Folder")
	folder.Name = "ForestGate"

	local halfFloor = MapConfig.RunEntrance.AvenueWidth / 2
	local floorStart = -MapConfig.Island.Radius -- prolonge l'allée sans la chevaucher
	local endZ = cfg.StartZ - cfg.Length
	local floorTop = MapConfig.RunEntrance.AvenueTop -- même hauteur que l'allée
	makePart({
		Name = "Floor",
		Size = Vector3.new(halfFloor * 2, floorTop - cfg.BaseY, floorStart - endZ),
		CFrame = CFrame.new(0, (floorTop + cfg.BaseY) / 2, (floorStart + endZ) / 2),
		Color = cfg.FloorColor,
		Studs = true,
	}, folder)

	buildWall(-1, cfg, folder)
	buildWall(1, cfg, folder)
	buildSign(cfg, endZ + 30, folder)

	-- Lisière : mur de feuillage qui ferme le couloir, arbres cubiques devant pour la profondeur.
	local edgeWidth = halfFloor * 2 + cfg.WallThickness * 2
	makePart({
		Name = "ForestEdge",
		Size = Vector3.new(edgeWidth, cfg.WallHeight + 12 - cfg.BaseY, 10),
		CFrame = CFrame.new(0, (cfg.WallHeight + 12 + cfg.BaseY) / 2, endZ - 5),
		Color = cfg.ForestColor,
		Studs = true,
	}, folder)
	local rng = Random.new(MapConfig.Vegetation.Seed)
	for _, x in { -22, -8, 8, 22 } do
		VegetationBuilder.makeTree(Vector3.new(x, floorTop, endZ + 6), rng, folder)
	end

	folder.Parent = map
	return folder
end

return ForestGateBuilder
