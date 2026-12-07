--!strict
-- Menu de décision au checkpoint (IMP-042, style Folk Stud en IMP-063) : deux gros boutons et un
-- compte à rebours. Un seul choix possible ; sans choix à la fin du temps, "Secure".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CheckpointConfig = require(ReplicatedStorage.Shared.Run.CheckpointConfig)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)

local CheckpointMenu = {}
CheckpointMenu.__index = CheckpointMenu

export type CheckpointMenu = typeof(setmetatable(
	{} :: {
		Chosen: string?,
		_gui: ScreenGui,
		_timer: TextLabel,
		_note: TextLabel,
		_buttons: { TextButton },
		_left: number,
		_onChoice: (string) -> (),
	},
	CheckpointMenu
))

local W, H = 780, 440

-- Ce que le joueur risque s'il continue (IMP-082) : créatures du sac, pièces et gemmes de la course.
export type Stakes = { Creatures: number, Coins: number, Gems: number }

function CheckpointMenu.new(zone: number, onChoice: (string) -> (), stakes: Stakes?, oneLife: boolean?): CheckpointMenu
	local gui, s = UI.screen(Players.LocalPlayer:WaitForChild("PlayerGui"), "CheckpointMenu", W, H, 30)
	local win = UI.window(s, W, H, "Checkpoint !", Assets.Check, false)

	-- Compte à rebours, en haut à droite sur le bord.
	local clock = UI.new("Frame", { Name = "Clock", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W - 70, 0), Size = UDim2.fromOffset(120, 80), ZIndex = 8 }, s)
	UI.sticker(clock, "Icon", Assets.Clock, 30, 40, 64, 8)
	local timer = UI.text(clock, "Timer", "", 78, 38, 50, 9, UI.GOLD)
	UI.beat(clock, true)

	local self = setmetatable({ Chosen = nil, _gui = gui, _timer = timer, _note = (nil :: any), _buttons = {}, _left = CheckpointConfig.DecisionTime, _onChoice = onChoice }, CheckpointMenu)

	local function choice(name: string, x: number, pal: { Color3 }, icon: string, label: string, sub: string)
		UI.shadow(win, name, x, 70, 330, 220, 20, 2)
		local b = UI.button(win, name, x, 70, 330, 220, 20, pal, 3, { lip = 8, studs = 0.7, action = "choose", arg = name })
		UI.rays(b, 165, 82, 190, 4)
		UI.sticker(b, "Icon", icon, 165, 82, 110, 5, true)
		UI.text(b, "Label", label, 165, 162, 40, 6)
		UI.text(b, "Sub", sub, 165, 196, 20, 6)
		table.insert(self._buttons, b)
	end
	choice("Secure", 40, UI.COLOR.lime, Assets.House, "SÉCURISER", "Je garde tout et je rentre")
	choice("Continue", W - 370, UI.COLOR.purple, Assets.Shoe, "CONTINUER", `En route vers la zone {zone + 1} !`)
	if stakes then
		-- Rangée « En jeu » centrée : chaque élément fait 150 px de large.
		local items: { { Icon: string, Value: number } } = {
			{ Icon = Assets.Paw, Value = stakes.Creatures },
			{ Icon = Assets.Coin, Value = stakes.Coins },
			{ Icon = Assets.Gem, Value = stakes.Gems },
		}
		local row = UI.new("Frame", { Name = "Stakes", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 312), Size = UDim2.fromOffset(W, 50) }, win)
		UI.text(row, "Title", "EN JEU :", W / 2 - 250, 25, 24, 6, UI.WHITE, "right")
		for i, item in items do
			local x = W / 2 - 220 + (i - 1) * 160
			UI.sticker(row, "Icon" .. i, item.Icon, x + 22, 25, 44, 6)
			UI.text(row, "Value" .. i, UI.number(item.Value), x + 50, 25, 30, 6, UI.GOLD, "left")
		end
	end
	self._note = UI.text(win, "Note", if oneLife then "Attention : au moindre choc, tu perds tout !" else "Attention : si le gardien t'attrape, tu perds tout !", W / 2, H - 46, 22, 6, UI.WARN)

	UI.live(gui, {
		choose = function(name: string)
			self:choose(name)
		end,
	})
	self:update(0)
	UI.show(gui, true)
	return self
end

function CheckpointMenu.choose(self: CheckpointMenu, choice: string)
	if self.Chosen then
		return
	end
	self.Chosen = choice
	for _, button in self._buttons do
		button.Visible = false
		local shadow = (button.Parent :: Instance):FindFirstChild(button.Name .. "Shadow")
		if shadow then
			(shadow :: Frame).Visible = false
		end
	end
	(self._timer.Parent :: Frame).Visible = false -- l'horloge et l'ombre du chiffre
	self._note.TextColor3 = UI.WHITE
	self._note.Text = if choice == "Secure" then "Butin sécurisé ! Retour au hub…" else "C'est reparti !"
	self._onChoice(choice)
end

function CheckpointMenu.update(self: CheckpointMenu, dt: number)
	if self.Chosen then
		return
	end
	self._left -= dt
	if self._left <= 0 then
		self:choose("Secure")
	else
		UI.setText(self._timer, tostring(math.ceil(self._left)))
	end
end

function CheckpointMenu.Destroy(self: CheckpointMenu)
	local gui = self._gui
	UI.show(gui, false) -- retire aussi le flou
	task.delay(0.3, function()
		gui:Destroy()
	end)
end

return CheckpointMenu
