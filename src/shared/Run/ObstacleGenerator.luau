--!strict
-- Choix et placement des configurations d'obstacles (IMP-008). Module pur (aucune instance) :
-- même graine + même numéro de segment = même plan, sur le client comme sur le serveur.
--
-- Garanties d'équité (vérifiées au chargement pour chaque configuration, et par les tests sur
-- des milliers de segments enchaînés) :
--   * chaque rangée laisse au moins une voie praticable (libre, à sauter ou à glisser) ;
--   * entre deux rangées, la voie praticable suivante est atteignable avec le temps disponible
--     (temps de réaction + changements de voie « confortables », RunConfig) ;
--   * deux rangées sont espacées d'au moins MinRowGap, deux sauts / glissades de MinActionGap ;
--   * deux configurations sont séparées d'au moins EntryGap (assez pour traverser toutes les voies),
--     et chaque segment garde EdgeBuffer libre à ses deux bouts (raccord entre segments) ;
--   * rocher roulant (IMP-014) : sa rangée est le point de rencontre (un mur pour l'équité) ; sa voie
--     reste libre sur toute la course du rocher derrière ce point, et la course tient dans le segment.

local BiomeManager = require(script.Parent.BiomeManager)
local RunConfig = require(script.Parent.RunConfig)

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
}

export type SegmentPlan = {
	Index: number,
	BiomeId: string,
	DecorBiome: string?, -- biome qui fournit le décor, s'il diffère (transition, IMP-014)
	Decor: number,
	Mirrored: boolean,
	Calm: boolean,
	Patterns: { string },
	Obstacles: { Placement },
	Fork: Fork?, -- bifurcation du segment (IMP-016), sinon nil
}

-- Bifurcation : arête sur la voie centrale de Split à Split + Length (studs depuis le début du segment).
export type Fork = {
	Name: string,
	Split: number,
	Length: number,
	SafeLanes: { number },
	RiskyLanes: { number },
	Safe: { Row },
	Risky: { Row },
}

export type Row = { Z: number, Lanes: { string } }

local ObstacleGenerator = {}

local PASSABLE = { ["."] = true, J = true, S = true }
local ACTION = { J = true, S = true }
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

local function patternLength(def: BiomeDef, pattern: any): number
	local length = 0
	for _, row in pattern.Rows do
		length = math.max(length, row.Z + rowDepth(def, row), row.Z + rowRoll(def, row))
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

-- Rangées d'une branche de bifurcation en 5 voies : les voies hors de la branche (arête, autre
-- branche) sont des murs, pour que la validation ne puisse jamais passer par elles.
local function branchRows(rows: { Row }, lanes: { number }): { Row }
	local out: { Row } = {}
	for _, row in rows do
		local full = table.create(RunConfig.LaneCount, "W")
		for i, lane in lanes do
			full[lane] = row.Lanes[i]
		end
		table.insert(out, { Z = row.Z, Lanes = full })
	end
	return out
end

-- Valide une bifurcation : chaque branche est faisable depuis ses seules voies, ses obstacles (course
-- des rochers comprise) tiennent le long de l'arête, et l'arête laisse les marges de raccord.
function ObstacleGenerator.validateFork(def: BiomeDef, fork: Fork)
	local spine = (def.ObstacleTypes :: any).Spine
	assert(spine and spine.Depth == fork.Length, `Bifurcation « {fork.Name} » : l'arête doit mesurer {fork.Length} studs`)
	assert(fork.Split >= RunConfig.EdgeBuffer and fork.Split + fork.Length <= RunConfig.segmentLength() - RunConfig.EdgeBuffer, `Bifurcation « {fork.Name} » : arête hors des marges du segment`)
	for name, branch in { Safe = { fork.Safe, fork.SafeLanes }, Risky = { fork.Risky, fork.RiskyLanes } } do
		local rows = branchRows(branch[1], branch[2])
		local entry: { [number]: boolean } = {}
		for _, lane in branch[2] do
			assert(lane ~= (RunConfig.LaneCount + 1) / 2, `Bifurcation « {fork.Name} » : la voie centrale est l'arête`)
			entry[lane] = true
		end
		local ok, reason = ObstacleGenerator.checkRows(def, rows, entry)
		assert(ok, `Bifurcation « {fork.Name} », branche {name} injouable : {reason}`)
		ok, reason = checkRolls(def, rows)
		assert(ok, `Bifurcation « {fork.Name} », branche {name} invalide : {reason}`)
		for _, row in branch[1] do
			local reach = math.max(row.Z + rowDepth(def, row), row.Z + rowRoll(def, row))
			assert(reach <= fork.Length, `Bifurcation « {fork.Name} », branche {name} : obstacle au-delà de l'arête`)
		end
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

local function pickPattern(def: BiomeDef, weights: { number }, rng: Random, avoid: string?): any
	local pools: { { any } } = {}
	for d = 1, #weights do
		pools[d] = {}
	end
	for _, pattern in def.Patterns do
		local pool = pools[pattern.Difficulty]
		if pool then
			table.insert(pool, pattern)
		end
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
local function placeRow(def: BiomeDef, row: Row, offset: number, rng: Random, out: { Placement })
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
			})
		end
		lane = last + 1
	end
end

-- Plan d'une bifurcation : l'arête, puis les obstacles des deux branches.
local function placeFork(def: BiomeDef, fork: Fork, rng: Random, plan: SegmentPlan)
	local spine = (def.ObstacleTypes :: any).Spine
	local center = (RunConfig.LaneCount + 1) / 2
	table.insert(plan.Obstacles, {
		Type = "Spine",
		Kind = spine.Kind,
		LaneFrom = center,
		LaneTo = center,
		Offset = fork.Split,
		Depth = fork.Length,
		Height = spine.Height,
	})
	for _, branch in { { fork.Safe, fork.SafeLanes }, { fork.Risky, fork.RiskyLanes } } do
		for _, row in branch[1] do
			local full = table.create(RunConfig.LaneCount, ".")
			for i, lane in branch[2] do
				full[lane] = row.Lanes[i]
			end
			placeRow(def, { Z = row.Z, Lanes = full }, fork.Split + row.Z, rng, plan.Obstacles)
		end
	end
	plan.Fork = fork
	plan.Patterns = { "Bifurcation:" .. fork.Name }
end

-- Plan complet du segment `index` pour la course de graine `seed`.
function ObstacleGenerator.planSegment(seed: number, index: number): SegmentPlan
	local L = RunConfig.segmentLength()
	local startMeters = index * RunConfig.SegmentLengthMeters
	local rng = Random.new(mix(seed, index, 1))
	local def = BiomeManager.pickDef(startMeters, rng)
	local decor, mirrored = decorFor(def, seed, index)

	local calm = index > 0 and index % def.CalmEvery == def.CalmEvery - 1
	local weights, gapMin, gapMax = def.difficultyAt(startMeters)
	local maxPatterns = math.huge
	if calm then
		weights, gapMin, gapMax, maxPatterns = { 1, 0, 0 }, gapMin * 1.6, gapMax * 1.6, 2
	end
	gapMin = math.max(gapMin, RunConfig.EntryGap)

	-- Segments de transition entre deux biomes : décor dédié fourni par le biome qui arrive.
	local transitionDef, step = BiomeManager.transitionAt(startMeters)
	local decorBiome: string? = nil
	if transitionDef and step then
		decorBiome = transitionDef.Id
		decor, mirrored = transitionDef.DecorVariants + step, false
	end

	local plan: SegmentPlan = {
		Index = index,
		BiomeId = def.Id,
		DecorBiome = decorBiome,
		Decor = decor,
		Mirrored = mirrored,
		Calm = calm,
		Patterns = {},
		Obstacles = {},
		Fork = nil,
	}
	-- Segment de test de la bifurcation (IMP-016, prototype) : une bifurcation remplace les configurations.
	local forks = (def :: any).Forks
	if index == RunConfig.ForkTestSegment and forks then
		placeFork(def, forks[rng:NextInteger(1, #forks)], rng, plan)
		return plan
	end
	local cursor = if index == 0 then RunConfig.IntroClearMeters * RunConfig.StudsPerMeter else RunConfig.EdgeBuffer
	local limit = L - RunConfig.EdgeBuffer
	local lastName: string? = nil
	local misses = 0
	while #plan.Patterns < maxPatterns and misses < 3 do
		local pattern = pickPattern(def, weights, rng, lastName)
		local len = patternLength(def, pattern)
		if cursor + len > limit then
			misses += 1 -- trop long pour la place restante : on essaie une autre configuration
			continue
		end
		for _, row in pattern.Rows do
			placeRow(def, row, cursor + row.Z, rng, plan.Obstacles)
		end
		table.insert(plan.Patterns, pattern.Name)
		lastName = pattern.Name
		cursor += len + rng:NextNumber(gapMin, gapMax)
	end
	return plan
end

-- Rangées (en distance absolue, studs depuis la ligne) d'une suite de plans : pour les tests
-- d'équité sur des parcours entiers, raccords entre segments compris.
function ObstacleGenerator.rowsOf(plans: { SegmentPlan }): { Row }
	local L = RunConfig.segmentLength()
	local byZ: { [number]: Row } = {}
	local list: { Row } = {}
	for _, plan in plans do
		for _, o in plan.Obstacles do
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
		for _, fork in (entry.Def :: any).Forks or {} do
			ObstacleGenerator.validateFork(entry.Def :: BiomeDef, fork)
		end
	end
end

return ObstacleGenerator
