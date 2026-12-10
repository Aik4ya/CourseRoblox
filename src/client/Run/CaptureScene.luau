--!strict
-- Scène de capture (IMP-123, validée par le propriétaire le 2026-12-08). Client uniquement, affichage seulement.
-- La caméra passe devant le joueur : le gardien se dresse et rugit, l'attrape à sa manière, le soulève, puis joue son
-- dernier geste (IMP-124). Fondu au noir jusqu'au retour au hub. `finish` est appelé une fois, à SEND : le serveur termine alors la course comme avant.
-- Réglage « calme » ou mouvements réduits : pas de secousse.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local VfxPresets = require(ReplicatedStorage.Shared.Run.VfxPresets)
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
local STYLES: { [number]: string } = { "Clasp", "Jaws", "Palm", "Claw", "Hook", "Hug", "Snowball", "Hourglass", "Statue", "Tongue" }
local JUMP: { [string]: number } = { Clasp = 2.7, Hook = 3.8 } -- studs : il saute de peur, les mains se referment sur ses jambes
local TOP: { [string]: Vector3 } = { -- où le joueur est tenu
	Clasp = Vector3.new(0, 7.6, -2),
	Jaws = Vector3.new(0, 9.5, -1),
	Palm = Vector3.new(2, 10, -1.5),
	Claw = Vector3.new(10, 10, 0),
	Hook = Vector3.new(-6, 11, -3),
	Hug = Vector3.new(0, 10, 0),
	Snowball = Vector3.new(7, 9.5, -1),
	Hourglass = Vector3.new(7, 9.5, -1),
	Statue = Vector3.new(7, 10.5, -1),
	Tongue = Vector3.new(0, 7.5, -1),
}
local MOUTH = CFrame.new(0, -4.5, -11) -- bout de la gueule, dans le repère de la tête
local THROAT = CFrame.new(0, -3, 0.5) -- où il avale le joueur
local YETI_MOUTH = CFrame.new(0, -3.4, -7.5) -- gueule du Yéti, d'où part le blizzard
local TOAD_MOUTH = CFrame.new(0, -3.4, -6) -- bout de la gueule du Crapaud-idole, d'où part la langue
local TOAD_SAC = CFrame.new(0, -6.6, -1.4) -- son sac vocal, sous la mâchoire
local BALL_DROP = Vector3.new(0, 1.2, 0) -- la boule est un peu plus basse que le milieu du corps : la tête du joueur dépasse

export type CaptureScene = typeof(setmetatable(
	{} :: {
		_guardian: GuardianView.GuardianView,
		_runner: RunnerController.RunnerController,
		_finish: (() -> ())?,
		_time: number,
		_gui: ScreenGui,
		_black: Frame,
		_ball: Model?, -- boule de neige du Yéti (zone 7)
		_glass: Model?, -- sablier du Prédateur du givre (zone 8)
		_ring: Model?, -- anneau de pierre du Basilic des ruines (zone 9)
		_flash: BasePart?, -- éclair doré qui le pétrifie
		_stone: Highlight?,
		_tongue: BasePart?, -- langue du Crapaud-idole (zone 10)
		_tip: BasePart?,
		_sac: BasePart?,
		_breath: BasePart?, -- souffle du blizzard et petite avalanche (zone 7)
		_jet: ParticleEmitter?,
		_fall: ParticleEmitter?,
		_fell: boolean,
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
	return setmetatable({ _guardian = guardian, _runner = runner, _finish = finish, _time = 0, _gui = gui, _black = black, _fell = false }, CaptureScene)
end

-- Boule de neige cubique (Yéti, zone 7) : un cœur et trois plaques croisées, le joueur dedans jusqu'au cou.
local function buildBall(): Model
	local ball = Instance.new("Model")
	ball.Name = "CaptureSnowball"
	local tones = { Color3.fromRGB(200, 222, 246), Color3.fromRGB(246, 250, 255), Color3.fromRGB(226, 238, 252), Color3.fromRGB(236, 244, 255), Color3.fromRGB(255, 255, 255) }
	for k, size in { Vector3.new(4, 4, 4), Vector3.new(5, 3, 3), Vector3.new(3, 4.8, 3), Vector3.new(3, 3, 5), Vector3.new(1.4, 1.2, 1.4) } do
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = tones[k]
		part.Size = size
		part.CFrame = if k == 5 then CFrame.new(1.4, 2.2, -1.2) else CFrame.identity -- motte collée en haut
		part.Parent = ball
	end
	ball.WorldPivot = CFrame.identity
	return ball
end

-- Sablier de glace (Prédateur du givre, zone 8) : le joueur dedans, du sable du temps en haut et en bas.
local function buildHourglass(): Model
	local glass = Instance.new("Model")
	glass.Name = "CaptureHourglass"
	local ice, light, sand, magic = Color3.fromRGB(63, 134, 200), Color3.fromRGB(214, 242, 255), Color3.fromRGB(201, 166, 255), Color3.fromRGB(154, 92, 240)
	local pieces = { -- taille, position, couleur, transparence, néon
		{ Vector3.new(4.8, 0.8, 4.8), Vector3.new(0, 3.6, 0), ice, 0, false },
		{ Vector3.new(4.8, 0.8, 4.8), Vector3.new(0, -3.6, 0), ice, 0, false },
		{ Vector3.new(4, 2.8, 4), Vector3.new(0, 1.8, 0), light, 0.6, false },
		{ Vector3.new(4, 2.8, 4), Vector3.new(0, -1.8, 0), light, 0.6, false },
		{ Vector3.new(0.6, 0.6, 0.6), Vector3.new(0, 3.4, 0), magic, 0, true },
		{ Vector3.new(3, 0.6, 3), Vector3.new(0, 2.9, 0), sand, 0, false },
		{ Vector3.new(3, 0.6, 3), Vector3.new(0, -2.9, 0), sand, 0, false },
	}
	for _, x in { -2.1, 2.1 } do
		for _, z in { -2.1, 2.1 } do
			table.insert(pieces, { Vector3.new(0.5, 6.4, 0.5), Vector3.new(x, 0, z), light, 0, false })
		end
	end
	for _, piece in pieces do
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Material = if piece[5] then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Size, part.CFrame, part.Color, part.Transparency = piece[1], CFrame.new(piece[2]), piece[3], piece[4]
		part.Parent = glass
	end
	glass.WorldPivot = CFrame.identity
	return glass
end

-- Anneau de pierre à tourelles (Basilic des ruines, zone 9) : il sort du sol autour des jambes du joueur.
local STONE, STONE_LIGHT, OCHRE = Color3.fromRGB(178, 168, 146), Color3.fromRGB(230, 222, 202), Color3.fromRGB(208, 145, 60)
local function buildRing(): Model
	local ring = Instance.new("Model")
	ring.Name = "CaptureRing"
	local pieces = { -- taille, position, couleur
		{ Vector3.new(5.6, 1.4, 1), Vector3.new(0, 0, -2.3), STONE },
		{ Vector3.new(5.6, 1.4, 1), Vector3.new(0, 0, 2.3), STONE },
		{ Vector3.new(1, 1.4, 3.6), Vector3.new(-2.3, 0, 0), STONE_LIGHT },
		{ Vector3.new(1, 1.4, 3.6), Vector3.new(2.3, 0, 0), STONE_LIGHT },
		{ Vector3.new(5.8, 0.4, 0.3), Vector3.new(0, 0.1, -2.9), OCHRE }, -- frise
	}
	for _, x in { -2.3, 2.3 } do
		for _, z in { -2.3, 2.3 } do
			table.insert(pieces, { Vector3.new(1.5, 2.2, 1.5), Vector3.new(x, 0.4, z), STONE_LIGHT })
			table.insert(pieces, { Vector3.new(1.9, 0.5, 1.9), Vector3.new(x, 1.7, z), OCHRE })
		end
	end
	for _, piece in pieces do
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Material = Enum.Material.SmoothPlastic
		part.Size, part.CFrame, part.Color = piece[1], CFrame.new(piece[2]), piece[3]
		part.Parent = ring
	end
	ring.WorldPivot = CFrame.identity
	return ring
end

-- Souffle du blizzard : neige projetée de la gueule vers la caméra, puis avalanche qui tombe autour du Yéti.
local function buildBreath(): (BasePart, ParticleEmitter, ParticleEmitter)
	local part = Instance.new("Part")
	part.Name = "CaptureBlizzard"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(4, 1, 4)
	local jet = VfxPresets.emitter("BlizzardJet", part)
	jet.EmissionDirection = Enum.NormalId.Front
	jet.Speed = NumberRange.new(20, 30)
	jet.SpreadAngle = Vector2.new(18, 18)
	jet.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 4.5) })
	jet.Rate = 110 * VfxPresets.Quality
	jet.Enabled = false
	local fall = VfxPresets.emitter("SnowSift", part)
	fall.LockedToPart = false
	fall.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 4) })
	fall.Lifetime = NumberRange.new(1.4, 2)
	fall.SpreadAngle = Vector2.new(70, 70)
	fall.Speed = NumberRange.new(4, 10)
	fall.Rate = 0
	return part, jet, fall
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
	if style == "Hourglass" then -- enfermé dans un sablier de glace formé entre ses griffes ; il le retourne et le temps se fige
		local form = smooth(t, { 0.85, 1.25 })
		local flip = smooth(t, LAST)
		local still = smooth(t, { 3.1, 3.2 }) -- le temps s'arrête : plus aucune secousse
		local function cup(side: number): CFrame -- paumes de chaque côté du sablier, qui s'écartent pour le laisser tourner
			local away = 1 - close + 0.8 * flip
			return idle(side):Lerp(CFrame.new(body + Vector3.new(side * (3.6 + 4 * away), 0, 1.2)) * CFrame.Angles(0, 0, rad(-90 * side)), close)
		end
		-- Une fois le sablier formé, la patte droite le porte par-dessous, paume ouverte ; la gauche s'écarte pour le montrer.
		local carry = smooth(t, { 1.25, 1.6 })
		local palm = CFrame.new(body - Vector3.new(0, 4.4, -1)) * CFrame.Angles(0, 0, math.pi)
		local away = CFrame.new(-12, 10, 8) * CFrame.Angles(0, math.pi, 0)
		right = cup(1):Lerp(palm, carry):Lerp(palm * CFrame.new(0, 1.5, 0), flip) -- la paume s'abaisse : le sablier flotte et se retourne seul
		left = cup(-1):Lerp(away, carry)
		mood.Right.Curl = -14 * rear + 30 * curl * (1 - carry) + 10 * carry
		mood.Left.Curl = -14 * rear + 30 * curl - 40 * flip
		mood.Flare = math.max(mood.Flare, flip) -- le sablier du poitrail se retourne, les aiguilles du cadran s'emballent
		mood.Jaw = math.max(mood.Jaw, 0.8 * flip * (1 - still))
		mood.Tremble *= 1 - still
		wide = 0.45 * flip
		swing *= CFrame.Angles(0, 0, math.pi * flip)
		shakes = shakes * (1 - still) + pulse(t, 2.95, 0.15) * 0.3 * (1 - still)
		local glass = self._glass
		if not glass then
			glass = buildHourglass()
			glass.Parent = workspace
			self._glass = glass
		end
		glass:ScaleTo(math.max(0.05, form))
		glass:PivotTo(CFrame.new(runner.X, RunConfig.FloorTop, runner.Z) * CFrame.new(body) * swing)
		for _, part in glass:GetChildren() do
			(part :: BasePart).LocalTransparencyModifier = if form > 0.02 then 0 else 1
		end
	end
	if style == "Statue" then -- un anneau de pierre sort du sol, il le porte sur sa paume comme une statue ; son emblème le pétrifie
		local form = smooth(t, { 0.8, 1.15 })
		local carry = smooth(t, { 1.15, 1.5 })
		local stone = smooth(t, { 2.85, 3.05 }) -- pétrifié : plus rien ne bouge
		local lock = smooth(t, { 3.05, 3.25 }) -- l'anneau se verrouille d'un quart de tour
		local function cup(side: number): CFrame -- les paumes guident l'anneau qui monte
			local away = 1 - close
			return idle(side):Lerp(CFrame.new(body + Vector3.new(side * (3.8 + 4 * away), -1.2, 1.2)) * CFrame.Angles(0, 0, rad(-90 * side)), close)
		end
		local pedestal = CFrame.new(body - Vector3.new(0, 4.6, -1)) * CFrame.Angles(0, 0, math.pi)
		right = cup(1):Lerp(pedestal, carry)
		left = cup(-1):Lerp(CFrame.new(-12, 10, 8) * CFrame.Angles(0, math.pi, 0), carry)
		mood.Right.Curl = -14 * rear + 30 * curl * (1 - carry) + 6 * carry
		mood.Left.Curl = -14 * rear + 30 * curl - 30 * last
		mood.Flare = math.max(mood.Flare, last) -- l'emblème, le grand anneau et les créneaux des yeux tournent
		mood.Jaw = math.max(mood.Jaw, 0.6 * last * (1 - stone))
		mood.Tremble *= 1 - stone
		body -= Vector3.new(sin(t * 13) * 0.12, sin(t * 17) * 0.1, 0) * raise * stone
		swing = swing:Lerp(CFrame.identity, stone)
		wide = 0.4 * last
		shakes = shakes * (1 - stone) + pulse(t, 3.15, 0.12) * 0.35
		local ring = self._ring
		if not ring then
			ring = buildRing()
			ring.Parent = workspace
			self._ring = ring
			local stoneLook = Instance.new("Highlight") -- le joueur devient gris pierre, sans contour
			stoneLook.FillColor, stoneLook.FillTransparency, stoneLook.OutlineTransparency = Color3.fromRGB(150, 140, 120), 1, 1
			stoneLook.DepthMode = Enum.HighlightDepthMode.Occluded
			stoneLook.Adornee = Players.LocalPlayer.Character
			stoneLook.Parent = ring
			self._stone = stoneLook
			local flash = Instance.new("Part")
			flash.Anchored, flash.CanCollide, flash.CanQuery, flash.CanTouch, flash.CastShadow = true, false, false, false, false
			flash.Material = Enum.Material.Neon
			flash.Color = Color3.fromRGB(255, 210, 74)
			flash.Transparency = 1
			flash.Parent = workspace
			self._flash = flash
		end
		ring:ScaleTo(math.max(0.05, form))
		local lift = CFrame.new(body - Vector3.new(0, 1.7 + 2 * (1 - form), 0)) * swing * CFrame.Angles(0, math.pi / 2 * lock, 0)
		ring:PivotTo(CFrame.new(runner.X, RunConfig.FloorTop, runner.Z) * lift)
		for _, part in ring:GetChildren() do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = if form > 0.02 then 0 else 1
			end
		end
		local stoneLook = self._stone
		if stoneLook then
			stoneLook.FillTransparency = 1 - 0.85 * stone
		end
	end
	local blizzard = 0
	if style == "Snowball" then -- roulé dans une boule de neige, puis il se frappe la poitrine et souffle un blizzard
		local form = smooth(t, { 0.85, 1.2 })
		local pat = sin(t * 18) * 0.5 * close * (1 - raise)
		local function pack(side: number): CFrame -- paumes de chaque côté de la boule, qui la tassent
			local away = 1 - close
			return idle(side):Lerp(CFrame.new(body - BALL_DROP + Vector3.new(side * (4.2 + 4 * away + pat), 0, 1.2)) * CFrame.Angles(0, 0, rad(-90 * side)), close)
		end
		local hold = smooth(t, SHOW) -- la main droite serre la boule seule
		-- La main droite garde la boule (à gauche de l'image) ; la gauche frappe le poitrail, bien visible à droite.
		right = pack(1)
		local beats = pulse(t, 2.38, 0.1) + pulse(t, 2.6, 0.1)
		local chest = CFrame.new(-8.5, 10, 15.6) * CFrame.Angles(0, math.pi, 0) -- poing contre le poitrail
		local away = CFrame.new(-11, 11.5, 9) * CFrame.Angles(0, math.pi, 0)
		local up = CFrame.new(-15, 14, 6) * CFrame.Angles(rad(50), 0, rad(20))
		left = pack(-1):Lerp(away, smooth(t, { 2, 2.25 })):Lerp(chest, beats):Lerp(up, last)
		mood.Right.Curl = -14 * rear + 30 * curl + 15 * hold
		mood.Left.Curl = -14 * rear + 30 * curl + 30 * smooth(t, { 2, 2.25 }) - 50 * last
		mood.Tremble = math.max(mood.Tremble, beats)
		blizzard = smooth(t, { 2.8, 2.9 }) * (1 - smooth(t, { 3.3, 3.45 }))
		mood.Jaw = math.max(mood.Jaw, beats * 0.4, blizzard)
		mood.Flare = math.max(mood.Flare, beats * 0.5, last)
		mood.Tremble = math.max(mood.Tremble, blizzard)
		nod = -14 * blizzard
		headAt += Vector3.new(0, 0.5, -2) * blizzard
		wide = 0.45 * last
		shakes += beats * 0.3 + blizzard * 0.2
		local ball = self._ball
		if not ball then
			ball = buildBall()
			ball.Parent = workspace
			self._ball = ball
			local part, jet, fall = buildBreath()
			part.Parent = workspace
			self._breath, self._jet, self._fall = part, jet, fall
		end
		local origin = CFrame.new(runner.X, RunConfig.FloorTop, runner.Z)
		ball:ScaleTo(math.max(0.05, form))
		ball:PivotTo(origin * CFrame.new(body - BALL_DROP) * swing)
		for _, part in ball:GetChildren() do
			(part :: BasePart).Transparency = if form > 0.02 then 0 else 1
		end
	end
	local croak = 0
	if style == "Tongue" then -- collé par la langue, soulevé devant la gueule, projeté dans la coiffe ; il coasse et frappe le sol
		local flight = smooth(t, { 2.78, 3.02 })
		local land = headAt + Vector3.new(0, 8, 1)
		body = body:Lerp(land, flight) + Vector3.new(0, 9 * flight * (1 - flight), 0)
		swing = swing:Lerp(CFrame.identity, flight) * CFrame.Angles(-math.pi * 2 * flight, 0, 0)
		local lift, slam = smooth(t, { 2.8, 3 }), smooth(t, { 3.04, 3.14 })
		local function press(side: number): CFrame -- les deux pattes se lèvent puis frappent le sol
			return idle(side):Lerp(CFrame.new(side * 13, GROUND_HAND + 4, 3), lift):Lerp(CFrame.new(side * 14, GROUND_HAND, 1), slam)
		end
		left, right = press(-1), press(1)
		mood.Left.Curl, mood.Right.Curl = -14 * rear - 10 * lift * (1 - slam), -14 * rear - 10 * lift * (1 - slam)
		local out = smooth(t, { 0.6, 0.78 }) * (1 - smooth(t, { 2.86, 3 }))
		croak = pulse(t, 3.18, 0.2)
		mood.Jaw = math.max(mood.Jaw, 0.8 * out, 0.5 * croak)
		mood.Flare = math.max(mood.Flare, 0.4 * show, croak)
		mood.Tremble = math.max(mood.Tremble, croak)
		wide = 0.85 * lift
		shakes += pulse(t, 0.8, 0.1) * 0.25 + pulse(t, 3.12, 0.12) * 0.4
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

	if style == "Tongue" then -- il retombe pile dans la coiffe, entre les yeux et les plumes
		body = body:Lerp((head * CFrame.new(0, 8.2, 0.8)).Position, smooth(t, { 2.98, 3.08 }))
	end

	local origin = CFrame.new(runner.X, RunConfig.FloorTop, runner.Z)
	if style == "Tongue" then
		local tongue, tip, sac = self._tongue, self._tip, self._sac
		if not (tongue and tip and sac) then
			local function piece(name: string, color: Color3): BasePart
				local part = Instance.new("Part")
				part.Name = name
				part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
				part.Material = Enum.Material.SmoothPlastic
				part.Color = color
				part.Transparency = 1
				part.Parent = workspace
				return part
			end
			tongue = piece("CaptureTongue", Color3.fromRGB(236, 112, 140))
			tip = piece("CaptureTongueTip", Color3.fromRGB(236, 112, 140))
			sac = piece("CaptureThroatSac", Color3.fromRGB(252, 232, 150))
			self._tongue, self._tip, self._sac = tongue, tip, sac
		end
		assert(tongue and tip and sac)
		local from = (origin * head * TOAD_MOUTH).Position
		local grab = (origin * CFrame.new(body - Vector3.new(0, 0.3, 0))).Position
		local reach = smooth(t, { 0.6, 0.8 }) * (1 - smooth(t, { 2.88, 3 })) -- la langue jaillit, colle, puis lâche et revient
		local to = from:Lerp(grab, reach)
		local length = (to - from).Magnitude
		tongue.Transparency = if length > 0.1 then 0 else 1
		tip.Transparency = tongue.Transparency
		if length > 0.1 then
			tongue.Size = Vector3.new(1.3, 0.6, length)
			tongue.CFrame = CFrame.lookAt(from:Lerp(to, 0.5), to)
			tip.Size = Vector3.new(1.4, 1, 1.4):Lerp(Vector3.new(3.4, 1.4, 3.4), smooth(t, { 0.78, 0.9 }))
			tip.CFrame = CFrame.new(to)
		end
		sac.Transparency = if croak > 0.03 then 0 else 1
		sac.Size = Vector3.new(6 + 2.5 * croak, 1.6 + 4.4 * croak, 5 + 3.5 * croak)
		sac.CFrame = origin * head * TOAD_SAC * CFrame.new(0, -2.6 * croak, -1.2 * croak)
	end
	local flash = self._flash
	if flash then -- éclair doré de l'emblème jusqu'au joueur
		local from, to = (origin * head * CFrame.new(0, 4.4, -4.8)).Position, (origin * CFrame.new(body)).Position
		local beam = pulse(t, 2.92, 0.14)
		flash.Size = Vector3.new(0.7, 0.7, (to - from).Magnitude)
		flash.CFrame = CFrame.lookAt(from:Lerp(to, 0.5), to)
		flash.Transparency = 1 - 0.85 * beam
	end
	local breath, jet, fall = self._breath, self._jet, self._fall
	if breath and jet and fall then
		breath.CFrame = origin * head * YETI_MOUTH
		jet.Enabled = blizzard > 0.05
		if not self._fell and t >= 2.95 then -- l'avalanche tombe autour de lui
			self._fell = true
			breath.CFrame = origin * CFrame.new(0, 26, 6)
			fall.EmissionDirection = Enum.NormalId.Bottom
			fall:Emit(VfxPresets.count(70))
			breath.CFrame = origin * head * YETI_MOUTH
		end
	end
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
	for _, thing in { self._ball, self._glass, self._breath, self._ring, self._flash, self._tongue, self._tip, self._sac } :: { Instance? } do
		if thing then
			thing:Destroy()
		end
	end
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
