--!strict
-- Menu du sanctuaire (IMP-051, style Folk Stud en IMP-063) : réserve de pièces, améliorations du sac
-- et de l'enclos, collection. Tout vient du serveur (commande « Sanctuary »), qui renvoie l'état
-- complet après chaque action. S'ouvre depuis la rangée de boutons du hub (HubHud).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local Net = require(ReplicatedStorage.LihFolk.Net)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)
local CreatureModel = require(script.Parent.CreatureModel)

local SanctuaryMenu = {}
SanctuaryMenu.number = UI.number -- utilisé par les panneaux d'amélioration
SanctuaryMenu.gui = nil :: ScreenGui?

local MESSAGES = {
	PenFull = "Enclos plein : choisis la créature à remplacer.",
	NotEnough = "Pas assez de pièces !",
	MaxLevel = "Niveau maximal atteint.",
	Empty = "Rien à récupérer pour l'instant.",
	NotReady = "Chargement de ta sauvegarde…",
}

-- Couleur Folk de chaque rareté (toujours vive).
local RARITY = {
	Common = UI.COLOR.green,
	Uncommon = UI.COLOR.sky,
	Rare = UI.COLOR.blue,
	Epic = UI.COLOR.purple,
	Legendary = UI.COLOR.gold,
}

local W, H = 900, 600
local LIST_W = W - 32 - 26 -- largeur utile de la liste : marge de 8 px de chaque côté pour le survol, plus la barre
local ROW_H, ITEM_H, GAP = 100, 64, 10

-- Créature en 3D dans une vignette (vue de trois quarts, face à la caméra).
local function preview(parent: Instance, species: string, x: number, y: number, size: number, z: number)
	local vp = UI.new("ViewportFrame", {
		Name = "Preview", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), ZIndex = z,
		Ambient = Color3.fromRGB(200, 200, 200), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-1, -1, 1),
	}, parent)
	local h = 4
	local model = CreatureModel.new(species, h)
	model.Parent = vp
	-- Cadrage serré : la plus grande dimension remplit environ 85 % de la vignette (GetBoundingBox est décalé
	-- sur les pièces fusionnées, d'où CreatureModel.extents).
	local extents = CreatureModel.extents(species)
	local span = math.max(h, extents.Width * h)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local target = Vector3.new(0, h * (0.5 + extents.Bottom), 0)
	local dist = (span / 2) / math.tan(math.rad(camera.FieldOfView / 2)) * 1.15
	camera.CFrame = CFrame.lookAt(target + Vector3.new(1.4, 0.6, -2.6).Unit * dist, target)
	camera.Parent = vp
	vp.CurrentCamera = camera
end

function SanctuaryMenu.start()
	local player = Players.LocalPlayer
	local gui, s = UI.screen(player:WaitForChild("PlayerGui"), "SanctuaryMenu", W, H, 40)
	SanctuaryMenu.gui = gui
	local win = UI.window(s, W, H, "Sanctuaire", Assets.Paw)

	-- Réserve : un gros bouton vert.
	local collect = UI.button(win, "Collect", 24, 40, 320, 108, 16, UI.COLOR.lime, 3, { action = "collect" })
	UI.rays(collect, 58, 50, 120, 4, UI.GOLD)
	UI.sticker(collect, "Icon", Assets.Coin, 58, 50, 70, 5, true)
	UI.text(collect, "Label", "RÉCUPÉRER", 106, 24, 24, 6, UI.WHITE, "left")
	local amount = UI.text(collect, "Amount", "0", 106, 56, 32, 6, UI.GOLD, "left")
	local rate = UI.text(collect, "Rate", "", 106, 88, 17, 6, UI.WHITE, "left")

	-- Améliorations : un bouton chacune, prix en jaune.
	local function upgrade(name: string, x: number, w: number, pal: { Color3 }, icon: string)
		local b = UI.button(win, name, x, 40, w, 108, 16, pal, 3, { action = name })
		UI.sticker(b, "Icon", icon, 50, 50, 66, 5)
		UI.text(b, "Title", "", 94, 24, 22, 6, UI.WHITE, "left")
		UI.text(b, "Detail", "", 94, 52, 18, 6, UI.WHITE, "left")
		UI.art(b, "Coin", Assets.Coin, 108, 84, 26, 6)
		UI.text(b, "Price", "", 126, 84, 24, 6, UI.GOLD, "left")
		return b
	end
	local bagButton = upgrade("UpgradeBag", 362, 250, UI.COLOR.blue, Assets.Bag)
	local penButton = upgrade("UpgradePen", 630, 246, UI.COLOR.purple, Assets.Pen)

	local message = UI.text(win, "Message", "", W / 2, 172, 22, 6, UI.WARN)

	local scroll = UI.new("ScrollingFrame", {
		Name = "Scroll", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 192), Size = UDim2.fromOffset(W - 32, H - 204), ZIndex = 2,
		ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.fromHex("9A9A9A"), BottomImage = "", TopImage = "",
		ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(),
	}, win)
	local content = UI.new("Frame", { Name = "Content", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(LIST_W, 10), ZIndex = 2 }, scroll)

	local state: any = nil
	local stateAt = 0
	local expanded: { [string]: boolean } = {}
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
		message.Text = if result.ok then "" else MESSAGES[result.code] or "Action impossible, réessaie."
		render()
	end

	local function showReserve()
		if not state then
			return
		end
		local seconds = math.min(os.clock() - stateAt, state.SecondsLeft)
		local full = state.SecondsLeft - seconds <= 0 and state.Rate > 0
		UI.setText(amount, "+" .. UI.number(state.Reserve + state.Rate * seconds / 60))
		rate.Text = if full then "Réserve pleine !" else `{UI.number(state.Rate)} / min`
		rate.TextColor3 = if full then UI.WARN else UI.WHITE
	end

	local function setUpgrade(b: any, title: string, detail: string, cost: number?)
		b.Title.Text = title
		b.Detail.Text = detail
		b.Price.Text = if cost then UI.number(cost) else "MAXIMUM"
		b.Coin.Visible = cost ~= nil
		b.Price.Position = UDim2.fromOffset(if cost then 126 else 94, 84)
	end

	function render()
		if not state then
			return
		end
		showReserve()
		local bagCost = CreatureConfig.upgradeCost(CreatureConfig.BagCosts, state.BagLevel)
		local penCost = CreatureConfig.upgradeCost(CreatureConfig.PenCosts, state.PenLevel)
		setUpgrade(bagButton, `SAC niv. {state.BagLevel}`, `{CreatureConfig.bagCapacity(state.BagLevel)} places`, bagCost)
		setUpgrade(penButton, `ENCLOS niv. {state.PenLevel}`, `{state.Placed}/{CreatureConfig.penCapacity(state.PenLevel)} créatures`, penCost)

		content:ClearAllChildren()
		local species = {}
		for id in state.Counts do
			table.insert(species, id)
		end
		table.sort(species, function(a, b)
			local x, y = CreatureConfig.income(a, 2), CreatureConfig.income(b, 2)
			return if x ~= y then x > y else a < b
		end)
		local y = 0
		if #species == 0 then
			UI.sticker(content, "Empty", Assets.Paw, LIST_W / 2, 90, 120, 4, true)
			UI.text(content, "EmptyText", "Aucune créature : sauve-en pendant une course !", LIST_W / 2, 190, 24, 5)
			y = 230
		end
		for _, id in species do
			local def = CreatureConfig.Species[id]
			local pal = RARITY[def.Rarity] or UI.COLOR.blue
			local placed = 0
			for _, c in state.List do
				if c.S == id and c.P then
					placed += 1
				end
			end
			local open = expanded[id] or swapping ~= nil
			UI.shadow(content, "Species" .. id, 0, y, LIST_W, ROW_H, 16, 2)
			local row = UI.button(content, "Species" .. id, 0, y, LIST_W, ROW_H, 16, pal, 3, { lip = 6, studs = 0.72 })
			preview(row, id, 8, 2, 88, row.ZIndex + 1)
			UI.text(row, "SpeciesName", def.Name, 110, 32, 28, row.ZIndex + 2, UI.WHITE, "left")
			UI.text(row, "Rarity", string.upper(CreatureConfig.Rarities[def.Rarity].Name), 110, 70, 18, row.ZIndex + 2, UI.WHITE, "left")
			UI.text(row, "Count", `×{state.Counts[id]}`, LIST_W - 250, 46, 40, row.ZIndex + 2, UI.WHITE, "right")
			UI.art(row, "PenIcon", Assets.Pen, LIST_W - 210, 46, 40, row.ZIndex + 2)
			UI.text(row, "Placed", tostring(placed), LIST_W - 182, 46, 30, row.ZIndex + 2, UI.WHITE, "left")
			UI.text(row, "Arrow", if open then "▼" else "▶", LIST_W - 46, 46, 30, row.ZIndex + 2)
			UI.press(row, function()
				expanded[id] = not expanded[id]
				render()
			end)
			y += ROW_H + GAP
			if not open then
				continue
			end
			for _, c in state.List do
				if c.S ~= id or (swapping and not c.P) then
					continue
				end
				local item = UI.rect(content, "Item" .. c.Id, 40, y, LIST_W - 40, ITEM_H, 14, 2, UI.WHITE)
				UI.ink(item, 3)
				UI.text(item, "Size", CreatureConfig.Sizes[c.Z].Name, 20, ITEM_H / 2, 24, 4, UI.WHITE, "left")
				UI.art(item, "Coin", Assets.Coin, 220, ITEM_H / 2, 30, 4)
				UI.text(item, "Income", `{UI.number(c.Income)} / min`, 242, ITEM_H / 2, 22, 4, UI.GOLD, "left")
				if c.P then
					UI.art(item, "Check", Assets.Check, 430, ITEM_H / 2, 32, 4)
					UI.text(item, "Where", "Dans l'enclos", 452, ITEM_H / 2, 18, 4, UI.WHITE, "left")
				end
				local label, pal2 = "PLACER", UI.COLOR.lime
				if swapping then
					label, pal2 = "REMPLACER", UI.COLOR.purple
				elseif c.P then
					label, pal2 = "RETIRER", UI.COLOR.red
				end
				local b = UI.button(item, "Action", LIST_W - 40 - 196, 8, 180, 48, 12, pal2, 4)
				UI.text(b, "Label", label, 90, 22, 22, 5)
				UI.press(b, function()
					if swapping then
						request("Swap", c.Id, swapping)
					else
						request(if c.P then "Remove" else "Place", c.Id)
					end
				end)
				y += ITEM_H + 8
			end
			y += 4
		end
		content.Size = UDim2.fromOffset(LIST_W, y)
		scroll.CanvasSize = UDim2.fromOffset(0, y + 16)
		UI.animate(gui)
	end

	UI.live(gui, {
		close = function()
			SanctuaryMenu.setOpen(false)
		end,
		collect = function()
			request("Collect")
		end,
		UpgradeBag = function()
			request("UpgradeBag")
		end,
		UpgradePen = function()
			request("UpgradePen")
		end,
	})

	function SanctuaryMenu.setOpen(on: boolean)
		if on == (gui:GetAttribute("Open") == true) then
			return
		end
		UI.show(gui, on)
		if on then
			message.Text = ""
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
