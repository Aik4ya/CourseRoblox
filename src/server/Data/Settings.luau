--!strict
-- Réglages du joueur (IMP-063), sauvegardés avec ses données. Le client envoie (réglage, oui/non) ;
-- le serveur vérifie le nom et le type, enregistre, puis publie la valeur en attribut « Set<Nom> »
-- du joueur, que l'interface lit. Aucun réglage ne touche au jeu côté serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.LihFolk.Net)
local PlayerStore = require(script.Parent.PlayerStore)

local Settings = {}

-- Valeur par défaut de chaque réglage. Nouveau réglage : une ligne ici, les vieilles sauvegardes la reçoivent.
local DEFAULTS = {
	Calm = false, -- moins d'animations dans les menus
	Hints = true, -- rappel des contrôles au départ d'une course
}

PlayerStore.registerSlice("Settings", function()
	return table.clone(DEFAULTS)
end)

local function publish(player: Player, data: { [string]: boolean })
	for id, default in DEFAULTS do
		local value = data[id]
		player:SetAttribute("Set" .. id, if type(value) == "boolean" then value else default)
	end
end

function Settings.start()
	Net.Listen("Setting", {
		rate = { burst = 6, perSecond = 2 },
		args = { Net.T.key(DEFAULTS), Net.T.boolean },
		handler = function(player: Player, id: string, value: boolean)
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
