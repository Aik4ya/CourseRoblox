--!strict
-- Sac magique et pile de créatures portés par les coureurs (IMP-050), construits chez chaque client d'après
-- l'attribut RunBag publié par le serveur : rien d'autre n'est répliqué.
--
-- La pile est entièrement reconstruite à chaque changement, dans l'ordre des captures (la plus ancienne en
-- bas). Chaque créature est posée sur le sommet réel de la précédente. Les pièces sont soudées au personnage,
-- sans masse ni collision : elles suivent tous ses mouvements. En course, au-delà de MAX_HEIGHT, les créatures rétrécissent ;
-- elles se rangent en plusieurs piles côte à côte, sur la largeur du sac, dès qu'elles y sont plus grandes (arrange).
-- Pendant la course, les accessoires de dos (ailes, capes) sont masqués : ils traverseraient la pile.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local CreatureModel = require(script.Parent.CreatureModel)

local BagView = {}

local BACK = 1.35 -- studs derrière le centre du personnage
local BAG_SIZE = Vector3.new(1.7, 1.8, 1)
local BAG_Y = 0.2
local CARRIED_HEIGHT = 2 -- taille Normale sur le sac (modèle réduit)
local CARRIED_RARITY: { [string]: number } = { Epic = 1.35, Legendary = 1.25 } -- plus imposantes, sans masquer la voie (le Colosse est large)
local MAX_COLUMNS = 6
local HEAVY = 20 -- places occupées à partir desquelles le coureur est penché au maximum
local MAX_HEIGHT = 5 -- studs : la pile entière reste sous le texte du haut de l'écran

local bagColor = Color3.fromRGB(125, 70, 190)
local flapColor = Color3.fromRGB(255, 200, 60)

local function carriedHeight(c: CreatureConfig.Carried): number
	return CARRIED_HEIGHT * CreatureConfig.Sizes[c.Size].Scale * (CARRIED_RARITY[CreatureConfig.Species[c.Species].Rarity] or 1)
end

-- Nombre de piles et réduction commune qui laissent les créatures les plus grandes possible.
-- Rangement par lignes : la créature i va dans la pile (i - 1) % piles, les plus anciennes en bas.
local function arrange(sizes: { Vector2 }): (number, number)
	local widest = 0.01
	for _, size in sizes do
		widest = math.max(widest, size.X)
	end
	local bestColumns, bestShrink = 1, 0
	for columns = 1, math.clamp(#sizes, 1, MAX_COLUMNS) do
		local heights = table.create(columns, 0)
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

-- `root` : le pivot du sac, que RunnerPose fait suivre le buste en course (IMP-120).
local function attach(part: BasePart, root: BasePart, offset: CFrame, parent: Instance)
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.Massless = true
	part.Anchored = false
	part.CFrame = root.CFrame * offset
	part.LocalTransparencyModifier = root.LocalTransparencyModifier -- autre coureur : déjà en transparence
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1 = root, part
	weld.C0 = offset
	weld.Parent = part
	part.Parent = parent
end

local function refresh(player: Player)
	local character = player.Character
	if not character then
		return
	end
	local old = character:FindFirstChild("MagicBag")
	if old then
		old:Destroy()
	end
	local state = player:GetAttribute("RunState")
	local running = state == "Running" or state == "Preparing"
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
	holder:SetAttribute("Load", if running then math.min(1, CreatureConfig.usedSlots(bag) / HEAVY) else 0)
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
	for i, c in bag do
		local e = CreatureModel.extents(c.Species)
		sizes[i] = Vector2.new(e.Width, 1 - e.Bottom) * carriedHeight(c)
	end
	local columns, shrink = 1, 1 -- au hub : une seule pile, jamais réduite, aussi haute que le butin (IMP-058)
	if running then
		columns, shrink = arrange(sizes)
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
		local group = Instance.new("Model")
		group.Name = `{i}_{c.Species}_{c.Size}`
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				attach(p, pivot, base * p.CFrame, group)
			end
		end
		group.Parent = holder
		model:Destroy()
	end
	holder.Parent = character
end

local function watch(player: Player)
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
end

return BagView
