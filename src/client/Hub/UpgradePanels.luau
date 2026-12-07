--!strict
-- Panneaux d'amélioration des terrains (Capacité : IMP-059, Enclos : IMP-062). Chacun affiche le niveau du
-- propriétaire du terrain ; le panneau du joueur est aussi le bouton d'achat : clic ou toucher, à courte distance.
-- Le serveur vérifie et débite (commande « Sanctuary »). Un panneau sans entrée dans UPGRADES reste décoratif.
-- Dès que le joueur a assez de pièces, son panneau s'allume, même de loin : fond jaune vif, cadre blanc et main
-- qui battent, prix en bouton vert (règle de tous les panneaux). Les panneaux peuvent être chargés et retirés par Roblox : relus régulièrement.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local Net = require(ReplicatedStorage.LihFolk.Net)
local SanctuaryMenu = require(script.Parent.Parent.Creatures.SanctuaryMenu)

local UpgradePanels = {}

local CLICK_DISTANCE = 25 -- studs
local REFRESH = 0.2 -- s
local MESSAGE_TIME = 1.5 -- s
local AFFORDABLE = Color3.fromRGB(30, 140, 50)
local TOO_EXPENSIVE = Color3.fromRGB(190, 50, 40)
local NEUTRAL = Color3.fromRGB(60, 60, 70)
local WHITE = Color3.new(1, 1, 1)
local LIT = Color3.fromRGB(255, 210, 47) -- fond allumé
local PULSE = TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)

local MESSAGES = { NotEnough = "Pas assez !", MaxLevel = "Maximum" }

type Skill = typeof(MapConfig.UpgradePanels.Skills[1])
type Upgrade = {
	Action: string, -- commande « Sanctuary »
	Level: string, -- attribut du joueur
	Costs: { number },
	Places: (level: number) -> number,
}

local UPGRADES: { [string]: Upgrade } = {
	Capacity = { Action = "UpgradeBag", Level = "BagLevel", Costs = CreatureConfig.BagCosts, Places = CreatureConfig.bagCapacity },
	Pen = { Action = "UpgradePen", Level = "PenLevel", Costs = CreatureConfig.PenCosts, Places = CreatureConfig.penCapacity },
}

local busy = false
local messages: { [string]: { Text: string } } = {} -- par panneau : remplace le prix pendant MESSAGE_TIME

local function setText(gui: Instance, name: string, text: string, color: Color3?)
	local label = gui:FindFirstChild(name, true)
	if label and label:IsA("TextLabel") then
		label.Text = text
		if color then
			label.TextColor3 = color
		end
	end
end

-- Cadre et main, créés une fois par panneau chargé.
local function buildGlow(gui: Instance): Frame
	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BackgroundTransparency = 1
	glow.Size = UDim2.fromScale(1, 1)
	glow.Visible = false
	local edge = Instance.new("Frame")
	edge.BackgroundTransparency = 1
	edge.Position = UDim2.fromOffset(12, 12)
	edge.Size = UDim2.new(1, -24, 1, -24)
	edge.Parent = glow
	local stroke = Instance.new("UIStroke")
	stroke.Color = WHITE
	stroke.Thickness = 10
	stroke.Parent = edge
	local hand = Instance.new("TextLabel")
	hand.BackgroundColor3 = WHITE
	hand.Position = UDim2.fromScale(0.74, 0.31)
	hand.Size = UDim2.fromOffset(80, 80)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = hand
	hand.TextScaled = true
	hand.Text = "👆"
	hand.Parent = glow
	glow.Parent = gui
	TweenService:Create(stroke, PULSE, { Transparency = 0.7 }):Play()
	TweenService:Create(hand, PULSE, { Position = UDim2.fromScale(0.74, 0.25) }):Play()
	return glow
end

local function setReady(gui: Instance, skill: Skill, ready: boolean)
	local glow = (gui:FindFirstChild("Glow") or buildGlow(gui)) :: Frame
	glow.Visible = ready
	local board = gui.Parent
	if board and board:IsA("BasePart") then
		board.Color = if ready then LIT else skill.Color
	end
	local info = gui:FindFirstChild("Info")
	if info and info:IsA("Frame") then
		info.BackgroundColor3 = if ready then AFFORDABLE else WHITE
		info.BackgroundTransparency = if ready then 0 else 0.15
	end
	if ready then
		for _, name in { "Level", "Cost" } do
			local label = gui:FindFirstChild(name, true)
			if label and label:IsA("TextLabel") then
				label.TextColor3 = WHITE
			end
		end
	end
end

local function refreshPanel(plot: Instance, owner: Player?, skill: Skill, upgrade: Upgrade)
	local panel = plot:FindFirstChild("UpgradePanel_" .. skill.Id, true)
	local gui = panel and panel:FindFirstChild("PanelGui", true)
	if not panel or not gui then
		return
	end
	local level = owner and owner:GetAttribute(upgrade.Level)
	local clickable, payable = false, false
	if type(level) == "number" then
		local cost = CreatureConfig.upgradeCost(upgrade.Costs, level)
		local places = upgrade.Places(level)
		setText(gui, "Level", `Niveau {level}`, NEUTRAL)
		setText(gui, "Description", if cost then `{places} → {upgrade.Places(level + 1)} places` else `{places} places`)
		local text = if cost then `{SanctuaryMenu.number(cost)} pièces` else "Maximum"
		if owner == Players.LocalPlayer then
			local coins = Players.LocalPlayer:GetAttribute("Coins")
			clickable = cost ~= nil
			payable = cost ~= nil and type(coins) == "number" and coins >= cost
			local message = messages[skill.Id]
			text = if message then message.Text else text
		end
		setText(gui, "Cost", text, if clickable and not payable then TOO_EXPENSIVE else NEUTRAL)
	else
		setText(gui, "Level", MapConfig.UpgradePanels.LevelText, NEUTRAL)
		setText(gui, "Description", skill.Description)
		setText(gui, "Cost", MapConfig.UpgradePanels.CostText, NEUTRAL)
	end
	setReady(gui, skill, payable)
	local click = panel:FindFirstChild("Buy")
	if clickable and not click then
		local detector = Instance.new("ClickDetector")
		detector.Name = "Buy"
		detector.MaxActivationDistance = CLICK_DISTANCE
		detector.MouseClick:Connect(function()
			UpgradePanels.buy(skill.Id)
		end)
		detector.Parent = panel
	elseif not clickable and click then
		click:Destroy()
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
		local index = plot:GetAttribute("PlotIndex")
		local owner = if type(index) == "number" then owners[index] else nil
		for _, skill in MapConfig.UpgradePanels.Skills do
			local upgrade = UPGRADES[skill.Id]
			if upgrade then
				refreshPanel(plot, owner, skill, upgrade)
			end
		end
	end
end

function UpgradePanels.buy(id: string)
	if busy or Players.LocalPlayer:GetAttribute("RunState") ~= "Idle" then
		return
	end
	busy = true
	local result = Net.Request("Sanctuary", UPGRADES[id].Action)
	busy = false
	local message = { Text = if result.ok then "Amélioré !" else MESSAGES[result.code] or "Réessaie" }
	messages[id] = message
	refresh()
	task.delay(MESSAGE_TIME, function()
		if messages[id] == message then
			messages[id] = nil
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
