--!strict
-- Interface de course (IMP-008, style Folk Stud en IMP-063) : distance et zone en haut, pièces, sac et
-- chocs à gauche, bouton du hub et gardien à droite, bonus actifs, bonus stocké en bas à droite
-- (IMP-067), messages en bandeau.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Signal = require(ReplicatedStorage.LihFolk.Signal)
local BonusConfig = require(ReplicatedStorage.Shared.Run.BonusConfig)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)

local GemModel = require(script.Parent.GemModel)
local GuardianHeadIcon = require(script.Parent.GuardianHeadIcon)

local RunHud = {}
RunHud.__index = RunHud

export type RunHud = typeof(setmetatable(
	{} :: {
		Gui: ScreenGui,
		ReturnRequested: Signal.Signal,
		BonusPressed: Signal.Signal,
		_slot: TextButton,
		_slotKind: string?,
		_return: TextButton,
		_guardian: Frame,
		_track: Frame, -- jauge de poursuite (IMP-149) : se remplit à mesure que le gardien approche
		_chaser: Frame, -- tête du gardien, qui glisse vers celle du joueur
		_chaserView: ViewportFrame,
		_chaserSkull: ImageLabel,
		_chaserZone: number?,
		_escape: Frame, -- jauge de fuite (IMP-095)
		_distance: TextLabel,
		_biome: TextLabel,
		_toast: Frame,
		_hits: TextLabel,
		_coins: TextLabel,
		_coinPulse: Tween?,
		_bag: TextLabel,
		_gems: TextLabel, -- IMP-075 : masqué sans gemme
		_gemIcon: Frame,
		_bonus: Frame,
		_bonusRows: { [string]: Frame }, -- IMP-035 : une ligne par bonus actif
	},
	RunHud
))

local BONUS_ORDER = { Magnet = 1, Shield = 2, Jetpack = 3 }
local BONUS_NAMES = { Magnet = "Aimant", Shield = "Bouclier", Jetpack = "Jetpack" }
local BONUS_ICONS = { Magnet = Assets.Magnet, Shield = Assets.Shield, Jetpack = Assets.Rocket }
local BONUS_COLORS = { Magnet = UI.COLOR.red, Shield = UI.COLOR.sky, Jetpack = UI.COLOR.orange }

-- Ligne « icône + nombre » de la colonne de gauche.
local function counter(parent: Frame, name: string, icon: string, y: number, size: number, col: Color3): TextLabel
	UI.sticker(parent, name .. "Icon", icon, 34, y, size, 5)
	return UI.text(parent, name, "0", 72, y, math.floor(size * 0.66), 6, col, "left")
end

-- `oneLife` : « 1 VIE » à la place du compteur de chocs (IMP-084).
function RunHud.new(oneLife: boolean): RunHud
	local gui = UI.new("ScreenGui", {
		Name = "RunHud", ResetOnSpawn = false, DisplayOrder = 5, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	})

	-- Haut, au centre : distance (le plus gros) et zone.
	local top = UI.corner(gui, "Top", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 4), 420, 110)
	UI.sticker(top, "ShoeIcon", Assets.Shoe, 120, 40, 58, 5)
	local distance = UI.text(top, "Distance", "0 m", 156, 38, 54, 6, UI.WHITE, "left")
	local biome = UI.text(top, "Biome", "", 210, 88, 24, 6, UI.LIME)

	-- Gauche : pièces, sac, chocs, puis bonus actifs.
	local left = UI.corner(gui, "Left", Vector2.new(0, 0), UDim2.new(0, 12, 0, 60), 260, 420)
	local coins = counter(left, "Coins", Assets.Coin, 34, 58, UI.GOLD)
	UI.new("UIScale", { Name = "Bump" }, coins)
	local bag = counter(left, "Bag", Assets.Bag, 100, 56, UI.WHITE)
	local hits = counter(left, "Hits", Assets.Heart, 162, 56, UI.WHITE) -- même taille que le sac (IMP-082)
	if oneLife then
		UI.setText(hits, "1 VIE")
		hits.TextColor3 = UI.WARN
	end
	-- Gemmes : sur la ligne des pièces, juste après leur nombre (comme au hub), même taille de texte.
	local gemIcon = GemModel.icon(left, "GemsIcon", 0, 34, 52, 5)
	local gems = UI.text(left, "Gems", "0", 0, 34, coins.TextSize, 6, UI.WHITE, "left")
	UI.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(UI.COLOR.pink[1], UI.COLOR.purple[1]) }, gems)
	local gemsDrop = left:FindFirstChild("GemsDrop") :: TextLabel?
	local function placeGems()
		-- TextBounds est en pixels d'écran (après les UIScale) : on revient aux unités du HUD.
		local scale = coins.AbsoluteSize.Y / coins.Size.Y.Offset
		local x = 72 + coins.TextBounds.X / math.max(scale, 0.01) + 40
		gemIcon.Position = UDim2.fromOffset(x, 34)
		gems.Position = UDim2.fromOffset(x + 34, 34)
		if gemsDrop then
			gemsDrop.Position = UDim2.fromOffset(x + 34, 38)
		end
	end
	coins:GetPropertyChangedSignal("TextBounds"):Connect(placeGems)
	coins:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeGems)
	placeGems()
	gemIcon.Visible, gems.Visible = false, false
	if gemsDrop then
		gemsDrop.Visible = false
	end
	local bonus = UI.new("Frame", { Name = "Bonus", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 200), Size = UDim2.fromOffset(260, 220) }, left)

	-- Droite : bouton du hub, puis distance du gardien.
	local right = UI.corner(gui, "Right", Vector2.new(1, 0), UDim2.new(1, -12, 0, 60), 150, 220)
	UI.shadow(right, "Return", 34, 4, 104, 100, 16, 2)
	local button = UI.button(right, "Return", 34, 4, 104, 100, 16, UI.COLOR.red, 3, { lip = 6, studs = 0.72, action = "back" })
	UI.art(button, "Icon", Assets.House, 52, 38, 62, button.ZIndex + 1)
	local returnLabel = UI.text(button, "Label", "HUB", 52, 78, 20, button.ZIndex + 2)
	-- Jauge de poursuite (IMP-149) : tête du gardien à gauche, qui glisse vers la tête du joueur à droite.
	local guardian = UI.new("Frame", { Name = "Guardian", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(0, 180), Size = UDim2.fromOffset(300, 96), Visible = false }, right)
	local track = UI.bar(guardian, "Track", 30, 34, 220, 24, UI.COLOR.red, 5)
	local function head(name: string, x: number, z: number): Frame
		local f = UI.new("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, 46), Size = UDim2.fromOffset(86, 86), BackgroundColor3 = UI.WHITE, ZIndex = z, ClipsDescendants = true }, guardian)
		UI.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, f)
		UI.new("UIStroke", { Thickness = 4, Color = Color3.new(0, 0, 0) }, f)
		return f
	end
	local you = head("Player", 252, 8)
	UI.new("ImageLabel", { Name = "Face", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 9, Image = `rbxthumb://type=AvatarHeadShot&id={Players.LocalPlayer.UserId}&w=150&h=150` }, you)
	local chaser = head("Chaser", 46, 10)
	chaser.BackgroundColor3 = Color3.fromRGB(70, 40, 40)
	local chaserView = UI.new("ViewportFrame", { Name = "View", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 11, Ambient = Color3.fromRGB(200, 200, 200), LightDirection = Vector3.new(-0.3, -1, 0.6) }, chaser)
	local chaserSkull = UI.new("ImageLabel", { Name = "Skull", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8), ZIndex = 11, Visible = false }, chaser)
	local escape = UI.bar(guardian, "Escape", 30, 98, 220, 20, UI.COLOR.lime, 5)
	escape.Visible = false

	-- Bas, à droite : emplacement du bonus stocké (IMP-067), bouton tactile et rappel de la touche.
	local touchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local corner = UI.corner(gui, "BonusSlot", Vector2.new(1, 1), UDim2.new(1, -24, 1, -24), 150, 150)
	local empty = UI.rect(corner, "Empty", 0, 0, 150, 150, 26, 2, Color3.new(0, 0, 0))
	empty.BackgroundTransparency = 0.65
	-- Vide (IMP-082) : contour blanc et « ? », pour qu'on comprenne que c'est un emplacement à remplir.
	UI.new("UIStroke", { Name = "UIStroke", Thickness = 4, Color = Color3.new(1, 1, 1), Transparency = 0.35 }, empty)
	UI.text(empty, "Mark", "?", 75, 66, 64, 3, UI.WHITE).TextTransparency = 0.35;
	(empty :: any).MarkDrop.TextTransparency = 0.7
	UI.text(empty, "Label", "BONUS", 75, 122, 20, 3, UI.WHITE).TextTransparency = 0.35
	local slot = UI.button(corner, "Use", 0, 0, 150, 150, 26, UI.COLOR.gold, 3, { lip = 8, studs = 0.72, action = "bonus" })
	slot.Visible = false
	for kind, icon in BONUS_ICONS do
		UI.sticker(slot, "Icon" .. kind, icon, 75, 62, 92, 5).Visible = false
	end
	UI.text(slot, "Time", "", 126, 22, 34, 7, UI.WHITE)
	UI.bar(slot, "Bar", 15, 116, 120, 16, UI.COLOR.lime, 5)
	if not touchOnly then
		UI.text(slot, "Key", "E", 24, 22, 34, 7, UI.GOLD)
	end

	local toast = UI.banner(gui, "Toast", UDim.new(0.3, 0))
	UI.new("UIScale", { Name = "Fit" }, toast)

	local self = setmetatable({
		Gui = gui,
		ReturnRequested = Signal.new(),
		BonusPressed = Signal.new(),
		_slot = slot,
		_slotKind = nil,
		_return = button,
		_guardian = guardian,
		_track = track,
		_chaser = chaser,
		_chaserView = chaserView,
		_chaserSkull = chaserSkull,
		_chaserZone = nil,
		_escape = escape,
		_distance = distance,
		_biome = biome,
		_toast = toast,
		_hits = hits,
		_coins = coins,
		_bag = bag,
		_gems = gems,
		_gemIcon = gemIcon,
		_bonus = bonus,
		_coinPulse = nil,
		_bonusRows = {},
	}, RunHud)

	-- Quitter hors checkpoint perd le butin (IMP-041) : un second appui confirme, dans les 3 s.
	local confirmUntil = 0
	UI.beat(button, false)
	UI.beat(guardian, false)
	UI.live(gui, { bonus = function()
		self.BonusPressed:Fire()
	end, back = function()
		if os.clock() < confirmUntil then
			confirmUntil = 0
			self.ReturnRequested:Fire()
			return
		end
		confirmUntil = os.clock() + 3
		returnLabel.Text = "SÛR ?"
		UI.beat(button, true)
		self:toast("Appuie encore pour rentrer : tu perds ton butin !", 3)
		task.delay(3, function()
			if button.Parent and os.clock() >= confirmUntil then
				returnLabel.Text = "HUB"
				UI.beat(button, false)
			end
		end)
	end }, UI.HUD_HEIGHT)

	-- Colonnes de gauche et de droite remontées sur les petits écrans : le bonus stocké cachait la jauge de fuite (IMP-096).
	local fit = (right :: any).Fit :: UIScale
	local function placeColumns()
		local y = math.floor(60 * fit.Scale)
		left.Position, right.Position = UDim2.new(0, 12, 0, y), UDim2.new(1, -12, 0, y)
	end
	fit:GetPropertyChangedSignal("Scale"):Connect(placeColumns)
	placeColumns()

	-- Rappel des contrôles (réglage « Aide aux contrôles », activé par défaut).
	local player = Players.LocalPlayer
	if player:GetAttribute("SetHints") ~= false then
		local hint = UI.banner(gui, "Hint", UDim.new(1, -50))
		UI.flash(hint, if touchOnly then "Glisse ton doigt : ← → changer de voie · ↑ sauter · ↓ glisser" else "Q / D : changer de voie · Espace : sauter · S : glisser · E : bonus", 5)
	end
	gui.Parent = player:WaitForChild("PlayerGui")
	return self
end

-- Jauge de poursuite (IMP-149) : au-delà de CHASE_FAR studs, la tête du gardien est tout à gauche ; à 0, elle
-- touche celle du joueur.
local CHASE_FAR = 90 -- studs : écart au départ de la poursuite (GuardianPursuit.StartGap)
local CHASE_X = { 46, 168 } -- px : centre de la tête du gardien, loin et collée au joueur

function RunHud.setGuardian(self: RunHud, gapStuds: number, danger: boolean, zone: number, redEyes: boolean)
	self._guardian.Visible = true
	if self._chaserZone ~= zone then
		self._chaserZone = zone
		GuardianHeadIcon.show(self._chaserView, self._chaserSkull, zone, redEyes)
	end
	local near = 1 - math.clamp(gapStuds / CHASE_FAR, 0, 1)
	self._chaser.Position = UDim2.fromOffset(CHASE_X[1] + (CHASE_X[2] - CHASE_X[1]) * near, 46)
	UI.setBar(self._track, near)
	if (self._guardian:GetAttribute("Beat") == true) ~= danger then
		UI.beat(self._guardian, danger)
	end
end

-- Jauge de fuite après une dernière chance (0 → 1, pleine : hors de danger), nil : masquée.
function RunHud.setEscape(self: RunHud, progress: number?)
	self._escape.Visible = progress ~= nil
	if progress then
		UI.setBar(self._escape, progress)
	end
end

-- Décision de checkpoint : bouton du hub masqué (IMP-042), et distance, que le titre du menu recouvrait (IMP-113).
function RunHud.setDeciding(self: RunHud, deciding: boolean)
	local visible = not deciding;
	(self._distance.Parent :: Frame).Visible = visible
	self._return.Visible = visible
	local shadow = (self._return.Parent :: Instance):FindFirstChild("ReturnShadow")
	if shadow then
		(shadow :: Frame).Visible = visible
	end
end

function RunHud.setDistance(self: RunHud, meters: number)
	UI.setText(self._distance, `{math.floor(meters)} m`)
end

function RunHud.setBiome(self: RunHud, name: string)
	self._biome.Text = name
end

function RunHud.setHits(self: RunHud, count: number)
	UI.setText(self._hits, tostring(count))
end

function RunHud.setBag(self: RunHud, used: number, capacity: number)
	UI.setText(self._bag, `{used}/{capacity}`)
	self._bag.TextColor3 = if used >= capacity then UI.WARN else UI.WHITE
end

function RunHud.setGems(self: RunHud, count: number)
	UI.setText(self._gems, tostring(count))
	self._gems.Visible = count > 0
	self._gemIcon.Visible = count > 0
	local drop = self._gems.Parent and self._gems.Parent:FindFirstChild("GemsDrop")
	if drop then
		(drop :: TextLabel).Visible = count > 0
	end
end

function RunHud.setCoins(self: RunHud, count: number)
	UI.setText(self._coins, UI.number(count))
	if not UI.motion() then
		return
	end
	local scale = (self._coins :: any).Bump :: UIScale
	if self._coinPulse then
		self._coinPulse:Cancel()
	end
	scale.Scale = 1.25
	local tween = TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 })
	self._coinPulse = tween
	tween:Play()
end

-- Bonus actif (IMP-035) : icône, nom et barre du temps restant ; `remaining` nil = terminé. `charges` : bouclier (IMP-074).
function RunHud.setBonus(self: RunHud, kind: string, remaining: number?, total: number?, charges: number?)
	local row = self._bonusRows[kind]
	if not remaining or not total then
		if row then
			row:Destroy()
			self._bonusRows[kind] = nil
		end
		return
	end
	if not row then
		local y = ((BONUS_ORDER[kind] or 1) - 1) * 66
		local f = UI.new("Frame", { Name = "Bonus" .. kind, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(240, 60) }, self._bonus)
		UI.sticker(f, "Icon", BONUS_ICONS[kind] or Assets.Clock, 34, 30, 52, 5)
		UI.text(f, "Title", BONUS_NAMES[kind] or kind, 70, 16, 20, 6, UI.WHITE, "left")
		UI.bar(f, "Bar", 70, 34, 160, 20, BONUS_COLORS[kind] or UI.COLOR.lime, 4)
		row = f
		self._bonusRows[kind] = f
	end
	if charges then
		local label = (row :: any).Title
		local text = `{BONUS_NAMES[kind]} ×{charges}`
		if label.Text ~= text then
			UI.setText(label, text)
		end
	end
	UI.setBar((row :: any).Bar, remaining / total)
end

-- Bonus stocké (IMP-067) ; `kind` nil = emplacement vide.
function RunHud.setSlot(self: RunHud, kind: string?, remaining: number)
	local slot = self._slot :: any
	if kind ~= self._slotKind then
		self._slotKind = kind
		slot.Visible = kind ~= nil
		for k in BONUS_ICONS do
			slot["Icon" .. k].Visible = k == kind
		end
	end
	if kind then
		local seconds = tostring(math.ceil(remaining))
		if slot.Time.Text ~= seconds then
			UI.setText(slot.Time, seconds)
			slot.Time.TextColor3 = if remaining <= 5 then UI.WARN else UI.WHITE
		end
		UI.setBar(slot.Bar, remaining / BonusConfig.StoreTime)
	end
end

function RunHud.toast(self: RunHud, message: string, duration: number?, color: Color3?)
	-- Petit écran : toujours sous le bandeau des événements, annonce comprise (EventBanner, IMP-088).
	local y = math.max(0.3 * self.Gui.AbsoluteSize.Y, 4 + 205 * (self._toast :: any).Fit.Scale)
	self._toast.Position = UDim2.new(0.5, 0, 0, y)
	UI.flash(self._toast, message, duration or 2, color)
end

function RunHud.Destroy(self: RunHud)
	self.ReturnRequested:DisconnectAll()
	self.BonusPressed:DisconnectAll()
	self.Gui:Destroy()
end

return RunHud
