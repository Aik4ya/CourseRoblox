--!strict
-- Mouvements des créatures épiques et légendaires (IMP-122) : repos, marche et un geste spectaculaire par espèce.
-- Mêmes conventions que CreatureMotion. `x` : temps depuis le début du geste (s), -1 hors geste ; il dure GESTURE.
-- Le Draconflagre joue ses clips Blender (IMP-119) ; les autres sont calculés, avec des courbes de clés (key).

local Clip = require(script.Parent.Clip)
local Dragon = require(script.Parent.Clips.ForgeDragon)

local GrandMotion = {}

GrandMotion.GESTURE = 3.6

export type Pose = { [string]: CFrame }
export type Motion = (pose: Pose, t: number, p: number, w: number, x: number) -> ()

local sin, cos, abs, max, clamp = math.sin, math.cos, math.abs, math.max, math.clamp
local angles, pi = CFrame.Angles, math.pi

local function at(x: number, y: number, z: number, rx: number, ry: number, rz: number): CFrame
	return CFrame.new(x, y, z) * angles(rx, ry, rz)
end

local function pair(pose: Pose, name: string, gesture: (number) -> CFrame)
	pose[`Right{name}`] = gesture(1)
	pose[`Left{name}`] = gesture(-1)
end

local function look(t: number): number
	return clamp(sin(t * 0.7) * 2.2, -1, 1)
end

-- Courbe de clés : temps, valeur, temps, valeur… Départ et arrivée en douceur entre deux clés ; 0 hors geste.
local function key(x: number, ...: number): number
	if x < 0 then
		return 0
	end
	local n = select("#", ...)
	local keys = { ... }
	for i = 1, n - 2, 2 do
		if x < keys[i + 2] then
			local u = clamp((x - keys[i]) / (keys[i + 2] - keys[i]), 0, 1)
			return keys[i + 1] + (keys[i + 3] - keys[i + 1]) * u * u * (3 - 2 * u)
		end
	end
	return keys[n]
end

-- Part du repos dans la pose : nulle en marche et pendant un geste (la tête ne regarde alors plus autour).
local function calm(w: number, x: number): number
	return (1 - w) * (1 - key(x, 0, 0, 0.4, 1, 3.1, 1, 3.6, 0))
end

-- Bascule du corps autour d'une hanche (y, z par rapport à la racine) : les pieds de ces pattes ne bougent pas.
local function tilt(a: number, y: number, z: number): CFrame
	return at(0, y - (y * cos(a) - z * sin(a)), z - (y * sin(a) + z * cos(a)), a, 0, 0)
end

-- Quatre pattes en diagonale : cuisse, puis bas de patte qui se plie quand elle est levée. `raise` : patte avant levée (geste).
local function walk(pose: Pose, p: number, w: number, swing: number, lift: number, upper: { string }, lower: { string }, tip: { string }, raise: number, level: number)
	for k = 1, 2 do
		for _, s in { 1, -1 } do
			local side = if s > 0 then "Right" else "Left"
			local phase = p + (if (k == 1) == (s > 0) then 0 else pi)
			local up = max(0, cos(phase)) * w
			local a = sin(phase) * swing * w
			local front = if k == 1 then raise else 0
			pose[side .. upper[k]] = at(0, up * lift * 0.4, 0, a + front * (if s > 0 then 1 else 0.7) - (if k == 2 then level else 0), 0, 0)
			pose[side .. lower[k]] = angles(-up * 0.55 - front * 1.2, 0, 0)
			if tip[k] ~= "" then
				pose[side .. tip[k]] = angles(up * 0.35 - a * 0.4, 0, 0)
			end
		end
	end
end

-- Vitesse de marche, en radians par seconde.
GrandMotion.Rates = {
	SylvanElder = 6, ForgottenColossus = 4.6, SolarCobra = 4, LastOasis = 4.2, OrganLion = 5.4, ForgeDragon = 4.7, OssuaryMammoth = 4.8, AshPhoenix = 5.4, BridgeSpider = 6, MountainWhale = 3, PrismPeacock = 5.4, SpringHydra = 4.2, FrostMoose = 5, AuroraLynx = 4.6, ChandelierSwan = 4.4, ChronoUnicorn = 4.6, ColonnadeHeron = 4.4, PantheonSerpent = 4, JaguarKing = 5, PyramidGorilla = 4, StarQuetzal = 3.6, PeakEagle = 3.4, SkyKoi = 3.4, SkyIbex = 3.4, SkyJelly = 3.4, SkyMoth = 3.4, SkySloth = 3.4,
} :: { [string]: number }

local Species: { [string]: Motion } = {}
GrandMotion.Species = Species

-- Zone 1 -----------------------------------------------------------------------------------------------------------

function Species.SylvanElder(pose, t, p, w, x) -- salue, puis se cabre ; l'étoile s'élève entre les bois
	local rest, breath = calm(w, x), sin(t * 1.9)
	local rear = key(x, 0, 0, 0.7, -0.06, 1.3, 0.5, 2.3, 0.46, 2.9, 0, 3.6, 0)
	local bow = key(x, 0, 0, 0.6, 1, 1.2, -0.4, 2.4, -0.3, 3.3, 0)
	local magic = key(x, 0, 0, 0.9, 0, 1.5, 1, 2.5, 1, 3.5, 0)
	local paw = magic * (0.9 + sin(t * 9) * 0.2)
	pose.Body = tilt(rear, -3.5, 6.7) * at(0, abs(sin(p)) * 1 * w, 0, 0, 0, sin(p) * 0.03 * w)
	pose.Chest = angles(breath * 0.015 + rear * 0.15, 0, 0)
	pose.Neck = angles(breath * 0.03 * rest - bow * 0.5 - sin(2 * p) * 0.05 * w, look(t) * 0.25 * rest, 0)
	pose.Head = angles(-bow * 0.35 + sin(2 * p - 0.5) * 0.04 * w - rear * 0.3, look(t) * 0.3 * rest, look(t) * 0.08 * rest)
	pose.Snout = angles(-magic * 0.12, 0, 0)
	pose.Mane = angles(sin(t * 2) * 0.06, 0, sin(t * 1.5) * 0.06)
	pair(pose, "Ear", function(s: number): CFrame
		return angles(0, s * sin(t * 1.3 + s) * 0.2, s * max(0, sin(t * 2.1 + s * 2) - 0.7) * 1.2)
	end)
	pair(pose, "Antler1", function(s: number): CFrame
		return angles(0, 0, -s * magic * 0.06)
	end)
	for i, name in { "Antler3", "AntlerTine", "Antler4", "AntlerTip", "AntlerInner", "AntlerFront" } do
		pair(pose, name, function(s: number): CFrame
			return at(0, magic * 0.25 * (1 + sin(t * 8 + i)), 0, 0, 0, s * sin(t * 1.8 + i) * 0.02)
		end)
	end
	pose.Star = at(0, sin(t * 2) * 0.7 + magic * 4.5, 0, 0, t * (1.2 + magic), 0)
	for i = 1, 3 do
		pose[`Tree{i}`] = angles(sin(t * 1.6 - i * 0.6) * 0.04 + rear * 0.1 * sin(t * 14 - i), 0, sin(t * 1.3 - i * 0.6) * 0.05 + sin(p - i * 0.5) * 0.05 * w)
	end
	pair(pose, "Cape", function(s: number): CFrame
		return angles(0, 0, s * (0.03 + abs(sin(p)) * 0.1 * w + magic * 0.14 + sin(t * 2 + s) * 0.02))
	end)
	for i, name in { "CapeFront", "CapeBack" } do
		pair(pose, name, function(s: number): CFrame
			return angles(sin(t * 2.2 + i) * 0.08, 0, s * (0.05 + magic * 0.2))
		end)
	end
	pose.Tail = angles(0.1 * w, sin(t * 4) * 0.3, 0)
	walk(pose, p, w, 0.42, 1.5, { "FrontLeg", "BackLeg" }, { "FrontShin", "BackShin" }, { "FrontHoof", "BackHoof" }, paw, rear)
end

function Species.ForgottenColossus(pose, t, p, w, x) -- lève les deux poings et frappe le sol ; l'arbre tremble
	local rest, breath = calm(w, x), sin(t * 1.3)
	local arms = key(x, 0, 0, 0.5, -0.25, 1.35, 2.5, 1.65, 2.6, 1.85, 0.75, 2.6, 0.7, 3.5, 0)
	local lean = key(x, 0, 0, 1.35, 0.16, 1.65, 0.18, 1.85, -0.34, 2.6, -0.3, 3.5, 0)
	local shock = if x > 1.85 then math.exp(-(x - 1.85) * 2) else 0
	local quake = shock * sin(t * 38)
	pose.Hips = at(0, abs(sin(p)) * 1.3 * w + shock * abs(sin((x - 1.85) * 9)) * 1.2, 0, 0, sin(p) * 0.1 * w, sin(p) * 0.06 * w)
	pose.Spine = angles(lean * 0.45, -sin(p) * 0.1 * w, 0)
	pose.Chest = at(0, breath * 0.3, 0, lean * 0.55 + breath * 0.015, look(t) * 0.1 * rest - sin(p) * 0.08 * w, -sin(p - 0.3) * 0.05 * w)
	pose.Head = angles(-lean * 0.7 + sin(t * 1.3 - 0.6) * 0.03, look(t) * 0.35 * rest, look(t) * 0.08 * rest)
	pose.Jaw = angles(-key(x, 0, 0, 1.2, 0, 1.5, 0.35, 2.4, 0.3, 3, 0) - max(0, sin(t * 1.3)) * 0.05, 0, 0)
	pair(pose, "Brow", function(s: number): CFrame
		return angles(0, 0, s * key(x, 0, 0, 1, 0.2, 2.6, 0.2, 3.5, 0))
	end)
	local beat = max(0, sin(t * 2.6)) ^ 6
	pose.Heart = at(0, 0, -beat * 0.5 - key(x, 0, 0, 1.4, 0.9, 2.6, 0.9, 3.5, 0), 0, 0, 0)
	pair(pose, "Shoulder", function(s: number): CFrame
		return at(0, breath * 0.35, 0, 0, 0, s * (breath * 0.015 + arms * 0.05))
	end)
	pair(pose, "Arm", function(s: number): CFrame
		return angles(arms - s * sin(p - 0.2) * 0.38 * w, 0, s * (0.03 + breath * 0.015))
	end)
	pair(pose, "Forearm", function(s: number): CFrame
		return angles(0.06 + max(0, -s * sin(p - 0.5)) * 0.35 * w + key(x, 0, 0, 0.6, 0.5, 1.35, 0.5, 1.85, 0.05, 3.5, 0) + sin(t * 1.3 + s) * 0.02, 0, 0)
	end)
	for i = 1, 3 do
		pair(pose, `Finger{i}`, function(s: number): CFrame
			return angles(sin(t * 1.5 + i * 0.7 + s) * 0.08 + key(x, 0, 0, 0.9, 0.5, 2.4, 0.5, 3.4, 0), 0, 0)
		end)
		pair(pose, `SideTree{i}`, function(s: number): CFrame
			return angles(sin(t * 1.5 - i * 0.6) * 0.05 + quake * 0.06, 0, sin(t * 1.2 - i * 0.5 + s) * 0.06 + sin(p - i * 0.5) * 0.06 * w)
		end)
	end
	for i = 1, 4 do
		pose[`Tree{i}`] = angles(sin(t * 1.1 - i * 0.5) * 0.02 - lean * 0.1 + quake * 0.03, 0, sin(t * 0.9 - i * 0.5) * 0.025 + sin(p - i * 0.4) * 0.03 * w)
	end
	pair(pose, "Vine", function(s: number): CFrame
		return angles(sin(t * 1.7 + s) * 0.12 + shock * sin(t * 12) * 0.4, 0, sin(t * 1.3) * 0.12 + sin(p - 1) * 0.15 * w)
	end)
	pair(pose, "Leg", function(s: number): CFrame
		local phase = p + (if s > 0 then 0 else pi)
		return at(0, max(0, cos(phase)) * 1.5 * w, 0, sin(phase) * 0.36 * w, 0, 0)
	end)
	pair(pose, "Foot", function(s: number): CFrame
		return angles(-sin(p + (if s > 0 then 0 else pi)) * 0.3 * w, 0, 0)
	end)
end

-- Zone 2 -----------------------------------------------------------------------------------------------------------

function Species.SolarCobra(pose, t, p, w, x) -- se replie, coiffe ouverte, puis frappe ; le soleil tourne et rayonne
	local back = key(x, 0, 0, 1.3, 1, 1.7, 1.05, 1.9, -1, 2.4, -0.85, 3.4, 0)
	local blaze = key(x, 0, 0, 0.9, 1, 2.8, 1, 3.6, 0)
	local open = key(x, 0, 0, 1.5, 0.15, 1.85, 1, 2.5, 0.9, 3, 0)
	local f = t * 1.5
	pose.Coil = angles(0, sin(p) * 0.1 * w, 0)
	pose.CoilTop = angles(0, sin(f * 0.6) * 0.05 - sin(p) * 0.12 * w, 0)
	pair(pose, "CoilSide", function(s: number): CFrame
		return at(0, 0, s * sin(p) * 0.8 * w, 0, 0, 0)
	end)
	for i = 1, 4 do
		pose[`Neck{i}`] = angles((if i <= 2 then 0.26 else -0.14) * back + sin(f - i * 0.5) * 0.03, sin(f * 0.6 - i * 0.4) * 0.05, sin(f * 0.8 - i * 0.6) * 0.05 + sin(p - i * 0.6) * 0.07 * w)
	end
	pose.Head = angles(-0.14 * back + sin(f - 2.4) * 0.04, look(t) * 0.3 * (1 - blaze), -sin(f * 0.8 - 2.4) * 0.12)
	pose.Jaw = angles(-open * 0.42, 0, 0)
	pair(pose, "Fang", function(_s: number): CFrame
		return angles(open * 0.35, 0, 0)
	end)
	local flick = max(0, sin(t * 2.2)) ^ 4
	pose.Tongue = at(0, 0, 2.2 * (1 - flick) * (1 - open), sin(t * 26) * 0.25 * flick, 0, 0)
	pair(pose, "Brow", function(s: number): CFrame
		return angles(0, 0, s * blaze * 0.2)
	end)
	for i = 1, 3 do
		pair(pose, `Hood{i}`, function(s: number): CFrame
			return at(s * blaze * 0.8, 0, 0, 0, s * (sin(f * 1.3 - i * 0.5) * 0.1 - 0.12 + blaze * 0.35), 0)
		end)
	end
	pose.HoodTop = at(0, blaze * 1, 0, sin(f) * 0.04, 0, 0)
	pose.Amulet = angles(sin(f * 1.4) * 0.08 - back * 0.3, 0, sin(f) * 0.1)
	pose.Sun = at(0, 0, 0.6 * blaze, 0, 0, sin(t * 0.7) * 0.06 + blaze * sin(t * 2) * 0.12)
	local ray = blaze * (2 + sin(t * 10)) * 0.7
	pose.RayTop = at(0, sin(t * 2) * 0.3 + ray, 0, 0, 0, 0)
	for i, d in { Vector2.new(1, 0), Vector2.new(0.75, 0.66), Vector2.new(0.42, 0.9), Vector2.new(0.93, 0.37) } do
		pair(pose, `Ray{i}`, function(s: number): CFrame
			local out = sin(t * 2 + i * 0.8) * 0.3 + ray
			return CFrame.new(s * d.X * out, d.Y * out, 0)
		end)
		pair(pose, `Shard{i}`, function(s: number): CFrame
			return at(s * blaze * 2.5, sin(t * 1.4 + i * 1.5 + s) * 1.2 + blaze * 2, 0, t * 0.6 + i, t * (0.9 + blaze), 0)
		end)
	end
	pose.Tail1 = angles(0.08 + sin(t * 2) * 0.05, sin(t * 2.4) * 0.12 + sin(p) * 0.2 * w, 0)
	pose.Tail2 = angles(0, sin(t * 2.4 - 0.8) * 0.2 + blaze * sin(t * 30) * 0.2, 0.15 + blaze * 0.4)
end

function Species.LastOasis(pose, t, p, w, x) -- lève la tête et appelle ; l'eau jaillit, les palmes dansent, le temple s'ouvre
	local rest, breath = calm(w, x), sin(t * 1.4)
	local call = key(x, 0, 0, 0.5, -0.25, 1.2, 1, 2.6, 0.95, 3.5, 0)
	local stomp = key(x, 0, 0, 0.8, 0, 1.2, 0.7, 1.5, 0, 1.9, 0.6, 2.2, 0)
	local wind = 0.06 + max(0, call) * 0.12
	pose.Body = at(0, abs(sin(p)) * 1 * w + breath * 0.2 * rest, 0, sin(2 * p) * 0.015 * w, 0, sin(p) * 0.035 * w)
	for i = 1, 3 do
		pose[`Neck{i}`] = angles(call * 0.14 + breath * 0.02 - sin(2 * p - i * 0.5) * 0.04 * w, look(t) * 0.12 * rest, 0)
	end
	pose.Head = angles(call * 0.12 + sin(t * 1.4 - 0.8) * 0.03 + sin(2 * p - 2) * 0.05 * w, look(t) * 0.25 * rest, max(0, call) * sin(t * 7) * 0.08)
	local chew = max(0, sin(t * 0.5)) * rest
	pose.Jaw = at(sin(t * 5) * 0.4 * chew, 0, 0, -max(0, call) * 0.35 - abs(sin(t * 5)) * 0.07 * chew, 0, 0)
	pose.Beard1 = angles(sin(t * 3) * 0.1 - call * 0.2, 0, sin(t * 2.3) * 0.1 + max(0, call) * sin(t * 7 - 1) * 0.3)
	pose.Beard2 = angles(sin(t * 3 - 0.7) * 0.15, 0, sin(t * 2.3 - 0.7) * 0.15)
	pair(pose, "Ear", function(s: number): CFrame
		return angles(0, s * sin(t * 1.8 + s) * 0.2, s * max(0, call) * 0.4)
	end)
	pair(pose, "Eyelid", function(_s: number): CFrame
		return CFrame.new(0, -(max(0, sin(t * 1.1) - 0.97) * 33) * 1.2 + max(0, call) * 0.4, 0)
	end)
	for i = 1, 2 do
		pair(pose, `Veil{i}`, function(s: number): CFrame
			return angles(sin(t * 2 - i * 0.7) * 0.08 + sin(2 * p - i) * 0.08 * w, 0, s * (0.03 + max(0, call) * 0.2))
		end)
		pair(pose, `Drop{i}`, function(_s: number): CFrame
			local fall = (t * (0.9 + max(0, call)) + i * 0.5) % 1
			return CFrame.new(0, 1.5 - fall * fall * 6, 0)
		end)
	end
	pair(pose, "Waterfall", function(s: number): CFrame
		return at(s * (sin(t * 6) * 0.12 + max(0, call) * (0.7 + sin(t * 14) * 0.2)), sin(t * 4) * 0.15, 0, 0, 0, s * max(0, call) * 0.1)
	end)
	for i = 1, 5 do
		pair(pose, `Rib{i}`, function(s: number): CFrame
			return angles(0, 0, s * (breath * 0.02 + 0.01))
		end)
	end
	pose.TempleRoof = at(0, max(0, call) * (2.4 + sin(t * 5) * 0.3), 0, 0, 0, 0)
	pose.TempleDoor = CFrame.new(0, 0, -max(0, call) * 1.5)
	for i = 1, 3 do
		pose[`Palm{i}_1`] = angles(sin(t * 1.3 + i) * wind * 0.5, 0, sin(t * 1.1 + i * 2) * wind * 0.6 + sin(p - 0.6) * 0.04 * w)
		pose[`Palm{i}_2`] = angles(sin(t * 1.3 + i - 0.6) * wind, 0, sin(t * 1.1 + i * 2 - 0.6) * wind + sin(p - 1.2) * 0.05 * w)
		for d, way in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
			for k = 1, 2 do
				local a = sin(t * (2 + max(0, call) * 0.2) + i + d * 1.4 - k * 0.8) * wind * 1.8 * k
				pose[`Frond{i}_{d}_{k}`] = angles(-way.Z * a, 0, way.X * a)
			end
		end
		pose[`Lily{i}`] = at(0, sin(t * 1.5 + i * 2) * 0.3, 0, 0, sin(t * 0.5 + i) * 0.4, 0)
	end
	pose.Tail1 = angles(0, 0, sin(t * 1.9) * 0.2)
	pose.Tail2 = angles(0, 0, sin(t * 1.9 - 0.8) * 0.35)
	for k, name in { "Front", "Back" } do
		for _, s in { 1, -1 } do
			local side = if s > 0 then "Right" else "Left"
			local phase = p + (if (k == 1) == (s > 0) then 0 else pi)
			local raise = if k == 1 and s > 0 then stomp else 0
			pose[`{side}{name}Leg`] = at(0, max(0, cos(phase)) * 1.6 * w + raise * 2.4, 0, sin(phase) * 0.3 * w + raise * 0.5, 0, 0)
			pose[`{side}{name}Foot`] = angles(-sin(phase) * 0.22 * w - raise * 0.7, 0, 0)
		end
	end
end

-- Zone 3 -----------------------------------------------------------------------------------------------------------

function Species.OrganLion(pose, t, p, w, x) -- rugit ; les tuyaux jouent une gamme et la crinière s'ouvre
	local rest, breath = calm(w, x), sin(t * 1.7)
	local roar = key(x, 0, 0, 0.8, -0.5, 1.15, 1, 2.6, 0.9, 3.4, 0)
	local loud = max(0, roar)
	pose.Body = at(0, abs(sin(p)) * 0.9 * w, loud * -0.8, 0, sin(p) * 0.04 * w, sin(p) * 0.025 * w)
	pose.Chest = angles(breath * 0.02 + roar * 0.07, -sin(p) * 0.06 * w, 0)
	pose.Head = angles(roar * 0.28 + breath * 0.02 - sin(2 * p) * 0.04 * w, look(t) * 0.28 * rest * (1 - loud), loud * sin(t * 16) * 0.04 + look(t) * 0.06 * rest)
	pose.Jaw = angles(-loud * 0.62 - max(0, sin(t * 1.7)) * 0.04, 0, 0)
	pose.Beard1 = angles(sin(t * 2.5) * 0.08, 0, loud * sin(t * 16 - 1) * 0.2)
	pose.Beard2 = angles(sin(t * 2.5 - 0.7) * 0.12, 0, loud * sin(t * 16 - 2) * 0.3)
	pose.Nose = angles(loud * 0.12, 0, 0)
	pose.Crown = at(0, loud * (1 + sin(t * 12) * 0.2), 0, 0, 0, 0)
	pair(pose, "Brow", function(s: number): CFrame
		return angles(0, 0, s * loud * 0.22)
	end)
	pair(pose, "Ear", function(s: number): CFrame
		return angles(loud * 0.35, s * sin(t * 1.4 + s) * 0.15, 0)
	end)
	-- Orgue : chaque tuyau monte à son tour, de plus en plus haut pendant le rugissement.
	local function note(i: number): number
		return max(0, sin(t * 2.2 - i * 0.9)) ^ 3 * 0.8 + loud * max(0, sin(t * 11 - i * 1.1)) * 3
	end
	pose.Mane0 = at(0, note(0), 0, loud * 0.07, 0, 0)
	for i = 1, 5 do
		pair(pose, `Mane{i}`, function(s: number): CFrame
			return at(s * loud * i * 0.35, note(i), 0, loud * 0.07, 0, -s * loud * 0.05 * i)
		end)
		pose[`Pipe{i}`] = CFrame.new(0, note(i + 1), 0)
		pair(pose, `SidePipe{i}`, function(s: number): CFrame
			return at(0, note(i + 1.6), 0, 0, 0, -s * loud * 0.12)
		end)
	end
	for i = 1, 4 do
		pair(pose, `ManeFront{i}`, function(s: number): CFrame
			return at(0, note(i + 0.5) * 0.6, 0, 0, 0, -s * loud * 0.04 * i)
		end)
	end
	for i = 1, 3 do
		pose[`Tail{i}`] = angles(sin(t * 1.5 - i * 0.6) * 0.05, 0, sin(t * 1.8 - i * 0.7) * 0.14 + loud * sin(t * 9 - i) * 0.1)
	end
	for i = 1, 2 do
		pose[`TailFlame{i}`] = at(0, abs(sin(t * 7 + i)) * (0.4 + loud), 0, sin(t * 6 - i) * 0.12, 0, sin(t * 5 - i) * 0.15)
	end
	walk(pose, p, w, 0.36, 1.8, { "FrontLeg", "Thigh" }, { "FrontPaw", "Shin" }, { "", "BackPaw" }, 0, 0)
	pose.RightFrontPaw *= angles(sin(p) * 0.1 * w, 0, 0)
end

local IDLE, WALK, ROAR = Clip.load(Dragon.Idle), Clip.load(Dragon.Walk), Clip.load(Dragon.Roar)
local CLIP_UNIT = 6.5 -- briques par unité des clips et des détails du dragon, réglés en studs

function Species.ForgeDragon(pose, t, p, w, x) -- rugit, ailes ouvertes ; le volcan entre en éruption
	local roar = key(x, 0, 0, 0.3, 1, 3.3, 1, 3.6, 0)
	local power = key(x, 0, 0, 0.9, 0, 1.15, 1, 2.3, 1, 2.9, 0)
	local function put(name: string, value: CFrame)
		pose[name] = value.Rotation + value.Position * CLIP_UNIT
	end
	for name in IDLE.Joints do
		pose[name] = CFrame.identity
	end
	for _, clip in { WALK, ROAR } do
		for name in clip.Joints do
			pose[name] = CFrame.identity
		end
	end
	for name in pose do
		local value = (Clip.sample(IDLE, name, t) or CFrame.identity)
		if w > 0 then
			value = value:Lerp(Clip.sample(WALK, name, p / (2 * pi) * WALK.Length) or CFrame.identity, w)
		end
		if roar > 0 then
			value = value:Lerp(Clip.sample(ROAR, name, x) or CFrame.identity, roar)
		end
		put(name, value)
	end
	for side, s in { Left = -1, Right = 1 } do
		for i = 1, 5 do
			put(`{side}Lava{i}`, angles(sin(t * 2.4 - i * 0.7 + s) * (0.05 + power * 0.12), 0, 0))
			local fall = (t * (0.5 + power * 0.4) + i * 0.37 + s * 0.2) % 1
			put(`{side}LavaDrop{i}`, CFrame.new(0, -fall * fall * 0.8, 0))
		end
		for i = 1, 3 do
			local a = t * 1.8 + i * 2.1 + s
			put(`{side}Bomb{i}`, angles(a, a * 0.7, 0) + Vector3.new(s * power, sin(a) * 0.25 + power * 1.2, 0))
		end
		put(`{side}Splash`, CFrame.new(0, abs(sin(t * 3 + s)) * (0.15 + power * 0.5), 0))
	end
	put("Eruption1", at(0, sin(t * 5) * 0.12 + power * 0.5, 0, 0, t * 0.8, 0))
	put("Eruption2", CFrame.new(0, sin(t * 5 - 1) * 0.15 + power * 0.7, 0))
	for i = 1, 4 do
		put(`Smoke{i}`, CFrame.new(sin(t * 0.8 + i * 1.7) * 0.2, sin(t * 1.1 + i) * 0.2 + power * 0.5, 0))
		put(`Crystal{i}`, angles(0, 0, sin(t * 30 + i) * 0.03 * power))
	end
end

-- Zone 4 -----------------------------------------------------------------------------------------------------------

function Species.OssuaryMammoth(pose, t, p, w, x) -- barrit, trompe dressée ; les bougies s'embrasent, l'esprit s'élève
	local rest, breath = calm(w, x), sin(t * 1.3)
	local call = key(x, 0, 0, 0.7, -0.3, 1.3, 1, 2.6, 1, 3.5, 0)
	local loud = max(0, call)
	local rear = key(x, 0, 0, 0.8, -0.02, 1.4, 0.17, 2.4, 0.15, 2.75, 0, 3.6, 0)
	local thud = if x > 2.75 then math.exp(-(x - 2.75) * 4) * sin((x - 2.75) * 30) else 0
	pose.Body = tilt(rear, -9, 12.5) * at(0, abs(sin(p)) * 1 * w + breath * 0.2 * rest - thud * 0.5, 0, 0, 0, sin(p) * 0.04 * w)
	pose.Head = angles(call * 0.2 + breath * 0.025 - sin(2 * p) * 0.035 * w, look(t) * 0.2 * rest * (1 - loud), sin(p) * 0.04 * w)
	for i = 1, 5 do
		-- Trompe : pendante et souple, puis enroulée vers l'avant et le haut.
		pose[`Trunk{i}`] = angles(sin(t * 1.4 - i * 0.6) * 0.05 * i * 0.6 + call * (if i <= 2 then 0.55 else 0.38) + sin(2 * p - i * 0.5) * 0.05 * w, 0, sin(t * 1.1 - i * 0.5) * 0.06 + sin(p - i * 0.5) * 0.08 * w + loud * sin(t * 13 - i) * 0.04)
	end
	pair(pose, "Ear", function(s: number): CFrame
		return angles(0, -s * (max(0, sin(t * 1.6)) * 0.25 + loud * (0.5 + sin(t * 9) * 0.2)), 0)
	end)
	pair(pose, "EarTip", function(s: number): CFrame
		return angles(0, 0, s * (sin(t * 1.6 - 0.8) * 0.1 + loud * sin(t * 9 - 1) * 0.25))
	end)
	pair(pose, "Brow", function(s: number): CFrame
		return angles(0, 0, -s * loud * 0.15)
	end)
	pair(pose, "TuskFlame", function(s: number): CFrame
		return at(0, abs(sin(t * 6 + s)) * 0.4 + loud * (1.2 + sin(t * 15) * 0.4), 0, 0, t * 2, sin(t * 5 + s) * 0.15)
	end)
	for i = 1, 3 do
		pair(pose, `Rib{i}`, function(s: number): CFrame
			return angles(0, 0, s * (breath * 0.025 + 0.02 + loud * 0.14))
		end)
		pose[`Spirit{i}`] = at(sin(t * 1.2 + i) * 0.4, sin(t * 1.8 - i * 0.6) * 0.5 + loud * 1.2, 0, 0, sin(t * 1.5 - i * 0.5) * 0.3, sin(t * 2.4 - i) * 0.08)
	end
	for i = 1, 8 do
		pair(pose, `Wool{i}`, function(s: number): CFrame
			return angles(sin(t * 1.6 - i * 0.5) * 0.07 + sin(2 * p - i * 0.4) * 0.07 * w, 0, s * (0.02 + abs(thud) * 0.4))
		end)
	end
	for i = 1, 4 do
		pair(pose, `Bib{i}`, function(_s: number): CFrame
			return angles(sin(t * 1.7 - i * 0.5) * 0.05 + sin(2 * p - 1) * 0.08 * w, 0, 0)
		end)
	end
	for i = 1, 6 do
		pose[`Candle{i}`] = angles(thud * 0.08, 0, sin(p - 0.5) * 0.04 * w)
		pose[`CandleFlame{i}`] = at(0, abs(sin(t * 6 + i * 1.7)) * 0.35 + loud * (1.1 + sin(t * 14 + i) * 0.5), 0, sin(t * 5 + i) * 0.12, t * 1.5 + i, sin(t * 6.5 + i * 2) * 0.12)
	end
	for i = 1, 2 do
		pose[`Tuft{i}`] = angles(sin(t * 2 + i) * 0.12, 0, sin(t * 1.5 + i) * 0.12)
		pose[`Tail{i}`] = angles(0, 0, sin(t * 2 - i * 0.8) * 0.2)
	end
	for k, name in { "Front", "Back" } do
		for _, s in { 1, -1 } do
			local side = if s > 0 then "Right" else "Left"
			local phase = p + (if (k == 1) == (s > 0) then 0 else pi)
			local raise = if k == 1 then rear * 3.2 * (if s > 0 then 1 else 0.6) else -rear
			pose[`{side}{name}Leg`] = at(0, max(0, cos(phase)) * 1.5 * w, 0, sin(phase) * 0.34 * w + raise, 0, 0)
			pose[`{side}{name}Foot`] = angles(-sin(phase) * 0.22 * w - (if k == 1 then rear * 3 else 0), 0, 0)
		end
	end
end

function Species.AshPhoenix(pose, t, p, w, x) -- s'élève à grands coups d'ailes, crie et fait flamber sa traîne
	local rest, breath = calm(w, x), sin(t * 1.8)
	local fly = key(x, 0, 0, 0.5, -0.12, 1.3, 1, 2.6, 1, 3.4, 0)
	local air = max(0, fly)
	local cry = key(x, 0, 0, 1.2, 0, 1.5, 1, 2.4, 1, 2.8, 0)
	local f = t * 8.5
	local spread = key(x, 0, 0, 0.4, 0, 0.9, 1, 2.8, 1, 3.5, 0)
	pose.Hips = at(0, abs(sin(p)) * 1 * w + fly * 11 - air * sin(f) * 1.6, 0, air * 0.12, 0, sin(p) * 0.05 * w)
	pose.Spine = angles(breath * 0.012, 0, 0)
	pose.Chest = angles(breath * 0.02 + air * 0.1, -sin(p) * 0.04 * w, 0)
	pose.Neck1 = angles(breath * 0.02 - sin(2 * p) * 0.06 * w + cry * 0.08, look(t) * 0.12 * rest, 0)
	pose.Neck2 = angles(-breath * 0.02 + sin(2 * p) * 0.08 * w + cry * 0.1, look(t) * 0.15 * rest, 0)
	pose.Head = angles(cry * 0.15 - air * 0.12 - sin(2 * p) * 0.03 * w, look(t) * 0.3 * rest * (1 - air), look(t + 0.6) * 0.12 * rest)
	pose.Jaw = angles(-cry * 0.5, 0, 0)
	pose.Beak = angles(cry * 0.12, 0, 0)
	pose.Flame = at(0, 0, -cry * (1.6 + sin(t * 20) * 0.5), 0, 0, 0)
	pair(pose, "Brow", function(s: number): CFrame
		return angles(0, 0, s * cry * 0.15)
	end)
	for i = 1, 3 do
		pose[`Crest{i}`] = angles(sin(t * 2.3 - i * 0.7) * 0.07 - air * 0.12, 0, sin(t * 1.9 - i * 0.6) * 0.06)
		pose[`Ash{i}`] = at(sin(t + i * 2) * 0.8, (t * 0.5 + i * 0.33) % 1 * 3, 0, t + i, t * 1.3, 0)
	end
	for i = 1, 2 do
		pair(pose, `CrestSide{i}`, function(s: number): CFrame
			return angles(sin(t * 2.3 - i * 0.7) * 0.08, 0, -s * cry * 0.15)
		end)
	end
	for i = 1, 6 do
		-- Battement qui se propage de l'épaule à la pointe ; au repos, les ailes respirent.
		pair(pose, `Wing{i}`, function(s: number): CFrame
			local beat = sin(f - i * 0.45) * (if i == 1 then 0.42 else 0.13)
			return angles(0, s * spread * sin(f - 1.2 - i * 0.4) * 0.04, s * (spread * (beat - (if i == 1 then 0.32 else 0.06)) + sin(t * 1.8 - i * 0.45) * 0.022 * (1 - spread) - abs(sin(p)) * 0.02 * w))
		end)
	end
	for i = 1, 3 do
		for k = 1, 5 do
			pair(pose, `Tail{i}_{k}`, function(s: number): CFrame
				return angles(sin(t * 2 - k * 0.7 - i * 0.3) * 0.035 + air * (sin(t * 5 - k * 0.8) * 0.06 - (if k == 1 then 0.1 else 0)), s * (air * 0.07 * (i - 0.5) * (if k <= 2 then 1 else 0)) + sin(t * 1.4 - k * 0.6) * 0.04 + sin(p - k * 0.5) * 0.04 * w, 0)
			end)
		end
	end
	pair(pose, "Thigh", function(s: number): CFrame
		local phase = p + (if s > 0 then 0 else pi)
		return at(0, max(0, cos(phase)) * 1.5 * w, 0, sin(phase) * 0.4 * w - air * 0.3, 0, 0)
	end)
	pair(pose, "Knee", function(s: number): CFrame
		return angles(-max(0, cos(p + (if s > 0 then 0 else pi))) * 0.4 * w - air * 0.25, 0, 0)
	end)
	pair(pose, "Foot", function(s: number): CFrame
		local phase = p + (if s > 0 then 0 else pi)
		return angles((max(0, cos(phase)) * 0.4 - sin(phase) * 0.4) * w - air * 0.5 + air * sin(t * 4 + s) * 0.1, 0, 0)
	end)
	for i = 1, 3 do
		pair(pose, `Toe{i}`, function(_s: number): CFrame
			return angles(-air * 0.5, 0, 0)
		end)
	end
end

-- Zone 5 -----------------------------------------------------------------------------------------------------------

function Species.BridgeSpider(pose, t, p, w, x) -- dresse les pattes avant, crocs ouverts ; les cristaux vibrent, les ponts claquent
	local rest, breath = calm(w, x), sin(t * 1.6)
	local threat = key(x, 0, 0, 0.5, -0.15, 1.2, 1, 2.6, 0.95, 3.4, 0)
	local big = max(0, threat)
	local shift = Vector3.new(sin(p) * 0.3 * w, breath * 0.7 * rest + abs(sin(p)) * 0.5 * w + threat * 2, big * 1.2)
	local pitch = threat * 0.12
	pose.Body = angles(pitch, 0, 0) + shift
	local steady = angles(-pitch, 0, 0) * CFrame.new(-shift) -- les hanches compensent : les pieds restent posés
	pose.Abdomen = angles(sin(t * 1.6 - 0.6) * 0.03 - big * 0.1, sin(p - 0.5) * 0.05 * w, big * sin(t * 18) * 0.015)
	pose.Crystal = at(0, big * (1.2 + sin(t * 16) * 0.3), 0, 0, 0, 0)
	for i, name in { "CrystalFront", "CrystalBack" } do
		pair(pose, name, function(s: number): CFrame
			return at(0, big * (1 + sin(t * 16 + i * 2 + s) * 0.35), 0, 0, 0, -s * big * 0.06)
		end)
	end
	pose.Head = angles(sin(t * 1.6 - 1) * 0.03 + big * 0.06, look(t) * 0.14 * rest * (1 - big), look(t + 0.7) * 0.06 * rest)
	pair(pose, "Fang", function(s: number): CFrame
		return angles(sin(t * 2.5 + s) * 0.06 + big * (0.35 + sin(t * 14 + s * 1.5) * 0.15), 0, s * big * 0.25)
	end)
	for i = 1, 2 do
		pair(pose, `Palp{i}`, function(s: number): CFrame
			return angles(sin(t * 3 + s * 1.5 - i) * 0.12 + big * 0.2, 0, 0)
		end)
	end
	pair(pose, "Tassel", function(s: number): CFrame
		return angles(sin(t * 2 + s) * 0.12, 0, sin(t * 1.7) * 0.12 + sin(p - 0.6) * 0.12 * w)
	end)
	pose.Rope = angles(sin(t * 1.4) * 0.08 + sin(2 * p - 1) * 0.06 * w, 0, sin(t * 1.1) * 0.1 + sin(p - 0.8) * 0.12 * w)
	pose.Coil = angles(0, t * 0.5, 0)
	for i = 1, 4 do
		for _, s in { 1, -1 } do
			local leg = `{if s > 0 then "Right" else "Left"}Leg{i}`
			local phase = p + pi * ((i + (if s > 0 then 0 else 1)) % 2)
			local up = max(0, cos(phase)) * w
			local raise = if i == 1 then big else 0
			pose[`{leg}Hip`] = steady * angles(raise * 0.35, s * sin(phase) * 0.16 * w + s * raise * 0.25, s * (up * 0.1 + raise * 0.2))
			pose[`{leg}Femur`] = angles(0, 0, s * (up * 0.07 + raise * 0.2))
			pose[`{leg}Tibia`] = angles(0, 0, -s * up * 0.08 + s * raise * (0.35 + sin(t * 7 + s) * 0.08))
			pose[`{leg}Shin`] = angles(0, 0, s * raise * 0.25)
			pose[`{leg}Ankle`] = angles(0, 0, s * raise * 0.15)
		end
	end
	for i = 1, 9 do
		local sag = sin(i / 10 * pi)
		pose[`Plank{i}`] = at(0, sin(t * 1.8 - i * 0.6) * 0.5 * sag + big * sin(t * 12 - i) * 0.8 * sag, 0, sin(t * 1.5 - i * 0.5) * 0.06, 0, sin(t * 1.8 - i * 0.6) * 0.05)
		pose[`PlankFlag{i}`] = angles(0.1 + sin(t * 4 - i * 0.8) * 0.2 + big * 0.3, 0, 0)
	end
	for i = 1, 3 do
		for j = 1, 3 do
			pair(pose, `Side{i}Plank{j}`, function(s: number): CFrame
				return at(0, sin(t * 1.7 + i - j * 0.6 + s) * 0.4, 0, sin(t * 1.5 + i - j * 0.6) * 0.06, 0, 0)
			end)
		end
	end
end

function Species.MountainWhale(pose, t, p, w, x) -- se cambre comme une baleine qui saute, chante, souffle et claque de la queue
	local f = t * 1.15
	local leap = key(x, 0, 0, 0.6, -0.35, 1.5, 1, 2.2, 0.8, 2.8, -0.25, 3.5, 0)
	local song = key(x, 0, 0, 1, 0, 1.5, 1, 2.3, 0.9, 2.8, 0)
	local blow = key(x, 0, 0, 1.2, 0, 1.5, 1, 2.6, 0.8, 3.4, 0)
	pose.Body = at(0, 1.5 + sin(f) * 1.6 + leap * 6, 0, leap * 0.3 + sin(f - 0.8) * 0.025, 0, sin(f * 0.6) * 0.035)
	pose.Neck = angles(sin(f - 0.4) * 0.02 + leap * 0.06, 0, 0)
	pose.Head = angles(song * 0.12 + sin(f - 0.2) * 0.02, look(t) * 0.06 * (1 - w), 0)
	pose.Jaw = angles(-song * 0.3 - max(0, sin(f)) * 0.03, 0, 0)
	pair(pose, "Brow", function(s: number): CFrame
		return at(0, song * 0.5 + max(0, sin(t * 0.8)) * 0.15, 0, 0, 0, -s * song * 0.12)
	end)
	for i = 1, 5 do
		pair(pose, `Baleen{i}`, function(_s: number): CFrame
			return angles(sin(t * 2 - i * 0.5) * 0.06 + song * sin(t * 15 - i) * 0.08, 0, 0)
		end)
	end
	pose.Rear = angles(sin(f - 1) * 0.05 - leap * 0.1, 0, 0)
	for i = 1, 4 do
		pose[`Tail{i}`] = angles(sin(f * (1 + w * 0.4) - 1.2 - i * 0.5) * 0.07 - leap * 0.1, sin(t * 0.7 - i * 0.4) * 0.03, 0)
	end
	pose.Fluke = angles(sin(f - 3.8) * 0.16 - leap * 0.35, 0, 0)
	for i = 1, 3 do
		pair(pose, `Fluke{i}`, function(s: number): CFrame
			return angles(sin(f - 4 - i * 0.4) * 0.07 - leap * 0.08, 0, s * sin(f - 4 - i * 0.4) * 0.04)
		end)
	end
	for i = 1, 4 do
		pair(pose, `Fin{i}`, function(s: number): CFrame
			return angles(0, 0, s * (sin(f * 1.3 - i * 0.5) * 0.1 + leap * 0.13))
		end)
	end
	for i = 1, 5 do
		pair(pose, `FinRock{i}`, function(s: number): CFrame
			return angles(sin(t * 1.5 + i + s) * 0.12, 0, sin(t * 1.2 + i) * 0.12 - s * leap * 0.2)
		end)
	end
	pose.Spout = at(0, sin(t * 5) * 0.2 + blow * 0.8, 0, 0, 0, 0)
	pose.SpoutTop = at(0, sin(t * 5 - 0.8) * 0.4 + blow * (2.4 + sin(t * 16) * 0.5), 0, 0, 0, 0)
	pose.SpoutDrop = at(0, abs(sin(t * 3)) * 1.2 + blow * 3, 0, 0, t * 2, 0)
	for name, s in { Left = -1, Right = 1 } do
		pose[`Spout{name}1`] = at(s * blow * 0.6, sin(t * 5 - 1.2) * 0.2, 0, 0, 0, s * blow * 0.25)
		pose[`Spout{name}2`] = CFrame.new(0, -((t * 1.1 + s * 0.25) % 1) ^ 2 * 2.5, 0)
	end
	pose.ShrineRoof = at(0, blow * 0.8, 0, 0, 0, sin(t * 1.3) * 0.015)
	pose.Waterfall1 = CFrame.new(0, sin(t * 6) * 0.15, -0.1 + sin(t * 5) * 0.1)
	pose.Waterfall2 = CFrame.new(0.1 + sin(t * 5 + 1) * 0.1, sin(t * 6 + 1) * 0.15, 0)
	pose.Foam = at(0, sin(t * 7) * 0.3, 0, 0, t, 0)
	pose.Isle = at(0, sin(t * 0.9) * 0.9, 0, 0, sin(t * 0.4) * 0.1, sin(t * 0.8) * 0.03)
	pose.IsleTree = angles(0, 0, sin(t * 1.4) * 0.07)
	pose.CrystalIsle = at(0, sin(t * 0.8 + 2) * 0.9, 0, 0, sin(t * 0.4 + 1) * 0.12, 0)
	pose.CrystalGem = at(0, sin(t * 1.5) * 0.35 + song * 1.2, 0, 0, 0, 0)
	for i = 1, 4 do
		pose[`Bridge{i}`] = at(0, sin(t * 0.9 - 0.3) * 0.9 * i / 5 + sin(t * 2 - i * 0.7) * 0.15, 0, 0, 0, sin(t * 2 - i * 0.7) * 0.05)
	end
	for i = 1, 9 do
		pose[`Garland{i}`] = angles(sin(t * 1.8 - i * 0.5) * 0.025, 0, sin(t * 1.5 - i * 0.5) * 0.02)
		pose[`GarlandFlag{i}`] = angles(sin(t * 4 - i * 0.8) * 0.15, 0, 0.1 + sin(t * 3.6 - i * 0.9) * 0.3)
	end
	for i = 1, 6 do
		pose[`Rock{i}`] = at(0, sin(t * 1.1 + i * 1.3) * 1 + song * 1.5, 0, t * 0.15 * (if i % 2 == 0 then 1 else -1), t * 0.2, 0)
	end
end

-- Zone 6 -----------------------------------------------------------------------------------------------------------

function Species.PrismPeacock(pose, t, p, w, x) -- referme sa roue, la déploie d'un coup ; la lumière passe de plume en plume
	local rest, breath = calm(w, x), sin(t * 1.8)
	local fold = key(x, 0, 0, 0.6, 1, 0.95, 1, 1.3, -0.1, 1.6, 0, 3.6, 0) + 0.05 * w
	local proud = key(x, 0, 0, 0.6, -0.5, 1.3, 1, 2.8, 1, 3.5, 0)
	local show = key(x, 0, 0, 1.15, 0, 1.4, 1, 2.9, 1, 3.5, 0)
	local shut = clamp(fold, 0, 1)
	pose.Hips = at(0, abs(sin(p)) * 1 * w - shut * 0.6, 0, proud * 0.04, 0, sin(p) * 0.05 * w)
	pose.Chest = angles(breath * 0.02 + proud * 0.08, -sin(p) * 0.04 * w, 0)
	for i = 1, 3 do
		pose[`Neck{i}`] = angles(proud * (if i == 1 then 0.14 else -0.02) + breath * 0.015 - sin(2 * p - i * 0.4) * 0.07 * w * (if i == 2 then -1 else 1), look(t) * 0.12 * rest, 0)
	end
	pose.Head = angles(-proud * 0.12 + sin(2 * p) * 0.05 * w, look(t) * 0.3 * rest, look(t + 0.6) * 0.1 * rest)
	pose.Beak = angles(show * 0.12, 0, 0)
	pose.Jaw = angles(-show * 0.4, 0, 0)
	pair(pose, "Eye", function(_s: number): CFrame
		return CFrame.new(-look(t + 0.3) * 0.2 * rest, 0, 0)
	end)
	pair(pose, "Brow", function(s: number): CFrame
		return at(0, max(0, sin(t * 0.9) - 0.8) * 1.5 * rest, 0, 0, 0, s * show * 0.12)
	end)
	pose.Crown = at(0, show * 0.4, 0, 0, 0, 0)
	for i = 1, 5 do
		pose[`CrownTip{i}`] = CFrame.new(0, max(0, sin(t * 3 - i)) * 0.3 + show * (0.8 + sin(t * 13 + i * 1.7) * 0.4), 0)
	end
	pose.Gem = CFrame.new(0, 0, -max(0, sin(t * 2.4)) ^ 4 * 0.4 - show * 0.8)
	for row, count in { 3, 4, 3 } do
		for i = 1, count do
			pose[`Scale{row}_{i}`] = angles(-max(0, sin(t * (2 + show * 8) - row * 0.9 - i * 0.3)) * (0.06 + show * 0.2), 0, 0)
		end
	end
	for i = 1, 3 do
		pair(pose, `Wing{i}`, function(s: number): CFrame
			return angles(0, s * show * 0.12, s * (show * (0.2 + sin(t * 16 - i) * 0.04) + abs(sin(p)) * 0.03 * w + breath * 0.012))
		end)
	end
	-- Roue : chaque plume se range vers le haut, puis l'éventail entier s'incline en arrière.
	pose.FanBase = angles(shut * 0.5 + breath * 0.015 + sin(2 * p - 0.8) * 0.03 * w - show * 0.05, 0, sin(t * 1.1) * 0.015 + sin(p - 0.6) * 0.03 * w)
	for name, fan in { Fan = { 10, 100 }, Small = { 7, 84 } } do
		for i = 0, fan[1] do
			local a = math.rad(fan[2] * (2 * i / fan[1] - 1))
			local quiver = show * sin(t * 34 + i * 2) * 0.012
			local glint = max(0, sin(t * 1.6 - i * 0.6)) ^ 6 * 0.5 + show * max(0, sin(t * 9 - i * 0.75)) ^ 2 * 2.2
			pose[`{name}{i}`] = angles(sin(t * 1.5 - i * 0.5) * 0.015, 0, a * fold * 0.82 + sin(t * 1.3 - i * 0.5) * 0.012 + quiver)
			pose[`{name}{i}Eye`] = CFrame.new(0, 0, -glint)
			pose[`{name}{i}Tip`] = CFrame.new(sin(a) * glint * 0.8, cos(a) * glint * 0.8, glint)
		end
	end
	for i = 1, 5 do
		pose[`Train{i}`] = angles(sin(t * 1.6 - i * 0.6) * 0.02, sin(t * 1.2 - i * 0.5) * 0.04 * rest + sin(p - i * 0.5) * 0.05 * w, 0)
		pair(pose, `TrainLeaf{i}`, function(s: number): CFrame
			return angles(0, 0, s * (sin(t * 2.2 - i) * 0.12 + show * 0.25))
		end)
		pose[`TrainGem{i}`] = CFrame.new(0, max(0, sin(t * 3 - i)) * 0.3 + show * max(0, sin(t * 9 - i)) * 1.2, 0)
	end
	pair(pose, "Thigh", function(s: number): CFrame
		local phase = p + (if s > 0 then 0 else pi)
		return at(0, max(0, cos(phase)) * 1.2 * w, 0, sin(phase) * 0.42 * w, 0, 0)
	end)
	pair(pose, "Shin", function(s: number): CFrame
		return angles(-max(0, cos(p + (if s > 0 then 0 else pi))) * 0.5 * w, 0, 0)
	end)
	pair(pose, "Foot", function(s: number): CFrame
		local phase = p + (if s > 0 then 0 else pi)
		return angles((max(0, cos(phase)) * 0.4 - sin(phase) * 0.4) * w, 0, 0)
	end)
end

function Species.SpringHydra(pose, t, p, w, x) -- les trois têtes plongent, se dressent ensemble et rugissent ; l'eau et les cristaux s'agitent
	local rest, breath = calm(w, x), sin(t * 1.4)
	pose.Body = at(0, abs(sin(p)) * 0.9 * w, 0, sin(2 * p) * 0.012 * w, 0, sin(p) * 0.03 * w)
	local loud = key(x, 0, 0, 1.25, 0, 1.5, 1, 2.7, 1, 3.2, 0)
	local quake = loud * sin(t * 36)
	pose.Chest = angles(breath * 0.012 + loud * 0.03, 0, 0)
	for i = 1, 3 do
		pose[`Plate{i}`] = CFrame.new(0, 0, -max(0, sin(t * 1.4 - i * 0.5)) * 0.2 - loud * 0.4)
		pose[`Peak{i}`] = angles(quake * 0.006, 0, quake * 0.006)
	end
	for k, name in { "Proud", "Sleepy", "Fierce" } do
		local y = max(0, x - (k - 1) * 0.06)
		local dive = if x < 0 then 0 else key(y, 0, 0, 0.65, -1, 0.85, -1, 1.35, 1, 2.7, 0.85, 3.4, 0)
		local speed = ({ 1.1, 0.8, 1.9 })[k]
		local side = ({ 0, -1, 1 })[k]
		local nod = if name == "Sleepy" then max(0, sin(t * 0.55)) ^ 3 * rest else 0 -- s'endort, puis sursaute
		local snap = if name == "Fierce" then max(0, sin(t * 2.3)) ^ 8 * rest else 0
		for i = 1, 9 do
			local bend = if dive < 0 then 0.1 else 0.035
			pose[`{name}Neck{i}`] = angles(
				dive * bend - nod * 0.035 + sin(t * speed - i * 0.45) * 0.022 + snap * (if i > 5 then -0.05 else 0.02) - sin(2 * p - i * 0.35 - k) * 0.012 * w,
				look(t * speed * 0.8 + k * 2) * 0.025 * rest - side * max(0, dive) * 0.01,
				sin(t * speed * 0.8 - i * 0.4 + k) * 0.022 - side * max(0, dive) * 0.02 + sin(p - i * 0.35) * 0.012 * w
			)
		end
		pose[`{name}Head`] = angles(-max(0, dive) * 0.1 + max(0, -dive) * 0.35 - nod * 0.2 + loud * 0.12, look(t * speed * 0.8 + k * 2) * 0.22 * rest, loud * sin(t * 15 + k) * 0.035 + sin(t * speed + k) * 0.04 * rest)
		pose[`{name}Snout`] = angles(loud * 0.1, 0, 0)
		local rest_jaw = if name == "Fierce" then 0.1 * snap else -max(0, sin(t * speed)) * 0.03
		pose[`{name}Jaw`] = angles(rest_jaw - loud * (if name == "Fierce" then 0.25 else 0.5), 0, 0)
		for d, s in { Right = 1, Left = -1 } do
			pose[`{name}{d}Eye`] = CFrame.new(-look(t * speed + k) * 0.2 * rest, 0, 0)
			pose[`{name}{d}Brow`] = at(0, if name == "Sleepy" then -nod * 1.7 + loud * 1 else 0, 0, 0, 0, if name == "Sleepy" then 0 else s * loud * 0.1)
			for i = 1, 2 do
				pose[`{name}{d}Fin{i}`] = angles(0, s * (sin(t * 2.2 - i + k) * 0.12 - loud * (0.15 + sin(t * 18 - i) * 0.1)), s * (sin(t * 1.8 - i + k) * 0.1 + loud * 0.2))
			end
		end
		for i = 1, if name == "Proud" then 4 else 3 do
			pose[`{name}Crest{i}`] = CFrame.new(0, max(0, sin(t * 2 - i + k)) * 0.25 + loud * (1 + sin(t * 14 + i * 2) * 0.5), 0)
		end
	end
	pose.FierceTongue = angles(loud * sin(t * 18) * 0.12 + sin(t * 3) * 0.04, 0, 0)
	pose.Flower = angles(0, sin(t * 1.3) * 0.3 + loud * t * 3 % 6.28, 0)
	for i = 1, 4 do
		pose[`BackFall{i}`] = CFrame.new(0, sin(t * 6 - i) * 0.15, sin(t * 5 - i * 1.3) * 0.12 + loud * (0.5 + sin(t * 15 - i) * 0.25))
		pose[`Tree{i}`] = angles(sin(t * 1.4 + i) * 0.03 + quake * 0.03, 0, sin(t * 1.1 + i * 2) * 0.04 + sin(p - 0.6) * 0.03 * w)
		pose[`TreeTop{i}`] = angles(sin(t * 1.4 + i - 0.7) * 0.05 + quake * 0.05, 0, sin(t * 1.1 + i * 2 - 0.7) * 0.06)
	end
	for i, name in { "SideFallTop", "SideFall" } do
		pair(pose, name, function(s: number): CFrame
			return CFrame.new(s * (sin(t * 6 - i) * 0.12 + loud * (0.5 + sin(t * 14 - i) * 0.2)), sin(t * 5 - i) * 0.12, 0)
		end)
	end
	pair(pose, "SideFoam", function(s: number): CFrame
		return CFrame.new(s * loud * 0.6, abs(sin(t * 5 + s)) * 0.35 + loud * 1, 0)
	end)
	for i = 1, 8 do
		pose[`Crystal{i}`] = CFrame.new(0, max(0, sin(t * 1.5 - i)) * 0.25 + loud * (1.2 + sin(t * 15 + i * 2) * 0.5), 0)
	end
	for i = 1, 7 do
		pose[`Tail{i}`] = angles(sin(t * 1.3 - i * 0.4) * 0.015 + loud * 0.05, sin(t * 1.2 - i * 0.45) * 0.07 * (1 - w) + sin(p - i * 0.45) * 0.07 * w, 0)
	end
	for i = 1, 3 do
		pose[`TailCrystal{i}`] = CFrame.new(0, loud * (0.6 + sin(t * 15 + i) * 0.3), 0)
		pose[`TailTip{i}`] = CFrame.new(0, loud * (0.8 + sin(t * 15 + i * 2) * 0.4), 0)
	end
	for k, name in { "Front", "Back" } do
		for _, s in { 1, -1 } do
			local side = if s > 0 then "Right" else "Left"
			local phase = p + (if (k == 1) == (s > 0) then 0 else pi)
			pose[`{side}{name}Leg`] = at(0, max(0, cos(phase)) * 1.6 * w, 0, sin(phase) * 0.3 * w, 0, 0)
			pose[`{side}{name}Foot`] = angles(-sin(phase) * 0.22 * w, 0, 0)
			for i = 1, 3 do
				pose[`{side}{name}Toe{i}`] = angles(if k == 1 then -loud * 0.25 else 0, 0, 0)
			end
		end
	end
end

-- Zone 7 -----------------------------------------------------------------------------------------------------------

function Species.FrostMoose(pose, t, p, w, x) -- se cabre et brame ; les sapins du dos tremblent, le rideau de glaçons vibre de bas en haut
	local rest, breath = calm(w, x), sin(t * 1.6)
	local rear = key(x, 0, 0, 0.8, 0.5, 1.7, 0.46, 2.5, 0, 3.6, 0)
	local bell = key(x, 0, 0, 0.9, 0, 1.3, 1, 2.6, 1, 3.2, 0)
	local paw = key(x, 0, 0, 0.8, 0.9, 1.7, 0.8, 2.5, 0) * (0.9 + sin(t * 9) * 0.2)
	local shake = bell * sin(t * 30)
	pose.Body = tilt(rear, -3.6, 10.2) * at(0, abs(sin(p)) * 1 * w + breath * 0.1 * rest, 0, 0, 0, sin(p) * 0.03 * w)
	pose.Mane = angles(breath * 0.02, 0, sin(t * 1.4) * 0.02)
	for i = 1, 6 do
		pose[`Icicle{i}`] = angles(sin(t * 2.1 + i) * 0.05 + shake * 0.1 - rear * 0.4, 0, sin(t * 1.7 + i * 0.8) * 0.05)
	end
	pose.Neck = angles(breath * 0.025 * rest + bell * 0.3 - sin(2 * p) * 0.05 * w, look(t) * 0.25 * rest, 0)
	pose.Head = angles(bell * 0.3 - rear * 0.2 + sin(2 * p - 0.5) * 0.04 * w, look(t) * 0.3 * rest, look(t) * 0.07 * rest + shake * 0.02)
	pose.Snout = angles(-bell * 0.08, 0, 0)
	pose.Beard1 = angles(sin(t * 1.8) * 0.06 - rear * 0.5 - bell * 0.3, 0, sin(t * 1.3) * 0.05)
	pose.Beard2 = angles(sin(t * 1.8 - 0.6) * 0.1 + shake * 0.1, 0, sin(t * 1.3 - 0.6) * 0.07)
	pose.Beard3 = angles(sin(t * 1.8 - 1.2) * 0.14 + shake * 0.15, 0, sin(t * 1.3 - 1.2) * 0.1)
	pair(pose, "Ear", function(s: number): CFrame
		return angles(bell * 0.3, s * sin(t * 1.1 + s) * 0.15, s * max(0, sin(t * 1.9 + s * 2) - 0.8) * 1.5 * rest)
	end)
	pair(pose, "Brow", function(_s: number): CFrame
		return CFrame.new(0, bell * 0.3, 0)
	end)
	pair(pose, "AntlerBase", function(s: number): CFrame
		return angles(0, 0, s * shake * 0.02)
	end)
	-- Rideau de glaçons, puis andouillers : la vibration monte du bas vers le haut des bois.
	local function ripple(delay: number): number
		return key(x, 0, 0, 0.9 + delay, 0, 1.2 + delay, 1, 2.4 + delay, 1, 3, 0)
	end
	for i = 1, 8 do
		pair(pose, `Drip{i}`, function(s: number): CFrame
			return angles(sin(t * 2 + i * 0.9 + s) * 0.04 + ripple(0) * sin(t * 26 + i) * 0.2, 0, sin(t * 1.6 + i) * 0.04 - rear * 0.3 * s)
		end)
	end
	pair(pose, "SideDrip", function(s: number): CFrame
		return angles(sin(t * 2.3 + s) * 0.05 + ripple(0) * sin(t * 24) * 0.2, 0, -rear * 0.3 * s)
	end)
	for i = 1, 3 do
		pair(pose, `FrontTine{i}`, function(_s: number): CFrame
			return angles(ripple(0.3) * sin(t * 28 + i) * 0.08, 0, 0)
		end)
	end
	for i = 1, 4 do
		pair(pose, `Tine{i}`, function(s: number): CFrame
			return angles(ripple(0.45) * sin(t * 28 + i) * 0.08, 0, s * sin(t * 1.4 + i) * 0.015)
		end)
		pair(pose, `TineTip{i}`, function(_s: number): CFrame
			local r = ripple(0.6)
			return at(0, r * (0.35 + 0.25 * sin(t * 18 + i)), 0, 0, t * 2 * r, 0)
		end)
	end
	pair(pose, "SideIcicle1", function(_s: number): CFrame
		return angles(sin(t * 2.2) * 0.08 + shake * 0.2, 0, 0)
	end)
	pair(pose, "SideIcicle2", function(_s: number): CFrame
		return angles(sin(t * 2.2 + 1) * 0.08 + shake * 0.2, 0, 0)
	end)
	pair(pose, "SideIcicle3", function(_s: number): CFrame
		return angles(sin(t * 2.2 + 2) * 0.08 + shake * 0.2, 0, 0)
	end)
	for i = 1, 6 do
		local quiver = (rear * 2 + bell) * sin(t * 16 - i)
		pose[`Tree{i}`] = angles(sin(t * 1.6 - i * 0.6) * 0.03 + quiver * 0.05, 0, sin(t * 1.3 - i * 0.6) * 0.04 + sin(p - i * 0.5) * 0.05 * w + quiver * 0.06)
		pose[`TreeTop{i}`] = angles(sin(t * 1.6 - i * 0.6 - 0.4) * 0.04 + quiver * 0.08, 0, sin(t * 1.3 - i * 0.6 - 0.4) * 0.05 + quiver * 0.1)
	end
	pose.Tail = angles(0.1 * w + rear * 0.3, sin(t * 3) * 0.3, 0)
	walk(pose, p, w, 0.42, 1.5, { "FrontLeg", "BackLeg" }, { "FrontShin", "BackShin" }, { "FrontHoof", "BackHoof" }, paw, rear)
end

function Species.AuroraLynx(pose, t, p, w, x) -- rugit vers le ciel ; les rubans d'aurore se déploient en éventail et ondulent comme une aurore
	local rest, breath = calm(w, x), sin(t * 1.4)
	local roar = key(x, 0, 0, 0.7, -0.15, 1.3, 1, 2.6, 1, 3.4, 0)
	local open = key(x, 0, 0, 1.1, 0, 1.4, 1, 2.6, 0.9, 3.1, 0)
	local fan = key(x, 0, 0, 1, 0, 1.6, 1, 2.8, 1, 3.6, 0)
	local sit = max(0, roar) * 0.16
	pose.Body = tilt(sit, -1, 11) * at(0, abs(sin(2 * p)) * 0.8 * w + breath * 0.15 * rest, 0, sin(2 * p + 0.6) * 0.03 * w, 0, sin(p) * 0.04 * w)
	pose.Neck = angles(breath * 0.02 * rest + roar * 0.35 - sin(2 * p) * 0.05 * w, look(t) * 0.25 * rest, 0)
	pose.Head = angles(roar * 0.35 + sin(2 * p - 0.5) * 0.04 * w, look(t) * 0.3 * rest, look(t) * 0.08 * rest + open * sin(t * 30) * 0.02)
	pose.Jaw = angles(-open * 0.55 - max(0, sin(t * 1.4)) * 0.03, 0, 0)
	pose.Snout = angles(open * 0.06, 0, 0)
	pose.Mark = CFrame.new(0, 0, -fan * 0.3)
	pair(pose, "Brow", function(s: number): CFrame
		return at(0, -open * 0.3, 0, 0, 0, s * open * 0.15)
	end)
	pair(pose, "Ear", function(s: number): CFrame
		return angles(roar * 0.5, 0, s * max(0, sin(t * 2.2 + s * 2) - 0.8) * 1.6 * rest)
	end)
	pair(pose, "EarTuft", function(s: number): CFrame
		return angles(sin(t * 3 + s) * 0.1, 0, s * sin(t * 2.4 + s) * 0.12)
	end)
	pair(pose, "Ruff1", function(s: number): CFrame
		return angles(0, s * (roar * 0.25 + sin(t * 1.8) * 0.03), 0)
	end)
	pair(pose, "Ruff2", function(s: number): CFrame
		return angles(0, s * sin(t * 2 - 0.5) * 0.06, s * fan * 0.15)
	end)
	pair(pose, "Ruff3", function(s: number): CFrame
		return angles(0, s * sin(t * 2 - 1) * 0.1, s * fan * 0.2)
	end)
	pose.Ruff = angles(roar * 0.1, 0, 0)
	-- Crinière : 13 rubans, de gauche à droite ; ondulation permanente, éventail pendant le geste.
	for k = 1, 13 do
		local side = (k - 7) / 6
		local count = (11 - math.floor(abs(side) * 4 + 1e-6) + 1) // 2 -- mêmes rubans que le générateur
		for j = 1, count do
			local name = `Aurora{k}_{j}`
			if j == 1 then
				pose[name] = angles(-fan * 0.25 + sin(t * 1.9 + k * 0.5) * 0.05, 0, -side * fan * 0.45 + sin(t * 1.5 + k) * 0.04)
			else
				local wave = 1 + fan * 1.5
				pose[name] = angles(sin(t * 2.2 - j * 0.7 + k * 0.5) * 0.12 * wave, 0, sin(t * 1.7 - j * 0.6 + k) * 0.1 * wave - side * fan * 0.1)
			end
		end
	end
	for i = 1, 13 do
		local u = i / 13
		pose[`Tail{i}`] = angles(sin(t * 1.8 - i * 0.5) * 0.06 * (0.5 + u) - fan * 0.06 + sin(2 * p - i * 0.4) * 0.03 * w, sin(t * 1.3 - i * 0.45) * 0.08 * (0.5 + u) + sin(p - i * 0.4) * 0.06 * w, 0)
	end
	for i = 1, 3 do
		pose[`Wisp{i}`] = angles(0, sin(t * 3 - i) * 0.15, sin(t * 2.5 - i) * 0.1)
	end
	pose.Peak1 = angles(0, 0, sin(p) * 0.02 * w)
	pose.Peak3 = angles(sin(t * 1.2) * 0.015, 0, sin(t * 0.9) * 0.015)
	for i = 1, 2 do
		pose[`Tree{i}`] = angles(sin(t * 1.5 + i) * 0.03, 0, sin(t * 1.2 + i) * 0.04 + sin(p) * 0.05 * w)
		pose[`TreeTop{i}`] = angles(sin(t * 1.5 + i - 0.4) * 0.04, 0, sin(t * 1.2 + i - 0.4) * 0.05)
	end
	for _, leg in { "Front", "Back" } do
		for i = 1, 5 do
			pair(pose, `{leg}Cloud{i}`, function(s: number): CFrame
				return at(0, sin(t * 2 + i * 1.3 + s) * 0.4, 0, 0, sin(t * 1.4 + i + s) * 0.35, 0)
			end)
		end
		for i = 1, 3 do
			pair(pose, `{leg}Toe{i}`, function(s: number): CFrame
				return angles(max(0, sin(t * 2.5 + i + s)) * 0.12 * rest, 0, 0)
			end)
		end
	end
	walk(pose, p, w, 0.38, 1.4, { "FrontLeg", "BackLeg" }, { "FrontShin", "BackShin" }, { "FrontPaw", "BackPaw" }, 0, sit)
end

-- Zone 8 -----------------------------------------------------------------------------------------------------------

-- Temps figé par la magie : s'arrête entre `from` et `to` secondes du geste, puis repart (avec le retard pris).
local function frozen(t: number, x: number, from: number, to: number): number
	if x < from then
		return t
	end
	return t - (math.min(x, to) - from)
end

function Species.ChandelierSwan(pose, t, p, w, x) -- déploie ses ailes-lustres, les pendeloques se balancent en cascade, puis tout se fige une seconde
	local rest, breath = calm(w, x), sin(t * 1.5)
	local T = frozen(t, x, 1.7, 2.7)
	local spread = key(x, 0, 0, 0.8, 1, 2.9, 1, 3.6, 0)
	local proud = key(x, 0, 0, 0.7, 1, 2.9, 1, 3.6, 0)
	local swing = key(x, 0, 0, 0.6, 0, 1, 1, 3.2, 1, 3.6, 0)
	pose.Body = at(0, abs(sin(p)) * 0.6 * w + breath * 0.12 * rest, 0, sin(2 * p) * 0.02 * w - proud * 0.05, 0, sin(p) * 0.05 * w)
	for i = 1, 8 do
		local u = i / 8
		pose[`Neck{i}`] = angles(sin(T * 1.3 - i * 0.5) * 0.035 * rest + proud * (if i < 4 then -0.04 else 0.05) - sin(2 * p - i * 0.3) * 0.02 * w, look(t) * 0.05 * u * rest, sin(T * 1 - i * 0.4) * 0.03 * rest)
	end
	pose.Head = angles(sin(T * 1.3 - 4.5) * 0.04 * rest - proud * 0.15, look(t) * 0.25 * rest, look(t) * 0.06 * rest)
	pose.Beak = angles(-proud * 0.05, 0, 0)
	pose.Jaw = angles(proud * 0.18 * max(0, sin(T * 6)), 0, 0)
	pose.Crown = angles(0, 0, sin(T * 1.1) * 0.02)
	for i = 1, 6 do
		pose[`CrownSpire{i}`] = at(0, proud * 0.25 * (1 + sin(T * 7 + i)), 0, 0, 0, 0)
	end
	pair(pose, "Brow", function(_s: number): CFrame
		return CFrame.new(0, proud * 0.3, 0)
	end)
	pair(pose, "Wing", function(s: number): CFrame
		return angles(0, s * spread * 0.15, s * (spread * 0.3 + sin(T * 1.2) * 0.03 + abs(sin(p)) * 0.06 * w))
	end)
	pair(pose, "WingArm", function(s: number): CFrame
		return angles(0, 0, s * (spread * 0.25 + sin(T * 1.2 - 0.5) * 0.03))
	end)
	pair(pose, "WingTip", function(s: number): CFrame
		return angles(0, 0, s * (spread * 0.2 + sin(T * 1.2 - 1) * 0.04))
	end)
	for i = 1, 4 do
		pair(pose, `Feather{i}`, function(s: number): CFrame
			return angles(sin(T * 2 + i) * 0.05, 0, s * (spread * 0.12 * i / 4 + sin(T * 1.6 + i) * 0.04))
		end)
	end
	-- Pendeloques : elles pendent tout droit malgré l'aile qui se lève, et se balancent en cascade de l'épaule au bout.
	for k = 1, 12 do
		local col = (k - 1) // 3
		pair(pose, `Pendant{k}`, function(s: number): CFrame
			return angles(sin(T * 2.2 + k) * 0.05 + swing * sin(T * 7 - col * 0.9) * 0.3, 0, -s * spread * 0.55 + sin(T * 1.7 + k * 0.7) * 0.05 + swing * sin(T * 6 - col * 0.9 + 1) * 0.15)
		end)
	end
	for k = 1, 4 do
		pair(pose, `TipPendant{k}`, function(s: number): CFrame
			return angles(sin(T * 2.4 + k) * 0.06 + swing * sin(T * 7 - 4) * 0.3, 0, -s * spread * 0.75 + sin(T * 1.9 + k) * 0.05)
		end)
	end
	for i = 1, 7 do
		pose[`Drop{i}`] = at(0, sin(T * 1.2 + i * 1.7) * 0.8 + proud * 1.2, 0, 0, T * 0.8 + i, 0)
	end
	pose.Tail1 = angles(sin(T * 1.4) * 0.04 + proud * 0.1, sin(p) * 0.08 * w, 0)
	pose.Tail2 = angles(sin(T * 1.4 - 0.5) * 0.05, sin(p - 0.5) * 0.1 * w, 0)
	for i = 1, 3 do
		pose[`TailFeather{i}`] = angles(sin(T * 2 + i) * 0.05 - proud * 0.15, 0, (i - 2) * proud * 0.2)
	end
	pair(pose, "Leg", function(s: number): CFrame
		local phase = p + (if s > 0 then 0 else pi)
		return angles(sin(phase) * 0.45 * w, 0, 0)
	end)
	pair(pose, "Foot", function(s: number): CFrame
		local phase = p + (if s > 0 then 0 else pi)
		return at(0, max(0, cos(phase)) * 0.8 * w, 0, -sin(phase) * 0.3 * w + max(0, cos(phase)) * 0.4 * w, 0, 0)
	end)
end

function Species.ChronoUnicorn(pose, t, p, w, x) -- se cabre, les anneaux d'horloge s'emballent, la crinière se fige en plein vent, puis le temps repart
	local rest, breath = calm(w, x), sin(t * 1.4)
	local T = frozen(t, x, 1.4, 2.4)
	local rear = key(x, 0, 0, 0.8, 0.5, 2.4, 0.45, 3.2, 0, 3.6, 0)
	local paw = key(x, 0, 0, 0.8, 0.9, 2.4, 0.8, 3.2, 0) * (0.9 + sin(T * 9) * 0.2)
	local whirl = key(x, 0, 0, 0.6, 0.5, 2.6, 10, 3.6, 4 * pi) -- deux tours en plus : l'anneau, symétrique, revient à sa place
	local hover = sin(t * 1.5) * 0.6
	pose.Body = tilt(rear, -4, 14.4) * at(0, hover + abs(sin(p)) * 0.8 * w + breath * 0.08 * rest, 0, 0, 0, sin(p) * 0.03 * w)
	pose.Hourglass = angles(0, 0, key(x, 0, 0, 1.2, 0, 2.8, 2 * pi)) -- un tour complet : il revient à sa place
	pose.Neck1 = angles(breath * 0.02 * rest + rear * 0.2 - sin(2 * p) * 0.04 * w, look(t) * 0.15 * rest, 0)
	pose.Neck2 = angles(breath * 0.02 * rest + rear * 0.15 - sin(2 * p - 0.3) * 0.04 * w, look(t) * 0.15 * rest, 0)
	pose.Head = angles(-rear * 0.15 + sin(2 * p - 0.5) * 0.04 * w, look(t) * 0.3 * rest, look(t) * 0.07 * rest)
	pose.Snout = angles(-rear * 0.05, 0, 0)
	pose.Jaw = angles(-key(x, 0, 0, 0.9, 0.3, 1.4, 0.3, 2.6, 0) - max(0, sin(t * 1.4)) * 0.02, 0, 0)
	pose.Horn1 = angles(0, 0, sin(T * 0.9) * 0.01)
	pose.Horn3 = at(0, 0, 0, 0, T * 0.5, 0)
	pair(pose, "Ear", function(s: number): CFrame
		return angles(rear * 0.4, 0, s * max(0, sin(t * 2 + s * 2) - 0.8) * 1.5 * rest)
	end)
	pair(pose, "Brow", function(_s: number): CFrame
		return CFrame.new(0, rear * 0.5, 0)
	end)
	-- Crinière et queue « figées dans le vent » : elles ondulent avec le temps de la magie, qui s'arrête pendant le geste.
	for k = 1, 7 do
		pose[`Mane{k}_1`] = angles(sin(T * 1.6 - k * 0.6) * 0.06 + rear * 0.15, sin(T * 1.2 - k * 0.5) * 0.08 + sin(p - k * 0.3) * 0.05 * w, 0)
		pose[`Mane{k}_2`] = angles(sin(T * 1.6 - k * 0.6 - 0.7) * 0.1, sin(T * 1.2 - k * 0.5 - 0.6) * 0.12, 0)
	end
	for i = 1, 11 do
		local u = i / 11
		pose[`Tail{i}`] = angles(sin(T * 1.5 - i * 0.5) * 0.05 * (0.5 + u) - rear * 0.06 + sin(2 * p - i * 0.4) * 0.03 * w, sin(T * 1.1 - i * 0.45) * 0.08 * (0.5 + u) + sin(p - i * 0.4) * 0.05 * w, 0)
	end
	for i = 1, 4 do
		pair(pose, `Drape{i}`, function(s: number): CFrame
			return angles(sin(T * 1.8 + i) * 0.02 + sin(p - i * 0.4) * 0.05 * w, 0, s * (0.02 + abs(sin(p)) * 0.06 * w + rear * 0.1))
		end)
	end
	pose.Ring1 = at(0, sin(t * 1.1) * 0.5, 0, sin(t * 0.8) * 0.03, t * 0.35 + whirl, sin(t * 0.7) * 0.03)
	pose.Ring2 = at(0, sin(t * 1.3 + 1) * 0.4, 0, 0, sin(t * 0.6) * 0.15, 0)
	pose.HandLong = angles(0, 0, -T * 0.8 - whirl * 1.5)
	pose.HandShort = angles(0, 0, -T * 0.08 - whirl * 0.5)
	for _, leg in { "Front", "Back" } do
		pair(pose, `{leg}Ripple`, function(s: number): CFrame
			return at(0, sin(t * 3 + s) * 0.3 - hover * 0.5, 0, 0, t * 0.6 * s, 0)
		end)
	end
	walk(pose, p, w, 0.4, 1.5, { "FrontLeg", "BackLeg" }, { "FrontShin", "BackShin" }, { "FrontHoof", "BackHoof" }, paw, rear)
end

function Species.ColonnadeHeron(pose, t, p, w, x) -- dresse ses ailes-stèles en portique, ouvre son aigrette en éventail sur l'emblème et crie, puis s'incline
	local rest, breath = calm(w, x), sin(t * 1.4)
	local spread = key(x, 0, 0, 0.8, 1, 2.6, 1, 3.4, 0)
	local fan = key(x, 0, 0, 0.6, 0, 1.2, 1, 2.6, 1, 3.3, 0)
	local cry = key(x, 0, 0, 1, 0, 1.3, 1, 2, 1, 2.3, 0)
	local bow = key(x, 0, 0, 2.3, 0, 2.9, 1, 3.6, 0)
	local one = math.max(0, sin(t * 0.35)) ^ 2 * rest -- au repos, il replie une patte-colonne de temps en temps
	pose.Body = at(-one * 0.8, abs(sin(p)) * 0.7 * w + breath * 0.1 * rest, 0, sin(2 * p) * 0.03 * w + bow * 0.12, 0, sin(p) * 0.05 * w - one * 0.04)
	for i = 1, 8 do
		local u = i / 8
		pose[`Neck{i}`] = angles(sin(t * 1.2 - i * 0.5) * 0.03 * rest + (if i < 4 then 0.06 else -0.05) * fan - bow * 0.09 * u - sin(2 * p - i * 0.3) * 0.025 * w, look(t) * 0.05 * u * rest, sin(t * 0.9 - i * 0.4) * 0.02 * rest)
	end
	pose.Head = angles(sin(t * 1.2 - 4.5) * 0.04 * rest + cry * 0.25 - bow * 0.3, look(t) * 0.3 * rest, look(t) * 0.06 * rest)
	pose.Beak = angles(cry * 0.08, 0, 0)
	pose.Jaw = angles(-cry * 0.35 - max(0, sin(t * 1.4)) * 0.02 * rest, 0, 0)
	pair(pose, "Brow", function(_s: number): CFrame
		return CFrame.new(0, fan * 0.4, 0)
	end)
	pose.Crest = angles(-fan * 0.15 + sin(t * 1.5) * 0.02, 0, 0)
	for i = 1, 5 do
		pose[`CrestFeather{i}`] = angles(sin(t * 2.2 + i) * 0.04 - fan * 0.1, 0, -(i - 3) * fan * 0.22 + sin(t * 1.7 + i) * 0.03)
	end
	pair(pose, "Wing", function(s: number): CFrame
		return angles(0, 0, -s * (spread * 0.55 + sin(t * 1.1) * 0.02 + abs(sin(p)) * 0.04 * w)) -- pivot au pied de la stèle : elle s'ouvre vers l'extérieur
	end)
	pair(pose, "WingTip", function(s: number): CFrame
		return angles(-spread * 0.2, 0, s * (spread * 0.3 + sin(t * 1.1 - 0.6) * 0.03))
	end)
	for i = 1, 5 do
		pair(pose, `Feather{i}`, function(s: number): CFrame
			return angles(sin(t * 1.8 + i) * 0.04 + spread * 0.1 * (i - 3), s * spread * 0.1, 0)
		end)
	end
	pose.Tail = angles(sin(t * 1.3) * 0.04 + spread * 0.12, sin(p) * 0.08 * w, 0)
	for i = 1, 4 do
		pose[`TailFeather{i}`] = angles(sin(t * 2 + i) * 0.04 - spread * 0.12, 0, (i - 2.5) * spread * 0.18)
	end
	pair(pose, "Leg", function(s: number): CFrame
		local phase = p + (if s > 0 then 0 else pi)
		return angles(sin(phase) * 0.45 * w + (if s > 0 then one * 0.7 else 0), 0, 0)
	end)
	pair(pose, "Shin", function(s: number): CFrame
		local phase = p + (if s > 0 then 0 else pi)
		return angles(-max(0, cos(phase)) * 0.5 * w - (if s > 0 then one * 1.5 else 0), 0, 0)
	end)
	pair(pose, "Foot", function(s: number): CFrame
		local phase = p + (if s > 0 then 0 else pi)
		return angles(max(0, cos(phase)) * 0.3 * w + (if s > 0 then one * 0.6 else 0), 0, 0)
	end)
end

function Species.PantheonSerpent(pose, t, p, w, x) -- se cabre et courbe tout son corps en arche ; ses anneaux tournent, la couronne se dresse, il rugit
	local rest, breath = calm(w, x), sin(t * 1.3)
	local arch = key(x, 0, 0, 0.9, 1, 2.6, 1, 3.4, 0)
	local roar = key(x, 0, 0, 1.3, 0, 1.6, 1, 2.5, 1, 2.9, 0)
	local whirl = key(x, 0, 0, 0.5, 0, 2.7, 2 * pi) -- un tour complet : l'anneau revient à sa place
	local hover = sin(t * 1.5) * 0.8
	pose.Body = at(0, hover + arch * 4 + abs(sin(p)) * 0.6 * w + breath * 0.1 * rest, 0, -arch * 0.08, sin(p) * 0.06 * w, 0)
	for i = 1, 6 do
		pose[`Neck{i}`] = angles(arch * 0.1 + sin(t * 1.1 - i * 0.5) * 0.03 * rest - sin(2 * p - i * 0.4) * 0.03 * w, sin(t * 0.9 - i * 0.6) * 0.05 * rest + sin(p - i * 0.6) * 0.07 * w, sin(t * 0.7 - i * 0.5) * 0.03 * rest)
	end
	for i = 1, 9 do
		local u = i / 9
		pose[`Tail{i}`] = angles(-arch * 0.12 + sin(t * 1.2 - i * 0.5) * 0.04 * (0.5 + u) + sin(2 * p - i * 0.5) * 0.04 * w, sin(t * 0.9 - i * 0.55) * 0.08 * (0.5 + u) * rest + sin(p - i * 0.55) * 0.12 * w, 0)
	end
	pose.Head = angles(sin(t * 1.1 - 3.5) * 0.04 * rest + roar * 0.3 - arch * 0.2, look(t) * 0.3 * rest, look(t) * 0.06 * rest)
	pose.Snout = angles(roar * 0.05, 0, 0)
	pose.Jaw = angles(-roar * 0.45 - max(0, sin(t * 1.3)) * 0.02 * rest, 0, 0)
	pose.Beard1 = angles(sin(t * 1.6) * 0.06 + roar * 0.25, 0, sin(t * 1.2) * 0.05)
	pose.Beard2 = angles(sin(t * 1.6 - 0.6) * 0.08 + roar * 0.2, 0, sin(t * 1.2 - 0.5) * 0.06)
	pair(pose, "Brow", function(_s: number): CFrame
		return CFrame.new(0, roar * 0.5, 0)
	end)
	pose.Emblem = CFrame.new(0, 0, -roar * 0.3)
	for i = 1, 5 do
		pair(pose, `Horn{i}`, function(s: number): CFrame
			return angles(sin(t * 1.4 + i) * 0.02 - arch * 0.05, 0, s * (sin(t * 1.1 - i * 0.4) * 0.03 + roar * 0.06))
		end)
	end
	pose.Crown = CFrame.new(0, arch * 0.4, 0)
	for i = 1, 5 do
		pose[`CrownTower{i}`] = at(0, roar * 0.6 * (1 + sin(t * 9 + i)) * 0.5 + arch * 0.3, 0, 0, 0, 0)
	end
	pose.Halo = angles(sin(t * 0.8) * 0.03, sin(t * 0.6) * 0.05, whirl + sin(t * 0.5) * 0.04)
end

-- Zone 10 ----------------------------------------------------------------------------------------------------------

function Species.JaguarKing(pose, t, p, w, x) -- se cabre et rugit ; la coiffe s'ouvre en éventail, puis les plaques du dos se soulèvent une à une comme une vague
	local rest, breath = calm(w, x), sin(t * 1.4)
	local rear = key(x, 0, 0, 0.7, 1, 2.2, 1, 3.2, 0)
	local roar = key(x, 0, 0, 0.6, 0, 0.9, 1, 2.3, 1, 2.7, 0)
	local fan = key(x, 0, 0, 0.8, 0, 1.3, 1, 2.8, 1, 3.5, 0)
	pose.Body = tilt(rear * 0.45, -3, 9.5) * at(0, abs(sin(2 * p)) * 0.8 * w + breath * 0.15 * rest, 0, sin(2 * p + 0.6) * 0.03 * w, 0, sin(p) * 0.04 * w)
	pose.Neck = angles(breath * 0.02 * rest - rear * 0.15 + roar * 0.2 - sin(2 * p) * 0.05 * w, look(t) * 0.25 * rest, 0)
	pose.Head = angles(roar * 0.25 + sin(2 * p - 0.5) * 0.04 * w, look(t) * 0.3 * rest, look(t) * 0.08 * rest + roar * sin(t * 30) * 0.02)
	pose.Jaw = angles(-roar * 0.55 - max(0, sin(t * 1.4)) * 0.03 * rest, 0, 0)
	pose.Snout = angles(roar * 0.06, 0, 0)
	pose.Pendant = angles(sin(t * 2) * 0.06 * rest + sin(2 * p) * 0.12 * w - rear * 0.3, 0, sin(t * 1.6) * 0.05)
	pair(pose, "Brow", function(s: number): CFrame
		return at(0, -roar * 0.3, 0, 0, 0, s * roar * 0.15)
	end)
	pair(pose, "Ear", function(s: number): CFrame
		return angles(roar * 0.5, 0, s * max(0, sin(t * 2.2 + s * 2) - 0.8) * 1.6 * rest)
	end)
	pair(pose, "Shoulder", function(s: number): CFrame
		return angles(sin(p + (if s > 0 then 0 else pi)) * 0.06 * w, 0, 0)
	end)
	-- Coiffe : 7 plumes de gauche à droite, en éventail pendant le geste.
	pose.Crown = angles(-fan * 0.1, 0, 0)
	for i = 1, 7 do
		local side = (i - 4) / 3
		pose[`Plume{i}`] = angles(-fan * 0.2 + sin(t * 1.9 + i * 0.6) * 0.04, 0, -side * fan * 0.5 + sin(t * 1.5 + i) * 0.03 + sin(p + i) * 0.02 * w)
	end
	-- Plaques du dos : la vague part de la nuque.
	for i = 1, 5 do
		local lift = key(x - (i - 1) * 0.18, 0, 0, 1.4, 0, 1.8, 1, 2.4, 1, 2.9, 0)
		pose[`Plate{i}`] = at(0, lift * 1.6 + sin(t * 1.5 - i * 0.7) * 0.05 * rest, 0, sin(t * 1.5 - i * 0.7) * 0.02 - lift * 0.15, 0, 0)
	end
	for i = 1, 6 do
		local u = i / 6
		pose[`Tail{i}`] = angles(sin(t * 1.8 - i * 0.5) * 0.06 * (0.5 + u) - fan * 0.08 + sin(2 * p - i * 0.4) * 0.03 * w, sin(t * 1.3 - i * 0.45) * 0.1 * (0.5 + u) + sin(p - i * 0.4) * 0.08 * w, 0)
	end
	pose.Flower = angles(sin(t * 2.2) * 0.08 + fan * 0.3, sin(t * 1.5) * 0.1, 0)
	walk(pose, p, w, 0.38, 1.4, { "FrontLeg", "BackLeg" }, { "FrontPaw", "BackPaw" }, { "", "" }, rear * 0.8, rear * 0.45)
end

function Species.PyramidGorilla(pose, t, p, w, x) -- se dresse et se frappe la poitrine en rugissant ; les portes du sanctuaire s'ouvrent, les pétales jaillissent, la pyramide tremble
	local rest, breath = calm(w, x), sin(t * 1.2)
	local rise = key(x, 0, 0, 0.8, 1, 2.8, 1, 3.5, 0)
	local beat = key(x, 0, 0, 0.9, 0, 1.2, 1, 2.3, 1, 2.7, 0)
	local open = key(x, 0, 0, 1.6, 0, 2, 1, 3, 1, 3.5, 0)
	local burst = key(x, 0, 0, 1.9, 0, 2.5, 1, 3.1, 1, 3.6, 0)
	local roar = key(x, 0, 0, 2.1, 0, 2.4, 1, 3, 1, 3.3, 0)
	local quake = max(beat, roar) * sin(t * 26)
	pose.Body = tilt(rise * 0.75, -8, 2) * at(0, abs(sin(p)) * 0.7 * w + breath * 0.2 * rest, 0, sin(2 * p) * 0.03 * w, sin(p) * 0.05 * w, sin(p) * 0.06 * w)
	pose.Head = angles(-rise * 0.5 + roar * 0.25 + breath * 0.02 * rest - sin(2 * p) * 0.04 * w, look(t) * 0.3 * rest, look(t) * 0.06 * rest)
	pose.Jaw = angles(-roar * 0.5 - max(0, sin(t * 1.2)) * 0.03 * rest, 0, 0)
	pose.Crest = angles(0, 0, roar * sin(t * 30) * 0.04)
	pair(pose, "Ear", function(s: number): CFrame
		return angles(0, 0, s * max(0, sin(t * 2 + s * 2) - 0.85) * 2 * rest)
	end)
	pair(pose, "Brow", function(_s: number): CFrame
		return CFrame.new(0, -roar * 0.3 - beat * 0.15, 0)
	end)
	-- Bras : marche sur les poings ; pendant le geste, poings ramenés sur la poitrine, frappés tour à tour.
	for _, s in { 1, -1 } do
		local side = if s > 0 then "Right" else "Left"
		local phase = p + (if s > 0 then 0 else pi)
		local up = max(0, cos(phase)) * w
		local punch = beat * max(0, sin(x * 16 + (if s > 0 then 0 else pi)))
		pose[side .. "Arm"] = at(0, up * 0.6, 0, sin(phase) * 0.35 * w + beat * 0.7, 0, -s * beat * 0.35)
		pose[side .. "Forearm"] = angles(-up * 0.4 + beat * (1.5 + punch * 0.4), 0, 0)
		pose[side .. "Hand"] = angles(up * 0.3 - beat * 0.3, 0, 0)
		for k = 1, 3 do
			pose[`{side}Knuckle{k}`] = angles(beat * 0.6 + max(0, sin(t * 2 + k + s)) * 0.1 * rest, 0, 0)
		end
		pose[side .. "Fern"] = angles(sin(t * 1.6 + s) * 0.04 + punch * 0.2, 0, s * (sin(t * 1.3) * 0.05 + beat * 0.15))
		pose[side .. "Vine"] = angles(sin(t * 1.8 + s) * 0.12 - sin(phase) * 0.3 * w, 0, s * sin(t * 1.4) * 0.08)
		local legPhase = p + (if s > 0 then pi else 0)
		pose[side .. "Leg"] = at(0, max(0, cos(legPhase)) * 0.5 * w, 0, sin(legPhase) * 0.35 * w - rise * 0.75, 0, 0)
	end
	-- Pyramide : les marches tremblent à chaque coup, le sanctuaire s'ouvre.
	for i = 1, 5 do
		pose[`Step{i}`] = angles(sin(t * 1.1 + i) * 0.006 * rest + quake * 0.012, 0, sin(p - i * 0.3) * 0.012 * w + quake * 0.01)
	end
	for k = 1, 5 do
		pose[`Vine{k}`] = angles(sin(t * 1.7 + k) * 0.1 + sin(p + k) * 0.15 * w + quake * 0.15, 0, sin(t * 1.3 + k) * 0.08)
	end
	pose.Shrine = at(0, open * 0.3, 0, 0, 0, quake * 0.02)
	pair(pose, "Door", function(s: number): CFrame
		return angles(0, -s * open * 1.7, 0)
	end)
	local spread = { -1, 1, -0.6, 0.6, -0.2, 0.2 }
	for i = 1, 6 do
		local d = burst * (0.8 + i * 0.08)
		pose[`Petal{i}`] = at(spread[i] * d * 2.5, d * (3 + i * 0.6), -d * (4 + i * 0.5), d * t * 3, d * t * 2, 0)
	end
end

-- Célestes -------------------------------------------------------------------------------------------------------

function Species.PeakEagle(pose, t, p, w, x) -- plane en battant des ailes de drapeaux ; déploie tout, s'élève et crie, l'auréole tourne
	local rest = calm(w, x)
	local rise = key(x, 0, 0, 0.7, 0, 1.4, 1, 2.8, 1, 3.5, 0)
	local spread = key(x, 0, 0, 0.5, 1, 3, 1, 3.5, 0)
	local cry = key(x, 0, 0, 1.4, 0, 1.7, 1, 2.5, 1, 2.9, 0)
	local beat = sin(t * 2.6) * 0.5 + sin(p * 2) * 0.4 * w + sin(t * 9) * spread * 0.55
	pose.Body = at(0, sin(t * 1.6) * 0.8 + rise * 5 - beat * 0.5, 0, 0.08 * w - rise * 0.12, sin(p) * 0.05 * w, sin(t * 0.8) * 0.03 * rest)
	pose.Neck = angles(sin(t * 1.6 - 0.6) * 0.04 + rise * 0.1, look(t) * 0.15 * rest, 0)
	pose.Head = angles(sin(t * 1.6 - 1) * 0.05 * rest + cry * 0.4 - 0.05 * w, look(t) * 0.35 * rest, look(t) * 0.08 * rest)
	pose.Beak = angles(-cry * 0.05, 0, 0)
	pose.Jaw = angles(-cry * 0.45 - max(0, sin(t * 1.1)) * 0.03 * rest, 0, 0)
	pose.Crest = angles(-cry * 0.35 - spread * 0.15 + sin(t * 3) * 0.05, 0, 0)
	pair(pose, "Eye", function(_s: number): CFrame
		return CFrame.new(0, 0, -cry * 0.2)
	end)
	pair(pose, "HeadWing", function(s: number): CFrame
		return angles(0, s * (sin(t * 6) * 0.12 + spread * 0.15), s * (sin(t * 6 + 0.5) * 0.18 + spread * 0.35))
	end)
	pose.Halo = at(0, sin(t * 2) * 0.35 + spread * 1.6, 0, 0, t * (0.6 + spread * 4), 0)
	pose.Peak = at(0, sin(t * 1.3 + 1) * 0.6 + spread * 2.5, 0, sin(t * 1.1) * 0.03, t * spread * 1.5, sin(t * 0.9) * 0.04)
	-- Ailes : battement lent en vol stationnaire, plus ample en avançant, grand déploiement et battement rapide pendant le geste.
	pair(pose, "Wing", function(s: number): CFrame
		return angles(0, -s * spread * 0.25, s * (beat * 0.3 + spread * 0.3))
	end)
	pair(pose, "Wing2", function(s: number): CFrame
		return angles(0, 0, s * (beat * 0.2 + spread * 0.15))
	end)
	pair(pose, "Wing3", function(s: number): CFrame
		return angles(0, 0, s * (beat * 0.16 - spread * 0.1))
	end)
	for i = 1, 9 do
		pair(pose, `Feather{i}`, function(s: number): CFrame
			return angles(sin(t * 3.2 + i * 0.7) * 0.1 - beat * 0.12, 0, s * sin(t * 2.6 - i * 0.4) * 0.06)
		end)
	end
	pose.Tail = angles(sin(t * 1.6 - 1.2) * 0.06 + spread * 0.15 + 0.05 * w, sin(t * 0.9) * 0.05, 0)
	for i = 1, 5 do
		pose[`TailFan{i}`] = angles(sin(t * 2.4 + i) * 0.06, (i - 3) * (spread * 0.18 + 0.02), 0)
	end
	-- Pattes : repliées sous le corps en vol, elles pendent et se balancent.
	pair(pose, "Thigh", function(s: number): CFrame
		return angles(0.35 + sin(t * 1.6 + s) * 0.06 + sin(p + (s > 0 and 0 or pi)) * 0.12 * w + rise * 0.3, 0, 0)
	end)
	pair(pose, "Shin", function(_s: number): CFrame
		return angles(-0.5 - rise * 0.3, 0, 0)
	end)
	pair(pose, "Foot", function(_s: number): CFrame
		return angles(0.4 + rise * 0.3, 0, 0)
	end)
end

function Species.SkyKoi(pose, t, p, w, x) -- nage dans les airs en ondulant ; se cambre comme pour sauter la cascade, gobe l'air, la perle monte
	local rest = calm(w, x)
	local leap = key(x, 0, 0, 0.6, 1, 2.6, 1, 3.4, 0)
	local gape = key(x, 0, 0, 1.2, 0, 1.5, 1, 2.4, 1, 2.8, 0)
	local spread = key(x, 0, 0, 0.5, 1, 3, 1, 3.5, 0)
	local swim = t * (2.2 + 1.4 * w) + p * 0.3
	local amp = 0.07 + 0.05 * w + leap * 0.05
	pose.Body = at(0, sin(t * 1.3) * 0.9 + leap * 4, 0, leap * 0.22 + sin(t * 1.3 + 0.8) * 0.03, sin(swim) * amp * 0.5, sin(t * 0.9) * 0.04)
	for i = 1, 4 do
		pose[`Seg{i}`] = angles(-leap * 0.13 + sin(t * 1.3 - i * 0.6) * 0.035, sin(swim - i * 0.9) * amp * (0.8 + i * 0.25), 0)
	end
	pose.TailFin = angles(sin(swim - 4.4) * 0.08 - spread * 0.15, sin(swim - 4.8) * 0.3, 0)
	pose.TailFin2 = angles(sin(swim - 4.6) * 0.08 + spread * 0.15, sin(swim - 4.8) * 0.3, 0)
	pose.Head = angles(gape * 0.3 + sin(t * 1.3 - 0.5) * 0.03 * rest, -sin(swim) * amp * 0.5 + look(t) * 0.2 * rest, look(t) * 0.05 * rest)
	pose.Jaw = angles(-gape * 0.5 - max(0, sin(t * 2.4)) * 0.1 * rest, 0, 0) -- la carpe gobe l'air
	pose.Crest = angles(-spread * 0.25 + sin(t * 3) * 0.08, 0, 0)
	pose.Pearl = at(sin(t * 1.7) * 0.4, sin(t * 2.3) * 0.6 + gape * 2, -gape * 1.5, 0, t * 1.5, 0)
	pose.Halo = at(0, sin(t * 2) * 0.35 + spread * 1.6, 0, 0, t * (0.6 + spread * 4), 0)
	pair(pose, "Eye", function(_s: number): CFrame
		return CFrame.new(0, 0, -gape * 0.2)
	end)
	pair(pose, "HeadWing", function(s: number): CFrame
		return angles(0, s * (sin(t * 6) * 0.12 + spread * 0.15), s * (sin(t * 6 + 0.5) * 0.18 + spread * 0.35))
	end)
	pair(pose, "Horn", function(_s: number): CFrame
		return angles(-spread * 0.1, 0, 0)
	end)
	pair(pose, "Whisker", function(s: number): CFrame
		return angles(sin(t * 1.9) * 0.1, s * sin(t * 1.5) * 0.15, s * (sin(t * 2.1) * 0.12 + gape * 0.3))
	end)
	pair(pose, "Whisker2", function(s: number): CFrame
		return angles(sin(t * 1.9 - 0.8) * 0.2, 0, s * sin(t * 2.1 - 0.8) * 0.15)
	end)
	-- Nageoires : battent doucement en nageant, s'ouvrent en grand pendant le geste.
	pair(pose, "PecFin", function(s: number): CFrame
		return angles(sin(t * 2.6) * 0.08, 0, s * (sin(t * 2.6) * 0.22 + spread * 0.4))
	end)
	pair(pose, "PecFin2", function(s: number): CFrame
		return angles(0, 0, s * (sin(t * 2.6 - 0.6) * 0.2 + spread * 0.2))
	end)
	pair(pose, "Fin2", function(s: number): CFrame
		return angles(0, 0, s * (sin(t * 2.6 - 1) * 0.2 + spread * 0.25))
	end)
end

function Species.SkyIbex(pose, t, p, w, x) -- trotte sur les nuages ; se cabre, secoue ses cornes et bêle, l'écharpe d'aurore claque au vent
	local rest = calm(w, x)
	local rear = key(x, 0, 0, 0.6, 1, 2.4, 1, 3.2, 0)
	local shake = key(x, 0, 0, 1.6, 0, 1.8, 1, 2.6, 1, 2.9, 0)
	local bleat = key(x, 0, 0, 1.2, 0, 1.5, 1, 2.2, 1, 2.6, 0)
	pose.Body = at(0, sin(t * 1.4) * 0.5 + rear * 3 + abs(sin(p)) * 0.4 * w, 0, rear * 0.35, 0, sin(p) * 0.03 * w)
	pose.Neck = angles(sin(t * 1.4 - 0.6) * 0.03 - rear * 0.1, look(t) * 0.12 * rest, 0)
	pose.Head = angles(sin(t * 1.4 - 1) * 0.04 * rest + bleat * 0.35 - rear * 0.1, look(t) * 0.3 * rest + sin(t * 14) * 0.18 * shake, look(t) * 0.06 * rest)
	pose.Jaw = angles(-bleat * 0.4 - max(0, sin(t * 1.2)) * 0.02 * rest, 0, 0)
	pose.Beard = angles(sin(t * 2.2) * 0.06 - bleat * 0.2, 0, sin(t * 1.7) * 0.05)
	pose.Halo = at(0, sin(t * 2) * 0.35 + rear * 1.4, 0, 0, t * (0.6 + rear * 4), 0)
	pose.Tail = angles(sin(t * 4) * 0.15 + rear * 0.3, sin(t * 3) * 0.2, 0)
	-- Écharpe d'aurore : ondule toujours, claque au vent quand il se cabre.
	pose.Scarf = angles(sin(t * 3) * 0.04, 0, 0)
	pose.Scarf2 = angles(sin(t * 3 - 0.7) * 0.15 + rear * 0.3, sin(t * 2.1) * 0.1, sin(t * 2.6) * 0.12)
	pose.Scarf3 = angles(sin(t * 3 - 1.4) * 0.25 + rear * 0.3, sin(t * 2.1 - 0.8) * 0.15, sin(t * 2.6 - 0.7) * 0.15)
	pair(pose, "Eye", function(_s: number): CFrame
		return CFrame.new(0, 0, -bleat * 0.15)
	end)
	pair(pose, "Ear", function(s: number): CFrame
		return angles(0, 0, s * (sin(t * 2.5) * 0.1 + shake * 0.3))
	end)
	pair(pose, "HeadWing", function(s: number): CFrame
		return angles(0, s * (sin(t * 6) * 0.12 + rear * 0.15), s * (sin(t * 6 + 0.5) * 0.18 + rear * 0.35))
	end)
	-- Pattes : trot en marchant ; au repos il flotte et pédale doucement dans les nuages ; cabré, les pattes avant se replient.
	pair(pose, "Arm", function(s: number): CFrame
		local ph = s > 0 and 0 or pi
		return angles(sin(p + ph) * 0.45 * w + rear * 0.9 + sin(t * 1.8 + ph) * 0.1 * rest, 0, 0)
	end)
	pair(pose, "Forearm", function(s: number): CFrame
		local ph = s > 0 and 0 or pi
		return angles(-max(0, -sin(p + ph)) * 0.6 * w - rear * 1.4 - (0.15 + sin(t * 1.8 + ph) * 0.1) * rest, 0, 0)
	end)
	pair(pose, "Hoof", function(_s: number): CFrame
		return angles(rear * 0.4, 0, 0)
	end)
	pair(pose, "Thigh", function(s: number): CFrame
		local ph = s > 0 and pi or 0
		return angles(sin(p + ph) * 0.4 * w - rear * 0.35 + sin(t * 1.8 + ph) * 0.08 * rest, 0, 0)
	end)
	pair(pose, "Shin", function(s: number): CFrame
		local ph = s > 0 and pi or 0
		return angles(max(0, sin(p + ph)) * 0.5 * w + rear * 0.2 + 0.1 * rest, 0, 0)
	end)
end

function Species.SkyJelly(pose, t, p, w, x) -- pulse en nageant, tentacules en vague ; sonne : aiguilles folles, tentacules grands ouverts, tour sur elle-même
	local rest = calm(w, x)
	local chime = key(x, 0, 0, 0.5, 1, 2.4, 1, 3, 0)
	local pulse = max(0, sin(t * 2.4)) -- contraction de la cloche
	pose.Body = at(0, sin(t * 2.4 - 1) * 0.8 + chime * 2, 0, -0.12 * w + sin(t * 1.1) * 0.04 * rest, chime * t * 3, sin(t * 0.9) * 0.04 * rest)
	pose.Clock = angles(0, 0, sin(t * 1.5) * 0.05)
	pose.Hand = angles(0, 0, -t * (0.8 + chime * 12))
	pose.Hand2 = angles(0, 0, -t * (0.1 + chime * 3))
	pose.Crown = angles(sin(t * 2.4) * 0.04, sin(t * 0.7) * 0.15, 0)
	pose.Halo = at(0, sin(t * 2) * 0.35 + chime * 1.2, 0, 0, t * (0.6 + chime * 4), 0)
	pose.Ribbon = angles(sin(t * 1.6) * 0.1 - 0.2 * w, sin(t * 1.2) * 0.4, sin(t * 1.9) * 0.08)
	pose.Ribbon2 = angles(sin(t * 1.6 - 0.8) * 0.18 - 0.2 * w, sin(t * 1.2 - 0.6) * 0.4, sin(t * 1.9 - 0.7) * 0.12)
	pair(pose, "Eye", function(_s: number): CFrame
		return CFrame.new(0, chime * 0.2, -chime * 0.15)
	end)
	pair(pose, "HeadWing", function(s: number): CFrame
		return angles(0, s * (sin(t * 6) * 0.12 + chime * 0.2), s * (sin(t * 6 + 0.5) * 0.18 + chime * 0.4))
	end)
	-- Tentacules : s'écartent à chaque contraction, ondulent en vague autour de la cloche, traînent derrière en nageant.
	for k = 1, 8 do
		local a = (k - 0.5) / 8 * 2 * pi
		local ca, sa = cos(a), sin(a)
		local flare = 0.06 + pulse * 0.16 + chime * 0.5
		local wave = sin(t * 2 - k * 0.8) * 0.08
		pose["Tent" .. k] = angles(-flare * sa - wave * ca - 0.3 * w, 0, flare * ca - wave * sa)
		local lag = sin(t * 2.4 - 1.2) * 0.12 + sin(t * 2 - k * 0.8 - 0.8) * 0.1
		pose["Tent" .. k .. "b"] = angles(lag * sa - 0.25 * w, 0, -lag * ca - chime * 0.2 * ca)
	end
end

function Species.SkyMoth(pose, t, p, w, x) -- bat des ailes en planant, ruines en orbite ; parade : ailes grandes ouvertes, ruines qui s'envolent en tournant
	local rest = calm(w, x)
	local show = key(x, 0, 0, 0.5, 1, 2.4, 1, 3, 0)
	local beat = sin(t * 3) * 0.5 + 0.5
	local fold = (0.1 + beat * 0.55) * (1 - show) - show * 0.12 -- repliées vers l'arrière ; grandes ouvertes en parade
	pose.Body = at(0, sin(t * 3 + 0.6) * 0.9 + show * 2.5, 0, -0.1 * w + sin(t * 1.3) * 0.04 * rest, sin(t * 0.7) * 0.08 * rest, 0)
	pose.Head = angles(sin(t * 3 + 1) * 0.04 + show * 0.12, look(t) * 0.25 * rest, look(t) * 0.05 * rest)
	pose.Abdomen = angles(sin(t * 3 - 0.5) * 0.08, sin(t * 1.4) * 0.08, 0)
	pose.Abdomen2 = angles(sin(t * 3 - 1) * 0.12, sin(t * 1.4 - 0.6) * 0.12, 0)
	pose.Halo = at(0, sin(t * 2) * 0.35 + show * 1.2, 0, 0, t * (0.6 + show * 4), 0)
	pose.Ruins = at(0, sin(t * 1.5) * 0.8 + show * 4, 0, 0, t * (0.4 + show * 3), 0)
	pair(pose, "Wing", function(s: number): CFrame
		return angles(0, -s * fold, s * (beat * 0.12 * (1 - show) + show * 0.1))
	end)
	pair(pose, "WingTip", function(s: number): CFrame
		return angles(0, -s * (sin(t * 3 - 0.5) * 0.5 + 0.5) * 0.3 * (1 - show), 0)
	end)
	pair(pose, "HindWing", function(s: number): CFrame
		return angles(0, -s * ((0.1 + (sin(t * 3 - 0.4) * 0.5 + 0.5) * 0.5) * (1 - show) - show * 0.1), -s * show * 0.08)
	end)
	pair(pose, "HindTip", function(s: number): CFrame
		return angles(sin(t * 3 - 1) * 0.06, -s * (sin(t * 3 - 0.9) * 0.5 + 0.5) * 0.25 * (1 - show), 0)
	end)
	pair(pose, "Antenna", function(s: number): CFrame
		return angles(sin(t * 2.2) * 0.1 - show * 0.2, 0, s * (sin(t * 1.7) * 0.08 + show * 0.15))
	end)
	pair(pose, "Antenna2", function(_s: number): CFrame
		return angles(sin(t * 2.2 - 0.6) * 0.15, 0, 0)
	end)
	pair(pose, "Eye", function(_s: number): CFrame
		return CFrame.new(0, show * 0.2, -show * 0.15)
	end)
	pair(pose, "HeadWing", function(s: number): CFrame
		return angles(0, s * (sin(t * 6) * 0.12 + show * 0.2), s * (sin(t * 6 + 0.5) * 0.18 + show * 0.4))
	end)
	for k = 1, 3 do
		pair(pose, "Leg" .. k, function(s: number): CFrame
			return angles(sin(t * 2 + k) * 0.12, 0, s * (0.1 + sin(t * 2.4 + k) * 0.08))
		end)
	end
end

function Species.SkySloth(pose, t, p, w, x) -- se balance doucement sous sa poutre, lianes qui ondulent, soleil qui tourne ; geste : grand balancement, jambes qui gigotent, regard vers le ciel
	local rest = calm(w, x)
	local swing = key(x, 0, 0, 0.6, 1, 2.6, 1, 3.2, 0)
	pose.Body = at(0, sin(t * 1.1) * 0.6 + swing * 1.5, 0, 0, sin(t * 0.5) * 0.06 * rest, sin(t * 0.8) * 0.02)
	pose.Sun = angles(0, 0, t * (0.15 + swing * 1.2))
	pose.Sloth = angles(sin(t * 1.2) * (0.06 + 0.05 * w) + sin(t * 2.6) * 0.22 * swing, 0, sin(t * 0.9) * 0.04)
	pose.Head = angles(sin(t * 1.2 - 0.8) * 0.05 + swing * 0.25, look(t) * 0.3 * rest, look(t) * 0.08 * rest + sin(t * 0.7) * 0.05)
	pose.Tail = angles(sin(t * 1.5) * 0.15, sin(t * 1.1) * 0.2, 0)
	pose.Halo = at(0, sin(t * 2) * 0.35 + swing * 1.2, 0, 0, t * (0.6 + swing * 4), 0)
	pair(pose, "Eye", function(_s: number): CFrame
		return CFrame.new(0, swing * 0.2, -swing * 0.15)
	end)
	pair(pose, "HeadWing", function(s: number): CFrame
		return angles(0, s * (sin(t * 6) * 0.12 + swing * 0.2), s * (sin(t * 6 + 0.5) * 0.18 + swing * 0.4))
	end)
	pair(pose, "Arm", function(s: number): CFrame
		return angles(0, 0, s * sin(t * 1.2) * 0.02)
	end)
	pair(pose, "Leg", function(s: number): CFrame
		local ph = s > 0 and 0 or pi
		return angles(sin(t * 1.2 + ph) * 0.12 + sin(t * 7 + ph) * 0.35 * swing, 0, s * (0.05 + sin(t * 0.9 + ph) * 0.05))
	end)
	for k = 1, 4 do
		local ph = k * 1.3
		pose["Vine" .. k] = angles(sin(t * 1.3 + ph) * 0.08 + swing * sin(t * 2.6) * 0.15, 0, sin(t * 0.9 + ph) * 0.1)
		pose["Vine" .. k .. "b"] = angles(sin(t * 1.3 + ph - 0.7) * 0.14, 0, sin(t * 0.9 + ph - 0.6) * 0.16)
	end
end

-- Secrètes --------------------------------------------------------------------------------------------------------

function Species.StarQuetzal(pose, t, p, w, x) -- plane en battant des ailes ; se dresse, déploie ailes et collerette, rugit vers le ciel
	local rest, breath = calm(w, x), sin(t * 1.2)
	local rise = key(x, 0, 0, 0.8, 1, 2.8, 1, 3.5, 0)
	local spread = key(x, 0, 0, 0.6, 0, 1.2, 1, 2.9, 1, 3.5, 0)
	local roar = key(x, 0, 0, 1.4, 0, 1.7, 1, 2.6, 1, 3, 0)
	local flap = sin(t * 2.2) * (0.5 + 0.5 * rest) + sin(t * 7) * spread * 0.6
	pose.Body = at(0, sin(t * 1.4) * 1.1 + rise * 5 + abs(sin(p)) * 0.6 * w + breath * 0.15 * rest, 0, -rise * 0.1, sin(p) * 0.06 * w, sin(t * 0.7) * 0.03)
	for i = 1, 6 do
		pose[`Neck{i}`] = angles(rise * 0.09 + sin(t * 1.1 - i * 0.5) * 0.035 * rest - sin(2 * p - i * 0.4) * 0.03 * w, sin(t * 0.9 - i * 0.6) * 0.06 * rest + sin(p - i * 0.6) * 0.07 * w, sin(t * 0.7 - i * 0.5) * 0.03 * rest)
	end
	for i = 1, 9 do
		local u = i / 9
		pose[`Tail{i}`] = angles(-rise * 0.1 + sin(t * 1.3 - i * 0.5) * 0.05 * (0.5 + u) + sin(2 * p - i * 0.5) * 0.04 * w, sin(t * 0.9 - i * 0.55) * 0.1 * (0.5 + u) * rest + sin(p - i * 0.55) * 0.12 * w, 0)
	end
	for i = 1, 5 do
		pose[`TailFan{i}`] = angles(sin(t * 2 + i) * 0.08 + spread * 0.2, 0, (i - 3) * spread * 0.12)
	end
	pose.Head = angles(sin(t * 1.1 - 3.5) * 0.04 * rest + roar * 0.45 - rise * 0.25, look(t) * 0.3 * rest, look(t) * 0.06 * rest)
	pose.Snout = angles(roar * 0.06, 0, 0)
	pose.Jaw = angles(-roar * 0.55 - max(0, sin(t * 1.3)) * 0.03 * rest, 0, 0)
	pair(pose, "Brow", function(_s: number): CFrame
		return CFrame.new(0, roar * 0.5, 0)
	end)
	pose.Crown = CFrame.new(0, spread * 0.4, 0)
	pose.Gem = CFrame.new(0, 0, -roar * 0.3)
	for i = 1, 9 do
		local fan = (i - 5) / 4 -- -1 à droite, +1 à gauche
		pose[`Plume{i}`] = angles(-spread * 0.35 + sin(t * 2.4 + i) * 0.05, 0, fan * spread * 0.25 + sin(t * 1.6 + i * 0.7) * 0.04)
	end
	-- Ailes : battement lent au repos, grand déploiement (et battement rapide) pendant le geste.
	pair(pose, "Wing", function(s: number): CFrame
		return angles(0, -s * spread * 0.2, s * (flap * 0.25 + spread * 0.35))
	end)
	pair(pose, "Wing2", function(s: number): CFrame
		return angles(0, 0, s * (flap * 0.18 + spread * 0.2))
	end)
	pair(pose, "Wing3", function(s: number): CFrame
		return angles(0, 0, s * (flap * 0.14 + spread * 0.15))
	end)
	for i = 1, 9 do
		pair(pose, `Feather{i}`, function(s: number): CFrame
			return angles(sin(t * 3 + i * 0.6) * 0.06 - spread * 0.15, 0, s * sin(t * 2.2 - i * 0.3) * 0.05)
		end)
	end
end

return GrandMotion
