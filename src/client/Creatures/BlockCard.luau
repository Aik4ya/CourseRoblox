--!strict
-- Carte affichée à l'ouverture d'un bloc scellé (IMP-184, style Folk Toybox depuis IMP-206). Le « 1 IN N » est le nombre
-- clé (décision du propriétaire du 2026-12-12, IMP-225) : en très grand, il défile de 1 jusqu'à sa valeur puis claque. Au-dessus, la rareté sur un
-- ruban à sa couleur (rayons qui tournent derrière) ; en dessous, le nom, la zone, une courte description et des pastilles taille,
-- variante et revenu. En bas de l'écran : la créature reste visible au-dessus.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BiomeManager = require(ReplicatedStorage.Shared.Run.BiomeManager)
local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Toy = require(ReplicatedStorage.Shared.UI.Toy)
local CreatureModel = require(script.Parent.CreatureModel)
local Sfx = require(script.Parent.Parent.Sfx)

local K, M, S = Toy.K, Toy.M, Toy.S

local BlockCard = {}

local W, BODY_H, RIBBON_H = 720, 280, 60
local RIBBON_W = { Common = 270, Uncommon = 330, Rare = 240, Epic = 280, Legendary = 350, Celestial = 310, Secret = 300 }
local SIZE = 0.82 -- part de la taille des HUD : la créature reste la vedette
local COUNT_TIME = 0.9 -- s : défilement du « 1 IN N »
local GRAND = { Epic = true, Legendary = true, Celestial = true, Secret = true }
local SIZE_COLORS = { Color3.fromRGB(120, 220, 255), Color3.new(1, 1, 1), Color3.fromRGB(255, 160, 70) }
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)), ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 60)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 255, 120)), ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 170, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 90, 255)),
})

local current: ScreenGui? = nil

-- Pastille sombre avec un texte coloré (et une icône à gauche si donnée).
local function chip(parent: Instance, name: string, x: number, w: number, text: string, color: Color3, icon: string?): (Frame, TextLabel)
	local h = 46
	local p = K.panel(parent, name, UDim2.fromOffset(x, 220), Vector2.new(w, h), K.C.dark, 4, 0.88)
	for _, d in p:GetDescendants() do
		if d:IsA("UICorner") then
			d.CornerRadius = UDim.new(1, 0)
		end
	end
	local left = 16
	if icon then
		K.icon(p, icon, 36, UDim2.fromOffset(30, h / 2), 6)
		left = 50
	end
	local l = M.text(p, text, 26, { name = "Label", color = color, pos = UDim2.fromOffset(left, 0), size = UDim2.fromOffset(w - left - 12, h), z = 7 })
	l.TextScaled = true
	M.new("UITextSizeConstraint", l, { MaxTextSize = 26 })
	return p, l
end

function BlockCard.show(c: CreatureConfig.Carried, seconds: number)
	if current then
		current:Destroy()
	end
	local def = CreatureConfig.Species[c.Species]
	local rarity, size, variant = CreatureConfig.Rarities[def.Rarity], CreatureConfig.Sizes[c.Size], CreatureConfig.variant(c.Variant)
	local grand = GRAND[def.Rarity] == true

	local gui = M.new("ScreenGui", nil, { Name = "BlockCard", ResetOnSpawn = false, DisplayOrder = 9, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	local root = M.new("Frame", gui, { Name = "Card", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(W, BODY_H + RIBBON_H / 2 + 8) })
	local fit = M.new("UIScale", root, { Name = "Fit" })
	local cam = workspace.CurrentCamera
	local hud = math.clamp(cam.ViewportSize.Y / UI.HUD_HEIGHT, 0.55, 1.4) -- même échelle que les HUD
	fit.Scale = SIZE * math.min(hud, cam.ViewportSize.X * 0.94 / W) -- sans déborder d'un écran étroit

	-- Corps : bleu nuit à picots, comme les fenêtres.
	local top = RIBBON_H / 2
	local body = K.panel(root, "Body", UDim2.fromOffset(0, top), Vector2.new(W, BODY_H), K.C.body, 2, 0.9)
	K.soft(body, 10, 0.2)
	local odds = M.text(body, CreatureModel.oddsText(c), 100, { name = "Odds", pos = UDim2.fromOffset(W / 2, 81), anchor = Vector2.new(0.5, 0.5), size = UDim2.fromOffset(W - 40, 104), z = 6, w = 5 })
	K.grad(odds, K.cs("FFF6B0", "FFD23A", "FF9A1E"))
	local oddsPop = M.new("UIScale", odds, { Name = "Pop" })
	local name = M.text(body, def.Name, 38, { name = "Name", pos = UDim2.fromOffset(24, 122), size = UDim2.fromOffset(W - 48, 40), z = 5 })
	name.TextScaled = true
	M.new("UITextSizeConstraint", name, { MaxTextSize = 38 })
	local zone = BiomeManager.Order[def.Zone]
	M.text(body, `ZONE {def.Zone} · {Toy.upper(zone and zone.DisplayName or "")}`, 20, { name = "Zone", color = Toy.MUTED, pos = UDim2.fromOffset(24, 162), size = UDim2.fromOffset(W - 48, 22), z = 5 })
	local desc = M.text(body, CreatureConfig.Descriptions[c.Species] or "", 25, { name = "Desc", color = Toy.CREAM, pos = UDim2.fromOffset(20, 184), size = UDim2.fromOffset(W - 40, 32), z = 5, w = 2 })
	desc.TextScaled = true
	M.new("UITextSizeConstraint", desc, { MaxTextSize = 25 })

	-- Pastilles : taille, variante, revenu.
	local perMin = CreatureConfig.income(c.Species, c.Size, c.Variant)
	local income = if perMin < 1000 then string.gsub(string.format("%g", math.round(perMin * 10) / 10), "%.", ",") else M.short(perMin)
	local widths = { 190, 190, 210 }
	local gap = 12
	local x = (W - (widths[1] + widths[2] + widths[3] + gap * 2)) / 2
	local chips, labels = {}, {}
	local items: { { any } } = {
		{ "Size", Toy.upper(size.Name), SIZE_COLORS[c.Size] or Color3.new(1, 1, 1), nil },
		{ "Variant", Toy.upper(variant.Name), variant.Color, nil },
		{ "Income", `{income}/min`, Toy.GOOD, Toy.ICON.coins },
	}
	for i, item in items do
		local p, l = chip(body, item[1], x, widths[i], item[2], item[3], item[4])
		x += widths[i] + gap
		table.insert(chips, p)
		table.insert(labels, l)
	end
	if variant.Id == "Rainbow" then
		labels[2].TextColor3 = Color3.new(1, 1, 1)
		M.new("UIGradient", labels[2], { Color = RAINBOW })
	end

	-- Ruban de rareté, à cheval sur le haut du corps, rayons derrière.
	local rw = RIBBON_W[def.Rarity] or 420
	local rays = K.rays(root, UDim2.fromOffset(W / 2, top), if grand then 520 else 380, rarity.Color:ToHex(), if grand then 0.25 else 0.5, 1)
	local ribbon = K.panel(root, "Rarity", UDim2.fromOffset((W - rw) / 2, 0), Vector2.new(rw, RIBBON_H), Toy.RARITY[def.Rarity] or K.C.gold, 8, 0.8)
	for _, d in ribbon:GetDescendants() do
		if d:IsA("UICorner") then
			d.CornerRadius = UDim.new(1, 0)
		end
	end
	M.bands(ribbon, 8)
	local star = utf8.char(0x2605)
	local label = M.text(ribbon, `{star} {Toy.upper(rarity.Name)} {star}`, 36, { name = "Label", pos = UDim2.fromOffset(20, 0), size = UDim2.fromOffset(rw - 40, RIBBON_H), z = 10 })
	label.TextScaled = true
	M.new("UITextSizeConstraint", label, { MaxTextSize = 36 })
	local pop = M.new("UIScale", ribbon, { Name = "Pop" })

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	current = gui

	-- Entrée : le corps monte, le ruban claque, les pastilles suivent, le nombre défile ; les rayons tournent tant que la carte est là.
	local spin = RunService.RenderStepped:Connect(function(dt: number)
		rays.Rotation += dt * (if grand then 40 else 20)
	end)
	gui.Destroying:Connect(function()
		spin:Disconnect()
	end)
	if not S.reduced() then
		local base = root.Position
		root.Position = base + UDim2.fromOffset(0, 120)
		S.tw(root, 0.35, { Position = base }, Enum.EasingStyle.Back)
		pop.Scale = 0
		task.delay(0.12, function()
			S.tw(pop, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		end)
		S.cascade(chips, 0.07)
		-- Défilement à l'échelle des puissances : les petits nombres passent vite, la fin ralentit sur le vrai.
		task.spawn(function()
			local target = CreatureConfig.shownOdds(c.Species, c.Odds or CreatureConfig.defaultOdds(c.Species, c.Size, c.Variant))
			local start = os.clock()
			while os.clock() - start < COUNT_TIME and gui.Parent do
				local u = 1 - (1 - (os.clock() - start) / COUNT_TIME) ^ 2
				odds.Text = `1 IN {CreatureConfig.formatOdds(math.floor(target ^ u))}`
				oddsPop.Scale = 0.6 + 0.4 * u
				RunService.Heartbeat:Wait()
			end
			if not gui.Parent then
				return
			end
			odds.Text = CreatureModel.oddsText(c)
			oddsPop.Scale = 1.3
			S.tw(oddsPop, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
			S.burst(body, odds.Position, if grand then 28 else 14)
			Sfx.play("Hit", 1, 0.6)
			Sfx.play("Sparkle", 1.2, 0.4)
		end)
	end
	task.delay(seconds, function()
		if gui.Parent == nil then
			return
		end
		if current == gui then
			current = nil
		end
		if S.reduced() then
			gui:Destroy()
			return
		end
		S.tw(root, 0.25, { Position = root.Position + UDim2.fromOffset(0, 420) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.26, function()
			gui:Destroy()
		end)
	end)
end

return BlockCard
