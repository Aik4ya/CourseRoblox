--!strict
-- Mouvements calculés des créatures (IMP-119), partagés par famille. Pas encore utilisé en jeu.
-- Les os sont cherchés par nom : une même famille sert à toutes les espèces qui ont ces os.

local CreatureMotion = {}

local sin, abs, max = math.sin, math.abs, math.max
local angles = CFrame.Angles

export type Pose = { [string]: CFrame }

-- Petite impulsion régulière (clignement, frisson d'oreille) : 0, puis une bosse de `width` secondes.
local function pulse(time: number, period: number, width: number): number
	local t = time % period
	return if t < width then sin(t / width * math.pi) else 0
end

-- Quadrupède simple. `walk` : 0 à l'arrêt, 1 en marche. Trot bondissant ; oreilles et queue suivent avec retard.
function CreatureMotion.quadruped(time: number, walk: number): Pose
	local p = time * 11
	local rest = 1 - walk
	local breath = sin(time * 2.6)
	local hop = abs(sin(p))
	local twitch = pulse(time + 1.3, 3.1, 0.22) * rest
	local look = math.clamp(sin(time * 0.9) * 2.5, -1, 1) * rest
	local pose: Pose = {
		Body = CFrame.new(0, hop * 0.5 * walk, 0) * angles(sin(2 * p + 0.6) * 0.07 * walk, 0, sin(p) * 0.05 * walk),
		Head = angles(breath * 0.03 * rest - sin(2 * p) * 0.08 * walk, look * 0.35, look * 0.14 + sin(p - 0.5) * 0.06 * walk),
		Tail = angles(0.1 * walk + sin(2 * p - 1) * 0.12 * walk, sin(time * 5) * 0.22 * rest + sin(p - 0.8) * 0.3 * walk, 0),
	}
	for side, s in { Left = -1, Right = 1 } do
		local flop = sin(2 * p - 1.2) * 0.16 * walk + breath * 0.03 * rest
		pose[`{side}Ear`] = angles(flop, 0, -s * (0.08 * walk + abs(flop) * 0.4) + (if s > 0 then twitch * 0.35 else 0))
		pose[`{side}FrontLeg`] = angles(sin(p) * s * 0.75 * walk, 0, 0) + Vector3.yAxis * (max(0, math.cos(p) * s) * 0.12 - hop * 0.2) * walk
		pose[`{side}BackLeg`] = angles(-sin(p) * s * 0.75 * walk, 0, 0) + Vector3.yAxis * (max(0, -math.cos(p) * s) * 0.12 - hop * 0.2) * walk
	end
	return pose
end

-- Détails du Draconflagre, en plus de ses clips. `power` : 0 au repos, 1 pendant le rugissement.
function CreatureMotion.forgeDragon(time: number, power: number): Pose
	local pose: Pose = {}
	for side, s in { Left = -1, Right = 1 } do
		for i = 1, 5 do
			local wave = sin(time * 2.4 - i * 0.7 + s)
			pose[`{side}Lava{i}`] = angles(wave * (0.05 + power * 0.12), 0, 0)
			local fall = (time * (0.5 + power) + i * 0.37 + s * 0.2) % 1 -- goutte qui s'étire puis remonte
			pose[`{side}LavaDrop{i}`] = CFrame.new(0, -fall * fall * 0.8, 0)
		end
		for i = 1, 3 do
			local a = time * (1.6 + power * 2) + i * 2.1 + s
			pose[`{side}Bomb{i}`] = angles(a, a * 0.7, 0) + Vector3.new(s * power, sin(a) * 0.25 + power * 1.2, 0)
		end
		pose[`{side}Splash`] = CFrame.new(0, abs(sin(time * 3 + s)) * (0.15 + power * 0.5), 0)
	end
	pose.Eruption1 = CFrame.new(0, sin(time * 5) * 0.12 + power * 0.5, 0) * angles(0, time * 0.8, 0)
	pose.Eruption2 = CFrame.new(0, sin(time * 5 - 1) * 0.15 + power * 0.7, 0)
	for i = 1, 4 do
		pose[`Smoke{i}`] = CFrame.new(sin(time * 0.8 + i * 1.7) * 0.2, sin(time * 1.1 + i) * 0.2 + power * 0.5, 0)
	end
	for i = 1, 4 do
		pose[`Crystal{i}`] = angles(0, 0, sin(time * 30 + i) * 0.03 * power)
	end
	return pose
end

return CreatureMotion
