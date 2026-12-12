--!strict
-- Interface du hub (IMP-063, style Folk Toybox depuis IMP-179) : pièces et gemmes (IMP-075) en haut à gauche, rail de boutons à
-- gauche (Sanctuaire, Améliorations, Bestiaire (IMP-153), Boutique, Réglages). Une seule fenêtre ouverte à la fois.
-- Rien n'est affiché pendant une course.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local SanctuaryMenu = require(script.Parent.Parent.Creatures.SanctuaryMenu)
local UpgradeMenu = require(script.Parent.UpgradeMenu)
local BestiaryMenu = require(script.Parent.Parent.Creatures.BestiaryMenu)
local ShopMenu = require(script.Parent.ShopMenu)
local CosmeticMenu = require(script.Parent.Parent.Cosmetics.CosmeticMenu)
local SettingsMenu = require(script.Parent.SettingsMenu)
local Toy = require(ReplicatedStorage.Shared.UI.Toy)
local HudRail = require(ReplicatedStorage.Shared.UI.Toybox.HudRail)

local HubHud = {}

HubHud.rail = nil :: Frame? -- boutons « Open<nom> » (repère du tutoriel, IMP-220)

local PADS = { Shop1 = "Cosmetics", Shop2 = "Shop" } -- stand du hub → fenêtre : BOUTIQUE (cosmétiques), MARCHÉ (Robux)

-- Tutoriel (IMP-220) : seuls les Réglages et le menu de l'étape s'ouvrent ; tout revient à la fin.
local function allowed(name: string): boolean
	local step = Players.LocalPlayer:GetAttribute("TutorialStep") or ""
	return step == "" or name == "Settings" or (name == "Sanctuary" and step == "Menu")
end

function HubHud.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	-- Pièces et gemmes (style Folk Toybox, IMP-179) : deux pastilles en haut à gauche, sous les boutons de Roblox.
	local top = Toy.M.new("ScreenGui", playerGui, { Name = "HubCoins", ResetOnSpawn = false, DisplayOrder = 9, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	local wallet = Toy.M.new("Frame", top, { Name = "Wallet", BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 70), Size = UDim2.fromOffset(450, 72) })
	Toy.M.new("UIScale", wallet, { Name = "Fit" })
	local function pill(name: string, x: number, icon: string): TextLabel
		local p = Toy.K.panel(wallet, name, UDim2.fromOffset(x + 30, 10), Vector2.new(180, 54), Toy.K.C.dark, 2, 0.88)
		for _, c in p:GetDescendants() do
			if c:IsA("UICorner") then
				c.CornerRadius = UDim.new(1, 0) -- pastille
			end
		end
		Toy.K.tight(p, 3)
		Toy.K.icon(wallet, icon, 70, UDim2.fromOffset(x + 34, 37), 6, -8).Name = name .. "Icon"
		local value = Toy.M.text(p, "0", 32, { name = "Value", pos = UDim2.fromOffset(46, 0), size = UDim2.new(1, -56, 1, 0), alignX = Enum.TextXAlignment.Left, z = 5 })
		value.TextScaled = true -- « 12,3 Md » tient dans la pastille
		Toy.M.new("UITextSizeConstraint", value, { MaxTextSize = 32 })
		return value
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
	local open: (name: string?) -> ()
	local shop = ShopMenu.new(function()
		open("Cosmetics")
	end)
	local windows: { [string]: ScreenGui } = { Upgrades = upgrades, Bestiary = BestiaryMenu.new(), Settings = SettingsMenu.new(), Shop = shop, Cosmetics = CosmeticMenu.new() }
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
	watch(SanctuaryMenu.gui) -- aussi ouverte par le stand du hub : le rail doit se cacher

	-- Fenêtres Folk Toybox (ScreenMotion) : ouvertes et fermées par l'attribut « Open ».
	local function setOpen(gui: ScreenGui, on: boolean)
		gui:SetAttribute("Open", on)
	end
	function open(name: string?)
		if name and not allowed(name) then
			return
		end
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
	-- Boutons du hub : grille Folk Toybox à gauche, 2 colonnes (choix du propriétaire, IMP-179 ; à gauche depuis IMP-190).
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
	railFrame.AnchorPoint, railFrame.Position = Vector2.new(0, 0.5), UDim2.new(0, 16, 0.5, 0)
	for _, it in RAIL do
		local b = railFrame:FindFirstChild("Open" .. it[1]) :: TextButton
		Toy.S.press(b, function()
			open(it[1])
		end, 1.08)
	end
	HubHud.rail = railFrame
	local function showAllowed()
		for _, it in RAIL do
			for _, piece in { `Open{it[1]}`, `Open{it[1]}_Shadow`, `Label{it[1]}` } do
				local o = railFrame:FindFirstChild(piece) :: GuiObject?
				if o then
					o.Visible = allowed(it[1])
				end
			end
		end
	end
	player:GetAttributeChangedSignal("TutorialStep"):Connect(showAllowed)
	showAllowed()
	tile = railFrame:FindFirstChild("OpenUpgrades")
	local badge = Toy.M.new("Frame", tile, { Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -18, 0, 18), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = Color3.fromHex("FF2A2A"), ZIndex = 12, Visible = false })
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

	-- Stands du hub : leur fenêtre s'ouvre quand on marche dans leur cercle lumineux (choix du propriétaire, IMP-215).
	task.spawn(function()
		local near: string? = nil
		while true do
			task.wait(0.15)
			local shops = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Shops")
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local inside: string? = nil
			if shops and root and player:GetAttribute("RunState") == "Idle" then
				for name, window in PADS do
					local pad = shops:FindFirstChild(name) and shops[name]:FindFirstChild("Pad")
					if pad and ((root.Position - pad.Position) * Vector3.new(1, 0, 1)).Magnitude < pad.Size.Z / 2 then
						inside = window
					end
				end
			end
			if inside and not near and not anyOpen() then
				open(inside)
			end
			near = inside
		end
	end)
end

return HubHud
