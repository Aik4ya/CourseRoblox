--!strict
-- Apparence des variantes (IMP-170, décisions du propriétaire du 2026-12-10). Toutes les créatures peuvent avoir toutes
-- les variantes, construites depuis leur modèle : aucun modèle 3D de plus.
--   * Couleurs : la palette du corps passe en nuances de la teinte de la variante (luminosité gardée : les yeux et
--     les détails restent lisibles). Les blocs lumineux (lueur) gardent leur couleur. La palette teintée sert au modèle
--     fusionné (CreatureTemplates) et au maillage animé (CreatureMesh) : même rendu de loin et de près.
--   * Matériau du corps, puis effets permanents des variantes prestigieuses (visibles même immobile) : lumière,
--     particules à faible débit, reflet arc-en-ciel (un Highlight dont la couleur tourne, une seule boucle pour tous).
-- Les variantes sont rares : leurs modèles teintés sont construits à la première apparition seulement.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local CreatureProps = require(ReplicatedStorage.Shared.Creatures.CreatureProps)
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)

local CreatureVariants = {}

type Look = {
	Tint: Color3?, -- teinte de la palette du corps (nil : couleurs d'origine)
	Material: Enum.Material?,
	Reflectance: number?,
	Light: Color3?, -- PointLight
	Sparkle: Color3?, -- étincelles
	Smoke: Color3?, -- aura de fumée
	Rainbow: boolean?,
}

local LOOKS: { [string]: Look } = {
	Silver = { Tint = Color3.fromRGB(215, 225, 235), Material = Enum.Material.Foil },
	Gold = { Tint = Color3.fromRGB(255, 195, 45), Material = Enum.Material.Foil },
	Ruby = { Tint = Color3.fromRGB(230, 35, 65), Reflectance = 0.15 },
	Diamond = { Tint = Color3.fromRGB(170, 235, 255), Material = Enum.Material.Glass, Sparkle = Color3.fromRGB(220, 250, 255) },
	Neon = { Material = Enum.Material.Neon, Light = Color3.fromRGB(60, 255, 140) },
	Shadow = { Tint = Color3.fromRGB(70, 40, 100), Smoke = Color3.fromRGB(25, 10, 40), Light = Color3.fromRGB(150, 90, 210) },
	Rainbow = { Tint = Color3.fromRGB(255, 255, 255), Sparkle = Color3.fromRGB(255, 255, 255), Rainbow = true },
}

-- Variante qui change l'apparence (nil : Normal ou inconnue).
function CreatureVariants.look(variant: string?): Look?
	return if variant then LOOKS[variant] else nil
end

-- Nuance de `tint` à la luminosité de `color`.
local function shade(color: Color3, tint: Color3): Color3
	local l = 0.299 * color.R + 0.587 * color.G + 0.114 * color.B
	local k = 0.25 + 0.95 * l
	return Color3.new(math.min(1, tint.R * k), math.min(1, tint.G * k), math.min(1, tint.B * k))
end

local dataCache: { [string]: VoxelModel.VoxelData } = {}

-- Données voxel de l'espèce, palette du corps teinte pour la variante (copie mise en cache ; Normal : l'original).
function CreatureVariants.data(species: string, variant: string?): VoxelModel.VoxelData
	local original = (CreatureProps :: { [string]: VoxelModel.VoxelData })[species]
	local look = CreatureVariants.look(variant)
	if not look or not look.Tint then
		return original
	end
	local key = `{species}:{variant}`
	local cached = dataCache[key]
	if cached then
		return cached
	end
	local glow: { [number]: boolean } = {}
	for _, i in original.Glow do
		glow[i] = true
	end
	local palette = {}
	for i, color in original.Palette do
		palette[i] = if glow[i] then color else shade(color, look.Tint)
	end
	local copy = table.clone(original)
	copy.Palette = palette
	dataCache[key] = copy
	return copy
end

-- Matériau d'une pièce du corps (modèle fusionné ou maillage animé). La lueur n'est pas touchée. `block` : bloc d'une
-- créature construite en blocs (fusion pas encore prête) : tout sauf les blocs lumineux.
function CreatureVariants.paintPart(part: BasePart, variant: string?, block: boolean?)
	local look = CreatureVariants.look(variant)
	if not look or (if block then part.Material == Enum.Material.Neon else part.Name ~= "Body") then
		return
	end
	if look.Material then
		part.Material = look.Material
	end
	if look.Reflectance then
		part.Reflectance = look.Reflectance
	end
end

local rainbows: { Highlight } = {}

local function emitter(color: Color3, kind: string, size: Vector3): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = `Variant{kind}`
	e.Color = ColorSequence.new(color)
	e.LightEmission = if kind == "Smoke" then 0 else 1
	if kind == "Smoke" then
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Rate = 6
		e.Lifetime = NumberRange.new(1.2, 2)
		e.Speed = NumberRange.new(0.5, 1.5)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size.Y * 0.25), NumberSequenceKeypoint.new(1, size.Y * 0.45) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	else
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Rate = 4
		e.Lifetime = NumberRange.new(0.6, 1)
		e.Speed = NumberRange.new(0, 0.5)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size.Y * 0.12), NumberSequenceKeypoint.new(1, 0) })
	end
	return e
end

-- Habille un modèle de créature (corps déjà teint) : matériau, lumière, particules, reflet arc-en-ciel. Le modèle garde
-- sa variante en attribut (CreatureAnimator en a besoin pour le maillage animé).
function CreatureVariants.apply(model: Model, variant: string?, height: number)
	local look = CreatureVariants.look(variant)
	if not look then
		return
	end
	model:SetAttribute("Variant", variant)
	local fused = model:FindFirstChild("Body") ~= nil
	for _, part in (if fused then model:GetChildren() else model:GetDescendants()) do
		if part:IsA("BasePart") then
			CreatureVariants.paintPart(part, variant, not fused)
		end
	end
	local body = model:FindFirstChild("Body") or model:FindFirstChildWhichIsA("BasePart", true)
	if not body or not body:IsA("BasePart") then
		return
	end
	-- Au milieu de la créature (la position d'une pièce fusionnée est celle de son premier bloc : on part du pivot).
	local size = Vector3.one * height
	local holder = Instance.new("Attachment")
	holder.Name = "VariantEffects"
	holder.Parent = body
	holder.WorldPosition = (model:GetPivot() * CFrame.new(0, height / 2, 0)).Position
	if look.Light then
		local light = Instance.new("PointLight")
		light.Color = look.Light
		light.Brightness = 1.5
		light.Range = math.max(6, size.Y * 1.5)
		light.Shadows = false
		light.Parent = holder
	end
	for _, kind in { "Sparkle", "Smoke" } do
		local color = (look :: any)[kind] :: Color3?
		if color then
			local e = emitter(color, kind, size)
			e.Parent = holder
			-- Depuis le centre de la créature, dans toutes les directions : un nuage autour d'elle.
			e.SpreadAngle = Vector2.new(180, 180)
			e.Speed = NumberRange.new(size.Y * 0.15, size.Y * 0.35)
		end
	end
	if look.Rainbow then
		local highlight = model:FindFirstChildWhichIsA("Highlight") or Instance.new("Highlight")
		highlight.FillTransparency = 0.35
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Adornee = model
		highlight.Parent = model
		table.insert(rainbows, highlight)
	end
end

RunService.Heartbeat:Connect(function()
	if #rainbows == 0 then
		return
	end
	local color = Color3.fromHSV((os.clock() * 0.25) % 1, 0.75, 1)
	for i = #rainbows, 1, -1 do
		local h = rainbows[i]
		if h.Parent then
			h.FillColor = color
		else
			rainbows[i] = rainbows[#rainbows]
			rainbows[#rainbows] = nil
		end
	end
end)

return CreatureVariants
