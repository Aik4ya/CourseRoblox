--!strict
-- Biome 1 : forêt enchantée (IMP-008). Modèle de définition d'un biome : tout ce qui est propre
-- au biome (couleurs, décor, obstacles, configurations, difficulté) est ici. Un futur biome
-- (désert, volcan…) est un autre fichier de ce dossier avec les mêmes champs, enregistré dans
-- BiomeManager.
--
-- Repère local des constructions : y = 0 au niveau du sol du parcours, le parcours file vers -Z.
--   * Décor et socle : de z = 0 (début du segment) à z = -longueur ; pivot au centre du segment.
--   * Obstacle : face avant en z = 0, profondeur vers -Z, centré en x sur les voies couvertes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)
local RunConfig = require(script.Parent.Parent.RunConfig)
local VfxPresets = require(script.Parent.Parent.VfxPresets)
local Common = require(script.Parent.Common)
-- Props voxel de la forêt (IMP-034), générés par art/blender/forest_props.py.
local Props: { [string]: VoxelModel.VoxelData } = require(script.Parent.ForestProps) :: any


local rgb = Color3.fromRGB

local Forest = {}

Forest.Id = "Forest"
Forest.DisplayName = "Forêt enchantée"
Forest.LengthMeters = 1000

Forest.Colors = {
	Lane = rgb(232, 205, 150),
	LaneCenter = rgb(240, 216, 165),
	Divider = rgb(255, 246, 222),
	Curb = rgb(130, 90, 55),
	GroundNear = rgb(120, 210, 70),
	GroundFar = rgb(95, 190, 60),
	Cliff = rgb(125, 85, 55),
	Trunk = rgb(125, 85, 55),
	TrunkDark = rgb(95, 65, 45),
	Leaves = { rgb(90, 200, 60), rgb(60, 170, 70), rgb(130, 220, 80) },
	Magic = { rgb(255, 150, 200), rgb(170, 110, 230), rgb(80, 210, 190) },
	MushroomCaps = { rgb(230, 60, 60), rgb(70, 140, 240), rgb(160, 90, 220) },
	MushroomStem = rgb(245, 235, 210),
	Flowers = { rgb(255, 230, 80), rgb(255, 120, 170), rgb(150, 120, 255), rgb(255, 255, 255) },
	Rock = rgb(150, 150, 160),
	RockDark = rgb(115, 115, 128),
	Thorn = rgb(40, 120, 55),
	ThornSpike = rgb(200, 40, 60),
	Glow = rgb(120, 255, 240),
	Firefly = rgb(255, 240, 120),
	-- Collines d'arrière-plan (IMP-012) : mêmes tons que les collines en terrasses du hub.
	BackDirt = { rgb(150, 95, 55), rgb(125, 78, 45) },
	BackGrass = { rgb(90, 210, 40), rgb(115, 230, 55) },
}

-- Arrière-plan (IMP-012) : deux rangées de collines en terrasses derrière la forêt, de chaque côté,
-- pour que l'environnement ne s'arrête pas au bord du sol. x mesurés depuis le bord du décor à 3 voies.
Forest.Backdrop = {
	NearInner = { 86, 96 }, -- face intérieure de la rangée proche (derrière la rangée d'arbres lointaine)
	NearDepth = { 30, 45 },
	NearLength = { 36, 60 },
	NearHeights = { 14, 20, 26, 32 },
	FarInner = { 125, 140 }, -- rangée lointaine, plus haute : silhouette sur l'horizon
	FarDepth = { 40, 60 },
	FarLength = { 60, 95 },
	FarHeights = { 38, 46, 54 },
	Bottom = -20, -- même fond que le sol
	TreeChance = 0.5,
}

---------------------------------------------------------------------------
-- Obstacles
---------------------------------------------------------------------------
-- Kind : « Low » = à sauter (hauteur Height), « High » = à glisser dessous (bas à Bottom),
-- « Wall » = à éviter en changeant de voie. Les collisions sont logiques (données), pas physiques.

export type ObstacleType = {
	Kind: string,
	Height: number?,
	Bottom: number?,
	Depth: number,
}

Forest.ObstacleTypes = {
	Log = { Kind = "Low", Height = 3, Depth = 3 } :: ObstacleType, -- tronc couché
	Root = { Kind = "Low", Height = 2.5, Depth = 4 } :: ObstacleType, -- racines
	Branch = { Kind = "High", Bottom = 3.6, Depth = 2 } :: ObstacleType, -- branche basse
	Rock = { Kind = "Wall", Height = 8, Depth = 5 } :: ObstacleType, -- rocher
	Thorn = { Kind = "Wall", Height = 6, Depth = 5 } :: ObstacleType, -- buisson épineux
}

-- Code d'une case de configuration → types possibles. « . » = voie libre.
Forest.CodeTypes = {
	J = { "Log", "Root" },
	S = { "Branch" },
	W = { "Rock", "Thorn" },
}

-- Rochers et buissons épineux se placent voie par voie ; troncs, racines et branches couvrent
-- d'un seul tenant les voies voisines de même code.
Forest.SingleLaneTypes = { Rock = true, Thorn = true }

---------------------------------------------------------------------------
-- Configurations préconstruites sur 5 voies (IMP-011), de la voie 1 (gauche) à la voie 5
-- (droite). Z = début de rangée (studs). Toutes sont validées au chargement par
-- ObstacleGenerator (passage garanti, temps de déplacement suffisant, écarts suffisants).
---------------------------------------------------------------------------

Forest.Patterns = {
	-- Difficulté 1 (0-300 m) : une action simple, plusieurs passages
	{ Name = "RocherCentral", Difficulty = 1, Rows = { { Z = 0, Lanes = { ".", ".", "W", ".", "." } } } },
	{ Name = "DeuxRochers", Difficulty = 1, Rows = { { Z = 0, Lanes = { "W", ".", ".", ".", "W" } } } },
	{ Name = "RochersAlternes", Difficulty = 1, Rows = { { Z = 0, Lanes = { ".", "W", ".", "W", "." } } } },
	{ Name = "TroncCentral", Difficulty = 1, Rows = { { Z = 0, Lanes = { ".", "J", "J", "J", "." } } } },
	{ Name = "TroncLarge", Difficulty = 1, Rows = { { Z = 0, Lanes = { "J", "J", "J", "J", "J" } } } },
	{ Name = "BrancheBasse", Difficulty = 1, Rows = { { Z = 0, Lanes = { "S", "S", "S", "S", "S" } } } },
	{ Name = "PorteCentrale", Difficulty = 1, Rows = { { Z = 0, Lanes = { "W", "W", ".", "W", "W" } } } },
	{
		Name = "Slalom",
		Difficulty = 1,
		Rows = {
			{ Z = 0, Lanes = { "W", "W", ".", ".", "." } },
			{ Z = 70, Lanes = { ".", ".", ".", "W", "W" } },
		},
	},
	-- Difficulté 2 (dès 300 m) : deux actions ou un choix
	{ Name = "MurEtSaut", Difficulty = 2, Rows = { { Z = 0, Lanes = { "W", "W", "J", "W", "W" } } } },
	{ Name = "BrancheEtRochers", Difficulty = 2, Rows = { { Z = 0, Lanes = { "W", "S", "W", ".", "W" } } } },
	{
		Name = "PorteDecalee",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "W", ".", "W", "W", "W" } },
			{ Z = 55, Lanes = { "W", "W", "W", ".", "W" } },
		},
	},
	{
		Name = "Couloir",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "W", ".", ".", ".", "W" } },
			{ Z = 50, Lanes = { "W", "W", "J", "W", "W" } },
		},
	},
	{
		Name = "Entonnoir",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "W", ".", ".", ".", "W" } },
			{ Z = 45, Lanes = { "W", "W", ".", "W", "W" } },
		},
	},
	{
		Name = "SautPuisGlisse",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 50, Lanes = { "S", "S", "S", "S", "S" } },
		},
	},
	-- Difficulté 3 (dès 700 m) : enchaînements, passages éloignés (jusqu'à 4 voies)
	{
		Name = "Gauntlet",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "W", "W", "J", "W", "W" } },
			{ Z = 50, Lanes = { "S", "W", "W", "W", "." } },
			{ Z = 100, Lanes = { "W", ".", "J", "W", "W" } },
		},
	},
	{
		Name = "TripleAction",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 45, Lanes = { "W", "S", "W", "S", "W" } },
			{ Z = 90, Lanes = { ".", "W", "W", "W", "." } },
		},
	},
	{
		Name = "Zigzag",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { ".", "W", "W", "W", "W" } },
			{ Z = 60, Lanes = { "W", "W", "W", "W", "." } },
		},
	},
	{
		Name = "MursGeants",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "W", "W", "W", "W", "." } },
			{ Z = 60, Lanes = { ".", "W", "W", "W", "W" } },
			{ Z = 120, Lanes = { "W", "W", ".", "W", "W" } },
		},
	},
	{
		Name = "Labyrinthe",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { ".", "W", "W", "W", "." } },
			{ Z = 50, Lanes = { "W", "W", ".", "W", "W" } },
			{ Z = 100, Lanes = { "W", ".", "W", ".", "W" } },
			{ Z = 150, Lanes = { "J", "J", "J", "J", "J" } },
		},
	},
}

-- Difficulté et vitesse : Difficulty.luau (IMP-019), commun à toutes les zones.
Forest.DecorVariants = 6

-- Décor voxel (IMP-034). Échelles en studs par brique : obstacles 0,5 (dimensions exactes des ObstacleTypes),
-- décor 1 multiplié par un hasard. Budget : la courbure du monde déplace chaque bloc à chaque image.
Forest.Voxel = {
	ObstacleScale = 0.5,
	NearTreeScale = { 0.85, 1.15 }, -- plafonné : le feuillage des arbres proches reste hors du couloir du gardien (±31)
	FarTreeScale = { 0.9, 1.3 },
	-- Repères magiques, un par variante concernée (z en fraction de la longueur du segment) ; les arbres et
	-- petits éléments s'écartent de Clearance studs autour.
	Landmarks = {
		[2] = { Prop = "RootArch", Z = 0.5 }, -- arche de racines au-dessus des voies (lanternes à 29 studs ou plus : au-dessus du vol en Jetpack)
		[4] = { Prop = "PortalTree", Z = 0.4, Side = 1, X = 40 }, -- X depuis le bord du décor à 3 voies
		[6] = { Prop = "Ruins", Z = 0.6, Side = -1, X = 34 },
	},
	Clearance = 16,
}

---------------------------------------------------------------------------
-- Constructions
---------------------------------------------------------------------------

local function pick<T>(list: { T }, rng: Random): T
	return list[rng:NextInteger(1, #list)]
end

local function finish(model: Model, pivot: CFrame): Model
	model.WorldPivot = pivot
	return model
end

-- Prop voxel du décor, sans collision. `accent` remplace la couleur ACCENT des données (feuillage, chapeaux…).
local function prop(name: string, scale: number, cframe: CFrame, parent: Instance, accent: Color3?): Model
	local data = Props[name]
	assert(data, `Forest : prop voxel inconnu {name}`)
	return VoxelModel.build(data, scale, cframe, parent, { CanCollide = false, Accent = accent })
end

-- Effets vivants (IMP-036) : émetteurs de VfxPresets posés sur une pièce du prop (aucune pièce ajoutée, rien de
-- plus à courber). `glow` : parmi les blocs lumineux (sous-modèle Glow) ou parmi les blocs ordinaires.
local function propParts(model: Model, glow: boolean): { BasePart }
	local list = {}
	local holder = if glow then model:FindFirstChild("Glow") else model
	if holder then
		for _, child in holder:GetChildren() do
			if child:IsA("BasePart") then
				table.insert(list, child)
			end
		end
	end
	return list
end

local function largest(list: { BasePart }): BasePart?
	local best, volume = nil, -1
	for _, part in list do
		local v = part.Size.X * part.Size.Y * part.Size.Z
		if v > volume then
			best, volume = part, v
		end
	end
	return best
end

local function vfx(name: string, part: BasePart?, rateScale: number?)
	if part then
		local e = VfxPresets.emitter(name, part)
		e.Rate *= rateScale or 1
	end
end

-- Prop voxel de chaque obstacle (art/blender/forest_props.py) : mêmes dimensions que ObstacleTypes, à 2 briques
-- par stud. Troncs, racines et branches existent pour 1 à 5 voies ; rochers et ronces en deux variantes.
local function obstacleProp(typeName: string, span: number, rng: Random): string
	if typeName == "Log" then
		return "Log" .. span
	elseif typeName == "Root" then
		return "Roots" .. span
	elseif typeName == "Branch" then
		return "Branch" .. span
	elseif typeName == "Rock" then
		return "Boulder" .. rng:NextInteger(1, 2)
	elseif typeName == "Thorn" then
		return "Thorn" .. rng:NextInteger(1, 2)
	end
	error(`Forest.buildObstacle : type inconnu {typeName}`)
end

-- Obstacle de type `typeName` couvrant `span` voies voisines. Face avant en z = 0, profondeur vers -Z.
-- Ombres portées : elles aident à lire la position de l'obstacle. Collisions logiques (données), pas physiques.
function Forest.buildObstacle(typeName: string, span: number, rng: Random): Model
	local model = Instance.new("Model")
	model.Name = typeName
	local t = Forest.ObstacleTypes[typeName]
	local data = Props[obstacleProp(typeName, span, rng)]
	local voxel = VoxelModel.build(data, Forest.Voxel.ObstacleScale, CFrame.new(0, 0, -t.Depth / 2), model, { CanCollide = false, CastShadow = true })
	-- Obstacles vivants : feuilles qui tombent des branches, poussière des rochers, épines qui luisent.
	local main = largest(propParts(voxel, false))
	if typeName == "Branch" then
		vfx("BranchLeaf", main, span)
	elseif typeName == "Rock" then
		vfx("RockDust", main)
	elseif typeName == "Thorn" then
		vfx("ThornGlint", main)
	end
	return finish(model, CFrame.new())
end

-- Socle du segment : 5 voies, séparations, bordures en rondins, sol de forêt de chaque côté.
-- Construction commune à tous les biomes (Common.buildShell, IMP-014), avec les couleurs de la forêt.
-- Sol de forêt peint (IMP-038) : touffes, fleurs, trèfles et cailloux en Texture, aucune pièce de plus à courber.
local FLOOR_TEXTURE = "rbxassetid://123114754879894"
-- Motif aligné sur les bandes du sol (Common.buildShell) pour ne pas laisser de couture : 25 studs dans la longueur
-- (= RunConfig.BendStrip, une bande), largeur divisant celle de la bande (24 ou 60). Plus petit : invisible en course.
local FLOOR_TILE = { GroundNear = 24, GroundFar = 30 }

function Forest.buildShell(): Model
	local shell = Common.buildShell(Forest.Colors)
	for _, part in shell:GetDescendants() do
		if part:IsA("BasePart") and FLOOR_TILE[part.Name] then
			local texture = Instance.new("Texture")
			texture.Texture = FLOOR_TEXTURE
			texture.Face = Enum.NormalId.Top
			texture.StudsPerTileU = FLOOR_TILE[part.Name]
			texture.StudsPerTileV = RunConfig.BendStrip
			texture.Parent = part
		end
	end
	return shell
end

-- Arbre voxel. style : « round », « tall », « magic » (proches), « far » (rangée lointaine et collines, 3 blocs).
local TREES = {
	round = { "TreeRoundA", "TreeRoundB" },
	tall = { "TreeTall" },
	magic = { "TreeMagicPink", "TreeMagicPurple" },
	far = { "TreeFarA", "TreeFarB" },
}

local function tree(pos: Vector3, style: string, rng: Random, parent: Instance)
	local v = Forest.Voxel
	local range = if style == "far" then v.FarTreeScale else v.NearTreeScale
	local yaw = CFrame.Angles(0, rng:NextInteger(0, 3) * math.pi / 2, 0)
	local model = prop(pick(TREES[style] or TREES.round, rng), rng:NextNumber(range[1], range[2]), CFrame.new(pos) * yaw, parent)
	if style == "magic" then -- lucioles autour du feuillage, pétales qui tombent
		vfx("MagicFirefly", propParts(model, true)[1])
		vfx("PinkPetal", largest(propParts(model, false)))
	end
end

-- Arbres de la forêt réutilisés par le décor de transition vers le désert (IMP-014).
Forest.tree = tree

local function yawed(pos: Vector3, rng: Random): CFrame
	return CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
end

local function mushroom(pos: Vector3, rng: Random, parent: Instance)
	prop("Mushrooms", rng:NextNumber(0.8, 1.3), yawed(pos, rng), parent, pick(Forest.Colors.MushroomCaps, rng))
end

local function bush(pos: Vector3, rng: Random, parent: Instance)
	prop("Bush", rng:NextNumber(0.8, 1.2), yawed(pos, rng), parent, pick(Forest.Colors.Leaves, rng))
end

local function rock(pos: Vector3, rng: Random, parent: Instance)
	prop("Rock", rng:NextNumber(0.8, 1.4), yawed(pos, rng), parent)
end

local function flowers(pos: Vector3, rng: Random, parent: Instance)
	prop("Flowers", 1, yawed(pos, rng), parent, pick(Forest.Colors.Flowers, rng))
end

-- Souche moussue (IMP-038), à la place des racines plates le long de la bordure.
local function stump(pos: Vector3, rng: Random, parent: Instance)
	prop("Stump", rng:NextNumber(0.9, 1.2), yawed(pos, rng), parent)
end

local function crystal(pos: Vector3, rng: Random, parent: Instance)
	local model = prop("Crystal", rng:NextNumber(0.9, 1.3), yawed(pos, rng), parent)
	vfx("Glint", largest(propParts(model, true)))
end

-- Repères animés (IMP-036) : lanternes qui scintillent, portail qui tourbillonne, rune qui pulse.
local function animateLandmark(name: string, model: Model)
	local glow = propParts(model, true)
	if name == "RootArch" then
		for _, part in glow do
			vfx("LanternTwinkle", part)
		end
	elseif name == "PortalTree" then
		vfx("PortalSwirl", largest(glow))
		vfx("Glint", glow[1])
		vfx("PinkPetal", largest(propParts(model, false)), 2)
	elseif name == "Ruins" then
		vfx("RunePulse", glow[1])
		vfx("Glint", glow[1])
	end
end

-- Décor d'une variante (graine fixe par variante). Rien ne dépasse dans les voies : tout est
-- placé à partir du bord du parcours (même écart qu'avec 3 voies, décalé de `off`). Les arbres
-- proches sont écartés de GuardianClearance en plus : leur feuillage (≤ 10,4 studs de rayon) laisse un
-- couloir libre de ±31 studs pour le futur gardien (IMP-011).
-- Colline cubique d'arrière-plan (Common.terrace) avec, une fois sur deux, un arbre sur le dessus.
-- `x0` = face intérieure (côté piste), `side` = -1 / 1, z de `z0` à `z0 - length`.
local function backHill(side: number, x0: number, depth: number, z0: number, length: number, height: number, rng: Random, parent: Instance)
	local c = Forest.Colors
	local b = Forest.Backdrop
	local shade = rng:NextInteger(1, 2)
	Common.terrace(side, x0, depth, z0, length, height, b.Bottom, c.BackDirt[shade], c.BackDirt[3 - shade], pick(c.BackGrass, rng), parent)
	if rng:NextNumber() < b.TreeChance then
		local zc = z0 - length / 2
		tree(Vector3.new(side * (x0 + depth * rng:NextNumber(0.3, 0.7)), height, zc + rng:NextNumber(-length / 4, length / 4)), "far", rng, parent)
	end
end

-- Rangée de collines jointives sur toute la longueur du segment, hauteurs variées.
local function backRow(side: number, off: number, inner: { number }, depth: { number }, length: { number }, heights: { number }, rng: Random, parent: Instance)
	local L = RunConfig.segmentLength()
	local z = 0
	local previous = 0
	while z > -L do
		local len = math.min(rng:NextNumber(length[1], length[2]), z + L)
		local h = pick(heights, rng)
		if h == previous then -- deux collines voisines jamais à la même hauteur : silhouette en escalier
			h += 4
		end
		previous = h
		backHill(side, off + rng:NextNumber(inner[1], inner[2]), rng:NextNumber(depth[1], depth[2]), z, len, h, rng, parent)
		z -= len
	end
end

function Forest.buildDecor(variant: number): Model
	local L = RunConfig.segmentLength()
	local rng = Random.new(7000 + variant)
	local model = Instance.new("Model")
	model.Name = "Decor" .. variant
	local v = Forest.Voxel
	-- Les variantes paires sont plus « magiques » (clairières), les impaires plus denses en arbres.
	local magicChance = if variant % 2 == 0 then 0.35 else 0.15
	local mushroomCount = if variant % 3 == 0 then 2 else 1
	local edge = RunConfig.trackHalfWidth()
	local off = edge - 15 -- décalage depuis la largeur à 3 voies (15 studs de demi-largeur)
	local treeOff = off + RunConfig.GuardianClearance

	-- Repère magique de la variante : posé d'abord, le reste du décor s'en écarte (de son côté, ou des deux).
	local landmark = v.Landmarks[variant]
	local landmarkZ = landmark and -landmark.Z * L
	local function free(side: number, z: number): boolean
		if not landmark or (landmark.Side and landmark.Side ~= side) then
			return true
		end
		return math.abs(z - (landmarkZ :: number)) > v.Clearance
	end
	if landmark then
		if landmark.Side then
			local pos = Vector3.new(landmark.Side * (off + landmark.X), 0, landmarkZ)
			local m = prop(landmark.Prop, 1, CFrame.lookAt(pos, pos - Vector3.new(landmark.Side, 0, 0)), model) -- l'avant regarde la piste
			animateLandmark(landmark.Prop, m)
		else
			animateLandmark(landmark.Prop, prop(landmark.Prop, 1, CFrame.new(0, 0, landmarkZ), model))
		end
	end

	-- Petit élément à une profondeur au hasard, s'il ne tombe pas sur le repère. xMin laisse la plus grande
	-- taille du prop (hasard et rotation compris) hors de la bordure.
	local function scatter(side: number, xMin: number, xMax: number, margin: number, place: (Vector3, Random, Instance) -> ())
		local z = -rng:NextNumber(margin, L - margin)
		local x = side * (off + rng:NextNumber(xMin, xMax))
		if free(side, z) then
			place(Vector3.new(x, 0, z), rng, model)
		end
	end

	for _, side in { -1, 1 } do
		-- Rangée proche : arbres voxel plus espacés qu'avant (budget de blocs), feuillage hors du couloir du gardien.
		local z = -rng:NextNumber(4, 18)
		while z > -L + 6 do
			local style = if rng:NextNumber() < magicChance then "magic" elseif rng:NextNumber() < 0.35 then "tall" else "round"
			local x = side * (treeOff + rng:NextNumber(26, 32))
			if free(side, z) then
				tree(Vector3.new(x, 0, z), style, rng, model)
			end
			z -= rng:NextNumber(54, 70)
		end
		-- Rangée lointaine (silhouette de forêt), arbres à 3 blocs.
		z = -rng:NextNumber(10, 30)
		while z > -L + 10 do
			tree(Vector3.new(side * (off + rng:NextNumber(50, 78)), 0, z), "far", rng, model)
			z -= rng:NextNumber(60, 80)
		end
		for _ = 1, mushroomCount do
			scatter(side, 34, 44, 10, mushroom)
		end
		for _ = 1, 2 do
			scatter(side, 23, 40, 5, bush)
		end
		scatter(side, 26, 42, 5, rock)
		scatter(side, 22, 36, 5, flowers)
		scatter(side, 26, 40, 8, stump)
		scatter(side, 30, 44, 10, crystal)
	end
	-- Arrière-plan (IMP-012), avec son propre générateur.
	local back = Random.new(9000 + variant)
	local b = Forest.Backdrop
	for _, side in { -1, 1 } do
		backRow(side, off, b.NearInner, b.NearDepth, b.NearLength, b.NearHeights, back, model)
		backRow(side, off, b.FarInner, b.FarDepth, b.FarLength, b.FarHeights, back, model)
	end
	return finish(model, CFrame.new(0, 0, -L / 2))
end

return Forest
