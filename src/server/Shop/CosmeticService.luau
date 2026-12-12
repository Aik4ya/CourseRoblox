--!strict
-- Cosmétiques (IMP-207), côté serveur : seul endroit qui vend (pièces ou gemmes) et équipe un cosmétique.
-- Le client n'envoie qu'un identifiant ; prix, zone atteinte et possession sont vérifiés ici.
-- Sauvegarde (partie « Cosmetics ») : Owned[identifiant] = true ; Equipped[famille] = identifiant.
-- Publié en attributs du joueur (Cosmetics.attribute, OwnedAttribute) : tous les clients voient les modèles équipés.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Cosmetics = require(ReplicatedStorage.Shared.Shop.Cosmetics)
local Net = require(ReplicatedStorage.LihFolk.Net)
local Bestiary = require(script.Parent.Parent.Creatures.Bestiary)
local PlayerStore = require(script.Parent.Parent.Data.PlayerStore)
local PenAppearance = require(ReplicatedStorage.Shared.Shop.PenAppearance)
local PlotService = require(script.Parent.Parent.Map.PlotService)

local CosmeticService = {}

type Data = { Owned: { [string]: boolean }, Equipped: { [string]: string } }

PlayerStore.registerSlice("Cosmetics", function(): Data
	return { Owned = {}, Equipped = {} }
end)

local function data(player: Player): Data?
	return PlayerStore.slice(player, "Cosmetics") :: Data?
end

-- Habille le terrain du joueur avec l'enclos équipé (Sanctuary le refait quand l'enclos change de niveau).
local function dress(player: Player)
	local plot = PlotService.getPlot(player)
	if plot then
		PenAppearance.set(plot, (player:GetAttribute("PenLevel") :: number?) or 1, player:GetAttribute("CosPen") :: string?)
	end
end

local function publish(player: Player, d: Data)
	local owned = {}
	for id in d.Owned do
		if Cosmetics.Items[id] then
			table.insert(owned, id)
		end
	end
	table.sort(owned)
	player:SetAttribute(Cosmetics.OwnedAttribute, table.concat(owned, ","))
	for _, kind in Cosmetics.Kinds do
		local id = d.Equipped[kind]
		local item = if id then Cosmetics.Items[id] else nil
		player:SetAttribute(Cosmetics.attribute(kind), if item and item.Kind == kind and d.Owned[id] then id else "")
	end
	dress(player)
end

-- Achat : jamais équipé automatiquement (choix du propriétaire). Ne rend pas la main entre le paiement et la livraison.
local function buy(player: Player, id: string): Net.Result
	local d = data(player)
	local item = Cosmetics.Items[id]
	if not d then
		return Net.fail("NotReady")
	elseif d.Owned[id] then
		return Net.fail("AlreadyOwned")
	elseif Bestiary.maxZone(player) < item.Zone then
		return Net.fail("Locked")
	end
	local spend = if item.Currency == "Gems" then PlayerStore.spendGems else PlayerStore.spend
	if not spend(player, item.Price, `cosmetic:{id}`) then
		return Net.fail("NotEnough")
	end
	d.Owned[id] = true
	PlayerStore.markDirty(player)
	publish(player, d)
	PlayerStore.saveSoon(player)
	return Net.ok()
end

-- Équipe un modèle possédé, ou le retire s'il est déjà équipé.
local function toggle(player: Player, id: string): Net.Result
	local d = data(player)
	if not d then
		return Net.fail("NotReady")
	elseif not d.Owned[id] then
		return Net.fail("NotOwned")
	end
	local kind = Cosmetics.Items[id].Kind
	d.Equipped[kind] = if d.Equipped[kind] == id then nil :: any else id
	PlayerStore.markDirty(player)
	publish(player, d)
	return Net.ok()
end

function CosmeticService.start()
	local id = { Net.T.key(Cosmetics.Items) }
	Net.Handle("Cosmetics.Buy", { rate = { burst = 4, perSecond = 1 }, args = id, handler = buy })
	Net.Handle("Cosmetics.Toggle", { rate = { burst = 8, perSecond = 3 }, args = id, handler = toggle })
	PlayerStore.onLoaded(function(player: Player)
		local d = data(player)
		if d then
			publish(player, d)
		end
	end)
	if RunService:IsStudio() then
		-- Banc de test : montre un modèle sans l'acheter ni le sauvegarder (attribut TestCosmetic du workspace).
		workspace:GetAttributeChangedSignal("TestCosmetic"):Connect(function()
			local item = Cosmetics.Items[tostring(workspace:GetAttribute("TestCosmetic"))]
			if item then
				for _, player in Players:GetPlayers() do
					player:SetAttribute(Cosmetics.attribute(item.Kind), workspace:GetAttribute("TestCosmetic"))
					dress(player)
				end
			end
		end)
		-- Banc de test : verse des gemmes à tous les joueurs (attribut TestGems du workspace), sauvegarde de Studio seulement.
		workspace:GetAttributeChangedSignal("TestGems"):Connect(function()
			local amount = workspace:GetAttribute("TestGems")
			if type(amount) == "number" and amount > 0 then
				for _, player in Players:GetPlayers() do
					PlayerStore.earnGems(player, amount)
				end
				workspace:SetAttribute("TestGems", 0)
			end
		end)
	end
end

return CosmeticService
