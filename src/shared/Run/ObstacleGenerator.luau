--!strict
-- Choix et placement des configurations d'obstacles (IMP-008). Module pur (aucune instance) :
-- même graine + même numéro de segment = même plan, sur le client comme sur le serveur.
--
-- Garanties d'équité (vérifiées au chargement pour chaque configuration, et par les tests sur
-- des milliers de segments enchaînés) :
--   * chaque rangée laisse au moins une voie praticable (libre, à sauter ou à glisser) ;
--   * entre deux rangées, la voie praticable suivante est atteignable avec le temps disponible
--     (temps de réaction + changements de voie « confortables », RunConfig) ;
--   * deux rangées sont espacées d'au moins MinRowGap, deux sauts / glissades de MinActionGap,
--     et deux fois la même action d'au moins son délai (JumpCooldown, SlideCooldown, IMP-039) ;
--   * deux configurations sont séparées d'au moins EntryGap (assez pour traverser toutes les voies), ou, si l'écart est
--     resserré (IMP-125), de TightEntryGap au moins et de quoi rejoindre le passage suivant depuis chaque voie praticable ;
--   * chaque segment garde EdgeBuffer libre à ses deux bouts (raccord entre segments) ;
--   * rocher roulant (IMP-014) : sa rangée est le point de rencontre (un mur pour l'équité) ; sa voie
--     reste libre sur toute la course du rocher derrière ce point, et la course tient dans le segment.

local BiomeManager = require(script.Parent.BiomeManager)
local Difficulty = require(script.Parent.Difficulty)
local Fork = require(script.Parent.Fork)
local RunConfig = require(script.Parent.RunConfig)
local RunRules = require(script.Parent.RunRules)

type BiomeDef = BiomeManager.BiomeDef

export type Placement = {
	Type: string,
	Kind: string,
	LaneFrom: number,
	LaneTo: number,
	Offset: number, -- studs depuis le début du segment (face avant de l'obstacle)
	Depth: number,
	Height: number?,
	Bottom: number?,
	RollShift: number?, -- rocher roulant : position de départ, en studs au-delà du point de rencontre
	RollSpeed: number?,
	Erupt: boolean?, -- geyser
	Fall: boolean?, -- roche qui tombe (volcan, IMP-018)
	Emerge: boolean?, -- rocher qui sort du sol (désert de cendres, IMP-020)
	Side: number?, -- bifurcation (IMP-016) : -1 piste sûre, 1 piste risquée, nil tronc commun
}

export type SegmentPlan = {
	Index: number,
	Rules: RunRules.Rules, -- règles de la course (IMP-083), lues aussi par CoinGenerator
	BiomeId: string,
	ClearStart: number, -- studs sans obstacle au début du segment (plus longs après un checkpoint, IMP-042)
	DecorBiome: string?, -- biome qui fournit le décor, s'il diffère (transition, IMP-014)
	Decor: number,
	Mirrored: boolean,
	Calm: boolean,
	Level: number, -- niveau de difficulté du segment (IMP-019)
	Scale: number, -- étirement des configurations (vitesse / Speed, IMP-019)
	Patterns: { string },
	Obstacles: { Placement },
	Fork: Fork.Zone?, -- zone de bifurcation recoupant le segment (IMP-016)
}

export type Row = { Z: number, Lanes: { string } }

local ObstacleGenerator = {}

local PASSABLE = { ["."] = true, J = true, S = true }
local ACTION = { J = true, S = true }
local COOLDOWN = { J = RunConfig.JumpCooldown, S = RunConfig.SlideCooldown } -- délai avant de refaire la même action (IMP-039)
local KIND_CODE = { Low = "J", High = "S", Wall = "W" }

local function mix(seed: number, index: number, salt: number): number
	return (seed * 1000003 + index * 7919 + salt * 104729) % 2147483647
end

-- Profondeur maximale des types possibles pour un code (validation prudente).
local function codeDepth(def: BiomeDef, code: string): number
	local types = def.CodeTypes[code]
	if not types then
		return 0
	end
	local depth = 0
	for _, name in types do
		depth = math.max(depth, def.ObstacleTypes[name].Depth)
	end
	return depth
end

local function rowDepth(def: BiomeDef, row: Row): number
	local depth = 0
	for _, code in row.Lanes do
		depth = math.max(depth, codeDepth(def, code))
	end
	return depth
end

local function hasAction(row: Row): boolean
	for _, code in row.Lanes do
		if ACTION[code] then
			return true
		end
	end
	return false
end

-- Nombre de voies dont on peut se décaler sur un écart (studs) entre deux rangées.
function ObstacleGenerator.maxShift(gap: number): number
	local time = gap / RunConfig.Speed - RunConfig.ReactionTime
	return math.clamp(math.floor(time / RunConfig.LaneChangeComfort), 0, RunConfig.LaneCount - 1)
end

-- Vérifie qu'une suite de rangées (triées par Z croissant) est faisable.
-- `entryLanes` : voies où le joueur peut se trouver avant la première rangée (nil = toutes).
function ObstacleGenerator.checkRows(def: BiomeDef, rows: { Row }, entryLanes: { [number]: boolean }?): (boolean, string?)
	local reachable: { [number]: boolean } = {}
	for lane = 1, RunConfig.LaneCount do
		reachable[lane] = if entryLanes then entryLanes[lane] == true else true
	end
	local prev: Row? = nil
	for i, row in rows do
		if #row.Lanes ~= RunConfig.LaneCount then
			return false, `rangée {i} : {#row.Lanes} voies au lieu de {RunConfig.LaneCount}`
		end
		local shift = RunConfig.LaneCount - 1
		if prev then
			local gap = row.Z - (prev.Z + rowDepth(def, prev))
			if gap < RunConfig.MinRowGap then
				return false, `rangée {i} : écart {gap} < {RunConfig.MinRowGap}`
			end
			if hasAction(prev) and hasAction(row) and row.Z - prev.Z < RunConfig.MinActionGap then
				return false, `rangée {i} : deux actions à {row.Z - prev.Z} studs (< {RunConfig.MinActionGap})`
			end
			for code, cooldown in COOLDOWN do
				if table.find(prev.Lanes, code) and table.find(row.Lanes, code) and row.Z - prev.Z < cooldown * RunConfig.Speed then
					return false, `rangée {i} : deux « {code} » à {row.Z - prev.Z} studs, moins que le délai du mouvement`
				end
			end
			shift = ObstacleGenerator.maxShift(gap)
		end
		local nextReachable: { [number]: boolean } = {}
		local any = false
		for lane = 1, RunConfig.LaneCount do
			local code = row.Lanes[lane]
			if code ~= "." and not def.CodeTypes[code] then
				return false, `rangée {i} : code inconnu « {code} »`
			end
			if PASSABLE[code] then
				for from = math.max(1, lane - shift), math.min(RunConfig.LaneCount, lane + shift) do
					if reachable[from] then
						nextReachable[lane] = true
						any = true
						break
					end
				end
			end
		end
		if not any then
			return false, `rangée {i} : aucune voie praticable atteignable`
		end
		reachable = nextReachable
		prev = row
	end
	return true, nil
end

-- Course d'un rocher roulant au-delà de sa rangée (0 si la rangée n'en contient pas).
local function rowRoll(def: BiomeDef, row: Row): number
	local roll = 0
	for _, code in row.Lanes do
		for _, name in (def.CodeTypes :: any)[code] or {} do
			local t = (def.ObstacleTypes :: any)[name]
			if t.RollShift then
				roll = math.max(roll, t.RollShift + t.Depth)
			end
		end
	end
	return roll
end

-- `closed` : des voies peuvent être fermées par un mur (IMP-125), dont la profondeur compte.
local function patternLength(def: BiomeDef, pattern: any, closed: boolean?): number
	local wall = if closed then codeDepth(def, "W") else 0
	local length = 0
	for _, row in pattern.Rows do
		length = math.max(length, row.Z + math.max(rowDepth(def, row), wall), row.Z + rowRoll(def, row))
	end
	return length
end

-- Une voie de rocher roulant doit rester libre sur toute la course du rocher (sinon il traverserait
-- un autre obstacle en roulant).
local function checkRolls(def: BiomeDef, rows: { Row }): (boolean, string?)
	for i, row in rows do
		local roll = rowRoll(def, row)
		if roll > 0 then
			for lane, code in row.Lanes do
				local rolls = false
				for _, name in (def.CodeTypes :: any)[code] or {} do
					rolls = rolls or (def.ObstacleTypes :: any)[name].RollShift ~= nil
				end
				if rolls then
					for j = i + 1, #rows do
						if rows[j].Z < row.Z + roll and rows[j].Lanes[lane] ~= "." then
							return false, `rangée {j} : voie {lane} sur la course du rocher roulant de la rangée {i}`
						end
					end
				end
			end
		end
	end
	return true, nil
end

-- Valide toutes les configurations d'un biome ; erreur explicite si l'une est injouable.
function ObstacleGenerator.validateBiome(def: BiomeDef)
	for _, pattern in def.Patterns do
		local ok, reason = ObstacleGenerator.checkRows(def, pattern.Rows, nil)
		assert(ok, `Configuration « {pattern.Name} » ({def.Id}) injouable : {reason}`)
		ok, reason = checkRolls(def, pattern.Rows)
		assert(ok, `Configuration « {pattern.Name} » ({def.Id}) invalide : {reason}`)
		assert(patternLength(def, pattern) <= RunConfig.segmentLength() - 2 * RunConfig.EdgeBuffer, `Configuration « {pattern.Name} » trop longue pour un segment`)
	end
end

-- Variante de décor : les segments pairs prennent les variantes impaires (1, 3, 5…), les segments
-- impairs les variantes paires : jamais deux fois le même décor de suite, sans dépendre du voisin.
local function decorFor(def: BiomeDef, seed: number, index: number): (number, boolean)
	if index == 0 then
		return 1, false -- premier segment identique à chaque course (aperçu depuis le hub)
	end
	local r = Random.new(mix(seed, index, 2))
	local parity = index % 2
	local choices = math.floor((def.DecorVariants - 1 - parity) / 2)
	return 2 * r:NextInteger(0, choices) + parity + 1, r:NextNumber() < 0.5
end

-- Tire une configuration selon les poids par niveau, parmi celles qui tiennent dans `room` studs
-- (une fois étirées de `scale`). nil si aucune ne tient. Choisir parmi celles qui tiennent évite que
-- les petites places ne reçoivent que des configurations faciles (souvent les plus courtes).
local function pickPattern(def: BiomeDef, weights: { number }, rng: Random, avoid: string?, room: number, scale: number, closed: boolean): any
	local pools: { { any } } = {}
	for d = 1, #weights do
		pools[d] = {}
	end
	local any = false
	for _, pattern in def.Patterns do
		local pool = pools[pattern.Difficulty]
		if pool and weights[pattern.Difficulty] > 0 and patternLength(def, pattern, closed) * scale <= room then
			table.insert(pool, pattern)
			any = true
		end
	end
	if not any then
		return nil
	end
	local total = 0
	for d, w in weights do
		if #pools[d] > 0 then
			total += w
		end
	end
	local roll = rng:NextNumber() * total
	local chosen = pools[1]
	for d, w in weights do
		if #pools[d] > 0 then
			roll -= w
			if roll <= 0 then
				chosen = pools[d]
				break
			end
		end
	end
	local pattern = chosen[rng:NextInteger(1, #chosen)]
	if pattern.Name == avoid and #chosen > 1 then
		pattern = chosen[(table.find(chosen, pattern) :: number) % #chosen + 1]
	end
	return pattern
end

-- Transforme une rangée de codes en obstacles (voies voisines de même code regroupées).
local function placeRow(def: BiomeDef, row: Row, offset: number, rng: Random, out: { Placement }, side: number?)
	local lane = 1
	while lane <= RunConfig.LaneCount do
		local code = row.Lanes[lane]
		if code == "." then
			lane += 1
			continue
		end
		local last = lane
		while last < RunConfig.LaneCount and row.Lanes[last + 1] == code do
			last += 1
		end
		local types = def.CodeTypes[code]
		local typeName = types[rng:NextInteger(1, #types)]
		local t = def.ObstacleTypes[typeName]
		local groups = if def.SingleLaneTypes[typeName] then last - lane + 1 else 1
		for g = 0, groups - 1 do
			local from = if groups > 1 then lane + g else lane
			local to = if groups > 1 then lane + g else last
			table.insert(out, {
				Type = typeName,
				Kind = t.Kind,
				LaneFrom = from,
				LaneTo = to,
				Offset = offset,
				Depth = t.Depth,
				Height = t.Height,
				Bottom = t.Bottom,
				RollShift = (t :: any).RollShift,
				RollSpeed = (t :: any).RollSpeed,
				Erupt = (t :: any).Erupt,
				Fall = (t :: any).Fall,
				Emerge = (t :: any).Emerge,
				Side = side,
			})
		end
		lane = last + 1
	end
end

-- Depuis chaque voie praticable de `a` (ou seulement `lane`), une voie praticable de `b` est atteignable.
local function linked(def: BiomeDef, a: Row, b: Row, lane: number?): boolean
	local shift = ObstacleGenerator.maxShift(b.Z - a.Z - rowDepth(def, a))
	for from, code in a.Lanes do
		if PASSABLE[code] and (lane == nil or lane == from) then
			local ok = false
			for to = math.max(1, from - shift), math.min(RunConfig.LaneCount, from + shift) do
				ok = ok or PASSABLE[b.Lanes[to]] == true
			end
			if not ok then
				return false
			end
		end
	end
	return true
end

-- Voie praticable la plus proche de `lane` : celle que prend le joueur.
local function nearest(row: Row, lane: number): number
	local best, distance = lane, math.huge
	for to, code in row.Lanes do
		local d = math.abs(to - lane) + (if code == "." then 0 else 0.5)
		if PASSABLE[code] and d < distance then
			best, distance = to, d
		end
	end
	return best
end

-- Resserre une configuration (IMP-125) : chaque rangée a `chance` de ne garder qu'une voie libre, plutôt loin du passage
-- précédent `last`, pour obliger à se déplacer. Seuls les murs fixes et les voies libres changent ; les sauts, glissades et
-- obstacles mobiles restent. D'abord, une voie d'où la rangée suivante serait hors d'atteinte est fermée, ou cette rangée ouverte.
-- `winding` (IMP-133, `Difficulty.WindingFrom`) : le passage peut aussi s'ouvrir à la place d'un obstacle de MOVABLE.
-- Renvoie les rangées et le dernier passage.
local MOVABLE = { ["."] = true, W = true, F = true, G = true, V = true }

local function crowd(def: BiomeDef, source: { Row }, chance: number, last: number, rng: Random, winding: boolean): ({ Row }, number)
	if chance <= 0 then
		return source, last
	end
	local rows: { Row } = {}
	for i, row in source do
		rows[i] = { Z = row.Z, Lanes = table.clone(row.Lanes) }
	end
	for i = #rows - 1, 1, -1 do
		for lane, code in rows[i].Lanes do
			if PASSABLE[code] and not linked(def, rows[i], rows[i + 1], lane) then
				rows[i].Lanes[lane] = "W"
				if not ObstacleGenerator.checkRows(def, rows, nil) or not checkRolls(def, rows) then
					rows[i].Lanes[lane] = code
					-- Voie à garder (course d'un rocher) : c'est la rangée suivante qui s'ouvre.
					local shift = ObstacleGenerator.maxShift(rows[i + 1].Z - rows[i].Z - rowDepth(def, rows[i]))
					for to = math.max(1, lane - shift), math.min(RunConfig.LaneCount, lane + shift) do
						if rows[i + 1].Lanes[to] == "W" then
							rows[i + 1].Lanes[to] = "."
							break
						end
					end
				end
			end
		end
	end
	local function fits(i: number): boolean
		return (i == 1 or linked(def, rows[i - 1], rows[i])) and (i == #rows or linked(def, rows[i], rows[i + 1])) and (checkRolls(def, rows))
	end
	for i, row in rows do
		local before = row.Lanes
		local targets: { { number } } = {}
		for lane, code in before do
			if code == "." or code == "W" or (winding and MOVABLE[code]) then
				table.insert(targets, { lane, math.abs(lane - last) + rng:NextNumber() * 1.5 })
			end
		end
		table.sort(targets, function(a, b)
			return a[2] > b[2]
		end)
		if table.find(before, ".") and rng:NextNumber() < chance then
			for _, target in targets do
				row.Lanes = table.clone(before)
				for _, other in targets do
					local code = before[other[1]]
					row.Lanes[other[1]] = if other == target then "." elseif code == "." then "W" else code
				end
				if fits(i) then
					break
				end
				row.Lanes = before
			end
		end
		last = nearest(row, last)
	end
	return rows, last
end

-- Plus petit écart juste entre deux configurations (studs, à Speed) : le passage suivant est atteignable depuis chaque voie
-- praticable, délais des mouvements compris. Les deux rangées sont connues : inutile de toujours laisser traverser 5 voies.
local function tightGap(def: BiomeDef, a: Row, b: Row): number
	local gap = RunConfig.TightEntryGap
	while gap < RunConfig.EntryGap and not linked(def, { Z = 0, Lanes = a.Lanes }, { Z = rowDepth(def, a) + gap, Lanes = b.Lanes }) do
		gap += 1
	end
	return gap
end

local ANY_LEVEL = { 1, 1, 1, 1, 1 }

-- Remplit [cursor, limit] (studs depuis le début du segment) de configurations, sur `side`.
-- Les rangées sont écartées du facteur `plan.Scale` (vitesse / Speed) : mêmes temps de réaction à
-- toute vitesse (IMP-019) ; les obstacles gardent leur taille.
local function fill(def: BiomeDef, plan: SegmentPlan, rng: Random, weights: { number }, gapMin: number, gapMax: number, maxPatterns: number, cursor: number, limit: number, params: Difficulty.Params, side: number?)
	local closed, tight = params.Crowd, params.Tight
	local scale = plan.Scale
	local lastName: string? = nil
	local previous: Row? = nil -- dernière rangée posée, et écart laissé après elle
	local gap = 0
	local last = (RunConfig.LaneCount + 1) // 2 -- passage laissé par la configuration précédente
	local count = 0
	while count < maxPatterns do
		-- Écart resserré : place qu'il peut libérer, vérifiée plus bas. Fin de segment : une petite configuration, même facile.
		local room = limit - cursor + tight * math.max(0, gap - RunConfig.TightEntryGap * scale)
		local pattern = pickPattern(def, weights, rng, lastName, room, scale, closed > 0)
		if not pattern and tight > 0 then
			pattern = pickPattern(def, ANY_LEVEL, rng, lastName, room, scale, closed > 0)
		end
		if not pattern then
			break -- plus aucune configuration ne tient dans la place restante
		end
		local len = patternLength(def, pattern, closed > 0) * scale
		local rows: { Row }
		rows, last = crowd(def, pattern.Rows, closed, last, rng, params.Winding)
		if previous and tight > 0 then
			cursor -= tight * math.max(0, gap - tightGap(def, previous, rows[1]) * scale)
		end
		if cursor + len > limit then
			break
		end
		previous = rows[#rows]
		for _, row in rows do
			placeRow(def, row, cursor + row.Z * scale, rng, plan.Obstacles, side)
		end
		table.insert(plan.Patterns, if side then `{pattern.Name}@{side}` else pattern.Name)
		count += 1
		lastName = pattern.Name
		gap = rng:NextNumber(gapMin, gapMax)
		cursor += len + gap
	end
end

-- Mouvements nécessaires, au minimum, pour franchir ces rangées depuis la voie du milieu : voies changées, sauts, glissades.
function ObstacleGenerator.effort(rows: { Row }): number
	local costs = table.create(RunConfig.LaneCount, math.huge)
	costs[(RunConfig.LaneCount + 1) // 2] = 0
	for _, row in rows do
		local nextCosts = table.create(RunConfig.LaneCount, math.huge)
		for to, code in row.Lanes do
			if PASSABLE[code] then
				for from, cost in costs do
					nextCosts[to] = math.min(nextCosts[to], cost + math.abs(to - from) + (if ACTION[code] then 1 else 0))
				end
			end
		end
		costs = nextCosts
	end
	return math.min(table.unpack(costs))
end

-- Plan complet du segment `index` pour la course de graine `seed` (`rules` : course normale si absentes).
function ObstacleGenerator.planSegment(seed: number, index: number, runRules: RunRules.Rules?): SegmentPlan
	local rules = runRules or RunRules.Normal
	local L = RunConfig.segmentLength()
	local startMeters = index * RunConfig.SegmentLengthMeters
	local rng = Random.new(mix(seed, index, 1))
	local def = BiomeManager.pickDef(startMeters, rng)
	local decor, mirrored = decorFor(def, seed, index)

	-- Difficulté et vitesse du segment (IMP-019, Difficulty.luau).
	local params = Difficulty.paramsAt(startMeters, startMeters + RunConfig.SegmentLengthMeters, false, rules.LevelBonus)
	local every = params.CalmEvery :: number
	local calm = rules.Calm and index > 0 and index % every == every - 1
	local weights, gapMin, gapMax = params.Weights, params.GapMin, params.GapMax
	local maxPatterns = math.huge
	if calm then
		weights, gapMin, gapMax, maxPatterns = { 1, 0, 0, 0, 0 }, gapMin * 1.6, gapMax * 1.6, 2
		params.Crowd, params.Tight = 0, 0
	end
	local scale = params.Scale
	local edge = RunConfig.EdgeBuffer * scale
	gapMin = math.max(gapMin, RunConfig.EntryGap * scale)
	gapMax = math.max(gapMax, gapMin)

	-- Segments de transition entre deux biomes : décor dédié fourni par le biome qui arrive.
	local transitionDef, step = BiomeManager.transitionAt(startMeters)
	local decorBiome: string? = nil
	if transitionDef and step then
		decorBiome = transitionDef.Id
		decor, mirrored = transitionDef.DecorVariants + step, false
	end

	local _, zoneStart = Difficulty.zoneAt(startMeters)
	local cursor = if index == 0
		then RunConfig.IntroClearMeters * RunConfig.StudsPerMeter
		elseif zoneStart == startMeters then RunConfig.CheckpointClear * scale
		else edge
	local plan: SegmentPlan = {
		Index = index,
		Rules = rules,
		ClearStart = cursor,
		BiomeId = def.Id,
		DecorBiome = decorBiome,
		Decor = decor,
		Mirrored = mirrored,
		Calm = calm,
		Level = params.Level,
		Scale = scale,
		Patterns = {},
		Obstacles = {},
		Fork = nil,
	}
	local zone = Fork.zoneForSegment(index)
	if not zone then
		fill(def, plan, rng, weights, gapMin, gapMax, maxPatterns, cursor, L - edge, params, nil)
		return plan
	end

	-- Segment recoupant une bifurcation (IMP-016) : tronc commun hors de la zone, puis une suite de
	-- configurations par piste sur leur portion parallèle. Pas d'obstacle dans les diagonales.
	plan.Fork = zone
	plan.Mirrored = false
	local segStart = index * L
	local zs, ze = zone.Start - segStart, zone.End - segStart
	if zs > 0 then
		fill(def, plan, rng, weights, gapMin, gapMax, maxPatterns, cursor, math.min(zs, L) - edge, params, nil)
	end
	if ze < L then
		fill(def, plan, rng, weights, gapMin, gapMax, maxPatterns, math.max(ze, 0) + edge, L - edge, params, nil)
	end
	-- Piste sûre : difficulté normale de la zone (sans segment calme). Piste risquée : niveau
	-- d'environ RiskyBonus zones plus loin, la plus exigeante de RiskyDraws versions, même vitesse.
	local ps, pe = math.max(zs + zone.Def.Ramp, 0), math.min(ze - zone.Def.Ramp, L)
	if pe > ps then
		local m1 = startMeters + RunConfig.SegmentLengthMeters
		for _, branch in { { false, Fork.SafeSide }, { true, Fork.RiskySide } } do
			local b = Difficulty.paramsAt(startMeters, m1, branch[1], rules.LevelBonus)
			if not branch[1] then
				b.Crowd, b.Tight = b.Crowd * Difficulty.SafeCrowd, 0
			end
			local bMin = math.max(b.GapMin, RunConfig.EntryGap * scale)
			local best: SegmentPlan, most = nil :: any, -1
			for _ = 1, if branch[1] then Difficulty.RiskyDraws else 1 do
				local draw = table.clone(plan)
				draw.Obstacles, draw.Patterns = {}, {}
				fill(def, draw, rng, b.Weights, bMin, math.max(b.GapMax, bMin), math.huge, ps + edge, pe - edge, b, branch[2])
				local rows = ObstacleGenerator.rowsOf({ draw }, branch[2])
				local effort = ObstacleGenerator.effort(rows)
				for _, row in rows do
					row.Z /= scale -- checkRows raisonne à la vitesse de départ
				end
				if effort > most and not ObstacleGenerator.checkRows(def, rows, nil) then
					effort = 0 -- trop serrée : seulement s'il n'y a rien d'autre
				end
				if effort > most then
					best, most = draw, effort
				end
			end
			table.move(best.Obstacles, 1, #best.Obstacles, #plan.Obstacles + 1, plan.Obstacles)
			table.move(best.Patterns, 1, #best.Patterns, #plan.Patterns + 1, plan.Patterns)
		end
	end
	return plan
end

-- Rangées (en distance absolue, studs depuis la ligne) d'une suite de plans : pour les tests
-- d'équité sur des parcours entiers, raccords entre segments compris.
-- `side` (bifurcation) : ne garde que le tronc commun et cette piste.
function ObstacleGenerator.rowsOf(plans: { SegmentPlan }, side: number?): { Row }
	local L = RunConfig.segmentLength()
	local byZ: { [number]: Row } = {}
	local list: { Row } = {}
	for _, plan in plans do
		for _, o in plan.Obstacles do
			if o.Side and o.Side ~= side then
				continue
			end
			local z = plan.Index * L + o.Offset
			local row = byZ[z]
			if not row then
				row = { Z = z, Lanes = table.create(RunConfig.LaneCount, ".") }
				byZ[z] = row
				table.insert(list, row)
			end
			for lane = o.LaneFrom, o.LaneTo do
				row.Lanes[lane] = KIND_CODE[o.Kind]
			end
		end
	end
	table.sort(list, function(a, b)
		return a.Z < b.Z
	end)
	return list
end

-- Validation au chargement : une configuration injouable bloque le démarrage (erreur visible).
for _, entry in BiomeManager.Order do
	if entry.Def then
		ObstacleGenerator.validateBiome(entry.Def :: BiomeDef)
		local fork = (entry.Def :: any).Fork
		if fork then
			Fork.validate(entry.Id, fork)
		end
	end
end

return ObstacleGenerator
