--!strict
-- Bilan de fin de course (IMP-041). Interface provisoire : la version définitive viendra avec l'ATH.
-- Toutes les valeurs viennent du serveur (RunSession.endRun). Le joueur est déjà ramené au hub
-- derrière cet écran : le bouton ne fait que le fermer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BonusConfig = require(ReplicatedStorage.Shared.Run.BonusConfig)

local RunResult = {}

export type Summary = {
	Reason: string,
	Kept: boolean, -- pièces mises à l'abri (sinon perdues)
	Meters: number,
	Zone: number,
	ZoneName: string?,
	Coins: number,
	Secured: number, -- total mis à l'abri pendant la session
	Bonuses: { [string]: number },
	Best: number,
	NewBest: boolean,
}

local TITLES = {
	Secured = "Butin sécurisé !",
	Caught = "Le gardien t'a attrapé !",
}

local gui: ScreenGui? = nil

function RunResult.close()
	if gui then
		gui:Destroy()
		gui = nil
	end
end

function RunResult.show(summary: Summary)
	RunResult.close()
	local bonuses = {}
	for _, kind in BonusConfig.Types do
		local count = summary.Bonuses[kind]
		if count then
			table.insert(bonuses, `{BonusConfig.Names[kind]} ×{count}`)
		end
	end
	local lines = {
		TITLES[summary.Reason] or "Course abandonnée",
		`Distance : {summary.Meters} m`,
		`Zone atteinte : {summary.Zone}` .. (if summary.ZoneName then ` ({summary.ZoneName})` else ""),
		if summary.Kept then `Pièces gagnées : {summary.Coins} (total : {summary.Secured})` else `Pièces perdues : {summary.Coins}`,
		`Bonus utilisés : {if #bonuses > 0 then table.concat(bonuses, ", ") else "aucun"}`,
		`Record : {summary.Best} m` .. (if summary.NewBest then " (nouveau !)" else ""),
	}

	local screen = Instance.new("ScreenGui")
	screen.Name = "RunResult"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 20
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(20, 25, 40)
	back.BackgroundTransparency = 0.15
	back.Active = true
	back.Parent = screen
	for i, line in lines do
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0)
		label.Position = UDim2.fromScale(0.5, 0.08 + (i - 1) * 0.11)
		label.Size = UDim2.fromScale(0.8, if i == 1 then 0.1 else 0.07)
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = if i > 1 then Color3.new(1, 1, 1) elseif summary.Kept then Color3.fromRGB(150, 255, 120) else Color3.fromRGB(255, 110, 90)
		label.Text = line
		label.Parent = back
	end
	local button = Instance.new("TextButton")
	button.Name = "Close"
	button.AnchorPoint = Vector2.new(0.5, 0)
	button.Position = UDim2.fromScale(0.5, 0.8)
	button.Size = UDim2.fromScale(0.3, 0.1)
	button.BackgroundColor3 = Color3.fromRGB(255, 120, 60)
	button.Font = Enum.Font.FredokaOne
	button.TextScaled = true
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Text = "Retour au hub"
	button.Parent = back
	button.Activated:Connect(RunResult.close)
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = screen
end

return RunResult
