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
export type Variant = { Id: string, Name: string, Chance: number, Income: number, Color: Color3 }

CreatureConfig.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Celestial", "Secret" }
CreatureConfig.Rarities = {
	Common = { Name = "Commune", Chance = 55, Income = 10, Color = Color3.fromRGB(90, 200, 90) },
	Uncommon = { Name = "Peu commune", Chance = 25, Income = 25, Color = Color3.fromRGB(150, 165, 190) },
	Rare = { Name = "Rare", Chance = 10, Income = 50, Color = Color3.fromRGB(70, 150, 255) },
	Epic = { Name = "Épique", Chance = 7, Income = 100, Color = Color3.fromRGB(180, 90, 240) },
	Legendary = { Name = "Légendaire", Chance = 3, Income = 200, Color = Color3.fromRGB(255, 170, 40) },
	-- Céleste (décision du propriétaire du 2026-12-12) : une par zone à partir de la zone 5, jamais tirée en course (chance 0) ;
	-- seulement au bout d'une voie céleste (SkyRarities).
	Celestial = { Name = "Céleste", Chance = 0, Income = 350, Color = Color3.fromRGB(70, 230, 200) },
	-- Secrète (décision du propriétaire du 2026-12-11) : jamais tirée en course (chance 0) ; seulement par le portail trou noir.
	Secret = { Name = "Secrète", Chance = 0, Income = 500, Color = Color3.fromRGB(185, 168, 255) },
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
	BromeliadCapybara = { Name = "Capybrome", Rarity = "Common", Zone = 10, Height = 3 },
	JadeToucan = { Name = "Toucanjade", Rarity = "Uncommon", Zone = 10, Height = 3 },
	MaskTapir = { Name = "Masquapir", Rarity = "Rare", Zone = 10, Height = 4 },
	JaguarKing = { Name = "Jaguaroi", Rarity = "Epic", Zone = 10, Height = 7.5 },
	PyramidGorilla = { Name = "Gorillamide", Rarity = "Legendary", Zone = 10, Height = 10 },
	StarQuetzal = { Name = "Quetzastral", Rarity = "Secret", Zone = 10, Height = 15 }, -- grande, comme demandé
	PeakEagle = { Name = "Aiglastre", Rarity = "Celestial", Zone = 5, Height = 12 }, -- Célestes : 12 (propriétaire, 2026-12-12)
	SkyKoi = { Name = "Carpastre", Rarity = "Celestial", Zone = 6, Height = 12 },
	SkyIbex = { Name = "Bouquetastre", Rarity = "Celestial", Zone = 7, Height = 12 },
	SkyJelly = { Name = "Médusastre", Rarity = "Celestial", Zone = 8, Height = 12 },
	SkyMoth = { Name = "Papillastre", Rarity = "Celestial", Zone = 9, Height = 12 },
	SkySloth = { Name = "Paresseastre", Rarity = "Celestial", Zone = 10, Height = 12 },
} :: { [string]: Species }

-- Courte description montrée sur la carte d'ouverture d'un bloc (décision du propriétaire du 2026-12-11).
CreatureConfig.Descriptions = {
	HollowGuardian = "Un petit gardien de bois creux qui veille sur la forêt.",
	WanderingSeed = "Une graine vivante qui roule au gré du vent.",
	Fragment = "Un éclat de pierre ancienne réveillé par la magie des bois.",
	SylvanElder = "Un vieil esprit de la forêt, couvert de mousse et de racines.",
	ForgottenColossus = "Un géant de pierre endormi depuis des siècles sous les arbres.",
	DuneFennec = "Un fennec des dunes au dos hérissé d'épines de cactus.",
	JarScarab = "Un scarabée qui transporte sa maison dans une jarre.",
	MirageRay = "Une raie qui nage dans l'air brûlant du désert.",
	SolarCobra = "Un cobra dont la collerette brille comme le soleil.",
	LastOasis = "Une oasis vivante, la dernière source du désert.",
	MatchAxolotl = "Un axolotl dont les branchies brûlent comme des allumettes.",
	AnvilDuck = "Un canard lourd comme une enclume, forgé dans la lave.",
	ObsidianMantis = "Une mante aux lames tranchantes d'obsidienne.",
	OrganLion = "Un lion dont la crinière gronde comme des tuyaux d'orgue.",
	ForgeDragon = "Le dragon de la forge, né au cœur du volcan.",
	SootHedgehog = "Un hérisson couvert de suie aux piquants fumants.",
	LanternCrab = "Un bernard-l'ermite qui vit dans une lanterne.",
	AshMoth = "Un papillon de cendre aux ailes de braise.",
	OssuaryMammoth = "Un mammouth d'os blanchis par les cendres.",
	AshPhoenix = "Le phénix qui renaît sans fin de ses cendres.",
	CairnMarmot = "Une marmotte qui empile des pierres en cairns.",
	GongArmadillo = "Un tatou dont la carapace sonne comme un gong.",
	WindsockFerret = "Un furet qui flotte au vent comme une manche à air.",
	BridgeSpider = "Une araignée géante qui tisse des ponts entre les sommets.",
	MountainWhale = "Une baleine qui nage entre les montagnes.",
	GeodeFrog = "Une grenouille au dos de géode cristalline.",
	CascadeSnail = "Un escargot dont la coquille déverse une cascade.",
	CrystalWolf = "Un loup couvert de gemmes étincelantes.",
	PrismPeacock = "Un paon dont la roue décompose la lumière.",
	SpringHydra = "Une hydre à trois têtes, gardienne des sources.",
	FirHare = "Un lièvre déguisé en petit sapin enneigé.",
	SledOtter = "Une loutre qui dévale les pentes sur sa luge.",
	StormOwl = "Une chouette qui fait tourner les tempêtes de neige.",
	FrostMoose = "Un élan aux bois couverts de givre.",
	AuroraLynx = "Un lynx qui porte les aurores sur son pelage.",
	HourglassPenguin = "Un manchot qui garde un sablier dans le ventre.",
	TowerWalrus = "Un morse qui porte une tour de glace sur le dos.",
	ClockErmine = "Une hermine qui compte les minutes du palais.",
	ChandelierSwan = "Un cygne paré d'un lustre de cristal.",
	ChronoUnicorn = "Une licorne qui fait tourner le temps.",
	CobbleTortoise = "Une tortue à la carapace de vieux pavés.",
	TilePangolin = "Un pangolin couvert de tuiles anciennes.",
	RingChameleon = "Un caméléon qui se cache dans les anneaux des ruines.",
	ColonnadeHeron = "Un héron haut perché sur les colonnes.",
	PantheonSerpent = "Un serpent géant enroulé autour d'un temple.",
	BromeliadCapybara = "Un capybara qui fait pousser des fleurs sur sa tête.",
	JadeToucan = "Un toucan au bec de jade sculpté.",
	MaskTapir = "Un tapir caché derrière un masque ancien.",
	JaguarKing = "Le jaguar roi de la jungle antique.",
	PyramidGorilla = "Un gorille aussi massif qu'une pyramide.",
	StarQuetzal = "Un serpent à plumes venu des étoiles, couronné d'or.",
	PeakEagle = "Un aigle des sommets qui vole jusqu'aux étoiles.",
	SkyKoi = "Une carpe koï céleste qui devient dragon.",
	SkyIbex = "Un bouquetin qui bondit de nuage en nuage.",
	SkyJelly = "Une méduse-horloge qui flotte dans le palais de glace.",
	SkyMoth = "Un papillon aux ailes en mosaïque de fresque.",
	SkySloth = "Un paresseux-idole suspendu à une poutre de temple.",
} :: { [string]: string }

-- Slots : le même pour toutes (décision du propriétaire du 2026-12-11), sinon le compteur du sac trahirait la taille d'un bloc.
CreatureConfig.Sizes = {
	{ Name = "Petite", Chance = 30, Income = 1.1, Slots = 1, Scale = 0.75 },
	{ Name = "Normale", Chance = 55, Income = 1, Slots = 1, Scale = 1 },
	{ Name = "Big", Chance = 15, Income = 1.2, Slots = 1, Scale = 1.35 },
} :: { Size }

-- Variantes (IMP-169, décisions du propriétaire du 2026-12-10) : tirées indépendamment de l'espèce et de la taille,
-- mêmes chances pour toutes les créatures et dans toutes les zones, sans effet de la chance. Chance en % ; la
-- première (Normal) prend le reste pour faire 100 %. Income : multiplicateur de revenu. Les identifiants sont
-- sauvegardés : ne jamais les renommer ; on peut en ajouter à la fin.
CreatureConfig.Variants = {
	{ Id = "Normal", Name = "Normal", Chance = 0, Income = 1, Color = Color3.fromRGB(255, 255, 255) },
	{ Id = "Silver", Name = "Silver", Chance = 4, Income = 1.5, Color = Color3.fromRGB(205, 215, 225) },
	{ Id = "Gold", Name = "Gold", Chance = 1, Income = 2, Color = Color3.fromRGB(255, 200, 40) },
	{ Id = "Ruby", Name = "Ruby", Chance = 0.25, Income = 3, Color = Color3.fromRGB(235, 40, 70) },
	{ Id = "Diamond", Name = "Diamond", Chance = 0.1, Income = 5, Color = Color3.fromRGB(140, 230, 255) },
	{ Id = "Neon", Name = "Neon", Chance = 0.02, Income = 10, Color = Color3.fromRGB(60, 255, 140) },
	{ Id = "Shadow", Name = "Shadow", Chance = 0.005, Income = 20, Color = Color3.fromRGB(150, 90, 210) },
	{ Id = "Rainbow", Name = "Rainbow", Chance = 0.001, Income = 50, Color = Color3.fromRGB(255, 120, 220) },
} :: { Variant }
do
	local others = 0
	for i = 2, #CreatureConfig.Variants do
		others += CreatureConfig.Variants[i].Chance
	end
	assert(others < 100, "CreatureConfig : variantes au-delà de 100 %")
	CreatureConfig.Variants[1].Chance = 100 - others
end
CreatureConfig.VariantById = {} :: { [string]: Variant }
for _, v in CreatureConfig.Variants do
	CreatureConfig.VariantById[v.Id] = v
end

-- Variante d'une créature (nil ou inconnue : Normal, créatures d'avant IMP-169).
function CreatureConfig.variant(id: string?): Variant
	return (id and CreatureConfig.VariantById[id]) or CreatureConfig.Variants[1]
end

-- Multiplicateur de revenu selon la zone d'origine de la créature.
CreatureConfig.ZoneIncome = { 1, 1.5, 2.25, 3.4, 5, 7.5, 11, 16, 23, 33, 47, 67, 95, 135, 190, 270, 380, 530, 740, 1000 }

-- Niveaux du sac et de l'enclos.
CreatureConfig.MaxLevel = 20
CreatureConfig.BagBase, CreatureConfig.BagPerLevel = 5, 2 -- 5 places au niveau 1 (propriétaire, 2026-12-11), 43 au niveau 20
CreatureConfig.PenBase, CreatureConfig.PenPerLevel = 10, 5
-- Prix pour atteindre les niveaux 2 à 20 (P-004, validés par le propriétaire le 2026-12-11, tirés de `tools/balance`) ;
-- au-delà de la liste : × CostGrowth par niveau.
CreatureConfig.BagCosts = {
	500, 1750, 6120, 14000, 49000, 172000, 600000, 2100000, 6400000, 8370000,
	15900000, 31100000, 55100000, 94200000, 163000000, 270000000, 400000000, 600000000, 875000000,
}
CreatureConfig.PenCosts = {
	1000, 3500, 12200, 29000, 102000, 355000, 1240000, 4350000, 13000000, 17600000,
	33200000, 65200000, 114000000, 194000000, 334000000, 565000000, 850000000, 1250000000, 1850000000,
}
CreatureConfig.CostGrowth = 2.2

-- Amélioration « Chance » (IMP-071), niveaux 0 à 10 : points ajoutés à chaque rareté par niveau (somme nulle).
-- Prix croissants (× 3,1 par niveau, IMP-177) : le dernier niveau vaut environ 2 h de revenus d'un enclos de la zone 10.
-- Règle de tous les prix fixes (décision du propriétaire du 2026-12-11) : chaque niveau coûte plus que le précédent, et le
-- dernier vaut environ 2 h de revenus de la zone où l'on devrait le finir (Gold 6, Bouclier et Durée 8, Chance et Gemmes 10).
CreatureConfig.LuckPerLevel = { Common = -2, Uncommon = 0.3, Rare = 0.7, Epic = 0.6, Legendary = 0.4, Celestial = 0, Secret = 0 } :: { [string]: number }
CreatureConfig.LuckCosts = { 600, 1900, 5800, 18000, 56000, 170000, 530000, 1700000, 5100000, 16000000 }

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
-- Créature garantie au bout d'une voie céleste (IMP-180) : chances (%) par rareté. Céleste (décision du propriétaire du
-- 2026-12-12) : 1 % par zone traversée, donc 4 % des voies (une zone sur 4 en a une) ; la Chance la double au niveau 10,
-- en la prenant à l'épique.
CreatureConfig.SkyPathChance = 0.25 -- voie céleste par zone (SkyPath.Chance)
CreatureConfig.SkyRarities = { Epic = 72, Legendary = 24, Celestial = 4 } :: { [string]: number }
CreatureConfig.SkyCelestialPerLuck = 0.4

-- Chances (%) de la récompense d'une voie céleste au niveau de Chance `luck` (total : 100).
function CreatureConfig.skyRarities(luck: number): { [string]: number }
	local extra = CreatureConfig.SkyCelestialPerLuck * math.clamp(luck, 0, #CreatureConfig.LuckCosts)
	local sky = table.clone(CreatureConfig.SkyRarities)
	sky.Epic -= extra
	sky.Celestial += extra
	return sky
end
-- Portail trou noir (décision du propriétaire du 2026-12-11) : une chance sur 25 par zone qui a une Secrète. Elle sert
-- aussi au nombre de rareté d'une Secrète, à la place de la chance de sa rareté.
CreatureConfig.PortalChance = 1 / 25
CreatureConfig.TrapSpotWindow = 250 -- studs autour de la place visée (un segment fait 300 studs)

function CreatureConfig.slots(size: number): number
	return CreatureConfig.Sizes[size].Slots
end

-- Seul calcul du revenu d'une créature (pièces par minute). `variant` : nil = Normal.
function CreatureConfig.income(species: string, size: number, variant: string?): number
	local def = CreatureConfig.Species[species]
	return CreatureConfig.Rarities[def.Rarity].Income * CreatureConfig.ZoneIncome[def.Zone] * CreatureConfig.Sizes[size].Income * CreatureConfig.variant(variant).Income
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

-- Poids de la rareté `rank` : imposé par `forced` (récompense de voie céleste), sinon rarityWeight.
local function weightOf(rank: number, luck: number, boost: number, forced: { [string]: number }?): number
	return if forced then forced[CreatureConfig.RarityOrder[rank]] or 0 else CreatureConfig.rarityWeight(rank, luck, boost)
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

-- Espèces tirées dans la zone `zone` : celles de la dernière zone qui en a (IMP-100).
local function poolOf(zone: number): { [string]: { string } }
	local from = zone
	while from > 1 and not byZone[from] do
		from -= 1
	end
	return byZone[from]
end

-- Chance (0 à 1) de la taille `size`, avec les chances de la course (`sizeChances` vide : normales).
local function sizeChance(size: number, sizeChances: { number }): number
	return (sizeChances[size] or CreatureConfig.Sizes[size].Chance) / 100
end

-- Tirage d'une rencontre dans la zone `zone`, au niveau de chance `luck` : espèce, taille et variante, indépendantes.
-- `boost` et `sizeChances` (vide : chances normales) viennent des règles de la course.
function CreatureConfig.roll(rng: Random, zone: number, luck: number, boost: number, sizeChances: { number }, forced: { [string]: number }?): (string, number, string)
	local pool = poolOf(zone)
	local total = 0
	for rank, rarity in CreatureConfig.RarityOrder do
		total += if pool[rarity] then weightOf(rank, luck, boost, forced) else 0
	end
	local species = ""
	local r = rng:NextNumber() * total
	for rank, rarity in CreatureConfig.RarityOrder do
		local list = pool[rarity]
		local weight = weightOf(rank, luck, boost, forced)
		if list and weight > 0 then -- poids nul (Secrète) : jamais tirée, même par un arrondi
			species = list[rng:NextInteger(1, #list)]
			r -= weight
			if r < 0 then
				break
			end
		end
	end
	local size = 2
	local s = rng:NextNumber()
	for k in CreatureConfig.Sizes do
		s -= sizeChance(k, sizeChances)
		if s < 0 then
			size = k
			break
		end
	end
	local variant = CreatureConfig.Variants[1].Id
	local v = rng:NextNumber() * 100
	for _, def in CreatureConfig.Variants do
		v -= def.Chance
		if v < 0 then
			variant = def.Id
			break
		end
	end
	return species, size, variant
end

-- Chance réelle (0 à 1) d'obtenir cette rareté, cette taille et cette variante lors d'un tirage de `roll` avec les
-- mêmes réglages (IMP-169). Rareté : son poids divisé par le total des raretés présentes dans la zone, exactement
-- comme le tirage. Les trois tirages étant indépendants, la chance de la combinaison est le produit.
function CreatureConfig.chanceOf(species: string, size: number, variant: string?, zone: number, luck: number, boost: number, sizeChances: { number }): number
	local rarity = CreatureConfig.Species[species].Rarity
	if rarity == "Celestial" then -- voie céleste dans la zone, puis sa part de la récompense
		return CreatureConfig.SkyPathChance * CreatureConfig.skyRarities(luck).Celestial / 100 * sizeChance(size, sizeChances) * CreatureConfig.variant(variant).Chance / 100
	end
	if rarity == "Secret" then
		return CreatureConfig.PortalChance * sizeChance(size, sizeChances) * CreatureConfig.variant(variant).Chance / 100
	end
	local pool = poolOf(zone)
	local total, mine = 0, 0
	for rank, name in CreatureConfig.RarityOrder do
		if pool[name] then
			local w = CreatureConfig.rarityWeight(rank, luck, boost)
			total += w
			if name == rarity then
				mine = w
			end
		end
	end
	return (mine / total) * sizeChance(size, sizeChances) * CreatureConfig.variant(variant).Chance / 100
end

-- « 1 sur N » enregistré avec la créature (N = 1 / chance), arrondi pour la sauvegarde et les attributs.
function CreatureConfig.oddsOf(chance: number): number
	local n = 1 / math.max(chance, 1e-15)
	return if n >= 100 then math.round(n) else math.round(n * 100) / 100
end

-- Créature sans « 1 sur N » enregistré (d'avant IMP-169) : chances de base, dans sa zone d'origine.
function CreatureConfig.defaultOdds(species: string, size: number, variant: string?): number
	return CreatureConfig.oddsOf(CreatureConfig.chanceOf(species, size, variant, CreatureConfig.Species[species].Zone, 0, 1, {}))
end

-- Nombre affiché (course et hub) : le « 1 sur N » multiplié par le multiplicateur de revenu de la zone d'origine de
-- l'espèce. Pour l'impressionner seulement : les chances d'apparition n'en dépendent pas (décision du propriétaire
-- du 2026-12-10).
function CreatureConfig.shownOdds(species: string, odds: number): number
	return odds * CreatureConfig.ZoneIncome[CreatureConfig.Species[species].Zone]
end

-- Texte du nombre affiché, réduit par palier : 950, 1.25K, 265K, 3.4M, 12B, 1.5T (anglais, choix du propriétaire).
local SUFFIXES = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
local function trim(x: number, decimals: number): string
	local text = string.format(`%.{decimals}f`, x)
	if string.find(text, "%.") then
		text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "")
	end
	return text
end
function CreatureConfig.formatOdds(n: number): string
	for _, step in SUFFIXES do
		if n >= step[1] * 0.9995 then
			local x = n / step[1]
			return trim(x, if x >= 100 then 0 elseif x >= 10 then 1 else 2) .. step[2]
		end
	end
	return trim(n, if n >= 100 then 0 elseif n >= 10 then 1 else 2)
end

-- Variant : nil = Normal. Odds : « 1 sur N » au moment de la capture (nil : CreatureConfig.defaultOdds).
-- Sky : bloc d'une voie céleste, reconnaissable à son signe (décision du propriétaire du 2026-12-12).
export type Carried = { Species: string, Size: number, Variant: string?, Odds: number?, Sky: boolean?, Gift: boolean? } -- Gift : bloc garanti du tutoriel (serveur seulement)

-- Clé d'une créature : « Espèce:Taille:Variante:N », suivie de « :S » pour un bloc d'une voie céleste. Sert aux attributs RunBag, HubBag et Pen, et à reconnaître une
-- créature de la pile dans l'enclos. Les anciennes clés « Espèce:Taille » restent lisibles.
function CreatureConfig.key(c: Carried): string
	local odds = c.Odds or CreatureConfig.defaultOdds(c.Species, c.Size, c.Variant)
	return `{c.Species}:{c.Size}:{CreatureConfig.variant(c.Variant).Id}:{odds}` .. (if c.Sky then ":S" else "")
end

-- Contenu du sac publié dans l'attribut RunBag du joueur, dans l'ordre des captures.
function CreatureConfig.encodeBag(bag: { Carried }): string
	local out = {}
	for _, c in bag do
		table.insert(out, CreatureConfig.key(c))
	end
	return table.concat(out, ",")
end

function CreatureConfig.decodeBag(text: any): { Carried }
	local bag: { Carried } = {}
	if type(text) == "string" then
		for item in string.gmatch(text, "[^,]+") do
			local fields = string.split(item, ":")
			local species, size, variant, odds = fields[1], tonumber(fields[2]), fields[3], tonumber(fields[4])
			if species and CreatureConfig.Species[species] and size and CreatureConfig.Sizes[size] then
				local v = CreatureConfig.variant(variant).Id
				table.insert(bag, {
					Species = species,
					Size = size,
					Variant = v,
					Odds = odds or CreatureConfig.defaultOdds(species, size, v),
					Sky = if fields[5] == "S" then true else nil,
				})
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
		if kept and CreatureConfig.key(kept) == CreatureConfig.key(c) then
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
