--!strict
-- Menu de décision au checkpoint (IMP-042, style Folk Toybox depuis IMP-185) : deux gros boutons et un
-- compte à rebours. Un seul choix possible ; sans choix à la fin du temps, "Secure". Pas de croix : il faut choisir.
-- Rangée Endurance (P-004) : celle du joueur et celle conseillée pour la zone suivante, en rouge si elle manque.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CheckpointConfig = require(ReplicatedStorage.Shared.Run.CheckpointConfig)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)
local Toy = require(ReplicatedStorage.Shared.UI.Toy)
local K, S, M = Toy.K, Toy.S, Toy.M

local CheckpointMenu = {}
CheckpointMenu.__index = CheckpointMenu

export type CheckpointMenu = typeof(setmetatable(
	{} :: {
		Chosen: string?,
		_gui: ScreenGui,
		_timer: TextLabel,
		_note: TextLabel,
		_buttons: { GuiObject },
		_left: number,
		_onChoice: (string) -> (),
	},
	CheckpointMenu
))

local W, H, HH = 820, 590, K.HH
local BTN_Y, BTN_W, BTN_H = HH + 26, 360, 230
local STAKES_Y = BTN_Y + BTN_H + 22
local ENDURANCE_Y = STAKES_Y + 76

-- Ce que le joueur risque s'il continue (IMP-082) : créatures du sac, pièces et gemmes de la course.
export type Stakes = { Creatures: number, Coins: number, Gems: number }
-- Endurance du joueur et Endurance conseillée pour la zone suivante.
export type EnduranceInfo = { Level: number, Advised: number }

function CheckpointMenu.new(zone: number, onChoice: (string) -> (), stakes: Stakes?, oneLife: boolean?, endurance: EnduranceInfo?): CheckpointMenu
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui, pop = K.shell({ name = "CheckpointMenu", parent = playerGui, W = W, H = H, order = 30, title = "Checkpoint !", titleW = 380, icon = Assets.Check, head = K.C.buy })
	local close = (pop :: any).Close :: GuiObject

	-- Compte à rebours, à la place de la croix.
	local clock = K.panel(pop, "Clock", UDim2.fromOffset(W - 170, 18), Vector2.new(150, 66), K.C.gold, 5, 0.8)
	for _, d in clock:GetDescendants() do
		if d:IsA("UICorner") then
			d.CornerRadius = UDim.new(1, 0) -- pastille, picots compris
		end
	end
	K.icon(clock, Assets.Clock, 50, UDim2.fromOffset(38, 33), 7)
	local timer = M.text(clock, "", 44, { name = "Timer", pos = UDim2.fromOffset(70, 0), size = UDim2.fromOffset(70, 66), z = 8 })

	local self = setmetatable({ Chosen = nil, _gui = gui, _timer = timer, _note = (nil :: any), _buttons = {}, _left = CheckpointConfig.DecisionTime, _onChoice = onChoice }, CheckpointMenu)

	local function choice(name: string, x: number, seq: ColorSequence, icon: string, label: string, sub: string)
		local b = K.button(pop, name, UDim2.fromOffset(x, BTN_Y), Vector2.new(BTN_W, BTN_H), seq, nil, nil, 4)
		K.tight(b, 6)
		K.rays(b, UDim2.fromOffset(BTN_W / 2, 80), 220, "FFFFFF", 0.55, 5)
		K.icon(b, icon, 110, UDim2.fromOffset(BTN_W / 2, 80), 7, -6)
		M.text(b, label, 42, { name = "Label", anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromOffset(BTN_W / 2, 160), size = UDim2.fromOffset(BTN_W - 20, 50), z = 8 })
		local s = M.text(b, sub, 20, { name = "Sub", anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromOffset(BTN_W / 2, 198), size = UDim2.fromOffset(BTN_W - 24, 28), z = 8, color = Toy.CREAM })
		s.TextScaled = true
		M.new("UITextSizeConstraint", s, { MaxTextSize = 20 })
		S.press(b, function()
			self:choose(name)
		end, 1.04)
		table.insert(self._buttons, b)
	end
	choice("Secure", 30, K.C.buy, Assets.House, "SÉCURISER", "Je garde tout et je rentre")
	choice("Continue", W - 30 - BTN_W, Toy.PURPLE, Assets.Shoe, "CONTINUER", `En route vers la zone {zone + 1} !`)

	if stakes then
		-- Rangée « En jeu » : une seule ligne, centrée.
		local row = K.panel(pop, "Stakes", UDim2.fromOffset(30, STAKES_Y), Vector2.new(W - 60, 66), K.C.dark, 3, 0.9)
		M.text(row, "EN JEU :", 24, { name = "Title", anchor = Vector2.new(0, 0.5), pos = UDim2.fromOffset(24, 33), size = UDim2.fromOffset(140, 40), alignX = Enum.TextXAlignment.Left, z = 6 })
		local items: { { any } } = { { Assets.Paw, stakes.Creatures }, { Assets.Coin, stakes.Coins }, { Assets.Gem, stakes.Gems } }
		for i, item in items do
			local x = 190 + (i - 1) * 180
			K.icon(row, item[1], 44, UDim2.fromOffset(x, 33), 6)
			M.text(row, UI.number(item[2]), 28, { name = "Value" .. i, anchor = Vector2.new(0, 0.5), pos = UDim2.fromOffset(x + 30, 33), size = UDim2.fromOffset(140, 40), alignX = Enum.TextXAlignment.Left, z = 6, color = Toy.GOLD })
		end
	end
	if endurance then
		local short = endurance.Level < endurance.Advised
		local row = K.panel(pop, "Endurance", UDim2.fromOffset(30, ENDURANCE_Y), Vector2.new(W - 60, 56), K.C.dark, 3, 0.9)
		K.icon(row, Assets.Shoe, 40, UDim2.fromOffset(44, 28), 6)
		M.text(row, `ENDURANCE : {endurance.Level}`, 24, { name = "Mine", anchor = Vector2.new(0, 0.5), pos = UDim2.fromOffset(80, 28), size = UDim2.fromOffset(300, 40), alignX = Enum.TextXAlignment.Left, z = 6, color = if short then Toy.BAD else Toy.GOOD })
		M.text(row, `Conseillée en zone {zone + 1} : {endurance.Advised}`, 24, { name = "Advised", anchor = Vector2.new(1, 0.5), pos = UDim2.fromOffset(W - 60 - 24, 28), size = UDim2.fromOffset(400, 40), alignX = Enum.TextXAlignment.Right, z = 6, color = Toy.GOLD })
	end
	local note = M.text(pop, if oneLife then "Attention : au moindre choc, tu perds tout !" else "Attention : si le gardien t'attrape, tu perds tout !", 22, {
		name = "Note", anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromOffset(W / 2, H - 30), size = UDim2.fromOffset(W - 60, 32), z = 6, color = Toy.BAD,
	})
	self._note = note

	K.finish(gui, nil, playerGui)
	S.window(gui, Vector2.new(W, H))
	close.Visible = false
	self:update(0)
	gui:SetAttribute("Open", true)
	return self
end

function CheckpointMenu.choose(self: CheckpointMenu, choice: string)
	if self.Chosen then
		return
	end
	self.Chosen = choice
	for _, button in self._buttons do
		button.Visible = false
		local shadow = S.shadowOf(button)
		if shadow then
			shadow.Visible = false
		end
	end
	(self._timer.Parent :: GuiObject).Visible = false
	self._note.TextColor3 = Color3.new(1, 1, 1)
	self._note.Text = if choice == "Secure" then "Butin sécurisé ! Retour au hub…" else "C'est reparti !"
	self._onChoice(choice)
end

-- Bouton « Secure » ou « Continue », tant que le joueur n'a pas choisi (repère du tutoriel, IMP-220).
function CheckpointMenu.button(self: CheckpointMenu, name: string): GuiObject?
	for _, button in self._buttons do
		if button.Name == name and not self.Chosen then
			return button
		end
	end
	return nil
end

function CheckpointMenu.update(self: CheckpointMenu, dt: number)
	if self.Chosen then
		return
	end
	self._left -= dt
	if self._left <= 0 then
		self:choose("Secure")
	else
		self._timer.Text = tostring(math.ceil(self._left))
	end
end

function CheckpointMenu.Destroy(self: CheckpointMenu)
	local gui = self._gui
	gui:SetAttribute("Open", false) -- retire aussi le flou
	task.delay(0.4, function()
		gui:Destroy() -- le kit retire aussi son plan 3D
	end)
end

return CheckpointMenu
