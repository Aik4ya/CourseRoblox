--!strict
-- Endurance (P-004, décisions du propriétaire du 2026-12-11) : amélioration achetée en pièces qui ralentit le
-- rattrapage du gardien. Elle ne change jamais la vitesse de course.
--
-- 120 niveaux, à partir de 0 ; 5 par zone. Endurance conseillée dans la zone z : 5 × (z − 1) (0 en zone 1, 95 en zone 20).
-- Retard r = zones d'écart entre l'Endurance conseillée et celle du joueur :
--   * r ≤ 0 (en avance) : le joueur regagne du terrain plus vite après un choc (AheadBonus studs/s par zone d'avance, AheadMax zones au plus) ;
--   * 0 < r ≤ 1 : le gardien se rapproche (DriftOne studs/s pour une zone de retard) : passer la zone est juste faisable ;
--   * r > 1 : il se rapproche bien plus vite, d'autant plus que la zone est courte ;
--   * r ≥ LateZones : sa dernière chance ne dure que GuardianPursuit.LateHoldTime s (décision du propriétaire du 2026-12-11) :
--     il arrive au contact en 20 à 30 s et attrape même un joueur sans faute.
-- Réglage du propriétaire du 2026-12-11 après son test : un débutant doit passer la zone 2 de justesse, et être vite rattrapé en zone 3.
-- Valeurs et prix tirés du simulateur `tools/balance` (`python prix.py`), à revoir avec de vrais joueurs.

local BiomeManager = require(script.Parent.BiomeManager)
local Difficulty = require(script.Parent.Difficulty)
local RunConfig = require(script.Parent.RunConfig)

local Endurance = {}

Endurance.PerZone = 5
Endurance.MaxLevel = 120
Endurance.AheadBonus = 4
Endurance.AheadMax = 8
Endurance.DriftOne = 3.0
Endurance.DriftSlope = 2.5 -- studs/s par zone de retard au-delà de la première…
Endurance.DriftZoneTime = 70 -- …plus DriftZoneTime / durée de la zone (s)
Endurance.LateZones = 2 -- retard (zones) à partir duquel la dernière chance est écourtée

-- Prix pour passer du niveau i − 1 au niveau i (croissants).
Endurance.Costs = {
	1180, 1270, 1360, 1690, 2130, 2810, 3720, 4920, 6510, 8320,
	10100, 12300, 15000, 18000, 21100, 24700, 28900, 33800, 40200, 50600,
	67500, 95500, 143000, 215000, 322000, 483000, 725000, 1090000, 1630000, 2350000,
	3190000, 4080000, 4920000, 5730000, 6550000, 7500000, 8590000, 9830000, 10800000, 11900000,
	13100000, 14300000, 15700000, 17300000, 18700000, 19500000, 20400000, 21400000, 22300000, 23300000,
	24400000, 25500000, 26700000, 27900000, 29100000, 31600000, 34100000, 36900000, 39800000, 42900000,
	46100000, 49600000, 53400000, 57400000, 61600000, 66000000, 70900000, 75800000, 81300000, 87100000,
	93000000, 99500000, 106000000, 113000000, 121000000, 129000000, 138000000, 147000000, 157000000, 167000000,
	178000000, 189000000, 202000000, 214000000, 228000000, 242000000, 257000000, 275000000, 292000000, 310000000,
	329000000, 348000000, 370000000, 392000000, 418000000, 441000000, 470000000, 490000000, 512000000, 535000000,
	560000000, 585000000, 612000000, 640000000, 668000000, 700000000, 730000000, 762000000, 798000000, 835000000,
	872000000, 912000000, 952000000, 998000000, 1040000000, 1090000000, 1140000000, 1190000000, 1240000000, 1300000000,
}

-- Prix pour passer de `level` au niveau suivant (nil au niveau maximal).
function Endurance.cost(level: number): number?
	return Endurance.Costs[level + 1]
end

-- Endurance conseillée pour courir dans la zone `zone` (à partir de 1).
function Endurance.advised(zone: number): number
	return math.clamp((zone - 1) * Endurance.PerZone, 0, Endurance.MaxLevel)
end

-- Durée de la zone à sa vitesse de référence (s).
local function zoneSeconds(zone: number): number
	local entry = BiomeManager.Order[zone]
	local meters = if entry then entry.LengthMeters else Difficulty.DefaultZoneMeters
	return meters * RunConfig.StudsPerMeter / Difficulty.zoneSpeed(zone)
end

-- Zones de retard du joueur dans la zone `zone` (négatif : d'avance).
function Endurance.late(level: number, zone: number): number
	return (Endurance.advised(zone) - level) / Endurance.PerZone
end

-- Studs/s gagnés par le gardien sur le joueur dans la zone `zone` ; négatif : studs/s de plus regagnés par le joueur.
function Endurance.drift(level: number, zone: number): number
	local late = Endurance.late(level, zone)
	if late <= 0 then
		return -Endurance.AheadBonus * math.min(-late, Endurance.AheadMax)
	elseif late <= 1 then
		return Endurance.DriftOne * late
	end
	return Endurance.DriftOne + (late - 1) * (Endurance.DriftSlope + Endurance.DriftZoneTime / zoneSeconds(zone))
end

return Endurance
