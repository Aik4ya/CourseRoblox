--!strict
-- Créatures des enclos (IMP-051), construites et déplacées chez chaque client d'après l'attribut Pen des
-- joueurs : aucun modèle ni mouvement répliqué. Chaque créature marche vers un point au hasard, fait une
-- pause, et recommence. Les points sont tirés à l'intérieur de la clôture : elle ne peut pas en sortir.
-- Les plus proches sont animées (CreatureAnimator, IMP-121) et avancent à chaque image ; les autres sautillent d'un bloc.
-- Créature sortie d'un bloc scellé (BlockView, IMP-183) : elle bondit du bloc jusque dans l'enclos.
-- Enclos lointain ou joueur en course : créatures immobiles ; très loin : retirées.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local BagView = require(script.Parent.BagView)
local BlockView = require(script.Parent.BlockView)
local CreatureAnimator = require(script.Parent.CreatureAnimator)
local CreatureModel = require(script.Parent.CreatureModel)
local CreatureTemplates = require(script.Parent.CreatureTemplates)
local MapConfig = require(ReplicatedStorage.Shared.MapConfig)

local PenView = {}

local SHOW_DISTANCE = 420 -- studs entre la caméra et le centre de l'enclos
local MOVE_DISTANCE = 220
local LABEL_DISTANCE = 45
local DETAIL_DISTANCE = 12 -- studs : la créature la plus proche du joueur montre rareté, taille et revenu (IMP-082)
local WALK_SPEED = 3 -- studs/s
local FLOOR_Y = 0.5 -- dessus du damier, au-dessus de l'origine du terrain
local MOVE_INTERVAL = 1 / 20
local TURN_SPEED = 7 -- rad/s
local LEAP_TIME, LEAP_ARC, LEAP_RANGE = 0.7, 6, { 4, 16 } -- s, studs, studs autour du joueur
local HOP_HEIGHT, HOP_RATE = 0.35, 9 -- studs, rad/s : créature non animée en marche
-- Les Célestes volent au-dessus de l'enclos, pour qu'on les repère de loin (décision du propriétaire du 2026-12-12).
local SKY_LIFT, SKY_BOB = 0.45, 0.6 -- part de la hauteur de la créature, studs

local LEAVE_EARLY = 1 / 20 -- s : un passage de sync au plus tôt, pour partir de la pile encore en place

type Leap = { Start: number, From: Vector3, Scale: number, Shrink: number }
type Walker = { Leap: Leap?, Key: string, Model: Model, Actor: CreatureAnimator.Actor, Hop: number, Lift: number, Label: BillboardGui?, Margin: number, X: number, Z: number, TX: number, TZ: number, Wait: number, Yaw: number }
type Pen = { Walkers: { [string]: Walker }, Leaves: { [string]: BagView.Leave }, Dirty: boolean, Origin: CFrame? } -- Origin : seulement quand ses créatures bougent

local pens: { [Player]: Pen } = {}
local rng = Random.new()
local half = MapConfig.Plot.Size / 2 - MapConfig.Plot.BorderWidth

local function floorOf(player: Player): BasePart?
	local index = player:GetAttribute("PlotIndex")
	local map = workspace:FindFirstChild("Map")
	local plots = map and map:FindFirstChild("Plots")
	local plot = plots and index and plots:FindFirstChild(`Plot{index}`)
	local floor = plot and plot:FindFirstChild("Floor")
	return if floor and floor:IsA("BasePart") then floor else nil
end

local function clear(pen: Pen)
	for id, w in pen.Walkers do
		w.Model:Destroy()
		pen.Walkers[id] = nil
	end
	pen.Dirty = true
end

local function place(w: Walker, origin: CFrame)
	local hop = if w.Actor.Active then 0 else math.abs(math.sin(w.Hop)) * HOP_HEIGHT
	local lift = if w.Lift > 0 then w.Lift + math.sin(os.clock() * 1.3 + w.X) * SKY_BOB else 0
	w.Model:PivotTo(origin * CFrame.new(w.X, FLOOR_Y + hop + lift, w.Z) * CFrame.Angles(0, w.Yaw, 0))
end

-- Du sac à l'enclos, en reprenant sa vraie taille, avec une pirouette.
local function fly(w: Walker, leap: Leap, origin: CFrame)
	local u = math.clamp((os.clock() - leap.Start) / LEAP_TIME, 0, 1)
	w.Model:ScaleTo(leap.Scale * math.lerp(leap.Shrink, 1, u))
	if u >= 1 then
		w.Leap, w.Actor.Held = nil, false
		w.Wait = rng:NextNumber(0.5, 2)
		place(w, origin)
		return
	end
	local goal = origin * Vector3.new(w.X, FLOOR_Y + w.Lift, w.Z)
	local at = leap.From:Lerp(goal, u) + Vector3.yAxis * LEAP_ARC * 4 * u * (1 - u)
	w.Model:PivotTo(CFrame.new(at) * origin.Rotation * CFrame.Angles(0, w.Yaw, 0) * CFrame.Angles(-2 * math.pi * u * u * (3 - 2 * u), 0, 0))
end

local function sync(player: Player, pen: Pen, origin: CFrame, container: Instance)
	pen.Dirty = false
	local seen: { [string]: boolean } = {}
	local text = player:GetAttribute("Pen")
	for id, key in string.gmatch(if type(text) == "string" then text else "", "(%d+)=([%w:%.]+)") do
		local c = CreatureConfig.decodeBag(key)[1]
		if not c then
			continue
		end
		seen[id] = true
		if not CreatureTemplates.isSettled(c.Species) then
			pen.Dirty = true -- fusion en cours à l'arrivée : un enclos plein en blocs serait trop lourd
		elseif not pen.Walkers[id] then
			local leave = pen.Leaves[id] or (if player == Players.LocalPlayer then BlockView.takeOff(id) else nil)
			if leave and os.clock() < leave.At - LEAVE_EARLY then
				pen.Leaves[id] = leave
				pen.Dirty = true -- elle se montre encore
				continue
			end
			pen.Leaves[id] = nil
			local height = CreatureModel.heightOf(c.Species, c.Size)
			local model = CreatureModel.new(c.Species, height, c.Variant)
			local label = CreatureModel.label(model, c, height, LABEL_DISTANCE, true)
			local _, size = model:GetBoundingBox()
			local margin = Vector2.new(size.X, size.Z).Magnitude / 2 + 0.5
			local limit = half - margin
			local x, z = rng:NextNumber(-limit, limit), rng:NextNumber(-limit, limit)
			local leap: Leap? = nil
			if leave and leave.Seat:IsDescendantOf(workspace) then
				local from = leave.Seat.Position
				local at = origin:PointToObjectSpace(from)
				-- Autour du joueur, jamais sur lui, en restant du côté du centre de l'enclos.
				local toward = math.atan2(-at.X, -at.Z) + rng:NextNumber(-1.3, 1.3)
				local reach = margin + rng:NextNumber(LEAP_RANGE[1], LEAP_RANGE[2])
				x = math.clamp(at.X + math.sin(toward) * reach, -limit, limit)
				z = math.clamp(at.Z + math.cos(toward) * reach, -limit, limit)
				leap = { Start = os.clock(), From = from, Scale = model:GetScale(), Shrink = leave.Height / height }
			end
			local actor = CreatureAnimator.add(model, c.Species, height)
			actor.Held = leap ~= nil
			local lift = if CreatureConfig.Species[c.Species].Rarity == "Celestial" then height * SKY_LIFT else 0
			local w: Walker = { Leap = leap, Key = key, Model = model, Actor = actor, Hop = 0, Lift = lift, Label = label, Margin = margin, X = x, Z = z, TX = x, TZ = z, Wait = rng:NextNumber(0, 4), Yaw = rng:NextNumber(0, math.pi * 2) }
			if leap then
				fly(w, leap, origin)
			else
				place(w, origin)
			end
			model.Parent = container
			pen.Walkers[id] = w
		end
	end
	for id, w in pen.Walkers do
		if not seen[id] then
			w.Model:Destroy()
			pen.Walkers[id] = nil
		end
	end
end

local function walk(w: Walker, dt: number, origin: CFrame)
	if w.Leap then
		return
	elseif w.Wait > 0 or w.Actor.Busy then
		w.Wait -= dt
		w.Actor.Walking = false
		if w.Lift > 0 and not w.Actor.Busy then
			place(w, origin) -- en vol, elle flotte même à l'arrêt
		end
		return
	end
	local dx, dz = w.TX - w.X, w.TZ - w.Z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance < 0.2 then
		local limit = half - w.Margin
		w.TX, w.TZ = rng:NextNumber(-limit, limit), rng:NextNumber(-limit, limit)
		w.Wait = rng:NextNumber(1, 5)
		w.Hop = 0
		place(w, origin)
		return
	end
	local step = math.min(distance, WALK_SPEED * dt)
	w.X += dx / distance * step
	w.Z += dz / distance * step
	w.Hop += HOP_RATE * dt
	w.Actor.Walking = true
	local turn = (math.atan2(-dx, -dz) - w.Yaw + math.pi) % (2 * math.pi) - math.pi
	w.Yaw += math.clamp(turn, -TURN_SPEED * dt, TURN_SPEED * dt)
	place(w, origin)
end

function PenView.start()
	local container = Instance.new("Folder")
	container.Name = "PenCreatures"
	container.Parent = workspace

	local function watch(player: Player)
		local pen: Pen = { Walkers = {}, Leaves = {}, Dirty = true }
		pens[player] = pen
		for _, name in { "Pen", "PlotIndex" } do
			player:GetAttributeChangedSignal(name):Connect(function()
				pen.Dirty = true
			end)
		end
	end
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player: Player)
		local pen = pens[player]
		if pen then
			clear(pen)
			pens[player] = nil
		end
	end)

	-- Une seule étiquette détaillée à la fois : sinon, dans un enclos plein, elles se recouvrent toutes.
	local detailed: Walker? = nil
	local function showNearest()
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local best: Walker?, bestDistance = nil, DETAIL_DISTANCE
		if root then
			for _, pen in pens do
				for _, w in pen.Walkers do
					local d = (w.Model:GetPivot().Position - root.Position).Magnitude
					if d < bestDistance then
						best, bestDistance = w, d
					end
				end
			end
		end
		if best ~= detailed then
			if detailed and detailed.Model.Parent then
				CreatureModel.showDetail(detailed.Label, false)
			end
			detailed = best
			if best then
				CreatureModel.showDetail(best.Label, true)
			end
		end
	end

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		for player, pen in pens do
			for _, w in pen.Walkers do
				local floor = w.Leap and floorOf(player)
				if w.Leap and floor then
					fly(w, w.Leap, floor.CFrame * CFrame.new(0, -floor.Size.Y / 2, 0))
				end
			end
			if pen.Origin then
				for _, w in pen.Walkers do
					if w.Actor.Active then
						walk(w, dt, pen.Origin)
					end
				end
			end
		end
		if elapsed < MOVE_INTERVAL then
			return
		end
		local step = elapsed
		elapsed = 0
		local eye = workspace.CurrentCamera.CFrame.Position
		local idle = Players.LocalPlayer:GetAttribute("RunState") ~= "Running"
		for player, pen in pens do
			pen.Origin = nil
			local floor = floorOf(player)
			local distance = if floor then (floor.Position - eye).Magnitude else math.huge
			if not floor or distance > SHOW_DISTANCE then
				if next(pen.Walkers) then
					clear(pen)
				end
				continue
			end
			local origin = floor.CFrame * CFrame.new(0, -floor.Size.Y / 2, 0)
			if pen.Dirty then
				sync(player, pen, origin, container)
			end
			if idle and distance < MOVE_DISTANCE then
				pen.Origin = origin
				for _, w in pen.Walkers do
					if not w.Actor.Active then
						walk(w, step, origin)
					end
				end
			end
		end
		showNearest()
	end)
end

return PenView
