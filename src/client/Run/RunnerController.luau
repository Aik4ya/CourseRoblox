--!strict
-- Déplacement du coureur (IMP-008). Client uniquement (le client possède son personnage).
--
-- Contrôle cinématique : chaque pas physique, la position du personnage est calculée
-- (avance constante, voie, saut, glissade) puis appliquée. C'est précis et équitable (mêmes
-- règles que la validation des configurations) et la position se réplique normalement.
-- Les collisions avec les obstacles sont logiques : boîtes calculées depuis le plan du segment.
--
-- Commandes :
--   PC     : Q / A / ← gauche, D / → droite, Z / W / ↑ / Espace saut, S / ↓ glissade
--   Mobile : glisser le doigt à gauche / droite / haut / bas

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Janitor = require(ReplicatedStorage.LihFolk.Janitor)
local Signal = require(ReplicatedStorage.LihFolk.Signal)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local TrackGenerator = require(script.Parent.TrackGenerator)
local SegmentManager = require(script.Parent.SegmentManager)

type ActiveObstacle = SegmentManager.ActiveObstacle

local RunnerController = {}
RunnerController.__index = RunnerController

local ACTIONS = {
	RunLeft = { Enum.KeyCode.Q, Enum.KeyCode.A, Enum.KeyCode.Left },
	RunRight = { Enum.KeyCode.D, Enum.KeyCode.Right },
	RunJump = { Enum.KeyCode.Z, Enum.KeyCode.W, Enum.KeyCode.Up, Enum.KeyCode.Space },
	RunSlide = { Enum.KeyCode.S, Enum.KeyCode.Down },
}

export type RunnerController = typeof(setmetatable(
	{} :: {
		Z: number,
		X: number,
		Y: number,
		Lane: number,
		Sliding: boolean,
		Hits: number,
		Hit: Signal.Signal,
		_vy: number,
		_slideTime: number,
		_slideQueued: boolean,
		_fastFall: boolean,
		_invulnerable: number,
		_camX: number,
		_rootOffset: number,
		_character: Model,
		_humanoid: Humanoid,
		_root: BasePart,
		_track: TrackGenerator.TrackGenerator,
		_janitor: Janitor.Janitor,
		_runTrack: AnimationTrack?,
		_jumpTrack: AnimationTrack?,
		_boxes: { ActiveObstacle },
		_running: boolean,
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
		Sliding = false,
		Hits = 0,
		Hit = Signal.new(),
		_vy = 0,
		_slideTime = 0,
		_slideQueued = false,
		_fastFall = false,
		_invulnerable = 0,
		_camX = 0,
		_rootOffset = rootOffset,
		_character = character,
		_humanoid = humanoid,
		_root = root,
		_track = track,
		_janitor = Janitor.new(),
		_runTrack = nil,
		_jumpTrack = nil,
		_boxes = {},
		_running = false,
	}, RunnerController)
	return self
end

-- Actions (aussi appelées par les commandes tactiles et le banc de test Studio).
function RunnerController.action(self: RunnerController, name: string)
	if not self._running then
		return
	end
	if name == "RunLeft" then
		self.Lane = math.max(1, self.Lane - 1)
	elseif name == "RunRight" then
		self.Lane = math.min(RunConfig.LaneCount, self.Lane + 1)
	elseif name == "RunJump" then
		if self.Y <= 0 then
			self._slideTime = 0
			self._slideQueued = false
			self._vy = RunConfig.JumpVelocity
			if self._jumpTrack then
				self._jumpTrack:Play(0.05)
			end
		end
	elseif name == "RunSlide" then
		if self.Y > 0 then
			self._fastFall = true -- retombe vite puis glisse à l'atterrissage
			self._slideQueued = true
		else
			self._slideTime = RunConfig.SlideDuration
		end
	end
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

function RunnerController._setFlash(self: RunnerController, transparency: number)
	for _, part in self._character:GetDescendants() do
		if part:IsA("BasePart") and part ~= self._root then
			part.LocalTransparencyModifier = transparency
		end
	end
end

function RunnerController._checkCollisions(self: RunnerController)
	local hw, hd = RunConfig.CharacterHalfWidth, RunConfig.CharacterHalfDepth
	local top = self.Y + (if self.Sliding then RunConfig.SlideHeight else RunConfig.StandHeight)
	for _, box in self._track:hitboxesNear(self.Z, 6, self._boxes) do
		if self.X + hw > box.MinX and self.X - hw < box.MaxX and self.Z - hd < box.FrontZ and self.Z + hd > box.BackZ then
			local hit = (box.Kind == "Wall")
				or (box.Kind == "Low" and self.Y < (box.Height :: number))
				or (box.Kind == "High" and top > (box.Bottom :: number))
			if hit and self._invulnerable <= 0 then
				self._invulnerable = RunConfig.HitInvulnerability
				self.Hits += 1
				self.Hit:Fire(box)
			end
		end
	end
end

function RunnerController._step(self: RunnerController, dt: number)
	-- Avance constante.
	self.Z -= RunConfig.Speed * dt
	-- Voie : déplacement linéaire vers le centre de la voie visée.
	local targetX = RunConfig.laneX(self.Lane)
	local maxStep = RunConfig.LaneWidth / RunConfig.LaneChangeTime * dt
	self.X += math.clamp(targetX - self.X, -maxStep, maxStep)
	-- Saut.
	if self.Y > 0 or self._vy > 0 then
		local gravity = RunConfig.Gravity * (if self._fastFall then RunConfig.FastFallMultiplier else 1)
		self._vy -= gravity * dt
		self.Y += self._vy * dt
		if self.Y <= 0 then
			self.Y, self._vy, self._fastFall = 0, 0, false
			if self._slideQueued then
				self._slideQueued = false
				self._slideTime = RunConfig.SlideDuration
			end
		end
	end
	-- Glissade.
	self._slideTime = math.max(0, self._slideTime - dt)
	self.Sliding = self._slideTime > 0

	-- Application au personnage (identité = regard vers -Z).
	local height = RunConfig.FloorTop + self._rootOffset + self.Y
	local pose = CFrame.new(self.X, height, self.Z)
	if self.Sliding then
		pose = CFrame.new(self.X, RunConfig.FloorTop + 1.2, self.Z) * CFrame.Angles(math.rad(70), 0, 0)
	end
	self._root.CFrame = pose
	self._root.AssemblyLinearVelocity = Vector3.new(0, self._vy, -RunConfig.Speed)

	self:_checkCollisions()
	if self._invulnerable > 0 then
		self._invulnerable -= dt
		self:_setFlash(if self._invulnerable > 0 and math.floor(self._invulnerable * 10) % 2 == 0 then 0.6 else 0)
	end

	-- Caméra derrière le coureur, légèrement au-dessus : priorité à la lisibilité des voies.
	self._camX += (self.X - self._camX) * math.min(1, dt * 8)
	local camera = workspace.CurrentCamera
	local eye = Vector3.new(self._camX * 0.7, RunConfig.FloorTop + 11 + self.Y * 0.4, self.Z + 17)
	local focus = Vector3.new(self._camX * 0.8, RunConfig.FloorTop + 3 + self.Y * 0.3, self.Z - 30)
	camera.CFrame = CFrame.lookAt(eye, focus)
end

-- Démarre l'avance automatique depuis la position actuelle du personnage.
function RunnerController.start(self: RunnerController)
	local position = self._root.Position
	self.Z = math.min(position.Z, RunConfig.StartLineZ)
	self.X = position.X
	self._camX = position.X
	-- Voie la plus proche de la position d'arrivée.
	local best, bestDist = 2, math.huge
	for lane = 1, RunConfig.LaneCount do
		local d = math.abs(RunConfig.laneX(lane) - position.X)
		if d < bestDist then
			best, bestDist = lane, d
		end
	end
	self.Lane = best
	self._running = true

	local controls = playerControls()
	if controls then
		controls:Disable()
		self._janitor:Add(function()
			controls:Enable()
		end)
	end

	local humanoid = self._humanoid
	humanoid.PlatformStand = true
	humanoid.AutoRotate = false
	self._janitor:Add(function()
		if humanoid.Parent then
			humanoid.PlatformStand = false
			humanoid.AutoRotate = true
		end
	end)

	-- Animations : on reprend celles du script Animate du personnage (aucun asset ajouté).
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
	self._runTrack = loadAnimation(animator, animate, "run")
	self._jumpTrack = loadAnimation(animator, animate, "jump")
	if self._runTrack then
		self._runTrack.Looped = true
		self._runTrack:Play(0.1)
	end
	self._janitor:Add(function()
		if self._runTrack then
			self._runTrack:Stop(0.1)
		end
		if self._jumpTrack then
			self._jumpTrack:Stop(0)
		end
	end)

	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	self._janitor:Add(function()
		camera.CameraType = Enum.CameraType.Custom
		camera.CameraSubject = humanoid
	end)

	self:_bindInput()
	self._janitor:Add(RunService.PreSimulation:Connect(function(dt: number)
		self:_step(dt)
	end))
	self._janitor:Add(function()
		self:_setFlash(0)
	end)
end

function RunnerController.stop(self: RunnerController)
	self._running = false
	self._janitor:Cleanup()
	self.Hit:DisconnectAll()
end

return RunnerController
