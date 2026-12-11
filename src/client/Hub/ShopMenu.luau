--!nonstrict
-- Fenêtre « Boutique » du hub (IMP-178, style Folk Toybox depuis IMP-179) : trois onglets (Avantages, Boosts, Offres),
-- peu de cartes par page, une seule ligne par carte ; le détail du produit touché ou survolé s'affiche en bas.
-- Le client ne fait que demander l'ouverture de la fenêtre d'achat Roblox (LihFolk Shop) ; le serveur vérifie et
-- attribue (Receipts). Prix réels lus chez Roblox (prix régionaux) ; un produit pas encore créé affiche « BIENTÔT ».
-- État lu dans les attributs du joueur : Perk<Pass> (possédé), PerkStarter, BoostUntil, LuckUntil.
-- Ouverture : attribut « Open » de la ScreenGui (HubHud).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local ShopCatalog = require(ReplicatedStorage.Shared.Shop.ShopCatalog)
local Net = require(ReplicatedStorage.LihFolk.Net)
local Toy = require(ReplicatedStorage.Shared.UI.Toy)
local K, S, M = Toy.K, Toy.S, Toy.M

local ShopMenu = {}

local W, H, HH = 900, 572, Toy.K.HH
local GAP = 18
local MESSAGES = {
	AlreadyOwned = "Tu l'as déjà !",
	LimitReached = "Déjà acheté.",
	Restricted = "Indisponible dans ton pays.",
	Unavailable = "Pas encore en vente.",
	NotReady = "Chargement de ta sauvegarde…",
}
local I = Toy.ICON
local ITEM_ICON = { VIP = I.trophy, BigBag = I.bag, Gold2x = I.coins, Reserve48 = I.clock, Boost30 = I.cash, Boost120 = I.moneybag, LuckMax15 = I.paw, Starter = I.chest }
local TABS = {
	{ Id = "Avantages", Icon = I.trophy, Card = K.cs("FFE27A", "FFB52E", "E8801A") },
	{ Id = "Boosts", Icon = I.bolt, Card = K.cs("A6F57A", "4CCB3A", "2A9A24") },
	{ Id = "Offres", Icon = I.gem, Card = K.cs("FFB0E0", "F05AB4", "C02A86") },
}
local HEAD = K.cs("A6F2FF", "38BBF8", "1670D8")
local FEAT = K.cs("FFC46A", "FF9A30", "F0661A")

-- Chances du niveau 10 de la Chance, affichées avant l'achat du boost (règles des objets aléatoires payants).
local function luckOdds(): string
	local level = #CreatureConfig.LuckCosts
	local parts = {}
	for i = #CreatureConfig.RarityOrder, 1, -1 do
		local r = CreatureConfig.RarityOrder[i]
		table.insert(parts, `{CreatureConfig.Rarities[r].Name} {math.round(CreatureConfig.rarityChance(r, level))} %`)
	end
	return "Chance max : " .. table.concat(parts, " · ")
end

local function clock(seconds: number): string
	local m = math.ceil(seconds / 60)
	return if m >= 60 then string.format("%d H %02d", m // 60, m % 60) else `{m} MIN`
end

local function descOf(item): string
	return if item.PaidRandom then luckOdds() else item.Desc
end

function ShopMenu.new(): ScreenGui
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local byTab = {}
	for key, item in ShopCatalog.Items do
		if not item.Hidden then
			byTab[item.Category] = byTab[item.Category] or {}
			table.insert(byTab[item.Category], { Key = key, Item = item })
		end
	end
	for _, list in byTab do
		table.sort(list, function(a, b)
			return a.Item.Order < b.Item.Order
		end)
	end

	local gui, pop = K.shell({ name = "Shop", parent = playerGui, W = W, H = H, title = "Boutique", titleW = 320, icon = I.bag, head = HEAD })

	-- Onglets sous l'en-tête, centrés.
	local TAB_W, TAB_H, TAB_Y = 214, 58, HH + 22
	local tabX0 = (W - (#TABS * TAB_W + (#TABS - 1) * 16)) / 2
	local PAGE_Y = TAB_Y + TAB_H + 22
	local PAGE_H = H - PAGE_Y - 66 -- reste la ligne de détail en bas
	local tabs, pages = {}, {}
	for i, t in TABS do
		local b = K.button(pop, "Tab_" .. t.Id, UDim2.fromOffset(tabX0 + (i - 1) * (TAB_W + 16), TAB_Y), Vector2.new(TAB_W, TAB_H), Toy.TAB, nil, nil, 4)
		b.Studs:Destroy()
		b.Base:Destroy()
		K.icon(b, t.Icon, 46, UDim2.fromOffset(34, TAB_H / 2), 6, -8)
		M.text(b, t.Id, 24, { name = "Label", pos = UDim2.fromOffset(64, 0), size = UDim2.new(1, -72, 1, 0), alignX = Enum.TextXAlignment.Left, z = 9, w = 2.5 })
		K.tight(b, 4)
		tabs[t.Id] = b
		pages[t.Id] = M.new("Frame", pop, { Name = "Page_" .. t.Id, Position = UDim2.fromOffset(24, PAGE_Y), Size = UDim2.fromOffset(W - 48, PAGE_H), BackgroundTransparency = 1, ZIndex = 3, Visible = false })
	end
	local detail = M.text(pop, "", 20, { name = "Detail", pos = UDim2.fromOffset(32, H - 54), size = UDim2.fromOffset(W - 64, 34), z = 6, w = 2, color = Toy.MUTED })
	detail.TextScaled = true -- la ligne des chances doit tenir en entier
	M.new("UITextSizeConstraint", detail, { MaxTextSize = 20 })

	-- Cartes : titre, icône sur rayons, une ligne (Tag), bouton. Moins de 3 cartes : plus larges, centrées.
	local cards = {}
	local tabOf = {}
	local pw = W - 48
	for _, t in TABS do
		local list = byTab[t.Id] or {}
		local page = pages[t.Id]
		local ch = PAGE_H - 12
		if #list == 1 then
			-- Offre seule : grande carte à l'horizontale (comme l'offre vedette du kit).
			local e = list[1]
			local f = K.panel(page, e.Key, UDim2.fromOffset(0, 6), Vector2.new(pw, ch), FEAT, 3, 0.84)
			K.rays(f, UDim2.fromOffset(180, ch / 2), 640, "FFE0A6", 0.35, 3)
			K.icon(f, ITEM_ICON[e.Key] or I.gem, 150, UDim2.fromOffset(180, ch / 2), 6, -6).Name = "Icon"
			M.text(f, e.Item.Name, 44, { name = "Title", pos = UDim2.fromOffset(350, 30), size = UDim2.fromOffset(pw - 380, 54), alignX = Enum.TextXAlignment.Left, z = 6 })
			M.text(f, e.Item.Desc, 24, { name = "Tag", pos = UDim2.fromOffset(350, 88), size = UDim2.fromOffset(pw - 380, 34), alignX = Enum.TextXAlignment.Left, z = 6, w = 2.5 })
			K.button(f, "Buy", UDim2.fromOffset(350, ch - 104), Vector2.new(250, 78), K.C.buy, "…", 36, 6)
			cards[e.Key] = f
			tabOf[e.Key] = t.Id
		else
			local n = math.max(#list, 3)
			local cw = math.floor((pw - (n - 1) * GAP) / n)
			local x0 = (pw - (#list * cw + (#list - 1) * GAP)) / 2
			for i, e in list do
				local f = K.panel(page, e.Key, UDim2.fromOffset(x0 + (i - 1) * (cw + GAP), 6), Vector2.new(cw, ch), t.Card, 3, 0.82)
				local iconY = 48 + (ch - 48 - 132) / 2
				K.rays(f, UDim2.fromOffset(cw / 2, iconY), cw * 2, "FFFFFF", 0.7, 3)
				M.text(f, e.Item.Name, 26, { name = "Title", pos = UDim2.fromOffset(8, 10), size = UDim2.new(1, -16, 0, 36), z = 6, w = 2.5 })
				K.icon(f, ITEM_ICON[e.Key] or I.gem, 92, UDim2.fromOffset(cw / 2, iconY), 6, -6).Name = "Icon"
				M.text(f, e.Item.Tag, 32, { name = "Tag", pos = UDim2.fromOffset(8, ch - 124), size = UDim2.new(1, -16, 0, 40), z = 6, color = Toy.CREAM })
				K.button(f, "Buy", UDim2.fromOffset(16, ch - 74), Vector2.new(cw - 32, 58), K.C.buy, "…", 28, 6)
				-- Toute la carte se touche pour lire son détail (seul le bouton achète).
				M.new("TextButton", f, { Name = "Hit", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4 })
				cards[e.Key] = f
				tabOf[e.Key] = t.Id
			end
		end
		for _, c in page:GetChildren() do
			if c:IsA("GuiObject") then
				K.soft(c, 8, 0.25)
			end
		end
	end
	K.finish(gui, nil, playerGui)

	local prices = {}
	local current = nil
	local turn = 0
	local defaultDetail = ""
	local painted = {} -- dernier état peint par carte : on ne repeint qu'au changement

	local function setDetail(str: string, col: Color3?)
		detail.Text = str
		detail.TextColor3 = col or Toy.MUTED
	end
	local function say(str: string, good: boolean)
		setDetail(str, if good then Toy.GOOD else Toy.BAD)
		turn += 1
		local mine = turn
		task.delay(2.5, function()
			if turn == mine then
				setDetail(defaultDetail)
			end
		end)
	end

	local function refresh()
		local now = os.time()
		for key, f in cards do
			local item = ShopCatalog.Items[key]
			local owned = (item.Kind == "Pass" and player:GetAttribute("Perk" .. key) == true) or (key == "Starter" and player:GetAttribute("PerkStarter") == true)
			local untilAttr = if item.Minutes and item.PaidRandom then "LuckUntil" elseif item.Minutes and not item.Limit then "BoostUntil" else nil
			local left = if untilAttr then (tonumber(player:GetAttribute(untilAttr)) or 0) - now else 0
			local seq, label, pressable = K.C.buy, prices[key] or "…", true
			if owned then
				seq, label, pressable = K.C.gold, if item.Kind == "Pass" then "POSSÉDÉ" else "ACHETÉ", false
			elseif item.Id <= 0 then
				seq, label = Toy.SLATE, "BIENTÔT"
			end
			if painted[key] ~= seq then
				painted[key] = seq
				Toy.paint(gui, f.Buy, seq)
			end
			f.Buy.Label.Text = label
			f.Buy.Active = pressable
			f.Tag.Text = if left > 0 and not owned then clock(left) elseif tabOf[key] == "Offres" then item.Desc else item.Tag
		end
	end

	local function show(name: string)
		current = name
		for id, b in tabs do
			Toy.paint(gui, b, if id == name then K.C.gold else Toy.TAB)
		end
		for id, p in pages do
			p.Visible = id == name
		end
		defaultDetail = if name == "Boosts" then luckOdds() else "Touche une carte pour lire son détail."
		setDetail(defaultDetail)
		local list = {}
		for _, c in pages[name]:GetChildren() do
			if c:IsA("GuiObject") and not c.Name:find("_Shadow$") then
				table.insert(list, c)
			end
		end
		S.cascade(list, 0.05)
	end
	for id, b in tabs do
		S.press(b, function()
			show(id)
		end, 1.05)
	end

	local busy = false
	for key, f in cards do
		local item = ShopCatalog.Items[key]
		S.press(f.Buy, function()
			if busy or not f.Buy.Active then
				return
			end
			setDetail(descOf(item))
			if item.Id <= 0 then
				say(MESSAGES.Unavailable, false)
				return
			end
			busy = true
			local result = Net.Request(if item.Kind == "Pass" then "Shop.PromptPass" else "Shop.PromptProduct", key)
			busy = false
			if not result.ok then
				say(MESSAGES[result.code] or "Achat impossible, réessaie.", false)
			end
		end, 1.05)
		local hit = f:FindFirstChild("Hit")
		if hit then
			hit.MouseEnter:Connect(function()
				setDetail(descOf(item))
			end)
			hit.Activated:Connect(function()
				setDetail(descOf(item))
			end)
		end
	end

	-- Prix réels (régionaux) lus chez Roblox, une fois.
	for key, item in ShopCatalog.Items do
		if item.Id > 0 and cards[key] then
			task.spawn(function()
				local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, item.Id, if item.Kind == "Pass" then Enum.InfoType.GamePass else Enum.InfoType.Product)
				local robux = ok and type(info) == "table" and tonumber(info.PriceInRobux) or item.Price
				prices[key] = `R$ {M.short(robux)}`
				refresh()
			end)
		end
	end
	for _, name in { "PerkVIP", "PerkBigBag", "PerkGold2x", "PerkReserve48", "PerkStarter", "BoostUntil", "LuckUntil" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number, _id: number, bought: boolean)
		if bought and userId == player.UserId then
			say("Merci pour ton achat !", true)
		end
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(who: Player, _id: number, bought: boolean)
		if bought and who == player then
			say("Merci pour ton achat !", true)
		end
	end)

	local api = S.window(gui, Vector2.new(W, H), function()
		show(current or "Avantages")
		refresh()
	end)
	task.spawn(function()
		while gui.Parent do
			task.wait(1)
			if api.open then
				refresh() -- temps restant des boosts
			end
		end
	end)
	refresh()
	return gui
end

return ShopMenu
