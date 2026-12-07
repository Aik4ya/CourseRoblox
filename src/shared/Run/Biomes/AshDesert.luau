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

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(script.Parent.Parent.RunConfig)
local Common = require(script.Parent.Common)
local Volcano = require(script.Parent.Volcano)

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

-- Obstacle de type `typeName` couvrant `span` voies voisines. Repère : face avant en z = 0, vers -z.
function AshDesert.buildObstacle(typeName: string, span: number, rng: Random): Model
	local model = Instance.new("Model")
	model.Name = typeName
	local c = AshDesert.Colors
	local width = span * RunConfig.LaneWidth - 1
	local t = AshDesert.ObstacleTypes[typeName]
	local d = t.Depth

	if typeName == "CharredRock" then
		-- Bloc noir, croûte de cendre claire sur le dessus (silhouette lisible), braises sur la face.
		local h = t.Height :: number
		obstaclePart({ Name = "Rock", Size = Vector3.new(width - 1.5, h * 0.62, d), CFrame = CFrame.new(0, h * 0.31, -d / 2) * CFrame.Angles(0, math.rad(rng:NextNumber(-6, 6)), 0), Color = c.Charcoal[1] }, model)
		obstaclePart({ Name = "RockTop", Size = Vector3.new(width * 0.62, h * 0.32, d * 0.8), CFrame = CFrame.new(rng:NextNumber(-0.8, 0.8), h * 0.78, -d / 2) * CFrame.Angles(0, math.rad(rng:NextNumber(-10, 10)), 0), Color = c.Charcoal[2] }, model)
		obstaclePart({ Name = "AshCap", Size = Vector3.new(width * 0.5, 0.5, d * 0.65), CFrame = CFrame.new(0, h * 0.94 + 0.2, -d / 2), Color = c.AshLight }, model)
		for _ = 1, 2 do
			obstaclePart({ Name = "Ember", Size = Vector3.new(0.5, 0.5, 0.3), CFrame = CFrame.new(rng:NextNumber(-2.5, 2.5), rng:NextNumber(1, h * 0.5), 0.05), Color = c.Ember, Material = NEON }, model)
		end
	elseif typeName == "FallenPillar" then
		-- Fragment de colonne ancienne : tambours de pierre décalés, sommet brisé, gravats.
		local h = t.Height :: number
		obstaclePart({ Name = "Plinth", Size = Vector3.new(5.6, 1.2, d), CFrame = CFrame.new(0, 0.6, -d / 2), Color = c.Stone[2] }, model)
		obstaclePart({ Name = "Drum", Size = Vector3.new(4.2, h * 0.45, 3.6), CFrame = CFrame.new(0, 1.2 + h * 0.225, -d / 2), Color = c.Stone[1] }, model)
		obstaclePart({ Name = "Drum", Size = Vector3.new(3.8, h * 0.3, 3.4), CFrame = CFrame.new(0.3, 1.2 + h * 0.6, -d / 2) * CFrame.Angles(0, math.rad(12), math.rad(rng:NextNumber(-6, 6))), Color = c.Stone[2] }, model)
		obstaclePart({ Name = "Broken", Size = Vector3.new(2.4, h * 0.18, 2.6), CFrame = CFrame.new(-0.6, 1.2 + h * 0.84, -d / 2) * CFrame.Angles(math.rad(10), 0, math.rad(-14)), Color = c.Charcoal[2] }, model)
		obstaclePart({ Name = "Soot", Size = Vector3.new(4.3, 0.6, 3.7), CFrame = CFrame.new(0, 1.2 + h * 0.4, -d / 2), Color = c.Charcoal[3] }, model)
	elseif typeName == "BurntLog" then
		-- Tronc noir couché en travers, fines lignes de braise, moignons de branches.
		local h = t.Height :: number
		obstaclePart({ Name = "Log", Size = Vector3.new(width - 0.5, h * 0.85, d * 0.8), CFrame = CFrame.new(0, h * 0.42, -d / 2) * CFrame.Angles(0, math.rad(rng:NextNumber(-3, 3)), 0), Color = c.DeadWood }, model)
		obstaclePart({ Name = "AshLayer", Size = Vector3.new(width * 0.7, 0.3, d * 0.5), CFrame = CFrame.new(rng:NextNumber(-1, 1), h * 0.85 + 0.1, -d / 2), Color = c.AshSand[1] }, model)
		for lane = 1, span do
			local x = -width / 2 + (lane - 0.5) * width / span
			obstaclePart({ Name = "Glow", Size = Vector3.new(2.6, 0.25, 0.25), CFrame = CFrame.new(x + rng:NextNumber(-2, 2), h * 0.45, 0.05 - d * 0.1) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-20, 20))), Color = c.Ember, Material = NEON }, model)
			obstaclePart({ Name = "Stub", Size = Vector3.new(0.7, 1.4, 0.7), CFrame = CFrame.new(x + rng:NextNumber(-2, 2), h * 0.85 + 0.5, -d / 2) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-30, 30))), Color = c.DeadWood }, model)
		end
	elseif typeName == "Crevasse" then
		-- Fissure profonde : lèvres de roche noire, fond très sombre, lueur rouge sombre tout au fond.
		for _, z in { -0.4, -d + 0.4 } do
			obstaclePart({ Name = "Lip", Size = Vector3.new(width, 0.5, 0.8), CFrame = CFrame.new(0, 0.25, z), Color = c.Charcoal[2] }, model)
		end
		obstaclePart({ Name = "Gap", Size = Vector3.new(width - 0.4, 0.12, d - 1.4), CFrame = CFrame.new(0, 0.06, -d / 2), Color = rgb(22, 20, 22) }, model)
		obstaclePart({ Name = "DeepGlow", Size = Vector3.new(width * 0.7, 0.14, 0.5), CFrame = CFrame.new(0, 0.08, -d / 2) * CFrame.Angles(0, math.rad(rng:NextNumber(-6, 6)), 0), Color = c.HotCrack, Material = NEON }, model)
	elseif typeName == "AshMound" then
		-- Dune de cendres : plaques empilées de plus en plus petites, crête plus claire.
		local h = t.Height :: number
		obstaclePart({ Name = "Mound", Size = Vector3.new(width - 0.5, h * 0.5, d), CFrame = CFrame.new(0, h * 0.25, -d / 2), Color = c.AshSand[2], Studs = true }, model)
		obstaclePart({ Name = "Mound", Size = Vector3.new(width * 0.8, h * 0.35, d * 0.66), CFrame = CFrame.new(rng:NextNumber(-1, 1), h * 0.67, -d / 2), Color = c.AshSand[1] }, model)
		obstaclePart({ Name = "Crest", Size = Vector3.new(width * 0.55, h * 0.18, d * 0.3), CFrame = CFrame.new(rng:NextNumber(-1, 1), h * 0.92, -d / 2), Color = c.AshSand[3] }, model)
		obstaclePart({ Name = "Pebble", Size = Vector3.new(1.4, 1, 1.2), CFrame = CFrame.new(rng:NextNumber(-width / 3, width / 3), h * 0.55, -0.3) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = c.Charcoal[1] }, model)
	elseif typeName == "DuneCollapse" then
		-- Toujours visible : plaque de cendre fendue de lignes noires. « Prep » = sable qui coule (taches
		-- sombres) ; « Jet » = le sol s'effondre : trou noir bordé de blocs (à sauter).
		obstaclePart({ Name = "Crust", Size = Vector3.new(width - 0.4, 0.2, d - 0.6), CFrame = CFrame.new(0, 0.1, -d / 2), Color = c.AshSand[3] }, model)
		for i = 1, 3 do
			obstaclePart({ Name = "CrackLine", Size = Vector3.new(width * 0.7, 0.24, 0.35), CFrame = CFrame.new(rng:NextNumber(-1, 1), 0.12, -i * d / 4) * CFrame.Angles(0, math.rad(rng:NextNumber(-20, 20)), 0), Color = c.Charcoal[3] }, model)
		end
		for i = 1, 3 do
			hidden({ Name = "Prep", Size = Vector3.new(width * 0.4, 0.26, 1.6), CFrame = CFrame.new(rng:NextNumber(-2, 2), 0.13, -i * d / 4), Color = c.Brown[2] }, model)
		end
		hidden({ Name = "Jet", Size = Vector3.new(width - 1, 0.3, d - 1.6), CFrame = CFrame.new(0, 0.15, -d / 2), Color = rgb(18, 16, 18) }, model)
		for _, z in { -0.5, -d + 0.5 } do
			hidden({ Name = "Jet", Size = Vector3.new(width, 0.7, 1), CFrame = CFrame.new(0, 0.35, z), Color = c.AshSand[2] }, model)
		end
	elseif typeName == "BlackArch" or typeName == "RockRib" then
		-- Arche : piliers aux deux bords, linteau au-dessus des voies (dessous à 3,6, rien ne descend
		-- sous 3,8). Côte de roche : linteau en marches et côtes claires comme un squelette.
		local bottom = t.Bottom :: number
		local rib = typeName == "RockRib"
		for _, side in { -1, 1 } do
			obstaclePart({ Name = "ArchPost", Size = Vector3.new(1.8, bottom + 0.2, d), CFrame = CFrame.new(side * (width / 2 - 0.4), bottom / 2, -d / 2), Color = c.Charcoal[1] }, model)
		end
		obstaclePart({ Name = "Lintel", Size = Vector3.new(width + 1, 2.4, d), CFrame = CFrame.new(0, bottom + 1.2, -d / 2), Color = if rib then c.Charcoal[2] else c.Charcoal[1] }, model)
		obstaclePart({ Name = "LintelTop", Size = Vector3.new(width * 0.8, 1.4, d * 0.8), CFrame = CFrame.new(rng:NextNumber(-1, 1), bottom + 3.1, -d / 2), Color = if rib then c.Charcoal[3] else c.AshLight }, model)
		if rib then
			for i = 1, math.max(2, span + 1) do
				local x = -width / 2 + (i - 0.5) * width / math.max(2, span + 1)
				obstaclePart({ Name = "Rib", Size = Vector3.new(0.9, 3.4, 0.9), CFrame = CFrame.new(x, bottom + 2.6, -d / 2 + 0.6) * CFrame.Angles(math.rad(-20), 0, 0), Color = c.Bone }, model)
			end
		else
			for lane = 1, span do
				local x = -width / 2 + (lane - 0.5) * width / span
				obstaclePart({ Name = "Tooth", Size = Vector3.new(1.2, 0.6, 1.2), CFrame = CFrame.new(x + rng:NextNumber(-2, 2), bottom + 0.2 + 0.3, -d / 2) * CFrame.Angles(0, math.rad(45), 0), Color = c.Charcoal[3] }, model)
			end
		end
	elseif typeName == "DustDevil" then
		-- Toujours visible : tas de poussière cerclé de pierres. « Prep » = traînées tournantes au sol ;
		-- « Jet » = colonne de poussière qui bloque la voie.
		obstaclePart({ Name = "DustPile", Size = Vector3.new(4, 0.8, 4), CFrame = CFrame.new(0, 0.4, -d / 2) * CFrame.Angles(0, math.rad(20), 0), Color = c.Dust[1] }, model)
		for i = 1, 4 do
			local a = i * math.pi / 2 + 0.3
			obstaclePart({ Name = "RingStone", Size = Vector3.new(1.2, 0.9, 1.2), CFrame = CFrame.new(math.cos(a) * 3.2, 0.45, -d / 2 + math.sin(a) * 2.2), Color = c.Charcoal[2] }, model)
		end
		for i = 1, 2 do
			hidden({ Name = "Prep", Size = Vector3.new(7 - i * 1.5, 0.22, 0.6), CFrame = CFrame.new(0, 0.12, -d / 2) * CFrame.Angles(0, math.rad(i * 60 + 15), 0), Color = c.Dust[3] }, model)
		end
		local h = t.Height :: number
		for i = 1, 5 do
			local s = 2 + i * 0.75
			hidden({ Name = "Jet", Size = Vector3.new(s, h / 5 + 0.3, s), CFrame = CFrame.new(math.sin(i) * 0.5, (i - 0.5) * h / 5, -d / 2) * CFrame.Angles(0, math.rad(i * 23), 0), Color = c.Dust[(i % 3) + 1] }, model)
		end
	elseif typeName == "StoneFall" then
		-- Cercle d'alerte orange au sol (toujours visible), ombre au centre ; les pierres sont un
		-- sous-modèle « Rock » que TrackGenerator fait tomber.
		local r = (t.Height :: number) / 2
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
		local rock = Instance.new("Model")
		rock.Name = "Rock"
		local center = CFrame.new(0, r, -d / 2)
		obstaclePart({ Name = "Stone", Size = Vector3.new(r * 1.7, r * 1.5, r * 1.6), CFrame = center * CFrame.Angles(0.3, 0.5, 0.2), Color = c.Stone[2] }, rock)
		obstaclePart({ Name = "Stone", Size = Vector3.new(r, r * 0.9, r), CFrame = center * CFrame.new(r * 0.7, r * 0.6, 0.3) * CFrame.Angles(0.6, 0, 0.4), Color = c.Charcoal[2] }, rock)
		obstaclePart({ Name = "Stone", Size = Vector3.new(r * 0.8, r * 0.7, r * 0.9), CFrame = center * CFrame.new(-r * 0.7, -r * 0.3, -0.4) * CFrame.Angles(0.2, 0.8, 0), Color = c.Stone[1] }, rock)
		rock.WorldPivot = center
		rock.Parent = model
	elseif typeName == "EmergeRock" then
		-- Toujours visible : bosse de cendre fendue et cailloux (le rocher dort dessous). Le rocher est un
		-- sous-modèle « Rock » que TrackGenerator fait sortir du sol.
		obstaclePart({ Name = "Bulge", Size = Vector3.new(7, 0.7, d), CFrame = CFrame.new(0, 0.35, -d / 2), Color = c.AshSand[1] }, model)
		obstaclePart({ Name = "Bulge", Size = Vector3.new(4.6, 1.1, d * 0.6), CFrame = CFrame.new(0, 0.55, -d / 2), Color = c.AshSand[3] }, model)
		for i = 1, 3 do
			obstaclePart({ Name = "BulgeCrack", Size = Vector3.new(5, 0.2, 0.4), CFrame = CFrame.new(0, 1.12, -d / 2 + (i - 2) * 1.4) * CFrame.Angles(0, math.rad(rng:NextNumber(-30, 30)), 0), Color = c.Charcoal[3] }, model)
		end
		local r = (t.Height :: number) / 2
		local rock = Instance.new("Model")
		rock.Name = "Rock"
		local center = CFrame.new(0, r, -d / 2)
		obstaclePart({ Name = "Rock", Size = Vector3.new(5.6, r * 2, 4.8), CFrame = center, Color = c.Charcoal[1] }, rock)
		obstaclePart({ Name = "RockTip", Size = Vector3.new(3.2, r * 0.8, 3), CFrame = center * CFrame.new(0.4, r * 1.2, 0) * CFrame.Angles(0, math.rad(30), math.rad(8)), Color = c.Charcoal[2] }, rock)
		obstaclePart({ Name = "AshCrust", Size = Vector3.new(4, 0.5, 3.4), CFrame = center * CFrame.new(0.4, r * 1.6 + 0.1, 0) * CFrame.Angles(0, math.rad(30), 0), Color = c.AshLight }, rock)
		obstaclePart({ Name = "Ember", Size = Vector3.new(0.5, 0.5, 0.3), CFrame = center * CFrame.new(-1, 0, 2.45), Color = c.Ember, Material = NEON }, rock)
		rock.WorldPivot = center
		rock.Parent = model
	else
		error(`AshDesert.buildObstacle : type inconnu {typeName}`)
	end
	return finish(model, CFrame.new())
end

function AshDesert.buildShell(): Model
	return Common.buildShell(AshDesert.Colors)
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

-- Arbre mort calciné : tronc noir parfois penché, deux ou trois branches nues, une cassée.
local function deadTree(pos: Vector3, rng: Random, parent: Instance)
	local c = AshDesert.Colors
	local h = rng:NextNumber(7, 12)
	local base = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, math.pi), math.rad(rng:NextNumber(-12, 12)))
	makeDecor({ Name = "DeadTrunk", Size = Vector3.new(1.5, h, 1.5), CFrame = base * CFrame.new(0, h / 2, 0), Color = c.DeadWood, CastShadow = true }, parent)
	for i = 1, rng:NextInteger(2, 3) do
		local side = if i % 2 == 0 then 1 else -1
		local len = rng:NextNumber(2.5, 4.5)
		makeDecor({ Name = "DeadBranch", Size = Vector3.new(len, 0.6, 0.6), CFrame = base * CFrame.new(side * len / 2.4, h * rng:NextNumber(0.5, 0.9), 0) * CFrame.Angles(0, math.rad(i * 50), math.rad(side * rng:NextNumber(25, 50))), Color = c.Charcoal[1] }, parent)
	end
	makeDecor({ Name = "AshDrift", Size = Vector3.new(4, 0.5, 3.4), CFrame = CFrame.new(pos + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = c.AshSand[1] }, parent)
end

-- Tronc brûlé qui dépasse du sol, braise au sommet (parfois).
local function burntStump(pos: Vector3, rng: Random, parent: Instance, heat: number)
	local c = AshDesert.Colors
	local h = rng:NextNumber(2, 3.5)
	makeDecor({ Name = "Stump", Size = Vector3.new(1.8, h, 1.8), CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, rng:NextNumber(0, 1), math.rad(rng:NextNumber(-10, 10))), Color = c.DeadWood }, parent)
	if rng:NextNumber() < 0.3 + heat then
		makeDecor({ Name = "StumpEmber", Size = Vector3.new(1, 0.3, 1), CFrame = CFrame.new(pos + Vector3.new(0, h + 0.1, 0)), Color = c.Ember, Material = NEON }, parent)
	end
end

-- Rocher à moitié enseveli : bloc noir incliné qui s'enfonce dans une congère de cendre.
local function buriedRock(pos: Vector3, rng: Random, parent: Instance)
	local c = AshDesert.Colors
	local s = rng:NextNumber(0.9, 2)
	makeDecor({ Name = "BuriedRock", Size = Vector3.new(4.4, 3.4, 3.8) * s, CFrame = CFrame.new(pos + Vector3.new(0, 0.6 * s, 0)) * CFrame.Angles(math.rad(rng:NextNumber(-20, 20)), rng:NextNumber(0, 3), math.rad(rng:NextNumber(-25, 25))), Color = pick(c.Charcoal, rng), CastShadow = true }, parent)
	makeDecor({ Name = "AshDrift", Size = Vector3.new(6.5, 0.8, 5) * s, CFrame = CFrame.new(pos + Vector3.new(0.6 * s, 0.4 * s, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = pick(c.AshSand, rng) }, parent)
end

-- Dune de poussière volcanique : plaques empilées, sommet plus clair.
local function ashDune(pos: Vector3, rng: Random, parent: Instance)
	local c = AshDesert.Colors
	local w, l = rng:NextNumber(16, 26), rng:NextNumber(12, 18)
	local y = 0
	for i = 1, 3 do
		local k = 1 - (i - 1) * 0.28
		local h = rng:NextNumber(1.8, 3.2)
		makeDecor({ Name = "AshDune", Size = Vector3.new(w * k, h, l * k), CFrame = CFrame.new(pos + Vector3.new(rng:NextNumber(-1, 1) * i, y + h / 2, rng:NextNumber(-1, 1))), Color = c.AshSand[if i == 3 then 3 else i], Studs = i == 1 }, parent)
		y += h
	end
end

-- Cratère refroidi : anneau de roche noire en gradins, fond de cendre, parfois une braise et un filet
-- de fumée.
local function coldCrater(pos: Vector3, rng: Random, parent: Instance, heat: number)
	local c = AshDesert.Colors
	local w = rng:NextNumber(14, 20)
	for i, k in { 1, 0.75 } do
		local h = 1.5 + i
		for _, side in { -1, 1 } do
			makeDecor({ Name = "CraterWall", Size = Vector3.new(w * k, h, 2.6), CFrame = CFrame.new(pos + Vector3.new(0, h / 2, side * (w * k / 2 - 1.3))), Color = c.Charcoal[i], Studs = i == 2 }, parent)
			makeDecor({ Name = "CraterWall", Size = Vector3.new(2.6, h, w * k), CFrame = CFrame.new(pos + Vector3.new(side * (w * k / 2 - 1.3), h / 2, 0)), Color = c.Charcoal[i], Studs = i == 2 }, parent)
		end
	end
	makeDecor({ Name = "CraterAsh", Size = Vector3.new(w * 0.55, 0.4, w * 0.55), CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0)), Color = c.AshSand[2] }, parent)
	if rng:NextNumber() < 0.25 + heat then
		makeDecor({ Name = "CraterEmber", Size = Vector3.new(2, 0.3, 1.6), CFrame = CFrame.new(pos + Vector3.new(rng:NextNumber(-2, 2), 0.45, rng:NextNumber(-2, 2))), Color = c.Ember, Material = NEON }, parent)
		V.smoke(pos + Vector3.new(0, 1, 0), 0.9, rng, parent)
	end
end

-- Carcasse de structure rocheuse : deux piliers inégaux, linteau tombé, gravats.
local function ruin(pos: Vector3, rng: Random, parent: Instance, scale: number?)
	local c = AshDesert.Colors
	local k = scale or 1
	local gap = rng:NextNumber(7, 10) * k
	local yaw = CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0)
	local base = CFrame.new(pos) * yaw
	for i, side in { -1, 1 } do
		local h = (if i == 1 then rng:NextNumber(9, 13) else rng:NextNumber(4, 7)) * k
		makeDecor({ Name = "RuinPillar", Size = Vector3.new(3, h, 3) * Vector3.new(k, 1, k), CFrame = base * CFrame.new(side * gap / 2, h / 2, 0), Color = c.Stone[i], CastShadow = i == 1 }, parent)
		makeDecor({ Name = "RuinSoot", Size = Vector3.new(3.1 * k, 0.6, 3.1 * k), CFrame = base * CFrame.new(side * gap / 2, h * 0.6, 0), Color = c.Charcoal[3] }, parent)
	end
	makeDecor({ Name = "RuinLintel", Size = Vector3.new(gap + 3 * k, 2 * k, 2.6 * k), CFrame = base * CFrame.new(gap * 0.2, k, 3.5 * k) * CFrame.Angles(0, 0.3, math.rad(8)), Color = c.Stone[2] }, parent)
	for _ = 1, 3 do
		local s = rng:NextNumber(0.8, 1.6) * k
		makeDecor({ Name = "Rubble", Size = Vector3.new(s * 1.4, s, s * 1.2), CFrame = base * CFrame.new(rng:NextNumber(-gap, gap) * 0.6, s / 2, rng:NextNumber(-3, 5) * k) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = pick(c.Stone, rng) }, parent)
	end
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
	V.smoke(pos + Vector3.new(0, y + 1, 0), 2.5, rng, parent)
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
	V.smoke(Vector3.new(side * (off + rng:NextNumber(150, 190)), 10, -rng:NextNumber(40, RunConfig.segmentLength() - 40)), 3.5, rng, parent)
end

-- Les plaques de roche volcanique reçoivent le sol peint du volcan (IMP-065), pour se fondre dans son socle.
local function patch(x: number, z: number, w: number, l: number, color: Color3, parent: Instance)
	local rock = color == Volcano.Colors.GroundNear or color == Volcano.Colors.GroundFar
	V.patch(x, z, w, l, color, parent, if rock then Volcano.FloorTexture else nil)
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
				V.smoke(p, 1.8, rng, parent)
			elseif palette.Deco == "spire" then
				V.spire(p, rng, parent)
			else
				-- Montagne encore active (transition) : coulée lumineuse sur la crête et fumée.
				makeDecor({ Name = "RidgeLava", Size = Vector3.new(3, 0.6, len * 0.4), CFrame = CFrame.new(p + Vector3.new(0, 0.3, 0)), Color = Volcano.Colors.Lava, Material = NEON }, parent)
				V.smoke(p, 2, rng, parent)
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
local function ashSide(side: number, u0: number, u1: number, variant: number, heat: number, rng: Random, parent: Instance)
	local c = AshDesert.Colors
	local L = RunConfig.segmentLength()
	local off = RunConfig.trackHalfWidth() - 15
	local nearOff = off + RunConfig.GuardianClearance
	local z0, z1 = -u0 * L, -u1 * L
	local span = u1 - u0
	local function zIn(margin: number): number
		return rng:NextNumber(z1 + margin, z0 - margin)
	end
	-- Rangée proche (hors couloir ±31) : arbres morts, rochers ensevelis, troncs brûlés, ruines.
	local z = z0 - rng:NextNumber(4, 18)
	while z > z1 + 6 do
		local x = side * (nearOff + rng:NextNumber(22, 30))
		local r = rng:NextNumber()
		if r < 0.35 then
			deadTree(Vector3.new(x, 0, z), rng, parent)
		elseif r < 0.7 then
			buriedRock(Vector3.new(x, 0, z), rng, parent)
		elseif r < 0.88 then
			burntStump(Vector3.new(x, 0, z), rng, parent, heat)
		else
			ruin(Vector3.new(x + side * 4, 0, z), rng, parent, 0.8)
		end
		z -= rng:NextNumber(28, 42)
	end
	-- Rangée lointaine : dunes de poussière, cratères refroidis (variantes paires), carcasses rocheuses.
	z = z0 - rng:NextNumber(10, 30)
	while z > z1 + 10 do
		local p = Vector3.new(side * (off + rng:NextNumber(52, 78)), 0, z)
		local r = rng:NextNumber()
		if variant % 2 == 0 and r < 0.3 then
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
		buriedRock(Vector3.new(side * (off + rng:NextNumber(20, 44)), 0, zIn(5)), rng, parent)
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
			ashDune(Vector3.new(side * (off + 30 + i * 6), 0, z0 - span * L * i / 4), rng, parent)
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
		for _, side in { -1, 1 } do
			ashSide(side, 0, 1, look, heat, rng, model)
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
