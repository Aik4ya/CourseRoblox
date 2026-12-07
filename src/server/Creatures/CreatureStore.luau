--!strict
-- Créatures possédées par le joueur (IMP-050), dans la sauvegarde (PlayerStore).
--
-- Owned : numéro d'exemplaire → { S = espèce, Z = taille (1 à 3), P = true si placé dans l'enclos }.
-- La rareté, le revenu et les capacités se déduisent de CreatureConfig : jamais enregistrés en double.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local PlayerStore = require(script.Parent.Parent.Data.PlayerStore)

local CreatureStore = {}

export type Owned = { S: string, Z: number, P: boolean? }
export type Data = { NextId: number, BagLevel: number, Owned: { [string]: Owned } }

PlayerStore.registerSlice("Creatures", function(): Data
	return { NextId = 1, BagLevel = 1, Owned = {} }
end)

function CreatureStore.data(player: Player): Data?
	return PlayerStore.slice(player, "Creatures") :: Data?
end

function CreatureStore.bagCapacity(player: Player): number
	local data = CreatureStore.data(player)
	return CreatureConfig.bagCapacity(if data then data.BagLevel else 1)
end

-- Ajoute les créatures sécurisées à la collection.
function CreatureStore.add(player: Player, bag: { CreatureConfig.Carried }): boolean
	local data = CreatureStore.data(player)
	if not data then
		return false
	end
	for _, c in bag do
		data.Owned[tostring(data.NextId)] = { S = c.Species, Z = c.Size }
		data.NextId += 1
	end
	PlayerStore.markDirty(player)
	return true
end

function CreatureStore.start()
	PlayerStore.onLoaded(function(player: Player)
		player:SetAttribute("BagCapacity", CreatureStore.bagCapacity(player))
	end)
end

return CreatureStore
