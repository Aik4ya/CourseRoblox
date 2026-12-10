--!strict
-- Biome 7 : Montagnes enneigées (IMP-127, PR-004). Même structure que Biomes/MountainForest.luau.
--   * de 6 000 à 7 000 m ;
--   * transition depuis la forêt montagneuse de 5 900 à 6 100 m (variantes 7 et 8) ;
--   * vallée de sapins enneigés, rivière gelée le long de la piste, cascades figées, sommets blancs, tempête de neige
--     (Ambience.Storm : ciel couvert) ; quelques plantes et arbres étranges, où luit le givre ;
--   * piste bleu-gris et obstacles sombres sous leur neige : ils doivent se détacher du blanc ;
--   * obstacles : mêmes mécanismes que la forêt montagneuse, avec leurs modèles et leurs configurations ;
--   * bifurcation de 6 650 à 6 900 m ; difficulté et vitesse : Difficulty.luau.
-- Modèles : art/blender/snow_mountains_props.py (version 2 et effets : IMP-142).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(script.Parent.Parent.RunConfig)
local Common = require(script.Parent.Common)
local MountainForest = require(script.Parent.MountainForest)
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)
local VfxPresets = require(script.Parent.Parent.VfxPresets)
local Props: { [string]: VoxelModel.VoxelData } = require(script.Parent.SnowMountainsProps) :: any

local makeDecor = PartUtil.makeDecor
local propParts = VfxPresets.propParts
local largest = VfxPresets.largest
local byColor = VfxPresets.byColor
local vfx = VfxPresets.attach

-- Couleurs des props (snow_mountains_props.py) : lueurs givre et aurore, neige, glace, eau (IMP-142).
local FROST, AURORA, SNOW, ICE, WATER, DEEP = "8ce4ff", "c88cff", "f2f8ff", "86c6ec", "2a6ca8", "1c4678"

local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon

local SnowMountains = {}

SnowMountains.Id = "SnowMountains"
SnowMountains.DisplayName = "Montagnes enneigées"
SnowMountains.LengthMeters = 1500 -- +500 m toutes les 5 zones (décision du propriétaire du 2026-12-10, IMP-161)

SnowMountains.Colors = {
	-- Socle (Common.buildShell) : neige tassée bleu-gris, plus sombre que les bas-côtés.
	Lane = rgb(142, 170, 206),
	LaneCenter = rgb(156, 184, 218),
	Divider = rgb(240, 248, 255),
	Curb = rgb(44, 78, 122),
	GroundNear = rgb(226, 238, 250),
	GroundFar = rgb(212, 227, 244),
	Cliff = rgb(70, 84, 108),
	Rock = { rgb(102, 118, 140), rgb(70, 84, 108), rgb(142, 158, 178) },
	Wood = rgb(102, 80, 74),
	Snow = rgb(242, 248, 255),
	Ice = rgb(134, 198, 236),
	IceLight = rgb(205, 235, 250),
	IceDark = rgb(74, 144, 200),
	Glow = rgb(140, 228, 255),
	WaterDeep = rgb(28, 70, 120),
	Flag = rgb(224, 72, 92),
	Warning = rgb(255, 170, 40),
}

SnowMountains.Ambience = {
	Tint = rgb(226, 236, 252), -- lumière froide
	Storm = 1, -- ciel couvert (RunController)
}

-- Collines de roche enneigées, puis sommets blancs.
SnowMountains.Backdrop = {
	NearInner = { 84, 94 },
	NearDepth = { 30, 45 },
	NearLength = { 36, 60 },
	FarInner = { 125, 140 },
	FarDepth = { 40, 60 },
	FarLength = { 50, 85 },
	Bottom = -30,
	DecorChance = 0.75,
	WaterfallChance = 0.2,
}

---------------------------------------------------------------------------
-- Obstacles (mêmes mécanismes et mêmes dimensions que MountainForest.luau)
---------------------------------------------------------------------------

export type ObstacleType = MountainForest.ObstacleType

SnowMountains.ObstacleTypes = {
	SnowRock = { Kind = "Wall", Height = 9, Depth = 6 } :: ObstacleType,
	SnowPine = { Kind = "Wall", Height = 15, Depth = 4 } :: ObstacleType,
	SnowSpire = { Kind = "Wall", Height = 12, Depth = 5 } :: ObstacleType,
	FrozenStream = { Kind = "Low", Height = 1, Depth = 5 } :: ObstacleType, -- ruisseau à demi gelé
	SnowLog = { Kind = "Low", Height = 2.4, Depth = 4 } :: ObstacleType, -- tronc couché
	ThinIce = { Kind = "Low", Height = 1, Depth = 8, Erupt = true } :: ObstacleType, -- glace mince qui cède
	SnowBranch = { Kind = "High", Bottom = 3.6, Depth = 5 } :: ObstacleType, -- branche basse enneigée
	IceRiver = { Kind = "Wall", Height = 1, Depth = 30 } :: ObstacleType, -- rivière aux glaces brisées, de part et d'autre d'un passage
	IcicleFall = { Kind = "Wall", Height = 7, Depth = 6, Fall = true } :: ObstacleType, -- glaçons qui tombent
	RollingSnowball = { Kind = "Wall", Height = 7, Depth = 7, RollShift = 36, RollSpeed = 15 } :: ObstacleType,
	SnowBurst = { Kind = "Wall", Height = 10, Depth = 5, Erupt = true } :: ObstacleType, -- bouche de blizzard
}

SnowMountains.PrepDistance = MountainForest.PrepDistance
SnowMountains.EruptDistance = MountainForest.EruptDistance
SnowMountains.Fall = MountainForest.Fall

SnowMountains.CodeTypes = {
	J = { "FrozenStream", "SnowLog", "ThinIce" },
	S = { "SnowBranch" },
	W = { "SnowRock", "SnowPine", "SnowSpire" },
	V = { "IceRiver" },
	F = { "IcicleFall" },
	R = { "RollingSnowball" },
	G = { "SnowBurst" },
}

SnowMountains.SingleLaneTypes = { SnowRock = true, SnowPine = true, SnowSpire = true, IcicleFall = true, RollingSnowball = true, SnowBurst = true }

SnowMountains.Fork = {
	StartMeters = 650,
	EndMeters = 900,
	Offset = 40,
	Ramp = 150,
}

-- Configurations sur 5 voies, Z = début de rangée (studs). Jouabilité vérifiée au chargement (ObstacleGenerator).
SnowMountains.Patterns = {
	-- Niveau 1
	{ Name = "GlaceMince", Difficulty = 1, Rows = { { Z = 0, Lanes = { "J", "J", "J", "J", "J" } } } },
	{ Name = "SapinCouche", Difficulty = 1, Rows = { { Z = 0, Lanes = { "S", "S", "S", "S", "S" } } } },
	{ Name = "ColEtroit", Difficulty = 1, Rows = { { Z = 0, Lanes = { "W", "W", ".", "W", "W" } } } },
	{ Name = "Lisiere", Difficulty = 1, Rows = { { Z = 0, Lanes = { "W", "W", "W", ".", "." } }, { Z = 45, Lanes = { ".", ".", ".", "W", "W" } } } },
	{ Name = "RiveGelee", Difficulty = 1, Rows = { { Z = 0, Lanes = { ".", ".", "V", "V", "V" } } } },
	-- Niveau 2
	{ Name = "DebacleAGauche", Difficulty = 2, Rows = { { Z = 0, Lanes = { ".", "V", "V", "V", "V" } } } },
	{ Name = "SousLesSapins", Difficulty = 2, Rows = { { Z = 0, Lanes = { "W", "S", "W", "S", "W" } }, { Z = 45, Lanes = { "J", ".", "J", ".", "J" } } } },
	{ Name = "SouffleDuNord", Difficulty = 2, Rows = { { Z = 0, Lanes = { "G", ".", "G", ".", "G" } }, { Z = 45, Lanes = { "J", "J", "J", "J", "J" } } } },
	{ Name = "GlaconsDuCol", Difficulty = 2, Rows = { { Z = 0, Lanes = { "F", ".", "F", ".", "F" } }, { Z = 45, Lanes = { ".", "F", ".", "F", "." } } } },
	{ Name = "BoulesDeNeige", Difficulty = 2, Rows = { { Z = 0, Lanes = { "W", ".", "W", ".", "W" } }, { Z = 45, Lanes = { ".", "R", ".", "R", "." } } } },
	{ Name = "Corniche", Difficulty = 2, Rows = { { Z = 0, Lanes = { "W", "W", "W", "W", "." } }, { Z = 48, Lanes = { "S", "S", "S", "S", "S" } } } },
	-- Niveau 3
	{ Name = "GueDesGlaces", Difficulty = 3, Rows = { { Z = 0, Lanes = { "V", "V", ".", "V", "V" } }, { Z = 60, Lanes = { "F", ".", "F", ".", "F" } } } },
	{ Name = "TroncsEtBranches", Difficulty = 3, Rows = { { Z = 0, Lanes = { "J", "W", "J", "W", "J" } }, { Z = 45, Lanes = { "S", "S", "S", "S", "S" } }, { Z = 90, Lanes = { "W", "W", ".", "W", "W" } } } },
	{ Name = "LacetsDuCol", Difficulty = 3, Rows = { { Z = 0, Lanes = { "W", ".", "W", "W", "W" } }, { Z = 45, Lanes = { "W", "W", "W", ".", "W" } }, { Z = 90, Lanes = { "W", ".", "W", "W", "W" } } } },
	{ Name = "ValseDuBlizzard", Difficulty = 3, Rows = { { Z = 0, Lanes = { ".", "G", "G", "G", "." } }, { Z = 45, Lanes = { "G", ".", "G", ".", "G" } }, { Z = 90, Lanes = { "J", "J", "J", "J", "J" } } } },
	{ Name = "Avalanche", Difficulty = 3, Rows = { { Z = 0, Lanes = { "S", "S", "S", "S", "S" } }, { Z = 45, Lanes = { ".", "W", "W", "W", "." } }, { Z = 90, Lanes = { "R", ".", ".", ".", "R" } } } },
	-- Niveau 4
	{ Name = "Debacle", Difficulty = 4, Rows = { { Z = 0, Lanes = { "V", "V", "V", ".", "V" } }, { Z = 60, Lanes = { "W", ".", "J", ".", "W" } }, { Z = 105, Lanes = { "W", "W", ".", "W", "W" } } } },
	{ Name = "ForetBlanche", Difficulty = 4, Rows = { { Z = 0, Lanes = { "J", "W", "W", "W", "J" } }, { Z = 45, Lanes = { "G", ".", "G", ".", "G" } }, { Z = 90, Lanes = { "S", "W", "S", "W", "S" } }, { Z = 135, Lanes = { "F", ".", "F", ".", "F" } } } },
	{ Name = "PluieDeGlacons", Difficulty = 4, Rows = { { Z = 0, Lanes = { "F", "F", ".", "F", "F" } }, { Z = 45, Lanes = { "F", ".", "F", ".", "F" } }, { Z = 90, Lanes = { "J", "J", "J", "J", "J" } }, { Z = 130, Lanes = { "W", ".", "W", ".", "W" } } } },
	{ Name = "GrandeAvalanche", Difficulty = 4, Rows = { { Z = 0, Lanes = { "S", "S", "S", "S", "S" } }, { Z = 40, Lanes = { "J", "J", "J", "J", "J" } }, { Z = 85, Lanes = { "W", ".", "W", ".", "W" } }, { Z = 130, Lanes = { ".", "R", ".", "R", "." } } } },
	-- Niveau 5
	{ Name = "DoubleDebacle", Difficulty = 5, Rows = { { Z = 0, Lanes = { "V", ".", "V", ".", "V" } }, { Z = 60, Lanes = { "G", ".", "W", ".", "G" } }, { Z = 105, Lanes = { "V", "V", ".", "V", "V" } } } },
	{ Name = "OeilDeLaTempete", Difficulty = 5, Rows = { { Z = 0, Lanes = { "J", "W", "S", "W", "J" } }, { Z = 45, Lanes = { "G", "F", ".", "F", "G" } }, { Z = 90, Lanes = { "W", "S", "W", "S", "W" } }, { Z = 135, Lanes = { "G", ".", "R", ".", "G" } } } },
	{ Name = "ColereDesCimes", Difficulty = 5, Rows = { { Z = 0, Lanes = { "G", "J", "G", "J", "G" } }, { Z = 40, Lanes = { "F", ".", "W", ".", "F" } }, { Z = 85, Lanes = { "S", "S", "S", "S", "S" } }, { Z = 130, Lanes = { "W", "F", ".", "F", "W" } } } },
}

SnowMountains.DecorVariants = 6
-- Variantes de transition : 7 = dernier segment de la forêt (la neige arrive), 8 = premier segment des montagnes.
SnowMountains.TransitionSteps = 2

-- Repères par variante (mêmes règles que MountainForest.Voxel : couloir de ±31 studs libre, rien sous 34 studs au-dessus).
SnowMountains.Voxel = {
	ObstacleScale = 0.5,
	Landmarks = {
		[1] = { { Prop = "SnArch1", Z = 0.5 } },
		[2] = { { Prop = "SnIcefall1", Z = 0.3, Side = 1, X = 50 }, { Prop = "SnHeart1", Z = 0.72, Side = -1, X = 46 } },
		[3] = { { Prop = "SnArch2", Z = 0.5 } },
		[4] = { { Prop = "SnHeart2", Z = 0.3, Side = 1, X = 44 }, { Prop = "SnIcefall2", Z = 0.72, Side = -1, X = 50 } },
		[5] = { { Prop = "SnArch3", Z = 0.5 } },
		[6] = { { Prop = "SnIcefall3", Z = 0.3, Side = -1, X = 50 }, { Prop = "SnHeart3", Z = 0.72, Side = 1, X = 44 } },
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
	assert(data, `SnowMountains : prop voxel inconnu {name}`)
	return VoxelModel.build(data, scale, cframe, parent, { CanCollide = false, CastShadow = shadow })
end

-- Plus grand bloc d'une couleur, parmi les blocs lumineux (glow) ou ordinaires.
local function partOf(model: Model, hex: string, glow: boolean): BasePart?
	return largest(byColor(propParts(model, glow), hex))
end

-- Obstacle de type `typeName` couvrant `span` voies voisines. Repère : face avant en z = 0, vers -z.
-- Pièces animées par TrackGenerator : « Prep » et « Jet » (invisibles au repos), « Rock » (chute), « RollDust ».
function SnowMountains.buildObstacle(typeName: string, span: number, rng: Random): Model
	local model = Instance.new("Model")
	model.Name = typeName
	local c = SnowMountains.Colors
	local t = SnowMountains.ObstacleTypes[typeName]
	assert(t, `SnowMountains.buildObstacle : type inconnu {typeName}`)
	local width = span * RunConfig.LaneWidth - 1
	local d = t.Depth
	local scale = SnowMountains.Voxel.ObstacleScale
	local v = rng:NextInteger(1, 3)

	if typeName == "IceRiver" then
		-- Trois tronçons courts à la suite : la courbure de l'horizon abaisse chaque pièce selon son centre.
		local len = (d - 1) / 3
		for k = 1, 3 do
			local piece = prop(`IceRiver{k}_{span}`, scale, CFrame.new(0, 0, -0.5 - (k - 0.5) * len), model)
			if k == 2 then
				vfx("StreamSplash", partOf(piece, WATER, false), math.min(span, 3) * 0.5) -- l'eau vive entre les glaces (IMP-142)
			end
		end
		for _, z in { -0.4, -d + 0.4 } do
			obstaclePart({ Name = "Edge", Size = Vector3.new(width + 0.6, 1, 0.8), CFrame = CFrame.new(0, 0.5, z), Color = c.Snow }, model)
		end
		return finish(model, CFrame.new())
	elseif typeName == "IcicleFall" then
		-- Cercle d'alerte orange toujours visible ; les glaçons (« Rock ») tombent.
		local ring = 7.4
		for _, s in { -1, 1 } do
			obstaclePart({ Name = "Warning", Size = Vector3.new(ring, 0.25, 0.7), CFrame = CFrame.new(0, 0.12, -d / 2 + s * ring / 2), Color = c.Warning, Material = NEON }, model)
			obstaclePart({ Name = "Warning", Size = Vector3.new(0.7, 0.25, ring), CFrame = CFrame.new(s * ring / 2, 0.12, -d / 2), Color = c.Warning, Material = NEON }, model)
		end
		local rock = prop(`IcicleFall{v}`, scale, CFrame.new(0, 0, -d / 2), model, true)
		rock.Name = "Rock"
		rock.WorldPivot = CFrame.new(0, (t.Height :: number) / 2, -d / 2)
		vfx("ShardTrail", largest(propParts(rock, false))) -- traînée de givre pendant la chute (IMP-142)
		return finish(model, CFrame.new())
	end

	local wide = typeName == "FrozenStream" or typeName == "SnowLog" or typeName == "ThinIce" or typeName == "SnowBranch"
	local voxel = prop(if wide then `{typeName}{v}_{span}` else typeName .. v, scale, CFrame.new(0, 0, -d / 2), model, true)
	if typeName == "RollingSnowball" then
		local dust = vfx("SnowRoll", largest(propParts(voxel, false)))
		if dust then
			dust.Name = "RollDust" -- allumé par TrackGenerator pendant qu'elle roule
			dust.Enabled = false
		end
		return finish(model, CFrame.new(0, (t.Height :: number) / 2, -d / 2)) -- pivot au centre de la boule
	elseif typeName == "ThinIce" then
		-- « Prep » : la glace craque ; « Jet » : elle cède, eau sombre bordée d'éclats (à sauter).
		for i = 1, 3 do
			hidden({ Name = "Prep", Size = Vector3.new(width * 0.6, 0.26, 0.8), CFrame = CFrame.new(rng:NextNumber(-2, 2), 1, -i * d / 4), Color = c.Glow, Material = NEON }, model)
		end
		local hole = hidden({ Name = "Jet", Size = Vector3.new(width - 1, 0.5, d - 1.6), CFrame = CFrame.new(0, 1, -d / 2), Color = c.WaterDeep }, model)
		local burst = vfx("ShardBurst", hole, math.min(span, 3)) -- éclats de glace qui jaillissent (IMP-142)
		if burst then
			burst.Enabled = false -- allumé avec la fosse
		end
		for _, z in { -0.5, -d + 0.5 } do
			hidden({ Name = "Jet", Size = Vector3.new(width, 1.4, 1), CFrame = CFrame.new(0, 0.7, z), Color = c.IceLight }, model)
		end
		vfx("FrostGlint", partOf(voxel, FROST, true), 0.4)
	elseif typeName == "SnowBurst" then
		-- « Prep » : la neige se soulève ; « Jet » : colonne de blizzard qui bloque la voie.
		for i = 1, 3 do
			hidden({ Name = "Prep", Size = Vector3.new(1.6, 1, 1.6), CFrame = CFrame.new((i - 2) * 1.7, 1.2, -d / 2 + (i % 2) * 0.8), Color = c.Snow }, model)
		end
		local h = t.Height :: number
		local column = hidden({ Name = "Jet", Size = Vector3.new(4, h - 1, 3.4), CFrame = CFrame.new(0, (h - 1) / 2 + 0.6, -d / 2), Color = c.IceLight }, model)
		local jet = vfx("BlizzardJet", column) -- neige qui jaillit en tourbillon (IMP-142)
		if jet then
			jet.Enabled = false -- allumé avec le jet
		end
		hidden({ Name = "Jet", Size = Vector3.new(1.4, h - 1, 3.8), CFrame = CFrame.new(0.5, (h - 1) / 2 + 0.6, -d / 2), Color = c.Glow, Material = NEON }, model)
		hidden({ Name = "Jet", Size = Vector3.new(7, 1.6, 4.6), CFrame = CFrame.new(0, h - 0.4, -d / 2), Color = c.Snow }, model)
		hidden({ Name = "Jet", Size = Vector3.new(6.4, 1, 4.6), CFrame = CFrame.new(0, 1, -d / 2), Color = c.Snow }, model)
	elseif typeName == "SnowRock" or typeName == "SnowSpire" or typeName == "SnowLog" then
		vfx("FrostGlint", partOf(voxel, FROST, true), 0.6)
	elseif typeName == "SnowPine" or typeName == "SnowBranch" then
		vfx("SnowSift", partOf(voxel, SNOW, false), 0.3 * math.min(span, 3)) -- la neige glisse des branches
		vfx("FrostGlint", partOf(voxel, FROST, true), 0.5)
	elseif typeName == "FrozenStream" then
		vfx("StreamSplash", partOf(voxel, DEEP, false), math.min(span, 3) * 0.3)
	end
	return finish(model, CFrame.new())
end

function SnowMountains.buildShell(): Model
	return Common.buildShell(SnowMountains.Colors)
end

---------------------------------------------------------------------------
-- Décor
---------------------------------------------------------------------------

-- Plaque de neige sur l'herbe de la forêt (transition).
local function snow(x: number, z: number, w: number, l: number, parent: Instance)
	makeDecor({ Name = "GroundPatch", Size = Vector3.new(w, 0.1, l), CFrame = CFrame.new(x, 0.03, z), Color = SnowMountains.Colors.GroundNear, Studs = true }, parent)
end

-- Une des trois versions d'un prop, tournée au hasard.
local function plant(base: string, min: number, max: number, pos: Vector3, rng: Random, parent: Instance, shadow: boolean?): Model
	return prop(base .. rng:NextInteger(1, 3), rng:NextNumber(min, max), CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0), parent, shadow)
end

type Palette = typeof(MountainForest.Palettes.Hills)

local PALETTES = {
	Hills = { Dirt = { rgb(102, 118, 140), rgb(84, 100, 124) }, Cap = { rgb(240, 247, 255), rgb(226, 238, 250) }, Heights = { 22, 30, 38, 46 }, Deco = "tree" } :: Palette,
	Mountains = { Dirt = { rgb(120, 140, 168), rgb(104, 124, 154) }, Cap = { rgb(236, 244, 253), rgb(222, 234, 248) }, Heights = { 80, 96, 112, 130 }, Deco = "spire" } :: Palette,
}

-- Rangée de terrasses jointives (même méthode que les autres biomes) ; cascades figées sur la face tournée vers la piste.
local function backRow(side: number, inner: { number }, depth: { number }, length: { number }, paletteAt: (number) -> Palette, rng: Random, parent: Instance)
	local L = RunConfig.segmentLength()
	local off = RunConfig.trackHalfWidth() - 15
	local b = SnowMountains.Backdrop
	local c = SnowMountains.Colors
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
		if len > 20 and rng:NextNumber() < b.WaterfallChance then
			local zw = z - len * rng:NextNumber(0.3, 0.7)
			makeDecor({ Name = "Waterfall", Size = Vector3.new(1, h + 0.4, 8), CFrame = CFrame.new(side * (x0 - 1.2), h / 2 + 0.2, zw), Color = c.Ice }, parent)
			makeDecor({ Name = "Waterfall", Size = Vector3.new(1.4, h + 0.6, 2.2), CFrame = CFrame.new(side * (x0 - 1.3), h / 2 + 0.3, zw + 1.4), Color = c.IceLight }, parent)
		elseif rng:NextNumber() < b.DecorChance then
			local p = Vector3.new(side * (x0 + dep * rng:NextNumber(0.25, 0.6)), h, z - len / 2)
			-- Formes simples (SnFar) : 1 à 3 = sapins, 4 à 6 = sommets.
			local index = rng:NextInteger(1, 3) + (if palette.Deco == "spire" then 3 else 0)
			prop("SnFar" .. index, rng:NextNumber(0.9, 1.3), CFrame.new(p), parent)
		end
		z -= len
	end
end

local function backdrop(side: number, near: (number) -> Palette, far: (number) -> Palette, rng: Random, parent: Instance)
	local b = SnowMountains.Backdrop
	backRow(side, b.NearInner, b.NearDepth, b.NearLength, near, rng, parent)
	backRow(side, b.FarInner, b.FarDepth, b.FarLength, far, rng, parent)
end

local function hills(_u: number): Palette
	return PALETTES.Hills
end

local function mountains(_u: number): Palette
	return PALETTES.Mountains
end

-- Rivière gelée le long de la piste, au-delà du couloir du gardien : un tronçon par bande de courbure.
local function brook(side: number, u0: number, rng: Random, parent: Instance, free: (number, number) -> boolean)
	local c = SnowMountains.Colors
	local strip = RunConfig.BendStrip
	local off = RunConfig.trackHalfWidth() - 15
	local count = math.floor(RunConfig.segmentLength() / strip)
	for i = math.floor(u0 * count), count - 1 do
		local z = -(i + 0.5) * strip
		if free(side, z) then
			local x = side * (off + 41 + 2.5 * math.sin(i * 1.05)) -- deux boucles par segment : raccord d'un segment à l'autre
			makeDecor({ Name = "BrookBank", Size = Vector3.new(11, 0.3, strip + 1), CFrame = CFrame.new(x, 0.1, z), Color = c.Rock[3] }, parent)
			makeDecor({ Name = "Brook", Size = Vector3.new(8, 0.3, strip + 1.2), CFrame = CFrame.new(x, 0.2, z), Color = c.Ice }, parent)
			if rng:NextNumber() < 0.4 then -- l'eau affleure encore par endroits
				makeDecor({ Name = "Brook", Size = Vector3.new(rng:NextNumber(3, 5), 0.3, rng:NextNumber(8, 15)), CFrame = CFrame.new(x + rng:NextNumber(-1, 1), 0.28, z + rng:NextNumber(-4, 4)), Color = c.WaterDeep }, parent)
			else
				makeDecor({ Name = "Brook", Size = Vector3.new(0.5, 0.3, rng:NextNumber(6, 12)), CFrame = CFrame.new(x + rng:NextNumber(-2, 2), 0.28, z) * CFrame.Angles(0, rng:NextNumber(-0.7, 0.7), 0), Color = c.IceLight }, parent)
			end
		end
	end
end

-- Vallée sur la portion [u0, 1] du segment, d'un côté.
local function valleySide(side: number, u0: number, rng: Random, parent: Instance, free: (number, number) -> boolean)
	local L = RunConfig.segmentLength()
	local off = RunConfig.trackHalfWidth() - 15
	-- Bord de piste (hors du couloir de ±31) : petits éléments.
	local z = -u0 * L - rng:NextNumber(4, 14)
	while z > -L + 6 do
		if free(side, z) then
			local p = Vector3.new(side * (off + rng:NextNumber(28, 31)), 0, z)
			local r = rng:NextNumber()
			if r < 0.5 then
				plant("SnBush", 0.6, 0.9, p, rng, parent)
			elseif r < 0.8 then
				local glow = plant("SnPlant", 0.7, 1, p, rng, parent)
				vfx("AuroraMote", partOf(glow, AURORA, true), 0.3) -- bourgeons d'aurore (IMP-142)
			else
				plant("SnRock", 0.5, 0.6, p, rng, parent)
			end
		end
		z -= rng:NextNumber(18, 30)
	end
	-- Derrière la rivière : forêt de sapins, glaciers et rochers.
	z = -u0 * L - rng:NextNumber(6, 18)
	while z > -L + 10 do
		if free(side, z) then
			local p = Vector3.new(side * (off + rng:NextNumber(58, 74)), 0, z)
			local r = rng:NextNumber()
			if r < 0.8 then
				plant("SnPine", 0.9, 1.25, p, rng, parent, true)
			elseif r < 0.9 then
				plant("SnGlacier", 0.7, 1, p, rng, parent, true)
			else
				plant("SnRock", 0.9, 1.2, p, rng, parent, true)
			end
		end
		z -= rng:NextNumber(16, 24)
	end
end

local function always(_side: number, _z: number): boolean
	return true
end

-- Repères animés (IMP-142) : givre et aurore qui battent, neige qui glisse des cimes, vapeur froide sur les bassins,
-- panache de neige arraché à l'aiguille.
local function animateLandmark(name: string, model: Model)
	local base, v = string.sub(name, 1, -2), string.sub(name, -1)
	vfx("CrystalHum", partOf(model, FROST, true))
	local aurora = partOf(model, AURORA, true)
	vfx("AuroraPulse", aurora)
	vfx("AuroraMote", aurora, 0.7)
	if base == "SnArch" then
		vfx("SnowSift", partOf(model, SNOW, false), 1.5)
	elseif base == "SnIcefall" then
		vfx("ColdVapor", partOf(model, ICE, false), 1.5)
		vfx("FallMist", partOf(model, WATER, false)) -- la partie qui coule encore (version 3)
	elseif base == "SnHeart" then
		if v == "1" then
			vfx("SnowSift", partOf(model, SNOW, false))
		elseif v == "2" then
			vfx("ColdVapor", partOf(model, ICE, false), 2)
		else
			vfx("Spindrift", VfxPresets.extreme(propParts(model, false), true), 0.5) -- la neige s'arrache de la pointe
		end
	end
end

-- Variante 7, posée sur le sol de la FORÊT : la neige gagne l'herbe, les sapins remplacent les arbres à cristaux.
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
				MountainForest.plant("MfBush", 0.7, 0.9, near, rng, model)
				MountainForest.plant("MfTree", 0.8, 1.1, far, rng, model, true)
			else
				plant(if rng:NextNumber() < 0.5 then "SnBush" else "SnPlant", 0.7, 0.9, near, rng, model)
				plant("SnPine", 0.8, 1.1, far, rng, model, true)
			end
			z -= rng:NextNumber(28, 40)
		end
		z = -8
		while z > -L do
			local u = -z / L
			if u > 0.82 then
				snow(side * (half + 42), z - 6, 84, 13, model)
				z -= 12
			else
				for _ = 1, 2 do
					local w = 6 + u * 42
					snow(side * (half + rng:NextNumber(w / 2, 84 - w / 2)), z, w, 8 + u * 14, model)
				end
				z -= rng:NextNumber(14, 20)
			end
		end
		backdrop(side, function(u)
			return if u < 0.5 then MountainForest.Palettes.Hills else PALETTES.Hills
		end, function(u)
			return if u < 0.6 then MountainForest.Palettes.Mountains else PALETTES.Mountains
		end, back, model)
	end
end

-- Variante 8, premier segment des MONTAGNES : derniers arbres de la forêt, la rivière gelée commence.
local function transitionIn(rng: Random, back: Random, model: Model)
	local off = RunConfig.trackHalfWidth() - 15
	for _, side in { -1, 1 } do
		for i = 1, 3 do
			MountainForest.plant("MfTree", 0.7, 0.9, Vector3.new(side * (off + rng:NextNumber(56, 66)), 0, -i * 22), rng, model, true)
		end
		valleySide(side, 0.25, rng, model, always)
		brook(side, 0.25, rng, model, always)
		backdrop(side, hills, mountains, back, model)
	end
end

function SnowMountains.buildDecor(variant: number): Model
	local L = RunConfig.segmentLength()
	local rng = Random.new(28000 + variant)
	local back = Random.new(29100 + variant)
	local model = Instance.new("Model")
	model.Name = "Decor" .. variant
	local dv = SnowMountains.DecorVariants
	if variant == dv + 1 then
		transitionOut(rng, back, model)
	elseif variant == dv + 2 then
		transitionIn(rng, back, model)
	else
		local vx = SnowMountains.Voxel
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
			vfx("FrostGlint", partOf(voxel, FROST, true), 2)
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
			valleySide(side, 0, rng, model, free)
			brook(side, 0, rng, model, free)
			backdrop(side, hills, mountains, back, model)
		end
	end
	return finish(model, CFrame.new(0, 0, -L / 2))
end

-- Bifurcation : jalons de bois et corde côté sûr, lames de glace côté risqué, rivière gelée fendue au fond du ravin.
-- `zone` : Fork.Zone (pas de require de Fork ici : il dépend de BiomeManager, qui charge ce module).
function SnowMountains.decorateFork(model: Model, zone: any, index: number)
	local c = SnowMountains.Colors
	local L = RunConfig.segmentLength()
	local strip = RunConfig.BendStrip
	local half = RunConfig.trackHalfWidth()
	local rng = Random.new(index * 61 + 5)
	for i = 0, math.floor(L / strip) - 1 do
		local a = index * L + (i + 0.5) * strip
		if a < zone.Start + zone.Def.Ramp or a > zone.End - zone.Def.Ramp then
			continue -- seulement sur la portion parallèle
		end
		local o = zone.Def.Offset
		local z = -(i + 0.5) * strip
		local xs = -(o + half + 2.4)
		makeDecor({ Name = "SafeRope", Size = Vector3.new(0.4, 0.4, strip), CFrame = CFrame.new(xs, 2.4, z), Color = c.Flag }, model)
		makeDecor({ Name = "SafeMarker", Size = Vector3.new(1.2, 4, 1.2), CFrame = CFrame.new(xs, 2, z), Color = c.Wood }, model)
		makeDecor({ Name = "SafeMarker", Size = Vector3.new(1.6, 0.8, 1.6), CFrame = CFrame.new(xs, 4.2, z), Color = c.Snow }, model)
		for _ = 1, 2 do
			local h = rng:NextNumber(3, 6)
			local lean = CFrame.Angles(math.rad(rng:NextNumber(-20, 20)), 0, math.rad(rng:NextNumber(-25, 10)))
			makeDecor({ Name = "Shard", Size = Vector3.new(1.4, h, 1.4), CFrame = CFrame.new(o + half + rng:NextNumber(3, 6), h * 0.4, z + rng:NextNumber(-11, 11)) * lean, Color = pick({ c.IceDark, c.Ice }, rng) }, model)
		end
		local w = 2 * (o - half) - 3
		makeDecor({ Name = "RavineWater", Size = Vector3.new(w, 0.6, strip + 0.4), CFrame = CFrame.new(0, -6.6, z), Color = c.Ice }, model)
		makeDecor({ Name = "RavineWater", Size = Vector3.new(1.6, 0.6, 16), CFrame = CFrame.new(rng:NextNumber(-w, w) * 0.35, -6.4, z) * CFrame.Angles(0, rng:NextNumber(-0.5, 0.5), 0), Color = c.WaterDeep }, model)
	end
end

-- Éléments repris par la transition vers le Royaume de glace (IMP-131).
SnowMountains.plant = plant
SnowMountains.Palettes = PALETTES

return SnowMountains
