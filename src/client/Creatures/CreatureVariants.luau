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
	Brightness: number?, -- de la lumière
	Pulse: boolean?, -- la lumière bat
	Sparkle: Color3?, -- étincelles
	Sparkles: number?, -- étincelles par seconde
	Smoke: Color3?, -- aura de fumée
	Smokes: number?, -- bouffées par seconde
	Rainbow: boolean?, -- reflet, étincelles et lumière aux couleurs qui tournent
}

-- Les effets grandissent avec la rareté de la variante (IMP-172) : quelques reflets pour Silver, une aura complète
-- pour Rainbow.
local LOOKS: { [string]: Look } = {
	Silver = { Tint = Color3.fromRGB(215, 225, 235), Material = Enum.Material.Foil, Sparkle = Color3.fromRGB(240, 245, 255), Sparkles = 1.5 },
	Gold = {
		Tint = Color3.fromRGB(255, 195, 45), Material = Enum.Material.Foil,
		Sparkle = Color3.fromRGB(255, 225, 90), Sparkles = 3, Light = Color3.fromRGB(255, 200, 70), Brightness = 0.7,
	},
	Ruby = {
		Tint = Color3.fromRGB(230, 35, 65), Reflectance = 0.25,
		Sparkle = Color3.fromRGB(255, 80, 110), Sparkles = 5, Light = Color3.fromRGB(255, 50, 80), Brightness = 1.1,
	},
	Diamond = {
		Tint = Color3.fromRGB(170, 235, 255), Material = Enum.Material.Glass,
		Sparkle = Color3.fromRGB(220, 250, 255), Sparkles = 9, Light = Color3.fromRGB(170, 235, 255), Brightness = 1.5,
	},
	Neon = {
		Tint = Color3.fromRGB(40, 255, 130), Material = Enum.Material.Neon,
		Sparkle = Color3.fromRGB(120, 255, 170), Sparkles = 11, Light = Color3.fromRGB(60, 255, 140), Brightness = 2.5, Pulse = true,
	},
	Shadow = {
		Tint = Color3.fromRGB(70, 40, 100), Smoke = Color3.fromRGB(25, 10, 40), Smokes = 14,
		Sparkle = Color3.fromRGB(170, 90, 255), Sparkles = 6, Light = Color3.fromRGB(150, 90, 210), Brightness = 2.5, Pulse = true,
	},
	Rainbow = {
		Tint = Color3.fromRGB(255, 255, 255), Sparkle = Color3.fromRGB(255, 255, 255), Sparkles = 20,
		Light = Color3.fromRGB(255, 255, 255), Brightness = 3, Rainbow = true,
	},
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

-- Effets animés chaque image : reflets et étincelles arc-en-ciel, lumières qui battent ou changent de couleur.
local rainbows: { Instance } = {}
local pulses: { PointLight } = {}

local function emitter(color: Color3, kind: string, size: Vector3, rate: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = `Variant{kind}`
	e.Color = ColorSequence.new(color)
	e.LightEmission = if kind == "Smoke" then 0 else 1
	if kind == "Smoke" then
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Rate = rate
		e.Lifetime = NumberRange.new(1.2, 2)
		e.Speed = NumberRange.new(0.5, 1.5)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size.Y * 0.35), NumberSequenceKeypoint.new(1, size.Y * 0.7) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	else
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Rate = rate
		e.Lifetime = NumberRange.new(0.8, 1.3)
		e.Speed = NumberRange.new(0, 0.5)
		-- Plus la variante est rare, plus ses étincelles sont nombreuses et grandes. Sans éclairage : visibles en
		-- plein jour.
		local big = size.Y * (0.2 + 0.02 * rate)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, big), NumberSequenceKeypoint.new(1, 0) })
		e.LightEmission = 0.3
		e.LightInfluence = 0
		e.Brightness = 2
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
		light.Brightness = look.Brightness or 1
		light.Range = math.max(6, size.Y * (1 + 0.25 * (look.Brightness or 1)))
		light.Shadows = false
		light.Parent = holder
		light:SetAttribute("Base", light.Brightness)
		if look.Pulse then
			table.insert(pulses, light)
		end
		if look.Rainbow then
			table.insert(rainbows, light)
		end
	end
	-- Étincelles autour du corps (parties du centre, le corps les cacherait) : un point d'émission par côté et un
	-- au-dessus, chacun sur une part du débit.
	local around = {
		Vector3.new(0.6, 0, 0), Vector3.new(-0.6, 0, 0), Vector3.new(0, 0, 0.7), Vector3.new(0, 0, -0.7), Vector3.new(0, 0.55, 0),
	}
	for _, kind in { "Sparkle", "Smoke" } do
		local color = (look :: any)[kind] :: Color3?
		if color then
			local rate = ((look :: any)[kind .. "s"] :: number?) or 4
			if kind == "Sparkle" then
				for k, offset in around do
					local at = Instance.new("Attachment")
					at.Name = `VariantSparkle{k}`
					at.Parent = body
					at.WorldPosition = holder.WorldPosition + (model:GetPivot().Rotation * offset) * height
					local e = emitter(color, kind, size, rate)
					e.Rate = rate / #around
					e.Speed = NumberRange.new(0, size.Y * 0.15)
					e.SpreadAngle = Vector2.new(180, 180)
					if look.Rainbow then
						e.Color = ColorSequence.new({
							ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 60, 60)),
							ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 40)),
							ColorSequenceKeypoint.new(0.5, Color3.fromRGB(60, 255, 120)),
							ColorSequenceKeypoint.new(0.75, Color3.fromRGB(60, 140, 255)),
							ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 70, 255)),
						})
					end
					e.Parent = at
				end
				continue
			end
			local e = emitter(color, kind, size, rate)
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

-- Retire de `list` les effets détruits ; appelle `f` sur les autres.
local function each<T>(list: { T }, f: (T) -> ())
	for i = #list, 1, -1 do
		local o = list[i] :: any
		if o.Parent then
			f(o)
		else
			list[i] = list[#list]
			list[#list] = nil
		end
	end
end

RunService.Heartbeat:Connect(function()
	if #rainbows == 0 and #pulses == 0 then
		return
	end
	local t = os.clock()
	local color = Color3.fromHSV((t * 0.25) % 1, 0.75, 1)
	each(rainbows, function(o: any)
		if o:IsA("Highlight") then
			o.FillColor = color
		else
			o.Color = color
		end
	end)
	local beat = 0.6 + 0.4 * math.sin(t * 4)
	each(pulses, function(light: PointLight)
		light.Brightness = (light:GetAttribute("Base") :: number? or 1) * beat
	end)
end)

return CreatureVariants
