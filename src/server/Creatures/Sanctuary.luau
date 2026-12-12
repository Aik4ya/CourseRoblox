--!strict
-- Sanctuaire du joueur (IMP-051) : enclos, réserve de pièces et améliorations. Une seule commande réseau.
-- Chaque action vérifie puis modifie la sauvegarde sans jamais rendre la main : ni double versement, ni
-- créature perdue entre deux états. Placer ou retirer ne change que le champ P de l'exemplaire.
--
-- Retour de course (IMP-056, IMP-183) : le joueur porte au hub les blocs scellés qu'il vient de sécuriser (carry), déjà
-- sauvegardés : rien à perdre. En entrant dans son terrain, il les pose ; il les ouvre un par un (Open). La créature
-- prend une place libre de l'enclos, sinon elle reste dans la collection.
-- Attributs publiés : HubBag (blocs portés au hub), Blocks (blocs posés), Pen (créatures placées, pour l'affichage chez tous les clients), BagCapacity, BagLevel, PenLevel,
-- BonusDurationLevel (durée des bonus de course, IMP-069), LuckLevel (IMP-071), GoldLevel (IMP-073), ShieldLevel (IMP-074), GemLevel (IMP-075), EnduranceLevel (P-004).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BonusConfig = require(ReplicatedStorage.Shared.Run.BonusConfig)
local CoinConfig = require(ReplicatedStorage.Shared.Run.CoinConfig)
local Endurance = require(ReplicatedStorage.Shared.Run.Endurance)
local GemConfig = require(ReplicatedStorage.Shared.Run.GemConfig)
local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local Bestiary = require(script.Parent.Bestiary)
local CreatureStore = require(script.Parent.CreatureStore)
local Net = require(ReplicatedStorage.LihFolk.Net)
local PenAppearance = require(ReplicatedStorage.Shared.Shop.PenAppearance)
local PenIncome = require(ReplicatedStorage.Shared.Creatures.PenIncome)
local Perks = require(script.Parent.Parent.Shop.Perks)
local PlayerStore = require(script.Parent.Parent.Data.PlayerStore)
local PlotService = require(script.Parent.Parent.Map.PlotService)
local TutorialService = require(script.Parent.Parent.Tutorial.TutorialService)

type Data = CreatureStore.Data

local Sanctuary = {}

local LIST_LIMIT = 500 -- exemplaires envoyés au menu (placés d'abord, puis les plus rentables)

local CARRY_CHECK = 0.25 -- s entre deux contrôles de position des porteurs
local ENTER_HEIGHT = 30 -- studs au-dessus du sol du terrain
local MAX_BLOCKS = 24 -- blocs posés à la fois, les plus anciens ; les suivants prennent leur place

local penDeposit: any -- message au joueur : blocs posés, puis créature restée dans la collection

local carried: { [Player]: { string } } = {} -- numéros des blocs portés au hub

-- Vitesse au hub (décision du propriétaire du 2026-12-12) : plus vive les mains libres, celle de Roblox avec des blocs sur le dos.
-- La course ne l'utilise pas : elle déplace elle-même le personnage.
local FREE_SPEED, LOADED_SPEED = 20, 16 -- studs/s

local function pace(player: Player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = if carried[player] then LOADED_SPEED else FREE_SPEED
	end
end

local function publishCarried(player: Player, data: Data)
	local bag: { CreatureConfig.Carried } = {}
	for _, id in carried[player] or {} do
		local c = data.Blocks[id]
		if c then
			table.insert(bag, { Species = c.S, Size = c.Z, Variant = c.V, Odds = c.O, Sky = c.K })
		end
	end
	if #bag == 0 then
		carried[player] = nil
	end
	player:SetAttribute("HubBag", CreatureConfig.encodeBag(bag))
	pace(player)
	local ids: { string } = {}
	for id, c in data.Blocks do
		if CreatureConfig.Species[c.S] and not table.find(carried[player] or {}, id) then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		return (tonumber(a) or 0) < (tonumber(b) or 0)
	end)
	for i, id in ids do
		local c = data.Blocks[id]
		ids[i] = `{id}={CreatureConfig.key({ Species = c.S, Size = c.Z, Variant = c.V, Odds = c.O, Sky = c.K })}`
	end
	player:SetAttribute("Blocks", table.concat(ids, ",", 1, math.min(#ids, MAX_BLOCKS)))
	TutorialService.refresh(player) -- blocs portés, posés ou ouverts : l'étape en dépend
end

-- Blocs portés au hub (liste vide : plus rien).
function Sanctuary.carry(player: Player, ids: { string })
	local data = CreatureStore.data(player)
	if data and player.Parent then
		carried[player] = ids
		publishCarried(player, data)
	end
end

local function publish(player: Player, data: Data)
	publishCarried(player, data)
	local out = {}
	for id, c in data.Owned do
		if c.P and CreatureConfig.Species[c.S] then
			table.insert(out, `{id}={CreatureConfig.key({ Species = c.S, Size = c.Z, Variant = c.V, Odds = c.O })}`)
		end
	end
	table.sort(out)
	player:SetAttribute("Pen", table.concat(out, ","))
	player:SetAttribute("BagCapacity", CreatureStore.bagCapacity(player))
	player:SetAttribute("BagLevel", data.BagLevel)
	player:SetAttribute("PenLevel", data.PenLevel)
	player:SetAttribute("BonusDurationLevel", data.BonusLevel)
	player:SetAttribute("LuckLevel", data.LuckLevel)
	player:SetAttribute("GoldLevel", data.GoldLevel)
	player:SetAttribute("ShieldLevel", data.ShieldLevel)
	player:SetAttribute("GemLevel", data.GemLevel)
	player:SetAttribute("EnduranceLevel", data.EnduranceLevel)
	local plot = PlotService.getPlot(player)
	if plot then
		PenAppearance.set(plot, data.PenLevel, player:GetAttribute("CosPen") :: string?)
	end
end

-- État envoyé au menu du joueur.
local function snapshot(player: Player, data: Data): { [string]: any }
	local rate, placed = CreatureStore.income(player)
	local boost = Perks.boost(player)
	local list = {}
	local counts: { [string]: number } = {}
	for id, c in data.Owned do
		if CreatureConfig.Species[c.S] then
			counts[c.S] = (counts[c.S] or 0) + 1
			table.insert(list, { Id = id, S = c.S, Z = c.Z, V = CreatureConfig.variant(c.V).Id, O = c.O or CreatureConfig.defaultOdds(c.S, c.Z, c.V), P = c.P == true, Income = CreatureConfig.income(c.S, c.Z, c.V) })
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
		SecondsLeft = boost.MaxSeconds - data.Accrued,
		Rate = rate,
		Placed = placed,
		PenLevel = data.PenLevel,
		Counts = counts,
		List = list,
	}
end

type Action = (player: Player, data: Data, a: string?, b: string?) -> string -- code : "Ok" ou raison du refus

local function upgrade(field: string, costAt: (level: number) -> number?): Action
	return function(player: Player, data: Data): string
		local level = (data :: any)[field]
		local cost = costAt(level)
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
	-- Remplit l'enclos avec les exemplaires les plus rentables ; les autres restent dans la collection (IMP-188).
	Best = function(_, data): string
		local ids, income = {}, {}
		for id, c in data.Owned do
			c.P = nil
			if CreatureConfig.Species[c.S] then
				table.insert(ids, id)
				income[id] = CreatureConfig.income(c.S, c.Z, c.V)
			end
		end
		table.sort(ids, function(a, b)
			return if income[a] ~= income[b] then income[a] > income[b] else (tonumber(a) or 0) < (tonumber(b) or 0)
		end)
		for i = 1, math.min(#ids, CreatureConfig.penCapacity(data.PenLevel)) do
			data.Owned[ids[i]].P = true
		end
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
	UpgradeBag = upgrade("BagLevel", CreatureConfig.bagCost),
	UpgradePen = upgrade("PenLevel", CreatureConfig.penCost),
	UpgradeBonus = upgrade("BonusLevel", BonusConfig.durationCost),
	UpgradeLuck = upgrade("LuckLevel", CreatureConfig.luckCost),
	UpgradeGold = upgrade("GoldLevel", CoinConfig.goldCost),
	UpgradeShield = upgrade("ShieldLevel", BonusConfig.shieldCost),
	UpgradeGem = upgrade("GemLevel", GemConfig.cost),
	UpgradeEndurance = upgrade("EnduranceLevel", Endurance.cost),
}

local function inOwnPlot(player: Player): boolean
	local plot = PlotService.getPlot(player)
	local floor = plot and plot:FindFirstChild("Floor")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not floor or not floor:IsA("BasePart") or not root or not root:IsA("BasePart") then
		return false
	end
	local at = floor.CFrame:PointToObjectSpace(root.Position)
	return math.abs(at.X) < floor.Size.X / 2 and math.abs(at.Z) < floor.Size.Z / 2 and at.Y > -5 and at.Y < ENTER_HEIGHT
end

-- Pose les blocs portés. Renvoie leur nombre.
local function deposit(player: Player, data: Data): number
	local count = #(carried[player] or {})
	carried[player] = nil
	publishCarried(player, data)
	return count
end

-- Ouvre un bloc posé sur le terrain : sa créature entre dans la collection, et dans l'enclos s'il reste une place.
ACTIONS.Open = function(player, data, a): string
	local c = a and data.Blocks[a]
	if not a or not c or table.find(carried[player] or {}, a) or not inOwnPlot(player) then
		return "Invalid"
	end
	data.Blocks[a] = nil
	data.Owned[a] = c
	if ACTIONS.Place(player, data, a) ~= "Ok" then
		task.delay(5, function()
			penDeposit:Fire(player, 0, 1) -- après la carte de la créature
		end)
	end
	Bestiary.discover(player, { { Species = c.S, Size = c.Z } }) -- première de son espèce : découverte (IMP-153)
	return "Ok"
end

function Sanctuary.start()
	Perks.Changed:Connect(function(player: Player)
		player:SetAttribute("BagCapacity", CreatureStore.bagCapacity(player)) -- Grand sac acheté
	end)
	penDeposit = Net.Push("PenDeposit")
	local function follow(player: Player)
		player.CharacterAdded:Connect(function(character: Model)
			character:WaitForChild("Humanoid", 10)
			pace(player)
		end)
		pace(player)
	end
	Players.PlayerAdded:Connect(follow)
	for _, player in Players:GetPlayers() do
		follow(player)
	end
	if RunService:IsStudio() then
		-- Banc de test : l'attribut TestBlocks du workspace (comme RunBag : « espèce:taille:variante,… ») met ces blocs sur le dos des joueurs.
		workspace:GetAttributeChangedSignal("TestBlocks"):Connect(function()
			local bag = CreatureConfig.decodeBag(workspace:GetAttribute("TestBlocks"))
			for _, player in if #bag > 0 then Players:GetPlayers() else {} do
				Sanctuary.carry(player, CreatureStore.addBlocks(player, bag))
			end
		end)
	end
	task.spawn(function()
		while true do
			task.wait(CARRY_CHECK)
			for player in table.clone(carried) do
				local data = CreatureStore.data(player)
				if not player.Parent or not data then
					carried[player] = nil
				elseif player:GetAttribute("RunState") == "Idle" and inOwnPlot(player) then
					penDeposit:Fire(player, deposit(player, data), 0)
				end
			end
		end
	end)
	local id = Net.T.optional(Net.T.string(12, "^%d+$"))
	Net.Handle("Sanctuary", {
		rate = { burst = 10, perSecond = 5 },
		args = { Net.T.key(ACTIONS), id, id },
		handler = function(player: Player, action: string, a: string?, b: string?)
			local data = CreatureStore.data(player)
			if not data then
				return Net.fail("NotReady")
			end
			PenIncome.settle(data, os.time(), Perks.boost(player)) -- revenus réglés au taux actuel avant tout changement
			local code = ACTIONS[action](player, data, a, b)
			PlayerStore.markDirty(player)
			if code == "Ok" and action ~= "Get" then
				publish(player, data)
				if action == "Collect" or action == "Open" or string.sub(action, 1, 7) == "Upgrade" then
					PlayerStore.saveSoon(player)
				end
			end
			if action == "Get" then
				TutorialService.viewed(player)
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
