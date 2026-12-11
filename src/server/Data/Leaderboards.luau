--!strict
-- Classements mondiaux du hub (IMP-176) : module Leaderboard de LihFolk, installé tel quel (LihFolk/Leaderboard).
--   * BestDistance : record de distance en une course (Stats.BestDistance, mètres).
--   * TopEarners : pièces gagnées avec les créatures, toutes collectes confondues (Stats.SanctuaryCoins).
-- La sauvegarde reste la vérité ; les OrderedDataStores ne sont qu'un index. LihFolk écrit toutes les 120 s si la
-- valeur a changé, et au départ du joueur ; il lit le top une fois par 120 s et par serveur. Studio utilise des
-- classements « _STUDIO » séparés. Les noms de magasins ne doivent plus changer une fois le jeu publié.

local Leaderboard = require(script.Parent.Parent.LihFolk.Leaderboard)
local PlayerData = require(script.Parent.Parent.LihFolk.PlayerData)
local LeaderboardBuilder = require(script.Parent.Parent.Map.LeaderboardBuilder)

local Leaderboards = {}

local TOP = 10 -- lignes des panneaux
local PAINT_SECONDS = 15 -- relit le cache local de LihFolk (aucune requête DataStore)

local function stat(key: string): (Player, PlayerData.Profile) -> number
	return function(_player: Player, profile: PlayerData.Profile): number
		return profile.Data.Stats[key] or 0
	end
end

-- À appeler avant PlayerStore.start : déclare la partie « Leaderboards » de la sauvegarde.
function Leaderboards.start()
	Leaderboard.Init({
		boards = {
			BestDistance = { storeName = "LB_BestDistance_v1", period = "all", source = stat("BestDistance"), topN = TOP },
			TopEarners = { storeName = "LB_CreatureCoins_v1", period = "all", source = stat("SanctuaryCoins"), topN = TOP },
		},
	})
	task.spawn(function()
		while true do
			for _, id in { "BestDistance", "TopEarners" } do
				local rows = {}
				for _, row in Leaderboard.GetRows(id) do
					table.insert(rows, { name = row.displayName, value = row.value })
				end
				LeaderboardBuilder.fill(id, rows)
			end
			task.wait(PAINT_SECONDS)
		end
	end)
end

return Leaderboards
