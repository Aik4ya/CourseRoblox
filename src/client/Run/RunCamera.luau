--!strict
-- Caméra de la séquence de départ et de la course (IMP-009). Client uniquement.
--
-- Trois cadrages, toujours enchaînés en douceur (position, orientation et FOV) :
--   1. hub → préparation : la caméra quitte sa position habituelle (CameraIntroTime) ;
--   2. préparation : basse, de trois quarts face, en contre-plongée sur le personnage ;
--   3. course : basse, derrière le joueur, regard légèrement vers le haut, grand-angle.
-- Le passage 2 → 3 (CameraTransitionTime) tourne autour du personnage pendant l'élan, sans
-- traverser le personnage. Un léger assombrissement des bords accompagne le grand-angle.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)

local RunCamera = {}
RunCamera.__index = RunCamera

export type Subject = { X: number, Y: number, Z: number, Flying: boolean?, GuardianGap: number? }

export type RunCamera = typeof(setmetatable(
	{} :: {
		Transition: number, -- 0 = cadrage de préparation, 1 = cadrage de course
		_intro: number,
		_camX: number,
		_last: number, -- idem, dernière chance (IMP-045)
		_danger: number, -- recul de la caméra, 0 → 1 (gardien proche, IMP-043)
		_startCFrame: CFrame,
		_startFov: number,
		_gui: ScreenGui,
		_edges: { GuiObject },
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

function RunCamera.new(): RunCamera
	local camera = workspace.CurrentCamera
	local gui, edges = buildVignette()
	return setmetatable({
		Transition = 0,
		_intro = 0,
		_camX = 0,
		_last = 0,
		_danger = 0,
		_startCFrame = camera.CFrame,
		_startFov = camera.FieldOfView,
		_gui = gui,
		_edges = edges,
	}, RunCamera)
end

-- `transition` : avancement 0 → 1 du passage préparation → course (déjà lissé ou non, on lisse ici).
function RunCamera.update(self: RunCamera, dt: number, subject: Subject, transition: number)
	self._intro = math.min(1, self._intro + dt / RunConfig.CameraIntroTime)
	self.Transition = transition
	local w = smooth(transition)
	local intro = smooth(self._intro)
	self._camX += (subject.X - self._camX) * math.min(1, dt * 8)
	local floor = RunConfig.FloorTop

	-- Position : orbite autour du personnage, de trois quarts face (préparation) à derrière (course).
	local yaw = math.rad(RunConfig.CameraPrepYaw) * (1 - w)
	local gap = subject.GuardianGap or math.huge
	local follow = math.min(1, dt * 4)
	self._danger += (nearness(gap, RunConfig.CameraDangerGap) - self._danger) * follow
	self._last += (nearness(gap, RunConfig.CameraLastGap) - self._last) * follow
	local runDistance = lerp(RunConfig.CameraRunDistance, RunConfig.CameraDangerDistance, self._danger)
	runDistance = lerp(runDistance, RunConfig.CameraLastDistance, self._last)
	local distance = lerp(RunConfig.CameraPrepDistance, runDistance, w)
	-- Vol en Jetpack (IMP-035, validé par le propriétaire le 2026-12-06) : la caméra suit toute la
	-- hauteur (même cadrage qu'au sol, décalé vers le haut). Au décollage et à l'atterrissage Y = 0 :
	-- aucun à-coup. Le reste du temps (sauts), cadrage inchangé.
	local flight = if subject.Flying then subject.Y else 0
	local height = lerp(RunConfig.CameraPrepHeight, RunConfig.CameraRunHeight + RunConfig.CameraLastRise * self._last + subject.Y * 0.4 + flight * 0.6, w)
	local anchorX = lerp(subject.X, self._camX * RunConfig.CameraFollowEye, w)
	local eye = Vector3.new(anchorX + distance * math.sin(yaw), floor + height, subject.Z + distance * math.cos(yaw))
	-- Point visé : le buste (préparation) puis loin devant, un peu au-dessus de la tête (course).
	local chest = Vector3.new(subject.X, floor + 3.2 + subject.Y, subject.Z)
	local ahead = Vector3.new(self._camX * RunConfig.CameraFollowLook, floor + RunConfig.CameraRunLookHeight + subject.Y * 0.3 + flight * 0.7, subject.Z - 40)
	local target = CFrame.lookAt(eye, chest:Lerp(ahead, w))

	local camera = workspace.CurrentCamera
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable -- un autre script a repris la caméra
	end
	camera.CFrame = if intro < 1 then self._startCFrame:Lerp(target, intro) else target
	local fov = lerp(RunConfig.CameraPrepFov, RunConfig.CameraRunFov, w)
	camera.FieldOfView = lerp(self._startFov, fov, intro)

	local edge = 1 - 0.45 * w -- bords plus sombres avec le grand-angle
	for _, frame in self._edges do
		frame.BackgroundTransparency = edge
	end
end

function RunCamera.Destroy(self: RunCamera)
	workspace.CurrentCamera.FieldOfView = self._startFov
	self._gui:Destroy()
end

return RunCamera
