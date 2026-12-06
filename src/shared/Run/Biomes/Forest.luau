--!strict
-- Biome 1 : forêt enchantée (IMP-008). Modèle de définition d'un biome : tout ce qui est propre
-- au biome (couleurs, décor, obstacles, configurations, difficulté) est ici. Un futur biome
-- (désert, volcan…) est un autre fichier de ce dossier avec les mêmes champs, enregistré dans
-- BiomeManager.
--
-- Repère local des constructions : y = 0 au niveau du sol du parcours, le parcours file vers -Z.
--   * Décor et socle : de z = 0 (début du segment) à z = -longueur ; pivot au centre du segment.
--   * Obstacle : face avant en z = 0, profondeur vers -Z, centré en x sur les voies couvertes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(script.Parent.Parent.RunConfig)

local makePart = PartUtil.makePart
local makeDecor = PartUtil.makeDecor

local rgb = Color3.fromRGB

local Forest = {}

Forest.Id = "Forest"
Forest.DisplayName = "Forêt enchantée"
Forest.LengthMeters = 1000

Forest.Colors = {
	Lane = rgb(232, 205, 150),
	LaneCenter = rgb(240, 216, 165),
	Divider = rgb(255, 246, 222),
	Curb = rgb(130, 90, 55),
	GroundNear = rgb(120, 210, 70),
	GroundFar = rgb(95, 190, 60),
	Cliff = rgb(125, 85, 55),
	Trunk = rgb(125, 85, 55),
	TrunkDark = rgb(95, 65, 45),
	Leaves = { rgb(90, 200, 60), rgb(60, 170, 70), rgb(130, 220, 80) },
	Magic = { rgb(255, 150, 200), rgb(170, 110, 230), rgb(80, 210, 190) },
	MushroomCaps = { rgb(230, 60, 60), rgb(70, 140, 240), rgb(160, 90, 220) },
	MushroomStem = rgb(245, 235, 210),
	Flowers = { rgb(255, 230, 80), rgb(255, 120, 170), rgb(150, 120, 255), rgb(255, 255, 255) },
	Rock = rgb(150, 150, 160),
	RockDark = rgb(115, 115, 128),
	Thorn = rgb(40, 120, 55),
	ThornSpike = rgb(200, 40, 60),
	Glow = rgb(120, 255, 240),
	Firefly = rgb(255, 240, 120),
	-- Collines d'arrière-plan (IMP-012) : mêmes tons que les collines en terrasses du hub.
	BackDirt = { rgb(150, 95, 55), rgb(125, 78, 45) },
	BackGrass = { rgb(90, 210, 40), rgb(115, 230, 55) },
}

-- Arrière-plan (IMP-012) : deux rangées de collines en terrasses derrière la forêt, de chaque côté,
-- pour que l'environnement ne s'arrête pas au bord du sol. x mesurés depuis le bord du décor à 3 voies.
Forest.Backdrop = {
	NearInner = { 86, 96 }, -- face intérieure de la rangée proche (derrière la rangée d'arbres lointaine)
	NearDepth = { 30, 45 },
	NearLength = { 36, 60 },
	NearHeights = { 14, 20, 26, 32 },
	FarInner = { 125, 140 }, -- rangée lointaine, plus haute : silhouette sur l'horizon
	FarDepth = { 40, 60 },
	FarLength = { 60, 95 },
	FarHeights = { 38, 46, 54 },
	Bottom = -20, -- même fond que le sol
	TreeChance = 0.5,
}

---------------------------------------------------------------------------
-- Obstacles
---------------------------------------------------------------------------
-- Kind : « Low » = à sauter (hauteur Height), « High » = à glisser dessous (bas à Bottom),
-- « Wall » = à éviter en changeant de voie. Les collisions sont logiques (données), pas physiques.

export type ObstacleType = {
	Kind: string,
	Height: number?,
	Bottom: number?,
	Depth: number,
}

Forest.ObstacleTypes = {
	Log = { Kind = "Low", Height = 3, Depth = 3 } :: ObstacleType, -- tronc couché
	Root = { Kind = "Low", Height = 2.5, Depth = 4 } :: ObstacleType, -- racines
	Branch = { Kind = "High", Bottom = 3.6, Depth = 2 } :: ObstacleType, -- branche basse
	Rock = { Kind = "Wall", Height = 8, Depth = 5 } :: ObstacleType, -- rocher
	Thorn = { Kind = "Wall", Height = 6, Depth = 5 } :: ObstacleType, -- buisson épineux
}

-- Code d'une case de configuration → types possibles. « . » = voie libre.
Forest.CodeTypes = {
	J = { "Log", "Root" },
	S = { "Branch" },
	W = { "Rock", "Thorn" },
}

-- Rochers et buissons épineux se placent voie par voie ; troncs, racines et branches couvrent
-- d'un seul tenant les voies voisines de même code.
Forest.SingleLaneTypes = { Rock = true, Thorn = true }

---------------------------------------------------------------------------
-- Configurations préconstruites sur 5 voies (IMP-011), de la voie 1 (gauche) à la voie 5
-- (droite). Z = début de rangée (studs). Toutes sont validées au chargement par
-- ObstacleGenerator (passage garanti, temps de déplacement suffisant, écarts suffisants).
---------------------------------------------------------------------------

Forest.Patterns = {
	-- Difficulté 1 (0-300 m) : une action simple, plusieurs passages
	{ Name = "RocherCentral", Difficulty = 1, Rows = { { Z = 0, Lanes = { ".", ".", "W", ".", "." } } } },
	{ Name = "DeuxRochers", Difficulty = 1, Rows = { { Z = 0, Lanes = { "W", ".", ".", ".", "W" } } } },
	{ Name = "RochersAlternes", Difficulty = 1, Rows = { { Z = 0, Lanes = { ".", "W", ".", "W", "." } } } },
	{ Name = "TroncCentral", Difficulty = 1, Rows = { { Z = 0, Lanes = { ".", "J", "J", "J", "." } } } },
	{ Name = "TroncLarge", Difficulty = 1, Rows = { { Z = 0, Lanes = { "J", "J", "J", "J", "J" } } } },
	{ Name = "BrancheBasse", Difficulty = 1, Rows = { { Z = 0, Lanes = { "S", "S", "S", "S", "S" } } } },
	{ Name = "PorteCentrale", Difficulty = 1, Rows = { { Z = 0, Lanes = { "W", "W", ".", "W", "W" } } } },
	{
		Name = "Slalom",
		Difficulty = 1,
		Rows = {
			{ Z = 0, Lanes = { "W", "W", ".", ".", "." } },
			{ Z = 70, Lanes = { ".", ".", ".", "W", "W" } },
		},
	},
	-- Difficulté 2 (dès 300 m) : deux actions ou un choix
	{ Name = "MurEtSaut", Difficulty = 2, Rows = { { Z = 0, Lanes = { "W", "W", "J", "W", "W" } } } },
	{ Name = "BrancheEtRochers", Difficulty = 2, Rows = { { Z = 0, Lanes = { "W", "S", "W", ".", "W" } } } },
	{
		Name = "PorteDecalee",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "W", ".", "W", "W", "W" } },
			{ Z = 55, Lanes = { "W", "W", "W", ".", "W" } },
		},
	},
	{
		Name = "Couloir",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "W", ".", ".", ".", "W" } },
			{ Z = 50, Lanes = { "W", "W", "J", "W", "W" } },
		},
	},
	{
		Name = "Entonnoir",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "W", ".", ".", ".", "W" } },
			{ Z = 45, Lanes = { "W", "W", ".", "W", "W" } },
		},
	},
	{
		Name = "SautPuisGlisse",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 50, Lanes = { "S", "S", "S", "S", "S" } },
		},
	},
	-- Difficulté 3 (dès 700 m) : enchaînements, passages éloignés (jusqu'à 4 voies)
	{
		Name = "Gauntlet",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "W", "W", "J", "W", "W" } },
			{ Z = 50, Lanes = { "S", "W", "W", "W", "." } },
			{ Z = 100, Lanes = { "W", ".", "J", "W", "W" } },
		},
	},
	{
		Name = "TripleAction",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 45, Lanes = { "W", "S", "W", "S", "W" } },
			{ Z = 90, Lanes = { ".", "W", "W", "W", "." } },
		},
	},
	{
		Name = "Zigzag",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { ".", "W", "W", "W", "W" } },
			{ Z = 60, Lanes = { "W", "W", "W", "W", "." } },
		},
	},
	{
		Name = "MursGeants",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "W", "W", "W", "W", "." } },
			{ Z = 60, Lanes = { ".", "W", "W", "W", "W" } },
			{ Z = 120, Lanes = { "W", "W", ".", "W", "W" } },
		},
	},
	{
		Name = "Labyrinthe",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { ".", "W", "W", "W", "." } },
			{ Z = 50, Lanes = { "W", "W", ".", "W", "W" } },
			{ Z = 100, Lanes = { "W", ".", "W", ".", "W" } },
			{ Z = 150, Lanes = { "J", "J", "J", "J", "J" } },
		},
	},
}

-- Poids des difficultés et écarts entre configurations selon la distance (m) : la difficulté
-- monte par la densité et la variété, jamais par la vitesse.
function Forest.difficultyAt(meters: number): ({ number }, number, number)
	if meters < 300 then
		return { 1, 0, 0 }, 85, 110
	elseif meters < 700 then
		return { 0.6, 0.4, 0 }, 65, 90
	end
	return { 0.4, 0.45, 0.15 }, 50, 75
end

Forest.CalmEvery = 4 -- un segment sur 4 est « tranquille » (configurations faciles et espacées)
Forest.DecorVariants = 6

---------------------------------------------------------------------------
-- Constructions
---------------------------------------------------------------------------

local function pick<T>(list: { T }, rng: Random): T
	return list[rng:NextInteger(1, #list)]
end

local function obstaclePart(props: PartUtil.PartProps, parent: Instance): Part
	local p = makeDecor(props, parent) -- sans collision physique : collisions logiques
	p.CastShadow = true -- ombre au sol : aide à lire la position de l'obstacle
	return p
end

local function finish(model: Model, pivot: CFrame): Model
	model.WorldPivot = pivot
	return model
end

-- Obstacle de type `typeName` couvrant `span` voies voisines.
function Forest.buildObstacle(typeName: string, span: number, rng: Random): Model
	local model = Instance.new("Model")
	model.Name = typeName
	local c = Forest.Colors
	local width = span * RunConfig.LaneWidth - 1
	local t = Forest.ObstacleTypes[typeName]

	if typeName == "Log" then
		local d = t.Height :: number
		obstaclePart({
			Name = "Log",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(width, d, d),
			CFrame = CFrame.new(0, d / 2, -t.Depth / 2),
			Color = c.Trunk,
		}, model)
		for _, side in { -1, 1 } do
			obstaclePart({
				Name = "LogEnd",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.3, d - 0.6, d - 0.6),
				CFrame = CFrame.new(side * (width / 2 + 0.1), d / 2, -t.Depth / 2),
				Color = rgb(225, 190, 130),
			}, model)
		end
		obstaclePart({ Name = "Moss", Size = Vector3.new(width * 0.6, 0.4, 1.6), CFrame = CFrame.new(rng:NextNumber(-1, 1), d + 0.1, -t.Depth / 2), Color = rgb(90, 190, 60) }, model)
	elseif typeName == "Root" then
		-- Racines en arches qui sortent du sol.
		local count = span * 2
		for i = 0, count - 1 do
			local x = -width / 2 + (i + 0.5) * width / count
			local h = rng:NextNumber(1.8, t.Height :: number)
			obstaclePart({ Name = "RootArch", Size = Vector3.new(width / count - 0.6, h, 1.2), CFrame = CFrame.new(x, h / 2, -1), Color = c.TrunkDark }, model)
			obstaclePart({ Name = "RootArch", Size = Vector3.new(width / count - 1.2, h * 0.7, 1.2), CFrame = CFrame.new(x + 0.4, h * 0.35, -t.Depth + 1), Color = c.Trunk }, model)
		end
		obstaclePart({ Name = "RootBase", Size = Vector3.new(width, 0.6, t.Depth), CFrame = CFrame.new(0, 0.3, -t.Depth / 2), Color = c.TrunkDark }, model)
	elseif typeName == "Branch" then
		-- Grosse branche horizontale posée sur deux poteaux, feuilles pendantes.
		local bottom = t.Bottom :: number
		local beamH = 2
		obstaclePart({ Name = "Beam", Size = Vector3.new(width + 1, beamH, t.Depth), CFrame = CFrame.new(0, bottom + beamH / 2, -t.Depth / 2), Color = c.Trunk }, model)
		for _, side in { -1, 1 } do
			obstaclePart({ Name = "Post", Size = Vector3.new(0.8, bottom, 0.8), CFrame = CFrame.new(side * (width / 2 + 0.1), bottom / 2, -t.Depth / 2), Color = c.TrunkDark }, model)
		end
		for i = 1, span * 3 do
			local x = -width / 2 + (i - 0.5) * width / (span * 3)
			obstaclePart({ Name = "Leaf", Size = Vector3.new(1.6, 1, 1.6), CFrame = CFrame.new(x, bottom + beamH + 0.4, -t.Depth / 2 + rng:NextNumber(-0.3, 0.3)), Color = pick(c.Leaves, rng) }, model)
		end
	elseif typeName == "Rock" then
		local h = t.Height :: number
		obstaclePart({ Name = "RockBlock", Size = Vector3.new(width - 1, h * 0.75, t.Depth), CFrame = CFrame.new(0, h * 0.375, -t.Depth / 2) * CFrame.Angles(0, math.rad(rng:NextNumber(-6, 6)), 0), Color = c.Rock }, model)
		obstaclePart({ Name = "RockTop", Size = Vector3.new(width * 0.6, h * 0.3, t.Depth * 0.7), CFrame = CFrame.new(rng:NextNumber(-1, 1), h * 0.85, -t.Depth / 2), Color = c.RockDark }, model)
		obstaclePart({ Name = "RockMoss", Size = Vector3.new(width * 0.4, 0.5, t.Depth * 0.5), CFrame = CFrame.new(rng:NextNumber(-1.5, 1.5), h * 1.0 + 0.1, -t.Depth / 2), Color = rgb(90, 190, 60) }, model)
	elseif typeName == "Thorn" then
		local h = t.Height :: number
		obstaclePart({ Name = "ThornBush", Size = Vector3.new(width - 1, h * 0.8, t.Depth), CFrame = CFrame.new(0, h * 0.4, -t.Depth / 2), Color = c.Thorn }, model)
		obstaclePart({ Name = "ThornTop", Size = Vector3.new(width * 0.6, h * 0.3, t.Depth * 0.7), CFrame = CFrame.new(0, h * 0.9, -t.Depth / 2), Color = c.Thorn }, model)
		for i = 1, 6 do
			local x = rng:NextNumber(-width / 2 + 1, width / 2 - 1)
			local y = rng:NextNumber(1, h * 0.9)
			obstaclePart({ Name = "Spike", Size = Vector3.new(0.6, 0.6, 1.4), CFrame = CFrame.new(x, y, 0.4) * CFrame.Angles(math.rad(45), 0, math.rad(45)), Color = c.ThornSpike }, model)
		end
	else
		error(`Forest.buildObstacle : type inconnu {typeName}`)
	end
	return finish(model, CFrame.new())
end

-- Socle du segment : 3 voies, séparations, bordures en rondins, sol de forêt de chaque côté.
function Forest.buildShell(): Model
	local L = RunConfig.segmentLength()
	local c = Forest.Colors
	local model = Instance.new("Model")
	model.Name = "Shell"
	local half = RunConfig.trackHalfWidth()
	-- Socle découpé en tronçons de BendStrip studs : chacun peut s'incliner séparément pour le
	-- « monde courbé » de la caméra (IMP-009). Tronçons jointifs, rendu identique à plat.
	local strip = RunConfig.BendStrip
	for i = 0, math.floor(L / strip) - 1 do
		local z = -(i + 0.5) * strip
		for lane = 1, RunConfig.LaneCount do
			makePart({
				Name = "Lane",
				Size = Vector3.new(RunConfig.LaneWidth, 4, strip),
				CFrame = CFrame.new(RunConfig.laneX(lane), -2, z),
				Color = if lane == 2 then c.LaneCenter else c.Lane,
				Studs = true,
			}, model)
		end
		for lane = 1, RunConfig.LaneCount - 1 do
			makeDecor({
				Name = "Divider",
				Size = Vector3.new(0.4, 0.1, strip),
				CFrame = CFrame.new(RunConfig.laneX(lane) + RunConfig.LaneWidth / 2, 0.05, z),
				Color = c.Divider,
			}, model)
		end
		for _, side in { -1, 1 } do
			makePart({ Name = "Curb", Size = Vector3.new(1, 1.2, strip), CFrame = CFrame.new(side * (half + 0.5), 0.6 - 0.6, z), Color = c.Curb }, model)
			-- Sol : bande proche (plus claire) puis forêt, jusque sous l'eau.
			makePart({ Name = "GroundNear", Size = Vector3.new(24, 20, strip), CFrame = CFrame.new(side * (half + 1 + 12), -10, z), Color = c.GroundNear, Studs = true }, model)
			makePart({ Name = "GroundFar", Size = Vector3.new(60, 20, strip), CFrame = CFrame.new(side * (half + 25 + 30), -10, z), Color = c.GroundFar, Studs = true }, model)
		end
		-- Fond sous les voies (masque l'eau entre le sol et les voies).
		makePart({ Name = "Underside", Size = Vector3.new(half * 2 + 2, 16, strip), CFrame = CFrame.new(0, -12, z), Color = c.Cliff }, model)
	end
	return finish(model, CFrame.new(0, 0, -L / 2))
end

-- Arbre stylisé. style : « round », « tall », « magic ».
local function tree(pos: Vector3, style: string, rng: Random, parent: Instance)
	local c = Forest.Colors
	local s = rng:NextNumber(0.9, 1.35)
	local trunkH = (if style == "tall" then 10 else 7) * s
	local base = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, math.pi / 2), 0)
	makeDecor({ Name = "Trunk", Size = Vector3.new(2.4 * s, trunkH, 2.4 * s), CFrame = base * CFrame.new(0, trunkH / 2, 0), Color = if style == "magic" then c.TrunkDark else c.Trunk }, parent)
	local leaf = if style == "magic" then pick(c.Magic, rng) else pick(c.Leaves, rng)
	if style == "tall" then
		for i, w in { 9, 6.5, 4 } do
			makeDecor({ Name = "Leaves", Size = Vector3.new(w, 3.4, w) * s, CFrame = base * CFrame.new(0, trunkH + (i - 1) * 3.2 * s, 0), Color = leaf, Studs = true, CastShadow = i == 1 }, parent)
		end
	else
		makeDecor({ Name = "Leaves", Size = Vector3.new(10, 7, 10) * s, CFrame = base * CFrame.new(0, trunkH + 3 * s, 0), Color = leaf, Studs = true, CastShadow = true }, parent)
		makeDecor({ Name = "LeavesTop", Size = Vector3.new(6, 4, 6) * s, CFrame = base * CFrame.new(1 * s, trunkH + 8 * s, -1 * s), Color = leaf, Studs = true }, parent)
	end
	if style == "magic" then
		for _ = 1, 2 do
			makeDecor({
				Name = "Firefly",
				Size = Vector3.new(0.5, 0.5, 0.5),
				CFrame = base * CFrame.new(rng:NextNumber(-6, 6), trunkH + rng:NextNumber(-2, 6), rng:NextNumber(-6, 6)),
				Color = c.Firefly,
				Material = Enum.Material.Neon,
			}, parent)
		end
	end
end

local function mushroom(pos: Vector3, rng: Random, parent: Instance)
	local c = Forest.Colors
	local s = rng:NextNumber(0.8, 1.6)
	local stemH = 4 * s
	makeDecor({ Name = "Stem", Size = Vector3.new(1.6, stemH, 1.6) * Vector3.new(s, 1, s), CFrame = CFrame.new(pos + Vector3.new(0, stemH / 2, 0)), Color = c.MushroomStem }, parent)
	local cap = pick(c.MushroomCaps, rng)
	makeDecor({ Name = "Cap", Size = Vector3.new(6, 2.2, 6) * s, CFrame = CFrame.new(pos + Vector3.new(0, stemH + 1.1 * s, 0)), Color = cap, CastShadow = true }, parent)
	for _ = 1, 3 do
		makeDecor({
			Name = "Dot",
			Size = Vector3.new(1, 0.3, 1) * s,
			CFrame = CFrame.new(pos + Vector3.new(rng:NextNumber(-2, 2) * s, stemH + 2.3 * s, rng:NextNumber(-2, 2) * s)),
			Color = Color3.new(1, 1, 1),
		}, parent)
	end
end

local function bush(pos: Vector3, rng: Random, parent: Instance)
	local c = Forest.Colors
	local s = rng:NextNumber(0.8, 1.3)
	local col = pick(c.Leaves, rng)
	makeDecor({ Name = "BushBlock", Size = Vector3.new(4, 3, 4) * s, CFrame = CFrame.new(pos + Vector3.new(0, 1.5 * s, 0)), Color = col, Studs = true }, parent)
	makeDecor({ Name = "BushBlock", Size = Vector3.new(3, 2.4, 3) * s, CFrame = CFrame.new(pos + Vector3.new(1.6 * s, 1.2 * s, 1.2 * s)), Color = col, Studs = true }, parent)
end

local function rock(pos: Vector3, rng: Random, parent: Instance)
	local c = Forest.Colors
	local s = rng:NextNumber(0.8, 1.6)
	makeDecor({ Name = "RockBlock", Size = Vector3.new(4, 2.6, 3.4) * s, CFrame = CFrame.new(pos + Vector3.new(0, 1.3 * s, 0)) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0), Color = c.Rock }, parent)
	makeDecor({ Name = "RockBlock", Size = Vector3.new(2.2, 1.6, 2) * s, CFrame = CFrame.new(pos + Vector3.new(2.2 * s, 0.8 * s, 0.8 * s)), Color = c.RockDark }, parent)
end

local function flowers(pos: Vector3, rng: Random, parent: Instance)
	local c = Forest.Colors
	for _ = 1, 2 do
		local p = pos + Vector3.new(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5))
		makeDecor({ Name = "FlowerStem", Size = Vector3.new(0.3, 1.4, 0.3), CFrame = CFrame.new(p + Vector3.new(0, 0.7, 0)), Color = rgb(70, 160, 60) }, parent)
		makeDecor({ Name = "Bloom", Size = Vector3.new(1, 0.6, 1), CFrame = CFrame.new(p + Vector3.new(0, 1.5, 0)), Color = pick(c.Flowers, rng) }, parent)
	end
end

local function roots(pos: Vector3, side: number, rng: Random, parent: Instance)
	local c = Forest.Colors
	-- Racine décorative qui serpente le long de la bordure, hors des voies.
	for i = 0, 2 do
		makeDecor({
			Name = "Root",
			Size = Vector3.new(1.2, rng:NextNumber(0.8, 1.6), 3.5),
			CFrame = CFrame.new(pos + Vector3.new(side * i * 0.9, 0.5, -i * 3)) * CFrame.Angles(0, side * 0.35, 0),
			Color = c.TrunkDark,
		}, parent)
	end
end

local function crystal(pos: Vector3, rng: Random, parent: Instance)
	local c = Forest.Colors
	makeDecor({ Name = "CrystalBase", Size = Vector3.new(2.4, 0.8, 2.4), CFrame = CFrame.new(pos + Vector3.new(0, 0.4, 0)), Color = c.RockDark }, parent)
	makeDecor({ Name = "Crystal", Size = Vector3.new(1, rng:NextNumber(2.5, 4), 1), CFrame = CFrame.new(pos + Vector3.new(0, 2.2, 0)) * CFrame.Angles(0, 0.6, 0.2), Color = c.Glow, Material = Enum.Material.Neon }, parent)
end

-- Décor d'une variante (graine fixe par variante). Rien ne dépasse dans les voies : tout est
-- placé à partir du bord du parcours (même écart qu'avec 3 voies, décalé de `off`). Les arbres
-- proches sont écartés de GuardianClearance en plus : leur feuillage (≤ 13,5 de large) laisse un
-- couloir libre de ±31 studs pour le futur gardien (IMP-011).
-- Colline cubique d'arrière-plan : pied et terre en deux tons, chapeau d'herbe à studs.
-- `x0` = face intérieure (côté piste), `side` = -1 / 1, z de `z0` à `z0 - length`.
local function backHill(side: number, x0: number, depth: number, z0: number, length: number, height: number, rng: Random, parent: Instance)
	local c = Forest.Colors
	local b = Forest.Backdrop
	local xc = side * (x0 + depth / 2)
	local zc = z0 - length / 2
	local cap = 3
	local dirtTop = height - cap
	local split = dirtTop / 2
	local shade = rng:NextInteger(1, 2)
	makeDecor({ Name = "BackDirt", Size = Vector3.new(depth, split - b.Bottom, length), CFrame = CFrame.new(xc, (split + b.Bottom) / 2, zc), Color = c.BackDirt[shade] }, parent)
	makeDecor({ Name = "BackDirt", Size = Vector3.new(depth, dirtTop - split, length), CFrame = CFrame.new(xc, (dirtTop + split) / 2, zc), Color = c.BackDirt[3 - shade], Studs = true }, parent)
	-- Herbe un peu débordante côté piste, comme le rebord des collines du hub.
	makeDecor({ Name = "BackGrass", Size = Vector3.new(depth + 1, cap, length), CFrame = CFrame.new(xc - side * 0.5, height - cap / 2, zc), Color = pick(c.BackGrass, rng), Studs = true }, parent)
	if rng:NextNumber() < b.TreeChance then
		tree(Vector3.new(side * (x0 + depth * rng:NextNumber(0.3, 0.7)), height, zc + rng:NextNumber(-length / 4, length / 4)), if rng:NextNumber() < 0.5 then "tall" else "round", rng, parent)
	end
end

-- Rangée de collines jointives sur toute la longueur du segment, hauteurs variées.
local function backRow(side: number, off: number, inner: { number }, depth: { number }, length: { number }, heights: { number }, rng: Random, parent: Instance)
	local L = RunConfig.segmentLength()
	local z = 0
	local previous = 0
	while z > -L do
		local len = math.min(rng:NextNumber(length[1], length[2]), z + L)
		local h = pick(heights, rng)
		if h == previous then -- deux collines voisines jamais à la même hauteur : silhouette en escalier
			h += 4
		end
		previous = h
		backHill(side, off + rng:NextNumber(inner[1], inner[2]), rng:NextNumber(depth[1], depth[2]), z, len, h, rng, parent)
		z -= len
	end
end

function Forest.buildDecor(variant: number): Model
	local L = RunConfig.segmentLength()
	local rng = Random.new(7000 + variant)
	local model = Instance.new("Model")
	model.Name = "Decor" .. variant
	-- Les variantes paires sont plus « magiques » (clairières), les impaires plus denses en arbres.
	local magicChance = if variant % 2 == 0 then 0.35 else 0.12
	local mushroomCount = if variant % 3 == 0 then 4 else 2
	local edge = RunConfig.trackHalfWidth()
	local off = edge - 15 -- décalage depuis la largeur à 3 voies (15 studs de demi-largeur)
	local treeOff = off + RunConfig.GuardianClearance
	for _, side in { -1, 1 } do
		-- Rangée proche.
		local z = -rng:NextNumber(4, 18)
		while z > -L + 6 do
			local style = if rng:NextNumber() < magicChance then "magic" elseif rng:NextNumber() < 0.35 then "tall" else "round"
			tree(Vector3.new(side * (treeOff + rng:NextNumber(22, 30)), 0, z), style, rng, model)
			z -= rng:NextNumber(24, 34)
		end
		-- Rangée lointaine (silhouette de forêt).
		z = -rng:NextNumber(10, 30)
		while z > -L + 10 do
			tree(Vector3.new(side * (off + rng:NextNumber(46, 78)), 0, z), if rng:NextNumber() < 0.5 then "tall" else "round", rng, model)
			z -= rng:NextNumber(36, 50)
		end
		for _ = 1, mushroomCount do
			mushroom(Vector3.new(side * (off + rng:NextNumber(34, 44)), 0, -rng:NextNumber(10, L - 10)), rng, model)
		end
		for _ = 1, 4 do
			bush(Vector3.new(side * (off + rng:NextNumber(19, 40)), 0, -rng:NextNumber(5, L - 5)), rng, model)
		end
		for _ = 1, 2 do
			rock(Vector3.new(side * (off + rng:NextNumber(20, 42)), 0, -rng:NextNumber(5, L - 5)), rng, model)
		end
		for _ = 1, 3 do
			flowers(Vector3.new(side * (off + rng:NextNumber(18, 36)), 0, -rng:NextNumber(5, L - 5)), rng, model)
		end
		for _ = 1, 2 do
			roots(Vector3.new(side * (edge + 2.5), 0, -rng:NextNumber(10, L - 20)), side, rng, model)
		end
		crystal(Vector3.new(side * (off + rng:NextNumber(30, 44)), 0, -rng:NextNumber(10, L - 10)), rng, model)
	end
	-- Arrière-plan (IMP-012), avec son propre générateur : le décor existant reste identique.
	local back = Random.new(9000 + variant)
	local b = Forest.Backdrop
	for _, side in { -1, 1 } do
		backRow(side, off, b.NearInner, b.NearDepth, b.NearLength, b.NearHeights, back, model)
		backRow(side, off, b.FarInner, b.FarDepth, b.FarLength, b.FarHeights, back, model)
	end
	return finish(model, CFrame.new(0, 0, -L / 2))
end

return Forest
