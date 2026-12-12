--!strict
-- Cosmétiques Premium (IMP-207), achetés en gemmes (choix du propriétaire du 2026-12-12). Partagé client / serveur.
-- Trois familles : traînées, enclos personnalisés, styles d'animation. Un seul modèle équipé par famille ; les familles
-- se cumulent. Purement visuels : aucun effet sur le jeu. Zone : zone à atteindre avant de pouvoir acheter.
-- Ne jamais renommer un identifiant : il est dans les sauvegardes.

export type Kind = "Trail" | "Pen" | "Anim"
export type Item = { Kind: Kind, Name: string, Price: number, Zone: number, Order: number }

local Cosmetics = {}

Cosmetics.Kinds = { "Trail", "Pen", "Anim" } :: { Kind }
Cosmetics.OwnedAttribute = "CosOwned" -- attribut du joueur : identifiants possédés, séparés par des virgules

Cosmetics.Items = {
	TrailLeaf = { Kind = "Trail", Name = "Feuilles", Price = 100, Zone = 1, Order = 1 },
	TrailEmber = { Kind = "Trail", Name = "Braises", Price = 150, Zone = 3, Order = 2 },
	TrailFrost = { Kind = "Trail", Name = "Givre", Price = 250, Zone = 8, Order = 3 },
	TrailRainbow = { Kind = "Trail", Name = "Arc-en-ciel", Price = 400, Zone = 1, Order = 4 },
} :: { [string]: Item }

-- Attribut du joueur qui porte le modèle équipé d'une famille ("" : aucun).
function Cosmetics.attribute(kind: Kind): string
	return "Cos" .. kind
end

return Cosmetics
