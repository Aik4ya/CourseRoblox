--!strict
-- Bilan de fin de course (IMP-041, style Folk Stud en IMP-063). Toutes les valeurs viennent du serveur
-- (RunSession.endRun). Le joueur est déjà ramené au hub derrière cet écran : le bouton ne fait que le fermer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BonusConfig = require(ReplicatedStorage.Shared.Run.BonusConfig)
local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)

local GemModel = require(script.Parent.GemModel)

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
	Secured = { "Butin sécurisé !", Assets.Check },
	Caught = { "Attrapé !", Assets.Skull },
}

local W, H = 780, 540
local gui: ScreenGui? = nil

function RunResult.close()
	local old = gui
	gui = nil
	if old then
		UI.show(old, false) -- retire aussi le flou
		task.delay(0.3, function()
			old:Destroy()
		end)
	end
end

-- Plaque à lire (plate, sans lèvre) : icône, petit titre, gros chiffre.
local function stat(win: Frame, name: string, x: number, y: number, pal: { Color3 }, icon: string, title: string, value: string): Frame
	UI.shadow(win, name, x, y, 340, 100, 16, 2)
	local f = UI.plate(win, name, x, y, 340, 100, 16, pal, 3)
	UI.sticker(f, "Icon", icon, 54, 50, 70, 5)
	UI.text(f, "Title", title, 104, 28, 18, 6, UI.WHITE, "left")
	UI.text(f, "Value", value, 104, 62, 34, 6, UI.WHITE, "left")
	return f
end

function RunResult.show(summary: Summary)
	RunResult.close()
	local title = TITLES[summary.Reason] or { "Course terminée", Assets.Shoe }
	local screen, s = UI.screen(Players.LocalPlayer:WaitForChild("PlayerGui"), "RunResult", W, H, 50)
	local win = UI.window(s, W, H, title[1], title[2], false)

	local creatures = CreatureConfig.decodeBag(summary.Creatures)
	local count = #creatures
	stat(win, "Distance", 36, 56, UI.COLOR.blue, Assets.Shoe, "DISTANCE", `{UI.number(summary.Meters)} m`)
	local best = stat(win, "Best", W - 376, 56, UI.COLOR.gold, Assets.Trophy, "RECORD", `{UI.number(summary.Best)} m`)
	if summary.NewBest then
		UI.text(best, "New", "NOUVEAU !", 330, 4, 24, 8, UI.WARN, "right", 8):SetAttribute("Wiggle", 8)
	end
	stat(win, "Coins", 36, 172, if summary.Kept then UI.COLOR.lime else UI.COLOR.red, Assets.Coin,
		if summary.Kept then "PIÈCES GAGNÉES" else "PIÈCES PERDUES", (if summary.Kept then "+" else "-") .. UI.number(summary.Coins))
	stat(win, "Creatures", W - 376, 172, if summary.Kept then UI.COLOR.purple else UI.COLOR.red, Assets.Paw,
		if summary.Kept then "CRÉATURES SAUVÉES" else "CRÉATURES PERDUES", `×{count}`)

	-- Détails en petit : zone, créatures, bonus.
	local zone = `Zone {summary.Zone}` .. (if summary.ZoneName then ` : {summary.ZoneName}` else "")
	UI.text(win, "Zone", zone, W / 2, 304, 24, 5)
	if count > 0 then
		local names = {}
		for i, c in creatures do
			if i > 4 then
				table.insert(names, "…")
				break
			end
			table.insert(names, CreatureConfig.Species[c.Species].Name)
		end
		UI.text(win, "Names", table.concat(names, ", "), W / 2, 336, 18, 5, if summary.Kept then UI.LIME else UI.WARN)
	end
	local bonuses = {}
	for _, kind in BonusConfig.Types do
		local n = summary.Bonuses[kind]
		if n then
			table.insert(bonuses, `{BonusConfig.Names[kind]} ×{n}`)
		end
	end
	if #bonuses > 0 then
		UI.text(win, "Bonuses", "Bonus : " .. table.concat(bonuses, ", "), W / 2, 366, 18, 5)
	end

	if summary.Gems > 0 then
		GemModel.icon(win, "GemIcon", W / 2 - 110, 396, 40, 6)
		local s = if summary.Gems > 1 then "s" else ""
		UI.text(win, "Gems", `{summary.Gems} gemme{s} {if summary.Kept then "gagnée" else "perdue"}{s}`, W / 2 - 82, 396, 24, 6, if summary.Kept then UI.LIME else UI.WARN, "left")
	end

	local ok = UI.button(win, "Ok", W / 2 - 150, H - 118, 300, 88, 18, UI.COLOR.lime, 4, { lip = 6, action = "close" })
	UI.text(ok, "Label", if summary.Kept then "SUPER !" else "OK", 150, 40, 40, 5)

	UI.live(screen, { close = RunResult.close })
	UI.show(screen, true)
	gui = screen
end

return RunResult
