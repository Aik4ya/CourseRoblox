--!strict
-- Scène de capture (IMP-123, validée par le propriétaire le 2026-12-08). Client uniquement, affichage seulement.
-- La caméra passe devant le joueur : il panique, le gardien de la zone l'attrape à sa manière et le soulève, puis fondu au
-- noir jusqu'au retour au hub. `finish` est appelé une fois, à SEND : le serveur termine alors la course comme avant.
-- Réglage « calme » ou mouvements réduits : pas de secousse.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local GuardianView = require(script.Parent.GuardianView)
local RunnerController = require(script.Parent.RunnerController)

local CaptureScene = {}
CaptureScene.__index = CaptureScene

local CLOSE = { 0.1, 0.42 } -- s : la prise se referme
local RAISE = { 0.48, 0.95 } -- s : le joueur est soulevé
local FADE = { 1.05, 1.25 }
local SEND = 1.15 -- s
local OUT = 0.4 -- s : retour de l'image, au hub
local BASE = -6 -- studs : le gardien avance sur le joueur
local BODY = Vector3.new(0, 2.6, 0) -- milieu du corps du joueur, au-dessus du sol
local EYE = Vector3.new(4, 3, -15) -- caméra, par rapport au joueur
local FOV = 70
local GROUND_HAND = 1.8
local rad = math.rad

-- Prise de chaque gardien, par zone.
local STYLES: { [number]: string } = { "Clasp", "Jaws", "Palm", "Claw", "Hook" }
local TOP: { [string]: Vector3 } = { -- où finit le joueur
	Clasp = Vector3.new(0, 7.5, -2),
	Jaws = Vector3.new(0, 8, -1),
	Palm = Vector3.new(2, 8.5, -1),
	Claw = Vector3.new(2.5, 7.5, -1),
	Hook = Vector3.new(-3, 7.5, -1),
}
local MOUTH = CFrame.new(0, -4.5, -11) -- bout de la gueule, dans le repère de la tête

export type CaptureScene = typeof(setmetatable(
	{} :: {
		_guardian: GuardianView.GuardianView,
		_runner: RunnerController.RunnerController,
		_finish: (() -> ())?,
		_time: number,
		_gui: ScreenGui,
		_black: Frame,
	},
	CaptureScene
))

local function smooth(t: number, range: { number }): number
	t = math.clamp((t - range[1]) / (range[2] - range[1]), 0, 1)
	return t * t * (3 - 2 * t)
end

function CaptureScene.new(guardian: GuardianView.GuardianView, runner: RunnerController.RunnerController, finish: () -> ()): CaptureScene
	local gui = UI.new("ScreenGui", { Name = "RunCapture", ResetOnSpawn = false, DisplayOrder = -5, ScreenInsets = Enum.ScreenInsets.None })
	local black = UI.new("Frame", { BorderSizePixel = 0, BackgroundColor3 = Color3.new(), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui.Parent = playerGui
	-- Le visage du gardien est sous le compteur : interface de course (détruite ensuite) et bandeau d'événement masqués.
	for _, name in { "RunHud", "EventBanner" } do
		local other = playerGui:FindFirstChild(name)
		if other and other:IsA("ScreenGui") then
			other.Enabled = false
		end
	end
	return setmetatable({ _guardian = guardian, _runner = runner, _finish = finish, _time = 0, _gui = gui, _black = black }, CaptureScene)
end

function CaptureScene.update(self: CaptureScene, dt: number)
	self._time += dt
	local t = self._time
	local runner = self._runner
	local style = STYLES[self._guardian.Zone] or "Clasp"
	local close, raise = smooth(t, CLOSE), smooth(t, RAISE)
	local floor = Vector3.new(runner.X, RunConfig.FloorTop, runner.Z)
	local body = BODY:Lerp(TOP[style], raise) + Vector3.new(math.sin(t * 13) * 0.3, math.sin(t * 17) * 0.25, 0) * raise
	local swing = CFrame.Angles(math.sin(t * 9) * 0.12 * raise, 0, math.sin(t * 11) * 0.16 * raise)

	-- Repère de la scène : pieds du joueur, gardien vers +Z.
	local function idle(side: number): CFrame
		return CFrame.new(side * 15, GROUND_HAND, 2)
	end
	local left, right = idle(-1), idle(1)
	local headAt = Vector3.new(0, 24, 24):Lerp(Vector3.new(0, 19, 14), close):Lerp(Vector3.new(0, 18.5, 11), raise)
	local head = CFrame.lookAt(headAt, body:Lerp(EYE, 0.35)) * CFrame.Angles(0, 0, math.sin(t * 40) * 0.03 * raise)
	if style == "Clasp" then -- deux mains qui se referment
		local function hand(side: number): CFrame
			local x = 3.5 + 12 * (1 - close)
			return CFrame.new(body + Vector3.new(side * x, (1 - close) * 3, 2.4)) * CFrame.Angles(0, 0, rad(-90 * side))
		end
		left, right = hand(-1), hand(1)
	elseif style == "Jaws" then -- attrapé par le sac, dans la gueule
		local turn = CFrame.Angles(rad(-38 * close + 8 * raise), 0, 0)
		local bite = CFrame.new(body + Vector3.new(0, 1.6, 1)) * turn * MOUTH:Inverse()
		head = CFrame.lookAt(Vector3.new(0, 24, 24), EYE):Lerp(bite, close)
	elseif style == "Palm" then -- main glissée dessous, joueur posé sur la paume
		local under = body - Vector3.new(0, BODY.Y + 1.6 * raise, -1)
		right = idle(1):Lerp(CFrame.new(under + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, rad(-180)), close)
	else -- soulevé par le sac : serre qui fond d'en haut (Claw), ou main de côté et maillet levé (Hook)
		local side = if style == "Claw" then 1 else -1
		local grip = CFrame.new(body + Vector3.new(0, 3, 2.6)) * CFrame.Angles(rad(-72), 0, 0) * CFrame.Angles(0, 0, math.pi)
		local from = if style == "Claw" then CFrame.new(9, 24, 8) * CFrame.Angles(rad(-40), 0, 0) else CFrame.new(-16, 7, 4)
		local hand = from:Lerp(grip, close)
		if side > 0 then
			right = hand
		else
			left = hand
			right = idle(1):Lerp(CFrame.new(15, 17, 8) * CFrame.Angles(rad(35), 0, 0), close)
		end
	end
	local origin = CFrame.new(floor)
	local lean = CFrame.new(0, -1.5, -2 * close)
	self._guardian:pose(origin * CFrame.new(0, 0, BASE), lean, origin * head, origin * left, origin * right)
	runner:setLift(CFrame.new(body - BODY) * swing)

	local shake = if UI.motion() then math.max(0, 1 - math.abs(t - CLOSE[2]) / 0.16) * 0.5 else 0
	local eye = EYE + Vector3.new(0, 0, 1.5 * raise) + Vector3.new(math.sin(t * 91), math.sin(t * 77), 0) * shake
	local look = Vector3.new(0, 8, 6):Lerp(Vector3.new(0, 10.5, 4), raise)
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = origin * CFrame.lookAt(eye, look)
	camera.FieldOfView = FOV
	self._black.BackgroundTransparency = 1 - smooth(t, FADE)

	local finish = self._finish
	if finish and t >= SEND then
		self._finish = nil
		finish()
	end
end

-- Fin de course : l'image revient pendant le retour au hub.
function CaptureScene.Destroy(self: CaptureScene)
	local gui, black = self._gui, self._black
	local from = black.BackgroundTransparency
	task.spawn(function()
		local t = -0.35 -- le serveur téléporte 0,25 s après la fin
		while t < OUT do
			t += task.wait()
			black.BackgroundTransparency = from + (1 - from) * math.clamp(t / OUT, 0, 1)
		end
		gui:Destroy()
	end)
end

return CaptureScene
