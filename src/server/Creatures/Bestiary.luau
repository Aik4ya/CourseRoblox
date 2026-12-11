--!strict
-- Bestiaire (IMP-153), côté serveur : seul endroit qui découvre une créature, débloque une zone ou verse une
-- récompense de complétion. Le client ne fait que lire l'attribut « Bestiary » et recevoir les nouvelles.
--
-- Sauvegarde (partie « Bestiary ») : Seen[espèce] = true ; Done[« zone »] = true (clé texte : un tableau à trous ne se
-- sauvegarde pas) ; MaxZone : zone la plus loin atteinte ; Migrated : anciennes sauvegardes déjà rattrapées.
-- Une créature déjà vue est ignorée, une zone déjà récompensée ne l'est plus jamais.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BestiaryConfig = require(ReplicatedStorage.Shared.Creatures.BestiaryConfig)
local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local Net = require(ReplicatedStorage.LihFolk.Net)
local CreatureStore = require(script.Parent.CreatureStore)
local PlayerStore = require(script.Parent.Parent.Data.PlayerStore)

local Bestiary = {}

type Data = { Seen: { [string]: boolean }, Done: { [string]: boolean }, MaxZone: number, Migrated: boolean }

PlayerStore.registerSlice("Bestiary", function(): Data
	return { Seen = {}, Done = {}, MaxZone = 1, Migrated = false }
end)

local news = Net.Push("BestiaryNews")

local function data(player: Player): Data?
	return PlayerStore.slice(player, "Bestiary") :: Data?
end

local function publish(player: Player, d: Data)
	local done: { [number]: boolean } = {}
	for key in d.Done do
		local zone = tonumber(key)
		if zone then
			done[zone] = true
		end
	end
	player:SetAttribute("Bestiary", BestiaryConfig.encode({ Seen = d.Seen, Done = done, MaxZone = d.MaxZone }))
end

-- Zones dont toutes les créatures sont vues : marquées et récompensées une seule fois.
local function complete(player: Player, d: Data): boolean
	local changed = false
	for zone = 1, BestiaryConfig.ZoneCount do
		local list = BestiaryConfig.species(zone)
		local key = tostring(zone)
		if #list == 0 or d.Done[key] or BestiaryConfig.seenCount({ Seen = d.Seen, Done = {}, MaxZone = 1 }, zone) < #list then
			continue
		end
		d.Done[key] = true -- avant de verser : jamais deux fois, même si le versement échoue
		changed = true
		local coins, gems = BestiaryConfig.reward(zone)
		PlayerStore.earn(player, coins, "Bestiary")
		PlayerStore.earnGems(player, gems, "Bestiary")
		news:Fire(player, "Complete", zone, coins, gems)
	end
	return changed
end

local function save(player: Player, d: Data)
	complete(player, d)
	publish(player, d)
	PlayerStore.markDirty(player)
	PlayerStore.saveSoon(player)
end

-- Créatures sécurisées : les nouvelles espèces sont découvertes (une notification chacune).
function Bestiary.discover(player: Player, bag: { CreatureConfig.Carried })
	local d = data(player)
	if not d then
		return
	end
	local found: { string } = {}
	for _, c in bag do
		if CreatureConfig.Species[c.Species] and not d.Seen[c.Species] then
			d.Seen[c.Species] = true
			table.insert(found, c.Species)
		end
	end
	if #found == 0 then
		return
	end
	news:Fire(player, "Discover", table.concat(found, ","))
	save(player, d)
end

-- Zone la plus loin atteinte (départ au choix, P-004).
function Bestiary.maxZone(player: Player): number
	local d = data(player)
	return if d then d.MaxZone else 1
end

-- Fin de course : la zone atteinte est débloquée (distance validée par le serveur).
function Bestiary.reach(player: Player, zone: number)
	local d = data(player)
	if not d or zone <= d.MaxZone then
		return
	end
	d.MaxZone = math.clamp(zone, 1, BestiaryConfig.ZoneCount)
	publish(player, d)
	PlayerStore.markDirty(player)
end

function Bestiary.start()
	if RunService:IsStudio() then
		-- Banc de test : l'attribut TestBestiaryGive du workspace (« espèce,espèce ») les fait sécuriser par tous les joueurs.
		workspace:GetAttributeChangedSignal("TestBestiaryGive"):Connect(function()
			local list = workspace:GetAttribute("TestBestiaryGive")
			if type(list) ~= "string" or list == "" then
				return
			end
			local bag: { CreatureConfig.Carried } = {}
			for _, id in string.split(list, ",") do
				table.insert(bag, { Species = id, Size = 2 })
			end
			for _, player in Players:GetPlayers() do
				Bestiary.discover(player, bag)
			end
			workspace:SetAttribute("TestBestiaryGive", "")
		end)
	end
	PlayerStore.onLoaded(function(player: Player)
		local d = data(player)
		if not d then
			return
		end
		if not d.Migrated then
			-- Sauvegarde d'avant le Bestiaire : les créatures possédées sont découvertes, leur zone est débloquée.
			d.Migrated = true
			local owned = CreatureStore.data(player)
			for _, c in (if owned then owned.Owned else {}) :: { [string]: { S: string } } do
				local def = CreatureConfig.Species[c.S]
				if def then
					d.Seen[c.S] = true
					d.MaxZone = math.max(d.MaxZone, def.Zone)
				end
			end
			PlayerStore.markDirty(player)
		end
		if complete(player, d) then
			PlayerStore.markDirty(player)
		end
		publish(player, d)
	end)
end

return Bestiary
