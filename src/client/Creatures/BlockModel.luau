--!strict
-- Bloc scellé (IMP-183) : cube de la matière de sa zone, enchaîné. Fermé, il ne dit rien de la créature enfermée : même
-- taille et même aspect pour toutes (décision du propriétaire). Chaque coup ouvre un peu plus ses fissures, à la
-- couleur de la rareté (crack) ; à l'ouverture (charge), ses chaînes s'allument à celle de la variante.
-- Purement visuel, pièces ancrées, pivot au sol, au centre. Volontairement simple : c'est ici que se refait son apparence
-- (garder un cube de `height` studs de côté, et des pièces nommées « Chain » et « Crack »).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)

local BlockModel = {}

BlockModel.Height = 3.4 -- studs de côté, en course et sur le terrain

local rgb = Color3.fromRGB
-- Par zone : écorce, grès, lave, cendre, pierre, mousse, neige, glace, ruine, jungle.
local ZONES = { rgb(122, 82, 48), rgb(226, 190, 120), rgb(72, 46, 44), rgb(92, 86, 86), rgb(150, 132, 112), rgb(64, 116, 84), rgb(226, 238, 250), rgb(120, 190, 240), rgb(190, 160, 116), rgb(84, 124, 62) }
local STEEL, LOCK = rgb(108, 114, 128), rgb(230, 175, 50)
-- Fissures d'une face de 1 sur 1 : x, y, largeur, hauteur.
local CRACKS = { { 0.14, 0.15, 0.08, 0.42 }, { -0.2, -0.16, 0.26, 0.08 }, { 0.26, 0.32, 0.24, 0.08 }, { -0.3, -0.3, 0.08, 0.28 }, { -0.22, 0.25, 0.08, 0.34 }, { 0.26, -0.24, 0.26, 0.08 } }
-- Avant, arrière, droite, gauche, dessus : la face est du côté -Z.
local FACES = { CFrame.identity, CFrame.Angles(0, math.pi, 0), CFrame.Angles(0, math.pi / 2, 0), CFrame.Angles(0, -math.pi / 2, 0), CFrame.Angles(math.pi / 2, 0, 0) }
local TOP = #FACES
local LINKS = 3 -- maillons par côté

local function put(model: Model, name: string, size: Vector3, cframe: CFrame, color: Color3, neon: boolean?): Part
	return PartUtil.makeDecor({ Name = name, Size = size, CFrame = cframe, Color = color, Material = if neon then Enum.Material.Neon else nil }, model)
end

function BlockModel.color(species: string): Color3
	return ZONES[(CreatureConfig.Species[species].Zone - 1) % #ZONES + 1]
end

-- `light` : chaînes en bandes, pour la pile du sac (beaucoup de blocs).
function BlockModel.new(species: string, height: number, light: boolean?): Model
	local base = BlockModel.color(species)
	local model = Instance.new("Model")
	model.Name = "SealedBlock"
	model.WorldPivot = CFrame.identity
	local center = CFrame.new(0, height / 2, 0)
	put(model, "Block", Vector3.one * 0.94 * height, center, base)
	for _, y in { -0.43, 0.43 } do
		put(model, "Block", Vector3.new(1, 0.14, 1) * height, center * CFrame.new(0, y * height, 0), base:Lerp(Color3.new(), 0.25))
	end
	-- Chaînes : deux tours qui se croisent sur le dessus.
	local function chain(frame: CFrame)
		if light then
			put(model, "Chain", Vector3.new(0.16, 1.04, 0.06) * height, frame, STEEL)
			return
		end
		for i = 1, LINKS do
			local wide = i % 2 == 1 -- maillons à plat et de chant, en alternance
			local size = if wide then Vector3.new(0.2, 0.36, 0.06) else Vector3.new(0.08, 0.44, 0.12)
			put(model, "Chain", size * height, frame * CFrame.new(0, (i - (LINKS + 1) / 2) * 0.36 * height, 0), STEEL)
		end
	end
	for _, face in FACES do
		chain(center * face * CFrame.new(0, 0, -0.53 * height))
	end
	chain(center * FACES[TOP] * CFrame.new(0, 0, -0.55 * height) * CFrame.Angles(0, 0, math.pi / 2))
	put(model, "Chain", Vector3.new(0.3, 0.26, 0.12) * height, center * CFrame.new(0, -0.06 * height, -0.58 * height), LOCK) -- cadenas
	return model
end

-- Contour clair : en course, un bloc ne doit pas passer pour un obstacle.
function BlockModel.outline(model: Model)
	local highlight = Instance.new("Highlight")
	highlight.FillTransparency = 1
	highlight.OutlineColor = rgb(255, 244, 190)
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Adornee = model
	highlight.Parent = model
end

-- Fissures ouvertes à `open` (0 à 1), éclairées à `glow` (0 à 1) de la couleur de la rareté : noires à 0.
function BlockModel.crack(model: Model, c: CreatureConfig.Carried, open: number, glow: number, smooth: boolean?)
	local color = CreatureConfig.Rarities[CreatureConfig.Species[c.Species].Rarity].Color
	if not model:FindFirstChild("Crack") then
		local height = BlockModel.Height
		local center = model:GetPivot() * CFrame.new(0, height / 2, 0)
		for _, crack in CRACKS do
			for f, face in FACES do
				local p = put(model, "Crack", Vector3.new(crack[3], crack[4], 0.04) * height, center * face * CFrame.new(crack[1] * height, crack[2] * height, -(if f == TOP then 0.5 else 0.48) * height), color, true)
				p:SetAttribute("Full", p.Size)
				p.Size = Vector3.one * 0.04
			end
		end
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = color, 18, 0
		light.Parent = model:FindFirstChild("Crack")
	end
	for _, p in model:GetChildren() do
		local full = p:GetAttribute("Full")
		if p:IsA("BasePart") and full then
			local long, wide = 0.5 + 0.5 * open, 0.2 + 1.1 * open
			local x, y = if full.X > full.Y then long else wide, if full.X > full.Y then wide else long
			local size, tint = Vector3.new(full.X * x, full.Y * y, full.Z), Color3.new():Lerp(color, glow)
			if smooth then
				TweenService:Create(p, TweenInfo.new(0.12), { Size = size, Color = tint }):Play()
			else
				p.Size, p.Color = size, tint
			end
			local light = p:FindFirstChildOfClass("PointLight")
			if light then
				light.Brightness = 2.5 * glow
			end
		end
	end
end

-- Ouverture, `u` de 0 à 1 : les fissures finissent de s'ouvrir, puis les chaînes s'illuminent l'une après l'autre.
function BlockModel.charge(model: Model, c: CreatureConfig.Carried, u: number)
	BlockModel.crack(model, c, math.min(1, 0.65 + 0.7 * u), math.min(1, 0.75 + 0.5 * u))
	local chains = {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.Name == "Chain" then
			table.insert(chains, p)
		end
	end
	local variant = CreatureConfig.variant(c.Variant)
	local tint = if variant.Id == "Rainbow" then Color3.fromHSV(os.clock() % 1, 0.8, 1) else variant.Color
	for i, p in chains do
		if u >= 0.5 + 0.3 * i / #chains then
			p.Color, p.Material = tint, Enum.Material.Neon
		end
	end
end

local rng = Random.new()
local function throw(p: BasePart)
	p.Anchored = false
	p.AssemblyLinearVelocity = Vector3.new(rng:NextNumber(-22, 22), rng:NextNumber(18, 42), rng:NextNumber(-22, 22))
	p.AssemblyAngularVelocity = rng:NextUnitVector() * 12
	task.delay(0.9, p.Destroy, p)
end

-- Éclats projetés à `at`.
function BlockModel.burst(species: string, at: Vector3, count: number, parent: Instance)
	for _ = 1, count do
		throw(put(parent :: any, "Shard", Vector3.one * rng:NextNumber(0.4, 1), CFrame.new(at), BlockModel.color(species)))
	end
end

-- Le bloc éclate : ses chaînes se rompent.
function BlockModel.shatter(model: Model, species: string, parent: Instance)
	BlockModel.burst(species, model:GetPivot().Position + Vector3.yAxis * BlockModel.Height / 2, 14, parent)
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.Name == "Chain" then
			p.Parent = parent
			throw(p)
		end
	end
	model:Destroy()
end

return BlockModel
