--!strict
-- Décor de l'allée des courses (IMP-023), dans Map.Avenue. Le sol de l'allée reste construit par IslandBuilder.
-- Tapis rouge dans le prolongement de l'aiguille rouge de la rosace jusqu'aux marquages de la ligne de départ,
-- liseré or, bordures en pierre, chevrons dorés pointés vers le départ, et sur les côtés une alternance de
-- lanternes et d'étendards voxel aux couleurs des terrains. Rien n'est placé dans les 5 voies au-delà du tapis.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local VoxelModel = require(script.Parent.VoxelModel)
local LanternData = require(script.Parent.VoxelProps.Lantern)
local BannerData = require(script.Parent.VoxelProps.AvenueBanner)

local makePart = PartUtil.makePart

local AvenueBuilder = {}

local T = 0.2 -- épaisseur des incrustations au sol

-- Bande au sol de x0 à x1 (largeur), de z0 à z1, dessus à `top`.
local function strip(name: string, x: number, width: number, z0: number, z1: number, top: number, color: Color3, parent: Instance)
	makePart({
		Name = name,
		Size = Vector3.new(width, T, math.abs(z1 - z0)),
		CFrame = CFrame.new(x, top - T / 2, (z0 + z1) / 2),
		Color = color,
		Studs = true,
	}, parent)
end

-- Chevron en escalier pointé vers le nord (-Z), pointe en (0, zTip).
local function chevron(zTip: number, parent: Instance)
	local cfg = MapConfig.RunEntrance
	for i = 0, 5 do
		for _, side in { -1, 1 } do
			if i == 0 and side == 1 then
				continue -- la pointe n'est posée qu'une fois
			end
			makePart({
				Name = "Chevron",
				Size = Vector3.new(2, T, 2),
				CFrame = CFrame.new(side * i * 2, cfg.ChevronTop - T / 2, zTip + i * 2),
				Color = cfg.ChevronColor,
				Studs = true,
			}, parent)
		end
	end
end

function AvenueBuilder.build(map: Instance): Folder
	local cfg = MapConfig.RunEntrance
	local line = MapConfig.StartLine
	local folder = Instance.new("Folder")
	folder.Name = "Avenue"

	-- Le tapis s'arrête avant le marquage des voies, posé devant la ligne (StartLineBuilder.laneGuides).
	local runnerEnd = line.Z + line.CheckerRows * line.CheckerCell + line.LaneGuideLength
	strip("RunnerTrim", 0, cfg.TrimWidth, cfg.RunnerFromZ, runnerEnd, cfg.TrimTop, cfg.TrimColor, folder)
	strip("Runner", 0, cfg.RunnerWidth, cfg.RunnerFromZ, runnerEnd, cfg.RunnerTop, cfg.RunnerColor, folder)

	-- Bordures : du bord de la place (cercle de rayon Plaza.Radius) jusqu'au damier de la ligne.
	local edgeX = cfg.AvenueWidth / 2 - cfg.CurbWidth / 2
	local plaza = MapConfig.Plaza.Radius
	local curbStart = -math.sqrt(plaza * plaza - edgeX * edgeX)
	local checkerStart = line.Z + line.CheckerRows * line.CheckerCell
	for _, side in { -1, 1 } do
		strip("Curb", side * edgeX, cfg.CurbWidth, curbStart, checkerStart, cfg.CurbTop, cfg.CurbColor, folder)
	end

	for _, z in cfg.ChevronZ do
		chevron(z, folder)
	end

	-- Côtés : lanterne et étendard en alternance ; l'étendard prend tour à tour la couleur de chaque terrain.
	-- Le tissu de l'étendard regarde -X local : à l'est il regarde déjà l'allée, à l'ouest on le retourne.
	local colors = MapConfig.Plot.Colors
	local props = Instance.new("Folder")
	props.Name = "Props"
	local banner = 0
	for i, z in cfg.PropZ do
		for _, side in { -1, 1 } do
			local pivot = CFrame.new(side * cfg.PropX, 0, z) -- sur la pelouse (dessus à 0)
				* (if side < 0 then CFrame.Angles(0, math.pi, 0) else CFrame.identity)
			if i % 2 == 1 then
				VoxelModel.build(LanternData, cfg.LanternScale, pivot, props)
			else
				banner += 1
				VoxelModel.build(BannerData, cfg.BannerScale, pivot, props, { Accent = colors[(banner - 1) % #colors + 1] })
			end
		end
	end
	props.Parent = folder

	folder.Parent = map
	return folder
end

return AvenueBuilder
