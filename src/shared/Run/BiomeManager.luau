--!strict
-- Identification du biome selon la distance parcourue (IMP-008). Partagé client / serveur.
--
-- Ordre des biomes (CLAUDE.md §5). Seule la forêt est construite : les suivants sont « prévus »
-- (nom uniquement). Au-delà du dernier biome construit, le système signale que le biome suivant
-- devrait commencer et continue avec le dernier biome construit.
--
-- Transitions : chaque biome a une zone de transition de TransitionMeters avant sa fin. Dans
-- cette zone, `blend` passe progressivement de 0 à 1 et TrackGenerator choisit le décor des
-- segments dans l'un ou l'autre biome avec cette probabilité : pas de coupure brutale, pas de
-- téléportation. Avec un seul biome construit, blend reste sans effet.

local Forest = require(script.Parent.Biomes.Forest)

export type BiomeDef = typeof(Forest)

export type Entry = {
	Id: string,
	DisplayName: string,
	LengthMeters: number,
	Def: BiomeDef?, -- nil = biome prévu, pas encore construit
}

export type Info = {
	Index: number,
	Entry: Entry,
	Def: BiomeDef, -- biome réellement utilisé pour construire
	StartMeters: number,
	EndMeters: number,
	Next: Entry?,
	Blend: number, -- 0 → 1 dans la zone de transition vers Next
	NextExpected: boolean, -- vrai si la distance a dépassé le dernier biome construit
}

local BiomeManager = {}

BiomeManager.TransitionMeters = 100

BiomeManager.Order = {
	{ Id = "Forest", DisplayName = Forest.DisplayName, LengthMeters = Forest.LengthMeters, Def = Forest },
	{ Id = "Desert", DisplayName = "Désert", LengthMeters = 1000 },
	{ Id = "Volcano", DisplayName = "Terres volcaniques", LengthMeters = 1000 },
	{ Id = "Ice", DisplayName = "Montagnes glacées", LengthMeters = 1000 },
	{ Id = "Titans", DisplayName = "Monde des titans", LengthMeters = 1000 },
} :: { Entry }

local function lastBuiltIndex(): number
	local last = 1
	for i, entry in BiomeManager.Order do
		if entry.Def then
			last = i
		else
			break
		end
	end
	return last
end

-- Biome à la distance `meters`.
function BiomeManager.getInfo(meters: number): Info
	local start = 0
	local built = lastBuiltIndex()
	for i, entry in BiomeManager.Order do
		local finish = start + entry.LengthMeters
		if meters < finish or i == #BiomeManager.Order then
			local nextEntry = BiomeManager.Order[i + 1]
			if i > built then
				-- Biome prévu mais non construit : on reste sur le dernier biome construit.
				local builtEntry = BiomeManager.Order[built]
				return {
					Index = i,
					Entry = entry,
					Def = builtEntry.Def :: BiomeDef,
					StartMeters = start,
					EndMeters = finish,
					Next = nextEntry,
					Blend = 0,
					NextExpected = true,
				}
			end
			local blend = 0
			if nextEntry and nextEntry.Def then
				blend = math.clamp((meters - (finish - BiomeManager.TransitionMeters)) / BiomeManager.TransitionMeters, 0, 1)
			end
			return {
				Index = i,
				Entry = entry,
				Def = entry.Def :: BiomeDef,
				StartMeters = start,
				EndMeters = finish,
				Next = nextEntry,
				Blend = blend,
				NextExpected = false,
			}
		end
		start = finish
	end
	error("BiomeManager : ordre des biomes vide")
end

-- Biome dont on construit un segment commençant à `meters` (transition progressive).
function BiomeManager.pickDef(meters: number, rng: Random): BiomeDef
	local info = BiomeManager.getInfo(meters)
	if info.Blend > 0 and info.Next and info.Next.Def and rng:NextNumber() < info.Blend then
		return info.Next.Def :: BiomeDef
	end
	return info.Def
end

-- Fins de biome (m) : seuils détectés par DistanceManager.
function BiomeManager.boundaries(): { number }
	local list = {}
	local start = 0
	for _, entry in BiomeManager.Order do
		start += entry.LengthMeters
		table.insert(list, start)
	end
	return list
end

-- Définition d'un biome construit par son Id.
function BiomeManager.getDef(id: string): BiomeDef?
	for _, entry in BiomeManager.Order do
		if entry.Id == id then
			return entry.Def
		end
	end
	return nil
end

return BiomeManager
