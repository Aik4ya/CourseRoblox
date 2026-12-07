--!strict
-- Panneaux « Capacité » des terrains (IMP-059). Chacun affiche le niveau de sac du propriétaire du terrain ;
-- le panneau du joueur est aussi le bouton d'achat : clic ou toucher, à courte distance.
-- Le serveur vérifie et débite (commande « Sanctuary », action UpgradeBag).
-- À portée de clic (IMP-060), il s'allume : fond jaune vif, cadre blanc et main qui battent, prix en bouton coloré.
-- Vert : amélioration payable. Les panneaux peuvent être chargés et retirés par Roblox : relus régulièrement.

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
local LIT = Color3.fromRGB(255, 235, 50) -- fond allumé
local PULSE = TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)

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

local function setReady(gui: Instance, ready: boolean, color: Color3)
	local glow = (gui:FindFirstChild("Glow") or buildGlow(gui)) :: Frame
	glow.Visible = ready
	local board = gui.Parent
	if board and board:IsA("BasePart") then
		board.Color = if ready then skill.Color:Lerp(LIT, 0.7) else skill.Color
	end
	local info = gui:FindFirstChild("Info")
	if info and info:IsA("Frame") then
		info.BackgroundColor3 = if ready then color else WHITE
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

-- Même distance que le ClickDetector : personnage → panneau.
local function inReach(gui: Instance): boolean
	local board = gui.Parent
	local character = Players.LocalPlayer.Character
	if not character or not board or not board:IsA("BasePart") or Players.LocalPlayer:GetAttribute("RunState") ~= "Idle" then
		return false
	end
	return (character:GetPivot().Position - board.Position).Magnitude < CLICK_DISTANCE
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
		local color, upgradable = NEUTRAL, false
		if type(level) == "number" then
			local cost = CreatureConfig.upgradeCost(CreatureConfig.BagCosts, level)
			local places = CreatureConfig.bagCapacity(level)
			setText(gui, "Level", `Niveau {level}`, NEUTRAL)
			setText(gui, "Description", if cost then `{places} → {CreatureConfig.bagCapacity(level + 1)} places` else `{places} places`)
			if mine and cost then
				upgradable = true
				local coins = Players.LocalPlayer:GetAttribute("Coins")
				color = if type(coins) == "number" and coins >= cost then AFFORDABLE else TOO_EXPENSIVE
			end
			setText(gui, "Cost", if mine and message then message elseif cost then `{SanctuaryMenu.number(cost)} pièces` else "Maximum", color)
		else
			setText(gui, "Level", MapConfig.UpgradePanels.LevelText, NEUTRAL)
			setText(gui, "Description", skill.Description)
			setText(gui, "Cost", MapConfig.UpgradePanels.CostText, NEUTRAL)
		end
		setReady(gui, upgradable and inReach(gui), color)
		local click = panel:FindFirstChild("Buy")
		if upgradable and not click then
			local detector = Instance.new("ClickDetector")
			detector.Name = "Buy"
			detector.MaxActivationDistance = CLICK_DISTANCE
			detector.MouseClick:Connect(UpgradePanels.buy)
			detector.Parent = panel
		elseif not upgradable and click then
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
