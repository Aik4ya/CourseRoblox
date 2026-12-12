--!strict
-- Bilan de fin de course (IMP-041, style Folk Toybox depuis IMP-185). Toutes les valeurs viennent du serveur
-- (RunSession.endRun). Le joueur est déjà ramené au hub derrière cet écran : le bouton ne fait que le fermer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BonusConfig = require(ReplicatedStorage.Shared.Run.BonusConfig)
local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)
local Toy = require(ReplicatedStorage.Shared.UI.Toy)
local K, S, M = Toy.K, Toy.S, Toy.M

local RunResult = {}

export type Summary = {
	Reason: string,
	Kept: boolean, -- pièces mises à l'abri (sinon perdues)
	Meters: number,
	Zone: number,
	ZoneName: string?,
	Coins: number,
	Gems: number, -- IMP-075
	Creatures: string, -- sac en fin de course (CreatureConfig.encodeBag)
	Secured: number, -- portefeuille après la course
	Bonuses: { [string]: number },
	Best: number,
	NewBest: boolean,
}

local TITLES = {
	Secured = { "Butin sécurisé !", Assets.Check, K.C.buy },
	Caught = { "Attrapé !", Assets.Skull, K.C.close },
	Hit = { "Attrapé !", Assets.Skull, K.C.close }, -- une seule vie (IMP-084)
}

local W, H, HH = 820, 640, K.HH
local CARD_W, CARD_H, GAP = 370, 96, 14
local LEFT_X, RIGHT_X = 30, W - 30 - CARD_W
local BONUS_ICONS = { Magnet = Assets.Magnet, Shield = Assets.Shield, Jetpack = Assets.Rocket }
local gui: ScreenGui? = nil

function RunResult.close()
	local old = gui
	gui = nil
	if old then
		old:SetAttribute("Open", false) -- retire aussi le flou
		task.delay(0.4, function()
			old:Destroy() -- le kit retire aussi son plan 3D
		end)
	end
end

local function line(p: Instance, name: string, str: string, x: number, y: number, size: number, w: number, col: Color3?, center: boolean?): TextLabel
	local t = M.text(p, str, size, {
		name = name, anchor = Vector2.new(if center then 0.5 else 0, 0.5), pos = UDim2.fromOffset(x, y), size = UDim2.fromOffset(w, math.ceil(size * 1.35)),
		alignX = if center then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left, z = 8, color = col,
	})
	t.TextScaled = true
	M.new("UITextSizeConstraint", t, { MaxTextSize = size })
	return t
end

-- Carte à lire (sans lèvre) : icône, petit titre, gros chiffre.
local function stat(pop: Instance, name: string, x: number, row: number, seq: ColorSequence, icon: string, title: string, value: string): Frame
	local f = K.panel(pop, name, UDim2.fromOffset(x, HH + 22 + row * (CARD_H + GAP)), Vector2.new(CARD_W, CARD_H), seq, 3, 0.84)
	K.tight(f, 5)
	K.icon(f, icon, 66, UDim2.fromOffset(52, CARD_H / 2), 6)
	line(f, "Title", title, 100, 28, 18, CARD_W - 112, Toy.CREAM)
	line(f, "Value", value, 100, 62, 34, CARD_W - 112)
	return f
end

function RunResult.show(summary: Summary)
	RunResult.close()
	local title = TITLES[summary.Reason] or { "Course terminée", Assets.Shoe, K.C.gold }
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local screen, pop = K.shell({ name = "RunResult", parent = playerGui, W = W, H = H, order = 50, title = title[1], titleW = 520, icon = title[2], head = title[3] })
	local kept = summary.Kept

	local creatures = CreatureConfig.decodeBag(summary.Creatures)
	local count = #creatures
	stat(pop, "Distance", LEFT_X, 0, Toy.RARITY.Rare, Assets.Shoe, "DISTANCE", `{UI.number(summary.Meters)} m`)
	local best = stat(pop, "Best", RIGHT_X, 0, K.C.gold, Assets.Trophy, "RECORD", `{UI.number(summary.Best)} m`)
	if summary.NewBest then
		line(best, "New", "NOUVEAU !", CARD_W - 130, 28, 20, 118, Toy.BAD)
	end
	stat(pop, "Coins", LEFT_X, 1, if kept then K.C.buy else K.C.close, Assets.Coin,
		if kept then "PIÈCES GAGNÉES" else "PIÈCES PERDUES", (if kept then "+" else "-") .. UI.number(summary.Coins))
	stat(pop, "Creatures", RIGHT_X, 1, if kept then Toy.PURPLE else K.C.close, Assets.Paw,
		if kept then "CRÉATURES SAUVÉES" else "CRÉATURES PERDUES", `×{count}`)
	stat(pop, "Gems", LEFT_X, 2, if kept then K.RARITY.Mythic[1] else K.C.close, Assets.Gem,
		if kept then "GEMMES GAGNÉES" else "GEMMES PERDUES", `×{summary.Gems}`)

	-- Bonus ramassés (IMP-082) : leurs icônes et leur nombre.
	local bonusCard = K.panel(pop, "Bonuses", UDim2.fromOffset(RIGHT_X, HH + 22 + 2 * (CARD_H + GAP)), Vector2.new(CARD_W, CARD_H), K.cs("A8F4FF", "3CC8E0", "1C8FB0"), 3, 0.84)
	K.tight(bonusCard, 5)
	line(bonusCard, "Title", "BONUS RAMASSÉS", 20, 26, 18, CARD_W - 40, Toy.CREAM)
	local x = 44
	for _, kind in BonusConfig.Types do
		local n = summary.Bonuses[kind]
		if n then
			K.icon(bonusCard, BONUS_ICONS[kind] or Assets.Clock, 46, UDim2.fromOffset(x, 62), 6)
			line(bonusCard, "Count" .. kind, `×{n}`, x + 28, 64, 28, 64)
			x += 110
		end
	end
	if x == 44 then
		line(bonusCard, "None", "Aucun", 20, 62, 28, 200)
	end

	-- Détails en petit : zone, blocs (sans dire ce qu'ils contiennent).
	local y = HH + 22 + 3 * (CARD_H + GAP) + 10
	line(pop, "Zone", `Zone {summary.Zone}` .. (if summary.ZoneName then ` : {summary.ZoneName}` else ""), W / 2, y, 24, W - 60, nil, true)
	if count > 0 then
		line(pop, "Names", if count > 1 then `{count} blocs scellés` else "1 bloc scellé", W / 2, y + 32, 18, W - 60, if kept then Toy.GOOD else Toy.BAD, true)
	end
	local ok = K.button(pop, "Ok", UDim2.fromOffset(W / 2 - 150, H - 104), Vector2.new(300, 84), K.C.buy, if kept then "SUPER !" else "OK", 40, 6)
	K.tight(ok, 6)
	S.press(ok, RunResult.close, 1.06)

	K.finish(screen, nil, playerGui)
	S.window(screen, Vector2.new(W, H))
	-- La croix ferme aussi : l'écran est alors détruit.
	screen:GetAttributeChangedSignal("Open"):Connect(function()
		if screen:GetAttribute("Open") ~= true and gui == screen then
			RunResult.close()
		end
	end)
	screen:SetAttribute("Open", true)
	gui = screen
end

return RunResult
