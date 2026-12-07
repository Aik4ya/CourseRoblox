--!strict
-- Créatures possédées par le joueur (IMP-050), dans la sauvegarde (PlayerStore).
--
-- Owned : numéro d'exemplaire → { S = espèce, Z = taille (1 à 3), P = true si placé dans l'enclos }.
-- La rareté, le revenu et les capacités se déduisent de CreatureConfig : jamais enregistrés en double.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local PenIncome = require(ReplicatedStorage.Shared.Creatures.PenIncome)
local PlayerStore = require(script.Parent.Parent.Data.PlayerStore)

local CreatureStore = {}

-- Reserve, Accrued, Since : voir PenIncome.
export type Data = PenIncome.Pen & { NextId: number, BagLevel: number, PenLevel: number }

PlayerStore.registerSlice("Creatures", function(): Data
	return { NextId = 1, BagLevel = 1, PenLevel = 1, Owned = {}, Reserve = 0, Accrued = 0, Since = 0 }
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

return CreatureStore
