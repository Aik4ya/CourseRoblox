--!strict
-- Bulle de dialogue du guide (IMP-219) : texte entier tout de suite, taille constante à l'écran, au-dessus de `adornee`.
-- Chez le joueur seulement.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Toy = require(ReplicatedStorage.Shared.UI.Toy)
local M, S = Toy.M, Toy.S

local SpeechBubble = {}
SpeechBubble.__index = SpeechBubble

local WIDTH, HEIGHT = 400, 260 -- px ; HEIGHT : place réservée, la bulle épouse son texte
local PAPER, INK = Color3.fromHex("FFFDF2"), Color3.fromHex("1F3050")
local FONT, TEXT_SIZE = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy), 24
local SMALL_SCREEN, SMALL_SCALE = 500, 0.72 -- écran moins haut : bulle réduite

export type SpeechBubble = typeof(setmetatable({} :: { Gui: BillboardGui, _pop: UIScale, _text: TextLabel }, SpeechBubble))

function SpeechBubble.new(adornee: Attachment, parent: Instance): SpeechBubble
	local small = workspace.CurrentCamera.ViewportSize.Y < SMALL_SCREEN
	local scale = if small then SMALL_SCALE else 1
	local gui = Instance.new("BillboardGui")
	gui.Name = "SpeechBubble"
	gui.Adornee = adornee
	gui.Size = UDim2.fromOffset(WIDTH * scale, HEIGHT * scale)
	gui.SizeOffset = Vector2.new(0, 0.5) -- la pointe touche le point d'attache
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Enabled = false
	local box = M.new("Frame", gui, { Name = "Box", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(WIDTH, HEIGHT) })
	local pop = M.new("UIScale", box, { Name = "Pop", Scale = scale })
	-- Pointe : un carré tourné, sous la bulle.
	local tip = M.new("Frame", box, { Name = "Tip", BackgroundColor3 = PAPER, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.fromOffset(24, 24), Rotation = 45, ZIndex = 1 })
	M.stroke(tip, INK, 4)
	local paper = M.new("Frame", box, { Name = "Paper", BackgroundColor3 = PAPER, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, ZIndex = 2 })
	M.new("UICorner", paper, { CornerRadius = UDim.new(0, 20) })
	M.stroke(paper, INK, 4)
	M.new("UIPadding", paper, { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20), PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 14) })
	-- Masque le contour entre la pointe et la bulle.
	M.new("Frame", box, { Name = "Seam", BackgroundColor3 = PAPER, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(25, 9), ZIndex = 3 })
	local text = M.new("TextLabel", paper, { Name = "Text", BackgroundTransparency = 1, TextWrapped = true, TextSize = TEXT_SIZE, TextColor3 = INK, Text = "", ZIndex = 4 })
	text.FontFace = FONT
	gui.Parent = parent
	local self = setmetatable({ Gui = gui, _pop = pop, _text = text }, SpeechBubble)
	self._pop:SetAttribute("Full", scale)
	return self
end

-- Affiche `text` ("" : cache la bulle) avec un petit rebond. Redire la même phrase refait le rebond.
function SpeechBubble.say(self: SpeechBubble, text: string)
	self._text.Text = text
	self.Gui.Enabled = false
	if text == "" then
		return
	end
	task.spawn(function()
		local params = Instance.new("GetTextBoundsParams")
		params.Text, params.Font, params.Size, params.Width = text, FONT, TEXT_SIZE, WIDTH - 60
		local ok, bounds = pcall(TextService.GetTextBoundsAsync, TextService, params)
		if self._text.Text ~= text then
			return -- autre phrase entre-temps
		end
		self._text.Size = if ok then UDim2.fromOffset(math.ceil(bounds.X) + 2, math.ceil(bounds.Y)) else UDim2.fromOffset(WIDTH - 60, 100)
		self.Gui.Enabled = true
		if not S.reduced() then
			local full = self._pop:GetAttribute("Full") :: number
			self._pop.Scale = full * 0.7
			S.tw(self._pop, 0.35, { Scale = full }, Enum.EasingStyle.Back)
		end
	end)
end

return SpeechBubble
