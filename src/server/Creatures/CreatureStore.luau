--!strict
-- Créatures possédées par le joueur (IMP-050), dans la sauvegarde (PlayerStore).
--
-- Owned : numéro d'exemplaire → { S = espèce, Z = taille (1 à 3), P = true si placé dans l'enclos, V = variante
-- (absente : Normal), O = « 1 sur N » à la capture (absent : chances de base) }. V et O depuis IMP-169.
-- Blocks : blocs scellés pas encore ouverts (IMP-183), même format que Owned et mêmes numéros ; ouvrir déplace vers Owned.
-- La rareté, le revenu et les capacités se déduisent de CreatureConfig : jamais enregistrés en double.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local PenIncome = require(ReplicatedStorage.Shared.Creatures.PenIncome)
local PlayerStore = require(script.Parent.Parent.Data.PlayerStore)
local Perks = require(script.Parent.Parent.Shop.Perks)

local CreatureStore = {}

-- Reserve, Accrued, Since : voir PenIncome. BonusLevel : durée des bonus de course, à partir de 0 (IMP-069).
-- LuckLevel : chance, à partir de 0 (IMP-071). GoldLevel : Gold des pièces de course, à partir de 0 (IMP-073).
-- ShieldLevel : charges du bouclier, à partir de 1 (IMP-074). GemLevel : chance de gemmes, à partir de 0 (IMP-075).
-- EnduranceLevel : Endurance face au gardien, à partir de 0 (P-004).
export type Data = PenIncome.Pen & { NextId: number, BagLevel: number, PenLevel: number, BonusLevel: number, LuckLevel: number, GoldLevel: number, ShieldLevel: number, GemLevel: number, EnduranceLevel: number, Blocks: { [string]: PenIncome.Owned } }

PlayerStore.registerSlice("Creatures", function(): Data
	return { NextId = 1, BagLevel = 1, PenLevel = 1, BonusLevel = 0, LuckLevel = 0, GoldLevel = 0, ShieldLevel = 1, GemLevel = 0, EnduranceLevel = 0, Owned = {}, Reserve = 0, Accrued = 0, Since = 0, Blocks = {} }
end)

function CreatureStore.data(player: Player): Data?
	return PlayerStore.slice(player, "Creatures") :: Data?
end

function CreatureStore.bagCapacity(player: Player): number
	local data = CreatureStore.data(player)
	return CreatureConfig.bagCapacity(if data then data.BagLevel else 1) + Perks.bagBonus(player) -- Grand sac (IMP-178)
end

-- Pièces par minute de l'enclos, avantages compris (IMP-178), et nombre de créatures placées.
function CreatureStore.income(player: Player): (number, number)
	local data = CreatureStore.data(player)
	if not data then
		return 0, 0
	end
	local rate, placed = PenIncome.rate(data.Owned)
	local boost = Perks.boost(player)
	return rate * boost.Mult * (if boost.BoostUntil > os.time() then 2 else 1), placed
end

function CreatureStore.luck(player: Player): number
	local data = CreatureStore.data(player)
	return if data then data.LuckLevel else 0
end

function CreatureStore.gold(player: Player): number
	local data = CreatureStore.data(player)
	return if data then data.GoldLevel else 0
end

function CreatureStore.gem(player: Player): number
	local data = CreatureStore.data(player)
	return if data then data.GemLevel else 0
end

function CreatureStore.endurance(player: Player): number
	local data = CreatureStore.data(player)
	return if data then data.EnduranceLevel else 0
end

-- Ajoute les blocs sécurisés et renvoie leurs numéros (vide si la sauvegarde n'est pas prête).
function CreatureStore.addBlocks(player: Player, bag: { CreatureConfig.Carried }): { string }
	local data = CreatureStore.data(player)
	local ids: { string } = {}
	if not data then
		return ids
	end
	for _, c in bag do
		local id = tostring(data.NextId)
		local variant = CreatureConfig.variant(c.Variant).Id
		data.Blocks[id] = { S = c.Species, Z = c.Size, V = if variant ~= "Normal" then variant else nil, O = c.Odds, K = c.Sky }
		table.insert(ids, id)
		data.NextId += 1
	end
	PlayerStore.markDirty(player)
	return ids
end

return CreatureStore
