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

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(script.Parent.Parent.RunConfig)
local Common = require(script.Parent.Common)
local Desert = require(script.Parent.Desert)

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
}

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

-- Fines lignes de lave lumineuses sur une face (fissures d'un rocher, d'une boule…).
local function glowCrack(cf: CFrame, length: number, parent: Instance)
	obstaclePart({ Name = "GlowCrack", Size = Vector3.new(length, 0.3, 0.3), CFrame = cf, Color = Volcano.Colors.Lava, Material = NEON }, parent)
end

-- Obstacle de type `typeName` couvrant `span` voies voisines. Repère : face avant en z = 0, vers -z.
function Volcano.buildObstacle(typeName: string, span: number, rng: Random): Model
	local model = Instance.new("Model")
	model.Name = typeName
	local c = Volcano.Colors
	local width = span * RunConfig.LaneWidth - 1
	local t = Volcano.ObstacleTypes[typeName]
	local d = t.Depth

	if typeName == "Basalt" then
		local h = t.Height :: number
		obstaclePart({ Name = "BasaltBlock", Size = Vector3.new(width - 1.5, h * 0.6, d), CFrame = CFrame.new(0, h * 0.3, -d / 2) * CFrame.Angles(0, math.rad(rng:NextNumber(-5, 5)), 0), Color = c.Basalt[1] }, model)
		obstaclePart({ Name = "BasaltTop", Size = Vector3.new(width * 0.6, h * 0.42, d * 0.8), CFrame = CFrame.new(rng:NextNumber(-0.8, 0.8), h * 0.79, -d / 2), Color = c.Basalt[2] }, model)
		glowCrack(CFrame.new(0, h * 0.35, 0.05) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-25, 25))), width * 0.6, model)
		glowCrack(CFrame.new(rng:NextNumber(-1, 1), h * 0.75, 0.05 - d * 0.1) * CFrame.Angles(0, 0, math.rad(70)), h * 0.3, model)
	elseif typeName == "Spikes" then
		obstaclePart({ Name = "SpikeBase", Size = Vector3.new(width - 2, 1.2, d), CFrame = CFrame.new(0, 0.6, -d / 2), Color = c.Basalt[3] }, model)
		for i, x in { -2.6, 0, 2.6 } do
			local h = (t.Height :: number) * (if i == 2 then 1 else 0.72)
			obstaclePart({
				Name = "Spike",
				Size = Vector3.new(2, h, 2),
				CFrame = CFrame.new(x, h / 2, -d / 2) * CFrame.Angles(math.rad(rng:NextNumber(-6, 6)), math.rad(45), math.rad(x * -3)),
				Color = c.Obsidian[(i % 2) + 1],
			}, model)
			obstaclePart({ Name = "SpikeTip", Size = Vector3.new(0.9, 1.2, 0.9), CFrame = CFrame.new(x * 1.06, h + 0.3, -d / 2) * CFrame.Angles(0, math.rad(45), 0), Color = c.Obsidian[2] }, model)
		end
	elseif typeName == "Pillar" then
		local h = t.Height :: number
		-- Colonne « hexagonale » : deux blocs croisés à 45°, anneau de lave au tiers.
		for _, a in { 0, 45 } do
			obstaclePart({ Name = "PillarBody", Size = Vector3.new(4.2, h, 4.2), CFrame = CFrame.new(0, h / 2, -d / 2) * CFrame.Angles(0, math.rad(a), 0), Color = c.Basalt[if a == 0 then 2 else 1] }, model)
		end
		obstaclePart({ Name = "PillarRing", Size = Vector3.new(4.8, 0.5, 4.8), CFrame = CFrame.new(0, h * 0.33, -d / 2), Color = c.Lava, Material = NEON }, model)
		obstaclePart({ Name = "PillarCap", Size = Vector3.new(5.2, 1.2, 5.2), CFrame = CFrame.new(0, h + 0.6, -d / 2) * CFrame.Angles(0, math.rad(22), 0), Color = c.BasaltRed[1] }, model)
	elseif typeName == "Crack" then
		-- Fissure : lèvres de roche sombre surélevées et lave vive au fond (bien plus basse que le saut).
		for _, z in { -0.4, -d + 0.4 } do
			obstaclePart({ Name = "Lip", Size = Vector3.new(width, 0.6, 0.8), CFrame = CFrame.new(0, 0.3, z), Color = c.Basalt[1] }, model)
		end
		obstaclePart({ Name = "CrackLava", Size = Vector3.new(width - 0.6, 0.5, d - 1.4), CFrame = CFrame.new(0, 0.25, -d / 2), Color = c.Lava, Material = NEON }, model)
		for lane = 1, span do
			local x = -width / 2 + (lane - 0.5) * width / span
			obstaclePart({ Name = "Crust", Size = Vector3.new(1.6, 0.5, 0.9), CFrame = CFrame.new(x + rng:NextNumber(-2, 2), 0.3, -d / 2) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = c.Basalt[3] }, model)
		end
	elseif typeName == "Flow" then
		-- Coulée : nappe de lave large, bords de croûte sombre, plaques flottantes.
		for _, z in { -0.4, -d + 0.4 } do
			obstaclePart({ Name = "Rim", Size = Vector3.new(width, 0.6, 0.8), CFrame = CFrame.new(0, 0.3, z), Color = c.Basalt[2] }, model)
		end
		obstaclePart({ Name = "FlowLava", Size = Vector3.new(width - 0.4, 0.5, d - 1.4), CFrame = CFrame.new(0, 0.25, -d / 2), Color = c.Lava, Material = NEON }, model)
		obstaclePart({ Name = "FlowCore", Size = Vector3.new(width * 0.6, 0.55, d * 0.35), CFrame = CFrame.new(0, 0.27, -d / 2) * CFrame.Angles(0, math.rad(12), 0), Color = c.LavaHot, Material = NEON }, model)
		for lane = 1, span do
			local x = -width / 2 + (lane - 0.5) * width / span
			for _ = 1, 2 do
				obstaclePart({ Name = "Crust", Size = Vector3.new(rng:NextNumber(1.4, 2.6), 0.45, rng:NextNumber(1.2, 2)), CFrame = CFrame.new(x + rng:NextNumber(-3, 3), 0.32, -rng:NextNumber(1.5, d - 1.5)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = c.Basalt[3] }, model)
			end
		end
	elseif typeName == "Ledge" then
		-- Surplomb : dalle de roche au-dessus des voies (dessous à 3,6), piliers aux deux bords,
		-- gouttes de lave figées qui pendent (sans descendre sous 3,8).
		local bottom = t.Bottom :: number
		obstaclePart({ Name = "LedgeSlab", Size = Vector3.new(width + 1, 2.6, d), CFrame = CFrame.new(0, bottom + 1.3, -d / 2), Color = c.Basalt[2] }, model)
		obstaclePart({ Name = "LedgeTop", Size = Vector3.new(width + 2, 1.4, d + 1), CFrame = CFrame.new(0, bottom + 3.3, -d / 2), Color = c.BasaltRed[1] }, model)
		for _, side in { -1, 1 } do
			obstaclePart({ Name = "LedgePost", Size = Vector3.new(1.6, bottom, d), CFrame = CFrame.new(side * (width / 2 - 0.3), bottom / 2, -d / 2), Color = c.Basalt[1] }, model)
		end
		glowCrack(CFrame.new(0, bottom + 1.3, 0.05), width * 0.8, model)
	elseif typeName == "LavaGeyser" then
		-- Évent : cône de roche sombre toujours visible ; « Prep » = lave qui affleure et rougeoie ;
		-- « Jet » = colonne de lave. Pilier repère au centre, même éteint.
		for i, s in { 6.4, 4.6 } do
			obstaclePart({ Name = "Vent", Size = Vector3.new(s, 1.2, s), CFrame = CFrame.new(0, 0.6 + (i - 1) * 1.2, -d / 2), Color = c.Basalt[i] }, model)
		end
		obstaclePart({ Name = "Marker", Size = Vector3.new(1.2, 4.4, 1.2), CFrame = CFrame.new(0, 2.2, -d / 2), Color = c.BasaltRed[2] }, model)
		obstaclePart({ Name = "MarkerGlow", Size = Vector3.new(1.4, 0.8, 1.4), CFrame = CFrame.new(0, 4.6, -d / 2), Color = c.Ember, Material = NEON }, model)
		local prep = obstaclePart({ Name = "Prep", Size = Vector3.new(3.6, 0.4, 3.6), CFrame = CFrame.new(0, 2.5, -d / 2), Color = c.LavaHot, Material = NEON }, model)
		prep.Transparency = 1
		local h = t.Height :: number
		for i, size in { Vector3.new(4, h * 0.6, 4), Vector3.new(3, h * 0.3, 3), Vector3.new(6, 1.6, 6) } do
			local y = if i == 1 then h * 0.3 elseif i == 2 then h * 0.75 else h * 0.95
			local jet = obstaclePart({ Name = "Jet", Size = size, CFrame = CFrame.new(0, y, -d / 2), Color = if i == 2 then c.LavaHot else c.Lava, Material = NEON }, model)
			jet.Transparency = 1
		end
	elseif typeName == "FireBoulder" then
		-- Boule de basalte veinée de lave, flammèches : elle tourne en roulant. Pivot au centre.
		local r = (t.Height :: number) / 2
		local center = CFrame.new(0, r, -d / 2)
		obstaclePart({ Name = "Ball", Shape = Enum.PartType.Ball, Size = Vector3.one * (r * 2), CFrame = center, Color = c.Basalt[2] }, model)
		obstaclePart({ Name = "Band", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, r * 2 + 0.2, r * 2 + 0.2), CFrame = center, Color = c.Lava, Material = NEON }, model)
		obstaclePart({ Name = "Band", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, r * 2 + 0.2, r * 2 + 0.2), CFrame = center * CFrame.Angles(0, math.rad(90), 0), Color = c.LavaDark, Material = NEON }, model)
		for i = 1, 4 do
			local a = i * math.pi / 2 + 0.4
			obstaclePart({ Name = "Bump", Size = Vector3.new(2.2, 1.6, 2), CFrame = center * CFrame.Angles(a, 0, 0) * CFrame.new(rng:NextNumber(-1.5, 1.5), r - 0.3, 0), Color = c.Basalt[3] }, model)
		end
		return finish(model, center)
	elseif typeName == "Meteor" then
		-- Cercle d'alerte rouge au sol (toujours visible), sol brûlé au centre ; la roche enflammée est
		-- un sous-modèle « Rock » que TrackGenerator fait tomber.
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
		local rock = Instance.new("Model")
		rock.Name = "Rock"
		local center = CFrame.new(0, r, -d / 2)
		obstaclePart({ Name = "Ball", Shape = Enum.PartType.Ball, Size = Vector3.one * (r * 2), CFrame = center, Color = c.BasaltRed[2] }, rock)
		obstaclePart({ Name = "Flame", Size = Vector3.new(r * 1.4, r * 1.2, r * 1.4), CFrame = center * CFrame.new(0, r * 0.9, 0) * CFrame.Angles(0, math.rad(45), 0), Color = c.Lava, Material = NEON }, rock)
		obstaclePart({ Name = "Flame", Size = Vector3.new(r * 0.8, r * 1.1, r * 0.8), CFrame = center * CFrame.new(0, r * 1.8, 0), Color = c.LavaHot, Material = NEON }, rock)
		rock.WorldPivot = center
		rock.Parent = model
	elseif typeName == "Flood" then
		-- Voie envahie : fissures lumineuses en travers (toujours visibles) ; « Prep » = lave qui
		-- affleure, « Jet » = nappe de lave qui recouvre toute la voie.
		obstaclePart({ Name = "FloodRim", Size = Vector3.new(width, 0.5, 0.8), CFrame = CFrame.new(0, 0.25, -0.4), Color = c.Basalt[1] }, model)
		for i = 1, 4 do
			glowCrack(CFrame.new(rng:NextNumber(-1, 1), 0.06, -i * d / 5) * CFrame.Angles(0, math.rad(rng:NextNumber(-25, 25)), 0), width * 0.8, model)
		end
		for i = 1, 3 do
			local prep = obstaclePart({ Name = "Prep", Size = Vector3.new(width * 0.5, 0.2, 2.4), CFrame = CFrame.new(rng:NextNumber(-2, 2), 0.1, -i * d / 4), Color = c.LavaDark, Material = NEON }, model)
			prep.Transparency = 1
		end
		local sheet = obstaclePart({ Name = "Jet", Size = Vector3.new(width - 0.4, 0.5, d - 1), CFrame = CFrame.new(0, 0.25, -d / 2 - 0.3), Color = c.Lava, Material = NEON }, model)
		sheet.Transparency = 1
		local core = obstaclePart({ Name = "Jet", Size = Vector3.new(width * 0.5, 0.55, d * 0.6), CFrame = CFrame.new(0, 0.28, -d / 2), Color = c.LavaHot, Material = NEON }, model)
		core.Transparency = 1
	else
		error(`Volcano.buildObstacle : type inconnu {typeName}`)
	end
	return finish(model, CFrame.new())
end

function Volcano.buildShell(): Model
	return Common.buildShell(Volcano.Colors)
end

---------------------------------------------------------------------------
-- Décor
---------------------------------------------------------------------------

local function basaltRock(pos: Vector3, rng: Random, parent: Instance)
	local c = Volcano.Colors
	local s = rng:NextNumber(0.8, 1.9)
	local yaw = CFrame.Angles(0, rng:NextNumber(0, 1.5), 0)
	makeDecor({ Name = "Basalt", Size = Vector3.new(4.6, 2.6, 3.8) * s, CFrame = CFrame.new(pos + Vector3.new(0, 1.3 * s, 0)) * yaw, Color = pick(c.Basalt, rng), CastShadow = true }, parent)
	makeDecor({ Name = "Basalt", Size = Vector3.new(2.4, 1.8, 2.2) * s, CFrame = CFrame.new(pos + Vector3.new(2.5 * s, 0.9 * s, 0.6 * s)), Color = pick(c.BasaltRed, rng) }, parent)
	if rng:NextNumber() < 0.4 then
		makeDecor({ Name = "GlowCrack", Size = Vector3.new(3 * s, 0.25, 0.25), CFrame = CFrame.new(pos + Vector3.new(0, 1.6 * s, 0)) * yaw * CFrame.new(0, 0, -1.92 * s), Color = c.Lava, Material = NEON }, parent)
	end
end

-- Aiguille d'obsidienne (2-3 pics noirs violacés).
local function spire(pos: Vector3, rng: Random, parent: Instance)
	local c = Volcano.Colors
	for i = 1, rng:NextInteger(2, 3) do
		local h = rng:NextNumber(5, 12)
		makeDecor({
			Name = "Spire",
			Size = Vector3.new(1.8, h, 1.8),
			CFrame = CFrame.new(pos + Vector3.new(rng:NextNumber(-2, 2), h / 2, rng:NextNumber(-2, 2))) * CFrame.Angles(math.rad(rng:NextNumber(-12, 12)), math.rad(45), math.rad(rng:NextNumber(-12, 12))),
			Color = c.Obsidian[(i % 2) + 1],
			CastShadow = i == 1,
		}, parent)
	end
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
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(Volcano.Colors.LavaHot, Volcano.Colors.Ember)
	e.LightEmission = 1
	e.Size = NumberSequence.new(0.35, 0)
	e.Lifetime = NumberRange.new(1.5, 2.5)
	e.Rate = 3
	e.Speed = NumberRange.new(3, 6)
	e.SpreadAngle = Vector2.new(25, 25)
	e.EmissionDirection = Enum.NormalId.Top
	e.Parent = part
end

-- Mare de lave à bord de roche sombre (option : étincelles).
local function lavaPool(pos: Vector3, w: number, l: number, withEmbers: boolean, parent: Instance)
	local c = Volcano.Colors
	makeDecor({ Name = "PoolRim", Size = Vector3.new(w + 2, 0.6, l + 2), CFrame = CFrame.new(pos + Vector3.new(0, 0.3, 0)), Color = c.Basalt[3] }, parent)
	local lava = makeDecor({ Name = "PoolLava", Size = Vector3.new(w, 0.3, l), CFrame = CFrame.new(pos + Vector3.new(0, 0.62, 0)), Color = c.Lava, Material = NEON }, parent)
	makeDecor({ Name = "PoolCore", Size = Vector3.new(w * 0.5, 0.32, l * 0.4), CFrame = CFrame.new(pos + Vector3.new(0, 0.64, 0)), Color = c.LavaHot, Material = NEON }, parent)
	if withEmbers then
		embers(lava)
	end
end

-- Cratère fumant : anneau en gradins, lave au centre, colonne de fumée.
local function crater(pos: Vector3, rng: Random, parent: Instance)
	local c = Volcano.Colors
	local w = rng:NextNumber(14, 20)
	for i, k in { 1, 0.75 } do
		local h = 2 + i
		for _, side in { -1, 1 } do
			makeDecor({ Name = "CraterWall", Size = Vector3.new(w * k, h, 2.6), CFrame = CFrame.new(pos + Vector3.new(0, h / 2, side * (w * k / 2 - 1.3))), Color = c.Basalt[i], Studs = i == 2 }, parent)
			makeDecor({ Name = "CraterWall", Size = Vector3.new(2.6, h, w * k), CFrame = CFrame.new(pos + Vector3.new(side * (w * k / 2 - 1.3), h / 2, 0)), Color = c.Basalt[i], Studs = i == 2 }, parent)
		end
	end
	lavaPool(pos, w * 0.5, w * 0.5, rng:NextNumber() < 0.5, parent)
	smoke(pos + Vector3.new(0, 3, 0), 1.6, rng, parent)
end

-- Formation de roche sombre (empilement décalé, chapeau rougeâtre).
local function darkFormation(pos: Vector3, rng: Random, parent: Instance)
	local c = Volcano.Colors
	local y = 0
	local w = rng:NextNumber(6, 9)
	local levels = rng:NextInteger(3, 5)
	for i = 1, levels do
		local k = 1 - (i - 1) * 0.13
		local size = if i == levels then Vector3.new(w * 1.2, 2.2, w * 1.05) else Vector3.new(w * k, rng:NextNumber(3.5, 6), w * k * 0.9)
		makeDecor({
			Name = "DarkFormation",
			Size = size,
			CFrame = CFrame.new(pos + Vector3.new(rng:NextNumber(-0.8, 0.8), y + size.Y / 2, rng:NextNumber(-0.8, 0.8))),
			Color = if i == levels then pick(c.BasaltRed, rng) else c.Basalt[(i - 1) % #c.Basalt + 1],
			Studs = i == levels,
			CastShadow = i == 1,
		}, parent)
		y += size.Y
	end
end

-- Arbre calciné (tronc noir, deux branches nues).
local function charredTree(pos: Vector3, rng: Random, parent: Instance)
	local c = Volcano.Colors
	local h = rng:NextNumber(6, 9)
	local base = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, math.pi), math.rad(rng:NextNumber(-6, 6)))
	makeDecor({ Name = "CharredTrunk", Size = Vector3.new(1.2, h, 1.2), CFrame = base * CFrame.new(0, h / 2, 0), Color = c.Charred }, parent)
	for _, side in { -1, 1 } do
		makeDecor({ Name = "CharredBranch", Size = Vector3.new(3, 0.6, 0.6), CFrame = base * CFrame.new(side * 1.2, h * rng:NextNumber(0.55, 0.85), 0) * CFrame.Angles(0, 0, math.rad(side * 35)), Color = c.Charred }, parent)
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
	smoke(pos + Vector3.new(0, y + 2, 0), 4, rng, parent)
end

-- Plaque plate sur le sol (roche sur le sable, sable sur la roche) pour la transition.
local function patch(x: number, z: number, w: number, l: number, color: Color3, parent: Instance)
	makeDecor({ Name = "GroundPatch", Size = Vector3.new(w, 0.1, l), CFrame = CFrame.new(x, 0.03, z), Color = color, Studs = true }, parent)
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
				smoke(p, 2, rng, parent)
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
local function volcanoSide(side: number, u0: number, u1: number, variant: number, lava: number, rng: Random, parent: Instance)
	local L = RunConfig.segmentLength()
	local edge = RunConfig.trackHalfWidth()
	local off = edge - 15
	local nearOff = off + RunConfig.GuardianClearance
	local z0, z1 = -u0 * L, -u1 * L
	local function zIn(margin: number): number
		return rng:NextNumber(z1 + margin, z0 - margin)
	end
	local span = u1 - u0
	-- Rangée proche : rochers de basalte, aiguilles d'obsidienne, arbres calcinés (hors couloir ±31).
	local z = z0 - rng:NextNumber(4, 18)
	while z > z1 + 6 do
		local x = side * (nearOff + rng:NextNumber(22, 30))
		local r = rng:NextNumber()
		if r < 0.45 then
			basaltRock(Vector3.new(x, 0, z), rng, parent)
		elseif r < 0.8 then
			spire(Vector3.new(x, 0, z), rng, parent)
		else
			charredTree(Vector3.new(x, 0, z), rng, parent)
		end
		z -= rng:NextNumber(26, 40)
	end
	-- Rangée lointaine : cratères (variantes paires) ou formations sombres.
	z = z0 - rng:NextNumber(10, 30)
	while z > z1 + 10 do
		if variant % 2 == 0 and rng:NextNumber() < 0.4 * lava + 0.1 then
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
		basaltRock(Vector3.new(side * (off + rng:NextNumber(20, 44)), 0, zIn(5)), rng, parent)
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
		lavaPool(Vector3.new(side * (off + rng:NextNumber(34, 46)), 0, zIn(15)), rng:NextNumber(6, 10), rng:NextNumber(6, 12), rng:NextNumber() < 0.5, parent)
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
			if u > 0.8 then
				patch(side * (half + 42), z - 6, 84, 13, Volcano.Colors.GroundNear, model)
				z -= 12
			else
				for _ = 1, 2 do
					local w = 6 + u * 40
					patch(side * (half + rng:NextNumber(w / 2, 84 - w / 2)), z, w, 8 + u * 16, pick({ Volcano.Colors.GroundNear, Volcano.Colors.GroundFar, Volcano.Colors.Ash[2] }, rng), model)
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
		-- Sable : sol couvert au début (raccord avec la fin du désert), puis plaques qui s'amenuisent.
		local z = 0
		while z > -L * 0.55 do
			local u = -z / L
			if u < 0.12 then
				patch(side * (half + 42), z - 6, 84, 13, Desert.Colors.GroundNear, model)
				z -= 12
			else
				local w = math.max(4, 40 - u * 70)
				patch(side * (half + rng:NextNumber(w / 2, 84 - w / 2)), z, w, math.max(5, 20 - u * 25), pick(Desert.Colors.Sand, rng), model)
				z -= rng:NextNumber(14, 22)
			end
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
		for _, side in { -1, 1 } do
			volcanoSide(side, 0, 1, variant, 1, rng, model)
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
