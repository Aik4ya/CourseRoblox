--!strict
-- Réglages des pièces de course (IMP-033, validé par le propriétaire le 2026-12-06).
-- Tout ce qui touche à la quantité, aux formes et à l'apparence des pièces se règle ici.

local CreatureConfig = require(script.Parent.Parent.Creatures.CreatureConfig)

local CoinConfig = {}

-- Valeur et ramassage
CoinConfig.Value = 1 -- valeur de base d'une pièce ramassée
-- Gold (IMP-073) = Value × zone de la pièce × amélioration « Gold » du joueur. Compté en unités entières de
-- 1 / GoldUnit, arrondi une seule fois sur le total de la course (goldTotal) : aucune fraction perdue en route.
-- Valeur selon la zone = multiplicateur de revenu des créatures de la zone, × 1 à × 1 000 (décision du propriétaire du
-- 2026-12-11, IMP-177 ; avant : + 0,25 par zone). 2 décimales au plus ; au-delà de la liste, la dernière s'applique.
CoinConfig.ZoneGold = CreatureConfig.ZoneIncome
CoinConfig.GoldPerLevel = 0.075 -- par niveau, de 0 à 20 : × 2,5 au maximum
-- Prix croissants (× 1,68 par niveau, IMP-177) : le dernier niveau vaut environ 2 h de revenus d'un enclos de la zone 6.
CoinConfig.GoldCosts = { 100, 170, 280, 470, 790, 1300, 2200, 3700, 6300, 11000, 18000, 30000, 50000, 84000, 140000, 240000, 390000, 660000, 1100000, 1900000 }
CoinConfig.GoldUnit = 100 * 1000
CoinConfig.PickupRadius = 1.6 -- studs, ajoutés à la boîte du personnage

-- Disposition
CoinConfig.Spacing = 7 -- studs entre deux pièces d'une formation
CoinConfig.GroundHeight = 2.2 -- hauteur du centre d'une pièce au-dessus du sol
CoinConfig.SlideHeight = 1.2 -- pièces sous une arche (glissade)
CoinConfig.JumpApex = 6 -- sommet du saut (RunConfig : JumpVelocity² / 2 Gravity)
CoinConfig.JumpTime = 0.8 -- durée du saut (s) : longueur de l'arc = JumpTime × vitesse
CoinConfig.Margin = 6 -- studs laissés libres devant et derrière un obstacle sur la même voie
CoinConfig.FormationChance = 1 -- chance qu'un espace libre reçoive une formation (0,75 avant IMP-092)
CoinConfig.ArcChance = 0.35 -- chance qu'un obstacle à sauter reçoive un arc
CoinConfig.SlideChance = 0.35 -- chance qu'un obstacle à glisser reçoive une ligne au ras du sol
CoinConfig.MaxPerTrack = 30 -- pièces au plus par segment et par piste (lisibilité)
CoinConfig.FormationGap = 10 -- studs minimum entre deux formations
CoinConfig.LineCount = { 5, 9 } -- pièces d'une ligne droite (min, max)
CoinConfig.ZigzagCount = { 6, 10 }
CoinConfig.ZigzagChangeTime = 0.45 -- s minimum entre deux changements de voie d'un zigzag
CoinConfig.RiskCount = { 6, 10 } -- formation de risque : file qui mène jusqu'à un obstacle animé
CoinConfig.RiskLeadTime = 0.35 -- s entre la dernière pièce de risque et l'obstacle (le temps d'en sortir)
CoinConfig.RiskSpacing = 5.5 -- pièces plus serrées : plus de gains pour plus de risque
-- Poids des formations dans un espace libre
CoinConfig.Weights = { Line = 4, Zigzag = 3, Risk = 4 }

-- Apparence et animation (client)
CoinConfig.Diameter = 2.6
CoinConfig.Thickness = 0.45
-- Couleurs de l'icône de pièce du hub (UiAssets.Coin, IMP-072)
CoinConfig.Color = Color3.fromRGB(255, 176, 28)
CoinConfig.CenterColor = Color3.fromRGB(255, 226, 60)
CoinConfig.OutlineColor = Color3.fromRGB(12, 10, 8)
CoinConfig.SymbolColor = Color3.fromRGB(245, 138, 22) -- « $ » en relief
CoinConfig.SpinSpeed = 3.2 -- rad/s
CoinConfig.SpinRange = 220 -- studs devant : pièces animées chaque image
CoinConfig.DrawRange = 1000 -- studs devant : au-delà, pièces rangées hors de vue
CoinConfig.CollectTime = 0.25 -- s d'animation de ramassage (montée, rotation, disparition)
CoinConfig.SendInterval = 0.25 -- s entre deux envois des pièces ramassées au serveur

-- Validation serveur
CoinConfig.ServerAheadTolerance = 80 -- studs : une pièce peut être déclarée un peu devant la position vue par le serveur (latence)
CoinConfig.ServerBehindTolerance = 250 -- studs : ou derrière (envoi groupé, latence)
CoinConfig.CoinLateralTolerance = 7 -- studs sur le côté entre la pièce et la position du joueur vue par le serveur
CoinConfig.CoinReach = 4 -- studs devant / derrière la pièce où cette position est cherchée (ramassage à 2,6 studs au plus, IMP-040)
CoinConfig.CoinQueueTime = 2 -- s d'attente au plus pour voir le joueur passer près de la pièce

-- Prix pour passer de `level` (à partir de 0) au niveau suivant, nil au niveau maximal.
function CoinConfig.goldCost(level: number): number?
	return CoinConfig.GoldCosts[level + 1]
end

-- Unités de Gold d'une pièce de la zone `zone`.
function CoinConfig.goldUnits(zone: number, level: number): number
	local list = CoinConfig.ZoneGold
	local l = math.clamp(level, 0, #CoinConfig.GoldCosts)
	return CoinConfig.Value * math.round(list[math.clamp(zone, 1, #list)] * 100) * math.round((1 + CoinConfig.GoldPerLevel * l) * 1000)
end

function CoinConfig.goldTotal(units: number): number
	return units // CoinConfig.GoldUnit
end

return CoinConfig
