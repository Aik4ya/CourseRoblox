--!strict
-- Carte affichée à l'ouverture d'un bloc scellé (IMP-184) : la rareté en très grand, puis la créature.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BiomeManager = require(ReplicatedStorage.Shared.Run.BiomeManager)
local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local CreatureModel = require(script.Parent.CreatureModel)

local BlockCard = {}

local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local current: ScreenGui? = nil

function BlockCard.show(c: CreatureConfig.Carried, seconds: number)
	if current then
		current:Destroy()
	end
	local def = CreatureConfig.Species[c.Species]
	local rarity, size, variant = CreatureConfig.Rarities[def.Rarity], CreatureConfig.Sizes[c.Size], CreatureConfig.variant(c.Variant)
	local gui = Instance.new("ScreenGui")
	gui.Name = "BlockCard"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 9
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = Color3.fromRGB(20, 22, 40)
	frame.BackgroundTransparency = 0.25
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.1, 0)
	corner.Parent = frame
	frame.AnchorPoint = Vector2.new(0.5, 1)
	frame.Position = UDim2.fromScale(0.5, 0.96)
	frame.Size = UDim2.fromScale(0.62, 0.4)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.Parent = frame
	local order = 0
	local function line(text: string, height: number, color: Color3)
		order += 1
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, height)
		l.LayoutOrder = order
		l.FontFace = FONT
		l.TextScaled = true
		l.TextColor3 = color
		l.Text = text
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 3
		stroke.LineJoinMode = Enum.LineJoinMode.Round
		stroke.Parent = l
		l.Parent = frame
	end
	local income = string.gsub(string.format("%g", CreatureConfig.income(c.Species, c.Size, c.Variant)), "%.", ",")
	line(utf8.char(0x2605) .. " " .. string.gsub(string.upper(rarity.Name), "é", "É") .. " " .. utf8.char(0x2605), 0.4, rarity.Color)
	line(def.Name, 0.22, Color3.new(1, 1, 1))
	line(`{size.Name} — {variant.Name} — {CreatureModel.oddsText(c)}`, 0.15, variant.Color)
	line(`{BiomeManager.Order[def.Zone].DisplayName} · {income} pièces/min`, 0.13, Color3.fromRGB(255, 220, 110))
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = frame
	frame.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	current = gui
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(seconds, function()
		if current == gui then
			current = nil
		end
		gui:Destroy()
	end)
end

return BlockCard
