--!strict
-- Affichage de la voie céleste (IMP-180). Client uniquement ; les règles sont dans SkyPath et RunnerController.
-- D'en bas, on ne voit que le tremplin (un petit îlot fléché). Si le joueur le prend, des îlots flottants (sol et herbe de la zone, roche
-- dessous, obstacles de la zone) descendent du ciel pendant la propulsion ; les suivants sont construits au-delà de
-- l'horizon, donc jamais sous ses yeux. Ils s'écroulent derrière lui, et s'il tombe.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BiomeManager = require(ReplicatedStorage.Shared.Run.BiomeManager)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local SkyPath = require(ReplicatedStorage.Shared.Run.SkyPath)
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)

local SkyPathView = {}
SkyPathView.__index = SkyPathView

type Bend = (CFrame, number) -> CFrame
type Piece = { Part: BasePart, Offset: CFrame }
type Block = {
	Flat: CFrame, -- place à plat
	At: number, -- distance du bord avant (studs)
	Last: number, -- distance du bord arrière
	Spring: boolean, -- tremplin : disparaît quand le joueur est monté
	Build: () -> { Piece },
	Pieces: { Piece }?, -- construit seulement à l'approche
	Fallen: number?, -- s depuis qu'il s'en va
	Drop: number?, -- s depuis qu'il descend du ciel
}
type Kit = { Lanes: { BasePart }, Ground: BasePart } -- morceaux du socle de la zone

export type SkyPathView = typeof(setmetatable(
	{} :: { Done: boolean, _folder: Folder, _blocks: { Block }, _missedAt: number, _since: number, _parts: { BasePart }, _cframes: { CFrame } },
	SkyPathView
))

local VIEW = 480 -- studs : au-delà de l'horizon (courbure du monde)
local SPRING_VIEW = 650 -- idem pour les colonnes de lumière, plus hautes
local LEAVE = 0.8 -- s
local DROP, DROP_HEIGHT = 0.45, 70 -- s, studs : descente du ciel pendant la propulsion
local BATCH = 8 -- dalles construites par image, les plus proches d'abord : pas de saccade
local MAX_LENGTH = 25 -- studs : plus longue pièce (courbure du monde)
local RIM = 1.5 -- studs d'herbe autour du sol
local ARROW, BEAM = Color3.fromRGB(255, 190, 40), Color3.fromRGB(255, 225, 120)
local FLOWER = Color3.fromRGB(255, 120, 165) -- fleurs du tremplin

-- Décor du tremplin, propre à chaque zone : modèles de la zone (nom, hauteur en studs), dans l'ordre de SPRING_SPOTS.
local SPRING_PROPS: { [string]: { Module: string, List: { { any } } } } = {
	Forest = { Module = "ForestProps", List = { { "TreeRoundA", 5 }, { "Mushrooms", 2 }, { "Flowers", 1.6 } } },
	Desert = { Module = "DesertProps", List = { { "SaguaroA", 5 }, { "DesertCrystal", 2.4 }, { "Pots", 1.6 } } },
	Volcano = { Module = "VolcanoProps", List = { { "ObsidianSpire", 4.6 }, { "FireFlower", 2.4 }, { "EmberBush", 1.6 } } },
	AshDesert = { Module = "AshProps", List = { { "DeadTree1", 5 }, { "AshLily", 2.4 }, { "BurntStump", 1.6 } } },
	Highlands = { Module = "HighlandsProps", List = { { "Hoodoo1", 5 }, { "Cairn2", 2.6 }, { "Shrub3", 1.6 } } },
	MountainForest = { Module = "MountainForestProps", List = { { "CrystalTrunk2", 5 }, { "MfPlant2", 2.6 }, { "MfBush3", 1.7 } } },
	SnowMountains = { Module = "SnowMountainsProps", List = { { "SnPine1", 5.4 }, { "SnPlant2", 2.6 }, { "SnBush2", 1.7 } } },
	IceKingdom = { Module = "IceKingdomProps", List = { { "IkLamp1", 5 }, { "IceColumn1", 2.8 }, { "IkLamp2", 2.4 } } },
	ThawedRuins = { Module = "ThawedRuinsProps", List = { { "RuBit3", 4.4 }, { "RuBit1", 2.6 }, { "RuGrass2", 1.6 } } },
	AncientJungle = { Module = "AncientJungleProps", List = { { "PitcherPlant1", 5 }, { "AjPlant2", 2.8 }, { "AjBush2", 1.7 } } },
}
local SPRING_SPOTS = { Vector3.new(-3.4, 0.75, -1.8), Vector3.new(3.4, 0.75, -1.4), Vector3.new(3.2, 0.75, 2.4) } -- coins : la flèche reste dégagée

local function freeze(part: BasePart)
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
end

local function makePart(parent: Instance, size: Vector3, color: Color3, transparency: number?): BasePart
	local part = Instance.new("Part")
	freeze(part)
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Size, part.Color, part.Material = size, color, Enum.Material.SmoothPlastic
	if transparency then
		part.Transparency, part.Material, part.CastShadow = transparency, Enum.Material.Neon, false
	end
	part.CFrame = RunConfig.ParkingCFrame
	part.Parent = parent
	return part
end

-- Morceaux du socle de la zone : le sol de chaque voie et l'herbe (ou le sable, la neige…) du bord.
local function kitOf(def: any): Kit
	local shell = def.buildShell()
	local lanes: { BasePart } = {}
	local ground: BasePart? = nil
	for _, part in shell:GetChildren() do
		if part:IsA("BasePart") then
			if part.Name == "Lane" and #lanes < RunConfig.LaneCount then
				freeze(part)
				table.insert(lanes, part)
				part.Parent = nil
			elseif part.Name == "GroundNear" and not ground then
				freeze(part)
				ground = part
				part.Parent = nil
			end
		end
	end
	shell:Destroy()
	assert(ground and #lanes == RunConfig.LaneCount, "SkyPathView : socle incomplet")
	return { Lanes = lanes, Ground = ground }
end

function SkyPathView.new(parent: Instance, path: SkyPath.Path): SkyPathView
	local folder = Instance.new("Folder")
	folder.Name = "SkyPath"
	local found = BiomeManager.getDef(path.BiomeId)
	assert(found, `SkyPathView : biome « {path.BiomeId} » inconnu`)
	local def: any = found
	local known: Kit? = nil
	local function kit(): Kit
		local k = known or kitOf(def)
		known = k
		return k
	end
	local cliff: Color3 = def.Colors.Cliff

	local blocks: { Block } = {}
	local rng = Random.new(path.Spring.At)
	local function add(x: number, top: number, at: number, from: number, to: number, spring: boolean, build: () -> { Piece })
		local flat = CFrame.new(x, RunConfig.FloorTop + top, RunConfig.StartLineZ - at)
		table.insert(blocks, { Flat = flat, At = from, Last = to, Spring = spring, Build = build })
	end

	-- Une dalle d'îlot : `left`, `right`, `front` (côté joueur) et `back` disent quels bords donnent sur le vide.
	local function tile(lane: number, from: number, to: number, left: boolean, right: boolean, front: boolean, back: boolean)
		local length = to - from
		add(RunConfig.laneX(lane), SkyPath.Height, (from + to) / 2, from, to, false, function()
			local k = kit()
			local pieces: { Piece } = {}
			local function put(part: BasePart, offset: CFrame)
				part.Parent = folder
				table.insert(pieces, { Part = part, Offset = offset })
			end
			local function grass(size: Vector3, offset: CFrame)
				local part = k.Ground:Clone()
				part.Size = size
				put(part, offset)
			end
			local W = RunConfig.LaneWidth
			-- Herbe, puis le sol de la voie, en retrait des bords libres.
			grass(Vector3.new(W, 2.4, length), CFrame.new(0, -1.4, 0))
			local x0, x1 = -W / 2 + (if left then RIM else 0), W / 2 - (if right then RIM else 0)
			local z0, z1 = length / 2 - (if front then RIM else 0), -length / 2 + (if back then RIM else 0)
			local floor = k.Lanes[lane]:Clone()
			floor.Size = Vector3.new(x1 - x0, 1, z0 - z1)
			put(floor, CFrame.new((x0 + x1) / 2, -0.5, (z0 + z1) / 2))
			-- Bords libres irréguliers.
			for side, free in { [-1] = left, [1] = right } do
				if free then
					for half = -1, 1, 2 do
						local l = rng:NextNumber(0.2, 0.4) * length
						grass(Vector3.new(rng:NextNumber(1.5, 3.5), 2, l), CFrame.new(side * W / 2, -1.5, half * length / 4 + rng:NextNumber(-1, 1)))
					end
					if rng:NextNumber() < 0.45 then -- buisson au bord, hors du passage
						local s = rng:NextNumber(1.4, 2.2)
						grass(Vector3.new(s, s, s), CFrame.new(side * (W / 2 + 0.3), s / 2 - 0.6, rng:NextNumber(-0.35, 0.35) * length) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0))
					end
				end
			end
			for dir, free in { [1] = front, [-1] = back } do
				if free then
					grass(Vector3.new(rng:NextNumber(5, 7.5), 2, 3), CFrame.new(rng:NextNumber(-1, 1), -1.5, dir * length / 2))
				end
			end
			-- Roche, de plus en plus étroite.
			local depth = -2.6
			for i, layer in { { 0.92, 0.94 }, { 0.66, 0.68 }, { 0.36, 0.4 } } do
				local h = rng:NextNumber(2, 3)
				put(
					makePart(folder, Vector3.new(W * layer[1], h, length * layer[2]), cliff:Lerp(Color3.new(), 0.07 * (i - 1))),
					CFrame.new(rng:NextNumber(-0.4, 0.4) * i, depth - h / 2, rng:NextNumber(-0.4, 0.4) * i)
				)
				depth -= h
			end
			return pieces
		end)
	end

	-- Tremplin : un petit îlot de la zone, surmonté d'une flèche vers le haut.
	local spring = path.Spring
	add(RunConfig.laneX(spring.Lane), SkyPath.SpringHeight, spring.At, spring.At, spring.At, true, function()
		local k = kit()
		local pieces: { Piece } = {}
		local function put(part: BasePart, size: Vector3, offset: CFrame)
			part.Size = size
			part.Parent = folder
			table.insert(pieces, { Part = part, Offset = offset })
		end
		local function rock(size: Vector3, offset: CFrame, dark: number)
			put(makePart(folder, size, cliff:Lerp(Color3.new(), dark)), size, offset)
		end
		put(k.Ground:Clone(), Vector3.new(9.4, 1.6, 6.4), CFrame.identity)
		put(k.Ground:Clone(), Vector3.new(7, 1.6, 8.6), CFrame.new(0, -0.05, 0))
		put(k.Lanes[spring.Lane]:Clone(), Vector3.new(4, 0.4, 5.5), CFrame.new(0, 0.75, 0.5))
		-- Roche irrégulière, et deux éclats qui flottent à côté.
		rock(Vector3.new(7.6, 1, 5.2), CFrame.new(0, -1.2, 0), 0)
		rock(Vector3.new(5.4, 1, 6.8), CFrame.new(0.2, -1.25, 0), 0.06)
		rock(Vector3.new(4.2, 0.9, 3.8), CFrame.new(-0.4, -2, 0.2), 0.12)
		rock(Vector3.new(1.8, 0.7, 1.8), CFrame.new(1.9, -2, -0.6), 0.16)
		for _, shard in { { -6, -0.4, 0.6 }, { 5.9, 0.6, -1.4 } } do
			local at = CFrame.new(shard[1], shard[2], shard[3])
			put(k.Ground:Clone(), Vector3.new(1.5, 0.5, 1.5), at * CFrame.new(0, 0.6, 0))
			rock(Vector3.new(1.2, 0.8, 1.2), at, 0.06)
		end
		local props = SPRING_PROPS[path.BiomeId]
		if props then
			local models = (require :: any)(ReplicatedStorage.Shared.Run.Biomes:FindFirstChild(props.Module))
			for i, entry in props.List do
				local data = models[entry[1]]
				local model = VoxelModel.build(data, entry[2] / data.Size.Y, CFrame.new(SPRING_SPOTS[i]), folder, { CanCollide = false, Accent = FLOWER })
				for _, d in model:GetDescendants() do
					if d:IsA("BasePart") then
						freeze(d)
						table.insert(pieces, { Part = d, Offset = d.CFrame })
					end
				end
			end
		end
		put(makePart(folder, Vector3.one, ARROW), Vector3.new(2, 3, 1.2), CFrame.new(0, 2.5, 0))
		for _, side in { -1, 1 } do
			local wedge = Instance.new("WedgePart")
			freeze(wedge)
			wedge.Color, wedge.Material = ARROW, Enum.Material.SmoothPlastic
			put(wedge, Vector3.new(1.2, 3.2, 2.8), CFrame.new(side * 1.4, 5.6, 0) * CFrame.Angles(0, -side * math.pi / 2, 0))
		end
		put(makePart(folder, Vector3.one, BEAM, 0.85), Vector3.new(6, 160, 6), CFrame.new(0, 90, 0))
		return pieces
	end)
	for i, r in path.Rows do
		local before, after = path.Rows[i - 1], path.Rows[i + 1]
		local joinedBefore = before ~= nil and r.From - before.To < 0.1
		local joinedAfter = after ~= nil and after.From - r.To < 0.1
		local count = math.ceil((r.To - r.From) / MAX_LENGTH)
		local step = (r.To - r.From) / count
		for lane in r.Lanes do
			for c = 1, count do
				local a = r.From + (c - 1) * step
				local front = c == 1 and not (joinedBefore and before.Lanes[lane])
				local back = c == count and not (joinedAfter and after.Lanes[lane])
				tile(lane, a, a + step, not r.Lanes[lane - 1], not r.Lanes[lane + 1], front, back)
			end
		end
	end
	for i, o in path.Obstacles do
		add(RunConfig.laneX(o.Lane), SkyPath.Height, o.At, o.At, o.At + 8, false, function()
			local model = def.buildObstacle(o.Type, 1, Random.new(i))
			local pivot = model:GetPivot()
			local pieces: { Piece } = {}
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					freeze(d)
					table.insert(pieces, { Part = d, Offset = pivot:ToObjectSpace(d.CFrame) })
				end
			end
			model.Parent = folder
			return pieces
		end)
	end
	folder.Parent = parent
	return setmetatable({
		Done = false,
		_folder = folder,
		_blocks = blocks,
		_missedAt = path.Spring.At + 10,
		_since = 0,
		_parts = {},
		_cframes = {},
	}, SkyPathView)
end

-- `sky` : le joueur est sur la voie ; `gone` : il en est tombé ou redescendu.
function SkyPathView.update(self: SkyPathView, dt: number, dist: number, sky: boolean, gone: boolean, bend: Bend, z0: number)
	if self.Done then
		return
	end
	local missed = not sky and not gone and dist > self._missedAt
	if sky then
		self._since += dt
	end
	local built = 0
	for _, b in self._blocks do
		if built >= BATCH then
			break
		elseif not b.Pieces and not gone and not missed and (if b.Spring then not sky and dist > b.At - SPRING_VIEW else sky and dist > b.At - VIEW) then
			b.Pieces = b.Build()
			b.Drop = if not b.Spring and self._since < 1 then 0 else nil
			built += 1
		end
	end
	local parts, cframes = self._parts, self._cframes
	table.clear(parts)
	table.clear(cframes)
	for i = #self._blocks, 1, -1 do
		local b = self._blocks[i]
		local pieces = b.Pieces
		local expired = false
		if not pieces and (gone or missed or (sky and b.Spring)) then
			expired = true -- ne servira plus
		end
		if pieces then
			if not b.Fallen and (gone or missed or dist > b.Last + 4 or (b.Spring and sky)) then
				b.Fallen = 0
			end
			local flat = b.Flat
			local drop = b.Drop
			if drop then
				drop += dt
				b.Drop = if drop < DROP then drop else nil
				flat += Vector3.new(0, DROP_HEIGHT * (1 - math.min(1, drop / DROP)) ^ 2, 0)
			end
			local fallen = b.Fallen
			if fallen then
				fallen += dt
				b.Fallen = fallen
				expired = fallen > LEAVE
				flat += Vector3.new(0, -45 * fallen * fallen, 0)
			end
			if expired then
				for _, piece in pieces do
					piece.Part:Destroy()
				end
			else
				local cf = bend(flat, z0)
				for _, piece in pieces do
					table.insert(parts, piece.Part)
					table.insert(cframes, cf * piece.Offset)
				end
			end
		end
		if expired then
			table.remove(self._blocks, i)
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
	if #self._blocks == 0 then
		self:Destroy()
	end
end

function SkyPathView.Destroy(self: SkyPathView)
	self.Done = true
	self._folder:Destroy()
end

return SkyPathView
