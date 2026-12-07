--!strict
-- Ligne de départ des courses (IMP-008), dans Map.StartLine, accolée au bord nord de l'île (IMP-012).
-- Décor : damier au sol sur toute la largeur, grande arche voxel (piliers en pierre à damier, drapeaux,
-- lanternes au-dessus des 5 voies, IMP-023), bannière « DÉPART », champignons lanternes voxel, marquage des voies.
-- Le franchissement est détecté par le serveur (RunSession) sur le plan z = RunConfig.StartLineZ ;
-- la pièce invisible « StartLinePlane » matérialise ce plan pour les futurs systèmes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local VoxelModel = require(script.Parent.VoxelModel)
local StartArchData = require(script.Parent.VoxelProps.StartArch)
local MushroomData = require(script.Parent.VoxelProps.MushroomLamp)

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

local function arch(lineZ: number, floorTop: number, parent: Instance)
	local cfg = MapConfig.StartLine
	-- -Z de l'arche = côté parcours (lanternes), +Z = côté île (bannière lisible depuis l'allée).
	local base = CFrame.new(0, floorTop, lineZ + cfg.ArchZ)
	-- Pas de collision sur les blocs voxel (rien ne doit gêner le saut dans les voies) ; un bloc invisible par pilier.
	VoxelModel.build(StartArchData, cfg.ArchScale, base, parent, { CanCollide = false, CastShadow = true })
	for _, side in { -1, 1 } do
		local collider = makePart({
			Name = "ArchPillar",
			Size = cfg.PillarSize,
			CFrame = base * CFrame.new(side * cfg.PillarX, cfg.PillarSize.Y / 2, 0),
			Color = WHITE,
			Transparency = 1,
			CastShadow = false,
		}, parent)
		collider.CanQuery = false
		-- Champignons lanternes côté île, contre les flancs des collines, hors des 5 voies (IMP-011).
		VoxelModel.build(MushroomData, cfg.MushroomScale, CFrame.new(side * cfg.MushroomX, floorTop, lineZ + cfg.MushroomZ), parent, {
			CanCollide = false,
			Accent = cfg.CapColors[if side < 0 then 1 else 2],
		})
	end
	-- Bannière « DÉPART », lisible depuis l'allée (face +Z).
	local banner = makeDecor({
		Name = "Banner",
		Size = cfg.BannerSize,
		CFrame = base * CFrame.new(0, cfg.BannerY, 0),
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
	label.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy) -- police des menus (IMP-082)
	label.TextScaled = true
	label.TextColor3 = cfg.BannerTextColor
	label.TextStrokeTransparency = 0
	label.Text = cfg.BannerText
	label.Parent = gui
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
