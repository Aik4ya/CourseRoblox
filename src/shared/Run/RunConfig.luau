--!strict
-- Réglages du système de course (IMP-008). Partagé client / serveur.
-- Échelle validée : 1 m de jeu = 3 studs ; vitesse constante 30 studs/s (10 m/s).
-- Le parcours part de la ligne de départ (bord nord de l'île, IMP-012) et file vers -Z.
-- Vu par le coureur (il regarde vers -Z), la voie 1 (gauche) est en -X, la voie 5 (droite) en +X ;
-- la voie 3 (centrale) est en x = 0, dans l'axe de l'allée et du départ.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)

local RunConfig = {
	StudsPerMeter = 3,
	Speed = 30, -- studs/s en zone 1 ; monte ensuite lentement jusqu'à Difficulty.MaxSpeed (IMP-019)
	TestSpeedMultiplier = 1, -- banc de test Studio uniquement : accélère le coureur sans changer les plans
	SegmentLengthMeters = 100,

	-- Voies
	LaneCount = 5, -- 1 voie centrale, 2 à gauche, 2 à droite (IMP-011)
	LaneWidth = 10,
	FloorTop = MapConfig.RunEntrance.AvenueTop, -- même hauteur que l'allée
	StartLineZ = MapConfig.StartLine.Z, -- bord nord de l'île (fin du couloir avant IMP-012)

	-- Fenêtre de segments autour du coureur
	SegmentsAhead = 4, -- 1 200 studs (40 s de course) toujours construits devant
	SegmentsBehind = 1,
	PreviewSegments = 3, -- dans le hub, segments affichés derrière la ligne (sans obstacle) : la forêt se voit loin (IMP-012)

	-- Déplacement (cinématique, piloté par le client)
	LaneChangeTime = 0.15,
	JumpVelocity = 30,
	Gravity = 75, -- sommet du saut 6 studs, temps en l'air 0,8 s (24 studs)
	FastFallMultiplier = 3, -- glisser en l'air fait retomber plus vite
	SlideDuration = 0.8,
	-- Délais entre deux mouvements (IMP-039), comptés du début de l'un au début du suivant.
	JumpCooldown = 1.0, -- 0,2 s au sol après un saut complet
	SlideCooldown = 1.4, -- 0,6 s de pause après la glissade
	LaneCooldown = 0.15, -- commun à gauche et droite : une voie à la fois
	InputBuffer = 0.2, -- saut / glissade demandé un peu trop tôt : gardé ce temps, puis exécuté dès que possible
	StandHeight = 5,
	SlideHeight = 2,
	CharacterHalfWidth = 1,
	CharacterHalfDepth = 0.8,
	-- Conséquences des collisions (recul, ralentissement, protection) : CollisionConfig (IMP-030).

	-- Modèle d'équité utilisé pour valider les configurations d'obstacles
	ReactionTime = 0.5, -- temps de réaction laissé au joueur
	LaneChangeComfort = 0.3, -- temps « confortable » par changement de voie
	MinRowGap = 24, -- écart minimal entre deux rangées d'obstacles (studs)
	MinActionGap = 33, -- écart minimal entre deux sauts / glissades (saut = 24 studs)
	EntryGap = 57, -- écart minimal entre deux configurations : 4 voies de décalage possibles (IMP-011)
	TightEntryGap = 42, -- le même, resserré quand le passage suivant est proche (IMP-125) : 1,4 s, délai de la glissade
	EdgeBuffer = 30, -- début et fin de chaque segment sans obstacle (raccord)
	CheckpointClear = 90, -- studs libres (obstacles, pièces, bonus) au début de chaque zone suivante, étirés comme le segment (IMP-042)
	IntroClearMeters = 50, -- début du premier segment sans obstacle

	-- Ligne de départ et retour au hub
	StartHalfWidth = 30, -- demi-largeur du passage de la ligne (entre les flancs des collines)
	StartApproach = 150, -- il faut venir de l'allée (côté île) pour déclencher le départ
	RestartCooldown = 2,
	HubReturnCFrame = CFrame.lookAt(Vector3.new(0, 4, -70), Vector3.new(0, 4, -200)),
	GuardianClearance = 6, -- arbres proches écartés d'autant : couloir libre de ±31 studs (futur gardien)
	FallLimitY = -30, -- sous cette hauteur, la course s'arrête (filet de sécurité)

	-- Séquence de départ (IMP-009) : zone devant la ligne → arrêt, posture, élan, franchissement.
	PrepZoneDepth = 15, -- entrer dans les 15 derniers studs avant la ligne déclenche la séquence
	StartMarkOffset = 10, -- le joueur s'arrête à 10 studs de la ligne
	PrepGlideTime = 0.35, -- placement doux sur la voie et la marque
	PrepPoseTime = 1.0, -- posture de sprinter
	PrepTimeout = 5, -- sans franchissement dans ce délai, le serveur annule la séquence
	-- (l'élan accélère de 0 à Speed sur StartMarkOffset studs, soit environ 0,67 s)

	-- Caméra (IMP-009) : basse, légère contre-plongée, transitions lissées.
	CameraPrepYaw = 150, -- degrés autour du joueur pendant la préparation (trois quarts face)
	CameraPrepDistance = 9,
	CameraPrepHeight = 1.6, -- au-dessus du sol : contre-plongée sur le personnage
	CameraPrepFov = 60,
	CameraRunDistance = 14, -- derrière le joueur
	CameraDangerDistance = 22, -- recul quand le gardien est proche (IMP-043) : ses mains entrent par les côtés
	CameraDangerGap = { 45, 20 }, -- studs du gardien : début et fin du recul
	CameraLastDistance = 27, -- dernière chance (IMP-045) : toujours devant le corps du gardien (LastGap + bras = 29)
	CameraLastRise = 2, -- studs plus haut
	CameraLastGap = { 20, 6 },
	CameraRunHeight = 9, -- au-dessus du sol (11 avant IMP-009, 7,5 avant IMP-010) : horizon nettement au-dessus de la tête
	CameraRunLookHeight = 5, -- hauteur du point visé à 40 studs devant (8,5 avant IMP-010 : regard abaissé d'environ 4°, le personnage garde sa place à l'écran)
	CameraRunFov = 80,
	CameraFollowEye = 0.85, -- part du décalage latéral du joueur suivie par la caméra (0,7 avant IMP-011)
	CameraFollowLook = 0.9, -- idem pour le point visé (0,8 avant IMP-011)
	CameraIntroTime = 0.6, -- caméra du hub → caméra de préparation
	CameraTransitionTime = 1.4, -- préparation → course (commence avec l'élan)

	-- Monde courbé (IMP-009) : le parcours s'abaisse avec la distance devant le joueur, ce qui
	-- arrondit l'horizon (Roblox n'a pas de vrai fisheye). Purement visuel : collisions inchangées.
	BendStart = 40, -- studs devant le joueur sans aucune courbure
	BendRadius = 500, -- rayon de la courbure devant (plus petit = horizon plus proche)
	BendSideFactor = 2, -- les côtés se courbent 2 fois plus vite : horizon arrondi
	BendSideOffset = 10, -- sur les côtés, distance comptée depuis x = ±10 : les 5 voies restent droites près
	-- du joueur et le décor (décalé d'autant) se courbe comme avec 3 voies (IMP-011)
	BendStrip = 25, -- longueur des tronçons rigides (segment = 12 tronçons)
	BendRampTime = 1.0, -- montée progressive de la courbure après la ligne
	BendMidRange = 120, -- au-delà, mise à jour une image sur 2
	BendNearRange = 250, -- au-delà (sous l'horizon), mise à jour une image sur 4

	-- Contrôles serveur
	SpeedTolerance = 1.2,
	DistanceSlack = 30, -- studs

	-- Divers
	ParkingCFrame = CFrame.new(0, -2000, 0), -- objets recyclés en attente
}

function RunConfig.segmentLength(): number
	return RunConfig.SegmentLengthMeters * RunConfig.StudsPerMeter
end

-- Abscisse du centre d'une voie (1 = gauche, 2 = centre, 3 = droite).
function RunConfig.laneX(lane: number): number
	return (lane - (RunConfig.LaneCount + 1) / 2) * RunConfig.LaneWidth
end

-- Distance (m) parcourue sur le parcours pour une position z.
function RunConfig.metersAt(z: number): number
	return (RunConfig.StartLineZ - z) / RunConfig.StudsPerMeter
end

-- z du début du segment i (0 = segment de la ligne de départ).
function RunConfig.segmentStartZ(index: number): number
	return RunConfig.StartLineZ - index * RunConfig.segmentLength()
end

-- Voie la plus proche d'une abscisse.
function RunConfig.nearestLane(x: number): number
	local best, bestDist = 2, math.huge
	for lane = 1, RunConfig.LaneCount do
		local d = math.abs(RunConfig.laneX(lane) - x)
		if d < bestDist then
			best, bestDist = lane, d
		end
	end
	return best
end

function RunConfig.trackHalfWidth(): number
	return RunConfig.LaneCount * RunConfig.LaneWidth / 2
end

return RunConfig
