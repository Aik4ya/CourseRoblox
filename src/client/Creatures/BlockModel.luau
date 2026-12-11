--!strict
-- Bloc scellé (IMP-183, voxel depuis IMP-186, un modèle par zone et ouverture par les chaînes depuis IMP-189). Fermé, il ne
-- dit rien de la créature : toutes les caisses d'une zone sont identiques (décision du propriétaire).
-- Coups 1 à 4 : une chaîne saute à chaque coup ; à partir du 3e, les jointures des panneaux laissent filtrer la couleur
-- de la rareté (seams). 5e coup (charge) : cadenas et anneau s'illuminent à la couleur de la variante ; puis le cadenas
-- explose et les panneaux s'ouvrent comme des pétales (bloom).
-- Purement visuel, pièces ancrées, pivot au sol, au centre. Modèles : art/blender/block_props.py (BlockProps) ; la
-- version légère du sac reste en bandes simples.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local BlockProps = require(ReplicatedStorage.Shared.Creatures.BlockProps)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)

local BlockModel = {}

BlockModel.Height = 3.4 -- studs de côté, en course et sur le terrain

local rgb = Color3.fromRGB
local STEEL, LOCK = rgb(108, 114, 128), rgb(230, 175, 50)
-- Avant, arrière, droite, gauche : la face est du côté -Z.
local FACES = { CFrame.identity, CFrame.Angles(0, math.pi, 0), CFrame.Angles(0, math.pi / 2, 0), CFrame.Angles(0, -math.pi / 2, 0) }
local PANEL = 0.455 -- les jointures se posent sur les panneaux, en retrait du cadre
local BRICKS = 18 -- côté du bloc voxel, en briques
-- Couleurs réservées de BlockProps (en hexadécimal) : acier = chaînes, or et serrure = cadenas.
local CHAIN, LOCKS = "6c7280", { e6af32 = true, ["3a2a10"] = true }
BlockModel.Runs = { "L", "R", "B", "F" } -- ordre où les chaînes sautent, un tour par coup

local function put(model: Model, name: string, size: Vector3, cframe: CFrame, color: Color3, neon: boolean?): Part
	return PartUtil.makeDecor({ Name = name, Size = size, CFrame = cframe, Color = color, Material = if neon then Enum.Material.Neon else nil }, model)
end

local function zoneProps(species: string): any
	return BlockProps.Zones[(CreatureConfig.Species[species].Zone - 1) % #BlockProps.Zones + 1]
end

function BlockModel.color(species: string): Color3
	return zoneProps(species).Base
end

-- Chaîne : tour de la face vers laquelle elle pointe (centre en briques) ; anneau au croisement du dessus.
local function runOf(x: number, z: number): string
	if math.abs(x) <= 3 and math.abs(z) <= 3 then
		return "Ring"
	elseif math.abs(z) >= math.abs(x) then
		return if z < 0 then "F" else "B"
	end
	return if x < 0 then "L" else "R"
end

-- Signe des blocs des voies célestes (décision du propriétaire du 2026-12-12), le même pour toutes les zones et repris
-- par les créatures Célestes : petites ailes blanches sur les côtés et auréole dorée au-dessus. Pile du sac (`light`) :
-- les ailes seules, l'auréole gênerait le bloc posé dessus.
local WING, TIP, DOWN, HALO = rgb(250, 252, 255), rgb(206, 222, 240), rgb(236, 242, 250), rgb(255, 208, 70)
-- Rémiges : hauteur de la base, longueur, angle (radians), en fractions du bloc ; plus courtes vers le bas.
local FEATHERS = { { 0.8, 0.46, 0.95 }, { 0.74, 0.43, 0.68 }, { 0.68, 0.38, 0.43 }, { 0.62, 0.31, 0.2 }, { 0.56, 0.23, 0.0 } }
local COVERTS = { { 0.8, 0.22, 0.8 }, { 0.72, 0.2, 0.42 }, { 0.64, 0.16, 0.1 } } -- couvertures, devant les rémiges
local function skySign(model: Model, h: number, light: boolean?)
	for _, side in { -1, 1 } do
		local x = side * 0.5 * h
		put(model, "SkySign", Vector3.new(0.12, 0.3, 0.22) * h, CFrame.new(x + side * 0.03 * h, 0.7 * h, 0.06 * h), HALO) -- attache dorée
		for i, f in FEATHERS do
			local frame = CFrame.new(x, f[1] * h, 0.1 * h + i * 0.012 * h) * CFrame.Angles(0, 0, side * f[3])
			local body = f[2] * 0.72
			put(model, "SkySign", Vector3.new(body * h, 0.08 * h, 0.15 * h), frame * CFrame.new(side * body * h / 2, 0, 0), WING)
			put(model, "SkySign", Vector3.new((f[2] - body) * h, 0.06 * h, 0.12 * h), frame * CFrame.new(side * (body + (f[2] - body) / 2) * h, -0.005 * h, 0), TIP)
		end
		for _, f in COVERTS do
			local frame = CFrame.new(x, f[1] * h, 0.02 * h) * CFrame.Angles(0, 0, side * f[3])
			put(model, "SkySign", Vector3.new(f[2] * h, 0.11 * h, 0.13 * h), frame * CFrame.new(side * f[2] * h / 2, 0, 0), DOWN)
		end
	end
	if not light then
		local y, r, t = 1.3 * h, 0.27 * h, 0.08 * h
		for _, bar in { { 0, r, 2 * r + t, t }, { 0, -r, 2 * r + t, t }, { r, 0, t, 2 * r - t }, { -r, 0, t, 2 * r - t } } do
			put(model, "SkySign", Vector3.new(bar[3], 0.06 * h, bar[4]), CFrame.new(bar[1], y, bar[2]), HALO, true)
		end
	end
end

-- `light` : chaînes en bandes, pour la pile du sac (beaucoup de blocs). `sky` : bloc d'une voie céleste.
function BlockModel.new(species: string, height: number, light: boolean?, sky: boolean?): Model
	local model = BlockModel._new(species, height, light)
	if sky then
		skySign(model, height, light)
	end
	return model
end

function BlockModel._new(species: string, height: number, light: boolean?): Model
	local base = BlockModel.color(species)
	local model = Instance.new("Model")
	model.Name = "SealedBlock"
	model.WorldPivot = CFrame.identity
	if not light then
		local data = zoneProps(species)
		local k, boxes = height / BRICKS, data.Boxes
		for b = 1, #boxes, 7 do
			local index = boxes[b + 6]
			local color = data.Palette[index]
			local size = Vector3.new(boxes[b + 3], boxes[b + 4], boxes[b + 5])
			local at = Vector3.new(boxes[b], boxes[b + 1], boxes[b + 2]) + size / 2
			local key = color:ToHex():lower()
			local name = if key == CHAIN then "Chain" elseif LOCKS[key] then "Lock" else "Block"
			local p = put(model, name, size * k, CFrame.new(at * k), color, table.find(data.Glow, index) ~= nil)
			if name == "Chain" then
				p:SetAttribute("Run", runOf(at.X, at.Z))
			elseif name == "Block" then
				p:SetAttribute("Grid", at) -- position en briques : sert à ouvrir le bon pétale
			end
		end
		return model
	end
	local center = CFrame.new(0, height / 2, 0)
	put(model, "Block", Vector3.one * 0.94 * height, center, base)
	for _, y in { -0.43, 0.43 } do
		put(model, "Block", Vector3.new(1, 0.14, 1) * height, center * CFrame.new(0, y * height, 0), base:Lerp(Color3.new(), 0.25))
	end
	-- Chaînes : deux tours qui se croisent sur le dessus.
	local function chain(frame: CFrame)
		put(model, "Chain", Vector3.new(0.16, 1.04, 0.06) * height, frame, STEEL)
	end
	for _, face in FACES do
		chain(center * face * CFrame.new(0, 0, -0.53 * height))
	end
	chain(center * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, 0, -0.55 * height) * CFrame.Angles(0, 0, math.pi / 2))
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

-- Jointures des panneaux éclairées à `glow` (0 à 1) de la couleur de la rareté ; invisibles à 0.
function BlockModel.seams(model: Model, c: CreatureConfig.Carried, glow: number)
	local color = CreatureConfig.Rarities[CreatureConfig.Species[c.Species].Rarity].Color
	if not model:FindFirstChild("Seam") then
		local h = BlockModel.Height
		local k = h / BRICKS
		local center = model:GetPivot() * CFrame.new(0, h / 2, 0)
		for _, face in FACES do
			local panel = center * face * CFrame.new(0, 0, -PANEL * h)
			for _, s in { { 0, 6.8, 12, 0.4 }, { 0, -6.8, 12, 0.4 }, { 5.8, 0, 0.4, 13.6 }, { -5.8, 0, 0.4, 13.6 } } do
				put(model, "Seam", Vector3.new(s[3] * k, s[4] * k, 0.04), panel * CFrame.new(s[1] * k, s[2] * k, 0), color, true).Transparency = 1
			end
		end
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = color, 9, 0 -- discrète : une lumière plus forte noie tout le terrain
		light.Parent = model:FindFirstChild("Seam")
	end
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.Name == "Seam" then
			TweenService:Create(p, TweenInfo.new(0.15), { Transparency = 1 - glow }):Play()
			local light = p:FindFirstChildOfClass("PointLight")
			if light then
				light.Brightness = 1.2 * glow
			end
		end
	end
end

-- Ouverture, `u` de 0 à 1 : jointures pleinement éclairées, puis cadenas et anneau à la couleur de la variante.
function BlockModel.charge(model: Model, c: CreatureConfig.Carried, u: number)
	if not model:GetAttribute("Charging") then
		model:SetAttribute("Charging", true)
		BlockModel.seams(model, c, 1)
	end
	local variant = CreatureConfig.variant(c.Variant)
	local tint = if variant.Id == "Rainbow" then Color3.fromHSV(os.clock() % 1, 0.8, 1) else variant.Color
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "Lock" or p:GetAttribute("Run") ~= nil) and u >= 0.45 then
			p.Color, p.Material = tint, Enum.Material.Neon
		end
	end
end

local rng = Random.new()
local SMOKE, SPARKS = "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/sparkles_main.dds"

-- Émetteur ponctuel à `at` : lâche `count` particules puis disparaît.
local function emit(at: Vector3, parent: Instance, texture: string, color: Color3, count: number, speed: number, size: number, life: number)
	local holder = put(parent :: any, "Fx", Vector3.one * 0.1, CFrame.new(at), color)
	holder.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.Enabled = texture, ColorSequence.new(color), false
	e.Speed, e.SpreadAngle = NumberRange.new(speed * 0.5, speed), Vector2.new(180, 180)
	e.Lifetime, e.Drag, e.Acceleration = NumberRange.new(life * 0.6, life), 4, Vector3.new(0, -6, 0)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.LightEmission = if texture == SPARKS then 1 else 0
	e.Parent = holder
	e:Emit(count)
	task.delay(life + 0.2, holder.Destroy, holder)
end

-- Poussière de la matière du bloc, à chaque coup.
function BlockModel.dust(species: string, at: Vector3, parent: Instance)
	emit(at, parent, SMOKE, BlockModel.color(species):Lerp(Color3.new(1, 1, 1), 0.35), 10, 9, 1.6, 0.7)
end

-- Éclat de l'ouverture, à la couleur de la rareté : flash, onde de choc au sol, étincelles. `grand` : épiques et légendaires.
function BlockModel.flash(c: CreatureConfig.Carried, at: Vector3, parent: Instance, grand: boolean)
	local color = CreatureConfig.Rarities[CreatureConfig.Species[c.Species].Rarity].Color
	local scale = if grand then 1.8 else 1
	local ball = put(parent :: any, "Fx", Vector3.one * 2, CFrame.new(at), color, true)
	ball.Shape = Enum.PartType.Ball
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = color, 16 * scale, 4
	light.Parent = ball
	TweenService:Create(ball, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * 9 * scale, Transparency = 1 }):Play()
	TweenService:Create(light, TweenInfo.new(0.6 * scale), { Brightness = 0 }):Play()
	task.delay(0.6 * scale + 0.1, ball.Destroy, ball)
	for i = 1, if grand then 2 else 1 do
		task.delay((i - 1) * 0.15, function()
			local ring = put(parent :: any, "Fx", Vector3.new(0.3, 2, 2), CFrame.new(at.X, at.Y - BlockModel.Height / 2 + 0.2, at.Z) * CFrame.Angles(0, 0, math.pi / 2), color, true)
			ring.Shape = Enum.PartType.Cylinder
			ring.Transparency = 0.2
			TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.3, 22, 22) * scale, Transparency = 1 }):Play()
			task.delay(0.6, ring.Destroy, ring)
		end)
	end
	emit(at, parent, SPARKS, color, if grand then 60 else 28, 26 * scale, 1.4, 1.1)
end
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

-- Un tour de chaîne saute : ses maillons partent en étincelles.
function BlockModel.snap(model: Model, run: string, parent: Instance)
	local at: Vector3?
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p:GetAttribute("Run") == run then
			at = p.Position
			p.Parent = parent
			throw(p)
		end
	end
	if at then
		emit(at, parent, SPARKS, rgb(255, 220, 150), 14, 18, 0.7, 0.5)
	end
end

-- Le cadenas explose et les panneaux s'ouvrent comme des pétales, autour du pied du bloc.
function BlockModel.bloom(model: Model, c: CreatureConfig.Carried, parent: Instance)
	local pivot = model:GetPivot()
	local variant = CreatureConfig.variant(c.Variant)
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "Lock" or p.Name == "SkySign" or p:GetAttribute("Run") ~= nil) then
			p.Parent = parent
			throw(p)
		elseif p.Name == "Seam" then
			p:Destroy() -- les jointures ne suivent pas les pétales : l'éclat prend le relais
		end
	end
	emit(pivot.Position + Vector3.new(0, BlockModel.Height * 0.4, -BlockModel.Height * 0.6), parent, SPARKS, variant.Color, 24, 24, 1, 0.7)
	local k = BlockModel.Height / BRICKS
	local petals: { { parts: { BasePart }, rel: { CFrame }, hinge: CFrame, axis: Vector3, top: boolean } } = {}
	local groups: { [string]: any } = {}
	for _, p in model:GetChildren() do
		local grid = p:GetAttribute("Grid")
		if not p:IsA("BasePart") or typeof(grid) ~= "Vector3" then
			continue
		elseif math.abs(grid.X) < 6 and math.abs(grid.Z) < 6 and grid.Y <= 17 then
			p:Destroy() -- coeur : la lumière apparaît à sa place
			continue
		end
		local dir = if grid.Y > 17 then Vector3.yAxis
			elseif math.abs(grid.Z) >= math.abs(grid.X) then Vector3.zAxis * math.sign(grid.Z)
			else Vector3.xAxis * math.sign(grid.X)
		if dir.Magnitude == 0 then
			dir = -Vector3.zAxis
		end
		local key = tostring(dir)
		local g = groups[key]
		if not g then
			local top = dir == Vector3.yAxis
			local hinge = pivot * CFrame.new(if top then Vector3.yAxis * BRICKS * k else dir * BRICKS / 2 * k)
			g = { parts = {}, rel = {}, hinge = hinge, axis = Vector3.yAxis:Cross(dir), top = top }
			groups[key] = g
			table.insert(petals, g)
		end
		table.insert(g.parts, p)
		table.insert(g.rel, g.hinge:ToObjectSpace(p.CFrame))
	end
	local start = os.clock()
	local conn
	conn = game:GetService("RunService").Heartbeat:Connect(function()
		local t = os.clock() - start
		local u = math.min(1, t / 0.45)
		local a = math.rad(95) * (1 - (1 - u) ^ 3)
		local fade = math.clamp((t - 0.5) / 0.35, 0, 1)
		for _, g in petals do
			local move = if g.top then CFrame.new(0, 6 * u, 0) * CFrame.Angles(0, 4 * u, 0.6 * u) else CFrame.fromAxisAngle(g.axis, a)
			for i, p in g.parts do
				p.CFrame = g.hinge * move * g.rel[i]
				p.Transparency = fade
			end
		end
		if t >= 0.85 then
			conn:Disconnect()
			model:Destroy()
		end
	end)
end

return BlockModel
