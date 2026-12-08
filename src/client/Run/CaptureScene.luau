--!strict
-- Scène de capture (IMP-123, validée par le propriétaire le 2026-12-08). Client uniquement, affichage seulement.
-- La caméra passe devant le joueur : le gardien se dresse et rugit, l'attrape à sa manière, le soulève, puis joue son
-- dernier geste (IMP-124). Fondu au noir jusqu'au retour au hub. `finish` est appelé une fois, à SEND : le serveur termine alors la course comme avant.
-- Réglage « calme » ou mouvements réduits : pas de secousse.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local GuardianView = require(script.Parent.GuardianView)
local RunnerController = require(script.Parent.RunnerController)

local CaptureScene = {}
CaptureScene.__index = CaptureScene

-- Déroulé (s), allongé à la demande du propriétaire (IMP-124).
local ROAR = { 0.1, 0.45 } -- le gardien se dresse et rugit
local CLOSE = { 0.75, 1.1 } -- la prise se referme
local CURL = { 0.95, 1.25 } -- les doigts se replient
local RAISE = { 1.25, 1.95 } -- le joueur est soulevé
local SHOW = { 1.95, 2.25 } -- le gardien le tient devant lui
local LAST = { 2.75, 3.1 } -- dernier geste
local FADE = { 3.3, 3.55 }
local SEND = 3.45
local OUT = 0.4 -- s : retour de l'image, au hub
local BASE = -6 -- studs : le gardien avance sur le joueur
local BODY = Vector3.new(0, 2.6, 0) -- milieu du corps du joueur, au-dessus du sol
local EYE, EYE_TOP = Vector3.new(4, 3, -15), Vector3.new(5, 8, -14.5) -- caméra, par rapport au joueur
local LOOK, LOOK_TOP = Vector3.new(0, 8.5, 6), Vector3.new(0, 12.5, 4)
local EYE_WIDE, LOOK_WIDE = Vector3.new(9, 19, -19), Vector3.new(0, 15.5, 4)
local FOV = 70
local GROUND_HAND = 1.8
local HIPS = 2.4 -- studs : une main fermée tient le joueur par les jambes, sous le milieu du corps
local rad = math.rad

-- Prise de chaque gardien, par zone.
local STYLES: { [number]: string } = { "Clasp", "Jaws", "Palm", "Claw", "Hook", "Hug" }
local JUMP: { [string]: number } = { Clasp = 2.7, Hook = 3.8 } -- studs : il saute de peur, les mains se referment sur ses jambes
local TOP: { [string]: Vector3 } = { -- où le joueur est tenu
	Clasp = Vector3.new(0, 7.6, -2),
	Jaws = Vector3.new(0, 9.5, -1),
	Palm = Vector3.new(2, 10, -1.5),
	Claw = Vector3.new(10, 10, 0),
	Hook = Vector3.new(-6, 11, -3),
	Hug = Vector3.new(0, 10, 0),
}
local MOUTH = CFrame.new(0, -4.5, -11) -- bout de la gueule, dans le repère de la tête
local THROAT = CFrame.new(0, -3, 0.5) -- où il avale le joueur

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

-- Bosse de 0 à 1 puis 0, centrée sur `at`.
local function pulse(t: number, at: number, width: number): number
	local u = math.max(0, 1 - math.abs(t - at) / width)
	return u * u * (3 - 2 * u)
end

function CaptureScene.update(self: CaptureScene, dt: number)
	self._time += dt
	local t = self._time
	local runner = self._runner
	local style = STYLES[self._guardian.Zone] or "Clasp"
	local roar, close, raise, show, last = smooth(t, ROAR), smooth(t, CLOSE), smooth(t, RAISE), smooth(t, SHOW), smooth(t, LAST)
	local rear = roar * (1 - close) -- dressé avant de fondre sur le joueur
	local sin = math.sin

	-- Repère de la scène : pieds du joueur, gardien vers +Z.
	local jump = Vector3.new(0, (JUMP[style] or 0) * smooth(t, { 0.8, 1 }), 0)
	local body = (BODY + jump):Lerp(TOP[style], raise) + Vector3.new(sin(t * 13) * 0.12, sin(t * 17) * 0.1, 0) * raise
	local swing = CFrame.Angles(sin(t * 9) * 0.08 * raise, 0, sin(t * 11) * 0.1 * raise)
	local mood = {
		Time = t, Jaw = math.max(rear, 0.25 * close), Flare = math.max(rear, 0.25 * close), Tremble = rear, Anger = 1, Look = Vector2.new(0.35, -0.35),
		Left = { Curl = -14 * rear, Reach = roar }, Right = { Curl = -14 * rear, Reach = roar }, ThumbIn = style == "Clasp", Burst = 0,
	}
	local curl = smooth(t, CURL)
	local shakes = pulse(t, CLOSE[2], 0.18) * 0.5 + rear * 0.12 -- secousses de l'image

	local function idle(side: number): CFrame -- main au sol, levée griffes ouvertes pendant le rugissement
		return CFrame.new(side * 14, GROUND_HAND, 1):Lerp(CFrame.new(side * 15, 12, 5) * CFrame.Angles(rad(50), 0, rad(-20 * side)), rear)
	end
	-- Main refermée sur les jambes du joueur : paume derrière lui, doigts qui passent devant.
	local function fist(side: number): CFrame
		return CFrame.fromMatrix(body + Vector3.new(side * 0.6, -HIPS - 1.1, 2), Vector3.new(0, side, 0), Vector3.zAxis, Vector3.new(side, 0, 0))
	end
	local left, right = idle(-1), idle(1)
	local headAt = Vector3.new(0, 22, 20):Lerp(Vector3.new(0, 25, 23), rear):Lerp(Vector3.new(0, 19, 14), close):Lerp(Vector3.new(0, 20, 11), raise)
	local wide = 0 -- la caméra recule et monte
	local back = 0 -- studs : la caméra recule encore
	local forward = 0 -- studs : le corps s'avance
	local tilt = 0
	local nod = 0
	if style == "Clasp" then -- deux mains aux doigts croisés, puis un rugissement en plein visage
		local function hand(side: number): CFrame
			local away = 1 - close
			return idle(side):Lerp(CFrame.new(body + Vector3.new(side * (2.9 + 4 * away), 0.45 * side - HIPS, 2)) * CFrame.Angles(0, 0, rad(-90 * side)), close)
		end
		left, right = hand(-1), hand(1)
		mood.Left.Curl, mood.Right.Curl = -14 * rear + 48 * curl, -14 * rear + 48 * curl
		local shout = show * (1 - smooth(t, { 3, 3.25 }))
		mood.Jaw, mood.Flare, mood.Tremble = math.max(mood.Jaw, shout), math.max(mood.Flare, shout), math.max(mood.Tremble, shout)
		headAt += Vector3.new(0, 0.5, -2) * shout
		nod = -16 * shout
		swing *= CFrame.Angles(rad(-22) * shout, 0, 0) -- soufflé vers la caméra
		shakes += shout * 0.14
	elseif style == "Palm" then -- posé sur la paume brûlante : il sautille, puis les doigts se referment en cage
		local under = body - Vector3.new(0, BODY.Y + 1.5, -1)
		right = idle(1):Lerp(CFrame.new(under) * CFrame.Angles(0, 0, math.pi), close)
		local hop = math.abs(sin(t * 10)) * 1.1 * raise * (1 - last)
		body += Vector3.new(0, hop, 0)
		mood.Right.Curl = -14 * rear + 12 * curl + 30 * last
		mood.Jaw = math.max(mood.Jaw, 0.35 + 0.5 * show * (0.5 + 0.5 * sin(t * 6)))
		mood.Flare = math.max(mood.Flare, show * (0.6 + 0.4 * sin(t * 12)))
		nod = 8 * show
	elseif style == "Claw" then -- serre qui fond d'en haut et l'emporte par le sac ; il l'examine, la cage s'ouvre
		local grip = CFrame.fromMatrix(body + Vector3.new(0, 2.8, 3.6), -Vector3.xAxis, Vector3.zAxis, Vector3.yAxis) * CFrame.Angles(rad(14), 0, 0)
		right = idle(1):Lerp(CFrame.new(8, 25, 6) * CFrame.Angles(rad(-40), 0, 0), smooth(t, { 0.35, 0.7 })):Lerp(grip, close)
		mood.Right.Curl = -14 * rear + 34 * curl
		tilt = 16 * sin((t - SHOW[1]) * 4.6) * show * (1 - last)
		mood.Flare = math.max(mood.Flare, last)
		mood.Jaw = math.max(mood.Jaw, 0.9 * last)
		swing *= CFrame.Angles(0, sin((t - RAISE[1]) * 4) * 0.5 * raise, 0)
	elseif style == "Hook" then -- tenu dans la main de roche ; le maillet frappe le gong du front
		left = idle(-1):Lerp(fist(-1), close)
		mood.Left.Curl = -14 * rear + 48 * curl
		local ready = CFrame.new(14, 25, 4) * CFrame.Angles(rad(50), rad(25), 0)
		headAt -= Vector3.new(0, 1.5, 0) * raise
		forward = 4 * raise
		local hit = CFrame.lookAt(headAt, body:Lerp(EYE_TOP, 0.4)) * CFrame.new(3.4, 7, -8) * CFrame.Angles(0, rad(40), 0) -- devant le gong
		local blow = smooth(t, { 2.2, 2.4 }) * (1 - 0.6 * smooth(t, { 2.45, 2.8 }))
		right = idle(1):Lerp(ready, raise):Lerp(hit, blow)
		local ring = if t > 2.4 then math.exp(-(t - 2.4) * 2.2) else 0
		mood.Tremble = math.max(mood.Tremble, ring * 2)
		mood.Flare = math.max(mood.Flare, ring)
		mood.Jaw = math.max(mood.Jaw, ring * 0.7)
		body += Vector3.new(sin(t * 70) * 0.22, 0, 0) * ring
		swing *= CFrame.Angles(0, 0, sin(t * 70) * 0.12 * ring)
		shakes += ring * 0.35
	elseif style == "Hug" then -- cueilli d'un coup de patte, comme un saumon, rattrapé, puis serré contre le poitrail
		local fly = math.clamp((t - 1.08) / 0.82, 0, 1)
		local hug = smooth(t, { 2.45, 2.85 })
		local squeeze = hug * (0.5 + 0.5 * sin((t - 2.85) * 12))
		body = BODY:Lerp(TOP.Hug, fly) + Vector3.new(0, 28 * fly * (1 - fly), 0)
		body = body:Lerp(Vector3.new(0, 10.5, 2.4), hug) + Vector3.new(0, 0, 0.3 * squeeze)
		swing = CFrame.Angles(-math.pi * 2 * fly, 0, sin(t * 11) * 0.1 * fly * (1 - hug))
		forward = 13 * hug
		local function catch(side: number): CFrame -- paume ouverte sous lui
			return CFrame.new(TOP.Hug + Vector3.new(side * 2.8, -BODY.Y - 1.5, 1)) * CFrame.Angles(0, 0, math.pi)
		end
		local function embrace(side: number): CFrame -- patte refermée devant lui
			return CFrame.fromMatrix(body + Vector3.new(side * 3.6, -4.2 - 0.6 * side, -2.4), Vector3.new(0, -side, 0), -Vector3.zAxis, Vector3.new(side, 0, 0))
		end
		local scoop = CFrame.new(3, 2.4, 1) * CFrame.Angles(0, rad(30), rad(90))
		local follow = CFrame.new(-8, 15, 4) * CFrame.Angles(rad(30), rad(60), rad(120))
		local ready = smooth(t, { 1.5, 1.82 })
		right = idle(1):Lerp(CFrame.new(17, 4, 4) * CFrame.Angles(0, rad(-30), rad(60)), smooth(t, { 0.65, 0.85 })):Lerp(scoop, smooth(t, { 0.88, 1.1 }))
		right = right:Lerp(follow, smooth(t, { 1.1, 1.3 })):Lerp(catch(1), ready):Lerp(embrace(1), hug)
		left = idle(-1):Lerp(catch(-1), ready):Lerp(embrace(-1), hug)
		local curl6 = -14 * rear + 10 * ready + 16 * hug
		mood.Left.Curl, mood.Right.Curl = curl6, curl6
		headAt = headAt:Lerp(Vector3.new(0, 22, 12), raise):Lerp(Vector3.new(-3.5, 23, 11.5), hug)
		tilt = 12 * sin((t - SHOW[1]) * 5) * show * (1 - hug) + 10 * hug
		mood.Burst = smooth(t, { 2.75, 2.95 })
		mood.Flare = math.max(mood.Flare, mood.Burst)
		mood.Jaw = math.max(mood.Jaw, 0.5 * hug)
		wide = 0.6 * hug
		back = 6 * hug
		shakes += pulse(t, 1.1, 0.12) * 0.4 + pulse(t, 2.9, 0.15) * 0.4
	end
	local head = CFrame.lookAt(headAt, body:Lerp(EYE_TOP, 0.4)) * CFrame.Angles(rad(10) * rear - rad(nod), 0, rad(tilt) + sin(t * 44) * 0.02 * mood.Tremble)
	if style == "Jaws" then -- mordu par le sac, secoué, lancé en l'air et avalé
		local shake = smooth(t, { 1.85, 2 }) * (1 - smooth(t, { 2.45, 2.6 }))
		local toss = smooth(t, { 2.5, 2.75 })
		local gulp = smooth(t, { 2.85, 3.08 })
		local turn = CFrame.Angles(0, sin((t - 1.85) * 15) * 0.4 * shake, 0)
		local pitch = -38 * close + 12 * raise
		local bite = turn * CFrame.new(body + Vector3.new(0, 1.6, 1)) * CFrame.Angles(rad(pitch), 0, 0) * MOUTH:Inverse()
		local up = CFrame.new(0, 14.5, 9) * CFrame.Angles(rad(38), 0, 0) -- gueule tendue vers le ciel
		head = head:Lerp(bite, close):Lerp(up, toss)
		local held = (turn * CFrame.new(body)).Position
		local thrown = Vector3.new(0, 23, -1)
		wide = smooth(t, { 2.35, 2.75 })
		body = held:Lerp(thrown, toss):Lerp((head * THROAT).Position, gulp)
		swing = turn * swing * CFrame.Angles(-math.pi * 2 * toss, 0, 0)
		local snap = smooth(t, { 3.04, 3.14 })
		mood.Jaw = if t < 2.4 then rear + (1 - rear) * smooth(t, { 0.7, 0.8 }) * (1 - 0.85 * smooth(t, { 1.02, 1.12 })) else 0.15 + 1.1 * smooth(t, { 2.45, 2.6 }) * (1 - snap) - 0.15 * snap
		mood.Flare = math.max(mood.Flare, shake * 0.6, toss * (1 - snap))
		shakes += shake * 0.15 + pulse(t, 3.12, 0.12) * 0.5
	end

	local origin = CFrame.new(runner.X, RunConfig.FloorTop, runner.Z)
	local lean = CFrame.new(0, -1.5 + 1.5 * rear, 2 * rear - 2 * close - forward) * CFrame.Angles(rad(3) * rear, 0, 0)
	self._guardian:pose(origin * CFrame.new(0, 0, BASE), lean, origin * head, origin * left, origin * right, mood)
	runner:setLift(CFrame.new(body - BODY) * swing)

	local shake = if UI.motion() then shakes else 0
	local eye = EYE:Lerp(EYE_TOP, raise):Lerp(EYE_WIDE, wide) + Vector3.new(sin(t * 91), sin(t * 77), 0) * shake - Vector3.new(0, 0, back)
	local look = LOOK:Lerp(LOOK_TOP, raise):Lerp(LOOK_WIDE, wide)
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
