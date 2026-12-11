--!strict
-- Fenêtre « Boutique » du hub (IMP-178, style Folk Stud) : une carte par produit Robux du catalogue (ShopCatalog).
-- Le client ne fait que demander l'ouverture de la fenêtre d'achat Roblox (LihFolk Shop) ; le serveur vérifie et
-- attribue (Receipts). Prix réels lus chez Roblox (prix régionaux) ; un produit pas encore créé affiche « BIENTÔT ».
-- État lu dans les attributs du joueur : Perk<Pass> (possédé), PerkStarter, BoostUntil, LuckUntil.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local ShopCatalog = require(ReplicatedStorage.Shared.Shop.ShopCatalog)
local Net = require(ReplicatedStorage.LihFolk.Net)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)

local ShopMenu = {}

local MESSAGES = {
	AlreadyOwned = "Tu l'as déjà !",
	LimitReached = "Déjà acheté.",
	Restricted = "Indisponible dans ton pays.",
	Unavailable = "Pas encore en vente.",
	NotReady = "Chargement de ta sauvegarde…",
}
local GREY = { Color3.fromHex("8A8A94"), Color3.fromHex("62626C"), Color3.fromHex("3E3E46") }
local W = 1040
local TOP, COLS, GAP = 40, 4, 14
local CARD_W = math.floor((W - 40 - (COLS - 1) * GAP) / COLS)
local CARD_H = 250
local BUY_H = 44

local function fitSize(str: string, width: number, max: number): number
	return math.clamp(math.floor(width / ((utf8.len(str) or #str) * 0.6)), 14, max)
end

local function paint(button: any, pal: { Color3 }, pressable: boolean)
	button.BackgroundColor3 = pal[3]
	button.Face.UIGradient.Color = ColorSequence.new(pal[1], pal[2])
	-- Fini (possédé) : dégradé plat, sans lèvre ni studs (règle Folk Stud).
	button.Face.Size = UDim2.new(1, 0, 1, if pressable then -4 else 0)
	button.Face.Studs.Visible = pressable
end

-- Chances du niveau 10 de la Chance, affichées avant l'achat du boost (règles des objets aléatoires payants).
local function luckOdds(): string
	local level = #CreatureConfig.LuckCosts
	local parts = {}
	for i = #CreatureConfig.RarityOrder, 1, -1 do
		local r = CreatureConfig.RarityOrder[i]
		table.insert(parts, `{CreatureConfig.Rarities[r].Name} {math.round(CreatureConfig.rarityChance(r, level))} %`)
	end
	return table.concat(parts, " · ")
end

local function clock(seconds: number): string
	local m = math.ceil(seconds / 60)
	return if m >= 60 then string.format("%d H %02d", m // 60, m % 60) else `{m} MIN`
end

function ShopMenu.new(): ScreenGui
	local player = Players.LocalPlayer
	local list: { { Key: string, Item: ShopCatalog.Item } } = {}
	local catOrder: { [string]: number } = {}
	for i, c in ShopCatalog.Categories do
		catOrder[c] = i
	end
	for key, item in ShopCatalog.Items do
		if not item.Hidden then
			table.insert(list, { Key = key, Item = item })
		end
	end
	table.sort(list, function(a, b)
		local ca, cb = catOrder[a.Item.Category] or 99, catOrder[b.Item.Category] or 99
		return if ca ~= cb then ca < cb else a.Item.Order < b.Item.Order
	end)

	local rowsCount = math.ceil(#list / COLS)
	local H = TOP + rowsCount * CARD_H + (rowsCount - 1) * GAP + 20
	local gui, s = UI.screen(player:WaitForChild("PlayerGui"), "Shop", W, H)
	local win = UI.window(s, W, H, "Boutique", Assets.Gem)
	gui:SetAttribute("MaxFit", 1.4)
	local message = UI.text(win, "Message", "", W - 96, 4, 24, 9, UI.WARN, "right")

	local cards: { [string]: any } = {}
	local prices: { [string]: string } = {}
	for i, e in list do
		local item = e.Item
		local row, col = (i - 1) // COLS, (i - 1) % COLS
		local inRow = math.min(COLS, #list - row * COLS)
		local x = (W - (inRow * CARD_W + (inRow - 1) * GAP)) / 2 + col * (CARD_W + GAP)
		local y = TOP + row * (CARD_H + GAP)
		UI.shadow(win, e.Key, x, y, CARD_W, CARD_H, 18, 2)
		local f = UI.plate(win, e.Key, x, y, CARD_W, CARD_H, 18, UI.COLOR[item.Color] or UI.COLOR.gold, 3)
		UI.studs(f, Vector2.new(48, 48), 0.78, 17, 3)
		local z = f.ZIndex
		UI.text(f, "Title", item.Name, CARD_W / 2, 22, fitSize(item.Name, CARD_W - 20, 24), z + 2)
		-- Rayons derrière les produits phares (VIP, pack de départ).
		if e.Key == "VIP" or e.Key == "Starter" then
			UI.rays(f, 56, 78, 120, z + 1)
		end
		UI.sticker(f, "Icon", Assets[item.Icon] or Assets.Gem, 56, 78, 64, z + 2, true)
		UI.text(f, "Tag", item.Tag, CARD_W - 74, 76, fitSize(item.Tag, 120, 38), z + 2, UI.GOLD)
		local desc = UI.text(f, "Desc", if item.PaidRandom then luckOdds() else item.Desc, CARD_W / 2, 150, 18, z + 2)
		desc.AutomaticSize = Enum.AutomaticSize.None
		desc.Size = UDim2.fromOffset(CARD_W - 24, 80)
		desc.TextWrapped = true
		local buy = UI.button(f, "Buy", 14, CARD_H - BUY_H - 12, CARD_W - 28, BUY_H, 14, GREY, z + 2, { action = "buy", arg = e.Key })
		UI.text(buy, "Price", if item.Id > 0 then "…" else "BIENTÔT", (CARD_W - 28) / 2, BUY_H / 2 - 2, 24, buy.ZIndex + 2)
		cards[e.Key] = f
	end

	local function refresh()
		local now = os.time()
		for _, e in list do
			local item, f = e.Item, cards[e.Key]
			local label: string
			local pal, pressable = UI.COLOR.lime, true
			local owned = (item.Kind == "Pass" and player:GetAttribute("Perk" .. e.Key) == true)
				or (item.Limit ~= nil and e.Key == "Starter" and player:GetAttribute("PerkStarter") == true)
			local untilAttr = if item.Minutes and item.PaidRandom then "LuckUntil" elseif item.Minutes and item.Kind == "Product" and not item.Limit then "BoostUntil" else nil
			local left = if untilAttr then (tonumber(player:GetAttribute(untilAttr)) or 0) - now else 0
			if owned then
				label, pressable = if item.Kind == "Pass" then "POSSÉDÉ" else "ACHETÉ", false
			elseif item.Id <= 0 then
				label, pal = "BIENTÔT", GREY
			else
				label = prices[e.Key] or "…"
			end
			-- Boost en cours : temps restant sur la carte, l'achat reste possible (la durée s'ajoute).
			UI.setText(f.Tag, if left > 0 and not owned then clock(left) else item.Tag)
			f.Buy.Price.Text = label
			paint(f.Buy, pal, pressable)
			f.Buy.Active = pressable
		end
	end

	-- Prix réels (régionaux) lus chez Roblox, une fois.
	for _, e in list do
		local item = e.Item
		if item.Id > 0 then
			task.spawn(function()
				local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, item.Id, if item.Kind == "Pass" then Enum.InfoType.GamePass else Enum.InfoType.Product)
				local robux = ok and type(info) == "table" and tonumber(info.PriceInRobux) or item.Price
				prices[e.Key] = `R$ {UI.number(robux)}`
				refresh()
			end)
		end
	end
	for _, name in { "PerkVIP", "PerkBigBag", "PerkGold2x", "PerkReserve48", "PerkStarter", "BoostUntil", "LuckUntil" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	task.spawn(function()
		while gui.Parent do
			task.wait(1)
			if gui.Enabled then
				refresh() -- temps restant des boosts
			end
		end
	end)

	local turn = 0
	local function say(str: string, good: boolean)
		UI.setText(message, str)
		message.TextColor3 = if good then UI.LIME else UI.WARN
		turn += 1
		local mine = turn
		task.delay(2.5, function()
			if turn == mine then
				UI.setText(message, "")
			end
		end)
	end
	local busy = false
	UI.live(gui, {
		buy = function(key: string)
			local item = ShopCatalog.Items[key]
			if busy or not item or not cards[key].Buy.Active then
				return
			end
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
		end,
	})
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
	refresh()
	return gui
end

return ShopMenu
