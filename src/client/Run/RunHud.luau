--!strict
-- Interface de course (IMP-008) : distance, biome, messages, collisions, retour au hub.
-- Prototype fonctionnel : la mise en forme définitive est prévue à l'étape 9 (polissage).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Signal = require(ReplicatedStorage.LihFolk.Signal)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)

local RunHud = {}
RunHud.__index = RunHud

export type RunHud = typeof(setmetatable(
	{} :: {
		Gui: ScreenGui,
		ReturnRequested: Signal.Signal,
		_return: TextButton,
		_guardian: TextLabel,
		_distance: TextLabel,
		_biome: TextLabel,
		_toast: TextLabel,
		_hits: TextLabel,
		_coins: TextLabel,
		_coinPulse: Tween?,
		_bag: TextLabel,
		_bonusRows: { [string]: Frame }, -- IMP-035 : une ligne par bonus actif
		_toastId: number,
	},
	RunHud
))

local function text(name: string, parent: Instance, props: { [string]: any }): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	for key, value in props do
		(label :: any)[key] = value
	end
	label.Parent = parent
	return label
end

function RunHud.new(): RunHud
	local gui = Instance.new("ScreenGui")
	gui.Name = "RunHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.DisplayOrder = 5

	local distance = text("Distance", gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(0.4, 0, 0, 56), Text = "0 m" })
	local biome = text("Biome", gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 64), Size = UDim2.new(0.4, 0, 0, 26), Text = "", TextColor3 = Color3.fromRGB(190, 255, 150) })
	local toast = text("Toast", gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.22, 0), Size = UDim2.new(0.8, 0, 0, 40), Text = "", TextTransparency = 1, TextStrokeTransparency = 1, TextColor3 = Color3.fromRGB(255, 230, 90) })
	-- Pièces ramassées (IMP-033) : sous le compteur de collisions, pulsation à chaque pièce.
	local coins = text("Coins", gui, { AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 12, 0, 42), Size = UDim2.new(0, 220, 0, 34), Text = "Pièces : 0", TextColor3 = Color3.fromRGB(255, 214, 60), TextXAlignment = Enum.TextXAlignment.Left })
	local coinScale = Instance.new("UIScale")
	coinScale.Parent = coins
	local hits = text("Hits", gui, { AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 12, 0, 12), Size = UDim2.new(0, 220, 0, 26), Text = "Collisions : 0", TextXAlignment = Enum.TextXAlignment.Left })

	-- Distance du gardien (IMP-043, provisoire).
	local guardian = text("Guardian", gui, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 62), Size = UDim2.new(0, 200, 0, 28), Text = "", TextXAlignment = Enum.TextXAlignment.Right })

	-- Places occupées dans le sac magique (IMP-050, provisoire).
	local bag = text("Bag", gui, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 94), Size = UDim2.new(0, 200, 0, 28), Text = "", TextXAlignment = Enum.TextXAlignment.Right })

	local button = Instance.new("TextButton")
	button.Name = "Return"
	button.AnchorPoint = Vector2.new(1, 0)
	button.Position = UDim2.new(1, -12, 0, 12)
	button.Size = UDim2.new(0, 170, 0, 44)
	button.BackgroundColor3 = Color3.fromRGB(255, 120, 60)
	button.Font = Enum.Font.FredokaOne
	button.TextScaled = true
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Text = "Retour au hub"
	button.AutoButtonColor = true
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = button
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6), UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = button
	button.Parent = gui

	local touchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local hint = text("Hint", gui, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.new(0.9, 0, 0, 30),
		Text = if touchOnly then "Glisse ton doigt : ← → changer de voie · ↑ sauter · ↓ glisser" else "Q / D : changer de voie · Espace : sauter · S : glisser",
	})
	task.delay(5, function()
		if hint.Parent then
			TweenService:Create(hint, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)

	local self = setmetatable({
		Gui = gui,
		ReturnRequested = Signal.new(),
		_return = button,
		_guardian = guardian,
		_distance = distance,
		_biome = biome,
		_toast = toast,
		_hits = hits,
		_coins = coins,
		_bag = bag,
		_coinPulse = nil,
		_bonusRows = {},
		_toastId = 0,
	}, RunHud)
	-- Quitter hors checkpoint perd le butin (IMP-041) : un second appui confirme, dans les 3 s.
	local confirmUntil = 0
	button.Activated:Connect(function()
		if os.clock() < confirmUntil then
			confirmUntil = 0
			self.ReturnRequested:Fire()
			return
		end
		confirmUntil = os.clock() + 3
		button.Text = "Tout perdre ?"
		task.delay(3, function()
			if button.Parent then
				button.Text = "Retour au hub"
			end
		end)
	end)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return self
end

function RunHud.setGuardian(self: RunHud, gap: number, danger: boolean)
	local label = `Gardien : {math.max(0, math.floor(gap / RunConfig.StudsPerMeter))} m`
	if self._guardian.Text ~= label then
		self._guardian.Text = label
		self._guardian.TextColor3 = if danger then Color3.fromRGB(255, 90, 70) else Color3.new(1, 1, 1)
	end
end

-- Bouton « Retour au hub » masqué pendant une décision de checkpoint (IMP-042).
function RunHud.setReturnVisible(self: RunHud, visible: boolean)
	self._return.Visible = visible
end

function RunHud.setDistance(self: RunHud, meters: number)
	self._distance.Text = `{math.floor(meters)} m`
end

function RunHud.setBiome(self: RunHud, name: string)
	self._biome.Text = name
end

function RunHud.setHits(self: RunHud, count: number)
	self._hits.Text = `Collisions : {count}`
end

function RunHud.setBag(self: RunHud, used: number, capacity: number)
	self._bag.Text = `Sac : {used}/{capacity}`
end

function RunHud.setCoins(self: RunHud, count: number)
	self._coins.Text = `Pièces : {count}`
	local scale = self._coins:FindFirstChildOfClass("UIScale")
	if scale then
		if self._coinPulse then
			self._coinPulse:Cancel()
		end
		scale.Scale = 1.25
		local tween = TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 })
		self._coinPulse = tween
		tween:Play()
	end
end

-- Bonus actif (IMP-035) : nom et barre de temps restant ; `remaining` nil = terminé.
local BONUS_ORDER = { Magnet = 1, Shield = 2, Jetpack = 3 }
local BONUS_NAMES = { Magnet = "Aimant", Shield = "Bouclier", Jetpack = "Jetpack" }
local BONUS_COLORS = { Magnet = Color3.fromRGB(235, 60, 60), Shield = Color3.fromRGB(70, 200, 255), Jetpack = Color3.fromRGB(255, 150, 40) }

function RunHud.setBonus(self: RunHud, kind: string, remaining: number?, total: number?)
	local row = self._bonusRows[kind]
	if not remaining or not total then
		if row then
			row:Destroy()
			self._bonusRows[kind] = nil
		end
		return
	end
	if not row then
		local frame = Instance.new("Frame")
		frame.Name = "Bonus" .. kind
		frame.BackgroundTransparency = 1
		frame.Size = UDim2.new(0, 200, 0, 34)
		frame.Position = UDim2.new(0, 12, 0, 84 + (BONUS_ORDER[kind] - 1) * 38)
		text("Name", frame, { Size = UDim2.new(1, 0, 0, 20), Text = BONUS_NAMES[kind] or kind, TextColor3 = BONUS_COLORS[kind], TextXAlignment = Enum.TextXAlignment.Left })
		local back = Instance.new("Frame")
		back.Name = "Back"
		back.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
		back.BackgroundTransparency = 0.4
		back.BorderSizePixel = 0
		back.Position = UDim2.new(0, 0, 0, 22)
		back.Size = UDim2.new(1, 0, 0, 9)
		back.Parent = frame
		local bar = Instance.new("Frame")
		bar.Name = "Bar"
		bar.BackgroundColor3 = BONUS_COLORS[kind] or Color3.new(1, 1, 1)
		bar.BorderSizePixel = 0
		bar.Size = UDim2.new(1, 0, 1, 0)
		bar.Parent = back
		frame.Parent = self.Gui
		row = frame
		self._bonusRows[kind] = frame
	end
	local bar = (row :: Frame):FindFirstChild("Back") and (row :: any).Back.Bar :: Frame
	if bar then
		bar.Size = UDim2.new(math.clamp(remaining / total, 0, 1), 0, 1, 0)
	end
end

function RunHud.toast(self: RunHud, message: string, duration: number?)
	self._toastId += 1
	local id = self._toastId
	self._toast.Text = message
	self._toast.TextTransparency = 0
	self._toast.TextStrokeTransparency = 0.3
	task.delay(duration or 2, function()
		if id == self._toastId and self._toast.Parent then
			TweenService:Create(self._toast, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

function RunHud.Destroy(self: RunHud)
	self.ReturnRequested:DisconnectAll()
	self.Gui:Destroy()
end

return RunHud
