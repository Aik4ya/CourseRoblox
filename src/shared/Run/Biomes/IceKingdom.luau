--!strict
-- Biome 8 : Royaume de glace (IMP-131, PR-005). Même structure que Biomes/SnowMountains.luau.
--   * de 7 000 à 8 000 m ;
--   * transition depuis les montagnes enneigées de 6 900 à 7 100 m (variantes 7 et 8) ;
--   * avenue d'un royaume intact : palais, remparts, tours, canal gelé ; ciel dégagé, lumière froide ;
--   * le temps s'y est arrêté : habitants figés, blocs suspendus, flocons immobiles. Le violet est réservé à cette magie ;
--   * sol bleu profond, obstacles clairs ;
--   * obstacles : mêmes mécanismes que les montagnes enneigées, avec leurs modèles et leurs configurations ;
--   * bifurcation de 7 650 à 7 900 m ; difficulté et vitesse : Difficulty.luau.
-- Modèles : art/blender/ice_kingdom_props.py (version 2 et effets : IMP-143).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(script.Parent.Parent.RunConfig)
local Common = require(script.Parent.Common)
local SnowMountains = require(script.Parent.SnowMountains)
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)
local VfxPresets = require(script.Parent.Parent.VfxPresets)
local Props: { [string]: VoxelModel.VoxelData } = require(script.Parent.IceKingdomProps) :: any

local makeDecor = PartUtil.makeDecor
local propParts = VfxPresets.propParts
local largest = VfxPresets.largest
local vfx = VfxPresets.attach
local byColor = VfxPresets.byColor

-- Couleurs des props (ice_kingdom_props.py) : lueurs fenêtres et magie du temps, or, glace sombre, eau profonde.
local WINDOW, TIME, GOLD, ICED, DEEP = "5adcff", "8a4cf8", "f2c84a", "3e8ed2", "12285c"

local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon

local IceKingdom = {}

IceKingdom.Id = "IceKingdom"
IceKingdom.DisplayName = "Royaume de glace"
IceKingdom.LengthMeters = 1500 -- +500 m toutes les 5 zones (décision du propriétaire du 2026-12-10, IMP-161)

IceKingdom.Colors = {
	-- Socle (Common.buildShell) : dalles bleu profond entre des bas-côtés de glace claire.
	Lane = rgb(58, 94, 166),
	LaneCenter = rgb(70, 108, 182),
	Divider = rgb(168, 226, 255),
	Curb = rgb(240, 248, 255),
	GroundNear = rgb(186, 220, 244),
	GroundFar = rgb(160, 202, 236),
	Cliff = rgb(40, 66, 120),
	White = rgb(244, 250, 255),
	Ice = rgb(124, 196, 240),
	IceLight = rgb(188, 230, 250),
	IceDark = rgb(62, 142, 210),
	Glow = rgb(90, 220, 255),
	Time = rgb(106, 40, 224),
	Banner = rgb(42, 92, 180),
	Deep = rgb(18, 40, 92),
	Warning = rgb(255, 170, 40),
}

IceKingdom.Ambience = {
	Tint = rgb(220, 234, 255), -- lumière froide
	Storm = 0.15, -- ciel presque dégagé, léger voile
}

-- Remparts de la ville, puis montagnes de glace et palais.
IceKingdom.Backdrop = {
	NearInner = { 88, 92 },
	NearDepth = { 24, 30 },
	NearLength = { 44, 64 },
	FarInner = { 125, 140 },
	FarDepth = { 44, 60 },
	FarLength = { 55, 85 },
	Bottom = -30,
	DecorChance = 0.85,
	BannerChance = 0.6,
}

---------------------------------------------------------------------------
-- Obstacles (mêmes mécanismes et mêmes dimensions que SnowMountains.luau)
---------------------------------------------------------------------------

export type ObstacleType = SnowMountains.ObstacleType

IceKingdom.ObstacleTypes = {
	IceColumn = { Kind = "Wall", Height = 9, Depth = 6 } :: ObstacleType,
	FrozenKnight = { Kind = "Wall", Height = 15, Depth = 4 } :: ObstacleType, -- garde figé
	IceTurret = { Kind = "Wall", Height = 12, Depth = 5 } :: ObstacleType,
	RoyalCanal = { Kind = "Low", Height = 1, Depth = 5 } :: ObstacleType, -- rigole d'eau
	Balustrade = { Kind = "Low", Height = 2.4, Depth = 4 } :: ObstacleType,
	TimeTiles = { Kind = "Low", Height = 1, Depth = 8, Erupt = true } :: ObstacleType, -- dalles qui cèdent
	Portcullis = { Kind = "High", Bottom = 3.6, Depth = 5 } :: ObstacleType, -- herse arrêtée à mi-course
	IceMoat = { Kind = "Wall", Height = 1, Depth = 30 } :: ObstacleType, -- douve, de part et d'autre d'un passage
	FallingLustre = { Kind = "Wall", Height = 7, Depth = 6, Fall = true } :: ObstacleType, -- lustre qui tombe
	RollingOrb = { Kind = "Wall", Height = 7, Depth = 7, RollShift = 36, RollSpeed = 15 } :: ObstacleType, -- sphère-horloge
	TimeRift = { Kind = "Wall", Height = 10, Depth = 5, Erupt = true } :: ObstacleType, -- faille du temps
}

IceKingdom.PrepDistance = SnowMountains.PrepDistance
IceKingdom.EruptDistance = SnowMountains.EruptDistance
IceKingdom.Fall = SnowMountains.Fall

IceKingdom.CodeTypes = {
	J = { "RoyalCanal", "Balustrade", "TimeTiles" },
	S = { "Portcullis" },
	W = { "IceColumn", "FrozenKnight", "IceTurret" },
	V = { "IceMoat" },
	F = { "FallingLustre" },
	R = { "RollingOrb" },
	G = { "TimeRift" },
}

IceKingdom.SingleLaneTypes = { IceColumn = true, FrozenKnight = true, IceTurret = true, FallingLustre = true, RollingOrb = true, TimeRift = true }

IceKingdom.Fork = {
	StartMeters = 650,
	EndMeters = 900,
	Offset = 40,
	Ramp = 150,
}

-- Configurations sur 5 voies, Z = début de rangée (studs). Jouabilité vérifiée au chargement (ObstacleGenerator).
IceKingdom.Patterns = {
	-- Niveau 1
	{ Name = "SeuilDuRoyaume", Difficulty = 1, Rows = { { Z = 0, Lanes = { "S", "S", "S", "S", "S" } } } },
	{ Name = "CanalRoyal", Difficulty = 1, Rows = { { Z = 0, Lanes = { "J", "J", "J", "J", "J" } } } },
	{ Name = "GardeDuPont", Difficulty = 1, Rows = { { Z = 0, Lanes = { "W", ".", "W", "W", "W" } } } },
	{ Name = "Colonnade", Difficulty = 1, Rows = { { Z = 0, Lanes = { ".", ".", "W", "W", "W" } }, { Z = 45, Lanes = { "W", "W", ".", ".", "." } } } },
	{ Name = "DouveOuverte", Difficulty = 1, Rows = { { Z = 0, Lanes = { "V", "V", "V", ".", "." } } } },
	-- Niveau 2
	{ Name = "DouveDeDroite", Difficulty = 2, Rows = { { Z = 0, Lanes = { "V", "V", "V", "V", "." } } } },
	{ Name = "PorteDesGardes", Difficulty = 2, Rows = { { Z = 0, Lanes = { "S", "W", "S", "W", "S" } }, { Z = 45, Lanes = { ".", "J", ".", "J", "." } } } },
	{ Name = "PremieresFailles", Difficulty = 2, Rows = { { Z = 0, Lanes = { ".", "G", ".", "G", "." } }, { Z = 45, Lanes = { "S", "S", "S", "S", "S" } } } },
	{ Name = "SalleDeBal", Difficulty = 2, Rows = { { Z = 0, Lanes = { ".", "F", ".", "F", "." } }, { Z = 45, Lanes = { "F", ".", "F", ".", "F" } } } },
	{ Name = "HorlogesFolles", Difficulty = 2, Rows = { { Z = 0, Lanes = { ".", "W", ".", "W", "." } }, { Z = 45, Lanes = { "R", ".", ".", ".", "R" } } } },
	{ Name = "CheminDeRonde", Difficulty = 2, Rows = { { Z = 0, Lanes = { ".", "W", "W", "W", "W" } }, { Z = 48, Lanes = { "J", "J", "J", "J", "J" } } } },
	-- Niveau 3
	{ Name = "PontLevis", Difficulty = 3, Rows = { { Z = 0, Lanes = { "V", ".", "V", "V", "V" } }, { Z = 60, Lanes = { ".", "F", ".", "F", "." } } } },
	{ Name = "EscalierDHonneur", Difficulty = 3, Rows = { { Z = 0, Lanes = { "W", "J", "W", "J", "W" } }, { Z = 45, Lanes = { "S", "S", "S", "S", "S" } }, { Z = 90, Lanes = { "W", "W", "W", ".", "W" } } } },
	{ Name = "HaieDHonneur", Difficulty = 3, Rows = { { Z = 0, Lanes = { "W", "W", ".", "W", "W" } }, { Z = 45, Lanes = { ".", "W", "W", "W", "W" } }, { Z = 90, Lanes = { "W", "W", ".", "W", "W" } } } },
	{ Name = "InstantsBrises", Difficulty = 3, Rows = { { Z = 0, Lanes = { "G", "G", ".", "G", "G" } }, { Z = 45, Lanes = { ".", "G", ".", "G", "." } }, { Z = 90, Lanes = { "S", "S", "S", "S", "S" } } } },
	{ Name = "GrandeHorloge", Difficulty = 3, Rows = { { Z = 0, Lanes = { "J", "J", "J", "J", "J" } }, { Z = 45, Lanes = { "W", ".", "W", ".", "W" } }, { Z = 90, Lanes = { ".", "R", ".", "R", "." } } } },
	-- Niveau 4
	{ Name = "DoubleDouve", Difficulty = 4, Rows = { { Z = 0, Lanes = { "V", ".", "V", "V", "V" } }, { Z = 60, Lanes = { "W", "S", "W", "S", "W" } }, { Z = 105, Lanes = { "W", "W", "W", ".", "W" } } } },
	{ Name = "CourDesGardes", Difficulty = 4, Rows = { { Z = 0, Lanes = { "W", "J", "W", "J", "W" } }, { Z = 45, Lanes = { "F", ".", "F", ".", "F" } }, { Z = 90, Lanes = { "W", "S", "W", "S", "W" } }, { Z = 135, Lanes = { ".", "G", "G", "G", "." } } } },
	{ Name = "PluieDeLustres", Difficulty = 4, Rows = { { Z = 0, Lanes = { "F", ".", "F", "F", "F" } }, { Z = 45, Lanes = { ".", "F", ".", "F", "." } }, { Z = 90, Lanes = { "S", "S", "S", "S", "S" } }, { Z = 135, Lanes = { ".", "W", "W", "W", "." } } } },
	{ Name = "HeureArretee", Difficulty = 4, Rows = { { Z = 0, Lanes = { "J", "J", "J", "J", "J" } }, { Z = 45, Lanes = { "S", "S", "S", "S", "S" } }, { Z = 90, Lanes = { ".", "W", ".", "W", "." } }, { Z = 135, Lanes = { "R", ".", ".", ".", "R" } } } },
	-- Niveau 5
	{ Name = "RempartDesDouves", Difficulty = 5, Rows = { { Z = 0, Lanes = { "V", "V", ".", "V", "V" } }, { Z = 60, Lanes = { "W", "G", ".", "G", "W" } }, { Z = 105, Lanes = { "V", ".", "V", ".", "V" } } } },
	{ Name = "SalleDuTrone", Difficulty = 5, Rows = { { Z = 0, Lanes = { "S", "W", "J", "W", "S" } }, { Z = 45, Lanes = { "F", "G", ".", "G", "F" } }, { Z = 90, Lanes = { "W", "J", "W", "J", "W" } }, { Z = 135, Lanes = { "G", ".", "R", ".", "G" } } } },
	{ Name = "FinDesTemps", Difficulty = 5, Rows = { { Z = 0, Lanes = { "G", "S", "G", "S", "G" } }, { Z = 45, Lanes = { "W", ".", "F", ".", "W" } }, { Z = 90, Lanes = { "J", "J", "J", "J", "J" } }, { Z = 135, Lanes = { "F", "W", ".", "W", "F" } } } },
}

IceKingdom.DecorVariants = 6
-- Variantes de transition : 7 = dernier segment des montagnes (la ville approche), 8 = premier segment du royaume.
IceKingdom.TransitionSteps = 2

-- Repères par variante (mêmes règles que SnowMountains.Voxel : couloir de ±31 studs libre, rien sous 34 studs au-dessus).
IceKingdom.Voxel = {
	ObstacleScale = 0.5,
	Landmarks = {
		[1] = { { Prop = "IkArch1", Z = 0.5 } },
		[2] = { { Prop = "IkPalace1", Z = 0.3, Side = 1, X = 52 }, { Prop = "IkHeart1", Z = 0.72, Side = -1, X = 46 } },
		[3] = { { Prop = "IkArch2", Z = 0.5 } },
		[4] = { { Prop = "IkHeart2", Z = 0.3, Side = 1, X = 46 }, { Prop = "IkPalace2", Z = 0.72, Side = -1, X = 52 } },
		[5] = { { Prop = "IkArch3", Z = 0.5 } },
		[6] = { { Prop = "IkPalace3", Z = 0.3, Side = -1, X = 52 }, { Prop = "IkHeart3", Z = 0.72, Side = 1, X = 46 } },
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

-- Plus grand bloc d'une couleur dans un prop voxel (nil s'il n'y en a pas : vfx l'ignore).
local function partOf(model: Model, hex: string, glow: boolean): BasePart?
	return largest(byColor(propParts(model, glow), hex))
end

local function finish(model: Model, pivot: CFrame): Model
	model.WorldPivot = pivot
	return model
end

local function prop(name: string, scale: number, cframe: CFrame, parent: Instance, shadow: boolean?): Model
	local data = Props[name]
	assert(data, `IceKingdom : prop voxel inconnu {name}`)
	return VoxelModel.build(data, scale, cframe, parent, { CanCollide = false, CastShadow = shadow })
end

-- Obstacle de type `typeName` couvrant `span` voies voisines. Repère : face avant en z = 0, vers -z.
-- Pièces animées par TrackGenerator : « Prep » et « Jet » (invisibles au repos), « Rock » (chute), « RollDust ».
function IceKingdom.buildObstacle(typeName: string, span: number, rng: Random): Model
	local model = Instance.new("Model")
	model.Name = typeName
	local c = IceKingdom.Colors
	local t = IceKingdom.ObstacleTypes[typeName]
	assert(t, `IceKingdom.buildObstacle : type inconnu {typeName}`)
	local width = span * RunConfig.LaneWidth - 1
	local d = t.Depth
	local scale = IceKingdom.Voxel.ObstacleScale
	local v = rng:NextInteger(1, 3)

	if typeName == "IceMoat" then
		-- Trois tronçons courts à la suite : la courbure de l'horizon abaisse chaque pièce selon son centre.
		local len = (d - 1) / 3
		for k = 1, 3 do
			local piece = prop(`IceMoat{k}_{span}`, scale, CFrame.new(0, 0, -0.5 - (k - 0.5) * len), model)
			if k == 2 then
				vfx("ColdVapor", partOf(piece, DEEP, false), math.min(span, 3) * 0.4) -- vapeur froide sur l'eau noire (IMP-143)
			end
		end
		for _, z in { -0.4, -d + 0.4 } do
			obstaclePart({ Name = "Edge", Size = Vector3.new(width + 0.6, 1, 0.8), CFrame = CFrame.new(0, 0.5, z), Color = c.White }, model)
		end
		return finish(model, CFrame.new())
	elseif typeName == "FallingLustre" then
		-- Cercle d'alerte orange toujours visible ; le lustre (« Rock ») tombe.
		local ring = 7.4
		for _, s in { -1, 1 } do
			obstaclePart({ Name = "Warning", Size = Vector3.new(ring, 0.25, 0.7), CFrame = CFrame.new(0, 0.12, -d / 2 + s * ring / 2), Color = c.Warning, Material = NEON }, model)
			obstaclePart({ Name = "Warning", Size = Vector3.new(0.7, 0.25, ring), CFrame = CFrame.new(s * ring / 2, 0.12, -d / 2), Color = c.Warning, Material = NEON }, model)
		end
		local rock = prop(`FallingLustre{v}`, scale, CFrame.new(0, 0, -d / 2), model, true)
		rock.Name = "Rock"
		rock.WorldPivot = CFrame.new(0, (t.Height :: number) / 2, -d / 2)
		vfx("ShardTrail", largest(propParts(rock, false))) -- traînée de givre pendant la chute (IMP-143)
		vfx("RoyalSparkle", partOf(rock, GOLD, false), 0.6)
		return finish(model, CFrame.new())
	end

	local wide = typeName == "RoyalCanal" or typeName == "Balustrade" or typeName == "TimeTiles" or typeName == "Portcullis"
	local voxel = prop(if wide then `{typeName}{v}_{span}` else typeName .. v, scale, CFrame.new(0, 0, -d / 2), model, true)
	if typeName == "RollingOrb" then
		local dust = vfx("TimeTrail", largest(propParts(voxel, false))) -- traînée violette (IMP-143)
		if dust then
			dust.Name = "RollDust" -- allumé par TrackGenerator pendant qu'elle roule
			dust.Enabled = false
		end
		return finish(model, CFrame.new(0, (t.Height :: number) / 2, -d / 2)) -- pivot au centre de la sphère
	elseif typeName == "TimeTiles" then
		-- « Prep » : les dalles s'éclairent ; « Jet » : elles cèdent sur le vide (à sauter).
		for i = 1, 3 do
			hidden({ Name = "Prep", Size = Vector3.new(width * 0.6, 0.26, 0.8), CFrame = CFrame.new(0, 1, -i * d / 4), Color = c.Time, Material = NEON }, model)
		end
		local void = hidden({ Name = "Jet", Size = Vector3.new(width - 1, 0.5, d - 1.6), CFrame = CFrame.new(0, 1, -d / 2), Color = c.Deep }, model)
		local shatter = vfx("TileShatter", void, math.min(span, 3)) -- les dalles tombent dans le vide (IMP-143)
		if shatter then
			shatter.Enabled = false
		end
		vfx("TimeGlint", partOf(voxel, TIME, true), 0.4)
		for _, z in { -0.5, -d + 0.5 } do
			hidden({ Name = "Jet", Size = Vector3.new(width, 1.4, 1), CFrame = CFrame.new(0, 0.7, z), Color = c.Time, Material = NEON }, model)
		end
	elseif typeName == "TimeRift" then
		-- « Prep » : la faille s'ouvre ; « Jet » : lames de glace et éclair violet qui bloquent la voie.
		for i = 1, 3 do
			hidden({ Name = "Prep", Size = Vector3.new(1.4, 1, 1.4), CFrame = CFrame.new((i - 2) * 1.7, 1.4, -d / 2 + (i % 2) * 0.8), Color = c.Time, Material = NEON }, model)
		end
		local h = t.Height :: number
		local blade = hidden({ Name = "Jet", Size = Vector3.new(2.6, h, 3), CFrame = CFrame.new(0, h / 2, -d / 2), Color = c.IceLight }, model)
		local burst = vfx("RiftBurst", blade) -- éclats du temps projetés (IMP-143)
		if burst then
			burst.Enabled = false
		end
		vfx("TimeGlint", partOf(voxel, TIME, true), 0.5)
		hidden({ Name = "Jet", Size = Vector3.new(1, h - 1, 3.4), CFrame = CFrame.new(0.4, (h - 1) / 2 + 0.4, -d / 2), Color = c.Time, Material = NEON }, model)
		for _, s in { -1, 1 } do
			hidden({ Name = "Jet", Size = Vector3.new(2, h * 0.7, 2.6), CFrame = CFrame.new(s * 2.4, h * 0.33, -d / 2) * CFrame.Angles(0, 0, -s * 0.2), Color = c.Ice }, model)
		end
	elseif typeName == "RoyalCanal" then
		vfx("StreamSplash", partOf(voxel, ICED, false), math.min(span, 3) * 0.3) -- l'eau vive du canal (IMP-143)
	elseif typeName == "IceTurret" then
		vfx("TimeGlint", partOf(voxel, TIME, true) or partOf(voxel, WINDOW, true), 0.6)
	else -- colonnes, gardes, balustrades, herses : l'or accroche la lumière
		vfx("RoyalSparkle", partOf(voxel, GOLD, false), if wide then 0.3 * math.min(span, 3) else 0.5)
		vfx("TimeGlint", partOf(voxel, TIME, true), 0.4)
	end
	return finish(model, CFrame.new())
end

function IceKingdom.buildShell(): Model
	return Common.buildShell(IceKingdom.Colors)
end

---------------------------------------------------------------------------
-- Décor
---------------------------------------------------------------------------

-- Dalle de glace sur la neige des montagnes (transition).
local function slab(x: number, z: number, w: number, l: number, parent: Instance)
	makeDecor({ Name = "GroundPatch", Size = Vector3.new(w, 0.1, l), CFrame = CFrame.new(x, 0.03, z), Color = IceKingdom.Colors.GroundNear, Studs = true }, parent)
end

-- Une des trois versions d'un prop, la façade tournée vers la piste.
local function place(base: string, min: number, max: number, pos: Vector3, rng: Random, parent: Instance, shadow: boolean?): Model
	local side = math.sign(pos.X)
	return prop(base .. rng:NextInteger(1, 3), rng:NextNumber(min, max), CFrame.lookAt(pos, pos - Vector3.new(side, 0, 0)), parent, shadow)
end

type Palette = typeof(SnowMountains.Palettes.Hills)

local PALETTES = {
	Walls = { Dirt = { rgb(216, 232, 248), rgb(196, 218, 240) }, Cap = { rgb(124, 196, 240), rgb(112, 184, 232) }, Heights = { 26, 30, 34 }, Deco = "tower" } :: Palette,
	Glaciers = { Dirt = { rgb(96, 158, 216), rgb(118, 178, 230) }, Cap = { rgb(226, 242, 255), rgb(206, 230, 250) }, Heights = { 64, 80, 96, 110 }, Deco = "palace" } :: Palette,
}

-- Rangée jointive (même méthode que les autres biomes) : remparts crénelés et bannières, ou glaciers.
local function backRow(side: number, inner: { number }, depth: { number }, length: { number }, paletteAt: (number) -> Palette, rng: Random, parent: Instance)
	local L = RunConfig.segmentLength()
	local off = RunConfig.trackHalfWidth() - 15
	local b = IceKingdom.Backdrop
	local c = IceKingdom.Colors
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
		local wall = palette.Deco == "tower"
		if wall then
			local n = math.floor(len / 18)
			for i = 1, n do -- créneaux
				makeDecor({ Name = "Crenel", Size = Vector3.new(4, 4, 8), CFrame = CFrame.new(side * (x0 + 1.5), h + 2, z - (i - 0.5) * len / n), Color = c.White }, parent)
			end
			if len > 20 and rng:NextNumber() < b.BannerChance then
				local zw = z - len * rng:NextNumber(0.3, 0.7)
				makeDecor({ Name = "Banner", Size = Vector3.new(0.8, h * 0.6, 9), CFrame = CFrame.new(side * (x0 - 1.2), h * 0.6, zw), Color = c.Banner }, parent)
				makeDecor({ Name = "Banner", Size = Vector3.new(1.2, 5, 5), CFrame = CFrame.new(side * (x0 - 1.3), h * 0.64, zw) * CFrame.Angles(math.rad(45), 0, 0), Color = c.IceLight }, parent)
			end
		end
		-- Formes simples (IkFar) : 1 à 3 = tours du rempart, 4 à 6 = palais ; rien sur les collines des montagnes (transition).
		if (wall or palette.Deco == "palace") and rng:NextNumber() < b.DecorChance then
			local p = Vector3.new(side * (x0 + dep * (if wall then 0.6 else rng:NextNumber(0.25, 0.4))), h, z - len / 2)
			prop("IkFar" .. rng:NextInteger(1, 3) + (if wall then 0 else 3), rng:NextNumber(1, 1.3), CFrame.lookAt(p, p - Vector3.new(side, 0, 0)), parent)
		end
		z -= len
	end
end

local function backdrop(side: number, near: (number) -> Palette, far: (number) -> Palette, rng: Random, parent: Instance)
	local b = IceKingdom.Backdrop
	backRow(side, b.NearInner, b.NearDepth, b.NearLength, near, rng, parent)
	backRow(side, b.FarInner, b.FarDepth, b.FarLength, far, rng, parent)
end

local function walls(_u: number): Palette
	return PALETTES.Walls
end

local function glaciers(_u: number): Palette
	return PALETTES.Glaciers
end

-- Canal gelé le long de l'avenue, au-delà du couloir du gardien : un tronçon par bande de courbure. Au-dessus, des blocs
-- arrêtés en plein vol.
local function canal(side: number, u0: number, rng: Random, parent: Instance, free: (number, number) -> boolean)
	local c = IceKingdom.Colors
	local strip = RunConfig.BendStrip
	local x = side * (RunConfig.trackHalfWidth() - 15 + 41)
	local count = math.floor(RunConfig.segmentLength() / strip)
	for i = math.floor(u0 * count), count - 1 do
		local z = -(i + 0.5) * strip
		if free(side, z) then
			makeDecor({ Name = "CanalBank", Size = Vector3.new(11, 0.8, strip), CFrame = CFrame.new(x, 0.1, z), Color = c.White }, parent)
			makeDecor({ Name = "Canal", Size = Vector3.new(8, 0.3, strip), CFrame = CFrame.new(x, 0.42, z), Color = c.IceDark }, parent)
			makeDecor({ Name = "Canal", Size = Vector3.new(0.6, 0.3, rng:NextNumber(8, 14)), CFrame = CFrame.new(x + rng:NextNumber(-2, 2), 0.5, z) * CFrame.Angles(0, rng:NextNumber(-0.2, 0.2), 0), Color = c.IceLight }, parent)
			for _ = 1, 2 do
				local size = Vector3.one * rng:NextNumber(1, 2.6)
				local turn = CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0)
				local time = rng:NextNumber() < 0.3
				makeDecor({ Name = "Suspended", Size = size, CFrame = CFrame.new(x + rng:NextNumber(-3, 3), rng:NextNumber(5, 18), z + rng:NextNumber(-10, 10)) * turn, Color = if time then c.Time else pick({ c.White, c.Ice }, rng), Material = if time then NEON else nil }, parent)
			end
		end
	end
end

-- Ville sur la portion [u0, 1] du segment, d'un côté.
local function citySide(side: number, u0: number, rng: Random, parent: Instance, free: (number, number) -> boolean)
	local L = RunConfig.segmentLength()
	local off = RunConfig.trackHalfWidth() - 15
	-- Bord de l'avenue (hors du couloir de ±31) : mobilier.
	local z = -u0 * L - 12
	while z > -L + 6 do
		if free(side, z) then
			local lamp = place("IkLamp", 0.7, 0.9, Vector3.new(side * (off + 32), 0, z), rng, parent)
			vfx("TimeGlint", partOf(lamp, TIME, true), 0.3) -- la flamme arrêtée de la vasque (IMP-143)
		end
		z -= 37.5
	end
	-- Derrière le canal : habitants figés, puis maisons et tours.
	z = -u0 * L - rng:NextNumber(10, 30)
	while z > -L + 10 do
		if free(side, z) then
			local scene = place("IkLife", 0.8, 0.9, Vector3.new(side * (off + 53), 0, z), rng, parent)
			vfx("TimeGlint", partOf(scene, TIME, true), 0.3) -- ce qui est resté en l'air
		end
		z -= rng:NextNumber(70, 95)
	end
	z = -u0 * L - rng:NextNumber(10, 18)
	while z > -L + 12 do
		if free(side, z) then
			place(if rng:NextNumber() < 0.7 then "IkHouse" else "IkTurret", 0.95, 1.15, Vector3.new(side * (off + rng:NextNumber(69, 74)), 0, z), rng, parent, true)
		end
		z -= rng:NextNumber(30, 36)
	end
end

-- Repères animés (IMP-143) : la magie du temps ondule et scintille, l'or accroche la lumière, le sablier laisse
-- tomber son sable au ralenti, la fontaine fume de froid.
local function animateLandmark(name: string, model: Model)
	local base, v = string.sub(name, 1, -2), string.sub(name, -1)
	local time = partOf(model, TIME, true)
	vfx("TimeGlint", time, 2)
	vfx("TimeRipple", time)
	vfx("RoyalSparkle", partOf(model, GOLD, false), if base == "IkPalace" then 1.5 else 1)
	if base == "IkHeart" then
		if v == "1" then
			vfx("ColdVapor", partOf(model, ICED, false), 1.5)
		elseif v == "2" then
			vfx("SuspendedSand", time)
		end
	elseif base == "IkArch" then
		vfx("FrozenFlake", partOf(model, WINDOW, true), 0.5)
	end
end

local function always(_side: number, _z: number): boolean
	return true
end

-- Variante 7, posée sur le sol des MONTAGNES : les dalles gagnent la neige, réverbères et tours remplacent les sapins.
local function transitionOut(rng: Random, back: Random, model: Model)
	local L = RunConfig.segmentLength()
	local off = RunConfig.trackHalfWidth() - 15
	local half = RunConfig.trackHalfWidth() + 1
	for _, side in { -1, 1 } do
		local z = -rng:NextNumber(4, 18)
		while z > -L + 10 do
			local u = -z / L
			local near = Vector3.new(side * (off + 32), 0, z)
			local far = Vector3.new(side * (off + rng:NextNumber(58, 72)), 0, z - 8)
			if rng:NextNumber() > u then
				SnowMountains.plant("SnBush", 0.7, 0.9, near, rng, model)
				SnowMountains.plant("SnPine", 0.8, 1.1, far, rng, model, true)
			else
				place("IkLamp", 0.7, 0.9, near, rng, model)
				place("IkTurret", 0.8, 1, far, rng, model, true)
			end
			z -= rng:NextNumber(26, 36)
		end
		z = -8
		while z > -L do
			local u = -z / L
			if u > 0.82 then
				slab(side * (half + 42), z - 6, 84, 13, model)
				z -= 12
			else
				for _ = 1, 2 do
					local w = 6 + u * 42
					slab(side * (half + rng:NextNumber(w / 2, 84 - w / 2)), z, w, 8 + u * 14, model)
				end
				z -= rng:NextNumber(14, 20)
			end
		end
		backdrop(side, function(u)
			return if u < 0.5 then SnowMountains.Palettes.Hills else PALETTES.Walls
		end, function(u)
			return if u < 0.6 then SnowMountains.Palettes.Mountains else PALETTES.Glaciers
		end, back, model)
	end
end

-- Variante 8, premier segment du ROYAUME : derniers sapins, puis la grande porte et la ville.
local function transitionIn(rng: Random, back: Random, model: Model)
	local L = RunConfig.segmentLength()
	local off = RunConfig.trackHalfWidth() - 15
	local gate = prop("IkArch1", 1, CFrame.new(0, 0, -0.35 * L), model, true)
	gate:SetAttribute("OverTrack", true)
	animateLandmark("IkArch1", gate)
	for _, side in { -1, 1 } do
		for i = 1, 3 do
			SnowMountains.plant("SnPine", 0.7, 0.9, Vector3.new(side * (off + rng:NextNumber(58, 68)), 0, -i * 22), rng, model, true)
		end
		citySide(side, 0.45, rng, model, always)
		canal(side, 0.45, rng, model, always)
		backdrop(side, walls, glaciers, back, model)
	end
end

function IceKingdom.buildDecor(variant: number): Model
	local L = RunConfig.segmentLength()
	local rng = Random.new(31000 + variant)
	local back = Random.new(32100 + variant)
	local model = Instance.new("Model")
	model.Name = "Decor" .. variant
	local dv = IceKingdom.DecorVariants
	if variant == dv + 1 then
		transitionOut(rng, back, model)
	elseif variant == dv + 2 then
		transitionIn(rng, back, model)
	else
		local vx = IceKingdom.Voxel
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
			citySide(side, 0, rng, model, free)
			canal(side, 0, rng, model, free)
			backdrop(side, walls, glaciers, back, model)
		end
	end
	return finish(model, CFrame.new(0, 0, -L / 2))
end

-- Bifurcation : balustrade éclairée côté sûr, éclats du temps suspendus côté risqué, eau gelée au fond du ravin.
-- `zone` : Fork.Zone (pas de require de Fork ici : il dépend de BiomeManager, qui charge ce module).
function IceKingdom.decorateFork(model: Model, zone: any, index: number)
	local c = IceKingdom.Colors
	local L = RunConfig.segmentLength()
	local strip = RunConfig.BendStrip
	local half = RunConfig.trackHalfWidth()
	local rng = Random.new(index * 67 + 5)
	for i = 0, math.floor(L / strip) - 1 do
		local a = index * L + (i + 0.5) * strip
		if a < zone.Start + zone.Def.Ramp or a > zone.End - zone.Def.Ramp then
			continue -- seulement sur la portion parallèle
		end
		local o = zone.Def.Offset
		local z = -(i + 0.5) * strip
		local xs = -(o + half + 2.4)
		makeDecor({ Name = "SafeRail", Size = Vector3.new(0.8, 0.8, strip), CFrame = CFrame.new(xs, 2.6, z), Color = c.White }, model)
		makeDecor({ Name = "SafeMarker", Size = Vector3.new(1.6, 4, 1.6), CFrame = CFrame.new(xs, 2, z), Color = c.Banner }, model)
		makeDecor({ Name = "SafeMarker", Size = Vector3.new(1.2, 1.2, 1.2), CFrame = CFrame.new(xs, 4.6, z), Color = c.Glow, Material = NEON }, model)
		for k = 1, 2 do
			local h = rng:NextNumber(2.5, 5)
			local lean = CFrame.Angles(math.rad(rng:NextNumber(-25, 25)), 0, math.rad(rng:NextNumber(-25, 25)))
			local time = k == 1
			makeDecor({ Name = "Shard", Size = Vector3.new(1.3, h, 1.3), CFrame = CFrame.new(o + half + rng:NextNumber(3.5, 6), rng:NextNumber(3, 6), z + rng:NextNumber(-11, 11)) * lean, Color = if time then c.Time else c.IceLight, Material = if time then NEON else nil }, model)
		end
		local w = 2 * (o - half) - 3
		makeDecor({ Name = "RavineWater", Size = Vector3.new(w, 0.6, strip + 0.4), CFrame = CFrame.new(0, -6.6, z), Color = c.IceDark }, model)
		makeDecor({ Name = "RavineWater", Size = Vector3.new(1.6, 0.6, 16), CFrame = CFrame.new(rng:NextNumber(-w, w) * 0.35, -6.4, z) * CFrame.Angles(0, rng:NextNumber(-0.5, 0.5), 0), Color = c.IceLight }, model)
	end
end

-- Éléments repris par la transition vers les Ruines dégelées (IMP-132).
IceKingdom.place = place
IceKingdom.Palettes = PALETTES

return IceKingdom
