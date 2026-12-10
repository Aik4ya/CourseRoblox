--!strict
-- Pièces de course (IMP-033). Partagé client / serveur, déterministe, sans état.
--
-- Les pièces d'un segment se déduisent de la graine et du plan d'obstacles du segment (tirage
-- séparé : les obstacles ne changent pas). Le client les affiche, le serveur s'en sert pour valider
-- les ramassages : une pièce = un identifiant (segment × 1000 + rang).
--
-- Formations, chacune sur une seule piste (tronc commun ou piste d'une bifurcation) :
--   * Line   : ligne droite sur une voie libre ;
--   * Zigzag : passe d'une voie à sa voisine à un rythme faisable (ZigzagChangeTime) ;
--   * Risk   : file serrée qui mène jusqu'à un obstacle animé (chute, geyser, rocher roulant…) et
--              s'arrête RiskLeadTime avant lui, avec une voie voisine praticable pour en sortir ;
--   * Arc    : arc qui suit exactement la courbe du saut au-dessus d'un obstacle à sauter ;
--   * Slide  : ligne au ras du sol sous un obstacle à glisser.
--
-- Garantie : chaque pièce est atteignable. Elle n'est jamais dans un obstacle (ni à moins de
-- Margin studs d'un obstacle de sa voie), et sa voie est reliée aux voies praticables des rangées
-- d'avant et d'après avec les mêmes règles de décalage que la validation des obstacles
-- (maxShift). On ne guide jamais le joueur vers une impasse.
--
-- Bifurcations : chaque piste reçoit ses formations selon SES obstacles. La quantité varie donc
-- d'une partie à l'autre ; la piste risquée, plus riche en obstacles animés, propose plus souvent
-- des formations de risque, sans quantité imposée.

local BonusConfig = require(script.Parent.BonusConfig)
local CoinConfig = require(script.Parent.CoinConfig)
local Difficulty = require(script.Parent.Difficulty)
local Fork = require(script.Parent.Fork)
local CollisionConfig = require(script.Parent.CollisionConfig)
local CreatureConfig = require(script.Parent.Parent.Creatures.CreatureConfig)
local CreatureSpawns = require(script.Parent.Parent.Creatures.CreatureSpawns)
local ObstacleGenerator = require(script.Parent.ObstacleGenerator)
local RunConfig = require(script.Parent.RunConfig)
local RunRules = require(script.Parent.RunRules)

type SegmentPlan = ObstacleGenerator.SegmentPlan
type Placement = ObstacleGenerator.Placement

export type Coin = {
	Id: number,
	Lane: number,
	Offset: number, -- studs depuis le début du segment
	Height: number, -- centre de la pièce au-dessus du sol
	Side: number?, -- bifurcation : -1 piste sûre, 1 piste risquée, nil tronc commun
	Formation: string,
}

-- Bonus temporaire posé sur la piste (IMP-035). Identifiant : segment × 1000 + 900 + rang.
export type Bonus = {
	Id: number,
	Kind: string, -- "Magnet" | "Shield" | "Jetpack"
	Lane: number,
	Offset: number,
	Side: number?,
}

-- Créature du segment (IMP-050). Identifiant : segment × 1000 + 990 (tronc), 991 (piste sûre) ou 992 (piste
-- risquée). Dans une bifurcation, la même rencontre est posée sur les deux pistes : une seule est capturable.
-- La créature garantie (Encounter.Risky, IMP-078) n'est posée que sur la piste risquée.
export type CreatureSpot = { Id: number, Lane: number, Offset: number, Side: number?, Trap: boolean? } -- Trap : sur un piège au sol (IMP-159)

-- Pièce de la traînée du Jetpack (IMP-067), créée à l'activation : visible et ramassable seulement en vol.
-- Identifiant : segment × 1000 + 910 à 989.
export type AirCoin = { Id: number, X: number, At: number } -- At : studs depuis la ligne

export type Layout = { Coins: { Coin }, Bonuses: { Bonus }, Creatures: { CreatureSpot } }

type Row = { Z: number, D: number, Lanes: { string }, Items: { Placement } }
type Block = { From: number, To: number, Item: Placement }
type Track = {
	Rows: { Row },
	Alive: { { boolean } },
	Blocks: { { Block } }, -- par voie
	Lo: number,
	Hi: number,
	Scale: number,
	Side: number?,
	Config: typeof(CoinConfig), -- réglages des pièces de la course (RunRules.Coins, IMP-085)
}

local CoinGenerator = {}

local LANES = RunConfig.LaneCount
local KIND_CODE = { Low = "J", High = "S", Wall = "W" }
local PASSABLE = { ["."] = true, J = true, S = true }

local function mix(seed: number, index: number, salt: number): number
	return (seed * 1000003 + index * 7919 + salt * 104729) % 2147483647
end

-- Réglages des pièces d'une course : CoinConfig, avec les changements de son événement.
local configs: { [string]: typeof(CoinConfig) } = {}
local function configFor(rules: RunRules.Rules): typeof(CoinConfig)
	local known = configs[rules.Id]
	if not known then
		local made = table.clone(CoinConfig) :: any
		for key, value in rules.Coins do
			assert(made[key] ~= nil and key ~= "Value", `RunRules.Coins : réglage « {key} » refusé`)
			made[key] = value
		end
		known = made
		configs[rules.Id] = made
	end
	return known
end

local function isDynamic(o: Placement): boolean
	return o.Fall == true or o.Erupt == true or o.Emerge == true or o.RollShift ~= nil
end

-- Décalage de voies possible sur `studs` (écartés du facteur de vitesse du segment).
local function shiftFor(track: Track, studs: number): number
	return ObstacleGenerator.maxShift(studs / track.Scale)
end

local function buildTrack(plan: SegmentPlan, side: number?, lo: number, hi: number): Track?
	if hi - lo < CoinConfig.Spacing * 3 then
		return nil
	end
	local byZ: { [number]: Row } = {}
	local rows: { Row } = {}
	local blocks: { { Block } } = {}
	for lane = 1, LANES do
		blocks[lane] = {}
	end
	local margin = CoinConfig.Margin
	for _, o in plan.Obstacles do
		if o.Side ~= side or o.Offset < lo - 60 or o.Offset > hi + 60 then
			continue
		end
		local row = byZ[o.Offset]
		if not row then
			row = { Z = o.Offset, D = 0, Lanes = table.create(LANES, "."), Items = {} }
			byZ[o.Offset] = row
			table.insert(rows, row)
		end
		row.D = math.max(row.D, o.Depth)
		table.insert(row.Items, o)
		local from, to = o.Offset - margin, o.Offset + o.Depth + margin
		if o.RollShift then
			-- Rocher roulant : part RollShift studs plus loin, roule vers le joueur et continue ~60 studs.
			from, to = o.Offset - 60 - o.Depth - margin, o.Offset + o.RollShift + o.Depth + margin
		end
		for lane = o.LaneFrom, o.LaneTo do
			row.Lanes[lane] = KIND_CODE[o.Kind]
			table.insert(blocks[lane], { From = from, To = to, Item = o })
		end
	end
	table.sort(rows, function(a, b)
		return a.Z < b.Z
	end)

	-- Voies « vivantes » : atteignables depuis l'entrée ET menant à une suite praticable.
	local forward: { { boolean } } = {}
	for i, row in rows do
		local shift = if i == 1 then LANES else ObstacleGenerator.maxShift((row.Z - rows[i - 1].Z - rows[i - 1].D) / plan.Scale)
		local reach = table.create(LANES, false)
		for lane = 1, LANES do
			if PASSABLE[row.Lanes[lane]] then
				for from = math.max(1, lane - shift), math.min(LANES, lane + shift) do
					if i == 1 or forward[i - 1][from] then
						reach[lane] = true
						break
					end
				end
			end
		end
		forward[i] = reach
	end
	local alive: { { boolean } } = {}
	for i = #rows, 1, -1 do
		local ok = table.create(LANES, false)
		local any = false
		for lane = 1, LANES do
			if forward[i][lane] then
				if i == #rows then
					ok[lane] = true
				else
					local shift = ObstacleGenerator.maxShift((rows[i + 1].Z - rows[i].Z - rows[i].D) / plan.Scale)
					for to = math.max(1, lane - shift), math.min(LANES, lane + shift) do
						if alive[i + 1][to] then
							ok[lane] = true
							break
						end
					end
				end
				any = any or ok[lane]
			end
		end
		if not any then
			return nil -- ne devrait jamais arriver (configurations validées) : aucune pièce par prudence
		end
		alive[i] = ok
	end
	return { Rows = rows, Alive = alive, Blocks = blocks, Lo = lo, Hi = hi, Scale = plan.Scale, Side = side, Config = configFor(plan.Rules) }
end

local function blocked(track: Track, lane: number, z: number, except: Placement?): boolean
	for _, b in track.Blocks[lane] do
		if b.Item ~= except and z >= b.From and z <= b.To then
			return true
		end
	end
	return false
end

-- Une voie vivante de la rangée `i` à au plus `shift` voies de `lane` ?
local function nearAlive(track: Track, i: number, lane: number, shift: number): boolean
	local alive = track.Alive[i]
	for l = math.max(1, lane - shift), math.min(LANES, lane + shift) do
		if alive[l] then
			return true
		end
	end
	return false
end

-- Pièce au sol atteignable en (lane, z) ? `except` : obstacle ignoré (arc, glissade, risque).
local function reachable(track: Track, lane: number, z: number, except: Placement?): boolean
	if z < track.Lo or z > track.Hi or blocked(track, lane, z, except) then
		return false
	end
	local rows = track.Rows
	local prev, nextRow = 0, 0
	for i, row in rows do
		if z >= row.Z and z <= row.Z + row.D then
			return track.Alive[i][lane] -- à hauteur d'une rangée : voie libre de cette rangée, vivante
		end
		if row.Z + row.D < z then
			prev = i
		elseif nextRow == 0 then
			nextRow = i
		end
	end
	if prev > 0 and not nearAlive(track, prev, lane, shiftFor(track, z - rows[prev].Z - rows[prev].D)) then
		return false
	end
	if nextRow > 0 and not nearAlive(track, nextRow, lane, shiftFor(track, rows[nextRow].Z - z)) then
		return false
	end
	return true
end

type Draft = { Lane: number, Offset: number, Height: number }

local function count(rng: Random, range: { number }): number
	return rng:NextInteger(range[1], range[2])
end

-- Formations au sol dans l'espace libre [a, b].
local function line(track: Track, rng: Random, a: number, b: number): { Draft }?
	local n = count(rng, track.Config.LineCount)
	local spacing = track.Config.Spacing
	local length = (n - 1) * spacing
	if b - a < spacing * 3 then
		return nil
	end
	if length > b - a then
		n = math.floor((b - a) / spacing) + 1
		length = (n - 1) * spacing
	end
	local start = a + rng:NextNumber(0, b - a - length)
	local first = rng:NextInteger(1, LANES)
	for t = 0, LANES - 1 do
		local lane = (first + t - 1) % LANES + 1
		local out = {}
		for k = 0, n - 1 do
			local z = start + k * spacing
			if not reachable(track, lane, z) then
				out = nil
				break
			end
			table.insert(out, { Lane = lane, Offset = z, Height = CoinConfig.GroundHeight })
		end
		if out then
			return out
		end
	end
	return nil
end

local function zigzag(track: Track, rng: Random, a: number, b: number): { Draft }?
	local n = count(rng, track.Config.ZigzagCount)
	local speed = RunConfig.Speed * track.Scale
	-- Changement de voie toutes les `per` pièces, jamais plus vite que ZigzagChangeTime.
	local per = math.max(2, math.ceil(CoinConfig.ZigzagChangeTime * speed / track.Config.Spacing))
	local spacing = track.Config.Spacing
	n = math.min(n, math.floor((b - a) / spacing) + 1)
	if n < per * 2 + 1 then
		return nil
	end
	local start = a + rng:NextNumber(0, b - a - (n - 1) * spacing)
	for _ = 1, 4 do
		local lane = rng:NextInteger(1, LANES)
		local dir = if rng:NextNumber() < 0.5 then -1 else 1
		local out = {}
		for k = 0, n - 1 do
			if k > 0 and k % per == 0 then
				if lane + dir < 1 or lane + dir > LANES then
					dir = -dir
				end
				lane += dir
			end
			local z = start + k * spacing
			if not reachable(track, lane, z) then
				out = nil
				break
			end
			table.insert(out, { Lane = lane, Offset = z, Height = CoinConfig.GroundHeight })
		end
		if out then
			return out
		end
	end
	return nil
end

-- File de risque vers l'obstacle animé `o` (rangée `ri`), qui commence après `a`.
local function risk(track: Track, rng: Random, a: number, ri: number, o: Placement): { Draft }?
	local speed = RunConfig.Speed * track.Scale
	local row = track.Rows[ri]
	local finish = row.Z - math.max(CoinConfig.RiskLeadTime * speed, CoinConfig.Margin)
	local spacing = track.Config.RiskSpacing
	local n = math.min(count(rng, track.Config.RiskCount), math.floor((finish - a) / spacing) + 1)
	if n < 4 then
		return nil
	end
	local lanes = {}
	for lane = o.LaneFrom, o.LaneTo do
		-- Sortie : une voie voisine praticable et vivante à la rangée de l'obstacle.
		local exit = (lane > 1 and track.Alive[ri][lane - 1]) or (lane < LANES and track.Alive[ri][lane + 1])
		if exit then
			table.insert(lanes, lane)
		end
	end
	if #lanes == 0 then
		return nil
	end
	local lane = lanes[rng:NextInteger(1, #lanes)]
	local out = {}
	for k = n - 1, 0, -1 do
		local z = finish - k * spacing
		-- L'obstacle visé est ignoré (on s'en approche volontairement), tous les autres comptent.
		if z < track.Lo or blocked(track, lane, z, o) then
			return nil
		end
		-- Chemin depuis la rangée précédente (règle normale).
		local prev = ri - 1
		if prev >= 1 then
			local p = track.Rows[prev]
			if z <= p.Z + p.D or not nearAlive(track, prev, lane, shiftFor(track, z - p.Z - p.D)) then
				return nil
			end
		end
		table.insert(out, { Lane = lane, Offset = z, Height = CoinConfig.GroundHeight })
	end
	return out
end

-- Arc au-dessus de l'obstacle à sauter `o` (rangée `ri`).
local function arc(track: Track, ri: number, o: Placement, lane: number): { Draft }?
	if not track.Alive[ri][lane] then
		return nil
	end
	local speed = RunConfig.Speed * track.Scale
	local length = CoinConfig.JumpTime * speed
	local center = o.Offset + o.Depth / 2
	local n = 7
	local out = {}
	for k = 0, n - 1 do
		local u = k / (n - 1)
		local z = center - length / 2 + u * length
		if z < track.Lo or z > track.Hi or blocked(track, lane, z, o) then
			return nil
		end
		table.insert(out, { Lane = lane, Offset = z, Height = CoinConfig.GroundHeight + CoinConfig.JumpApex * 4 * u * (1 - u) })
	end
	return out
end

-- Ligne au ras du sol sous l'obstacle à glisser `o`.
local function slide(track: Track, ri: number, o: Placement, lane: number): { Draft }?
	if not track.Alive[ri][lane] then
		return nil
	end
	local out = {}
	local z = o.Offset - track.Config.Spacing
	while z <= o.Offset + o.Depth + track.Config.Spacing do
		if z < track.Lo or z > track.Hi or blocked(track, lane, z, o) then
			return nil
		end
		table.insert(out, { Lane = lane, Offset = z, Height = CoinConfig.SlideHeight })
		z += track.Config.Spacing * 0.7
	end
	return out
end

local function weighted(rng: Random, options: { { any } }): string?
	local total = 0
	for _, o in options do
		total += o[2]
	end
	if total <= 0 then
		return nil
	end
	local x = rng:NextNumber(0, total)
	for _, o in options do
		x -= o[2]
		if x <= 0 then
			return o[1]
		end
	end
	return options[#options][1]
end

-- Formations d'une piste, ajoutées à `out` (les identifiants sont attribués à la fin).
local function fillTrack(track: Track, rng: Random, out: { Coin }, reserved: { { number } }?)
	local placed: { { number } } = reserved or {} -- étendues [début, fin] déjà occupées (une formation à la fois)
	local total = 0
	local function free(drafts: { Draft }): boolean
		local a, b = drafts[1].Offset, drafts[#drafts].Offset
		for _, p in placed do
			if a <= p[2] + track.Config.FormationGap and b >= p[1] - track.Config.FormationGap then
				return false
			end
		end
		return total + #drafts <= track.Config.MaxPerTrack
	end
	local function add(drafts: { Draft }?, formation: string)
		if not drafts or #drafts == 0 or not free(drafts) then
			return
		end
		table.insert(placed, { drafts[1].Offset, drafts[#drafts].Offset })
		total += #drafts
		for _, d in drafts do
			table.insert(out, { Id = 0, Lane = d.Lane, Offset = d.Offset, Height = d.Height, Side = track.Side, Formation = formation })
		end
	end

	-- Arcs et glissades d'abord : ils dépendent d'un obstacle précis.
	for ri, row in track.Rows do
		for _, o in row.Items do
			if o.Kind == "Low" and rng:NextNumber() < track.Config.ArcChance then
				add(arc(track, ri, o, rng:NextInteger(o.LaneFrom, o.LaneTo)), "Arc")
			elseif o.Kind == "High" and rng:NextNumber() < track.Config.SlideChance then
				add(slide(track, ri, o, rng:NextInteger(o.LaneFrom, o.LaneTo)), "Slide")
			end
		end
	end

	-- Espaces libres entre les rangées.
	local rows = track.Rows
	for gi = 0, #rows do
		local a = if gi == 0 then track.Lo else rows[gi].Z + rows[gi].D + CoinConfig.Margin
		local nextRow = rows[gi + 1]
		local b = if nextRow then nextRow.Z - CoinConfig.Margin else track.Hi
		a, b = math.max(a, track.Lo), math.min(b, track.Hi)
		if b - a < track.Config.Spacing * 3 or rng:NextNumber() >= track.Config.FormationChance then
			continue
		end
		local target: Placement? = nil
		if nextRow then
			for _, o in nextRow.Items do
				if isDynamic(o) then
					target = o
					break
				end
			end
		end
		local choice = weighted(rng, {
			{ "Line", CoinConfig.Weights.Line },
			{ "Zigzag", CoinConfig.Weights.Zigzag },
			{ "Risk", if target then CoinConfig.Weights.Risk else 0 },
		})
		if choice == "Risk" and target then
			add(risk(track, rng, a, gi + 1, target) or line(track, rng, a, b), "Risk")
		elseif choice == "Zigzag" then
			add(zigzag(track, rng, a, b) or line(track, rng, a, b), "Zigzag")
		else
			add(line(track, rng, a, b), "Line")
		end
	end
end

local function pickKind(rng: Random): string
	local options = {}
	for _, kind in BonusConfig.Types do
		table.insert(options, { kind, BonusConfig.Weights[kind] })
	end
	return weighted(rng, options) :: string
end

-- Bonus du segment sur la piste `track` (point atteignable au sol), et étendue réservée (aucune
-- formation de pièces au même endroit).
local function placeBonus(track: Track, rng: Random, kind: string): (Bonus?, { number }?)
	local lo, hi = track.Lo + 15, track.Hi - 15
	if hi <= lo then
		return nil, nil
	end
	for _ = 1, 10 do
		local z = rng:NextNumber(lo, hi)
		local lane = rng:NextInteger(1, LANES)
		if reachable(track, lane, z) and reachable(track, lane, z - 8) and reachable(track, lane, z + 8) then
			return { Id = 0, Kind = kind, Lane = lane, Offset = z, Side = track.Side }, { z - 12, z + 12 }
		end
	end
	return nil, nil
end

-- Traînée d'un Jetpack activé à `at` studs de la ligne et à l'abscisse `x` (serveur, IMP-067). Même nombre de
-- pièces quel que soit le niveau de durée. Elle s'arrête avant une bifurcation (le joueur n'a pas encore choisi
-- sa piste) et, sur une piste, avant la réunion. `serial` : pièces en l'air déjà créées pendant la course.
function CoinGenerator.airTrail(at: number, x: number, serial: number): { AirCoin }
	local speed = Difficulty.speedAt(at / RunConfig.StudsPerMeter)
	local spacing = BonusConfig.AirCoinSpacing
	local start = at + (BonusConfig.JetUpTime + BonusConfig.AirLead) * speed
	local n = math.floor(BonusConfig.BaseDuration.Jetpack * speed / spacing)
	local here = Fork.zoneAt(at)
	local side = if here and at >= here.NoseIn and at < here.NoseOut then math.sign(x) else 0
	local lane = RunConfig.nearestLane(if here then x - side * Fork.offsetAt(here, at) else x)
	local out: { AirCoin } = {}
	for k = 0, n do
		local d = start + k * spacing
		local zone = Fork.zoneAt(d)
		if side ~= 0 and (zone ~= here or d >= (here :: Fork.Zone).NoseOut) then
			break
		elseif side == 0 and zone then
			break
		end
		-- Trois tronçons : voie du joueur, voie voisine, voie du joueur (un peu de pilotage en vol).
		local airLane = if k >= n // 3 and k < 2 * n // 3 then (if lane < LANES then lane + 1 else lane - 1) else lane
		table.insert(out, {
			Id = d // RunConfig.segmentLength() * 1000 + 910 + (serial + k) % 80,
			X = RunConfig.laneX(airLane) + (if zone then side * Fork.offsetAt(zone, d) else 0),
			At = d,
		})
	end
	return out
end

-- Place atteignable de la piste la plus proche de `target`, hors de l'étendue `avoid` (bonus).
local CREATURE_MARGIN = 10
local function creatureSpot(track: Track, rng: Random, target: number, avoid: { number }?): (number?, number?)
	for _, room in { 8, 3, 0 } do -- espace libre devant et derrière ; réduit seulement si la piste est trop chargée
		for step = 0, 60 do
			for _, sign in { 1, -1 } do
				local z = target + sign * step * 5
				if avoid and z > avoid[1] - CREATURE_MARGIN and z < avoid[2] + CREATURE_MARGIN then
					continue
				end
				local lanes = {}
				for lane = 1, LANES do
					if reachable(track, lane, z) and reachable(track, lane, z - room) and reachable(track, lane, z + room) then
						table.insert(lanes, lane)
					end
				end
				if #lanes > 0 then
					return z, lanes[rng:NextInteger(1, #lanes)]
				end
			end
		end
	end
	return nil, nil
end

-- Milieu d'un piège au sol (il ne fait que ralentir) près de `target`, sur une voie vivante et libre de tout autre
-- obstacle, hors de l'étendue `avoid` (IMP-159).
local function trapSpot(track: Track, rng: Random, target: number, biomeId: string, avoid: { number }?): (number?, number?)
	local options: { { number } } = {}
	for i, row in track.Rows do
		for _, o in row.Items do
			local z = o.Offset + o.Depth / 2
			if CollisionConfig.categoryOf(biomeId, o.Type) ~= "Ground" or isDynamic(o) or math.abs(z - target) > CreatureConfig.TrapSpotWindow then
				continue
			elseif z < track.Lo or z > track.Hi or (avoid and z > avoid[1] - CREATURE_MARGIN and z < avoid[2] + CREATURE_MARGIN) then
				continue
			end
			for lane = o.LaneFrom, o.LaneTo do
				-- Grande fosse (mur pour le générateur, IMP-167) : ses voies ne sont pas « vivantes », mais on y passe en ralentissant.
				if (track.Alive[i][lane] or o.Kind == "Wall") and not blocked(track, lane, z, o) then
					table.insert(options, { z, lane })
				end
			end
		end
	end
	if #options == 0 then
		return nil, nil
	end
	local pick = options[rng:NextInteger(1, #options)]
	return pick[1], pick[2]
end

local function placeCreatures(seed: number, plan: SegmentPlan, tracks: { Track }, reservedFor: { [Track]: { { number } } }): { CreatureSpot }
	local encounter = CreatureSpawns.schedule(seed, plan.Rules).BySegment[plan.Index]
	if not encounter then
		return {}
	end
	local rng = Random.new(mix(seed, plan.Index, 13))
	local target = encounter.At - plan.Index * RunConfig.segmentLength()
	local trunk: { Track: Track, Z: number, Lane: number, Trap: boolean }? = nil
	local sides: { { Track: Track, Z: number, Lane: number, Trap: boolean } } = {}
	for _, t in tracks do
		if encounter.Risky and t.Side ~= Fork.RiskySide then
			continue
		end
		local avoid = if reservedFor[t] then reservedFor[t][1] else nil
		local z, lane, trap = nil, nil, false
		if rng:NextNumber() < CreatureConfig.TrapSpotChance then
			z, lane = trapSpot(t, rng, target, plan.BiomeId, avoid)
			trap = z ~= nil
		end
		if not z then
			z, lane = creatureSpot(t, rng, target, avoid)
		end
		if not z and encounter.Risky then
			z, lane = creatureSpot(t, rng, target, nil) -- garantie : au besoin, près d'un bonus
		end
		if z and lane then
			local found = { Track = t, Z = z, Lane = lane, Trap = trap }
			if t.Side then
				table.insert(sides, found)
			elseif not trunk or math.abs(z - target) < math.abs(trunk.Z - target) then
				trunk = found
			end
		end
	end
	local chosen = if trunk then { trunk } else {}
	if encounter.Risky then
		chosen = sides
	elseif #sides == 2 and (not trunk or math.abs(sides[1].Z - target) < math.abs(trunk.Z - target)) then
		chosen = sides
	end
	local out: { CreatureSpot } = {}
	for _, c in chosen do
		local side = c.Track.Side
		local rank = if side == nil then 990 elseif side == Fork.SafeSide then 991 else 992
		table.insert(out, { Id = plan.Index * 1000 + rank, Lane = c.Lane, Offset = c.Z, Side = side, Trap = c.Trap or nil })
		reservedFor[c.Track] = reservedFor[c.Track] or {}
		table.insert(reservedFor[c.Track], { c.Z - CREATURE_MARGIN, c.Z + CREATURE_MARGIN })
	end
	return out
end

-- Pièces, bonus et créatures du segment `plan` pour la course de graine `seed` (triés par identifiant).
function CoinGenerator.layout(seed: number, plan: SegmentPlan): Layout
	local L = RunConfig.segmentLength()
	local rng = Random.new(mix(seed, plan.Index, 7))
	local edge = RunConfig.EdgeBuffer * plan.Scale
	local first = if plan.Index == 0 then 40 else plan.ClearStart
	local tracks: { Track } = {}
	local zone = plan.Fork
	if not zone then
		local t = buildTrack(plan, nil, first, L - edge)
		if t then
			table.insert(tracks, t)
		end
	else
		-- Bifurcation : tronc commun hors de la zone, puis la portion parallèle de chaque piste.
		local segStart = plan.Index * L
		local zs, ze = zone.Start - segStart, zone.End - segStart
		if zs > 0 then
			local t = buildTrack(plan, nil, first, math.min(zs, L) - edge)
			if t then
				table.insert(tracks, t)
			end
		end
		if ze < L then
			local t = buildTrack(plan, nil, math.max(ze, 0) + edge, L - edge)
			if t then
				table.insert(tracks, t)
			end
		end
		local ps, pe = math.max(zs + zone.Def.Ramp, 0), math.min(ze - zone.Def.Ramp, L)
		for _, side in { Fork.SafeSide, Fork.RiskySide } do
			local t = buildTrack(plan, side, ps + edge, pe - edge)
			if t then
				table.insert(tracks, t)
			end
		end
	end
	-- Bonus (IMP-035) : tirage séparé, sur une des pistes du segment.
	local bonusRng = Random.new(mix(seed, plan.Index, 11))
	local bonuses: { Bonus } = {}
	local coins: { Coin } = {}
	local reservedFor: { [Track]: { { number } } } = {}
	if plan.Index >= BonusConfig.FirstSegment and #tracks > 0 and bonusRng:NextNumber() < BonusConfig.SpawnChance then
		local kind = pickKind(bonusRng)
		local t = tracks[bonusRng:NextInteger(1, #tracks)]
		local bonus, range = placeBonus(t, bonusRng, kind)
		-- Bouclier plus rare dans les zones avancées (IMP-067), tirage à part : les autres ne changent pas.
		local zoneNumber = Difficulty.zoneAt(plan.Index * RunConfig.SegmentLengthMeters)
		local keep = kind ~= "Shield" or Random.new(mix(seed, plan.Index, 17)):NextNumber() < BonusConfig.shieldShare(zoneNumber, Difficulty.ZoneCount)
		if bonus and range and keep and not plan.Rules.BlockedBonus[kind] then
			bonus.Id = plan.Index * 1000 + 900 + 1
			table.insert(bonuses, bonus)
			reservedFor[t] = { range }
		end
	end
	local creatures = placeCreatures(seed, plan, tracks, reservedFor)
	for _, t in tracks do
		fillTrack(t, rng, coins, reservedFor[t])
	end
	for k, c in coins do
		c.Id = plan.Index * 1000 + k
	end
	return { Coins = coins, Bonuses = bonuses, Creatures = creatures }
end

local function cachedLayout(seed: number, index: number, rules: RunRules.Rules, cache: { [number]: Layout }?): Layout
	local layout = cache and cache[index]
	if not layout then
		layout = CoinGenerator.layout(seed, ObstacleGenerator.planSegment(seed, index, rules))
		if cache then
			cache[index] = layout
		end
	end
	return layout :: Layout
end

-- Place d'une gemme dans le segment `index` (IMP-075) : voie libre atteignable, à l'écart des pièces, bonus et
-- créatures de cette voie. nil dans une bifurcation ou si rien ne convient. Pour le serveur.
local GEM_MARGIN = 14
function CoinGenerator.gemSpot(seed: number, index: number, rules: RunRules.Rules, cache: { [number]: Layout }?): (number?, number?)
	local plan = ObstacleGenerator.planSegment(seed, index, rules)
	if plan.Fork then
		return nil, nil
	end
	local edge = RunConfig.EdgeBuffer * plan.Scale
	local track = buildTrack(plan, nil, if index == 0 then 40 else plan.ClearStart, RunConfig.segmentLength() - edge)
	if not track or track.Hi - track.Lo < 30 then
		return nil, nil
	end
	local layout = cachedLayout(seed, index, rules, cache)
	local rng = Random.new(mix(seed, index, 19))
	for _ = 1, 60 do
		local z, lane = rng:NextNumber(track.Lo + 10, track.Hi - 10), rng:NextInteger(1, LANES)
		local ok = reachable(track, lane, z) and reachable(track, lane, z - 8) and reachable(track, lane, z + 8)
		for _, list in { layout.Coins, layout.Bonuses, layout.Creatures } :: { { any } } do
			for _, item in list do
				ok = ok and not (item.Lane == lane and math.abs(item.Offset - z) < GEM_MARGIN)
			end
		end
		if ok then
			return lane, z
		end
	end
	return nil, nil
end

function CoinGenerator.coinsFor(seed: number, plan: SegmentPlan): { Coin }
	return CoinGenerator.layout(seed, plan).Coins
end

-- Pièce d'identifiant `id` pour la course `seed` (nil si elle n'existe pas). Pour le serveur.
function CoinGenerator.find(seed: number, id: number, rules: RunRules.Rules, cache: { [number]: Layout }?): Coin?
	local index = id // 1000
	local k = id % 1000
	if index < 0 or k < 1 or k >= 900 then
		return nil
	end
	return cachedLayout(seed, index, rules, cache).Coins[k]
end

-- Bonus d'identifiant `id` (nil s'il n'existe pas). Pour le serveur.
function CoinGenerator.findBonus(seed: number, id: number, rules: RunRules.Rules, cache: { [number]: Layout }?): Bonus?
	local index = id // 1000
	local k = id % 1000 - 900
	if index < 0 or k < 1 then
		return nil
	end
	return cachedLayout(seed, index, rules, cache).Bonuses[k]
end

-- La rencontre du segment `index` est-elle posée sur un piège au sol (IMP-159) ? Pour le serveur.
function CoinGenerator.creatureOnTrap(seed: number, index: number, rules: RunRules.Rules, cache: { [number]: Layout }?): boolean
	for _, c in cachedLayout(seed, index, rules, cache).Creatures do
		if c.Trap then
			return true
		end
	end
	return false
end

-- Créature d'identifiant `id` (nil si elle n'existe pas). Pour le serveur.
function CoinGenerator.findCreature(seed: number, id: number, rules: RunRules.Rules, cache: { [number]: Layout }?): CreatureSpot?
	if id < 0 or id % 1000 < 990 then
		return nil
	end
	for _, c in cachedLayout(seed, id // 1000, rules, cache).Creatures do
		if c.Id == id then
			return c
		end
	end
	return nil
end

return CoinGenerator
