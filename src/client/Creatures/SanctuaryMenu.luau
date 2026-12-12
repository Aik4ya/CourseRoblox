--!nonstrict
-- Menu du sanctuaire (IMP-051, style Folk Toybox depuis IMP-181) : réserve de pièces, places de l'enclos, collection
-- (améliorations : UpgradeMenu, IMP-070). Tout vient du serveur (commande « Sanctuary »), qui renvoie l'état complet
-- après chaque action. S'ouvre depuis le rail du hub (HubHud) par l'attribut « Open ».
-- En haut : le gros bouton RÉCUPÉRER et les places de l'enclos. Dessous, à gauche : une carte par espèce possédée ;
-- à droite : les exemplaires de l'espèce choisie, à placer ou retirer. Enclos plein : la colonne de droite liste les
-- créatures de l'enclos, à remplacer. Messages sur la ligne du bas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local Net = require(ReplicatedStorage.LihFolk.Net)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)
local Toy = require(ReplicatedStorage.Shared.UI.Toy)
local CreatureViews = require(script.Parent.CreatureViews)
local K, S, M = Toy.K, Toy.S, Toy.M

local SanctuaryMenu = {}
SanctuaryMenu.gui = nil :: ScreenGui?

local MESSAGES = {
	PenFull = "Enclos plein : choisis la créature à remplacer.",
	Empty = "Rien à récupérer pour l'instant.",
	NotReady = "Chargement de ta sauvegarde…",
}

local W, H, HH = 900, 600, K.HH
local TOP = HH + 18
local HEAD_H = 88
local BODY_Y = TOP + HEAD_H + 18
local BODY_H = H - BODY_Y - 62 -- reste la ligne de message en bas
local LEFT_W = 520
local SIDE_X = 24 + LEFT_W + 16
local SIDE_W = W - SIDE_X - 24
local COLS, CARD_GAP = 3, 14
local CARD_W = math.floor((LEFT_W - 14 - (COLS - 1) * CARD_GAP) / COLS)
local CARD_H = 190
local ITEM_H, ITEM_GAP = 72, 10
local BEST_W = 190 -- bouton « placer les meilleurs », en bas à droite (IMP-188)

local function scroller(parent: Instance, name: string, x: number, y: number, w: number, h: number): ScrollingFrame
	return M.new("ScrollingFrame", parent, {
		Name = name, BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = 3,
		ScrollBarThickness = 8, ScrollBarImageColor3 = Toy.MUTED, BottomImage = "", TopImage = "", BorderSizePixel = 0,
		ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(),
	})
end

-- Carte choisie : épais contour doré.
local function pick(card: GuiObject, on: boolean)
	local stroke = card:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = if on then Toy.GOLD else Color3.new(0, 0, 0)
		stroke.Thickness = if on then 7 else 4
	end
end

function SanctuaryMenu.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local gui, pop = K.shell({ name = "SanctuaryMenu", parent = playerGui, W = W, H = H, title = "Sanctuaire", titleW = 360, icon = Toy.ICON.paw, head = K.cs("FFE27A", "FFB52E", "E8801A") })
	SanctuaryMenu.gui = gui

	-- Réserve : un gros bouton vert.
	local collect = K.button(pop, "Collect", UDim2.fromOffset(24, TOP), Vector2.new(LEFT_W, HEAD_H), K.C.buy, nil, nil, 4)
	K.rays(collect, UDim2.fromOffset(50, HEAD_H / 2), 200, "FFF3B0", 0.45, 4)
	K.icon(collect, Assets.Coin, 66, UDim2.fromOffset(50, HEAD_H / 2), 7, -8)
	M.text(collect, "RÉCUPÉRER", 22, { name = "Label", pos = UDim2.fromOffset(96, 8), size = UDim2.fromOffset(240, 30), alignX = Enum.TextXAlignment.Left, z = 8, w = 2.5 })
	local amount = M.text(collect, "0", 36, { name = "Amount", pos = UDim2.fromOffset(96, 36), size = UDim2.fromOffset(240, 44), alignX = Enum.TextXAlignment.Left, z = 8, color = Toy.CREAM })
	local rate = M.text(collect, "", 22, { name = "Rate", pos = UDim2.fromOffset(LEFT_W - 200, 0), size = UDim2.fromOffset(180, HEAD_H), alignX = Enum.TextXAlignment.Right, z = 8, w = 2.5 })
	local full = K.panel(collect, "Full", UDim2.fromOffset(LEFT_W - 226, 22), Vector2.new(210, 44), K.C.close, 8, 1)
	M.text(full, "RÉSERVE PLEINE !", 18, { name = "Label", z = 10, w = 2.5 })
	K.tight(collect, 4)

	-- Enclos : places occupées et une jauge.
	local pen = K.panel(pop, "Pen", UDim2.fromOffset(SIDE_X, TOP), Vector2.new(SIDE_W, HEAD_H), Toy.PURPLE, 3, 0.84)
	K.icon(pen, Assets.Pen, 58, UDim2.fromOffset(42, HEAD_H / 2), 6, -6)
	M.text(pen, "ENCLOS", 22, { name = "Label", pos = UDim2.fromOffset(80, 10), size = UDim2.fromOffset(120, 30), alignX = Enum.TextXAlignment.Left, z = 6, w = 2.5 })
	local places = M.text(pen, "", 28, { name = "Places", pos = UDim2.fromOffset(SIDE_W - 150, 8), size = UDim2.fromOffset(134, 34), alignX = Enum.TextXAlignment.Right, z = 6 })
	local penBar = Toy.bar(pen, "Gauge", UDim2.fromOffset(80, 50), Vector2.new(SIDE_W - 96, 22), nil, 6)
	K.soft(pen, 8, 0.25)

	local detail = Toy.detail(pop, W, H)
	detail.Size = UDim2.fromOffset(W - 64 - BEST_W - 16, 34)
	local best = K.button(pop, "Best", UDim2.fromOffset(W - 24 - BEST_W, H - 58), Vector2.new(BEST_W, 44), K.C.buy, "MEILLEURS", 18, 4)
	K.tight(best, 4)
	local gridScroll = scroller(pop, "Species", 18, BODY_Y, LEFT_W + 12, BODY_H)
	local side = M.new("Frame", pop, { Name = "Copies", BackgroundTransparency = 1, Position = UDim2.fromOffset(SIDE_X, BODY_Y), Size = UDim2.fromOffset(SIDE_W, BODY_H), ZIndex = 3 })
	K.finish(gui, nil, playerGui)
	full.Visible = false

	local state = nil
	local stateAt = 0
	local selected = ""
	local swapping: string? = nil -- exemplaire qui attend une place dans l'enclos plein
	local busy = false
	local render: () -> ()
	local hintText = "Choisis une créature, puis place-la dans ton enclos."

	local function say(str: string?)
		detail.Text = str or hintText
		detail.TextColor3 = if str then Toy.BAD else Toy.MUTED
	end

	local function request(action: string, a: string?, b: string?)
		if busy then
			return
		end
		busy = true
		local result = Net.Request("Sanctuary", action, a, b)
		busy = false
		if type(result.data) == "table" then
			state, stateAt = result.data, os.clock()
		end
		swapping = if result.code == "PenFull" then a else nil
		say(if result.ok then nil else MESSAGES[result.code] or "Action impossible, réessaie.")
		if result.ok and action == "Collect" then
			S.burst(collect, UDim2.fromOffset(50, HEAD_H / 2), 16)
		end
		render()
	end

	local function showReserve()
		if not state then
			return
		end
		local seconds = math.min(os.clock() - stateAt, state.SecondsLeft)
		local isFull = state.SecondsLeft - seconds <= 0 and state.Rate > 0
		amount.Text = "+" .. UI.number(state.Reserve + state.Rate * seconds / 60)
		rate.Text = `{UI.number(state.Rate)} / min`
		full.Visible = isFull
		rate.Visible = not isFull
	end

	-- Une ligne d'exemplaire : taille (et nom), revenu, et son bouton.
	local function copyRow(parent: Instance, c, y: number, w: number, withName: boolean)
		local def = CreatureConfig.Species[c.S]
		local item = K.panel(parent, "Item" .. c.Id, UDim2.fromOffset(0, y), Vector2.new(w, ITEM_H), K.C.dark, 4, 0.9)
		local title = CreatureConfig.Sizes[c.Z].Name .. (if withName then ` · {def.Name}` else "")
		local t = M.text(item, title, 22, { name = "Size", pos = UDim2.fromOffset(14, 6), size = UDim2.fromOffset(w - 150, 30), alignX = Enum.TextXAlignment.Left, z = 6, w = 2.5 })
		t.TextScaled = true
		M.new("UITextSizeConstraint", t, { MaxTextSize = 22 })
		K.icon(item, Assets.Coin, 24, UDim2.fromOffset(26, 52), 6)
		M.text(item, `{UI.number(c.Income)} / min`, 18, { name = "Income", pos = UDim2.fromOffset(44, 38), size = UDim2.fromOffset(w - 190, 28), alignX = Enum.TextXAlignment.Left, z = 6, w = 2, color = Toy.CREAM })
		local label, seq = "PLACER", K.C.buy
		if swapping then
			label, seq = "REMPLACER", Toy.PURPLE
		elseif c.P then
			label, seq = "RETIRER", K.C.close
		end
		local b = K.button(item, "Action", UDim2.fromOffset(w - 132, 10), Vector2.new(120, ITEM_H - 20), seq, label, 20, 6)
		b.Label.TextScaled = true
		M.new("UITextSizeConstraint", b.Label, { MaxTextSize = 20 })
		S.press(b, function()
			if swapping then
				request("Swap", c.Id, swapping)
			else
				request(if c.P then "Remove" else "Place", c.Id)
			end
		end, 1.06)
	end

	-- Liste qui défile sous un en-tête de `headH` px.
	local function list(headH: number, rows: { any }, withName: boolean)
		local scroll = scroller(side, "List", 0, headH + 10, SIDE_W + 12, BODY_H - headH - 10)
		local y = 4
		for _, c in rows do
			copyRow(scroll, c, y, SIDE_W - 8, withName)
			y += ITEM_H + ITEM_GAP
		end
		scroll.CanvasSize = UDim2.fromOffset(0, y + 8)
	end

	-- Droite : exemplaires de l'espèce choisie (ou, enclos plein, les créatures de l'enclos à remplacer).
	local function renderSide()
		side:ClearAllChildren()
		if swapping then
			local head = K.panel(side, "Swap", UDim2.fromOffset(0, 0), Vector2.new(SIDE_W, 64), Toy.PURPLE, 3, 0.84)
			M.text(head, "Qui laisse sa place ?", 22, { name = "Title", pos = UDim2.fromOffset(14, 0), size = UDim2.fromOffset(SIDE_W - 140, 64), alignX = Enum.TextXAlignment.Left, z = 6, w = 2.5 })
			local cancel = K.button(head, "Cancel", UDim2.fromOffset(SIDE_W - 120, 10), Vector2.new(108, 44), K.C.close, "ANNULER", 18, 6)
			S.press(cancel, function()
				swapping = nil
				say(nil)
				render()
			end, 1.06)
			local rows = {}
			for _, c in state.List do
				if c.P then
					table.insert(rows, c)
				end
			end
			list(64, rows, true)
			return
		end
		local def = CreatureConfig.Species[selected]
		if not def then
			local plate = K.panel(side, "Empty", UDim2.fromOffset(0, 0), Vector2.new(SIDE_W, BODY_H), K.C.dark, 3, 0.9)
			K.icon(plate, Assets.Shoe, 90, UDim2.fromOffset(SIDE_W / 2, BODY_H / 2 - 40), 6, -6)
			M.text(plate, "Pars en course sauver des créatures !", 22, { name = "Hint", pos = UDim2.fromOffset(16, BODY_H / 2 + 14), size = UDim2.fromOffset(SIDE_W - 32, 60), z = 6, w = 2.5 }).TextWrapped = true
			return
		end
		local head = K.panel(side, "Head", UDim2.fromOffset(0, 0), Vector2.new(SIDE_W, 76), Toy.RARITY[def.Rarity] or Toy.TAB, 3, 0.84)
		CreatureViews.preview(head, selected, 4, 2, 72, 6)
		M.text(head, def.Name, 24, { name = "SpeciesName", pos = UDim2.fromOffset(84, 8), size = UDim2.fromOffset(SIDE_W - 96, 34), alignX = Enum.TextXAlignment.Left, z = 6 }).TextScaled = true
		M.text(head, string.upper(CreatureConfig.Rarities[def.Rarity].Name), 17, { name = "Rarity", pos = UDim2.fromOffset(84, 42), size = UDim2.fromOffset(SIDE_W - 96, 26), alignX = Enum.TextXAlignment.Left, z = 6, w = 2.5 })
		local rows = {}
		for _, c in state.List do
			if c.S == selected then
				table.insert(rows, c)
			end
		end
		list(76, rows, false)
	end

	function render()
		if not state then
			return
		end
		showReserve()
		local capacity = CreatureConfig.penCapacity(state.PenLevel)
		places.Text = `{state.Placed}/{capacity}`
		places.TextColor3 = if state.Placed >= capacity then Toy.BAD else Color3.new(1, 1, 1)
		Toy.setBar(penBar, state.Placed / math.max(capacity, 1))

		-- Espèces possédées, des plus rentables aux moins rentables.
		local species = {}
		for id in state.Counts do
			table.insert(species, id)
		end
		table.sort(species, function(a, b)
			local x, y = CreatureConfig.income(a, 2), CreatureConfig.income(b, 2)
			return if x ~= y then x > y else a < b
		end)
		if not state.Counts[selected] then
			selected = species[1] or ""
		end
		local placedOf = {}
		for _, c in state.List do
			if c.P then
				placedOf[c.S] = (placedOf[c.S] or 0) + 1
			end
		end

		gridScroll:ClearAllChildren()
		if #species == 0 then
			K.icon(gridScroll, Toy.ICON.paw, 110, UDim2.fromOffset(LEFT_W / 2, 90), 6, -6)
			M.text(gridScroll, "Aucune créature pour l'instant", 24, { name = "EmptyText", pos = UDim2.fromOffset(0, 160), size = UDim2.fromOffset(LEFT_W, 36), z = 6 })
		end
		for i, id in species do
			local def = CreatureConfig.Species[id]
			local x = 6 + ((i - 1) % COLS) * (CARD_W + CARD_GAP)
			local y = 6 + ((i - 1) // COLS) * (CARD_H + CARD_GAP)
			local card = K.button(gridScroll, "Card" .. id, UDim2.fromOffset(x, y), Vector2.new(CARD_W, CARD_H), Toy.RARITY[def.Rarity] or Toy.TAB, nil, nil, 4)
			card.Base:Destroy()
			pick(card, id == selected)
			CreatureViews.preview(card, id, (CARD_W - 112) / 2, 6, 112, 6)
			local name = M.text(card, def.Name, 20, { name = "SpeciesName", pos = UDim2.fromOffset(6, 120), size = UDim2.fromOffset(CARD_W - 12, 28), z = 7, w = 2.5 })
			name.TextScaled = true
			M.new("UITextSizeConstraint", name, { MaxTextSize = 20 })
			-- En bas : combien j'en ai, et combien sont dans l'enclos.
			M.text(card, `×{state.Counts[id]}`, 24, { name = "Count", pos = UDim2.fromOffset(12, CARD_H - 40), size = UDim2.fromOffset(70, 32), alignX = Enum.TextXAlignment.Left, z = 7, color = Toy.CREAM })
			K.icon(card, Assets.Pen, 28, UDim2.fromOffset(CARD_W - 56, CARD_H - 24), 7)
			M.text(card, tostring(placedOf[id] or 0), 22, { name = "Placed", pos = UDim2.fromOffset(CARD_W - 40, CARD_H - 40), size = UDim2.fromOffset(34, 32), alignX = Enum.TextXAlignment.Left, z = 7 })
			S.press(card, function()
				if selected == id then
					return
				end
				local old = gridScroll:FindFirstChild("Card" .. selected)
				if old then
					pick(old, false)
				end
				selected = id
				pick(card, true)
				renderSide()
			end, 1.04)
		end
		local rows = math.ceil(#species / COLS)
		gridScroll.CanvasSize = UDim2.fromOffset(0, rows * (CARD_H + CARD_GAP) + 12)
		renderSide()
	end

	S.press(collect, function()
		request("Collect")
	end, 1.03)
	S.press(best, function()
		request("Best")
	end)

	local api = S.window(gui, Vector2.new(W, H), function()
		say(nil)
		request("Get")
		gridScroll.CanvasPosition = Vector2.zero
	end)
	gui:GetAttributeChangedSignal("Open"):Connect(function()
		if gui:GetAttribute("Open") ~= true then
			swapping = nil
		end
	end)

	function SanctuaryMenu.setOpen(on: boolean)
		if on ~= (gui:GetAttribute("Open") == true) then
			gui:SetAttribute("Open", on)
		end
	end

	-- Retour de course avec des créatures sur le dos : consigne, puis résultat de l'installation.
	local hud = M.new("ScreenGui", playerGui, { Name = "SanctuaryHint", ResetOnSpawn = false, DisplayOrder = 8, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets })
	local hint = Toy.toast(hud, "Hint", 150)
	local hintUntil = 0
	local function guided(): boolean -- tutoriel en cours : les consignes viennent du guide (IMP-219)
		return (player:GetAttribute("TutorialStep") or "") ~= ""
	end
	Net.On("PenDeposit", function(placedCount: number, left: number)
		local lines = {}
		if placedCount > 0 then
			table.insert(lines, if placedCount > 1 then `{placedCount} blocs posés : tape dessus pour les ouvrir !` else "Bloc posé : tape dessus pour l'ouvrir !")
		end
		if left > 0 then
			table.insert(lines, "Enclos plein : elle t'attend dans ta collection.")
		end
		hintUntil = os.clock() + 4
		if not guided() then
			Toy.flash(hint, table.concat(lines, " "), 4, Toy.GOOD)
		end
		if api.open then
			request("Get")
		end
	end)
	-- Uniquement au hub.
	local function showState()
		local idle = player:GetAttribute("RunState") == "Idle"
		if idle and (player:GetAttribute("HubBag") or "") ~= "" and not guided() then
			Toy.flash(hint, "Ramène tes blocs sur ton terrain pour les ouvrir !", nil, Toy.CREAM)
		elseif not idle or os.clock() >= hintUntil then
			hint.Visible = false
		end
		if not idle then
			SanctuaryMenu.setOpen(false)
		end
	end
	player:GetAttributeChangedSignal("RunState"):Connect(showState)
	player:GetAttributeChangedSignal("HubBag"):Connect(showState)
	showState()
	task.spawn(function()
		while gui.Parent do
			task.wait(1)
			if api.open then
				showReserve()
			end
		end
	end)
end

-- Remplacée par start() ; existe avant pour que HubHud puisse la référencer.
function SanctuaryMenu.setOpen(_on: boolean) end

return SanctuaryMenu
