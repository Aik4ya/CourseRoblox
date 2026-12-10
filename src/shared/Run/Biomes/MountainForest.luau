--!strict
-- Biome 6 : Forêt montagneuse (IMP-117, PR-003). Même structure que Biomes/Highlands.luau.
--   * de 5 000 à 6 000 m ;
--   * transition depuis les hautes terres de 4 900 à 5 100 m (variantes 7 et 8) ;
--   * forêt verte gagnée par une énergie cristalline : arbres et rochers à cristaux, ruisseau turquoise le long de la
--     piste, cascades, collines rondes ; cristaux cyan, sève turquoise ;
--   * obstacles : mêmes mécanismes que les hautes terres (sauter, glisser, éviter, chutes, rouleau, jet annoncé), avec
--     leurs propres modèles et leurs propres configurations. Aucune mécanique nouvelle ;
--   * bifurcation de 5 650 à 5 900 m ; difficulté et vitesse : Difficulty.luau.
-- Première version : le décor sera enrichi ensuite par Aik4ya. Modèles : art/blender/mountain_forest_props.py.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(script.Parent.Parent.RunConfig)
local Common = require(script.Parent.Common)
local Highlands = require(script.Parent.Highlands)
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)
local VfxPresets = require(script.Parent.Parent.VfxPresets)
local Props: { [string]: VoxelModel.VoxelData } = require(script.Parent.MountainForestProps) :: any

local makeDecor = PartUtil.makeDecor
local propParts = VfxPresets.propParts
local largest = VfxPresets.largest
local byColor = VfxPresets.byColor
local vfx = VfxPresets.attach

-- Couleurs des props (mountain_forest_props.py) : lueurs cyan (cristal) et turquoise (sève), eau et écume (IMP-128).
local CYAN, SAP, WATER, FOAM = "28dcff", "14e6b4", "28b4d2", "e4faff"

local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local H = Highlands.Props

local MountainForest = {}

MountainForest.Id = "MountainForest"
MountainForest.DisplayName = "Forêt montagneuse"
MountainForest.LengthMeters = 1500 -- +500 m toutes les 5 zones (décision du propriétaire du 2026-12-10, IMP-161)

MountainForest.Colors = {
	-- Socle (Common.buildShell) : pierre claire à peine verte, bordures de mousse sombre.
	Lane = rgb(164, 194, 172),
	LaneCenter = rgb(178, 206, 184),
	Divider = rgb(238, 250, 242),
	Curb = rgb(40, 112, 84),
	GroundNear = rgb(46, 168, 92),
	GroundFar = rgb(34, 146, 84),
	Cliff = rgb(84, 102, 96),
	Rock = { rgb(130, 148, 142), rgb(98, 116, 110), rgb(168, 186, 178) },
	Wood = rgb(122, 90, 70),
	Crystal = rgb(82, 200, 230),
	CrystalLight = rgb(180, 242, 252),
	Glow = rgb(40, 220, 255),
	Water = rgb(40, 180, 210),
	WaterDeep = rgb(16, 84, 110),
	Foam = rgb(228, 250, 255),
	Warning = rgb(255, 170, 40),
}

MountainForest.Ambience = {
	Tint = rgb(242, 255, 250), -- plein jour, à peine frais
}

-- Collines et montagnes toutes vertes, aussi hautes que celles des hautes terres : la courbure du monde abaisse les côtés.
MountainForest.Backdrop = {
	NearInner = { 84, 94 },
	NearDepth = { 30, 45 },
	NearLength = { 36, 60 },
	FarInner = { 125, 140 },
	FarDepth = { 40, 60 },
	FarLength = { 50, 85 },
	Bottom = -30,
	DecorChance = 0.55,
	WaterfallChance = 0.35,
}

---------------------------------------------------------------------------
-- Obstacles (mêmes mécanismes et mêmes dimensions que Highlands.luau)
---------------------------------------------------------------------------

export type ObstacleType = Highlands.ObstacleType

MountainForest.ObstacleTypes = {
	CrystalRock = { Kind = "Wall", Height = 9, Depth = 6 } :: ObstacleType,
	CrystalTrunk = { Kind = "Wall", Height = 15, Depth = 4 } :: ObstacleType,
	CrystalCluster = { Kind = "Wall", Height = 12, Depth = 5 } :: ObstacleType,
	Stream = { Kind = "Low", Height = 1, Depth = 5 } :: ObstacleType, -- ruisseau
	RootLog = { Kind = "Low", Height = 2.4, Depth = 4 } :: ObstacleType, -- racine couchée
	CrystalSheet = { Kind = "Low", Height = 1, Depth = 8, Erupt = true } :: ObstacleType, -- plaque de cristal qui se brise
	LowBranch = { Kind = "High", Bottom = 3.6, Depth = 5 } :: ObstacleType, -- branche basse
	Torrent = { Kind = "Wall", Height = 1, Depth = 30 } :: ObstacleType, -- torrent de part et d'autre d'un gué
	CrystalFall = { Kind = "Wall", Height = 7, Depth = 6, Fall = true } :: ObstacleType, -- cristaux qui tombent
	RollingGeode = { Kind = "Wall", Height = 7, Depth = 7, RollShift = 36, RollSpeed = 15 } :: ObstacleType,
	Spring = { Kind = "Wall", Height = 10, Depth = 5, Erupt = true } :: ObstacleType, -- source qui jaillit
}

MountainForest.PrepDistance = Highlands.PrepDistance
MountainForest.EruptDistance = Highlands.EruptDistance
MountainForest.Fall = Highlands.Fall

MountainForest.CodeTypes = {
	J = { "Stream", "RootLog", "CrystalSheet" },
	S = { "LowBranch" },
	W = { "CrystalRock", "CrystalTrunk", "CrystalCluster" },
	V = { "Torrent" },
	F = { "CrystalFall" },
	R = { "RollingGeode" },
	G = { "Spring" },
}

MountainForest.SingleLaneTypes = { CrystalRock = true, CrystalTrunk = true, CrystalCluster = true, CrystalFall = true, RollingGeode = true, Spring = true }

MountainForest.Fork = {
	StartMeters = 650,
	EndMeters = 900,
	Offset = 40,
	Ramp = 150,
}

-- Configurations sur 5 voies, Z = début de rangée (studs). Jouabilité vérifiée au chargement (ObstacleGenerator).
MountainForest.Patterns = {
	-- Niveau 1
	{ Name = "Ruisseau", Difficulty = 1, Rows = { { Z = 0, Lanes = { "J", "J", "J", "J", "J" } } } },
	{ Name = "BrancheBasse", Difficulty = 1, Rows = { { Z = 0, Lanes = { "S", "S", "S", "S", "S" } } } },
	{ Name = "PorteDeCristal", Difficulty = 1, Rows = { { Z = 0, Lanes = { "W", ".", ".", ".", "W" } } } },
	{ Name = "Clairiere", Difficulty = 1, Rows = { { Z = 0, Lanes = { "W", "W", ".", ".", "." } }, { Z = 45, Lanes = { ".", ".", ".", "W", "W" } } } },
	{ Name = "GrandGue", Difficulty = 1, Rows = { { Z = 0, Lanes = { "V", "V", ".", ".", "." } } } },
	-- Niveau 2
	{ Name = "GueADroite", Difficulty = 2, Rows = { { Z = 0, Lanes = { "V", "V", "V", ".", "." } } } },
	{ Name = "SousBois", Difficulty = 2, Rows = { { Z = 0, Lanes = { "W", "S", "S", "S", "W" } }, { Z = 45, Lanes = { ".", "J", "J", "J", "." } } } },
	{ Name = "Sources", Difficulty = 2, Rows = { { Z = 0, Lanes = { ".", "G", ".", "G", "." } }, { Z = 45, Lanes = { "J", "J", "J", "J", "J" } } } },
	{ Name = "PluieDeCristal", Difficulty = 2, Rows = { { Z = 0, Lanes = { ".", "F", ".", "F", "." } }, { Z = 45, Lanes = { "F", ".", ".", ".", "F" } } } },
	{ Name = "GeodeEnPente", Difficulty = 2, Rows = { { Z = 0, Lanes = { ".", "W", ".", "W", "." } }, { Z = 45, Lanes = { "R", ".", ".", ".", "R" } } } },
	{ Name = "DeuxRives", Difficulty = 2, Rows = { { Z = 0, Lanes = { ".", "W", "W", "W", "." } }, { Z = 45, Lanes = { "S", "S", "S", "S", "S" } } } },
	-- Niveau 3
	{ Name = "GueSousLesCristaux", Difficulty = 3, Rows = { { Z = 0, Lanes = { ".", "V", "V", "V", "." } }, { Z = 60, Lanes = { "F", ".", "F", ".", "F" } } } },
	{
		Name = "RacinesEtBranches",
		Difficulty = 3,
		Rows = { { Z = 0, Lanes = { "J", "J", "W", "J", "J" } }, { Z = 45, Lanes = { "S", "S", "S", "S", "S" } }, { Z = 90, Lanes = { ".", "W", ".", "W", "." } } },
	},
	{
		Name = "SentierQuiSerpente",
		Difficulty = 3,
		Rows = { { Z = 0, Lanes = { ".", ".", "W", "W", "W" } }, { Z = 45, Lanes = { "W", ".", ".", "W", "W" } }, { Z = 90, Lanes = { "W", "W", ".", ".", "W" } } },
	},
	{
		Name = "ValseDesSources",
		Difficulty = 3,
		Rows = { { Z = 0, Lanes = { "G", ".", "G", ".", "G" } }, { Z = 45, Lanes = { ".", "G", ".", "G", "." } }, { Z = 90, Lanes = { "J", "J", "J", "J", "J" } } },
	},
	{
		Name = "DeuxGeodes",
		Difficulty = 3,
		Rows = { { Z = 0, Lanes = { "S", "S", "S", "S", "S" } }, { Z = 45, Lanes = { "W", ".", "W", ".", "W" } }, { Z = 90, Lanes = { ".", "R", ".", "R", "." } } },
	},
	-- Niveau 4
	{
		Name = "TorrentEtroit",
		Difficulty = 4,
		Rows = { { Z = 0, Lanes = { "V", ".", "V", "V", "V" } }, { Z = 60, Lanes = { "W", ".", "J", ".", "W" } }, { Z = 105, Lanes = { ".", "W", ".", "W", "." } } },
	},
	{
		Name = "ForetVivante",
		Difficulty = 4,
		Rows = {
			{ Z = 0, Lanes = { "W", "J", "W", "J", "W" } },
			{ Z = 45, Lanes = { "G", ".", ".", ".", "G" } },
			{ Z = 90, Lanes = { "S", "W", "S", "W", "S" } },
			{ Z = 135, Lanes = { ".", "F", ".", "F", "." } },
		},
	},
	{
		Name = "OrageDeCristal",
		Difficulty = 4,
		Rows = {
			{ Z = 0, Lanes = { "F", ".", "F", "F", "." } },
			{ Z = 45, Lanes = { ".", "F", "F", ".", "F" } },
			{ Z = 90, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 130, Lanes = { "W", ".", "W", ".", "W" } },
		},
	},
	{
		Name = "RacinesGeantes",
		Difficulty = 4,
		Rows = {
			{ Z = 0, Lanes = { "S", "S", "S", "S", "S" } },
			{ Z = 40, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 85, Lanes = { "W", "W", ".", "W", "W" } },
			{ Z = 130, Lanes = { ".", ".", "R", ".", "." } },
		},
	},
	-- Niveau 5
	{
		Name = "DoubleTorrent",
		Difficulty = 5,
		Rows = { { Z = 0, Lanes = { "V", "V", ".", "V", "V" } }, { Z = 60, Lanes = { "G", ".", "W", ".", "G" } }, { Z = 105, Lanes = { "V", ".", "V", ".", "V" } } },
	},
	{
		Name = "CoeurDeLaForet",
		Difficulty = 5,
		Rows = {
			{ Z = 0, Lanes = { "J", "W", "S", "W", "J" } },
			{ Z = 45, Lanes = { ".", "F", ".", "F", "." } },
			{ Z = 90, Lanes = { "W", "S", "W", "S", "W" } },
			{ Z = 135, Lanes = { ".", "G", "R", "G", "." } },
		},
	},
	{
		Name = "EnergieLiberee",
		Difficulty = 5,
		Rows = {
			{ Z = 0, Lanes = { "G", "J", "G", "J", "G" } },
			{ Z = 40, Lanes = { "F", ".", "W", ".", "F" } },
			{ Z = 85, Lanes = { "S", "S", "S", "S", "S" } },
			{ Z = 130, Lanes = { "W", ".", "F", ".", "W" } },
		},
	},
}

MountainForest.DecorVariants = 6
-- Variantes de transition : 7 = dernier segment des hautes terres (la forêt arrive), 8 = premier segment de la forêt.
MountainForest.TransitionSteps = 2

-- Repères par variante (mêmes règles que Highlands.Voxel : couloir de ±31 studs libre, rien sous 34 studs au-dessus).
MountainForest.Voxel = {
	ObstacleScale = 0.5,
	Landmarks = {
		[1] = { { Prop = "MfArch1", Z = 0.5 } },
		[2] = { { Prop = "MfWaterfall1", Z = 0.3, Side = 1, X = 50 }, { Prop = "MfHeart1", Z = 0.72, Side = -1, X = 46 } },
		[3] = { { Prop = "MfArch2", Z = 0.5 } },
		[4] = { { Prop = "MfHeart2", Z = 0.3, Side = 1, X = 44 }, { Prop = "MfWaterfall2", Z = 0.72, Side = -1, X = 50 } },
		[5] = { { Prop = "MfArch3", Z = 0.5 } },
		[6] = { { Prop = "MfWaterfall3", Z = 0.3, Side = -1, X = 50 }, { Prop = "MfHeart3", Z = 0.72, Side = 1, X = 44 } },
	} :: { [number]: { { Prop: string, Z: number, Side: number?, X: number? } } },
	Clearance = 30,
}

---------------------------------------------------------------------------
-- Constructions
---------------------------------------------------------------------------

local function pick<T>(list: { T }, rng: Random): T
	return list[rng:NextInteger(1, #list)]
end

local function obstaclePart(props: PartUtil.PartProps, parent: Instance): Part
	local p = makeDecor(props, parent) -- sans collision physique : collisions logiques
	p.CastShadow = props.Material ~= NEON
	return p
end

local function hidden(props: PartUtil.PartProps, parent: Instance): Part
	local p = obstaclePart(props, parent)
	p.Transparency = 1
	return p
end

local function finish(model: Model, pivot: CFrame): Model
	model.WorldPivot = pivot
	return model
end

local function prop(name: string, scale: number, cframe: CFrame, parent: Instance, shadow: boolean?): Model
	local data = Props[name]
	assert(data, `MountainForest : prop voxel inconnu {name}`)
	return VoxelModel.build(data, scale, cframe, parent, { CanCollide = false, CastShadow = shadow })
end

-- Plus grand bloc d'une couleur, parmi les blocs lumineux (glow) ou ordinaires.
local function partOf(model: Model, hex: string, glow: boolean): BasePart?
	return largest(byColor(propParts(model, glow), hex))
end

-- Obstacle de type `typeName` couvrant `span` voies voisines. Repère : face avant en z = 0, vers -z.
-- Pièces animées par TrackGenerator : « Prep » et « Jet » (invisibles au repos), « Rock » (chute), « RollDust ».
function MountainForest.buildObstacle(typeName: string, span: number, rng: Random): Model
	local model = Instance.new("Model")
	model.Name = typeName
	local c = MountainForest.Colors
	local t = MountainForest.ObstacleTypes[typeName]
	assert(t, `MountainForest.buildObstacle : type inconnu {typeName}`)
	local width = span * RunConfig.LaneWidth - 1
	local d = t.Depth
	local scale = MountainForest.Voxel.ObstacleScale
	local v = rng:NextInteger(1, 3)

	if typeName == "Torrent" then
		-- Trois tronçons courts à la suite : la courbure de l'horizon abaisse chaque pièce selon son centre.
		local len = (d - 1) / 3
		for k = 1, 3 do
			local piece = prop(`Torrent{k}_{span}`, scale, CFrame.new(0, 0, -0.5 - (k - 0.5) * len), model)
			if k == 2 then
				vfx("StreamSplash", partOf(piece, WATER, false), math.min(span, 3) * 0.7) -- écume du torrent (IMP-128)
			end
		end
		for _, z in { -0.4, -d + 0.4 } do
			obstaclePart({ Name = "Edge", Size = Vector3.new(width + 0.6, 1, 0.8), CFrame = CFrame.new(0, 0.5, z), Color = c.Foam }, model)
		end
		return finish(model, CFrame.new())
	elseif typeName == "CrystalFall" then
		-- Cercle d'alerte orange toujours visible ; les cristaux (« Rock ») tombent.
		local ring = 7.4
		for _, s in { -1, 1 } do
			obstaclePart({ Name = "Warning", Size = Vector3.new(ring, 0.25, 0.7), CFrame = CFrame.new(0, 0.12, -d / 2 + s * ring / 2), Color = c.Warning, Material = NEON }, model)
			obstaclePart({ Name = "Warning", Size = Vector3.new(0.7, 0.25, ring), CFrame = CFrame.new(s * ring / 2, 0.12, -d / 2), Color = c.Warning, Material = NEON }, model)
		end
		local rock = prop(`CrystalFall{v}`, scale, CFrame.new(0, 0, -d / 2), model, true)
		rock.Name = "Rock"
		rock.WorldPivot = CFrame.new(0, (t.Height :: number) / 2, -d / 2)
		vfx("ShardTrail", largest(propParts(rock, false))) -- traînée scintillante pendant la chute (IMP-128)
		return finish(model, CFrame.new())
	end

	local wide = typeName == "Stream" or typeName == "RootLog" or typeName == "CrystalSheet" or typeName == "LowBranch"
	local voxel = prop(if wide then `{typeName}{v}_{span}` else typeName .. v, scale, CFrame.new(0, 0, -d / 2), model, true)
	if typeName == "RollingGeode" then
		local dust = vfx("GeodeRoll", largest(propParts(voxel, false)))
		if dust then
			dust.Name = "RollDust" -- allumé par TrackGenerator pendant qu'elle roule
			dust.Enabled = false
		end
		return finish(model, CFrame.new(0, (t.Height :: number) / 2, -d / 2)) -- pivot au centre de la boule
	elseif typeName == "CrystalSheet" then
		-- « Prep » : la plaque s'illumine ; « Jet » : elle cède, bassin sombre bordé d'éclats (à sauter).
		for i = 1, 3 do
			hidden({ Name = "Prep", Size = Vector3.new(width * 0.6, 0.26, 0.8), CFrame = CFrame.new(rng:NextNumber(-2, 2), 1, -i * d / 4), Color = c.Glow, Material = NEON }, model)
		end
		local hole = hidden({ Name = "Jet", Size = Vector3.new(width - 1, 0.5, d - 1.6), CFrame = CFrame.new(0, 1, -d / 2), Color = c.WaterDeep }, model)
		local burst = vfx("ShardBurst", hole, math.min(span, 3)) -- éclats qui jaillissent (IMP-128)
		if burst then
			burst.Enabled = false -- TrackGenerator l'allume avec la fosse
		end
		for _, z in { -0.5, -d + 0.5 } do
			hidden({ Name = "Jet", Size = Vector3.new(width, 1.4, 1), CFrame = CFrame.new(0, 0.7, z), Color = c.CrystalLight }, model)
		end
	elseif typeName == "Spring" then
		-- « Prep » : l'eau bouillonne ; « Jet » : colonne d'eau qui bloque la voie.
		for i = 1, 3 do
			hidden({ Name = "Prep", Size = Vector3.new(1.6, 1, 1.6), CFrame = CFrame.new((i - 2) * 1.7, 1.2, -d / 2 + (i % 2) * 0.8), Color = c.Foam }, model)
		end
		local h = t.Height :: number
		local column = hidden({ Name = "Jet", Size = Vector3.new(4, h - 1, 3.4), CFrame = CFrame.new(0, (h - 1) / 2 + 0.6, -d / 2), Color = c.Water }, model)
		local spray = vfx("SpringSpray", column) -- gerbe d'eau (IMP-128)
		if spray then
			spray.Enabled = false -- TrackGenerator l'allume avec le jet
		end
		hidden({ Name = "Jet", Size = Vector3.new(1.4, h - 1, 3.8), CFrame = CFrame.new(0.5, (h - 1) / 2 + 0.6, -d / 2), Color = c.Glow, Material = NEON }, model)
		hidden({ Name = "Jet", Size = Vector3.new(7, 1.6, 4.6), CFrame = CFrame.new(0, h - 0.4, -d / 2), Color = c.Foam }, model)
		hidden({ Name = "Jet", Size = Vector3.new(6.4, 1, 4.6), CFrame = CFrame.new(0, 1, -d / 2), Color = c.Foam }, model)
	elseif typeName == "CrystalRock" then
		vfx("SapGlint", largest(propParts(voxel, true)))
	elseif typeName == "CrystalCluster" then
		vfx("SapGlint", largest(propParts(voxel, true)))
		vfx("CrystalHum", partOf(voxel, CYAN, true)) -- halo qui bat (IMP-128)
	elseif typeName == "CrystalTrunk" then
		vfx("SapDrip", partOf(voxel, SAP, true)) -- sève qui coule (version 2)
		vfx("SapGlint", partOf(voxel, CYAN, true))
	elseif typeName == "Stream" then
		vfx("StreamSplash", partOf(voxel, WATER, false), math.min(span, 3) * 0.5)
	elseif typeName == "RootLog" then
		vfx("SapGlint", largest(propParts(voxel, true)), 0.6)
	elseif typeName == "LowBranch" then
		vfx("EmeraldLeaf", largest(propParts(voxel, false)), 0.1 * math.min(span, 3)) -- quelques feuilles qui tombent
		vfx("SapDrip", partOf(voxel, SAP, true))
	end
	return finish(model, CFrame.new())
end

-- Sol : herbe peinte de la Forêt verdoyante, teintée émeraude.
MountainForest.FloorTexture = "rbxassetid://123114754879894"
MountainForest.FloorTint = rgb(96, 206, 190)

function MountainForest.buildShell(): Model
	local shell = Common.buildShell(MountainForest.Colors)
	Common.paintFloor(shell, MountainForest.FloorTexture, MountainForest.FloorTint)
	return shell
end

---------------------------------------------------------------------------
-- Décor
---------------------------------------------------------------------------

-- Plaque d'herbe émeraude sur un sol voisin (transitions).
local function grass(x: number, z: number, w: number, l: number, parent: Instance)
	local part = makeDecor({ Name = "GroundPatch", Size = Vector3.new(w, 0.1, l), CFrame = CFrame.new(x, 0.03, z), Color = MountainForest.Colors.GroundNear, Studs = true }, parent)
	Common.paintPart(part, MountainForest.FloorTexture, nil, MountainForest.FloorTint)
end

-- Une des trois versions d'un prop, tournée au hasard.
local function plant(base: string, min: number, max: number, pos: Vector3, rng: Random, parent: Instance, shadow: boolean?): Model
	return prop(base .. rng:NextInteger(1, 3), rng:NextNumber(min, max), CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0), parent, shadow)
end

type Palette = typeof(Highlands.Palettes.RockHills)

local PALETTES = {
	Hills = { Dirt = { rgb(132, 156, 138), rgb(114, 140, 122) }, Cap = { rgb(64, 194, 108), rgb(98, 212, 120) }, Heights = { 20, 27, 34, 42 }, Deco = "tree" } :: Palette,
	Mountains = { Dirt = { rgb(78, 168, 124), rgb(66, 150, 112) }, Cap = { rgb(84, 196, 132), rgb(98, 206, 144) }, Heights = { 72, 90, 108, 126 }, Deco = "spire" } :: Palette,
}

-- Rangée de terrasses jointives (même méthode que les autres biomes) ; cascades sur la face tournée vers la piste.
local function backRow(side: number, inner: { number }, depth: { number }, length: { number }, paletteAt: (number) -> Palette, rng: Random, parent: Instance)
	local L = RunConfig.segmentLength()
	local off = RunConfig.trackHalfWidth() - 15
	local b = MountainForest.Backdrop
	local c = MountainForest.Colors
	local z, previous = 0, 0
	while z > -L do
		local len = math.min(rng:NextNumber(length[1], length[2]), z + L)
		local palette = paletteAt(-(z - len / 2) / L)
		local h = pick(palette.Heights, rng)
		if h == previous then
			h += 4
		end
		previous = h
		local x0 = off + rng:NextNumber(inner[1], inner[2])
		local dep = rng:NextNumber(depth[1], depth[2])
		local shade = rng:NextInteger(1, 2)
		Common.terrace(side, x0, dep, z, len, h, b.Bottom, palette.Dirt[shade], palette.Dirt[3 - shade], pick(palette.Cap, rng), parent)
		local green = palette.Deco == "tree" or palette.Deco == "spire"
		if green and len > 20 and rng:NextNumber() < b.WaterfallChance then
			local zw = z - len * rng:NextNumber(0.3, 0.7)
			makeDecor({ Name = "Waterfall", Size = Vector3.new(1, h + 0.4, 7), CFrame = CFrame.new(side * (x0 - 1.2), h / 2 + 0.2, zw), Color = c.Water }, parent)
			makeDecor({ Name = "Waterfall", Size = Vector3.new(1.2, h + 0.6, 1.2), CFrame = CFrame.new(side * (x0 - 1.3), h / 2 + 0.3, zw + 1.4), Color = c.Glow, Material = NEON }, parent)
		elseif green and rng:NextNumber() < b.DecorChance then
			local p = Vector3.new(side * (x0 + dep * rng:NextNumber(0.25, 0.6)), h, z - len / 2)
			-- Massifs simples (MfFar) : 1 à 3 = arbres, 4 à 6 = cristaux.
			local index = rng:NextInteger(1, 3) + (if palette.Deco == "spire" then 3 else 0)
			prop("MfFar" .. index, rng:NextNumber(0.9, 1.3), CFrame.new(p), parent)
		end
		z -= len
	end
end

local function backdrop(side: number, near: (number) -> Palette, far: (number) -> Palette, rng: Random, parent: Instance)
	local b = MountainForest.Backdrop
	backRow(side, b.NearInner, b.NearDepth, b.NearLength, near, rng, parent)
	backRow(side, b.FarInner, b.FarDepth, b.FarLength, far, rng, parent)
end

local function hills(_u: number): Palette
	return PALETTES.Hills
end

local function mountains(_u: number): Palette
	return PALETTES.Mountains
end

-- Ruisseau turquoise le long de la piste, au-delà du couloir du gardien : un tronçon par bande de courbure.
local function brook(side: number, u0: number, rng: Random, parent: Instance, free: (number, number) -> boolean)
	local c = MountainForest.Colors
	local strip = RunConfig.BendStrip
	local off = RunConfig.trackHalfWidth() - 15
	local count = math.floor(RunConfig.segmentLength() / strip)
	for i = math.floor(u0 * count), count - 1 do
		local z = -(i + 0.5) * strip
		if free(side, z) then
			local x = side * (off + 41 + 2.5 * math.sin(i * 1.05)) -- deux boucles par segment : raccord d'un segment à l'autre
			makeDecor({ Name = "BrookBank", Size = Vector3.new(11, 0.3, strip + 1), CFrame = CFrame.new(x, 0.1, z), Color = c.Rock[3] }, parent)
			local water = makeDecor({ Name = "Brook", Size = Vector3.new(8, 0.3, strip + 1.2), CFrame = CFrame.new(x, 0.2, z), Color = c.Water }, parent)
			makeDecor({ Name = "Brook", Size = Vector3.new(0.6, 0.3, rng:NextNumber(8, 15)), CFrame = CFrame.new(x + rng:NextNumber(-2.5, 2.5), 0.28, z + rng:NextNumber(-4, 4)), Color = c.Glow, Material = NEON }, parent)
			if i % 3 == 0 then
				vfx("BrookMote", water)
			end
		end
	end
end

-- Forêt sur la portion [u0, 1] du segment, d'un côté.
local function forestSide(side: number, u0: number, rng: Random, parent: Instance, free: (number, number) -> boolean)
	local L = RunConfig.segmentLength()
	local off = RunConfig.trackHalfWidth() - 15
	-- Bord de piste (hors du couloir de ±31) : petits éléments.
	local z = -u0 * L - rng:NextNumber(4, 14)
	while z > -L + 6 do
		if free(side, z) then
			local p = Vector3.new(side * (off + rng:NextNumber(28, 31)), 0, z)
			local r = rng:NextNumber()
			if r < 0.35 then
				plant("MfBush", 0.6, 0.9, p, rng, parent)
			elseif r < 0.88 then
				plant("MfPlant", 0.7, 1, p, rng, parent)
			else
				plant("MfRock", 0.5, 0.6, p, rng, parent)
			end
		end
		z -= rng:NextNumber(22, 34)
	end
	-- Derrière le ruisseau : arbres, formations de cristal et rochers.
	z = -u0 * L - rng:NextNumber(6, 18)
	while z > -L + 10 do
		if free(side, z) then
			local p = Vector3.new(side * (off + rng:NextNumber(58, 74)), 0, z)
			local r = rng:NextNumber()
			if r < 0.66 then
				plant("MfTree", 0.9, 1.25, p, rng, parent, true)
			elseif r < 0.84 then
				vfx("SapGlint", partOf(plant("MfSpire", 0.7, 1, p, rng, parent, true), CYAN, true), 0.5)
			else
				plant("MfRock", 0.9, 1.2, p, rng, parent, true)
			end
		end
		z -= rng:NextNumber(30, 44)
	end
end

local function always(_side: number, _z: number): boolean
	return true
end

-- Repères animés (IMP-128) : grands cristaux qui battent, sève qui coule des arbres géants, embruns des cascades,
-- spores qui montent des cœurs de la forêt.
local function animateLandmark(name: string, model: Model)
	local base = string.sub(name, 1, -2)
	vfx("CrystalHum", partOf(model, CYAN, true))
	if base == "MfArch" then
		for _, part in byColor(propParts(model, true), SAP) do
			if part.Size.Y > 4 then
				vfx("SapDrip", part, 0.5) -- veines de sève des troncs
			end
		end
		vfx("FallMist", partOf(model, FOAM, false)) -- pied des cascades de l'arche de roche
	elseif base == "MfWaterfall" then
		vfx("FallMist", partOf(model, FOAM, false), 1.5)
		vfx("BrookMote", partOf(model, WATER, false))
	elseif base == "MfHeart" then
		vfx("SporeRise", partOf(model, CYAN, true))
	end
end

-- Variante 7, posée sur le sol des HAUTES TERRES : l'herbe gagne la pierre, premiers arbres et cristaux.
local function transitionOut(rng: Random, back: Random, model: Model)
	local L = RunConfig.segmentLength()
	local off = RunConfig.trackHalfWidth() - 15
	local half = RunConfig.trackHalfWidth() + 1
	for _, side in { -1, 1 } do
		local z = -rng:NextNumber(4, 18)
		while z > -L + 10 do
			local u = -z / L
			local near = Vector3.new(side * (off + RunConfig.GuardianClearance + rng:NextNumber(22, 30)), 0, z)
			local far = Vector3.new(side * (off + rng:NextNumber(54, 74)), 0, z - 8)
			if rng:NextNumber() > u then
				H.bigRock(near, rng, model, 0.8)
				H.hoodoo(far, rng, model)
			else
				plant(if rng:NextNumber() < 0.5 then "MfBush" else "MfPlant", 0.7, 0.9, near, rng, model)
				plant("MfTree", 0.8, 1.1, far, rng, model, true)
			end
			z -= rng:NextNumber(28, 40)
		end
		z = -8
		while z > -L do
			local u = -z / L
			if u > 0.82 then
				grass(side * (half + 42), z - 6, 84, 13, model)
				z -= 12
			else
				for _ = 1, 2 do
					local w = 6 + u * 42
					grass(side * (half + rng:NextNumber(w / 2, 84 - w / 2)), z, w, 8 + u * 14, model)
				end
				z -= rng:NextNumber(14, 20)
			end
		end
		backdrop(side, function(u)
			return if u < 0.5 then Highlands.Palettes.RockHills else PALETTES.Hills
		end, function(u)
			return if u < 0.6 then Highlands.Palettes.Mountains else PALETTES.Mountains
		end, back, model)
	end
end

-- Variante 8, premier segment de la FORÊT : derniers rochers, le ruisseau commence.
local function transitionIn(rng: Random, back: Random, model: Model)
	local off = RunConfig.trackHalfWidth() - 15
	for _, side in { -1, 1 } do
		for i = 1, 3 do
			H.bigRock(Vector3.new(side * (off + rng:NextNumber(30, 36)), 0, -i * 22), rng, model, 0.6)
		end
		forestSide(side, 0.25, rng, model, always)
		brook(side, 0.25, rng, model, always)
		backdrop(side, hills, mountains, back, model)
	end
end

function MountainForest.buildDecor(variant: number): Model
	local L = RunConfig.segmentLength()
	local rng = Random.new(26000 + variant)
	local back = Random.new(27100 + variant)
	local model = Instance.new("Model")
	model.Name = "Decor" .. variant
	local dv = MountainForest.DecorVariants
	if variant == dv + 1 then
		transitionOut(rng, back, model)
	elseif variant == dv + 2 then
		transitionIn(rng, back, model)
	else
		local vx = MountainForest.Voxel
		local landmarks = vx.Landmarks[variant] or {}
		for _, landmark in landmarks do
			local z = -landmark.Z * L
			local cf = CFrame.new(0, 0, z)
			if landmark.Side then
				local pos = Vector3.new(landmark.Side * (RunConfig.trackHalfWidth() - 15 + (landmark.X or 0)), 0, z)
				cf = CFrame.lookAt(pos, pos - Vector3.new(landmark.Side, 0, 0)) -- l'avant regarde la piste
			end
			local voxel = prop(landmark.Prop, 1, cf, model, true)
			voxel:SetAttribute("OverTrack", not landmark.Side) -- retiré des bifurcations (Fork.shiftDecor)
			vfx("SapGlint", largest(propParts(voxel, true)), 2)
			animateLandmark(landmark.Prop, voxel)
		end
		local function free(side: number, z: number): boolean
			for _, landmark in landmarks do
				if (not landmark.Side or landmark.Side == side) and math.abs(z + landmark.Z * L) <= vx.Clearance then
					return false
				end
			end
			return true
		end
		for _, side in { -1, 1 } do
			forestSide(side, 0, rng, model, free)
			brook(side, 0, rng, model, free)
			backdrop(side, hills, mountains, back, model)
		end
	end
	return finish(model, CFrame.new(0, 0, -L / 2))
end

-- Bifurcation : haie régulière côté sûr, éclats de cristal côté risqué, torrent turquoise au fond du ravin.
-- `zone` : Fork.Zone (pas de require de Fork ici : il dépend de BiomeManager, qui charge ce module).
function MountainForest.decorateFork(model: Model, zone: any, index: number)
	local c = MountainForest.Colors
	local L = RunConfig.segmentLength()
	local strip = RunConfig.BendStrip
	local half = RunConfig.trackHalfWidth()
	local rng = Random.new(index * 59 + 5)
	for i = 0, math.floor(L / strip) - 1 do
		local a = index * L + (i + 0.5) * strip
		if a < zone.Start + zone.Def.Ramp or a > zone.End - zone.Def.Ramp then
			continue -- seulement sur la portion parallèle
		end
		local o = zone.Def.Offset
		local z = -(i + 0.5) * strip
		local xs = -(o + half + 2.4)
		makeDecor({ Name = "SafeHedge", Size = Vector3.new(2, 2, strip - 2), CFrame = CFrame.new(xs, 1, z), Color = c.GroundFar, Studs = true }, model)
		makeDecor({ Name = "SafeMarker", Size = Vector3.new(2.2, 3.4, 2.2), CFrame = CFrame.new(xs, 1.7, z), Color = if i % 2 == 0 then c.Wood else c.Rock[3] }, model)
		for _ = 1, 2 do
			local h = rng:NextNumber(3, 6)
			local lean = CFrame.Angles(math.rad(rng:NextNumber(-20, 20)), 0, math.rad(rng:NextNumber(-25, 10)))
			makeDecor({ Name = "Shard", Size = Vector3.new(1.4, h, 1.4), CFrame = CFrame.new(o + half + rng:NextNumber(3, 6), h * 0.4, z + rng:NextNumber(-11, 11)) * lean, Color = pick({ c.Crystal, c.CrystalLight }, rng) }, model)
		end
		local w = 2 * (o - half) - 3
		makeDecor({ Name = "RavineWater", Size = Vector3.new(w, 0.6, strip + 0.4), CFrame = CFrame.new(0, -6.6, z), Color = c.Water }, model)
		makeDecor({ Name = "RavineWater", Size = Vector3.new(1, 0.6, 14), CFrame = CFrame.new(rng:NextNumber(-w, w) * 0.35, -6.4, z), Color = c.Glow, Material = NEON }, model)
	end
end

-- Éléments repris par la transition vers les Montagnes enneigées (IMP-127).
MountainForest.plant = plant
MountainForest.Palettes = PALETTES

return MountainForest
