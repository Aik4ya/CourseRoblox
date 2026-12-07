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
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)
local RunConfig = require(script.Parent.Parent.RunConfig)
local VfxPresets = require(script.Parent.Parent.VfxPresets)
local Common = require(script.Parent.Common)
local Forest = require(script.Parent.Forest)
-- Props voxel du désert (IMP-042), générés par art/blender/desert_props.py.
local Props: { [string]: VoxelModel.VoxelData } = require(script.Parent.DesertProps) :: any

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

-- Bifurcation du biome (IMP-016, validée par le propriétaire le 2026-12-06) : de 1 650 à 1 900 m
-- (650 à 900 m après le début du désert), deux pistes de 5 voies séparées par un ravin.
-- Le même stade sera repris au milieu du biome suivant (volcan : 2 650 à 2 900 m).
Desert.Fork = {
	StartMeters = 650,
	EndMeters = 900,
	Offset = 40, -- centres des pistes à ±40 studs : ravin de 28 studs entre les bordures
	Ramp = 150, -- diagonales de 50 m
	-- Difficulté des deux pistes : Difficulty.luau (sûre = zone, risquée = ≈ 5 zones plus loin).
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
	-- Niveau 4 — Expert (IMP-019) : surtout sur le chemin risqué des bifurcations
	{
		Name = "ForetDeCactus",
		Difficulty = 4,
		Rows = {
			{ Z = 0, Lanes = { "W", ".", "W", ".", "W" } },
			{ Z = 40, Lanes = { ".", "W", ".", "W", "." } },
			{ Z = 80, Lanes = { "W", ".", "W", ".", "W" } },
		},
	},
	{
		Name = "SautGlisseRoule",
		Difficulty = 4,
		Rows = {
			{ Z = 0, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 40, Lanes = { "S", "S", "S", "S", "S" } },
			{ Z = 80, Lanes = { ".", "R", ".", "R", "." } },
		},
	},
	{
		Name = "CouloirInfernal",
		Difficulty = 4,
		Rows = {
			{ Z = 0, Lanes = { "G", "W", ".", "W", "G" } },
			{ Z = 35, Lanes = { "W", ".", "W", ".", "W" } },
			{ Z = 70, Lanes = { ".", "W", "G", "W", "." } },
			{ Z = 105, Lanes = { "J", "J", "S", "J", "J" } },
		},
	},
}

-- Difficulté et vitesse : Difficulty.luau (IMP-019), commun à toutes les zones.
Desert.DecorVariants = 6
-- Variantes de transition, au-delà des variantes normales : 7 = dernier segment de la forêt
-- (sol de forêt, la forêt s'éclaircit, le sable gagne), 8 = premier segment du désert.
Desert.TransitionSteps = 2

-- Décor voxel (IMP-042), comme la forêt (IMP-034) : obstacles à 0,5 stud par brique (dimensions exactes des
-- ObstacleTypes), décor à 1 × hasard. Repères, un par variante concernée (z en fraction de la longueur du segment,
-- X depuis le bord du décor à 3 voies) ; les éléments du décor s'écartent de Clearance studs autour.
Desert.Voxel = {
	ObstacleScale = 0.5,
	Landmarks = {
		[1] = { Prop = "Obelisk", Z = 0.45, Side = 1, X = 40 },
		[2] = { Prop = "SandArch", Z = 0.5 }, -- au-dessus des voies, rien sous 28 studs (Jetpack)
		[4] = { Prop = "Oasis", Z = 0.5, Side = 1, X = 55 },
		[5] = { Prop = "Fossil", Z = 0.55, Side = -1, X = 40 }, -- 54 studs de long, le long de la piste
	},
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
	p.CastShadow = true
	return p
end

local function finish(model: Model, pivot: CFrame): Model
	model.WorldPivot = pivot
	return model
end

-- Prop voxel du décor, sans collision. `accent` remplace la couleur ACCENT des données (fleurs de cactus).
local function prop(name: string, scale: number, cframe: CFrame, parent: Instance, accent: Color3?): Model
	local data = Props[name]
	assert(data, `Desert : prop voxel inconnu {name}`)
	return VoxelModel.build(data, scale, cframe, parent, { CanCollide = false, Accent = accent })
end

-- Effets vivants (IMP-045), posés sur des pièces existantes des props : aucune pièce de plus à courber.
local propParts = VfxPresets.propParts
local largest = VfxPresets.largest
local vfx = VfxPresets.attach

-- Bloc d'une couleur donnée (palette du prop), ou le plus haut / le plus bas d'une liste.
local function byColor(list: { BasePart }, hex: string): { BasePart }
	local out = {}
	for _, part in list do
		if part.Color:ToHex() == hex then
			table.insert(out, part)
		end
	end
	return out
end

local function extreme(list: { BasePart }, top: boolean): BasePart?
	local best = nil
	for _, part in list do
		if not best or (top and part.Position.Y > best.Position.Y) or (not top and part.Position.Y < best.Position.Y) then
			best = part
		end
	end
	return best
end

local GLYPH, CRYSTAL, POOL = "50e6e6", "be78ff", "8c6232" -- couleurs de desert_props.py

-- Prop voxel de chaque obstacle (art/blender/desert_props.py), aux dimensions des ObstacleTypes. Colonnes, sables
-- mouvants et arches existent pour 1 à 5 voies ; cactus et rochers en deux variantes.
local function obstacleProp(typeName: string, span: number, rng: Random): string
	if typeName == "Cactus" then
		return "Cactus" .. rng:NextInteger(1, 2)
	elseif typeName == "Rock" then
		return "DesertBoulder" .. rng:NextInteger(1, 2)
	elseif typeName == "Column" then
		return "Column" .. span
	elseif typeName == "Quicksand" then
		return "Quicksand" .. span
	elseif typeName == "Arch" then
		return "SandArch" .. span
	elseif typeName == "Geyser" then
		return "GeyserVent"
	elseif typeName == "Boulder" then
		return "RollingBoulder"
	end
	error(`Desert.buildObstacle : type inconnu {typeName}`)
end

-- Obstacle de type `typeName` couvrant `span` voies voisines. Face avant en z = 0, profondeur vers -Z.
function Desert.buildObstacle(typeName: string, span: number, rng: Random): Model
	local model = Instance.new("Model")
	model.Name = typeName
	local c = Desert.Colors
	local t = Desert.ObstacleTypes[typeName]
	local d = t.Depth
	local voxel = VoxelModel.build(Props[obstacleProp(typeName, span, rng)], Desert.Voxel.ObstacleScale, CFrame.new(0, 0, -d / 2), model, { CanCollide = false, CastShadow = true })
	-- Obstacles vivants (IMP-045) : ils se repèrent aussi mieux de loin.
	local parts, glow = propParts(voxel, false), propParts(voxel, true)
	if typeName == "Cactus" then
		vfx("Glint", extreme(parts, true))
	elseif typeName == "Rock" then
		vfx("SandDust", largest(parts))
	elseif typeName == "Column" then
		vfx("RunePulse", glow[1])
	elseif typeName == "Quicksand" then
		vfx("QuicksandBubble", largest(byColor(parts, POOL)), span)
	elseif typeName == "Arch" then
		for _, part in glow do
			vfx("GlyphTwinkle", part)
		end
	elseif typeName == "Geyser" then
		vfx("VentPuff", largest(byColor(parts, POOL)))
	elseif typeName == "Boulder" then
		local dust = vfx("RollDust", largest(parts))
		if dust then
			dust.Enabled = false -- TrackGenerator l'allume pendant que le rocher roule
		end
	end
	if typeName == "Geyser" then
		-- Jet en pièces lisses, invisibles jusqu'à l'éruption (SegmentManager les trouve par leur nom « Jet »).
		local h = t.Height :: number
		for i, size in { Vector3.new(4.5, h * 0.6, 4.5), Vector3.new(3.4, h * 0.3, 3.4), Vector3.new(6.5, 1.6, 6.5) } do
			local y = if i == 1 then h * 0.3 elseif i == 2 then h * 0.75 else h * 0.95
			local jet = obstaclePart({ Name = "Jet", Size = size, CFrame = CFrame.new(0, y, -d / 2), Color = if i == 3 then c.GeyserSpray else c.Geyser }, model)
			jet.Transparency = 1
			jet.CastShadow = false
			if i == 3 then
				local spray = vfx("GeyserSpray", jet)
				if spray then
					spray.Enabled = false -- TrackGenerator l'allume avec le jet
				end
			end
		end
	elseif typeName == "Boulder" then
		-- Pivot au centre de la boule : le rocher tourne autour en roulant (SegmentManager).
		return finish(model, CFrame.new(0, (t.Height :: number) / 2, -d / 2))
	end
	return finish(model, CFrame.new())
end

-- Sol de sable peint (IMP-042) : vaguelettes, cailloux, coquillages, touffes sèches, pousses (Common.paintFloor).
Desert.FloorTexture = "rbxassetid://73459314479919" -- aussi sur les restes de sable du début du volcan (IMP-065)

function Desert.buildShell(): Model
	local shell = Common.buildShell(Desert.Colors)
	Common.paintFloor(shell, Desert.FloorTexture)
	return shell
end

---------------------------------------------------------------------------
-- Décor
---------------------------------------------------------------------------

local function yawed(pos: Vector3, rng: Random): CFrame
	return CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
end

-- Saguaro (6 fois sur 10) ou grappe de cactus tonneaux, fleurs de couleur au hasard.
local function cactus(pos: Vector3, rng: Random, parent: Instance)
	local flower = pick(Desert.Colors.CactusFlower, rng)
	if rng:NextNumber() < 0.6 then
		prop(if rng:NextNumber() < 0.5 then "SaguaroA" else "SaguaroB", rng:NextNumber(0.7, 1), yawed(pos, rng), parent, flower)
	else
		prop("Barrel", rng:NextNumber(0.9, 1.2), yawed(pos, rng), parent, flower)
	end
end

local function dryBush(pos: Vector3, rng: Random, parent: Instance)
	prop("DryBush", rng:NextNumber(0.8, 1.2), yawed(pos, rng), parent)
end

local function desertRock(pos: Vector3, rng: Random, parent: Instance)
	prop("DesertRock", rng:NextNumber(0.8, 1.6), yawed(pos, rng), parent)
end

local function crystal(pos: Vector3, rng: Random, parent: Instance)
	local model = prop("DesertCrystal", rng:NextNumber(0.9, 1.3), yawed(pos, rng), parent)
	vfx("Glint", largest(propParts(model, true)))
end

-- Détails au sol (IMP-042) : crâne et os blanchis, jarres d'argile.
local function bones(pos: Vector3, rng: Random, parent: Instance)
	prop("Bones", 1, yawed(pos, rng), parent)
end

local function pots(pos: Vector3, rng: Random, parent: Instance)
	prop("Pots", rng:NextNumber(0.9, 1.2), yawed(pos, rng), parent)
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

-- Formation rocheuse : cheminée de fée ou petite mesa à arche naturelle.
local function formation(pos: Vector3, rng: Random, parent: Instance)
	prop(if rng:NextNumber() < 0.5 then "FormationTower" else "FormationMesa", rng:NextNumber(1, 1.4), CFrame.new(pos) * CFrame.Angles(0, rng:NextInteger(0, 3) * math.pi / 2, 0), parent)
end

-- Ruines : colonnes, linteau à glyphe tourné vers la piste.
local function ruins(pos: Vector3, rng: Random, parent: Instance)
	local toTrack = Vector3.new(-math.sign(pos.X), 0, 0)
	local model = prop("DesertRuins", 1, CFrame.lookAt(pos, pos + toTrack) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0), parent)
	vfx("RunePulse", propParts(model, true)[1])
end

-- Repères animés (IMP-045) : glyphes qui scintillent et pulsent, cristaux violets entourés d'éclats, lucioles de l'oasis.
local function animateLandmark(name: string, model: Model)
	local glow = propParts(model, true)
	local glyphs, crystals = byColor(glow, GLYPH), byColor(glow, CRYSTAL)
	if name == "SandArch" then
		vfx("RunePulse", largest(glyphs)) -- médaillon
		vfx("CrystalMote", crystals[1])
		vfx("Glint", crystals[1])
		local pillar = {} -- glyphes des piliers (les plus grands après le médaillon), un émetteur chacun
		for _, part in glyphs do
			if part.Size.Y >= 5 then
				table.insert(pillar, part)
			end
		end
		for _, part in pillar do
			vfx("GlyphTwinkle", part)
		end
	elseif name == "Obelisk" then
		vfx("CrystalMote", largest(crystals))
		vfx("Glint", largest(crystals), 1.5)
		vfx("RunePulse", extreme(glyphs, false))
		vfx("GlyphTwinkle", extreme(glyphs, true))
	elseif name == "Fossil" then
		vfx("RunePulse", glyphs[1]) -- œil
		vfx("Glint", crystals[1])
		vfx("CrystalMote", crystals[1], 0.4)
	elseif name == "Oasis" then
		vfx("OasisFirefly", extreme(glyphs, true), 2)
		vfx("Glint", extreme(glyphs, false))
	end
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

-- Désert « plein » sur la portion [u0, u1] du segment (0 = début, 1 = fin), d'un côté. `free(side, z)` écarte le
-- décor du repère de la variante (aucun repère : tout est libre).
local function desertSide(side: number, u0: number, u1: number, variant: number, rng: Random, parent: Instance, free: ((number, number) -> boolean)?)
	local L = RunConfig.segmentLength()
	local edge = RunConfig.trackHalfWidth()
	local off = edge - 15
	local nearOff = off + RunConfig.GuardianClearance
	local z0, z1 = -u0 * L, -u1 * L
	local function at(xMin: number, xMax: number, margin: number, place: (Vector3, Random, Instance) -> ())
		local z = rng:NextNumber(z1 + margin, z0 - margin)
		local x = side * (off + rng:NextNumber(xMin, xMax))
		if not free or free(side, z) then
			place(Vector3.new(x, 0, z), rng, parent)
		end
	end
	local span = (u1 - u0)
	-- Rangée proche : cactus (pas de grands éléments à moins de ±31 studs : couloir du futur gardien).
	local z = z0 - rng:NextNumber(4, 18)
	while z > z1 + 6 do
		local x = side * (nearOff + rng:NextNumber(22, 30))
		if not free or free(side, z) then
			cactus(Vector3.new(x, 0, z), rng, parent)
		end
		z -= rng:NextNumber(26, 40)
	end
	-- Rangée lointaine : formations rocheuses, ruines une variante sur deux.
	z = z0 - rng:NextNumber(10, 30)
	while z > z1 + 10 do
		local ruin = variant % 2 == 0 and rng:NextNumber() < 0.45
		local x = side * (off + rng:NextNumber(if ruin then 52 else 50, if ruin then 74 else 78))
		if not free or free(side, z) then
			if ruin then
				ruins(Vector3.new(x, 0, z), rng, parent)
			else
				formation(Vector3.new(x, 0, z), rng, parent)
			end
		end
		z -= rng:NextNumber(45, 70)
	end
	for _ = 1, math.max(1, math.floor(3 * span + 0.5)) do
		at(58, 82, 15, dune)
	end
	for _ = 1, math.max(1, math.floor(4 * span + 0.5)) do
		at(19, 40, 5, dryBush)
	end
	for _ = 1, math.max(1, math.floor(3 * span + 0.5)) do
		at(20, 42, 5, desertRock)
	end
	if rng:NextNumber() < 0.6 * span then
		at(30, 44, 10, crystal)
	end
	at(22, 38, 5, bones)
	if rng:NextNumber() < 0.6 * span then
		at(24, 40, 8, pots)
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

-- Éléments de décor réutilisés par la transition vers le volcan (IMP-018) : exports seulement, le
-- désert lui-même n'en est pas modifié.
Desert.Props = {
	cactus = cactus,
	dryBush = dryBush,
	desertRock = desertRock,
	dune = dune,
	formation = formation,
}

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
		-- Repère de la variante : posé d'abord, le décor s'en écarte (de son côté, ou des deux).
		local v = Desert.Voxel
		local landmark = v.Landmarks[variant]
		local landmarkZ = landmark and -landmark.Z * L
		local free: ((number, number) -> boolean)? = nil
		if landmark then
			free = function(side: number, z: number): boolean
				return (landmark.Side and landmark.Side ~= side) or math.abs(z - (landmarkZ :: number)) > v.Clearance
			end
			if landmark.Side then
				local pos = Vector3.new(landmark.Side * (RunConfig.trackHalfWidth() - 15 + landmark.X), 0, landmarkZ)
				animateLandmark(landmark.Prop, prop(landmark.Prop, 1, CFrame.lookAt(pos, pos - Vector3.new(landmark.Side, 0, 0)), model)) -- l'avant regarde la piste
			else
				animateLandmark(landmark.Prop, prop(landmark.Prop, 1, CFrame.new(0, 0, landmarkZ), model))
			end
		end
		for _, side in { -1, 1 } do
			desertSide(side, 0, 1, variant, rng, model, free)
			backdrop(side, constant(PALETTES.Dunes), constant(PALETTES.Canyon), back, model)
		end
	end
	return finish(model, CFrame.new(0, 0, -L / 2))
end

return Desert
