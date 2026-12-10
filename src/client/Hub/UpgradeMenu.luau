--!strict
-- Fenêtre « Améliorations » du hub (IMP-069), à la place des panneaux devant les terrains : sac, enclos, durée des
-- bonus, chance (IMP-071), Gold (IMP-073), bouclier (IMP-074), gemmes (IMP-075). Le serveur vérifie et débite (commande « Sanctuary ») ; niveaux et pièces sont lus dans
-- les attributs du joueur. Dès qu'un achat est possible, son bouton passe au vert et onReady(true) est appelé.
-- Ajouter une amélioration : une entrée dans ROWS.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BonusConfig = require(ReplicatedStorage.Shared.Run.BonusConfig)
local CoinConfig = require(ReplicatedStorage.Shared.Run.CoinConfig)
local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local GemConfig = require(ReplicatedStorage.Shared.Run.GemConfig)
local Net = require(ReplicatedStorage.LihFolk.Net)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)

local GemModel = require(script.Parent.Parent.Run.GemModel)

local UpgradeMenu = {}

type Upgrade = {
	Action: string, -- commande « Sanctuary »
	Level: string, -- attribut du joueur
	Cost: (level: number) -> number?,
	Effect: (level: number) -> string,
}
type Row = { Id: string, Title: string, Desc: string, Icon: string?, Color: { Color3 }, Upgrade: Upgrade? } -- sans Icon : gemme ; sans Upgrade : bientôt

local ROWS: { Row } = {
	{
		Id = "Bag", Title = "Sac magique", Desc = "Places", Icon = Assets.Bag, Color = UI.COLOR.blue,
		Upgrade = {
			Action = "UpgradeBag", Level = "BagLevel", Cost = CreatureConfig.bagCost,
			Effect = function(level: number): string
				return tostring(CreatureConfig.bagCapacity(level))
			end,
		},
	},
	{
		Id = "Pen", Title = "Enclos", Desc = "Places", Icon = Assets.Pen, Color = UI.COLOR.purple,
		Upgrade = {
			Action = "UpgradePen", Level = "PenLevel", Cost = CreatureConfig.penCost,
			Effect = function(level: number): string
				return tostring(CreatureConfig.penCapacity(level))
			end,
		},
	},
	{
		Id = "Duration", Title = "Durée des bonus", Desc = "Durée", Icon = Assets.Clock, Color = UI.COLOR.orange,
		Upgrade = {
			Action = "UpgradeBonus", Level = "BonusDurationLevel", Cost = BonusConfig.durationCost,
			Effect = function(level: number): string
				return `+{math.round(level * BonusConfig.DurationPerLevel * 100)} %`
			end,
		},
	},
	{
		Id = "Luck", Title = "Chance", Desc = "Légendaire", Icon = Assets.Trophy, Color = UI.COLOR.sky,
		Upgrade = {
			Action = "UpgradeLuck", Level = "LuckLevel", Cost = CreatureConfig.luckCost,
			Effect = function(level: number): string
				return (string.gsub(string.format("%.1f %%", CreatureConfig.rarityChance("Legendary", level)), "%.", ","))
			end,
		},
	},
	{
		Id = "Gold", Title = "Multiplicateur de Gold", Desc = "Pièces de course", Icon = Assets.Coin, Color = UI.COLOR.gold,
		Upgrade = {
			Action = "UpgradeGold", Level = "GoldLevel", Cost = CoinConfig.goldCost,
			Effect = function(level: number): string
				return (string.gsub(`+{math.round(level * CoinConfig.GoldPerLevel * 1000) / 10} %`, "%.", ","))
			end,
		},
	},
	{
		Id = "Shield", Title = "Résistance du bouclier", Desc = "Chocs encaissés", Icon = Assets.Shield, Color = UI.COLOR.red,
		Upgrade = {
			Action = "UpgradeShield", Level = "ShieldLevel", Cost = BonusConfig.shieldCost,
			Effect = function(level: number): string
				return tostring(BonusConfig.shieldCharges(level))
			end,
		},
	},
	{
		Id = "Gem", Title = "Chance de gemmes", Desc = "Par 100 m", Icon = nil, Color = UI.COLOR.pink,
		Upgrade = {
			Action = "UpgradeGem", Level = "GemLevel", Cost = GemConfig.cost,
			Effect = function(level: number): string
				return (string.gsub(string.format("%.2f %%", GemConfig.chance(level)), "%.", ","))
			end,
		},
	},
}

local MESSAGES = {
	NotEnough = "Pas assez de pièces !",
	MaxLevel = "Niveau maximal atteint.",
	NotReady = "Chargement de ta sauvegarde…",
}
local GREY = { Color3.fromHex("8A8A94"), Color3.fromHex("62626C"), Color3.fromHex("3E3E46") }
-- Une carte par amélioration, 4 en haut et le reste centré dessous : tout se voit sans défiler. Fenêtre dessinée
-- petite, texte de 18 px au moins, pour rester lisible sur téléphone ; agrandie jusqu'à ×1,4 sur grand écran.
local W, H = 1040, 460
local TOP = 40
local COLS, GAP = 4, 14
local CARD_W = math.floor((W - 40 - (COLS - 1) * GAP) / COLS)
local CARD_H = 196
local BUY_H = 44

local function paint(button: any, pal: { Color3 })
	button.BackgroundColor3 = pal[3]
	button.Face.UIGradient.Color = ColorSequence.new(pal[1], pal[2])
end

-- Taille de texte qui tient dans `width` (Montserrat Heavy : environ 0,6 × taille par caractère).
local function fitSize(str: string, width: number, max: number): number
	return math.clamp(math.floor(width / ((utf8.len(str) or #str) * 0.6)), 14, max)
end

-- Crée la fenêtre (fermée). `onReady(true)` : au moins un achat possible.
function UpgradeMenu.new(onReady: (ready: boolean) -> ()): ScreenGui
	local player = Players.LocalPlayer
	local gui, s = UI.screen(player:WaitForChild("PlayerGui"), "Upgrades", W, H)
	local win = UI.window(s, W, H, "Améliorations", Assets.Upgrade)
	gui:SetAttribute("MaxFit", 1.4)
	-- Message d'achat sur le bord du haut, entre le titre et le X.
	local message = UI.text(win, "Message", "", W - 96, 4, 24, 9, UI.WARN, "right")

	local rows: { [string]: any } = {}
	for i, r in ROWS do
		local row, col = (i - 1) // COLS, (i - 1) % COLS
		local inRow = math.min(COLS, #ROWS - row * COLS)
		local rowW = inRow * CARD_W + (inRow - 1) * GAP
		local x = (W - rowW) / 2 + col * (CARD_W + GAP)
		local y = TOP + row * (CARD_H + GAP)
		-- Carte plate : seul son bouton d'achat se presse.
		UI.shadow(win, r.Id, x, y, CARD_W, CARD_H, 18, 2)
		local f = UI.plate(win, r.Id, x, y, CARD_W, CARD_H, 18, r.Color, 3)
		UI.studs(f, Vector2.new(48, 48), 0.78, 17, 3)
		local cx, z = CARD_W / 2, f.ZIndex
		UI.text(f, "Title", r.Title, cx, 22, fitSize(r.Title, CARD_W - 20, 22), z + 2)
		-- Icône à gauche, jauge de niveau à droite.
		local glow = UI.rays(f, 44, 64, 110, z + 1)
		glow.Visible = false
		if r.Icon then
			UI.sticker(f, "Icon", r.Icon, 44, 64, 58, z + 2, true)
		else
			GemModel.icon(f, "Icon", 44, 64, 62, z + 2)
		end
		local barW = CARD_W - 98
		local level = UI.bar(f, "Level", 84, 50, barW, 30, UI.COLOR.lime, z + 1)
		UI.text(level, "Count", "", barW / 2, 15, 20, z + 4)
		UI.text(f, "Desc", r.Desc, cx, 100, 18, z + 2)
		UI.text(f, "Effect", "", cx, 122, 22, z + 2, UI.WHITE)
		local buy = UI.button(f, "Buy", 14, CARD_H - BUY_H - 12, CARD_W - 28, BUY_H, 14, GREY, z + 2, if r.Upgrade then { action = "buy", arg = r.Id } else nil)
		UI.art(buy, "Coin", Assets.Coin, 30, BUY_H / 2 - 2, 30, buy.ZIndex + 2).Visible = false
		UI.text(buy, "Price", if r.Upgrade then "…" else "BIENTÔT", (CARD_W - 28) / 2, BUY_H / 2 - 2, 24, buy.ZIndex + 2)
		rows[r.Id] = f
	end

	-- Niveau maximal de chaque amélioration : le premier niveau sans prix. On part de 1, car certaines commencent
	-- au niveau 1 (bouclier) et n'ont pas de prix au niveau 0.
	local maxLevel: { [string]: number } = {}
	for _, r in ROWS do
		if r.Upgrade then
			local level = 1
			while r.Upgrade.Cost(level) ~= nil and level < 1000 do
				level += 1
			end
			maxLevel[r.Id] = level
		end
	end

	local function refresh()
		local coins = player:GetAttribute("Coins")
		local ready = false
		for _, r in ROWS do
			local upgrade = r.Upgrade
			local level = upgrade and player:GetAttribute(upgrade.Level)
			if not upgrade or type(level) ~= "number" then
				continue
			end
			local f = rows[r.Id]
			local cost = upgrade.Cost(level)
			local payable = cost ~= nil and type(coins) == "number" and coins >= cost
			ready = ready or payable
			f.Level.Count.Text = `NIV. {level}/{maxLevel[r.Id]}`
			UI.setBar(f.Level, level / maxLevel[r.Id])
			local effect = upgrade.Effect(level) .. (if cost then ` → {upgrade.Effect(level + 1)}` else "")
			f.Effect.Text = effect
			f.Effect.TextSize = fitSize(effect, CARD_W - 24, 22)
			f.Buy.Coin.Visible = cost ~= nil
			f.Buy.Price.Text = if cost then UI.number(cost) else "MAXIMUM"
			f.Buy.Price.Position = UDim2.fromOffset((CARD_W - 28) / 2 + (if cost then 14 else 0), BUY_H / 2 - 2)
			f.Buy.Price.TextColor3 = if payable or not cost then UI.WHITE else UI.WARN
			paint(f.Buy, if payable then UI.COLOR.lime else GREY)
			-- Achat possible : la carte rayonne (mise en évidence décidée le 2026-12-07).
			f.Rays.Visible = payable
		end
		onReady(ready)
	end
	player:GetAttributeChangedSignal("Coins"):Connect(refresh)
	for _, r in ROWS do
		if r.Upgrade then
			player:GetAttributeChangedSignal(r.Upgrade.Level):Connect(refresh)
		end
	end

	local busy = false
	local turn = 0
	UI.live(gui, {
		buy = function(id: string)
			if busy then
				return
			end
			for _, r in ROWS do
				if r.Id == id and r.Upgrade then
					busy = true
					local result = Net.Request("Sanctuary", r.Upgrade.Action)
					busy = false
					UI.setText(message, if result.ok then `{r.Title} : amélioré !` else MESSAGES[result.code] or "Action impossible, réessaie.")
					message.TextColor3 = if result.ok then UI.LIME else UI.WARN
					turn += 1
					local mine = turn
					task.delay(2, function()
						if turn == mine then
							UI.setText(message, "")
						end
					end)
				end
			end
		end,
	})
	refresh()
	return gui
end

return UpgradeMenu
