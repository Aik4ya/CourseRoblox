--!strict
-- Sauvegarde et portefeuille du joueur (IMP-049), au-dessus de LihFolk PlayerData et Currency.
--
-- Pièces : la monnaie "Coins" (attribut Coins du joueur). Gemmes, monnaie Premium : "Gems" (attribut Gems, IMP-075). L'origine des gains est comptée
-- à part dans Stats : RunCoins (courses), SanctuaryCoins (sanctuaire) et BestiaryCoins (zones complétées du Bestiaire, IMP-153).
-- Stats.BestDistance : record de distance en une course, en mètres (IMP-176, classement BEST DISTANCE).
-- Studio utilise un magasin séparé (suffixe _STUDIO) : les essais ne touchent jamais les vraies données.
-- StoreName ne doit plus changer une fois le jeu publié. Nouveau champ : valeur par défaut dans la partie
-- concernée, les anciennes sauvegardes sont complétées au chargement sans être écrasées.

local Currency = require(script.Parent.Parent.LihFolk.Currency)
local PlayerData = require(script.Parent.Parent.LihFolk.PlayerData)

local PlayerStore = {}

export type Source = "Run" | "Sanctuary" | "Bestiary"

PlayerData.Configure({ storeName = "GreedrushData_v1", schemaVersion = 1 })
Currency.Init({ currencies = { Coins = { start = 0, paid = false, leaderstat = true }, Gems = { start = 0, paid = true } } }) -- gemmes vendues en Robux (IMP-178)
PlayerData.RegisterSlice("Stats", function()
	return { RunCoins = 0, SanctuaryCoins = 0, BestiaryCoins = 0, BestDistance = 0 }
end)

-- Partie de la sauvegarde d'un autre système : à déclarer au chargement du module, avant start.
function PlayerStore.registerSlice(name: string, makeDefault: () -> any)
	PlayerData.RegisterSlice(name, makeDefault)
end

function PlayerStore.slice(player: Player, name: string): any?
	local profile = PlayerData.Get(player)
	return if profile then profile.Data[name] else nil
end

function PlayerStore.markDirty(player: Player)
	local profile = PlayerData.Get(player)
	if profile then
		PlayerData.MarkDirty(profile)
	end
end

function PlayerStore.onLoaded(handler: (player: Player) -> ())
	PlayerData.Loaded:Connect(handler)
end

function PlayerStore.start()
	PlayerData.Start()
end

function PlayerStore.ready(player: Player): boolean
	return PlayerData.Get(player) ~= nil
end

function PlayerStore.coins(player: Player): number
	return Currency.Get(player, "Coins") or 0
end

-- Verse des pièces. Ne rend jamais la main : l'appelant peut modifier le profil juste avant ou après.
function PlayerStore.earn(player: Player, amount: number, source: Source): boolean
	local profile = PlayerData.Get(player)
	if not profile or not Currency.Add(player, "Coins", amount, source) then
		return false
	end
	local key = source .. "Coins"
	profile.Data.Stats[key] += amount
	return true
end

-- Record de distance sauvegardé, mis à jour avec `meters` s'il le bat. 0 si la sauvegarde n'est pas chargée.
function PlayerStore.recordDistance(player: Player, meters: number): number
	local profile = PlayerData.Get(player)
	if not profile then
		return 0
	end
	local stats = profile.Data.Stats
	if meters > stats.BestDistance then
		stats.BestDistance = meters
		PlayerData.MarkDirty(profile)
	end
	return stats.BestDistance
end

function PlayerStore.earnGems(player: Player, amount: number, source: Source?): boolean
	return Currency.Add(player, "Gems", amount, source or "Run")
end

function PlayerStore.spend(player: Player, amount: number, reason: string): boolean
	return Currency.Spend(player, "Coins", amount, reason)
end

function PlayerStore.spendGems(player: Player, amount: number, reason: string): boolean
	return Currency.Spend(player, "Gems", amount, reason)
end

-- Sauvegarde tout de suite, sans attendre le résultat (la sauvegarde automatique reste le filet).
function PlayerStore.saveSoon(player: Player)
	task.spawn(PlayerData.SaveNowAsync, player)
end

-- `hook` est appelé au départ du joueur, juste avant la dernière sauvegarde.
function PlayerStore.beforeRelease(hook: (player: Player) -> ())
	PlayerData.BeforeRelease(hook)
end

return PlayerStore
