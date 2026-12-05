--!strict
-- Construit l'île centrale du hub (IMP-001) dans Workspace.Map.
-- Idempotent : un Workspace.Map existant est remplacé.
-- Utilisable au démarrage du serveur et en mode édition (aperçu).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)

local IslandBuilder = {}

type PartProps = {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Shape: Enum.PartType?,
	Material: Enum.Material?,
	Transparency: number?,
	CanCollide: boolean?,
}

local function makePart(props: PartProps, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = props.Name
	p.Anchored = true
	p.Shape = props.Shape or Enum.PartType.Block
	p.Size = props.Size
	p.CFrame = props.CFrame
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Transparency = props.Transparency or 0
	p.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Disque horizontal (les cylindres Roblox sont orientés selon X).
local function makeDisc(name: string, radius: number, thickness: number, topY: number, color: Color3, parent: Instance): Part
	return makePart({
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(thickness, radius * 2, radius * 2),
		CFrame = CFrame.new(0, topY - thickness / 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
	}, parent)
end

local function buildIsland(parent: Instance)
	local cfg = MapConfig.Island
	local folder = Instance.new("Folder")
	folder.Name = "Island"
	folder.Parent = parent

	makeDisc("Grass", cfg.Radius, cfg.GrassThickness, 0, cfg.GrassColor, folder)
	makeDisc("Dirt", cfg.Radius - 2, cfg.DirtDepth, -cfg.GrassThickness, cfg.DirtColor, folder)

	-- Blocs rocheux irréguliers sur le pourtour (look cubique). Graine fixe = rendu stable.
	local rng = Random.new(1)
	for i = 1, cfg.CliffBlockCount do
		local angle = (i / cfg.CliffBlockCount) * math.pi * 2
		local w = rng:NextNumber(22, 34)
		local h = rng:NextNumber(14, 26)
		local r = cfg.Radius - rng:NextNumber(4, 8)
		makePart({
			Name = "CliffRock",
			Size = Vector3.new(w, h, rng:NextNumber(14, 20)),
			CFrame = CFrame.new(math.sin(angle) * r, -cfg.GrassThickness - h / 2 + 1, -math.cos(angle) * r)
				* CFrame.Angles(0, -angle, 0),
			Color = cfg.RockColor:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, 0.15)),
		}, folder)
	end
end

local function buildPlaza(parent: Instance)
	local cfg = MapConfig.Plaza
	local folder = Instance.new("Folder")
	folder.Name = "Plaza"
	folder.Parent = parent

	makeDisc("PlazaBorder", cfg.Radius + 3, 0.3, 0.3, cfg.BorderColor, folder)
	makeDisc("PlazaFloor", cfg.Radius, 0.4, 0.4, cfg.Color, folder)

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

	-- Allée nord, du bord de la place jusqu'au bord de l'île.
	local startZ = -MapConfig.Plaza.Radius
	local endZ = -MapConfig.Island.Radius
	local length = startZ - endZ
	makePart({
		Name = "Avenue",
		Size = Vector3.new(cfg.AvenueWidth, 0.3, length),
		CFrame = CFrame.new(0, 0.1, (startZ + endZ) / 2), -- dessus à 0.25 : sous la bordure de place (0.3), évite le z-fighting
		Color = cfg.AvenueColor,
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
