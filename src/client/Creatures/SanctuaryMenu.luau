--!strict
-- Menu du sanctuaire (IMP-051). Interface PROVISOIRE : réserve, améliorations et collection.
-- Tout vient du serveur (commande « Sanctuary »), qui renvoie l'état complet après chaque action.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local Net = require(ReplicatedStorage.LihFolk.Net)

local SanctuaryMenu = {}

local MESSAGES = {
	PenFull = "Enclos plein : choisis la créature à remplacer.",
	NotEnough = "Pas assez de pièces.",
	MaxLevel = "Niveau maximal atteint.",
	Empty = "Rien à récupérer pour l'instant.",
	NotReady = "Sauvegarde en cours de chargement…",
}

local GREEN, ORANGE, BLUE, GREY = Color3.fromRGB(70, 180, 90), Color3.fromRGB(255, 120, 60), Color3.fromRGB(70, 130, 230), Color3.fromRGB(90, 95, 115)

-- 1234567 → « 1 234 567 »
function SanctuaryMenu.number(n: number): string
	local text = string.format("%.0f", math.floor(n))
	local grouped = string.gsub(string.reverse(text), "(%d%d%d)", "%1 ")
	return (string.gsub(string.reverse(grouped), "^ ", ""))
end

local number = SanctuaryMenu.number

local function make(class: string, parent: Instance, props: { [string]: any }): any
	local gui = Instance.new(class) :: any
	if class ~= "Frame" and class ~= "ScrollingFrame" then
		gui.Font = Enum.Font.FredokaOne
		gui.TextScaled = true
		gui.TextColor3 = Color3.new(1, 1, 1)
	end
	gui.BorderSizePixel = 0
	for key, value in props do
		gui[key] = value
	end
	gui.Parent = parent
	return gui
end

function SanctuaryMenu.start()
	local player = Players.LocalPlayer
	local screen = Instance.new("ScreenGui")
	screen.Name = "SanctuaryMenu"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 10

	local open = make("TextButton", screen, { Name = "Open", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(150, 46), BackgroundColor3 = GREEN, Text = "Sanctuaire" })
	local panel = make("Frame", screen, { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.92), BackgroundColor3 = Color3.fromRGB(35, 40, 60), Visible = false, Active = true })
	local coins = make("TextLabel", panel, { Name = "Coins", BackgroundTransparency = 1, Position = UDim2.fromScale(0.02, 0.01), Size = UDim2.fromScale(0.8, 0.08), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 214, 60) })
	local close = make("TextButton", panel, { Name = "Close", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.99, 0.01), Size = UDim2.new(0, 48, 0.1, 0), BackgroundColor3 = ORANGE, Text = "X" })
	local collect = make("TextButton", panel, { Name = "Collect", Position = UDim2.fromScale(0.02, 0.12), Size = UDim2.fromScale(0.96, 0.11), BackgroundColor3 = GREEN })
	local bagButton = make("TextButton", panel, { Name = "UpgradeBag", Position = UDim2.fromScale(0.02, 0.25), Size = UDim2.fromScale(0.47, 0.11), BackgroundColor3 = BLUE })
	local penButton = make("TextButton", panel, { Name = "UpgradePen", Position = UDim2.fromScale(0.51, 0.25), Size = UDim2.fromScale(0.47, 0.11), BackgroundColor3 = BLUE })
	local message = make("TextLabel", panel, { Name = "Message", BackgroundTransparency = 1, Position = UDim2.fromScale(0.02, 0.37), Size = UDim2.fromScale(0.96, 0.06), Text = "" })
	local list = make("ScrollingFrame", panel, { Name = "List", Position = UDim2.fromScale(0.02, 0.44), Size = UDim2.fromScale(0.96, 0.54), BackgroundTransparency = 0.8, BackgroundColor3 = Color3.new(), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 10 })
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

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
		if state then
			local seconds = math.min(os.clock() - stateAt, state.SecondsLeft)
			local full = state.SecondsLeft - seconds <= 0 and state.Rate > 0
			collect.Text = `Récupérer {number(state.Reserve + state.Rate * seconds / 60)} pièces ({number(state.Rate)}/min{if full then ", réserve pleine" else ""})`
		end
	end

	function render()
		if not state then
			return
		end
		coins.Text = `Pièces : {number(state.Coins)}`
		showReserve()
		local bagCost = CreatureConfig.upgradeCost(CreatureConfig.BagCosts, state.BagLevel)
		local penCost = CreatureConfig.upgradeCost(CreatureConfig.PenCosts, state.PenLevel)
		bagButton.Text = `Sac niv. {state.BagLevel} : {CreatureConfig.bagCapacity(state.BagLevel)} places · {if bagCost then number(bagCost) .. " pièces" else "maximum"}`
		penButton.Text = `Enclos niv. {state.PenLevel} : {state.Placed}/{CreatureConfig.penCapacity(state.PenLevel)} · {if penCost then number(penCost) .. " pièces" else "maximum"}`
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local species = {}
		for id in state.Counts do
			table.insert(species, id)
		end
		table.sort(species, function(a, b)
			local x, y = CreatureConfig.income(a, 2), CreatureConfig.income(b, 2)
			return if x ~= y then x > y else a < b
		end)
		if #species == 0 then
			make("TextLabel", list, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), Text = "Aucune créature : sauves-en pendant une course !" })
		end
		local order = 0
		for _, id in species do
			local def = CreatureConfig.Species[id]
			local rarity = CreatureConfig.Rarities[def.Rarity]
			local placed = 0
			for _, c in state.List do
				if c.S == id and c.P then
					placed += 1
				end
			end
			order += 1
			local header = make("TextButton", list, { Name = id, LayoutOrder = order, Size = UDim2.new(1, -12, 0, 34), BackgroundColor3 = GREY, TextColor3 = rarity.Color, Text = `{if expanded[id] or swapping then "▼" else "▶"} {def.Name} ×{state.Counts[id]} · {rarity.Name} · {placed} dans l'enclos` })
			header.Activated:Connect(function()
				expanded[id] = not expanded[id]
				render()
			end)
			if not expanded[id] and not swapping then
				continue
			end
			for _, c in state.List do
				if c.S ~= id or (swapping and not c.P) then
					continue
				end
				order += 1
				local row = make("Frame", list, { Name = "Row" .. c.Id, LayoutOrder = order, Size = UDim2.new(1, -12, 0, 40), BackgroundTransparency = 1 })
				make("TextLabel", row, { BackgroundTransparency = 1, Position = UDim2.fromScale(0.04, 0.15), Size = UDim2.fromScale(0.64, 0.7), TextXAlignment = Enum.TextXAlignment.Left, Text = `n° {c.Id} · {CreatureConfig.Sizes[c.Z].Name} · {number(c.Income)}/min · {if c.P then "dans l'enclos" else "disponible"}` })
				local button = make("TextButton", row, { Name = "Action", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(0.28, 1), BackgroundColor3 = if c.P then ORANGE else GREEN, Text = if swapping then "Remplacer" elseif c.P then "Retirer" else "Placer" })
				button.Activated:Connect(function()
					if swapping then
						request("Swap", c.Id, swapping)
					else
						request(if c.P then "Remove" else "Place", c.Id)
					end
				end)
			end
		end
	end

	open.Activated:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			request("Get")
		end
	end)
	close.Activated:Connect(function()
		panel.Visible = false
		swapping = nil
	end)
	collect.Activated:Connect(function()
		request("Collect")
	end)
	bagButton.Activated:Connect(function()
		request("UpgradeBag")
	end)
	penButton.Activated:Connect(function()
		request("UpgradePen")
	end)
	-- Retour de course avec des créatures sur le dos : consigne, puis résultat de l'installation.
	local hint = make("TextLabel", screen, { Name = "Hint", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.04), Size = UDim2.fromScale(0.6, 0.07), BackgroundTransparency = 1, TextStrokeTransparency = 0, Visible = false })
	local hintUntil = 0
	Net.On("PenDeposit", function(placed: number, left: number)
		local lines = {}
		if placed > 0 then
			table.insert(lines, `{placed} {if placed > 1 then "créatures installées" else "créature installée"} dans ton enclos !`)
		end
		if left > 0 then
			table.insert(lines, `Enclos plein : {left} dans ta collection.`)
		end
		hint.Text = table.concat(lines, " ")
		hint.Visible = #lines > 0
		hintUntil = os.clock() + 4
		task.delay(4, function()
			if os.clock() >= hintUntil then
				hint.Visible = false
			end
		end)
		if panel.Visible then
			request("Get")
		end
	end)
	-- Uniquement au hub.
	local function showState()
		local idle = player:GetAttribute("RunState") == "Idle"
		if idle and (player:GetAttribute("HubBag") or "") ~= "" then
			hint.Text = "Ramène tes créatures dans ton enclos !"
			hint.Visible = true
		elseif not idle or os.clock() >= hintUntil then
			hint.Visible = false
		end
		open.Visible = idle
		panel.Visible = panel.Visible and idle
	end
	player:GetAttributeChangedSignal("RunState"):Connect(showState)
	player:GetAttributeChangedSignal("HubBag"):Connect(showState)
	showState()
	task.spawn(function()
		while true do
			task.wait(1)
			if panel.Visible then
				showReserve()
			end
		end
	end)
	screen.Parent = player:WaitForChild("PlayerGui")
end

return SanctuaryMenu
