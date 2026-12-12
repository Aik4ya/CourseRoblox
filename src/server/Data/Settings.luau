--!strict
-- Réglages du joueur (IMP-063), sauvegardés avec ses données. Le client envoie (réglage, oui/non ou volume) ;
-- le serveur vérifie le nom et le type, enregistre, puis publie la valeur en attribut « Set<Nom> »
-- du joueur, que l'interface lit. Aucun réglage ne touche au jeu côté serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.LihFolk.Net)
local PlayerStore = require(script.Parent.PlayerStore)

local Settings = {}

-- Valeur par défaut de chaque réglage. Nouveau réglage : une ligne ici, les vieilles sauvegardes la reçoivent.
local DEFAULTS: { [string]: boolean | number } = {
	Calm = false, -- moins d'animations dans les menus
	Hints = true, -- rappel des contrôles au départ d'une course
	Music = 100, -- volume de la musique, en % (IMP-222)
	Sfx = 100, -- volume des effets sonores, en %
}
local isVolume = Net.T.oneOf({ 0, 25, 50, 75, 100 })

PlayerStore.registerSlice("Settings", function()
	return table.clone(DEFAULTS)
end)

local function publish(player: Player, data: { [string]: any })
	for id, default in DEFAULTS do
		local value = data[id]
		player:SetAttribute("Set" .. id, if type(value) == type(default) then value else default)
	end
end

function Settings.start()
	Net.Listen("Setting", {
		rate = { burst = 6, perSecond = 2 },
		args = {
			Net.T.key(DEFAULTS),
			function(v: any): boolean
				return type(v) == "boolean" or isVolume(v)
			end,
		},
		handler = function(player: Player, id: string, value: boolean | number)
			if type(value) ~= type(DEFAULTS[id]) then
				return
			end
			local data = PlayerStore.slice(player, "Settings")
			if not data then
				return
			end
			data[id] = value
			publish(player, data)
			PlayerStore.markDirty(player)
		end,
	})
	PlayerStore.onLoaded(function(player: Player)
		local data = PlayerStore.slice(player, "Settings")
		if data then
			publish(player, data)
		end
	end)
end

return Settings
