--!strict
-- Voie céleste (IMP-180, idée I-009). Partagé client / serveur, sans état : tout est déduit de la graine.
--
-- Une fois par zone au plus, un tremplin flotte au-dessus d'une voie : il faut sauter dedans pour être propulsé
-- sur des îlots à 5 voies, à Height studs du sol, aux couleurs et avec les obstacles de la zone. Les voies sont souvent
-- séparées : il faut changer de voie, sauter les trous et bondir d'une voie à l'autre. Un chemin faisable existe toujours.
-- Les distances sont en studs depuis la ligne de départ, comme Fork.

local RunService = game:GetService("RunService")

local CreatureConfig = require(script.Parent.Parent.Creatures.CreatureConfig)
local BiomeManager = require(script.Parent.BiomeManager)
local CollisionConfig = require(script.Parent.CollisionConfig)
local Difficulty = require(script.Parent.Difficulty)
local Fork = require(script.Parent.Fork)
local ObstacleGenerator = require(script.Parent.ObstacleGenerator)
local RunConfig = require(script.Parent.RunConfig)
local RunRules = require(script.Parent.RunRules)

export type Spring = { At: number, Lane: number } -- tremplin
export type Row = { From: number, To: number, Main: number, Lanes: { [number]: boolean } } -- Main : voie du chemin faisable
export type Obstacle = { Type: string, Lane: number, At: number }
export type Path = {
	Zone: number,
	BiomeId: string,
	Spring: Spring,
	Deck: number, -- début du parcours en hauteur
	DeckEnd: number, -- début de la descente
	End: number, -- retour au sol
	Rows: { Row },
	Obstacles: { Obstacle },
	Boxes: { any }, -- leurs collisions, comme SegmentManager.ActiveObstacle
}

local SkyPath = {}

SkyPath.Chance = CreatureConfig.SkyPathChance -- par zone (une au plus)
SkyPath.FirstZone = 5 -- avec les Célestes (décision du propriétaire du 2026-12-12 ; zone 2 avant)
SkyPath.Height = 24 -- îlots de 11 studs d'épaisseur : au-dessus du joueur qui saute en bas
SkyPath.GlideTime = 2.2 -- s de course : descente planée à la fin
SkyPath.CourseLength = RunConfig.StudsPerMeter * 250
SkyPath.SpringHeight = 8 -- studs : au-dessus de la tête, il faut sauter
SkyPath.SpringVelocity = 65 -- monte d'environ 28 studs
SkyPath.LandingTime = 2.2 -- s de course : du tremplin au début du parcours
SkyPath.RiseTime = 0.45 -- s de course : la propulsion dépasse la hauteur des îlots
-- Difficulté : celle de la piste risquée des bifurcations de la zone (propriétaire, 2026-12-11). Mouvements par seconde qu'elle
-- demande, zones 1 à 10, mesurés sur 200 parcours (ObstacleGenerator.effort) ; la dernière valeur sert aux zones suivantes.
SkyPath.Pace = { 1.63, 1.63, 1.55, 1.33, 1.3, 1.14, 1.26, 1.36, 1.28, 1.26 }
SkyPath.RowMoves = 1.14 -- mouvements par dalle : une dalle dure RowMoves / Pace secondes de course
SkyPath.GapTime = 0.35 -- s de course par trou (un saut dure 0,8 s)

local EDGE = 2.5 -- studs de tolérance au bord d'une dalle
local SIDE = RunConfig.LaneWidth / 2 + 1 -- idem sur les côtés
local SPRING_REACH = 8 -- studs avant et après le tremplin
local SPRING_MIN_Y = 2 -- hauteur de saut pour le toucher

-- Distance dans le voisinage d'une bifurcation ?
local function nearFork(from: number, to: number): boolean
	for d = from, to, RunConfig.BendStrip do
		if Fork.zoneAt(d) then
			return true
		end
	end
	return false
end

-- Aucun obstacle sur cette voie entre `from` et `to`.
local function laneClear(seed: number, rules: RunRules.Rules, lane: number, from: number, to: number): boolean
	local L = RunConfig.segmentLength()
	for index = from // L, to // L do
		for _, o in ObstacleGenerator.planSegment(seed, index, rules).Obstacles do
			if lane >= o.LaneFrom and lane <= o.LaneTo then
				local at = index * L + o.Offset
				if at < to and at + o.Depth + (o.RollShift or 0) > from then
					return false
				end
			end
		end
	end
	return true
end

-- Tremplin à `at`, sur une voie dégagée, ou nil.
local function findSpring(seed: number, rules: RunRules.Rules, rng: Random, at: number): Spring?
	local lanes = {}
	for lane = 1, RunConfig.LaneCount do
		lanes[lane] = lane
	end
	rng:Shuffle(lanes)
	for _, lane in lanes do
		if laneClear(seed, rules, lane, at - 30, at + 15) then
			return { At = at, Lane = lane }
		end
	end
	return nil
end

-- Obstacles fixes d'une voie du biome, pour un code (« J » à sauter, « S » à glisser, « W » à contourner).
local function typesOf(def: any, code: string, kind: string): { string }
	local list = {}
	for _, name in def.CodeTypes[code] or {} do
		local t = def.ObstacleTypes[name]
		if t.Kind == kind and t.Depth <= 8 and not (t.RollShift or t.Erupt or t.Fall or t.Emerge) and CollisionConfig.categoryOf(def.Id, name) == "Physical" then
			table.insert(list, name)
		end
	end
	return list
end

-- Dalles et obstacles entre `from` et `to`. `m` est la voie du chemin faisable. Trois façons d'avancer :
--   * trou à sauter (parfois en changeant de voie en l'air) ;
--   * voie qui s'arrête : passer sur la voisine, ou bondir au-dessus d'un vide jusqu'à la voie d'à côté ;
--   * voie droite, souvent barrée par un obstacle de la zone.
-- Jamais deux sauts sur des dalles qui se suivent (délai du saut : 1 s).
local function build(rng: Random, def: any, speed: number, pace: number, from: number, to: number): ({ Row }, { Obstacle }, { any })
	local rows: { Row }, obstacles: { Obstacle }, boxes: { any } = {}, {}, {}
	local length, gap = speed * SkyPath.RowMoves / pace, speed * SkyPath.GapTime
	local kinds = { { typesOf(def, "J", "Low"), "J" }, { typesOf(def, "S", "High"), "S" } }
	local walls = typesOf(def, "W", "Wall")
	local m = (RunConfig.LaneCount + 1) // 2
	local function lanesAt(distance: number): { number }
		local list = {}
		for _, lane in { m - distance, m + distance } do
			if lane >= 1 and lane <= RunConfig.LaneCount then
				table.insert(list, lane)
			end
		end
		return list
	end
	local function near(distance: number): number
		local list = lanesAt(distance)
		return list[rng:NextInteger(1, #list)]
	end
	local function obstacle(list: { string }, lane: number, at: number): boolean
		if #list == 0 then
			return false
		end
		local name = list[rng:NextInteger(1, #list)]
		local t = def.ObstacleTypes[name]
		local x, half = RunConfig.laneX(lane), RunConfig.LaneWidth / 2 - 0.5
		local front = RunConfig.StartLineZ - at
		table.insert(obstacles, { Type = name, Lane = lane, At = at })
		table.insert(boxes, { Kind = t.Kind, Category = "Physical", MinX = x - half, MaxX = x + half, FrontZ = front, BackZ = front - t.Depth, Height = t.Height, Bottom = t.Bottom })
		return true
	end
	local at, sinceJump = from, 2
	while at + length + gap <= to do
		local lanes: { [number]: boolean }
		local roll = rng:NextNumber()
		local canJump = sinceJump >= 2
		sinceJump += 1
		if canJump and roll < 0.4 then
			at += gap
			if rng:NextNumber() < 0.6 then
				m = near(if rng:NextNumber() < 0.4 then 2 else 1)
			end
			lanes = { [m] = true }
			sinceJump = 0
		elseif canJump and roll < 0.6 then
			local target = near(2) -- bond : la voie du milieu manque
			lanes = { [m] = true, [target] = true }
			m = target
			sinceJump = 0
		elseif roll < 0.85 then
			local target = near(1)
			lanes = { [m] = true, [target] = true }
			if rng:NextNumber() < 0.6 then
				obstacle(walls, m, at + length * 0.6)
			end
			m = target
		else
			lanes = { [m] = true }
			if canJump and obstacle(kinds[rng:NextInteger(1, #kinds)][1], m, at + length * 0.5) then
				sinceJump = 0
			end
		end
		-- Voie de plus, sans issue, toujours séparée : elle attire le joueur inattentif.
		if rng:NextNumber() < 0.45 then
			local decoy = rng:NextInteger(1, RunConfig.LaneCount)
			if not lanes[decoy] and not lanes[decoy - 1] and not lanes[decoy + 1] then
				lanes[decoy] = true
			end
		end
		table.insert(rows, { From = at, To = at + length, Main = m, Lanes = lanes })
		at += length
	end
	return rows, obstacles, boxes
end

-- Îlot à 5 voies.
local function fullRow(from: number, to: number): Row
	local lanes = {}
	for lane = 1, RunConfig.LaneCount do
		lanes[lane] = true
	end
	return { From = from, To = to, Main = (RunConfig.LaneCount + 1) // 2, Lanes = lanes }
end

-- Voie céleste de la zone qui va de `start` à `finish` (mètres), ou nil si aucune place ne convient.
local function findPath(seed: number, rules: RunRules.Rules, rng: Random, zone: number, start: number, finish: number): Path?
	local spm = RunConfig.StudsPerMeter
	local speed = Difficulty.speedAt((start + finish) / 2)
	local landing = speed * SkyPath.LandingTime
	local rest = speed * 1.5 -- îlot de fin
	local glide = speed * SkyPath.GlideTime
	local total = landing + SkyPath.CourseLength + rest + glide
	local a = start * spm + RunConfig.CheckpointClear + 150
	local b = finish * spm - total - 200
	for _ = 1, if b > a then 60 else 0 do
		local at = math.floor(rng:NextNumber(a, b))
		local spring = if nearFork(at - 100, at + total + 100) then nil else findSpring(seed, rules, rng, at)
		if spring then
			local def = BiomeManager.getInfo(at / spm).Def
			local course = at + landing
			local rows = { fullRow(at + SkyPath.RiseTime * speed, course) } -- après la propulsion
			local middle, obstacles, boxes = build(rng, def, speed, SkyPath.Pace[math.min(zone, #SkyPath.Pace)], course, course + SkyPath.CourseLength)
			table.move(middle, 1, #middle, #rows + 1, rows)
			local last = rows[#rows].To
			table.insert(rows, fullRow(last, last + rest))
			return {
				Zone = zone,
				BiomeId = def.Id,
				Spring = spring,
				Deck = course,
				DeckEnd = last + rest,
				End = last + rest + glide,
				Rows = rows,
				Obstacles = obstacles,
				Boxes = boxes,
			}
		end
	end
	return nil
end

-- Voies célestes de cette course, dans l'ordre du parcours : une par zone au plus.
function SkyPath.forRun(seed: number, runRules: RunRules.Rules?): { Path }
	local rules = runRules or RunRules.Normal
	local test = RunService:IsStudio() and workspace:GetAttribute("TestSkyPath") == true -- banc de test : toujours en zone 1
	local paths: { Path } = {}
	local meters = 0
	for zone = 1, Difficulty.ZoneCount do
		local _, start, finish = Difficulty.zoneAt(meters)
		meters = finish
		local rng = Random.new((seed * 37 + zone * 7907) % 2147483647)
		if (test and zone == 1) or (rng:NextNumber() < SkyPath.Chance and zone >= SkyPath.FirstZone) then
			local path = findPath(seed, rules, rng, zone, start, finish)
			if path then
				table.insert(paths, path)
			end
		end
	end
	return paths
end

-- Hauteur du parcours au-dessus du sol : constante, puis descente planée, douce au début et à la fin.
function SkyPath.heightAt(path: Path, dist: number): number
	local u = math.clamp((path.End - dist) / (path.End - path.DeckEnd), 0, 1)
	return SkyPath.Height * u * u * (3 - 2 * u)
end

-- Tremplin touché par un joueur à cette place ? Il faut être en l'air.
function SkyPath.onSpring(path: Path, dist: number, x: number, y: number): boolean
	local spring = path.Spring
	return y >= SPRING_MIN_Y and math.abs(dist - spring.At) <= SPRING_REACH and math.abs(x - RunConfig.laneX(spring.Lane)) < RunConfig.LaneWidth * 0.55
end

-- Créature garantie au bout du parcours. Elle a un numéro de segment à elle, au-delà de toute course.
SkyPath.RewardSegment = 9000
SkyPath.RewardReach = RunConfig.trackHalfWidth() -- capturée sur toute la largeur de l'îlot de fin

function SkyPath.rewardSegment(path: Path): number
	return SkyPath.RewardSegment + path.Zone
end

function SkyPath.rewardAt(path: Path): number
	return path.DeckEnd - 12
end

-- Y a-t-il une dalle sous les pieds du joueur ? (Toujours, pendant la descente planée.)
function SkyPath.supports(path: Path, dist: number, x: number): boolean
	if dist > path.DeckEnd - EDGE then
		return true
	end
	for _, row in path.Rows do
		if dist >= row.From - EDGE and dist <= row.To + EDGE then
			for lane in row.Lanes do
				if math.abs(x - RunConfig.laneX(lane)) <= SIDE then
					return true
				end
			end
		end
	end
	return false
end

-- Repris par le portail trou noir (BlackHole, IMP-195) : même placement, loin des bifurcations, sur une voie dégagée.
SkyPath.nearFork = nearFork
SkyPath.findLane = findSpring

return SkyPath
