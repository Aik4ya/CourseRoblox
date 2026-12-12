--!strict
-- Avantages achetés en Robux (IMP-178) : Game Passes (VIP, Grand sac, Gold × 2, Réserve 48 h) et boosts à durée.
-- Un Game Pass est permanent : dès que Roblox le confirme (LihFolk Shop), il est aussi noté dans la sauvegarde, pour
-- valoir tout de suite à la reconnexion (le cache de Roblox met quelques secondes). Les boosts sont des heures de fin
-- (os.time) ; un nouvel achat rallonge la durée restante.
-- Avant tout changement qui touche aux revenus, la réserve de l'enclos est réglée au taux d'avant : un avantage ne
-- vaut jamais pour une période passée.
-- Attributs publiés pour l'interface : PerkVIP, PerkBigBag, PerkGold2x, PerkReserve48, PerkStarter, BoostUntil, LuckUntil.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShopCatalog = require(ReplicatedStorage.Shared.Shop.ShopCatalog)
local PenIncome = require(ReplicatedStorage.Shared.Creatures.PenIncome)
local Signal = require(ReplicatedStorage.LihFolk.Signal)
local PlayerStore = require(script.Parent.Parent.Data.PlayerStore)
local Shop = require(script.Parent.Parent.LihFolk.Shop)

local Perks = {}
Perks.Changed = Signal.new() -- (player) : un avantage a changé (capacité du sac, revenus…)

export type Data = { VIP: boolean, BigBag: boolean, Gold2x: boolean, Reserve48: boolean, BoostUntil: number, LuckUntil: number, Starter: boolean }
local PASSES = { "VIP", "BigBag", "Gold2x", "Reserve48" }

PlayerStore.registerSlice("Perks", function()
	return { VIP = false, BigBag = false, Gold2x = false, Reserve48 = false, BoostUntil = 0, LuckUntil = 0, Starter = false }
end)

local function data(player: Player): Data?
	return PlayerStore.slice(player, "Perks") :: Data?
end

function Perks.has(player: Player, pass: string): boolean
	local d = data(player)
	return (d ~= nil and (d :: any)[pass] == true) or Shop.OwnsPass(player, pass)
end

-- Réglages de la réserve de l'enclos, d'après la sauvegarde seule : un pass n'y entre qu'après le règlement de la
-- réserve au taux d'avant (markPass).
function Perks.boostOf(d: Data?): PenIncome.Boost
	return {
		Mult = if d and d.VIP then ShopCatalog.IncomeMult else 1,
		BoostUntil = if d then d.BoostUntil else 0,
		MaxSeconds = if d and d.Reserve48 then ShopCatalog.ReserveHours * 3600 else PenIncome.MaxSeconds,
	}
end

function Perks.boost(player: Player): PenIncome.Boost
	return Perks.boostOf(data(player))
end

function Perks.bagBonus(player: Player): number
	return if Perks.has(player, "BigBag") then ShopCatalog.BagBonus else 0
end

function Perks.goldMult(player: Player): number
	return if Perks.has(player, "Gold2x") then ShopCatalog.GoldMult else 1
end

function Perks.luckActive(player: Player): boolean
	local d = data(player)
	return d ~= nil and d.LuckUntil > os.time()
end

-- Règle la réserve de l'enclos au taux actuel (avant un changement d'avantage).
local function settle(profileData: { [string]: any })
	local pen = profileData.Creatures
	if pen then
		PenIncome.settle(pen, os.time(), Perks.boostOf(profileData.Perks))
	end
end

local function publish(player: Player)
	local d = data(player)
	if not d then
		return
	end
	for _, pass in PASSES do
		if Shop.OwnsPass(player, pass) and (d :: any)[pass] == false then
			-- confirmé par Roblox : noté dans la sauvegarde, après le règlement de la réserve au taux d'avant
			settle({ Creatures = PlayerStore.slice(player, "Creatures"), Perks = d });
			(d :: any)[pass] = true
			PlayerStore.markDirty(player)
		end
		player:SetAttribute("Perk" .. pass, Perks.has(player, pass))
	end
	player:SetAttribute("BoostUntil", d.BoostUntil)
	player:SetAttribute("LuckUntil", d.LuckUntil)
	player:SetAttribute("PerkStarter", d.Starter)
	Perks.Changed:Fire(player)
end

-- Achat d'un Developer Product (appelé par Receipts dans l'écriture de l'achat : sans rendre la main).
function Perks.grantProduct(player: Player, profileData: { [string]: any }, key: string, addGems: (number) -> boolean): boolean
	local item = ShopCatalog.Items[key]
	local d = profileData.Perks :: Data?
	if not item or not d then
		return false
	end
	if item.Gems and not addGems(item.Gems + (item.Bonus or 0)) then
		return false
	end
	local now = os.time()
	if item.Minutes and item.PaidRandom then -- boost de chance
		d.LuckUntil = math.max(d.LuckUntil, now) + item.Minutes * 60
	elseif item.Minutes then -- boost de revenus
		settle(profileData)
		d.BoostUntil = math.max(d.BoostUntil, now) + item.Minutes * 60
	end
	if key == "Starter" then
		d.Starter = true -- l'effet exclusif viendra avec les cosmétiques
	end
	task.defer(publish, player)
	return true
end

function Perks.start()
	Shop.PassChanged:Connect(publish)
	PlayerStore.onLoaded(publish)
end

return Perks
