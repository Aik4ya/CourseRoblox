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
local UpgradeMenu = require(script.Parent.UpgradeMenu)
local BestiaryMenu = require(script.Parent.Parent.Creatures.BestiaryMenu)
local ShopMenu = require(script.Parent.ShopMenu)
local Toy = require(ReplicatedStorage.Shared.UI.Toy)
local HudRail = require(ReplicatedStorage.Shared.UI.Toybox.HudRail)

local HubHud = {}

local SHOP_RADIUS = 16 -- studs autour du stand BOUTIQUE

local SETTINGS = {
	{ id = "Calm", title = "Animations calmes", desc = "Moins de mouvements dans les menus", icon = Assets.Calm, color = UI.COLOR.blue, value = false },
	{ id = "Hints", title = "Aide aux contrôles", desc = "Rappel des touches au départ d'une course", icon = Assets.Shoe, color = UI.COLOR.orange, value = true },
}

function HubHud.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	-- Pièces et gemmes (style Folk Toybox, IMP-179) : deux pastilles en haut à gauche, sous les boutons de Roblox.
	local top = Toy.M.new("ScreenGui", playerGui, { Name = "HubCoins", ResetOnSpawn = false, DisplayOrder = 9, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	local wallet = Toy.M.new("Frame", top, { Name = "Wallet", BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 70), Size = UDim2.fromOffset(450, 72) })
	Toy.M.new("UIScale", wallet, { Name = "Fit" })
	local function pill(name: string, x: number, icon: string): TextLabel
		local p = Toy.K.panel(wallet, name, UDim2.fromOffset(x + 30, 10), Vector2.new(180, 54), Toy.K.C.dark, 2, 0.88)
		Toy.K.tight(p, 3)
		Toy.K.icon(wallet, icon, 70, UDim2.fromOffset(x + 34, 37), 6, -8).Name = name .. "Icon"
		return Toy.M.text(p, "0", 32, { name = "Value", pos = UDim2.fromOffset(46, 0), size = UDim2.new(1, -56, 1, 0), alignX = Enum.TextXAlignment.Left, z = 5 })
	end
	local coins = pill("Coins", 0, Toy.ICON.coins)
	local gems = pill("Gems", 236, Toy.ICON.gem)
	local bump = Toy.M.new("UIScale", coins, { Name = "Bump" })
	local function showGems()
		gems.Text = UI.number((player:GetAttribute("Gems") :: number?) or 0)
	end
	player:GetAttributeChangedSignal("Gems"):Connect(showGems)
	showGems()
	local shown = -1
	local function showCoins()
		local n = (player:GetAttribute("Coins") :: number?) or 0
		coins.Text = UI.number(n)
		if shown >= 0 and n > shown and UI.motion() then
			bump.Scale = 1.2
			TweenService:Create(bump, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
		shown = n
	end
	player:GetAttributeChangedSignal("Coins"):Connect(showCoins)
	showCoins()
	Toy.K.finish(top, nil, playerGui)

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
	local showState: () -> () = function() end -- définie plus bas : le rail se cache quand une fenêtre est ouverte
	local function anyOpen(): boolean
		for gui in watched do
			if gui:GetAttribute("Open") == true then
				return true
			end
		end
		return false
	end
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
			gui:GetAttributeChangedSignal("Open"):Connect(function()
				touchControls()
				showState()
			end)
		end
	end
	for _, gui in windows do
		watch(gui)
	end

	-- Fenêtres Folk Toybox (ScreenMotion) : attribut « Open » ; anciennes fenêtres Folk Stud : UI.show.
	local function setOpen(gui: ScreenGui, on: boolean)
		if gui:FindFirstChild("Window") or gui:FindFirstChild("Card3D") then
			gui:SetAttribute("Open", on)
		else
			UI.show(gui, on)
		end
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
				setOpen(gui, false)
			elseif id == name then
				target = gui
			end
		end
		-- Ouverture en dernier : c'est elle qui décide du flou.
		if name == "Sanctuary" then
			SanctuaryMenu.setOpen(not wasOpen)
		elseif target then
			setOpen(target, true)
		end
	end
	-- Boutons du hub : grille Folk Toybox à droite, 2 colonnes (choix du propriétaire, IMP-179).
	local RAIL = {
		{ "Sanctuary", "SANCTUAIRE", Toy.ICON.paw, Toy.K.cs("FFE27A", "FFB52E", "E8801A") },
		{ "Upgrades", "AMÉLIORER", Toy.ICON.strength, Toy.K.cs("C9FF92", "66E63C", "2FB21F") },
		{ "Bestiary", "BESTIAIRE", Toy.ICON.book, Toy.K.cs("E8B8FF", "B26CF0", "7A2FC8") },
		{ "Shop", "BOUTIQUE", Toy.ICON.bag, Toy.K.cs("FFB0E0", "F05AB4", "C02A86") },
		{ "Settings", "RÉGLAGES", Toy.ICON.gear, Toy.K.cs("E6ECF5", "A9B6C8", "6E7C92") },
	}
	local hud = HudRail.build(RAIL, playerGui)
	hud.Name = "HubRail"
	local railFrame = hud:FindFirstChild("Rail") :: Frame
	for _, it in RAIL do
		local b = railFrame:FindFirstChild("Open" .. it[1]) :: TextButton
		local label = b:FindFirstChild("Label") :: TextLabel
		label.TextScaled = true -- « SANCTUAIRE » doit tenir dans le carré
		Toy.M.new("UITextSizeConstraint", label, { MaxTextSize = 20 })
		Toy.S.press(b, function()
			open(it[1])
		end, 1.08)
	end
	tile = railFrame:FindFirstChild("OpenUpgrades")
	local badge = Toy.M.new("Frame", tile, { Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -20, 0, 20), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = Color3.fromHex("FF2A2A"), ZIndex = 12, Visible = false })
	Toy.M.new("UICorner", badge, { CornerRadius = UDim.new(1, 0) })
	Toy.M.stroke(badge, Color3.new(0, 0, 0), 3)
	Toy.M.text(badge, "!", 24, { name = "Mark", z = 13 })
	showReady()
	local cam = workspace.CurrentCamera
	local function fit()
		local k = math.clamp(cam.ViewportSize.Y / 1080, 0.55, 1) -- téléphone : carrés de 57 px au moins
		local rf = railFrame:FindFirstChild("Fit") :: UIScale
		rf.Scale = k
		local wf = wallet:FindFirstChild("Fit") :: UIScale
		wf.Scale = k
		-- ancré au centre par le kit : on garde le coin haut gauche à (20, 70) quelle que soit l'échelle
		wallet.Position = UDim2.fromOffset(20 + wallet.Size.X.Offset * k / 2, 70 + wallet.Size.Y.Offset * k / 2)
	end
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()

	function showState()
		local idle = player:GetAttribute("RunState") == "Idle"
		railFrame.Visible = idle and not anyOpen() -- caché tant qu'une fenêtre est ouverte
		wallet.Visible = idle
		if not idle then
			open(nil)
		end
	end
	player:GetAttributeChangedSignal("RunState"):Connect(showState)
	showState()
	Toy.S.flat3d(hud) -- même correction de couleur que les fenêtres 3D
	Toy.S.flat3d(top)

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
