--!strict
-- Départ au choix (P-004, décision du propriétaire du 2026-12-11) : fenêtre ouverte à l'approche de la ligne de
-- départ. Un bouton par zone permise (de la zone 1 jusqu'à 5 zones avant la meilleure). Le serveur valide le choix
-- (RunStartZone) et le publie dans l'attribut RunStartZone.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.LihFolk.Net)
local BestiaryConfig = require(ReplicatedStorage.Shared.Creatures.BestiaryConfig)
local BiomeManager = require(ReplicatedStorage.Shared.Run.BiomeManager)
local CheckpointConfig = require(ReplicatedStorage.Shared.Run.CheckpointConfig)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)
local Toy = require(ReplicatedStorage.Shared.UI.Toy)
local K, S, M = Toy.K, Toy.S, Toy.M

local StartMenu = {}

local COLS, BTN_W, BTN_H, GAP = 5, 150, 96, 14
local W = 30 * 2 + COLS * BTN_W + (COLS - 1) * GAP

-- Zone de départ la plus loin permise pour ce joueur.
function StartMenu.maxStart(): number
	return CheckpointConfig.maxStart(BestiaryConfig.decode(Players.LocalPlayer:GetAttribute("Bestiary")).MaxZone)
end

-- Ouvre la fenêtre (reconstruite à chaque fois : la meilleure zone peut avoir changé).
function StartMenu.open()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("StartMenu")
	if old then
		old:Destroy()
	end
	local count = StartMenu.maxStart()
	local rows = math.ceil(count / COLS)
	local top = K.HH + 26
	local H = top + rows * BTN_H + (rows - 1) * GAP + 30
	local gui, pop = K.shell({ name = "StartMenu", parent = playerGui, W = W, H = H, order = 25, title = "Départ", titleW = 380, icon = Assets.Shoe, head = Toy.PURPLE })
	local chosen = player:GetAttribute("RunStartZone")
	chosen = if type(chosen) == "number" then math.min(chosen, count) else 1
	for zone = 1, count do
		local i = zone - 1
		local x, y = 30 + (i % COLS) * (BTN_W + GAP), top + (i // COLS) * (BTN_H + GAP)
		local b = K.button(pop, "Zone" .. zone, UDim2.fromOffset(x, y), Vector2.new(BTN_W, BTN_H), if zone == chosen then K.C.buy else Toy.SLATE, nil, nil, 4)
		M.text(b, `ZONE {zone}`, 30, { name = "Label", anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromOffset(BTN_W / 2, 34), size = UDim2.fromOffset(BTN_W - 16, 36), z = 8 })
		local entry = BiomeManager.Order[zone]
		local name = M.text(b, if entry then entry.DisplayName else "", 16, { name = "Biome", anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromOffset(BTN_W / 2, 70), size = UDim2.fromOffset(BTN_W - 16, 24), z = 8, color = Toy.CREAM })
		name.TextScaled = true
		M.new("UITextSizeConstraint", name, { MaxTextSize = 16 })
		S.press(b, function()
			Net.Send("RunStartZone", zone)
			gui:SetAttribute("Open", false)
		end, 1.04)
	end
	K.finish(gui, nil, playerGui)
	S.window(gui, Vector2.new(W, H))
	gui:SetAttribute("Open", true)
end

function StartMenu.close()
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("StartMenu")
	if gui then
		gui:SetAttribute("Open", false)
	end
end

return StartMenu
