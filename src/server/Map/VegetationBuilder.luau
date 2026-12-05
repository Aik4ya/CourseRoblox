--!strict
-- Végétation cubique légère du hub (IMP-003), dans Map.Vegetation.
-- Placement calculé à partir des angles des terrains (graine fixe = rendu stable) :
--   * dans chaque espace entre deux terrains : un arbre, un buisson, un rocher, deux massifs de fleurs ;
--   * de part et d'autre de l'allée nord : un arbre en retrait, un buisson, des fleurs.
-- Rien n'est posé sur les chemins, l'allée ou les terrains. Seuls les troncs et les gros rochers
-- ont une collision ; feuillage, buissons et fleurs sont traversables et sans ombre.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)

local VegetationBuilder = {}

local function pick<T>(list: { T }, rng: Random): T
	return list[rng:NextInteger(1, #list)]
end

-- Position au sol : angle depuis le nord (radians, sens horaire vu du dessus), rayon depuis le centre.
local function polar(angle: number, radius: number): Vector3
	return Vector3.new(math.sin(angle) * radius, 0, -math.cos(angle) * radius)
end

function VegetationBuilder.makeTree(pos: Vector3, rng: Random, parent: Instance): Model
	local cfg = MapConfig.Vegetation
	local tree = Instance.new("Model")
	tree.Name = "Tree"
	local s = rng:NextNumber(0.9, 1.2)
	local trunkH = 8 * s
	local yaw = CFrame.Angles(0, rng:NextNumber(0, math.pi / 2), 0)
	local base = CFrame.new(pos) * yaw
	-- Une chance sur 5 d'avoir un arbre en fleurs (dernière couleur de la liste).
	local leaf = if rng:NextNumber() < 0.2 then cfg.LeafColors[#cfg.LeafColors] else cfg.LeafColors[rng:NextInteger(1, #cfg.LeafColors - 1)]

	tree.PrimaryPart = PartUtil.makePart({
		Name = "Trunk",
		Size = Vector3.new(2.5, trunkH, 2.5) * Vector3.new(s, 1, s),
		CFrame = base * CFrame.new(0, trunkH / 2, 0),
		Color = cfg.TrunkColor,
	}, tree)
	PartUtil.makeDecor({
		Name = "Leaves",
		Size = Vector3.new(10, 7, 10) * s,
		CFrame = base * CFrame.new(0, trunkH + 3 * s, 0),
		Color = leaf,
		Studs = true,
		CastShadow = true, -- grosse masse : l'ombre ancre l'arbre au sol
	}, tree)
	PartUtil.makeDecor({
		Name = "LeavesTop",
		Size = Vector3.new(6, 4, 6) * s,
		CFrame = base * CFrame.new(1 * s, trunkH + 8 * s, -1 * s),
		Color = leaf,
		Studs = true,
	}, tree)
	tree.Parent = parent
	return tree
end

local function makeBush(pos: Vector3, rng: Random, parent: Instance)
	local cfg = MapConfig.Vegetation
	local bush = Instance.new("Model")
	bush.Name = "Bush"
	local base = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, math.pi / 2), 0)
	for i, offset in { Vector3.new(0, 0, 0), Vector3.new(3, 0, 1.5), Vector3.new(-2, 0, -2) } do
		local size = if i == 1 then Vector3.new(5, 3.5, 5) else Vector3.new(3.5, 2.5, 3.5)
		PartUtil.makeDecor({
			Name = "BushBlock",
			Size = size,
			CFrame = base * CFrame.new(offset + Vector3.new(0, size.Y / 2, 0)),
			Color = cfg.BushColor:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, 0.12)),
			Studs = true,
		}, bush)
	end
	bush.Parent = parent
end

local function makeRock(pos: Vector3, rng: Random, parent: Instance)
	local cfg = MapConfig.Vegetation
	local rock = Instance.new("Model")
	rock.Name = "Rock"
	local s = rng:NextNumber(0.8, 1.3)
	local base = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0)
	PartUtil.makePart({
		Name = "RockBlock",
		Size = Vector3.new(5, 3.5, 4) * s,
		CFrame = base * CFrame.new(0, 1.5 * s, 0) * CFrame.Angles(0, 0, math.rad(8)),
		Color = cfg.RockColor,
	}, rock)
	PartUtil.makeDecor({
		Name = "RockBlockSmall",
		Size = Vector3.new(2.5, 2, 2.5) * s,
		CFrame = base * CFrame.new(3.5 * s, 1 * s, 1 * s) * CFrame.Angles(0, math.rad(30), 0),
		Color = cfg.RockColor:Lerp(Color3.new(1, 1, 1), 0.15),
	}, rock)
	rock.Parent = parent
end

local function makeFlowers(pos: Vector3, rng: Random, parent: Instance)
	local cfg = MapConfig.Vegetation
	local bed = Instance.new("Model")
	bed.Name = "Flowers"
	local color = pick(cfg.FlowerColors, rng)
	for _ = 1, 4 do
		local p = pos + Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3))
		local h = rng:NextNumber(1.2, 2)
		PartUtil.makeDecor({
			Name = "Stem",
			Size = Vector3.new(0.3, h, 0.3),
			CFrame = CFrame.new(p + Vector3.new(0, h / 2, 0)),
			Color = cfg.StemColor,
		}, bed)
		PartUtil.makeDecor({
			Name = "Bloom",
			Size = Vector3.new(1, 1, 1),
			CFrame = CFrame.new(p + Vector3.new(0, h + 0.4, 0)) * CFrame.Angles(0, math.rad(45), 0),
			Color = color,
		}, bed)
	end
	bed.Parent = parent
end

-- Angles des espaces entre terrains : milieu entre deux terrains voisins, sauf l'ouverture nord (allée).
local function gapAngles(plotAngles: { number }): { number }
	local gaps = {}
	for i = 1, #plotAngles do
		local a = plotAngles[i]
		local b = if i < #plotAngles then plotAngles[i + 1] else plotAngles[1] + math.pi * 2
		local mid = (a + b) / 2
		if math.abs(math.cos(mid) - 1) > 1e-3 then -- mid ≠ nord
			table.insert(gaps, mid)
		end
	end
	return gaps
end

function VegetationBuilder.build(map: Instance, plotAngles: { number }): Folder
	local cfg = MapConfig.Vegetation
	local rng = Random.new(cfg.Seed)
	local folder = Instance.new("Folder")
	folder.Name = "Vegetation"

	local jitter = math.rad(3)
	for _, a in gapAngles(plotAngles) do
		VegetationBuilder.makeTree(polar(a + rng:NextNumber(-jitter, jitter), 222), rng, folder)
		makeBush(polar(a + math.rad(5), 200), rng, folder)
		makeRock(polar(a - math.rad(4), 243), rng, folder)
		makeFlowers(polar(a, 160), rng, folder)
		makeFlowers(polar(a, 100), rng, folder)
	end

	-- Abords de l'allée nord, à mi-chemin entre l'allée et le premier terrain de chaque côté.
	local flank = math.rad(MapConfig.PlotRing.FirstAngle / 2)
	for _, side in { -1, 1 } do
		VegetationBuilder.makeTree(polar(side * flank, 225), rng, folder)
		makeBush(polar(side * flank, 120), rng, folder)
		makeFlowers(polar(side * flank, 170), rng, folder)
	end

	folder.Parent = map
	return folder
end

return VegetationBuilder
