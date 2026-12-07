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
local W, ROW_H, STEP = 760, 92, 104
local BUY_W = 200
local VISIBLE_ROWS = 4.4 -- la ligne coupée montre que la liste défile

local function paint(button: any, pal: { Color3 })
	button.BackgroundColor3 = pal[3]
	button.Face.UIGradient.Color = ColorSequence.new(pal[1], pal[2])
end

-- Crée la fenêtre (fermée). `onReady(true)` : au moins un achat possible.
function UpgradeMenu.new(onReady: (ready: boolean) -> ()): ScreenGui
	local player = Players.LocalPlayer
	-- Pas de bande vide sous la liste (IMP-082) : le message d'achat s'affiche par-dessus le bas de la liste.
	local H = 60 + VISIBLE_ROWS * STEP
	local gui, s = UI.screen(player:WaitForChild("PlayerGui"), "Upgrades", W, H)
	local win = UI.window(s, W, H, "Améliorations", Assets.Upgrade)
	local message = UI.text(win, "Message", "", W / 2, H - 34, 30, 9, UI.WARN)

	local scroll = UI.new("ScrollingFrame", {
		Name = "Scroll", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 44), Size = UDim2.fromOffset(W - 24, VISIBLE_ROWS * STEP), ZIndex = 2,
		ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.fromHex("9A9A9A"), BottomImage = "", TopImage = "",
		ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.fromOffset(0, #ROWS * STEP + 8),
	}, win)
	local content = UI.new("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromOffset(W - 40, #ROWS * STEP + 8), ZIndex = 2 }, scroll)
	local rows: { [string]: any } = {}
	for i, r in ROWS do
		local y, w = 8 + (i - 1) * STEP, W - 56
		UI.shadow(content, r.Id, 8, y, w, ROW_H, 16, 2)
		local f = UI.rect(content, r.Id, 8, y, w, ROW_H, 16, 2, r.Color[3])
		UI.ink(f, 4)
		local face = UI.rect(f, "Face", 0, 0, w, ROW_H - 6, 15, 2)
		UI.grad(face, r.Color[1], r.Color[2])
		UI.studs(face, Vector2.new(48, 48), 0.72, 15)
		if r.Icon then
			UI.sticker(f, "Icon", r.Icon, 50, 42, 64, 4)
		else
			GemModel.icon(f, "Icon", 50, 42, 70, 4)
		end
		UI.text(f, "Title", r.Title, 100, 28, 26, 5, UI.WHITE, "left")
		UI.text(f, "Desc", r.Desc, 100, 60, 20, 5, UI.WHITE, "left")
		local buy = UI.button(f, "Buy", w - BUY_W - 18, 12, BUY_W, 64, 14, GREY, 4, if r.Upgrade then { action = "buy", arg = r.Id } else nil)
		UI.art(buy, "Coin", Assets.Coin, 30, 29, 36, 6).Visible = false
		UI.text(buy, "Price", if r.Upgrade then "…" else "BIENTÔT", BUY_W / 2, 29, 26, 6)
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
			f.Title.Text = `{r.Title} · {level}/{maxLevel[r.Id]}`
			f.Desc.Text = `{r.Desc} : {upgrade.Effect(level)}` .. (if cost then ` → {upgrade.Effect(level + 1)}` else "")
			f.Buy.Coin.Visible = cost ~= nil
			f.Buy.Price.Text = if cost then UI.number(cost) else "MAXIMUM"
			f.Buy.Price.Position = UDim2.fromOffset(BUY_W / 2 + (if cost then 18 else 0), 29)
			f.Buy.Price.TextColor3 = if payable or not cost then UI.WHITE else UI.WARN
			paint(f.Buy, if payable then UI.COLOR.lime else GREY)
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
