--!strict
-- Menu du sanctuaire (IMP-051, style Folk Stud en IMP-063) : réserve de pièces, places de l'enclos, collection
-- (améliorations : UpgradeMenu, IMP-070). Tout vient du serveur (commande « Sanctuary »), qui renvoie l'état complet
-- après chaque action. S'ouvre depuis la rangée de boutons du hub (HubHud).
-- En haut : le gros bouton RÉCUPÉRER et les places de l'enclos. Dessous, à gauche : une carte par espèce possédée ;
-- à droite : les exemplaires de l'espèce choisie, à placer ou retirer. Enclos plein : la colonne de droite liste les
-- créatures de l'enclos, à remplacer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local Net = require(ReplicatedStorage.LihFolk.Net)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)
local CreatureViews = require(script.Parent.CreatureViews)

local SanctuaryMenu = {}
SanctuaryMenu.gui = nil :: ScreenGui?

local MESSAGES = {
	PenFull = "Enclos plein : choisis la créature à remplacer.",
	Empty = "Rien à récupérer pour l'instant.",
	NotReady = "Chargement de ta sauvegarde…",
}

local RARITY = CreatureViews.RARITY

local W, H = 1200, 660
local TOP = 44
local HEAD_H = 112 -- RÉCUPÉRER et enclos
local BODY_Y = TOP + HEAD_H + 40 -- le message d'action s'affiche entre les deux
-- Gauche : cartes des espèces (défilent).
local GRID_VIEW_W = 780
local GRID_W = GRID_VIEW_W - 8 - 26
local COLS, CARD_GAP = 4, 18
local CARD_W = math.floor((GRID_W - (COLS - 1) * CARD_GAP) / COLS)
local CARD_H = 206
-- Droite : exemplaires de l'espèce choisie.
local SIDE_X = 20 + GRID_VIEW_W + 4
local SIDE_W = W - SIDE_X - 20
local ITEM_H, ITEM_GAP = 76, 12

-- Étiquette sur plusieurs lignes, dans `w`.
local function wrapped(label: TextLabel, w: number, lines: number)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Size = UDim2.fromOffset(w, label.TextSize * 1.15 * lines)
	label.TextWrapped = true
end

-- Carte choisie : épais contour doré. UI.button crée toujours « Outline ».
local function pick(b: Instance, on: boolean)
	local stroke = (b :: any).Outline :: UIStroke
	stroke.Color, stroke.Thickness = if on then UI.GOLD else UI.BLACK, if on then 7 else 4
end

local function scroller(parent: Instance, name: string, x: number, y: number, w: number, h: number): (ScrollingFrame, Frame)
	local scroll = UI.new("ScrollingFrame", {
		Name = name, BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = 2,
		ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.fromHex("9A9A9A"), BottomImage = "", TopImage = "",
		ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(),
	}, parent)
	local content = UI.new("Frame", { Name = "Content", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(w - 34, 10), ZIndex = 2 }, scroll)
	return scroll, content
end

function SanctuaryMenu.start()
	local player = Players.LocalPlayer
	local gui, s = UI.screen(player:WaitForChild("PlayerGui"), "SanctuaryMenu", W, H, 40)
	SanctuaryMenu.gui = gui
	local win = UI.window(s, W, H, "Sanctuaire", Assets.Paw)

	-- Réserve : un gros bouton vert, qui brille quand il y a de quoi récupérer.
	local collectW = GRID_VIEW_W - 8
	UI.shadow(win, "Collect", 20, TOP, collectW, HEAD_H, 18, 2)
	local collect = UI.button(win, "Collect", 20, TOP, collectW, HEAD_H, 18, UI.COLOR.lime, 3, { lip = 8, action = "collect" })
	UI.rays(collect, 70, 52, 150, 4, UI.GOLD)
	UI.sticker(collect, "Icon", Assets.Coin, 70, 52, 80, 5, true)
	UI.text(collect, "Label", "RÉCUPÉRER", 130, 30, 26, 6, UI.WHITE, "left")
	local amount = UI.text(collect, "Amount", "0", 130, 70, 44, 6, UI.GOLD, "left")
	local rate = UI.text(collect, "Rate", "", collectW - 30, 36, 24, 6, UI.WHITE, "right")
	-- Réserve pleine : une pastille rouge, lisible sur le vert.
	local full = UI.rect(collect, "Full", collectW - 250, 58, 220, 38, 19, 6, UI.COLOR.red[2])
	UI.ink(full, 3)
	UI.text(full, "Label", "RÉSERVE PLEINE !", 110, 19, 20, 7)
	full.Visible = false

	-- Enclos : places occupées et une jauge.
	UI.shadow(win, "Pen", SIDE_X, TOP, SIDE_W, HEAD_H, 18, 2)
	local pen = UI.plate(win, "Pen", SIDE_X, TOP, SIDE_W, HEAD_H, 18, UI.COLOR.purple, 3)
	UI.sticker(pen, "Icon", Assets.Pen, 58, 52, 76, 5)
	UI.text(pen, "Label", "ENCLOS", 112, 30, 24, 6, UI.WHITE, "left")
	local places = UI.text(pen, "Places", "", 112, 60, 34, 6, UI.WHITE, "left")
	local penBar = UI.bar(pen, "Gauge", 112, 86, SIDE_W - 140, 14, UI.COLOR.lime, 5)

	local message = UI.text(win, "Message", "", W / 2, TOP + HEAD_H + 20, 22, 6, UI.WARN)

	local gridScroll, grid = scroller(win, "Species", 12, BODY_Y - 8, GRID_VIEW_W, H - BODY_Y - 12)
	local side = UI.new("Frame", { Name = "Copies", BackgroundTransparency = 1, Size = UDim2.fromOffset(W, H), ZIndex = 2 }, win)

	local state: any = nil
	local stateAt = 0
	local selected = ""
	local swapping: string? = nil -- exemplaire qui attend une place dans l'enclos plein
	local busy = false
	local render: () -> ()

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
		UI.setText(message, if result.ok then "" else MESSAGES[result.code] or "Action impossible, réessaie.")
		render()
	end

	local function showReserve()
		if not state then
			return
		end
		local seconds = math.min(os.clock() - stateAt, state.SecondsLeft)
		local isFull = state.SecondsLeft - seconds <= 0 and state.Rate > 0
		UI.setText(amount, "+" .. UI.number(state.Reserve + state.Rate * seconds / 60))
		rate.Text = `{UI.number(state.Rate)} / min`
		full.Visible = isFull
		rate.Visible = not isFull
	end

	-- Une ligne d'exemplaire : taille, revenu, et son bouton.
	local function copyRow(parent: Instance, c: any, y: number, w: number, withName: boolean)
		local item = UI.rect(parent, "Item" .. c.Id, 0, y, w, ITEM_H, 16, 3, UI.WHITE)
		UI.ink(item, 4)
		local def = CreatureConfig.Species[c.S]
		local title = CreatureConfig.Sizes[c.Z].Name .. (if withName then ` · {def.Name}` else "")
		local t = UI.text(item, "Size", title, 18, 24, 20, 4, (RARITY[def.Rarity] or UI.COLOR.blue)[1], "left")
		wrapped(t, w - 190, 1)
		t.TextXAlignment = Enum.TextXAlignment.Left
		UI.art(item, "Coin", Assets.Coin, 32, 54, 26, 4)
		UI.text(item, "Income", `{UI.number(c.Income)} / min`, 50, 54, 18, 4, UI.GOLD, "left")
		local label, pal = "PLACER", UI.COLOR.lime
		if swapping then
			label, pal = "REMPLACER", UI.COLOR.purple
		elseif c.P then
			label, pal = "RETIRER", UI.COLOR.red
		end
		local b = UI.button(item, "Action", w - 168, 12, 154, 52, 14, pal, 4, { lip = 5 })
		UI.text(b, "Label", label, 77, 23, 20, 5)
		UI.press(b, function()
			if swapping then
				request("Swap", c.Id, swapping)
			else
				request(if c.P then "Remove" else "Place", c.Id)
			end
		end)
	end

	-- Droite : exemplaires de l'espèce choisie (ou, enclos plein, les créatures de l'enclos à remplacer).
	local function renderSide()
		side:ClearAllChildren()
		local top = BODY_Y
		local listH = H - 20 - top
		local w = SIDE_W
		if swapping then
			local head = UI.plate(side, "Swap", SIDE_X, top, w, 92, 16, UI.COLOR.purple, 3)
			UI.text(head, "Title", "ENCLOS PLEIN", w / 2, 26, 24, 4)
			UI.text(head, "Hint", "Choisis qui laisser sa place", w / 2, 56, 18, 4)
			local cancel = UI.button(side, "Cancel", SIDE_X + w - 120, top + 100, 120, 40, 12, UI.COLOR.red, 4, { lip = 4 })
			UI.text(cancel, "Label", "ANNULER", 60, 18, 18, 5)
			UI.press(cancel, function()
				swapping = nil
				UI.setText(message, "")
				render()
			end)
			local scroll, list = scroller(side, "List", SIDE_X - 8, top + 144, w + 26, listH - 144)
			local y = 0
			for _, c in state.List do
				if c.P then
					copyRow(list, c, y, w - 8, true)
					y += ITEM_H + ITEM_GAP
				end
			end
			list.Size = UDim2.fromOffset(w - 8, y)
			scroll.CanvasSize = UDim2.fromOffset(0, y + 16)
			return
		end
		local def = CreatureConfig.Species[selected]
		if not def then
			local plate = UI.plate(side, "Empty", SIDE_X, top, w, listH, 18, UI.COLOR.sky, 3)
			UI.sticker(plate, "Icon", Assets.Shoe, w / 2, listH / 2 - 50, 110, 4, true)
			UI.text(plate, "Hint", "Pars en course", w / 2, listH / 2 + 40, 26, 4)
			UI.text(plate, "Hint2", "pour sauver des créatures !", w / 2, listH / 2 + 74, 20, 4)
			UI.animate(gui)
			return
		end
		local pal = RARITY[def.Rarity] or UI.COLOR.blue
		local head = UI.plate(side, "Head", SIDE_X, top, w, 92, 16, pal, 3)
		CreatureViews.preview(head, selected, 6, 2, 88, 4)
		local name = UI.text(head, "SpeciesName", def.Name, 104, 32, 26, 5, UI.WHITE, "left")
		wrapped(name, w - 116, 1)
		name.TextXAlignment = Enum.TextXAlignment.Left
		UI.text(head, "Rarity", string.upper(CreatureConfig.Rarities[def.Rarity].Name), 104, 64, 18, 5, UI.WHITE, "left")
		local scroll, list = scroller(side, "List", SIDE_X - 8, top + 100, w + 26, listH - 100)
		local y = 0
		for _, c in state.List do
			if c.S == selected then
				copyRow(list, c, y, w - 8, false)
				y += ITEM_H + ITEM_GAP
			end
		end
		list.Size = UDim2.fromOffset(w - 8, y)
		scroll.CanvasSize = UDim2.fromOffset(0, y + 16)
	end

	function render()
		if not state then
			return
		end
		showReserve()
		local capacity = CreatureConfig.penCapacity(state.PenLevel)
		UI.setText(places, `{state.Placed}/{capacity}`)
		places.TextColor3 = if state.Placed >= capacity then UI.WARN else UI.WHITE
		UI.setBar(penBar, state.Placed / math.max(capacity, 1))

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
		local placedOf: { [string]: number } = {}
		for _, c in state.List do
			if c.P then
				placedOf[c.S] = (placedOf[c.S] or 0) + 1
			end
		end

		grid:ClearAllChildren()
		if #species == 0 then
			UI.sticker(grid, "Empty", Assets.Paw, GRID_W / 2, 120, 130, 4, true)
			UI.text(grid, "EmptyText", "Aucune créature pour l'instant", GRID_W / 2, 230, 28, 5)
			UI.text(grid, "EmptyHint", "Sauve-en pendant une course !", GRID_W / 2, 270, 22, 5, UI.GOLD)
		end
		for i, id in species do
			local def = CreatureConfig.Species[id]
			local x = ((i - 1) % COLS) * (CARD_W + CARD_GAP)
			local y = ((i - 1) // COLS) * (CARD_H + CARD_GAP)
			UI.shadow(grid, "Card" .. id, x, y, CARD_W, CARD_H, 16, 2)
			local card = UI.button(grid, "Card" .. id, x, y, CARD_W, CARD_H, 16, RARITY[def.Rarity] or UI.COLOR.blue, 3, { lip = 6, studs = 0.72 })
			local cz = card.ZIndex
			pick(card, id == selected)
			UI.text(card, "Rarity", string.upper(CreatureConfig.Rarities[def.Rarity].Name), CARD_W / 2, 18, 15, cz + 2)
			CreatureViews.preview(card, id, (CARD_W - 112) / 2, 30, 112, cz + 1)
			local name = UI.text(card, "SpeciesName", def.Name, CARD_W / 2, 154, 18, cz + 2)
			wrapped(name, CARD_W - 12, 1)
			-- En bas : combien j'en ai, et combien sont dans l'enclos.
			UI.text(card, "Count", `×{state.Counts[id]}`, 16, 182, 24, cz + 2, UI.WHITE, "left")
			UI.art(card, "PenIcon", Assets.Pen, CARD_W - 52, 182, 30, cz + 2)
			UI.text(card, "Placed", tostring(placedOf[id] or 0), CARD_W - 34, 182, 24, cz + 2, UI.WHITE, "left")
			UI.press(card, function()
				if selected == id then
					return
				end
				local old = grid:FindFirstChild("Card" .. selected)
				if old then
					pick(old, false)
				end
				selected = id
				pick(card, true)
				renderSide()
			end)
		end
		local rows = math.ceil(#species / COLS)
		local height = math.max(rows * (CARD_H + CARD_GAP), if #species == 0 then 300 else 0)
		grid.Size = UDim2.fromOffset(GRID_W, height)
		gridScroll.CanvasSize = UDim2.fromOffset(0, height + 16)
		renderSide()
		UI.animate(gui)
	end

	UI.live(gui, {
		close = function()
			SanctuaryMenu.setOpen(false)
		end,
		collect = function()
			request("Collect")
		end,
	})

	function SanctuaryMenu.setOpen(on: boolean)
		if on == (gui:GetAttribute("Open") == true) then
			return
		end
		UI.show(gui, on)
		if on then
			UI.setText(message, "")
			gridScroll.CanvasPosition = Vector2.zero
			request("Get")
		else
			swapping = nil
		end
	end

	-- Retour de course avec des créatures sur le dos : consigne, puis résultat de l'installation.
	local hud = UI.new("ScreenGui", { Name = "SanctuaryHint", ResetOnSpawn = false, DisplayOrder = 8, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets }, player.PlayerGui)
	local hint = UI.banner(hud, "Hint", UDim.new(0, 150))
	local hintUntil = 0
	Net.On("PenDeposit", function(placedCount: number, left: number)
		local lines = {}
		if placedCount > 0 then
			table.insert(lines, `{placedCount} {if placedCount > 1 then "créatures installées" else "créature installée"} dans ton enclos !`)
		end
		if left > 0 then
			table.insert(lines, `Enclos plein : {left} dans ta collection.`)
		end
		hintUntil = os.clock() + 4
		UI.flash(hint, table.concat(lines, " "), 4, UI.LIME)
		if gui.Enabled then
			request("Get")
		end
	end)
	-- Uniquement au hub.
	local function showState()
		local idle = player:GetAttribute("RunState") == "Idle"
		if idle and (player:GetAttribute("HubBag") or "") ~= "" then
			UI.flash(hint, "Ramène tes créatures dans ton enclos !", nil, UI.GOLD)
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
			if gui.Enabled then
				showReserve()
			end
		end
	end)
end

-- Remplacée par start() ; existe avant pour que HubHud puisse la référencer.
function SanctuaryMenu.setOpen(_on: boolean) end

return SanctuaryMenu
