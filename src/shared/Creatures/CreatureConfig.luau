--!strict
-- Créatures (IMP-050) : catalogue, tailles, raretés, capacités et revenus. Partagé client / serveur.
-- Toutes les valeurs viennent du propriétaire (2026-12-07).
--
-- Ajouter une créature : une entrée dans Species, avec la zone d'où elle vient. Une zone sans créature
-- utilise celles de la dernière zone précédente qui en a (IMP-100) ; dès qu'une espèce lui est déclarée, la zone n'utilise plus que les siennes.
-- Le tirage choisit d'abord la rareté, puis une espèce de cette rareté.
-- Les identifiants (espèces, tailles 1 à 3) sont sauvegardés : ne jamais les renommer.

local CreatureConfig = {}

export type Species = { Name: string, Rarity: string, Zone: number, Height: number }
export type Size = { Name: string, Chance: number, Income: number, Slots: number, Scale: number }

CreatureConfig.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }
CreatureConfig.Rarities = {
	Common = { Name = "Commune", Chance = 55, Income = 10, Color = Color3.fromRGB(90, 200, 90) },
	Uncommon = { Name = "Peu commune", Chance = 25, Income = 25, Color = Color3.fromRGB(150, 165, 190) },
	Rare = { Name = "Rare", Chance = 10, Income = 50, Color = Color3.fromRGB(70, 150, 255) },
	Epic = { Name = "Épique", Chance = 7, Income = 100, Color = Color3.fromRGB(180, 90, 240) },
	Legendary = { Name = "Légendaire", Chance = 3, Income = 200, Color = Color3.fromRGB(255, 170, 40) },
} :: { [string]: { Name: string, Chance: number, Income: number, Color: Color3 } }

-- Height : studs en taille Normale, sur le parcours et dans l'enclos (une voie fait 10 studs de large).
CreatureConfig.Species = {
	HollowGuardian = { Name = "Gardien creux", Rarity = "Common", Zone = 1, Height = 3 },
	WanderingSeed = { Name = "Graine errante", Rarity = "Uncommon", Zone = 1, Height = 3 },
	Fragment = { Name = "Fragment", Rarity = "Rare", Zone = 1, Height = 4 },
	SylvanElder = { Name = "Ancien sylvestre", Rarity = "Epic", Zone = 1, Height = 7.5 },
	ForgottenColossus = { Name = "Colosse oublié", Rarity = "Legendary", Zone = 1, Height = 10 },
	DuneFennec = { Name = "Fennépine", Rarity = "Common", Zone = 2, Height = 3 },
	JarScarab = { Name = "Scarajarre", Rarity = "Uncommon", Zone = 2, Height = 3 },
	MirageRay = { Name = "Raie des mirages", Rarity = "Rare", Zone = 2, Height = 4 },
	SolarCobra = { Name = "Naja solaire", Rarity = "Epic", Zone = 2, Height = 7.5 },
	LastOasis = { Name = "Dernière Oasis", Rarity = "Legendary", Zone = 2, Height = 10 },
	MatchAxolotl = { Name = "Allumelotl", Rarity = "Common", Zone = 3, Height = 3 },
	AnvilDuck = { Name = "Enclumard", Rarity = "Uncommon", Zone = 3, Height = 3 },
	ObsidianMantis = { Name = "Mante d'obsidienne", Rarity = "Rare", Zone = 3, Height = 4 },
	OrganLion = { Name = "Léorgue", Rarity = "Epic", Zone = 3, Height = 7.5 },
	ForgeDragon = { Name = "Draconflagre", Rarity = "Legendary", Zone = 3, Height = 10 },
	SootHedgehog = { Name = "Hérissuie", Rarity = "Common", Zone = 4, Height = 3 },
	LanternCrab = { Name = "Bernanterne", Rarity = "Uncommon", Zone = 4, Height = 3 },
	AshMoth = { Name = "Cendrelys", Rarity = "Rare", Zone = 4, Height = 4 },
	OssuaryMammoth = { Name = "Mammossature", Rarity = "Epic", Zone = 4, Height = 7.5 },
	AshPhoenix = { Name = "Phénécendre", Rarity = "Legendary", Zone = 4, Height = 10 },
	CairnMarmot = { Name = "Marmocairn", Rarity = "Common", Zone = 5, Height = 3 },
	GongArmadillo = { Name = "Tatougong", Rarity = "Uncommon", Zone = 5, Height = 3 },
	WindsockFerret = { Name = "Furevent", Rarity = "Rare", Zone = 5, Height = 4 },
	BridgeSpider = { Name = "Tissepont", Rarity = "Epic", Zone = 5, Height = 7.5 },
	MountainWhale = { Name = "Balaltitude", Rarity = "Legendary", Zone = 5, Height = 10 },
	GeodeFrog = { Name = "Grenode", Rarity = "Common", Zone = 6, Height = 3 },
	CascadeSnail = { Name = "Escarcade", Rarity = "Uncommon", Zone = 6, Height = 3 },
	CrystalWolf = { Name = "Lougemme", Rarity = "Rare", Zone = 6, Height = 4 },
	PrismPeacock = { Name = "Paoprisme", Rarity = "Epic", Zone = 6, Height = 7.5 },
	SpringHydra = { Name = "Trisource", Rarity = "Legendary", Zone = 6, Height = 10 },
	FirHare = { Name = "Sapinot", Rarity = "Common", Zone = 7, Height = 3 },
	SledOtter = { Name = "Luglutre", Rarity = "Uncommon", Zone = 7, Height = 3 },
	StormOwl = { Name = "Chouragan", Rarity = "Rare", Zone = 7, Height = 4 },
	FrostMoose = { Name = "Givrélan", Rarity = "Epic", Zone = 7, Height = 7.5 },
	AuroraLynx = { Name = "Aurorynx", Rarity = "Legendary", Zone = 7, Height = 10 },
	HourglassPenguin = { Name = "Sablingouin", Rarity = "Common", Zone = 8, Height = 3 },
	TowerWalrus = { Name = "Tourmorse", Rarity = "Uncommon", Zone = 8, Height = 3 },
	ClockErmine = { Name = "Herminute", Rarity = "Rare", Zone = 8, Height = 4 },
	ChandelierSwan = { Name = "Cygnelustre", Rarity = "Epic", Zone = 8, Height = 7.5 },
	ChronoUnicorn = { Name = "Chronocorne", Rarity = "Legendary", Zone = 8, Height = 10 },
	CobbleTortoise = { Name = "Pavortue", Rarity = "Common", Zone = 9, Height = 3 },
	TilePangolin = { Name = "Tuilangolin", Rarity = "Uncommon", Zone = 9, Height = 3 },
	RingChameleon = { Name = "Anneléon", Rarity = "Rare", Zone = 9, Height = 4 },
	ColonnadeHeron = { Name = "Héronnade", Rarity = "Epic", Zone = 9, Height = 7.5 },
	PantheonSerpent = { Name = "Serpanthéon", Rarity = "Legendary", Zone = 9, Height = 10 },
} :: { [string]: Species }

CreatureConfig.Sizes = {
	{ Name = "Petite", Chance = 30, Income = 1.1, Slots = 1, Scale = 0.75 },
	{ Name = "Normale", Chance = 55, Income = 1, Slots = 2, Scale = 1 },
	{ Name = "Big", Chance = 15, Income = 1.2, Slots = 3, Scale = 1.35 },
} :: { Size }

-- Multiplicateur de revenu selon la zone d'origine de la créature.
CreatureConfig.ZoneIncome = { 1, 1.5, 2.25, 3.4, 5, 7.5, 11, 16, 23, 33, 47, 67, 95, 135, 190, 270, 380, 530, 740, 1000 }

-- Niveaux du sac et de l'enclos.
CreatureConfig.MaxLevel = 20
CreatureConfig.BagBase, CreatureConfig.BagPerLevel = 10, 2
CreatureConfig.PenBase, CreatureConfig.PenPerLevel = 10, 5
-- Prix pour atteindre les niveaux 2 à 6 ; ensuite × CostGrowth par niveau (base provisoire).
CreatureConfig.BagCosts = { 500, 1500, 4000, 9000, 18000 }
CreatureConfig.PenCosts = { 1000, 3000, 7500, 15000, 30000 }
CreatureConfig.CostGrowth = 2.2

-- Amélioration « Chance » (IMP-071), niveaux 0 à 10 : points ajoutés à chaque rareté par niveau (somme nulle).
-- Prix des niveaux 1 à 10 : 756 100 pièces, soit 40 h de revenus d'un enclos de départ plein de créatures de la forêt.
CreatureConfig.LuckPerLevel = { Common = -2, Uncommon = 0.3, Rare = 0.7, Epic = 0.6, Legendary = 0.4 } :: { [string]: number }
CreatureConfig.LuckCosts = { 600, 1500, 3500, 7500, 15000, 28000, 55000, 105000, 190000, 350000 }

-- Rencontres (secondes de course à vitesse normale)
CreatureConfig.FirstEncounter = { 11, 14 } -- rien pendant les 10 premières secondes
CreatureConfig.IntervalStart = 24 -- entre deux rencontres, en début de zone…
CreatureConfig.IntervalEnd = 20 -- …et en fin de zone (27 et 23 avant IMP-104 : un peu plus de créatures)
CreatureConfig.IntervalJitter = 3 -- variation, en plus ou en moins
CreatureConfig.MaxEncounters = 170 -- par course (plus d'une heure)

-- Capture : même voie que la créature (studs sur le côté et dans l'axe).
CreatureConfig.CaptureHalfWidth = 4.5
CreatureConfig.CaptureDepth = 3
-- Créatures perdues par collision, tirées au hasard (IMP-106 : 1 aussi pour un choc physique, 2 avant).
-- Les pièges au sol ne font plus que ralentir, sans choc ni perte (IMP-159, décision du propriétaire du 2026-12-10).
CreatureConfig.LossByCategory = { Physical = 1 }
-- Créature sur un piège au sol (IMP-159) : quand la piste en a un près de la place visée, la créature y est posée
-- avec cette probabilité, et sa rareté suit les chances du dernier niveau de l'amélioration Chance.
CreatureConfig.TrapSpotChance = 0.75
CreatureConfig.TrapSpotWindow = 250 -- studs autour de la place visée (un segment fait 300 studs)

function CreatureConfig.slots(size: number): number
	return CreatureConfig.Sizes[size].Slots
end

-- Seul calcul du revenu d'une créature (pièces par minute).
function CreatureConfig.income(species: string, size: number): number
	local def = CreatureConfig.Species[species]
	return CreatureConfig.Rarities[def.Rarity].Income * CreatureConfig.ZoneIncome[def.Zone] * CreatureConfig.Sizes[size].Income
end

function CreatureConfig.bagCapacity(level: number): number
	return CreatureConfig.BagBase + (level - 1) * CreatureConfig.BagPerLevel
end

function CreatureConfig.penCapacity(level: number): number
	return CreatureConfig.PenBase + (level - 1) * CreatureConfig.PenPerLevel
end

-- Prix pour passer de `level` au niveau suivant (nil au niveau maximal), arrondi à deux chiffres.
function CreatureConfig.upgradeCost(costs: { number }, level: number): number?
	if level >= CreatureConfig.MaxLevel then
		return nil
	end
	if costs[level] then
		return costs[level]
	end
	local raw = costs[#costs] * CreatureConfig.CostGrowth ^ (level - #costs)
	local unit = 10 ^ (math.floor(math.log10(raw)) - 1)
	return math.round(raw / unit) * unit
end

function CreatureConfig.bagCost(level: number): number?
	return CreatureConfig.upgradeCost(CreatureConfig.BagCosts, level)
end

function CreatureConfig.penCost(level: number): number?
	return CreatureConfig.upgradeCost(CreatureConfig.PenCosts, level)
end

function CreatureConfig.luckCost(level: number): number?
	return CreatureConfig.LuckCosts[level + 1]
end

-- Probabilité (%) d'une rareté au niveau de chance `luck`.
function CreatureConfig.rarityChance(rarity: string, luck: number): number
	local level = math.clamp(luck, 0, #CreatureConfig.LuckCosts)
	return CreatureConfig.Rarities[rarity].Chance + CreatureConfig.LuckPerLevel[rarity] * level
end

-- Poids d'une rareté dans le tirage. `boost` (événement, RunRules.RarityBoost) favorise chaque rareté par rapport à
-- la précédente de RarityOrder, donc aussi une rareté ajoutée plus tard. Le tirage ramène le total à 100 %.
function CreatureConfig.rarityWeight(rank: number, luck: number, boost: number): number
	return CreatureConfig.rarityChance(CreatureConfig.RarityOrder[rank], luck) * boost ^ (rank - 1)
end

local byZone: { [number]: { [string]: { string } } } = {}
for id, def in CreatureConfig.Species do
	assert(CreatureConfig.Rarities[def.Rarity] and CreatureConfig.ZoneIncome[def.Zone], `CreatureConfig : {id} mal déclarée`)
	byZone[def.Zone] = byZone[def.Zone] or {}
	byZone[def.Zone][def.Rarity] = byZone[def.Zone][def.Rarity] or {}
	table.insert(byZone[def.Zone][def.Rarity], id)
end
for _, rarities in byZone do
	for _, list in rarities do
		table.sort(list)
	end
end

-- Tirage d'une rencontre dans la zone `zone`, au niveau de chance `luck` : espèce et taille, indépendantes.
-- `boost` et `sizeChances` (vide : chances normales) viennent des règles de la course.
function CreatureConfig.roll(rng: Random, zone: number, luck: number, boost: number, sizeChances: { number }): (string, number)
	local from = zone
	while from > 1 and not byZone[from] do
		from -= 1
	end
	local pool = byZone[from]
	local total = 0
	for rank, rarity in CreatureConfig.RarityOrder do
		total += if pool[rarity] then CreatureConfig.rarityWeight(rank, luck, boost) else 0
	end
	local species = ""
	local r = rng:NextNumber() * total
	for rank, rarity in CreatureConfig.RarityOrder do
		local list = pool[rarity]
		if list then
			species = list[rng:NextInteger(1, #list)]
			r -= CreatureConfig.rarityWeight(rank, luck, boost)
			if r < 0 then
				break
			end
		end
	end
	local s = rng:NextNumber() * 100
	for size, def in CreatureConfig.Sizes do
		s -= sizeChances[size] or def.Chance
		if s < 0 then
			return species, size
		end
	end
	return species, 2
end

export type Carried = { Species: string, Size: number }

-- Contenu du sac publié dans l'attribut RunBag du joueur, dans l'ordre des captures.
function CreatureConfig.encodeBag(bag: { Carried }): string
	local out = {}
	for _, c in bag do
		table.insert(out, `{c.Species}:{c.Size}`)
	end
	return table.concat(out, ",")
end

function CreatureConfig.decodeBag(text: any): { Carried }
	local bag: { Carried } = {}
	if type(text) == "string" then
		for species, size in string.gmatch(text, "(%w+):(%d)") do
			local n = tonumber(size) :: number
			if CreatureConfig.Species[species] and CreatureConfig.Sizes[n] then
				table.insert(bag, { Species = species, Size = n })
			end
		end
	end
	return bag
end

-- Créatures de `before` absentes de `after`, pour deux sacs dans l'ordre des captures.
function CreatureConfig.missing(before: { Carried }, after: { Carried }): { Carried }
	local out: { Carried } = {}
	local k = 1
	for _, c in before do
		local kept = after[k]
		if kept and kept.Species == c.Species and kept.Size == c.Size then
			k += 1
		else
			table.insert(out, c)
		end
	end
	return out
end

function CreatureConfig.usedSlots(bag: { Carried }): number
	local used = 0
	for _, c in bag do
		used += CreatureConfig.slots(c.Size)
	end
	return used
end

return CreatureConfig
