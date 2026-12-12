--!strict
-- Hyperespace du portail trou noir (IMP-195, mise en scène IMP-205). Client uniquement ; règles et durées dans BlackHole,
-- Secrète tirée par le serveur.
--
-- Déroulé (IMP-205, effets du pack SoulShroud dans PackFx) :
--   1. Aspiration (INTRO) : le portail de la piste grossit, le joueur décolle en vrille vers son centre, la caméra se place
--      de trois quarts puis plonge dedans (champ de vision qui s'ouvre, flou, voile violet puis blanc).
--   2. Esquive (DodgeTime) : la scène est construite loin au-dessus de la piste, à la même distance : la course est en pause
--      (RunnerController.warp), le serveur voit le joueur immobile. Le joueur plane sur 5 voies × 3 hauteurs (saut = monter,
--      glissade = descendre) ; les débris (astéroïdes et comètes voxel de PortalProps) sortent du vortex et foncent vers lui.
--      À chaque vague, une case libre reste à un pas de la précédente : il y a toujours un chemin. Une comète vise la case du
--      joueur quand elle n'est pas la case libre. Caméra qui penche dans les virages, débris frôlés qui sifflent, touche avec
--      arrêt sur image, étincelles et éclat ; le trou noir se rapproche, et les dernières secondes accélèrent.
--   3. Attrape (CatchTime) : la caisse sort du vortex au ralenti (fin anneau de planète, poussière d'étoiles), la caméra
--      tourne autour du joueur jusqu'à le voir de face ; il l'attrape (bouffée d'étoiles, carillon doux), recule un peu,
--      puis la lève dans un rayon de lumière.
--   4. Sortie : un portail s'ouvre dans le ciel au-dessus de la piste, le joueur en tombe ; onde de choc à l'atterrissage.
-- Toutes ses vies perdues : la caisse est perdue. `onDone(caught)` rend la main à RunController.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BlackHole = require(ReplicatedStorage.Shared.Run.BlackHole)
local PackFx = require(ReplicatedStorage.Shared.Fx.PackFx)
local PortalProps = require(ReplicatedStorage.Shared.Run.PortalProps)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local VfxPresets = require(ReplicatedStorage.Shared.Run.VfxPresets)
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)
local Sfx = require(script.Parent.Parent.Sfx)
local RunnerController = require(script.Parent.RunnerController)

local Hyperspace = {}
Hyperspace.__index = Hyperspace

local ALTITUDE = 1800 -- studs au-dessus de la piste
local LEVEL_GAP = 7 -- studs entre deux hauteurs
local SPEED = 150 -- studs/s des débris
local SPAWN_DEPTH = 420 -- studs devant le joueur : ils sortent du vortex
local WAVE_GAP = { 1.0, 0.62 } -- s entre deux vagues, du début à la fin
local BLOCKED = { 5, 10 } -- cases occupées par vague (sur 15), du début à la fin
local HIT_X, HIT_Y, HIT_DEPTH = RunConfig.LaneWidth * 0.5, 3.4, 3
local SAFE_TIME = 0.9 -- s sans touche après une touche
local MOVE_TIME = 0.16 -- s pour changer de case
local DEBRIS_SIZE = 6.5 -- studs
local CHEST_SIZE = 6 -- studs
local RING_COUNT, RING_RADIUS, RING_SPEED = 6, 46, 170
local TUNNEL = 560 -- studs : longueur parcourue par les anneaux avant de revenir
local STEEL = Color3.fromRGB(138, 144, 168) -- chaînes de la caisse (portal_props.py)
local NEBULA, PINK, CYAN = Color3.fromRGB(177, 76, 255), Color3.fromRGB(255, 79, 216), Color3.fromRGB(95, 242, 255)
local KINDS = { "Rock1", "Rock2", "Rock3" }
local HOLE_Y = 16 -- studs : le trou noir et le vortex au-dessus de la tête du joueur, pour qu'on les voie
local EMERGE = 0.35 -- part du trajet pendant laquelle un débris sort du vortex vers sa case

local INTRO, PULL = 1.45, 0.9 -- s : aspiration complète, puis plongée de la caméra à partir de PULL
local WARP_IN = 0.8 -- s : le champ de vision se referme en arrivant dans l'hyperespace
local RUSH = 3 -- s : dernières secondes d'esquive, plus rapides à l'œil (traits de vitesse, champ de vision)
local HIT_STOP = 0.09 -- s réelles d'arrêt sur image après une touche
local ARRIVE, PUSH, STRUGGLE = 1.3, 0.55, 1.5 -- s de l'attrape (la levée finit à CatchTime)
local SLOWMO = 0.3 -- vitesse du temps pendant que la caisse percute le joueur

type Debris = { Root: BasePart, Kind: string, Lane: number, Level: number, Z: number, Spin: Vector3, Angle: Vector3, Done: boolean, Near: boolean }
type Scaled = { Emitter: ParticleEmitter, Size: NumberSequence }

export type Hyperspace = typeof(setmetatable(
	{} :: {
		Runner: RunnerController.RunnerController,
		_onDone: (boolean) -> (),
		_folder: Folder,
		_gui: ScreenGui,
		_flash: Frame,
		_hearts: { Frame },
		_bar: Frame,
		_base: Vector3, -- centre de la case du bas, voie du milieu
		_intro: number, -- s d'aspiration écoulées
		_portal: BasePart, -- portail de la piste, aspiré pendant l'intro
		_portalFx: { Scaled },
		_from: CFrame, -- corps et caméra au moment d'entrer
		_camFrom: CFrame,
		_t: number,
		_lane: number,
		_level: number,
		_x: number,
		_y: number,
		_hits: number,
		_safe: number,
		_shake: number,
		_kick: number, -- degrés de champ de vision ajoutés, qui retombent
		_roll: number,
		_stop: number, -- s réelles d'arrêt sur image restantes
		_nearAt: number,
		_nextWave: number,
		_safeCell: Vector2,
		_rng: Random,
		_debris: { Debris },
		_free: { [string]: { Debris } },
		_rings: { { Part: BasePart, Z: number } },
		_hole: { { Part: BasePart, CFrame: CFrame } }, -- trou noir, vortex : ils se rapprochent pendant l'esquive
		_vortexLight: PointLight,
		_streaks: { { Emitter: ParticleEmitter, Rate: number } },
		_moved: { BasePart },
		_moves: { CFrame },
		_chest: BasePart,
		_chains: { BasePart },
		_chestFx: { ParticleEmitter },
		_starPuff: ParticleEmitter,
		_beam: Beam,
		_playerFx: BasePart, -- support des effets sur le joueur
		_spark: { ParticleEmitter },
		_burst: { ParticleEmitter },
		_shock: { ParticleEmitter },
		_impact: BasePart, -- support des éclats (débris, caisse)
		_impactSpark: { ParticleEmitter },
		_impactBurst: { ParticleEmitter },
		_cue: { [string]: boolean }, -- sons et effets ponctuels déjà joués
		_loops: { AudioPlayer },
		_lost: number?, -- s depuis la dernière vie perdue
		_finished: boolean,
		_blur: BlurEffect,
		_tint: ColorCorrectionEffect,
		_ambient: () -> (), -- coupe la brume du jeu (au début de l'esquive)
		_restore: () -> (),
	},
	Hyperspace
))

-- Racine invisible ancrée, le modèle soudé dessus : un seul CFrame à écrire pour tout déplacer.
local function rig(model: Model, size: Vector3): BasePart
	local center = model:GetBoundingBox()
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Anchored, root.CanCollide, root.CanQuery, root.CanTouch, root.CastShadow = true, false, false, false, false
	root.Transparency = 1
	root.Size = size
	root.CFrame = center
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.Massless = false, false, false, false, true
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = root, d
			weld.Parent = root
		end
	end
	root.Parent = model
	model.PrimaryPart = root
	return root
end

local function voxel(name: string, size: number, parent: Instance): (Model, BasePart)
	local data = (PortalProps :: any)[name]
	local scale = size / math.max(data.Size.X, data.Size.Y, data.Size.Z)
	local model = VoxelModel.build(data, scale, CFrame.identity, parent, { CanCollide = false })
	return model, rig(model, data.Size * scale)
end

local function neon(parent: Instance, size: Vector3, color: Color3): BasePart
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Size, p.Color = size, color
	p.Parent = parent
	return p
end

local function ball(parent: Instance, size: number, color: Color3, material: Enum.Material, at: Vector3): Part
	local p = neon(parent, Vector3.one * size, color) :: Part
	p.Shape = Enum.PartType.Ball
	p.Material = material
	p.Position = at
	return p
end

local function invisible(parent: Instance, size: Vector3): BasePart
	local p = neon(parent, size, Color3.new())
	p.Transparency = 1
	return p
end

-- Cercle lumineux lisse : 4 Beams courbés en quarts de cercle (points de contrôle à 0,5523 × rayon), un large et doux,
-- un fin et vif. Tout tient sur une pièce invisible (`host`, créée si absente) : la déplacer suffit.
local function halo(parent: Instance, radius: number, width: number, color: Color3, host: BasePart?, offset: CFrame?): BasePart
	local part = host or invisible(parent, Vector3.one)
	local points = {}
	for k = 0, 3 do
		local a = k * math.pi / 2
		local attachment = Instance.new("Attachment")
		attachment.CFrame = (offset or CFrame.identity) * CFrame.new(math.cos(a) * radius, math.sin(a) * radius, 0) * CFrame.Angles(0, 0, a + math.pi / 2) -- axe X = tangente
		attachment.Parent = part
		table.insert(points, attachment)
	end
	for _, layer in { { Width = width * 3, Alpha = 0.78, Color = color }, { Width = width, Alpha = 0.1, Color = color:Lerp(Color3.new(1, 1, 1), 0.45) } } do
		for k = 1, 4 do
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = points[k], points[k % 4 + 1]
			beam.CurveSize0, beam.CurveSize1 = radius * 0.5523, radius * 0.5523
			beam.Width0, beam.Width1 = layer.Width, layer.Width
			beam.FaceCamera, beam.Segments = true, 16
			beam.LightEmission, beam.LightInfluence = 1, 0
			beam.Color = ColorSequence.new(layer.Color)
			beam.Transparency = NumberSequence.new(layer.Alpha)
			beam.Parent = part
		end
	end
	return part
end

-- Flux de particules venu du fond du tunnel vers le joueur (bord de la scène : nébuleuse, traits de vitesse, étoiles).
local function stream(parent: BasePart, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.EmissionDirection = Enum.NormalId.Back -- +Z : vers le joueur
	e.LockedToPart, e.LightInfluence, e.Shape = false, 0, Enum.ParticleEmitterShape.Box
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Rate *= VfxPresets.Quality
	e.Parent = parent
	return e
end

-- Effet du pack éteint, prêt à être tiré avec PackFx.fire.
local function burst(parent: Instance, name: string, scale: number, tint: Color3?): { ParticleEmitter }
	local list = PackFx.build(parent, name, scale, VfxPresets.Quality, tint)
	for _, e in list do
		e.Enabled = false
	end
	return list
end

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function scaled(sequence: NumberSequence, k: number): NumberSequence
	local points = {}
	for _, p in sequence.Keypoints do
		table.insert(points, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k))
	end
	return NumberSequence.new(points)
end

-- Caméra en orbite autour de `center` : angle 0 = derrière le joueur (+Z), 90° = à sa droite.
local function orbit(center: Vector3, angle: number, radius: number, height: number): Vector3
	return center + Vector3.new(math.sin(angle) * radius, height, math.cos(angle) * radius)
end

-- Portail posé sur la piste, avant l'entrée : une pièce invisible, les émetteurs du pack et l'aspiration qui converge vers
-- lui. À déplacer chaque image (courbure).
function Hyperspace.portal(parent: Instance): BasePart
	local part = Instance.new("Part")
	part.Name = "BlackHole"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(BlackHole.Size * 0.6, BlackHole.Size * 0.6, 1)
	PackFx.build(part, "Portal", BlackHole.Size / 15)
	PackFx.build(part, "Absorb", BlackHole.Size * 0.9, 0.5 * VfxPresets.Quality, PINK)
	halo(part, BlackHole.Size * 0.62, 0.5, NEBULA, part)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = PINK, 28, 3
	light.Parent = part
	part.Parent = parent
	return part
end

-- `portal` : le portail de la piste où le joueur vient d'entrer (repris et détruit par l'hyperespace), ou nil.
function Hyperspace.new(runner: RunnerController.RunnerController, onDone: (boolean) -> (), portal: BasePart?): Hyperspace
	local folder = Instance.new("Folder")
	folder.Name = "Hyperspace"
	local base = Vector3.new(0, RunConfig.FloorTop + ALTITUDE, runner.Z)
	local root = (runner :: any)._root :: BasePart
	local camera = workspace.CurrentCamera

	-- Coque noire autour de la scène (néon noir : aucun éclairage, donc aucune arête visible), le ciel du jeu ne se voit plus.
	local shell = Color3.new()
	for _, w in { { Vector3.new(400, 4, 900), Vector3.new(0, -90, -300) }, { Vector3.new(400, 4, 900), Vector3.new(0, 170, -300) }, { Vector3.new(4, 264, 900), Vector3.new(-200, 40, -300) }, { Vector3.new(4, 264, 900), Vector3.new(200, 40, -300) }, { Vector3.new(400, 264, 4), Vector3.new(0, 40, -750) }, { Vector3.new(400, 264, 4), Vector3.new(0, 40, 150) } } do
		local p = neon(folder, w[1], shell)
		p.CFrame = CFrame.new(base + w[2])
	end
	-- Fond : étoiles qui scintillent sur le mur du fond et les côtés (la profondeur de l'espace). Pas de grandes
	-- nébuleuses : à cette taille, les bords carrés de la texture se voient.
	local back = invisible(folder, Vector3.new(380, 250, 1))
	back.CFrame = CFrame.new(base + Vector3.new(0, 40, -735))
	local left, right = invisible(folder, Vector3.new(1, 240, 800)), invisible(folder, Vector3.new(1, 240, 800))
	left.CFrame, right.CFrame = CFrame.new(base + Vector3.new(-190, 40, -350)), CFrame.new(base + Vector3.new(190, 40, -350))
	for source, size in { [back] = 7, [left] = 2.5, [right] = 2.5 } do
		stream(source, {
			Texture = VfxPresets.Textures.Glint, Rate = 35, Lifetime = NumberRange.new(2, 5), Speed = NumberRange.new(0),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, size, size * 0.4), NumberSequenceKeypoint.new(1, 0) }),
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 220, 255)), LightEmission = 1, Brightness = 2,
		})
	end
	-- Trou noir au fond : sphère noire, anneau de photons et disque d'accrétion incliné, derrière le portail du pack.
	local holeParts = {}
	local hole = base + Vector3.new(0, HOLE_Y, -SPAWN_DEPTH - 75)
	local core = ball(folder, 90, Color3.new(), Enum.Material.Neon, hole)
	local photon = halo(folder, 50, 4, CYAN)
	photon.CFrame = CFrame.new(hole + Vector3.new(0, 0, 12))
	local disc = halo(folder, 75, 8, PINK)
	disc.CFrame = CFrame.new(hole) * CFrame.Angles(math.rad(74), 0, math.rad(-12))
	halo(folder, 100, 4, NEBULA, disc, CFrame.identity)
	for _, p in { core :: BasePart, photon, disc } do
		table.insert(holeParts, { Part = p, CFrame = p.CFrame })
	end
	-- Bords du tunnel : nébuleuse qui défile, traits de vitesse et étoiles, émis loin devant, autour du couloir de jeu.
	local streaks = {}
	for _, band in { { Vector3.new(0, 66, 0), Vector3.new(220, 30, 1) }, { Vector3.new(0, -54, 0), Vector3.new(220, 30, 1) }, { Vector3.new(-96, 7, 0), Vector3.new(30, 110, 1) }, { Vector3.new(96, 7, 0), Vector3.new(30, 110, 1) } } do
		local source = invisible(folder, band[2])
		source.CFrame = CFrame.new(base + band[1] + Vector3.new(0, 0, -SPAWN_DEPTH - 20))
		stream(source, {
			Texture = VfxPresets.Textures.Glow, Rate = 6, Lifetime = NumberRange.new(4.5, 5.5), Speed = NumberRange.new(110, 130),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 24), NumberSequenceKeypoint.new(1, 55) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.78), NumberSequenceKeypoint.new(0.8, 0.84), NumberSequenceKeypoint.new(1, 1) }),
			Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, NEBULA), ColorSequenceKeypoint.new(0.5, PINK), ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 70, 255)) }),
			LightEmission = 0.5, Brightness = 1, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-20, 20),
		})
		local streak = stream(source, {
			Texture = VfxPresets.Textures.Streak, Rate = 45, Lifetime = NumberRange.new(1.3), Speed = NumberRange.new(420, 480),
			Size = NumberSequence.new(3.5), Squash = NumberSequence.new(-1.5), Orientation = Enum.ParticleOrientation.VelocityParallel,
			Color = ColorSequence.new(Color3.new(1, 1, 1), CYAN), LightEmission = 1, Brightness = 2,
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.1), NumberSequenceKeypoint.new(1, 0.3) }),
		})
		table.insert(streaks, { Emitter = streak, Rate = streak.Rate })
		stream(source, {
			Texture = VfxPresets.Textures.Glint, Rate = 10, Lifetime = NumberRange.new(5), Speed = NumberRange.new(80, 110),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.5, 2.2), NumberSequenceKeypoint.new(1, 0.6) }),
			Color = ColorSequence.new(Color3.new(1, 1, 1), PINK), LightEmission = 1, Brightness = 3, Rotation = NumberRange.new(0, 45),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0), NumberSequenceKeypoint.new(1, 0.4) }),
		})
	end
	-- Vortex devant le trou noir : le grand portail du pack, d'où sortent les débris, et son aspiration.
	local vortex = invisible(folder, Vector3.new(60, 60, 1))
	vortex.Name = "Vortex"
	PackFx.build(vortex, "Portal", 7) -- plus grand, des quads de particules carrés se voient
	PackFx.build(vortex, "Absorb", 70, 0.6 * VfxPresets.Quality, NEBULA)
	vortex.CFrame = CFrame.new(base + Vector3.new(0, HOLE_Y, -SPAWN_DEPTH - 60))
	table.insert(holeParts, { Part = vortex, CFrame = vortex.CFrame })
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness = NEBULA, 60, 4
	glow.Parent = vortex

	-- Portail de la piste : repris tel quel pour l'aspiration (ou recréé devant le joueur s'il n'était pas affiché).
	local entry = portal or Hyperspace.portal(workspace)
	if not portal then
		entry.CFrame = root.CFrame * CFrame.new(0, BlackHole.Size / 2 - 2, -2)
	end
	local portalFx = {}
	for _, e in entry:GetChildren() do
		if e:IsA("ParticleEmitter") then
			table.insert(portalFx, { Emitter = e, Size = e.Size })
		end
	end

	local rng = Random.new()
	local self = setmetatable({
		Runner = runner,
		_onDone = onDone,
		_folder = folder,
		_base = base,
		_intro = 0,
		_portal = entry,
		_portalFx = portalFx,
		_from = root.CFrame,
		_camFrom = camera.CFrame,
		_t = 0,
		_lane = (RunConfig.LaneCount + 1) // 2,
		_level = 2,
		_x = RunConfig.laneX((RunConfig.LaneCount + 1) // 2),
		_y = LEVEL_GAP,
		_hits = 0,
		_safe = 0,
		_shake = 0,
		_kick = 0,
		_roll = 0,
		_stop = 0,
		_nearAt = 0,
		_nextWave = 1.2,
		_safeCell = Vector2.new((RunConfig.LaneCount + 1) // 2, 2),
		_rng = rng,
		_debris = {},
		_free = {},
		_rings = {},
		_hole = holeParts,
		_vortexLight = glow,
		_streaks = streaks,
		_moved = {},
		_moves = {},
		_chains = {},
		_chestFx = {},
		_cue = {},
		_loops = {},
		_lost = nil,
		_finished = false,
	}, Hyperspace) :: any

	-- Anneaux lumineux du tunnel, déplacés chaque image (BulkMoveTo).
	for i = 1, RING_COUNT do
		local part = halo(folder, RING_RADIUS, 1.4, ({ NEBULA, PINK, CYAN })[(i - 1) % 3 + 1])
		table.insert(self._rings, { Part = part, Z = -i * TUNNEL / RING_COUNT })
	end

	-- Caisse cosmique, rangée hors de vue jusqu'à la fin de l'esquive, avec son rayon de lumière (allumé à la levée).
	local chest, chestRoot = voxel("Chest", CHEST_SIZE, folder)
	for _, d in chest:GetDescendants() do
		if d:IsA("BasePart") and d.Color == STEEL then
			table.insert(self._chains, d)
		end
	end
	-- Effets « espace » (pas d'éclairs, et rien qui recouvre la caisse) : fin anneau de planète incliné, poussière
	-- d'étoiles autour et traînée d'étoiles quand elle file.
	halo(folder, CHEST_SIZE * 0.85, 0.15, CYAN, chestRoot, CFrame.Angles(math.rad(70), 0, math.rad(18)))
	self._chestFx = {
		stream(chestRoot, { -- poussière d'étoiles qui scintille autour
			Texture = VfxPresets.Textures.Glint, Rate = 26, Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180), Shape = Enum.ParticleEmitterShape.Sphere, LockedToPart = true,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.9), NumberSequenceKeypoint.new(1, 0) }),
			Color = ColorSequence.new(Color3.new(1, 1, 1), CYAN), LightEmission = 1, Brightness = 2,
		}),
		stream(chestRoot, { -- traînée d'étoiles laissée derrière elle (en coordonnées du monde)
			Texture = VfxPresets.Textures.Glow, Rate = 40, Lifetime = NumberRange.new(0.5), Speed = NumberRange.new(0),
			Size = NumberSequence.new(CHEST_SIZE * 0.5, 0),
			Transparency = NumberSequence.new(0.4, 1), Color = ColorSequence.new(Color3.new(1, 1, 1), NEBULA), LightEmission = 1,
		}),
	}
	for _, e in self._chestFx do
		e.Enabled = false
	end
	local low, high = Instance.new("Attachment"), Instance.new("Attachment")
	low.Position, high.Position = Vector3.new(0, CHEST_SIZE * 0.4, 0), Vector3.new(0, 140, 0)
	low.Parent, high.Parent = chestRoot, chestRoot
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = low, high
	beam.Width0, beam.Width1 = CHEST_SIZE * 1.1, CHEST_SIZE * 3
	beam.FaceCamera, beam.LightEmission, beam.LightInfluence = true, 1, 0
	beam.Color = ColorSequence.new(Color3.new(1, 1, 1), PINK)
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	beam.Enabled = false
	beam.Parent = chestRoot
	self._beam = beam
	chestRoot.CFrame = CFrame.new(base + Vector3.new(0, 0, 2000))
	self._chest = chestRoot

	-- Supports des éclats tirés en une fois : sur le joueur (suivi chaque image) et à l'endroit d'un impact.
	self._playerFx = invisible(folder, Vector3.one)
	self._spark = burst(self._playerFx, "Spark", 6)
	self._burst = burst(self._playerFx, "Burst", 9, NEBULA)
	self._shock = burst(self._playerFx, "Shock", 7, PINK)
	self._impact = invisible(folder, Vector3.one)
	self._impactSpark = burst(self._impact, "Spark", 5)
	self._starPuff = stream(self._impact, { -- bouffée d'étoiles quand il attrape la caisse
		Texture = VfxPresets.Textures.Glint, Rate = 0, Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(6, 14),
		SpreadAngle = Vector2.new(180, 180), Drag = 4, Shape = Enum.ParticleEmitterShape.Sphere,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 0) }),
		Color = ColorSequence.new(Color3.new(1, 1, 1), CYAN), LightEmission = 1, Brightness = 2,
	})
	self._impactBurst = burst(self._impact, "Burst", 7, PINK)

	-- Écran : vies, progression et voile des transitions (cachés pendant l'aspiration).
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hyperspace"
	gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = false, true, 60
	local panel = UI.new("Frame", { Name = "Panel", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Size = UDim2.fromOffset(420, 120), Visible = false }, gui)
	UI.new("UIScale", { Scale = math.clamp(camera.ViewportSize.Y / UI.HUD_HEIGHT, 0.6, 1.4) }, panel)
	UI.text(panel, "Title", "HYPERESPACE", 210, 18, 34, 5, PINK)
	self._hearts = {}
	for i = 1, BlackHole.Lives do
		table.insert(self._hearts, UI.plate(panel, `Life{i}`, 210 + (i - 2) * 56 - 22, 44, 44, 34, 10, UI.COLOR.red, 4))
	end
	self._bar = UI.bar(panel, "Progress", 40, 92, 340, 22, UI.COLOR.pink, 4)
	UI.setBar(self._bar, 0)
	local flash = UI.new("Frame", { Name = "Flash", BackgroundColor3 = Color3.fromRGB(235, 200, 255), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 20 }, gui)
	self._flash = flash
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	self._gui = gui

	-- Ambiance : teinte et flou animés pendant l'aspiration ; dans l'hyperespace, pas de brume (elle blanchirait l'espace).
	-- Tout est rendu à la sortie.
	local fov = camera.FieldOfView
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	local density, haze = if atmosphere then atmosphere.Density else 0, if atmosphere then atmosphere.Haze else 0
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "HyperspaceTint"
	tint.Parent = Lighting
	self._tint = tint
	local blur = Instance.new("BlurEffect")
	blur.Name = "HyperspaceBlur"
	blur.Size = 0
	blur.Parent = Lighting
	self._blur = blur
	self._ambient = function()
		if atmosphere then
			atmosphere.Density, atmosphere.Haze = 0, 0
		end
	end
	-- Le HUD de course (gardien, distance) est en pause : caché, sinon il chevauche les vies.
	-- lihfolk-ignore: findfirstchild-chain (stored, nil-checked below)
	local runHud = Players.LocalPlayer.PlayerGui:FindFirstChild("RunHud") :: ScreenGui?
	local hudShown = runHud ~= nil and runHud.Enabled
	if runHud then
		runHud.Enabled = false
	end
	self._restore = function()
		camera.FieldOfView = fov
		if runHud then
			runHud.Enabled = hudShown
		end
		tint:Destroy()
		blur:Destroy()
		if atmosphere then
			atmosphere.Density, atmosphere.Haze = density, haze
		end
	end

	Sfx.play("Suction", 1, 0.9)
	Sfx.play("Charge", 0.6, 0.5)
	folder.Parent = workspace
	return self
end

function Hyperspace.input(self: Hyperspace, name: string)
	if self._intro < INTRO or self._t >= BlackHole.DodgeTime or self._lost then
		return -- aspiration, ou la caisse arrive : le joueur est placé au centre
	end
	if name == "RunLeft" then
		self._lane = math.max(1, self._lane - 1)
	elseif name == "RunRight" then
		self._lane = math.min(RunConfig.LaneCount, self._lane + 1)
	elseif name == "RunJump" then
		self._level = math.min(BlackHole.Levels, self._level + 1)
	elseif name == "RunSlide" then
		self._level = math.max(1, self._level - 1)
	end
end

local function cellPosition(self: Hyperspace, lane: number, level: number): Vector3
	return self._base + Vector3.new(RunConfig.laneX(lane), (level - 1) * LEVEL_GAP, 0)
end

-- Un son ou un effet joué une seule fois par hyperespace.
local function once(self: Hyperspace, name: string): boolean
	if self._cue[name] then
		return false
	end
	self._cue[name] = true
	return true
end

-- Traînée laissée par un débris (particules en coordonnées du monde : le débris avance, elles restent derrière).
local function trail(root: BasePart, comet: boolean)
	local e = Instance.new("ParticleEmitter")
	e.Texture = VfxPresets.Textures.Glow
	e.LockedToPart, e.LightInfluence, e.LightEmission = false, 0, 1
	e.Rate = (if comet then 45 else 14) * VfxPresets.Quality
	e.Lifetime = NumberRange.new(if comet then 0.4 else 0.3)
	e.Speed = NumberRange.new(0)
	e.Size = NumberSequence.new(if comet then 3.6 else 2.6, 0)
	e.Color = if comet then ColorSequence.new(Color3.new(1, 0.85, 1), PINK) else ColorSequence.new(NEBULA)
	e.Transparency = NumberSequence.new(if comet then 0.15 else 0.6, 1)
	e.Parent = root
end

function Hyperspace._spawn(self: Hyperspace, lane: number, level: number, kind: string)
	local pool = self._free[kind]
	local d: Debris = pool and table.remove(pool) or (nil :: any)
	if not d then
		local _, root = voxel(kind, if kind == "Comet" then DEBRIS_SIZE * 0.8 else DEBRIS_SIZE * self._rng:NextNumber(0.85, 1.1), self._folder)
		trail(root, kind == "Comet")
		d = { Root = root, Kind = kind, Lane = 0, Level = 0, Z = 0, Spin = Vector3.zero, Angle = Vector3.zero, Done = false, Near = false }
	end
	local rng = self._rng
	d.Lane, d.Level, d.Z, d.Done, d.Near = lane, level, -SPAWN_DEPTH, false, false
	d.Spin = if kind == "Comet" then Vector3.zero else Vector3.new(rng:NextNumber(-3, 3), rng:NextNumber(-3, 3), rng:NextNumber(-3, 3))
	d.Angle = Vector3.new(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
	table.insert(self._debris, d)
end

-- Une vague : la case libre avance d'un pas au plus ; d'autres cases au hasard sont prises, dont celle du joueur si possible.
function Hyperspace._wave(self: Hyperspace, progress: number)
	local rng = self._rng
	local safe = self._safeCell
	local steps = { Vector2.zero, Vector2.new(1, 0), Vector2.new(-1, 0), Vector2.new(0, 1), Vector2.new(0, -1) }
	local options = {}
	for _, s in steps do
		local c = safe + s
		if c.X >= 1 and c.X <= RunConfig.LaneCount and c.Y >= 1 and c.Y <= BlackHole.Levels then
			table.insert(options, c)
		end
	end
	safe = options[rng:NextInteger(1, #options)]
	self._safeCell = safe
	local cells = {}
	for lane = 1, RunConfig.LaneCount do
		for level = 1, BlackHole.Levels do
			if Vector2.new(lane, level) ~= safe then
				table.insert(cells, Vector2.new(lane, level))
			end
		end
	end
	rng:Shuffle(cells)
	local count = math.round(math.lerp(BLOCKED[1], BLOCKED[2], progress))
	local mine = Vector2.new(self._lane, self._level)
	if mine ~= safe then
		self:_spawn(self._lane, self._level, "Comet") -- elle vise le joueur
		count -= 1
	end
	for i = 1, count do
		local c = cells[i]
		if c ~= mine then
			self:_spawn(c.X, c.Y, KINDS[rng:NextInteger(1, #KINDS)])
		end
	end
	self._vortexLight.Brightness = 12 -- le vortex crache la vague
end

function Hyperspace._hit(self: Hyperspace, at: Vector3)
	self._hits += 1
	self._safe, self._shake, self._stop, self._kick = SAFE_TIME, 0.45, HIT_STOP, self._kick + 8
	local heart = self._hearts[BlackHole.Lives - self._hits + 1]
	if heart then
		heart.BackgroundColor3 = UI.WHITE
		local gradient = heart:FindFirstChildOfClass("UIGradient")
		if gradient then
			gradient:Destroy()
		end
	end
	self._flash.BackgroundColor3 = UI.WARN
	self._flash.BackgroundTransparency = 0.55
	self._impact.CFrame = CFrame.new(at)
	PackFx.fire(self._impactSpark, 0.6)
	PackFx.fire(self._impactBurst, 0.35)
	PackFx.fire(self._spark, 0.5)
	Sfx.play("Blast", self._rng:NextNumber(0.95, 1.1), 0.7)
	if self._hits >= BlackHole.Lives then
		self._lost = 0
		self._stop = 0.35
		Sfx.play("Boom", 0.6, 0.8)
	end
end

function Hyperspace._finish(self: Hyperspace, caught: boolean)
	if not self._finished then
		self._finished = true
		self._onDone(caught)
	end
end

-- Aspiration : le joueur décolle en vrille vers le centre du portail, la caméra se met de trois quarts puis plonge dedans.
function Hyperspace._stepIntro(self: Hyperspace, dt: number)
	self._intro += dt
	local u = self._intro
	local camera = workspace.CurrentCamera
	local center = self._portal.Position
	local from = self._from

	-- Le portail grossit (×1,7) en avalant le joueur.
	local grow = 1 + 0.7 * smooth(u / INTRO)
	for _, s in self._portalFx do
		s.Emitter.Size = scaled(s.Size, grow)
	end

	-- Le joueur : soulevé vers le centre, il tourne de plus en plus vite sur lui-même puis passe le plan du portail.
	local pull = smooth(u / INTRO) ^ 1.6
	local spin = (u / INTRO) ^ 2 * math.pi * 5
	local pos = from.Position:Lerp(center, pull) + Vector3.new(math.cos(spin) * 1.2, math.sin(spin) * 0.8, 0) * (1 - pull) - Vector3.new(0, 0, 6 * smooth((u - PULL) / (INTRO - PULL)))
	self.Runner:placeRoot(CFrame.new(pos) * from.Rotation * CFrame.Angles(math.rad(-35) * pull, 0, spin), dt, "Fall", 0)

	-- Caméra : de la course vers un plan de trois quarts bas (tension), puis plongée dans le portail.
	local side = CFrame.lookAt(center + Vector3.new(11, -1.5, 19), center + Vector3.new(0, 0, -4))
	local want: CFrame
	local fov: number
	if u < PULL then
		local k = smooth(u / PULL)
		want = self._camFrom:Lerp(side, k)
		fov = math.lerp(70, 58, k)
	else
		local k = smooth((u - PULL) / (INTRO - PULL))
		want = side:Lerp(CFrame.lookAt(center + Vector3.new(0, 0, 1), center - Vector3.new(0, 0, 20)), k ^ 1.5)
		fov = math.lerp(58, 118, k)
		self._blur.Size = 22 * k
		if once(self, "plunge") then
			Sfx.play("Warp", 1, 0.8)
		end
	end
	local shake = Vector3.new(self._rng:NextNumber(-1, 1), self._rng:NextNumber(-1, 1), 0) * 0.25 * u
	camera.CFrame = want + shake
	camera.FieldOfView = fov
	local tint = self._tint
	local k = smooth(u / INTRO)
	tint.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(215, 170, 255), k)
	tint.Saturation, tint.Contrast, tint.Brightness = 0.5 * k, 0.3 * k, 0.15 * k
	self._flash.BackgroundColor3 = Color3.new(1, 1, 1)
	self._flash.BackgroundTransparency = 1 - smooth((u - (INTRO - 0.25)) / 0.25)

	if u >= INTRO then
		-- Bascule dans l'hyperespace : le portail de la piste disparaît, l'ambiance de l'espace s'installe.
		self._portal:Destroy()
		self._ambient()
		tint.TintColor, tint.Saturation, tint.Contrast, tint.Brightness = Color3.fromRGB(235, 215, 255), 0.25, 0.12, 0
		self._flash.BackgroundTransparency = 0
		-- lihfolk-ignore: findfirstchild-chain (stored, nil-checked below)
		local panel = self._gui:FindFirstChild("Panel") :: Frame?
		if panel then
			panel.Visible = true
		end
		Sfx.play("ShatterGrand", 1, 0.7)
		for _, name in { "Rumble", "Roar" } do
			local loop = Sfx.play(name, if name == "Roar" then 1.25 else 1, if name == "Roar" then 0.3 else 0.5)
			if loop then
				loop.Looping = true
				table.insert(self._loops, loop)
			end
		end
	end
end

-- Un pas de l'hyperespace (RunnerController.OnWarp).
function Hyperspace.step(self: Hyperspace, dt: number)
	if self._finished then
		return
	end
	if self._intro < INTRO then
		self:_stepIntro(dt)
		return
	end
	local real = dt
	-- Arrêt sur image après une touche, ralenti pendant que la caisse percute le joueur.
	local c = self._t - BlackHole.DodgeTime
	if self._stop > 0 then
		self._stop -= real
		dt *= 0.08
	elseif c > ARRIVE - 0.3 and c < ARRIVE + 0.12 and not self._lost then
		dt *= SLOWMO
	end
	self._t += dt
	local t = self._t
	local base = self._base
	local catching = t >= BlackHole.DodgeTime and not self._lost
	if catching then
		self._lane, self._level = (RunConfig.LaneCount + 1) // 2, 2
	end
	local progress = math.min(1, t / BlackHole.DodgeTime)

	-- Joueur : glisse vers sa case.
	local target = cellPosition(self, self._lane, self._level)
	local rate = (RunConfig.LaneWidth / MOVE_TIME) * dt
	local dx = math.clamp(target.X - self._x, -rate, rate)
	self._x += dx
	self._y += math.clamp(target.Y - base.Y - self._y, -rate, rate)
	self._safe = math.max(0, self._safe - dt)

	-- Vagues de débris, jusqu'à ce que les dernières arrivent pile à la fin de l'esquive.
	if not self._lost and t >= self._nextWave and t < BlackHole.DodgeTime - SPAWN_DEPTH / SPEED then
		self:_wave(progress)
		self._nextWave = t + math.lerp(WAVE_GAP[1], WAVE_GAP[2], progress)
	end
	UI.setBar(self._bar, progress)
	self._vortexLight.Brightness = math.max(4, self._vortexLight.Brightness - real * 20)
	-- Dernières secondes : plus de traits de vitesse.
	local rush = smooth((t - (BlackHole.DodgeTime - RUSH)) / 1) * (if catching then 0 else 1)
	for _, s in self._streaks do
		s.Emitter.Rate = s.Rate * (1 + 1.5 * rush)
	end

	local moved, moves = self._moved, self._moves
	table.clear(moved)
	table.clear(moves)
	local px, py = self._x, base.Y + self._y
	for i = #self._debris, 1, -1 do
		local d = self._debris[i]
		local before = d.Z
		d.Z += SPEED * dt
		d.Angle += d.Spin * dt
		local cell = cellPosition(self, d.Lane, d.Level)
		if not d.Done and math.abs(d.Z) <= HIT_DEPTH then
			if self._safe <= 0 and not self._lost and math.abs(cell.X - px) < HIT_X and math.abs(cell.Y - py) < HIT_Y then
				d.Done = true
				d.Z = 1000 -- brisé : rangé tout de suite
				self:_hit(Vector3.new(cell.X, cell.Y, base.Z - 2))
			end
		elseif d.Z > HIT_DEPTH then
			d.Done = true
		end
		-- Frôlé : il passe sur une case voisine du joueur.
		if before < 0 and d.Z >= 0 and d.Z < 1000 and not d.Near and math.abs(cell.X - px) < RunConfig.LaneWidth * 1.6 and math.abs(cell.Y - py) < LEVEL_GAP * 1.5 then
			d.Near = true
			if os.clock() > self._nearAt + 0.14 then
				self._nearAt = os.clock()
				self._kick += 2.5
				Sfx.play("Whoosh", self._rng:NextNumber(0.9, 1.2), 0.35)
			end
		end
		if d.Z > 14 then -- rangé après le joueur, avant la caméra (21 studs derrière) : il ne lui passe pas au travers
			table.remove(self._debris, i)
			self._free[d.Kind] = self._free[d.Kind] or {}
			table.insert(self._free[d.Kind], d)
			table.insert(moved, d.Root)
			table.insert(moves, CFrame.new(base + Vector3.new(0, 0, 2000)))
		else
			-- Il jaillit du vortex puis file sur sa case (les touches se jugent sur la case : rien ne change pour le jeu).
			local out = smooth((d.Z + SPAWN_DEPTH) / (SPAWN_DEPTH * EMERGE))
			table.insert(moved, d.Root)
			table.insert(moves, CFrame.new(math.lerp(base.X, cell.X, out), math.lerp(base.Y + HOLE_Y, cell.Y, out), base.Z + d.Z) * CFrame.fromOrientation(d.Angle.X, d.Angle.Y, d.Angle.Z))
		end
	end
	for i, ring in self._rings do
		ring.Z += RING_SPEED * (1 + rush) * dt
		if ring.Z > 80 then
			ring.Z -= TUNNEL
		end
		table.insert(moved, ring.Part)
		table.insert(moves, CFrame.new(base + Vector3.new(0, 7, ring.Z)) * CFrame.Angles(math.sin(t * 0.9 + i) * 0.18, math.cos(t * 0.7 + i) * 0.18, 0))
	end
	-- Le trou noir se rapproche au fil de l'esquive.
	for _, h in self._hole do
		table.insert(moved, h.Part)
		table.insert(moves, h.CFrame + Vector3.new(0, 0, 45 * smooth(progress)))
	end

	-- Caisse : arrive en tournoyant au ralenti, percute le joueur, il se débat, puis la lève.
	local body = CFrame.new(px, py, base.Z)
	self._playerFx.CFrame = body
	local state: any, side = "Fly", if math.abs(dx) > 1e-3 then math.sign(dx) else 0
	local center = Vector3.new(px, py, base.Z)
	local look = Vector3.new(px, py + 1, base.Z - 30)
	local camPos = center + Vector3.new(0, 5.5, 21)
	local fov = 80 + 5 * progress + 6 * rush
	local roll = 0
	if catching then
		c = t - BlackHole.DodgeTime
		local chest: CFrame
		if c < ARRIVE then
			local u = smooth(c / ARRIVE)
			local from = Vector3.new(base.X, base.Y + HOLE_Y, base.Z - SPAWN_DEPTH - 60) -- elle sort du vortex
			chest = CFrame.new(from:Lerp(Vector3.new(px, py + 1, base.Z - 3), u)) * CFrame.Angles(c * 7, c * 11, 0)
			look = Vector3.new(px, py + 1, math.lerp(base.Z - 30, base.Z - 3, u))
			camPos = orbit(center, math.rad(65) * u, math.lerp(21, 13, u), math.lerp(5.5, 3.5, u))
			fov = math.lerp(85, 70, u)
			if once(self, "arrive") then
				for _, e in self._chestFx do
					e.Enabled = true
				end
				Sfx.play("ChargeGrand", 1, 0.6)
				Sfx.play("Whoosh", 0.55, 0.7)
			end
		else
			local k = c - ARRIVE
			if once(self, "impact") then
				self._shake, self._kick = 0.25, self._kick + 5
				self._flash.BackgroundColor3 = Color3.new(1, 1, 1)
				self._flash.BackgroundTransparency = 0.75
				self._impact.CFrame = CFrame.new(px, py + 1, base.Z - 2)
				self._starPuff:Emit(math.round(40 * VfxPresets.Quality))
				self._chestFx[2].Enabled = false -- traînée : elle s'empilerait sur la caisse tenue et la cacherait
				Sfx.play("Reveal", 1, 0.8) -- un seul carillon doux : il attrape la caisse, il ne la casse pas
			end
			local push = smooth(k / PUSH)
			local flip = -math.pi * 2 * smooth(k / (PUSH + 0.1))
			local wobble = if k > PUSH then math.sin(k * 26) * math.rad(22) * math.max(0, 1 - (k - PUSH) / STRUGGLE) else 0
			local lift = smooth((k - PUSH - STRUGGLE * 0.6) / 0.5)
			body = CFrame.new(px + wobble * 2, py + lift * 1.5, base.Z + 7 * push) * CFrame.Angles(flip, wobble * 0.5, wobble)
			chest = body * CFrame.new(math.sin(k * 31) * 0.6 * (1 - lift), 0.4 + 3.6 * lift, -2.4 * (1 - lift)) * CFrame.Angles(0, math.sin(k * 17) * 0.4 * (1 - lift), 0)
			state = if k < PUSH then "Hit" elseif lift > 0 then "Jump" else "Fly"
			local glowing = math.clamp((k - PUSH) / STRUGGLE, 0, 1)
			for _, part in self._chains do
				part.Material = if glowing > 0.3 then Enum.Material.Neon else Enum.Material.SmoothPlastic
				part.Color = STEEL:Lerp(PINK, glowing)
			end
			-- Caméra : continue de tourner jusqu'à voir le joueur de face, puis lève les yeux vers la caisse.
			local bodyPos = body.Position
			local turn = smooth(k / (PUSH + STRUGGLE))
			camPos = orbit(Vector3.new(px, py, base.Z + 7 * push), math.rad(65 + 100 * turn + 15 * lift), math.lerp(13, 10, turn), math.lerp(3.5, 1.2, turn))
			look = bodyPos + Vector3.new(0, 1.5 + 3 * lift, 0)
			fov = math.lerp(70, 62, lift)
			if lift > 0 then
				self._beam.Enabled = true
				self._beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - 0.9 * lift), NumberSequenceKeypoint.new(1, 1) })
				if once(self, "lift") then
					self._impact.CFrame = chest
					self._starPuff:Emit(math.round(25 * VfxPresets.Quality))
					Sfx.play("Sparkle", 1, 0.4)
				end
			end
			if c >= BlackHole.CatchTime - 0.3 then
				self._flash.BackgroundColor3 = Color3.new(1, 1, 1)
				self._flash.BackgroundTransparency = math.min(self._flash.BackgroundTransparency, 1 - (c - (BlackHole.CatchTime - 0.3)) / 0.3)
			end
			if c >= BlackHole.CatchTime then
				self:_finish(true)
				return
			end
		end
		table.insert(moved, self._chest)
		table.insert(moves, chest)
	elseif self._lost then
		self._lost = (self._lost :: number) + dt
		state = "Fall"
		body = body * CFrame.Angles(math.rad(-40) * smooth(self._lost :: number / 0.4), 0, 0)
		self._tint.Saturation = -0.6 * smooth(self._lost :: number / 0.5)
		if (self._lost :: number) > 0.9 then
			self:_finish(false)
			return
		end
	else
		local lean = -dx / math.max(rate, 1e-3)
		body = body * CFrame.Angles(math.rad(-18), 0, lean * math.rad(18))
		roll = lean * math.rad(5) -- la caméra penche un peu dans le virage, sans gêner la lecture des débris
	end
	workspace:BulkMoveTo(moved, moves, Enum.BulkMoveMode.FireCFrameChanged)
	self.Runner:placeRoot(body, dt, state, side)

	-- Caméra : derrière le joueur (en orbite pendant l'attrape), légère respiration, secousse et coup de zoom après un choc.
	self._shake = math.max(0, self._shake - real)
	self._kick = math.max(0, self._kick - real * 25)
	self._roll = math.lerp(self._roll, roll, math.min(1, real * 6))
	local rng = self._rng
	local shake = if self._shake > 0 then Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), 0) * self._shake * 2.4 else Vector3.zero
	local breath = Vector3.new(math.sin(t * 1.3) * 0.25, math.sin(t * 1.7) * 0.18, 0)
	local camera = workspace.CurrentCamera
	local want = CFrame.lookAt(camPos + shake + breath, look) * CFrame.Angles(0, 0, self._roll)
	camera.CFrame = if t < 0.05 then want else camera.CFrame:Lerp(want, math.min(1, real * 7))
	-- Arrivée : le champ de vision très ouvert de la plongée se referme, le flou s'efface.
	local warpIn = smooth(t / WARP_IN)
	camera.FieldOfView = math.lerp(118, fov + self._kick, warpIn)
	self._blur.Size = 22 * (1 - smooth(t / 0.5))
	local flash = self._flash
	flash.BackgroundTransparency = math.min(1, flash.BackgroundTransparency + real * 1.6)
end

-- Fin : la scène disparaît, le voile blanc s'efface pendant que le joueur tombe d'un portail ouvert dans le ciel.
function Hyperspace.Destroy(self: Hyperspace)
	self._finished = true
	self._restore()
	for _, loop in self._loops do
		loop.Looping = false
		loop:Stop()
	end
	if self._portal.Parent then
		self._portal:Destroy() -- sortie avant la fin de l'aspiration
	end
	self._folder:Destroy()
	local gui, flash = self._gui, self._flash
	for _, child in gui:GetChildren() do
		if child ~= flash then
			child:Destroy()
		end
	end
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 0
	task.spawn(function()
		for a = 0, 1, 0.05 do
			flash.BackgroundTransparency = a
			task.wait(0.03)
		end
		gui:Destroy()
	end)

	-- Portail de sortie au-dessus du joueur (il tombe de BlackHole.FallHeight), qui se referme ; onde de choc à l'atterrissage.
	local runner = self.Runner
	local root = (runner :: any)._root :: BasePart
	local exit = Hyperspace.portal(workspace)
	exit.CFrame = CFrame.new(runner.X, RunConfig.FloorTop + BlackHole.FallHeight + 3, runner.Z) * CFrame.Angles(math.rad(90), 0, 0)
	local burstFx = burst(exit, "Burst", 12, NEBULA)
	PackFx.fire(burstFx, 0.6)
	Sfx.play("Warp", 0.8, 0.7)
	task.delay(0.6, function()
		for _, e in exit:GetDescendants() do
			if e:IsA("ParticleEmitter") then
				e.Enabled = false
			end
		end
	end)
	task.delay(2.5, exit.Destroy, exit)
	task.spawn(function()
		local start = os.clock()
		task.wait(0.3)
		while runner.Aloft and os.clock() - start < 4 do
			task.wait()
		end
		if os.clock() - start >= 4 or not root.Parent then
			return
		end
		local spot = Instance.new("Part")
		spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch, spot.Transparency = true, false, false, false, 1
		spot.Size = Vector3.one
		spot.CFrame = CFrame.new(root.Position - Vector3.new(0, 2, 0))
		local shock = burst(spot, "Shock", 8, PINK)
		spot.Parent = workspace
		PackFx.fire(shock, 1)
		Sfx.play("Boom", 1.2, 0.5)
		task.delay(1.5, spot.Destroy, spot)
	end)
end

return Hyperspace
