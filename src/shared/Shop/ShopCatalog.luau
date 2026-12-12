--!strict
-- Catalogue de la boutique Robux (IMP-178, catalogue validé par le propriétaire le 2026-12-11). Partagé client / serveur.
--
-- Id : identifiant Roblox du Game Pass ou du Developer Product, créé dans le Creator Hub. 0 = pas encore créé :
-- le produit est affiché mais ne peut être ni acheté ni attribué (les modules LihFolk le refusent).
-- Price : prix de référence en Robux. L'interface affiche le prix réel lu chez Roblox (prix régionaux).
-- Hidden : pas en vente, sauf pour le créateur du jeu (vérifier un vrai achat en ligne).

export type Item = {
	Kind: "Pass" | "Product",
	Id: number,
	Price: number,
	Name: string,
	Desc: string,
	Tag: string, -- gros texte de la carte
	Icon: string, -- clé de UiAssets
	Color: string, -- clé de FolkStud.COLOR
	Category: string,
	Order: number,
	Minutes: number?, -- boosts : durée ajoutée
	Gems: number?, -- gemmes payées
	Bonus: number?, -- gemmes offertes en plus
	Limit: number?, -- achats au plus par joueur
	PaidRandom: boolean?, -- modifie des chances : pourcentages affichés et règles de chaque pays (PolicyService)
	Hidden: boolean?,
}

local ShopCatalog = {}

ShopCatalog.Categories = { "Avantages", "Boosts", "Offres", "Gemmes" } -- ordre des cartes

-- Effets des avantages (lus par le serveur, Shop/Perks, et par l'interface).
ShopCatalog.IncomeMult = 2 -- VIP, et boost de revenus : × 2 chacun, cumulables
ShopCatalog.BagBonus = 10 -- places
ShopCatalog.ReserveHours = 48
ShopCatalog.GoldMult = 2

ShopCatalog.Items = {
	VIP = { Kind = "Pass", Id = 2121453590, Price = 499, Name = "VIP", Tag = "× 2", Desc = "Revenus des créatures × 2, pour toujours.", Icon = "Trophy", Color = "gold", Category = "Avantages", Order = 1 },
	BigBag = { Kind = "Pass", Id = 2121225686, Price = 249, Name = "Grand sac", Tag = "+10", Desc = "10 places de plus dans le sac, pour toujours.", Icon = "Bag", Color = "blue", Category = "Avantages", Order = 2 },
	Gold2x = { Kind = "Pass", Id = 2120817558, Price = 199, Name = "Gold × 2", Tag = "× 2", Desc = "Pièces de course × 2, pour toujours.", Icon = "Coin", Color = "orange", Category = "Avantages", Order = 3 },
	Reserve48 = { Kind = "Pass", Id = 2121753550, Price = 149, Name = "Réserve 48 h", Tag = "48 H", Desc = "Réserve de l'enclos : 48 h au lieu de 24 h.", Icon = "Clock", Color = "purple", Category = "Avantages", Order = 4 },

	Boost30 = { Kind = "Product", Id = 3743957693, Price = 49, Name = "Revenus × 2", Tag = "30 MIN", Desc = "Revenus × 2, même hors ligne. La durée s'ajoute.", Icon = "Upgrade", Color = "lime", Category = "Boosts", Order = 1, Minutes = 30 },
	Boost120 = { Kind = "Product", Id = 3743957708, Price = 149, Name = "Revenus × 2", Tag = "2 H", Desc = "Revenus × 2, même hors ligne. La durée s'ajoute.", Icon = "Upgrade", Color = "green", Category = "Boosts", Order = 2, Minutes = 120 },
	-- Desc remplacée par les chances réelles (niveau 10 de la Chance) dans la fenêtre : affichées avant l'achat.
	LuckMax15 = { Kind = "Product", Id = 3743957721, Price = 79, Name = "Chance max", Tag = "15 MIN", Desc = "Chances du niveau 10 de l'amélioration Chance.", Icon = "Paw", Color = "sky", Category = "Boosts", Order = 3, Minutes = 15, PaidRandom = true },

	Starter = { Kind = "Product", Id = 3743957734, Price = 99, Name = "Pack de départ", Tag = "1 FOIS", Desc = "1 h de revenus × 2 et 200 gemmes.", Icon = "Gem", Color = "pink", Category = "Offres", Order = 1, Minutes = 60, Gems = 200, Limit = 1 },
	-- Demande du propriétaire du 2026-12-12 : vérifier un vrai achat pour 1 Robux. Caché aux joueurs pour la sortie.
	BetaTest = { Kind = "Product", Id = 3744056670, Price = 1, Name = "Pack test", Tag = "BÊTA", Desc = "10 gemmes, pour tester.", Icon = "Gem", Color = "pink", Category = "Offres", Order = 2, Gems = 10, Hidden = true },

	-- Toute monnaie vendue en Robux (choix du propriétaire, IMP-215) : 1 R$ = 1 gemme payée, et plus le pack est gros,
	-- plus la part offerte est grande (0, 11, 33, 50 %).
	Gems100 = { Kind = "Product", Id = 3743957748, Price = 100, Name = "100 gemmes", Tag = "", Desc = "Pour les traînées, les enclos et les styles d'animation.", Icon = "Gem", Color = "pink", Category = "Gemmes", Order = 1, Gems = 100 },
	Gems500 = { Kind = "Product", Id = 3743957763, Price = 450, Name = "450 gemmes", Tag = "+ 50 OFFERTES", Desc = "Pour les traînées, les enclos et les styles d'animation.", Icon = "Gem", Color = "pink", Category = "Gemmes", Order = 2, Gems = 450, Bonus = 50 },
	Gems1200 = { Kind = "Product", Id = 3743957779, Price = 900, Name = "900 gemmes", Tag = "+ 300 OFFERTES", Desc = "Pour les traînées, les enclos et les styles d'animation.", Icon = "Gem", Color = "pink", Category = "Gemmes", Order = 3, Gems = 900, Bonus = 300 },
	Gems3000 = { Kind = "Product", Id = 3743957791, Price = 2000, Name = "2 000 gemmes", Tag = "+ 1 000 OFFERTES", Desc = "Pour les traînées, les enclos et les styles d'animation.", Icon = "Gem", Color = "pink", Category = "Gemmes", Order = 4, Gems = 2000, Bonus = 1000 },
} :: { [string]: Item }

function ShopCatalog.onSale(item: Item, userId: number): boolean
	return not item.Hidden or userId == game.CreatorId
end

return ShopCatalog
