--!strict
-- Biome 4 : désert de cendres (IMP-020). Même structure que Biomes/Volcano.luau. Validé par le
-- propriétaire le 2026-12-06 :
--   * de 3 000 à 4 000 m (il continue au-delà tant que les montagnes glacées n'existent pas) ;
--   * transition depuis le volcan de 2 900 à 3 100 m (variantes 7 et 8), prolongée par trois
--     segments où la chaleur s'éteint peu à peu (variantes 9 à 11, 3 100-3 400 m) ;
--   * ciel : seulement la teinte d'ambiance ; tempêtes, fumées et montagnes noires en décor ;
--   * même style que les zones précédentes (blocs colorés, pas de contours ni de cel shading) ;
--     dalles de cendre claire sous des obstacles sombres : lisibilité d'abord ;
--   * obstacles fixes : rocher calciné, pilier effondré (murs), tronc carbonisé, crevasse refroidie,
--     dune de cendres (à sauter), arche noire, côte de roche (à glisser) ;
--   * obstacles animés, annoncés : rocher qui émerge (bosse fissurée, puis le rocher sort), dune qui
--     s'effondre (fissures, sable qui coule, puis trou à sauter), chute de pierres (cercle orange au
--     sol), tourbillon de poussière (traînées au sol, puis colonne qui bloque la voie) ;
--   * voile de poussière qui traverse la piste dans certains segments calmes, jamais sur un obstacle ;
--   * difficulté et vitesse : Difficulty.luau ;
--   * bifurcation de 3 650 à 3 900 m (AshDesert.Fork).
-- Voxel (IMP-076, zone refaite comme le désert et le volcan, 2026-12-07) : décor, obstacles et repères en props voxel
-- (art/blender/ash_props.py -> AshProps.luau), sol peint, limites de zone raccordées. Repères : une cage thoracique
-- de titan au-dessus des voies et un colosse agenouillé (uniques), trois tours de guet et trois nids de phénix qui
-- alternent.
-- Effets (IMP-077) : obstacles vivants (braises, fumée des crevasses, cendre du tourbillon et de l'effondrement,
-- poussière des pierres), repères animés (yeux et lanternes d'esprit, étincelles d'or des phénix), panaches de cendre
-- en particules à la place des cubes gris. Ambiance et poussière du coureur dans RunVFX et VfxPresets.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(script.Parent.Parent.RunConfig)
local Common = require(script.Parent.Common)
local Volcano = require(script.Parent.Volcano)
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)
local VfxPresets = require(script.Parent.Parent.VfxPresets)

local Props: { [string]: VoxelModel.VoxelData } = require(script.Parent.AshProps) :: any

local makeDecor = PartUtil.makeDecor

local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local V = Volcano.Props

local AshDesert = {}

AshDesert.Id = "AshDesert"
AshDesert.DisplayName = "Désert de cendres"
AshDesert.LengthMeters = 1000

AshDesert.Colors = {
	-- Socle (Common.buildShell) : dalles de cendre claire, bordures charbon.
	Lane = rgb(178, 166, 154),
	LaneCenter = rgb(188, 176, 164),
	Divider = rgb(214, 204, 192),
	Curb = rgb(62, 54, 50),
	GroundNear = rgb(98, 86, 80), -- cendre brun-gris
	GroundFar = rgb(84, 74, 70),
	Cliff = rgb(56, 50, 48),
	Charcoal = { rgb(44, 41, 43), rgb(56, 52, 53), rgb(34, 32, 34) },
	AshSand = { rgb(142, 132, 124), rgb(124, 115, 108), rgb(160, 150, 140) },
	AshLight = rgb(186, 176, 166),
	Brown = { rgb(96, 76, 66), rgb(80, 64, 56) },
	Stone = { rgb(118, 108, 102), rgb(100, 92, 88) },
	DeadWood = rgb(52, 44, 40),
	Bone = rgb(188, 180, 168),
	Ember = rgb(255, 130, 50),
	HotCrack = rgb(150, 38, 26),
	Dust = { rgb(150, 136, 120), rgb(132, 120, 108), rgb(168, 154, 138) },
	Storm = rgb(126, 114, 102),
	Warning = rgb(255, 150, 40),
}

-- Teinte d'ambiance : grise, encore un peu chaude (fondu 2 900-3 100 m depuis l'orange du volcan).
AshDesert.Ambience = {
	Tint = rgb(232, 210, 192),
}

AshDesert.Backdrop = {
	NearInner = { 86, 96 },
	NearDepth = { 30, 45 },
	NearLength = { 40, 70 },
	NearHeights = { 8, 12, 16, 20 }, -- dunes de poussière
	FarInner = { 125, 140 },
	FarDepth = { 40, 60 },
	FarLength = { 50, 90 },
	FarHeights = { 40, 52, 64, 76 }, -- montagnes de roche noircie
	Bottom = -20,
	DecorChance = 0.4,
}

---------------------------------------------------------------------------
-- Obstacles
---------------------------------------------------------------------------
-- Kind : « Low » = à sauter, « High » = à glisser dessous, « Wall » = à éviter (ObstacleGenerator).
-- Obstacles animés (TrackGenerator.animate) ; pour l'équité, chacun est à sa place finale dès le début :
--   Erupt : dune qui s'effondre (à sauter) et tourbillon (mur). Pièces « Prep » visibles à
--     PrepDistance, pièces « Jet » à EruptDistance (même mécanisme que le geyser du volcan).
--   Fall : chute de pierres, cercle orange au sol visible en permanence (mécanisme du volcan).
--   Emerge : rocher enseveli sous une bosse fissurée (visible en permanence) ; il sort du sol entre
--     Land + Sink / Rate et Land studs avant le joueur.

export type ObstacleType = {
	Kind: string,
	Height: number?,
	Bottom: number?,
	Depth: number,
	Erupt: boolean?,
	Fall: boolean?,
	Emerge: boolean?,
}

AshDesert.ObstacleTypes = {
	CharredRock = { Kind = "Wall", Height = 8, Depth = 5 } :: ObstacleType, -- rocher calciné
	FallenPillar = { Kind = "Wall", Height = 11, Depth = 4 } :: ObstacleType, -- pilier effondré
	BurntLog = { Kind = "Low", Height = 2.5, Depth = 3 } :: ObstacleType, -- tronc carbonisé
	Crevasse = { Kind = "Low", Height = 1, Depth = 4 } :: ObstacleType, -- crevasse refroidie
	AshMound = { Kind = "Low", Height = 2.2, Depth = 6 } :: ObstacleType, -- dune de cendres
	DuneCollapse = { Kind = "Low", Height = 1, Depth = 8, Erupt = true } :: ObstacleType, -- effondrement
	BlackArch = { Kind = "High", Bottom = 3.6, Depth = 4 } :: ObstacleType, -- arche de roche noire
	RockRib = { Kind = "High", Bottom = 3.6, Depth = 4 } :: ObstacleType, -- côte de roche (squelette)
	DustDevil = { Kind = "Wall", Height = 12, Depth = 5, Erupt = true } :: ObstacleType, -- tourbillon
	StoneFall = { Kind = "Wall", Height = 6, Depth = 6, Fall = true } :: ObstacleType, -- chute de pierres
	EmergeRock = { Kind = "Wall", Height = 8, Depth = 6, Emerge = true } :: ObstacleType, -- rocher qui émerge
}

AshDesert.PrepDistance = 180 -- studs : traînées / sable qui coule (6 s avant l'arrivée)
AshDesert.EruptDistance = 100 -- studs : colonne de poussière / trou (3,3 s avant l'arrivée)
AshDesert.Fall = {
	Land = 90, -- les pierres touchent le sol quand le joueur est à 90 studs (3 s)
	Height = 55,
	Rate = 1.4,
}
AshDesert.Emerge = {
	Land = 90, -- le rocher est sorti quand le joueur est à 90 studs (3 s)
	Sink = 9, -- profondeur de départ sous le sol
	Rate = 0.25, -- il sort sur 36 studs (de 126 à 90 studs, environ 1,2 s)
}

AshDesert.CodeTypes = {
	J = { "BurntLog", "Crevasse", "AshMound", "DuneCollapse" },
	S = { "BlackArch", "RockRib" },
	W = { "CharredRock", "FallenPillar" },
	T = { "DustDevil" },
	F = { "StoneFall" },
	E = { "EmergeRock" },
}

AshDesert.SingleLaneTypes = { CharredRock = true, FallenPillar = true, DustDevil = true, StoneFall = true, EmergeRock = true }

-- Bifurcation (validée le 2026-12-06) : même stade que les zones précédentes, 650 à 900 m après le
-- début du biome, soit 3 650 à 3 900 m.
AshDesert.Fork = {
	StartMeters = 650,
	EndMeters = 900,
	Offset = 40,
	Ramp = 150,
	-- Difficulté des deux pistes : Difficulty.luau (sûre = zone, risquée = ≈ 5 zones plus loin).
}

---------------------------------------------------------------------------
-- Configurations sur 5 voies (voie 1 = gauche … voie 5 = droite), Z = début de rangée (studs).
-- « T », « F » et « E » sont des murs pour l'équité. Plus d'obstacles animés et de combinaisons que le
-- volcan ; le niveau des segments vient de Difficulty.luau.
---------------------------------------------------------------------------

AshDesert.Patterns = {
	-- Niveau 1 — Découverte
	{ Name = "RochersCalcines", Difficulty = 1, Rows = { { Z = 0, Lanes = { ".", "W", ".", "W", "." } } } },
	{ Name = "TroncTombe", Difficulty = 1, Rows = { { Z = 0, Lanes = { "J", "J", "J", "J", "J" } } } },
	{ Name = "ArcheNoire", Difficulty = 1, Rows = { { Z = 0, Lanes = { "S", "S", "S", "S", "S" } } } },
	{ Name = "Crevasses", Difficulty = 1, Rows = { { Z = 0, Lanes = { "J", "J", ".", "J", "J" } } } },
	{ Name = "PremierTourbillon", Difficulty = 1, Rows = { { Z = 0, Lanes = { "T", ".", ".", ".", "T" } } } },
	{
		Name = "DeuxPiliers",
		Difficulty = 1,
		Rows = {
			{ Z = 0, Lanes = { "W", ".", ".", ".", "W" } },
			{ Z = 45, Lanes = { ".", ".", "W", ".", "." } },
		},
	},
	-- Niveau 2 — Adaptation
	{
		Name = "RochersEtTronc",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "W", ".", "W", ".", "W" } },
			{ Z = 45, Lanes = { "J", "J", "J", "J", "J" } },
		},
	},
	{
		Name = "ChuteDePierres",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "F", ".", ".", ".", "F" } },
			{ Z = 45, Lanes = { ".", ".", "F", ".", "." } },
		},
	},
	{
		Name = "Emergence",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { ".", "E", ".", "E", "." } },
			{ Z = 45, Lanes = { "E", ".", ".", ".", "E" } },
		},
	},
	{
		Name = "ArcheEtPiliers",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "W", "S", "S", "S", "W" } },
			{ Z = 45, Lanes = { ".", "W", ".", "W", "." } },
		},
	},
	{
		Name = "CouloirDeTourbillons",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "T", ".", ".", ".", "T" } },
			{ Z = 40, Lanes = { ".", "T", ".", "T", "." } },
		},
	},
	{
		Name = "DuneEtRochers",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 45, Lanes = { "W", "W", ".", "W", "W" } },
		},
	},
	-- Niveau 3 — Maîtrise
	{
		Name = "SlalomCalcine",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "W", "W", ".", "W", "W" } },
			{ Z = 45, Lanes = { ".", "W", "W", "W", "." } },
			{ Z = 90, Lanes = { "W", ".", "W", ".", "W" } },
		},
	},
	{
		Name = "PluieEtArche",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "F", ".", "F", ".", "F" } },
			{ Z = 45, Lanes = { "S", "S", "S", "S", "S" } },
			{ Z = 90, Lanes = { ".", "F", ".", "F", "." } },
		},
	},
	{
		Name = "TempeteDeCendres",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "T", "W", ".", "W", "T" } },
			{ Z = 45, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 90, Lanes = { "W", ".", "T", ".", "W" } },
		},
	},
	{
		Name = "EmergencesCroisees",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "E", ".", "E", ".", "E" } },
			{ Z = 45, Lanes = { ".", "E", ".", "E", "." } },
			{ Z = 90, Lanes = { "E", ".", "E", ".", "E" } },
		},
	},
	{
		Name = "SauteGlisseEvite",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 40, Lanes = { "S", "S", "S", "S", "S" } },
			{ Z = 80, Lanes = { "W", ".", "W", ".", "W" } },
		},
	},
	{
		Name = "SolInstable",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "W", "J", "W", "J", "W" } },
			{ Z = 45, Lanes = { "J", "W", "J", "W", "J" } },
		},
	},
	-- Niveau 4 — Expert : surtout sur le chemin risqué et dans les zones avancées
	{
		Name = "LabyrintheDeCendres",
		Difficulty = 4,
		Rows = {
			{ Z = 0, Lanes = { "W", ".", "W", ".", "W" } },
			{ Z = 40, Lanes = { ".", "W", ".", "W", "." } },
			{ Z = 80, Lanes = { "W", ".", "W", ".", "W" } },
			{ Z = 120, Lanes = { ".", "T", ".", "T", "." } },
		},
	},
	{
		Name = "Eboulement",
		Difficulty = 4,
		Rows = {
			{ Z = 0, Lanes = { "F", "F", ".", "F", "F" } },
			{ Z = 45, Lanes = { "E", ".", "E", ".", "E" } },
			{ Z = 90, Lanes = { "J", "J", "S", "J", "J" } },
			{ Z = 130, Lanes = { "W", ".", "W", ".", "W" } },
		},
	},
	{
		Name = "TempeteFurieuse",
		Difficulty = 4,
		Rows = {
			{ Z = 0, Lanes = { "T", ".", "T", ".", "T" } },
			{ Z = 40, Lanes = { ".", "W", ".", "W", "." } },
			{ Z = 80, Lanes = { "S", "S", "T", "S", "S" } },
			{ Z = 125, Lanes = { "T", "J", ".", "J", "T" } },
		},
	},
	{
		Name = "GrandEffondrement",
		Difficulty = 4,
		Rows = {
			{ Z = 0, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 40, Lanes = { "S", "S", "S", "S", "S" } },
			{ Z = 80, Lanes = { ".", "E", "W", "E", "." } },
			{ Z = 125, Lanes = { "W", ".", ".", ".", "W" } },
		},
	},
}

-- Difficulté et vitesse : Difficulty.luau, commun à toutes les zones.
AshDesert.DecorVariants = 6
-- Variantes de transition : 7 = dernier segment du volcan (la lave s'éteint), 8 = premier segment du
-- désert de cendres (derniers restes volcaniques). 9 à 11 : la chaleur finit de s'éteindre.
AshDesert.TransitionSteps = 2
AshDesert.EntrySteps = 3

-- Repères par variante de décor (IMP-076) : Z = position dans le segment (0-1), Side = côté (nil = au-dessus des
-- voies), X = écart au bord de la piste. L'avant (-Z) des repères de côté regarde la piste ; leur point le plus
-- proche reste hors du couloir du gardien (±31 studs). Le décor proche s'écarte de Clearance studs.
AshDesert.Voxel = {
	ObstacleScale = 0.5,
	Landmarks = {
		[1] = { { Prop = "TitanRibs", Z = 0.5 } }, -- rien sous 34 studs au-dessus du couloir (Jetpack à 28)
		[2] = { { Prop = "AshTower1", Z = 0.3, Side = 1, X = 40 }, { Prop = "PhoenixNest1", Z = 0.72, Side = -1, X = 42 } },
		[3] = { { Prop = "AshColossus", Z = 0.5, Side = -1, X = 46 } },
		[4] = { { Prop = "PhoenixNest2", Z = 0.3, Side = 1, X = 42 }, { Prop = "AshTower2", Z = 0.72, Side = -1, X = 40 } },
		[5] = { { Prop = "AshTower3", Z = 0.4, Side = -1, X = 40 } },
		[6] = { { Prop = "PhoenixNest3", Z = 0.5, Side = 1, X = 42 } },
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

local function finish(model: Model, pivot: CFrame): Model
	model.WorldPivot = pivot
	return model
end

local function hidden(props: PartUtil.PartProps, parent: Instance): Part
	local p = obstaclePart(props, parent)
	p.Transparency = 1
	return p
end

-- Prop voxel du décor, sans collision. `accent` remplace la couleur ACCENT des données (lys de cendre).
local function prop(name: string, scale: number, cframe: CFrame, parent: Instance, accent: Color3?): Model
	local data = Props[name]
	assert(data, `AshDesert : prop voxel inconnu {name}`)
	return VoxelModel.build(data, scale, cframe, parent, { CanCollide = false, Accent = accent })
end

local propParts = VfxPresets.propParts
local largest = VfxPresets.largest
local byColor = VfxPresets.byColor
local extreme = VfxPresets.extreme
local vfx = VfxPresets.attach

-- Lueurs des props (DECOR_GLOW de ash_props.py) : braise, or, feu d'esprit, fissure.
local EMBER, GOLD, SPIRIT, CRACK = "ff8232", "ffd040", "6fe0ff", "962618"

-- Bloc lumineux le plus grand d'une couleur, sinon le plus grand bloc lumineux.
local function glowOf(model: Model, hex: string): BasePart?
	local glow = propParts(model, true)
	return largest(byColor(glow, hex)) or largest(glow)
end

-- Prop voxel de chaque obstacle (art/blender/ash_props.py), aux dimensions des ObstacleTypes. Les obstacles larges
-- existent pour 1 à 5 voies ; le rocher calciné en deux variantes.
local function obstacleProp(typeName: string, span: number, rng: Random): string
	if typeName == "CharredRock" then
		return "CharredRock" .. rng:NextInteger(1, 2)
	elseif typeName == "FallenPillar" then
		return "FallenPillar"
	elseif typeName == "BurntLog" or typeName == "Crevasse" or typeName == "AshMound" or typeName == "BlackArch" or typeName == "RockRib" then
		return typeName .. span
	elseif typeName == "DuneCollapse" then
		return "DuneCrust" .. span
	elseif typeName == "DustDevil" then
		return "DustPile"
	elseif typeName == "StoneFall" then
		return "" -- les pierres sont un sous-modèle à part (voir plus bas)
	elseif typeName == "EmergeRock" then
		return "AshBulge"
	end
	error(`AshDesert.buildObstacle : type inconnu {typeName}`)
end

-- Sous-modèle « Rock » (pierres qui tombent, rocher qui émerge) : TrackGenerator le déplace, pivot en son centre.
local function rockModel(name: string, d: number, r: number, parent: Instance): Model
	local rock = VoxelModel.build(Props[name], AshDesert.Voxel.ObstacleScale, CFrame.new(0, 0, -d / 2), parent, { CanCollide = false, CastShadow = true })
	rock.Name = "Rock"
	rock.WorldPivot = CFrame.new(0, r, -d / 2)
	if name == "FallStones" then
		vfx("AshTrail", largest(propParts(rock, false))) -- traînée de poussière pendant la chute (IMP-077)
	else
		vfx("EmberRise", glowOf(rock, EMBER)) -- le cœur du rocher qui émerge rougeoie (IMP-077)
	end
	return rock
end

-- Obstacle de type `typeName` couvrant `span` voies voisines. Repère : face avant en z = 0, vers -z.
-- Voxel (IMP-076) ; les pièces animées gardent leurs noms (SegmentManager, TrackGenerator) : « Prep » et « Jet »
-- (lisses, invisibles au repos) de l'effondrement et du tourbillon, sous-modèle « Rock » des pierres et du rocher.
function AshDesert.buildObstacle(typeName: string, span: number, rng: Random): Model
	local model = Instance.new("Model")
	model.Name = typeName
	local c = AshDesert.Colors
	local width = span * RunConfig.LaneWidth - 1
	local t = AshDesert.ObstacleTypes[typeName]
	local d = t.Depth
	local name = obstacleProp(typeName, span, rng)
	local voxel = if name ~= "" then VoxelModel.build(Props[name], AshDesert.Voxel.ObstacleScale, CFrame.new(0, 0, -d / 2), model, { CanCollide = false, CastShadow = true }) else nil
	-- Obstacles vivants (IMP-077) : braises qui s'échappent, fumée des crevasses ; on les repère mieux de loin.
	if voxel then
		if typeName == "CharredRock" or typeName == "FallenPillar" then
			vfx("EmberRise", glowOf(voxel, EMBER))
		elseif typeName == "BurntLog" or typeName == "BlackArch" then
			vfx("EmberRise", glowOf(voxel, EMBER), math.min(span, 3) * 0.6)
		elseif typeName == "Crevasse" then
			vfx("CrackSmoke", glowOf(voxel, CRACK), math.min(span, 3))
		end
	end

	if typeName == "DuneCollapse" then
		-- « Prep » = sable qui coule (taches sombres) ; « Jet » = le sol s'effondre : trou noir bordé de blocs (à sauter).
		-- Posés au-dessus de la croûte voxel (0,5 stud).
		for i = 1, 3 do
			hidden({ Name = "Prep", Size = Vector3.new(width * 0.4, 0.26, 1.6), CFrame = CFrame.new(rng:NextNumber(-2, 2), 0.6, -i * d / 4), Color = c.Brown[2] }, model)
		end
		local hole = hidden({ Name = "Jet", Size = Vector3.new(width - 1, 0.3, d - 1.6), CFrame = CFrame.new(0, 0.6, -d / 2), Color = rgb(18, 16, 18) }, model)
		local burst = vfx("AshBurst", hole, math.min(span, 3)) -- nuage de cendre (IMP-077)
		if burst then
			burst.Enabled = false -- TrackGenerator l'allume avec la fosse
		end
		for _, z in { -0.5, -d + 0.5 } do
			hidden({ Name = "Jet", Size = Vector3.new(width, 0.9, 1), CFrame = CFrame.new(0, 0.45, z), Color = c.AshSand[2] }, model)
		end
	elseif typeName == "DustDevil" then
		-- « Prep » = traînées tournantes au sol ; « Jet » = colonne de poussière qui bloque la voie.
		for i = 1, 2 do
			hidden({ Name = "Prep", Size = Vector3.new(7 - i * 1.5, 0.22, 0.6), CFrame = CFrame.new(0, 1.12, -d / 2) * CFrame.Angles(0, math.rad(i * 60 + 15), 0), Color = c.Dust[3] }, model)
		end
		local h = t.Height :: number
		for i = 1, 5 do
			local s = 2 + i * 0.75
			local jet = hidden({ Name = "Jet", Size = Vector3.new(s, h / 5 + 0.3, s), CFrame = CFrame.new(math.sin(i) * 0.5, (i - 0.5) * h / 5, -d / 2) * CFrame.Angles(0, math.rad(i * 23), 0), Color = c.Dust[(i % 3) + 1] }, model)
			if i == 5 then
				local swirl = vfx("AshSwirl", jet) -- cendre qui tourbillonne au sommet (IMP-077)
				if swirl then
					swirl.Enabled = false -- TrackGenerator l'allume avec la colonne
				end
			end
		end
	elseif typeName == "StoneFall" then
		-- Cercle d'alerte orange au sol (toujours visible), ombre au centre ; les pierres tombent (TrackGenerator).
		local ring = 7.4
		obstaclePart({ Name = "Shadow", Size = Vector3.new(ring - 1.4, 0.1, ring - 1.4), CFrame = CFrame.new(0, 0.05, -d / 2), Color = c.Charcoal[3] }, model)
		for _, z in { -d / 2 + ring / 2, -d / 2 - ring / 2 } do
			for _, x in { -ring / 4 - 0.4, ring / 4 + 0.4 } do
				obstaclePart({ Name = "Warning", Size = Vector3.new(ring / 2 - 1, 0.25, 0.7), CFrame = CFrame.new(x, 0.12, z), Color = c.Warning, Material = NEON }, model)
			end
		end
		for _, x in { -ring / 2, ring / 2 } do
			for _, z in { -d / 2 - ring / 4 - 0.4, -d / 2 + ring / 4 + 0.4 } do
				obstaclePart({ Name = "Warning", Size = Vector3.new(0.7, 0.25, ring / 2 - 1), CFrame = CFrame.new(x, 0.12, z), Color = c.Warning, Material = NEON }, model)
			end
		end
		rockModel("FallStones", d, (t.Height :: number) / 2, model)
	elseif typeName == "EmergeRock" then
		-- La bosse fendue (voxel) reste visible ; le rocher dort dessous et sort du sol (TrackGenerator).
		rockModel("EmergeBoulder", d, (t.Height :: number) / 2, model)
	end
	return finish(model, CFrame.new())
end

-- Sol de cendre peint (IMP-076) : flocons clairs, cailloux noirs, fissures, os, herbe morte, rares braises et une
-- étincelle d'esprit (Common.paintFloor).
AshDesert.FloorTexture = "rbxassetid://96534746516156"
function AshDesert.buildShell(): Model
	local shell = Common.buildShell(AshDesert.Colors)
	Common.paintFloor(shell, AshDesert.FloorTexture)
	return shell
end

-- Voile de poussière qui traverse la piste (segments calmes, posé hors des obstacles par
-- SegmentManager) : nappes très transparentes, les obstacles restent visibles à travers.
AshDesert.VeilDepth = 40
function AshDesert.buildVeil(): Model
	local model = Instance.new("Model")
	model.Name = "DustVeil"
	local c = AshDesert.Colors
	local rng = Random.new(4242)
	local w = RunConfig.trackHalfWidth() * 2 + 40
	local depth = AshDesert.VeilDepth
	-- Nappes basses qui rasent le sol (la plus dense en bas, très transparente), et bouffées plus
	-- épaisses seulement hors des voies.
	for i, layer in { { 1, 2, 0.7 }, { 3.5, 3, 0.78 }, { 7, 4, 0.86 } } do
		makeDecor({ Name = "Veil", Size = Vector3.new(w - i * 4, layer[2], depth - i * 5), CFrame = CFrame.new(rng:NextNumber(-3, 3), layer[1], 0) * CFrame.Angles(0, math.rad(rng:NextNumber(-3, 3)), 0), Color = c.Dust[i], Transparency = layer[3], CastShadow = false }, model)
	end
	local half = RunConfig.trackHalfWidth()
	for _, side in { -1, 1 } do
		for _ = 1, 3 do
			local s = rng:NextNumber(5, 9)
			makeDecor({ Name = "Puff", Size = Vector3.new(s * 1.6, s, s * 1.3), CFrame = CFrame.new(side * (half + rng:NextNumber(4, 14)), s / 2, rng:NextNumber(-depth / 2, depth / 2)), Color = pick(c.Dust, rng), Transparency = 0.45, CastShadow = false }, model)
		end
	end
	return finish(model, CFrame.new())
end

---------------------------------------------------------------------------
-- Décor
---------------------------------------------------------------------------

local function yawed(pos: Vector3, rng: Random): CFrame
	return CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
end

-- Arbre mort calciné (voxel, deux formes) : tronc noir droit ou penché, branches nues, braise dans l'écorce.
local function deadTree(pos: Vector3, rng: Random, parent: Instance)
	prop(if rng:NextNumber() < 0.5 then "DeadTree1" else "DeadTree2", rng:NextNumber(0.7, 1), yawed(pos, rng), parent)
end

-- Tronc brûlé qui dépasse du sol, braise au sommet (parfois).
local function burntStump(pos: Vector3, rng: Random, parent: Instance, heat: number)
	prop(if rng:NextNumber() < 0.3 + heat then "BurntStump" else "ColdStump", rng:NextNumber(0.7, 1), yawed(pos, rng), parent)
end

-- Rocher noir qui s'enfonce dans une congère de cendre.
local function buriedRock(pos: Vector3, rng: Random, parent: Instance)
	prop("BuriedRock", rng:NextNumber(0.8, 1.6), yawed(pos, rng), parent)
end

-- Dune de poussière volcanique : plaques empilées, crête claire.
local function ashDune(pos: Vector3, rng: Random, parent: Instance)
	prop("AshDune", rng:NextNumber(0.8, 1.3), yawed(pos, rng), parent)
end

-- Cratère refroidi : anneau de roche noire en gradins, fond de cendre ; braise au centre s'il est encore tiède.
local function coldCrater(pos: Vector3, rng: Random, parent: Instance, heat: number)
	prop(if rng:NextNumber() < 0.25 + heat then "EmberCrater" else "ColdCrater", rng:NextNumber(0.8, 1.1), yawed(pos, rng), parent)
end

-- Carcasse de bâtisse : deux piliers inégaux, linteau tombé, gravats, suie.
local function ruin(pos: Vector3, rng: Random, parent: Instance, scale: number?)
	prop("Ruin", (scale or 1) * rng:NextNumber(0.85, 1.1), yawed(pos, rng), parent)
end

-- Lys de cendre au cœur de feu d'esprit, en petites touffes (rare touche de magie) ; un feu follet monte de la touffe.
local LILY = { rgb(226, 220, 212), rgb(200, 220, 236), rgb(236, 214, 200) }
local function ashLilies(pos: Vector3, rng: Random, parent: Instance)
	for i = 1, rng:NextInteger(2, 4) do
		local lily = prop("AshLily", rng:NextNumber(0.6, 0.9), yawed(pos + Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3)), rng), parent, pick(LILY, rng))
		if i == 1 then
			vfx("SpiritWisp", glowOf(lily, SPIRIT), 0.25)
		end
	end
end

-- Repères animés (IMP-077) : yeux d'esprit qui battent, lanternes bleues, braises des tours, étincelles d'or des
-- œufs de phénix, aigrette de feu du phénix de pierre.
local function animateLandmark(name: string, model: Model)
	local glow = propParts(model, true)
	local ember, gold, spirit = byColor(glow, EMBER), byColor(glow, GOLD), byColor(glow, SPIRIT)
	table.sort(spirit, function(a, b)
		return a.Position.Y > b.Position.Y
	end)
	if name == "TitanRibs" then
		vfx("SpiritPulse", spirit[1]) -- les deux yeux du crâne
		vfx("SpiritPulse", spirit[2])
		vfx("EmberRise", extreme(ember, true), 0.5) -- braises de la colonne vertébrale
	elseif name == "AshColossus" then
		vfx("SpiritFlame", spirit[1]) -- lanterne levée
		vfx("SpiritPulse", spirit[2]) -- yeux
		vfx("SpiritPulse", spirit[3])
		vfx("EmberRise", largest(ember), 0.6) -- fissure du torse
	elseif name == "AshTower1" then
		vfx("EmberRise", extreme(ember, true), 1.5) -- brasier de la couronne
		vfx("PhoenixSpark", largest(gold), 0.4) -- fenêtre dorée
	elseif name == "AshTower2" then
		vfx("SpiritFlame", spirit[1], 0.6) -- lanterne du pont
		vfx("EmberRise", largest(ember), 0.5)
	elseif name == "AshTower3" then
		vfx("PhoenixSpark", largest(gold), 0.5) -- cloche
		vfx("EmberRise", largest(ember), 0.5) -- bannière
	elseif name == "PhoenixNest1" then
		vfx("PhoenixSpark", largest(gold)) -- grand œuf d'or
	elseif name == "PhoenixNest2" then
		vfx("PhoenixSpark", largest(gold))
		vfx("EmberRise", largest(ember), 0.8)
		vfx("SpiritWisp", spirit[1], 0.6)
	elseif name == "PhoenixNest3" then
		vfx("Flame", extreme(ember, true), 0.6) -- aigrette de feu
		vfx("EmberRise", extreme(ember, false), 1.2) -- brasier
		vfx("PhoenixSpark", largest(gold), 0.6)
	end
end

-- Côtes géantes à moitié enterrées.
local function giantBones(pos: Vector3, rng: Random, parent: Instance)
	prop("GiantBones", rng:NextNumber(0.9, 1.3), yawed(pos, rng), parent)
end

-- Braises encore vives au sol (petits cubes lumineux).
local function emberSpot(x: number, z: number, rng: Random, parent: Instance)
	local c = AshDesert.Colors
	makeDecor({ Name = "EmberBed", Size = Vector3.new(3, 0.1, 2.4), CFrame = CFrame.new(x, 0.04, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = c.Charcoal[3] }, parent)
	for _ = 1, rng:NextInteger(2, 3) do
		makeDecor({ Name = "Ember", Size = Vector3.new(0.6, 0.3, 0.6), CFrame = CFrame.new(x + rng:NextNumber(-1, 1), 0.15, z + rng:NextNumber(-0.8, 0.8)), Color = c.Ember, Material = NEON }, parent)
	end
end

-- Fissure chaude, rouge sombre (encore tiède), posée à plat.
local function hotCrack(x: number, z: number, length: number, rng: Random, parent: Instance)
	makeDecor({ Name = "HotCrack", Size = Vector3.new(0.9, 0.08, length), CFrame = CFrame.new(x, 0.05, z) * CFrame.Angles(0, rng:NextNumber(-0.7, 0.7), 0), Color = AshDesert.Colors.HotCrack, Material = NEON }, parent)
end

-- Volcan éteint au loin : cône noir en gradins, sommet de cendre, mince filet de fumée.
-- Panache de cendre en particules (IMP-077), sur une pièce invisible : remplace les cubes gris.
local function plume(pos: Vector3, scale: number, parent: Instance)
	local anchor = makeDecor({ Name = "SmokeAnchor", Size = Vector3.one, CFrame = CFrame.new(pos), Color = AshDesert.Colors.Charcoal[1], Transparency = 1 }, parent)
	anchor.CastShadow = false
	local e = vfx("AshColumn", anchor, scale * 0.25)
	if e then
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2 * scale / 2), NumberSequenceKeypoint.new(1, 8 * scale / 2) })
	end
end

local function extinctVolcano(pos: Vector3, rng: Random, parent: Instance)
	local c = AshDesert.Colors
	local base = rng:NextNumber(70, 95)
	local y = 0
	for i = 1, 5 do
		local k = 1 - (i - 1) * 0.16
		local h = rng:NextNumber(10, 14)
		makeDecor({ Name = "ExtinctCone", Size = Vector3.new(base * k, h, base * k), CFrame = CFrame.new(pos + Vector3.new(0, y + h / 2, 0)) * CFrame.Angles(0, math.rad(i * 8), 0), Color = if i == 5 then c.AshSand[2] else c.Charcoal[(i % 2) + 1], Studs = i == 5 }, parent)
		y += h
	end
	plume(pos + Vector3.new(0, y + 1, 0), 2.5, parent)
end

-- Tempête de cendres à l'horizon : grands blocs bruns translucides, loin derrière les montagnes.
local function stormWall(side: number, rng: Random, parent: Instance)
	local c = AshDesert.Colors
	local off = RunConfig.trackHalfWidth() - 15
	local L = RunConfig.segmentLength()
	local z = -rng:NextNumber(40, L - 40)
	for i = 1, 3 do
		local size = Vector3.new(rng:NextNumber(40, 70), rng:NextNumber(55, 85) - i * 8, rng:NextNumber(70, 110))
		makeDecor({ Name = "StormWall", Size = size, CFrame = CFrame.new(side * (off + 235 + i * 12), size.Y / 2 - 6, z + rng:NextNumber(-30, 30)), Color = c.Storm:Lerp(c.Dust[3], i / 4), Transparency = 0.4 + i * 0.1, CastShadow = false }, parent)
	end
end

-- Colonne de fumée lointaine.
local function smokeColumn(side: number, rng: Random, parent: Instance)
	local off = RunConfig.trackHalfWidth() - 15
	plume(Vector3.new(side * (off + rng:NextNumber(150, 190)), 10, -rng:NextNumber(40, RunConfig.segmentLength() - 40)), 3.5, parent)
end

-- Les plaques de roche volcanique reçoivent le sol peint du volcan (IMP-065), celles de la couleur du sol de cendre
-- le sol peint de la cendre (IMP-076) : elles se fondent dans le socle de leur zone. `texture` force une texture (sol des
-- hautes terres, IMP-090).
local function patch(x: number, z: number, w: number, l: number, color: Color3, parent: Instance, texture: string?)
	local c = AshDesert.Colors
	texture = texture or if color == Volcano.Colors.GroundNear or color == Volcano.Colors.GroundFar
		then Volcano.FloorTexture
		elseif color == c.GroundNear or color == c.GroundFar then AshDesert.FloorTexture
		else nil
	V.patch(x, z, w, l, color, parent, texture)
end

type Palette = { Dirt: { Color3 }, Cap: { Color3 }, Heights: { number }, Deco: string }

local PALETTES = {
	Slopes = Volcano.Palettes.Slopes :: Palette,
	Mountains = Volcano.Palettes.Mountains :: Palette,
	AshDunes = { Dirt = { rgb(112, 100, 94), rgb(98, 88, 83) }, Cap = { rgb(150, 140, 131), rgb(134, 124, 116) }, Heights = AshDesert.Backdrop.NearHeights, Deco = "deadtree" } :: Palette,
	BlackMountains = { Dirt = { rgb(54, 50, 52), rgb(45, 42, 44) }, Cap = { rgb(132, 126, 121), rgb(116, 110, 106) }, Heights = AshDesert.Backdrop.FarHeights, Deco = "smoke" } :: Palette,
}

-- Rangée de terrasses jointives sur la longueur du segment (même méthode que le volcan) ;
-- `paletteAt(u)` choisit le style selon la progression u dans le segment (transitions).
local function backRow(side: number, off: number, inner: { number }, depth: { number }, length: { number }, paletteAt: (number) -> Palette, rng: Random, parent: Instance)
	local L = RunConfig.segmentLength()
	local b = AshDesert.Backdrop
	local z = 0
	local previous = 0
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
		if rng:NextNumber() < b.DecorChance then
			local p = Vector3.new(side * (x0 + dep * rng:NextNumber(0.3, 0.7)), h, z - len / 2 + rng:NextNumber(-len / 4, len / 4))
			if palette.Deco == "deadtree" then
				deadTree(p, rng, parent)
			elseif palette.Deco == "smoke" then
				plume(p, 1.8, parent)
			elseif palette.Deco == "spire" then
				V.spire(p, rng, parent)
			else
				-- Montagne encore active (transition) : coulée lumineuse sur la crête et fumée.
				makeDecor({ Name = "RidgeLava", Size = Vector3.new(3, 0.6, len * 0.4), CFrame = CFrame.new(p + Vector3.new(0, 0.3, 0)), Color = Volcano.Colors.Lava, Material = NEON }, parent)
				plume(p, 2, parent)
			end
		end
		z -= len
	end
end

local function backdrop(side: number, near: (number) -> Palette, far: (number) -> Palette, rng: Random, parent: Instance)
	local off = RunConfig.trackHalfWidth() - 15
	local b = AshDesert.Backdrop
	backRow(side, off, b.NearInner, b.NearDepth, b.NearLength, near, rng, parent)
	backRow(side, off, b.FarInner, b.FarDepth, b.FarLength, far, rng, parent)
end

local function constant(p: Palette): (number) -> Palette
	return function(_u: number): Palette
		return p
	end
end

-- Désert de cendres sur la portion [u0, u1] du segment, d'un côté. `heat` (0-1) dose les braises et
-- les fissures tièdes : fort juste après le volcan, faible ensuite.
local function ashSide(side: number, u0: number, u1: number, variant: number, heat: number, rng: Random, parent: Instance, free: ((number, number) -> boolean)?)
	local c = AshDesert.Colors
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
	-- Rangée proche (hors couloir ±31) : arbres morts, rochers ensevelis, troncs brûlés, ruines, côtes géantes.
	local z = z0 - rng:NextNumber(4, 18)
	while z > z1 + 6 do
		local x = side * (nearOff + rng:NextNumber(22, 30))
		local r = rng:NextNumber()
		if not ok(z) then
			r = 2 -- place du repère : rien
		end
		if r > 1 then
			-- rien
		elseif r < 0.32 then
			deadTree(Vector3.new(x, 0, z), rng, parent)
		elseif r < 0.7 then
			buriedRock(Vector3.new(x, 0, z), rng, parent)
		elseif r < 0.82 then
			burntStump(Vector3.new(x, 0, z), rng, parent, heat)
		elseif r < 0.92 then
			ruin(Vector3.new(x + side * 4, 0, z), rng, parent, 0.8)
		else
			giantBones(Vector3.new(x + side * 4, 0, z), rng, parent)
		end
		z -= rng:NextNumber(28, 42)
	end
	-- Lys de cendre au bord de la piste, rares (rien sur la place d'un repère).
	for _ = 1, math.floor(2 * span + rng:NextNumber()) do
		local zl = zIn(6)
		if ok(zl) then
			ashLilies(Vector3.new(side * (off + rng:NextNumber(20, 34)), 0, zl), rng, parent)
		end
	end
	-- Rangée lointaine : dunes de poussière, cratères refroidis (variantes paires), carcasses rocheuses.
	z = z0 - rng:NextNumber(10, 30)
	while z > z1 + 10 do
		local p = Vector3.new(side * (off + rng:NextNumber(52, 78)), 0, z)
		local r = rng:NextNumber()
		if not ok(z) then
			-- place du repère : rien
		elseif variant % 2 == 0 and r < 0.3 then
			coldCrater(p, rng, parent, heat)
		elseif r < 0.7 then
			ashDune(p, rng, parent)
		else
			ruin(p, rng, parent, if variant == 5 then 1.5 else 1)
		end
		z -= rng:NextNumber(45, 70)
	end
	-- Sol : plaques de cendre plus claire ou plus sombre, rochers ensevelis.
	for _ = 1, math.max(1, math.floor(4 * span + 0.5)) do
		patch(side * (off + rng:NextNumber(22, 60)), zIn(8), rng:NextNumber(8, 18), rng:NextNumber(8, 16), pick({ c.AshSand[1], c.GroundFar, c.Charcoal[2] }, rng), parent)
	end
	for _ = 1, math.max(1, math.floor(2 * span + 0.5)) do
		local zr = zIn(5)
		if ok(zr) then
			buriedRock(Vector3.new(side * (off + rng:NextNumber(20, 44)), 0, zr), rng, parent)
		end
	end
	-- Braises et fissures tièdes, rares (quelques-unes restent même loin du volcan).
	for _ = 1, math.floor((0.6 + 4 * heat) * span + rng:NextNumber()) do
		emberSpot(side * (off + rng:NextNumber(20, 50)), zIn(6), rng, parent)
	end
	for _ = 1, math.floor(5 * heat * span + rng:NextNumber() * 0.6) do
		hotCrack(side * (off + rng:NextNumber(20, 48)), zIn(6), rng:NextNumber(4, 4 + 8 * heat), rng, parent)
	end
	-- Variante 3 : champ de dunes qui longe la piste.
	if variant == 3 then
		for i = 1, 3 do
			local zd = z0 - span * L * i / 4
			if ok(zd) then
				ashDune(Vector3.new(side * (off + 30 + i * 6), 0, zd), rng, parent)
			end
		end
	end
end

local function distant(rng: Random, parent: Instance, storm: number, volcano: number)
	local off = RunConfig.trackHalfWidth() - 15
	for _, side in { -1, 1 } do
		if rng:NextNumber() < storm then
			stormWall(side, rng, parent)
		end
		if rng:NextNumber() < 0.45 then
			smokeColumn(side, rng, parent)
		end
	end
	if rng:NextNumber() < volcano then
		local side = if rng:NextNumber() < 0.5 then -1 else 1
		extinctVolcano(Vector3.new(side * (off + rng:NextNumber(185, 215)), -6, -rng:NextNumber(60, RunConfig.segmentLength() - 60)), rng, parent)
	end
end

-- Transition 1 (variante 7), posée sur le sol du VOLCAN : la lave s'éteint, la cendre gagne.
local function transitionOut(rng: Random, back: Random, model: Model)
	local L = RunConfig.segmentLength()
	local edge = RunConfig.trackHalfWidth()
	local off = edge - 15
	local half = edge + 1
	local c = AshDesert.Colors
	for _, side in { -1, 1 } do
		-- Rangée proche : basalte et aiguilles, puis rochers calcinés et arbres morts.
		local z = -rng:NextNumber(4, 18)
		while z > -L + 6 do
			local u = -z / L
			local x = side * (off + RunConfig.GuardianClearance + rng:NextNumber(22, 30))
			if rng:NextNumber() > u then
				if rng:NextNumber() < 0.5 then V.basaltRock(Vector3.new(x, 0, z), rng, model) else V.spire(Vector3.new(x, 0, z), rng, model) end
			elseif rng:NextNumber() < 0.5 then
				buriedRock(Vector3.new(x, 0, z), rng, model)
			else
				deadTree(Vector3.new(x, 0, z), rng, model)
			end
			z -= rng:NextNumber(26, 38)
		end
		-- Rangée lointaine : formations sombres, puis premières dunes de poussière.
		z = -rng:NextNumber(10, 30)
		while z > -L + 10 do
			local u = -z / L
			local p = Vector3.new(side * (off + rng:NextNumber(50, 78)), 0, z)
			if u < 0.45 then
				V.darkFormation(p, rng, model)
			elseif u < 0.7 then
				coldCrater(p, rng, model, 0.8)
			else
				ashDune(p, rng, model)
			end
			z -= rng:NextNumber(45, 65)
		end
		-- Une mare de lave au début, puis plus rien que des fissures qui pâlissent.
		V.lavaPool(Vector3.new(side * (off + rng:NextNumber(36, 46)), 0, -rng:NextNumber(15, L * 0.2)), rng:NextNumber(5, 8), rng:NextNumber(5, 9), true, model)
		for _ = 1, 4 do
			local u = rng:NextNumber(0.05, 0.95)
			if u < 0.45 then
				V.groundCrack(side * (off + rng:NextNumber(20, 46)), -u * L, rng:NextNumber(5, 10), rng, model)
			else
				hotCrack(side * (off + rng:NextNumber(20, 46)), -u * L, rng:NextNumber(4, 8), rng, model)
			end
		end
		-- La cendre recouvre la terre volcanique : plaques grises de plus en plus grandes, puis sol couvert.
		z = -8
		while z > -L do
			local u = -z / L
			if u > 0.82 then
				patch(side * (half + 42), z - 6, 84, 13, c.GroundNear, model)
				z -= 12
			else
				for _ = 1, 2 do
					local w = 6 + u * 42
					patch(side * (half + rng:NextNumber(w / 2, 84 - w / 2)), z, w, 8 + u * 16, pick({ c.GroundNear, c.AshSand[2], c.GroundFar }, rng), model)
				end
				z -= rng:NextNumber(14, 20)
			end
		end
		backdrop(side, function(u)
			return if u < 0.5 then PALETTES.Slopes else PALETTES.AshDunes
		end, function(u)
			return if u < 0.55 then PALETTES.Mountains else PALETTES.BlackMountains
		end, back, model)
	end
	-- Un dernier volcan actif au début, et la première tempête à l'horizon à la fin.
	local side = if rng:NextNumber() < 0.5 then -1 else 1
	V.bigVolcano(Vector3.new(side * (off + 200), -6, -50), rng, model)
	stormWall(-side, rng, model)
end

-- Transition 2 (variante 8), posée sur le sol du DÉSERT DE CENDRES : derniers restes volcaniques.
local function transitionIn(rng: Random, back: Random, model: Model)
	local L = RunConfig.segmentLength()
	local edge = RunConfig.trackHalfWidth()
	local off = edge - 15
	local half = edge + 1
	for _, side in { -1, 1 } do
		-- Restes de terre volcanique peinte qui s'amenuisent sous la cendre (IMP-065). Plus de bande pleine au début :
		-- la fin du segment précédent est déjà couverte de cendre, le sol ne repasse plus à la roche à la limite.
		local z = -rng:NextNumber(2, 8)
		while z > -L * 0.55 do
			local u = -z / L
			local w = math.max(4, 30 - u * 50)
			patch(side * (half + rng:NextNumber(w / 2, 84 - w / 2)), z, w, math.max(5, 16 - u * 20), pick({ Volcano.Colors.GroundNear, Volcano.Colors.GroundFar }, rng), model)
			z -= rng:NextNumber(14, 22)
		end
		-- Derniers rochers de basalte et une aiguille d'obsidienne à moitié sous la cendre.
		V.basaltRock(Vector3.new(side * (off + rng:NextNumber(46, 70)), 0, -rng:NextNumber(10, L * 0.3)), rng, model)
		V.spire(Vector3.new(side * (off + rng:NextNumber(55, 75)), -2, -rng:NextNumber(10, L * 0.25)), rng, model)
		ashSide(side, 0.2, 1, 2, 0.8, rng, model)
		backdrop(side, function(u)
			return if u < 0.2 then PALETTES.Slopes else PALETTES.AshDunes
		end, function(u)
			return if u < 0.15 then PALETTES.Mountains else PALETTES.BlackMountains
		end, back, model)
	end
	distant(rng, model, 0.5, 0.8)
end

-- Variantes 9 à 11 (3 100-3 400 m) : désert de cendres complet, chaleur décroissante.
local ENTRY_HEAT = { 0.6, 0.4, 0.25 }

function AshDesert.buildDecor(variant: number): Model
	local L = RunConfig.segmentLength()
	local rng = Random.new(21000 + variant)
	local back = Random.new(22100 + variant)
	local model = Instance.new("Model")
	model.Name = "Decor" .. variant
	local dv = AshDesert.DecorVariants
	if variant == dv + 1 then
		transitionOut(rng, back, model)
	elseif variant == dv + 2 then
		transitionIn(rng, back, model)
	else
		local heat = ENTRY_HEAT[variant - dv - 2] or 0.1
		local look = if variant > dv then variant - dv - 2 else variant
		-- Repères (IMP-076), posés d'abord ; le décor s'en écarte (de leur côté, ou des deux). Les segments d'entrée
		-- (9 à 11) reprennent ceux des variantes 1 à 3.
		local v = AshDesert.Voxel
		local landmarks: { { Prop: string, Z: number, Side: number?, X: number? } } = v.Landmarks[look] or {}
		for _, landmark in landmarks do
			local z = -landmark.Z * L
			if landmark.Side then
				local pos = Vector3.new(landmark.Side * (RunConfig.trackHalfWidth() - 15 + (landmark.X or 0)), 0, z)
				animateLandmark(landmark.Prop, prop(landmark.Prop, 1, CFrame.lookAt(pos, pos - Vector3.new(landmark.Side, 0, 0)), model)) -- l'avant regarde la piste
			else
				local over = prop(landmark.Prop, 1, CFrame.new(0, 0, z), model)
				over:SetAttribute("OverTrack", true) -- retiré des bifurcations (Fork.shiftDecor)
				animateLandmark(landmark.Prop, over)
			end
		end
		local function free(side: number, z: number): boolean
			for _, landmark in landmarks do
				if (not landmark.Side or landmark.Side == side) and math.abs(z + landmark.Z * L) <= v.Clearance then
					return false
				end
			end
			return true
		end
		for _, side in { -1, 1 } do
			ashSide(side, 0, 1, look, heat, rng, model, free)
			backdrop(side, constant(PALETTES.AshDunes), constant(PALETTES.BlackMountains), back, model)
		end
		distant(rng, model, 0.6, 0.35)
	end
	return finish(model, CFrame.new(0, 0, -L / 2))
end

-- Éléments réutilisés par la transition vers les Hautes Terres Rocheuses (IMP-024).
AshDesert.Props = {
	deadTree = deadTree,
	buriedRock = buriedRock,
	ashDune = ashDune,
	burntStump = burntStump,
	patch = patch,
}
AshDesert.Palettes = PALETTES

return AshDesert
