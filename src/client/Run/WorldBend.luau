--!strict
-- « Monde courbé » du parcours (IMP-009). Client uniquement, purement visuel.
--
-- Roblox ne permet pas de déformer l'image (pas de shader, aucun effet de lentille). Pour obtenir
-- un horizon arrondi, c'est la géométrie qui est courbée : chaque image, les pièces du parcours
-- situées à plus de BendStart studs du joueur sont abaissées et inclinées en s'éloignant, devant
-- (rayon BendRadius) et plus fortement sur les côtés (BendSideFactor). L'horizon s'arrondit et la
-- suite du monde disparaît derrière la courbe.
--
-- Chaque pièce reste rigide (le socle est découpé en tronçons de BendStrip studs) ; les pièces
-- sont regroupées par tronçon pour sauter d'un coup celles qui sont près du joueur (à plat) et
-- espacer la mise à jour de celles qui sont sous l'horizon. Un seul appel workspace:BulkMoveTo
-- par image. Les collisions (boîtes logiques calculées depuis le plan) ne sont pas concernées.
--
-- Avant qu'un segment retourne dans sa réserve, ses pièces reprennent leur position d'origine
-- (remove), pour que le modèle garde sa forme quand il sera réutilisé.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local SegmentManager = require(script.Parent.SegmentManager)

type Segment = SegmentManager.Segment

type Bucket = {
	Z: number, -- z (monde, à plat) du point de référence du tronçon, sur le sol
	Parts: { BasePart },
	Bases: { CFrame }, -- position d'origine (à plat)
	Rels: { CFrame }, -- position relative au point du sol sous le centre (précalculée)
	Xs: { number },
	Zs: { number },
	MaxX: number, -- plus grand |x| des pièces du tronçon
	Flat: boolean, -- pièces actuellement à leur position d'origine
}

type Entry = { Buckets: { Bucket } }

local WorldBend = {}
WorldBend.__index = WorldBend

export type WorldBend = typeof(setmetatable(
	{} :: {
		Strength: number, -- 0 = à plat, 1 = courbure complète
		-- Centre latéral de la piste suivie à une hauteur z (bifurcation, IMP-016) : la piste du joueur
		-- reste droite, l'autre plonge comme un bord. nil = x = 0.
		CenterAt: ((number) -> number)?,
		Moved: number, -- pièces déplacées à la dernière image (mesure)
		Cost: number, -- durée de la dernière mise à jour, en secondes (mesure)
		MoveCost: number, -- dont l'appel BulkMoveTo
		_entries: { [Segment]: Entry },
		_frame: number,
		_parts: { BasePart },
		_cframes: { CFrame },
	},
	WorldBend
))

function WorldBend.new(): WorldBend
	return setmetatable({ Strength = 0, CenterAt = nil, Moved = 0, Cost = 0, MoveCost = 0, _entries = {}, _frame = 0, _parts = {}, _cframes = {} }, WorldBend)
end

local function collect(model: Model, out: { BasePart })
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(out, d)
		end
	end
end

-- À appeler juste après l'installation d'un segment (pièces encore à plat).
function WorldBend.add(self: WorldBend, segment: Segment)
	if self._entries[segment] then
		return
	end
	local parts: { BasePart } = {}
	collect(segment.Shell, parts)
	collect(segment.Decor, parts)
	for _, model in segment.Obstacles do
		-- Obstacles animés (rocher roulant, IMP-014) : déplacés et courbés par TrackGenerator.animate.
		if not model:GetAttribute("Dynamic") then
			collect(model, parts)
		end
	end
	local strip = RunConfig.BendStrip
	local startZ = RunConfig.segmentStartZ(segment.Index)
	local count = math.floor(RunConfig.segmentLength() / strip)
	local buckets: { Bucket } = table.create(count)
	for k = 1, count do
		buckets[k] = { Z = startZ - (k - 0.5) * strip, Parts = {}, Bases = {}, Rels = {}, Xs = {}, Zs = {}, MaxX = 0, Flat = true }
	end
	for _, part in parts do
		local base = part.CFrame
		local k = math.clamp(math.floor((startZ - base.Position.Z) / strip) + 1, 1, count)
		local bucket = buckets[k]
		table.insert(bucket.Parts, part)
		table.insert(bucket.Bases, base)
		local p = base.Position
		table.insert(bucket.Rels, CFrame.new(-p.X, -RunConfig.FloorTop, -p.Z) * base)
		table.insert(bucket.Xs, p.X)
		table.insert(bucket.Zs, p.Z)
		bucket.MaxX = math.max(bucket.MaxX, math.abs(base.Position.X) + part.Size.Magnitude / 2)
	end
	self._entries[segment] = { Buckets = buckets }
end

-- Remet le segment à plat et l'oublie (avant son retour en réserve).
function WorldBend.remove(self: WorldBend, segment: Segment)
	local entry = self._entries[segment]
	if not entry then
		return
	end
	self._entries[segment] = nil
	local parts, cframes = {}, {}
	for _, bucket in entry.Buckets do
		if not bucket.Flat then
			table.move(bucket.Parts, 1, #bucket.Parts, #parts + 1, parts)
			table.move(bucket.Bases, 1, #bucket.Bases, #cframes + 1, cframes)
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Remet tout à plat (fin de course).
function WorldBend.clear(self: WorldBend)
	for segment in self._entries do
		self:remove(segment)
	end
	self.Strength = 0
end

-- Position courbée d'une pièce. La surface s'abaisse de R(1 - cos(s/R)), où s est la distance au
-- joueur au-delà de BendStart ; les écarts sur les côtés comptent BendSideFactor fois plus que la
-- distance devant : les côtés plongent plus vite (horizon nettement arrondi, bords déformés) tout
-- en gardant la vue loin devant. La pièce suit la pente de la surface (rotation autour du point du
-- sol sous son centre). Derrière le joueur, seul l'écart sur les côtés compte.
local function bendPart(x: number, z: number, rel: CFrame, z0: number, radius: number, cx: number): CFrame?
	local k = RunConfig.BendSideFactor
	local ahead = z0 - z
	if ahead < 0 then
		ahead = 0
	end
	-- Sur les côtés, la distance est comptée depuis x = ±BendSideOffset (les 5 voies restent droites).
	local dx = x - cx
	local side = math.max(0, math.abs(dx) - RunConfig.BendSideOffset)
	local sx = (if dx < 0 then -side else side) * k
	local r = math.sqrt(sx * sx + ahead * ahead)
	local s = r - RunConfig.BendStart
	if s <= 0 then
		return nil
	end
	local a = s / radius
	local drop = radius * (1 - math.cos(a))
	-- Pente de la surface selon x (roulis) et selon z (tangage).
	local slope = math.sin(a) / r
	local roll = math.atan(slope * sx * k)
	local pitch = math.atan(slope * ahead)
	return CFrame.new(x, RunConfig.FloorTop - drop, z) * CFrame.fromEulerAnglesYXZ(-pitch, 0, -roll) * rel
end

-- Position courbée d'une CFrame « à plat » (obstacle animé, IMP-014), avec la courbure actuelle :
-- même calcul que pour les pièces du parcours.
function WorldBend.bendCFrame(self: WorldBend, flat: CFrame, z0: number): CFrame
	if self.Strength <= 0 then
		return flat
	end
	local p = flat.Position
	local rel = CFrame.new(-p.X, -RunConfig.FloorTop, -p.Z) * flat
	local cx = if self.CenterAt then self.CenterAt(p.Z) else 0
	return bendPart(p.X, p.Z, rel, z0, RunConfig.BendRadius / self.Strength, cx) or flat
end

-- À appeler à chaque image avec la position z du joueur.
function WorldBend.update(self: WorldBend, z0: number)
	local started = os.clock()
	self._frame += 1
	local parts, cframes = self._parts, self._cframes
	table.clear(parts)
	table.clear(cframes)
	local strength = self.Strength
	local radius = if strength > 0 then RunConfig.BendRadius / strength else math.huge
	local n = 0
	for _, entry in self._entries do
		for k, bucket in entry.Buckets do
			local ahead = z0 - bucket.Z
			local far = math.max(0, ahead + RunConfig.BendStrip / 2)
			local cx = if self.CenterAt then self.CenterAt(bucket.Z) else 0
			local maxX = bucket.MaxX + math.abs(cx) -- majorant de |x - cx|
			local bent = strength > 0 and math.sqrt(far * far + maxX * maxX) > RunConfig.BendStart
			if not bent then
				if not bucket.Flat then
					bucket.Flat = true
					for i, part in bucket.Parts do
						n += 1
						parts[n] = part
						cframes[n] = bucket.Bases[i]
					end
				end
				continue
			end
			if not bucket.Flat then
				-- Derrière la caméra : invisible, inutile de le recalculer.
				if ahead < -(RunConfig.CameraRunDistance + RunConfig.BendStrip) then
					continue
				end
				-- Plus loin, les pièces bougent de moins de 0,1 stud par image : une image sur 2
				-- (au-delà de BendMidRange), puis une sur 4 sous l'horizon (au-delà de BendNearRange),
				-- réparties entre les tronçons pour lisser le coût.
				local every = if ahead > RunConfig.BendNearRange then 4 elseif ahead > RunConfig.BendMidRange then 2 else 1
				if (self._frame + k) % every ~= 0 then
					continue
				end
			end
			bucket.Flat = false
			local xs, zs, rels, bases = bucket.Xs, bucket.Zs, bucket.Rels, bucket.Bases
			for i, part in bucket.Parts do
				n += 1
				parts[n] = part
				cframes[n] = bendPart(xs[i], zs[i], rels[i], z0, radius, cx) or bases[i]
			end
		end
	end
	self.Moved = n
	local moveStart = os.clock()
	if n > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local finished = os.clock()
	self.MoveCost = finished - moveStart
	self.Cost = finished - started
end

return WorldBend
