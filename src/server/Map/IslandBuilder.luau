--!strict
-- Construit l'île centrale du hub (IMP-001, style revu en IMP-003) dans Workspace.Map.
-- Idempotent : un Workspace.Map existant est remplacé.
-- Utilisable au démarrage du serveur et en mode édition (aperçu).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)

local makePart = PartUtil.makePart
local makeDisc = PartUtil.makeDisc

local IslandBuilder = {}

local function buildIsland(parent: Instance)
	local cfg = MapConfig.Island
	local folder = Instance.new("Folder")
	folder.Name = "Island"
	folder.Parent = parent

	-- Pelouse à studs (bandes de blocs) posée sur un disque lisse qui comble le bord crénelé.
	PartUtil.makeStudDisc("Grass", cfg.StudRadius, cfg.StudRowWidth, 1, 0, cfg.GrassColor, folder)
	makeDisc("GrassBase", cfg.Radius, cfg.GrassThickness, -0.3, cfg.GrassColor, folder)
	makeDisc("Dirt", cfg.Radius - 2, cfg.DirtDepth, -cfg.GrassThickness, cfg.DirtColor, folder)
end

-- Falaise en damier terracotta + rebord d'herbe à studs, en segments autour de l'île.
-- Les segments dont le centre est dans l'axe de l'allée sont omis : l'allée y rejoint la ligne de départ.
local function buildCliff(parent: Instance)
	local cfg = MapConfig.Cliff
	local folder = Instance.new("Folder")
	folder.Name = "Cliff"

	local width = 2 * cfg.OuterRadius * math.tan(math.pi / cfg.Segments) + 0.2 -- léger recouvrement
	local r = cfg.OuterRadius - cfg.Depth / 2
	local gapHalf = MapConfig.RunEntrance.AvenueWidth / 2
	local capBottom = 0.4 - cfg.CapHeight
	for i = 0, cfg.Segments - 1 do
		local angle = (i / cfg.Segments) * math.pi * 2
		local x, z = math.sin(angle) * r, -math.cos(angle) * r
		if not (z < 0 and math.abs(x) < gapHalf) then
			local base = CFrame.new(x, 0, z) * CFrame.Angles(0, -angle, 0)
			for row = 1, cfg.Rows do
				local top = capBottom - (row - 1) * cfg.RowHeight
				makePart({
					Name = "CliffBlock",
					Size = Vector3.new(width, cfg.RowHeight, cfg.Depth),
					CFrame = base * CFrame.new(0, top - cfg.RowHeight / 2, 0),
					Color = if (i + row) % 2 == 0 then cfg.ColorA else cfg.ColorB,
				}, folder)
			end
			makePart({
				Name = "CliffCap",
				Size = Vector3.new(width, cfg.CapHeight, cfg.Depth),
				-- Un segment sur deux surélevé : les dessus voisins se recouvrent, à la même hauteur ils clignotaient.
				CFrame = base * CFrame.new(0, capBottom + cfg.CapHeight / 2 + (i % 2) * MapConfig.Hills.SeamOffset, 0),
				Color = cfg.CapColor,
				Studs = true,
			}, folder)
		end
	end
	folder.Parent = parent
end

local function buildPlaza(parent: Instance)
	local cfg = MapConfig.Plaza
	local folder = Instance.new("Folder")
	folder.Name = "Plaza"
	folder.Parent = parent

	makeDisc("PlazaBorder", cfg.Radius + 3, 0.3, 0.3, cfg.BorderColor, folder)
	PartUtil.makeStudDisc("PlazaFloor", cfg.Radius, cfg.StudRowWidth, 0.4, 0.4, cfg.Color, folder)

	local s = MapConfig.Spawn
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HubSpawn"
	spawn.Anchored = true
	spawn.Size = s.Size
	spawn.CFrame = CFrame.new(0, 0.4 + s.Size.Y / 2, 0)
	spawn.Color = s.Color
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Duration = 0 -- pas de bouclier d'apparition
	spawn.Neutral = true
	spawn.Parent = folder
end

local function buildRunEntrance(parent: Instance)
	local cfg = MapConfig.RunEntrance
	local folder = Instance.new("Folder")
	folder.Name = "RunEntrance"
	folder.Parent = parent

	-- Allée nord, de sous la place jusqu'à la ligne de départ, accolée au bord de l'île (IMP-012).
	-- Dessus à 0.35 : recouvre la bordure de la place (0.3), passe sous la place (0.4). Même couleur que la
	-- place : le bord crénelé de la place ne laisse voir que l'allée, sans vide ni rupture.
	local startZ = cfg.AvenueStartZ
	local endZ = MapConfig.StartLine.Z
	local length = startZ - endZ
	local thickness = 0.3
	makePart({
		Name = "Avenue",
		Size = Vector3.new(cfg.AvenueWidth, thickness, length),
		CFrame = CFrame.new(0, cfg.AvenueTop - thickness / 2, (startZ + endZ) / 2),
		Color = cfg.AvenueColor,
		Studs = true,
	}, folder)
	-- Socle plein sous l'allée, du bord de l'île à la ligne (là où la falaise est ouverte) : pas de dalle
	-- suspendue au-dessus de l'eau. Il s'appuie sur la terre de l'île et rejoint le socle du parcours.
	local apronStart = -(MapConfig.Island.Radius - 8)
	local apronDepth = 21
	makePart({
		Name = "AvenueApron",
		Size = Vector3.new(cfg.AvenueWidth, apronDepth, apronStart - endZ),
		CFrame = CFrame.new(0, cfg.AvenueTop - thickness - apronDepth / 2, (apronStart + endZ) / 2),
		Color = MapConfig.StartLine.ApronColor,
	}, folder)

	-- Portail visible depuis le spawn.
	local gate = Instance.new("Model")
	gate.Name = "RunGate"
	gate.Parent = folder
	local z = -cfg.GateDistance
	local half = cfg.AvenueWidth / 2 + cfg.PillarSize / 2
	for _, x in { -half, half } do
		makePart({
			Name = "Pillar",
			Size = Vector3.new(cfg.PillarSize, cfg.GateHeight, cfg.PillarSize),
			CFrame = CFrame.new(x, cfg.GateHeight / 2, z),
			Color = cfg.GateColor,
		}, gate)
		makePart({
			Name = "PillarCap",
			Size = Vector3.new(cfg.PillarSize + 3, 3, cfg.PillarSize + 3),
			CFrame = CFrame.new(x, 1.5, z),
			Color = cfg.GateTrimColor,
		}, gate)
	end
	gate.PrimaryPart = makePart({
		Name = "Beam",
		Size = Vector3.new(half * 2 + cfg.PillarSize + 6, 8, cfg.PillarSize + 2),
		CFrame = CFrame.new(0, cfg.GateHeight + 4, z),
		Color = cfg.GateTrimColor,
	}, gate)

	-- Panneau « FORÊT ENCHANTÉE » sous la poutre, lisible depuis le spawn (face +Z).
	local board = makePart({
		Name = "ForestSign",
		Size = Vector3.new(cfg.AvenueWidth - 6, 5, 1),
		CFrame = CFrame.new(0, cfg.GateHeight - 3, z + cfg.PillarSize / 2),
		Color = cfg.SignColor,
		CanCollide = false,
	}, gate)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "SignGui"
	gui.Face = Enum.NormalId.Back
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

local function buildWater(parent: Instance)
	local cfg = MapConfig.Water
	local water = makeDisc("Water", cfg.Radius, 1, cfg.Level, cfg.Color, parent)
	water.Transparency = 0.15
	water.CanCollide = false
	water.CanQuery = false
	water.CastShadow = false
end

local function applyLighting()
	Lighting.ClockTime = 14
	Lighting.Brightness = 2
	Lighting.Ambient = Color3.fromRGB(90, 90, 100)
	Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 140)
	Lighting.GlobalShadows = true

	-- Atmosphère légère : les couleurs restent franches à l'échelle de l'île.
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmosphere.Density = 0.1
	atmosphere.Offset = 0
	atmosphere.Haze = 0
	atmosphere.Parent = Lighting

	-- Le flou de profondeur nuit à la lisibilité (priorité du cahier des charges).
	local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
	if dof then
		dof.Enabled = false
	end
end

function IslandBuilder.build(): Model
	local existing = workspace:FindFirstChild("Map")
	if existing then
		existing:Destroy()
	end

	-- Construit hors du DataModel puis parente en une fois.
	local map = Instance.new("Model")
	map.Name = "Map"
	buildIsland(map)
	buildCliff(map)
	buildPlaza(map)
	buildRunEntrance(map)
	buildWater(map)
	map.Parent = workspace

	-- Note : FallenPartsDestroyHeight ne peut pas être modifié par un script de jeu ;
	-- il est défini dans default.project.json (appliqué par Rojo).
	applyLighting()
	return map
end

return IslandBuilder
