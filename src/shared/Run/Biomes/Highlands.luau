--!strict
-- Biome 5 : Hautes Terres Rocheuses (IMP-024). Même structure que Biomes/AshDesert.luau. Validé par
-- le propriétaire le 2026-12-06 :
--   * de 4 000 à 5 000 m ;
--   * transition depuis le désert de cendres de 3 900 à 4 100 m (variantes 7 et 8), prolongée par trois
--     segments où les dernières cendres disparaissent et où les falaises grandissent (9 à 11) ;
--   * ciel : seulement la teinte d'ambiance (plus claire que les cendres) ; falaises, montagnes,
--     mesas et ponts naturels en décor ;
--   * même style que les zones précédentes (blocs colorés, pas de contours ni de cel shading) ;
--   * obstacles fixes : bloc géant, colonne, pilier incliné (murs), crevasse, amas de pierres (à
--     sauter), arche basse (à glisser), pont rocheux étroit (voies de vide sur une longue portion) ;
--   * obstacles animés, annoncés : éboulement (cercle orange, mécanisme du volcan), rocher roulant
--     (mécanisme du désert), dalle qui s'effondre (fissures puis trou), rafale de vent (traînées au
--     sol puis couloir de vent qui bloque la voie ; le joueur n'est jamais poussé) ;
--   * bifurcation de 4 650 à 4 900 m, habillée par decorateFork : route de montagne stable côté sûr,
--     bord de falaise qui s'effrite et canyon côté risqué (système de bifurcation inchangé) ;
--   * difficulté et vitesse : Difficulty.luau ; premières configurations de niveau 5 du jeu.
-- Voxel (IMP-090, zone refaite comme les zones 1 à 4, 2026-12-07) : décor, obstacles et repères en props voxel
-- (art/blender/highlands_props.py -> HighlandsProps.luau), trois versions de chaque modèle qui alternent, sol peint.
-- Repères : pont naturel au-dessus de la piste (3 versions), sanctuaire du vent et bélier des cimes (3 versions chacun).
-- VFX (IMP-091) : ambiance de vent (RunVFX), obstacles vivants et repères animés (VfxPresets).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(script.Parent.Parent.RunConfig)
local Common = require(script.Parent.Common)
local AshDesert = require(script.Parent.AshDesert)
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)
local VfxPresets = require(script.Parent.Parent.VfxPresets)
local Props: { [string]: VoxelModel.VoxelData } = require(script.Parent.HighlandsProps) :: any

local makeDecor = PartUtil.makeDecor

local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local A = AshDesert.Props

local Highlands = {}

Highlands.Id = "Highlands"
Highlands.DisplayName = "Hautes Terres Rocheuses"
Highlands.LengthMeters = 1000

Highlands.Colors = {
	-- Socle (Common.buildShell) : dalles de pierre beige clair, bordures brun pierre.
	Lane = rgb(204, 192, 174),
	LaneCenter = rgb(214, 203, 186),
	Divider = rgb(234, 227, 214),
	Curb = rgb(112, 94, 80),
	GroundNear = rgb(150, 132, 112), -- terre de pierre brune
	GroundFar = rgb(134, 118, 100),
	Cliff = rgb(112, 98, 86),
	Rock = { rgb(124, 117, 112), rgb(144, 136, 128), rgb(106, 100, 96) },
	Stone = { rgb(152, 124, 98), rgb(134, 108, 86), rgb(170, 140, 110) },
	Beige = { rgb(198, 180, 152), rgb(182, 164, 138) },
	Light = rgb(204, 199, 192),
	Ochre = rgb(196, 124, 72), -- nuance orangée héritée des terres volcaniques
	DeadWood = rgb(96, 78, 64),
	Shrub = { rgb(128, 136, 82), rgb(110, 120, 72) },
	Void = rgb(26, 22, 22),
	VoidWall = rgb(70, 58, 50),
	Wind = { rgb(226, 238, 246), rgb(200, 222, 236) },
	Warning = rgb(255, 170, 40),
}

-- Teinte d'ambiance : presque neutre, plus claire que le désert de cendres (fondu 3 900-4 100 m).
Highlands.Ambience = {
	Tint = rgb(252, 244, 232),
}

Highlands.Backdrop = {
	NearInner = { 80, 92 },
	NearDepth = { 30, 45 },
	NearLength = { 40, 70 },
	NearHeights = { 26, 34, 42, 50 }, -- falaises
	FarInner = { 125, 140 },
	FarDepth = { 40, 60 },
	FarLength = { 50, 90 },
	FarHeights = { 70, 88, 106, 124 }, -- montagnes imposantes
	Bottom = -30,
	DecorChance = 0.45,
}

---------------------------------------------------------------------------
-- Obstacles
---------------------------------------------------------------------------
-- Kind : « Low » = à sauter, « High » = à glisser dessous, « Wall » = à éviter (ObstacleGenerator).
-- Le pont rocheux (Chasm) est un mur : voies de vide de 30 studs, le joueur reste sur le pont.
-- Obstacles animés (mécanismes existants, TrackGenerator.animate) :
--   Erupt : dalle qui s'effondre (à sauter) et rafale de vent (mur), « Prep » à PrepDistance,
--     « Jet » à EruptDistance.
--   Fall : éboulement, cercle orange au sol visible en permanence.
--   RollShift / RollSpeed : rocher roulant (même mécanisme que le désert et le volcan).

export type ObstacleType = {
	Kind: string,
	Height: number?,
	Bottom: number?,
	Depth: number,
	RollShift: number?,
	RollSpeed: number?,
	Erupt: boolean?,
	Fall: boolean?,
}

Highlands.ObstacleTypes = {
	Boulder = { Kind = "Wall", Height = 9, Depth = 6 } :: ObstacleType, -- bloc rocheux géant
	StoneColumn = { Kind = "Wall", Height = 15, Depth = 4 } :: ObstacleType, -- colonne de pierre
	TiltedPillar = { Kind = "Wall", Height = 12, Depth = 5 } :: ObstacleType, -- pilier incliné
	Crevasse = { Kind = "Low", Height = 1, Depth = 5 } :: ObstacleType, -- crevasse
	Rubble = { Kind = "Low", Height = 2.4, Depth = 4 } :: ObstacleType, -- amas de pierres
	CollapseSlab = { Kind = "Low", Height = 1, Depth = 8, Erupt = true } :: ObstacleType, -- dalle qui s'effondre
	LowArch = { Kind = "High", Bottom = 3.6, Depth = 5 } :: ObstacleType, -- arche rocheuse basse
	Chasm = { Kind = "Wall", Height = 1, Depth = 30 } :: ObstacleType, -- vide autour d'un pont rocheux
	RockSlide = { Kind = "Wall", Height = 7, Depth = 6, Fall = true } :: ObstacleType, -- éboulement
	RollingBoulder = { Kind = "Wall", Height = 7, Depth = 7, RollShift = 36, RollSpeed = 15 } :: ObstacleType,
	WindGust = { Kind = "Wall", Height = 10, Depth = 5, Erupt = true } :: ObstacleType, -- rafale de vent
}

Highlands.PrepDistance = 180 -- studs : fissures qui s'ouvrent / traînées de vent (6 s avant l'arrivée)
Highlands.EruptDistance = 100 -- studs : trou / couloir de vent (3,3 s avant l'arrivée)
Highlands.Fall = {
	Land = 90, -- les pierres touchent le sol quand le joueur est à 90 studs (3 s)
	Height = 60,
	Rate = 1.5,
}

Highlands.CodeTypes = {
	J = { "Crevasse", "Rubble", "CollapseSlab" },
	S = { "LowArch" },
	W = { "Boulder", "StoneColumn", "TiltedPillar" },
	V = { "Chasm" },
	F = { "RockSlide" },
	R = { "RollingBoulder" },
	G = { "WindGust" },
}

Highlands.SingleLaneTypes = { Boulder = true, StoneColumn = true, TiltedPillar = true, RockSlide = true, RollingBoulder = true, WindGust = true }

-- Bifurcation (validée le 2026-12-06) : même stade que les zones précédentes, 650 à 900 m après le
-- début du biome, soit 4 650 à 4 900 m. Habillage : Highlands.decorateFork.
Highlands.Fork = {
	StartMeters = 650,
	EndMeters = 900,
	Offset = 40,
	Ramp = 150,
	-- Difficulté des deux pistes : Difficulty.luau (sûre = zone, risquée = ≈ 5 zones plus loin).
}

---------------------------------------------------------------------------
-- Configurations sur 5 voies (voie 1 = gauche … voie 5 = droite), Z = début de rangée (studs).
-- « V » (vide, 30 studs de long), « F », « R » et « G » sont des murs pour l'équité ; « R » est placé
-- au point de rencontre et sa voie reste libre sur la course du rocher (vérifié par ObstacleGenerator).
---------------------------------------------------------------------------

Highlands.Patterns = {
	-- Niveau 1 — Découverte
	{ Name = "BlocsGeants", Difficulty = 1, Rows = { { Z = 0, Lanes = { ".", "W", ".", "W", "." } } } },
	{ Name = "ArcheBasse", Difficulty = 1, Rows = { { Z = 0, Lanes = { "S", "S", "S", "S", "S" } } } },
	{ Name = "Crevasse", Difficulty = 1, Rows = { { Z = 0, Lanes = { "J", "J", "J", "J", "J" } } } },
	{ Name = "Eboulis", Difficulty = 1, Rows = { { Z = 0, Lanes = { "J", "J", ".", "J", "J" } } } },
	{ Name = "PontLarge", Difficulty = 1, Rows = { { Z = 0, Lanes = { "V", ".", ".", ".", "V" } } } },
	{
		Name = "Colonnes",
		Difficulty = 1,
		Rows = {
			{ Z = 0, Lanes = { "W", ".", ".", ".", "W" } },
			{ Z = 45, Lanes = { ".", ".", "W", ".", "." } },
		},
	},
	-- Niveau 2 — Adaptation
	{ Name = "PontDecale", Difficulty = 2, Rows = { { Z = 0, Lanes = { "V", ".", ".", "V", "V" } } } },
	{
		Name = "Eboulement",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "F", ".", ".", ".", "F" } },
			{ Z = 45, Lanes = { ".", ".", "F", ".", "." } },
		},
	},
	{
		Name = "RocherRoulant",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "W", ".", ".", ".", "W" } },
			{ Z = 45, Lanes = { ".", ".", "R", ".", "." } },
		},
	},
	{
		Name = "RafaleEtArche",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "G", ".", ".", ".", "G" } },
			{ Z = 45, Lanes = { "S", "S", "S", "S", "S" } },
		},
	},
	{
		Name = "PiliersInclines",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "W", ".", "W", ".", "W" } },
			{ Z = 45, Lanes = { ".", "W", ".", "W", "." } },
		},
	},
	{
		Name = "DallesFragiles",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 45, Lanes = { "W", "W", ".", "W", "W" } },
		},
	},
	-- Niveau 3 — Maîtrise
	{
		Name = "PontSousEboulement",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "V", ".", ".", ".", "V" } },
			{ Z = 54, Lanes = { ".", "F", ".", "F", "." } },
		},
	},
	{
		Name = "SlalomRocheux",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "W", "W", ".", "W", "W" } },
			{ Z = 45, Lanes = { ".", "W", "W", "W", "." } },
			{ Z = 90, Lanes = { "W", ".", "W", ".", "W" } },
		},
	},
	{
		Name = "CouloirDeVent",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "G", "W", ".", "W", "G" } },
			{ Z = 45, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 90, Lanes = { "W", ".", "G", ".", "W" } },
		},
	},
	{
		Name = "Avalanche",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "F", ".", "F", ".", "F" } },
			{ Z = 45, Lanes = { ".", "F", ".", "F", "." } },
			{ Z = 90, Lanes = { "F", ".", "F", ".", "F" } },
		},
	},
	{
		Name = "PontInstable",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "V", "J", "J", "J", "V" } },
			{ Z = 54, Lanes = { "W", ".", "W", ".", "W" } },
		},
	},
	{
		Name = "SauteEtEsquive",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 40, Lanes = { "W", ".", ".", ".", "W" } },
			{ Z = 85, Lanes = { ".", ".", "R", ".", "." } },
		},
	},
	-- Niveau 4 — Expert
	{
		Name = "CanyonEtroit",
		Difficulty = 4,
		Rows = {
			{ Z = 0, Lanes = { "V", "V", ".", "V", "V" } },
			{ Z = 54, Lanes = { ".", "W", ".", "W", "." } },
			{ Z = 95, Lanes = { "W", ".", "W", ".", "W" } },
		},
	},
	{
		Name = "PluieDePierres",
		Difficulty = 4,
		Rows = {
			{ Z = 0, Lanes = { "F", "F", ".", "F", "F" } },
			{ Z = 45, Lanes = { ".", "F", ".", "F", "." } },
			{ Z = 90, Lanes = { "F", ".", "F", ".", "F" } },
			{ Z = 135, Lanes = { "S", "S", "S", "S", "S" } },
		},
	},
	{
		Name = "TempeteDAltitude",
		Difficulty = 4,
		Rows = {
			{ Z = 0, Lanes = { "G", ".", "G", ".", "G" } },
			{ Z = 40, Lanes = { ".", "W", ".", "W", "." } },
			{ Z = 80, Lanes = { "S", "S", "G", "S", "S" } },
			{ Z = 125, Lanes = { "G", "J", ".", "J", "G" } },
		},
	},
	{
		Name = "GrandEboulement",
		Difficulty = 4,
		Rows = {
			{ Z = 0, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 40, Lanes = { "S", "S", "S", "S", "S" } },
			{ Z = 80, Lanes = { "W", ".", "R", ".", "W" } },
			{ Z = 125, Lanes = { ".", "W", ".", "W", "." } },
		},
	},
	-- Niveau 5 — Extrême (IMP-024, premières du jeu) : surtout sur le chemin risqué
	{
		Name = "FalaiseInstable",
		Difficulty = 5,
		Rows = {
			{ Z = 0, Lanes = { "V", ".", "V", ".", "V" } },
			{ Z = 54, Lanes = { "F", ".", ".", ".", "F" } },
			{ Z = 99, Lanes = { ".", "W", ".", "W", "." } },
			{ Z = 140, Lanes = { "V", "V", ".", "V", "V" } },
		},
	},
	{
		Name = "ToutSEffondre",
		Difficulty = 5,
		Rows = {
			{ Z = 0, Lanes = { "J", "S", "J", "S", "J" } },
			{ Z = 40, Lanes = { "W", ".", "W", ".", "W" } },
			{ Z = 80, Lanes = { "G", ".", "F", ".", "G" } },
			{ Z = 120, Lanes = { ".", "R", ".", "R", "." } },
		},
	},
	{
		Name = "CouloirDeLaMort",
		Difficulty = 5,
		Rows = {
			{ Z = 0, Lanes = { "V", ".", ".", ".", "V" } },
			{ Z = 54, Lanes = { "G", ".", "G", ".", "G" } },
			{ Z = 95, Lanes = { ".", "S", "W", "S", "." } },
			{ Z = 135, Lanes = { "W", ".", ".", ".", "W" } },
		},
	},
}

-- Difficulté et vitesse : Difficulty.luau, commun à toutes les zones.
Highlands.DecorVariants = 6
-- Variantes de transition : 7 = dernier segment du désert de cendres (la roche perce la cendre),
-- 8 = premier segment des hautes terres (dernières congères). 9 à 11 : les falaises grandissent.
Highlands.TransitionSteps = 2
Highlands.EntrySteps = 3

-- Repères par variante de décor (IMP-090) : Z = position dans le segment (0-1), Side = côté (nil = au-dessus des
-- voies), X = écart au bord de la piste. L'avant (-Z) des repères de côté regarde la piste ; leur point le plus
-- proche reste hors du couloir du gardien (±31 studs). Le décor proche s'écarte de Clearance studs. Les trois
-- versions de chaque repère alternent d'une variante à l'autre.
Highlands.Voxel = {
	ObstacleScale = 0.5,
	Landmarks = {
		[1] = { { Prop = "StoneBridge1", Z = 0.5 } }, -- rien sous 34 studs au-dessus du couloir (Jetpack à 28)
		[2] = { { Prop = "WindShrine1", Z = 0.3, Side = 1, X = 42 }, { Prop = "RamRock1", Z = 0.72, Side = -1, X = 46 } },
		[3] = { { Prop = "StoneBridge2", Z = 0.5 } },
		[4] = { { Prop = "RamRock2", Z = 0.3, Side = 1, X = 46 }, { Prop = "WindShrine2", Z = 0.72, Side = -1, X = 42 } },
		[5] = { { Prop = "StoneBridge3", Z = 0.5 } },
		[6] = { { Prop = "WindShrine3", Z = 0.3, Side = -1, X = 42 }, { Prop = "RamRock3", Z = 0.72, Side = 1, X = 46 } },
	},
	Clearance = 32,
}

---------------------------------------------------------------------------
-- Constructions
---------------------------------------------------------------------------

local function pick<T>(list: { T }, rng: Random): T
	return list[rng:NextInteger(1, #list)]
end

local function obstaclePart(props: PartUtil.PartProps, parent: Instance): Part
	local p = makeDecor(props, parent) -- sans collision physique : collisions logiques
	p.CastShadow = props.Material ~= NEON and (props.Transparency or 0) < 0.5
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

-- Prop voxel, sans collision physique (collisions logiques). `accent` remplace la couleur ACCENT des données (fleurs).
local function prop(name: string, scale: number, cframe: CFrame, parent: Instance, accent: Color3?, shadow: boolean?): Model
	local data = Props[name]
	assert(data, `Highlands : prop voxel inconnu {name}`)
	return VoxelModel.build(data, scale, cframe, parent, { CanCollide = false, Accent = accent, CastShadow = shadow })
end

local propParts = VfxPresets.propParts
local largest = VfxPresets.largest
local byColor = VfxPresets.byColor
local vfx = VfxPresets.attach

-- Lueurs des props (DECOR_GLOW de highlands_props.py) : cristal du vent, cristal de roche, soleil ; et le vide sombre.
local WIND, CRYS, SUN, VOID = "9fe8ff", "b48cff", "ffd040", "1a1616"

-- Bloc lumineux le plus grand d'une couleur.
local function glowOf(model: Model, hex: string): BasePart?
	return largest(byColor(propParts(model, true), hex))
end

-- Prop voxel de chaque obstacle (art/blender/highlands_props.py), aux dimensions des ObstacleTypes, en trois versions
-- tirées au hasard ; les obstacles larges existent pour 1 à 5 voies. Vide du pont et éboulement : construits à part.
local function obstacleProp(typeName: string, span: number, v: number): string
	if typeName == "Boulder" then
		return `HlBoulder{v}`
	elseif typeName == "StoneColumn" or typeName == "TiltedPillar" then
		return typeName .. v
	elseif typeName == "Crevasse" then
		return `HlCrevasse{v}_{span}`
	elseif typeName == "Rubble" or typeName == "LowArch" then
		return `{typeName}{v}_{span}`
	elseif typeName == "CollapseSlab" then
		return `SlabCrack{v}_{span}`
	elseif typeName == "WindGust" then
		return `WindSock{v}`
	elseif typeName == "RollingBoulder" then
		return `RollingRock{v}`
	elseif typeName == "Chasm" or typeName == "RockSlide" then
		return ""
	end
	error(`Highlands.buildObstacle : type inconnu {typeName}`)
end

-- Obstacle de type `typeName` couvrant `span` voies voisines. Repère : face avant en z = 0, vers -z.
-- Voxel (IMP-090) ; les pièces animées gardent leurs noms (SegmentManager, TrackGenerator) : « Prep » et « Jet »
-- (lisses, invisibles au repos) de la dalle et de la rafale, sous-modèle « Rock » de l'éboulement.
function Highlands.buildObstacle(typeName: string, span: number, rng: Random): Model
	local model = Instance.new("Model")
	model.Name = typeName
	local c = Highlands.Colors
	local width = span * RunConfig.LaneWidth - 1
	local t = Highlands.ObstacleTypes[typeName]
	local d = t.Depth
	local scale = Highlands.Voxel.ObstacleScale
	local v = rng:NextInteger(1, 3)
	local name = obstacleProp(typeName, span, v)
	local voxel = if name ~= "" then prop(name, scale, CFrame.new(0, 0, -d / 2), model, nil, true) else nil
	-- Obstacles vivants (IMP-091) : cristaux qui scintillent, poussière des crevasses, rocher qui soulève la poussière.
	if voxel then
		if typeName == "Boulder" or typeName == "Rubble" then
			vfx("CrystalGlint", glowOf(voxel, CRYS))
		elseif typeName == "StoneColumn" then
			vfx("WindPulse", glowOf(voxel, WIND)) -- yeux du totem
		elseif typeName == "Crevasse" then
			vfx("GritPuff", largest(byColor(propParts(voxel, false), VOID)), math.min(span, 3) * 0.6)
			vfx("CrystalGlint", glowOf(voxel, CRYS))
		elseif typeName == "LowArch" or typeName == "WindGust" then
			vfx("WindMote", glowOf(voxel, WIND), 0.6)
		elseif typeName == "RollingBoulder" then
			local dust = vfx("RockRoll", largest(propParts(voxel, false)))
			if dust then
				dust.Name = "RollDust" -- nom cherché par TrackGenerator, qui l'allume pendant que le rocher roule
				dust.Enabled = false
			end
		end
	end

	if typeName == "CollapseSlab" then
		-- « Prep » = fissures qui s'ouvrent ; « Jet » = la dalle tombe : trou sombre bordé de pierres (à sauter).
		-- Posés au-dessus de la dalle voxel (0,5 stud).
		for i = 1, 3 do
			hidden({ Name = "Prep", Size = Vector3.new(width * 0.5, 0.26, 0.9), CFrame = CFrame.new(rng:NextNumber(-2, 2), 0.6, -i * d / 4), Color = c.Void }, model)
		end
		local hole = hidden({ Name = "Jet", Size = Vector3.new(width - 1, 0.3, d - 1.6), CFrame = CFrame.new(0, 0.6, -d / 2), Color = c.Void }, model)
		local burst = vfx("SlabBurst", hole, math.min(span, 3)) -- nuage de poussière de pierre (IMP-091)
		if burst then
			burst.Enabled = false -- TrackGenerator l'allume avec la fosse
		end
		for _, z in { -0.5, -d + 0.5 } do
			hidden({ Name = "Jet", Size = Vector3.new(width, 0.9, 1), CFrame = CFrame.new(0, 0.45, z), Color = c.Rock[2] }, model)
		end
	elseif typeName == "Chasm" then
		-- Vide de part et d'autre d'un pont rocheux : trois tronçons voxel (versions 1, 2, 3 à la suite) de 10 studs.
		-- Tronçons courts : la courbure de l'horizon abaisse chaque pièce selon son centre, une longue dalle fine
		-- passerait sous les voies. Bords avant et arrière en pierre claire.
		local pieces = 3
		local len = (d - 1) / pieces
		for k = 1, pieces do
			local piece = prop(`ChasmPiece{k}_{span}`, scale, CFrame.new(0, 0, -0.5 - (k - 0.5) * len), model)
			if k == 2 then
				vfx("ChasmMist", largest(byColor(propParts(piece, false), VOID)), math.min(span, 3) * 0.7) -- brume du vide
			end
			vfx("CrystalGlint", glowOf(piece, CRYS))
		end
		for _, z in { -0.4, -d + 0.4 } do
			obstaclePart({ Name = "Edge", Size = Vector3.new(width + 0.6, 0.8, 0.8), CFrame = CFrame.new(0, 0.4, z), Color = c.Light }, model)
		end
	elseif typeName == "RockSlide" then
		-- Cercle d'alerte orange (toujours visible), poussière au sol ; les pierres voxel sont un sous-modèle « Rock »
		-- que TrackGenerator fait tomber (pivot en leur centre).
		local ring = 7.4
		obstaclePart({ Name = "Dust", Size = Vector3.new(ring - 1.4, 0.1, ring - 1.4), CFrame = CFrame.new(0, 0.05, -d / 2), Color = c.Beige[2] }, model)
		for _, z in { -d / 2 + ring / 2, -d / 2 - ring / 2 } do
			obstaclePart({ Name = "Warning", Size = Vector3.new(ring, 0.25, 0.7), CFrame = CFrame.new(0, 0.12, z), Color = c.Warning, Material = NEON }, model)
		end
		for _, x in { -ring / 2, ring / 2 } do
			obstaclePart({ Name = "Warning", Size = Vector3.new(0.7, 0.25, ring), CFrame = CFrame.new(x, 0.12, -d / 2), Color = c.Warning, Material = NEON }, model)
		end
		local rock = prop(`SlideStones{v}`, scale, CFrame.new(0, 0, -d / 2), model, nil, true)
		rock.Name = "Rock"
		rock.WorldPivot = CFrame.new(0, (t.Height :: number) / 2, -d / 2)
		vfx("GritTrail", largest(propParts(rock, false))) -- traînée de poussière pendant la chute (IMP-091)
	elseif typeName == "RollingBoulder" then
		-- Bloc à facettes qui dévale la piste. Pivot au centre.
		return finish(model, CFrame.new(0, (t.Height :: number) / 2, -d / 2))
	elseif typeName == "WindGust" then
		-- Manche à air voxel (toujours visible) ; « Prep » = traînées claires au sol ; « Jet » = couloir de vent
		-- (rubans clairs en spirale) qui bloque la voie.
		for i = 1, 3 do
			hidden({ Name = "Prep", Size = Vector3.new(6, 0.22, 0.5), CFrame = CFrame.new(rng:NextNumber(-1, 1), 0.12, -i * d / 4) * CFrame.Angles(0, math.rad(rng:NextNumber(-12, 12)), 0), Color = c.Wind[1] }, model)
		end
		local h = t.Height :: number
		for i = 1, 6 do
			hidden({ Name = "Jet", Size = Vector3.new(7 - (i % 2), 0.7, 1.2), CFrame = CFrame.new(0, i * h / 6 - 0.8, -d / 2) * CFrame.Angles(0, math.rad(i * 30), math.rad(8)), Color = c.Wind[(i % 2) + 1] }, model)
		end
		local column = hidden({ Name = "Jet", Size = Vector3.new(1, h, 1), CFrame = CFrame.new(0, h / 2, -d / 2), Color = c.Wind[2] }, model)
		local swirl = vfx("GustSwirl", column) -- traînées qui tournent dans la colonne (IMP-091)
		if swirl then
			swirl.Enabled = false -- TrackGenerator l'allume avec le couloir de vent
		end
	end
	return finish(model, CFrame.new())
end

-- Sol de pierre peint (IMP-090) : fissures, cailloux, dalles claires, herbe d'altitude, lichen ocre, edelweiss et un
-- éclat de quartz (Common.paintFloor). Aussi sur le sol des bifurcations (def.FloorTexture) et les plaques de sol des
-- transitions.
Highlands.FloorTexture = "rbxassetid://79970942444320"

function Highlands.buildShell(): Model
	local shell = Common.buildShell(Highlands.Colors)
	Common.paintFloor(shell, Highlands.FloorTexture)
	return shell
end

---------------------------------------------------------------------------
-- Décor
---------------------------------------------------------------------------

-- Les plaques de la couleur du sol reçoivent le sol peint des hautes terres ; celles de cendre, celui de la cendre.
local function patch(x: number, z: number, w: number, l: number, color: Color3, parent: Instance)
	local c = Highlands.Colors
	A.patch(x, z, w, l, color, parent, if color == c.GroundNear or color == c.GroundFar then Highlands.FloorTexture else nil)
end

local function yawed(pos: Vector3, rng: Random): CFrame
	return CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
end

-- Une des trois versions d'un prop de décor.
local function version(base: string, rng: Random): string
	return base .. rng:NextInteger(1, 3)
end

-- Gros bloc (gris à strate ocre, dalles brunes en escalier, ou bloc moussu à edelweiss).
local function bigRock(pos: Vector3, rng: Random, parent: Instance, scale: number?)
	prop(version("HlRock", rng), rng:NextNumber(0.55, 1.1) * (scale or 1), yawed(pos, rng), parent, nil, true)
end

-- Formation érodée par le vent : cheminée de fée, pile en équilibre ou aiguille double.
local function hoodoo(pos: Vector3, rng: Random, parent: Instance)
	prop(version("Hoodoo", rng), rng:NextNumber(0.8, 1.15), yawed(pos, rng), parent, nil, true)
end

-- Mesa : plateau strié, à deux étages, ou fendu par un cristal violet.
local function mesa(pos: Vector3, rng: Random, parent: Instance)
	vfx("CrystalGlint", glowOf(prop(version("Mesa", rng), rng:NextNumber(0.7, 1), yawed(pos, rng), parent, nil, true), CRYS))
end

-- Arche naturelle à côté de la piste, dans l'axe de la course.
local function sideArch(pos: Vector3, rng: Random, parent: Instance)
	prop(version("SideArch", rng), rng:NextNumber(0.8, 1.1), CFrame.new(pos) * CFrame.Angles(0, math.rad(rng:NextNumber(-10, 10)), 0), parent, nil, true)
end

-- Arbre mort, pin tordu par le vent ou souche à drapeau de prière.
local function deadTree(pos: Vector3, rng: Random, parent: Instance)
	prop(version("Snag", rng), rng:NextNumber(0.6, 0.85), yawed(pos, rng), parent)
end

-- Touffe d'herbe d'altitude ; la troisième version porte des edelweiss (couleur tirée ici).
local FLOWER = { rgb(244, 242, 232), rgb(250, 214, 120), rgb(236, 190, 210) }
local function shrub(pos: Vector3, rng: Random, parent: Instance)
	prop(version("Shrub", rng), rng:NextNumber(0.5, 0.8), yawed(pos, rng), parent, pick(FLOWER, rng))
end

-- Éboulis au pied des falaises.
local function scree(pos: Vector3, rng: Random, parent: Instance)
	prop(version("Scree", rng), rng:NextNumber(0.7, 1), yawed(pos, rng), parent)
end

-- Cairn de pierres empilées (simple, à drapeaux, ou coiffé d'un cristal du vent).
local function cairn(pos: Vector3, rng: Random, parent: Instance)
	vfx("WindMote", glowOf(prop(version("Cairn", rng), rng:NextNumber(0.7, 1), yawed(pos, rng), parent), WIND), 0.5)
end

-- Repères animés (IMP-091) : cristaux du vent qui battent et soufflent, géode et yeux du bélier violets, confettis
-- des drapeaux de prière, éclats dorés du monastère et du bélier couché.
local function animateLandmark(name: string, model: Model)
	local glow = propParts(model, true)
	local wind, crys, sun = byColor(glow, WIND), byColor(glow, CRYS), byColor(glow, SUN)
	local base = string.sub(name, 1, -2)
	if base == "StoneBridge" then
		vfx("WindPulse", largest(wind))
		vfx("WindMote", largest(wind))
		vfx("CrystalPulse", largest(crys))
		vfx("CrystalGlint", largest(crys), 2)
		if name == "StoneBridge2" then
			for _, part in propParts(model, false) do
				if part.Color:ToHex() == "d8503c" and part.Position.Y > model:GetPivot().Y + 50 then
					vfx("PrayerConfetti", part) -- drapeaux du haut, de part et d'autre
				end
			end
		end
	elseif base == "WindShrine" then
		vfx("WindPulse", largest(wind))
		vfx("WindSwirl", largest(wind))
		vfx("SunGlint", largest(sun))
		vfx("PrayerConfetti", largest(byColor(propParts(model, false), "d8503c")), 0.6)
	elseif base == "RamRock" then
		for _, eye in crys do
			vfx("CrystalPulse", eye)
		end
		vfx("SunGlint", largest(sun))
	end
end

type Palette = { Dirt: { Color3 }, Cap: { Color3 }, Heights: { number }, Deco: string, Strata: Color3? }

local PALETTES = {
	AshDunes = AshDesert.Palettes.AshDunes :: Palette,
	BlackMountains = AshDesert.Palettes.BlackMountains :: Palette,
	RockHills = { Dirt = { rgb(132, 118, 106), rgb(118, 106, 96) }, Cap = { rgb(150, 140, 128), rgb(138, 128, 118) }, Heights = { 12, 16, 20, 24 }, Deco = "rock", Strata = rgb(160, 126, 96) } :: Palette,
	Cliffs = { Dirt = { rgb(150, 124, 100), rgb(134, 110, 90) }, Cap = { rgb(144, 136, 128), rgb(128, 120, 114) }, Heights = Highlands.Backdrop.NearHeights, Deco = "hoodoo", Strata = rgb(196, 124, 72) } :: Palette,
	Mountains = { Dirt = { rgb(128, 120, 116), rgb(112, 104, 100) }, Cap = { rgb(206, 202, 196), rgb(190, 186, 180) }, Heights = Highlands.Backdrop.FarHeights, Deco = "none", Strata = rgb(150, 124, 100) } :: Palette,
}

-- Rangée de terrasses jointives (même méthode que les biomes précédents), avec strates colorées sur
-- la face tournée vers la piste. `scale` agrandit les hauteurs (falaises qui grandissent à l'entrée).
local function backRow(side: number, off: number, inner: { number }, depth: { number }, length: { number }, paletteAt: (number) -> Palette, scale: number, rng: Random, parent: Instance)
	local L = RunConfig.segmentLength()
	local b = Highlands.Backdrop
	local z = 0
	local previous = 0
	while z > -L do
		local len = math.min(rng:NextNumber(length[1], length[2]), z + L)
		local palette = paletteAt(-(z - len / 2) / L)
		local h = math.floor(pick(palette.Heights, rng) * scale)
		if h == previous then
			h += 4
		end
		previous = h
		local x0 = off + rng:NextNumber(inner[1], inner[2])
		local dep = rng:NextNumber(depth[1], depth[2])
		local shade = rng:NextInteger(1, 2)
		Common.terrace(side, x0, dep, z, len, h, b.Bottom, palette.Dirt[shade], palette.Dirt[3 - shade], pick(palette.Cap, rng), parent)
		if palette.Strata and h > 18 then
			makeDecor({ Name = "Strata", Size = Vector3.new(1, 1.4, len), CFrame = CFrame.new(side * (x0 - 0.3), h * rng:NextNumber(0.35, 0.6), z - len / 2), Color = palette.Strata }, parent)
		end
		if palette.Deco ~= "none" and rng:NextNumber() < b.DecorChance then
			local p = Vector3.new(side * (x0 + dep * rng:NextNumber(0.3, 0.7)), h, z - len / 2 + rng:NextNumber(-len / 4, len / 4))
			if palette.Deco == "hoodoo" then
				hoodoo(p, rng, parent)
			elseif palette.Deco == "rock" then
				bigRock(p, rng, parent)
			elseif palette.Deco == "deadtree" then
				A.deadTree(p, rng, parent)
			elseif palette.Deco == "smoke" then
				-- Montagnes noires des cendres : pas de fumée ici, un rocher à la place.
				bigRock(p, rng, parent, 0.8)
			end
		end
		z -= len
	end
end

local function backdrop(side: number, near: (number) -> Palette, far: (number) -> Palette, scale: number, rng: Random, parent: Instance)
	local off = RunConfig.trackHalfWidth() - 15
	local b = Highlands.Backdrop
	backRow(side, off, b.NearInner, b.NearDepth, b.NearLength, near, scale, rng, parent)
	backRow(side, off, b.FarInner, b.FarDepth, b.FarLength, far, 1, rng, parent)
end

local function constant(p: Palette): (number) -> Palette
	return function(_u: number): Palette
		return p
	end
end

-- Hautes terres sur la portion [u0, u1] du segment, d'un côté. `ash` (0-1) : restes de cendre
-- (forts juste après le désert de cendres, nuls ensuite).
local function highlandSide(side: number, u0: number, u1: number, variant: number, ash: number, rng: Random, parent: Instance, free: ((number, number) -> boolean)?)
	local c = Highlands.Colors
	local L = RunConfig.segmentLength()
	local off = RunConfig.trackHalfWidth() - 15
	local nearOff = off + RunConfig.GuardianClearance
	local z0, z1 = -u0 * L, -u1 * L
	local span = u1 - u0
	local function zIn(margin: number): number
		return rng:NextNumber(z1 + margin, z0 - margin)
	end
	local function ok(z: number): boolean
		return not free or free(side, z)
	end
	-- Rangée proche (hors couloir ±31) : gros blocs, éboulis, rares arbres morts, buissons et cairns.
	local z = z0 - rng:NextNumber(4, 18)
	while z > z1 + 6 do
		local x = side * (nearOff + rng:NextNumber(22, 30))
		local r = rng:NextNumber()
		if not ok(z) then
			-- place d'un repère
		elseif r < 0.4 then
			bigRock(Vector3.new(x, 0, z), rng, parent)
		elseif r < 0.6 then
			scree(Vector3.new(x, 0, z), rng, parent)
		elseif r < 0.75 then
			deadTree(Vector3.new(x, 0, z), rng, parent)
		elseif r < 0.88 then
			shrub(Vector3.new(x, 0, z), rng, parent)
		else
			cairn(Vector3.new(x, 0, z), rng, parent)
		end
		z -= rng:NextNumber(26, 40)
	end
	-- Rangée lointaine : formations érodées, mesas, arches naturelles (variantes paires).
	z = z0 - rng:NextNumber(10, 30)
	while z > z1 + 12 do
		local p = Vector3.new(side * (off + rng:NextNumber(52, 74)), 0, z)
		local r = rng:NextNumber()
		if not ok(z) then
			-- place d'un repère
		elseif variant % 2 == 0 and r < 0.25 then
			sideArch(p, rng, parent)
		elseif r < 0.6 then
			hoodoo(p, rng, parent)
		else
			mesa(p, rng, parent)
		end
		z -= rng:NextNumber(48, 72)
	end
	-- Sol : couches de roche affleurante, blocs enfoncés.
	for _ = 1, math.max(1, math.floor(4 * span + 0.5)) do
		patch(side * (off + rng:NextNumber(22, 60)), zIn(8), rng:NextNumber(8, 20), rng:NextNumber(6, 14), pick({ c.Rock[1], c.Beige[2], c.GroundFar }, rng), parent)
	end
	for _ = 1, math.max(1, math.floor(2 * span + 0.5)) do
		local zr = zIn(5)
		if ok(zr) then
			bigRock(Vector3.new(side * (off + rng:NextNumber(28, 48)), -0.6, zr), rng, parent, 0.7) -- centre à 38 studs au moins : hors du couloir ±31
		end
	end
	-- Restes de cendre (entrée) : congères grises et dunes basses qui s'amenuisent.
	for _ = 1, math.floor(5 * ash * span + rng:NextNumber() * ash) do
		patch(side * (off + rng:NextNumber(20, 60)), zIn(8), rng:NextNumber(6, 16), rng:NextNumber(6, 12), AshDesert.Colors.GroundNear, parent)
	end
	if ash > 0.3 and rng:NextNumber() < ash then
		A.ashDune(Vector3.new(side * (off + rng:NextNumber(55, 75)), 0, zIn(20)), rng, parent)
	end
end

-- Éléments lointains : un pic enneigé de temps en temps, derrière les montagnes.
local function distant(rng: Random, parent: Instance, chance: number)
	if rng:NextNumber() < chance then
		local c = Highlands.Colors
		local side = if rng:NextNumber() < 0.5 then -1 else 1
		local off = RunConfig.trackHalfWidth() - 15
		local pos = Vector3.new(side * (off + rng:NextNumber(200, 230)), -10, -rng:NextNumber(60, RunConfig.segmentLength() - 60))
		local base = rng:NextNumber(70, 90)
		local y = 0
		for i = 1, 6 do
			local k = 1 - (i - 1) * 0.15
			local h = rng:NextNumber(14, 20)
			makeDecor({ Name = "Peak", Size = Vector3.new(base * k, h, base * k), CFrame = CFrame.new(pos + Vector3.new(0, y + h / 2, 0)) * CFrame.Angles(0, math.rad(i * 9), 0), Color = if i >= 5 then c.Light else c.Rock[(i % 2) + 1], Studs = i == 6 }, parent)
			y += h
		end
	end
end

-- Transition 1 (variante 7), posée sur le sol du DÉSERT DE CENDRES : la roche perce la cendre.
local function transitionOut(rng: Random, back: Random, model: Model)
	local L = RunConfig.segmentLength()
	local edge = RunConfig.trackHalfWidth()
	local off = edge - 15
	local half = edge + 1
	local c = Highlands.Colors
	for _, side in { -1, 1 } do
		-- Rangée proche : rochers ensevelis et arbres morts, puis gros blocs de plus en plus imposants.
		local z = -rng:NextNumber(4, 18)
		while z > -L + 6 do
			local u = -z / L
			local x = side * (off + RunConfig.GuardianClearance + rng:NextNumber(22, 30))
			if rng:NextNumber() > u * 0.9 then
				if rng:NextNumber() < 0.6 then A.buriedRock(Vector3.new(x, 0, z), rng, model) else A.deadTree(Vector3.new(x, 0, z), rng, model) end
			else
				bigRock(Vector3.new(x, 0, z), rng, model, 0.7 + u * 0.5)
			end
			z -= rng:NextNumber(26, 38)
		end
		-- Rangée lointaine : dunes de cendres, puis premières collines rocheuses et formations.
		z = -rng:NextNumber(10, 30)
		while z > -L + 10 do
			local u = -z / L
			local p = Vector3.new(side * (off + rng:NextNumber(50, 78)), 0, z)
			if u < 0.45 then
				A.ashDune(p, rng, model)
			elseif u < 0.75 then
				bigRock(p, rng, model, 1.4)
			else
				hoodoo(p, rng, model)
			end
			z -= rng:NextNumber(45, 65)
		end
		-- Le sol se compacte : plaques de roche de plus en plus grandes, puis sol de pierre couvert.
		z = -8
		while z > -L do
			local u = -z / L
			if u > 0.82 then
				patch(side * (half + 42), z - 6, 84, 13, c.GroundNear, model)
				z -= 12
			else
				for _ = 1, 2 do
					local w = 6 + u * 42
					patch(side * (half + rng:NextNumber(w / 2, 84 - w / 2)), z, w, 8 + u * 14, pick({ c.GroundNear, c.Rock[1], c.Beige[2] }, rng), model)
				end
				z -= rng:NextNumber(14, 20)
			end
		end
		backdrop(side, function(u)
			return if u < 0.5 then PALETTES.AshDunes else PALETTES.RockHills
		end, function(u)
			return if u < 0.6 then PALETTES.BlackMountains else PALETTES.Mountains
		end, 1, back, model)
	end
	distant(rng, model, 0.5)
end

-- Transition 2 (variante 8), posée sur le sol des HAUTES TERRES : dernières congères de cendre.
local function transitionIn(rng: Random, back: Random, model: Model)
	local L = RunConfig.segmentLength()
	local edge = RunConfig.trackHalfWidth()
	local off = edge - 15
	local half = edge + 1
	for _, side in { -1, 1 } do
		-- Restes de cendre (sol peint de la cendre, IMP-076) qui s'amenuisent. Plus de bande pleine au début : la fin du
		-- segment précédent est déjà couverte de pierre, le sol ne repasse plus à la cendre juste après la limite.
		local z = -rng:NextNumber(2, 8)
		while z > -L * 0.55 do
			local u = -z / L
			local w = math.max(4, 34 - u * 55)
			patch(side * (half + rng:NextNumber(w / 2, 84 - w / 2)), z, w, math.max(5, 18 - u * 22), pick({ AshDesert.Colors.GroundNear, AshDesert.Colors.GroundFar }, rng), model)
			z -= rng:NextNumber(14, 22)
		end
		A.deadTree(Vector3.new(side * (off + rng:NextNumber(46, 70)), 0, -rng:NextNumber(10, L * 0.3)), rng, model)
		highlandSide(side, 0.2, 1, 1, 0.7, rng, model)
		backdrop(side, function(u)
			return if u < 0.2 then PALETTES.RockHills else PALETTES.Cliffs
		end, constant(PALETTES.Mountains), 0.55, back, model)
	end
	distant(rng, model, 0.6)
end

-- Variantes 9 à 11 (4 100-4 400 m) : restes de cendre décroissants, falaises qui grandissent.
local ENTRY = { { Ash = 0.5, Scale = 0.7 }, { Ash = 0.3, Scale = 0.82 }, { Ash = 0.12, Scale = 0.92 } }

function Highlands.buildDecor(variant: number): Model
	local L = RunConfig.segmentLength()
	local rng = Random.new(24000 + variant)
	local back = Random.new(25100 + variant)
	local model = Instance.new("Model")
	model.Name = "Decor" .. variant
	local dv = Highlands.DecorVariants
	if variant == dv + 1 then
		transitionOut(rng, back, model)
	elseif variant == dv + 2 then
		transitionIn(rng, back, model)
	else
		local entry = ENTRY[variant - dv - 2]
		local look = if variant > dv then variant - dv - 2 else variant
		-- Repères (IMP-090), posés d'abord ; le décor s'en écarte (de leur côté, ou des deux). Les segments d'entrée
		-- (9 à 11) reprennent ceux des variantes 1 à 3.
		local vx = Highlands.Voxel
		local landmarks: { { Prop: string, Z: number, Side: number?, X: number? } } = vx.Landmarks[look] or {}
		for _, landmark in landmarks do
			local z = -landmark.Z * L
			if landmark.Side then
				local pos = Vector3.new(landmark.Side * (RunConfig.trackHalfWidth() - 15 + (landmark.X or 0)), 0, z)
				animateLandmark(landmark.Prop, prop(landmark.Prop, 1, CFrame.lookAt(pos, pos - Vector3.new(landmark.Side, 0, 0)), model, nil, true)) -- l'avant regarde la piste
			else
				local over = prop(landmark.Prop, 1, CFrame.new(0, 0, z), model, nil, true)
				over:SetAttribute("OverTrack", true) -- retiré des bifurcations (Fork.shiftDecor)
				animateLandmark(landmark.Prop, over)
			end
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
			highlandSide(side, 0, 1, look, if entry then entry.Ash else 0, rng, model, free)
			backdrop(side, constant(PALETTES.Cliffs), constant(PALETTES.Mountains), if entry then entry.Scale else 1, back, model)
		end
		distant(rng, model, 0.55)
	end
	return finish(model, CFrame.new(0, 0, -L / 2))
end

---------------------------------------------------------------------------
-- Habillage de la bifurcation (Fork.buildShell, IMP-024) : décor seulement.
--   * piste sûre (gauche) : route de montagne stable, muret de pierres régulier au bord extérieur ;
--   * piste risquée (droite) : bord de falaise qui s'effrite (blocs penchés, fissures, éboulis) ;
--   * ravin transformé en canyon : parois en gradins sous les bords intérieurs.
---------------------------------------------------------------------------

-- `zone` : Fork.Zone (pas de require de Fork ici : Fork dépend de BiomeManager, qui charge ce module).
-- Mêmes formules que Fork.offsetAt / Fork.Clearance / Fork.RiskySide.
function Highlands.decorateFork(model: Model, zone: any, index: number)
	local clearance = RunConfig.trackHalfWidth() + 1
	local riskySide = 1
	local function offsetAt(dist: number): number
		if dist <= zone.Start or dist >= zone.End then
			return 0
		end
		return zone.Def.Offset * math.clamp(math.min(dist - zone.Start, zone.End - dist) / zone.Def.Ramp, 0, 1)
	end
	local c = Highlands.Colors
	local L = RunConfig.segmentLength()
	local strip = RunConfig.BendStrip
	local half = RunConfig.trackHalfWidth()
	local segStart = index * L
	local rng = Random.new(index * 53 + 7)
	for i = 0, math.floor(L / strip) - 1 do
		local a = segStart + (i + 0.5) * strip
		if a < zone.Start + zone.Def.Ramp or a > zone.End - zone.Def.Ramp then
			continue -- seulement sur la portion parallèle (diagonales laissées nues)
		end
		local o = offsetAt(a)
		local z = -(i + 0.5) * strip
		-- Piste sûre : muret régulier (bas, hors des voies), une borne claire sur deux.
		local xs = -(o + half + 2.2)
		makeDecor({ Name = "SafeWall", Size = Vector3.new(1.6, 1.6, strip - 2), CFrame = CFrame.new(xs, 0.8, z), Color = c.Stone[2] }, model)
		if i % 2 == 0 then
			makeDecor({ Name = "SafeMarker", Size = Vector3.new(1.8, 2.8, 1.8), CFrame = CFrame.new(xs, 1.4, z), Color = c.Light }, model)
		end
		-- Piste risquée : bord qui s'effrite, blocs penchés et fissures sur le bas-côté extérieur.
		local xr = o + half + 2.5
		if rng:NextNumber() < 0.6 then
			local s = rng:NextNumber(1.4, 2.6)
			makeDecor({ Name = "CrumblingRock", Size = Vector3.new(s * 1.3, s, s * 1.2), CFrame = CFrame.new(xr + rng:NextNumber(0, 3), s * 0.35, z + rng:NextNumber(-8, 8)) * CFrame.Angles(math.rad(rng:NextNumber(-25, 25)), rng:NextNumber(0, 3), math.rad(rng:NextNumber(10, 35))), Color = pick(c.Rock, rng) }, model)
		end
		makeDecor({ Name = "EdgeCrack", Size = Vector3.new(0.5, 0.08, rng:NextNumber(6, 14)), CFrame = CFrame.new(xr + rng:NextNumber(1, 5), 0.05, z) * CFrame.Angles(0, rng:NextNumber(-0.6, 0.6), 0), Color = c.Void }, model)
		-- Canyon : parois en gradins sous les bords intérieurs des deux pistes (fond du ravin à -8).
		if o > clearance + 2 then
			for _, side in { -1, 1 } do
				local x = side * (o - half - 1.6)
				makeDecor({ Name = "CanyonWall", Size = Vector3.new(2.2, 7.6, strip + 0.4), CFrame = CFrame.new(x, -4.4, z), Color = if side == riskySide then c.Stone[2] else c.Rock[3] }, model)
				makeDecor({ Name = "CanyonStrata", Size = Vector3.new(2.4, 0.8, strip + 0.4), CFrame = CFrame.new(x, -3, z), Color = c.Ochre }, model)
			end
			if rng:NextNumber() < 0.5 then
				local w = o - half - 4
				if w > 2 then
					makeDecor({ Name = "CanyonBoulder", Size = Vector3.new(2.6, 2.2, 2.4), CFrame = CFrame.new(rng:NextNumber(-w, w) / 2, -6.9, z + rng:NextNumber(-8, 8)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = pick(c.Rock, rng) }, model)
				end
			end
		end
	end
end

-- Éléments repris par la transition vers la Forêt montagneuse (IMP-117).
Highlands.Props = { bigRock = bigRock, hoodoo = hoodoo }
Highlands.Palettes = PALETTES

return Highlands
