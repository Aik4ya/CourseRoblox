--!strict
-- Menu de décision provisoire (IMP-042) : deux boutons et un compte à rebours.
-- Un seul choix possible ; sans choix à la fin du temps, "Secure".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CheckpointConfig = require(ReplicatedStorage.Shared.Run.CheckpointConfig)

local CheckpointMenu = {}
CheckpointMenu.__index = CheckpointMenu

export type CheckpointMenu = typeof(setmetatable(
	{} :: {
		Chosen: string?,
		_gui: ScreenGui,
		_title: TextLabel,
		_buttons: { TextButton },
		_left: number,
		_onChoice: (string) -> (),
	},
	CheckpointMenu
))

function CheckpointMenu.new(zone: number, onChoice: (string) -> ()): CheckpointMenu
	local gui = Instance.new("ScreenGui")
	gui.Name = "CheckpointMenu"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Position = UDim2.fromScale(0.5, 0.24)
	title.Size = UDim2.fromScale(0.8, 0.09)
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextStrokeTransparency = 0.3
	title.Parent = gui
	local self = setmetatable({ Chosen = nil, _gui = gui, _title = title, _buttons = {}, _left = CheckpointConfig.DecisionTime, _onChoice = onChoice }, CheckpointMenu)
	local specs = {
		{ "Secure", "Sécuriser et rentrer", Color3.fromRGB(70, 180, 90), 0.27 },
		{ "Continue", `Continuer (zone {zone + 1})`, Color3.fromRGB(225, 90, 60), 0.73 },
	}
	for _, spec in specs do
		local button = Instance.new("TextButton")
		button.Name = spec[1] :: string
		button.AnchorPoint = Vector2.new(0.5, 0)
		button.Position = UDim2.fromScale(spec[4] :: number, 0.38)
		button.Size = UDim2.fromScale(0.36, 0.16)
		button.BackgroundColor3 = spec[3] :: Color3
		button.Font = Enum.Font.FredokaOne
		button.TextScaled = true
		button.TextColor3 = Color3.new(1, 1, 1)
		button.Text = spec[2] :: string
		button.Parent = gui
		button.Activated:Connect(function()
			self:choose(spec[1] :: string)
		end)
		table.insert(self._buttons, button)
	end
	self:update(0)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return self
end

function CheckpointMenu.choose(self: CheckpointMenu, choice: string)
	if self.Chosen then
		return
	end
	self.Chosen = choice
	for _, button in self._buttons do
		button.Visible = false
	end
	self._title.Text = "Retour au hub…"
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
		self._title.Text = `Checkpoint ! Ton choix : {math.ceil(self._left)}`
	end
end

function CheckpointMenu.Destroy(self: CheckpointMenu)
	self._gui:Destroy()
end

return CheckpointMenu
