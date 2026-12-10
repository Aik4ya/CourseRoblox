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
	Branches: { number }, -- côté de bifurcation de chaque pièce (0 = aucun), IMP-168
	HasBranch: boolean, -- le tronçon contient des pièces d'une piste de bifurcation encore jointive
	Flat: boolean, -- pièces actuellement à leur position d'origine
}

type Entry = { Buckets: { Bucket } }

local WorldBend = {}
WorldBend.__index = WorldBend

-- Enfoncement de l'autre piste d'une bifurcation encore jointive (IMP-168) : BranchSink près du joueur (à plat,
-- les pistes ne se croisent pas), jusqu'à BranchSinkFar à BranchSinkRange studs devant, où la courbure de pièces
-- rigides décale deux voies voisines de plus en plus avec la distance (mesuré : 0,94 vers 190 studs, 0,2 au-delà de 240 avec 1,6).
WorldBend.BranchSink = 0.3
WorldBend.BranchSinkFar = 3
WorldBend.BranchSinkRange = 250

export type WorldBend = typeof(setmetatable(
	{} :: {
		Strength: number, -- 0 = à plat, 1 = courbure complète
		-- Centre latéral de la piste suivie à une hauteur z (bifurcation, IMP-016) : la piste du joueur
		-- reste droite, l'autre plonge comme un bord. nil = x = 0.
		CenterAt: ((number) -> number)?,
		-- Côté de bifurcation du joueur (0 = aucun) : là où les deux pistes se touchent encore, l'autre piste
		-- est enfoncée de BranchSink sous la sienne, sinon la courbure les fait se croiser (IMP-168).
		Side: number,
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
	return setmetatable({ Strength = 0, CenterAt = nil, Side = 0, Moved = 0, Cost = 0, MoveCost = 0, _entries = {}, _frame = 0, _parts = {}, _cframes = {} }, WorldBend)
end

local function collect(model: Model, out: { BasePart })
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(out, d)
		end
	end
end

-- Plaques plates posées sur le sol (« GroundPatch », transitions entre zones, IMP-168). Chaque pièce se courbe
-- autour de son propre centre : une plaque large, courbée seule, décollait du sol (bords en l'air). Elle est donc
-- coupée à la limite des deux bandes de sol (proche / lointain, Common.strip), et chaque morceau suit exactement la
-- bande de sol sous lui (même point de courbure). Renvoie le point de courbure (x, z) à utiliser.
local function groundAnchor(part: BasePart, bucketZ: number): (number, number)
	local half = RunConfig.trackHalfWidth()
	local x = part.Position.X
	local side = if x < 0 then -1 else 1
	local inner = math.abs(x) < half + 25
	return side * (if inner then half + 13 else half + 55), bucketZ
end

-- Coupe une plaque (non tournée) en deux à la coordonnée `at` de l'axe X ou Z. Renvoie les morceaux.
local function cut(part: BasePart, axis: string, at: number): { BasePart }
	local p = part.Position
	local c = if axis == "X" then p.X else p.Z
	local size = if axis == "X" then part.Size.X else part.Size.Z
	local a, b = c - size / 2, c + size / 2
	if at <= a + 0.05 or at >= b - 0.05 then
		return { part }
	end
	local other = part:Clone()
	local function place(piece: BasePart, from: number, to: number)
		local mid = (from + to) / 2
		if axis == "X" then
			piece.Size = Vector3.new(to - from, part.Size.Y, part.Size.Z)
			piece.CFrame = CFrame.new(mid, p.Y, p.Z)
		else
			piece.Size = Vector3.new(part.Size.X, part.Size.Y, to - from)
			piece.CFrame = CFrame.new(p.X, p.Y, mid)
		end
	end
	place(other, at, b)
	place(part, a, at)
	other.Parent = part.Parent
	return { part, other }
end

-- Coupe la plaque à la limite des deux bandes de sol et aux limites des tronçons de BendStrip studs.
local function splitPatch(part: BasePart, startZ: number): { BasePart }
	if part.CFrame.LookVector.Z > -0.999 then
		return { part } -- plaque tournée : laissée telle quelle
	end
	local limit = RunConfig.trackHalfWidth() + 25
	local pieces = {}
	for _, piece in cut(part, "X", if part.Position.X < 0 then -limit else limit) do
		local strip = RunConfig.BendStrip
		local queue = { piece }
		while #queue > 0 do
			local q = table.remove(queue) :: BasePart
			local top = q.Position.Z + q.Size.Z / 2
			-- Limite de tronçon juste sous le bord avant (z le plus grand) de la plaque.
			local k = math.ceil((startZ - top) / strip + 0.002)
			local at = startZ - k * strip
			local parts = cut(q, "Z", at)
			local kept = parts[2] or parts[1]
			-- Morceau qui déborde sur le segment voisin (fin ou début d'une transition, au checkpoint) : il ne
			-- suivrait pas le sol de ce segment-là. Retiré ; le segment voisin couvre déjà ce sol.
			local z = kept.Position.Z
			if z > startZ or z < startZ - RunConfig.segmentLength() then
				kept:Destroy()
			else
				table.insert(pieces, kept)
			end
			if parts[2] then
				table.insert(queue, parts[1])
			end
		end
	end
	return pieces
end

-- À appeler juste après l'installation d'un segment (pièces encore à plat).
function WorldBend.add(self: WorldBend, segment: Segment)
	if self._entries[segment] then
		return
	end
	local parts: { BasePart } = {}
	collect(segment.Shell, parts)
	local decor: { BasePart } = {}
	collect(segment.Decor, decor)
	for _, part in decor do
		if part.Name == "GroundPatch" then
			for _, piece in splitPatch(part, RunConfig.segmentStartZ(segment.Index)) do
				table.insert(parts, piece)
			end
		else
			table.insert(parts, part)
		end
	end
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
		buckets[k] = { Z = startZ - (k - 0.5) * strip, Parts = {}, Bases = {}, Rels = {}, Xs = {}, Zs = {}, MaxX = 0, Branches = {}, HasBranch = false, Flat = true }
	end
	for _, part in parts do
		local base = part.CFrame
		local k = math.clamp(math.floor((startZ - base.Position.Z) / strip) + 1, 1, count)
		local bucket = buckets[k]
		table.insert(bucket.Parts, part)
		table.insert(bucket.Bases, base)
		local px, pz = base.Position.X, base.Position.Z
		if part.Name == "GroundPatch" then
			px, pz = groundAnchor(part, bucket.Z)
		end
		table.insert(bucket.Rels, CFrame.new(-px, -RunConfig.FloorTop, -pz) * base)
		table.insert(bucket.Xs, px)
		table.insert(bucket.Zs, pz)
		local branch = part:GetAttribute("ForkBranch")
		table.insert(bucket.Branches, if type(branch) == "number" then branch else 0)
		if type(branch) == "number" then
			bucket.HasBranch = true
		end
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
	self.Side = 0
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
			local sinkOther = self.Side ~= 0 and bucket.HasBranch
			if sinkOther then
				-- Piste de bifurcation jointive : recalculée à chaque image, même à plat (peu de tronçons : la diagonale).
				bucket.Flat = false
				local xs, zs, rels, bases, branches = bucket.Xs, bucket.Zs, bucket.Rels, bucket.Bases, bucket.Branches
				local sink = WorldBend.BranchSink + (WorldBend.BranchSinkFar - WorldBend.BranchSink) * math.clamp(ahead / WorldBend.BranchSinkRange, 0, 1)
				for i, part in bucket.Parts do
					n += 1
					parts[n] = part
					local cf = (if bent then bendPart(xs[i], zs[i], rels[i], z0, radius, cx) else nil) or bases[i]
					if branches[i] ~= 0 and branches[i] ~= self.Side then
						cf = cf - Vector3.new(0, sink, 0)
					end
					cframes[n] = cf
				end
				continue
			end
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
