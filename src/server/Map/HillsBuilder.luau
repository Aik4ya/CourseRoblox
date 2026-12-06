--!strict
-- Collines en terrasses autour de l'île (IMP-004, refaites en IMP-005 d'après Illustrations/egg3),
-- dans Map.Hills.
--   * Deux terrasses concentriques : face en terre à damier, rebord d'herbe 2 tons en dents irrégulières,
--     arbres cubiques sur le dessus. Les falaises (16 studs) sont trop hautes pour être sautées.
--   * Au nord, elles ne s'ouvrent que sur la largeur de la ligne de départ (GapHalfWidth, IMP-012) :
--     chaque terrasse garde ses segments entièrement hors de l'ouverture, puis des blocs de raccord
--     alignés sur la piste comblent le reste jusqu'à x = ±GapHalfWidth. Ces blocs suivent l'arc de la
--     terrasse en escalier (pas de face plate plaquée) et la terrasse haute est en retrait de GapTierStep :
--     vus de la piste, les flancs descendent en gradins et la forêt se voit juste après la ligne.
--   * Barrière invisible, fermée : en haut des collines (BoundaryTopRadius) et, de chaque côté de
--     l'ouverture, un mur au-dessus du flanc côté piste.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local VegetationBuilder = require(script.Parent.VegetationBuilder)

local makePart = PartUtil.makePart

local HillsBuilder = {}

type Tier = typeof(MapConfig.Hills.Tiers[1])

local function segmentAngle(i: number): number
	return (i + 0.5) / MapConfig.Hills.Segments * math.pi * 2
end

local function segmentWidth(tier: Tier): number
	return 2 * (tier.Inner + tier.Depth) * math.tan(math.pi / MapConfig.Hills.Segments) + 0.2 -- corde extérieure : pas de jour
end

-- Demi-largeur de l'ouverture nord pour une terrasse : la terrasse haute est en retrait (gradins).
local function gapFor(tierIndex: number): number
	local cfg = MapConfig.Hills
	return cfg.GapHalfWidth + (tierIndex - 1) * cfg.GapTierStep
end

-- |x| du bord du segment le plus proche de l'axe nord, au rayon `radius`. Le segment est un bloc
-- tourné : ce bord est la ligne locale x = -largeur/2 (côté de l'axe).
local function nearEdgeX(a: number, radius: number, width: number): number
	return math.abs(math.sin(a)) * radius - width / 2 * math.abs(math.cos(a))
end

-- Un segment est gardé s'il est au sud de l'île, ou s'il reste entièrement hors de l'ouverture nord.
local function keepSegment(tierIndex: number, tier: Tier, a: number): boolean
	if math.cos(a) <= 0 then
		return true
	end
	return nearEdgeX(a, tier.Inner, segmentWidth(tier)) >= gapFor(tierIndex)
end

-- Angle (côté est) du premier segment gardé d'une terrasse.
local function firstKeptAngle(tierIndex: number, tier: Tier): number
	for i = 0, MapConfig.Hills.Segments - 1 do
		local a = segmentAngle(i)
		if keepSegment(tierIndex, tier, a) then
			return a
		end
	end
	error("HillsBuilder : aucun segment gardé")
end

local function buildTier(tierIndex: number, tier: Tier, rng: Random, parent: Instance): Folder
	local cfg = MapConfig.Hills
	local folder = Instance.new("Folder")
	folder.Name = "Tier" .. tierIndex
	local n = cfg.Segments
	local width = segmentWidth(tier)
	local r = tier.Inner + tier.Depth / 2
	-- La face visible commence au sommet de la terrasse inférieure (ou au sol pour la première).
	local faceBottom = if tierIndex == 1 then -3 else cfg.Tiers[tierIndex - 1].Top
	local capBottom = tier.Top - cfg.CapMin
	local rowH = (capBottom - faceBottom) / cfg.DirtRows

	for i = 0, n - 1 do
		local a = segmentAngle(i)
		if keepSegment(tierIndex, tier, a) then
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
	return folder
end

-- Flanc d'une terrasse contre l'ouverture nord (IMP-012), côté `side` (-1 ouest, 1 est).
-- Blocs alignés sur la piste, de x = gap jusqu'au premier segment gardé (recouvrement caché), sur la
-- profondeur de la terrasse (pas plus : la piste n'est pas longée par un mur), découpés
-- en tranches qui suivent l'arc de la terrasse en escalier. Même habillage que les segments : pied,
-- terre en damier, dalle d'herbe et dents d'herbe sur les faces visibles (côté piste et côté île).
-- Le dessus est décalé de SeamOffset / 2 : il ne clignote ni avec les segments à 0, ni avec ceux à SeamOffset.
local function buildFlank(tierIndex: number, tier: Tier, side: number, rng: Random, parent: Instance)
	local cfg = MapConfig.Hills
	local gap = gapFor(tierIndex)
	local width = segmentWidth(tier)
	local outer = tier.Inner + tier.Depth
	local backRadius = outer -- chaque flanc s'arrête au bord extérieur de sa terrasse : la forêt s'ouvre derrière
	local xEnd = nearEdgeX(firstKeptAngle(tierIndex, tier), outer, width) + 1
	-- Côté piste, la terrasse haute n'est pas posée sur la basse (retrait) : sa face en terre part du sol,
	-- avec autant de rangées par terrasse que les segments.
	local faceBottom = -3
	local rows = cfg.DirtRows * tierIndex
	local top = tier.Top + cfg.SeamOffset / 2
	local capBottom = top - cfg.CapMin
	local rowH = (capBottom - faceBottom) / rows
	local slices = math.max(1, math.ceil((xEnd - gap) / 6))
	local sliceW = (xEnd - gap) / slices

	local function tooth(cf: CFrame, size: Vector3, k: number, folder: Instance)
		makePart({
			Name = "HillGrassLip",
			Size = size,
			CFrame = cf,
			Color = if k % 2 == 0 then cfg.GrassA else cfg.GrassB,
			Studs = true,
		}, folder)
	end

	local folder = Instance.new("Folder")
	folder.Name = "Flank" .. (if side < 0 then "West" else "East")
	for k = 0, slices - 1 do
		local xa = gap + k * sliceW
		local xb = xa + sliceW
		local xc = side * (xa + xb) / 2
		local front = -math.sqrt(tier.Inner ^ 2 - xa ^ 2) -- bord de l'arc le plus au sud de la tranche
		local back = -math.sqrt(backRadius ^ 2 - xa ^ 2)
		local depth = front - back
		local zc = (front + back) / 2
		makePart({
			Name = "HillBase",
			Size = Vector3.new(sliceW, faceBottom - cfg.Bottom, depth),
			CFrame = CFrame.new(xc, (faceBottom + cfg.Bottom) / 2, zc),
			Color = cfg.DirtB,
		}, folder)
		-- Terre en damier, en blocs de GapCheckLength le long de la piste.
		local pieces = math.max(1, math.floor(depth / cfg.GapCheckLength + 0.5))
		local pieceL = depth / pieces
		for j = 0, pieces - 1 do
			for row = 0, rows - 1 do
				makePart({
					Name = "HillDirt",
					Size = Vector3.new(sliceW, rowH, pieceL),
					CFrame = CFrame.new(xc, faceBottom + (row + 0.5) * rowH, front - (j + 0.5) * pieceL),
					Color = if (j + row + k + tierIndex) % 2 == 0 then cfg.DirtA else cfg.DirtB,
					Studs = true,
				}, folder)
			end
		end
		makePart({
			Name = "HillGrass",
			Size = Vector3.new(sliceW, cfg.CapMin, depth),
			CFrame = CFrame.new(xc, top - cfg.CapMin / 2, zc),
			Color = if k % 2 == 0 then cfg.GrassA else cfg.GrassB,
			Studs = true,
		}, folder)
		-- Dents d'herbe sur la face côté île (sud).
		local teeth = math.max(1, math.floor(sliceW / 2 + 0.5))
		local toothW = sliceW / teeth
		for t = 0, teeth - 1 do
			local h = cfg.CapMin + cfg.CapDrops[rng:NextInteger(1, #cfg.CapDrops)]
			local x = side * (xa + (t + 0.5) * toothW)
			tooth(CFrame.new(x, top - h / 2, front + cfg.CapLip - cfg.LipDepth / 2), Vector3.new(toothW, h, cfg.LipDepth), k + t, folder)
		end
		-- Face côté piste (première tranche) : dents sur toute la longueur.
		if k == 0 then
			local count = math.max(1, math.floor(depth / 4 + 0.5))
			local l = depth / count
			for t = 0, count - 1 do
				local h = cfg.CapMin + cfg.CapDrops[rng:NextInteger(1, #cfg.CapDrops)]
				local x = side * (gap - cfg.CapLip + cfg.LipDepth / 2)
				tooth(CFrame.new(x, top - h / 2, front - (t + 0.5) * l), Vector3.new(cfg.LipDepth, h, l), t, folder)
			end
		end
	end
	-- Un arbre sur le flanc, en retrait du bord côté piste.
	local tx = side * (gap + math.min(xEnd - gap, 14) * rng:NextNumber(0.5, 0.8))
	local frontZ = -math.sqrt(tier.Inner ^ 2 - gap ^ 2)
	local backZ = -math.sqrt(backRadius ^ 2 - gap ^ 2)
	local tz = frontZ + (backZ - frontZ) * rng:NextNumber(0.3, 0.6)
	VegetationBuilder.makeTree(Vector3.new(tx, top, tz), rng, folder)
	folder.Parent = parent
end

local function buildBoundary(parent: Instance)
	local cfg = MapConfig.Hills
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

	-- Boucle fermée : crête des collines tout autour, puis, de chaque côté de l'ouverture nord, un mur
	-- au-dessus du flanc côté piste (face intérieure en x = ±GapHalfWidth), du pied de la colline à la crête.
	local topR = cfg.BoundaryTopRadius
	local x = cfg.GapHalfWidth + cfg.BoundaryThickness / 2
	local aTop = math.asin(x / topR)
	arc(aTop, math.pi * 2 - aTop, topR)
	local frontZ = -math.sqrt(cfg.Tiers[1].Inner ^ 2 - cfg.GapHalfWidth ^ 2)
	for _, side in { -1, 1 } do
		-- Départ en retrait d'une demi-épaisseur : le recouvrement du mur ne dépasse pas sur la pelouse.
		wall(Vector3.new(side * x, 0, frontZ - cfg.BoundaryThickness / 2), polar(side * aTop, topR))
	end
	folder.Parent = parent
end

function HillsBuilder.build(map: Instance): Folder
	local cfg = MapConfig.Hills
	local rng = Random.new(cfg.Seed)
	local folder = Instance.new("Folder")
	folder.Name = "Hills"
	for i, tier in cfg.Tiers do
		local tierFolder = buildTier(i, tier, rng, folder)
		for _, side in { -1, 1 } do
			buildFlank(i, tier, side, rng, tierFolder)
		end
	end
	buildBoundary(folder)
	folder.Parent = map
	return folder
end

return HillsBuilder
