--!strict
-- Liste des joueurs de Roblox (IMP-223) : à côté des pièces (LihFolk Currency), le revenu total de l'enclos par minute et le
-- record de distance en mètres. Affichage seulement ; les valeurs viennent de la sauvegarde et du calcul du Sanctuaire.
-- Relues toutes les INTERVAL secondes : le revenu change aussi tout seul, à la fin d'un boost.

local Players = game:GetService("Players")

local CreatureStore = require(script.Parent.Parent.Creatures.CreatureStore)
local PlayerStore = require(script.Parent.PlayerStore)

local PlayerList = {}

local INCOME, RECORD = "Revenu/min", "Record (m)"
local INTERVAL = 2

local function set(folder: Instance, name: string, value: number)
	local stat = folder:FindFirstChild(name) :: IntValue?
	if not stat then
		local new = Instance.new("IntValue")
		new.Name, new.Parent = name, folder
		stat = new
	end
	(stat :: IntValue).Value = math.round(value)
end

local function refresh(player: Player)
	local folder = player:FindFirstChild("leaderstats") -- créé par Currency quand la sauvegarde est chargée
	local stats = PlayerStore.slice(player, "Stats")
	if folder and stats then
		set(folder, INCOME, (CreatureStore.income(player)))
		set(folder, RECORD, stats.BestDistance)
	end
end

function PlayerList.start()
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				refresh(player)
			end
			task.wait(INTERVAL)
		end
	end)
end

return PlayerList
