--!nonstrict
-- Fenêtre « Bestiaire » du hub (IMP-153, style Folk Toybox depuis IMP-181). Une zone à la fois :
--   * en haut, la bannière de la zone (son paysage, son numéro, son nom), avec ◀ ▶ pour changer de zone
--     (verrouillée : cadenas ; complète : coche) ;
--   * à gauche, sa progression et ses créatures en cartes de la couleur de leur rareté, en silhouette noire avec « ??? »
--     tant qu'elles ne sont pas découvertes ; « Bientôt » sans créatures. En faisant défiler : tailles et variantes ;
--   * à droite, la fiche 3D de la créature choisie et la récompense de la zone.
-- Tout est lu dans l'attribut « Bestiary » publié par le serveur (BestiaryConfig.decode) : le client ne décide de rien.
-- Les nouvelles du serveur (« BestiaryNews ») s'affichent en petites cartes en haut à droite de l'écran.
-- La fiche anime le maillage à os de CreatureAnimator dans un WorldModel : rugissement une fois à la sélection
-- (le geste des épiques et légendaires, un cri commun pour les autres), puis attente.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BestiaryConfig = require(ReplicatedStorage.Shared.Creatures.BestiaryConfig)
local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local CreatureProps = require(ReplicatedStorage.Shared.Creatures.CreatureProps)
local Net = require(ReplicatedStorage.LihFolk.Net)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)
local Toy = require(ReplicatedStorage.Shared.UI.Toy)
local CreatureAnimator = require(script.Parent.CreatureAnimator)
local CreatureModel = require(script.Parent.CreatureModel)
local CreatureTemplates = require(script.Parent.CreatureTemplates)
local BestiaryScenes = require(script.Parent.BestiaryScenes)
local CreatureViews = require(script.Parent.CreatureViews)
local CreatureMotion = require(script.Parent.Parent.Animation.CreatureMotion)
local GrandMotion = require(script.Parent.Parent.Animation.GrandMotion)
local K, S, M = Toy.K, Toy.S, Toy.M

local BestiaryMenu = {}

local W, H, HH = 960, 620, K.HH
local TOP = HH + 16
local BANNER_H = 92
local BODY_Y = TOP + BANNER_H + 16
local BODY_H = H - BODY_Y - 20
-- Gauche : progression, puis les cartes (3 par ligne) qui défilent vers les tailles et les variantes.
local LEFT_X, LEFT_W = 24, 580
local CARDS_Y = BODY_Y + 40
local INNER_W = LEFT_W - 20 -- largeur utile dans la zone qui défile (barre de défilement à droite)
local GAP = 14
local CARD_W = math.floor((INNER_W - 2 * GAP) / 3)
local CARD_H = 150
local SIZE_H, VARIANT_H, VARIANT_PREVIEW = 112, 150, 74
-- Droite : fiche de la créature et récompense de la zone.
local SIDE_X = LEFT_X + LEFT_W + 16
local SIDE_W = W - SIDE_X - 24
local DETAIL_H = 240
local REWARD_H = BODY_H - DETAIL_H - 14

local SHEET_H = 4 -- studs : hauteur de la créature dans la fiche
local CRY = 1.4 -- s : cri des communes, peu communes et rares

-- Texte centré sur (cx, cy), réduit s'il dépasse `w`. left : aligné à gauche à partir de cx.
local function tx(p: Instance, name: string, str: string, cx: number, cy: number, size: number, w: number, col: Color3?, left: boolean?): TextLabel
	local t = M.text(p, str, size, {
		name = name, anchor = Vector2.new(if left then 0 else 0.5, 0.5), pos = UDim2.fromOffset(cx, cy), size = UDim2.fromOffset(w, math.ceil(size * 1.35)),
		alignX = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center, z = 8, color = col, w = if size < 22 then 2.5 else nil,
	})
	t.TextScaled = true
	M.new("UITextSizeConstraint", t, { MaxTextSize = size })
	return t
end

-- Dégradé d'une palette { face haut, face bas, lèvre } du jeu.
local function seqOf(pal: { Color3 }): ColorSequence
	return ColorSequence.new(pal[1], pal[2])
end

-- Carte choisie : épais contour doré.
local function pick(card: Instance, on: boolean)
	local stroke = card:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = if on then Toy.GOLD else Color3.new(0, 0, 0)
		stroke.Thickness = if on then 7 else 4
	end
end

-- Décalage du cri (communes, peu communes, rares) à l'instant `t` : se tasse, bondit en se cabrant, tremble, retombe.
local function cry(t: number): CFrame
	if t < 0 or t >= CRY then
		return CFrame.identity
	end
	local crouch = if t < 0.2 then math.sin(t / 0.2 * math.pi / 2) else math.max(0, 1 - (t - 0.2) / 0.1)
	local leap = if t >= 0.2 and t < 0.75 then math.sin((t - 0.2) / 0.55 * math.pi) else 0
	local hop = if t >= 0.85 and t < 1.2 then math.sin((t - 0.85) / 0.35 * math.pi) else 0
	local shake = math.sin(t * 42) * 0.06 * leap
	return CFrame.new(0, SHEET_H * (0.2 * leap + 0.06 * hop - 0.05 * crouch), 0) * CFrame.Angles(0.32 * leap - 0.06 * crouch, 0, shake)
end

-- « 30 % », « 94,62 % » (virgule française).
local function percent(x: number): string
	return (string.gsub(string.format("%.2f", x), "%.?0+$", "")):gsub("%.", ",") .. " %"
end

-- « 1,1 », « 1,5 », « 2 ».
local function decimal(x: number): string
	return (string.gsub(string.format("%g", x), "%.", ","))
end

local function rarityName(id: string): string
	return string.upper(CreatureConfig.Rarities[CreatureConfig.Species[id].Rarity].Name)
end

function BestiaryMenu.new(): ScreenGui
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local gui, pop = K.shell({ name = "BestiaryMenu", parent = playerGui, W = W, H = H, title = "Bestiaire", titleW = 330, icon = Toy.ICON.book, head = K.cs("E8B8FF", "B26CF0", "7A2FC8") })

	-- Bannière : cadre fixe (flèches), contenu redessiné à chaque zone.
	local bannerHolder = M.new("Frame", pop, { Name = "BannerHolder", BackgroundTransparency = 1, Position = UDim2.fromOffset(24, TOP), Size = UDim2.fromOffset(W - 48, BANNER_H), ZIndex = 3 })
	local prev = K.button(pop, "Prev", UDim2.fromOffset(36, TOP + 16), Vector2.new(60, 60), K.C.gold, "<", 34, 9)
	local nextB = K.button(pop, "Next", UDim2.fromOffset(W - 96, TOP + 16), Vector2.new(60, 60), K.C.gold, ">", 34, 9)
	local mid = M.new("Frame", pop, { Name = "Zone", BackgroundTransparency = 1, Position = UDim2.fromOffset(LEFT_X, BODY_Y), Size = UDim2.fromOffset(LEFT_W, BODY_H), ZIndex = 3 })
	local side = M.new("Frame", pop, { Name = "Panel", BackgroundTransparency = 1, Position = UDim2.fromOffset(SIDE_X, BODY_Y), Size = UDim2.fromOffset(SIDE_W, BODY_H), ZIndex = 3 })
	K.finish(gui, nil, playerGui)

	local state = BestiaryConfig.decode(player:GetAttribute("Bestiary"))
	local zone = 1
	local selected = ""
	local stage: RBXScriptConnection? = nil
	local api = nil
	local renderSide: () -> ()
	local renderVariants: () -> () = function() end

	local function stopStage()
		if stage then
			stage:Disconnect()
			stage = nil
		end
	end

	-- Zone ouverte au départ : la plus avancée encore incomplète parmi celles atteintes, sinon la première.
	local function startZone(): number
		for z = state.MaxZone, 1, -1 do
			if #BestiaryConfig.species(z) > 0 and not state.Done[z] then
				return z
			end
		end
		return 1
	end

	-- Créature choisie par défaut dans une zone : la première découverte, sinon la première.
	local function firstSpecies(z: number): string
		local list = BestiaryConfig.species(z)
		for _, id in list do
			if state.Seen[id] then
				return id
			end
		end
		return list[1] or ""
	end

	-- Créature découverte : maillage à os s'il est prêt, sinon le modèle fusionné (il bondit quand même).
	local function animate(vp: ViewportFrame, id: string)
		local world = Instance.new("WorldModel")
		world.Parent = vp
		local camera = CreatureViews.camera(id, SHEET_H, Vector3.new(1, 0.4, -2.4), 1.2)
		camera.Parent = vp
		vp.CurrentCamera = camera
		local unit = SHEET_H / (CreatureProps :: any)[id].Size.Y
		local template = CreatureAnimator.mesh(id)
		local model: Model
		local bones: { [Bone]: string } = {}
		if template then
			model = template:Clone()
			model:ScaleTo(unit / CreatureTemplates.Scale)
			for _, bone in model:GetDescendants() do
				if bone:IsA("Bone") then
					bones[bone] = bone.Name
				end
			end
		else
			model = CreatureModel.new(id, SHEET_H)
		end
		model:PivotTo(CFrame.identity)
		model.Parent = world
		local grand = GrandMotion.Species[id]
		local simple = CreatureMotion.Species[id]
		local pose: CreatureMotion.Pose = {}
		local t = 0
		stage = RunService.RenderStepped:Connect(function(dt: number)
			t += dt
			if not (api and api.open) then
				return
			end
			local roar = not S.reduced()
			if grand then
				grand(pose, t, 0, 0, if roar and t < GrandMotion.GESTURE then t else -1)
			elseif simple then
				simple(pose, t, 0, 0)
				model:PivotTo(if roar then cry(t) else CFrame.identity)
			end
			for bone, name in bones do
				local value = pose[name]
				if value then
					bone.Transform = value.Rotation + value.Position * unit
				end
			end
		end)
	end

	------------------------------------------------------------------ droite : fiche et récompense
	function renderSide()
		stopStage()
		side:ClearAllChildren()
		local cx = SIDE_W / 2
		local def = CreatureConfig.Species[selected]
		local open = zone <= state.MaxZone

		if not def or not open then
			-- Rien à montrer : zone verrouillée ou sans créatures.
			local card = K.panel(side, "Detail", UDim2.fromOffset(0, 0), Vector2.new(SIDE_W, DETAIL_H), Toy.SLATE, 3, 0.86)
			K.icon(card, if open then Toy.ICON.paw else Toy.ICON.lock, 96, UDim2.fromOffset(cx, 90), 6, -6)
			tx(card, "Hint", if open then "Pas encore de créatures ici" else "Créatures encore cachées", cx, 176, 22, SIDE_W - 32)
		else
			local known = state.Seen[selected] == true
			local card = K.panel(side, "Detail", UDim2.fromOffset(0, 0), Vector2.new(SIDE_W, DETAIL_H), Toy.RARITY[def.Rarity] or Toy.TAB, 3, 0.84)
			if known and (def.Rarity == "Epic" or def.Rarity == "Legendary" or def.Rarity == "Celestial" or def.Rarity == "Secret") then
				K.rays(card, UDim2.fromOffset(cx, 84), 300, "FFFFFF", 0.55, 4)
			end
			if known then
				local vp = M.new("ViewportFrame", card, {
					Name = "Model", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(SIDE_W - 24, 150), ZIndex = 6,
					Ambient = Color3.fromRGB(200, 200, 200), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-1, -1, 1),
				})
				animate(vp, selected)
			else
				CreatureViews.preview(card, selected, cx - 60, 18, 120, 6, true) -- silhouette plus petite : en grand, une masse noire
			end
			tx(card, "CreatureName", if known then def.Name else "???", cx, 178, 30, SIDE_W - 24)
			tx(card, "Rarity", rarityName(selected) .. (if known then "" else " · Sauve-la en course !"), cx, 214, 18, SIDE_W - 24, Toy.CREAM)
		end
		K.soft(side.Detail, 8, 0.25)

		-- Récompense de la zone : une seule fois, quand toutes ses créatures sont découvertes.
		local total = #BestiaryConfig.species(zone)
		if total == 0 then
			return
		end
		local done = state.Done[zone] == true
		local coins, gems = BestiaryConfig.reward(zone)
		local reward = K.panel(side, "Reward", UDim2.fromOffset(0, DETAIL_H + 14), Vector2.new(SIDE_W, REWARD_H), if done then K.C.buy else Toy.PURPLE, 3, 0.84)
		K.soft(reward, 8, 0.25)
		tx(reward, "Title", "RÉCOMPENSE", 18, 20, 18, 200, Toy.CREAM, true)
		K.icon(reward, Assets.Coin, 34, UDim2.fromOffset(36, 54), 6)
		tx(reward, "Coins", "+" .. UI.number(coins), 60, 54, 24, 150, nil, true)
		K.icon(reward, Assets.Gem, 34, UDim2.fromOffset(36, 90), 6)
		tx(reward, "Gems", "+" .. tostring(gems), 60, 90, 24, 150, nil, true)
		if done then
			K.icon(reward, Assets.Check, 54, UDim2.fromOffset(SIDE_W - 56, REWARD_H / 2 - 10), 7)
			tx(reward, "State", "REÇUE !", SIDE_W - 56, REWARD_H / 2 + 30, 18, 100)
		else
			tx(reward, "State", `{BestiaryConfig.seenCount(state, zone)}/{total}`, SIDE_W - 56, REWARD_H / 2 - 8, 32, 100, Toy.GOLD)
			tx(reward, "StateHint", "TROUVÉES", SIDE_W - 56, REWARD_H / 2 + 26, 16, 100)
		end
	end

	------------------------------------------------------------------ haut : la bannière
	local function renderBanner()
		bannerHolder:ClearAllChildren()
		local open, done = zone <= state.MaxZone, state.Done[zone] == true
		local bw = W - 48
		local banner = K.panel(bannerHolder, "Banner", UDim2.fromOffset(0, 0), Vector2.new(bw, BANNER_H), seqOf(BestiaryScenes.sky(zone, not open)), 3, 1)
		local scene = BestiaryScenes.view(banner, zone, 0, 0, bw, BANNER_H, 4, not open)
		if scene then
			M.new("UICorner", scene, { CornerRadius = UDim.new(0, K.round(BANNER_H)) })
		end
		K.soft(banner, 8, 0.25)
		local badge = M.new("Frame", banner, { Name = "Number", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(112, BANNER_H / 2), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 7 })
		M.new("UICorner", badge, { CornerRadius = UDim.new(1, 0) })
		M.stroke(badge, Color3.new(1, 1, 1), 3)
		M.text(badge, tostring(zone), 26, { name = "Num", z = 8 })
		tx(banner, "ZoneName", BestiaryConfig.zoneName(zone), 152, BANNER_H / 2, 34, bw - 330, nil, true)
		if done then
			K.icon(banner, Assets.Check, 52, UDim2.fromOffset(bw - 110, BANNER_H / 2), 8)
		elseif not open then
			K.icon(banner, Toy.ICON.lock, 52, UDim2.fromOffset(bw - 110, BANNER_H / 2), 8)
		end
		prev.Visible = zone > 1
		nextB.Visible = zone < BestiaryConfig.ZoneCount
	end

	------------------------------------------------------------------ gauche : la zone
	local function renderZone()
		mid:ClearAllChildren()
		local list = BestiaryConfig.species(zone)
		local total, seen = #list, BestiaryConfig.seenCount(state, zone)
		local open, done = zone <= state.MaxZone, state.Done[zone] == true

		if not open or total == 0 then
			local plate = K.panel(mid, if open then "Soon" else "Locked", UDim2.fromOffset(0, 0), Vector2.new(LEFT_W, BODY_H), if open then seqOf(BestiaryScenes.sky(zone, false)) else Toy.SLATE, 3, 0.86)
			K.soft(plate, 8, 0.25)
			K.icon(plate, if open then Toy.ICON.clock else Toy.ICON.lock, 110, UDim2.fromOffset(LEFT_W / 2, BODY_H / 2 - 50), 6, -6)
			tx(plate, "Label", if open then "BIENTÔT" else "ZONE VERROUILLÉE", LEFT_W / 2, BODY_H / 2 + 36, 38, LEFT_W - 40)
			tx(plate, "Hint", if open then "De nouvelles créatures arrivent !" else "Atteins-la en course !", LEFT_W / 2, BODY_H / 2 + 80, 22, LEFT_W - 40, Toy.CREAM)
			return
		end

		-- Progression de la zone.
		local track = Toy.bar(mid, "Progress", UDim2.fromOffset(0, 0), Vector2.new(LEFT_W - 20, 28), if done then K.C.buy else K.C.gold, 5)
		Toy.setBar(track, seen / total)
		M.text(track, `{seen}/{total} DÉCOUVERTES`, 18, { name = "Count", z = 9, w = 2.5 })

		-- Cartes : 3 par ligne, dans une zone qui défile vers les tailles et les variantes.
		local scroll = M.new("ScrollingFrame", mid, {
			Name = "Cards", BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3,
			Position = UDim2.fromOffset(-6, CARDS_Y - BODY_Y - 6), Size = UDim2.fromOffset(LEFT_W + 6, BODY_H - (CARDS_Y - BODY_Y) + 6),
			ScrollBarThickness = 8, ScrollBarImageColor3 = Toy.MUTED, BottomImage = "", TopImage = "",
			ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(),
		})
		local cardList = {}
		-- Les Secrètes viennent sur leur propre ligne, sous les autres : elles ne comptent pas dans la progression.
		local rows = (total + 2) // 3
		local shown = table.clone(list)
		local secretList = BestiaryConfig.secrets(zone)
		table.move(secretList, 1, #secretList, #shown + 1, shown)
		for i, id in shown do
			local def = CreatureConfig.Species[id]
			local known = state.Seen[id] == true
			local k = if i > total then i - total - 1 + rows * 3 else i - 1 -- index dans la grille
			local row, col = k // 3, k % 3
			local inRow = if i > total then math.min(3, #secretList - (row - rows) * 3) else math.min(3, total - row * 3)
			local rowW = inRow * CARD_W + (inRow - 1) * GAP
			local x = 6 + (INNER_W - rowW) / 2 + col * (CARD_W + GAP)
			local y = 6 + row * (CARD_H + GAP)
			local card = K.button(scroll, "Card" .. id, UDim2.fromOffset(x, y), Vector2.new(CARD_W, CARD_H), Toy.RARITY[def.Rarity] or Toy.TAB, nil, nil, 4)
			card.Base:Destroy()
			pick(card, id == selected)
			CreatureViews.preview(card, id, (CARD_W - 90) / 2, 6, 90, 6, not known)
			tx(card, "CreatureName", if known then def.Name else "???", CARD_W / 2, 112, 20, CARD_W - 14)
			tx(card, "Rarity", rarityName(id), CARD_W / 2, 136, 15, CARD_W - 14, Toy.CREAM)
			table.insert(cardList, card)
			S.press(card, function()
				if selected == id then
					return
				end
				local old = scroll:FindFirstChild("Card" .. selected)
				if old then
					pick(old, false)
				end
				selected = id
				pick(card, true)
				renderSide()
				renderVariants()
			end, 1.04)
		end
		S.cascade(cardList, 0.04)

		-- Tailles (IMP-171) : chance, revenu et places dans le sac.
		rows += (#secretList + 2) // 3
		local y = 6 + rows * (CARD_H + GAP) + 10
		tx(scroll, "SizesTitle", "TAILLES", 6 + INNER_W / 2, y + 16, 26, INNER_W)
		y += 40
		local sizeW = (INNER_W - 2 * GAP) / 3
		for k, size in CreatureConfig.Sizes do
			local plate = K.panel(scroll, "Size" .. k, UDim2.fromOffset(6 + (k - 1) * (sizeW + GAP), y), Vector2.new(sizeW, SIZE_H), Toy.TAB, 3, 0.84)
			tx(plate, "Name", string.upper(size.Name), sizeW / 2, 20, 22, sizeW - 12)
			tx(plate, "Chance", percent(size.Chance), sizeW / 2, 48, 24, sizeW - 12, Toy.GOLD)
			tx(plate, "Income", `Revenu ×{decimal(size.Income)}`, sizeW / 2, 74, 17, sizeW - 12)
			tx(plate, "Slots", `{size.Slots} place{if size.Slots > 1 then "s" else ""} dans le sac`, sizeW / 2, 96, 17, sizeW - 12)
		end
		y += SIZE_H + 16

		-- Variantes (IMP-171) : la créature choisie dans chaque variante (en silhouette tant qu'elle est inconnue).
		tx(scroll, "VariantsTitle", "VARIANTES", 6 + INNER_W / 2, y + 16, 26, INNER_W)
		y += 40
		local perLine = 4
		local tileW = (INNER_W - (perLine - 1) * GAP) / perLine
		local lines = (#CreatureConfig.Variants + perLine - 1) // perLine
		local area = M.new("Frame", scroll, { Name = "Variants", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(INNER_W + 12, lines * (VARIANT_H + GAP)), ZIndex = 3 })
		renderVariants = function()
			area:ClearAllChildren()
			local known = state.Seen[selected] == true
			for i, v in CreatureConfig.Variants do
				local row, col = (i - 1) // perLine, (i - 1) % perLine
				local plate = K.panel(area, "Variant" .. v.Id, UDim2.fromOffset(6 + col * (tileW + GAP), row * (VARIANT_H + GAP)), Vector2.new(tileW, VARIANT_H), K.C.dark, 3, 0.9)
				if selected ~= "" then
					CreatureViews.preview(plate, selected, (tileW - VARIANT_PREVIEW) / 2, 6, VARIANT_PREVIEW, 6, not known, v.Id)
				end
				tx(plate, "Name", string.upper(v.Name), tileW / 2, VARIANT_PREVIEW + 20, 20, tileW - 10, v.Color)
				tx(plate, "Chance", if i == 1 then percent(v.Chance) else `1 IN {CreatureConfig.formatOdds(100 / v.Chance)}`, tileW / 2, VARIANT_PREVIEW + 46, 18, tileW - 10, Toy.GOLD)
				tx(plate, "Income", `Revenu ×{decimal(v.Income)}`, tileW / 2, VARIANT_PREVIEW + 66, 16, tileW - 10)
			end
		end
		renderVariants()
		scroll.CanvasSize = UDim2.fromOffset(0, y + lines * (VARIANT_H + GAP) + 6)
	end

	local function render()
		renderBanner()
		renderZone()
		renderSide()
	end

	local function go(step: number)
		local z = math.clamp(zone + step, 1, BestiaryConfig.ZoneCount)
		if z ~= zone then
			zone = z
			selected = firstSpecies(z)
			render()
		end
	end
	S.press(prev, function()
		go(-1)
	end, 1.08)
	S.press(nextB, function()
		go(1)
	end, 1.08)

	player:GetAttributeChangedSignal("Bestiary"):Connect(function()
		state = BestiaryConfig.decode(player:GetAttribute("Bestiary"))
		if api and api.open then
			render()
		end
	end)
	-- Fermée : la fiche s'arrête et son modèle est détruit. À l'ouverture : la zone en cours.
	api = S.window(gui, Vector2.new(W, H), function()
		zone = startZone()
		selected = firstSpecies(zone)
		render()
	end)
	gui:GetAttributeChangedSignal("Open"):Connect(function()
		if gui:GetAttribute("Open") ~= true then
			stopStage()
			side:ClearAllChildren()
		end
	end)
	return gui
end

------------------------------------------------------------------ nouvelles du serveur
-- Petites cartes en haut à droite, l'une après l'autre : nouvelle créature, zone complétée.
function BestiaryMenu.startNews()
	local player = Players.LocalPlayer
	local gui = M.new("ScreenGui", player:WaitForChild("PlayerGui"), { Name = "BestiaryNews", ResetOnSpawn = false, DisplayOrder = 30, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	local CW, CH = 420, 120
	local corner = M.new("Frame", gui, { Name = "Toast", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 64), Size = UDim2.fromOffset(CW, CH) })
	local fit = M.new("UIScale", corner, { Name = "Fit" })
	local cam = workspace.CurrentCamera
	local function refit()
		fit.Scale = math.clamp(cam.ViewportSize.Y / 900, 0.55, 1)
	end
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
	refit()
	local queue: { () -> (Frame, number) } = {}
	local running = false

	local function play()
		if running then
			return
		end
		running = true
		while #queue > 0 do
			local card, secs = (table.remove(queue, 1) :: () -> (Frame, number))()
			local motion = not S.reduced()
			card.Position = UDim2.fromOffset(if motion then CW + 40 else 0, 0)
			if motion then
				S.tw(card, 0.35, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)
			end
			task.wait(secs)
			if motion then
				S.tw(card, 0.25, { Position = UDim2.fromOffset(CW + 40, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Wait()
			end
			card:Destroy()
		end
		running = false
	end

	local function plate(seq: ColorSequence): Frame
		local h = M.new("Frame", corner, { Name = "Card", BackgroundTransparency = 1, Size = UDim2.fromOffset(CW, CH) })
		local p = K.panel(h, "Plate", UDim2.fromOffset(0, 0), Vector2.new(CW, CH), seq, 3, 0.84)
		K.tight(p, 4)
		return p
	end

	Net.On("BestiaryNews", function(kind: string, a: any, coins: number?, gems: number?)
		if kind == "Discover" and type(a) == "string" then
			for _, id in string.split(a, ",") do
				local def = CreatureConfig.Species[id]
				if not def then
					continue
				end
				table.insert(queue, function()
					local p = plate(Toy.RARITY[def.Rarity] or Toy.TAB)
					CreatureViews.preview(p, id, 6, 6, CH - 12, 6)
					tx(p, "Title", "NOUVELLE CRÉATURE !", 128, 26, 20, CW - 140, Toy.CREAM, true)
					tx(p, "CreatureName", def.Name, 128, 60, 30, CW - 140, nil, true)
					tx(p, "Rarity", string.upper(CreatureConfig.Rarities[def.Rarity].Name), 128, 94, 17, CW - 140, nil, true)
					return p.Parent :: Frame, 3.5
				end)
			end
		elseif kind == "Complete" and type(a) == "number" then
			table.insert(queue, function()
				local p = plate(K.C.gold)
				K.rays(p, UDim2.fromOffset(58, 60), 180, "FFFFFF", 0.5, 4)
				K.icon(p, Toy.ICON.trophy, 76, UDim2.fromOffset(58, 60), 6, -6)
				tx(p, "Title", "ZONE COMPLÉTÉE !", 118, 24, 22, CW - 130, nil, true)
				tx(p, "ZoneName", BestiaryConfig.zoneName(a), 118, 54, 24, CW - 130, nil, true)
				K.icon(p, Assets.Coin, 30, UDim2.fromOffset(132, 92), 6)
				tx(p, "Coins", "+" .. UI.number(coins or 0), 152, 92, 22, 150, Toy.CREAM, true)
				K.icon(p, Assets.Gem, 30, UDim2.fromOffset(316, 92), 6)
				tx(p, "Gems", "+" .. tostring(gems or 0), 336, 92, 22, 70, nil, true)
				return p.Parent :: Frame, 5
			end)
		end
		task.spawn(play)
	end)
end

return BestiaryMenu
