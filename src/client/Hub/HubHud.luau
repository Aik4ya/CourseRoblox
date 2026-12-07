--!strict
-- Interface du hub (IMP-063, style Folk Stud) : gros compteur de pièces en haut à gauche, rangée de boutons à
-- gauche (Sanctuaire, Paramètres) et fenêtre des réglages. Une seule fenêtre ouverte à la fois.
-- Rien n'est affiché pendant une course.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.LihFolk.Net)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)
local SanctuaryMenu = require(script.Parent.Parent.Creatures.SanctuaryMenu)

local HubHud = {}

local SETTINGS = {
	{ id = "Calm", title = "Animations calmes", desc = "Moins de mouvements dans les menus", icon = Assets.Clock, color = UI.COLOR.blue, value = false },
	{ id = "Hints", title = "Aide aux contrôles", desc = "Rappel des touches au départ d'une course", icon = Assets.Shoe, color = UI.COLOR.orange, value = true },
}

function HubHud.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	-- Pièces : gros chiffre en haut à gauche (au centre, il touchait le titre des fenêtres).
	local top = UI.new("ScreenGui", { Name = "HubCoins", ResetOnSpawn = false, DisplayOrder = 9, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets }, playerGui)
	local root = UI.new("Frame", { Name = "Root", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 14, 0, 6), Size = UDim2.fromOffset(360, 80) }, top)
	UI.new("UIScale", { Name = "Fit" }, root)
	local stage = UI.new("Frame", { Name = "Stage", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, root)
	UI.new("UIScale", { Name = "Pop" }, stage)
	UI.sticker(stage, "Icon", Assets.Coin, 40, 40, 64, 5)
	local coins = UI.text(stage, "Coins", "0", 84, 38, 54, 6, UI.WHITE, "left")
	UI.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(UI.COLOR.lime[1], UI.COLOR.lime[2]) }, coins)
	local bump = UI.new("UIScale", { Name = "Bump" }, coins)
	local shown = -1
	local function showCoins()
		local n = (player:GetAttribute("Coins") :: number?) or 0
		UI.setText(coins, UI.number(n))
		if shown >= 0 and n > shown and UI.motion() then
			bump.Scale = 1.2
			TweenService:Create(bump, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
		shown = n
	end
	player:GetAttributeChangedSignal("Coins"):Connect(showCoins)
	showCoins()

	-- Réglages : valeurs publiées par le serveur en attributs « Set<Nom> ».
	local settings = UI.settings(playerGui, "Paramètres", Assets.Settings, SETTINGS)
	local function loadSettings()
		for _, r in SETTINGS do
			local v = player:GetAttribute("Set" .. r.id)
			UI.setSetting(settings, r.id, if type(v) == "boolean" then v else r.value) -- valeur par défaut tant que rien n'est chargé
		end
	end
	for _, r in SETTINGS do
		player:GetAttributeChangedSignal("Set" .. r.id):Connect(loadSettings)
	end
	loadSettings()
	UI.live(settings, {
		toggle = function(id: string)
			local on = not UI.getSetting(settings, id)
			UI.setSetting(settings, id, on) -- tout de suite à l'écran ; le serveur confirme par l'attribut
			Net.Send("Setting", id, on)
			task.delay(1.5, loadSettings) -- si le serveur a refusé (trop vite, sauvegarde pas chargée), on revient à sa valeur
		end,
	})

	-- Une fenêtre à la fois : ouvrir l'une ferme l'autre, rappuyer referme.
	local function open(name: string)
		local sanctuary = SanctuaryMenu.gui
		local settingsOpen = settings:GetAttribute("Open") == true
		if name == "Sanctuary" then
			if settingsOpen then
				UI.show(settings, false)
			end
			SanctuaryMenu.setOpen(not (sanctuary and sanctuary:GetAttribute("Open") == true))
		else
			SanctuaryMenu.setOpen(false)
			UI.show(settings, not settingsOpen)
		end
	end
	local rail = UI.rail(playerGui, "HubRail", {
		{ label = "Sanctuaire", icon = Assets.Paw, color = UI.COLOR.gold, action = "open", arg = "Sanctuary" },
		{ label = "Paramètres", icon = Assets.Settings, color = UI.COLOR.sky, action = "open", arg = "Settings" },
	})
	UI.live(rail, { open = open }, UI.HUD_HEIGHT)
	UI.live(top, nil, UI.HUD_HEIGHT)

	local function showState()
		local idle = player:GetAttribute("RunState") == "Idle"
		rail.Enabled = idle
		top.Enabled = idle
		if not idle and settings:GetAttribute("Open") then
			UI.show(settings, false)
		end
	end
	player:GetAttributeChangedSignal("RunState"):Connect(showState)
	showState()
end

return HubHud
