--!strict
-- Bonus temporaires de course (IMP-035, validé par le propriétaire le 2026-12-06).
--
-- Chaque bonus a sa propre durée. Plusieurs bonus différents peuvent être actifs ensemble ;
-- reprendre un bonus déjà actif remet sa durée au maximum (décision 3, pas de cumul).
--   * Magnet  : attire les pièces dans un rayon limité ;
--   * Shield  : absorbe entièrement UNE collision (recul ou ralentissement) puis disparaît, même
--               s'il lui restait du temps ;
--   * Jetpack : décolle, survole le parcours (aucune collision) en gardant les 5 voies et la vitesse
--               de course, puis redescend ; brève protection à l'atterrissage.
--
-- Compétence permanente « Durée » (3e amélioration) : le calcul est prêt (durationFor). Niveaux et
-- gains validés par le propriétaire, coûts provisoires ; l'achat arrivera avec la sauvegarde
-- (étape 6). Le niveau est lu dans l'attribut serveur du joueur `BonusDurationLevel` (0 si absent).

local BonusConfig = {}

BonusConfig.Types = { "Magnet", "Shield", "Jetpack" }
BonusConfig.Names = { Magnet = "Aimant", Shield = "Bouclier", Jetpack = "Jetpack" }
BonusConfig.Colors = {
	Magnet = Color3.fromRGB(235, 60, 60),
	Shield = Color3.fromRGB(70, 200, 255),
	Jetpack = Color3.fromRGB(255, 150, 40),
}

-- Durées de base (s)
BonusConfig.BaseDuration = { Magnet = 6, Shield = 6, Jetpack = 3 }

-- Compétence « Durée » (validée) : gain par niveau, niveau maximal, coûts provisoires.
BonusConfig.DurationPerLevel = { Magnet = 0.5, Shield = 0.5, Jetpack = 0.2 }
BonusConfig.DurationMaxLevel = 10
BonusConfig.DurationCosts = { 150, 300, 550, 900, 1400, 2100, 3000, 4200, 5800, 8000 }

function BonusConfig.durationFor(kind: string, level: number?): number
	local l = math.clamp(math.floor(level or 0), 0, BonusConfig.DurationMaxLevel)
	return BonusConfig.BaseDuration[kind] + BonusConfig.DurationPerLevel[kind] * l
end

-- Apparition sur le parcours
BonusConfig.SpawnChance = 0.22 -- par segment de 100 m (≈ un bonus tous les 450 m)
BonusConfig.FirstSegment = 2 -- aucun bonus dans les 200 premiers mètres
BonusConfig.Weights = { Magnet = 4, Shield = 4, Jetpack = 2 } -- Jetpack plus rare
BonusConfig.Height = 2.6 -- centre de l'objet au-dessus du sol
BonusConfig.PickupRadius = 1.8

-- Aimant
BonusConfig.MagnetRadius = 22 -- studs autour du joueur (≈ 2 voies de chaque côté), jamais illimité
BonusConfig.MagnetPull = 70 -- studs/s : vitesse des pièces attirées (visible, plus rapide que la course)

-- Jetpack
BonusConfig.JetHeight = 17 -- au-dessus du plus haut obstacle (15)
BonusConfig.JetUpTime = 0.5 -- montée (s), en plus de la durée
BonusConfig.JetDownTime = 0.5 -- descente (s)
BonusConfig.JetLandProtection = 1 -- s de protection après l'atterrissage (jamais d'atterrissage dans un obstacle)
BonusConfig.AirCoinSpacing = 7 -- traînée de pièces en l'air pendant le vol

-- Validation serveur
BonusConfig.ServerGrace = 1 -- s ajoutées à la durée côté serveur (latence)

return BonusConfig
