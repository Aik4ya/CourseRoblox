--!strict
-- Gemmes, la monnaie Premium (IMP-075). Réservées aux futurs skins Premium.
-- Le serveur tire une chance par segment de 100 m et annonce la gemme à l'approche. Une seule par segment, jamais
-- dans une bifurcation, ni attirée par l'aimant, ni ramassable en Jetpack. Comme les pièces, elles ne sont versées
-- que si le butin est sécurisé. Le multiplicateur de Gold ne s'y applique pas.

local CreatureConfig = require(script.Parent.Parent.Creatures.CreatureConfig)

local GemConfig = {}

GemConfig.BaseChance = 0.4 -- % par 100 m au niveau 0
GemConfig.ChancePerLevel = 0.08 -- 10 niveaux : 1,2 % au maximum
GemConfig.Costs = CreatureConfig.LuckCosts -- mêmes prix que « Chance » (756 100 pièces, 40 h)
GemConfig.FirstSegment = 2 -- rien dans les 200 premiers mètres, comme les bonus
GemConfig.Height = 2.8 -- centre de la gemme au-dessus du sol

function GemConfig.cost(level: number): number?
	return GemConfig.Costs[level + 1]
end

-- Chance (%) d'une gemme par 100 m.
function GemConfig.chance(level: number): number
	return GemConfig.BaseChance + GemConfig.ChancePerLevel * math.clamp(level, 0, #GemConfig.Costs)
end

return GemConfig
