--!strict
-- Construit les 8 terrains personnels (IMP-002, damier et studs en IMP-003) dans Map.Plots.
-- Chaque terrain : sol, bordure colorée, clôture basse ouverte côté centre,
-- chemin vers la place, panneau propriétaire. Aucun terrain sur l'axe nord.
-- Clôture et arche en voxel à studs depuis IMP-021 (art/blender/plot_props.py), à la couleur du terrain.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)

local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local UpgradePanelBuilder = require(script.Parent.UpgradePanelBuilder)
local VoxelModel = require(script.Parent.VoxelModel)
local FencePostData = require(script.Parent.VoxelProps.FencePost)
local CornerPostData = require(script.Parent.VoxelProps.CornerPost)
local PlotGateData = require(script.Parent.VoxelProps.PlotGate)

local PlotBuilder = {}

local function makePart(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance, studs: boolean?): Part
	return PartUtil.makePart({ Name = name, Size = size, CFrame = cframe, Color = color, Studs = studs }, parent)
end

-- Angles (radians, depuis le nord, sens horaire vu du dessus) des 8 terrains.
function PlotBuilder.getAngles(): { number }
	local ring = MapConfig.PlotRing
	local angles = {}
	local perSide = ring.Count // 2
	for i = 0, perSide - 1 do
		local deg = ring.FirstAngle + i * ring.AngleStep
		table.insert(angles, math.rad(deg))
		table.insert(angles, math.rad(-deg))
	end
	table.sort(angles)
	return angles
end

-- Une ligne de clôture locale au terrain, de a vers b (coordonnées locales X/Z) : deux planches à studs et des
-- poteaux voxel. Les extrémités qui sont des coins du terrain sont laissées aux poteaux d'angle.
local function buildFenceLine(origin: CFrame, a: Vector2, b: Vector2, color: Color3, corner: number, parent: Instance)
	local cfg = MapConfig.Plot
	local delta = b - a
	local length = delta.Magnitude
	if length < 1 then
		return
	end
	local dir = delta.Unit
	local mid = (a + b) / 2
	local yaw = math.atan2(-dir.Y, dir.X) -- aligne l'axe X local du rail sur la ligne

	for _, h in cfg.RailHeights do
		makePart("Rail", Vector3.new(length, 0.6, 0.5), origin * CFrame.new(mid.X, h, mid.Y) * CFrame.Angles(0, yaw, 0), cfg.RailColor, parent, true)
	end

	local count = math.max(1, math.floor(length / cfg.FencePostSpacing + 0.5))
	for i = 0, count do
		local pt = a + dir * (length * i / count)
		local isCorner = math.abs(math.abs(pt.X) - corner) < 0.01 and math.abs(math.abs(pt.Y) - corner) < 0.01
		if not isCorner then
			VoxelModel.build(FencePostData, cfg.FencePostScale, origin * CFrame.new(pt.X, 0, pt.Y), parent, { Accent = color })
		end
	end
end

-- Arche du propriétaire au-dessus du chemin, en avant de l'enclos (IMP-005, voxel en IMP-021).
-- Le panneau du nom reste une pièce simple : PlotService y écrit le nom (TextLabel « Owner »).
local function buildSign(origin: CFrame, half: number, color: Color3, parent: Instance)
	local cfg = MapConfig.Plot
	local sign = Instance.new("Model")
	sign.Name = "Sign"
	sign.Parent = parent

	local base = origin * CFrame.new(0, 0, -half - cfg.SignArchDistance) -- -Z local = vers le centre de l'île
	VoxelModel.build(PlotGateData, cfg.GateScale, base, sign, { Accent = color })
	local board = makePart("Board", cfg.SignBoardSize, base * CFrame.new(0, cfg.SignBoardY, 0), color, sign)
	sign.PrimaryPart = board

	local gui = Instance.new("SurfaceGui")
	gui.Name = "SignGui"
	gui.Face = Enum.NormalId.Front -- Front = -Z local du panneau = vers le centre de l'île
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = board

	local label = Instance.new("TextLabel")
	label.Name = "Owner"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Text = cfg.FreeText
	label.Parent = gui
end

local function buildPlot(index: number, angle: number, parent: Instance): Model
	local cfg = MapConfig.Plot
	local ring = MapConfig.PlotRing
	local color = cfg.Colors[index]
	local half = cfg.Size / 2

	local center = Vector3.new(math.sin(angle) * ring.Radius, 0, -math.cos(angle) * ring.Radius)
	-- Origine du terrain au niveau du sol, -Z local tourné vers le centre de l'île.
	local origin = CFrame.lookAt(center, Vector3.zero)

	local plot = Instance.new("Model")
	plot.Name = "Plot" .. index
	plot:SetAttribute("PlotIndex", index)
	plot:SetAttribute("OwnerUserId", 0)

	makePart("Border", Vector3.new(cfg.Size, 0.3, cfg.Size), origin * CFrame.new(0, 0.15, 0), color, plot, true)
	local inner = cfg.Size - cfg.BorderWidth * 2
	plot.PrimaryPart = makePart("Floor", Vector3.new(inner, 0.4, inner), origin * CFrame.new(0, 0.2, 0), cfg.FloorColor, plot, true)

	-- Damier 2 tons : une case sur deux, légèrement surélevée (dessus à 0.5) pour éviter le z-fighting.
	local checker = Instance.new("Folder")
	checker.Name = "Checker"
	checker.Parent = plot
	local cell = inner / cfg.CheckerCells
	for cx = 0, cfg.CheckerCells - 1 do
		for cz = 0, cfg.CheckerCells - 1 do
			if (cx + cz) % 2 == 0 then
				local lx = -inner / 2 + (cx + 0.5) * cell
				local lz = -inner / 2 + (cz + 0.5) * cell
				makePart("Cell", Vector3.new(cell, 0.2, cell), origin * CFrame.new(lx, 0.4, lz), cfg.CheckerColor, checker, true)
			end
		end
	end

	-- Clôture : 3 côtés pleins + côté centre ouvert sur EntranceWidth.
	local fence = Instance.new("Folder")
	fence.Name = "Fence"
	fence.Parent = plot
	local f = half - cfg.BorderWidth / 2 -- clôture posée sur la bordure
	local gap = cfg.EntranceWidth / 2
	buildFenceLine(origin, Vector2.new(-f, f), Vector2.new(f, f), color, f, fence) -- fond
	buildFenceLine(origin, Vector2.new(-f, -f), Vector2.new(-f, f), color, f, fence) -- gauche
	buildFenceLine(origin, Vector2.new(f, -f), Vector2.new(f, f), color, f, fence) -- droite
	buildFenceLine(origin, Vector2.new(-f, -f), Vector2.new(-gap, -f), color, f, fence) -- avant gauche
	buildFenceLine(origin, Vector2.new(gap, -f), Vector2.new(f, -f), color, f, fence) -- avant droite
	for _, c in { Vector2.new(-f, -f), Vector2.new(f, -f), Vector2.new(-f, f), Vector2.new(f, f) } do
		VoxelModel.build(CornerPostData, cfg.CornerPostScale, origin * CFrame.new(c.X, 0, c.Y), fence, { Accent = color })
	end

	buildSign(origin, half, color, plot)
	UpgradePanelBuilder.build(origin, half, plot) -- panneaux Capacité / Chance (IMP-004, visuels)

	-- Chemin du bord de la place jusqu'à l'entrée du terrain (dessus à 0.15 : sous l'allée et la place).
	local pathStart = MapConfig.Plaza.Radius
	local pathEnd = ring.Radius - half
	local pathLen = pathEnd - pathStart
	local dirOut = center.Unit
	local pathMid = dirOut * (pathStart + pathLen / 2)
	local pathCFrame = CFrame.lookAt(pathMid, pathMid + dirOut)
	makePart("Path", Vector3.new(cfg.PathWidth, 0.3, pathLen), pathCFrame, cfg.PathColor, plot, true)
	-- Bordures en pierre de part et d'autre du chemin (IMP-023), dessus à 0.28 : sous la bordure de la place (0.3).
	for _, side in { -1, 1 } do
		makePart("PathCurb", Vector3.new(1, 0.3, pathLen), pathCFrame * CFrame.new(side * (cfg.PathWidth / 2 - 0.5), 0.13, 0), cfg.PathCurbColor, plot, true)
	end

	-- Point d'apparition futur / point de retour du joueur sur son terrain (non utilisé pour l'instant).
	local anchor = makePart("Anchor", Vector3.new(1, 1, 1), origin * CFrame.new(0, 3, 0), color, plot)
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false

	plot.Parent = parent
	return plot
end

function PlotBuilder.build(map: Instance): Folder
	local folder = Instance.new("Folder")
	folder.Name = "Plots"
	for index, angle in PlotBuilder.getAngles() do
		buildPlot(index, angle, folder)
	end
	folder.Parent = map
	return folder
end

return PlotBuilder
