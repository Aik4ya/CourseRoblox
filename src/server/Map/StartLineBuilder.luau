--!strict
-- Ligne de départ des courses (IMP-008), dans Map.StartLine, accolée au bord nord de l'île (IMP-012).
-- Décor : damier au sol sur toute la largeur, arche en troncs coiffés de feuillage, bannière
-- « DÉPART », drapeaux à damier, champignons lanternes, marquage des 3 voies avant la ligne.
-- Le franchissement est détecté par le serveur (RunSession) sur le plan z = RunConfig.StartLineZ ;
-- la pièce invisible « StartLinePlane » matérialise ce plan pour les futurs systèmes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)

local makePart = PartUtil.makePart
local makeDecor = PartUtil.makeDecor

local StartLineBuilder = {}

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.fromRGB(30, 30, 35)

local function checker(lineZ: number, floorTop: number, parent: Instance)
	local cfg = MapConfig.StartLine
	local halfWidth = MapConfig.RunEntrance.AvenueWidth / 2
	local cols = math.floor(halfWidth * 2 / cfg.CheckerCell)
	for row = 0, cfg.CheckerRows - 1 do
		for col = 0, cols - 1 do
			makeDecor({
				Name = "CheckerCell",
				Size = Vector3.new(cfg.CheckerCell, 0.1, cfg.CheckerCell),
				CFrame = CFrame.new(-halfWidth + (col + 0.5) * cfg.CheckerCell, floorTop + 0.05, lineZ + (row + 0.5) * cfg.CheckerCell),
				Color = if (row + col) % 2 == 0 then WHITE else BLACK,
			}, parent)
		end
	end
end

local function flag(top: CFrame, parent: Instance)
	makeDecor({ Name = "FlagPole", Size = Vector3.new(0.5, 6, 0.5), CFrame = top * CFrame.new(0, 3, 0), Color = WHITE }, parent)
	for cx = 0, 2 do
		for cy = 0, 1 do
			makeDecor({
				Name = "FlagCell",
				Size = Vector3.new(1.2, 1.2, 0.3),
				CFrame = top * CFrame.new(0.85 + cx * 1.2, 4.9 + cy * 1.2, 0),
				Color = if (cx + cy) % 2 == 0 then BLACK else WHITE,
			}, parent)
		end
	end
end

local function mushroomLantern(base: Vector3, cap: Color3, parent: Instance)
	local cfg = MapConfig.StartLine
	makeDecor({ Name = "LanternStem", Size = Vector3.new(1.2, 3, 1.2), CFrame = CFrame.new(base + Vector3.new(0, 1.5, 0)), Color = Color3.fromRGB(245, 235, 210) }, parent)
	makeDecor({ Name = "LanternCap", Size = Vector3.new(4, 1.6, 4), CFrame = CFrame.new(base + Vector3.new(0, 3.8, 0)), Color = cap, CastShadow = true }, parent)
	for _, offset in { Vector3.new(-1, 4.7, 0.8), Vector3.new(1, 4.7, -0.6), Vector3.new(0.2, 4.7, 1.4) } do
		makeDecor({ Name = "LanternGlow", Size = Vector3.new(0.7, 0.3, 0.7), CFrame = CFrame.new(base + offset), Color = cfg.LanternColor, Material = Enum.Material.Neon }, parent)
	end
end

local function arch(lineZ: number, floorTop: number, parent: Instance)
	local cfg = MapConfig.StartLine
	local z = lineZ + cfg.PillarSize / 2
	local s = cfg.PillarSize
	for _, side in { -1, 1 } do
		local x = side * cfg.ArchPillarX
		makePart({ Name = "ArchPillar", Size = Vector3.new(s, cfg.ArchHeight, s), CFrame = CFrame.new(x, floorTop + cfg.ArchHeight / 2, z), Color = cfg.TrunkColor }, parent)
		makeDecor({ Name = "ArchLeaves", Size = Vector3.new(s + 4, 4, s + 4), CFrame = CFrame.new(x, floorTop + cfg.ArchHeight + 1, z), Color = cfg.LeafColor, Studs = true, CastShadow = true }, parent)
		makeDecor({ Name = "ArchLeaves", Size = Vector3.new(s + 1, 3, s + 1), CFrame = CFrame.new(x + side * 1, floorTop + cfg.ArchHeight - 2.5, z - 1), Color = cfg.LeafColor, Studs = true }, parent)
		flag(CFrame.new(x - side * 1.5, floorTop + cfg.ArchHeight + 3, z), parent)
		-- Champignons lanternes contre les piliers, côté île, hors des 5 voies (IMP-011).
		mushroomLantern(Vector3.new(x, floorTop, lineZ + s + 3), cfg.CapColors[if side < 0 then 1 else 2], parent)
	end
	-- Poutre en rondin.
	makeDecor({
		Name = "ArchBeam",
		Size = Vector3.new(cfg.ArchPillarX * 2 + s, 2.5, 3),
		CFrame = CFrame.new(0, floorTop + cfg.ArchHeight - 1.25, z),
		Color = cfg.TrunkColor,
		CastShadow = true,
	}, parent)
	-- Bannière « DÉPART », lisible depuis l'allée (face +Z).
	local banner = makeDecor({
		Name = "Banner",
		Size = Vector3.new(30, 5, 0.6),
		CFrame = CFrame.new(0, floorTop + cfg.ArchHeight - 5.5, z),
		Color = cfg.BannerColor,
	}, parent)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "BannerGui"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0
	gui.Active = false
	gui.Parent = banner
	local label = Instance.new("TextLabel")
	label.Name = "Title"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = cfg.BannerTextColor
	label.TextStrokeTransparency = 0
	label.Text = cfg.BannerText
	label.Parent = gui
	-- Lanternes suspendues au-dessus des voies.
	for lane = 1, RunConfig.LaneCount do
		local x = RunConfig.laneX(lane)
		makeDecor({ Name = "LanternChain", Size = Vector3.new(0.2, 2, 0.2), CFrame = CFrame.new(x, floorTop + cfg.ArchHeight - 3.5, z - 1), Color = BLACK }, parent)
		makeDecor({ Name = "Lantern", Size = Vector3.new(1.2, 1.4, 1.2), CFrame = CFrame.new(x, floorTop + cfg.ArchHeight - 5.2, z - 1), Color = cfg.LanternColor, Material = Enum.Material.Neon }, parent)
	end
end

local function laneGuides(lineZ: number, floorTop: number, parent: Instance)
	local cfg = MapConfig.StartLine
	local half = RunConfig.trackHalfWidth()
	local startZ = lineZ + cfg.CheckerRows * cfg.CheckerCell
	local dash, gap = 4, 3
	-- Bords et séparations des 3 voies, en pointillés, dans le prolongement des voies du parcours.
	for lane = 0, RunConfig.LaneCount do
		local x = -half + lane * RunConfig.LaneWidth
		local zFront = startZ
		while zFront < startZ + cfg.LaneGuideLength do
			makeDecor({ Name = "LaneGuide", Size = Vector3.new(0.4, 0.1, dash), CFrame = CFrame.new(x, floorTop + 0.05, zFront + dash / 2), Color = cfg.GuideColor }, parent)
			zFront += dash + gap
		end
	end
end

function StartLineBuilder.build(map: Instance): Folder
	local folder = Instance.new("Folder")
	folder.Name = "StartLine"
	local lineZ = RunConfig.StartLineZ
	local floorTop = RunConfig.FloorTop
	checker(lineZ, floorTop, folder)
	arch(lineZ, floorTop, folder)
	laneGuides(lineZ, floorTop, folder)
	local plane = makePart({
		Name = "StartLinePlane",
		Size = Vector3.new(RunConfig.StartHalfWidth * 2, 12, 0.2),
		CFrame = CFrame.new(0, floorTop + 6, lineZ),
		Color = WHITE,
		Transparency = 1,
		CanCollide = false,
		CastShadow = false,
	}, folder)
	plane.CanQuery = false
	plane:SetAttribute("LineZ", lineZ)
	folder.Parent = map
	return folder
end

return StartLineBuilder
