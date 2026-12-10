--!strict
-- Biome 9 : Ruines dégelées (IMP-132, PR-006). Même structure que Biomes/IceKingdom.luau.
--   * de 8 000 à 9 000 m ;
--   * transition depuis le royaume de glace de 7 900 à 8 100 m (variantes 7 et 8) ;
--   * cité oubliée en plein soleil : tours évasées vers le haut, anneaux de pierre, temples ; une partie tient encore
--     debout, le reste s'est effondré ; un peu d'herbe entre les pierres ;
--   * presque plus de glace (seulement au début), aucune magie ni bloc lumineux, sauf les alertes des obstacles ;
--   * pavés bruns, obstacles en pierre claire ;
--   * obstacles : mêmes mécanismes que le royaume de glace, avec leurs modèles et leurs configurations ;
--   * bifurcation de 8 650 à 8 900 m ; difficulté et vitesse : Difficulty.luau.
-- Modèles : art/blender/thawed_ruins_props.py (version 2 et effets : IMP-154). Effets sans magie : poussière, pierres qui
-- s'effritent, eau de fonte, reflets du soleil sur le bronze.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(script.Parent.Parent.RunConfig)
local Common = require(script.Parent.Common)
local IceKingdom = require(script.Parent.IceKingdom)
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)
local VfxPresets = require(script.Parent.Parent.VfxPresets)
local Props: { [string]: VoxelModel.VoxelData } = require(script.Parent.ThawedRuinsProps) :: any

local makeDecor = PartUtil.makeDecor
local propParts = VfxPresets.propParts
local largest = VfxPresets.largest
local vfx = VfxPresets.attach
local byColor = VfxPresets.byColor
local extreme = VfxPresets.extreme

-- Couleurs des props (thawed_ruins_props.py) : eau de fonte, bronze vert-de-gris, bronze, glace, fond sombre, pierre.
local WATER, PATINA, BRONZE, ICE, DARK, STONED = "6e9c92", "6fae98", "a8743a", "bfe0ec", "3a2c22", "9c917e"

local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon

local ThawedRuins = {}

ThawedRuins.Id = "ThawedRuins"
ThawedRuins.DisplayName = "Ruines dégelées"
ThawedRuins.LengthMeters = 1500 -- +500 m toutes les 5 zones (décision du propriétaire du 2026-12-10, IMP-161)

ThawedRuins.Colors = {
	-- Socle (Common.buildShell) : avenue pavée brune entre des bas-côtés de terre claire.
	Lane = rgb(128, 98, 74),
	LaneCenter = rgb(142, 110, 84),
	Divider = rgb(214, 184, 138),
	Curb = rgb(222, 212, 190),
	GroundNear = rgb(190, 160, 116),
	GroundFar = rgb(168, 146, 102),
	Cliff = rgb(92, 72, 56),
	Stone = rgb(200, 190, 168),
	StoneLight = rgb(228, 220, 200),
	StoneDark = rgb(156, 145, 126),
	Ochre = rgb(208, 145, 60),
	Rust = rgb(158, 84, 48),
	Deep = rgb(50, 38, 30),
	Green = rgb(110, 154, 60),
	Water = rgb(110, 156, 146),
	Ice = rgb(191, 224, 236),
	Warning = rgb(255, 170, 40),
}

ThawedRuins.Ambience = {
	Tint = rgb(255, 246, 228), -- plein soleil
	Storm = 0,
}

-- Anciens quartiers en terrasses, puis collines et mesas portant la ville haute.
ThawedRuins.Backdrop = {
	NearInner = { 88, 94 },
	NearDepth = { 26, 34 },
	NearLength = { 34, 56 },
	FarInner = { 126, 140 },
	FarDepth = { 44, 60 },
	FarLength = { 50, 80 },
	Bottom = -30,
	DecorChance = 0.75,
}

---------------------------------------------------------------------------
-- Obstacles (mêmes mécanismes et mêmes dimensions que IceKingdom.luau)
---------------------------------------------------------------------------

export type ObstacleType = IceKingdom.ObstacleType

ThawedRuins.ObstacleTypes = {
	BrokenColumn = { Kind = "Wall", Height = 9, Depth = 6 } :: ObstacleType,
	ForgottenStatue = { Kind = "Wall", Height = 15, Depth = 4 } :: ObstacleType,
	FlaredStele = { Kind = "Wall", Height = 12, Depth = 5 } :: ObstacleType, -- tourelle évasée
	MeltGutter = { Kind = "Low", Height = 1, Depth = 5 } :: ObstacleType, -- caniveau d'eau de fonte
	FallenColumn = { Kind = "Low", Height = 2.4, Depth = 4 } :: ObstacleType, -- colonne couchée
	CrackedPaving = { Kind = "Low", Height = 1, Depth = 8, Erupt = true } :: ObstacleType, -- pavés qui cèdent
	BrokenLintel = { Kind = "High", Bottom = 3.6, Depth = 5 } :: ObstacleType, -- portique bas
	SunkenStreet = { Kind = "Wall", Height = 1, Depth = 30 } :: ObstacleType, -- rue effondrée, de part et d'autre d'un passage
	FallingKeystone = { Kind = "Wall", Height = 7, Depth = 6, Fall = true } :: ObstacleType, -- chapiteau qui tombe
	RollingSphere = { Kind = "Wall", Height = 7, Depth = 7, RollShift = 36, RollSpeed = 15 } :: ObstacleType, -- sphère gravée
	StonePiston = { Kind = "Wall", Height = 10, Depth = 5, Erupt = true } :: ObstacleType, -- ancien piège : pilier qui sort du sol
}

ThawedRuins.PrepDistance = IceKingdom.PrepDistance
ThawedRuins.EruptDistance = IceKingdom.EruptDistance
ThawedRuins.Fall = IceKingdom.Fall

ThawedRuins.CodeTypes = {
	J = { "MeltGutter", "FallenColumn", "CrackedPaving" },
	S = { "BrokenLintel" },
	W = { "BrokenColumn", "ForgottenStatue", "FlaredStele" },
	V = { "SunkenStreet" },
	F = { "FallingKeystone" },
	R = { "RollingSphere" },
	G = { "StonePiston" },
}

ThawedRuins.SingleLaneTypes = { BrokenColumn = true, ForgottenStatue = true, FlaredStele = true, FallingKeystone = true, RollingSphere = true, StonePiston = true }

ThawedRuins.Fork = {
	StartMeters = 650,
	EndMeters = 900,
	Offset = 40,
	Ramp = 150,
}

-- Configurations sur 5 voies, Z = début de rangée (studs). Jouabilité vérifiée au chargement (ObstacleGenerator).
ThawedRuins.Patterns = {
	-- Niveau 1
	{ Name = "ColonneCouchee", Difficulty = 1, Rows = { { Z = 0, Lanes = { "J", "J", "J", "J", "J" } } } },
	{ Name = "PortiqueOublie", Difficulty = 1, Rows = { { Z = 0, Lanes = { "S", "S", "S", "S", "S" } } } },
	{ Name = "RueBarree", Difficulty = 1, Rows = { { Z = 0, Lanes = { "W", "W", "W", "W", "." } } } },
	{ Name = "DeuxFacades", Difficulty = 1, Rows = { { Z = 0, Lanes = { ".", ".", "W", "W", "W" } }, { Z = 45, Lanes = { "W", "W", ".", "W", "." } } } },
	{ Name = "RueEffondree", Difficulty = 1, Rows = { { Z = 0, Lanes = { "V", ".", ".", "V", "V" } } } },
	-- Niveau 2
	{ Name = "PassageDuMilieu", Difficulty = 2, Rows = { { Z = 0, Lanes = { "V", "V", ".", "V", "V" } } } },
	{ Name = "AncienMarche", Difficulty = 2, Rows = { { Z = 0, Lanes = { "J", "W", "J", "W", "J" } }, { Z = 45, Lanes = { "S", ".", "S", ".", "S" } } } },
	{ Name = "VieuxPieges", Difficulty = 2, Rows = { { Z = 0, Lanes = { "G", ".", "G", ".", "G" } }, { Z = 45, Lanes = { "S", "S", "S", "S", "S" } } } },
	{ Name = "ChapiteauxBranlants", Difficulty = 2, Rows = { { Z = 0, Lanes = { "F", ".", "F", ".", "F" } }, { Z = 45, Lanes = { "F", "F", ".", "F", "F" } } } },
	{ Name = "SpheresGravees", Difficulty = 2, Rows = { { Z = 0, Lanes = { "W", ".", "W", ".", "W" } }, { Z = 45, Lanes = { "R", ".", ".", ".", "R" } } } },
	{ Name = "RuelleEtroite", Difficulty = 2, Rows = { { Z = 0, Lanes = { "W", "W", "W", "W", "." } }, { Z = 48, Lanes = { "J", "J", "J", "J", "J" } } } },
	-- Niveau 3
	{ Name = "QuartierEnglouti", Difficulty = 3, Rows = { { Z = 0, Lanes = { "V", "V", "V", ".", "V" } }, { Z = 60, Lanes = { ".", "F", ".", "F", "." } } } },
	{ Name = "GaleriesBasses", Difficulty = 3, Rows = { { Z = 0, Lanes = { "S", "W", "S", "W", "S" } }, { Z = 45, Lanes = { "J", "J", "J", "J", "J" } }, { Z = 90, Lanes = { "W", "W", "W", "W", "." } } } },
	{ Name = "DedaleDeRues", Difficulty = 3, Rows = { { Z = 0, Lanes = { "W", "W", "W", "W", "." } }, { Z = 45, Lanes = { "W", "W", ".", "W", "W" } }, { Z = 90, Lanes = { ".", "W", "W", "W", "W" } } } },
	{ Name = "SolPiege", Difficulty = 3, Rows = { { Z = 0, Lanes = { ".", "G", "G", "G", "G" } }, { Z = 45, Lanes = { "G", "G", ".", "G", "G" } }, { Z = 90, Lanes = { "S", "S", "S", "S", "S" } } } },
	{ Name = "JeuDesAnciens", Difficulty = 3, Rows = { { Z = 0, Lanes = { "S", "S", "S", "S", "S" } }, { Z = 45, Lanes = { "W", ".", "W", ".", "W" } }, { Z = 90, Lanes = { ".", "R", ".", "R", "." } } } },
	-- Niveau 4
	{ Name = "PlaceDisparue", Difficulty = 4, Rows = { { Z = 0, Lanes = { "V", "V", "V", ".", "V" } }, { Z = 60, Lanes = { "W", "J", "W", "J", "W" } }, { Z = 105, Lanes = { "W", ".", "W", "W", "W" } } } },
	{ Name = "AlleeDesStatues", Difficulty = 4, Rows = { { Z = 0, Lanes = { "W", "S", "W", "S", "W" } }, { Z = 45, Lanes = { ".", "G", ".", "G", "." } }, { Z = 90, Lanes = { "J", "W", "W", "W", "J" } }, { Z = 135, Lanes = { "F", ".", "F", ".", "F" } } } },
	{ Name = "VoutesQuiTombent", Difficulty = 4, Rows = { { Z = 0, Lanes = { "F", "F", "F", ".", "F" } }, { Z = 45, Lanes = { ".", "F", ".", "F", "." } }, { Z = 90, Lanes = { "J", "J", "J", "J", "J" } }, { Z = 135, Lanes = { ".", "W", "W", "W", "." } } } },
	{ Name = "MecaniqueAncienne", Difficulty = 4, Rows = { { Z = 0, Lanes = { "S", "S", "S", "S", "S" } }, { Z = 45, Lanes = { "J", "J", "J", "J", "J" } }, { Z = 90, Lanes = { "W", ".", "W", ".", "W" } }, { Z = 135, Lanes = { ".", "R", ".", "R", "." } } } },
	-- Niveau 5
	{ Name = "CiteEngloutie", Difficulty = 5, Rows = { { Z = 0, Lanes = { "V", ".", "V", "V", "V" } }, { Z = 60, Lanes = { "W", "G", ".", "G", "W" } }, { Z = 105, Lanes = { "V", "V", "V", "V", "." } } } },
	{ Name = "TempleInterdit", Difficulty = 5, Rows = { { Z = 0, Lanes = { "J", "W", "S", "W", "J" } }, { Z = 45, Lanes = { "W", "F", ".", "F", "W" } }, { Z = 90, Lanes = { "J", "W", "W", "W", "J" } }, { Z = 135, Lanes = { "F", ".", "R", ".", "F" } } } },
	{ Name = "ChuteDeLaCite", Difficulty = 5, Rows = { { Z = 0, Lanes = { "F", "J", "F", "J", "F" } }, { Z = 45, Lanes = { ".", "G", "W", "G", "." } }, { Z = 90, Lanes = { "W", "S", "W", "S", "W" } }, { Z = 135, Lanes = { "W", "F", ".", "F", "W" } } } },
}

ThawedRuins.DecorVariants = 6
-- Variantes de transition : 7 = dernier segment du royaume (la glace recule), 8 = premier segment des ruines.
ThawedRuins.TransitionSteps = 2

-- Repères par variante (mêmes règles que IceKingdom.Voxel : couloir de ±31 studs libre, rien sous 34 studs au-dessus).
ThawedRuins.Voxel = {
	ObstacleScale = 0.5,
	Landmarks = {
		[1] = { { Prop = "RuArch1", Z = 0.5 } },
		[2] = { { Prop = "RuTemple1", Z = 0.3, Side = 1, X = 52 }, { Prop = "RuHeart1", Z = 0.72, Side = -1, X = 46 } },
		[3] = { { Prop = "RuArch2", Z = 0.5 } },
		[4] = { { Prop = "RuHeart2", Z = 0.3, Side = 1, X = 46 }, { Prop = "RuTemple2", Z = 0.72, Side = -1, X = 52 } },
		[5] = { { Prop = "RuArch3", Z = 0.5 } },
		[6] = { { Prop = "RuTemple3", Z = 0.3, Side = -1, X = 52 }, { Prop = "RuHeart3", Z = 0.72, Side = 1, X = 46 } },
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
	assert(data, `ThawedRuins : prop voxel inconnu {name}`)
	return VoxelModel.build(data, scale, cframe, parent, { CanCollide = false, CastShadow = shadow })
end

-- Obstacle de type `typeName` couvrant `span` voies voisines. Repère : face avant en z = 0, vers -z.
-- Pièces animées par TrackGenerator : « Prep » et « Jet » (invisibles au repos), « Rock » (chute), « RollDust ».
function ThawedRuins.buildObstacle(typeName: string, span: number, rng: Random): Model
	local model = Instance.new("Model")
	model.Name = typeName
	local c = ThawedRuins.Colors
	local t = ThawedRuins.ObstacleTypes[typeName]
	assert(t, `ThawedRuins.buildObstacle : type inconnu {typeName}`)
	local width = span * RunConfig.LaneWidth - 1
	local d = t.Depth
	local scale = ThawedRuins.Voxel.ObstacleScale
	local v = rng:NextInteger(1, 3)

	if typeName == "SunkenStreet" then
		-- Trois tronçons courts à la suite : la courbure de l'horizon abaisse chaque pièce selon son centre.
		local len = (d - 1) / 3
		for k = 1, 3 do
			local piece = prop(`SunkenStreet{k}_{span}`, scale, CFrame.new(0, 0, -0.5 - (k - 0.5) * len), model)
			if k == 2 then
				vfx("CrumbleDust", partOf(piece, DARK), math.min(span, 3) * 0.4) -- poussière qui remonte de l'effondrement
			end
		end
		for _, z in { -0.4, -d + 0.4 } do
			obstaclePart({ Name = "Edge", Size = Vector3.new(width + 0.6, 1, 0.8), CFrame = CFrame.new(0, 0.5, z), Color = c.StoneLight }, model)
		end
		return finish(model, CFrame.new())
	elseif typeName == "FallingKeystone" then
		-- Cercle d'alerte orange toujours visible ; le chapiteau (« Rock ») tombe.
		local ring = 7.4
		for _, s in { -1, 1 } do
			obstaclePart({ Name = "Warning", Size = Vector3.new(ring, 0.25, 0.7), CFrame = CFrame.new(0, 0.12, -d / 2 + s * ring / 2), Color = c.Warning, Material = NEON }, model)
			obstaclePart({ Name = "Warning", Size = Vector3.new(0.7, 0.25, ring), CFrame = CFrame.new(s * ring / 2, 0.12, -d / 2), Color = c.Warning, Material = NEON }, model)
		end
		local rock = prop(`FallingKeystone{v}`, scale, CFrame.new(0, 0, -d / 2), model, true)
		rock.Name = "Rock"
		rock.WorldPivot = CFrame.new(0, (t.Height :: number) / 2, -d / 2)
		vfx("KeystoneDust", largest(propParts(rock, false))) -- traînée de poussière pendant la chute
		return finish(model, CFrame.new())
	end

	local wide = typeName == "MeltGutter" or typeName == "FallenColumn" or typeName == "CrackedPaving" or typeName == "BrokenLintel"
	local voxel = prop(if wide then `{typeName}{v}_{span}` else typeName .. v, scale, CFrame.new(0, 0, -d / 2), model, true)
	if typeName == "RollingSphere" then
		local dust = vfx("RuinRoll", largest(propParts(voxel, false)))
		if dust then
			dust.Name = "RollDust" -- allumé par TrackGenerator pendant qu'elle roule
			dust.Enabled = false
		end
		return finish(model, CFrame.new(0, (t.Height :: number) / 2, -d / 2)) -- pivot au centre de la sphère
	elseif typeName == "CrackedPaving" then
		-- « Prep » : les fissures s'ouvrent (orange d'alerte) ; « Jet » : les pavés cèdent sur le vide (à sauter).
		for i = 1, 3 do
			hidden({ Name = "Prep", Size = Vector3.new(width * 0.6, 0.26, 0.8), CFrame = CFrame.new(0, 1, -i * d / 4), Color = c.Warning, Material = NEON }, model)
		end
		local void = hidden({ Name = "Jet", Size = Vector3.new(width - 1, 0.5, d - 1.6), CFrame = CFrame.new(0, 1, -d / 2), Color = c.Deep }, model)
		local collapse = vfx("PavingCollapse", void, math.min(span, 3)) -- les pavés tombent dans le vide
		if collapse then
			collapse.Enabled = false
		end
		for _, z in { -0.5, -d + 0.5 } do
			hidden({ Name = "Jet", Size = Vector3.new(width, 1.4, 1), CFrame = CFrame.new(0, 0.7, z), Color = c.StoneLight }, model)
		end
	elseif typeName == "StonePiston" then
		-- « Prep » : la dalle se soulève (orange d'alerte) ; « Jet » : le pilier bloque la voie.
		hidden({ Name = "Prep", Size = Vector3.new(5, 0.6, 3), CFrame = CFrame.new(0, 1.2, -d / 2), Color = c.Warning, Material = NEON }, model)
		local h = t.Height :: number
		local pillar = hidden({ Name = "Jet", Size = Vector3.new(4.6, h - 3, 3), CFrame = CFrame.new(0, (h - 3) / 2, -d / 2), Color = c.Stone }, model)
		local burst = vfx("StoneBurst", pillar) -- éclats et poussière quand le pilier sort
		if burst then
			burst.Enabled = false
		end
		hidden({ Name = "Jet", Size = Vector3.new(5, 1.2, 3.4), CFrame = CFrame.new(0, h * 0.4, -d / 2), Color = c.Ochre }, model)
		hidden({ Name = "Jet", Size = Vector3.new(6.4, 3, 4.4), CFrame = CFrame.new(0, h - 1.5, -d / 2), Color = c.StoneLight }, model)
		hidden({ Name = "Jet", Size = Vector3.new(2, 1.6, 4.8), CFrame = CFrame.new(0, h - 1.5, -d / 2), Color = c.Rust }, model)
	elseif typeName == "MeltGutter" then
		vfx("MeltRipple", partOf(voxel, WATER), math.min(span, 3) * 0.4) -- ronds dans l'eau de fonte
	elseif not wide then -- colonnes, statues, stèles : quelques graviers tombent du haut brisé
		vfx("PebbleFall", extreme(propParts(voxel, false), true), 0.4)
	end
	return finish(model, CFrame.new())
end

function ThawedRuins.buildShell(): Model
	return Common.buildShell(ThawedRuins.Colors)
end

---------------------------------------------------------------------------
-- Décor
---------------------------------------------------------------------------

-- Plaque de terre sur les dalles de glace (transition).
local function earth(x: number, z: number, w: number, l: number, parent: Instance)
	makeDecor({ Name = "GroundPatch", Size = Vector3.new(w, 0.1, l), CFrame = CFrame.new(x, 0.03, z), Color = ThawedRuins.Colors.GroundNear, Studs = true }, parent)
end

-- Une des trois versions d'un prop, la façade tournée vers la piste.
local function place(base: string, min: number, max: number, pos: Vector3, rng: Random, parent: Instance, shadow: boolean?): Model
	local side = math.sign(pos.X)
	return prop(base .. rng:NextInteger(1, 3), rng:NextNumber(min, max), CFrame.lookAt(pos, pos - Vector3.new(side, 0, 0)), parent, shadow)
end

type Palette = typeof(IceKingdom.Palettes.Walls)

local PALETTES = {
	Terraces = { Dirt = { rgb(178, 164, 138), rgb(158, 144, 120) }, Cap = { rgb(206, 194, 168), rgb(176, 156, 112), rgb(134, 158, 84) }, Heights = { 14, 20, 26, 32 }, Deco = "ruin" } :: Palette,
	Mesas = { Dirt = { rgb(160, 122, 84), rgb(138, 104, 74) }, Cap = { rgb(186, 152, 104), rgb(146, 154, 88) }, Heights = { 46, 58, 72, 86 }, Deco = "city" } :: Palette,
}

-- Rangée jointive (même méthode que les autres biomes) ; arcades murées sur les terrasses proches.
local function backRow(side: number, inner: { number }, depth: { number }, length: { number }, paletteAt: (number) -> Palette, rng: Random, parent: Instance)
	local L = RunConfig.segmentLength()
	local off = RunConfig.trackHalfWidth() - 15
	local b = ThawedRuins.Backdrop
	local c = ThawedRuins.Colors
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
		local ruin = palette.Deco == "ruin"
		if ruin then
			local n = math.floor(len / 16)
			for i = 1, n do
				makeDecor({ Name = "Arcade", Size = Vector3.new(0.6, h * 0.5, 6), CFrame = CFrame.new(side * (x0 - 0.2), h * 0.25, z - (i - 0.5) * len / n), Color = c.Deep }, parent)
			end
			if n > 0 then
				makeDecor({ Name = "Frieze", Size = Vector3.new(0.8, 1.6, len - 4), CFrame = CFrame.new(side * (x0 - 0.3), h * 0.6, z - len / 2), Color = c.Ochre }, parent)
			end
		end
		-- Formes simples (RuFar) : 1 à 3 = tours, 4 à 6 = quartiers de la ville haute ; rien sur le royaume de glace (transition).
		if (ruin or palette.Deco == "city") and rng:NextNumber() < b.DecorChance then
			local p = Vector3.new(side * (x0 + dep * (if ruin then 0.5 else rng:NextNumber(0.25, 0.4))), h, z - len / 2)
			prop("RuFar" .. rng:NextInteger(1, 3) + (if ruin then 0 else 3), rng:NextNumber(0.9, 1.3), CFrame.lookAt(p, p - Vector3.new(side, 0, 0)), parent)
		end
		z -= len
	end
end

local function backdrop(side: number, near: (number) -> Palette, far: (number) -> Palette, rng: Random, parent: Instance)
	local b = ThawedRuins.Backdrop
	backRow(side, b.NearInner, b.NearDepth, b.NearLength, near, rng, parent)
	backRow(side, b.FarInner, b.FarDepth, b.FarLength, far, rng, parent)
end

local function terraces(_u: number): Palette
	return PALETTES.Terraces
end

local function mesas(_u: number): Palette
	return PALETTES.Mesas
end

-- Ancienne rue parallèle à l'avenue, au-delà du couloir du gardien : un tronçon par bande de courbure. Des dalles manquent,
-- des flaques de fonte et de l'herbe les remplacent.
local function street(side: number, u0: number, rng: Random, parent: Instance, free: (number, number) -> boolean)
	local c = ThawedRuins.Colors
	local strip = RunConfig.BendStrip
	local x = side * (RunConfig.trackHalfWidth() - 15 + 42)
	local count = math.floor(RunConfig.segmentLength() / strip)
	for i = math.floor(u0 * count), count - 1 do
		local z = -(i + 0.5) * strip
		if free(side, z) then
			for k = 0, 1 do
				local zk = z + (k - 0.5) * strip / 2
				local r = rng:NextNumber()
				if r < 0.75 then
					makeDecor({ Name = "Street", Size = Vector3.new(rng:NextNumber(9, 11), 0.5, strip / 2 - 0.8), CFrame = CFrame.new(x, 0.1, zk), Color = pick({ c.Stone, c.StoneDark }, rng), Studs = true }, parent)
				else
					makeDecor({ Name = "Street", Size = Vector3.new(rng:NextNumber(5, 8), 0.2, rng:NextNumber(6, 10)), CFrame = CFrame.new(x, 0.08, zk), Color = if r < 0.88 then c.Water else c.Green }, parent)
				end
			end
		end
	end
end

-- Cité sur la portion [u0, 1] du segment, d'un côté.
local function citySide(side: number, u0: number, rng: Random, parent: Instance, free: (number, number) -> boolean)
	local L = RunConfig.segmentLength()
	local off = RunConfig.trackHalfWidth() - 15
	-- Bord de l'avenue (hors du couloir de ±31) : petits vestiges et herbes.
	local z = -u0 * L - rng:NextNumber(6, 14)
	while z > -L + 6 do
		if free(side, z) then
			place(if rng:NextNumber() < 0.6 then "RuBit" else "RuGrass", 0.7, 0.95, Vector3.new(side * (off + rng:NextNumber(30, 32)), 0, z), rng, parent)
		end
		z -= rng:NextNumber(20, 32)
	end
	-- Derrière la rue : petits vestiges, puis maisons et tours.
	z = -u0 * L - rng:NextNumber(10, 30)
	while z > -L + 10 do
		if free(side, z) then
			place(if rng:NextNumber() < 0.5 then "RuBit" else "RuGrass", 1, 1.4, Vector3.new(side * (off + rng:NextNumber(52, 56)), 0, z), rng, parent)
		end
		z -= rng:NextNumber(30, 50)
	end
	z = -u0 * L - rng:NextNumber(12, 18)
	while z > -L + 13 do
		if free(side, z) then
			place(if rng:NextNumber() < 0.65 then "RuHouse" else "RuTower", 0.95, 1.2, Vector3.new(side * (off + rng:NextNumber(68, 73)), 0, z), rng, parent, true)
		end
		z -= rng:NextNumber(26, 32)
	end
end

-- Repères animés : graviers et poussière des parties brisées, eau de fonte qui goutte et coule de l'aqueduc,
-- reflets du soleil sur le bronze. Rien de magique.
local function animateLandmark(name: string, model: Model)
	local base, v = string.sub(name, 1, -2), string.sub(name, -1)
	local parts = propParts(model, false)
	vfx("BronzeGlint", partOf(model, PATINA) or partOf(model, BRONZE), 1.5)
	vfx("PebbleFall", extreme(byColor(parts, STONED), true), 1.5)
	if base == "RuArch" then
		vfx("CrumbleDust", extreme(parts, true), 0.6)
		if v == "2" then
			-- La chute : le bloc d'eau le plus à droite au-dessus du tablier ; le bassin : le plus bas.
			local water = byColor(parts, WATER)
			local spout: BasePart? = nil
			for _, p in water do
				if p.Position.Y > 30 and (not spout or p.Position.X > spout.Position.X) then
					spout = p
				end
			end
			vfx("AqueductFall", spout)
			vfx("AqueductSplash", extreme(water, false))
			vfx("MeltRipple", extreme(water, false), 1.5)
		else
			vfx("MeltDrip", extreme(byColor(parts, "557a30"), true), 1.5) -- l'eau de fonte suinte sous la mousse
		end
	elseif base == "RuHeart" then
		if v == "3" then
			vfx("MeltRipple", partOf(model, WATER), 1.5)
			vfx("MeltDrip", partOf(model, ICE), 2) -- le dernier bloc de glace fond
		else
			vfx("CrumbleDust", extreme(parts, true), 0.5)
		end
	elseif base == "RuTemple" and v == "2" then
		vfx("CrumbleDust", extreme(parts, true), 0.6)
	end
end

local function always(_side: number, _z: number): boolean
	return true
end

-- Variante 7, posée sur le sol du ROYAUME : la terre gagne la glace, les ruines remplacent la ville.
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
				IceKingdom.place("IkLamp", 0.7, 0.9, near, rng, model)
				IceKingdom.place("IkHouse", 0.9, 1, far, rng, model, true)
			else
				place("RuBit", 0.7, 0.9, near, rng, model)
				place(if rng:NextNumber() < 0.6 then "RuHouse" else "RuTower", 0.9, 1.1, far, rng, model, true)
			end
			z -= rng:NextNumber(28, 36)
		end
		z = -8
		while z > -L do
			local u = -z / L
			if u > 0.82 then
				earth(side * (half + 42), z - 6, 84, 13, model)
				z -= 12
			else
				for _ = 1, 2 do
					local w = 6 + u * 42
					earth(side * (half + rng:NextNumber(w / 2, 84 - w / 2)), z, w, 8 + u * 14, model)
				end
				z -= rng:NextNumber(14, 20)
			end
		end
		backdrop(side, function(u)
			return if u < 0.5 then IceKingdom.Palettes.Walls else PALETTES.Terraces
		end, function(u)
			return if u < 0.6 then IceKingdom.Palettes.Glaciers else PALETTES.Mesas
		end, back, model)
	end
end

-- Variante 8, premier segment des RUINES : derniers blocs de glace dans leurs flaques, de plus en plus petits.
local function transitionIn(rng: Random, back: Random, model: Model)
	local L = RunConfig.segmentLength()
	local off = RunConfig.trackHalfWidth() - 15
	local c = ThawedRuins.Colors
	for _, side in { -1, 1 } do
		for i = 1, 5 do
			local s = 7 - i
			local x, z = side * (off + rng:NextNumber(38, 54)), -i * 0.13 * L
			makeDecor({ Name = "Puddle", Size = Vector3.new(s * 2.4, 0.2, s * 2), CFrame = CFrame.new(x, 0.1, z), Color = c.Water }, model)
			local ice = makeDecor({ Name = "LastIce", Size = Vector3.new(s * 1.2, s, s), CFrame = CFrame.new(x, s * 0.4, z) * CFrame.Angles(0, rng:NextNumber(-0.6, 0.6), 0.08), Color = c.Ice }, model)
			vfx("MeltDrip", ice, s / 4) -- il fond au soleil
		end
		citySide(side, 0, rng, model, always)
		street(side, 0.7, rng, model, always)
		backdrop(side, terraces, mesas, back, model)
	end
end

function ThawedRuins.buildDecor(variant: number): Model
	local L = RunConfig.segmentLength()
	local rng = Random.new(34000 + variant)
	local back = Random.new(35100 + variant)
	local model = Instance.new("Model")
	model.Name = "Decor" .. variant
	local dv = ThawedRuins.DecorVariants
	if variant == dv + 1 then
		transitionOut(rng, back, model)
	elseif variant == dv + 2 then
		transitionIn(rng, back, model)
	else
		local vx = ThawedRuins.Voxel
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
			street(side, 0, rng, model, free)
			backdrop(side, terraces, mesas, back, model)
		end
	end
	return finish(model, CFrame.new(0, 0, -L / 2))
end

-- Bifurcation : muret et bornes intacts côté sûr, piliers brisés côté risqué, eau de fonte au fond du ravin.
-- `zone` : Fork.Zone (pas de require de Fork ici : il dépend de BiomeManager, qui charge ce module).
function ThawedRuins.decorateFork(model: Model, zone: any, index: number)
	local c = ThawedRuins.Colors
	local L = RunConfig.segmentLength()
	local strip = RunConfig.BendStrip
	local half = RunConfig.trackHalfWidth()
	local rng = Random.new(index * 71 + 5)
	for i = 0, math.floor(L / strip) - 1 do
		local a = index * L + (i + 0.5) * strip
		if a < zone.Start + zone.Def.Ramp or a > zone.End - zone.Def.Ramp then
			continue -- seulement sur la portion parallèle
		end
		local o = zone.Def.Offset
		local z = -(i + 0.5) * strip
		local xs = -(o + half + 2.6)
		makeDecor({ Name = "SafeWall", Size = Vector3.new(1.4, 2, strip), CFrame = CFrame.new(xs, 1, z), Color = c.StoneLight }, model)
		makeDecor({ Name = "SafeMarker", Size = Vector3.new(2, 4, 2), CFrame = CFrame.new(xs, 2, z), Color = c.Stone }, model)
		makeDecor({ Name = "SafeMarker", Size = Vector3.new(2.6, 1, 2.6), CFrame = CFrame.new(xs, 4.5, z), Color = c.Ochre }, model)
		for _ = 1, 2 do
			local h = rng:NextNumber(2.5, 6)
			local lean = CFrame.Angles(math.rad(rng:NextNumber(-25, 25)), 0, math.rad(rng:NextNumber(-25, 5)))
			makeDecor({ Name = "Shard", Size = Vector3.new(1.8, h, 1.8), CFrame = CFrame.new(o + half + rng:NextNumber(4, 6.5), h * 0.35, z + rng:NextNumber(-11, 11)) * lean, Color = pick({ c.Rust, c.StoneDark }, rng) }, model)
		end
		local w = 2 * (o - half) - 3
		makeDecor({ Name = "RavineWater", Size = Vector3.new(w, 0.6, strip + 0.4), CFrame = CFrame.new(0, -6.6, z), Color = c.Water }, model)
		makeDecor({ Name = "RavineRubble", Size = Vector3.new(rng:NextNumber(3, 6), 2.4, rng:NextNumber(4, 8)), CFrame = CFrame.new(rng:NextNumber(-w, w) * 0.35, -6, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0.15), Color = c.StoneDark }, model)
	end
end

-- Éléments repris par la transition vers la Jungle antique (IMP-134).
ThawedRuins.place = place
ThawedRuins.Palettes = PALETTES

return ThawedRuins
