--!strict
-- Sanctuaire du joueur (IMP-051) : enclos, réserve de pièces et améliorations. Une seule commande réseau.
-- Chaque action vérifie puis modifie la sauvegarde sans jamais rendre la main : ni double versement, ni
-- créature perdue entre deux états. Placer ou retirer ne change que le champ P de l'exemplaire.
-- Attributs publiés : Pen (créatures placées, pour l'affichage chez tous les clients), BagCapacity.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local CreatureStore = require(script.Parent.CreatureStore)
local Net = require(ReplicatedStorage.LihFolk.Net)
local PenIncome = require(ReplicatedStorage.Shared.Creatures.PenIncome)
local PlayerStore = require(script.Parent.Parent.Data.PlayerStore)

type Data = CreatureStore.Data

local Sanctuary = {}

local LIST_LIMIT = 500 -- exemplaires envoyés au menu (placés d'abord, puis les plus rentables)

local function publish(player: Player, data: Data)
	local out = {}
	for id, c in data.Owned do
		if c.P and CreatureConfig.Species[c.S] then
			table.insert(out, `{id}={c.S}:{c.Z}`)
		end
	end
	table.sort(out)
	player:SetAttribute("Pen", table.concat(out, ","))
	player:SetAttribute("BagCapacity", CreatureConfig.bagCapacity(data.BagLevel))
end

-- État envoyé au menu du joueur.
local function snapshot(player: Player, data: Data): { [string]: any }
	local rate, placed = PenIncome.rate(data.Owned)
	local list = {}
	local counts: { [string]: number } = {}
	for id, c in data.Owned do
		if CreatureConfig.Species[c.S] then
			counts[c.S] = (counts[c.S] or 0) + 1
			table.insert(list, { Id = id, S = c.S, Z = c.Z, P = c.P == true, Income = CreatureConfig.income(c.S, c.Z) })
		end
	end
	table.sort(list, function(a, b)
		if a.P ~= b.P then
			return a.P
		elseif a.Income ~= b.Income then
			return a.Income > b.Income
		end
		return (tonumber(a.Id) or 0) < (tonumber(b.Id) or 0)
	end)
	for i = #list, LIST_LIMIT + 1, -1 do
		list[i] = nil
	end
	return {
		Coins = PlayerStore.coins(player),
		Reserve = data.Reserve,
		SecondsLeft = PenIncome.MaxSeconds - data.Accrued,
		Rate = rate,
		Placed = placed,
		BagLevel = data.BagLevel,
		PenLevel = data.PenLevel,
		Counts = counts,
		List = list,
	}
end

type Action = (player: Player, data: Data, a: string?, b: string?) -> string -- code : "Ok" ou raison du refus

local function upgrade(field: string, costs: { number }): Action
	return function(player: Player, data: Data): string
		local level = (data :: any)[field]
		local cost = CreatureConfig.upgradeCost(costs, level)
		if not cost then
			return "MaxLevel"
		elseif not PlayerStore.spend(player, cost, field) then
			return "NotEnough"
		end
		(data :: any)[field] = level + 1
		return "Ok"
	end
end

local ACTIONS: { [string]: Action } = {
	Get = function(): string
		return "Ok"
	end,
	Place = function(_, data, a): string
		local c = a and data.Owned[a]
		local _, placed = PenIncome.rate(data.Owned)
		if not c or c.P then
			return "Invalid"
		elseif placed >= CreatureConfig.penCapacity(data.PenLevel) then
			return "PenFull"
		end
		c.P = true
		return "Ok"
	end,
	Remove = function(_, data, a): string
		local c = a and data.Owned[a]
		if not c or not c.P then
			return "Invalid"
		end
		c.P = nil
		return "Ok"
	end,
	-- a sort de l'enclos, b prend sa place.
	Swap = function(_, data, a, b): string
		local out, into = a and data.Owned[a], b and data.Owned[b]
		if not out or not into or not out.P or into.P then
			return "Invalid"
		end
		out.P = nil
		into.P = true
		return "Ok"
	end,
	Collect = function(player, data): string
		local amount = PenIncome.available(data)
		if amount < 1 then
			return "Empty"
		elseif not PlayerStore.earn(player, amount, "Sanctuary") then
			return "Error"
		end
		PenIncome.collected(data, amount)
		return "Ok"
	end,
	UpgradeBag = upgrade("BagLevel", CreatureConfig.BagCosts),
	UpgradePen = upgrade("PenLevel", CreatureConfig.PenCosts),
}

function Sanctuary.start()
	local id = Net.T.optional(Net.T.string(12, "^%d+$"))
	Net.Handle("Sanctuary", {
		rate = { burst = 10, perSecond = 5 },
		args = { Net.T.key(ACTIONS), id, id },
		handler = function(player: Player, action: string, a: string?, b: string?)
			local data = CreatureStore.data(player)
			if not data then
				return Net.fail("NotReady")
			end
			PenIncome.settle(data, os.time()) -- revenus réglés au taux actuel avant tout changement
			local code = ACTIONS[action](player, data, a, b)
			PlayerStore.markDirty(player)
			if code == "Ok" and action ~= "Get" then
				publish(player, data)
				if action == "Collect" or action == "UpgradeBag" or action == "UpgradePen" then
					PlayerStore.saveSoon(player)
				end
			end
			local state = snapshot(player, data)
			return if code == "Ok" then Net.ok(state) else Net.fail(code, state)
		end,
	})
	PlayerStore.onLoaded(function(player: Player)
		local data = CreatureStore.data(player)
		if data then
			publish(player, data)
		end
	end)
end

return Sanctuary
