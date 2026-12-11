--!strict
-- Progression de la difficulté sur ~20 zones (IMP-019). Partagé client / serveur, sans état.
-- Validé par le propriétaire le 2026-12-06.
--
-- Une zone = un biome (1 000 m). La difficulté est un « niveau » continu ℓ : zone - 1 + ZoneShift +
-- avancement dans la zone (0 → 1), avec un léger creux au début de chaque nouvelle zone (découverte de ses
-- obstacles). Il pilote :
--   * la part des configurations de niveau 1 à 5 (Weights) ;
--   * l'écart entre deux configurations, en SECONDES (densité) ;
--   * la fréquence des segments calmes (jamais supprimés sur le parcours normal).
-- Le chemin risqué d'une bifurcation joue avec ℓ + RiskyBonus (≈ 10 zones plus loin), sans segment
-- calme, à la même vitesse, et garde la plus exigeante de RiskyDraws versions.
--
-- Vitesse : Speed en zone 1, puis + SpeedPerZone à chaque checkpoint (fin de zone) jusqu'à MaxSpeed en zone 20,
-- fondue sur les deux segments de transition (aucun à-coup). Pour garder les temps de réaction, la géométrie des
-- configurations (écarts entre rangées) est étirée du rapport vitesse / Speed : les règles d'équité
-- (en secondes) sont donc respectées à toute vitesse. La vitesse rend le jeu plus exigeant parce que
-- les obstacles apparaissent à l'horizon moins longtemps avant d'arriver.
--
-- Ajouter une zone : construire son biome ; la courbe la prend en charge. Pour un réglage particulier,
-- remplir Difficulty.Overrides[zone].

local BiomeManager = require(script.Parent.BiomeManager)
local RunConfig = require(script.Parent.RunConfig)

local Difficulty = {}

Difficulty.ZoneCount = 20
Difficulty.DefaultZoneMeters = 3000 -- zones au-delà de la zone 20 (+500 m toutes les 5 zones, IMP-161)
Difficulty.SpeedPerZone = 1 -- studs/s de plus à chaque checkpoint (décision du propriétaire du 2026-12-10, IMP-160)
Difficulty.MaxSpeed = RunConfig.Speed + Difficulty.SpeedPerZone * (Difficulty.ZoneCount - 1) -- 49 studs/s en zone 20 (+63 %)
-- Décalage du niveau (demande du propriétaire du 2026-12-07, IMP-089) : la zone 1 a la difficulté de l'ancienne
-- zone 5, la zone 16 celle de l'ancienne zone 20. La vitesse et le gardien suivent toujours la vraie zone.
Difficulty.ZoneShift = 4
Difficulty.EntryDip = 0.25 -- niveaux retirés au début d'une nouvelle zone (0,6 avant IMP-028)…
Difficulty.EntryDipLength = 0.3 -- …qui s'estompent sur 30 % de la zone
Difficulty.RiskyBonus = 10 -- chemin risqué : niveau d'environ 10 zones plus loin (propriétaire, 2026-12-11)
-- Ce niveau plafonne vite : le chemin risqué tire aussi plusieurs versions de chaque segment et garde celle qui demande
-- le plus de mouvements. Toutes sont faisables : les règles d'équité ne changent pas.
Difficulty.RiskyDraws = 12

-- Repères (niveau ℓ → poids des configurations de niveau 1 à 5), interpolés linéairement.
-- ℓ 0-1 reprend la forêt d'avant IMP-019 ; désert (1-2) et volcan (2-3) sont un peu adoucis.
local WEIGHTS: { { number } } = {
	{ 0, 1, 0, 0, 0, 0 },
	{ 0.3, 1, 0, 0, 0, 0 },
	{ 0.5, 0.6, 0.4, 0, 0, 0 },
	{ 1, 0.45, 0.45, 0.1, 0, 0 },
	{ 2, 0.35, 0.5, 0.15, 0, 0 },
	-- Montée accélérée à partir de la zone 3 (IMP-028, validé le 2026-12-06 : la difficulté ne se
	-- sentait pas entre le volcan et le désert de cendres). Zones 1-2 et 15-20 inchangées.
	{ 3, 0.18, 0.47, 0.32, 0.03, 0 },
	{ 4, 0.1, 0.4, 0.38, 0.12, 0 },
	{ 5, 0.06, 0.34, 0.4, 0.17, 0.03 },
	{ 7, 0.03, 0.27, 0.4, 0.24, 0.06 },
	{ 10, 0.02, 0.2, 0.38, 0.3, 0.1 },
	{ 15, 0, 0.12, 0.33, 0.37, 0.18 },
	{ 20, 0, 0.05, 0.25, 0.4, 0.3 },
	{ 24, 0, 0, 0.18, 0.42, 0.4 }, -- zones 17 à 20 (IMP-089)
}

-- Repères (niveau ℓ → écart min / max entre deux configurations, en secondes).
-- 1,9 s = EntryGap : de quoi traverser les 5 voies, plancher absolu.
local GAPS: { { number } } = {
	{ 0, 2.85, 3.65 },
	{ 0.3, 2.85, 3.65 },
	{ 0.5, 2.15, 3.0 },
	{ 1, 1.9, 2.5 },
	{ 2, 1.9, 2.35 },
	{ 3, 1.9, 2.2 }, -- IMP-028 : écarts resserrés plus tôt
	{ 5, 1.9, 2.08 },
	{ 10, 1.9, 2.0 },
	{ 20, 1.9, 1.95 },
	{ 24, 1.9, 1.9 }, -- IMP-089
}

-- Zones 2 et suivantes durcies (IMP-125, demande du propriétaire du 2026-12-08) : la zone 1 demandait plus de mouvements
-- que toutes les autres. Par zone, la dernière valeur sert aux suivantes. Jamais dans un segment calme ; il reste toujours
-- un passage atteignable depuis chaque voie. Le chemin risqué a toujours 1 et 1.
-- Part des rangées réduites à une seule voie libre, placée loin du passage précédent.
Difficulty.Crowd = { 0, 0.95, 0.95, 1, 1, 0.95, 1, 1, 1, 1, 0.7 } -- zones 11 et suivantes : provisoire, en attendant leurs obstacles
-- Écart entre deux configurations resserré : 0 = normal, 1 = le plus petit qui reste juste.
Difficulty.Tight = { 0, 0.1, 0.3, 1, 1, 0.6, 1, 1, 1, 1, 0.3 }
Difficulty.SafeCrowd = 0.6 -- piste sûre d'une bifurcation : Crowd multiplié d'autant, écarts normaux

-- Pistes risquées sinueuses à partir de cette zone (IMP-133) : leur passage change plus souvent de côté.
Difficulty.WindingFrom = 2

-- Réglages particuliers d'une zone, s'il le faut : { Speed = …, LevelOffset = …, RiskyBonus = … }.
Difficulty.Overrides = {} :: { [number]: { Speed: number?, LevelOffset: number?, RiskyBonus: number? } }

local function interpolate(points: { { number } }, x: number, column: number): number
	if x <= points[1][1] then
		return points[1][column]
	end
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		if x <= b[1] then
			local t = (x - a[1]) / (b[1] - a[1])
			return a[column] + (b[column] - a[column]) * t
		end
	end
	return points[#points][column]
end

-- Zone contenant `meters` : (numéro à partir de 1, début, fin) en mètres.
function Difficulty.zoneAt(meters: number): (number, number, number)
	local start = 0
	for i, entry in BiomeManager.Order do
		local finish = start + entry.LengthMeters
		if meters < finish then
			return i, start, finish
		end
		start = finish
	end
	local extra = math.floor((meters - start) / Difficulty.DefaultZoneMeters)
	local zoneStart = start + extra * Difficulty.DefaultZoneMeters
	return #BiomeManager.Order + extra + 1, zoneStart, zoneStart + Difficulty.DefaultZoneMeters
end

-- Vitesse de référence d'une zone (studs/s).
function Difficulty.zoneSpeed(zone: number): number
	local override = Difficulty.Overrides[zone]
	if override and override.Speed then
		return override.Speed
	end
	local z = math.clamp(zone, 1, Difficulty.ZoneCount)
	return RunConfig.Speed + Difficulty.SpeedPerZone * (z - 1)
end

-- Vitesse à la distance `meters`, fondue sur les ±TransitionMeters autour de chaque fin de zone.
-- Croissante avec la distance.
function Difficulty.speedAt(meters: number): number
	local zone, start, finish = Difficulty.zoneAt(meters)
	local T = BiomeManager.TransitionMeters
	if meters >= finish - T then
		return Difficulty.zoneSpeed(zone) + (Difficulty.zoneSpeed(zone + 1) - Difficulty.zoneSpeed(zone)) * (meters - (finish - T)) / (2 * T)
	elseif zone > 1 and meters < start + T then
		return Difficulty.zoneSpeed(zone - 1) + (Difficulty.zoneSpeed(zone) - Difficulty.zoneSpeed(zone - 1)) * (meters - (start - T)) / (2 * T)
	end
	return Difficulty.zoneSpeed(zone)
end

-- Niveau ℓ à la distance `meters` (chemin risqué : + RiskyBonus ; événement : + `bonus`, RunRules.LevelBonus).
function Difficulty.levelAt(meters: number, risky: boolean?, bonus: number?): number
	local zone, start, finish = Difficulty.zoneAt(meters)
	local u = math.clamp((meters - start) / (finish - start), 0, 1)
	local level = zone - 1 + Difficulty.ZoneShift + u - Difficulty.EntryDip * math.max(0, 1 - u / Difficulty.EntryDipLength)
	local override = Difficulty.Overrides[zone]
	if override and override.LevelOffset then
		level += override.LevelOffset
	end
	if risky then
		level += (override and override.RiskyBonus) or Difficulty.RiskyBonus
	end
	return math.max(0, level + (bonus or 0))
end

export type Params = {
	Level: number,
	Weights: { number }, -- configurations de niveau 1 à 5
	GapMin: number, -- studs (à la vitesse du segment)
	GapMax: number,
	CalmEvery: number?, -- nil : aucun segment calme (chemin risqué)
	Crowd: number, -- rangées réduites à une voie libre
	Tight: number, -- écarts resserrés entre configurations
	Winding: boolean, -- passage qui change plus souvent de côté (piste risquée)
	Scale: number, -- étirement de la géométrie des configurations (vitesse / Speed)
	Speed: number,
}

-- Réglages d'un segment de [m0, m1] mètres. La vitesse retenue est la plus haute du segment (fin),
-- pour que les temps de réaction ne soient jamais inférieurs à ceux validés.
function Difficulty.paramsAt(m0: number, m1: number, risky: boolean?, bonus: number?): Params
	local level = Difficulty.levelAt(m0, risky, bonus)
	local speed = Difficulty.speedAt(m1)
	local weights = table.create(5, 0)
	for k = 1, 5 do
		weights[k] = interpolate(WEIGHTS, level, k + 1)
	end
	if risky then
		weights[1] = 0 -- chemin risqué : aucune configuration de découverte
	end
	return {
		Level = level,
		Weights = weights,
		GapMin = interpolate(GAPS, level, 2) * speed,
		GapMax = interpolate(GAPS, level, 3) * speed,
		CalmEvery = if risky then nil elseif level < 2.5 then 4 elseif level < 7.9 then 5 else 10, -- IMP-028 ; un par zone dès la zone 5 (IMP-125)
		Crowd = if risky then 1 else Difficulty.Crowd[math.min((Difficulty.zoneAt(m0)), #Difficulty.Crowd)],
		Tight = if risky then 1 else Difficulty.Tight[math.min((Difficulty.zoneAt(m0)), #Difficulty.Tight)],
		Winding = risky == true and (Difficulty.zoneAt(m0)) >= Difficulty.WindingFrom,
		Scale = speed / RunConfig.Speed,
		Speed = speed,
	}
end

-- Temps minimal pour parcourir `studs` depuis la ligne (intégrale de 1 / vitesse), et inverse :
-- utilisés par le contrôle de distance du serveur. Table cumulée par pas de 25 studs (paresseuse).
local STEP = 25
local times: { number }? = nil

local function timeTable(): { number }
	if times then
		return times
	end
	local list = { 0 }
	local spm = RunConfig.StudsPerMeter
	local limit = (Difficulty.ZoneCount + 10) * Difficulty.DefaultZoneMeters * spm
	local t = 0
	for i = 1, math.ceil(limit / STEP) do
		local mid = (i - 0.5) * STEP / spm
		t += STEP / Difficulty.speedAt(mid)
		list[i + 1] = t
	end
	times = list
	return list
end

function Difficulty.timeToReach(studs: number): number
	local list = timeTable()
	local k = studs / STEP
	local i = math.floor(k)
	if i + 2 > #list then
		return list[#list] + (studs - (#list - 1) * STEP) / Difficulty.MaxSpeed
	end
	return list[i + 1] + (list[i + 2] - list[i + 1]) * (k - i)
end

function Difficulty.distanceAfter(seconds: number): number
	local list = timeTable()
	if seconds >= list[#list] then
		return (#list - 1) * STEP + (seconds - list[#list]) * Difficulty.MaxSpeed
	end
	local lo, hi = 1, #list
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if list[mid] <= seconds then
			lo = mid
		else
			hi = mid
		end
	end
	return (lo - 1) * STEP + STEP * (seconds - list[lo]) / (list[lo + 1] - list[lo])
end

return Difficulty
