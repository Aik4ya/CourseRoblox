--!strict
-- Modèles des bonus et de la gemme (IMP-223) : jouets en blocs, socle plus foncé de la même couleur pour le relief,
-- posés au-dessus d'un anneau lumineux à leur couleur. Même dessin sur la piste et sur le personnage.
-- Centre du modèle à l'origine, face vers -Z et +Z, épaisseur sur Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BonusConfig = require(ReplicatedStorage.Shared.Run.BonusConfig)

local BonusModel = {}

BonusModel.FlameY = -1.35 -- haut des flammes du Jetpack, à l'échelle 1 (animées par BonusManager)

local NEON = Enum.Material.Neon
local WHITE = Color3.fromRGB(255, 250, 240)
local GOLD, AMBER = Color3.fromRGB(255, 205, 60), Color3.fromRGB(214, 140, 24)

local function part(model: Model, k: number, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?, class: string?): BasePart
	local p = Instance.new(class or "Part") :: any
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Color = color
	p.Size = size * k
	p.CFrame = at.Rotation + at.Position * k
	p.Parent = model
	return p
end

-- Boîte à plat : centre (x, y), largeur, hauteur, épaisseur, rotation dans le plan (degrés).
local function slab(model: Model, k: number, x: number, y: number, w: number, h: number, depth: number, color: Color3, turn: number?, material: Enum.Material?): BasePart
	return part(model, k, Vector3.new(w, h, depth), CFrame.new(x, y, 0) * CFrame.Angles(0, 0, math.rad(turn or 0)), color, material)
end

-- Anneau lumineux à huit côtés, au ras du sol.
local function halo(model: Model, color: Color3, y: number)
	local radius, side = 1.9, 1.62
	for i = 0, 7 do
		part(model, 1, Vector3.new(side, 0.16, 0.3), CFrame.new(0, y, 0) * CFrame.Angles(0, i * math.pi / 4, 0) * CFrame.new(0, 0, radius), color, NEON)
	end
	local glow = part(model, 1, Vector3.new(0.06, 3.5, 3.5), CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.pi / 2), color, NEON) :: Part
	glow.Shape = Enum.PartType.Cylinder
	glow.Transparency = 0.65
end

-- Fer à cheval rouge, bouts argentés, éclair entre les deux.
local function magnet(model: Model, k: number)
	local red, dark, light = Color3.fromRGB(240, 52, 60), Color3.fromRGB(160, 22, 40), Color3.fromRGB(255, 140, 136)
	local silver, steel = Color3.fromRGB(238, 243, 250), Color3.fromRGB(150, 160, 182)
	for layer, color in { dark, red } do
		local rim, depth = if layer == 1 then 0.26 else 0, if layer == 1 then 0.8 else 1.05
		slab(model, k, -1.15, 0.15, 0.95 + rim, 1.5 + rim, depth, color)
		slab(model, k, 1.15, 0.15, 0.95 + rim, 1.5 + rim, depth, color)
		slab(model, k, -0.78, -0.9, 1.3 + rim, 0.95 + rim, depth - 0.02, color, -45)
		slab(model, k, 0.78, -0.9, 1.3 + rim, 0.95 + rim, depth - 0.02, color, 45)
		slab(model, k, 0, -1.25, 1.3 + rim, 0.95 + rim, depth, color)
	end
	for _, x in { -1.15, 1.15 } do
		slab(model, k, x, 1.25, 0.95 + 0.26, 0.75 + 0.2, 0.8, steel)
		slab(model, k, x, 1.25, 0.95, 0.75, 1.05, silver)
	end
	slab(model, k, -1.36, 0.1, 0.2, 1.2, 1.1, light)
	slab(model, k, 0.16, 1.5, 0.22, 0.75, 0.3, GOLD, -28, NEON)
	slab(model, k, 0, 1.2, 0.62, 0.2, 0.3, GOLD, 0, NEON)
	slab(model, k, -0.16, 0.9, 0.22, 0.75, 0.3, GOLD, -28, NEON)
end

-- Écu bleu bordé d'or, étoile blanche.
local ROWS = { { 1.15, 0.7, 3 }, { 0.3, 1, 3 }, { -0.55, 0.7, 2.4 }, { -1.1, 0.5, 1.6 }, { -1.5, 0.4, 0.8 } } -- hauteur du centre, hauteur, largeur
local function shield(model: Model, k: number)
	local blue, light = Color3.fromRGB(38, 132, 245), Color3.fromRGB(98, 196, 255)
	for _, row in ROWS do
		slab(model, k, 0, row[1], row[3] + 0.3, row[2] + 0.3, 0.5, AMBER)
		slab(model, k, 0, row[1], row[3], row[2] + 0.02, 0.75, GOLD)
	end
	for i, row in ROWS do
		local w = row[3] - 0.6
		if w > 0.3 then
			local top = if i == 1 then 0.3 else 0
			slab(model, k, -w / 4, row[1] - top / 2, w / 2, row[2] + 0.02 - top, 0.95, light)
			slab(model, k, w / 4, row[1] - top / 2, w / 2, row[2] + 0.02 - top, 0.95, blue)
		end
	end
	slab(model, k, 0, 0.25, 0.42, 1.5, 1.15, WHITE)
	slab(model, k, 0, 0.25, 1.5, 0.42, 1.17, WHITE)
	slab(model, k, 0, 0.25, 0.72, 0.72, 1.19, WHITE, 45)
end

-- Deux réservoirs orange à pointe blanche, harnais bleu, flammes.
-- `apart` : écart de chaque réservoir au centre.
local function jetpack(model: Model, k: number, apart: number?)
	local away = apart or 0.62
	local orange, dark = Color3.fromRGB(255, 128, 36), Color3.fromRGB(196, 74, 20)
	local navy, steel = Color3.fromRGB(46, 62, 112), Color3.fromRGB(92, 102, 128)
	for _, x in { -away, away } do
		local function ring(y: number, w: number, h: number, color: Color3)
			-- deux boîtes croisées : coins coupés
			part(model, k, Vector3.new(w, h, w * 0.66), CFrame.new(x, y, 0), color)
			part(model, k, Vector3.new(w * 0.66, h - 0.01, w), CFrame.new(x, y, 0), color)
		end
		ring(0.05, 1, 1.7, orange)
		ring(-0.35, 1.1, 0.3, WHITE)
		ring(1.05, 0.8, 0.35, WHITE)
		ring(1.35, 0.5, 0.3, WHITE)
		ring(-0.95, 0.7, 0.32, dark)
		ring(-1.2, 0.95, 0.28, steel)
		for _, f in { { 0.62, 0.45, Color3.fromRGB(255, 150, 30) }, { 0.36, 0.65, Color3.fromRGB(255, 236, 120) } } do
			local flame = part(model, k, Vector3.new(f[1], f[2], f[1]), CFrame.new(x, BonusModel.FlameY - f[2] / 2, 0), f[3], NEON)
			flame.Name = "Flame"
			flame:SetAttribute("Side", math.sign(x))
			flame:SetAttribute("Long", f[2] / 0.45)
		end
	end
	part(model, k, Vector3.new(0.7, 1.1, 0.8), CFrame.new(0, 0.1, 0), navy)
	part(model, k, Vector3.new(0.38, 0.38, 0.95), CFrame.new(0, 0.25, 0), GOLD, NEON)
end

local SHAPES: { [string]: (Model, number, number?) -> () } = { Magnet = magnet, Shield = shield, Jetpack = jetpack }

-- Symbole du bonus `kind` seul, à l'échelle `k`. `apart` : réservoirs du Jetpack écartés (de chaque côté du sac).
function BonusModel.symbol(kind: string, k: number, apart: number?): Model
	local model = Instance.new("Model")
	SHAPES[kind](model, k, apart)
	model.WorldPivot = CFrame.identity
	return model
end

-- Objet de la piste : symbole et anneau.
function BonusModel.item(kind: string): Model
	local model = BonusModel.symbol(kind, 1)
	model.Name = "Bonus" .. kind
	halo(model, if kind == "Jetpack" then Color3.fromRGB(255, 96, 10) else BonusConfig.Colors[kind], 0.25 - BonusConfig.Height)
	return model
end

-- Gemme taillée : table, couronne et pointe, une teinte par facette.
local FACETS = { Color3.fromRGB(190, 92, 255), Color3.fromRGB(150, 50, 232), Color3.fromRGB(216, 140, 255), Color3.fromRGB(128, 34, 208) }
function BonusModel.gem(height: number): Model
	local model = Instance.new("Model")
	model.Name = "Gem"
	local table_, run, crown, point = 1.5, 0.75, 0.75, 1.9
	local half = table_ / 2 + run
	part(model, 1, Vector3.new(table_, crown, table_), CFrame.new(0, 0.5 + crown / 2, 0), Color3.fromRGB(240, 208, 255))
	for i, color in FACETS do
		local turn = CFrame.Angles(0, i * math.pi / 2, 0)
		part(model, 1, Vector3.new(table_, crown, run), turn * CFrame.new(0, 0.5 + crown / 2, -(table_ + run) / 2), FACETS[i % 4 + 1], nil, "WedgePart")
		part(model, 1, Vector3.new(run, crown, run), turn * CFrame.new(-(table_ + run) / 2, 0.5 + crown / 2, (table_ + run) / 2), color, nil, "CornerWedgePart")
		-- pointe : quatre coins retournés
		part(model, 1, Vector3.new(half, point, half), turn * CFrame.new(-half / 2, 0.36 - point / 2, -half / 2) * CFrame.Angles(math.pi, 0, 0), color, nil, "CornerWedgePart")
	end
	part(model, 1, Vector3.new(half * 2, 0.14, half * 2), CFrame.new(0, 0.43, 0), Color3.fromRGB(232, 186, 255)) -- ceinture claire
	halo(model, Color3.fromRGB(196, 110, 255), 0.25 - height)
	model.WorldPivot = CFrame.identity
	return model
end

return BonusModel
