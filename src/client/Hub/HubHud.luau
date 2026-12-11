--!strict
-- Interface du hub (IMP-063, style Folk Stud) : compteurs de pièces et de gemmes (IMP-075) en haut à gauche, rangée de boutons à
-- gauche (Sanctuaire, Améliorations, Bestiaire (IMP-153), Paramètres) et fenêtre des réglages. Une seule fenêtre ouverte à la fois.
-- Rien n'est affiché pendant une course.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local Net = require(ReplicatedStorage.LihFolk.Net)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)
local SanctuaryMenu = require(script.Parent.Parent.Creatures.SanctuaryMenu)
local GemModel = require(script.Parent.Parent.Run.GemModel)
local UpgradeMenu = require(script.Parent.UpgradeMenu)
local BestiaryMenu = require(script.Parent.Parent.Creatures.BestiaryMenu)
local ShopMenu = require(script.Parent.ShopMenu)

local HubHud = {}

local SHOP_RADIUS = 16 -- studs autour du stand BOUTIQUE

local SETTINGS = {
	{ id = "Calm", title = "Animations calmes", desc = "Moins de mouvements dans les menus", icon = Assets.Calm, color = UI.COLOR.blue, value = false },
	{ id = "Hints", title = "Aide aux contrôles", desc = "Rappel des touches au départ d'une course", icon = Assets.Shoe, color = UI.COLOR.orange, value = true },
}

function HubHud.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	-- Pièces : gros chiffre en haut à gauche (au centre, il touchait le titre des fenêtres).
	local top = UI.new("ScreenGui", { Name = "HubCoins", ResetOnSpawn = false, DisplayOrder = 9, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets }, playerGui)
	local root = UI.new("Frame", { Name = "Root", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 14, 0, 6), Size = UDim2.fromOffset(520, 80) }, top)
	UI.new("UIScale", { Name = "Fit" }, root)
	local stage = UI.new("Frame", { Name = "Stage", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, root)
	UI.new("UIScale", { Name = "Pop" }, stage)
	UI.sticker(stage, "Icon", Assets.Coin, 40, 40, 64, 5)
	local coins = UI.text(stage, "Coins", "0", 84, 38, 54, 6, UI.WHITE, "left")
	UI.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(UI.COLOR.lime[1], UI.COLOR.lime[2]) }, coins)
	local bump = UI.new("UIScale", { Name = "Bump" }, coins)
	-- Gemmes : juste après le nombre de pièces, qui pousse le compteur en grandissant.
	-- Même taille que les pièces (deux compteurs voisins), dégradé violet comme la gemme.
	local gemBox = UI.new("Frame", { Name = "GemBox", BackgroundTransparency = 1, Size = UDim2.fromOffset(160, 80) }, stage)
	GemModel.icon(gemBox, "Icon", 36, 40, 64, 5)
	local gems = UI.text(gemBox, "Gems", "0", 76, 38, 54, 6, UI.WHITE, "left")
	UI.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(UI.COLOR.pink[1], UI.COLOR.purple[1]) }, gems)
	local function placeGems()
		-- TextBounds est en pixels d'écran (après les UIScale) : on revient aux unités du HUD.
		local scale = coins.AbsoluteSize.Y / coins.Size.Y.Offset
		gemBox.Position = UDim2.fromOffset(84 + coins.TextBounds.X / math.max(scale, 0.01) + 22, 0)
	end
	coins:GetPropertyChangedSignal("TextBounds"):Connect(placeGems)
	coins:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeGems)
	local function showGems()
		UI.setText(gems, UI.number((player:GetAttribute("Gems") :: number?) or 0))
	end
	player:GetAttributeChangedSignal("Gems"):Connect(showGems)
	showGems()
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
	placeGems()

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

	-- Améliorations (IMP-069) : le bouton bat et porte un « ! » dès qu'un achat est possible.
	local tile: any = nil
	local ready = false
	local function showReady()
		if tile then
			tile.Badge.Visible = ready
			UI.beat(tile, ready)
		end
	end
	local upgrades = UpgradeMenu.new(function(on: boolean)
		if on ~= ready then
			ready = on
			showReady()
		end
	end)

	-- Une fenêtre à la fois : ouvrir l'une ferme les autres, rappuyer referme.
	local windows: { [string]: ScreenGui } = { Upgrades = upgrades, Bestiary = BestiaryMenu.new(), Settings = settings, Shop = ShopMenu.new() }
	-- Téléphone : joystick et saut masqués tant qu'une fenêtre est ouverte, ils recouvraient ses coins.
	-- En course, RunnerController les gère : on n'y touche qu'au hub.
	local watched: { [ScreenGui]: boolean } = {}
	local function touchControls()
		if player:GetAttribute("RunState") ~= "Idle" then
			return
		end
		local any = false
		for gui in watched do
			any = any or gui:GetAttribute("Open") == true
		end
		GuiService.TouchControlsEnabled = not any
	end
	local function watch(gui: ScreenGui?)
		if gui and not watched[gui] then
			watched[gui] = true
			gui:GetAttributeChangedSignal("Open"):Connect(touchControls)
		end
	end
	for _, gui in windows do
		watch(gui)
	end

	local function open(name: string?)
		watch(SanctuaryMenu.gui) -- créée par SanctuaryMenu.start, pas forcément avant HubHud
		local sanctuary = SanctuaryMenu.gui
		local wasOpen = sanctuary ~= nil and sanctuary:GetAttribute("Open") == true
		if name ~= "Sanctuary" then
			SanctuaryMenu.setOpen(false)
		end
		local target: ScreenGui? = nil
		for id, gui in windows do
			local isOpen = gui:GetAttribute("Open") == true
			if isOpen then
				UI.show(gui, false)
			elseif id == name then
				target = gui
			end
		end
		-- Ouverture en dernier : c'est elle qui décide du flou.
		if name == "Sanctuary" then
			SanctuaryMenu.setOpen(not wasOpen)
		elseif target then
			UI.show(target, true)
		end
	end
	local rail = UI.rail(playerGui, "HubRail", {
		{ label = "Sanctuaire", icon = Assets.Paw, color = UI.COLOR.gold, action = "open", arg = "Sanctuary" },
		{ label = "Améliorer", icon = Assets.Upgrade, color = UI.COLOR.lime, action = "open", arg = "Upgrades" },
		{ label = "Bestiaire", icon = Assets.Trophy, color = UI.COLOR.purple, action = "open", arg = "Bestiary" },
		{ label = "Boutique", icon = Assets.Gem, color = UI.COLOR.pink, action = "open", arg = "Shop" },
		{ label = "Paramètres", icon = Assets.Settings, color = UI.COLOR.sky, action = "open", arg = "Settings" },
	})
	tile = (rail :: any).Root.Stage["TileAméliorer"]
	local badge = UI.rect(tile, "Badge", 84, -10, 38, 38, 19, 8, UI.COLOR.red[1])
	UI.ink(badge, 3)
	UI.text(badge, "Mark", "!", 19, 18, 26, 9)
	showReady()
	UI.live(rail, { open = open }, UI.HUD_HEIGHT)
	UI.live(top, nil, UI.HUD_HEIGHT)

	local function showState()
		local idle = player:GetAttribute("RunState") == "Idle"
		rail.Enabled = idle
		top.Enabled = idle
		if not idle then
			open(nil)
		end
	end
	player:GetAttributeChangedSignal("RunState"):Connect(showState)
	showState()

	-- Stand BOUTIQUE du hub (IMP-178) : la fenêtre s'ouvre quand on y entre.
	task.spawn(function()
		local near = false
		while true do
			task.wait(0.3)
			local shops = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Shops")
			local stall = shops and shops:FindFirstChild("Shop1")
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local inside = stall ~= nil and root ~= nil and player:GetAttribute("RunState") == "Idle"
				and (root.Position - (stall :: Model):GetPivot().Position).Magnitude < SHOP_RADIUS
			if inside and not near and windows.Shop:GetAttribute("Open") ~= true then
				open("Shop")
			end
			near = inside
		end
	end)
end

return HubHud
