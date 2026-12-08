--!strict
-- Biome 3 : terres volcaniques (IMP-018). Même structure que Biomes/Desert.luau. Validé par le
-- propriétaire le 2026-12-06 :
--   * même style que la forêt et le désert (blocs colorés, pas de contours ni de cel shading) ;
--   * transition depuis le désert de 1 900 à 2 100 m sur deux segments de décor dédiés
--     (variantes 7 et 8), même approche que forêt → désert ;
--   * obstacles fixes : rocher de basalte, pics d'obsidienne, colonne de basalte (murs), fissure et
--     coulée de lave (à sauter), surplomb rocheux (à glisser) ;
--   * obstacles animés, annoncés plusieurs secondes à l'avance : rocher de feu roulant, geyser de lave
--     (évent qui rougeoit puis jet), roche qui tombe (cercle rouge au sol), voie envahie par la lave ;
--   * difficulté et vitesse : Difficulty.luau (IMP-019) ;
--   * bifurcation de 2 650 à 2 900 m (Volcano.Fork).
-- Effets visuels (IMP-066) : obstacles vivants, repères animés, fumée en particules ; l'ambiance et la couleur des
-- effets du coureur sont dans RunVFX et VfxPresets.
-- Voxel (IMP-065, choix du propriétaire du 2026-12-07) : décor, obstacles et repères en props voxel
-- (art/blender/volcano_props.py -> VolcanoProps.luau), sol peint, limites de zone raccordées. Repères : une arche
-- et un crâne de dragon (« les 3 versions mélangées »), trois temples et trois petits volcans qui alternent.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)
local RunConfig = require(script.Parent.Parent.RunConfig)
local VfxPresets = require(script.Parent.Parent.VfxPresets)
local Common = require(script.Parent.Common)
local Desert = require(script.Parent.Desert)

local Props: { [string]: VoxelModel.VoxelData } = require(script.Parent.VolcanoProps) :: any

local makeDecor = PartUtil.makeDecor

local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon

local Volcano = {}

Volcano.Id = "Volcano"
Volcano.DisplayName = "Terres volcaniques"
Volcano.LengthMeters = 1000

Volcano.Colors = {
	-- Socle (Common.buildShell) : dalles de cendre claire (lisibilité des obstacles sombres).
	Lane = rgb(212, 186, 152),
	LaneCenter = rgb(222, 198, 166),
	Divider = rgb(240, 224, 200),
	Curb = rgb(112, 62, 48),
	GroundNear = rgb(122, 86, 70), -- terre volcanique brun-rouge
	GroundFar = rgb(104, 72, 60),
	Cliff = rgb(84, 52, 44),
	Basalt = { rgb(58, 52, 56), rgb(72, 64, 68), rgb(48, 42, 46) },
	BasaltRed = { rgb(120, 56, 44), rgb(98, 46, 38) },
	Obsidian = { rgb(40, 30, 50), rgb(58, 40, 72) },
	Ash = { rgb(150, 138, 134), rgb(128, 118, 116) },
	Lava = rgb(255, 120, 30),
	LavaHot = rgb(255, 200, 60),
	LavaDark = rgb(200, 60, 20),
	Ember = rgb(255, 90, 40),
	Smoke = { rgb(90, 86, 88), rgb(120, 114, 114), rgb(70, 66, 70) },
	Warning = rgb(255, 50, 40),
	Charred = rgb(45, 36, 34),
	FlowerAccent = { rgb(255, 96, 150), rgb(255, 210, 70), rgb(255, 130, 40) }, -- fleurs de feu (ACCENT)
}

-- Sol peint (IMP-065) : fissures lumineuses, cailloux de basalte, cendre, braises, éclats d'obsidienne.
Volcano.FloorTexture = "rbxassetid://87940255065387"

-- Teinte d'ambiance : orange plus profond et légèrement plus sombre que le désert (fondu 1 900-2 100 m).
Volcano.Ambience = {
	Tint = rgb(255, 214, 188),
}

Volcano.Backdrop = {
	NearInner = { 86, 96 },
	NearDepth = { 30, 45 },
	NearLength = { 40, 70 },
	NearHeights = { 10, 14, 18, 22 }, -- coteaux de roche sombre
	FarInner = { 125, 140 },
	FarDepth = { 40, 60 },
	FarLength = { 50, 90 },
	FarHeights = { 40, 50, 60, 70 }, -- montagnes rouges
	Bottom = -20,
	DecorChance = 0.45,
}

---------------------------------------------------------------------------
-- Obstacles
---------------------------------------------------------------------------
-- Kind : « Low » = à sauter, « High » = à glisser dessous, « Wall » = à éviter (ObstacleGenerator).
-- Obstacles animés (TrackGenerator.animate) ; pour l'équité, chacun est un mur à sa place finale :
--   RollShift / RollSpeed : rocher de feu roulant (même mécanisme que le rocher du désert).
--   Erupt : geyser de lave et voie envahie. Les pièces « Prep » s'allument à PrepDistance (l'évent
--     rougeoie / la lave affleure), les pièces « Jet » à EruptDistance (jet / nappe de lave).
--   Fall : roche qui tombe. Cercle rouge au sol visible en permanence ; la roche tombe et touche le
--     sol quand le joueur est à Volcano.Fall.Land studs.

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

Volcano.ObstacleTypes = {
	Basalt = { Kind = "Wall", Height = 8, Depth = 5 } :: ObstacleType, -- rocher de basalte
	Spikes = { Kind = "Wall", Height = 9, Depth = 4 } :: ObstacleType, -- pics d'obsidienne
	Pillar = { Kind = "Wall", Height = 14, Depth = 4 } :: ObstacleType, -- colonne de basalte
	Crack = { Kind = "Low", Height = 1, Depth = 3 } :: ObstacleType, -- fissure de lave (à sauter)
	Flow = { Kind = "Low", Height = 1, Depth = 8 } :: ObstacleType, -- coulée de lave (à sauter)
	Ledge = { Kind = "High", Bottom = 3.6, Depth = 4 } :: ObstacleType, -- surplomb rocheux (à glisser)
	LavaGeyser = { Kind = "Wall", Height = 12, Depth = 5, Erupt = true } :: ObstacleType,
	FireBoulder = { Kind = "Wall", Height = 7, Depth = 7, RollShift = 36, RollSpeed = 15 } :: ObstacleType,
	Meteor = { Kind = "Wall", Height = 7, Depth = 6, Fall = true } :: ObstacleType, -- roche qui tombe
	Flood = { Kind = "Wall", Height = 1, Depth = 16, Erupt = true } :: ObstacleType, -- voie envahie
}

Volcano.PrepDistance = 180 -- studs : l'évent rougeoie / la lave affleure (6 s avant l'arrivée)
Volcano.EruptDistance = 100 -- studs : jet / nappe de lave (3,3 s avant l'arrivée)
Volcano.Fall = {
	Land = 90, -- la roche touche le sol quand le joueur est à 90 studs (3 s)
	Height = 60, -- hauteur de départ
	Rate = 1.5, -- chute de 1,5 stud par stud parcouru par le joueur (visible pendant 1,3 s)
}

Volcano.CodeTypes = {
	J = { "Crack", "Flow" },
	S = { "Ledge" },
	W = { "Basalt", "Spikes", "Pillar" },
	G = { "LavaGeyser" },
	R = { "FireBoulder" },
	F = { "Meteor" },
	L = { "Flood" },
}

Volcano.SingleLaneTypes = { Basalt = true, Spikes = true, Pillar = true, LavaGeyser = true, FireBoulder = true, Meteor = true, Flood = true }

-- Bifurcation (validée le 2026-12-06) : même stade que le désert, 650 à 900 m après le début du
-- biome, soit 2 650 à 2 900 m.
Volcano.Fork = {
	StartMeters = 650,
	EndMeters = 900,
	Offset = 40,
	Ramp = 150,
	-- Difficulté des deux pistes : Difficulty.luau (sûre = zone, risquée = ≈ 5 zones plus loin).
}

---------------------------------------------------------------------------
-- Configurations sur 5 voies (voie 1 = gauche … voie 5 = droite), Z = début de rangée (studs).
-- « G », « R », « F » et « L » sont des murs pour l'équité ; « R » est placé au point de rencontre et
-- sa voie doit rester libre sur RollShift studs derrière (vérifié par ObstacleGenerator).
---------------------------------------------------------------------------

Volcano.Patterns = {
	-- Difficulté 1 — Découverte : obstacles fixes présentés un par un, premier geyser
	{ Name = "BasalteCentral", Difficulty = 1, Rows = { { Z = 0, Lanes = { ".", ".", "W", ".", "." } } } },
	{ Name = "FissureLarge", Difficulty = 1, Rows = { { Z = 0, Lanes = { "J", "J", "J", "J", "J" } } } },
	{ Name = "SurplombBas", Difficulty = 1, Rows = { { Z = 0, Lanes = { "S", "S", "S", "S", "S" } } } },
	{ Name = "PremiereCoulee", Difficulty = 1, Rows = { { Z = 0, Lanes = { ".", "J", "J", "J", "." } } } },
	{ Name = "PicsLateraux", Difficulty = 1, Rows = { { Z = 0, Lanes = { "W", ".", ".", ".", "W" } } } },
	{ Name = "PremierGeyserDeLave", Difficulty = 1, Rows = { { Z = 0, Lanes = { ".", ".", "G", ".", "." } } } },
	{ Name = "PorteDeBasalte", Difficulty = 1, Rows = { { Z = 0, Lanes = { "W", "W", ".", "W", "W" } } } },
	{
		Name = "SlalomDeBasalte",
		Difficulty = 1,
		Rows = {
			{ Z = 0, Lanes = { "W", "W", ".", ".", "." } },
			{ Z = 70, Lanes = { ".", ".", ".", "W", "W" } },
		},
	},
	-- Difficulté 2 — Adaptation : obstacles animés, combinaisons
	{ Name = "PremiereChute", Difficulty = 2, Rows = { { Z = 0, Lanes = { ".", ".", "F", ".", "." } } } },
	{ Name = "RocherDeFeu", Difficulty = 2, Rows = { { Z = 0, Lanes = { ".", ".", "R", ".", "." } } } },
	{ Name = "CouleeEtMur", Difficulty = 2, Rows = { { Z = 0, Lanes = { "W", "W", "J", "W", "W" } } } },
	{
		Name = "FissurePuisSurplomb",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 50, Lanes = { "S", "S", "S", "S", "S" } },
		},
	},
	{
		Name = "LaveMontante",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "L", ".", ".", ".", "L" } },
			{ Z = 60, Lanes = { ".", "L", ".", "L", "." } },
		},
	},
	{
		Name = "GeysersDeLave",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "G", ".", "G", ".", "G" } },
			{ Z = 60, Lanes = { ".", "G", ".", "G", "." } },
		},
	},
	{
		Name = "PluieDeRoches",
		Difficulty = 2,
		Rows = {
			{ Z = 0, Lanes = { "F", ".", ".", ".", "F" } },
			{ Z = 55, Lanes = { ".", "F", ".", "F", "." } },
		},
	},
	-- Difficulté 3 — Maîtrise : alternance fixes / animés, enchaînements serrés
	{
		Name = "EruptionDouble",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "R", ".", ".", ".", "R" } },
			{ Z = 60, Lanes = { ".", "W", "W", "W", "." } },
		},
	},
	{
		Name = "Fournaise",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "W", "W", "J", "W", "W" } },
			{ Z = 50, Lanes = { "S", "W", "W", "W", "." } },
			{ Z = 100, Lanes = { "W", ".", "S", "W", "W" } },
		},
	},
	{
		Name = "GeyserEtChute",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "G", ".", "F", ".", "G" } },
			{ Z = 60, Lanes = { "W", "S", "W", "S", "W" } },
		},
	},
	{
		Name = "CheminDeLave",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { ".", "L", "L", "L", "L" } },
			{ Z = 75, Lanes = { "L", "L", "L", "L", "." } },
		},
	},
	{
		Name = "LabyrintheVolcanique",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { ".", "W", "W", "W", "." } },
			{ Z = 50, Lanes = { "W", "W", ".", "W", "W" } },
			{ Z = 100, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 150, Lanes = { "W", ".", "G", ".", "W" } },
		},
	},
	{
		Name = "Bombardement",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "R", "W", ".", "W", "R" } },
			{ Z = 55, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 100, Lanes = { "W", "F", ".", "F", "W" } },
		},
	},
	{
		Name = "TraverseeDuBrasier",
		Difficulty = 3,
		Rows = {
			{ Z = 0, Lanes = { "S", "S", "S", "S", "S" } },
			{ Z = 45, Lanes = { ".", "L", ".", "L", "." } },
			{ Z = 90, Lanes = { "F", ".", "W", ".", "F" } },
		},
	},
	-- Niveau 4 — Expert (IMP-019) : surtout sur le chemin risqué des bifurcations
	{
		Name = "PluieDeFeu",
		Difficulty = 4,
		Rows = {
			{ Z = 0, Lanes = { "F", ".", "F", ".", "F" } },
			{ Z = 40, Lanes = { ".", "F", ".", "F", "." } },
			{ Z = 80, Lanes = { "F", ".", "F", ".", "F" } },
		},
	},
	{
		Name = "MareeDeLave",
		Difficulty = 4,
		Rows = {
			{ Z = 0, Lanes = { "L", "L", ".", "L", "L" } },
			{ Z = 50, Lanes = { ".", "L", "L", "L", "." } },
			{ Z = 100, Lanes = { "L", ".", "S", ".", "L" } },
		},
	},
	{
		Name = "Apocalypse",
		Difficulty = 4,
		Rows = {
			{ Z = 0, Lanes = { "R", "G", ".", "G", "R" } },
			{ Z = 45, Lanes = { "J", "J", "J", "J", "J" } },
			{ Z = 85, Lanes = { "W", "S", "W", "S", "W" } },
			{ Z = 125, Lanes = { "F", ".", "W", ".", "F" } },
		},
	},
}

-- Difficulté et vitesse : Difficulty.luau (IMP-019), commun à toutes les zones.
Volcano.DecorVariants = 6
-- Variantes de transition : 7 = dernier segment du désert (sol de sable, la roche gagne),
-- 8 = premier segment du volcan (derniers restes de sable).
Volcano.TransitionSteps = 2

-- Repères par variante de décor (IMP-065) : Z = position dans le segment (0-1), Side = côté (nil = au-dessus des
-- voies), X = écart au bord de la piste. L'avant (-Z) des repères de côté regarde la piste ; leur point le plus
-- proche reste hors du couloir du gardien (±31 studs). Le décor proche s'écarte de Clearance studs.
Volcano.Voxel = {
	ObstacleScale = 0.5,
	Landmarks = {
		[1] = { { Prop = "LavaArch", Z = 0.5 } }, -- rien sous 28 studs au-dessus des voies (Jetpack)
		[2] = { { Prop = "FireTemple1", Z = 0.32, Side = 1, X = 45 }, { Prop = "MiniVolcano1", Z = 0.72, Side = -1, X = 65 } },
		[3] = { { Prop = "DragonSkull", Z = 0.5, Side = -1, X = 48 } },
		[4] = { { Prop = "MiniVolcano2", Z = 0.32, Side = 1, X = 65 }, { Prop = "FireTemple2", Z = 0.72, Side = -1, X = 45 } },
		[5] = { { Prop = "FireTemple3", Z = 0.4, Side = -1, X = 45 } },
		[6] = { { Prop = "MiniVolcano3", Z = 0.5, Side = 1, X = 65 } },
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
	p.CastShadow = props.Material ~= NEON
	return p
end

local function finish(model: Model, pivot: CFrame): Model
	model.WorldPivot = pivot
	return model
end

-- Prop voxel du décor, sans collision. `accent` remplace la couleur ACCENT des données (fleurs de feu).
local function prop(name: string, scale: number, cframe: CFrame, parent: Instance, accent: Color3?): Model
	local data = Props[name]
	assert(data, `Volcano : prop voxel inconnu {name}`)
	return VoxelModel.build(data, scale, cframe, parent, { CanCollide = false, Accent = accent })
end

local propParts = VfxPresets.propParts
local largest = VfxPresets.largest
local byColor = VfxPresets.byColor
local extreme = VfxPresets.extreme
local vfx = VfxPresets.attach

local LAVA, HOT = "ff7a1e", "ffd040" -- lueurs des props (DECOR_GLOW de volcano_props.py)

-- Bloc lumineux le plus grand d'une couleur, sinon le plus grand bloc lumineux.
local function glowOf(model: Model, hex: string): BasePart?
	local glow = propParts(model, true)
	return largest(byColor(glow, hex)) or largest(glow)
end

-- Prop voxel de chaque obstacle (art/blender/volcano_props.py), aux dimensions des ObstacleTypes. Fissures,
-- coulées et surplombs existent pour 1 à 5 voies ; le rocher de basalte en deux variantes.
local function obstacleProp(typeName: string, span: number, rng: Random): string
	if typeName == "Basalt" then
		return "Basalt" .. rng:NextInteger(1, 2)
	elseif typeName == "Spikes" then
		return "ObsidianSpikes"
	elseif typeName == "Pillar" then
		return "BasaltPillar"
	elseif typeName == "Crack" then
		return "LavaCrack" .. span
	elseif typeName == "Flow" then
		return "LavaFlow" .. span
	elseif typeName == "Ledge" then
		return "Ledge" .. span
	elseif typeName == "LavaGeyser" then
		return "LavaVent"
	elseif typeName == "FireBoulder" then
		return "FireBall"
	elseif typeName == "Meteor" then
		return "" -- la roche est un sous-modèle à part (voir plus bas)
	elseif typeName == "Flood" then
		return "FloodBed"
	end
	error(`Volcano.buildObstacle : type inconnu {typeName}`)
end

-- Obstacle de type `typeName` couvrant `span` voies voisines. Repère : face avant en z = 0, vers -z.
-- Les pièces animées gardent leurs noms (SegmentManager, TrackGenerator) : « Prep » et « Jet » (lisses, invisibles
-- au repos), sous-modèle « Rock » de la roche qui tombe.
function Volcano.buildObstacle(typeName: string, span: number, rng: Random): Model
	local model = Instance.new("Model")
	model.Name = typeName
	local c = Volcano.Colors
	local width = span * RunConfig.LaneWidth - 1
	local t = Volcano.ObstacleTypes[typeName]
	local d = t.Depth
	local scale = Volcano.Voxel.ObstacleScale
	local name = obstacleProp(typeName, span, rng)
	local voxel = if name ~= "" then VoxelModel.build(Props[name], scale, CFrame.new(0, 0, -d / 2), model, { CanCollide = false, CastShadow = true }) else nil
	-- Obstacles vivants (IMP-066) : la lave bouillonne ou crépite, l'obsidienne scintille ; on les repère mieux de loin.
	if voxel then
		if typeName == "Basalt" or typeName == "Pillar" then
			vfx("LavaSpark", glowOf(voxel, LAVA))
		elseif typeName == "Spikes" then
			vfx("ObsidianGlint", extreme(propParts(voxel, false), true))
		elseif typeName == "Crack" or typeName == "Flow" or typeName == "Flood" then
			vfx("LavaBubble", glowOf(voxel, LAVA), math.min(span, 3))
		elseif typeName == "Ledge" then
			vfx("LavaDrip", glowOf(voxel, LAVA), math.min(span, 3))
		elseif typeName == "LavaGeyser" then
			vfx("VentSmoke", glowOf(voxel, HOT), 0.4)
		elseif typeName == "FireBoulder" then
			local trail = vfx("FireTrail", glowOf(voxel, LAVA))
			if trail then
				trail.Name = "RollDust" -- nom cherché par TrackGenerator, qui l'allume pendant que la boule roule
				trail.Enabled = false
			end
		end
	end

	if typeName == "LavaGeyser" then
		-- « Prep » : la lave du cratère s'éclaircit ; « Jet » : colonne de lave.
		local prep = obstaclePart({ Name = "Prep", Size = Vector3.new(3, 0.2, 3), CFrame = CFrame.new(0, 2.05, -d / 2), Color = c.LavaHot, Material = NEON }, model)
		prep.Transparency = 1
		local h = t.Height :: number
		for i, size in { Vector3.new(4, h * 0.6, 4), Vector3.new(3, h * 0.3, 3), Vector3.new(6, 1.6, 6) } do
			local y = if i == 1 then h * 0.3 elseif i == 2 then h * 0.75 else h * 0.95
			local jet = obstaclePart({ Name = "Jet", Size = size, CFrame = CFrame.new(0, y, -d / 2), Color = if i == 2 then c.LavaHot else c.Lava, Material = NEON }, model)
			jet.Transparency = 1
			if i == 3 then
				local spray = vfx("LavaSpray", jet)
				if spray then
					spray.Enabled = false -- TrackGenerator l'allume avec le jet
				end
			end
		end
	elseif typeName == "FireBoulder" then
		-- Pivot au centre de la boule : elle tourne autour en roulant.
		return finish(model, CFrame.new(0, (t.Height :: number) / 2, -d / 2))
	elseif typeName == "Meteor" then
		-- Cercle d'alerte rouge au sol (toujours visible, lisse pour rester lisible), sol brûlé au centre ;
		-- la roche voxel est le sous-modèle « Rock » que TrackGenerator fait tomber.
		local r = (t.Height :: number) / 2
		local ring = 7.6
		obstaclePart({ Name = "Scorch", Size = Vector3.new(ring - 1.2, 0.1, ring - 1.2), CFrame = CFrame.new(0, 0.05, -d / 2), Color = c.Charred }, model)
		for _, z in { -d / 2 + ring / 2, -d / 2 - ring / 2 } do
			obstaclePart({ Name = "Warning", Size = Vector3.new(ring, 0.25, 0.7), CFrame = CFrame.new(0, 0.12, z), Color = c.Warning, Material = NEON }, model)
		end
		for _, x in { -ring / 2, ring / 2 } do
			obstaclePart({ Name = "Warning", Size = Vector3.new(0.7, 0.25, ring), CFrame = CFrame.new(x, 0.12, -d / 2), Color = c.Warning, Material = NEON }, model)
		end
		obstaclePart({ Name = "Warning", Size = Vector3.new(0.7, 0.26, ring * 0.8), CFrame = CFrame.new(0, 0.13, -d / 2) * CFrame.Angles(0, math.rad(45), 0), Color = c.Warning, Material = NEON }, model)
		local rock = VoxelModel.build(Props.MeteorRock, scale, CFrame.new(0, 0, -d / 2), model, { CanCollide = false, CastShadow = true })
		rock.Name = "Rock"
		rock.WorldPivot = CFrame.new(0, r, -d / 2)
		vfx("FireTrail", glowOf(rock, HOT)) -- traînée de feu pendant la chute (IMP-066)
	elseif typeName == "Flood" then
		-- Voie envahie : rebord et fissures lumineuses voxel (toujours visibles) ; « Prep » = lave qui affleure,
		-- « Jet » = nappe de lave qui recouvre toute la voie.
		for i = 1, 3 do
			local prep = obstaclePart({ Name = "Prep", Size = Vector3.new(width * 0.5, 0.2, 2.4), CFrame = CFrame.new(rng:NextNumber(-2, 2), 0.1, -i * d / 4), Color = c.LavaDark, Material = NEON }, model)
			prep.Transparency = 1
		end
		local sheet = obstaclePart({ Name = "Jet", Size = Vector3.new(width - 0.4, 0.5, d - 1), CFrame = CFrame.new(0, 0.25, -d / 2 - 0.3), Color = c.Lava, Material = NEON }, model)
		sheet.Transparency = 1
		local core = obstaclePart({ Name = "Jet", Size = Vector3.new(width * 0.5, 0.55, d * 0.6), CFrame = CFrame.new(0, 0.28, -d / 2), Color = c.LavaHot, Material = NEON }, model)
		core.Transparency = 1
		local spray = vfx("LavaBubble", core, 4)
		if spray then
			spray.Enabled = false -- TrackGenerator l'allume quand la nappe monte
		end
	end
	return finish(model, CFrame.new())
end

function Volcano.buildShell(): Model
	local shell = Common.buildShell(Volcano.Colors)
	Common.paintFloor(shell, Volcano.FloorTexture)
	return shell
end

---------------------------------------------------------------------------
-- Décor
---------------------------------------------------------------------------

local function yawed(pos: Vector3, rng: Random): CFrame
	return CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
end

-- Rocher de basalte, veine de lave en façade (voxel, IMP-065).
local function basaltRock(pos: Vector3, rng: Random, parent: Instance)
	prop("BasaltRock", rng:NextNumber(0.8, 1.7), yawed(pos, rng), parent)
end

-- Aiguilles d'obsidienne (trois pics, cœur violet clair).
local function spire(pos: Vector3, rng: Random, parent: Instance)
	prop("ObsidianSpire", rng:NextNumber(0.8, 1.3), yawed(pos, rng), parent)
end

-- Fissure lumineuse posée à plat sur le sol.
local function groundCrack(x: number, z: number, length: number, rng: Random, parent: Instance)
	makeDecor({ Name = "GroundCrack", Size = Vector3.new(1.4, 0.08, length), CFrame = CFrame.new(x, 0.05, z) * CFrame.Angles(0, rng:NextNumber(-0.7, 0.7), 0), Color = Volcano.Colors.Lava, Material = NEON }, parent)
end

-- Fumée : cubes gris semi-transparents qui montent en s'écartant (pas de particules, coût nul).
local function smoke(pos: Vector3, scale: number, rng: Random, parent: Instance)
	local c = Volcano.Colors
	local p = pos
	for i = 1, 5 do
		local s = scale * (1.4 + i * 0.5)
		p += Vector3.new(rng:NextNumber(-1, 2) * scale, s * 0.9, rng:NextNumber(-1, 1) * scale)
		makeDecor({ Name = "Smoke", Size = Vector3.one * s, CFrame = CFrame.new(p) * CFrame.Angles(rng:NextNumber(0, 1), rng:NextNumber(0, 1), 0), Color = c.Smoke[(i % #c.Smoke) + 1], Transparency = 0.05 + i * 0.07 }, parent)
	end
end

-- Étincelles : un émetteur discret (peu de particules, loin des voies).
local function embers(part: BasePart)
	vfx("LavaSpark", part, 1.5)
end

-- Panache de fumée en particules (IMP-066), sur une pièce invisible : remplace les cubes gris dans le volcan
-- (`smoke` reste exporté tel quel pour le désert de cendres).
local function plume(pos: Vector3, scale: number, parent: Instance)
	local anchor = makeDecor({ Name = "SmokeAnchor", Size = Vector3.one, CFrame = CFrame.new(pos), Color = Volcano.Colors.Charred, Transparency = 1 }, parent)
	anchor.CastShadow = false
	local e = vfx("VentSmoke", anchor, scale * 0.25)
	if e then
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.5 * scale / 2), NumberSequenceKeypoint.new(1, 9 * scale / 2) })
	end
end

-- Mare de lave à rebord de basalte (option : étincelles). Le prop mesure 16 × 12 studs : il est mis à
-- l'échelle de la plus grande dimension demandée, et tourné si la mare est plus longue que large.
local function lavaPool(pos: Vector3, w: number, l: number, withEmbers: boolean, parent: Instance)
	local cf = if l > w then CFrame.new(pos) * CFrame.Angles(0, math.pi / 2, 0) else CFrame.new(pos)
	local model = prop("LavaPool", math.max(w, l) / 14, cf, parent)
	if withEmbers then
		local lava = largest(propParts(model, true))
		if lava then
			embers(lava)
		end
	end
end

-- Cratère fumant : anneau en gradins, lave au centre, panache de cendre.
local function crater(pos: Vector3, rng: Random, parent: Instance)
	local model = prop("Crater", rng:NextNumber(0.9, 1.2), yawed(pos, rng), parent)
	if rng:NextNumber() < 0.5 then
		local lava = largest(propParts(model, true))
		if lava then
			embers(lava)
		end
	end
end

-- Formation de roche sombre (empilement décalé, chapeau rouge, veine lumineuse).
local function darkFormation(pos: Vector3, rng: Random, parent: Instance)
	prop("DarkFormation", rng:NextNumber(1, 1.4), CFrame.new(pos) * CFrame.Angles(0, rng:NextInteger(0, 3) * math.pi / 2, 0), parent)
end

-- Arbre calciné (tronc noir, branches nues, braises au bout).
local function charredTree(pos: Vector3, rng: Random, parent: Instance)
	prop("CharredTree", rng:NextNumber(0.8, 1.15), yawed(pos, rng), parent)
end

-- Détails au sol (IMP-065) : buissons de cendre à braises, os noircis, fleurs de feu de couleur au hasard.
local function emberBush(pos: Vector3, rng: Random, parent: Instance)
	prop("EmberBush", rng:NextNumber(0.8, 1.3), yawed(pos, rng), parent)
end

local function charBones(pos: Vector3, rng: Random, parent: Instance)
	prop("CharBones", 1, yawed(pos, rng), parent)
end

local function fireFlowers(pos: Vector3, rng: Random, parent: Instance)
	for _ = 1, rng:NextInteger(2, 3) do
		local p = pos + Vector3.new(rng:NextNumber(-2.5, 2.5), 0, rng:NextNumber(-2.5, 2.5))
		prop("FireFlower", rng:NextNumber(0.9, 1.2), yawed(p, rng), parent, pick(Volcano.Colors.FlowerAccent, rng))
	end
end

-- Grand volcan d'arrière-plan : cône en gradins, cratère de lave, coulée sur le flanc, fumée.
local function bigVolcano(pos: Vector3, rng: Random, parent: Instance)
	local c = Volcano.Colors
	local base = rng:NextNumber(70, 95)
	local y = 0
	local levels = 6
	for i = 1, levels do
		local k = 1 - (i - 1) * 0.15
		local h = rng:NextNumber(11, 15)
		makeDecor({ Name = "VolcanoCone", Size = Vector3.new(base * k, h, base * k), CFrame = CFrame.new(pos + Vector3.new(0, y + h / 2, 0)) * CFrame.Angles(0, math.rad(i * 7), 0), Color = if i % 2 == 0 then c.BasaltRed[1] else c.Basalt[2], Studs = i == levels }, parent)
		y += h
	end
	local top = base * (1 - (levels - 1) * 0.15)
	makeDecor({ Name = "VolcanoLava", Size = Vector3.new(top * 0.6, 1, top * 0.6), CFrame = CFrame.new(pos + Vector3.new(0, y + 0.3, 0)), Color = c.Lava, Material = NEON }, parent)
	-- Coulée côté piste (face visible depuis le parcours).
	local toward = if pos.X > 0 then -1 else 1
	for i = 1, 4 do
		local k = 1 - (levels - i) * 0.15
		makeDecor({ Name = "VolcanoFlow", Size = Vector3.new(1.5, 0.6, 4), CFrame = CFrame.new(pos + Vector3.new(toward * base * k / 2, y - i * 13 + 6, rng:NextNumber(-3, 3))), Color = c.Lava, Material = NEON }, parent)
	end
	plume(pos + Vector3.new(0, y + 2, 0), 4, parent)
end

-- Plaque plate sur le sol (roche sur le sable, sable sur la roche) pour la transition. `texture` : sol peint de la
-- zone qu'elle imite (IMP-065), pour qu'elle se fonde dans le socle peint voisin.
local function patch(x: number, z: number, w: number, l: number, color: Color3, parent: Instance, texture: string?)
	local part = makeDecor({ Name = "GroundPatch", Size = Vector3.new(w, 0.1, l), CFrame = CFrame.new(x, 0.03, z), Color = color, Studs = true }, parent)
	if texture then
		Common.paintPart(part, texture)
	end
end

type Palette = { Dirt: { Color3 }, Cap: { Color3 }, Heights: { number }, Deco: string }

local PALETTES = {
	Dunes = { Dirt = Desert.Colors.BackSand, Cap = Desert.Colors.BackSandCap, Heights = Desert.Backdrop.NearHeights, Deco = "cactus" },
	Canyon = { Dirt = Desert.Colors.BackStone, Cap = Desert.Colors.BackStoneCap, Heights = Desert.Backdrop.FarHeights, Deco = "formation" },
	Slopes = { Dirt = { rgb(112, 76, 62), rgb(96, 64, 54) }, Cap = { rgb(72, 62, 64), rgb(62, 54, 56) }, Heights = Volcano.Backdrop.NearHeights, Deco = "spire" },
	Mountains = { Dirt = { rgb(156, 76, 52), rgb(134, 62, 44) }, Cap = { rgb(84, 66, 62), rgb(72, 58, 56) }, Heights = Volcano.Backdrop.FarHeights, Deco = "lava" },
}

-- Rangée de terrasses jointives sur la longueur du segment (comme le désert) ; `paletteAt(u)` choisit
-- le style selon la progression u dans le segment (transition).
local function backRow(side: number, off: number, inner: { number }, depth: { number }, length: { number }, paletteAt: (number) -> Palette, rng: Random, parent: Instance)
	local L = RunConfig.segmentLength()
	local b = Volcano.Backdrop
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
			if palette.Deco == "cactus" then
				Desert.Props.cactus(p, rng, parent)
			elseif palette.Deco == "formation" then
				Desert.Props.formation(p, rng, parent)
			elseif palette.Deco == "spire" then
				spire(p, rng, parent)
			else
				-- Montagne active : coulée lumineuse sur la crête et fumée.
				makeDecor({ Name = "RidgeLava", Size = Vector3.new(3, 0.6, len * 0.4), CFrame = CFrame.new(p + Vector3.new(0, 0.3, 0)), Color = Volcano.Colors.Lava, Material = NEON }, parent)
				plume(p, 2, parent)
			end
		end
		z -= len
	end
end

local function backdrop(side: number, near: (number) -> Palette, far: (number) -> Palette, rng: Random, parent: Instance)
	local off = RunConfig.trackHalfWidth() - 15
	local b = Volcano.Backdrop
	backRow(side, off, b.NearInner, b.NearDepth, b.NearLength, near, rng, parent)
	backRow(side, off, b.FarInner, b.FarDepth, b.FarLength, far, rng, parent)
end

local function constant(p: Palette): (number) -> Palette
	return function(_u: number): Palette
		return p
	end
end

-- Volcan « plein » sur la portion [u0, u1] du segment, d'un côté. `lava` (0-1) dose la lave : faible
-- au début du biome (transition), pleine ensuite.
local function volcanoSide(side: number, u0: number, u1: number, variant: number, lava: number, rng: Random, parent: Instance, free: ((number, number) -> boolean)?)
	local L = RunConfig.segmentLength()
	local edge = RunConfig.trackHalfWidth()
	local off = edge - 15
	local nearOff = off + RunConfig.GuardianClearance
	local z0, z1 = -u0 * L, -u1 * L
	local function zIn(margin: number): number
		return rng:NextNumber(z1 + margin, z0 - margin)
	end
	local span = u1 - u0
	local function ok(z: number): boolean
		return not free or free(side, z)
	end
	-- Rangée proche : rochers de basalte, aiguilles d'obsidienne, arbres calcinés (hors couloir ±31).
	local z = z0 - rng:NextNumber(4, 18)
	while z > z1 + 6 do
		local x = side * (nearOff + rng:NextNumber(22, 30))
		local r = rng:NextNumber()
		if not ok(z) then
			r = 2 -- place d'un repère : rien
		end
		if r < 0.45 then
			basaltRock(Vector3.new(x, 0, z), rng, parent)
		elseif r < 0.8 then
			spire(Vector3.new(x, 0, z), rng, parent)
		elseif r <= 1 then
			charredTree(Vector3.new(x, 0, z), rng, parent)
		end
		z -= rng:NextNumber(26, 40)
	end
	-- Rangée lointaine : cratères (variantes paires) ou formations sombres.
	z = z0 - rng:NextNumber(10, 30)
	while z > z1 + 10 do
		if not ok(z) then
			rng:NextNumber() -- place d'un repère : rien, mais un tirage quand même (décor toujours déterministe)
		elseif variant % 2 == 0 and rng:NextNumber() < 0.4 * lava + 0.1 then
			crater(Vector3.new(side * (off + rng:NextNumber(58, 74)), 0, z), rng, parent)
		else
			darkFormation(Vector3.new(side * (off + rng:NextNumber(50, 78)), 0, z), rng, parent)
		end
		z -= rng:NextNumber(45, 70)
	end
	-- Fissures lumineuses au sol, plus nombreuses avec la lave.
	for _ = 1, math.max(1, math.floor((2 + 4 * lava) * span + 0.5)) do
		groundCrack(side * (off + rng:NextNumber(18, 46)), zIn(6), rng:NextNumber(5, 6 + 10 * lava), rng, parent)
	end
	for _ = 1, math.max(1, math.floor(3 * span + 0.5)) do
		local p = Vector3.new(side * (off + rng:NextNumber(20, 44)), 0, zIn(5))
		if ok(p.Z) then
			basaltRock(p, rng, parent)
		end
	end
	-- Détails au sol (IMP-065), petits et bas : ils peuvent approcher la piste.
	for _, place in { emberBush, emberBush, charBones, fireFlowers } do
		for _ = 1, math.max(1, math.floor(2 * span + 0.5)) do
			local p = Vector3.new(side * (off + rng:NextNumber(17, 40)), 0, zIn(5))
			if ok(p.Z) then
				place(p, rng, parent)
			end
		end
	end
	-- Rivière de lave le long du parcours, avec un pont de roche (variantes 1, 3, 5 ; pleine lave).
	if lava > 0.6 and variant % 2 == 1 and span > 0.5 then
		local x = side * (off + rng:NextNumber(54, 60))
		local len = (u1 - u0) * L - 20
		local zc = (z0 + z1) / 2
		local c = Volcano.Colors
		makeDecor({ Name = "RiverBank", Size = Vector3.new(11, 0.5, len + 2), CFrame = CFrame.new(x, 0.25, zc), Color = c.Basalt[3] }, parent)
		local river = makeDecor({ Name = "LavaRiver", Size = Vector3.new(8, 0.3, len), CFrame = CFrame.new(x, 0.55, zc), Color = c.Lava, Material = NEON }, parent)
		makeDecor({ Name = "LavaRiverCore", Size = Vector3.new(3, 0.32, len), CFrame = CFrame.new(x, 0.57, zc), Color = c.LavaHot, Material = NEON }, parent)
		embers(river)
		local bz = rng:NextNumber(z1 + 30, z0 - 30)
		makeDecor({ Name = "Bridge", Size = Vector3.new(14, 1.6, 6), CFrame = CFrame.new(x, 2.2, bz), Color = c.Basalt[2], Studs = true }, parent)
		for _, s in { -1, 1 } do
			makeDecor({ Name = "BridgePier", Size = Vector3.new(2.4, 2.2, 6), CFrame = CFrame.new(x + s * 6, 1.1, bz), Color = c.Basalt[1] }, parent)
		end
	elseif lava > 0.3 and rng:NextNumber() < 0.6 then
		local p = Vector3.new(side * (off + rng:NextNumber(34, 46)), 0, zIn(15))
		local w, l, sparks = rng:NextNumber(6, 10), rng:NextNumber(6, 12), rng:NextNumber() < 0.5
		if ok(p.Z) then
			lavaPool(p, w, l, sparks, parent)
		end
	end
	-- Variante 3 : coulée qui longe la piste (le parcours semble traverser la lave sur une chaussée).
	if variant == 3 and lava > 0.6 then
		local c = Volcano.Colors
		local len = L * 0.4
		local zc = -L * 0.55
		makeDecor({ Name = "Causeway", Size = Vector3.new(16, 0.3, len), CFrame = CFrame.new(side * (edge + 1 + 8), 0.15, zc), Color = c.Lava, Material = NEON }, parent)
		makeDecor({ Name = "CausewayCrust", Size = Vector3.new(4, 0.4, len * 0.7), CFrame = CFrame.new(side * (edge + 1 + 10), 0.2, zc), Color = c.LavaDark, Material = NEON }, parent)
		makeDecor({ Name = "CausewayBank", Size = Vector3.new(2, 0.7, len + 2), CFrame = CFrame.new(side * (edge + 1 + 17), 0.35, zc), Color = c.Basalt[3] }, parent)
	end
end

-- Grand volcan au loin (côté choisi au hasard, un segment sur deux environ).
local function distantVolcano(rng: Random, chance: number, parent: Instance)
	if rng:NextNumber() < chance then
		local side = if rng:NextNumber() < 0.5 then -1 else 1
		local off = RunConfig.trackHalfWidth() - 15
		bigVolcano(Vector3.new(side * (off + rng:NextNumber(185, 215)), -6, -rng:NextNumber(60, RunConfig.segmentLength() - 60)), rng, parent)
	end
end

-- Transition 1 (variante 7), posée sur le sol du DÉSERT : du désert (début) à la roche (fin).
local function transitionOut(rng: Random, back: Random, model: Model)
	local L = RunConfig.segmentLength()
	local edge = RunConfig.trackHalfWidth()
	local off = edge - 15
	local half = edge + 1
	local P = Desert.Props
	for _, side in { -1, 1 } do
		-- Cactus de moins en moins nombreux, remplacés par des rochers de basalte.
		local z = -rng:NextNumber(4, 18)
		while z > -L + 6 do
			local u = -z / L
			local x = side * (off + RunConfig.GuardianClearance + rng:NextNumber(22, 30))
			if rng:NextNumber() < 1 - u * 0.95 then
				P.cactus(Vector3.new(x, 0, z), rng, model)
			elseif u > 0.35 then
				basaltRock(Vector3.new(x, 0, z), rng, model)
			end
			z -= rng:NextNumber(26, 36)
		end
		-- Dunes, puis formations de grès, puis formations sombres.
		z = -rng:NextNumber(10, 30)
		while z > -L + 10 do
			local u = -z / L
			local p = Vector3.new(side * (off + rng:NextNumber(50, 78)), 0, z)
			if u < 0.35 then
				P.dune(p, rng, model)
			elseif u < 0.6 then
				P.formation(p, rng, model)
			else
				darkFormation(p, rng, model)
			end
			z -= rng:NextNumber(45, 65)
		end
		-- La roche gagne le sable : plaques sombres de plus en plus grandes, puis sol couvert.
		z = -8
		while z > -L do
			local u = -z / L
			-- Plaques peintes comme le sol du volcan (IMP-065) : la fin du segment est déjà le sol du segment suivant.
			if u > 0.8 then
				patch(side * (half + 42), z - 6, 84, 13, Volcano.Colors.GroundNear, model, Volcano.FloorTexture)
				z -= 12
			else
				for _ = 1, 2 do
					local w = 6 + u * 40
					local color = pick({ Volcano.Colors.GroundNear, Volcano.Colors.GroundFar, Volcano.Colors.Ash[2] }, rng)
					patch(side * (half + rng:NextNumber(w / 2, 84 - w / 2)), z, w, 8 + u * 16, color, model, if color == Volcano.Colors.Ash[2] then nil else Volcano.FloorTexture)
				end
				z -= rng:NextNumber(14, 20)
			end
		end
		-- Premières fissures lumineuses, discrètes, dans la seconde moitié.
		for _ = 1, 3 do
			groundCrack(side * (off + rng:NextNumber(22, 46)), -rng:NextNumber(L * 0.5, L - 8), rng:NextNumber(3, 6), rng, model)
		end
		P.dryBush(Vector3.new(side * (off + rng:NextNumber(19, 40)), 0, -rng:NextNumber(8, L * 0.4)), rng, model)
		backdrop(side, function(u)
			return if u < 0.5 then PALETTES.Dunes else PALETTES.Slopes
		end, function(u)
			return if u < 0.6 then PALETTES.Canyon else PALETTES.Mountains
		end, back, model)
	end
	-- Premier volcan fumant au loin, à la fin du segment.
	local side = if rng:NextNumber() < 0.5 then -1 else 1
	bigVolcano(Vector3.new(side * (off + 200), -6, -L + 40), rng, model)
end

-- Transition 2 (variante 8), posée sur le sol du VOLCAN : derniers restes de sable au début.
local function transitionIn(rng: Random, back: Random, model: Model)
	local L = RunConfig.segmentLength()
	local edge = RunConfig.trackHalfWidth()
	local off = edge - 15
	local half = edge + 1
	local P = Desert.Props
	for _, side in { -1, 1 } do
		-- Restes de sable peint, de plus en plus petits (IMP-065). Plus de bande de sable pleine au début : la fin
		-- du segment précédent est déjà couverte de roche peinte, le sol ne repasse plus au sable à la limite.
		local z = -rng:NextNumber(2, 8)
		while z > -L * 0.55 do
			local u = -z / L
			local w = math.max(4, 30 - u * 50)
			patch(side * (half + rng:NextNumber(w / 2, 84 - w / 2)), z, w, math.max(5, 16 - u * 20), Desert.Colors.GroundNear, model, Desert.FloorTexture)
			z -= rng:NextNumber(14, 22)
		end
		-- Derniers cactus desséchés et une dune isolée.
		P.cactus(Vector3.new(side * (off + rng:NextNumber(50, 74)), 0, -rng:NextNumber(10, L * 0.35)), rng, model)
		P.dune(Vector3.new(side * (off + rng:NextNumber(60, 80)), 0, -rng:NextNumber(10, L * 0.3)), rng, model)
		volcanoSide(side, 0.25, 1, 2, 0.4, rng, model)
		backdrop(side, function(u)
			return if u < 0.2 then PALETTES.Dunes else PALETTES.Slopes
		end, constant(PALETTES.Mountains), back, model)
	end
	distantVolcano(rng, 0.8, model)
end

-- Repères animés (IMP-066) : arche qui crépite et dont la clé bat, crâne aux yeux brûlants dans son lac de lave,
-- braseros des temples, petits volcans qui crachent lave et fumée.
local function animateLandmark(name: string, model: Model)
	local glow = propParts(model, true)
	local lava, hot = byColor(glow, LAVA), byColor(glow, HOT)
	local top = extreme(hot, true) or extreme(lava, true) -- cœur jaune parfois entièrement caché (brasier du temple 1)
	if name == "LavaArch" then
		vfx("HeatPulse", top) -- clé de voûte
		vfx("LavaDrip", top)
		vfx("Ember", largest(lava), 0.4)
		vfx("LavaBubble", extreme(hot, false), 3) -- mare au pied de la cascade
	elseif name == "DragonSkull" then
		table.sort(hot, function(a, b)
			return a.Position.Y > b.Position.Y
		end)
		vfx("HeatPulse", hot[1]) -- les deux yeux
		vfx("HeatPulse", hot[2])
		vfx("LavaBubble", largest(lava), 4) -- lac
		vfx("VentSmoke", largest(hot), 0.4) -- gueule
	elseif string.find(name, "^FireTemple") then
		vfx("Flame", top)
		vfx("Ember", top, 0.3)
	elseif string.find(name, "^MiniVolcano") then
		vfx("Eruption", top)
		vfx("VentSmoke", top)
		vfx("LavaBubble", extreme(lava, false), 2) -- rivière vers la piste
	end
end

function Volcano.buildDecor(variant: number): Model
	local L = RunConfig.segmentLength()
	local rng = Random.new(18000 + variant)
	local back = Random.new(19100 + variant)
	local model = Instance.new("Model")
	model.Name = "Decor" .. variant
	if variant == Volcano.DecorVariants + 1 then
		transitionOut(rng, back, model)
	elseif variant == Volcano.DecorVariants + 2 then
		transitionIn(rng, back, model)
	else
		-- Repères de la variante (IMP-065) : posés d'abord, le décor s'en écarte (de leur côté, ou des deux).
		local v = Volcano.Voxel
		local landmarks: { { Prop: string, Z: number, Side: number?, X: number? } } = v.Landmarks[variant] or {}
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
			volcanoSide(side, 0, 1, variant, 1, rng, model, free)
			backdrop(side, constant(PALETTES.Slopes), constant(PALETTES.Mountains), back, model)
		end
		distantVolcano(rng, 0.6, model)
	end
	return finish(model, CFrame.new(0, 0, -L / 2))
end

-- Éléments réutilisés par la transition vers le désert de cendres (IMP-020).
Volcano.Props = {
	basaltRock = basaltRock,
	spire = spire,
	groundCrack = groundCrack,
	smoke = smoke,
	lavaPool = lavaPool,
	charredTree = charredTree,
	darkFormation = darkFormation,
	bigVolcano = bigVolcano,
	patch = patch,
}
Volcano.Palettes = PALETTES

return Volcano
