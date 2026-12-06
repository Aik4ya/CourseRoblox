--!strict
-- Végétation cubique légère du hub (IMP-003), dans Map.Vegetation. Voxel à studs depuis IMP-026
-- (art/blender/nature_props.py) : arbres ronds ou en étages, buissons à baies, rochers moussus, massifs de fleurs,
-- et un champignon lanterne lumineux par espace (touche « enchantée »). Les arbres des collines passent aussi par makeTree.
-- Placement calculé à partir des angles des terrains (graine fixe = rendu stable) :
--   * dans chaque espace entre deux terrains : un arbre, un buisson, un rocher, deux massifs de fleurs, un champignon ;
--   * de part et d'autre de l'allée nord : un arbre en retrait, un buisson, des fleurs.
-- Rien n'est posé sur les chemins, l'allée ou les terrains. Seuls les troncs (bloc invisible) et les rochers
-- ont une collision ; feuillage, buissons, fleurs et champignons sont traversables.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local VoxelModel = require(script.Parent.VoxelModel)
local VoxelProps = script.Parent.VoxelProps

local TREES: { VoxelModel.VoxelData } = { require(VoxelProps.RoundTree), require(VoxelProps.TierTree) }
local BushData = require(VoxelProps.Bush)
local RockData = require(VoxelProps.Rock)
local FlowersData = require(VoxelProps.Flowers)
local MushroomData = require(VoxelProps.MushroomLamp)

local VegetationBuilder = {}

local function pick<T>(list: { T }, rng: Random): T
	return list[rng:NextInteger(1, #list)]
end

-- Position au sol : angle depuis le nord (radians, sens horaire vu du dessus), rayon depuis le centre.
local function polar(angle: number, radius: number): Vector3
	return Vector3.new(math.sin(angle) * radius, 0, -math.cos(angle) * radius)
end

local function yawed(pos: Vector3, rng: Random): CFrame
	return CFrame.new(pos) * CFrame.Angles(0, rng:NextInteger(0, 3) * math.pi / 2, 0) -- quarts de tour : studs alignés
end

function VegetationBuilder.makeTree(pos: Vector3, rng: Random, parent: Instance): Model
	local cfg = MapConfig.Vegetation
	local s = rng:NextNumber(0.9, 1.2) * cfg.TreeScale
	-- Arbre rond le plus souvent, en étages une fois sur trois.
	local data = if rng:NextNumber() < cfg.TierTreeChance then TREES[2] else TREES[1]
	-- Une chance sur 5 d'avoir un arbre en fleurs (dernière couleur de la liste).
	local leaf = if rng:NextNumber() < 0.2 then cfg.LeafColors[#cfg.LeafColors] else cfg.LeafColors[rng:NextInteger(1, #cfg.LeafColors - 1)]
	local base = yawed(pos, rng)
	local tree = VoxelModel.build(data, s, base, parent, { CanCollide = false, CastShadow = true, Accent = leaf })
	tree.Name = "Tree"
	-- Les blocs voxel n'ont pas de collision : un bloc invisible pour le tronc.
	local trunk = PartUtil.makePart({
		Name = "Trunk",
		Size = Vector3.new(2, cfg.TrunkHeight, 2) * s,
		CFrame = base * CFrame.new(0, cfg.TrunkHeight * s / 2, 0),
		Color = Color3.new(1, 1, 1),
		Transparency = 1,
		CastShadow = false,
	}, tree)
	trunk.CanQuery = false
	tree.PrimaryPart = trunk
	return tree
end

local function makeBush(pos: Vector3, rng: Random, parent: Instance)
	local cfg = MapConfig.Vegetation
	local color = cfg.BushColor:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, 0.12))
	VoxelModel.build(BushData, rng:NextNumber(0.9, 1.1), yawed(pos, rng), parent, { CanCollide = false, Accent = color })
end

local function makeRock(pos: Vector3, rng: Random, parent: Instance)
	VoxelModel.build(RockData, rng:NextNumber(0.8, 1.3), yawed(pos, rng), parent)
end

local function makeFlowers(pos: Vector3, rng: Random, parent: Instance)
	local cfg = MapConfig.Vegetation
	VoxelModel.build(FlowersData, 1, yawed(pos, rng), parent, { CanCollide = false, Accent = pick(cfg.FlowerColors, rng) })
end

local function makeMushroom(pos: Vector3, rng: Random, parent: Instance)
	local cfg = MapConfig.Vegetation
	VoxelModel.build(MushroomData, cfg.MushroomScale, yawed(pos, rng), parent, { CanCollide = false, Accent = pick(cfg.MushroomColors, rng) })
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
		makeMushroom(polar(a - math.rad(9), 185), rng, folder) -- assez loin de la clôture du terrain voisin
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
