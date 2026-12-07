--!strict
-- Sac magique et pile de créatures portés par les coureurs (IMP-050), construits chez chaque client d'après
-- l'attribut RunBag publié par le serveur : rien d'autre n'est répliqué.
--
-- La pile est entièrement reconstruite à chaque changement, dans l'ordre des captures (la plus ancienne en
-- bas). Chaque créature est posée sur le sommet réel de la précédente. Les pièces sont soudées au personnage,
-- sans masse ni collision : elles suivent tous ses mouvements. Au-delà de MAX_HEIGHT, toute la pile rétrécit.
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
local MAX_HEIGHT = 5 -- studs : la pile entière reste sous le texte du haut de l'écran

local bagColor = Color3.fromRGB(125, 70, 190)
local flapColor = Color3.fromRGB(255, 200, 60)

local function carriedHeight(c: CreatureConfig.Carried): number
	return CARRIED_HEIGHT * CreatureConfig.Sizes[c.Size].Scale * (CARRIED_RARITY[CreatureConfig.Species[c.Species].Rarity] or 1)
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
	local active = state == "Running" or state == "Preparing"
	setBackHidden(character, active)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not active or not root or not root:IsA("BasePart") then
		return
	end
	local holder = Instance.new("Model")
	holder.Name = "MagicBag"
	for _, piece in { { BAG_SIZE, BAG_Y, bagColor }, { Vector3.new(BAG_SIZE.X + 0.1, 0.35, BAG_SIZE.Z + 0.1), BAG_Y + BAG_SIZE.Y / 2, flapColor } } do
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material, p.CastShadow = piece[1] :: any, piece[3] :: any, Enum.Material.SmoothPlastic, false
		attach(p, root, CFrame.new(0, piece[2] :: any, BACK), holder)
	end
	local bag = CreatureConfig.decodeBag(player:GetAttribute("RunBag"))
	local total = 0
	for _, c in bag do
		total += carriedHeight(c)
	end
	local shrink = math.min(1, MAX_HEIGHT / math.max(total, 0.01))
	local top = BAG_Y + BAG_SIZE.Y / 2 + 0.2
	for i, c in bag do
		local model = CreatureModel.new(c.Species, carriedHeight(c) * shrink)
		-- Dos tourné au coureur : la face est visible depuis la caméra.
		local box, size = model:GetBoundingBox()
		local base = CFrame.new(0, top - (box.Y - size.Y / 2), BACK) * CFrame.Angles(0, math.pi, 0)
		top += size.Y
		local group = Instance.new("Model")
		group.Name = `{i}_{c.Species}_{c.Size}`
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				attach(p, root, base * p.CFrame, group)
			end
		end
		group.Parent = holder
		model:Destroy()
	end
	holder.Parent = character
end

local function watch(player: Player)
	for _, name in { "RunState", "RunBag" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			refresh(player)
		end)
	end
	refresh(player)
end

function BagView.start()
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerAdded:Connect(watch)
end

return BagView
