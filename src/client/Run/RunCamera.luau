--!strict
-- Caméra de la séquence de départ et de la course (IMP-009). Client uniquement.
--
-- Départ façon cinéma (IMP-230, demande du propriétaire du 2026-12-12) : bandes noires qui entrent doucement en haut et en
-- bas, puis trois plans pendant que le coureur se met en posture :
--   1. au ras du sol, de trois quarts face, en glissant autour de lui (la caméra du hub y arrive en CameraIntroTime) ;
--   2. gros plan sur le visage ;
--   3. derrière lui, en hauteur, face à l'arche : la caméra descend et rejoint le cadrage de course pile sur la ligne.
-- Ligne franchie : les bandes sautent d'un coup et le champ s'ouvre (grand-angle).
-- Mouvements réduits : le troisième plan seul, sans descente.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)

local RunCamera = {}
RunCamera.__index = RunCamera

-- Plans 1 et 2 : œil (côté, hauteur, devant) du début à la fin du plan ; le côté est celui du milieu de l'allée.
-- `Look` : hauteur visée ; nil = la tête.
local SHOTS = {
	{ Until = 1.5, From = Vector3.new(8.5, 0.8, 1), To = Vector3.new(5, 1.1, 6.5), Look = 2.8, Fov = 55 },
	{ Until = 2.5, From = Vector3.new(2.6, -0.3, 6), To = Vector3.new(1.2, -0.1, 4.6), Look = nil :: number?, Fov = 42 },
}
local CRANE, CRANE_FOV = Vector3.new(0, 13, 16), 58 -- plan 3 : départ au-dessus et en arrière du cadrage de course
local LAUNCH = RunConfig.PrepGlideTime + RunConfig.PrepPoseTime + 2 * RunConfig.StartMarkOffset / RunConfig.Speed -- s : ligne franchie
local BARS, BARS_IN, BARS_OUT = 0.13, 1.1, 0.08 -- bandes : part de la hauteur de l'écran, s d'entrée, s de sortie
local KICK = 0.35 -- s : ouverture du champ après la ligne
local HUB_FOV = 70 -- rendu au hub ; pas celui du départ, réduit si une fenêtre était encore ouverte

export type Subject = { X: number, Y: number, Z: number, Flying: boolean?, GuardianGap: number? }

export type RunCamera = typeof(setmetatable(
	{} :: {
		_intro: number,
		_kick: number, -- 0 → 1 après la ligne
		_bars: number, -- bandes noires, 0 → 1
		_calm: boolean,
		_head: BasePart?,
		_camX: number,
		_last: number, -- idem, dernière chance (IMP-045)
		_danger: number, -- recul de la caméra, 0 → 1 (gardien proche, IMP-043)
		_startCFrame: CFrame,
		_startFov: number,
		_gui: ScreenGui,
		_edges: { GuiObject },
		_frame: ScreenGui,
	},
	RunCamera
))

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Proximité du gardien, 0 → 1 quand `gap` passe de range[1] à range[2].
local function nearness(gap: number, range: { number }): number
	return smooth((range[1] - gap) / (range[1] - range[2]))
end

-- Bords d'écran assombris (4 bandes en dégradé, aucune image nécessaire).
local function buildVignette(): (ScreenGui, { GuiObject })
	local gui = Instance.new("ScreenGui")
	gui.Name = "RunLens"
	gui.ScreenInsets = Enum.ScreenInsets.None -- tout l'écran, encoche comprise
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -10 -- sous l'interface de course
	local edges = {}
	local specs = {
		{ Size = UDim2.fromScale(1, 0.22), Position = UDim2.fromScale(0, 0), Rotation = 90 },
		{ Size = UDim2.fromScale(1, 0.22), Position = UDim2.fromScale(0, 0.78), Rotation = -90 },
		{ Size = UDim2.fromScale(0.18, 1), Position = UDim2.fromScale(0, 0), Rotation = 0 },
		{ Size = UDim2.fromScale(0.18, 1), Position = UDim2.fromScale(0.82, 0), Rotation = 180 },
	}
	for _, spec in specs do
		local frame = Instance.new("Frame")
		frame.BorderSizePixel = 0
		frame.BackgroundColor3 = Color3.fromRGB(10, 20, 30)
		frame.BackgroundTransparency = 1
		frame.Size = spec.Size
		frame.Position = spec.Position
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = spec.Rotation
		gradient.Transparency = NumberSequence.new(0, 1) -- opaque au bord, transparent vers le centre
		gradient.Parent = frame
		frame.Parent = gui
		table.insert(edges, frame)
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui, edges
end

-- Bandes noires du cinéma, hors de l'écran tant que leur hauteur est nulle.
local function buildBars(): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "StartCinema"
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 50 -- devant le reste de l'interface
	for _, side in { 0, 1 } do
		local bar = Instance.new("Frame")
		bar.BorderSizePixel = 0
		bar.BackgroundColor3 = Color3.new(0, 0, 0)
		bar.AnchorPoint = Vector2.new(0, side)
		bar.Position = UDim2.fromScale(0, side)
		bar.Size = UDim2.fromScale(1, 0)
		bar.Parent = gui
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

function RunCamera.new(character: Model): RunCamera
	local camera = workspace.CurrentCamera
	local gui, edges = buildVignette()
	return setmetatable({
		_intro = 0,
		_kick = 0,
		_bars = 0,
		_calm = GuiService.ReducedMotionEnabled,
		_head = character:FindFirstChild("Head") :: BasePart?,
		_camX = 0,
		_last = 0,
		_danger = 0,
		_startCFrame = camera.CFrame,
		_startFov = camera.FieldOfView,
		_gui = gui,
		_edges = edges,
		_frame = buildBars(),
	}, RunCamera)
end

-- Plan de cinéma à `t` secondes du départ (nil : plan 3, traité avec le cadrage de course).
function RunCamera._shot(self: RunCamera, subject: Subject, t: number): (CFrame?, number)
	local from = 0
	for _, shot in SHOTS do
		if t < shot.Until then
			local u = (t - from) / (shot.Until - from)
			local side = if subject.X > 0 then -1 else 1
			local eye = shot.From:Lerp(shot.To, u)
			local head = self._head
			local look = Vector3.new(subject.X, RunConfig.FloorTop + (shot.Look or 4.5), subject.Z)
			if not shot.Look and head then
				look = head.Position
			end
			local base = if shot.Look then RunConfig.FloorTop else look.Y
			return CFrame.lookAt(Vector3.new(look.X + eye.X * side, base + eye.Y, look.Z - eye.Z), look), shot.Fov
		end
		from = shot.Until
	end
	return nil, 0
end

-- `prep` : secondes depuis le début de la séquence de départ ; nil une fois la ligne franchie.
function RunCamera.update(self: RunCamera, dt: number, subject: Subject, prep: number?)
	self._intro = math.min(1, self._intro + dt / RunConfig.CameraIntroTime)
	self._kick = if prep then 0 else math.min(1, self._kick + dt / KICK)
	local w = smooth(self._kick)
	local intro = smooth(self._intro)
	self._camX += (subject.X - self._camX) * math.min(1, dt * 8)
	local floor = RunConfig.FloorTop

	-- Course : derrière le joueur.
	local gap = subject.GuardianGap or math.huge
	local follow = math.min(1, dt * 4)
	self._danger += (nearness(gap, RunConfig.CameraDangerGap) - self._danger) * follow
	self._last += (nearness(gap, RunConfig.CameraLastGap) - self._last) * follow
	local distance = lerp(RunConfig.CameraRunDistance, RunConfig.CameraDangerDistance, self._danger)
	distance = lerp(distance, RunConfig.CameraLastDistance, self._last)
	-- Vol en Jetpack (IMP-035, validé par le propriétaire le 2026-12-06) : la caméra suit toute la
	-- hauteur (même cadrage qu'au sol, décalé vers le haut). Au décollage et à l'atterrissage Y = 0 :
	-- aucun à-coup. Le reste du temps (sauts), cadrage inchangé.
	local flight = if subject.Flying then subject.Y else 0
	local height = RunConfig.CameraRunHeight + RunConfig.CameraLastRise * self._last + subject.Y * 0.4 + flight * 0.6
	local eye = Vector3.new(self._camX * RunConfig.CameraFollowEye, floor + height, subject.Z + distance)
	-- Point visé : loin devant, un peu au-dessus de la tête.
	local ahead = Vector3.new(self._camX * RunConfig.CameraFollowLook, floor + RunConfig.CameraRunLookHeight + subject.Y * 0.3 + flight * 0.7, subject.Z - 40)
	local fov = lerp(CRANE_FOV, RunConfig.CameraRunFov, w)
	local target: CFrame? = nil
	if prep and not self._calm then
		local shotFov
		target, shotFov = self:_shot(subject, prep)
		if target then
			fov = shotFov
		else
			local from = SHOTS[#SHOTS].Until
			eye += CRANE * (1 - smooth((prep - from) / (LAUNCH - from)))
		end
	end
	local cf = target or CFrame.lookAt(eye, ahead)

	local camera = workspace.CurrentCamera
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable -- un autre script a repris la caméra
	end
	camera.CFrame = if intro < 1 then self._startCFrame:Lerp(cf, intro) else cf
	camera.FieldOfView = lerp(self._startFov, fov, intro)

	local bars = if prep then smooth(prep / BARS_IN) else math.max(0, self._bars - dt / BARS_OUT)
	if bars ~= self._bars then
		self._bars = bars
		for _, bar in self._frame:GetChildren() do
			(bar :: Frame).Size = UDim2.fromScale(1, BARS * bars)
		end
	end
	local edge = 1 - 0.45 * w -- bords plus sombres avec le grand-angle
	for _, frame in self._edges do
		frame.BackgroundTransparency = edge
	end
end

function RunCamera.Destroy(self: RunCamera)
	workspace.CurrentCamera.FieldOfView = HUB_FOV
	self._gui:Destroy()
	self._frame:Destroy()
end

return RunCamera
