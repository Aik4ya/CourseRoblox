--!strict
-- Biome 10 : Jungle antique (IMP-134, PR-007). Même structure que Biomes/ThawedRuins.luau.
--   * de 9 000 à 10 000 m (elle continue au-delà tant que la Jungle profonde n'existe pas) ;
--   * transition depuis les ruines dégelées de 8 900 à 9 100 m (variantes 7 et 8) ;
--   * jungle tropicale serrée et ensoleillée, fleurs vives, flaques et boue ; pyramides à degrés, masques et statues de
--     pierre pris par les racines et les lianes ;
--   * quelques plantes étranges, aucune magie ni bloc lumineux, sauf les alertes des obstacles ;
--   * piste de pierre moussue, obstacles en pierre, en bois et en couleurs vives ;
--   * obstacles : mêmes mécanismes que les ruines dégelées, avec leurs modèles et leurs configurations ;
--   * bifurcation de 9 650 à 9 900 m ; difficulté et vitesse : Difficulty.luau.
-- Modèles : art/blender/ancient_jungle_props.py (version 2 et effets : IMP-156). Effets sans magie : feuilles, pollen,
-- papillons, bulles de boue, cascade du bassin sacré, reflets sur le jade.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(script.Parent.Parent.RunConfig)
local Common = require(script.Parent.Common)
local ThawedRuins = require(script.Parent.ThawedRuins)
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)
local VfxPresets = require(script.Parent.Parent.VfxPresets)
local Props: { [string]: VoxelModel.VoxelData } = require(script.Parent.AncientJungleProps) :: any

local makeDecor = PartUtil.makeDecor
local propParts = VfxPresets.propParts
local largest = VfxPresets.largest
local vfx = VfxPresets.attach
local byColor = VfxPresets.byColor
local extreme = VfxPresets.extreme

-- Couleurs des props (ancient_jungle_props.py) : feuillage, jade, or, eau, écume, boue, mare, cœur de la fleur, pierre sombre.
local LEAF, JADE, GOLD, WATER, WATERL, FOAM, MUD, SWAMP, YELLOW, STONED =
	"2e9e3e", "4cb89a", "d8a838", "3e7a5c", "5aa08a", "a8d8c8", "5e4630", "1e4a3e", "fcd038", "6c6456"

local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon

local AncientJungle = {}

AncientJungle.Id = "AncientJungle"
AncientJungle.DisplayName = "Jungle antique"
AncientJungle.LengthMeters = 1500 -- +500 m toutes les 5 zones (décision du propriétaire du 2026-12-10, IMP-161)

AncientJungle.Colors = {
	-- Socle (Common.buildShell) : chaussée de pierre moussue entre des bas-côtés d'herbe grasse.
	Lane = rgb(106, 122, 82),
	LaneCenter = rgb(120, 137, 93),
	Divider = rgb(188, 204, 128),
	Curb = rgb(140, 118, 88),
	GroundNear = rgb(72, 158, 62),
	GroundFar = rgb(52, 128, 54),
	Cliff = rgb(84, 64, 46),
	Stone = rgb(148, 138, 120),
	StoneLight = rgb(184, 174, 152),
	StoneDark = rgb(108, 100, 86),
	Root = rgb(122, 82, 52),
	RootDark = rgb(87, 58, 38),
	Leaf = rgb(46, 158, 62),
	LeafLight = rgb(126, 208, 74),
	Red = rgb(226, 58, 52),
	Yellow = rgb(252, 208, 56),
	Mud = rgb(94, 70, 48),
	Water = rgb(62, 122, 92),
	Deep = rgb(36, 32, 24),
	Warning = rgb(255, 170, 40),
}

AncientJungle.Ambience = {
	Tint = rgb(250, 255, 232), -- soleil chaud entre les feuillages
	Storm = 0,
}

-- Mur de jungle, puis hauteurs boisées d'où dépassent les pyramides.
AncientJungle.Backdrop = {
	NearInner = { 86, 92 },
	NearDepth = { 28, 36 },
	NearLength = { 30, 46 },
	FarInner = { 126, 138 },
	FarDepth = { 46, 60 },
	FarLength = { 50, 76 },
	Bottom = -30,
	DecorChance = 0.95,
}

---------------------------------------------------------------------------
-- Obstacles (mêmes mécanismes et mêmes dimensions que ThawedRuins.luau)
---------------------------------------------------------------------------

export type ObstacleType = ThawedRuins.ObstacleType

AncientJungle.ObstacleTypes = {
	IdolHead = { Kind = "Wall", Height = 9, Depth = 6 } :: ObstacleType,
	StranglerFig = { Kind = "Wall", Height = 15, Depth = 4 } :: ObstacleType, -- pilier étranglé par un figuier
	PitcherPlant = { Kind = "Wall", Height = 12, Depth = 5 } :: ObstacleType, -- plante-urne géante
	MudPuddle = { Kind = "Low", Height = 1, Depth = 5 } :: ObstacleType,
	ThickRoot = { Kind = "Low", Height = 2.4, Depth = 4 } :: ObstacleType,
	LeafPit = { Kind = "Low", Height = 1, Depth = 8, Erupt = true } :: ObstacleType, -- fosse sous les feuilles
	FallenTrunk = { Kind = "High", Bottom = 3.6, Depth = 5 } :: ObstacleType, -- tronc en travers
	JungleSwamp = { Kind = "Wall", Height = 1, Depth = 30 } :: ObstacleType, -- mare, de part et d'autre d'un passage
	FallingFruit = { Kind = "Wall", Height = 7, Depth = 6, Fall = true } :: ObstacleType,
	TempleBoulder = { Kind = "Wall", Height = 7, Depth = 7, RollShift = 36, RollSpeed = 15 } :: ObstacleType,
	SnapPlant = { Kind = "Wall", Height = 10, Depth = 5, Erupt = true } :: ObstacleType, -- plante carnivore qui jaillit
}

AncientJungle.PrepDistance = ThawedRuins.PrepDistance
AncientJungle.EruptDistance = ThawedRuins.EruptDistance
AncientJungle.Fall = ThawedRuins.Fall

AncientJungle.CodeTypes = {
	J = { "MudPuddle", "ThickRoot", "LeafPit" },
	S = { "FallenTrunk" },
	W = { "IdolHead", "StranglerFig", "PitcherPlant" },
	V = { "JungleSwamp" },
	F = { "FallingFruit" },
	R = { "TempleBoulder" },
	G = { "SnapPlant" },
}

AncientJungle.SingleLaneTypes = { IdolHead = true, StranglerFig = true, PitcherPlant = true, FallingFruit = true, TempleBoulder = true, SnapPlant = true }

AncientJungle.Fork = {
	StartMeters = 650,
	EndMeters = 900,
	Offset = 40,
	Ramp = 150,
}

-- Configurations sur 5 voies, Z = début de rangée (studs). Jouabilité vérifiée au chargement (ObstacleGenerator).
AncientJungle.Patterns = {
	-- Niveau 1
	{ Name = "GrossesRacines", Difficulty = 1, Rows = { { Z = 0, Lanes = { "J", "J", "J", "J", "J" } } } },
	{ Name = "TroncTombe", Difficulty = 1, Rows = { { Z = 0, Lanes = { "S", "S", "S", "S", "S" } } } },
	{ Name = "SentierEtroit", Difficulty = 1, Rows = { { Z = 0, Lanes = { ".", "W", "W", "W", "W" } } } },
	{ Name = "DeuxIdoles", Difficulty = 1, Rows = { { Z = 0, Lanes = { ".", ".", "W", "W", "W" } }, { Z = 45, Lanes = { "W", "W", ".", "W", "." } } } },
	{ Name = "MareTranquille", Difficulty = 1, Rows = { { Z = 0, Lanes = { "V", "V", ".", ".", "V" } } } },
	-- Niveau 2
	{ Name = "GueDeDroite", Difficulty = 2, Rows = { { Z = 0, Lanes = { "V", "V", "V", ".", "V" } } } },
	{ Name = "SousLesLianes", Difficulty = 2, Rows = { { Z = 0, Lanes = { "S", "W", "S", "W", "S" } }, { Z = 45, Lanes = { "J", ".", "J", ".", "J" } } } },
	{ Name = "PlantesAffamees", Difficulty = 2, Rows = { { Z = 0, Lanes = { ".", "G", ".", "G", "." } }, { Z = 45, Lanes = { "J", "J", "J", "J", "J" } } } },
	{ Name = "FruitsMurs", Difficulty = 2, Rows = { { Z = 0, Lanes = { ".", "F", ".", "F", "." } }, { Z = 45, Lanes = { "F", ".", "F", ".", "F" } } } },
	{ Name = "BoulesDuTemple", Difficulty = 2, Rows = { { Z = 0, Lanes = { ".", "W", ".", "W", "." } }, { Z = 45, Lanes = { "R", ".", ".", ".", "R" } } } },
	{ Name = "MurDIdoles", Difficulty = 2, Rows = { { Z = 0, Lanes = { "W", "W", "W", "W", "." } }, { Z = 48, Lanes = { "S", "S", "S", "S", "S" } } } },
	-- Niveau 3
	{ Name = "MareAuxFruits", Difficulty = 3, Rows = { { Z = 0, Lanes = { "V", ".", "V", "V", "V" } }, { Z = 60, Lanes = { ".", "F", ".", "F", "." } } } },
	{ Name = "EscalierEnglouti", Difficulty = 3, Rows = { { Z = 0, Lanes = { "J", "W", "J", "W", "J" } }, { Z = 45, Lanes = { "S", "S", "S", "S", "S" } }, { Z = 90, Lanes = { "W", "W", "W", ".", "W" } } } },
	{ Name = "LacetsDeLaJungle", Difficulty = 3, Rows = { { Z = 0, Lanes = { ".", "W", "W", "W", "W" } }, { Z = 45, Lanes = { "W", "W", ".", "W", "W" } }, { Z = 90, Lanes = { "W", "W", "W", "W", "." } } } },
	{ Name = "JardinCarnivore", Difficulty = 3, Rows = { { Z = 0, Lanes = { "G", "G", ".", "G", "G" } }, { Z = 45, Lanes = { ".", "G", "W", "G", "." } }, { Z = 90, Lanes = { "J", "J", "J", "J", "J" } } } },
	{ Name = "PiegeDuTemple", Difficulty = 3, Rows = { { Z = 0, Lanes = { "J", "J", "J", "J", "J" } }, { Z = 45, Lanes = { "W", ".", "W", ".", "W" } }, { Z = 90, Lanes = { ".", "R", ".", "R", "." } } } },
	-- Niveau 4
	{ Name = "GrandeMare", Difficulty = 4, Rows = { { Z = 0, Lanes = { "V", ".", "V", "V", "V" } }, { Z = 60, Lanes = { "W", "J", "W", "J", "W" } }, { Z = 105, Lanes = { "W", "W", "W", ".", "W" } } } },
	{ Name = "ParvisDesMasques", Difficulty = 4, Rows = { { Z = 0, Lanes = { "W", "J", "W", "J", "W" } }, { Z = 45, Lanes = { ".", "W", ".", "W", "." } }, { Z = 90, Lanes = { "W", "S", "W", "S", "W" } }, { Z = 135, Lanes = { ".", "G", "G", "G", "." } } } },
	{ Name = "PluieDeFruits", Difficulty = 4, Rows = { { Z = 0, Lanes = { "F", ".", "F", "F", "F" } }, { Z = 45, Lanes = { ".", "F", ".", "F", "." } }, { Z = 90, Lanes = { "S", "S", "S", "S", "S" } }, { Z = 135, Lanes = { ".", "W", "W", "W", "." } } } },
	{ Name = "FuiteDuTemple", Difficulty = 4, Rows = { { Z = 0, Lanes = { "J", "J", "J", "J", "J" } }, { Z = 45, Lanes = { "S", "S", "S", "S", "S" } }, { Z = 90, Lanes = { "W", ".", "W", ".", "W" } }, { Z = 135, Lanes = { ".", "R", ".", "R", "." } } } },
	-- Niveau 5
	{ Name = "DeuxMares", Difficulty = 5, Rows = { { Z = 0, Lanes = { "V", "V", ".", "V", "V" } }, { Z = 60, Lanes = { "W", ".", "W", ".", "W" } }, { Z = 105, Lanes = { "V", "V", ".", "V", "V" } } } },
	{ Name = "CoeurDeLaJungle", Difficulty = 5, Rows = { { Z = 0, Lanes = { "S", "W", "J", "W", "S" } }, { Z = 45, Lanes = { "W", ".", "G", ".", "W" } }, { Z = 90, Lanes = { "J", "W", "W", "W", "J" } }, { Z = 135, Lanes = { "F", ".", "R", ".", "F" } } } },
	{ Name = "ColereDesIdoles", Difficulty = 5, Rows = { { Z = 0, Lanes = { "W", "J", "G", "J", "W" } }, { Z = 45, Lanes = { ".", "W", ".", "W", "." } }, { Z = 90, Lanes = { "W", "S", "W", "S", "W" } }, { Z = 135, Lanes = { "F", "W", ".", "W", "F" } } } },
}

AncientJungle.DecorVariants = 6
-- Variantes de transition : 7 = dernier segment des ruines (l'herbe gagne), 8 = premier segment de la jungle.
AncientJungle.TransitionSteps = 2

-- Repères par variante (mêmes règles que ThawedRuins.Voxel : couloir de ±31 studs libre, rien sous 34 studs au-dessus).
AncientJungle.Voxel = {
	ObstacleScale = 0.5,
	Landmarks = {
		[1] = { { Prop = "AjArch1", Z = 0.5 } },
		[2] = { { Prop = "AjTemple1", Z = 0.3, Side = 1, X = 55 }, { Prop = "AjHeart1", Z = 0.72, Side = -1, X = 46 } },
		[3] = { { Prop = "AjArch2", Z = 0.5 } },
		[4] = { { Prop = "AjHeart2", Z = 0.3, Side = 1, X = 46 }, { Prop = "AjTemple2", Z = 0.72, Side = -1, X = 52 } },
		[5] = { { Prop = "AjArch3", Z = 0.5 } },
		[6] = { { Prop = "AjTemple3", Z = 0.3, Side = -1, X = 53 }, { Prop = "AjHeart3", Z = 0.72, Side = 1, X = 46 } },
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
local function partOf(model: Model, hex: string): BasePart?
	return largest(byColor(propParts(model, false), hex))
end

local function finish(model: Model, pivot: CFrame): Model
	model.WorldPivot = pivot
	return model
end

local function prop(name: string, scale: number, cframe: CFrame, parent: Instance, shadow: boolean?): Model
	local data = Props[name]
	assert(data, `AncientJungle : prop voxel inconnu {name}`)
	return VoxelModel.build(data, scale, cframe, parent, { CanCollide = false, CastShadow = shadow })
end

-- Obstacle de type `typeName` couvrant `span` voies voisines. Repère : face avant en z = 0, vers -z.
-- Pièces animées par TrackGenerator : « Prep » et « Jet » (invisibles au repos), « Rock » (chute), « RollDust ».
function AncientJungle.buildObstacle(typeName: string, span: number, rng: Random): Model
	local model = Instance.new("Model")
	model.Name = typeName
	local c = AncientJungle.Colors
	local t = AncientJungle.ObstacleTypes[typeName]
	assert(t, `AncientJungle.buildObstacle : type inconnu {typeName}`)
	local width = span * RunConfig.LaneWidth - 1
	local d = t.Depth
	local scale = AncientJungle.Voxel.ObstacleScale
	local v = rng:NextInteger(1, 3)

	if typeName == "JungleSwamp" then
		-- Trois tronçons courts à la suite : la courbure de l'horizon abaisse chaque pièce selon son centre.
		local len = (d - 1) / 3
		for k = 1, 3 do
			local piece = prop(`JungleSwamp{k}_{span}`, scale, CFrame.new(0, 0, -0.5 - (k - 0.5) * len), model)
			if k == 2 then
				vfx("MudBubble", partOf(piece, SWAMP), math.min(span, 3) * 0.5) -- bulles qui crèvent sur la mare
			end
		end
		for _, z in { -0.4, -d + 0.4 } do
			obstaclePart({ Name = "Edge", Size = Vector3.new(width + 0.6, 1, 0.8), CFrame = CFrame.new(0, 0.5, z), Color = c.StoneLight }, model)
		end
		return finish(model, CFrame.new())
	elseif typeName == "FallingFruit" then
		-- Cercle d'alerte orange toujours visible ; le fruit (« Rock ») tombe.
		local ring = 7.4
		for _, s in { -1, 1 } do
			obstaclePart({ Name = "Warning", Size = Vector3.new(ring, 0.25, 0.7), CFrame = CFrame.new(0, 0.12, -d / 2 + s * ring / 2), Color = c.Warning, Material = NEON }, model)
			obstaclePart({ Name = "Warning", Size = Vector3.new(0.7, 0.25, ring), CFrame = CFrame.new(s * ring / 2, 0.12, -d / 2), Color = c.Warning, Material = NEON }, model)
		end
		local rock = prop(`FallingFruit{v}`, scale, CFrame.new(0, 0, -d / 2), model, true)
		rock.Name = "Rock"
		rock.WorldPivot = CFrame.new(0, (t.Height :: number) / 2, -d / 2)
		vfx("LeafDrop", largest(propParts(rock, false)), 6) -- feuilles arrachées pendant la chute
		return finish(model, CFrame.new())
	end

	local wide = typeName == "MudPuddle" or typeName == "ThickRoot" or typeName == "LeafPit" or typeName == "FallenTrunk"
	local voxel = prop(if wide then `{typeName}{v}_{span}` else typeName .. v, scale, CFrame.new(0, 0, -d / 2), model, true)
	if typeName == "TempleBoulder" then
		local dust = vfx("RuinRoll", largest(propParts(voxel, false)))
		if dust then
			dust.Name = "RollDust" -- allumé par TrackGenerator pendant qu'elle roule
			dust.Enabled = false
		end
		return finish(model, CFrame.new(0, (t.Height :: number) / 2, -d / 2)) -- pivot au centre de la boule
	elseif typeName == "LeafPit" then
		-- « Prep » : les feuilles s'enfoncent (orange d'alerte) ; « Jet » : la fosse s'ouvre (à sauter).
		for i = 1, 3 do
			hidden({ Name = "Prep", Size = Vector3.new(width * 0.6, 0.26, 0.8), CFrame = CFrame.new(0, 1, -i * d / 4), Color = c.Warning, Material = NEON }, model)
		end
		local void = hidden({ Name = "Jet", Size = Vector3.new(width - 1, 0.5, d - 1.6), CFrame = CFrame.new(0, 1, -d / 2), Color = c.Deep }, model)
		local scatter = vfx("LeafScatter", void, math.min(span, 3)) -- les feuilles s'envolent quand la fosse s'ouvre
		if scatter then
			scatter.Enabled = false
		end
		for _, z in { -0.5, -d + 0.5 } do
			hidden({ Name = "Jet", Size = Vector3.new(width, 1.4, 1), CFrame = CFrame.new(0, 0.7, z), Color = c.StoneLight }, model)
		end
	elseif typeName == "SnapPlant" then
		-- « Prep » : le cœur se soulève (orange d'alerte) ; « Jet » : tige et mâchoires qui bloquent la voie.
		hidden({ Name = "Prep", Size = Vector3.new(4, 0.6, 3), CFrame = CFrame.new(0, 1.2, -d / 2), Color = c.Warning, Material = NEON }, model)
		local h = t.Height :: number
		local stem = hidden({ Name = "Jet", Size = Vector3.new(2.4, h * 0.5, 2.4), CFrame = CFrame.new(0, h * 0.25, -d / 2), Color = c.LeafLight }, model)
		local spores = vfx("SporeBurst", stem) -- bouffée de spores quand elle jaillit
		if spores then
			spores.Enabled = false
		end
		for _, s in { -1, 1 } do
			hidden({ Name = "Jet", Size = Vector3.new(3, h * 0.5, 4.4), CFrame = CFrame.new(s * 1.9, h * 0.72, -d / 2) * CFrame.Angles(0, 0, -s * 0.2), Color = c.Red }, model)
		end
		hidden({ Name = "Jet", Size = Vector3.new(1.4, h * 0.3, 4.8), CFrame = CFrame.new(0, h * 0.8, -d / 2), Color = c.Yellow }, model)
	elseif typeName == "MudPuddle" then
		vfx("MudBubble", partOf(voxel, MUD), math.min(span, 3) * 0.4)
	elseif typeName == "StranglerFig" or typeName == "PitcherPlant" then -- quelques feuilles tombent du haut
		vfx("LeafDrop", extreme(byColor(propParts(voxel, false), LEAF), true), 0.5)
	elseif typeName == "IdolHead" then
		vfx("JadeGlint", partOf(voxel, JADE) or partOf(voxel, GOLD), 0.6)
	end
	return finish(model, CFrame.new())
end

function AncientJungle.buildShell(): Model
	return Common.buildShell(AncientJungle.Colors)
end

---------------------------------------------------------------------------
-- Décor
---------------------------------------------------------------------------

-- Plaque d'herbe sur la terre des ruines (transition).
local function turf(x: number, z: number, w: number, l: number, parent: Instance)
	makeDecor({ Name = "GroundPatch", Size = Vector3.new(w, 0.1, l), CFrame = CFrame.new(x, 0.03, z), Color = AncientJungle.Colors.GroundNear, Studs = true }, parent)
end

-- Une des trois versions d'un prop, la façade tournée vers la piste.
local function place(base: string, min: number, max: number, pos: Vector3, rng: Random, parent: Instance, shadow: boolean?): Model
	local side = math.sign(pos.X)
	return prop(base .. rng:NextInteger(1, 3), rng:NextNumber(min, max), CFrame.lookAt(pos, pos - Vector3.new(side, 0, 0)), parent, shadow)
end

-- Une des trois versions d'une plante, tournée au hasard.
local function plant(base: string, min: number, max: number, pos: Vector3, rng: Random, parent: Instance, shadow: boolean?): Model
	return prop(base .. rng:NextInteger(1, 3), rng:NextNumber(min, max), CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0), parent, shadow)
end

type Palette = typeof(ThawedRuins.Palettes.Terraces)

local PALETTES = {
	Canopy = { Dirt = { rgb(44, 112, 50), rgb(34, 92, 46) }, Cap = { rgb(62, 160, 60), rgb(84, 180, 66), rgb(40, 132, 56) }, Heights = { 18, 24, 30, 36 }, Deco = "canopy" } :: Palette,
	Heights = { Dirt = { rgb(58, 118, 64), rgb(46, 102, 60) }, Cap = { rgb(78, 168, 70), rgb(58, 146, 66) }, Heights = { 42, 52, 62, 74 }, Deco = "pyramid" } :: Palette,
}

-- Rangée jointive (même méthode que les autres biomes) ; lianes sur le mur de jungle.
local function backRow(side: number, inner: { number }, depth: { number }, length: { number }, paletteAt: (number) -> Palette, rng: Random, parent: Instance)
	local L = RunConfig.segmentLength()
	local off = RunConfig.trackHalfWidth() - 15
	local b = AncientJungle.Backdrop
	local c = AncientJungle.Colors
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
		local canopy = palette.Deco == "canopy"
		if canopy and len > 12 then
			local drop = h * rng:NextNumber(0.4, 0.8)
			makeDecor({ Name = "Liana", Size = Vector3.new(0.8, drop, rng:NextNumber(2, 5)), CFrame = CFrame.new(side * (x0 - 1), h - drop / 2, z - rng:NextNumber(3, len - 3)), Color = pick({ c.Leaf, c.LeafLight }, rng) }, parent)
		end
		-- Formes simples (AjFar) : 1 à 3 = cimes, 4 à 6 = pyramides ; rien sur les ruines (transition).
		if (canopy or palette.Deco == "pyramid") and rng:NextNumber() < b.DecorChance then
			local temple = not canopy and rng:NextNumber() < 0.6
			local p = Vector3.new(side * (x0 + dep * (if canopy then 0.45 else rng:NextNumber(0.3, 0.4))), h - (if temple then 6 else 0), z - len / 2)
			prop("AjFar" .. rng:NextInteger(1, 3) + (if temple then 3 else 0), rng:NextNumber(1, 1.4), CFrame.lookAt(p, p - Vector3.new(side, 0, 0)), parent)
		end
		z -= len
	end
end

local function backdrop(side: number, near: (number) -> Palette, far: (number) -> Palette, rng: Random, parent: Instance)
	local b = AncientJungle.Backdrop
	backRow(side, b.NearInner, b.NearDepth, b.NearLength, near, rng, parent)
	backRow(side, b.FarInner, b.FarDepth, b.FarLength, far, rng, parent)
end

local function canopies(_u: number): Palette
	return PALETTES.Canopy
end

local function heights(_u: number): Palette
	return PALETTES.Heights
end

-- Sol humide au-delà du couloir du gardien : une flaque, de la boue ou une grosse racine par bande de courbure.
local function wetland(side: number, u0: number, rng: Random, parent: Instance, free: (number, number) -> boolean)
	local c = AncientJungle.Colors
	local strip = RunConfig.BendStrip
	local off = RunConfig.trackHalfWidth() - 15
	local count = math.floor(RunConfig.segmentLength() / strip)
	for i = math.floor(u0 * count), count - 1 do
		local z = -(i + 0.5) * strip
		if free(side, z) then
			local x = side * (off + rng:NextNumber(40, 45))
			if rng:NextNumber() < 0.65 then
				makeDecor({ Name = "Mud", Size = Vector3.new(rng:NextNumber(9, 13), 0.2, rng:NextNumber(14, 20)), CFrame = CFrame.new(x, 0.08, z), Color = c.Mud }, parent)
				makeDecor({ Name = "Puddle", Size = Vector3.new(rng:NextNumber(5, 8), 0.2, rng:NextNumber(7, 12)), CFrame = CFrame.new(x, 0.14, z), Color = c.Water }, parent)
			else
				local turn = CFrame.Angles(0, rng:NextNumber(-0.7, 0.7), 0)
				makeDecor({ Name = "Root", Size = Vector3.new(11, 2, 2.2), CFrame = CFrame.new(x, 0.6, z) * turn, Color = c.Root }, parent)
				makeDecor({ Name = "Root", Size = Vector3.new(2, 1.6, 10), CFrame = CFrame.new(x, 0.5, z) * turn, Color = c.RootDark }, parent)
			end
		end
	end
end

-- Jungle sur la portion [u0, 1] du segment, d'un côté.
local function jungleSide(side: number, u0: number, rng: Random, parent: Instance, free: (number, number) -> boolean)
	local L = RunConfig.segmentLength()
	local off = RunConfig.trackHalfWidth() - 15
	-- Bord de piste (hors du couloir de ±31) : buissons et plantes basses.
	local z = -u0 * L - rng:NextNumber(4, 12)
	while z > -L + 6 do
		if free(side, z) then
			plant(if rng:NextNumber() < 0.65 then "AjBush" else "AjPlant", 0.7, 0.95, Vector3.new(side * (off + rng:NextNumber(31, 33)), 0, z), rng, parent)
		end
		z -= rng:NextNumber(14, 22)
	end
	-- Sous-bois : grandes plantes et vestiges.
	z = -u0 * L - rng:NextNumber(8, 20)
	while z > -L + 10 do
		if free(side, z) then
			local p = Vector3.new(side * (off + rng:NextNumber(52, 57)), 0, z)
			if rng:NextNumber() < 0.75 then
				plant("AjPlant", 1.1, 1.6, p, rng, parent)
			else
				place("AjRuin", 0.9, 1.1, p, rng, parent, true)
			end
		end
		z -= rng:NextNumber(20, 30)
	end
	-- Arbres rapprochés.
	z = -u0 * L - rng:NextNumber(8, 16)
	while z > -L + 10 do
		if free(side, z) then
			plant("AjTree", 1, 1.35, Vector3.new(side * (off + rng:NextNumber(66, 74)), 0, z), rng, parent, true)
		end
		z -= rng:NextNumber(17, 23)
	end
end

-- Repères animés : feuilles qui tombent des cimes, reflets sur le jade et l'or, pollen de la fleur géante, cascade
-- du bassin sacré, poussière de la pyramide effondrée. Rien de magique.
local function animateLandmark(name: string, model: Model)
	local base, v = string.sub(name, 1, -2), string.sub(name, -1)
	local parts = propParts(model, false)
	vfx("JadeGlint", partOf(model, JADE) or partOf(model, GOLD), 1.5)
	vfx("LeafDrop", extreme(byColor(parts, LEAF), true), 2)
	if base == "AjHeart" then
		if v == "2" then
			vfx("PollenDrift", partOf(model, YELLOW), 1.5)
			vfx("JungleButterfly", partOf(model, YELLOW), 1)
		elseif v == "3" then
			vfx("AqueductFall", partOf(model, FOAM), 0.6) -- la tête de serpent crache la cascade
			vfx("AqueductSplash", partOf(model, WATERL), 0.6)
			vfx("MeltRipple", partOf(model, WATER), 1.5)
		end
	elseif base == "AjTemple" and v == "3" then
		vfx("CrumbleDust", extreme(byColor(parts, STONED), true), 0.6)
		vfx("PebbleFall", extreme(byColor(parts, STONED), true), 1)
	end
end

local function always(_side: number, _z: number): boolean
	return true
end

-- Variante 7, posée sur le sol des RUINES : l'herbe gagne la terre, les arbres remplacent les maisons.
local function transitionOut(rng: Random, back: Random, model: Model)
	local L = RunConfig.segmentLength()
	local off = RunConfig.trackHalfWidth() - 15
	local half = RunConfig.trackHalfWidth() + 1
	for _, side in { -1, 1 } do
		local z = -rng:NextNumber(10, 18)
		while z > -L + 13 do
			local u = -z / L
			local near = Vector3.new(side * (off + 32), 0, z)
			local far = Vector3.new(side * (off + rng:NextNumber(64, 72)), 0, z)
			if rng:NextNumber() > u then
				ThawedRuins.place(if rng:NextNumber() < 0.5 then "RuBit" else "RuGrass", 0.7, 0.9, near, rng, model)
				ThawedRuins.place("RuHouse", 0.9, 1.1, far, rng, model, true)
			else
				plant("AjBush", 0.7, 0.9, near, rng, model)
				plant("AjTree", 0.9, 1.2, far, rng, model, true)
			end
			z -= rng:NextNumber(22, 30)
		end
		z = -8
		while z > -L do
			local u = -z / L
			if u > 0.82 then
				turf(side * (half + 42), z - 6, 84, 13, model)
				z -= 12
			else
				for _ = 1, 2 do
					local w = 6 + u * 42
					turf(side * (half + rng:NextNumber(w / 2, 84 - w / 2)), z, w, 8 + u * 14, model)
				end
				z -= rng:NextNumber(14, 20)
			end
		end
		backdrop(side, function(u)
			return if u < 0.5 then ThawedRuins.Palettes.Terraces else PALETTES.Canopy
		end, function(u)
			return if u < 0.6 then ThawedRuins.Palettes.Mesas else PALETTES.Heights
		end, back, model)
	end
end

-- Variante 8, premier segment de la JUNGLE : dernières maisons des ruines, prises par les arbres.
local function transitionIn(rng: Random, back: Random, model: Model)
	local off = RunConfig.trackHalfWidth() - 15
	for _, side in { -1, 1 } do
		for i = 1, 2 do
			ThawedRuins.place("RuTower", 0.8, 0.9, Vector3.new(side * (off + 54), 0, -i * 36), rng, model, true)
		end
		jungleSide(side, 0.3, rng, model, always)
		for i = 1, 4 do
			plant("AjTree", 0.9, 1.1, Vector3.new(side * (off + rng:NextNumber(68, 74)), 0, -i * 20), rng, model, true)
			plant("AjBush", 0.7, 0.9, Vector3.new(side * (off + 32), 0, -i * 20), rng, model)
		end
		wetland(side, 0.3, rng, model, always)
		backdrop(side, canopies, heights, back, model)
	end
end

function AncientJungle.buildDecor(variant: number): Model
	local L = RunConfig.segmentLength()
	local rng = Random.new(37000 + variant)
	local back = Random.new(38100 + variant)
	local model = Instance.new("Model")
	model.Name = "Decor" .. variant
	local dv = AncientJungle.DecorVariants
	if variant == dv + 1 then
		transitionOut(rng, back, model)
	elseif variant == dv + 2 then
		transitionIn(rng, back, model)
	else
		local vx = AncientJungle.Voxel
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
			jungleSide(side, 0, rng, model, free)
			wetland(side, 0, rng, model, free)
			backdrop(side, canopies, heights, back, model)
		end
	end
	return finish(model, CFrame.new(0, 0, -L / 2))
end

-- Bifurcation : garde-corps de bois fleuri côté sûr, épines côté risqué, mare au fond du ravin.
-- `zone` : Fork.Zone (pas de require de Fork ici : il dépend de BiomeManager, qui charge ce module).
function AncientJungle.decorateFork(model: Model, zone: any, index: number)
	local c = AncientJungle.Colors
	local L = RunConfig.segmentLength()
	local strip = RunConfig.BendStrip
	local half = RunConfig.trackHalfWidth()
	local rng = Random.new(index * 73 + 5)
	for i = 0, math.floor(L / strip) - 1 do
		local a = index * L + (i + 0.5) * strip
		if a < zone.Start + zone.Def.Ramp or a > zone.End - zone.Def.Ramp then
			continue -- seulement sur la portion parallèle
		end
		local o = zone.Def.Offset
		local z = -(i + 0.5) * strip
		local xs = -(o + half + 2.6)
		makeDecor({ Name = "SafeRail", Size = Vector3.new(0.9, 0.9, strip), CFrame = CFrame.new(xs, 2.6, z), Color = c.Root }, model)
		makeDecor({ Name = "SafeMarker", Size = Vector3.new(1.6, 4, 1.6), CFrame = CFrame.new(xs, 2, z), Color = c.RootDark }, model)
		makeDecor({ Name = "SafeMarker", Size = Vector3.new(2.2, 1.2, 2.2), CFrame = CFrame.new(xs, 4.4, z), Color = c.Yellow }, model)
		for k = 1, 2 do
			local h = rng:NextNumber(3, 6.5)
			local lean = CFrame.Angles(math.rad(rng:NextNumber(-25, 25)), 0, math.rad(rng:NextNumber(-5, 25)))
			makeDecor({ Name = "Thorn", Size = Vector3.new(1.4, h, 1.4), CFrame = CFrame.new(o + half + rng:NextNumber(4, 6.5), h * 0.4, z + rng:NextNumber(-11, 11)) * lean, Color = if k == 1 then c.Red else c.RootDark }, model)
		end
		local w = 2 * (o - half) - 3
		makeDecor({ Name = "RavineWater", Size = Vector3.new(w, 0.6, strip + 0.4), CFrame = CFrame.new(0, -6.6, z), Color = c.Water }, model)
		makeDecor({ Name = "RavineLeaf", Size = Vector3.new(rng:NextNumber(3, 6), 0.4, rng:NextNumber(3, 6)), CFrame = CFrame.new(rng:NextNumber(-w, w) * 0.35, -6.1, z), Color = c.LeafLight }, model)
	end
end

return AncientJungle
