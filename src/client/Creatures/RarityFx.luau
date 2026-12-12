--!strict
-- Effets d'ouverture d'un bloc scellé, selon la rareté (IMP-208, remplace LegendFx et l'éclat de BlockModel).
-- Textures du kit « PDS' Particles & Models Kit ». Chaque rareté monte d'un cran (LEVEL) :
--   1 commune : étincelles aspirées ; éclat, une onde au sol, petites étoiles.
--   2 peu commune : + étoiles à quatre branches.
--   3 rare : + traits qui montent pendant la charge, soleil d'éclat, deux ondes, lueur derrière la créature.
--   4 épique : + spirale qui tourne dans le bloc, anneau à pointes, rayons tournants derrière la créature.
--   5 légendaire, Céleste, Secrète : + rayons qui sortent du bloc, tremblement, colonne de lumière, trois ondes,
--     confettis d'étoiles, flash blanc, symbole au-dessus de la créature (couronne, soleil, lune) et leur motif
--     (Céleste : plumes ; Secrète : vortex et poussière d'étoiles).
-- Téléphones : toutes les quantités et cadences sont multipliées par VfxPresets.Quality (0,6 sur écran tactile) ; une
-- seule lumière, et seulement à partir de rare. Réglage « calme » ou mouvements réduits : ni tremblement, ni flash
-- d'écran, ni rotation.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local Toy = require(ReplicatedStorage.Shared.UI.Toy)
local VfxPresets = require(ReplicatedStorage.Shared.Run.VfxPresets)

local RarityFx = {}

local function id(n: number): string
	return `rbxassetid://{n}`
end
-- Textures du kit PDS (catégorie et place dans le kit en commentaire, pour les retrouver).
local TEX = {
	Glow = id(14197920028), -- Shines : lueur douce
	BigGlow = id(12363855871), -- Shines : grande lueur étoilée
	Sunburst = id(14197758636), -- Shines : soleil éclatant
	Swirl = id(12389944306), -- Shines : spirale
	Vortex = id(14242123773), -- Shines : anneau tourbillon
	Spark = id(298984512), -- Sparkles : étoile à quatre branches
	BigSpark = id(9563725822), -- Sparkles : grande étoile à quatre branches
	Streak = id(12363818754), -- Sparkles : trait
	Dust = id(917181007), -- Sparkles : poussière d'étoiles
	Star = id(3057073083), -- Nature : étoile arrondie (style du jeu)
	Feather = id(13326678344), -- Nature : aile
	Ring = id(7216856158), -- Rings : anneau lumineux
	SpikyRing = id(12363803936), -- Rings : anneau à pointes
	Crown = id(12547673933), -- Symbols : couronne
	Sun = id(17426572844), -- Symbols : soleil
	Moon = id(12547611902), -- Symbols : lune et étoile
	Pillar = id(2316283203), -- Beams : rayon de lumière étoilé
	Rays = "rbxassetid://101267161684975", -- rayons du kit Folk Toybox
}

local LEVEL = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Celestial = 5, Secret = 5 }
local SYMBOL = { Legendary = TEX.Crown, Celestial = TEX.Sun, Secret = TEX.Moon }
local RAY_COUNT = 8
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 90)), ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 200, 40)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 230, 120)), ColorSequenceKeypoint.new(0.75, Color3.fromRGB(70, 160, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 90, 255)),
})
local WHITE = Color3.new(1, 1, 1)

local function levelOf(rarity: string): number
	return (LEVEL :: any)[rarity] or 1
end

local function colorOf(rarity: string): Color3
	return CreatureConfig.Rarities[rarity].Color
end

-- Quantité adaptée à l'appareil (au moins 1).
local function n(count: number): number
	return math.max(1, math.round(count * VfxPresets.Quality))
end

local function holder(parent: Instance, cframe: CFrame, size: Vector3?): Part
	local p = PartUtil.makeDecor({ Name = "Fx", Size = size or Vector3.one * 0.2, CFrame = cframe, Color = WHITE }, parent)
	p.Transparency = 1
	return p
end

local function seq(a: number, b: number, c: number?): NumberSequence
	if c then
		return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.3, b), NumberSequenceKeypoint.new(1, c) })
	end
	return NumberSequence.new(a, b)
end

local function emitter(parent: BasePart, texture: string, color: ColorSequence | Color3, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.LightEmission, e.Enabled = texture, 1, false
	e.Color = if typeof(color) == "Color3" then ColorSequence.new(color) else color
	e.Transparency = seq(0, 0, 1)
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

-- Petit tremblement de caméra (studs), juste après la caméra du jeu, qui le remet à zéro à chaque image.
local shakes = 0
local function shake(power: number, seconds: number)
	if Toy.S.reduced() then
		return
	end
	shakes += 1
	local name = `RarityShake{shakes}`
	local start = os.clock()
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
		local u = (os.clock() - start) / seconds
		local cam = workspace.CurrentCamera
		if u >= 1 or not cam then
			RunService:UnbindFromRenderStep(name)
			return
		end
		local a = power * (1 - u)
		cam.CFrame *= CFrame.new(math.noise(os.clock() * 25, 1) * a, math.noise(os.clock() * 25, 2) * a, 0)
	end)
end

-- Onde au sol : anneau plat qui s'élargit et s'efface.
local function groundRing(parent: Instance, at: Vector3, ground: number, color: Color3, size: number, delay: number)
	task.delay(delay, function()
		if not parent.Parent then
			return -- bloc fermé entre-temps
		end
		local p = holder(parent, CFrame.new(at.X, ground + 0.15, at.Z), Vector3.new(2, 0.05, 2))
		local d = Instance.new("Decal")
		d.Face, d.Texture, d.Color3, d.Transparency = Enum.NormalId.Top, TEX.Ring, color, 0
		d.Parent = p
		local info = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(p, info, { Size = Vector3.new(size, 0.05, size) }):Play()
		TweenService:Create(d, info, { Transparency = 1 }):Play()
		task.delay(0.7, p.Destroy, p)
	end)
end

-- Pendant la charge du bloc `model` (`seconds`) : étincelles aspirées, puis selon la rareté traits, spirale, rayons.
function RarityFx.charge(model: Model, rarity: string, height: number, parent: Instance, seconds: number)
	local level, color = levelOf(rarity), colorOf(rarity)
	local center = holder(parent, model:GetPivot(), Vector3.one * (8 + 2 * level)) -- sphère d'émission autour du bloc
	local tint = ColorSequence.new(color, WHITE)
	local pull = emitter(center, TEX.Spark, tint, {
		Enabled = true, Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Speed = NumberRange.new(9, 13), Lifetime = NumberRange.new(0.5, 0.7),
		Size = seq(0.3, 0.9, 0), Rate = 0,
	})
	local rise: ParticleEmitter? = nil
	if level >= 3 then
		local base = holder(parent, model:GetPivot(), Vector3.new(height * 1.4, 0.2, height * 1.4))
		rise = emitter(base, TEX.Streak, tint, {
			Enabled = true, Shape = Enum.ParticleEmitterShape.Disc, EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(8, 14), Lifetime = NumberRange.new(0.5, 0.8), Size = seq(0.6, 1.4, 0), Rate = 0,
		})
		task.delay(seconds + 1, base.Destroy, base)
	end
	local swirl: ParticleEmitter? = nil
	if level >= 4 then
		swirl = emitter(center, TEX.Swirl, color, {
			Enabled = true, Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
			Speed = NumberRange.new(0), Lifetime = NumberRange.new(0.8), Rate = 3, LockedToPart = true,
			Size = seq(height * 0.6, height * 1.6, height * 2), Transparency = seq(1, 0.3, 1),
			RotSpeed = NumberRange.new(if Toy.S.reduced() then 0 else 220), Rotation = NumberRange.new(0, 360), ZOffset = -1,
		})
	end
	local light: PointLight? = nil
	if level >= 3 then
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = color, 16, 0
		l.Parent = center
		light = l
	end
	local rays = {}
	if level >= 5 then
		for i = 1, RAY_COUNT do
			local r = PartUtil.makeDecor({ Name = "Fx", Size = Vector3.new(0.35, 0.35, 0.1), CFrame = model:GetPivot(), Color = color, Material = Enum.Material.Neon }, parent)
			r.Transparency = 0.3
			rays[i] = r
		end
		shake(0.12, seconds)
	end
	local turn = if Toy.S.reduced() then 0 else 1
	local start = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local u = math.min(1, (os.clock() - start) / seconds)
		local at = if model.Parent then model:GetPivot() * CFrame.new(0, height / 2, 0) else center.CFrame
		center.CFrame = at
		pull.Rate = (6 + 10 * level) * VfxPresets.Quality * (0.4 + 1.6 * u)
		if rise then
			rise.Rate = 6 * level * VfxPresets.Quality * u
		end
		if light then
			light.Brightness = 1 + 3 * u + math.sin(os.clock() * 18) * u
		end
		local len = 1 + 9 * u * u
		for i, r in rays do
			local spin = CFrame.Angles(0, turn * os.clock() * (1 + 3 * u) + i * 2 * math.pi / RAY_COUNT, (i % 2 - 0.5) * 0.9)
			r.Size = Vector3.new(0.35, 0.35, len)
			r.CFrame = CFrame.new(at.Position) * spin * CFrame.new(0, 0, -len / 2 - height * 0.3)
		end
		if u >= 1 then
			conn:Disconnect()
			for _, r in rays do
				r:Destroy()
			end
			pull.Enabled = false
			if rise then
				rise.Enabled = false
			end
			if swirl then
				swirl.Enabled = false
			end
			task.delay(0.9, center.Destroy, center)
		end
	end)
end

-- Éclat de l'ouverture : `at` = centre du bloc, `ground` = hauteur du sol.
function RarityFx.burst(rarity: string, at: Vector3, ground: number, parent: Instance)
	local level, color = levelOf(rarity), colorOf(rarity)
	local tint = ColorSequence.new(color, WHITE)
	local core = holder(parent, CFrame.new(at))
	-- Éclat : une lueur qui gonfle et un soleil (une étoile éclatante en dessous de rare) qui tourne.
	emitter(core, TEX.Glow, color, { Speed = NumberRange.new(0), Lifetime = NumberRange.new(0.35), Size = seq(2, 6 + 2 * level, 9 + 3 * level), Transparency = seq(0, 0.2, 1) }):Emit(1)
	emitter(core, if level >= 3 then TEX.Sunburst else TEX.BigSpark, WHITE, {
		Speed = NumberRange.new(0), Lifetime = NumberRange.new(0.45), Size = seq(1, 4 + 2 * level, 6 + 2 * level),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(if Toy.S.reduced() then 0 else 160),
	}):Emit(1)
	-- Étoiles du jeu projetées, puis grandes étoiles à quatre branches à partir de peu commune.
	emitter(core, TEX.Star, tint, {
		Speed = NumberRange.new(10 + 4 * level, 16 + 6 * level), SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.7, 1.1),
		Drag = 3, Acceleration = Vector3.new(0, -14, 0), Size = seq(0.9, 0.7, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200),
	}):Emit(n(8 + 8 * level))
	if level >= 2 then
		emitter(core, TEX.BigSpark, tint, {
			Speed = NumberRange.new(6, 12 + 3 * level), SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.5, 0.9),
			Drag = 4, Size = seq(0.4, 1.4, 0),
		}):Emit(n(4 * level))
	end
	if level >= 4 then
		emitter(core, TEX.SpikyRing, color, { Speed = NumberRange.new(0), Lifetime = NumberRange.new(0.5), Size = seq(2, 10 + level * 2, 16 + level * 2), Transparency = seq(0, 0.1, 1) }):Emit(1)
	end
	local rings = if level >= 5 then 3 elseif level >= 3 then 2 else 1
	for i = 1, rings do
		groundRing(parent, at, ground, if i == 2 then WHITE else color, 14 + 5 * level, (i - 1) * 0.12)
	end
	if level >= 5 then
		-- Colonne de lumière : un faisceau du sol vers le ciel, qui s'élargit et s'efface.
		local bottom = holder(parent, CFrame.new(at.X, ground, at.Z))
		local top = holder(parent, CFrame.new(at.X, ground + 70, at.Z))
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = bottom, top
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1, beam.Texture, beam.TextureSpeed = a0, a1, TEX.Pillar, 1.5
		beam.Color, beam.LightEmission, beam.FaceCamera = tint, 1, true
		beam.Width0, beam.Width1, beam.Transparency = 6, 6, NumberSequence.new(0)
		beam.Parent = bottom
		local start = os.clock()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			local u = (os.clock() - start) / 1.4
			beam.Width0, beam.Width1 = 6 + 6 * u, 6 + 10 * u
			beam.Transparency = NumberSequence.new(math.min(1, u))
			if u >= 1 then
				conn:Disconnect()
				bottom:Destroy()
				top:Destroy()
			end
		end)
		emitter(core, TEX.Star, if rarity == "Legendary" then RAINBOW else tint, {
			Speed = NumberRange.new(30, 52), SpreadAngle = Vector2.new(55, 55), EmissionDirection = Enum.NormalId.Top,
			Lifetime = NumberRange.new(1.5, 2.2), Acceleration = Vector3.new(0, -32, 0), Drag = 1.5,
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-300, 300), Size = seq(0.8, 0.8, 0.4),
		}):Emit(n(90))
		if rarity == "Celestial" then
			emitter(core, TEX.Feather, WHITE, {
				Speed = NumberRange.new(8, 16), SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(2, 3), Drag = 2,
				Acceleration = Vector3.new(0, -2, 0), LightEmission = 0.3, Size = seq(1.4, 1.2, 0.8), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90),
			}):Emit(n(24))
		elseif rarity == "Secret" then
			emitter(core, TEX.Vortex, color, { Speed = NumberRange.new(0), Lifetime = NumberRange.new(0.9), Size = seq(4, 18, 24), RotSpeed = NumberRange.new(-260), Transparency = seq(0, 0.1, 1) }):Emit(1)
			emitter(core, TEX.Dust, ColorSequence.new(Color3.fromRGB(255, 120, 230), color), { Speed = NumberRange.new(4, 12), SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(1.2, 2), Drag = 2, Size = seq(3, 4, 0) }):Emit(n(14))
		end
		shake(0.6, 0.5)
		if not Toy.S.reduced() then
			local gui = Instance.new("ScreenGui")
			gui.Name, gui.IgnoreGuiInset, gui.DisplayOrder = "RarityFlash", true, 20
			local white = Instance.new("Frame")
			white.Size, white.BackgroundColor3, white.BackgroundTransparency, white.BorderSizePixel = UDim2.fromScale(1, 1), WHITE, 0.15, 0
			white.Parent = gui
			gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
			TweenService:Create(white, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
			task.delay(0.7, gui.Destroy, gui)
		end
	end
	task.delay(3.2, core.Destroy, core)
end

-- Présentation de la créature, à `place` (pied), haute de `height`, pendant `seconds` : à partir de rare.
function RarityFx.aura(rarity: string, place: CFrame, height: number, seconds: number, parent: Instance)
	local level, color = levelOf(rarity), colorOf(rarity)
	if level < 3 then
		return
	end
	local tint = ColorSequence.new(color, WHITE)
	local anchor = holder(parent, place * CFrame.new(0, height / 2, 0)) -- lueur au centre ; les étincelles tombent d'un disque
	local back = emitter(anchor, TEX.BigGlow, color, {
		Enabled = true, Speed = NumberRange.new(0), Lifetime = NumberRange.new(1.2), Rate = 2, LockedToPart = true, ZOffset = -4,
		Size = NumberSequence.new(height * 2.2), Transparency = seq(1, 0.55, 1),
	})
	local rainHolder = holder(parent, place * CFrame.new(0, height * 1.1, 0), Vector3.new(height * 1.6, 0.2, height * 1.6))
	local rain = emitter(rainHolder, if rarity == "Celestial" then TEX.Feather elseif level >= 4 then TEX.BigSpark else TEX.Spark, tint, {
		Enabled = true, Shape = Enum.ParticleEmitterShape.Disc, Speed = NumberRange.new(1, 3), Rate = 4 * level * VfxPresets.Quality,
		Lifetime = NumberRange.new(1.4, 2), Acceleration = Vector3.new(0, -3, 0), Size = seq(0.6, 0.8, 0),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60),
	})
	local board: BillboardGui? = nil
	local images: { ImageLabel } = {}
	local symbol: ImageLabel? = nil
	if level >= 4 then
		local b = Instance.new("BillboardGui")
		b.Size, b.LightInfluence, b.ZIndexBehavior = UDim2.fromScale(height * 3.2, height * 3.2), 0, Enum.ZIndexBehavior.Sibling
		b.Adornee, b.Parent = anchor, anchor
		for i, tintColor in { color, WHITE } do
			local img = Instance.new("ImageLabel")
			img.BackgroundTransparency, img.Image, img.ImageColor3, img.ImageTransparency = 1, TEX.Rays, tintColor, 1
			img.AnchorPoint, img.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
			img.Size = UDim2.fromScale(if i == 1 then 1 else 0.7, if i == 1 then 1 else 0.7)
			img.Parent = b
			images[i] = img
		end
		local icon = (SYMBOL :: any)[rarity]
		if icon then
			-- Symbole de la rareté au-dessus de la tête : il surgit, puis flotte.
			local s = Instance.new("ImageLabel")
			s.BackgroundTransparency, s.Image, s.ImageColor3, s.ImageTransparency = 1, icon, color:Lerp(WHITE, 0.35), 1
			s.AnchorPoint, s.Position, s.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.08), UDim2.fromScale(0, 0)
			s.ZIndex = 3
			s.Parent = b
			symbol = s
		end
		board = b
	end
	local turn = if Toy.S.reduced() then 0 else 1
	local start = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - start
		local fade = math.clamp((seconds - t) / 0.5, 0, 1) * math.min(1, t * 3)
		if #images > 0 then
			images[1].Rotation = turn * t * 25
			images[2].Rotation = -turn * t * 40
			images[1].ImageTransparency = 1 - 0.75 * fade
			images[2].ImageTransparency = 1 - 0.45 * fade
		end
		if symbol then
			local pop = math.min(1, t / 0.35)
			local size = 0.22 * (1 + 0.25 * math.sin(math.min(pop, 1) * math.pi))
			symbol.Size = UDim2.fromScale(size * pop, size * pop)
			symbol.Position = UDim2.fromScale(0.5, 0.08 + turn * 0.01 * math.sin(t * 3))
			symbol.ImageTransparency = 1 - fade
		end
		if t >= seconds then
			conn:Disconnect()
			back.Enabled, rain.Enabled = false, false
			if board then
				board:Destroy()
			end
			task.delay(2.2, anchor.Destroy, anchor)
			task.delay(2.2, rainHolder.Destroy, rainHolder)
		end
	end)
end

return RarityFx
