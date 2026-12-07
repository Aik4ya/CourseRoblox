--!strict
-- Panneaux « Capacité » des terrains (IMP-059). Chacun affiche le niveau de sac du propriétaire du terrain ;
-- le panneau du joueur est aussi le bouton d'achat : clic ou toucher, à courte distance.
-- Le serveur vérifie et débite (commande « Sanctuary », action UpgradeBag).
-- Vert : amélioration payable. Les panneaux peuvent être chargés et retirés par Roblox : relus régulièrement.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local Net = require(ReplicatedStorage.LihFolk.Net)
local SanctuaryMenu = require(script.Parent.Parent.Creatures.SanctuaryMenu)

local UpgradePanels = {}

local CLICK_DISTANCE = 25 -- studs
local REFRESH = 0.5 -- s
local MESSAGE_TIME = 1.5 -- s
local AFFORDABLE = Color3.fromRGB(30, 140, 50)
local TOO_EXPENSIVE = Color3.fromRGB(190, 50, 40)
local NEUTRAL = Color3.fromRGB(60, 60, 70)

local MESSAGES = { NotEnough = "Pas assez !", MaxLevel = "Maximum" }

local skill = MapConfig.UpgradePanels.Skills[1] -- Capacité
local busy = false
local message: string? = nil -- remplace le prix pendant MESSAGE_TIME
local messageId = 0

local function setText(gui: Instance, name: string, text: string, color: Color3?)
	local label = gui:FindFirstChild(name, true)
	if label and label:IsA("TextLabel") then
		label.Text = text
		if color then
			label.TextColor3 = color
		end
	end
end

local function refresh()
	local map = workspace:FindFirstChild("Map")
	local plots = map and map:FindFirstChild("Plots")
	if not plots then
		return
	end
	local owners: { [number]: Player } = {}
	for _, player in Players:GetPlayers() do
		local index = player:GetAttribute("PlotIndex")
		if type(index) == "number" then
			owners[index] = player
		end
	end
	for _, plot in plots:GetChildren() do
		local panel = plot:FindFirstChild("UpgradePanel_" .. skill.Id, true)
		local gui = panel and panel:FindFirstChild("PanelGui", true)
		if not panel or not gui then
			continue
		end
		local index = plot:GetAttribute("PlotIndex")
		local owner = if type(index) == "number" then owners[index] else nil
		local level = owner and owner:GetAttribute("BagLevel")
		local mine = owner == Players.LocalPlayer and type(level) == "number"
		if type(level) == "number" then
			local cost = CreatureConfig.upgradeCost(CreatureConfig.BagCosts, level)
			local places = CreatureConfig.bagCapacity(level)
			setText(gui, "Level", `Niveau {level}`)
			setText(gui, "Description", if cost then `{places} → {CreatureConfig.bagCapacity(level + 1)} places` else `{places} places`)
			local color = NEUTRAL
			if mine and cost then
				local coins = Players.LocalPlayer:GetAttribute("Coins")
				color = if type(coins) == "number" and coins >= cost then AFFORDABLE else TOO_EXPENSIVE
			end
			setText(gui, "Cost", if mine and message then message elseif cost then `{SanctuaryMenu.number(cost)} pièces` else "Maximum", color)
		else
			setText(gui, "Level", MapConfig.UpgradePanels.LevelText)
			setText(gui, "Description", skill.Description)
			setText(gui, "Cost", MapConfig.UpgradePanels.CostText, NEUTRAL)
		end
		local click = panel:FindFirstChild("Buy")
		if mine and not click then
			local detector = Instance.new("ClickDetector")
			detector.Name = "Buy"
			detector.MaxActivationDistance = CLICK_DISTANCE
			detector.MouseClick:Connect(UpgradePanels.buy)
			detector.Parent = panel
		elseif not mine and click then
			click:Destroy()
		end
	end
end

function UpgradePanels.buy()
	if busy or Players.LocalPlayer:GetAttribute("RunState") ~= "Idle" then
		return
	end
	busy = true
	local result = Net.Request("Sanctuary", "UpgradeBag")
	busy = false
	message = if result.ok then "Amélioré !" else MESSAGES[result.code] or "Réessaie"
	messageId += 1
	local id = messageId
	refresh()
	task.delay(MESSAGE_TIME, function()
		if messageId == id then
			message = nil
			refresh()
		end
	end)
end

function UpgradePanels.start()
	task.spawn(function()
		while true do
			refresh()
			task.wait(REFRESH)
		end
	end)
end

return UpgradePanels
