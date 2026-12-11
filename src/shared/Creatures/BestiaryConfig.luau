--!strict
-- Bestiaire (IMP-153) : données partagées client / serveur. Décisions du propriétaire du 2026-12-10 :
--   * une créature est découverte quand le joueur la sécurise pour la première fois ;
--   * une zone est débloquée quand le joueur l'a atteinte en course ;
--   * zone complète : 1 h du revenu d'un exemplaire de chaque créature de la zone (taille Normale), et 5 gemmes ;
--   * une zone sans créatures affiche « Bientôt ».
-- Rien n'est enregistré ici : la liste des créatures vient de CreatureConfig, les noms de zone de BiomeManager.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BiomeManager = require(ReplicatedStorage.Shared.Run.BiomeManager)
local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)

local BestiaryConfig = {}

BestiaryConfig.ZoneCount = 20
BestiaryConfig.RewardMinutes = 60
BestiaryConfig.RewardGems = 5

export type State = { Seen: { [string]: boolean }, Done: { [number]: boolean }, MaxZone: number }

-- Créatures de chaque zone, dans un ordre fixe : rareté, puis identifiant.
local byZone: { { string } } = {}
for zone = 1, BestiaryConfig.ZoneCount do
	byZone[zone] = {}
end
-- Les Secrètes ont leur case à part et ne comptent pas pour « zone complète » (décision du propriétaire du 2026-12-11).
local secrets: { { string } } = {}
for zone = 1, BestiaryConfig.ZoneCount do
	secrets[zone] = {}
end
for id, def in CreatureConfig.Species do
	local into = if def.Rarity == "Secret" then secrets else byZone
	if into[def.Zone] then
		table.insert(into[def.Zone], id)
	end
end
for _, list in secrets do
	table.sort(list)
end
for _, list in byZone do
	table.sort(list, function(a: string, b: string): boolean
		local ra = table.find(CreatureConfig.RarityOrder, CreatureConfig.Species[a].Rarity) or 0
		local rb = table.find(CreatureConfig.RarityOrder, CreatureConfig.Species[b].Rarity) or 0
		return if ra ~= rb then ra < rb else a < b
	end)
end

function BestiaryConfig.species(zone: number): { string }
	return byZone[zone] or {}
end

-- Secrètes de la zone, à montrer à part.
function BestiaryConfig.secrets(zone: number): { string }
	return secrets[zone] or {}
end

function BestiaryConfig.zoneName(zone: number): string
	local entry = BiomeManager.Order[zone]
	return if entry then entry.DisplayName else `Zone {zone}`
end

-- Récompense de complétion : pièces et gemmes.
function BestiaryConfig.reward(zone: number): (number, number)
	local perMinute = 0
	for _, id in BestiaryConfig.species(zone) do
		perMinute += CreatureConfig.income(id, 2)
	end
	return math.round(perMinute * BestiaryConfig.RewardMinutes), BestiaryConfig.RewardGems
end

function BestiaryConfig.seenCount(state: State, zone: number): number
	local n = 0
	for _, id in BestiaryConfig.species(zone) do
		if state.Seen[id] then
			n += 1
		end
	end
	return n
end

-- Attribut « Bestiary » du joueur : « espèce,espèce;zone,zone;zone atteinte ».
function BestiaryConfig.encode(state: State): string
	local seen, done = {}, {}
	for id in state.Seen do
		table.insert(seen, id)
	end
	table.sort(seen)
	for zone in state.Done do
		table.insert(done, tostring(zone))
	end
	table.sort(done)
	return `{table.concat(seen, ",")};{table.concat(done, ",")};{state.MaxZone}`
end

function BestiaryConfig.decode(text: any): State
	local state: State = { Seen = {}, Done = {}, MaxZone = 1 }
	if type(text) ~= "string" then
		return state
	end
	local parts = string.split(text, ";")
	for _, id in string.split(parts[1] or "", ",") do
		if CreatureConfig.Species[id] then
			state.Seen[id] = true
		end
	end
	for _, z in string.split(parts[2] or "", ",") do
		local zone = tonumber(z)
		if zone then
			state.Done[zone] = true
		end
	end
	state.MaxZone = math.clamp(tonumber(parts[3]) or 1, 1, BestiaryConfig.ZoneCount)
	return state
end

return BestiaryConfig
