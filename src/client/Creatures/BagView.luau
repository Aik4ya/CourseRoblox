--!strict
-- Sac magique et pile de créatures portés par les coureurs (IMP-050), construits chez chaque client d'après
-- l'attribut RunBag publié par le serveur : rien d'autre n'est répliqué.
--
-- La pile est entièrement reconstruite à chaque changement, dans l'ordre des captures (la plus ancienne en
-- bas). Chaque créature est posée sur le dos de la précédente, en s'y enfonçant un peu (IMP-136). Les pièces sont soudées au personnage,
-- sans masse ni collision : elles suivent tous ses mouvements. En course, au-delà de MAX_HEIGHT, les créatures rétrécissent ;
-- elles se rangent en plusieurs piles côte à côte, sur la largeur du sac, dès qu'elles y sont plus grandes (arrange).
-- Chaque créature est portée par son siège, une pièce invisible soudée au pivot du sac : la pile rebondit, penche et
-- s'étire avec les mouvements du coureur (sway, IMP-135). Celles du joueur local ont aussi leurs os (CreatureAnimator.ride).
-- Dépôt à l'enclos (IMP-136) : les créatures quittent la pile une par une, du haut vers le bas ; PenView les fait bondir (takeOff).
-- Pendant la course, les accessoires de dos (ailes, capes) sont masqués : ils traverseraient la pile.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local CreatureAnimator = require(script.Parent.CreatureAnimator)
local CreatureModel = require(script.Parent.CreatureModel)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)

local BagView = {}

local BACK = 1.35 -- studs derrière le centre du personnage
local BAG_SIZE = Vector3.new(1.7, 1.8, 1)
local BAG_Y = 0.2
local CARRIED_HEIGHT = 2 -- taille Normale sur le sac (modèle réduit)
local CARRIED_RARITY: { [string]: number } = { Epic = 1.35, Legendary = 1.25 } -- plus imposantes, sans masquer la voie (le Colosse est large)
local MAX_COLUMNS = 6
local HEAVY = 20 -- places occupées à partir desquelles le coureur est penché au maximum
local MAX_HEIGHT = 5 -- studs : la pile entière reste sous le texte du haut de l'écran

local RANGE = 150 -- studs depuis la caméra : au-delà, la pile reste droite
local STIFF, DAMP = 90, 9 -- ressort de la pile
local PUSH = Vector3.new(0.04, 0.02, 0.03) -- effet d'un changement de vitesse (côté, saut, avant)
local LIMIT = 0.2 -- rad, et part d'étirement : la pile ne doit pas masquer la voie
local STRETCH = 0.04 -- étirement vers le haut : sans vide visible entre deux créatures
local SINK = 0.06 -- part de sa hauteur enfoncée dans la créature du dessous
local FLEX = 6 -- studs : au-delà, une très haute pile (hub) se balance à peine plus
local LEAVE_GAP, LEAVE_TIME = 0.22, 3 -- s entre deux départs vers l'enclos, durée totale au plus
local HOP = 0.04 -- rebond par étage, en part de la hauteur de la créature
local CADENCE = 18 -- rad/s à 30 studs/s

type Seat = { Part: BasePart, Weld: Weld, Rest: CFrame, Level: number, Height: number, Phase: number }
export type Leave = { Key: string, At: number, Seat: BasePart, Model: Model, Height: number, Taken: boolean }
type Rider = { Key: string, Model: Model, Seat: BasePart, Species: string, Height: number }
type Pile = {
	Holder: Model?,
	Root: BasePart?,
	Seats: { Seat },
	Riders: { Rider },
	Top: CFrame, -- place de la prochaine créature, par rapport à la racine
	Count: number,
	Hub: boolean, -- créatures portées au hub
	Leaving: { Leave }, -- dépôt en cours, la prochaine à partir en dernier
	Hidden: { BasePart }, -- dernière créature capturée, encore en train de bondir vers le sac
	Last: Vector3?,
	Velocity: Vector3,
	Bend: Vector3, -- côté, étirement, avant-arrière
	Rate: Vector3,
	Clock: number,
}

local piles: { [Player]: Pile } = {}
local arrival = 0 -- heure (os.clock) où la créature en plein bond arrive sur le sac

local bagColor = Color3.fromRGB(125, 70, 190)
local flapColor = Color3.fromRGB(255, 200, 60)

local function carriedHeight(c: CreatureConfig.Carried): number
	return CARRIED_HEIGHT * CreatureConfig.Sizes[c.Size].Scale * (CARRIED_RARITY[CreatureConfig.Species[c.Species].Rarity] or 1)
end

-- Nombre de piles et réduction commune qui laissent les créatures les plus grandes possible.
-- Rangement par lignes : la créature i va dans la pile (i - 1) % piles, les plus anciennes en bas.
local function arrange(sizes: { Vector2 }, crown: number): (number, number)
	local widest = 0.01
	for _, size in sizes do
		widest = math.max(widest, size.X)
	end
	local bestColumns, bestShrink = 1, 0
	for columns = 1, math.clamp(#sizes, 1, MAX_COLUMNS) do
		local heights = table.create(columns, crown)
		for i, size in sizes do
			heights[(i - 1) % columns + 1] += size.Y
		end
		local shrink = math.min(1, MAX_HEIGHT / math.max(0.01, table.unpack(heights)))
		if columns > 1 then
			shrink = math.min(shrink, BAG_SIZE.X / columns / widest)
		end
		if shrink > bestShrink + 1e-3 then
			bestColumns, bestShrink = columns, shrink
		end
	end
	return bestColumns, bestShrink
end

-- Accessoire attaché au dos ou au bas du dos.
local function isBack(accessory: Accessory): boolean
	local handle = accessory:FindFirstChild("Handle")
	local attachment = handle and handle:FindFirstChildOfClass("Attachment")
	return attachment ~= nil and string.find(attachment.Name, "Back") ~= nil
end

-- Transparence locale au client, remise à la fin de la course.
local function setBackHidden(character: Model, hidden: boolean)
	for _, accessory in character:GetChildren() do
		if accessory:IsA("Accessory") and isBack(accessory) then
			for _, p in accessory:GetDescendants() do
				if p:IsA("BasePart") then
					if hidden and p:GetAttribute("BagHidden") == nil then
						p:SetAttribute("BagHidden", p.Transparency)
						p.Transparency = 1
					elseif not hidden and p:GetAttribute("BagHidden") ~= nil then
						p.Transparency = p:GetAttribute("BagHidden") :: number
						p:SetAttribute("BagHidden", nil)
					end
				end
			end
		end
	end
end

local attach = CreatureAnimator.weld

local function refresh(player: Player)
	local pile = piles[player]
	if not pile then
		return
	end
	local state = player:GetAttribute("RunState")
	local running = state == "Running" or state == "Preparing"
	if pile.Hub and not running and #pile.Riders > 0 and pile.Holder and pile.Holder.Parent and (player:GetAttribute("HubBag") or "") == "" then
		if #pile.Leaving == 0 then
			local gap = math.min(LEAVE_GAP, LEAVE_TIME / #pile.Riders)
			for i, r in pile.Riders do
				pile.Leaving[i] = { Key = r.Key, At = os.clock() + 0.15 + (#pile.Riders - i) * gap, Seat = r.Seat, Model = r.Model, Height = r.Height, Taken = false }
			end
		end
		return
	end
	local before = pile.Count
	pile.Holder, pile.Root, pile.Count = nil, nil, 0
	pile.Seats, pile.Riders, pile.Hidden, pile.Leaving = {}, {}, {}, {}
	pile.Hub = not running
	local character = player.Character
	if not character then
		return
	end
	local old = character:FindFirstChild("MagicBag")
	if old then
		old:Destroy()
	end
	-- Au hub : créatures sécurisées, portées jusqu'à l'enclos (IMP-056).
	local bag = CreatureConfig.decodeBag(player:GetAttribute(if running then "RunBag" else "HubBag"))
	local active = running or #bag > 0
	setBackHidden(character, active)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not active or not root or not root:IsA("BasePart") then
		return
	end
	local holder = Instance.new("Model")
	holder.Name = "MagicBag"
	holder:SetAttribute("Load", math.min(1, CreatureConfig.usedSlots(bag) / HEAVY))
	-- `pivot` : RunnerPose lui fait suivre le buste en course (IMP-120).
	local pivot = Instance.new("Part")
	pivot.Name = "Pivot"
	pivot.Size, pivot.Transparency = Vector3.one * 0.1, 1
	attach(pivot, root, CFrame.identity, holder)
	for _, piece in { { BAG_SIZE, BAG_Y, bagColor }, { Vector3.new(BAG_SIZE.X + 0.1, 0.35, BAG_SIZE.Z + 0.1), BAG_Y + BAG_SIZE.Y / 2, flapColor } } do
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material, p.CastShadow = piece[1] :: any, piece[3] :: any, Enum.Material.SmoothPlastic, false
		attach(p, pivot, CFrame.new(0, piece[2] :: any, BACK), holder)
	end
	local sizes: { Vector2 } = {}
	local crown = 0 -- ce qui dépasse au-dessus du dos de la dernière
	for i, c in bag do
		local e = CreatureModel.extents(c.Species)
		sizes[i] = Vector2.new(e.Width, e.Back - e.Bottom - SINK) * carriedHeight(c)
		crown = math.max(crown, (1 - e.Back + SINK) * carriedHeight(c))
	end
	local columns, shrink = 1, 1 -- au hub : une seule pile, jamais réduite, aussi haute que le butin (IMP-058)
	if running then
		columns, shrink = arrange(sizes, crown)
	end
	local tops = table.create(columns, BAG_Y + BAG_SIZE.Y / 2 + 0.2)
	for i, c in bag do
		local height = carriedHeight(c) * shrink
		local model = CreatureModel.new(c.Species, height)
		-- Dos tourné au coureur : la face est visible depuis la caméra.
		local column = (i - 1) % columns + 1
		local x = (column - (columns + 1) / 2) * BAG_SIZE.X / columns
		local base = CFrame.new(x, tops[column] - CreatureModel.extents(c.Species).Bottom * height, BACK) * CFrame.Angles(0, math.pi, 0)
		tops[column] += sizes[i].Y * shrink
		local seat = Instance.new("Part")
		seat.Name = "Seat"
		seat.Size, seat.Transparency = Vector3.one * 0.1, 1
		attach(seat, pivot, base, holder)
		table.insert(pile.Seats, { Part = seat, Weld = seat:FindFirstChildOfClass("Weld") :: Weld, Rest = base, Level = math.min(6, (i - 1) // columns + 1), Height = height, Phase = i * 1.7 })
		local leaping = i == #bag and #bag > before and player == Players.LocalPlayer and os.clock() < arrival
		local group = Instance.new("Model")
		group.Name = `{i}_{c.Species}_{c.Size}`
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				attach(p, seat, p.CFrame, group)
				if leaping then
					p.Transparency = 1
					table.insert(pile.Hidden, p)
				end
			end
		end
		group.Parent = holder
		if not leaping then
			table.insert(pile.Riders, { Key = `{c.Species}:{c.Size}`, Model = group, Seat = seat, Species = c.Species, Height = height })
		end
		model:Destroy()
	end
	holder.Parent = character
	pile.Holder, pile.Root, pile.Count = holder, root, #bag
	pile.Top = CFrame.new(0, math.min(table.unpack(tops)), BACK)
	if player == Players.LocalPlayer then
		CreatureAnimator.ride(pile.Riders)
	end
end

-- Ressort commun à la pile, poussé par les changements de vitesse du coureur. Affichage seulement.
local function sway(pile: Pile, root: BasePart, dt: number, calm: number)
	local position = root.Position
	local moved = (position - (pile.Last or position)) / dt
	pile.Last = position
	if moved.Magnitude > 300 then
		moved = pile.Velocity -- téléportation
	end
	local velocity = pile.Velocity:Lerp(moved, math.min(1, 18 * dt))
	local change = root.CFrame:VectorToObjectSpace(velocity - pile.Velocity)
	pile.Velocity = velocity
	pile.Rate += (-pile.Bend * STIFF - pile.Rate * DAMP) * dt - change * PUSH
	local bend = pile.Bend + pile.Rate * dt
	pile.Bend = Vector3.new(math.clamp(bend.X, -LIMIT, LIMIT), math.clamp(bend.Y, -LIMIT / 2, STRETCH), math.clamp(bend.Z, -LIMIT, LIMIT))
	local pace = math.min(1.4, (velocity * Vector3.new(1, 0, 1)).Magnitude / 30)
	pile.Clock += dt * CADENCE * pace
	local x, y, z = pile.Bend.X * calm, pile.Bend.Y * calm, pile.Bend.Z * calm
	local now = os.clock()
	for _, seat in pile.Seats do
		local rest = seat.Rest
		local up = rest.Y - BAG_Y - BAG_SIZE.Y / 2
		up = math.min(up, FLEX + (up - FLEX) * 0.1)
		local hop = HOP * calm * math.min(1, pace) * seat.Level * seat.Height * (0.5 + 0.5 * math.sin(pile.Clock - seat.Level * 0.25))
		local wiggle = 0.05 * calm * math.sin(now * 2.2 + seat.Phase)
		seat.Weld.C0 = CFrame.new(x * up, hop + y * up, z * up) * CFrame.new(rest.Position) * CFrame.Angles(z, 0, wiggle - x) * rest.Rotation
	end
end

local function step(dt: number)
	local eye = workspace.CurrentCamera.CFrame.Position
	local calm = if UI.motion() then 1 else 0.25
	dt = math.clamp(dt, 1e-3, 1 / 30)
	for player, pile in piles do
		local root = pile.Root
		if not root or #pile.Seats == 0 or not root.Parent or (root.Position - eye).Magnitude > RANGE then
			pile.Last = nil
			continue
		end
		if #pile.Hidden > 0 and os.clock() >= arrival then
			pile.Rate -= Vector3.yAxis * 1.5 -- la pile encaisse la créature qui se pose
			refresh(player)
		end
		sway(pile, root, dt, calm)
		local leave = pile.Leaving[#pile.Leaving]
		while leave and os.clock() >= leave.At do
			leave.Model:Destroy()
			table.remove(pile.Leaving)
			leave = pile.Leaving[#pile.Leaving]
			if not leave then
				pile.Hub = false -- sac vide
				refresh(player)
			end
		end
	end
end

-- Créature de l'enclos qui vient du sac de `player` : son départ, ou nil si elle n'y était pas.
function BagView.takeOff(player: Player, key: string): Leave?
	local pile = piles[player]
	for i = if pile then #pile.Leaving else 0, 1, -1 do
		local leave = pile.Leaving[i]
		if leave.Key == key and not leave.Taken then
			leave.Taken = true
			return leave
		end
	end
	return nil
end

-- Le joueur local vient de toucher une créature, qui se posera sur le sac à l'heure `at` (os.clock). Renvoie sa hauteur une fois portée.
function BagView.expect(c: CreatureConfig.Carried, at: number): number
	arrival = at
	return carriedHeight(c)
end

-- Où elle doit se poser.
function BagView.landing(): CFrame?
	local pile = piles[Players.LocalPlayer]
	local root = pile and pile.Root
	if not root then
		return nil
	end
	local seat = pile.Seats[#pile.Seats]
	return if #pile.Hidden > 0 and seat then seat.Part.CFrame else root.CFrame * pile.Top
end

local function watch(player: Player)
	piles[player] = { Seats = {}, Riders = {}, Hub = false, Leaving = {}, Hidden = {}, Top = CFrame.identity, Count = 0, Velocity = Vector3.zero, Bend = Vector3.zero, Rate = Vector3.zero, Clock = 0 }
	for _, name in { "RunState", "RunBag", "HubBag" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			refresh(player)
		end)
	end
	-- Réapparition au hub avec des créatures sur le dos.
	player.CharacterAdded:Connect(function(character: Model)
		character.ChildAdded:Connect(function(child: Instance)
			if child:IsA("Accessory") and child:WaitForChild("Handle", 5) and character:FindFirstChild("MagicBag") then
				setBackHidden(character, true)
			end
		end)
		if character:WaitForChild("HumanoidRootPart", 10) then
			refresh(player)
		end
	end)
	refresh(player)
end

function BagView.start()
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player: Player)
		piles[player] = nil
	end)
	RunService.PreSimulation:Connect(step)
end

return BagView
