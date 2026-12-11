--!strict
-- Ouverture d'un bloc légendaire (IMP-187), en plus des effets de BlockModel :
-- charge : rayons qui sortent du bloc et grandissent, étincelles aspirées, lumière qui pulse, caméra qui tremble ;
-- éclat : colonne de lumière, trois ondes, confettis arc-en-ciel, flash blanc à l'écran ;
-- présentation : rayons tournants derrière la créature, étincelles qui tombent.
-- Réglage « calme » ou mouvements réduits : ni tremblement, ni flash d'écran, ni rayons qui tournent.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local Toy = require(ReplicatedStorage.Shared.UI.Toy)

local LegendFx = {}

local SPARKS = "rbxasset://textures/particles/sparkles_main.dds"
local RAYS = "rbxassetid://101267161684975" -- rayons du kit Folk Toybox
local RAY_COUNT = 8
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 90)), ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 200, 40)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 230, 120)), ColorSequenceKeypoint.new(0.75, Color3.fromRGB(70, 160, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 90, 255)),
})

local function glow(parent: Instance, size: Vector3, cframe: CFrame, color: Color3): Part
	local p = PartUtil.makeDecor({ Name = "Fx", Size = size, CFrame = cframe, Color = color, Material = Enum.Material.Neon }, parent)
	p.CastShadow = false
	return p
end

local function emitter(holder: BasePart, color: ColorSequence, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.LightEmission = SPARKS, color, 1
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = holder
	return e
end

-- Petit tremblement de caméra, de force `power` (studs), pendant `seconds` : juste après la caméra du jeu, qui le remet à zéro à chaque image.
local shakes = 0
local function shake(power: number, seconds: number)
	if Toy.S.reduced() then
		return
	end
	shakes += 1
	local name = `LegendShake{shakes}`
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

-- Pendant la charge du bloc `model` (`seconds`) : rayons, aspiration, lumière, tremblement croissant.
function LegendFx.charge(model: Model, color: Color3, height: number, parent: Instance, seconds: number)
	local center = glow(parent, Vector3.one * 0.2, model:GetPivot(), color)
	center.Transparency = 1
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = color, 20, 0
	light.Parent = center
	local pull = emitter(center, ColorSequence.new(color, Color3.new(1, 1, 1)), {
		Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Speed = NumberRange.new(10, 14), Lifetime = NumberRange.new(0.6, 0.8), Rate = 40,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.7, 0.6), NumberSequenceKeypoint.new(1, 0) }),
	})
	center.Size = Vector3.one * 16 -- sphère d'émission : les étincelles partent de 8 studs autour
	local rays = {}
	for i = 1, RAY_COUNT do
		local r = glow(parent, Vector3.new(0.35, 0.35, 0.1), model:GetPivot(), color)
		r.Transparency = 0.3
		rays[i] = r
	end
	local turn = if Toy.S.reduced() then 0 else 1
	local start = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local u = math.min(1, (os.clock() - start) / seconds)
		local at = model.Parent and model:GetPivot() * CFrame.new(0, height / 2, 0) or center.CFrame
		center.CFrame = at
		light.Brightness = 1 + 3 * u + math.sin(os.clock() * 18) * u
		pull.Rate = 40 + 120 * u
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
			task.delay(0.8, center.Destroy, center)
		end
	end)
	shake(0.12, seconds)
end

-- Éclat : `at` = centre du bloc, `ground` = hauteur du sol.
function LegendFx.burst(color: Color3, at: Vector3, ground: number, parent: Instance)
	local pillar = glow(parent, Vector3.new(80, 2, 2), CFrame.new(at.X, ground + 40, at.Z) * CFrame.Angles(0, 0, math.pi / 2), color)
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Transparency = 0.1
	TweenService:Create(pillar, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(80, 9, 9), Transparency = 1 }):Play()
	task.delay(1.5, pillar.Destroy, pillar)
	for i = 1, 3 do
		task.delay(0.12 * i, function()
			local ring = glow(parent, Vector3.new(0.3, 3, 3), CFrame.new(at.X, ground + 0.2, at.Z) * CFrame.Angles(0, 0, math.pi / 2), if i == 2 then Color3.new(1, 1, 1) else color)
			ring.Shape = Enum.PartType.Cylinder
			ring.Transparency = 0.15
			TweenService:Create(ring, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.3, 50, 50), Transparency = 1 }):Play()
			task.delay(0.8, ring.Destroy, ring)
		end)
	end
	local holder = glow(parent, Vector3.one * 0.2, CFrame.new(at), color)
	holder.Transparency = 1
	local confetti = emitter(holder, RAINBOW, {
		Enabled = false, Speed = NumberRange.new(30, 55), SpreadAngle = Vector2.new(60, 60), EmissionDirection = Enum.NormalId.Top,
		Lifetime = NumberRange.new(1.6, 2.4), Acceleration = Vector3.new(0, -35, 0), Drag = 1.5,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-300, 300),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0.4) }),
	})
	confetti:Emit(120)
	task.delay(2.6, holder.Destroy, holder)
	shake(0.6, 0.5)
	if Toy.S.reduced() then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.DisplayOrder = "LegendFlash", true, 20
	local white = Instance.new("Frame")
	white.Size, white.BackgroundColor3, white.BackgroundTransparency, white.BorderSizePixel = UDim2.fromScale(1, 1), Color3.new(1, 1, 1), 0.15, 0
	white.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	TweenService:Create(white, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	task.delay(0.7, gui.Destroy, gui)
end

-- Présentation : rayons tournants derrière la créature, à `place` (pied), haute de `height`, pendant `seconds`.
function LegendFx.aura(color: Color3, place: CFrame, height: number, seconds: number, parent: Instance)
	local anchor = glow(parent, Vector3.one * 0.2, place * CFrame.new(0, height / 2, 0), color)
	anchor.Transparency = 1
	local board = Instance.new("BillboardGui")
	board.Size, board.LightInfluence, board.ZIndexBehavior = UDim2.fromScale(height * 3.2, height * 3.2), 0, Enum.ZIndexBehavior.Sibling
	board.Adornee, board.Parent = anchor, anchor
	local images = {}
	for i, tint in { color, Color3.new(1, 1, 1) } do
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency, img.Image, img.ImageColor3 = 1, RAYS, tint
		img.ImageTransparency = if i == 1 then 0.25 else 0.55
		img.AnchorPoint, img.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		img.Size = UDim2.fromScale(if i == 1 then 1 else 0.7, if i == 1 then 1 else 0.7)
		img.Parent = board
		images[i] = img
	end
	local rain = emitter(anchor, ColorSequence.new(color, Color3.new(1, 1, 1)), {
		Shape = Enum.ParticleEmitterShape.Disc, Speed = NumberRange.new(1, 3), Rate = 18, Lifetime = NumberRange.new(1.5, 2.2),
		Acceleration = Vector3.new(0, -3, 0), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) }),
	})
	anchor.Size = Vector3.new(height * 1.6, 0.2, height * 1.6)
	local turn = if Toy.S.reduced() then 0 else 1
	local start = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - start
		images[1].Rotation = turn * t * 25
		images[2].Rotation = -turn * t * 40
		local fade = math.clamp((seconds - t) / 0.5, 0, 1)
		images[1].ImageTransparency = 1 - 0.75 * fade * math.min(1, t * 3)
		images[2].ImageTransparency = 1 - 0.45 * fade * math.min(1, t * 3)
		if t >= seconds then
			conn:Disconnect()
			rain.Enabled = false
			task.delay(2.3, anchor.Destroy, anchor)
			board:Destroy()
		end
	end)
end

return LegendFx
