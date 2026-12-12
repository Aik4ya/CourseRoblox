--!strict
-- Déplacement du coureur (IMP-008). Client uniquement (le client possède son personnage).
--
-- Contrôle cinématique : chaque pas physique, la position du personnage est calculée
-- (avance constante, voie, saut, glissade) puis appliquée. C'est précis et équitable (mêmes
-- règles que la validation des configurations) et la position se réplique normalement.
-- Les collisions avec les obstacles sont logiques : boîtes calculées depuis le plan du segment.
--
-- Phases (IMP-009) :
--   Prep : séquence de départ. Placement doux sur la voie et la marque (PrepGlideTime), posture de
--          sprinter (PrepPoseTime), puis élan : accélération de 0 à Speed sur StartMarkOffset
--          studs, jusqu'à la ligne. Commandes bloquées, aucune collision.
--   Run  : la ligne est franchie (signal LineCrossed) : course normale, commandes actives.
--
-- Collisions (IMP-030, réglages dans CollisionConfig) : jamais éliminatoires.
--   * Choc physique : recul identique vers l'arrière (KnockbackDistance), corps basculé, puis
--     reprise de la vitesse (RecoverTime) ; protection HitInvulnerability (clignote, traverse).
--   * Obstacle au sol : ralentissement temporaire identique (SlowFactor), sans recul.
--   * Une collision ne compte qu'une fois par contact (boîtes déjà touchées mémorisées tant que le
--     contact dure) : rester dans un obstacle ou y revenir pendant la protection ne relance rien.
--   * FurthestZ (z le plus avancé) pilote les obstacles animés : un recul ne les fait pas reculer.
--
-- Bonus (IMP-035, gérés par BonusManager) :
--   * Shield : charges du bouclier ; une collision (recul ou ralentissement) en consomme une, est entièrement
--     absorbée et n'est pas comptée (signal ShieldHit, IMP-074) ;
--   * Jetpack (startJetpack) : montée, vol à JetHeight sans aucune collision (voies et vitesse
--     conservées, saut / glissade ignorés), descente, puis JetLandProtection s de protection.
--
-- Délais entre mouvements (IMP-039, réglages dans RunConfig) : saut, glissade et voies ont chacun le leur.
--   * `action` met la demande en attente, `_flushInput` est le seul endroit qui l'exécute, quand le
--     délai est écoulé : marteler une touche ne contourne rien ;
--   * un saut annule une glissade ; glisser en l'air fait retomber vite, puis glisse si le délai le permet ;
--   * un recul ou un atterrissage en Jetpack remet à zéro les délais du saut et de la glissade.
--
-- Checkpoint (IMP-042) : enterCheckpoint freine jusqu'à CheckpointConfig.SlowFactor et coupe les commandes
-- (Locked) ; leaveCheckpoint les rend et relance la vitesse. Combiné aux autres ralentissements par la
-- vitesse la plus basse. Un mouvement déjà commencé se termine ; les bonus sont en pause.
--
-- Voie céleste (IMP-180) : sur les dalles (Sky), `Base` remplace le sol ; un choc ralentit, sans recul. Sans dalle
-- sous les pieds, le coureur retombe sur la piste (_falling) : l'atterrissage compte comme un choc, sans recul, puis protège.
--
-- Commandes :
--   PC     : Q / A / ← gauche, D / → droite, Z / W / ↑ / Espace saut, S / ↓ glissade
--   Mobile : glisser le doigt à gauche / droite / haut / bas

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Janitor = require(ReplicatedStorage.LihFolk.Janitor)
local Signal = require(ReplicatedStorage.LihFolk.Signal)
local BonusConfig = require(ReplicatedStorage.Shared.Run.BonusConfig)
local CheckpointConfig = require(ReplicatedStorage.Shared.Run.CheckpointConfig)
local CollisionConfig = require(ReplicatedStorage.Shared.Run.CollisionConfig)
local Difficulty = require(ReplicatedStorage.Shared.Run.Difficulty)
local Fork = require(ReplicatedStorage.Shared.Run.Fork)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local SkyPath = require(ReplicatedStorage.Shared.Run.SkyPath)
local RunnerPose = require(script.Parent.Parent.Animation.RunnerPose)
local RunCamera = require(script.Parent.RunCamera)
local SegmentManager = require(script.Parent.SegmentManager)
local StartPose = require(script.Parent.StartPose)
local TrackGenerator = require(script.Parent.TrackGenerator)

type ActiveObstacle = SegmentManager.ActiveObstacle

local FALL_GRAVITY = 2.1 -- chute des îlots : 0,55 s au lieu de 0,8 s
local FALL_TILT, FALL_TILT_TIME = -78, 0.3 -- degrés, s : bascule ventre vers le sol
local ROLL_TIME = 0.5 -- s : roulade à l'atterrissage
local ROLL_DIP = 1.3 -- studs : corps plus bas pendant la roulade

local MAX_STEP = 1 / 12 -- s : sur un téléphone à la peine, un pas plus long sauterait par-dessus pièces, blocs et obstacles

local RunnerController = {}
RunnerController.__index = RunnerController

local ACTIONS = {
	RunLeft = { Enum.KeyCode.Q, Enum.KeyCode.A, Enum.KeyCode.Left },
	RunRight = { Enum.KeyCode.D, Enum.KeyCode.Right },
	RunJump = { Enum.KeyCode.Z, Enum.KeyCode.W, Enum.KeyCode.Up, Enum.KeyCode.Space },
	RunSlide = { Enum.KeyCode.S, Enum.KeyCode.Down },
	RunBonus = { Enum.KeyCode.E }, -- bonus stocké (IMP-067)
}

export type RunnerController = typeof(setmetatable(
	{} :: {
		Z: number,
		X: number,
		Y: number,
		Lane: number,
		ForkSide: number, -- bifurcation (IMP-016) : 0 tronc, -1 piste sûre, 1 piste risquée
		Sliding: boolean,
		Hits: number,
		FurthestZ: number, -- z le plus avancé atteint (IMP-030)
		Phase: string, -- "Idle" | "Prep" | "Run"
		Transition: number, -- caméra : 0 = préparation, 1 = course
		Hit: Signal.Signal,
		Locked: boolean, -- checkpoint : commandes coupées, bonus en pause (IMP-042)
		GuardianGap: number?, -- distance du gardien (caméra, IMP-043)
		OnStep: ((number) -> ())?, -- appelé à chaque pas de course, après le déplacement (gardien)
		Pace: number, -- part de la vitesse laissée par le checkpoint (1 = normale)
		_paceFrom: number,
		_paceTo: number,
		_paceTime: number,
		_paceDuration: number,
		Captured: boolean, -- attrapé (IMP-123) : immobile, CaptureScene règle la caméra et le corps
		OneLife: boolean, -- une seule vie (RunRules, IMP-084) : le bouclier n'absorbe rien
		Shield: number, -- charges du bouclier, 0 sans bouclier (IMP-035, IMP-074)
		Flying: boolean, -- en Jetpack (la caméra suit alors toute la hauteur)
		Path: SkyPath.Path?, -- prochaine voie céleste, ou celle en cours (IMP-180)
		Sky: boolean, -- sur la voie céleste
		Aloft: boolean, -- sur la voie céleste, ou en train d'en tomber
		Base: number, -- hauteur du sol sous le coureur (0, sauf sur la voie céleste)
		SkyChanged: Signal.Signal, -- ("Up" | "Done" | "Fell" | "Left")
		_falling: boolean,
		_fallTime: number, -- chute des îlots, puis roulade (affichage)
		_rollTime: number,
		_skyUsed: boolean, -- déjà monté sur cette voie
		Warped: boolean, -- dans l'hyperespace (IMP-195) : course en pause, Hyperspace pilote le corps et la caméra
		OnWarp: ((number) -> ())?, -- pas de l'hyperespace
		WarpInput: ((string) -> ())?, -- commandes pendant l'hyperespace
		_dropping: boolean, -- retombe du ciel après l'hyperespace
		ShieldHit: Signal.Signal, -- (charges restantes)
		BonusRequested: Signal.Signal,
		JetLanded: Signal.Signal,
		_jetPhase: string?, -- "Up" | "Cruise" | "Down" | nil
		_jetTime: number, -- temps restant de la phase
		_jetDuration: number, -- durée du vol (phase Cruise)
		_jetFrom: number, -- hauteur au début de la phase
		LineCrossed: Signal.Signal,
		StartShift: number, -- départ au choix (P-004) : studs sautés au franchissement de la ligne
		_speed: number,
		_phaseTime: number,
		_sprintTime: number?,
		_glideFrom: CFrame,
		_markZ: number,
		_vy: number,
		_slideTime: number,
		_lie: number, -- corps couché : 0 debout, 1 en glissade (affichage, IMP-126)
		_slideQueued: boolean,
		_fastFall: boolean,
		_clock: number, -- temps de course (s), base des délais (IMP-039)
		_laneReady: number, -- instant où le mouvement redevient possible
		_jumpReady: number,
		_slideReady: number,
		_laneWanted: string?, -- changement de voie en attente (un seul, le dernier demandé)
		_actionWanted: string?, -- saut ou glissade en attente (le dernier demandé)
		_actionUntil: number,
		_invulnerable: number,
		_knockTime: number, -- recul : temps restant (IMP-030)
		_recoverTime: number, -- reprise de vitesse après le recul : temps restant
		_slowTime: number, -- ralentissement : temps restant (palier + reprise)
		_touching: { [ActiveObstacle]: boolean }, -- boîtes en contact (collision déjà comptée)
		_touchNext: { [ActiveObstacle]: boolean },
		_forkShift: number, -- décalage latéral appliqué à X (piste de bifurcation)
		_rootOffset: number,
		_camera: RunCamera.RunCamera?,
		_pose: StartPose.StartPose?,
		_idleTrack: AnimationTrack?,
		_character: Model,
		_humanoid: Humanoid,
		_root: BasePart,
		_track: TrackGenerator.TrackGenerator,
		_janitor: Janitor.Janitor,
		_runPose: RunnerPose.RunnerPose?,
		_boxes: { ActiveObstacle },
	},
	RunnerController
))

-- Contrôles par défaut de Roblox, s'ils sont présents dans PlayerScripts (pas toujours le cas).
-- Sans eux rien ne change : nos actions interceptent les touches (Sink) et le personnage est
-- piloté directement (PlatformStand), la marche par défaut n'a donc aucun effet pendant la course.
local function playerControls(): any?
	local playerScripts = Players.LocalPlayer:FindFirstChild("PlayerScripts")
	local playerModule = playerScripts and playerScripts:FindFirstChild("PlayerModule")
	if not playerModule or not playerModule:IsA("ModuleScript") then
		return nil
	end
	local ok, controls = pcall(function()
		return (require(playerModule) :: any):GetControls()
	end)
	return if ok then controls else nil
end

local function loadAnimation(animator: Animator?, animate: Instance?, folderName: string): AnimationTrack?
	if not animator or not animate then
		return nil
	end
	local folder = animate:FindFirstChild(folderName)
	local animation = folder and folder:FindFirstChildWhichIsA("Animation", true)
	if not animation then
		return nil
	end
	return animator:LoadAnimation(animation :: Animation)
end

function RunnerController.new(character: Model, track: TrackGenerator.TrackGenerator): RunnerController
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	assert(humanoid and root and root:IsA("BasePart"), "RunnerController : personnage incomplet")
	local rootOffset = if humanoid.RigType == Enum.HumanoidRigType.R15 then humanoid.HipHeight + root.Size.Y / 2 else 3
	local self = setmetatable({
		Z = 0,
		X = 0,
		Y = 0,
		Lane = 2,
		ForkSide = 0,
		Sliding = false,
		Hits = 0,
		FurthestZ = math.huge,
		StartShift = 0,
		Phase = "Idle",
		Transition = 0,
		Hit = Signal.new(),
		Locked = false,
		GuardianGap = nil,
		OnStep = nil,
		Pace = 1,
		_paceFrom = 1,
		_paceTo = 1,
		_paceTime = 0,
		_paceDuration = 1,
		Captured = false,
		OneLife = false,
		Shield = 0,
		Flying = false,
		Path = nil,
		Sky = false,
		Aloft = false,
		Base = 0,
		SkyChanged = Signal.new(),
		_falling = false,
		_fallTime = 0,
		_rollTime = 0,
		_skyUsed = false,
		Warped = false,
		OnWarp = nil,
		WarpInput = nil,
		_dropping = false,
		ShieldHit = Signal.new(),
		BonusRequested = Signal.new(),
		JetLanded = Signal.new(),
		_jetPhase = nil,
		_jetTime = 0,
		_jetDuration = 0,
		_jetFrom = 0,
		LineCrossed = Signal.new(),
		_speed = 0,
		_phaseTime = 0,
		_sprintTime = nil,
		_glideFrom = root.CFrame,
		_markZ = RunConfig.StartLineZ + RunConfig.StartMarkOffset,
		_vy = 0,
		_slideTime = 0,
		_lie = 0,
		_slideQueued = false,
		_fastFall = false,
		_clock = 0,
		_laneReady = 0,
		_jumpReady = 0,
		_slideReady = 0,
		_laneWanted = nil,
		_actionWanted = nil,
		_actionUntil = 0,
		_invulnerable = 0,
		_knockTime = 0,
		_recoverTime = 0,
		_slowTime = 0,
		_touching = {},
		_touchNext = {},
		_forkShift = 0,
		_rootOffset = rootOffset,
		_camera = nil,
		_pose = nil,
		_idleTrack = nil,
		_character = character,
		_humanoid = humanoid,
		_root = root,
		_track = track,
		_janitor = Janitor.new(),
		_runPose = nil,
		_boxes = {},
	}, RunnerController)
	return self
end

-- Actions (aussi appelées par les commandes tactiles et le banc de test Studio).
function RunnerController.action(self: RunnerController, name: string)
	if self.Phase ~= "Run" or self.Locked then
		return -- bloqué pendant la séquence de départ et au checkpoint
	end
	if self.Warped then
		if self.WarpInput then
			self.WarpInput(name)
		end
		return
	end
	if name == "RunBonus" then
		self.BonusRequested:Fire()
		return
	elseif name == "RunLeft" or name == "RunRight" then
		self._laneWanted = name
	elseif self._knockTime > 0 or self._jetPhase or self._falling or self._dropping or self:_gliding() then
		return -- pendant le recul, la chute ou le vol : seuls les changements de voie restent possibles
	elseif name == "RunSlide" and self.Y > self.Base then
		self._fastFall = true -- retombe vite puis glisse à l'atterrissage
		self._slideQueued = true
		self._actionWanted = nil
	elseif name == "RunJump" or name == "RunSlide" then
		self._actionWanted = name
		self._actionUntil = self._clock + RunConfig.InputBuffer
	end
	self:_flushInput()
end

-- Exécute les demandes en attente dont le délai est écoulé (IMP-039). Appelé à chaque demande, à
-- chaque pas et à l'atterrissage.
function RunnerController._flushInput(self: RunnerController)
	local now = self._clock + 1e-4 -- marge d'arrondi
	if self._laneWanted and now >= self._laneReady then
		local lane = math.clamp(self.Lane + (if self._laneWanted == "RunLeft" then -1 else 1), 1, RunConfig.LaneCount)
		self._laneWanted = nil
		if lane ~= self.Lane then -- au bord de la piste : rien ne bouge, aucun délai
			self.Lane = lane
			self._laneReady = self._clock + RunConfig.LaneCooldown
		end
	end
	local wanted = self._actionWanted
	if not wanted then
		return
	end
	if self._clock > self._actionUntil then
		self._actionWanted = nil
	elseif self.Y > self.Base or self._vy > 0 then
		return -- en l'air : attend l'atterrissage (ou expire)
	elseif wanted == "RunJump" and now >= self._jumpReady then
		self._actionWanted = nil
		self._jumpReady = self._clock + RunConfig.JumpCooldown
		self._slideTime = 0
		self._slideQueued = false
		self._vy = RunConfig.JumpVelocity
	elseif wanted == "RunSlide" and now >= self._slideReady then
		self._actionWanted = nil
		self._slideReady = self._clock + RunConfig.SlideCooldown
		self._slideTime = RunConfig.SlideDuration
	end
end

-- Saut et glissade de nouveau possibles tout de suite, demande en attente oubliée (recul, Jetpack).
function RunnerController._resetActions(self: RunnerController)
	self._jumpReady, self._slideReady = 0, 0
	self._actionWanted = nil
end

function RunnerController._bindInput(self: RunnerController)
	for name, keys in ACTIONS do
		ContextActionService:BindAction(name, function(_, state)
			if state == Enum.UserInputState.Begin then
				self:action(name)
			end
			return Enum.ContextActionResult.Sink
		end, false, table.unpack(keys))
		self._janitor:Add(function()
			ContextActionService:UnbindAction(name)
		end)
	end
	self._janitor:Add(UserInputService.TouchSwipe:Connect(function(direction: Enum.SwipeDirection, _touches: number, processed: boolean)
		if processed then
			return
		end
		if direction == Enum.SwipeDirection.Left then
			self:action("RunLeft")
		elseif direction == Enum.SwipeDirection.Right then
			self:action("RunRight")
		elseif direction == Enum.SwipeDirection.Up then
			self:action("RunJump")
		elseif direction == Enum.SwipeDirection.Down then
			self:action("RunSlide")
		end
	end))
end

local LIE_TIME = 0.27 -- s pour se coucher, et pour se relever : durée des clips SlideIn et SlideOut
local SLIDE_TILT = 70
local SLIDE_ROOT = 1.2 -- hauteur du corps couché

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local smoothstep = smooth

-- Recul : distance parcourue après `e` secondes (sortie rapide, arrêt en douceur).
local function knockOffset(e: number): number
	local u = math.clamp(e / CollisionConfig.KnockbackTime, 0, 1)
	return CollisionConfig.KnockbackDistance * (1 - (1 - u) ^ 2)
end

function RunnerController._setFlash(self: RunnerController, transparency: number)
	for _, part in self._character:GetDescendants() do
		if part:IsA("BasePart") and part ~= self._root then
			part.LocalTransparencyModifier = transparency
		end
	end
end

-- Conséquence d'une collision (IMP-030) : recul (physique) ou ralentissement (sol).
function RunnerController._impact(self: RunnerController, box: ActiveObstacle)
	local category = box.Category or "Physical"
	if category == "Ground" then
		-- Piège au sol (IMP-159) : ralentit seulement. Ni choc, ni bouclier consommé, ni créature perdue.
		self._slowTime = CollisionConfig.SlowDuration + CollisionConfig.SlowRecoverTime -- relancé, jamais cumulé
		self.Hit:Fire(box, category)
		return
	end
	if self.Shield > 0 and not self.OneLife then
		-- Bouclier (IMP-035) : collision entièrement absorbée, une charge consommée.
		self.Shield -= 1
		self._invulnerable = math.max(self._invulnerable, BonusConfig.ShieldProtection)
		self.ShieldHit:Fire(self.Shield)
		return
	end
	self.Hits += 1
	self._invulnerable = CollisionConfig.HitInvulnerability
	if self.Sky then
		self._slowTime = CollisionConfig.SlowDuration + CollisionConfig.SlowRecoverTime -- pas de recul : il ferait tomber
	else
		self._knockTime = CollisionConfig.KnockbackTime
	end
	self._recoverTime = 0
	self._slideTime = 0
	self._slideQueued = false
	self:_resetActions()
	self.Hit:Fire(box, category)
end

-- Geste du bonus activé (IMP-138). Affichage seulement.
function RunnerController.gesture(self: RunnerController, kind: string)
	if self._runPose then
		self._runPose:gesture(kind)
	end
end

-- Jetpack (IMP-035). Repris en vol : la durée repart au maximum (pas de cumul).
function RunnerController.startJetpack(self: RunnerController, duration: number)
	self._jetDuration = duration
	if self._jetPhase == "Cruise" then
		self._jetTime = duration
		return
	elseif self._jetPhase == "Up" then
		return -- la durée pleine sera appliquée en fin de montée
	end
	if self.Sky then
		self.SkyChanged:Fire("Left") -- quitte la voie céleste
	end
	self.Sky, self._falling, self._dropping, self.Base = false, false, false, 0
	self._rollTime = 0
	self._jetPhase = "Up"
	self._jetTime = BonusConfig.JetUpTime
	self._jetFrom = self.Y
	self._vy = 0
	self._fastFall = false
	self._slideTime = 0
	self._slideQueued = false
	self:_resetActions() -- aucun saut ni glissade en vol : les délais sont donc libres à l'atterrissage
end

-- Temps de vol restant (montée, vol et descente compris), 0 au sol.
function RunnerController.jetRemaining(self: RunnerController): number
	local phase = self._jetPhase
	if phase == "Up" then
		return self._jetTime + self._jetDuration + BonusConfig.JetDownTime
	elseif phase == "Cruise" then
		return self._jetTime + BonusConfig.JetDownTime
	elseif phase == "Down" then
		return self._jetTime
	end
	return 0
end

function RunnerController._stepJetpack(self: RunnerController, dt: number)
	local phase = self._jetPhase
	self._jetTime -= dt
	local H = BonusConfig.JetHeight
	if phase == "Up" then
		local u = 1 - math.max(0, self._jetTime) / BonusConfig.JetUpTime
		self.Y = self._jetFrom + (H - self._jetFrom) * smooth(u)
		if self._jetTime <= 0 then
			self._jetPhase, self._jetTime = "Cruise", self._jetDuration
		end
	elseif phase == "Cruise" then
		self.Y = H
		if self._jetTime <= 0 then
			self._jetPhase, self._jetTime = "Down", BonusConfig.JetDownTime
		end
	elseif phase == "Down" then
		local u = 1 - math.max(0, self._jetTime) / BonusConfig.JetDownTime
		self.Y = H * (1 - smooth(u))
		if self._jetTime <= 0 then
			self._jetPhase = nil
			self.Y, self._vy = 0, 0
			self._invulnerable = math.max(self._invulnerable, BonusConfig.JetLandProtection)
			self.JetLanded:Fire()
		end
	end
end

function RunnerController._checkCollisions(self: RunnerController)
	if self._jetPhase or self._falling then
		return -- en vol : aucune collision (IMP-035)
	end
	local hw, hd = RunConfig.CharacterHalfWidth, RunConfig.CharacterHalfDepth
	local feet = self.Y - self.Base
	local top = feet + (if self.Sliding then RunConfig.SlideHeight else RunConfig.StandHeight)
	local touching, nextTouch = self._touching, self._touchNext
	table.clear(nextTouch)
	local path = self.Path
	local boxes = if self.Sky and path then path.Boxes else self._track:hitboxesNear(self.Z, 6, self._boxes, self.FurthestZ)
	for _, box in boxes do
		if self.X + hw > box.MinX and self.X - hw < box.MaxX and self.Z - hd < box.FrontZ and self.Z + hd > box.BackZ then
			local hit = (box.Kind == "Wall")
				or (box.Kind == "Low" and feet < (box.Height :: number))
				or (box.Kind == "High" and top > (box.Bottom :: number))
			if hit then
				nextTouch[box] = true
				-- Nouveau contact seulement, hors protection : une collision n'est comptée qu'une fois.
				if not touching[box] and self._invulnerable <= 0 then
					self:_impact(box)
				end
			end
		end
	end
	self._touching, self._touchNext = nextTouch, touching
end

-- Part de la vitesse de course conservée (reprise après un recul, ralentissement au sol).
function RunnerController._speedFactor(self: RunnerController): number
	local factor = self.Pace
	if self._recoverTime > 0 then
		factor = math.min(factor, smoothstep(1 - self._recoverTime / CollisionConfig.RecoverTime))
	end
	local slow = self._slowTime
	if slow > 0 then
		local f = CollisionConfig.SlowFactor
		if slow < CollisionConfig.SlowRecoverTime then
			f += (1 - f) * (1 - slow / CollisionConfig.SlowRecoverTime)
		end
		factor = math.min(factor, f)
	end
	return factor
end

function RunnerController._setPace(self: RunnerController, from: number, to: number, duration: number)
	self.Pace, self._paceFrom, self._paceTo = from, from, to
	self._paceTime, self._paceDuration = 0, duration
end

function RunnerController.enterCheckpoint(self: RunnerController)
	self.Locked = true
	self._laneWanted, self._actionWanted, self._slideQueued = nil, nil, false
	-- Part de la vitesse actuelle (ralentissement ou reprise en cours) : jamais de réaccélération.
	self:_setPace(self:_speedFactor(), CheckpointConfig.SlowFactor, CheckpointConfig.SlowTime)
end

-- Dernière chance (IMP-045) déclenchée par un obstacle au sol : même protection qu'après un recul.
function RunnerController.protect(self: RunnerController)
	if self._knockTime <= 0 and self._recoverTime <= 0 then
		self._invulnerable = math.max(self._invulnerable, CollisionConfig.HitInvulnerability)
	end
end

-- Capturé par le gardien, ou obstacle touché avec une seule vie : arrêt net, en attendant la fin de course du serveur.
function RunnerController.capture(self: RunnerController)
	self.Locked, self.Captured = true, true
	self.Sliding, self._invulnerable, self._lie = false, 0, 0
	self:_setFlash(0)
end

-- Gardien tout proche, après une dernière chance : le coureur jette des coups d'œil en arrière (IMP-135).
function RunnerController.setWary(self: RunnerController, wary: boolean)
	if self._runPose then
		self._runPose.Wary = wary
	end
end

-- Corps porté par le gardien (CaptureScene), par rapport à sa place sur le parcours.
function RunnerController.setLift(self: RunnerController, lift: CFrame)
	if self._runPose then
		self._runPose.Lift = lift
	end
end

-- Attrapé : la racine reste sur le parcours (rien ne change pour le serveur), seul le corps visible est soulevé.
function RunnerController._stepCaptured(self: RunnerController, dt: number)
	self._speed, self._vy = 0, 0
	self.Y = math.max(0, self.Y - math.max(30, self.Y * 8) * dt)
	self._root.CFrame = CFrame.new(self.X, RunConfig.FloorTop + self._rootOffset + self.Y, self.Z)
	self._root.AssemblyLinearVelocity = Vector3.zero
	if self.OnStep then
		self.OnStep(dt)
	end
	if self._runPose then
		self._runPose:step(dt, "Caught", 0, 0, 0)
	end
end

function RunnerController.leaveCheckpoint(self: RunnerController)
	self.Locked = false
	self:_setPace(self.Pace, 1, CheckpointConfig.ResumeTime)
end

local CROUCH, CROUCH_TIME = 0.3, 0.25 -- prise d'élan : posture accentuée, s avant le départ
local BREATH_RATE = 9 -- rad/s

-- Séquence de départ. Renvoie true tant que le personnage est piloté par la séquence.
function RunnerController._stepPrep(self: RunnerController, dt: number): boolean
	self._phaseTime += dt
	local t = self._phaseTime
	local glide, pose = RunConfig.PrepGlideTime, RunConfig.PrepPoseTime
	local pivot = self._pose
	if t < glide + pose then
		-- Placement sur la voie et la marque, orientation vers la forêt, puis posture.
		local mark = CFrame.new(RunConfig.laneX(self.Lane), RunConfig.FloorTop + self._rootOffset, self._markZ)
		local cf = self._glideFrom:Lerp(mark, smooth(t / glide))
		self.X, self.Z = cf.X, cf.Z
		self._root.CFrame = cf
		self._root.AssemblyLinearVelocity = Vector3.zero
		if pivot then
			local ready = smooth((t - glide * 0.5) / 0.4)
			local crouch = smooth((t - (glide + pose - CROUCH_TIME)) / CROUCH_TIME)
			pivot:apply(ready + CROUCH * crouch, ready * (1 - crouch) * math.sin(t * BREATH_RATE))
		end
		return true
	end
	-- Élan : accélération jusqu'à la vitesse de course, atteinte sur la ligne.
	if not self._sprintTime then
		self._sprintTime = t
		if self._idleTrack then
			self._idleTrack:Stop(0.15)
		end
	end
	local sprint = t - (self._sprintTime :: number)
	if pivot then
		pivot:apply((1 + CROUCH) * (1 - smooth(sprint / 0.25)))
	end
	local accel = RunConfig.Speed ^ 2 / (2 * RunConfig.StartMarkOffset)
	self._speed = math.min(RunConfig.Speed, self._speed + accel * dt)
	self.Z -= self._speed * dt
	self.X = RunConfig.laneX(self.Lane)
	if self.Z <= RunConfig.StartLineZ then
		-- Ligne franchie : la course commence officiellement.
		self.Phase = "Run"
		self._speed = RunConfig.Speed
		if pivot then
			pivot:restore()
		end
		self:_shiftStart()
		self.LineCrossed:Fire()
		return false
	end
	self._root.CFrame = CFrame.new(self.X, RunConfig.FloorTop + self._rootOffset, self.Z)
	self._root.AssemblyLinearVelocity = Vector3.new(0, 0, -self._speed)
	if self._runPose then
		self._runPose:step(dt, "Run", self._speed, 0, 0)
	end
	return true
end

-- Hyperespace (IMP-195). Entrée : la course s'arrête sur place, commandes et pas passent à Hyperspace. Sortie : le coureur
-- retombe du ciel au même endroit, protégé jusqu'après l'atterrissage.
function RunnerController.warp(self: RunnerController, on: boolean, fallHeight: number?, protection: number?)
	self.Warped = on
	self._laneWanted, self._actionWanted, self._slideQueued = nil, nil, false
	self.Sliding, self._slideTime, self._lie, self._fastFall = false, 0, 0, false
	if not on then
		self.Y, self.Base, self._vy = fallHeight or 0, 0, 0
		self._dropping = (fallHeight or 0) > 0 and not self._jetPhase -- Jetpack accordé pendant l'hyperespace : il prend la suite
		self._jetFrom = self.Y
		self._invulnerable = math.max(self._invulnerable, protection or 0)
	end
end

-- Corps placé par l'hyperespace (racine du personnage, vitesse nulle) et sa pose.
function RunnerController.placeRoot(self: RunnerController, cf: CFrame, dt: number, state: RunnerPose.State, side: number)
	self._root.CFrame = cf
	self._root.AssemblyLinearVelocity = Vector3.zero
	if self._runPose then
		self._runPose:step(dt, state, 0, side, 0)
	end
end

-- Prochaine voie céleste de la course (IMP-180).
function RunnerController.setSkyPath(self: RunnerController, path: SkyPath.Path?)
	self.Path, self._skyUsed = path, false
end

-- Descente planée à la fin de la voie céleste.
function RunnerController._gliding(self: RunnerController): boolean
	local path = self.Path
	return self.Sky and path ~= nil and RunConfig.StartLineZ - self.Z >= path.DeckEnd
end

-- Voie céleste (IMP-180) : propulsion par un tremplin, hauteur du parcours, sortie et chute. Après le déplacement latéral.
function RunnerController._stepSky(self: RunnerController)
	local path = self.Path
	if not path or self.Phase ~= "Run" then
		return
	end
	local dist = RunConfig.StartLineZ - self.Z
	local height = SkyPath.heightAt(path, dist)
	if not self.Sky then
		-- Tremplin : touché seulement en sautant. Une seule montée par voie céleste.
		if not self._skyUsed and not self._jetPhase and self._knockTime <= 0 and SkyPath.onSpring(path, dist, self.X, self.Y) then
			self.Sky, self._skyUsed = true, true
			self.Base, self._vy, self._fastFall = height, SkyPath.SpringVelocity, false
			self._slideTime, self._slideQueued = 0, false
			self.SkyChanged:Fire("Up")
		end
		return
	end
	local grounded = self.Y <= self.Base + 0.01 and self._vy <= 0
	self.Base = height
	if grounded then
		self.Y = height
	end
	if dist >= path.End then
		self.Sky, self.Base = false, 0
		self._invulnerable = math.max(self._invulnerable, BonusConfig.JetLandProtection) -- retour au sol, peut-être sur un obstacle
		self.SkyChanged:Fire("Done")
	elseif grounded and not SkyPath.supports(path, dist, self.X) then
		self:_fallSky()
	end
end

function RunnerController._fallSky(self: RunnerController)
	self.Sky, self._falling, self.Base = false, true, 0
	self._vy, self._slideTime, self._slideQueued = 0, 0, false
	self._fastFall, self._fallTime = false, 0
	self.SkyChanged:Fire("Fell")
end

-- Retombé de la voie céleste : comme un choc (bouclier compris), mais sans recul.
function RunnerController._landFall(self: RunnerController)
	self._falling, self._rollTime = false, ROLL_TIME
	self._invulnerable = math.max(CollisionConfig.HitInvulnerability, BonusConfig.JetLandProtection)
	if self.Shield > 0 and not self.OneLife then
		self.Shield -= 1
		self.ShieldHit:Fire(self.Shield)
		return
	end
	self.Hits += 1
	self.Hit:Fire(nil, "Physical")
end

function RunnerController._step(self: RunnerController, dt: number)
	if self.Captured then
		self:_stepCaptured(dt)
		return
	end
	if self.Warped then
		if self.OnWarp then
			self.OnWarp(dt)
		end
		return
	end
	if self._sprintTime then
		self.Transition = math.min(1, (self._phaseTime - self._sprintTime) / RunConfig.CameraTransitionTime)
	end
	if self.Phase == "Prep" then
		if self:_stepPrep(dt) then
			if self._camera then
				self._camera:update(dt, self, self.Transition)
			end
			return
		end
		-- Ligne franchie à cette image : la suite du pas s'applique déjà (voie, caméra…).
	else
		self._phaseTime += dt
		if self.Pace ~= self._paceTo then
			self._paceTime += dt
			local u = self._paceTime / self._paceDuration
			self.Pace = if u >= 1 then self._paceTo else self._paceFrom + (self._paceTo - self._paceFrom) * smooth(u)
		end
		-- Vitesse de la zone (IMP-019) : constante dans une zone, fondue pendant les transitions.
		local speed = Difficulty.speedAt(RunConfig.metersAt(self.Z))
		if self._knockTime > 0 then
			-- Recul (IMP-030) : dans l'axe, vers l'arrière, distance identique pour tous les obstacles.
			local T = CollisionConfig.KnockbackTime
			local e0 = T - self._knockTime
			self._knockTime = math.max(0, self._knockTime - dt)
			local back = knockOffset(T - self._knockTime) - knockOffset(e0)
			self.Z += back
			self._speed = -back / math.max(dt, 1e-3)
			if self._knockTime <= 0 then
				self._recoverTime = CollisionConfig.RecoverTime
			end
		else
			local pace = speed * self:_speedFactor()
			self._recoverTime = math.max(0, self._recoverTime - dt)
			self._speed = pace
			self.Z -= pace * RunConfig.TestSpeedMultiplier * dt
		end
		self._slowTime = math.max(0, self._slowTime - dt)
	end
	self.FurthestZ = math.min(self.FurthestZ, self.Z)
	self._clock += dt
	self:_flushInput()
	-- Voie : déplacement linéaire vers le centre de la voie visée, dans le repère de la piste suivie
	-- (décalée sur le côté pendant une bifurcation).
	local localX = self.X - self._forkShift
	local shift = 0
	local dist = RunConfig.StartLineZ - self.Z
	local zone = if self.Phase == "Run" then Fork.zoneAt(dist) else nil
	if zone then
		local o = Fork.offsetAt(zone, dist)
		local center = (RunConfig.LaneCount + 1) / 2
		if self.ForkSide == 0 and dist >= zone.Start then
			if dist >= zone.NoseIn then
				-- Resté au centre jusqu'au nez du ravin (collision comptée par sa boîte) : écarté vers la
				-- piste sûre, sur sa voie intérieure (au plus près de sa position).
				self.ForkSide = Fork.SafeSide
				localX = self.X - self.ForkSide * o
				self.Lane = RunConfig.nearestLane(localX)
			elseif self.Lane ~= center then
				-- Choix : la piste du côté où il s'est déplacé ; même numéro de voie, sans saut de X.
				self.ForkSide = if self.Lane < center then Fork.SafeSide else Fork.RiskySide
				localX = self.X - self.ForkSide * o
			end
		end
		shift = self.ForkSide * o
	else
		self.ForkSide = 0
	end
	local targetX = RunConfig.laneX(self.Lane)
	local maxStep = RunConfig.LaneWidth / RunConfig.LaneChangeTime * dt
	localX += math.clamp(targetX - localX, -maxStep, maxStep)
	self.X = localX + shift
	self._forkShift = shift
	self:_stepSky()
	-- Jetpack (IMP-035), sinon saut.
	if self._jetPhase then
		if not (self.Locked and self._jetPhase == "Cruise") then -- vol en pause au checkpoint
			self:_stepJetpack(dt)
		end
	elseif self.Y > self.Base or self._vy > 0 then
		local gravity = RunConfig.Gravity * (if self._fastFall and self.Y > self.Base then RunConfig.FastFallMultiplier elseif self._falling then FALL_GRAVITY else 1)
		self._vy -= gravity * dt
		self.Y += self._vy * dt
		local path = self.Path
		if self.Y <= self.Base and self._vy <= 0 and path and self.Sky and not SkyPath.supports(path, RunConfig.StartLineZ - self.Z, self.X) then
			self:_fallSky() -- saut manqué : au-dessus d'un trou
		elseif self.Y <= self.Base and self._vy <= 0 then
			self.Y, self._vy, self._fastFall = self.Base, 0, false
			if self._falling then
				self:_landFall()
			elseif self._dropping then
				self._dropping, self._rollTime = false, ROLL_TIME -- retour de l'hyperespace : roulade, sans choc
			end
			self:_flushInput() -- saut demandé juste avant l'atterrissage
			if self._slideQueued then
				self._slideQueued = false
				self._actionWanted = "RunSlide"
				self._actionUntil = self._clock + RunConfig.InputBuffer
				self:_flushInput()
			end
		end
	end
	-- Glissade.
	self._slideTime = math.max(0, self._slideTime - dt)
	self.Sliding = self._slideTime > 0

	-- Application au personnage (identité = regard vers -Z).
	-- La glissade compte dès l'appui (collisions : self.Sliding) ; le corps, lui, se couche et se relève en douceur.
	self._lie = math.clamp(self._lie + (if self.Sliding then dt else -dt) / LIE_TIME, 0, 1)
	local lie = smooth(self._lie)
	local tilt = 0
	if self._knockTime > 0 or self._recoverTime > 0 then
		-- Impact : le corps bascule en arrière pendant le recul et se redresse pendant la reprise.
		local lean = if self._knockTime > 0
			then smooth(1 - self._knockTime / CollisionConfig.KnockbackTime + 0.5)
			else self._recoverTime / CollisionConfig.RecoverTime
		tilt = CollisionConfig.KnockbackTilt * lean
	elseif self._jetPhase then
		tilt = -14 -- penché en avant pendant le vol
	end
	-- Chute des îlots : le corps bascule vers l'avant, puis finit le tour en roulade. Un saut ou une glissade l'interrompt.
	self._rollTime = if self.Y > self.Base or self.Sliding then 0 else math.max(0, self._rollTime - dt)
	local dip = 0
	if self._falling then
		self._fallTime += dt
		local t = smooth(math.min(1, self._fallTime / FALL_TILT_TIME))
		tilt, dip = FALL_TILT * t, ROLL_DIP * t
	elseif self._rollTime > 0 then
		local t = 1 - self._rollTime / ROLL_TIME
		tilt, dip = math.lerp(FALL_TILT, -360, 1 - (1 - t) ^ 1.6), ROLL_DIP * (1 - t * t)
	end
	local height = math.lerp(self._rootOffset + self.Y - dip, SLIDE_ROOT, lie)
	self._root.CFrame = CFrame.new(self.X, RunConfig.FloorTop + height, self.Z) * CFrame.Angles(math.rad(math.lerp(tilt, SLIDE_TILT, lie)), 0, 0)
	self._root.AssemblyLinearVelocity = Vector3.new(0, self._vy, -self._speed)

	if self._runPose then
		local state: RunnerPose.State = if self.Sliding
			then "Slide"
			elseif self._knockTime > 0 or self._recoverTime > 0 then "Hit"
			elseif self._jetPhase then "Fly"
			elseif self._falling or self._dropping then "Fall"
			elseif self._rollTime > 0 then "Roll"
			elseif self.Y > self.Base or self:_gliding() then "Jump"
			elseif self._lie > 0 then "Rise"
			else "Run"
		local toLane = targetX - localX
		self._runPose:step(dt, state, self._speed, if math.abs(toLane) > 0.05 then math.sign(toLane) else 0, if self._jetPhase == "Up" then 34 elseif self._jetPhase == "Down" then -34 else self._vy)
	end

	self.Aloft = self.Sky or self._falling or self._dropping
	self.Flying = self._jetPhase ~= nil or self.Aloft
	self:_checkCollisions()
	if self._invulnerable > 0 then
		self._invulnerable -= dt
		self:_setFlash(if self._invulnerable > 0 and math.floor(self._invulnerable * 10) % 2 == 0 then 0.6 else 0)
	end

	if self.OnStep then
		self.OnStep(dt)
	end

	-- Caméra basse derrière le coureur (RunCamera), fin de la transition depuis la préparation.
	if self._camera and not self.Captured then
		self._camera:update(dt, self, self.Transition)
	end
end

-- Prend le contrôle du personnage. Avec la séquence de départ (cas normal), le joueur s'arrête
-- devant la ligne, prend la posture puis s'élance ; s'il a déjà (presque) franchi la ligne, la
-- course commence directement.
-- Centre latéral de la piste suivie à la hauteur z (monde courbé, IMP-016).
function RunnerController.centerXAt(self: RunnerController, z: number): number
	if self.ForkSide == 0 then
		return 0
	end
	local dist = RunConfig.StartLineZ - z
	local zone = Fork.zoneAt(dist)
	return if zone then self.ForkSide * Fork.offsetAt(zone, dist) else 0
end

-- Départ au choix (P-004) : ligne franchie, le coureur repart du début de la zone choisie.
function RunnerController._shiftStart(self: RunnerController)
	if self.StartShift > 0 then
		self.Z -= self.StartShift
		self._root.CFrame = CFrame.new(self.X, RunConfig.FloorTop + self._rootOffset, self.Z)
	end
end

function RunnerController.start(self: RunnerController)
	local position = self._root.Position
	self.Z = position.Z
	self.X = position.X
	self.Lane = RunConfig.nearestLane(position.X)
	self.ForkSide = 0
	self._forkShift = 0
	self._glideFrom = self._root.CFrame
	if position.Z > RunConfig.StartLineZ + 2 then
		self.Phase = "Prep"
		self._pose = StartPose.new(self._character)
		self._janitor:Add(function()
			if self._pose then
				self._pose:restore()
			end
		end)
	else
		-- Déjà sur la ligne : pas de séquence.
		self.Phase = "Run"
		self.Z = math.min(position.Z, RunConfig.StartLineZ)
		self._sprintTime = 0
		self._speed = RunConfig.Speed
		self:_shiftStart()
		task.defer(function()
			self.LineCrossed:Fire()
		end)
	end

	local controls = playerControls()
	if controls then
		controls:Disable()
		self._janitor:Add(function()
			controls:Enable()
		end)
	end

	-- Téléphone : joystick et bouton de saut Roblox masqués en course, ils captaient une partie des balayages.
	GuiService.TouchControlsEnabled = false
	self._janitor:Add(function()
		GuiService.TouchControlsEnabled = true
	end)

	local humanoid = self._humanoid
	humanoid.PlatformStand = true
	humanoid.AutoRotate = false
	self._janitor:Add(function()
		if humanoid.Parent then
			humanoid.PlatformStand = false
			humanoid.AutoRotate = true
		end
	end)

	-- Animations : RunnerPose, sauf l'attente avant le départ, reprise du script Animate du personnage.
	local animate = self._character:FindFirstChild("Animate")
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animate and animate:IsA("LocalScript") then
		animate.Enabled = false
		self._janitor:Add(function()
			animate.Enabled = true
		end)
	end
	if animator then
		for _, playing in animator:GetPlayingAnimationTracks() do
			playing:Stop(0)
		end
	end
	self._runPose = RunnerPose.new(self._character, humanoid)
	self._idleTrack = loadAnimation(animator, animate, "idle")
	if self._idleTrack and self.Phase == "Prep" then
		self._idleTrack.Looped = true
		self._idleTrack:Play(0.2)
	end
	self._janitor:Add(function()
		if self._idleTrack then
			self._idleTrack:Stop(0)
		end
	end)

	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	local runCamera = RunCamera.new()
	self._camera = runCamera
	self._janitor:Add(function()
		runCamera:Destroy()
		camera.CameraType = Enum.CameraType.Custom
		camera.CameraSubject = humanoid
	end)

	self:_bindInput()
	self._janitor:Add(RunService.PreSimulation:Connect(function(dt: number)
		self:_step(math.min(dt, MAX_STEP))
	end))
	self._janitor:Add(function()
		self:_setFlash(0)
	end)
end

function RunnerController.stop(self: RunnerController)
	self.Phase = "Idle"
	self._janitor:Cleanup()
	self.Hit:DisconnectAll()
	self.ShieldHit:DisconnectAll()
	self.BonusRequested:DisconnectAll()
	self.JetLanded:DisconnectAll()
	self.LineCrossed:DisconnectAll()
end

return RunnerController
