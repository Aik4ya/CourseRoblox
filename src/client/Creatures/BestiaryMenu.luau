--!strict
-- Fenêtre « Bestiaire » du hub (IMP-153), au style Folk Stud. Une zone à la fois, en grand :
--   * à gauche, les 20 zones en onglets (verrouillée : cadenas ; complète : coche) ;
--   * au centre, la bannière de la zone (son paysage, sa progression) et ses créatures en grandes cartes de la couleur
--     de leur rareté, en silhouette noire avec « ??? » tant qu'elles ne sont pas découvertes ; « Bientôt » sans créatures ;
--   * à droite, la fiche 3D de la créature choisie et la récompense de la zone.
-- Tout est lu dans l'attribut « Bestiary » publié par le serveur (BestiaryConfig.decode) : le client ne décide de rien.
-- Les nouvelles du serveur (« BestiaryNews ») s'affichent en petites cartes en haut à droite de l'écran.
-- La fiche anime le maillage à os de CreatureAnimator dans un WorldModel : rugissement une fois à la sélection
-- (le geste des épiques et légendaires, un cri commun pour les autres), puis attente.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BestiaryConfig = require(ReplicatedStorage.Shared.Creatures.BestiaryConfig)
local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local CreatureProps = require(ReplicatedStorage.Shared.Creatures.CreatureProps)
local Net = require(ReplicatedStorage.LihFolk.Net)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)
local CreatureAnimator = require(script.Parent.CreatureAnimator)
local CreatureModel = require(script.Parent.CreatureModel)
local CreatureTemplates = require(script.Parent.CreatureTemplates)
local BestiaryScenes = require(script.Parent.BestiaryScenes)
local CreatureViews = require(script.Parent.CreatureViews)
local CreatureMotion = require(script.Parent.Parent.Animation.CreatureMotion)
local GrandMotion = require(script.Parent.Parent.Animation.GrandMotion)
local GemModel = require(script.Parent.Parent.Run.GemModel)

local BestiaryMenu = {}

-- Fenêtre dessinée petite, texte de 18 px au moins, pour rester lisible sur téléphone ; agrandie jusqu'à ×1,4
-- sur grand écran (MaxFit).
local W, H = 1040, 460
local TOP = 40 -- sous le titre posé sur le bord
-- Colonne des onglets de zone (défile) : marge de survol à gauche, barre de défilement à droite.
local TABS_X, TABS_VIEW_W, TAB_W, TAB_H, TAB_GAP = 16, 200, 168, 60, 10
-- Centre : bannière de la zone, puis ses cartes (3 puis 2).
local MID_X, MID_W = 224, 456
local BANNER_H = 96
local BAR_Y = TOP + BANNER_H + 10
local CARDS_Y = BAR_Y + 30 + 12
local CARD_W, CARD_H, CARD_GAP = 144, 123, 12
-- Droite : fiche de la créature et récompense de la zone.
local SIDE_X = MID_X + MID_W + 16
local SIDE_W = W - SIDE_X - 16
local DETAIL_H = 266
local REWARD_Y = TOP + DETAIL_H + 12
local REWARD_H = H - 14 - REWARD_Y
-- Sous les cartes, en faisant défiler (IMP-171) : les tailles, puis les variantes (4 par ligne).
local SCROLL_PAD = 6 -- marge autour du contenu défilant : contours et ombres des cartes visibles
local SECTION_H = 34
local SIZE_H = 108
local VARIANT_H, VARIANT_PREVIEW = 150, 74

local DARK = { Color3.fromHex("6E7387"), Color3.fromHex("454A5E"), Color3.fromHex("2A2E3D") } -- zone verrouillée
local RARITY = CreatureViews.RARITY
local SHEET_H = 4 -- studs : hauteur de la créature dans la fiche
local CRY = 1.4 -- s : cri des communes, peu communes et rares
local POP_IN = TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

-- Taille de texte qui tient dans `width` (Montserrat Heavy : environ 0,6 × taille par caractère).
local function fitSize(str: string, width: number, max: number): number
	return math.clamp(math.floor(width / ((utf8.len(str) or #str) * 0.6)), 16, max)
end

-- Cadenas dessiné en blocs (aucune icône de cadenas dans le pack). `k` : échelle.
local function padlock(parent: Instance, cx: number, cy: number, z: number, k: number?)
	local s = k or 1
	local shackle = UI.rect(parent, "Shackle", cx - 13 * s, cy - 26 * s, 26 * s, 30 * s, 13 * s, z, UI.WHITE)
	shackle.BackgroundTransparency = 1
	UI.ink(shackle, 6 * s, UI.WHITE)
	local body = UI.rect(parent, "Lock", cx - 19 * s, cy - 8 * s, 38 * s, 30 * s, 7 * s, z + 1, UI.GOLD)
	UI.ink(body, 3)
	UI.rect(body, "Hole", 16 * s, 8 * s, 6 * s, 12 * s, 3 * s, z + 2, UI.BLACK)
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

-- Bouton choisi (onglet ou carte) : épais contour doré (le blanc disparaît sur la feuille). UI.button crée « Outline ».
local function pick(b: Instance, on: boolean)
	local stroke = (b :: any).Outline :: UIStroke
	stroke.Color, stroke.Thickness = if on then UI.GOLD else UI.BLACK, if on then 7 else 4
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

-- Étiquette sur plusieurs lignes, centrée dans `w` (les noms longs ne débordent pas).
local function wrapped(label: TextLabel, w: number, lines: number)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Size = UDim2.fromOffset(w, label.TextSize * 1.15 * lines)
	label.TextWrapped = true
end

-- Les cartes apparaissent l'une après l'autre.
local function popIn(b: GuiObject, i: number)
	if not UI.motion() then
		return
	end
	local pop = (b :: any).Pop :: UIScale
	pop.Scale = 0.4
	task.delay(0.04 * i, function()
		TweenService:Create(pop, POP_IN, { Scale = 1 }):Play()
	end)
end

function BestiaryMenu.new(): ScreenGui
	local player = Players.LocalPlayer
	local gui, s = UI.screen(player:WaitForChild("PlayerGui"), "BestiaryMenu", W, H, 40)
	gui:SetAttribute("MaxFit", 1.4)
	local win = UI.window(s, W, H, "Bestiaire", Assets.Trophy)

	local tabsScroll = UI.new("ScrollingFrame", {
		Name = "Zones", BackgroundTransparency = 1, Position = UDim2.fromOffset(TABS_X - 8, TOP - 8), Size = UDim2.fromOffset(TABS_VIEW_W, H - TOP - 12), ZIndex = 2,
		ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.fromHex("9A9A9A"), BottomImage = "", TopImage = "",
		ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(),
	}, win)
	local tabs = UI.new("Frame", { Name = "Tabs", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(TAB_W, 10), ZIndex = 2 }, tabsScroll)
	local mid = UI.new("Frame", { Name = "Zone", BackgroundTransparency = 1, Size = UDim2.fromOffset(W, H), ZIndex = 2 }, win)
	local side = UI.new("Frame", { Name = "Panel", BackgroundTransparency = 1, Size = UDim2.fromOffset(W, H), ZIndex = 2 }, win)

	local state = BestiaryConfig.decode(player:GetAttribute("Bestiary"))
	local zone = 1
	local selected = ""
	local stage: RBXScriptConnection? = nil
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
			if not gui.Enabled then
				return
			end
			local roar = UI.motion()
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

		UI.shadow(side, "Detail", SIDE_X, TOP, SIDE_W, DETAIL_H, 18, 2)
		if not def or not open then
			-- Rien à montrer : zone verrouillée ou sans créatures.
			local card = UI.plate(side, "Detail", SIDE_X, TOP, SIDE_W, DETAIL_H, 18, DARK, 3)
			if open then
				UI.sticker(card, "Icon", Assets.Paw, cx, 96, 110, card.ZIndex + 1, true)
				UI.text(card, "Hint", "Pas encore de", cx, 184, 24, card.ZIndex + 1)
				UI.text(card, "Hint2", "créatures ici", cx, 216, 24, card.ZIndex + 1)
			else
				padlock(card, cx, 100, card.ZIndex + 1, 2)
				UI.text(card, "Hint", "Créatures", cx, 184, 24, card.ZIndex + 3)
				UI.text(card, "Hint2", "encore cachées", cx, 216, 24, card.ZIndex + 3)
			end
		else
			local known = state.Seen[selected] == true
			local pal = RARITY[def.Rarity] or UI.COLOR.blue
			local card = UI.plate(side, "Detail", SIDE_X, TOP, SIDE_W, DETAIL_H, 18, pal, 3)
			local zi = card.ZIndex
			if known and (def.Rarity == "Epic" or def.Rarity == "Legendary") then
				UI.rays(card, cx, 92, 260, zi + 1)
			end
			if known then
				local vp = UI.new("ViewportFrame", {
					Name = "Model", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(SIDE_W - 24, 164), ZIndex = zi + 2,
					Ambient = Color3.fromRGB(200, 200, 200), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-1, -1, 1),
				}, card)
				animate(vp, selected)
			else
				CreatureViews.preview(card, selected, cx - 66, 22, 132, zi + 2, true) -- silhouette plus petite : en grand, une masse noire
			end
			local name = if known then def.Name else "???"
			UI.text(card, "CreatureName", name, cx, 184, fitSize(name, SIDE_W - 24, 32), zi + 3)
			local tag = UI.rect(card, "Rarity", cx - 90, 204, 180, 36, 18, zi + 3, UI.WHITE)
			UI.ink(tag, 4)
			UI.text(tag, "Label", rarityName(selected), 90, 18, 20, zi + 4, pal[1])
			if not known then
				UI.text(card, "Hint", "Sauve-la en course !", cx, 250, 18, zi + 3, UI.WHITE)
			end
		end

		UI.animate(gui) -- rayons et icônes qui flottent

		-- Récompense de la zone : une seule fois, quand toutes ses créatures sont découvertes.
		local total = #BestiaryConfig.species(zone)
		if total == 0 then
			return
		end
		local done = state.Done[zone] == true
		local coins, gems = BestiaryConfig.reward(zone)
		UI.shadow(side, "Reward", SIDE_X, REWARD_Y, SIDE_W, REWARD_H, 18, 2)
		local reward = UI.plate(side, "Reward", SIDE_X, REWARD_Y, SIDE_W, REWARD_H, 18, if done then UI.COLOR.lime else UI.COLOR.purple, 3)
		local rz = reward.ZIndex
		UI.text(reward, "Title", "RÉCOMPENSE", cx, 22, 22, rz + 1, UI.GOLD)
		UI.sticker(reward, "Coin", Assets.Coin, 36, 62, 40, rz + 1)
		UI.text(reward, "Coins", "+" .. UI.number(coins), 64, 62, 26, rz + 1, UI.WHITE, "left")
		GemModel.icon(reward, "Gem", 36, 100, 38, rz + 1)
		UI.text(reward, "Gems", "+" .. tostring(gems), 64, 100, 26, rz + 1, UI.WHITE, "left")
		if done then
			UI.sticker(reward, "Done", Assets.Check, SIDE_W - 50, 64, 54, rz + 2)
			UI.text(reward, "State", "REÇUE !", SIDE_W - 50, 104, 18, rz + 2)
		else
			UI.text(reward, "State", `{BestiaryConfig.seenCount(state, zone)}/{total}`, SIDE_W - 50, 64, 32, rz + 2, UI.GOLD)
			UI.text(reward, "StateHint", "TROUVÉES", SIDE_W - 50, 100, 18, rz + 2)
		end
	end

	------------------------------------------------------------------ centre : la zone
	local function renderZone()
		mid:ClearAllChildren()
		local list = BestiaryConfig.species(zone)
		local total, seen = #list, BestiaryConfig.seenCount(state, zone)
		local open, done = zone <= state.MaxZone, state.Done[zone] == true

		-- Bannière : le paysage de la zone, plat et sans studs (c'est une image) ; verrouillée : sa silhouette.
		UI.shadow(mid, "Banner", MID_X, TOP, MID_W, BANNER_H, 18, 2)
		local banner = UI.plate(mid, "Banner", MID_X, TOP, MID_W, BANNER_H, 18, BestiaryScenes.sky(zone, not open), 3)
		local scene = BestiaryScenes.view(banner, zone, 4, 4, MID_W - 8, BANNER_H - 8, banner.ZIndex, not open)
		if scene then
			UI.round(scene, 15) -- épouse les coins de la bannière
		end
		local zi = banner.ZIndex + 2
		local badge = UI.rect(banner, "Number", 12, 12, 48, 48, 24, zi, UI.BLACK)
		UI.ink(badge, 4)
		UI.text(badge, "Num", tostring(zone), 24, 24, 26, zi + 1)
		local zoneName = BestiaryConfig.zoneName(zone)
		UI.text(banner, "ZoneName", zoneName, 72, 36, fitSize(zoneName, MID_W - 130, 32), zi, UI.WHITE, "left")
		if done then
			UI.sticker(banner, "Done", Assets.Check, MID_W - 38, 36, 50, zi)
		end

		if not open then
			UI.shadow(mid, "Locked", MID_X, BAR_Y, MID_W, H - 14 - BAR_Y, 18, 2)
			local plate = UI.plate(mid, "Locked", MID_X, BAR_Y, MID_W, H - 14 - BAR_Y, 18, DARK, 3)
			local ph = H - 14 - BAR_Y
			padlock(plate, MID_W / 2, ph / 2 - 44, plate.ZIndex + 1, 2)
			UI.text(plate, "Label", "ZONE VERROUILLÉE", MID_W / 2, ph / 2 + 40, 34, plate.ZIndex + 3)
			UI.text(plate, "Hint", "Atteins-la en course !", MID_W / 2, ph / 2 + 82, 22, plate.ZIndex + 3, UI.GOLD)
			return
		end
		if total == 0 then
			UI.shadow(mid, "Soon", MID_X, BAR_Y, MID_W, H - 14 - BAR_Y, 18, 2)
			local plate = UI.plate(mid, "Soon", MID_X, BAR_Y, MID_W, H - 14 - BAR_Y, 18, BestiaryScenes.sky(zone, false), 3)
			local ph = H - 14 - BAR_Y
			UI.sticker(plate, "Icon", Assets.Clock, MID_W / 2, ph / 2 - 44, 90, plate.ZIndex + 1, true)
			UI.text(plate, "Label", "BIENTÔT", MID_W / 2, ph / 2 + 36, 44, plate.ZIndex + 1)
			UI.text(plate, "Hint", "De nouvelles créatures arrivent !", MID_W / 2, ph / 2 + 82, 20, plate.ZIndex + 1)
			return
		end

		-- Progression de la zone.
		local track = UI.bar(mid, "Progress", MID_X, BAR_Y, MID_W, 30, if done then UI.COLOR.lime else UI.COLOR.gold, 3)
		UI.setBar(track, seen / total)
		UI.text(track, "Count", `{seen}/{total} DÉCOUVERTES`, MID_W / 2, 15, 20, 6)

		-- Cartes : 3 en haut, le reste centré en dessous, dans une zone qui défile vers les tailles et les variantes.
		local scroll = UI.new("ScrollingFrame", {
			Name = "Cards", BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2,
			Position = UDim2.fromOffset(MID_X - SCROLL_PAD, CARDS_Y - SCROLL_PAD), Size = UDim2.fromOffset(MID_W + 2 * SCROLL_PAD + 10, H - 14 - CARDS_Y + SCROLL_PAD),
			ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.fromHex("9A9A9A"), BottomImage = "", TopImage = "",
			ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(),
		}, mid)
		local ox, oy = SCROLL_PAD - MID_X, SCROLL_PAD - CARDS_Y -- de la fenêtre au contenu défilant
		local perRow = 3
		for i, id in list do
			local def = CreatureConfig.Species[id]
			local known = state.Seen[id] == true
			local row, col = (i - 1) // perRow, (i - 1) % perRow
			local inRow = math.min(perRow, total - row * perRow)
			local rowW = inRow * CARD_W + (inRow - 1) * CARD_GAP
			local x = MID_X + (MID_W - rowW) / 2 + col * (CARD_W + CARD_GAP) + ox
			local y = CARDS_Y + row * (CARD_H + CARD_GAP) + oy
			UI.shadow(scroll, "Card" .. id, x, y, CARD_W, CARD_H, 16, 2)
			local card = UI.button(scroll, "Card" .. id, x, y, CARD_W, CARD_H, 16, RARITY[def.Rarity] or UI.COLOR.blue, 3, { lip = 6, studs = 0.72 })
			local cz = card.ZIndex
			pick(card, id == selected)
			UI.text(card, "Rarity", rarityName(id), CARD_W / 2, 15, 18, cz + 2)
			CreatureViews.preview(card, id, (CARD_W - 74) / 2, 26, 74, cz + 1, not known)
			local name = if known then def.Name else "???"
			UI.text(card, "CreatureName", name, CARD_W / 2, CARD_H - 17, fitSize(name, CARD_W - 12, 20), cz + 2)
			popIn(card, i)
			UI.press(card, function()
				if selected == id then
					return
				end
				local old = scroll:FindFirstChild("Card" .. selected)
				if old and old:IsA("TextButton") then
					pick(old, false)
				end
				selected = id
				pick(card, true)
				renderSide()
				renderVariants()
			end)
		end

		-- Tailles (IMP-171) : chance, revenu et places dans le sac.
		local rows = (total + perRow - 1) // perRow
		local y = SCROLL_PAD + rows * (CARD_H + CARD_GAP) + 8
		UI.text(scroll, "SizesTitle", "TAILLES", SCROLL_PAD + MID_W / 2, y + SECTION_H / 2, 26, 4)
		y += SECTION_H + 4
		local sizeW = (MID_W - 2 * CARD_GAP) / 3
		for k, size in CreatureConfig.Sizes do
			local x = SCROLL_PAD + (k - 1) * (sizeW + CARD_GAP)
			UI.shadow(scroll, "Size" .. k, x, y, sizeW, SIZE_H, 16, 2)
			local plate = UI.plate(scroll, "Size" .. k, x, y, sizeW, SIZE_H, 16, UI.COLOR.sky, 3)
			local pz = plate.ZIndex + 1
			UI.text(plate, "Name", string.upper(size.Name), sizeW / 2, 20, 22, pz)
			UI.text(plate, "Chance", `{percent(size.Chance)}`, sizeW / 2, 46, 24, pz, UI.GOLD)
			UI.text(plate, "Income", `Revenu ×{decimal(size.Income)}`, sizeW / 2, 70, 18, pz)
			UI.text(plate, "Slots", `{size.Slots} place{if size.Slots > 1 then "s" else ""} dans le sac`, sizeW / 2, 92, fitSize("3 places dans le sac", sizeW - 12, 18), pz)
		end
		y += SIZE_H + 12

		-- Variantes (IMP-171) : la créature choisie dans chaque variante (en silhouette tant qu'elle est inconnue).
		UI.text(scroll, "VariantsTitle", "VARIANTES", SCROLL_PAD + MID_W / 2, y + SECTION_H / 2, 26, 4)
		y += SECTION_H + 4
		local variantsY = y
		local perLine = 4
		local tileW = (MID_W - (perLine - 1) * CARD_GAP) / perLine
		local lines = (#CreatureConfig.Variants + perLine - 1) // perLine
		local area = UI.new("Frame", { Name = "Variants", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, variantsY), Size = UDim2.fromOffset(MID_W + 2 * SCROLL_PAD, lines * (VARIANT_H + CARD_GAP)), ZIndex = 2 }, scroll)
		renderVariants = function()
			area:ClearAllChildren()
			local known = state.Seen[selected] == true
			for i, v in CreatureConfig.Variants do
				local row, col = (i - 1) // perLine, (i - 1) % perLine
				local x, ty = SCROLL_PAD + col * (tileW + CARD_GAP), row * (VARIANT_H + CARD_GAP)
				UI.shadow(area, "Variant" .. v.Id, x, ty, tileW, VARIANT_H, 16, 2)
				local plate = UI.plate(area, "Variant" .. v.Id, x, ty, tileW, VARIANT_H, 16, DARK, 3)
				local pz = plate.ZIndex + 1
				if selected ~= "" then
					CreatureViews.preview(plate, selected, (tileW - VARIANT_PREVIEW) / 2, 6, VARIANT_PREVIEW, pz, not known, v.Id)
				end
				UI.text(plate, "Name", string.upper(v.Name), tileW / 2, VARIANT_PREVIEW + 20, fitSize(string.upper(v.Name), tileW - 10, 22), pz + 1, v.Color)
				UI.text(plate, "Chance", if i == 1 then percent(v.Chance) else `1 IN {CreatureConfig.formatOdds(100 / v.Chance)}`, tileW / 2, VARIANT_PREVIEW + 46, 20, pz + 1, UI.GOLD)
				UI.text(plate, "Income", `Revenu ×{decimal(v.Income)}`, tileW / 2, VARIANT_PREVIEW + 66, fitSize("Revenu ×1,5", tileW - 10, 18), pz + 1)
			end
		end
		renderVariants()
		y = variantsY + lines * (VARIANT_H + CARD_GAP) + SCROLL_PAD
		scroll.CanvasSize = UDim2.fromOffset(0, y)
	end

	------------------------------------------------------------------ gauche : les onglets de zone
	local function renderTabs()
		tabs:ClearAllChildren()
		local y = 0
		for z = 1, BestiaryConfig.ZoneCount do
			local open, done = z <= state.MaxZone, state.Done[z] == true
			local pal = if open then BestiaryScenes.sky(z, false) else DARK
			UI.shadow(tabs, "Tab" .. z, 0, y, TAB_W, TAB_H, 16, 2)
			local tab = UI.button(tabs, "Tab" .. z, 0, y, TAB_W, TAB_H, 16, pal, 3, { lip = 5, studs = 0.72 })
			local tz = tab.ZIndex
			pick(tab, z == zone)
			local badge = UI.rect(tab, "Number", 8, 13, 34, 34, 17, tz + 1, UI.BLACK)
			UI.ink(badge, 3)
			UI.text(badge, "Num", tostring(z), 17, 17, 18, tz + 2)
			local label = UI.text(tab, "ZoneName", BestiaryConfig.zoneName(z), 50, 28, 18, tz + 2, UI.WHITE, "left")
			wrapped(label, TAB_W - 56, 2)
			label.TextXAlignment = Enum.TextXAlignment.Left
			label.TextScaled = true -- un mot trop long (« montagneuse ») rapetisse au lieu d'être coupé
			UI.new("UITextSizeConstraint", { MaxTextSize = 18 }, label)
			-- Cadenas et coche en pastille sur le coin : le nom garde toute la largeur.
			if not open then
				padlock(tab, TAB_W - 6, 10, tz + 3, 0.55)
			elseif done then
				UI.sticker(tab, "Done", Assets.Check, TAB_W - 6, 6, 30, tz + 3)
			end
			UI.press(tab, function()
				if zone == z then
					return
				end
				local old = tabs:FindFirstChild("Tab" .. zone)
				if old then
					pick(old, false)
				end
				zone = z
				selected = firstSpecies(z)
				pick(tab, true)
				renderZone()
				renderSide()
			end)
			y += TAB_H + TAB_GAP
		end
		tabs.Size = UDim2.fromOffset(TAB_W, y)
		tabsScroll.CanvasSize = UDim2.fromOffset(0, y + 8)
	end

	local function render()
		renderTabs()
		renderZone()
		renderSide()
	end

	player:GetAttributeChangedSignal("Bestiary"):Connect(function()
		state = BestiaryConfig.decode(player:GetAttribute("Bestiary"))
		if gui:GetAttribute("Open") == true then
			render()
		end
	end)
	-- Fermée : la fiche s'arrête et son modèle est détruit. À l'ouverture : la zone en cours, onglet visible.
	gui:GetAttributeChangedSignal("Open"):Connect(function()
		if gui:GetAttribute("Open") == true then
			zone = startZone()
			selected = firstSpecies(zone)
			render()
			-- CanvasPosition est en pixels d'écran : il suit l'échelle de la fenêtre.
			local k = ((gui :: any).Root.Fit :: UIScale).Scale
			tabsScroll.CanvasPosition = Vector2.new(0, math.max(0, (zone - 3) * (TAB_H + TAB_GAP)) * k)
		else
			stopStage()
			side:ClearAllChildren()
		end
	end)
	UI.live(gui)
	zone = startZone()
	selected = firstSpecies(zone)
	render()
	return gui
end

------------------------------------------------------------------ nouvelles du serveur
-- Petites cartes en haut à droite, l'une après l'autre : nouvelle créature, zone complétée.
function BestiaryMenu.startNews()
	local player = Players.LocalPlayer
	local gui = UI.new("ScreenGui", { Name = "BestiaryNews", ResetOnSpawn = false, DisplayOrder = 30, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets }, player:WaitForChild("PlayerGui"))
	local CW, CH = 420, 120
	local corner = UI.corner(gui, "Toast", Vector2.new(1, 0), UDim2.new(1, -16, 0, 64), CW, CH)
	UI.live(gui, nil, UI.HUD_HEIGHT)
	local queue: { () -> (Frame, number) } = {}
	local running = false

	local function play()
		if running then
			return
		end
		running = true
		while #queue > 0 do
			local card, secs = table.remove(queue, 1)()
			local motion = UI.motion()
			card.Position = UDim2.fromOffset(if motion then CW + 40 else 0, 0)
			if motion then
				TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(0, 0) }):Play()
			end
			UI.animate(gui)
			task.wait(secs)
			if motion then
				local out = TweenService:Create(card, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Position = UDim2.fromOffset(CW + 40, 0) })
				out:Play()
				out.Completed:Wait()
			end
			card:Destroy()
		end
		running = false
	end

	local function holder(): Frame
		return UI.new("Frame", { Name = "Card", BackgroundTransparency = 1, Size = UDim2.fromOffset(CW, CH) }, corner)
	end

	Net.On("BestiaryNews", function(kind: string, a: any, coins: number?, gems: number?)
		if kind == "Discover" and type(a) == "string" then
			for _, id in string.split(a, ",") do
				local def = CreatureConfig.Species[id]
				if not def then
					continue
				end
				table.insert(queue, function()
					local h = holder()
					UI.shadow(h, "Plate", 0, 0, CW, CH, 16, 2)
					local plate = UI.plate(h, "Plate", 0, 0, CW, CH, 16, RARITY[def.Rarity] or UI.COLOR.blue, 3)
					CreatureViews.preview(plate, id, 6, 6, CH - 12, 4)
					UI.text(plate, "Title", "NOUVELLE CRÉATURE !", 128, 26, 20, 6, UI.GOLD, "left")
					UI.text(plate, "CreatureName", def.Name, 128, 60, fitSize(def.Name, CW - 140, 30), 6, UI.WHITE, "left")
					UI.text(plate, "Rarity", string.upper(CreatureConfig.Rarities[def.Rarity].Name), 128, 94, 18, 6, UI.WHITE, "left")
					return h, 3.5
				end)
			end
		elseif kind == "Complete" and type(a) == "number" then
			table.insert(queue, function()
				local h = holder()
				UI.shadow(h, "Plate", 0, 0, CW, CH, 16, 2)
				local plate = UI.plate(h, "Plate", 0, 0, CW, CH, 16, UI.COLOR.gold, 3)
				UI.rays(plate, 58, 60, 130, 4)
				UI.sticker(plate, "Icon", Assets.Trophy, 58, 60, 76, 5)
				UI.text(plate, "Title", "ZONE COMPLÉTÉE !", 118, 24, 22, 6, UI.WHITE, "left")
				local zoneName = BestiaryConfig.zoneName(a)
				UI.text(plate, "ZoneName", zoneName, 118, 54, fitSize(zoneName, CW - 130, 24), 6, UI.WHITE, "left")
				UI.art(plate, "Coin", Assets.Coin, 132, 92, 30, 6)
				UI.text(plate, "Coins", "+" .. UI.number(coins or 0), 152, 92, 24, 6, UI.GOLD, "left")
				GemModel.icon(plate, "Gem", 316, 92, 30, 6)
				UI.text(plate, "Gems", "+" .. tostring(gems or 0), 336, 92, 24, 6, UI.WHITE, "left")
				return h, 5
			end)
		end
		task.spawn(play)
	end)
end

return BestiaryMenu
