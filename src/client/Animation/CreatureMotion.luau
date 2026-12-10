--!strict
-- Mouvements calculés des créatures (IMP-119, IMP-121). Communes, peu communes et rares : tout est ici, par espèce, avec
-- des gestes communs (pattes, rebond, battement). Décalages en briques, comme CreatureBones ; CreatureAnimator les met à l'échelle.
-- Rappel : rx > 0 = membre pendant vers l'avant, tête ou buste vers l'arrière ; rz > 0 = côté droit vers le haut.

local CreatureMotion = {}

local sin, cos, abs, max, clamp = math.sin, math.cos, math.abs, math.max, math.clamp
local angles, pi = CFrame.Angles, math.pi

export type Pose = { [string]: CFrame }
-- `t` : temps (s), décalé pour chaque créature. `p` : phase de marche (un tour = deux pas). `w` : 0 à l'arrêt, 1 en marche.
export type Motion = (pose: Pose, t: number, p: number, w: number) -> ()

local function at(x: number, y: number, z: number, rx: number, ry: number, rz: number): CFrame
	return CFrame.new(x, y, z) * angles(rx, ry, rz)
end

-- Même geste des deux côtés ; `s` vaut 1 à droite, -1 à gauche.
local function pair(pose: Pose, name: string, gesture: (number) -> CFrame)
	pose[`Right{name}`] = gesture(1)
	pose[`Left{name}`] = gesture(-1)
end

-- Geste bref qui revient toutes les `period` secondes : 0, puis une bosse de `width` secondes.
local function pulse(t: number, period: number, width: number): number
	local x = t % period
	return if x < width then sin(x / width * pi) else 0
end

-- Regard : un côté, l'autre, avec des pauses.
local function look(t: number): number
	return clamp(sin(t * 0.9) * 2.5, -1, 1)
end

-- Patte sous le corps : levée quand elle part en avant, posée quand elle recule.
local function leg(phase: number, w: number, swing: number, lift: number): CFrame
	return at(0, max(0, cos(phase)) * lift * w, 0, sin(phase) * swing * w, 0, 0)
end

-- Patte d'insecte, sur le côté : avance puis recule, levée à l'aller. Trois pattes au sol sur six.
local function crawl(pose: Pose, p: number, w: number, swing: number, lift: number)
	for i = 1, 3 do
		pair(pose, `Leg{i}`, function(s: number): CFrame
			local phase = p + pi * ((i + (if s > 0 then 0 else 1)) % 2)
			return angles(0, s * sin(phase) * swing * w, s * max(0, cos(phase)) * lift * w)
		end)
	end
end

-- Quatre pattes au trot (diagonales), rebond du corps, regard et respiration à l'arrêt.
local function trot(pose: Pose, t: number, p: number, w: number, hop: number, swing: number)
	local rest, breath = 1 - w, sin(t * 2.6)
	pose.Body = at(0, (1 - cos(2 * p)) / 2 * hop * w, 0, sin(2 * p + 0.6) * 0.06 * w, 0, sin(p) * 0.05 * w)
	pose.Head = angles(breath * 0.03 * rest - sin(2 * p) * 0.07 * w, look(t) * 0.35 * rest, look(t) * 0.12 * rest + sin(p - 0.5) * 0.05 * w)
	pair(pose, "FrontLeg", function(s: number): CFrame
		return leg(p + (if s > 0 then 0 else pi), w, swing, 1)
	end)
	pair(pose, "BackLeg", function(s: number): CFrame
		return leg(p + (if s > 0 then pi else 0), w, swing, 1)
	end)
end

-- Vitesse de marche, en radians par seconde. Absente : WALK_RATE.
CreatureMotion.Rates = { Fragment = 6.5, AnvilDuck = 9, CairnMarmot = 8, GongArmadillo = 9, ObsidianMantis = 9, JarScarab = 13, LanternCrab = 12, SootHedgehog = 14, GeodeFrog = 8, CascadeSnail = 5, CrystalWolf = 9, FirHare = 9, SledOtter = 6, StormOwl = 10, HourglassPenguin = 10, TowerWalrus = 6, ClockErmine = 9, CobbleTortoise = 5, TilePangolin = 9, RingChameleon = 6, BromeliadCapybara = 7, JadeToucan = 9, MaskTapir = 7 } :: { [string]: number }
CreatureMotion.WALK_RATE = 11

local Species: { [string]: Motion } = {}
CreatureMotion.Species = Species

-- Zone 1 -----------------------------------------------------------------------------------------------------------

function Species.HollowGuardian(pose, t, p, w) -- dandinement, grosse tête qui suit en retard
	local rest, breath = 1 - w, sin(t * 2.4)
	pose.Body = at(0, abs(sin(p)) * 1.4 * w, 0, -0.06 * w, sin(p) * 0.12 * w, sin(p) * 0.13 * w)
	pose.Head = at(0, breath * 0.25 * rest, 0, sin(2 * p - 0.8) * 0.06 * w, look(t) * 0.35 * rest, look(t) * 0.14 * rest - sin(p - 0.6) * 0.16 * w)
	pair(pose, "Arm", function(s: number): CFrame
		return angles(-s * sin(p) * 0.6 * w, 0, s * (0.06 + breath * 0.05 + 0.16 * w))
	end)
	pair(pose, "Leg", function(s: number): CFrame
		return leg(p + (if s > 0 then 0 else pi), w, 0.6, 0.8)
	end)
end

function Species.WanderingSeed(pose, t, p, w) -- flotte, feuilles en ailes, lanternes en balancier
	local beat = sin(t * 3)
	pose.Body = at(sin(t * 0.8) * 0.8, sin(t * 1.5) * 1.4 - beat * 0.3, 0, -0.14 * w, sin(t * 0.6) * 0.25 * (1 - w), sin(t * 1.1) * 0.06)
	pair(pose, "Leaf", function(s: number): CFrame
		return angles(0, 0, s * (beat * 0.2 + 0.05))
	end)
	pair(pose, "Lantern", function(s: number): CFrame
		return angles(sin(t * 2.2 + s) * 0.18 - 0.2 * w, 0, -s * sin(t * 3 - 0.9) * 0.26)
	end)
	pose.Sprout = angles(sin(t * 2.1) * 0.08 + 0.15 * w, 0, sin(t * 1.7) * 0.14)
	pose.Roots = angles(sin(t * 1.9 - 0.6) * 0.1 - 0.35 * w, 0, sin(t * 1.3) * 0.09)
end

function Species.Fragment(pose, t, p, w) -- golem lourd : le poids tombe à chaque pas, les bras pèsent
	local rest, breath = 1 - w, sin(t * 1.6)
	local stomp = abs(cos(p))
	pose.Hips = at(0, (1 - stomp) * 1.1 * w, 0, 0, sin(p) * 0.14 * w, sin(p) * 0.07 * w)
	pose.Body = at(0, breath * 0.35 * rest, 0, -0.08 * w + breath * 0.02 * rest, look(t * 0.7) * 0.25 * rest - sin(p) * 0.24 * w, -sin(p - 0.4) * 0.07 * w)
	pair(pose, "Arm", function(s: number): CFrame
		return at(0, sin(t * 1.6 - 0.7 + s * 0.5) * 0.5 * rest, 0, -s * sin(p - 0.3) * 0.55 * w, 0, s * (0.04 + breath * 0.03))
	end)
	pair(pose, "Leg", function(s: number): CFrame
		return leg(p + (if s > 0 then 0 else pi), w, 0.55, 1.2)
	end)
end

-- Zone 2 -----------------------------------------------------------------------------------------------------------

function Species.DuneFennec(pose, t, p, w) -- trot bondissant, grandes oreilles souples
	local rest = 1 - w
	trot(pose, t, p, w, 3.4, 0.75)
	pose.Tail = angles(0.1 * w + sin(2 * p - 1) * 0.12 * w, sin(t * 5) * 0.22 * rest + sin(p - 0.8) * 0.3 * w, 0)
	local twitch = pulse(t, 3.1, 0.22) * rest
	pair(pose, "Ear", function(s: number): CFrame
		local flop = sin(2 * p - 1.2) * 0.18 * w + sin(t * 2.6) * 0.03 * rest
		return angles(flop + 0.1 * w, 0, -s * (0.08 * w + abs(flop) * 0.4) + (if s > 0 then twitch * 0.35 else 0))
	end)
end

function Species.JarScarab(pose, t, p, w) -- petits pas pressés, la jarre ballotte
	local rest = 1 - w
	pose.Body = at(0, abs(sin(p)) * 0.4 * w, 0, 0, sin(p) * 0.05 * w, 0)
	pose.Head = angles(sin(t * 3) * 0.06 * rest + pulse(t, 2.7, 0.4) * 0.2 * rest, look(t) * 0.28 * rest + sin(p) * 0.08 * w, 0)
	pose.Jar = angles(sin(t * 2) * 0.02 * rest + sin(2 * p - 0.8) * 0.05 * w, 0, sin(t * 1.5) * 0.03 * rest + sin(p - 0.9) * 0.1 * w)
	crawl(pose, p, w, 0.5, 0.35)
end

function Species.MirageRay(pose, t, p, w) -- vague qui part du corps vers le bout des ailes et de la queue
	local f = t * 2.6
	pose.Body = at(0, -sin(f) * 0.9 + sin(t * 0.7), 0, sin(f - 0.5) * 0.05 - 0.05 * w, 0, sin(t * 0.9) * 0.1)
	pair(pose, "Wing1", function(s: number): CFrame
		return angles(0, 0, s * sin(f) * 0.28)
	end)
	pair(pose, "Wing2", function(s: number): CFrame
		return angles(0, 0, s * sin(f - 1) * 0.42)
	end)
	pose.Tail1 = angles(sin(f - 1.2) * 0.12, sin(t * 1.6) * 0.2, 0)
	pose.Tail2 = angles(sin(f - 2) * 0.18, sin(t * 1.6 - 0.8) * 0.3, 0)
end

-- Zone 3 -----------------------------------------------------------------------------------------------------------

function Species.MatchAxolotl(pose, t, p, w) -- ondule comme un lézard, branchies qui vacillent comme des flammes
	trot(pose, t, p, w, 1.2, 0.65)
	pose.Body *= angles(0, sin(p) * 0.2 * w, 0)
	pose.Head *= angles(0, -sin(p - 0.3) * 0.24 * w, 0)
	pose.Tail = angles(sin(t * 2) * 0.05, sin(t * 2.4) * 0.3 * (1 - w) - sin(p - 0.9) * 0.5 * w, 0)
	pair(pose, "Gills", function(s: number): CFrame
		return angles(sin(t * 5 + s) * 0.06 + 0.1 * w, 0, s * (sin(t * 3.4) * 0.1 + sin(t * 9 + s) * 0.03))
	end)
end

function Species.AnvilDuck(pose, t, p, w) -- dandinement de canard, tête lourde qui pique, couac
	local rest = 1 - w
	local quack = pulse(t, 3.6, 0.22) + pulse(t - 0.3, 3.6, 0.22)
	pose.Body = at(0, abs(sin(p)) * 1.1 * w, 0, 0, sin(p) * 0.14 * w, sin(p) * 0.17 * w)
	pose.Head = at(0, 0, sin(2 * p) * 0.9 * w, sin(t * 2.2) * 0.03 * rest + quack * 0.12 * rest - sin(2 * p) * 0.05 * w, look(t) * 0.35 * rest, -sin(p - 0.4) * 0.14 * w)
	pose.Jaw = angles(-quack * 0.4, 0, 0)
	pair(pose, "Wing", function(s: number): CFrame
		return angles(0, 0, s * (quack * 0.35 * rest + (0.12 + abs(sin(p)) * 0.2) * w))
	end)
	pose.Tail = angles(0, pulse(t - 1.5, 3.6, 0.7) * sin(t * 22) * 0.35 * rest + sin(p - 0.8) * 0.25 * w, 0)
	pair(pose, "Leg", function(s: number): CFrame
		return leg(p + (if s > 0 then 0 else pi), w, 0.55, 1)
	end)
end

function Species.ObsidianMantis(pose, t, p, w) -- balancement de mante, lames qui s'aiguisent
	local rest = 1 - w
	local sway = sin(t * 1.5)
	local sharpen = pulse(t, 4.2, 1.2) * rest
	pose.Body = at(0, abs(sin(p)) * 0.6 * w, 0, 0, sin(p) * 0.06 * w, 0)
	pose.Abdomen = angles(sin(t * 2) * 0.05 + sin(2 * p) * 0.05 * w, sin(p - 0.6) * 0.1 * w, 0)
	pose.Bust = angles(-0.08 * w + sin(t * 2) * 0.02, 0, sway * 0.1 * rest + sin(p) * 0.05 * w)
	pose.Head = angles(0.08 * w, look(t) * 0.4 * rest, -sway * 0.1 * rest + look(t + 1) * 0.16 * rest)
	pair(pose, "Arm", function(s: number): CFrame
		return angles(sin(t * 2 + s * 0.6) * 0.05 + sharpen * 0.2 + s * sin(p) * 0.12 * w, 0, 0)
	end)
	pair(pose, "Forearm", function(s: number): CFrame
		return angles(sharpen * 0.15, s * sharpen * 0.25, 0)
	end)
	pair(pose, "Blade", function(s: number): CFrame
		return angles(sharpen * sin(t * 14) * s * 0.16, 0, 0)
	end)
	pair(pose, "Wing", function(s: number): CFrame
		return angles(0, -s * (0.04 + pulse(t - 2, 4.2, 0.5) * rest * abs(sin(t * 26)) * 0.35), 0)
	end)
	for name, offset in { FrontLeg = 0, BackLeg = pi } do
		pair(pose, name, function(s: number): CFrame
			local phase = p + offset + (if s > 0 then 0 else pi)
			return angles(sin(phase) * 0.28 * w, s * sin(phase) * 0.15 * w, s * max(0, cos(phase)) * 0.16 * w)
		end)
	end
end

-- Zone 4 -----------------------------------------------------------------------------------------------------------

function Species.SootHedgehog(pose, t, p, w) -- petits pas rapides, renifle, piquants qui frissonnent
	local rest = 1 - w
	local sniff = pulse(t, 2.9, 0.9) * rest
	trot(pose, t, p, w, 0.7, 0.7)
	pose.Head *= angles(sniff * (0.12 + sin(t * 24) * 0.05), 0, 0)
	local shiver = pulse(t - 1.6, 2.9, 0.5) * rest
	pose.Quills = at(0, shiver * 0.5 + sin(t * 2.6) * 0.12 * rest, 0, sin(2 * p - 0.9) * 0.06 * w, 0, shiver * sin(t * 40) * 0.05 + sin(p - 0.7) * 0.06 * w)
end

function Species.LanternCrab(pose, t, p, w) -- pinces qui claquent, lanterne en balancier, flamme vivante
	local rest = 1 - w
	local snap = pulse(t, 3.3, 0.25) + pulse(t - 0.35, 3.3, 0.25)
	local wave = pulse(t - 0.1, 3.3, 1.1) * rest
	pose.Body = at(0, abs(sin(p)) * 0.5 * w, 0, 0, sin(p) * 0.07 * w, sin(p) * 0.04 * w)
	pair(pose, "Eye", function(s: number): CFrame
		return angles(sin(t * 1.8 + s) * 0.1, 0, sin(t * 1.3 + s * 0.8) * 0.12)
	end)
	pose.BigClaw = angles(wave * 0.4 + sin(t * 2) * 0.04, sin(p) * 0.12 * w, 0)
	pose.BigPincer = angles(snap * 0.45, 0, 0)
	pose.SmallClaw = angles(sin(t * 2 + 1.5) * 0.05, sin(p) * 0.12 * w, 0)
	pose.SmallPincer = angles(pulse(t - 1.8, 3.3, 0.3) * 0.4, 0, 0)
	pose.Lantern = angles(sin(t * 1.7) * 0.02 + sin(2 * p - 0.9) * 0.05 * w, 0, sin(t * 1.4) * 0.03 + sin(p - 0.9) * 0.08 * w)
	pose.Flame = at(0, sin(t * 7) * 0.25, 0, sin(t * 6) * 0.06, sin(t * 2.5) * 0.4, sin(t * 8 + 1) * 0.07)
	crawl(pose, p, w, 0.5, 0.35)
end

function Species.AshMoth(pose, t, p, w) -- battement ample et lent, plus vif en déplacement
	local f = t * 4.2
	pose.Body = at(sin(t * 0.9) * 0.6, -sin(f) * 1.1 + sin(t * 0.8) * 0.8, 0, -0.16 * w, 0, sin(t * 0.9) * 0.06)
	pair(pose, "UpperWing", function(s: number): CFrame
		return angles(0, -s * (0.32 + sin(f) * 0.42), 0)
	end)
	pair(pose, "LowerWing", function(s: number): CFrame
		return angles(0, -s * (0.26 + sin(f - 0.7) * 0.34), 0)
	end)
	pose.Head = angles(sin(f - 0.5) * 0.05 + 0.12 * w, look(t) * 0.25 * (1 - w), 0)
	pair(pose, "Antenna", function(s: number): CFrame
		return angles(sin(t * 2.3 + s) * 0.12 + 0.15 * w, 0, s * sin(t * 1.9) * 0.1)
	end)
	pose.Abdomen = angles(sin(f - 1) * 0.12 - 0.25 * w, 0, sin(t * 1.4) * 0.05)
end

-- Zone 5 -----------------------------------------------------------------------------------------------------------

function Species.CairnMarmot(pose, t, p, w) -- pierres empilées : chaque étage décolle puis retombe avec retard
	local rest = 1 - w
	local function bounce(delay: number): number
		return max(0, sin(2 * p - delay)) * w
	end
	local sway = sin(t * 1.3)
	pose.Body = at(0, bounce(0) * 2.4, 0, sin(2 * p) * 0.05 * w, 0, sway * 0.02 * rest)
	pose.Chest = at(0, bounce(0.5) * 0.8 + sin(t * 2.4) * 0.15 * rest, 0, 0, sway * 0.05 * rest, sway * 0.05 * rest)
	pose.Head = at(0, bounce(0.9) * 0.9, 0, sin(2 * p - 0.9) * 0.05 * w, look(t) * 0.4 * rest, -sway * 0.07 * rest)
	pose.Hat = at(0, bounce(1.3) * 1.1, 0, 0, 0, sin(t * 1.3 - 0.8) * 0.1 * rest)
	pair(pose, "Arm", function(s: number): CFrame
		return angles(pulse(t, 3.4, 0.8) * sin(t * 16) * 0.16 * rest, 0, s * (bounce(0.6) * 0.5 + 0.04))
	end)
	pair(pose, "Foot", function(_s: number): CFrame
		return angles(-bounce(0) * 0.4, 0, 0)
	end)
	pose.Tail = angles(bounce(0.8) * 0.4, sin(t * 3) * 0.2 * rest, 0)
end

function Species.GongArmadillo(pose, t, p, w) -- la queue-maillet frappe le gong, qui vibre longtemps
	local rest = 1 - w
	trot(pose, t, p, w, 0.9, 0.6)
	local x = t % 5
	local wind = if x < 0.5 then sin(x / 0.5 * pi / 2) elseif x < 0.62 then 1 - (x - 0.5) / 0.12 * 1.9 elseif x < 1.3 then -0.9 * (1 - (x - 0.62) / 0.68) else 0
	local ring = if x > 0.62 then math.exp(-(x - 0.62) * 1.3) * sin((x - 0.62) * 11) else 0
	pose.Tail1 = angles(wind * 0.25 * rest, sin(t * 1.8) * 0.06 * rest + sin(p - 0.8) * 0.15 * w, 0)
	pose.Tail2 = angles(wind * 0.35 * rest, sin(p - 1.3) * 0.2 * w, 0)
	pose.Gong = angles(ring * 0.28 * rest + sin(2 * p - 1) * 0.16 * w, 0, sin(p - 1) * 0.06 * w)
	pose.Body *= angles(ring * 0.015 * rest, 0, 0)
end

function Species.WindsockFerret(pose, t, p, w) -- porté par son tourbillon, la queue claque comme une manche à air
	pose.Body = at(sin(t * 1.1) * 0.7, sin(t * 2) * 1.2, 0, sin(t * 2 - 0.6) * 0.05 - 0.1 * w, 0, sin(t * 1.1) * 0.08)
	pose.Head = angles(sin(t * 2 - 1) * 0.06 + 0.08 * w, look(t) * 0.35 * (1 - w), look(t) * 0.1 * (1 - w))
	pair(pose, "Paw", function(s: number): CFrame
		return angles(sin(t * 5 + (if s > 0 then 0 else pi)) * (0.2 + 0.25 * w), 0, 0)
	end)
	for i = 1, 3 do
		pose[`Tail{i}`] = angles(sin(t * 3.2 - i * 0.9) * 0.09 * i, sin(t * 2.5 - i * 0.9) * 0.1 * i, 0)
	end
	pose.Whirl = at(0, -sin(t * 2) * 1.2, 0, 0, t * 7, 0) -- reste au sol pendant que le corps monte
end

-- Zone 6 -----------------------------------------------------------------------------------------------------------

function Species.GeodeFrog(pose, t, p, w) -- bonds de grenouille ; à l'arrêt, la gorge lumineuse gonfle et coasse
	local rest = 1 - w
	local croak = (pulse(t, 3.2, 0.45) + pulse(t - 0.55, 3.2, 0.45)) * rest
	local air = max(0, sin(p))
	pose.Body = at(0, air * 5.5 * w + sin(t * 2.4) * 0.15 * rest, 0, cos(p) * 0.22 * w * (if sin(p) > 0 then 1 else 0.2), 0, 0)
	pose.Head = angles(croak * 0.1 + sin(t * 2.4 - 0.6) * 0.02 * rest - air * 0.06 * w, look(t) * 0.16 * rest, 0)
	pose.Throat = at(0, -croak * 0.4, -croak * 2.2 - (0.5 + sin(t * 5) * 0.35) * rest, 0, 0, 0)
	pair(pose, "FrontLeg", function(_s: number): CFrame
		return angles(air * 0.6 * w, 0, 0)
	end)
	pair(pose, "BackLeg", function(s: number): CFrame
		return angles(-air * 0.85 * w, 0, s * air * 0.1 * w)
	end)
end

function Species.CascadeSnail(pose, t, p, w) -- glisse par à-coups, coquille en retard, yeux qui se balancent
	local rest = 1 - w
	local hide = pulse(t, 5.3, 0.9) * rest
	pose.Body = at(0, 0, sin(p) * 0.9 * w, 0, 0, 0)
	pose.Head = at(0, 0, (-0.6 + sin(p - 0.6)) * -0.9 * w + hide * 1.6, sin(t * 1.8) * 0.04 * rest - hide * 0.1, look(t) * 0.28 * rest, sin(p * 0.5) * 0.05 * w)
	pose.Shell = angles(sin(p - 1) * 0.06 * w + sin(t * 1.4) * 0.015, 0, sin(t * 1.1) * 0.025 * rest + sin(p * 0.5 - 0.6) * 0.06 * w)
	pair(pose, "Eye", function(s: number): CFrame
		return at(0, -hide * 4, 0, sin(t * 1.9 + s * 0.9) * 0.1 + sin(p - 1.2) * 0.1 * w, 0, -s * 0.05 + sin(t * 1.4 + s * 0.7) * 0.07)
	end)
end

function Species.CrystalWolf(pose, t, p, w) -- trot souple ; la queue-cascade ondule, comme de l'eau qui coule
	local rest = 1 - w
	trot(pose, t, p, w, 1.8, 0.6)
	local howl = pulse(t, 6.5, 1.6) * rest
	pose.Head *= angles(howl * 0.5, 0, 0)
	for i = 1, 3 do
		pose[`Tail{i}`] = angles(sin(t * 2.6 - i * 0.9) * 0.07 * i + sin(2 * p - i * 0.8) * 0.06 * w + howl * 0.08, sin(t * 2 - i * 0.8) * 0.1 * i * rest + sin(p - i * 0.8) * 0.16 * w, 0)
	end
end

-- Zone 7 -----------------------------------------------------------------------------------------------------------

function Species.FirHare(pose, t, p, w) -- petits bonds ; à l'arrêt, remue les oreilles et s'ébroue, le sapin du dos tremble
	local rest = 1 - w
	local air = max(0, sin(p))
	local shake = pulse(t, 4.6, 0.7) * rest
	local wob = shake * sin(t * 40)
	pose.Body = at(0, air * 3.2 * w + sin(t * 3) * 0.1 * rest, 0, -cos(p) * 0.18 * w * (if sin(p) > 0 then 1 else 0.3), wob * 0.05, wob * 0.12)
	pose.Head = angles(sin(t * 3 - 0.5) * 0.03 * rest + air * 0.08 * w, look(t) * 0.3 * rest + wob * 0.15, wob * 0.2)
	pair(pose, "Ear", function(s: number): CFrame
		local twitch = max(0, sin(t * 2.3 + s * 1.7) - 0.85) * 6 * rest
		return angles(air * 0.35 * w + shake * 0.3, 0, s * (twitch * 0.35 + wob * 0.2))
	end)
	pair(pose, "FrontLeg", function(_s: number): CFrame
		return angles(air * 0.6 * w, 0, 0)
	end)
	pair(pose, "BackLeg", function(_s: number): CFrame
		return angles(-air * 0.8 * w, 0, 0)
	end)
	pose.Tree = angles(sin(t * 1.5) * 0.02 + wob * 0.1 + sin(p - 1) * 0.08 * w, 0, sin(t * 1.2) * 0.03 + wob * 0.25)
	pose.Tail = angles(0, sin(t * 6) * 0.2 * rest + sin(p) * 0.2 * w, 0)
end

function Species.SledOtter(pose, t, p, w) -- glisse sur sa luge en poussant des pattes ; à l'arrêt, se frotte le museau, les moustaches tintent
	local rest = 1 - w
	local push = sin(p)
	local rub = pulse(t, 5.2, 1.4) * rest
	pose.Sled = at(0, 0, -max(0, push) * 0.6 * w, 0, 0, sin(p * 0.5) * 0.03 * w)
	pose.Body = angles(max(0, push) * 0.12 * w + sin(t * 2.2) * 0.02 * rest, 0, sin(p * 0.5) * 0.04 * w)
	pose.Head = angles(-max(0, push) * 0.1 * w + rub * 0.15 + sin(t * 2.2 - 0.5) * 0.03 * rest, look(t) * 0.35 * rest * (1 - rub), sin(t * 14) * 0.05 * rub)
	pair(pose, "Arm", function(s: number): CFrame
		return angles(-push * 0.5 * w + (if s > 0 then rub * 1.3 else 0), 0, -s * rub * 0.15)
	end)
	pose.Tail1 = angles(sin(t * 3) * 0.06, sin(t * 2.4) * 0.15 * rest + sin(p * 0.5) * 0.2 * w, 0)
	pose.Tail2 = angles(sin(t * 3 - 0.7) * 0.08, sin(t * 2.4 - 0.8) * 0.25 * rest + sin(p * 0.5 - 0.7) * 0.3 * w, 0)
end

function Species.StormOwl(pose, t, p, w) -- se dandine en battant un peu des ailes ; à l'arrêt, tourne la tête presque à l'envers ; les tourbillons tournent
	local rest = 1 - w
	local spin = pulse(t, 6.4, 2.6) * rest
	local flap = pulse(t, 3.1, 0.6) * (0.5 + 0.5 * sin(t * 20))
	pose.Body = at(0, abs(sin(p)) * 0.8 * w + sin(t * 2) * 0.08 * rest, 0, 0, sin(p) * 0.08 * w, sin(p) * 0.12 * w)
	pose.Head = angles(sin(t * 2 - 0.4) * 0.03 * rest + sin(2 * p) * 0.05 * w, spin * 2.7 + look(t) * 0.3 * rest * (1 - spin), -sin(p) * 0.08 * w)
	pair(pose, "Wing", function(s: number): CFrame
		return angles(0, 0, s * (0.06 + flap * 0.45 + abs(sin(p)) * 0.18 * w))
	end)
	pair(pose, "Swirl", function(s: number): CFrame
		return angles(0, 0, s * t * 1.6)
	end)
	pair(pose, "Foot", function(s: number): CFrame
		return leg(p + (if s > 0 then 0 else pi), w, 0.4, 0.8)
	end)
	pose.Tail = angles(sin(t * 2.5) * 0.05, sin(p) * 0.2 * w + sin(t * 1.7) * 0.1 * rest, 0)
end

-- Zone 8 -----------------------------------------------------------------------------------------------------------

function Species.HourglassPenguin(pose, t, p, w) -- se dandine en battant des nageoires ; à l'arrêt, penche tout le corps comme un sablier qu'on retourne
	local rest = 1 - w
	local flip = pulse(t, 5.4, 2.2) * rest
	local side = sin((t % 5.4) / 2.2 * pi * 2) * flip -- un côté, puis l'autre
	pose.Body = at(0, abs(sin(p)) * 0.7 * w + sin(t * 2.4) * 0.08 * rest, 0, sin(2 * p) * 0.04 * w, sin(p) * 0.1 * w, sin(p) * 0.2 * w + side * 0.3)
	pose.Head = angles(sin(t * 2.4 - 0.5) * 0.04 * rest, look(t) * 0.35 * rest * (1 - flip), -sin(p) * 0.1 * w - side * 0.2)
	pair(pose, "Flipper", function(s: number): CFrame
		return angles(0, 0, s * (0.08 + abs(sin(p)) * 0.35 * w + flip * 0.4 + max(0, s * side) * 0.3))
	end)
	pair(pose, "Foot", function(s: number): CFrame
		return leg(p + (if s > 0 then 0 else pi), w, 0.3, 0.9)
	end)
end

function Species.TowerWalrus(pose, t, p, w) -- avance par poussées des nageoires, corps qui ondule ; à l'arrêt, souffle en levant la tête, la tourelle tremble
	local rest = 1 - w
	local push = sin(p)
	local puff = pulse(t, 4.8, 1.2) * rest
	local wob = puff * sin(t * 24)
	pose.Body = at(0, max(0, push) * 1.2 * w + sin(t * 1.8) * 0.1 * rest, -max(0, push) * 0.8 * w, push * 0.08 * w - puff * 0.04, 0, sin(p * 0.5) * 0.04 * w)
	pose.Head = angles(-push * 0.1 * w + puff * 0.3 + sin(t * 1.8 - 0.5) * 0.03 * rest, look(t) * 0.3 * rest * (1 - puff), wob * 0.03)
	pose.Tower = angles(sin(p - 0.8) * 0.08 * w + wob * 0.04 + sin(t * 1.3) * 0.015, 0, sin(p * 0.5 - 0.8) * 0.06 * w + wob * 0.05)
	pair(pose, "Flipper", function(s: number): CFrame
		return angles(-push * 0.55 * w, 0, s * (0.05 + max(0, -push) * 0.25 * w))
	end)
	pose.Tail = angles(-max(0, -push) * 0.4 * w + sin(t * 2.2) * 0.06 * rest, sin(t * 1.5) * 0.1 * rest, 0)
end

function Species.ClockErmine(pose, t, p, w) -- bonds souples ; à l'arrêt, se dresse sur ses pattes arrière, l'aiguille de la queue avance par crans
	local rest = 1 - w
	local air = max(0, sin(p))
	local stand = pulse(t, 7.2, 2.6) * rest
	local a = stand * 0.75 -- bascule autour des hanches (y -1, z 4 par rapport à la racine)
	local hip = CFrame.new(0, -1 - (-1 * cos(a) - 4 * sin(a)), 4 - (-1 * sin(a) + 4 * cos(a))) * angles(a, 0, 0)
	pose.Body = hip * at(0, air * 2.2 * w + sin(t * 2.8) * 0.08 * rest, 0, -cos(p) * 0.14 * w, 0, 0)
	pose.Neck = angles(-stand * 0.35 + air * 0.08 * w, look(t) * 0.25 * rest, 0)
	pose.Head = angles(-stand * 0.3 + sin(t * 2.8 - 0.5) * 0.03 * rest, look(t) * 0.3 * rest, look(t) * 0.1 * rest)
	pair(pose, "FrontLeg", function(_s: number): CFrame
		return angles(air * 0.6 * w - stand * 0.9, 0, 0)
	end)
	pair(pose, "BackLeg", function(_s: number): CFrame
		return angles(-air * 0.8 * w - a, 0, 0)
	end)
	for i = 1, 8 do
		pose[`Tail{i}`] = angles(sin(t * 2 - i * 0.6) * 0.04 + sin(2 * p - i * 0.5) * 0.05 * w - stand * 0.03, sin(t * 1.4 - i * 0.5) * 0.06 * rest + sin(p - i * 0.5) * 0.07 * w, 0)
	end
	local tick = t * 1.5
	local step = math.floor(tick) % 5 + clamp((tick % 1) * 6, 0, 1) -- un cran par tic ; retour au départ après cinq
	pose.Hand = angles(-step * 0.16, 0, 0)
end

-- Zone 9 -----------------------------------------------------------------------------------------------------------

function Species.CobbleTortoise(pose, t, p, w) -- avance lentement en se dandinant ; à l'arrêt, rentre la tête à moitié dans sa carapace, puis la ressort
	local rest = 1 - w
	local hide = pulse(t, 6, 2.4) * rest
	pose.Body = at(0, abs(sin(p)) * 0.5 * w + sin(t * 1.6) * 0.12 * rest, 0, 0, sin(p) * 0.06 * w, sin(p) * 0.08 * w)
	pose.Head = at(0, -hide * 1.2, hide * 3.2, sin(t * 1.6 - 0.5) * 0.03 * rest + hide * 0.1 - sin(2 * p) * 0.04 * w, look(t) * 0.3 * rest * (1 - hide), 0)
	pair(pose, "FrontLeg", function(s: number): CFrame
		return leg(p + (if s > 0 then 0 else pi), w, 0.35, 1.2)
	end)
	pair(pose, "BackLeg", function(s: number): CFrame
		return leg(p + (if s > 0 then pi else 0), w, 0.35, 1.2)
	end)
	pose.Tail = angles(0, sin(t * 2) * 0.15 * rest + sin(p) * 0.25 * w, 0)
end

function Species.TilePangolin(pose, t, p, w) -- trotte et, par moments, se roule à moitié en boule ; à l'arrêt, se dresse sur ses pattes arrière et renifle
	local rest = 1 - w
	local stand = pulse(t, 6.8, 2.8) * rest
	local curl = pulse(t, 5, 1.2) * w
	local a = stand * 0.6 -- bascule autour des hanches (y -4,2, z 9,45 par rapport à la racine)
	local hip = CFrame.new(0, -4.2 - (-4.2 * cos(a) - 9.45 * sin(a)), 9.45 - (-4.2 * sin(a) + 9.45 * cos(a))) * angles(a, 0, 0)
	pose.Body = hip * at(0, abs(sin(p)) * 0.8 * w + sin(t * 2.2) * 0.1 * rest, 0, sin(2 * p) * 0.04 * w + curl * 0.08, 0, sin(p) * 0.05 * w)
	local sniff = stand * max(0, sin(t * 14)) * 0.08
	pose.Head = angles(-stand * 0.3 + sniff + sin(t * 2.2 - 0.5) * 0.03 * rest - sin(2 * p) * 0.05 * w - curl * 0.45, look(t) * 0.3 * rest, look(t) * 0.08 * rest)
	pair(pose, "FrontLeg", function(s: number): CFrame
		return leg(p + (if s > 0 then 0 else pi), w, 0.45, 1) * angles(-stand * 0.9, 0, 0)
	end)
	pair(pose, "BackLeg", function(s: number): CFrame
		return leg(p + (if s > 0 then pi else 0), w, 0.45, 1) * angles(-a, 0, 0)
	end)
	for i = 1, 5 do
		pose[`Tail{i}`] = angles(curl * 0.25 + sin(t * 1.8 - i * 0.6) * 0.04 * rest + sin(2 * p - i * 0.5) * 0.05 * w, sin(p - i * 0.5) * 0.12 * w + sin(t * 1.3 - i * 0.5) * 0.06 * rest, 0)
	end
end

function Species.RingChameleon(pose, t, p, w) -- avance par à-coups prudents ; à l'arrêt, chaque œil-tourelle tourne de son côté, la queue se déroule puis s'enroule
	local rest = 1 - w
	local jerk = p - sin(2 * p) * 0.45 -- pas saccadés
	local unroll = pulse(t, 7.5, 3) * rest
	pose.Body = at(0, sin(t * 1.7) * 0.1 * rest, sin(t * 0.8) * 0.4 * rest, 0, 0, sin(jerk) * 0.07 * w)
	pose.Head = angles(sin(t * 1.7 - 0.5) * 0.03 * rest, look(t) * 0.15 * rest, 0)
	pose.Crest = angles(0, 0, sin(t * 1.3) * 0.03 * rest + sin(jerk) * 0.05 * w)
	pair(pose, "Eye", function(s: number): CFrame
		return angles(sin(t * 1.9 + s * 2.1) * 0.2 * rest, sin(t * 1.1 + s * 1.7) * 0.6 * rest + 0.15 * s * w, 0)
	end)
	pair(pose, "FrontLeg", function(s: number): CFrame
		return leg(jerk + (if s > 0 then 0 else pi), w, 0.4, 1)
	end)
	pair(pose, "BackLeg", function(s: number): CFrame
		return leg(jerk + (if s > 0 then pi else 0), w, 0.4, 1)
	end)
	for i = 1, 10 do
		local u = if i > 1 then 1 else 0
		pose[`Tail{i}`] = angles(-unroll * 0.3 * u + sin(t * 1.2 - i * 0.4) * 0.03 * rest, sin(jerk - i * 0.4) * 0.05 * w, 0)
	end
end

-- Zone 10 ----------------------------------------------------------------------------------------------------------

function Species.BromeliadCapybara(pose, t, p, w) -- trottine en se dandinant ; à l'arrêt, mâchonne, la broméliade se balance et la grenouille fait un bond
	local rest = 1 - w
	local chew = sin(t * 7) * rest
	local hop = pulse(t, 5.2, 0.7)
	pose.Body = at(0, abs(sin(p)) * 0.6 * w + sin(t * 1.8) * 0.1 * rest, 0, sin(2 * p) * 0.04 * w, sin(p) * 0.06 * w, sin(p) * 0.1 * w)
	pose.Head = angles(sin(t * 1.8 - 0.5) * 0.03 * rest + chew * 0.025 - sin(2 * p) * 0.05 * w, look(t) * 0.25 * rest, sin(p) * 0.05 * w)
	pair(pose, "FrontLeg", function(s: number): CFrame
		return leg(p + (if s > 0 then 0 else pi), w, 0.4, 1)
	end)
	pair(pose, "BackLeg", function(s: number): CFrame
		return leg(p + (if s > 0 then pi else 0), w, 0.4, 1)
	end)
	pose.Plant = angles(sin(t * 1.5) * 0.03 + sin(2 * p - 1) * 0.06 * w, 0, sin(t * 1.2) * 0.04 + sin(p - 0.8) * 0.08 * w)
	pose.Frog = at(0, hop * 2.5, 0, -hop * 0.3, 0, 0)
end

function Species.JadeToucan(pose, t, p, w) -- avance à petits bonds pieds joints ; à l'arrêt, penche la tête d'un côté puis de l'autre et lance son bec en l'air
	local rest = 1 - w
	local air = max(0, sin(p))
	local toss = pulse(t, 4.4, 0.8) * rest
	pose.Body = at(0, air * 2.4 * w + sin(t * 2.4) * 0.08 * rest, 0, -cos(p) * 0.1 * w * (if sin(p) > 0 then 1 else 0.3), 0, 0)
	pose.Head = angles(toss * 0.6 + sin(t * 2.4 - 0.5) * 0.03 * rest + air * 0.1 * w, look(t) * 0.4 * rest * (1 - toss), look(t) * 0.25 * rest * (1 - toss))
	pose.Beak = angles(toss * 0.15, 0, 0)
	pair(pose, "Leg", function(_s: number): CFrame
		return angles(-air * 0.4 * w, 0, 0)
	end)
	pair(pose, "Wing", function(s: number): CFrame
		return angles(0, 0, s * (0.05 + air * 0.5 * w + toss * 0.2))
	end)
	pose.Tail = angles(-air * 0.3 * w + sin(t * 3) * 0.06 * rest, sin(t * 1.7) * 0.1 * rest, 0)
end

local TRUNK = { "Trunk", "Trunk2", "Trunk3", "Trunk4", "TrunkTip" }
function Species.MaskTapir(pose, t, p, w) -- trotte d'un pas mesuré ; à l'arrêt, la trompe renifle à gauche et à droite puis s'enroule, la crête de fougères frémit
	local rest = 1 - w
	local sniff = look(t) * rest
	local curl = pulse(t, 6, 2) * rest
	pose.Body = at(0, abs(sin(p)) * 0.5 * w + sin(t * 1.6) * 0.1 * rest, 0, sin(2 * p) * 0.03 * w, 0, sin(p) * 0.05 * w)
	pose.Head = angles(sin(t * 1.6 - 0.5) * 0.03 * rest - sin(2 * p) * 0.04 * w, sniff * 0.2, 0)
	for i, name in TRUNK do
		pose[name] = angles(curl * 0.35 * i / #TRUNK - sin(2 * p - i * 0.5) * 0.06 * w + sin(t * 3 - i * 0.6) * 0.05 * rest, sniff * 0.12 + sin(t * 2.2 - i * 0.5) * 0.06 * rest + sin(p - i * 0.4) * 0.08 * w, 0)
	end
	pair(pose, "FrontLeg", function(s: number): CFrame
		return leg(p + (if s > 0 then 0 else pi), w, 0.4, 1)
	end)
	pair(pose, "BackLeg", function(s: number): CFrame
		return leg(p + (if s > 0 then pi else 0), w, 0.4, 1)
	end)
	pose.Crest = angles(sin(t * 2.6) * 0.05 + sin(2 * p) * 0.06 * w, 0, sin(t * 2.1) * 0.05)
	pose.Tail = angles(0, sin(t * 4) * 0.2 * rest + sin(p) * 0.2 * w, 0)
end

return CreatureMotion
