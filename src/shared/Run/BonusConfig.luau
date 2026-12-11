--!strict
-- Bonus temporaires de course (IMP-035, validé par le propriétaire le 2026-12-06).
--
-- Emplacement unique (IMP-067, validé le 2026-12-07) : un bonus ramassé est stocké StoreTime secondes et
-- remplace le précédent. Le joueur l'active quand il veut ; l'effet dure alors durationFor. Le serveur tient
-- l'emplacement (RunSession). Un type stocké n'apparaît plus pour ce joueur tant qu'il le garde.
--
-- Plusieurs bonus activés peuvent agir ensemble ; réactiver un bonus déjà actif remet sa durée au maximum.
--   * Magnet  : attire les pièces dans un rayon limité ;
--   * Shield  : absorbe entièrement les collisions (recul ou ralentissement), une par charge ; disparaît
--               sans charge, même s'il lui restait du temps. Charges = niveau de l'amélioration
--               « Résistance du bouclier » (attribut ShieldLevel, 1 à 5, IMP-074), sans régénération ;
--   * Jetpack : décolle, survole le parcours (aucune collision) en gardant les 5 voies et la vitesse
--               de course, puis redescend ; brève protection à l'atterrissage.
--
-- Compétence permanente « Durée » : +5 % de durée d'effet par niveau, 10 niveaux (validé le 2026-12-07),
-- sans effet sur StoreTime. Achat dans la fenêtre « Améliorations » (UpgradeMenu, Sanctuary, IMP-069). Le niveau est lu dans l'attribut serveur du joueur `BonusDurationLevel` (0 si absent).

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

-- Emplacement (IMP-067)
BonusConfig.StoreTime = 15 -- s de conservation avant activation, en pause pendant un checkpoint
BonusConfig.RevealDistance = 90 -- studs : un bonus masqué ne réapparaît pas plus près que ça

-- Compétence « Durée » (validée) : gain par niveau, niveau maximal, prix des niveaux 1 à 10.
-- Prix croissants (× 3 par niveau, IMP-177) : le dernier niveau vaut environ 2 h de revenus d'un enclos de la zone 8.
BonusConfig.DurationPerLevel = 0.05
BonusConfig.DurationMaxLevel = 10
BonusConfig.DurationCosts = { 250, 760, 2300, 7100, 22000, 66000, 200000, 620000, 1900000, 5700000 }

-- Prix pour passer de `level` (à partir de 0) au niveau suivant, nil au niveau maximal.
function BonusConfig.durationCost(level: number): number?
	return BonusConfig.DurationCosts[level + 1]
end

-- Résistance du bouclier (IMP-074) : prix des niveaux 2 à 5, croissants (IMP-177) ; le dernier vaut environ 2 h de
-- revenus d'un enclos de la zone 8.
BonusConfig.ShieldCosts = { 5000, 52000, 550000, 5700000 }
-- s après un choc absorbé : deux obstacles côte à côte ne coûtent qu'une charge. Trop court pour traverser la
-- rangée suivante (RunConfig.MinRowGap = 24 studs, 20 parcourus à la vitesse maximale).
BonusConfig.ShieldProtection = 0.5

function BonusConfig.shieldCost(level: number): number?
	return BonusConfig.ShieldCosts[level]
end

function BonusConfig.shieldCharges(level: number): number
	return math.clamp(math.floor(level), 1, #BonusConfig.ShieldCosts + 1)
end

function BonusConfig.durationFor(kind: string, level: number?): number
	local l = math.clamp(math.floor(level or 0), 0, BonusConfig.DurationMaxLevel)
	return BonusConfig.BaseDuration[kind] * (1 + BonusConfig.DurationPerLevel * l)
end

-- Apparition sur le parcours
BonusConfig.SpawnChance = 0.22 -- par segment de 100 m (≈ un bonus tous les 450 m)
BonusConfig.FirstSegment = 2 -- aucun bonus dans les 200 premiers mètres
BonusConfig.Weights = { Magnet = 4, Shield = 4, Jetpack = 2 } -- Jetpack plus rare

-- Bouclier de plus en plus rare (IMP-067) : part des boucliers gardés, de 1 en zone 1 à ShieldFinalShare dans la
-- dernière zone, avec la même baisse relative à chaque zone. Un bouclier retiré n'est pas remplacé : les
-- chances des autres bonus ne changent pas.
BonusConfig.ShieldFinalShare = 0.3
function BonusConfig.shieldShare(zone: number, zoneCount: number): number
	return BonusConfig.ShieldFinalShare ^ math.clamp((zone - 1) / (zoneCount - 1), 0, 1)
end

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
BonusConfig.AirLead = 0.15 -- s : la traînée commence un peu plus loin, le client reçoit l'activation après le serveur

-- Validation serveur
BonusConfig.ServerGrace = 1 -- s ajoutées à la durée côté serveur (latence)

return BonusConfig
