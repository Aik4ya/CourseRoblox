--!strict
-- Biome 2 : désert (IMP-014). Même structure que Biomes/Forest.luau (voir ce fichier pour le repère
-- local des constructions). Validé par le propriétaire le 2026-12-06 :
--   * même style que la forêt (blocs colorés à studs, pas de contours) ;
--   * transition de 900 à 1 100 m sur deux segments de décor dédiés (variantes 7 et 8) ;
--   * obstacles : cactus géant, rocher, colonne tombée, sables mouvants (à sauter, aucun
--     ralentissement), arche basse, geyser de sable (annoncé de loin), rocher roulant ;
--   * trois phases de difficulté : Découverte (1 000-1 300 m), Adaptation (1 300-1 650 m),
--     Maîtrise (1 650-2 000 m et au-delà tant que le volcan n'existe pas).
-- La vitesse ne change jamais : la difficulté vient de la variété et de la densité.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(script.Parent.Parent.RunConfig)
local Common = require(script.Parent.Common)
local Forest = require(script.Parent.Forest)

local makeDecor = PartUtil.makeDecor

local rgb = Color3.fromRGB

local Desert = {}

Desert.Id = "Desert"
Desert.DisplayName = "Désert"
Desert.LengthMeters = 1000

Desert.Colors = {
	-- Socle (Common.buildShell) : sable damé, bordure brune proche de celle de la forêt (raccord).
	Lane = rgb(240, 214, 160),
	LaneCenter = rgb(246, 224, 175),
	Divider = rgb(255, 246, 222),
	Curb = rgb(160, 105, 60),
	GroundNear = rgb(242, 208, 135),
	GroundFar = rgb(230, 190, 115),
	Cliff = rgb(170, 110, 65),
	Sand = { rgb(242, 208, 135), rgb(232, 194, 118), rgb(248, 218, 150) },
	Sandstone = { rgb(215, 140, 80), rgb(195, 120, 65), rgb(230, 160, 95) },
	SandstoneDark = rgb(165, 95, 55),
	Ruin = rgb(236, 222, 188),
	RuinDark = rgb(198, 182, 148),
	Glyph = rgb(70, 195, 195), -- touche fantastique : glyphes turquoise sur les ruines
	Cactus = { rgb(80, 170, 70), rgb(62, 148, 66), rgb(108, 188, 82) },
	CactusFlower = { rgb(255, 120, 170), rgb(255, 220, 80), rgb(255, 150, 60) },
	DryBush = { rgb(176, 146, 84), rgb(150, 120, 70) },
	Rock = rgb(205, 152, 108),
	RockDark = rgb(165, 118, 82),
	Quicksand = rgb(196, 152, 88),
	QuicksandDark = rgb(140, 98, 50),
	QuicksandLight = rgb(225, 185, 120),
	Geyser = rgb(222, 160, 82), -- jet doré, nettement plus sombre que la piste
	GeyserSpray = rgb(255, 232, 175),
	Crystal = { rgb(90, 220, 230), rgb(190, 120, 255) },
	PalmTrunk = rgb(150, 105, 60),
	PalmLeaves = { rgb(90, 185, 70), rgb(70, 160, 60) },
	Water = rgb(80, 195, 235),
	Bone = rgb(245, 240, 225),
	ForkSafe = rgb(205, 222, 150), -- sol de la branche sûre (sable verdi)
	ForkRisky = rgb(238, 158, 118), -- sol de la branche risquée (sable rougi)
	ForkSafeText = rgb(150, 255, 120),
	ForkRiskyText = rgb(255, 110, 90),
	-- Arrière-plan : dunes proches (sable) et parois de canyon lointaines (grès).
	BackSand = { rgb(232, 194, 118), rgb(218, 178, 102) },
	BackSandCap = { rgb(248, 218, 150), rgb(240, 208, 138) },
	BackStone = { rgb(205, 128, 72), rgb(180, 108, 60) },
	BackStoneCap = { rgb(230, 160, 95), rgb(218, 148, 85) },
}

-- Ambiance (IMP-014) : teinte appliquée par le client pendant la course (ColorCorrection), avec un
-- fondu dans la zone de transition. Purement un filtre de couleur (caméra inchangée).
Desert.Ambience = {
	Tint = rgb(255, 236, 212),
}

Desert.Backdrop = {
	NearInner = { 86, 96 },
	NearDepth = { 30, 45 },
	NearLength = { 40, 70 },
	NearHeights = { 8, 12, 16, 20 }, -- dunes : plus basses que les collines de la forêt
	FarInner = { 125, 140 },
	FarDepth = { 40, 60 },
	FarLength = { 50, 90 },
	FarHeights = { 36, 44, 52, 60 }, -- parois de canyon
	Bottom = -20,
	DecorChance = 0.4, -- cactus ou formation rocheuse sur une dune / un canyon
}

---------------------------------------------------------------------------
-- Obstacles
---------------------------------------------------------------------------
-- Kind : « Low » = à sauter, « High » = à glisser dessous, « Wall » = à éviter (ObstacleGenerator).
-- Champs propres au désert, lus par ObstacleGenerator / SegmentManager / TrackGenerator :
--   RollShift / RollSpeed : rocher roulant. La rangée de la configuration est le point de RENCONTRE
--     avec le joueur ; le rocher attend RollShift studs plus loin dans sa voie, se met à rouler
--     vers le joueur (RollSpeed studs/s) quand celui-ci arrive à portée, et atteint le point de
--     rencontre au moment où le joueur y arriverait : pour l'équité, c'est un mur à cet endroit.
--   Erupt : geyser de sable. Le sable bouillonne en permanence (visible de loin) ; le jet jaillit
--     quand le joueur est à EruptDistance studs. Toujours un mur pour l'équité.

export type ObstacleType = {
	Kind: string,
	Height: number?,
	Bottom: number?,
	Depth: number,
	RollShift: number?,
	RollSpeed: number?,
	Erupt: boolean?,
}

Desert.ObstacleTypes = {
	Cactus = { Kind = "Wall", Height = 10, Depth = 4 } :: ObstacleType, -- cactus géant
	Rock = { Kind = "Wall", Height = 8, Depth = 5 } :: ObstacleType, -- rocher du désert
	Column = { Kind = "Low", Height = 3, Depth = 3 } :: ObstacleType, -- colonne de ruine tombée
	Quicksand = { Kind = "Low", Height = 1, Depth = 8 } :: ObstacleType, -- sables mouvants (à sauter)
	Arch = { Kind = "High", Bottom = 3.6, Depth = 3 } :: ObstacleType, -- arche rocheuse basse
	Geyser = { Kind = "Wall", Height = 12, Depth = 5, Erupt = true } :: ObstacleType, -- geyser de sable
	Boulder = { Kind = "Wall", Height = 7, Depth = 7, RollShift = 36, RollSpeed = 15 } :: ObstacleType, -- rocher roulant
	-- Arête rocheuse d'une bifurcation (IMP-016) : jamais dans les configurations normales (aucun code).
	-- Sa profondeur réelle est la longueur de la bifurcation (Desert.Forks).
	Spine = { Kind = "Wall", Height = 10, Depth = 240 } :: ObstacleType,
}

Desert.EruptDistance = 100 -- studs : le jet jaillit 3,3 s avant l'arrivée du joueur

Desert.CodeTypes = {
	J = { "Column", "Quicksand" },
	S = { "Arch" },
	W = { "Cactus", "Rock" },
	G = { "Geyser" },
	R = { "Boulder" },
}

Desert.SingleLaneTypes = { Cactus = true, Rock = true, Geyser = true, Boulder = true }

---------------------------------------------------------------------------
-- Bifurcations (IMP-016, prototype — option A validée par le propriétaire le 2026-12-06).
-- Une arête rocheuse occupe la voie centrale de Split à Split + Length (studs depuis le début du
-- segment) : à gauche l'itinéraire sûr (voies 1-2), à droite l'itinéraire risqué (voies 4-5). Le
-- joueur choisit avec les changements de voie habituels ; il ne peut pas traverser l'arête. Les deux
-- branches sont parallèles : même longueur, même distance parcourue, réunion au même point.
-- Rangées : Z depuis le début de l'arête, Lanes = codes des 2 voies de la branche.
-- Prototype : activé seulement par RunConfig.ForkTestSegment (banc de test Studio).
---------------------------------------------------------------------------

Desert.Forks = {
	{
		Name = "CanyonDouble",
		Split = 30,
		Length = 240,
		SafeLanes = { 1, 2 },
		RiskyLanes = { 4, 5 },
		Safe = {
			{ Z = 40, Lanes = { "W", "." } },
			{ Z = 110, Lanes = { ".", "J" } },
			{ Z = 180, Lanes = { "S", "S" } },
		},
		Risky = {
			{ Z = 30, Lanes = { "W", "." } },
			{ Z = 70, Lanes = { "J", "J" } },
			{ Z = 110, Lanes = { ".", "G" } },
			{ Z = 150, Lanes = { "S", "S" } },
			{ Z = 190, Lanes = { "R", "." } },
		},
	},
}

---------------------------------------------------------------------------
-- Configurations sur 5 voies (voie 1 = gauche … voie 5 = droite), Z = début de rangée (studs).
-- « G » et « R » sont des murs pour l'équité ; « R » est placé au point de rencontre et sa voie
-- doit rester libre sur RollShift studs derrière (vérifié par ObstacleGenerator).
---------------------------------------------------------------------------

Desert.Patterns = {
	-- Difficulté 1 — Découverte : chaque nouvel obstacle seul, passages larges
	{ Name = "CactusCentral", Difficulty = 1, Rows = { { Z = 0, Lanes = { ".", ".", "W", ".", "." } } } },
	{ Name = "DeuxCactus", Difficulty = 1, Rows = { { Z = 0, Lanes = { "W", ".", ".", ".", "W" } } } },
	{ Name = "ColonneLarge", Difficulty = 1, Rows = { { Z = 0, Lanes = { "J", "J", "J", "J", "J" } } } },
	{ Name = "ArcheBasse", Difficulty = 1, Rows = { { Z = 0, Lanes = { "S", "S", "S", "S", "S" } } } },
	{ Name = "SablesCentraux", Difficulty = 1, Rows = { { Z = 0, Lanes = { ".", "J", "J", "J", "." } } } },
	{ Name = "PremierGeyser", Difficulty = 1, Rows = { { Z = 0, Lanes = { ".", ".", "G", ".", "." } } } },
	{ Name = "PorteRocheuse", Difficulty = 1, Rows = { { Z = 0, Lanes = { "W", "W", ".", "W", "W" } } } },
	{
		Name = "SlalomCactus",
		Difficulty = 1,
		Rows = {
			{ Z = 0, Lanes = { "W", "W", ".", ".", "." } },
			{ Z = 70, Lanes = { ".", ".", ".", "W", "W" } },
		},
	},
	-- Difficulté 2 — Adaptation : combinaisons, rocher roulant, geysers en série
	{ Name = "RocherRoulant", Difficulty = 2, Rows = { { Z = 0, Lanes = { ".", ".", "R", ".", "." } } } },
	{ Name = "MurEtSable", Difficulty = 2, Rows = { { Z = 0, Lanes = { "W", "W", "J", "W", "W" } } } },
	{ Name = "ArcheEtCactus", Difficulty = 2, Rows = { { Z = 0, Lanes = { "W", "S", "W", ".", "W" } } } },
	{
		Name = "SablePuisArche",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 50, Lanes = { "S", "S", "S", "S", "S" } },
		},
	},
	{
		Name = "GeysersAlternes",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "G", ".", "G", ".", "G" } },
			{ Z = 60, Lanes = { ".", "G", ".", "G", "." } },
		},
	},
	{
		Name = "EntonnoirDesert",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "W", ".", ".", ".", "W" } },
			{ Z = 45, Lanes = { "W", "W", ".", "W", "W" } },
		},
	},
	{ Name = "CouloirDeRuines", Difficulty = 2, Rows = { { Z = 0, Lanes = { "J", "W", "W", "W", "J" } } } },
	-- Difficulté 3 — Maîtrise : enchaînements, rochers roulants, passages éloignés
	{
		Name = "DoubleRoulant",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "R", ".", ".", ".", "R" } },
			{ Z = 60, Lanes = { ".", "W", "W", "W", "." } },
		},
	},
	{
		Name = "Canyon",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "W", "W", "J", "W", "W" } },
			{ Z = 50, Lanes = { "S", "W", "W", "W", "." } },
			{ Z = 100, Lanes = { "W", ".", "S", "W", "W" } },
		},
	},
	{
		Name = "GeyserEtRoulant",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "G", ".", "R", ".", "G" } },
			{ Z = 60, Lanes = { "W", "S", "W", "S", "W" } },
		},
	},
	{
		Name = "LabyrintheDesRuines",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { ".", "W", "W", "W", "." } },
			{ Z = 50, Lanes = { "W", "W", ".", "W", "W" } },
			{ Z = 100, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 150, Lanes = { "W", ".", "G", ".", "W" } },
		},
	},
	{
		Name = "ZigzagDesSables",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { ".", "W", "W", "W", "W" } },
			{ Z = 60, Lanes = { "W", "W", "W", "W", "." } },
		},
	},
	{
		Name = "TempeteDeSable",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "R", "W", ".", "W", "R" } },
			{ Z = 55, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 100, Lanes = { "W", "G", ".", "G", "W" } },
		},
	},
}

-- Trois phases (distance absolue en m). Le désert commence à la densité de la fin de la forêt, avec
-- les nouveaux obstacles ; la pression monte ensuite par la part des configurations difficiles et la
-- réduction des écarts (ObstacleGenerator impose de toute façon EntryGap au minimum).
function Desert.difficultyAt(meters: number): ({ number }, number, number)
	if meters < 1300 then -- Découverte
		return { 0.75, 0.25, 0 }, 60, 85
	elseif meters < 1650 then -- Adaptation
		return { 0.3, 0.55, 0.15 }, 50, 75
	end
	return { 0.15, 0.45, 0.4 }, 45, 65 -- Maîtrise
end

Desert.CalmEvery = 4
Desert.DecorVariants = 6
-- Variantes de transition, au-delà des variantes normales : 7 = dernier segment de la forêt
-- (sol de forêt, la forêt s'éclaircit, le sable gagne), 8 = premier segment du désert.
Desert.TransitionSteps = 2

---------------------------------------------------------------------------
-- Constructions
---------------------------------------------------------------------------

local function pick<T>(list: { T }, rng: Random): T
	return list[rng:NextInteger(1, #list)]
end

local function obstaclePart(props: PartUtil.PartProps, parent: Instance): Part
	local p = makeDecor(props, parent) -- sans collision physique : collisions logiques
	p.CastShadow = true
	return p
end

local function finish(model: Model, pivot: CFrame): Model
	model.WorldPivot = pivot
	return model
end

-- Cactus saguaro : tronc, deux bras coudés. Largeur totale 3,5 × w.
local function saguaro(base: CFrame, h: number, w: number, color: Color3, rng: Random, parent: Instance, part: (PartUtil.PartProps, Instance) -> Part)
	part({ Name = "CactusTrunk", Size = Vector3.new(w, h, w), CFrame = base * CFrame.new(0, h / 2, 0), Color = color, Studs = true }, parent)
	part({ Name = "CactusTop", Size = Vector3.new(w * 0.8, w * 0.4, w * 0.8), CFrame = base * CFrame.new(0, h + w * 0.2, 0), Color = color }, parent)
	for _, side in { -1, 1 } do
		local armY = h * rng:NextNumber(0.35, 0.6)
		local armUp = h * rng:NextNumber(0.25, 0.4)
		local armW = w * 0.7
		part({ Name = "CactusArm", Size = Vector3.new(w * 0.9, armW, armW), CFrame = base * CFrame.new(side * (w * 0.5 + w * 0.45), armY, 0), Color = color }, parent)
		part({ Name = "CactusArm", Size = Vector3.new(armW, armUp, armW), CFrame = base * CFrame.new(side * w * 1.4, armY + armUp / 2, 0), Color = color, Studs = true }, parent)
	end
end

-- Obstacle de type `typeName` couvrant `span` voies voisines.
function Desert.buildObstacle(typeName: string, span: number, rng: Random): Model
	local model = Instance.new("Model")
	model.Name = typeName
	local c = Desert.Colors
	local width = span * RunConfig.LaneWidth - 1
	local t = Desert.ObstacleTypes[typeName]
	local d = t.Depth

	if typeName == "Cactus" then
		-- Tronc de 2,6 : bras compris, le cactus reste dans sa voie (largeur 3,5 × 2,6 = 9,1 < 10).
		saguaro(CFrame.new(0, 0, -d / 2), (t.Height :: number) - 1, 2.6, pick(c.Cactus, rng), rng, model, obstaclePart)
		obstaclePart({ Name = "Flower", Size = Vector3.new(1.4, 0.8, 1.4), CFrame = CFrame.new(0, (t.Height :: number) + 0.5, -d / 2), Color = pick(c.CactusFlower, rng) }, model)
		obstaclePart({ Name = "SandMound", Size = Vector3.new(6, 0.8, d + 1), CFrame = CFrame.new(0, 0.4, -d / 2), Color = c.Sand[2] }, model)
	elseif typeName == "Rock" then
		local h = t.Height :: number
		obstaclePart({ Name = "RockBlock", Size = Vector3.new(width - 1, h * 0.55, d), CFrame = CFrame.new(0, h * 0.275, -d / 2) * CFrame.Angles(0, math.rad(rng:NextNumber(-6, 6)), 0), Color = c.Rock }, model)
		obstaclePart({ Name = "RockBand", Size = Vector3.new(width - 1.6, h * 0.25, d - 0.6), CFrame = CFrame.new(rng:NextNumber(-0.5, 0.5), h * 0.67, -d / 2), Color = c.RockDark }, model)
		obstaclePart({ Name = "RockTop", Size = Vector3.new(width * 0.55, h * 0.22, d * 0.7), CFrame = CFrame.new(rng:NextNumber(-1, 1), h * 0.9, -d / 2), Color = c.Rock }, model)
	elseif typeName == "Column" then
		-- Colonne de ruine couchée en travers des voies, avec ses anneaux et un chapiteau brisé.
		local h = t.Height :: number
		obstaclePart({ Name = "Shaft", Shape = Enum.PartType.Cylinder, Size = Vector3.new(width, h, h), CFrame = CFrame.new(0, h / 2, -d / 2), Color = c.Ruin }, model)
		local rings = math.max(2, span * 2)
		for i = 1, rings do
			local x = -width / 2 + i * width / (rings + 1)
			obstaclePart({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, h + 0.3, h + 0.3), CFrame = CFrame.new(x, h / 2, -d / 2), Color = c.RuinDark }, model)
		end
		obstaclePart({ Name = "Capital", Size = Vector3.new(1.6, h + 0.6, h + 0.6), CFrame = CFrame.new(width / 2 - 0.8, (h + 0.6) / 2, -d / 2) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-8, 8))), Color = c.RuinDark }, model)
		obstaclePart({ Name = "Glyph", Size = Vector3.new(1.2, 0.8, 0.2), CFrame = CFrame.new(rng:NextNumber(-width / 3, width / 3), h / 2, 0.05), Color = c.Glyph, Material = Enum.Material.Neon }, model)
	elseif typeName == "Quicksand" then
		-- Mare de sable sombre et tourbillonnante dans un rebord clair surélevé, avec des piquets
		-- d'avertissement au fond : lisible de loin malgré sa faible hauteur (à sauter).
		for _, z in { -0.4, -d + 0.4 } do
			obstaclePart({ Name = "Rim", Size = Vector3.new(width, 0.7, 0.8), CFrame = CFrame.new(0, 0.35, z), Color = c.QuicksandLight }, model)
		end
		for _, side in { -1, 1 } do
			obstaclePart({ Name = "Rim", Size = Vector3.new(0.8, 0.7, d), CFrame = CFrame.new(side * (width / 2 - 0.4), 0.35, -d / 2), Color = c.QuicksandLight }, model)
		end
		obstaclePart({ Name = "Pool", Size = Vector3.new(width - 1.6, 0.25, d - 1.6), CFrame = CFrame.new(0, 0.125, -d / 2), Color = c.QuicksandDark }, model)
		obstaclePart({ Name = "Swirl", Size = Vector3.new(width * 0.55, 0.3, d * 0.45), CFrame = CFrame.new(0, 0.15, -d / 2) * CFrame.Angles(0, math.rad(20), 0), Color = c.Quicksand }, model)
		obstaclePart({ Name = "Swirl", Size = Vector3.new(width * 0.22, 0.34, d * 0.2), CFrame = CFrame.new(0, 0.17, -d / 2) * CFrame.Angles(0, math.rad(-25), 0), Color = c.QuicksandDark }, model)
		for lane = 1, span do
			local x = -width / 2 + (lane - 0.5) * width / span
			-- Piquet de bois coiffé d'un crâne (bien en dessous de la hauteur du saut).
			obstaclePart({ Name = "Stake", Size = Vector3.new(0.5, 2.6, 0.5), CFrame = CFrame.new(x + rng:NextNumber(-2, 2), 1.3, -d + 0.4) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-12, 12))), Color = c.PalmTrunk }, model)
			obstaclePart({ Name = "Bone", Size = Vector3.new(1.8, 0.4, 0.4), CFrame = CFrame.new(x + rng:NextNumber(-2, 2), 0.35, -rng:NextNumber(2, d - 2)) * CFrame.Angles(0, rng:NextNumber(0, 3), math.rad(15)), Color = c.Bone }, model)
		end
	elseif typeName == "Arch" then
		-- Arche de grès : deux piliers hors des voies couvertes, linteau bas à glisser dessous.
		local bottom = t.Bottom :: number
		local lintel = 2.4
		obstaclePart({ Name = "Lintel", Size = Vector3.new(width + 1, lintel, d), CFrame = CFrame.new(0, bottom + lintel / 2, -d / 2), Color = c.Sandstone[1] }, model)
		obstaclePart({ Name = "LintelTop", Size = Vector3.new(width * 0.8, 1.4, d * 0.8), CFrame = CFrame.new(rng:NextNumber(-1, 1), bottom + lintel + 0.7, -d / 2), Color = c.Sandstone[3], Studs = true }, model)
		for _, side in { -1, 1 } do
			obstaclePart({ Name = "Pillar", Size = Vector3.new(0.9, bottom, 1.2), CFrame = CFrame.new(side * (width / 2 + 0.05), bottom / 2, -d / 2), Color = c.SandstoneDark }, model)
		end
		for i = 1, span do
			local x = -width / 2 + (i - 0.5) * width / span
			obstaclePart({ Name = "Glyph", Size = Vector3.new(1, 1, 0.2), CFrame = CFrame.new(x, bottom + lintel / 2, 0.05), Color = c.Glyph, Material = Enum.Material.Neon }, model)
		end
	elseif typeName == "Geyser" then
		-- Évent qui bouillonne en permanence (visible de loin) ; les pièces « Jet » sont invisibles
		-- jusqu'à l'éruption (TrackGenerator.animate).
		obstaclePart({ Name = "Vent", Size = Vector3.new(7, 0.3, d), CFrame = CFrame.new(0, 0.15, -d / 2), Color = c.QuicksandDark }, model)
		-- Cercle de pierres sombres autour de l'évent : se lit comme un obstacle même éteint.
		for _, z in { 0, -d } do
			obstaclePart({ Name = "VentRim", Size = Vector3.new(8.4, 1.4, 1.2), CFrame = CFrame.new(0, 0.7, z), Color = c.SandstoneDark }, model)
		end
		for _, x in { -3.9, 3.9 } do
			obstaclePart({ Name = "VentRim", Size = Vector3.new(1.2, 1.4, d), CFrame = CFrame.new(x, 0.7, -d / 2), Color = c.SandstoneDark }, model)
		end
		for i = 1, 5 do
			obstaclePart({
				Name = "Bubble",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * rng:NextNumber(0.8, 1.4),
				CFrame = CFrame.new(rng:NextNumber(-2.8, 2.8), 0.5, -d / 2 + rng:NextNumber(-1.6, 1.6)),
				Color = if i % 2 == 0 then c.Geyser else c.QuicksandLight,
			}, model)
		end
		-- Pilier de pierre en plein milieu : même éteint, l'évent se lit comme un obstacle.
		obstaclePart({ Name = "Marker", Size = Vector3.new(1.2, 4, 1.2), CFrame = CFrame.new(0, 2, -d / 2), Color = c.SandstoneDark }, model)
		obstaclePart({ Name = "MarkerGlyph", Size = Vector3.new(1.4, 1, 1.4), CFrame = CFrame.new(0, 4.2, -d / 2), Color = c.Glyph, Material = Enum.Material.Neon }, model)
		local h = t.Height :: number
		for i, size in { Vector3.new(4.5, h * 0.6, 4.5), Vector3.new(3.4, h * 0.3, 3.4), Vector3.new(6.5, 1.6, 6.5) } do
			local y = if i == 1 then h * 0.3 elseif i == 2 then h * 0.75 else h * 0.95
			local jet = obstaclePart({ Name = "Jet", Size = size, CFrame = CFrame.new(0, y, -d / 2), Color = if i == 3 then c.GeyserSpray else c.Geyser }, model)
			jet.Transparency = 1
			jet.CastShadow = false
		end
	elseif typeName == "Boulder" then
		-- Boule de grès avec des aspérités : elle tourne en roulant. Pivot au centre (SegmentManager).
		local r = (t.Height :: number) / 2
		local center = CFrame.new(0, r, -d / 2)
		obstaclePart({ Name = "Ball", Shape = Enum.PartType.Ball, Size = Vector3.one * (r * 2), CFrame = center, Color = c.Rock }, model)
		obstaclePart({ Name = "Band", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, r * 2 + 0.2, r * 2 + 0.2), CFrame = center, Color = c.RockDark }, model)
		for i = 1, 4 do
			local a = i * math.pi / 2 + 0.4
			obstaclePart({ Name = "Bump", Size = Vector3.new(2.2, 1.6, 2), CFrame = center * CFrame.Angles(a, 0, 0) * CFrame.new(rng:NextNumber(-1.5, 1.5), r - 0.3, 0), Color = c.Rock }, model)
		end
		return finish(model, center)
	elseif typeName == "Spine" then
		Desert.buildSpine(model, d, rng)
	else
		error(`Desert.buildObstacle : type inconnu {typeName}`)
	end
	return finish(model, CFrame.new())
end

function Desert.buildShell(): Model
	return Common.buildShell(Desert.Colors)
end

---------------------------------------------------------------------------
-- Décor
---------------------------------------------------------------------------

local function cactus(pos: Vector3, rng: Random, parent: Instance)
	local c = Desert.Colors
	local base = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0)
	if rng:NextNumber() < 0.6 then
		saguaro(base, rng:NextNumber(7, 13), rng:NextNumber(2.2, 3), pick(c.Cactus, rng), rng, parent, makeDecor)
	else
		-- Grappe de cactus tonneaux, une fleur sur le plus gros.
		local col = pick(c.Cactus, rng)
		makeDecor({ Name = "Barrel", Size = Vector3.new(3, 3.2, 3), CFrame = base * CFrame.new(0, 1.6, 0), Color = col, Studs = true }, parent)
		makeDecor({ Name = "Barrel", Size = Vector3.new(2, 2, 2), CFrame = base * CFrame.new(2.4, 1, 0.8), Color = col, Studs = true }, parent)
		makeDecor({ Name = "Flower", Size = Vector3.new(1, 0.6, 1), CFrame = base * CFrame.new(0, 3.5, 0), Color = pick(c.CactusFlower, rng) }, parent)
	end
end

-- Arête de bifurcation, longue de `length` studs, centrée sur la voie 3 (x = 0 dans le modèle).
-- Découpée en blocs de BendStrip studs pour suivre le monde courbé. Comprend aussi la teinte du sol
-- des deux branches (sûre : sable verdi, risquée : sable rougi) et le panneau de choix à l'entrée.
function Desert.buildSpine(model: Model, length: number, rng: Random)
	local c = Desert.Colors
	local strip = RunConfig.BendStrip
	local w = RunConfig.LaneWidth - 2
	local h = Desert.ObstacleTypes.Spine.Height :: number
	local laneW = RunConfig.LaneWidth
	-- Entrée en gradins (l'arête « sort » du sol) puis crête.
	for i, step in { 3, 6, 8.5 } do
		obstaclePart({ Name = "SpineStep", Size = Vector3.new(w, step, 4), CFrame = CFrame.new(0, step / 2, -(i - 0.5) * 4), Color = c.Sandstone[(i % 3) + 1] }, model)
	end
	local z = 12
	local k = 0
	while z < length - 12 do
		local l = math.min(strip, length - 12 - z)
		obstaclePart({ Name = "SpineBlock", Size = Vector3.new(w, h - 2, l), CFrame = CFrame.new(0, (h - 2) / 2, -(z + l / 2)), Color = c.Sandstone[(k % 2) + 1] }, model)
		obstaclePart({ Name = "SpineCap", Size = Vector3.new(w + 0.6, 2, l), CFrame = CFrame.new(0, h - 1, -(z + l / 2)), Color = c.BackSandCap[1], Studs = true }, model)
		if rng:NextNumber() < 0.5 then
			cactus(Vector3.new(rng:NextNumber(-1.5, 1.5), h, -(z + l / 2)), rng, model)
		end
		z += l
		k += 1
	end
	for i, step in { 8.5, 6, 3 } do
		obstaclePart({ Name = "SpineStep", Size = Vector3.new(w, step, 4), CFrame = CFrame.new(0, step / 2, -(length - 12 + (i - 0.5) * 4)), Color = c.Sandstone[(i % 3) + 1] }, model)
	end
	-- Sol des branches teinté, par tronçons (sous les séparations de voies).
	z = 0
	while z < length do
		local l = math.min(strip, length - z)
		for _, side in { -1, 1 } do
			obstaclePart({
				Name = if side < 0 then "SafeFloor" else "RiskyFloor",
				Size = Vector3.new(laneW * 2 - 0.6, 0.06, l),
				CFrame = CFrame.new(side * laneW * 1.5, 0.03, -(z + l / 2)),
				Color = if side < 0 then c.ForkSafe else c.ForkRisky,
			}, model)
		end
		z += l
	end
	-- Panneau de choix au-dessus de l'entrée, visible de loin (face +Z, vers le joueur).
	local board = obstaclePart({ Name = "ForkSign", Size = Vector3.new(22, 4, 0.6), CFrame = CFrame.new(0, h + 4, -1), Color = c.PalmTrunk }, model)
	for _, side in { -1, 1 } do
		obstaclePart({ Name = "ForkSignPost", Size = Vector3.new(0.8, 4, 0.8), CFrame = CFrame.new(side * 4, h + 1, -1), Color = c.PalmTrunk }, model)
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "SignGui"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0
	gui.Parent = board
	for i, info in { { "◀ SÛR", c.ForkSafeText }, { "RISQUÉ ▶", c.ForkRiskyText } } do
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(0.5, 1)
		label.Position = UDim2.fromScale((i - 1) * 0.5, 0)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = info[2]
		label.TextStrokeTransparency = 0
		label.Text = info[1]
		label.Parent = gui
	end
	-- Crânes le long de la branche risquée (décor, sur la bordure extérieure).
	for _ = 1, 4 do
		obstaclePart({ Name = "Skull", Size = Vector3.new(1.4, 1.2, 1.4), CFrame = CFrame.new(RunConfig.trackHalfWidth() + 1.5, 0.6, -rng:NextNumber(10, length - 10)), Color = c.Bone }, model)
	end
end

local function dryBush(pos: Vector3, rng: Random, parent: Instance)
	local c = Desert.Colors
	local s = rng:NextNumber(0.7, 1.2)
	local col = pick(c.DryBush, rng)
	makeDecor({ Name = "DryBush", Size = Vector3.new(3, 1.6, 3) * s, CFrame = CFrame.new(pos + Vector3.new(0, 0.8 * s, 0)) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0), Color = col }, parent)
	makeDecor({ Name = "DryBush", Size = Vector3.new(2, 1.2, 2) * s, CFrame = CFrame.new(pos + Vector3.new(1.2 * s, 0.6 * s, -1 * s)), Color = col }, parent)
end

local function desertRock(pos: Vector3, rng: Random, parent: Instance)
	local c = Desert.Colors
	local s = rng:NextNumber(0.8, 1.8)
	makeDecor({ Name = "RockBlock", Size = Vector3.new(4.4, 2.4, 3.6) * s, CFrame = CFrame.new(pos + Vector3.new(0, 1.2 * s, 0)) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0), Color = c.Rock }, parent)
	makeDecor({ Name = "RockBlock", Size = Vector3.new(2.4, 1.6, 2.2) * s, CFrame = CFrame.new(pos + Vector3.new(2.4 * s, 0.8 * s, 0.6 * s)), Color = c.RockDark }, parent)
end

local function crystal(pos: Vector3, rng: Random, parent: Instance)
	local c = Desert.Colors
	local col = pick(c.Crystal, rng)
	desertRock(pos, rng, parent)
	for i = 1, 3 do
		local h = rng:NextNumber(2, 4.5)
		makeDecor({
			Name = "Crystal",
			Size = Vector3.new(0.9, h, 0.9),
			CFrame = CFrame.new(pos + Vector3.new(rng:NextNumber(-1.5, 1.5), 2 + h / 2, rng:NextNumber(-1.5, 1.5))) * CFrame.Angles(math.rad(rng:NextNumber(-20, 20)), 0, math.rad(rng:NextNumber(-20, 20))),
			Color = col,
			Material = if i == 1 then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		}, parent)
	end
end

-- Dune en gradins (3 couches de sable de plus en plus petites).
local function dune(pos: Vector3, rng: Random, parent: Instance)
	local c = Desert.Colors
	local w, l = rng:NextNumber(18, 32), rng:NextNumber(20, 36)
	local y = 0
	for i, k in { 1, 0.68, 0.38 } do
		local h = if i == 3 then 1.6 else 2.2
		makeDecor({ Name = "Dune", Size = Vector3.new(w * k, h, l * k), CFrame = CFrame.new(pos + Vector3.new((i - 1) * 1.2, y + h / 2, 0)), Color = c.Sand[i], Studs = true }, parent)
		y += h
	end
end

-- Formation rocheuse : cheminée de fée (blocs de grès empilés et décalés, chapeau plus large).
local function formation(pos: Vector3, rng: Random, parent: Instance)
	local c = Desert.Colors
	local y = 0
	local w = rng:NextNumber(6, 9)
	local levels = rng:NextInteger(3, 5)
	for i = 1, levels do
		local h = rng:NextNumber(3.5, 6)
		local k = 1 - (i - 1) * 0.12
		local size = if i == levels then Vector3.new(w * 1.25, 2.2, w * 1.1) else Vector3.new(w * k, h, w * k * 0.9)
		local hh = size.Y
		makeDecor({
			Name = "Formation",
			Size = size,
			CFrame = CFrame.new(pos + Vector3.new(rng:NextNumber(-0.8, 0.8), y + hh / 2, rng:NextNumber(-0.8, 0.8))),
			Color = c.Sandstone[(i - 1) % #c.Sandstone + 1],
			Studs = i == levels,
			CastShadow = i == 1,
		}, parent)
		y += hh
	end
end

-- Ruines : colonnes debout (dont une brisée), pan de mur à glyphe, parfois une arche.
local function ruins(pos: Vector3, rng: Random, parent: Instance)
	local c = Desert.Colors
	local yaw = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0)
	for i = 0, 2 do
		local h = if i == 1 then rng:NextNumber(4, 6) else rng:NextNumber(9, 13)
		local cf = yaw * CFrame.new(-6 + i * 6, 0, rng:NextNumber(-1, 1))
		makeDecor({ Name = "RuinBase", Size = Vector3.new(3.4, 1, 3.4), CFrame = cf * CFrame.new(0, 0.5, 0), Color = c.RuinDark }, parent)
		makeDecor({ Name = "RuinColumn", Size = Vector3.new(2.4, h, 2.4), CFrame = cf * CFrame.new(0, 1 + h / 2, 0), Color = c.Ruin, CastShadow = true }, parent)
		if i ~= 1 then
			makeDecor({ Name = "RuinCapital", Size = Vector3.new(3.2, 1, 3.2), CFrame = cf * CFrame.new(0, 1.5 + h, 0), Color = c.RuinDark }, parent)
		end
	end
	if rng:NextNumber() < 0.5 then
		makeDecor({ Name = "RuinLintel", Size = Vector3.new(15, 1.6, 3), CFrame = yaw * CFrame.new(0, 14, 0), Color = c.Ruin }, parent)
		makeDecor({ Name = "Glyph", Size = Vector3.new(1.4, 1, 0.2), CFrame = yaw * CFrame.new(0, 14, 1.6), Color = c.Glyph, Material = Enum.Material.Neon }, parent)
	else
		local wall = yaw * CFrame.new(0, 0, 6)
		makeDecor({ Name = "RuinWall", Size = Vector3.new(10, 5, 1.6), CFrame = wall * CFrame.new(0, 2.5, 0), Color = c.Ruin }, parent)
		makeDecor({ Name = "RuinWall", Size = Vector3.new(5, 2.5, 1.6), CFrame = wall * CFrame.new(-2.5, 6.25, 0), Color = c.RuinDark }, parent)
		makeDecor({ Name = "Glyph", Size = Vector3.new(1.4, 1.4, 0.2), CFrame = wall * CFrame.new(1.5, 2.8, -0.9), Color = c.Glyph, Material = Enum.Material.Neon }, parent)
	end
end

local function palm(pos: Vector3, rng: Random, parent: Instance)
	local c = Desert.Colors
	local h = rng:NextNumber(9, 13)
	local lean = CFrame.new(pos) * CFrame.Angles(math.rad(rng:NextNumber(-8, 8)), rng:NextNumber(0, math.pi), math.rad(rng:NextNumber(-8, 8)))
	makeDecor({ Name = "PalmTrunk", Size = Vector3.new(1.6, h, 1.6), CFrame = lean * CFrame.new(0, h / 2, 0), Color = c.PalmTrunk }, parent)
	local leaf = pick(c.PalmLeaves, rng)
	for i = 0, 3 do
		makeDecor({ Name = "PalmLeaf", Size = Vector3.new(7, 0.6, 2.2), CFrame = lean * CFrame.new(0, h + 0.2, 0) * CFrame.Angles(0, i * math.pi / 2, math.rad(-15)) * CFrame.new(3.2, 0, 0), Color = leaf, Studs = true }, parent)
	end
end

-- Petite oasis : mare, herbe, deux palmiers (végétation occasionnelle, touche fantastique).
local function oasis(pos: Vector3, rng: Random, parent: Instance)
	local c = Desert.Colors
	makeDecor({ Name = "OasisGrass", Size = Vector3.new(22, 0.2, 18), CFrame = CFrame.new(pos + Vector3.new(0, 0.1, 0)), Color = Forest.Colors.GroundNear, Studs = true }, parent)
	makeDecor({ Name = "OasisWater", Size = Vector3.new(12, 0.3, 9), CFrame = CFrame.new(pos + Vector3.new(0, 0.15, 0)), Color = c.Water, Material = Enum.Material.Glass }, parent)
	palm(pos + Vector3.new(-7, 0, 5), rng, parent)
	palm(pos + Vector3.new(7, 0, -5), rng, parent)
end

-- Plaque plate posée sur le sol (sable sur la forêt, herbe sur le désert) pour la transition.
local function patch(x: number, z: number, w: number, l: number, color: Color3, parent: Instance)
	makeDecor({ Name = "GroundPatch", Size = Vector3.new(w, 0.1, l), CFrame = CFrame.new(x, 0.03, z), Color = color, Studs = true }, parent)
end

type Palette = { Dirt: { Color3 }, Cap: { Color3 }, Heights: { number }, Deco: string }

local PALETTES = {
	ForestHills = { Dirt = Forest.Colors.BackDirt, Cap = Forest.Colors.BackGrass, Heights = Forest.Backdrop.NearHeights, Deco = "tree" },
	Dunes = { Dirt = Desert.Colors.BackSand, Cap = Desert.Colors.BackSandCap, Heights = Desert.Backdrop.NearHeights, Deco = "cactus" },
	Canyon = { Dirt = Desert.Colors.BackStone, Cap = Desert.Colors.BackStoneCap, Heights = Desert.Backdrop.FarHeights, Deco = "formation" },
	ForestFar = { Dirt = Forest.Colors.BackDirt, Cap = Forest.Colors.BackGrass, Heights = Forest.Backdrop.FarHeights, Deco = "tree" },
}

-- Rangée de terrasses jointives sur la longueur du segment ; `paletteAt(u)` choisit le style selon
-- la progression u (0 = début du segment, 1 = fin) : utilisé par la transition.
local function backRow(side: number, off: number, inner: { number }, depth: { number }, length: { number }, paletteAt: (number) -> Palette, rng: Random, parent: Instance)
	local L = RunConfig.segmentLength()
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
		Common.terrace(side, x0, dep, z, len, h, Desert.Backdrop.Bottom, palette.Dirt[shade], palette.Dirt[3 - shade], pick(palette.Cap, rng), parent)
		if rng:NextNumber() < Desert.Backdrop.DecorChance then
			local p = Vector3.new(side * (x0 + dep * rng:NextNumber(0.3, 0.7)), h, z - len / 2 + rng:NextNumber(-len / 4, len / 4))
			if palette.Deco == "tree" then
				Forest.tree(p, if rng:NextNumber() < 0.5 then "tall" else "round", rng, parent)
			elseif palette.Deco == "cactus" then
				cactus(p, rng, parent)
			else
				formation(p, rng, parent)
			end
		end
		z -= len
	end
end

-- Désert « plein » sur la portion [u0, u1] du segment (0 = début, 1 = fin), d'un côté.
local function desertSide(side: number, u0: number, u1: number, variant: number, rng: Random, parent: Instance)
	local L = RunConfig.segmentLength()
	local edge = RunConfig.trackHalfWidth()
	local off = edge - 15
	local nearOff = off + RunConfig.GuardianClearance
	local z0, z1 = -u0 * L, -u1 * L
	local function zIn(margin: number): number
		return rng:NextNumber(z1 + margin, z0 - margin)
	end
	local span = (u1 - u0)
	-- Rangée proche : cactus (pas de grands arbres à moins de ±31 studs : couloir du futur gardien).
	local z = z0 - rng:NextNumber(4, 18)
	while z > z1 + 6 do
		cactus(Vector3.new(side * (nearOff + rng:NextNumber(22, 30)), 0, z), rng, parent)
		z -= rng:NextNumber(26, 40)
	end
	-- Rangée lointaine : formations rocheuses, ruines une variante sur deux.
	z = z0 - rng:NextNumber(10, 30)
	while z > z1 + 10 do
		if variant % 2 == 0 and rng:NextNumber() < 0.45 then
			ruins(Vector3.new(side * (off + rng:NextNumber(52, 74)), 0, z), rng, parent)
		else
			formation(Vector3.new(side * (off + rng:NextNumber(50, 78)), 0, z), rng, parent)
		end
		z -= rng:NextNumber(45, 70)
	end
	for _ = 1, math.max(1, math.floor(3 * span + 0.5)) do
		dune(Vector3.new(side * (off + rng:NextNumber(58, 82)), 0, zIn(15)), rng, parent)
	end
	for _ = 1, math.max(1, math.floor(4 * span + 0.5)) do
		dryBush(Vector3.new(side * (off + rng:NextNumber(19, 40)), 0, zIn(5)), rng, parent)
	end
	for _ = 1, math.max(1, math.floor(3 * span + 0.5)) do
		desertRock(Vector3.new(side * (off + rng:NextNumber(20, 42)), 0, zIn(5)), rng, parent)
	end
	if rng:NextNumber() < 0.6 * span then
		crystal(Vector3.new(side * (off + rng:NextNumber(30, 44)), 0, zIn(10)), rng, parent)
	end
end

local function backdrop(side: number, near: (number) -> Palette, far: (number) -> Palette, rng: Random, parent: Instance)
	local off = RunConfig.trackHalfWidth() - 15
	local b = Desert.Backdrop
	backRow(side, off, b.NearInner, b.NearDepth, b.NearLength, near, rng, parent)
	backRow(side, off, b.FarInner, b.FarDepth, b.FarLength, far, rng, parent)
end

local function constant(p: Palette): (number) -> Palette
	return function(_u: number): Palette
		return p
	end
end

-- Transition 1 (variante 7), posée sur le sol de la FORÊT : de la forêt (début) au sable (fin).
local function transitionOut(rng: Random, back: Random, model: Model)
	local L = RunConfig.segmentLength()
	local edge = RunConfig.trackHalfWidth()
	local off = edge - 15
	local half = edge + 1
	for _, side in { -1, 1 } do
		-- Arbres de moins en moins nombreux.
		local z = -rng:NextNumber(4, 18)
		while z > -L + 6 do
			local u = -z / L
			local x = side * (off + RunConfig.GuardianClearance + rng:NextNumber(22, 30))
			if rng:NextNumber() < 1 - u * 0.9 then
				Forest.tree(Vector3.new(x, 0, z), if rng:NextNumber() < 0.35 then "tall" else "round", rng, model)
			elseif u > 0.45 then
				cactus(Vector3.new(x, 0, z), rng, model)
			end
			z -= rng:NextNumber(24, 34)
		end
		z = -rng:NextNumber(10, 30)
		while z > -L + 10 do
			if rng:NextNumber() < 1 - -z / L then
				Forest.tree(Vector3.new(side * (off + rng:NextNumber(46, 78)), 0, z), "round", rng, model)
			end
			z -= rng:NextNumber(36, 50)
		end
		-- Le sable gagne : plaques de plus en plus grandes, puis sol entièrement couvert.
		z = -8
		while z > -L do
			local u = -z / L
			if u > 0.8 then
				patch(side * (half + 42), z - 6, 84, 13, Desert.Colors.GroundNear, model)
				z -= 12
			else
				for _ = 1, 2 do
					local w = 6 + u * 40
					patch(side * (half + rng:NextNumber(w / 2, 84 - w / 2)), z, w, 8 + u * 16, pick(Desert.Colors.Sand, rng), model)
				end
				z -= rng:NextNumber(14, 20)
			end
		end
		-- Premiers éléments du désert dans la seconde moitié.
		for _ = 1, 3 do
			local zz = -rng:NextNumber(L * 0.45, L - 8)
			if rng:NextNumber() < 0.5 then
				desertRock(Vector3.new(side * (off + rng:NextNumber(20, 42)), 0, zz), rng, model)
			else
				dryBush(Vector3.new(side * (off + rng:NextNumber(19, 40)), 0, zz), rng, model)
			end
		end
		dune(Vector3.new(side * (off + rng:NextNumber(58, 82)), 0, -rng:NextNumber(L * 0.7, L - 20)), rng, model)
		backdrop(side, function(u)
			return if u < 0.5 then PALETTES.ForestHills else PALETTES.Dunes
		end, function(u)
			return if u < 0.6 then PALETTES.ForestFar else PALETTES.Canyon
		end, back, model)
	end
end

-- Transition 2 (variante 8), posée sur le sol du DÉSERT : derniers restes de forêt au début.
local function transitionIn(rng: Random, back: Random, model: Model)
	local L = RunConfig.segmentLength()
	local edge = RunConfig.trackHalfWidth()
	local off = edge - 15
	local half = edge + 1
	for _, side in { -1, 1 } do
		-- Herbe : sol couvert au début (raccord avec la fin de la forêt), puis plaques qui s'amenuisent.
		local z = 0
		while z > -L * 0.55 do
			local u = -z / L
			if u < 0.12 then
				patch(side * (half + 42), z - 6, 84, 13, Forest.Colors.GroundNear, model)
				z -= 12
			else
				local w = math.max(4, 40 - u * 70)
				patch(side * (half + rng:NextNumber(w / 2, 84 - w / 2)), z, w, math.max(5, 20 - u * 25), Forest.Colors.GroundFar, model)
				z -= rng:NextNumber(14, 22)
			end
		end
		-- Quelques derniers arbres, isolés.
		for _ = 1, 2 do
			Forest.tree(Vector3.new(side * (off + rng:NextNumber(50, 78)), 0, -rng:NextNumber(10, L * 0.4)), "round", rng, model)
		end
		desertSide(side, 0.25, 1, 1, rng, model)
		backdrop(side, function(u)
			return if u < 0.2 then PALETTES.ForestHills else PALETTES.Dunes
		end, constant(PALETTES.Canyon), back, model)
	end
end

function Desert.buildDecor(variant: number): Model
	local L = RunConfig.segmentLength()
	local rng = Random.new(8000 + variant)
	local back = Random.new(9100 + variant)
	local model = Instance.new("Model")
	model.Name = "Decor" .. variant
	if variant == Desert.DecorVariants + 1 then
		transitionOut(rng, back, model)
	elseif variant == Desert.DecorVariants + 2 then
		transitionIn(rng, back, model)
	else
		for _, side in { -1, 1 } do
			desertSide(side, 0, 1, variant, rng, model)
			backdrop(side, constant(PALETTES.Dunes), constant(PALETTES.Canyon), back, model)
		end
		-- Oasis occasionnelle (variante 4), d'un seul côté.
		if variant == 4 then
			local off = RunConfig.trackHalfWidth() - 15
			oasis(Vector3.new(off + rng:NextNumber(48, 62), 0, -rng:NextNumber(L * 0.3, L * 0.7)), rng, model)
		end
	end
	return finish(model, CFrame.new(0, 0, -L / 2))
end

return Desert
