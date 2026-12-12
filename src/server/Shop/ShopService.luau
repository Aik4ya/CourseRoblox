--!strict
-- Boutique Robux (IMP-178) : déclare le catalogue (Shared/Shop/ShopCatalog) aux modules LihFolk installés tels quels.
-- Receipts est le SEUL gestionnaire de reçus du jeu (MarketplaceService.ProcessReceipt) : chaque achat est attribué
-- une seule fois, dans la même écriture que son numéro de reçu. Shop ouvre les fenêtres d'achat (limites, règles de
-- chaque pays pour la Chance max) et suit les Game Passes. Les effets sont dans Perks.
-- À démarrer avant PlayerStore.start (parties de sauvegarde Purchases et ShopBought).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShopCatalog = require(ReplicatedStorage.Shared.Shop.ShopCatalog)
local LihFolk = script.Parent.Parent.LihFolk
local Receipts = require(LihFolk.Receipts)
local Shop = require(LihFolk.Shop)
local Policy = require(LihFolk.Policy)
local Currency = require(LihFolk.Currency)
local Perks = require(script.Parent.Perks)

local ShopService = {}

function ShopService.start()
	local products, passes = {}, {}
	local keyById: { [number]: string } = {}
	for key, item in ShopCatalog.Items do
		if item.Kind == "Pass" then
			passes[key] = { id = item.Id }
		else
			products[key] = { id = item.Id, custom = "Perk", paidRandom = item.PaidRandom, limit = item.Limit }
			keyById[item.Id] = key
		end
	end
	Policy.Init()
	Receipts.Init({ products = products })
	Receipts.SetCustomGrant("Perk", function(player: Player, profile, receipt): boolean
		local key = keyById[receipt.ProductId]
		return key ~= nil and Perks.grantProduct(player, profile.Data, key, function(amount: number): boolean
			return Currency.Add(player, "Gems", amount, `product:{key}`)
		end)
	end)
	for key, item in ShopCatalog.Items do
		if item.Kind == "Product" and item.Hidden then
			Receipts.SetPromptCheck(key, function(player: Player)
				return ShopCatalog.onSale(item, player.UserId), "Unavailable" -- pas en vente ; un reçu tardif est quand même attribué
			end)
		end
	end
	Shop.Init({ items = {}, passes = passes })
	Receipts.Start()
	Perks.start()
end

return ShopService
