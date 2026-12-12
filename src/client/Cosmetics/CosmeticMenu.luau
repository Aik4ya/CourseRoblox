--!nonstrict
-- Cosmétiques (IMP-212), ouverts depuis l'onglet « Cosmétiques » de la boutique : trois familles, aperçu en direct dans
-- la cabine d'essayage (CosmeticStage) à gauche, modèles et bouton Acheter / Équiper / Retirer à droite.
-- Le client demande, le serveur vérifie le prix, la zone et la possession (CosmeticService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local BestiaryConfig = require(ReplicatedStorage.Shared.Creatures.BestiaryConfig)
local Cosmetics = require(ReplicatedStorage.Shared.Shop.Cosmetics)
local Net = require(ReplicatedStorage.LihFolk.Net)
local Toy = require(ReplicatedStorage.Shared.UI.Toy)
local CosmeticStage = require(script.Parent.CosmeticStage)
local K, S, M, I = Toy.K, Toy.S, Toy.M, Toy.ICON

local CosmeticMenu = {}

-- Grille (IMP-217) : trois cartes par ligne, trois lignes visibles, la barre de défilement à part sur la droite.
local W = 620
local COLS, CARD_H, GAP, BAR = 3, 110, 14, 16
local CARD_W = math.floor((W - 40 - BAR - (COLS - 1) * GAP) / COLS)
local PAGE_Y = K.HH + 92
local PAGE_H = 3 * CARD_H + 2 * GAP + 12
local H = PAGE_Y + PAGE_H + 138
local MARGIN = 28
local TABS = {
	{ Id = "Trail", Label = "Traînées", Icon = I.bolt },
	{ Id = "Pen", Label = "Enclos", Icon = I.paw },
	{ Id = "Anim", Label = "Styles", Icon = I.speed },
}
local HEAD = K.cs("FFB0E0", "F05AB4", "C02A86")
local MESSAGES = {
	NotEnough = { Gems = "Pas assez de gemmes.", Coins = "Pas assez de pièces." },
	NotReady = "Chargement de ta sauvegarde…",
	AlreadyOwned = "Tu l'as déjà !",
}
local DESC = { Trail = "Sort de ton dos quand tu cours.", Pen = "S'embellit tous les 5 niveaux d'enclos.", Anim = "Change ta course et ton saut." }
-- Dégradé de chaque carte, aux couleurs du modèle.
local COLORS = {
	TrailLeaf = { "C6F77A", "5FD04F", "2A9A3A" }, TrailSand = { "FFF0B0", "F5C25A", "D08A2A" }, TrailEmber = { "FFD84A", "FF7A2A", "D0281A" },
	TrailAsh = { "C8C2CC", "857C8C", "4A4350" }, TrailWind = { "F2FFFF", "A6E0F0", "5AA0C0" }, TrailCrystal = { "B6FFC8", "3FD88A", "14906A" },
	TrailAurora = { "8CFFD8", "5A9AFF", "A05AF0" }, TrailFrost = { "F2FCFF", "8ADCFF", "3A8CE0" }, TrailRuins = { "FFE0A0", "E07A5A", "3A9AA0" },
	TrailJungle = { "FFB0D8", "F0508C", "2A9A4A" }, TrailRainbow = { "FF5A5A", "FFE04A", "4A8CFF" },
	PenCandy = { "FFD3EA", "FF8FC4", "F0508C" }, PenVolcano = { "FFB04A", "FF4A14", "5A2A28" }, PenIce = { "F2FCFF", "9FE0FA", "4A90D8" }, PenGalaxy = { "FF8AE8", "7A4FE0", "251A52" },
	AnimNinja = { "8A94B0", "4A5270", "20263C" }, AnimRobot = { "E0E8F2", "9AA8BC", "5A6A84" }, AnimHero = { "FF8A7A", "F0383A", "A8141E" }, AnimZombie = { "C8EA8A", "7AB04A", "3E6E34" },
}

function CosmeticMenu.new(): ScreenGui
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local gui, pop = K.shell({ name = "Cosmetics", parent = playerGui, W = W, H = H, title = "Cosmétiques", titleW = 330, icon = I.gifts, head = HEAD })
	local title = pop.Title
	title.TextScaled = true
	M.new("UITextSizeConstraint", title, { MaxTextSize = 44 })

	local kind = "Trail"
	local chosen = {} -- modèle montré par famille
	local topLevel = true -- enclos montré au niveau 20, sinon à celui du joueur
	local refresh

	local _, selectTab = Toy.tabs(gui, pop, W, K.HH + 18, TABS, function(id)
		kind = id
		refresh()
		S.cascade(Toy.cards(pop["Page_" .. id]), 0.03)
	end)

	-- Cartes : dégradé aux couleurs du modèle, nom en haut, pastille en bas (prix, zone à atteindre ou état).
	local cards, pages = {}, {}
	for _, t in TABS do
		local page = M.new("ScrollingFrame", pop, { Name = "Page_" .. t.Id, Position = UDim2.fromOffset(20, PAGE_Y), Size = UDim2.fromOffset(W - 40, PAGE_H), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 8, ScrollBarImageColor3 = Toy.GOLD, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 3, Visible = false })
		pages[t.Id] = page
		local list = {}
		for id, item in Cosmetics.Items do
			if item.Kind == t.Id then
				table.insert(list, id)
			end
		end
		table.sort(list, function(a, b)
			return Cosmetics.Items[a].Order < Cosmetics.Items[b].Order
		end)
		for i, id in list do
			local item = Cosmetics.Items[id]
			local x, y = 4 + (i - 1) % COLS * (CARD_W + GAP), 6 + (i - 1) // COLS * (CARD_H + GAP)
			local b = K.button(page, id, UDim2.fromOffset(x, y), Vector2.new(CARD_W, CARD_H), K.cs(table.unpack(COLORS[id])), nil, nil, 4)
			b.Base:Destroy()
			local name = M.text(b, item.Name, 24, { name = "Title", pos = UDim2.fromOffset(10, 10), size = UDim2.new(1, -20, 0, 36), z = 7, w = 2.5 })
			name.TextScaled = true
			M.new("UITextSizeConstraint", name, { MaxTextSize = 24 })
			-- Modèle verrouillé : la carte s'assombrit.
			local shade = M.new("Frame", b, { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, BorderSizePixel = 0, ZIndex = 5, Visible = false })
			M.new("UICorner", shade, { CornerRadius = UDim.new(0, K.round(CARD_H)) })
			-- Pastille : l'icône et le texte restent centrés ensemble, quelle que soit la longueur du texte.
			local tag = M.new("Frame", b, { Name = "Tag", Position = UDim2.new(0, 12, 1, -54), Size = UDim2.new(1, -24, 0, 42), BackgroundColor3 = Color3.fromHex("1B2438"),
				BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 6 })
			M.new("UICorner", tag, { CornerRadius = UDim.new(1, 0) })
			M.new("UIListLayout", tag, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
			local money = K.icon(tag, if item.Currency == "Gems" then I.gem else I.coins, 30, UDim2.new(), 7)
			money.Name, money.LayoutOrder = "Money", 1
			local lock = K.icon(tag, I.lock, 28, UDim2.new(), 7)
			lock.Name, lock.LayoutOrder = "Lock", 1
			local state = M.text(tag, "", 22, { name = "State", size = UDim2.fromOffset(0, 32), z = 7, w = 2.5 })
			state.AutomaticSize, state.LayoutOrder = Enum.AutomaticSize.X, 2
			M.stroke(M.new("Frame", b, { Name = "Ring", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundTransparency = 1, ZIndex = 8, Visible = false }), Color3.new(1, 1, 1), 5)
			M.new("UICorner", b.Ring, { CornerRadius = UDim.new(0, K.round(CARD_H) - 4) })
			cards[id] = b
		end
		page.CanvasSize = UDim2.fromOffset(0, 12 + math.ceil(#list / COLS) * (CARD_H + GAP))
		chosen[t.Id] = list[1]
	end

	local detail = Toy.detail(pop, W, H)
	detail.Position = UDim2.fromOffset(32, H - 132)
	K.button(pop, "Action", UDim2.fromOffset(20, H - 90), Vector2.new(W - 40, 70), K.C.buy, "…", 32, 5)
	K.finish(gui, nil, playerGui)
	for id, b in cards do
		b.Ring.Edge.UIStroke.Color = Color3.new(1, 1, 1) -- K.finish met tous les contours en noir
	end

	-- À gauche de la fenêtre : on glisse pour tourner la vue. Une zone à part, sinon elle couvrirait les boutons.
	local drag = M.new("Frame", gui, { Name = "Drag", BackgroundTransparency = 1, Active = true, Visible = false })
	local hint = M.text(drag, "Glisse pour tourner", 22, { name = "Hint", pos = UDim2.new(0, 0, 1, -54), size = UDim2.new(1, 0, 0, 34), w = 2.5 })
	hint.TextTransparency = 0.15
	local levelButton = K.button(drag, "Level", UDim2.new(0.5, -120, 1, -116), Vector2.new(240, 52), Toy.TAB, "", 22, 5)
	levelButton.Base:Destroy()

	local win, shadow = gui.Window, gui.Window_Shadow
	local camera = workspace.CurrentCamera
	local function place()
		local v = camera.ViewportSize
		local k = win.Fit.Scale
		local x = W * k / 2 + MARGIN
		local at, under = UDim2.new(1, -x, 0.5, 0), UDim2.new(1, -x, 0.5, 14 * k)
		win.Position, shadow.Position = at, under
		win:SetAttribute("BasePos", at)
		shadow:SetAttribute("BasePos", under)
		local left = v.X - W * k - 2 * MARGIN
		drag.Size = UDim2.new(0, left, 1, 0)
		CosmeticStage.setPanel(v.X - left)
	end

	local function level()
		return tonumber(player:GetAttribute("PenLevel")) or 1
	end
	local function isOwned(id)
		for _, o in string.split(player:GetAttribute(Cosmetics.OwnedAttribute) or "", ",") do
			if o == id then
				return true
			end
		end
		return false
	end
	local turn = 0
	local function say(str, good)
		turn += 1
		local mine = turn
		detail.Text, detail.TextColor3 = str, if good then Toy.GOOD else Toy.BAD
		task.delay(2.5, function()
			if turn == mine then
				detail.Text, detail.TextColor3 = DESC[kind], Toy.MUTED
			end
		end)
	end

	local action = pop.Action
	local actionSeq = nil
	local described = nil
	function refresh()
		local maxZone = BestiaryConfig.decode(player:GetAttribute("Bestiary")).MaxZone
		for id, b in cards do
			local item = Cosmetics.Items[id]
			local owned = isOwned(id)
			local worn = player:GetAttribute(Cosmetics.attribute(item.Kind)) == id
			local locked = not owned and maxZone < item.Zone
			local tag = b.Tag
			tag.Money.Visible, tag.Lock.Visible = not owned and not locked, locked
			tag.State.Text = if worn then "ÉQUIPÉ" elseif owned then "À TOI" elseif locked then `ZONE {item.Zone}` else M.short(item.Price)
			tag.State.TextColor3 = if worn then Toy.GOOD elseif owned then Toy.CREAM else Color3.new(1, 1, 1)
			b.Shade.Visible = locked
			b.Ring.Visible = chosen[item.Kind] == id
		end
		for id, page in pages do
			page.Visible = id == kind
		end
		selectTab(kind)

		local id = chosen[kind]
		local item = Cosmetics.Items[id]
		local seq, label = K.C.buy, `ACHETER · {M.short(item.Price)} {if item.Currency == "Gems" then "GEMMES" else "PIÈCES"}`
		if isOwned(id) then
			local worn = player:GetAttribute(Cosmetics.attribute(kind)) == id
			seq, label = if worn then Toy.SLATE else K.C.gold, if worn then "RETIRER" else "ÉQUIPER"
		elseif maxZone < item.Zone then
			seq, label = Toy.SLATE, `ATTEINS LA ZONE {item.Zone}`
		end
		if seq ~= actionSeq then
			actionSeq = seq
			Toy.paint(gui, action, seq)
		end
		action.Label.Text = label
		if described ~= kind then -- sinon un message (« Acheté ! ») reste lisible
			described = kind
			turn += 1
			detail.Text, detail.TextColor3 = DESC[kind], Toy.MUTED
		end

		levelButton.Visible = kind == "Pen"
		levelButton.Label.Text = if topLevel then "Niveau 20" else `Ton niveau : {level()}`
		local function model(k)
			return if k == kind then id else player:GetAttribute(Cosmetics.attribute(k)) or ""
		end
		if gui:GetAttribute("Open") == true then
			CosmeticStage.show(kind, model("Trail"), model("Anim"), model("Pen"), if topLevel then 20 else level())
		end
	end

	for id, b in cards do
		S.press(b, function()
			chosen[Cosmetics.Items[id].Kind] = id
			refresh()
		end, 1.04)
	end
	S.press(levelButton, function()
		topLevel = not topLevel
		refresh()
	end, 1.05)
	local busy = false
	S.press(action, function()
		local id = chosen[kind]
		local item = Cosmetics.Items[id]
		if busy then
			return
		end
		local owned = isOwned(id)
		if not owned and BestiaryConfig.decode(player:GetAttribute("Bestiary")).MaxZone < item.Zone then
			say(`Atteins d'abord la zone {item.Zone} en course.`, false)
			return
		end
		busy = true
		local result = Net.Request(if owned then "Cosmetics.Toggle" else "Cosmetics.Buy", id)
		busy = false
		refresh()
		if not result.ok then
			local text = MESSAGES[result.code]
			say(if type(text) == "table" then text[item.Currency] else text or "Impossible, réessaie.", false)
		elseif not owned then
			say("Acheté ! Touche « Équiper » pour le porter.", true)
		end
	end, 1.03)

	-- Glisser (souris ou doigt).
	local held: InputObject? = nil
	local last = Vector3.zero
	drag.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			held, last = input, input.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if held and (input == held or (input.UserInputType == Enum.UserInputType.MouseMovement and held.UserInputType == Enum.UserInputType.MouseButton1)) then
			local moved = input.Position - last
			last = input.Position
			CosmeticStage.turn(moved.X, moved.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == held or (held and input.UserInputType == held.UserInputType) then
			held = nil
		end
	end)

	-- Le personnage reste sur place pendant l'essayage : la caméra ne le suit plus.
	local pinned: BasePart? = nil
	local listShown = false -- la liste des joueurs de Roblox, en haut à droite, prendrait les clics de la fenêtre
	S.window(gui, Vector2.new(W, H), function()
		for _, k in Cosmetics.Kinds do
			local worn = player:GetAttribute(Cosmetics.attribute(k))
			if worn and Cosmetics.Items[worn] then
				chosen[k] = worn
			end
		end
		refresh()
	end)
	place()
	gui:GetAttributeChangedSignal("Open"):Connect(function()
		local on = gui:GetAttribute("Open") == true
		drag.Visible = on
		local blur = game:GetService("Lighting"):FindFirstChild("ScreenDoF")
		if blur then
			blur.Enabled = not on -- la cabine doit rester nette
		end
		if on then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and not root.Anchored then
				root.Anchored = true
				pinned = root
			end
			listShown = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
			CosmeticStage.open()
			refresh()
		else
			held = nil
			CosmeticStage.close()
			if listShown then
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true)
			end
			if pinned then
				pinned.Anchored = false
				pinned = nil
			end
		end
	end)
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		task.defer(place) -- après la mise à l'échelle de la fenêtre
	end)
	for _, name in { Cosmetics.OwnedAttribute, "CosTrail", "CosPen", "CosAnim", "Bestiary", "PenLevel" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			if gui:GetAttribute("Open") == true then
				refresh()
			end
		end)
	end
	return gui
end

return CosmeticMenu
