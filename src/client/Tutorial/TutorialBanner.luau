--!strict
-- Consignes du tutoriel pendant la course (IMP-220) : un bandeau en haut au centre, sous la distance, à la place de celui des
-- événements (caché pendant le tutoriel). Le texte reste tant que TutorialController le demande. Une ou deux lignes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Toy = require(ReplicatedStorage.Shared.UI.Toy)
local K, M, S = Toy.K, Toy.M, Toy.S

local TutorialBanner = {}

local W, H, TEXT_SIZE = 700, 82, 28
local TOP = 112 -- px : sous la distance et la zone (RunHud), au-dessus de ses messages

local gui: ScreenGui? = nil
local label: TextLabel? = nil
local pop: UIScale? = nil

local function build()
	local screen = M.new("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "TutorialBanner", ResetOnSpawn = false, DisplayOrder = 6, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	local root = M.new("Frame", screen, { Name = "Top", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(W, TOP + H) })
	local fit = M.new("UIScale", root, { Name = "Fit" })
	local cam = workspace.CurrentCamera
	local function refit()
		fit.Scale = math.clamp(cam.ViewportSize.Y / UI.HUD_HEIGHT, 0.55, 1.4) -- comme les autres HUD
	end
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
	refit()
	local plate = K.panel(root, "Plate", UDim2.fromOffset(W / 2, TOP + H / 2), Vector2.new(W, H), K.C.dark, 3, 0.9)
	plate.AnchorPoint = Vector2.new(0.5, 0.5)
	local text = M.text(plate, "", TEXT_SIZE, { name = "Text", pos = UDim2.fromOffset(20, 6), size = UDim2.fromOffset(W - 40, H - 12), z = 6, color = Toy.CREAM })
	text.TextWrapped, text.TextScaled = true, true
	M.new("UITextSizeConstraint", text, { MaxTextSize = TEXT_SIZE })
	gui, label, pop = screen, text, M.new("UIScale", plate, { Name = "Pop" })
end

-- Commandes exactes de l'appareil utilisé en ce moment.
function TutorialBanner.controls(): string
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		return "Glisse ton doigt à gauche ou à droite pour changer de voie,\nvers le haut pour sauter, vers le bas pour glisser !"
	end
	return "Q / D ou flèches : changer de voie\nEspace : sauter   •   S : glisser"
end

-- "" : cache le bandeau.
function TutorialBanner.set(text: string)
	if text == "" then
		if gui then
			gui:Destroy()
			gui, label, pop = nil, nil, nil
		end
		return
	end
	if not gui then
		build()
	end
	local l, p = label :: TextLabel, pop :: UIScale
	if l.Text ~= text then
		l.Text = text
		if not S.reduced() then
			p.Scale = 0.8
			S.tw(p, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end
end

return TutorialBanner
