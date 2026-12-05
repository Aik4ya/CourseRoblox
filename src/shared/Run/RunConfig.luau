--!strict
-- Réglages du système de course (IMP-008). Partagé client / serveur.
-- Échelle validée : 1 m de jeu = 3 studs ; vitesse constante 30 studs/s (10 m/s).
-- Le parcours part de la ligne de départ (fin du couloir de la forêt) et file vers -Z.
-- Vu par le coureur (il regarde vers -Z), la voie 1 (gauche) est en -X, la voie 3 (droite) en +X.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)

local RunConfig = {
	StudsPerMeter = 3,
	Speed = 30, -- studs/s, constante (la difficulté ne vient pas de la vitesse)
	SegmentLengthMeters = 100,

	-- Voies
	LaneCount = 3,
	LaneWidth = 10,
	FloorTop = MapConfig.RunEntrance.AvenueTop, -- même hauteur que l'allée et le couloir
	StartLineZ = MapConfig.ForestGate.StartZ - MapConfig.ForestGate.Length, -- fin du couloir

	-- Fenêtre de segments autour du coureur
	SegmentsAhead = 4, -- 1 200 studs (40 s de course) toujours construits devant
	SegmentsBehind = 1,

	-- Déplacement (cinématique, piloté par le client)
	LaneChangeTime = 0.15,
	JumpVelocity = 30,
	Gravity = 75, -- sommet du saut 6 studs, temps en l'air 0,8 s (24 studs)
	FastFallMultiplier = 3, -- glisser en l'air fait retomber plus vite
	SlideDuration = 0.8,
	StandHeight = 5,
	SlideHeight = 2,
	CharacterHalfWidth = 1,
	CharacterHalfDepth = 0.8,
	HitInvulnerability = 1, -- après une collision (pas de pénalité à ce stade)

	-- Modèle d'équité utilisé pour valider les configurations d'obstacles
	ReactionTime = 0.5, -- temps de réaction laissé au joueur
	LaneChangeComfort = 0.3, -- temps « confortable » par changement de voie
	MinRowGap = 24, -- écart minimal entre deux rangées d'obstacles (studs)
	MinActionGap = 33, -- écart minimal entre deux sauts / glissades (saut = 24 studs)
	EntryGap = 45, -- écart minimal entre deux configurations : 2 voies de décalage possibles
	EdgeBuffer = 30, -- début et fin de chaque segment sans obstacle (raccord)
	IntroClearMeters = 50, -- début du premier segment sans obstacle

	-- Ligne de départ et retour au hub
	StartHalfWidth = 30, -- largeur du couloir
	StartApproach = 150, -- il faut venir du couloir pour déclencher le départ
	RestartCooldown = 2,
	HubReturnCFrame = CFrame.lookAt(Vector3.new(0, 4, -70), Vector3.new(0, 4, -200)),
	FallLimitY = -30, -- sous cette hauteur, la course s'arrête (filet de sécurité)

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

function RunConfig.trackHalfWidth(): number
	return RunConfig.LaneCount * RunConfig.LaneWidth / 2
end

return RunConfig
