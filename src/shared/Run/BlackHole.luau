--!strict
-- Portail trou noir (IMP-195, décisions du propriétaire du 2026-12-11). Partagé client / serveur, sans état : tout est
-- déduit de la graine, comme la voie céleste (SkyPath).
--
-- Dans les zones qui ont une créature Secrète, une chance sur 25 par zone : un portail violet et rose flotte sur une voie.
-- Le joueur qui y entre passe dans l'hyperespace (Hyperspace, côté client) : il plane sur 5 voies × 3 hauteurs et esquive
-- les débris qui foncent vers lui (saut = monter, glissade = descendre). Il encaisse Lives - 1 touches ; à la dernière, il
-- perd la caisse. Sinon, au bout de DodgeTime, il attrape la caisse cosmique (CatchTime), qui contient la Secrète de la zone.
-- Dans les deux cas, il retombe du ciel dans la course, au même endroit : la course est en pause pendant l'hyperespace.
-- Distances en studs depuis la ligne de départ.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local Difficulty = require(script.Parent.Difficulty)
local RunConfig = require(script.Parent.RunConfig)
local RunRules = require(script.Parent.RunRules)
local SkyPath = require(script.Parent.SkyPath)

export type Portal = { Index: number, Zone: number, At: number, Lane: number }

local BlackHole = {}

BlackHole.Chance = CreatureConfig.PortalChance -- par zone qui a une Secrète
BlackHole.Size = 14 -- studs : diamètre du portail
BlackHole.Reach = 5 -- studs dans l'axe : entrée dans le portail
BlackHole.MaxHeight = 8 -- studs : au-dessus, le joueur passe par-dessus
BlackHole.Lives = 3
BlackHole.Levels = 3 -- hauteurs de l'hyperespace
BlackHole.DodgeTime = 22 -- s d'esquive
BlackHole.CatchTime = 3.4 -- s : la caisse arrive, le joueur l'attrape, se débat et la lève
BlackHole.FallHeight = 70 -- studs : retour dans la course en tombant du ciel
BlackHole.LandProtection = 2.6 -- s sans choc après la sortie (chute comprise)

-- Créature Secrète propre à la zone `zone`, ou nil.
function BlackHole.secretOf(zone: number): string?
	for id, def in CreatureConfig.Species do
		if def.Rarity == "Secret" and def.Zone == zone then
			return id
		end
	end
	return nil
end

local function testing(): boolean
	return RunService:IsStudio() and workspace:GetAttribute("TestPortal") == true -- banc de test : toujours en zone 1
end

-- Zone dont la Secrète est tirée pour un portail de la zone `zone` (banc de test : la première Secrète, en zone 1).
function BlackHole.rewardZone(zone: number): number?
	if BlackHole.secretOf(zone) then
		return zone
	elseif testing() then
		for _, def in CreatureConfig.Species do
			if def.Rarity == "Secret" then
				return def.Zone
			end
		end
	end
	return nil
end

-- Portails de la course, dans l'ordre du parcours : un par zone au plus, jamais près d'une bifurcation, d'un checkpoint
-- ou d'une voie céleste (`skyPaths` : SkyPath.forRun de la même course).
function BlackHole.forRun(seed: number, runRules: RunRules.Rules?, skyPaths: { SkyPath.Path }): { Portal }
	local rules = runRules or RunRules.Normal
	local test = testing()
	local spm = RunConfig.StudsPerMeter
	local portals: { Portal } = {}
	local meters = 0
	for zone = 1, Difficulty.ZoneCount do
		local _, start, finish = Difficulty.zoneAt(meters)
		meters = finish
		local rng = Random.new((seed * 53 + zone * 104729) % 2147483647)
		if (test and zone == 1) or (BlackHole.secretOf(zone) and rng:NextNumber() < BlackHole.Chance) then
			local a = start * spm + RunConfig.CheckpointClear + 150
			local b = finish * spm - 400
			for _ = 1, if b > a then 60 else 0 do
				local at = math.floor(rng:NextNumber(a, b))
				local clear = not SkyPath.nearFork(at - 150, at + 150)
				for _, path in skyPaths do
					if at > path.Spring.At - 300 and at < path.End + 300 then
						clear = false
					end
				end
				local spot = if clear then SkyPath.findLane(seed, rules, rng, at) else nil
				if spot then
					table.insert(portals, { Index = #portals + 1, Zone = zone, At = at, Lane = spot.Lane })
					break
				end
			end
		end
	end
	return portals
end

-- Le joueur entre-t-il dans le portail à cette place ? Sur sa voie, au sol ou en petit saut.
function BlackHole.touches(portal: Portal, dist: number, x: number, y: number): boolean
	return y < BlackHole.MaxHeight and math.abs(dist - portal.At) <= BlackHole.Reach and math.abs(x - RunConfig.laneX(portal.Lane)) < RunConfig.LaneWidth * 0.6
end

return BlackHole
