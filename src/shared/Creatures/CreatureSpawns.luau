--!strict
-- Rythme des rencontres avec les créatures (IMP-050). Partagé, déterministe : déduit de la graine.
-- Donne pour chaque rencontre la distance visée (studs depuis la ligne) ; CoinGenerator choisit la place
-- exacte (atteignable) dans le segment, et le serveur tire l'espèce et la taille.
-- S'y ajoute une créature garantie par bifurcation, sur la piste risquée seulement (IMP-078).

local CreatureConfig = require(script.Parent.CreatureConfig)
local Difficulty = require(script.Parent.Parent.Run.Difficulty)
local Fork = require(script.Parent.Parent.Run.Fork)
local RunConfig = require(script.Parent.Parent.Run.RunConfig)
local RunRules = require(script.Parent.Parent.Run.RunRules)

local CreatureSpawns = {}

export type Encounter = { At: number, Segment: number, Zone: number, Risky: boolean? } -- Risky : piste risquée seulement
export type Schedule = { List: { Encounter }, BySegment: { [number]: Encounter } }

-- Rien ne peut être posé sur les diagonales d'une bifurcation ni juste après un checkpoint : la rencontre
-- est décalée au bord le plus proche (en gardant, si possible, 17 à 27 s depuis la précédente).
local EDGE = 35 -- studs
local function adjust(at: number, previous: number?): number
	local from, to: number?
	local zone = Fork.zoneAt(at)
	if zone then
		local ramp = zone.Def.Ramp
		if at < zone.Start + ramp + EDGE then
			from, to = zone.Start - EDGE, zone.Start + ramp + EDGE
		elseif at > zone.End - ramp - EDGE then
			from, to = zone.End - ramp - EDGE, zone.End + EDGE
		end
	end
	local _, start = Difficulty.zoneAt(at / RunConfig.StudsPerMeter)
	local clear = start * RunConfig.StudsPerMeter + RunConfig.CheckpointClear + 10
	if start > 0 and at < clear then
		from, to = start * RunConfig.StudsPerMeter - EDGE, clear
	end
	if not from or not to then
		return at
	end
	if previous then
		local a, b = Difficulty.timeToReach(from) - previous, Difficulty.timeToReach(to) - previous
		if a < 17 then
			return to
		elseif b > 27 then
			return from
		end
	end
	return if at - from < to - at then from else to
end

-- Bifurcations du parcours, calculées une fois.
local forks: { Fork.Zone }? = nil
local function allForks(): { Fork.Zone }
	local list = forks
	if not list then
		list = {}
		for index = 0, Difficulty.ZoneCount * Difficulty.DefaultZoneMeters // RunConfig.SegmentLengthMeters do
			local zone = Fork.zoneForSegment(index)
			if zone and list[#list] ~= zone then
				table.insert(list, zone)
			end
		end
		forks = list
	end
	return list
end

-- Créature garantie de chaque piste risquée : au milieu de la plus longue portion parallèle comprise dans un segment
-- sans rencontre normale (une seule rencontre par segment).
local function addRisky(schedule: Schedule)
	local L = RunConfig.segmentLength()
	for _, fork in allForks() do
		local from, to = fork.Start + fork.Def.Ramp, fork.End - fork.Def.Ramp
		local best, at = 0, 0
		for segment = from // L, to // L do
			local a, b = math.max(from, segment * L), math.min(to, (segment + 1) * L)
			if b - a > best and not schedule.BySegment[segment] then
				best, at = b - a, (a + b) / 2
			end
		end
		if best > 0 then
			local encounter: Encounter = { At = at, Segment = at // L, Zone = (Difficulty.zoneAt(at / RunConfig.StudsPerMeter)), Risky = true }
			table.insert(schedule.List, encounter)
			schedule.BySegment[encounter.Segment] = encounter
		end
	end
	table.sort(schedule.List, function(a, b)
		return a.At < b.At
	end)
end

local CACHE_SIZE = 32
local cache: { [string]: Schedule } = {}
local order: { string } = {}

function CreatureSpawns.schedule(seed: number, runRules: RunRules.Rules?): Schedule
	local rules = runRules or RunRules.Normal
	local key = seed .. rules.Id
	local known = cache[key]
	if known then
		return known
	end
	local pace = rules.Encounters
	local first, last = pace.Start or CreatureConfig.IntervalStart, pace.End or CreatureConfig.IntervalEnd
	local jitter = pace.Jitter or CreatureConfig.IntervalJitter
	local rng = Random.new((seed * 31 + 17) % 2147483647)
	local schedule: Schedule = { List = {}, BySegment = {} }
	local L = RunConfig.segmentLength()
	local t = rng:NextNumber(CreatureConfig.FirstEncounter[1], CreatureConfig.FirstEncounter[2])
	local previous: number? = nil
	for _ = 1, pace.Max or CreatureConfig.MaxEncounters do
		local at = adjust(Difficulty.distanceAfter(t), previous)
		t = Difficulty.timeToReach(at)
		previous = t
		local meters = at / RunConfig.StudsPerMeter
		local zone, start, finish = Difficulty.zoneAt(meters)
		local encounter: Encounter = { At = at, Segment = math.floor(at / L), Zone = zone }
		table.insert(schedule.List, encounter)
		schedule.BySegment[encounter.Segment] = encounter
		local u = (meters - start) / (finish - start)
		t += first + (last - first) * u
		t += rng:NextNumber(-jitter, jitter)
	end
	addRisky(schedule)
	cache[key] = schedule
	table.insert(order, key)
	if #order > CACHE_SIZE then
		cache[table.remove(order, 1) :: string] = nil
	end
	return schedule
end

return CreatureSpawns
