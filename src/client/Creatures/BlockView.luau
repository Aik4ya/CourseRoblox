--!strict
-- Blocs scellés posés sur les terrains (IMP-183), d'après l'attribut « Blocks » publié par le serveur (Sanctuary).
-- Chacun voit les blocs de tous ; seul leur propriétaire les ouvre : cinq coups ; une chaîne saute à chaque coup (IMP-189), puis le cadenas
-- s'illumine, le bloc s'ouvre en pétales et la créature se montre (BlockCard) avant de bondir dans l'enclos (PenView, par takeOff). C'est le serveur qui ouvre : action « Open » de Sanctuary.
-- Sons et effets (IMP-186) : poussière et coup à chaque frappe, charge, éclat à la couleur de la rareté, carte. Épiques et
-- légendaires : même déroulé, plus long et plus fort. Effets de chaque rareté : RarityFx (IMP-208, remplace LegendFx de l'IMP-187).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local BagView = require(script.Parent.BagView)
local BlockCard = require(script.Parent.BlockCard)
local BlockModel = require(script.Parent.BlockModel)
local CreatureAnimator = require(script.Parent.CreatureAnimator)
local CreatureModel = require(script.Parent.CreatureModel)
local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local Net = require(ReplicatedStorage.LihFolk.Net)
local RarityFx = require(script.Parent.RarityFx)
local Sfx = require(script.Parent.Parent.Sfx)

local BlockView = {}

local HITS = 5 -- coups pour ouvrir
local DARK_HITS = 2 -- les premiers n'indiquent pas la couleur de la rareté
local REACH = 40 -- studs : distance de toucher
local SHOW_DISTANCE = 420
local COLUMNS, SPACING = 6, 7.5 -- rangement devant l'entrée du terrain
local FIRST_Z = -MapConfig.Plot.Size / 2 + 9
local FLOOR_Y = 0.5
local FLY_TIME, FLY_ARC = 0.5, 6
local POP_TIME = 0.35
local CHARGE_TIME, CHARGE_GRAND, CHARGE_LIFT = 1.6, 2.4, 1.2 -- s, s, studs : le bloc s'illumine avant d'éclater
local CHARGE_LEGEND, LIFT_LEGEND, SPIN_LEGEND = 3.2, 2.6, 9 -- s, studs, tours (en radians × u²) : le légendaire monte en tournoyant
local HOP = 0.6 -- studs : petit bond à chaque coup
local HOLD, HOLD_GRAND = 3.2, 4.5 -- s : présentation de la créature (les épiques et légendaires rugissent)
local LEAP_MARGIN = 1.5 -- s : place gardée pour PenView après le départ
local SHAKE_TIME = 0.25

type Block = { Id: string, C: CreatureConfig.Carried, Slot: number, Model: Model, Rest: CFrame, Hits: number, Shake: number, From: Vector3?, Start: number }
type Area = { Blocks: { [string]: Block }, Leaves: { [string]: BagView.Leave } }

local areas: { [Player]: Area } = {}
local opened: { [string]: BagView.Leave } = {} -- créatures du joueur local en train de sortir, par numéro
local container: Folder

-- Créature qui sort d'un bloc : son départ vers l'enclos, ou nil.
function BlockView.takeOff(id: string): BagView.Leave?
	local leave = opened[id]
	if leave and not leave.Taken then
		leave.Taken = true
		return leave
	end
	return nil
end

-- Repère du terrain de `player`, au sol (l'entrée est du côté -Z), ou nil s'il n'est pas chargé.
function BlockView.plotOrigin(player: Player): CFrame?
	local index = player:GetAttribute("PlotIndex")
	local map = workspace:FindFirstChild("Map")
	local plots = map and map:FindFirstChild("Plots")
	local plot = plots and index and plots:FindFirstChild(`Plot{index}`)
	local floor = plot and plot:FindFirstChild("Floor")
	return if floor and floor:IsA("BasePart") then floor.CFrame * CFrame.new(0, FLOOR_Y - floor.Size.Y / 2, 0) else nil
end

-- Bloc posé numéro `id` du joueur local, ou nil (guide du tutoriel, IMP-219).
function BlockView.blockOf(id: string?): Model?
	local area = areas[Players.LocalPlayer]
	local block = id and area and area.Blocks[id]
	return if block then block.Model else nil
end

local function slotOf(block: Block, origin: CFrame): CFrame
	local i = block.Slot - 1
	return origin * CFrame.new((i % COLUMNS - (COLUMNS - 1) / 2) * SPACING, 0, FIRST_Z + i // COLUMNS * SPACING)
end

local function open(area: Area, block: Block)
	local id, c = block.Id, block.C
	local at = block.Rest -- jamais la pose penchée d'une secousse en cours
	area.Blocks[id] = nil
	local seat = Instance.new("Part")
	seat.Size, seat.Transparency, seat.Anchored = Vector3.one * 0.1, 1, true
	seat.CanCollide, seat.CanQuery, seat.CanTouch = false, false, false
	seat.Parent = container
	-- At : fixé quand la créature sort.
	local leave: BagView.Leave = { Key = CreatureConfig.key(c), At = math.huge, Seat = seat, Model = block.Model, Height = CreatureModel.heightOf(c.Species, c.Size), Taken = false }
	opened[id] = leave

	local click = block.Model:FindFirstChildOfClass("ClickDetector")
	if click then
		click:Destroy()
	end
	local rarity = CreatureConfig.Species[c.Species].Rarity
	local grand = rarity == "Epic" or rarity == "Legendary" or rarity == "Celestial" or rarity == "Secret"
	local legend = grand and rarity ~= "Epic" -- Céleste et Secrète ont toute la mise en scène des légendaires
	local charge = if legend then CHARGE_LEGEND elseif grand then CHARGE_GRAND else CHARGE_TIME
	local lift = if legend then LIFT_LEGEND else CHARGE_LIFT
	Sfx.play(if grand then "ChargeGrand" else "Charge")
	if legend then
		Sfx.play("Charge", 0.75, 0.45) -- grondement plus grave sous la montée
	end
	RarityFx.charge(block.Model, rarity, BlockModel.Height, container, charge)
	local began = os.clock()
	while os.clock() - began < charge do
		local u = (os.clock() - began) / charge
		BlockModel.charge(block.Model, c, u)
		local spin = if legend then SPIN_LEGEND * u * u else 0
		block.Model:PivotTo(at * CFrame.new(0, lift * u, 0) * CFrame.Angles(0, spin, math.sin(os.clock() * 45) * 0.1 * u))
		RunService.Heartbeat:Wait()
	end
	RarityFx.burst(rarity, at.Position + Vector3.yAxis * (lift + BlockModel.Height / 2), at.Position.Y, container) -- les ondes partent du pied du bloc
	Sfx.play(if grand then "ShatterGrand" else "Shatter")
	Sfx.play("LockBreak", 1, 0.5)
	if legend then
		Sfx.play("Boom", 1, 0.8)
	end
	block.Model:PivotTo(at) -- les pétales s'ouvrent au sol
	BlockModel.bloom(block.Model, c, container)

	local height = leave.Height
	local model = CreatureModel.new(c.Species, height, c.Variant)
	local eye = workspace.CurrentCamera.CFrame.Position
	local place = CFrame.lookAt(at.Position, Vector3.new(eye.X, at.Position.Y, eye.Z))
	model:PivotTo(place)
	model.Parent = container
	local actor = CreatureAnimator.add(model, c.Species, height, true)
	actor.Held, actor.Busy = true, true
	seat.CFrame = place
	local hold = if grand then HOLD_GRAND else HOLD
	leave.At, leave.Model = os.clock() + hold, model
	BlockCard.show(c, hold)
	RarityFx.aura(rarity, place, height, hold, container)
	Sfx.play("Poof")
	Sfx.play("Sparkle", 1, 0.4)
	task.delay(0.25, Sfx.play, if grand then "RevealGrand" else "Reveal", 1, 0.5)

	local full = model:GetScale()
	task.spawn(function()
		local start = os.clock()
		while os.clock() - start < POP_TIME do
			local u = (os.clock() - start) / POP_TIME
			model:ScaleTo(full * math.max(0.05, math.sin(u * 2.1) / math.sin(2.1)))
			model:PivotTo(place + Vector3.yAxis * 3 * 4 * u * (1 - u))
			RunService.Heartbeat:Wait()
		end
		model:ScaleTo(full)
		model:PivotTo(place)
		actor.Held, actor.Busy = false, false
	end)
	local result = Net.Request("Sanctuary", "Open", id)
	if result.ok then
		task.wait(math.max(0, leave.At - os.clock()))
	end
	model:Destroy()
	task.wait(LEAP_MARGIN)
	opened[id] = nil
	seat:Destroy()
end

-- Le serveur n'ouvre un bloc que si le joueur est sur son terrain : même règle avant de compter un coup.
local function onPlot(): boolean
	local origin = BlockView.plotOrigin(Players.LocalPlayer)
	local character = Players.LocalPlayer.Character
	if not origin or not character then
		return false
	end
	local at = origin:PointToObjectSpace(character:GetPivot().Position)
	local half = MapConfig.Plot.Size / 2 - MapConfig.Plot.BorderWidth
	return math.abs(at.X) < half and math.abs(at.Z) < half and at.Y < 30
end

local function hit(area: Area, block: Block)
	if block.From or area.Blocks[block.Id] ~= block or not onPlot() then
		return
	end
	block.Hits += 1
	block.Shake = os.clock()
	local center = block.Model:GetPivot().Position + Vector3.yAxis * BlockModel.Height / 2
	BlockModel.burst(block.C.Species, center, 4, container)
	BlockModel.dust(block.C.Species, center - Vector3.yAxis * BlockModel.Height / 3, container)
	Sfx.play("Hit", 0.9 + 0.06 * block.Hits) -- un peu plus aigu à chaque coup
	if block.Hits >= HITS then
		open(area, block)
	else
		BlockModel.snap(block.Model, BlockModel.Runs[block.Hits], container)
		Sfx.play("Snap", 0.95 + 0.05 * block.Hits, 0.55)
		if block.Hits > DARK_HITS then -- la couleur de la rareté filtre par les jointures
			BlockModel.seams(block.Model, block.C, 0.35 + 0.3 * (block.Hits - DARK_HITS))
		end
	end
end

local function freeSlot(area: Area): number
	local used = {}
	for _, b in area.Blocks do
		used[b.Slot] = true
	end
	local slot = 1
	while used[slot] do
		slot += 1
	end
	return slot
end

local function sync(player: Player, area: Area, origin: CFrame)
	local seen: { [string]: boolean } = {}
	local text = player:GetAttribute("Blocks")
	for id, key in string.gmatch(if type(text) == "string" then text else "", "(%d+)=([%w:%.]+)") do
		local c = CreatureConfig.decodeBag(key)[1]
		if not c then
			continue
		end
		seen[id] = true
		if area.Blocks[id] or (player == Players.LocalPlayer and opened[id]) then
			continue
		end
		local leave = area.Leaves[id] or BagView.takeOff(player, key)
		if leave and os.clock() < leave.At - 0.1 then
			area.Leaves[id] = leave -- encore sur le sac
			continue
		end
		area.Leaves[id] = nil
		local model = BlockModel.new(c.Species, BlockModel.Height, nil, c.Sky)
		local block: Block = { Id = id, C = c, Slot = freeSlot(area), Model = model, Rest = CFrame.identity, Hits = 0, Shake = 0, From = if leave and leave.Seat:IsDescendantOf(workspace) then leave.Seat.Position else nil, Start = os.clock() }
		block.Rest = slotOf(block, origin)
		model:PivotTo(block.Rest)
		if player == Players.LocalPlayer then
			for _, p in model:GetChildren() do
				if p:IsA("BasePart") then
					p.CanQuery = true -- à portée de clic
				end
			end
			local click = Instance.new("ClickDetector")
			click.MaxActivationDistance = REACH
			click.MouseClick:Connect(function()
				hit(area, block)
			end)
			click.Parent = model
		end
		model.Parent = container
		area.Blocks[id] = block
	end
	for id, block in area.Blocks do
		if not seen[id] then
			block.Model:Destroy()
			area.Blocks[id] = nil
		end
	end
end

-- Bloc qui vole depuis le sac, ou secoué par un coup.
local function move(block: Block, origin: CFrame, now: number)
	local goal = slotOf(block, origin)
	if block.From then
		local u = (now - block.Start) / FLY_TIME
		if u >= 1 then
			block.From = nil
			block.Model:PivotTo(goal)
		else
			block.Model:PivotTo(goal.Rotation + block.From:Lerp(goal.Position, u) + Vector3.yAxis * FLY_ARC * 4 * u * (1 - u))
		end
	elseif block.Shake > 0 then
		local u = (now - block.Shake) / SHAKE_TIME
		local hop = HOP * math.sin(math.pi * math.min(u * 2, 1))
		block.Model:PivotTo(if u >= 1 then goal else goal * CFrame.new(0, hop, 0) * CFrame.Angles(0, 0, math.sin(u * 25) * 0.18 * (1 - u)))
		if u >= 1 then
			block.Shake = 0
		end
	end
end

function BlockView.start()
	container = Instance.new("Folder")
	container.Name = "SealedBlocks"
	container.Parent = workspace
	Players.PlayerRemoving:Connect(function(player: Player)
		local area = areas[player]
		for _, block in if area then area.Blocks else {} do
			block.Model:Destroy()
		end
		areas[player] = nil
	end)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		local due = elapsed >= 0.1
		if due then
			elapsed = 0
		end
		local now = os.clock()
		local eye = workspace.CurrentCamera.CFrame.Position
		for _, player in Players:GetPlayers() do
			local area = areas[player] or { Blocks = {}, Leaves = {} }
			areas[player] = area
			local origin = BlockView.plotOrigin(player)
			if not origin or (origin.Position - eye).Magnitude > SHOW_DISTANCE then
				for id, block in area.Blocks do
					block.Model:Destroy()
					area.Blocks[id] = nil
				end
				continue
			end
			if due then
				sync(player, area, origin)
			end
			for _, block in area.Blocks do
				move(block, origin, now)
			end
		end
	end)
end

return BlockView
