--!nonstrict
-- Fenêtre « Améliorations » du hub (IMP-069, style Folk Toybox depuis IMP-180) : sac, enclos, durée des bonus, chance
-- (IMP-071), Gold (IMP-073), bouclier (IMP-074), gemmes (IMP-075), rangés en trois onglets de trois cartes au plus.
-- Une carte : titre, icône, niveau, une ligne d'effet (« 10 → 12 »), bouton d'achat ; son détail s'affiche en bas
-- quand on la touche. Le serveur vérifie et débite (commande « Sanctuary ») ; niveaux et pièces sont lus dans les
-- attributs du joueur. Dès qu'un achat est possible, la carte rayonne, son onglet porte un « ! » et onReady(true) est
-- appelé (mise en évidence décidée le 2026-12-07). Ajouter une amélioration : une entrée dans ROWS.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BonusConfig = require(ReplicatedStorage.Shared.Run.BonusConfig)
local CoinConfig = require(ReplicatedStorage.Shared.Run.CoinConfig)
local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local Endurance = require(ReplicatedStorage.Shared.Run.Endurance)
local GemConfig = require(ReplicatedStorage.Shared.Run.GemConfig)
local ShopCatalog = require(ReplicatedStorage.Shared.Shop.ShopCatalog)
local Net = require(ReplicatedStorage.LihFolk.Net)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)
local Toy = require(ReplicatedStorage.Shared.UI.Toy)
local K, S, M = Toy.K, Toy.S, Toy.M

local UpgradeMenu = {}

local function comma(str: string): string
	return (string.gsub(str, "%.", ","))
end

-- Tab : onglet de la carte. Effect(level) : valeur affichée au niveau donné.
local ROWS = {
	{ Id = "Bag", Tab = "Course", Title = "Sac magique", Icon = Assets.Bag, Desc = "Places pour les créatures dans ton sac pendant la course.", Action = "UpgradeBag", Level = "BagLevel", Cost = CreatureConfig.bagCost,
		Effect = function(level)
			return tostring(CreatureConfig.bagCapacity(level) + (if Players.LocalPlayer:GetAttribute("PerkBigBag") then ShopCatalog.BagBonus else 0))
		end },
	{ Id = "Shield", Tab = "Course", Title = "Bouclier", Icon = Assets.Shield, Desc = "Chocs encaissés par le bouclier avant qu'il se brise.", Action = "UpgradeShield", Level = "ShieldLevel", Cost = BonusConfig.shieldCost,
		Effect = function(level)
			return `{BonusConfig.shieldCharges(level)} chocs`
		end },
	{ Id = "Duration", Tab = "Course", Title = "Durée des bonus", Icon = Assets.Clock, Desc = "Les bonus ramassés en course durent plus longtemps.", Action = "UpgradeBonus", Level = "BonusDurationLevel", Cost = BonusConfig.durationCost,
		Effect = function(level)
			return `+{math.round(level * BonusConfig.DurationPerLevel * 100)} %`
		end },
	{ Id = "Endurance", Tab = "Course", Title = "Endurance", Icon = Assets.Shoe, Desc = "Le gardien te rattrape moins vite. Conseillée : 5 par zone, affichée à chaque checkpoint.", Action = "UpgradeEndurance", Level = "EnduranceLevel", Cost = Endurance.cost,
		Effect = function(level)
			return tostring(level)
		end },
	{ Id = "Luck", Tab = "Butin", Title = "Chance", Icon = Assets.Trophy, Desc = "Plus de créatures rares. Valeur : chance de tomber sur une légendaire.", Action = "UpgradeLuck", Level = "LuckLevel", Cost = CreatureConfig.luckCost,
		Effect = function(level)
			return comma(string.format("%.1f %%", CreatureConfig.rarityChance("Legendary", level)))
		end },
	{ Id = "Gold", Tab = "Butin", Title = "Gold", Icon = Assets.Coin, Desc = "Plus de pièces ramassées en course (pas les revenus de l'enclos).", Action = "UpgradeGold", Level = "GoldLevel", Cost = CoinConfig.goldCost,
		Effect = function(level)
			return comma(`+{math.round(level * CoinConfig.GoldPerLevel * 1000) / 10} %`)
		end },
	{ Id = "Gem", Tab = "Butin", Title = "Gemmes", Icon = Assets.Gem, Desc = "Chance de trouver une gemme tous les 100 m.", Action = "UpgradeGem", Level = "GemLevel", Cost = GemConfig.cost,
		Effect = function(level)
			return comma(string.format("%.2f %%", GemConfig.chance(level)))
		end },
	{ Id = "Pen", Tab = "Enclos", Title = "Enclos", Icon = Assets.Pen, Desc = "Places pour les créatures dans ton enclos du sanctuaire.", Action = "UpgradePen", Level = "PenLevel", Cost = CreatureConfig.penCost,
		Effect = function(level)
			return `{CreatureConfig.penCapacity(level)} places`
		end },
}

local I = Toy.ICON
local TABS = {
	{ Id = "Course", Icon = I.speed, Card = K.cs("86DCFF", "3FA8F2", "2276D4") },
	{ Id = "Butin", Icon = I.coins, Card = K.cs("FFE27A", "FFB52E", "E8801A") },
	{ Id = "Enclos", Icon = I.paw, Card = K.cs("D7A6FF", "9C55F0", "6A28C8") },
}
local MESSAGES = {
	NotEnough = "Pas assez de pièces !",
	MaxLevel = "Niveau maximal atteint.",
	NotReady = "Chargement de ta sauvegarde…",
}
local HEAD = K.cs("C9FF92", "66E63C", "2FB21F")
local W, H, HH = 900, 572, K.HH
local GAP = 18

-- Crée la fenêtre (fermée). `onReady(true)` : au moins un achat possible.
function UpgradeMenu.new(onReady: (ready: boolean) -> ()): ScreenGui
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local gui, pop = K.shell({ name = "Upgrades", parent = playerGui, W = W, H = H, title = "Améliorations", titleW = 460, icon = I.strength, head = HEAD })

	local TAB_Y = HH + 22
	local PAGE_Y = TAB_Y + 58 + 22
	local PAGE_H = H - PAGE_Y - 66
	local current = "Course"
	local show
	local tabs, selectTab = Toy.tabs(gui, pop, W, TAB_Y, TABS, function(id)
		show(id)
	end)
	local pages = {}
	for _, t in TABS do
		pages[t.Id] = M.new("Frame", pop, { Name = "Page_" .. t.Id, Position = UDim2.fromOffset(24, PAGE_Y), Size = UDim2.fromOffset(W - 48, PAGE_H), BackgroundTransparency = 1, ZIndex = 3, Visible = false })
		-- « ! » sur l'onglet qui cache un achat possible
		local dot = M.new("Frame", tabs[t.Id], { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -16, 0, 16), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = Color3.fromHex("FF2A2A"), ZIndex = 12, Visible = false })
		M.new("UICorner", dot, { CornerRadius = UDim.new(1, 0) })
		M.stroke(dot, Color3.new(0, 0, 0), 2.5)
		M.text(dot, "!", 18, { name = "Mark", z = 13 })
	end
	local detail = Toy.detail(pop, W, H)

	local cards = {}
	local pw, ch = W - 48, PAGE_H - 12
	for _, t in TABS do
		local list = {}
		for _, r in ROWS do
			if r.Tab == t.Id then
				table.insert(list, r)
			end
		end
		local page = pages[t.Id]
		if #list == 1 then
			-- Amélioration seule : grande carte à l'horizontale.
			local r = list[1]
			local f = K.panel(page, r.Id, UDim2.fromOffset(0, 6), Vector2.new(pw, ch), t.Card, 3, 0.84)
			K.rays(f, UDim2.fromOffset(170, ch / 2), 560, "FFFFFF", 0.6, 3)
			K.icon(f, r.Icon, 140, UDim2.fromOffset(170, ch / 2), 6, -6).Name = "Icon"
			M.text(f, r.Title, 44, { name = "Title", pos = UDim2.fromOffset(330, 24), size = UDim2.fromOffset(pw - 360, 54), alignX = Enum.TextXAlignment.Left, z = 6 })
			Toy.bar(f, "Level", UDim2.fromOffset(330, 92), Vector2.new(300, 28), nil, 6)
			M.text(f.Level, "", 18, { name = "Count", z = 9, w = 2.5 })
			M.text(f, "", 32, { name = "Effect", pos = UDim2.fromOffset(330, 130), size = UDim2.fromOffset(pw - 360, 40), alignX = Enum.TextXAlignment.Left, z = 6, color = Toy.CREAM })
			K.button(f, "Buy", UDim2.fromOffset(330, ch - 96), Vector2.new(260, 72), Toy.SLATE, "…", 32, 6)
			cards[r.Id] = f
		else
			local n = math.max(#list, 3)
			local cw = math.floor((pw - (n - 1) * GAP) / n)
			local x0 = (pw - (#list * cw + (#list - 1) * GAP)) / 2
			for i, r in list do
				local f = K.panel(page, r.Id, UDim2.fromOffset(x0 + (i - 1) * (cw + GAP), 6), Vector2.new(cw, ch), t.Card, 3, 0.82)
				local iconY = 92
				K.rays(f, UDim2.fromOffset(cw / 2, iconY), cw * 2, "FFFFFF", 0.6, 3)
				M.text(f, r.Title, 26, { name = "Title", pos = UDim2.fromOffset(8, 10), size = UDim2.new(1, -16, 0, 36), z = 6, w = 2.5 }).TextScaled = true
				M.new("UITextSizeConstraint", f.Title, { MaxTextSize = 26 })
				K.icon(f, r.Icon, 84, UDim2.fromOffset(cw / 2, iconY), 6, -6).Name = "Icon"
				Toy.bar(f, "Level", UDim2.fromOffset(24, ch - 160), Vector2.new(cw - 48, 26), nil, 6)
				M.text(f.Level, "", 17, { name = "Count", z = 9, w = 2.5 })
				M.text(f, "", 30, { name = "Effect", pos = UDim2.fromOffset(8, ch - 124), size = UDim2.new(1, -16, 0, 40), z = 6, color = Toy.CREAM })
				K.button(f, "Buy", UDim2.fromOffset(16, ch - 74), Vector2.new(cw - 32, 58), Toy.SLATE, "…", 28, 6)
				M.new("TextButton", f, { Name = "Hit", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4 })
				cards[r.Id] = f
			end
		end
		for _, c in page:GetChildren() do
			if c:IsA("GuiObject") then
				K.soft(c, 8, 0.25)
			end
		end
	end
	-- Pièce devant le prix (cachée au niveau maximal).
	for _, f in cards do
		local bh = f.Buy.Size.Y.Offset
		K.icon(f.Buy, Assets.Coin, bh - 20, UDim2.fromOffset(bh / 2 + 4, bh / 2), 9, -8).Name = "Coin"
		for _, l in { f.Buy.Label, f.Effect } do
			l.TextScaled = true -- « 24 places → 29 places » doit tenir dans la carte
			M.new("UITextSizeConstraint", l, { MaxTextSize = l.TextSize })
		end
	end
	K.finish(gui, nil, playerGui)

	-- Niveau maximal : le premier niveau sans prix. On part de 1 : certaines commencent au niveau 1 (bouclier).
	local maxLevel = {}
	for _, r in ROWS do
		local level = 1
		while r.Cost(level) ~= nil and level < 1000 do
			level += 1
		end
		maxLevel[r.Id] = level
	end

	local turn = 0
	local defaultDetail = "Touche une carte pour lire son détail."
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

	local painted = {}
	local function refresh()
		local coins = player:GetAttribute("Coins")
		local ready = false
		local tabReady = {}
		for _, r in ROWS do
			local level = player:GetAttribute(r.Level)
			local f = cards[r.Id]
			if type(level) ~= "number" then
				continue
			end
			local cost = r.Cost(level)
			local payable = cost ~= nil and type(coins) == "number" and coins >= cost
			ready = ready or payable
			tabReady[r.Tab] = tabReady[r.Tab] or payable
			f.Level.Count.Text = `NIV. {level}/{maxLevel[r.Id]}`
			Toy.setBar(f.Level, level / maxLevel[r.Id])
			f.Effect.Text = r.Effect(level) .. (if cost then ` → {r.Effect(level + 1)}` else "")
			local seq = if not cost then K.C.gold elseif payable then K.C.buy else Toy.SLATE
			if painted[r.Id] ~= seq then
				painted[r.Id] = seq
				Toy.paint(gui, f.Buy, seq)
			end
			f.Buy.Coin.Visible = cost ~= nil
			f.Buy.Label.Text = if cost then M.short(cost) else "MAXIMUM"
			f.Rays.Visible = payable
		end
		for id, b in tabs do
			b.Dot.Visible = tabReady[id] == true and id ~= current
		end
		onReady(ready)
	end
	player:GetAttributeChangedSignal("Coins"):Connect(refresh)
	player:GetAttributeChangedSignal("PerkBigBag"):Connect(refresh)
	for _, r in ROWS do
		player:GetAttributeChangedSignal(r.Level):Connect(refresh)
	end

	function show(name: string)
		current = name
		selectTab(name)
		for id, p in pages do
			p.Visible = id == name
		end
		setDetail(defaultDetail)
		refresh()
		S.cascade(Toy.cards(pages[name]), 0.05)
	end

	local busy = false
	for _, r in ROWS do
		local f = cards[r.Id]
		S.press(f.Buy, function()
			setDetail(r.Desc)
			if busy then
				return
			end
			busy = true
			local result = Net.Request("Sanctuary", r.Action)
			busy = false
			if result.ok then
				say(`{r.Title} : amélioré !`, true)
				S.burst(f, UDim2.fromScale(0.5, 0.35), 14)
			else
				say(MESSAGES[result.code] or "Action impossible, réessaie.", false)
			end
		end, 1.05)
		local hit = f:FindFirstChild("Hit")
		if hit then
			hit.MouseEnter:Connect(function()
				setDetail(r.Desc)
			end)
			hit.Activated:Connect(function()
				setDetail(r.Desc)
			end)
		end
	end

	S.window(gui, Vector2.new(W, H), function()
		show(current)
	end)
	refresh()
	return gui
end

return UpgradeMenu
