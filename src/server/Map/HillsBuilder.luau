--!strict
-- Collines arrondies autour de l'île + barrière invisible sur leur crête (IMP-004), dans Map.Hills.
--   * Anneau intérieur : sphères à demi enterrées, pied à InnerFootRadius, quelques arbres sur les pentes.
--   * Anneau extérieur : grandes sphères plus claires en arrière-plan (effet de vallée, masque l'horizon).
--   * Le couloir de la forêt reste dégagé : une colline qui le toucherait est réduite ou omise ;
--     une colline de fond ferme la vue derrière la lisière.
--   * Barrière : anneau de murs invisibles au niveau de la crête, raccordé aux murs du couloir,
--     plus un bloc invisible au-dessus de chaque mur du couloir (on ne peut pas y monter depuis une colline).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PartUtil = require(script.Parent.PartUtil)
local VegetationBuilder = require(script.Parent.VegetationBuilder)

local makePart = PartUtil.makePart

local HillsBuilder = {}

-- Boîte au sol du couloir de la forêt (murs compris), en X/Z.
local function corridorBox(): (number, number, number)
	local fg = MapConfig.ForestGate
	local halfX = MapConfig.RunEntrance.AvenueWidth / 2 + fg.WallThickness
	local zTop = fg.StartZ
	local zBottom = fg.StartZ - fg.Length - 10 -- lisière comprise
	return halfX, zTop, zBottom
end

local function distToCorridor(x: number, z: number): number
	local halfX, zTop, zBottom = corridorBox()
	local dx = math.max(math.abs(x) - halfX, 0)
	local dz = math.max(z - zTop, zBottom - z, 0)
	return math.sqrt(dx * dx + dz * dz)
end

local function makeHill(name: string, x: number, z: number, centerY: number, footRadius: number, color: Color3, parent: Instance): number
	-- footRadius = rayon de la colline au niveau du sol (y = 0) ; on en déduit le rayon de la sphère.
	local radius = math.sqrt(footRadius * footRadius + centerY * centerY)
	makePart({
		Name = name,
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * radius * 2,
		CFrame = CFrame.new(x, centerY, z),
		Color = color,
	}, parent)
	return radius
end

-- Un anneau de collines. Renvoie la liste des collines posées (pour y planter des arbres).
type Hill = { x: number, z: number, cy: number, r: number, foot: number }

local function buildRing(count: number, footInner: number, cy: number, rMin: number, rMax: number, colorAt: (number) -> Color3, rng: Random, parent: Instance): { Hill }
	local cfg = MapConfig.Hills
	local hills = {}
	for i = 0, count - 1 do
		local angle = (i + rng:NextNumber(-0.2, 0.2)) / count * math.pi * 2
		local r = rng:NextNumber(rMin, rMax)
		local foot = math.sqrt(r * r - cy * cy)
		-- Centre placé pour que le pied intérieur soit à footInner. Près du couloir, on réduit la colline
		-- (et on rapproche son centre pour garder le pied intérieur) jusqu'à ce qu'elle ne le touche plus.
		local x, z = 0, 0
		for _ = 1, 4 do
			local dist = footInner + foot
			x, z = math.sin(angle) * dist, -math.cos(angle) * dist
			local maxFoot = distToCorridor(x, z) - cfg.CorridorMargin
			if foot <= maxFoot then
				break
			end
			foot = maxFoot
		end
		if distToCorridor(x, z) - cfg.CorridorMargin < foot then
			foot = 0 -- toujours en conflit : omise
		end
		if foot >= 15 then
			local radius = makeHill("Hill", x, z, cy, foot, colorAt(i), parent)
			table.insert(hills, { x = x, z = z, cy = cy, r = radius, foot = foot })
		end
	end
	return hills
end

local function buildBoundary(parent: Instance)
	local cfg = MapConfig.Hills
	local fg = MapConfig.ForestGate
	local folder = Instance.new("Folder")
	folder.Name = "Boundary"

	local function invisible(name: string, size: Vector3, cf: CFrame)
		local p = makePart({ Name = name, Size = size, CFrame = cf, Color = Color3.new(1, 1, 1), Transparency = 1, CastShadow = false }, folder)
		p.CanQuery = false
	end

	-- Anneau de la crête, ouvert au nord exactement sur la largeur du couloir (raccord sur la face extérieure des murs).
	local R = cfg.BoundaryRadius
	local halfX = MapConfig.RunEntrance.AvenueWidth / 2 + fg.WallThickness
	local a0 = math.asin(halfX / R)
	local a1 = math.pi * 2 - a0
	local height = cfg.BoundaryTop - cfg.BoundaryBottom
	local midY = (cfg.BoundaryTop + cfg.BoundaryBottom) / 2
	for i = 0, cfg.BoundarySegments - 1 do
		local ta = a0 + (a1 - a0) * i / cfg.BoundarySegments
		local tb = a0 + (a1 - a0) * (i + 1) / cfg.BoundarySegments
		local pa = Vector3.new(math.sin(ta) * R, midY, -math.cos(ta) * R)
		local pb = Vector3.new(math.sin(tb) * R, midY, -math.cos(tb) * R)
		local len = (pb - pa).Magnitude + cfg.BoundaryThickness -- recouvrement aux jonctions
		invisible("BoundaryWall", Vector3.new(cfg.BoundaryThickness, height, len), CFrame.lookAt((pa + pb) / 2, pb))
	end

	-- Au-dessus des murs du couloir : toute la largeur de la couronne, jusqu'en haut.
	local wallTop = fg.WallHeight + 2
	local length = fg.Length + 10
	local midZ = fg.StartZ - length / 2
	for _, side in { -1, 1 } do
		local x = side * (MapConfig.RunEntrance.AvenueWidth / 2 + fg.WallThickness / 2)
		invisible("CorridorCap", Vector3.new(fg.WallThickness + 1, cfg.BoundaryTop - wallTop, length), CFrame.new(x, (cfg.BoundaryTop + wallTop) / 2, midZ))
	end
	folder.Parent = parent
end

function HillsBuilder.build(map: Instance): Folder
	local cfg = MapConfig.Hills
	local rng = Random.new(cfg.Seed)
	local folder = Instance.new("Folder")
	folder.Name = "Hills"

	local inner = buildRing(cfg.InnerCount, cfg.InnerFootRadius, cfg.InnerCenterY, cfg.InnerRadiusMin, cfg.InnerRadiusMax, function(i)
		return cfg.InnerColors[i % #cfg.InnerColors + 1]
	end, rng, folder)
	buildRing(cfg.OuterCount, cfg.OuterFootRadius, cfg.OuterCenterY, cfg.OuterRadiusMin, cfg.OuterRadiusMax, function()
		return cfg.OuterColor
	end, rng, folder)

	-- Colline de fond derrière la lisière du couloir.
	local _, _, zBottom = corridorBox()
	local backFoot = 90
	makeHill("BackHill", 0, zBottom - cfg.CorridorMargin - backFoot, cfg.OuterCenterY, backFoot, cfg.OuterColor, folder)

	-- Arbres cubiques sur la pente intérieure d'une colline sur TreeEvery, posés sur la surface.
	for i, h in inner do
		if i % cfg.TreeEvery == 0 then
			local toCenter = Vector3.new(-h.x, 0, -h.z).Unit
			local d = h.foot * 0.45
			local y = h.cy + math.sqrt(h.r * h.r - d * d) - 0.5
			VegetationBuilder.makeTree(Vector3.new(h.x, y, h.z) + toCenter * d, rng, folder)
		end
	end

	buildBoundary(folder)
	folder.Parent = map
	return folder
end

return HillsBuilder
