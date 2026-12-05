--!strict
-- Collines en terrasses autour de l'île (IMP-004, refaites en IMP-005 d'après Illustrations/egg3),
-- dans Map.Hills.
--   * Deux terrasses concentriques : face en terre à damier, rebord d'herbe 2 tons en dents irrégulières,
--     arbres cubiques sur le dessus. Les falaises (16 studs) sont trop hautes pour être sautées.
--   * Elles s'arrêtent au niveau du portail (StopZ) : le couloir de la forêt n'est pas longé.
--   * Barrière invisible, fermée : en haut des collines (BoundaryTopRadius), puis au nord le long du bord
--     de l'île (BoundaryRimRadius) jusqu'à la face extérieure des murs du couloir ; plus un bloc invisible
--     au-dessus de chaque mur du couloir.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local VegetationBuilder = require(script.Parent.VegetationBuilder)

local makePart = PartUtil.makePart

local HillsBuilder = {}

type Tier = typeof(MapConfig.Hills.Tiers[1])

-- Angle (radians, depuis le nord) en dessous duquel une terrasse s'arrête : son bord intérieur atteint StopZ.
local function stopAngle(tier: Tier): number
	return math.acos(math.clamp(-MapConfig.Hills.StopZ / tier.Inner, -1, 1))
end

local function segmentAngle(i: number): number
	return (i + 0.5) / MapConfig.Hills.Segments * math.pi * 2
end

-- Angle du centre du premier segment conservé (côté est) pour une terrasse.
local function firstKeptAngle(tier: Tier): number
	local limit = stopAngle(tier)
	for i = 0, MapConfig.Hills.Segments - 1 do
		local a = segmentAngle(i)
		if a >= limit then
			return a
		end
	end
	return limit
end

local function buildTier(tierIndex: number, tier: Tier, rng: Random, parent: Instance)
	local cfg = MapConfig.Hills
	local folder = Instance.new("Folder")
	folder.Name = "Tier" .. tierIndex
	local n = cfg.Segments
	local outer = tier.Inner + tier.Depth
	local width = 2 * outer * math.tan(math.pi / n) + 0.2 -- corde extérieure : pas de jour entre segments
	local r = tier.Inner + tier.Depth / 2
	local limit = stopAngle(tier)
	-- La face visible commence au sommet de la terrasse inférieure (ou au sol pour la première).
	local faceBottom = if tierIndex == 1 then -3 else cfg.Tiers[tierIndex - 1].Top
	local capBottom = tier.Top - cfg.CapMin
	local rowH = (capBottom - faceBottom) / cfg.DirtRows

	for i = 0, n - 1 do
		local a = segmentAngle(i)
		if a >= limit and a <= math.pi * 2 - limit then
			local base = CFrame.new(math.sin(a) * r, 0, -math.cos(a) * r) * CFrame.Angles(0, -a, 0)
			-- Pied caché sous la face visible.
			makePart({
				Name = "HillBase",
				Size = Vector3.new(width, faceBottom - cfg.Bottom, tier.Depth),
				CFrame = base * CFrame.new(0, (faceBottom + cfg.Bottom) / 2, 0),
				Color = cfg.DirtB,
			}, folder)
			-- Terre en damier.
			for row = 0, cfg.DirtRows - 1 do
				makePart({
					Name = "HillDirt",
					Size = Vector3.new(width, rowH, tier.Depth),
					CFrame = base * CFrame.new(0, faceBottom + (row + 0.5) * rowH, 0),
					Color = if (i + row + tierIndex) % 2 == 0 then cfg.DirtA else cfg.DirtB,
					Studs = true,
				}, folder)
			end
			-- Rebord d'herbe en dents : chaque dent descend plus ou moins bas sur la face.
			-- Un segment sur deux est surélevé de SeamOffset : les dessus des segments voisins se recouvrent
			-- (corde extérieure) et, à la même hauteur, ils « clignotaient » (z-fighting).
			local seam = (i % 2) * cfg.SeamOffset
			-- (1) Bande avant : les dents, en débord de CapLip devant la terre. Largeur = corde exacte à leur
			-- rayon : elles ne dépassent pas la jointure, donc ne passent jamais devant la terre du voisin.
			local lipFront = tier.Inner - cfg.CapLip
			local lipW = 2 * lipFront * math.tan(math.pi / n)
			-- Repère du segment : +Z local pointe vers le centre de l'île, donc z local = r − rayon voulu.
			local lipZ = r - (lipFront + cfg.LipDepth / 2)
			local subW = lipW / cfg.CapSubBlocks
			for k = 0, cfg.CapSubBlocks - 1 do
				local drop = cfg.CapDrops[rng:NextInteger(1, #cfg.CapDrops)]
				local h = cfg.CapMin + drop
				makePart({
					Name = "HillGrassLip",
					Size = Vector3.new(subW, h, cfg.LipDepth),
					CFrame = base * CFrame.new(-lipW / 2 + (k + 0.5) * subW, tier.Top + seam - h / 2, lipZ),
					Color = if (i * cfg.CapSubBlocks + k) % 2 == 0 then cfg.GrassA else cfg.GrassB,
					Studs = true,
				}, folder)
			end
			-- (2) Dalle d'herbe du dessus, en retrait derrière la bande avant. Corde extérieure (pas de jour) :
			-- sa face avant prolongée passe derrière celle du voisin (polygone convexe), donc reste cachée.
			local slabFront = lipFront + cfg.LipDepth
			local slabDepth = tier.Inner + tier.Depth - slabFront
			makePart({
				Name = "HillGrass",
				Size = Vector3.new(width, cfg.CapMin, slabDepth),
				CFrame = base * CFrame.new(0, tier.Top + seam - cfg.CapMin / 2, r - (slabFront + slabDepth / 2)),
				Color = if i % 2 == 0 then cfg.GrassA else cfg.GrassB,
				Studs = true,
			}, folder)
			-- Arbre cubique sur le dessus, au milieu de la terrasse.
			if i % tier.TreeEvery == 0 then
				local tr = tier.Inner + tier.Depth * rng:NextNumber(0.35, 0.65)
				local ta = a + rng:NextNumber(-0.02, 0.02)
				VegetationBuilder.makeTree(Vector3.new(math.sin(ta) * tr, tier.Top, -math.cos(ta) * tr), rng, folder)
			end
		end
	end
	folder.Parent = parent
end

local function buildBoundary(parent: Instance)
	local cfg = MapConfig.Hills
	local fg = MapConfig.ForestGate
	local folder = Instance.new("Folder")
	folder.Name = "Boundary"
	local height = cfg.BoundaryTop - cfg.BoundaryBottom
	local midY = (cfg.BoundaryTop + cfg.BoundaryBottom) / 2

	local function wall(pa: Vector3, pb: Vector3)
		local a = Vector3.new(pa.X, midY, pa.Z)
		local b = Vector3.new(pb.X, midY, pb.Z)
		local len = (b - a).Magnitude + cfg.BoundaryThickness -- recouvrement aux jonctions
		local p = makePart({
			Name = "BoundaryWall",
			Size = Vector3.new(cfg.BoundaryThickness, height, len),
			CFrame = CFrame.lookAt((a + b) / 2, b),
			Color = Color3.new(1, 1, 1),
			Transparency = 1,
			CastShadow = false,
		}, folder)
		p.CanQuery = false
	end
	local function polar(angle: number, radius: number): Vector3
		return Vector3.new(math.sin(angle) * radius, 0, -math.cos(angle) * radius)
	end
	local function arc(a0: number, a1: number, radius: number)
		local steps = math.max(1, math.ceil(math.deg(math.abs(a1 - a0)) / cfg.BoundaryArcStep))
		for s = 0, steps - 1 do
			wall(polar(a0 + (a1 - a0) * s / steps, radius), polar(a0 + (a1 - a0) * (s + 1) / steps, radius))
		end
	end

	-- Boucle fermée : mur du couloir (est) → bord de l'île → montée sur la colline → crête → redescente → mur ouest.
	local halfX = MapConfig.RunEntrance.AvenueWidth / 2 + fg.WallThickness
	local rimR, topR = cfg.BoundaryRimRadius, cfg.BoundaryTopRadius
	local aWall = math.asin(halfX / rimR) -- point du bord de l'île sur la face extérieure du mur du couloir
	local aHill = firstKeptAngle(cfg.Tiers[1]) -- milieu du premier segment de la terrasse basse
	arc(aWall, aHill, rimR)
	wall(polar(aHill, rimR), polar(aHill, topR))
	arc(aHill, math.pi * 2 - aHill, topR)
	wall(polar(-aHill, topR), polar(-aHill, rimR))
	arc(-aHill, -aWall, rimR)

	-- Au-dessus des murs du couloir : toute la largeur de la couronne, jusqu'en haut.
	local wallTop = fg.WallHeight + 2
	local length = fg.Length + 10
	local midZ = fg.StartZ - length / 2
	for _, side in { -1, 1 } do
		local x = side * (MapConfig.RunEntrance.AvenueWidth / 2 + fg.WallThickness / 2)
		local p = makePart({
			Name = "CorridorCap",
			Size = Vector3.new(fg.WallThickness + 1, cfg.BoundaryTop - wallTop, length),
			CFrame = CFrame.new(x, (cfg.BoundaryTop + wallTop) / 2, midZ),
			Color = Color3.new(1, 1, 1),
			Transparency = 1,
			CastShadow = false,
		}, folder)
		p.CanQuery = false
	end
	folder.Parent = parent
end

function HillsBuilder.build(map: Instance): Folder
	local cfg = MapConfig.Hills
	local rng = Random.new(cfg.Seed)
	local folder = Instance.new("Folder")
	folder.Name = "Hills"
	for i, tier in cfg.Tiers do
		buildTier(i, tier, rng, folder)
	end
	buildBoundary(folder)
	folder.Parent = map
	return folder
end

return HillsBuilder
