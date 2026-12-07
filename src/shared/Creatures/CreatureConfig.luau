--!strict
-- Créatures (IMP-050) : catalogue, tailles, raretés, capacités et revenus. Partagé client / serveur.
-- Toutes les valeurs viennent du propriétaire (2026-12-07).
--
-- Ajouter une créature : une entrée dans Species, avec la zone d'où elle vient. Une zone sans créature
-- utilise celles de la zone 1 ; dès qu'une espèce lui est déclarée, la zone n'utilise plus que les siennes.
-- Le tirage choisit d'abord la rareté, puis une espèce de cette rareté.
-- Les identifiants (espèces, tailles 1 à 3) sont sauvegardés : ne jamais les renommer.

local CreatureConfig = {}

export type Species = { Name: string, Rarity: string, Zone: number, Height: number, Color: Color3, Eyes: Color3 }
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
	HollowGuardian = { Name = "Gardien creux", Rarity = "Common", Zone = 1, Height = 3, Color = Color3.fromRGB(140, 95, 55), Eyes = Color3.fromRGB(255, 225, 110) },
	WanderingSeed = { Name = "Graine errante", Rarity = "Uncommon", Zone = 1, Height = 3, Color = Color3.fromRGB(230, 210, 165), Eyes = Color3.fromRGB(255, 215, 90) },
	Fragment = { Name = "Fragment", Rarity = "Rare", Zone = 1, Height = 4, Color = Color3.fromRGB(125, 125, 130), Eyes = Color3.fromRGB(90, 190, 255) },
	SylvanElder = { Name = "Ancien sylvestre", Rarity = "Epic", Zone = 1, Height = 5.5, Color = Color3.fromRGB(225, 225, 215), Eyes = Color3.fromRGB(90, 220, 200) },
	ForgottenColossus = { Name = "Colosse oublié", Rarity = "Legendary", Zone = 1, Height = 7, Color = Color3.fromRGB(95, 110, 60), Eyes = Color3.fromRGB(90, 255, 180) },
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

-- Rencontres (secondes de course à vitesse normale)
CreatureConfig.FirstEncounter = { 11, 14 } -- rien pendant les 10 premières secondes
CreatureConfig.IntervalStart = 27 -- entre deux rencontres, en début de zone…
CreatureConfig.IntervalEnd = 23 -- …et en fin de zone
CreatureConfig.IntervalJitter = 3 -- variation, en plus ou en moins
CreatureConfig.MaxEncounters = 150 -- par course (plus d'une heure)

-- Capture : même voie que la créature (studs sur le côté et dans l'axe).
CreatureConfig.CaptureHalfWidth = 4.5
CreatureConfig.CaptureDepth = 3
-- Créatures perdues par collision, les plus anciennes d'abord.
CreatureConfig.LossByCategory = { Ground = 1, Physical = 2 }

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

-- Tirage d'une rencontre dans la zone `zone` : espèce et taille, indépendantes.
function CreatureConfig.roll(rng: Random, zone: number): (string, number)
	local pool = byZone[zone] or byZone[1]
	local total = 0
	for _, rarity in CreatureConfig.RarityOrder do
		total += if pool[rarity] then CreatureConfig.Rarities[rarity].Chance else 0
	end
	local species = ""
	local r = rng:NextNumber() * total
	for _, rarity in CreatureConfig.RarityOrder do
		local list = pool[rarity]
		if list then
			species = list[rng:NextInteger(1, #list)]
			r -= CreatureConfig.Rarities[rarity].Chance
			if r < 0 then
				break
			end
		end
	end
	local s = rng:NextNumber() * 100
	for size, def in CreatureConfig.Sizes do
		s -= def.Chance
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

function CreatureConfig.usedSlots(bag: { Carried }): number
	local used = 0
	for _, c in bag do
		used += CreatureConfig.slots(c.Size)
	end
	return used
end

return CreatureConfig
