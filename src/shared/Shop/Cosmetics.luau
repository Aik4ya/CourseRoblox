--!strict
-- Cosmétiques (IMP-207, choix du propriétaire du 2026-12-12). Partagé client / serveur. Les traînées des zones s'achètent
-- en pièces (IMP-209), le reste en gemmes.
-- Trois familles : traînées, enclos personnalisés, styles d'animation. Un seul modèle équipé par famille ; les familles
-- se cumulent. Purement visuels : aucun effet sur le jeu. Zone : zone à atteindre avant de pouvoir acheter.
-- Ne jamais renommer un identifiant : il est dans les sauvegardes.

export type Kind = "Trail" | "Pen" | "Anim"
export type Item = { Kind: Kind, Name: string, Currency: "Coins" | "Gems", Price: number, Zone: number, Order: number }

local Cosmetics = {}

Cosmetics.Kinds = { "Trail", "Pen", "Anim" } :: { Kind }
Cosmetics.OwnedAttribute = "CosOwned" -- attribut du joueur : identifiants possédés, séparés par des virgules

Cosmetics.Items = {
	-- Une traînée par zone construite, en pièces : 20 à 40 min de revenus d'un enclos de la zone environ.
	TrailLeaf = { Kind = "Trail", Name = "Feuilles", Currency = "Coins", Price = 2_500, Zone = 1, Order = 1 },
	TrailSand = { Kind = "Trail", Name = "Sable doré", Currency = "Coins", Price = 10_000, Zone = 2, Order = 2 },
	TrailEmber = { Kind = "Trail", Name = "Braises", Currency = "Coins", Price = 30_000, Zone = 3, Order = 3 },
	TrailAsh = { Kind = "Trail", Name = "Cendres", Currency = "Coins", Price = 75_000, Zone = 4, Order = 4 },
	TrailWind = { Kind = "Trail", Name = "Vent des cimes", Currency = "Coins", Price = 175_000, Zone = 5, Order = 5 },
	TrailCrystal = { Kind = "Trail", Name = "Cristal vert", Currency = "Coins", Price = 400_000, Zone = 6, Order = 6 },
	TrailAurora = { Kind = "Trail", Name = "Aurore", Currency = "Coins", Price = 900_000, Zone = 7, Order = 7 },
	TrailFrost = { Kind = "Trail", Name = "Givre", Currency = "Coins", Price = 1_800_000, Zone = 8, Order = 8 },
	TrailRuins = { Kind = "Trail", Name = "Mosaïque", Currency = "Coins", Price = 3_000_000, Zone = 9, Order = 9 },
	TrailJungle = { Kind = "Trail", Name = "Pétales de jungle", Currency = "Coins", Price = 5_000_000, Zone = 10, Order = 10 },
	TrailRainbow = { Kind = "Trail", Name = "Arc-en-ciel", Currency = "Gems", Price = 400, Zone = 1, Order = 11 },

	-- Enclos personnalisés (IMP-210), thèmes dans PenThemes.
	PenCandy = { Kind = "Pen", Name = "Bonbon", Currency = "Gems", Price = 300, Zone = 1, Order = 1 },
	PenVolcano = { Kind = "Pen", Name = "Volcan", Currency = "Gems", Price = 400, Zone = 3, Order = 2 },
	PenIce = { Kind = "Pen", Name = "Palais de glace", Currency = "Gems", Price = 600, Zone = 8, Order = 3 },
	PenGalaxy = { Kind = "Pen", Name = "Galaxie", Currency = "Gems", Price = 800, Zone = 10, Order = 4 },

	-- Styles d'animation (IMP-211), poses dans Client/Animation/RunStyle.
	AnimNinja = { Kind = "Anim", Name = "Ninja", Currency = "Gems", Price = 200, Zone = 1, Order = 1 },
	AnimRobot = { Kind = "Anim", Name = "Robot", Currency = "Gems", Price = 300, Zone = 1, Order = 2 },
	AnimHero = { Kind = "Anim", Name = "Super-héros", Currency = "Gems", Price = 450, Zone = 1, Order = 3 },
	AnimZombie = { Kind = "Anim", Name = "Zombie", Currency = "Gems", Price = 600, Zone = 1, Order = 4 },
} :: { [string]: Item }

-- Attribut du joueur qui porte le modèle équipé d'une famille ("" : aucun).
function Cosmetics.attribute(kind: Kind): string
	return "Cos" .. kind
end

return Cosmetics
