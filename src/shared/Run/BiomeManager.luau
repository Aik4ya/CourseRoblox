--!strict
-- Identification du biome selon la distance parcourue (IMP-008). Partagé client / serveur.
--
-- Ordre des biomes (CLAUDE.md §5). Les zones 1 à 10 sont construites ; les suivantes sont
-- « prévues » (nom uniquement). Au-delà du dernier biome construit, le système signale
-- que le biome suivant devrait commencer et continue avec le dernier biome construit.
--
-- Transitions (IMP-014, déterministes) : entre deux biomes construits, le dernier segment du premier
-- (TransitionMeters avant la limite) et le premier segment du second reçoivent un décor de transition
-- fourni par le biome qui arrive (variantes DecorVariants + 1 et + 2). Les obstacles et le socle
-- restent ceux du biome de chaque segment. La teinte d'ambiance (ambienceAt) fond sur ces 2 segments.
-- Avant IMP-014, le biome d'un segment de la zone était tiré au hasard (alternances possibles).

local Forest = require(script.Parent.Biomes.Forest)
local Desert = require(script.Parent.Biomes.Desert)
local Volcano = require(script.Parent.Biomes.Volcano)
local AshDesert = require(script.Parent.Biomes.AshDesert)
local Highlands = require(script.Parent.Biomes.Highlands)
local MountainForest = require(script.Parent.Biomes.MountainForest)
local SnowMountains = require(script.Parent.Biomes.SnowMountains)
local IceKingdom = require(script.Parent.Biomes.IceKingdom)
local ThawedRuins = require(script.Parent.Biomes.ThawedRuins)
local AncientJungle = require(script.Parent.Biomes.AncientJungle)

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
	{ Id = "Desert", DisplayName = Desert.DisplayName, LengthMeters = Desert.LengthMeters, Def = Desert :: any },
	{ Id = "Volcano", DisplayName = Volcano.DisplayName, LengthMeters = Volcano.LengthMeters, Def = Volcano :: any },
	{ Id = "AshDesert", DisplayName = AshDesert.DisplayName, LengthMeters = AshDesert.LengthMeters, Def = AshDesert :: any },
	{ Id = "Highlands", DisplayName = Highlands.DisplayName, LengthMeters = Highlands.LengthMeters, Def = Highlands :: any },
	{ Id = "MountainForest", DisplayName = MountainForest.DisplayName, LengthMeters = MountainForest.LengthMeters, Def = MountainForest :: any },
	{ Id = "SnowMountains", DisplayName = SnowMountains.DisplayName, LengthMeters = SnowMountains.LengthMeters, Def = SnowMountains :: any },
	{ Id = "IceKingdom", DisplayName = IceKingdom.DisplayName, LengthMeters = IceKingdom.LengthMeters, Def = IceKingdom :: any },
	{ Id = "ThawedRuins", DisplayName = ThawedRuins.DisplayName, LengthMeters = ThawedRuins.LengthMeters, Def = ThawedRuins :: any },
	{ Id = "AncientJungle", DisplayName = AncientJungle.DisplayName, LengthMeters = AncientJungle.LengthMeters, Def = AncientJungle :: any },
	-- Zones prévues (liste de CLAUDE.md).
	{ Id = "Zone11", DisplayName = "Jungle profonde", LengthMeters = 2000 },
	{ Id = "Zone12", DisplayName = "Marais enchanté", LengthMeters = 2000 },
	{ Id = "Zone13", DisplayName = "Cité oubliée", LengthMeters = 2000 },
	{ Id = "Zone14", DisplayName = "Royaume des temples", LengthMeters = 2000 },
	{ Id = "Zone15", DisplayName = "Montagnes suspendues", LengthMeters = 2000 },
	{ Id = "Zone16", DisplayName = "Royaume céleste", LengthMeters = 2500 },
	{ Id = "Zone17", DisplayName = "Royaume des cristaux", LengthMeters = 2500 },
	{ Id = "Zone18", DisplayName = "Dimension instable", LengthMeters = 2500 },
	{ Id = "Zone19", DisplayName = "Terres des titans", LengthMeters = 2500 },
	{ Id = "Zone20", DisplayName = "Royaume des titans", LengthMeters = 2500 },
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

-- Biome dont on construit un segment commençant à `meters`. Déterministe depuis IMP-014 : `rng`
-- n'est plus consommé (il ne l'était pas non plus avant, tant qu'un seul biome était construit).
function BiomeManager.pickDef(meters: number, _rng: Random): BiomeDef
	return BiomeManager.getInfo(meters).Def
end

-- Décor de transition pour un segment commençant à `meters` : (biome qui fournit le décor, étape)
-- avec l'étape 1 = dernier segment du biome qui se termine, 2 = premier segment du biome suivant,
-- puis 3, 4… pour les EntrySteps segments suivants si le biome qui arrive en déclare (IMP-020).
-- nil hors des transitions, ou si le biome suivant n'est pas construit.
function BiomeManager.transitionAt(meters: number): (BiomeDef?, number?)
	local start = 0
	for i, entry in BiomeManager.Order do
		local finish = start + entry.LengthMeters
		local nextEntry = BiomeManager.Order[i + 1]
		if entry.Def and nextEntry and nextEntry.Def and (nextEntry.Def :: any).TransitionSteps then
			if meters >= finish - BiomeManager.TransitionMeters and meters < finish then
				return nextEntry.Def, 1
			elseif meters >= finish and meters < finish + BiomeManager.TransitionMeters then
				return nextEntry.Def, 2
			end
			local extra = (nextEntry.Def :: any).EntrySteps or 0
			local k = math.floor((meters - finish) / BiomeManager.TransitionMeters)
			if k >= 1 and k <= extra then
				return nextEntry.Def, k + 2
			end
		end
		start = finish
	end
	return nil, nil
end

local WHITE = Color3.new(1, 1, 1)

local function ambienceOf(def: BiomeDef?): (Color3, number)
	local ambience = def and (def :: any).Ambience
	return if ambience then ambience.Tint else WHITE, if ambience then ambience.Storm or 0 else 0
end

-- Teinte d'ambiance et force de la tempête (0 à 1, IMP-127) à la distance `meters` : fondu sur les deux segments de transition.
function BiomeManager.ambienceAt(meters: number): (Color3, number)
	local start = 0
	for i, entry in BiomeManager.Order do
		local finish = start + entry.LengthMeters
		local nextEntry = BiomeManager.Order[i + 1]
		if entry.Def and nextEntry and nextEntry.Def then
			local t = (meters - (finish - BiomeManager.TransitionMeters)) / (2 * BiomeManager.TransitionMeters)
			if t >= 0 and t <= 1 then
				local tintA, stormA = ambienceOf(entry.Def)
				local tintB, stormB = ambienceOf(nextEntry.Def)
				return tintA:Lerp(tintB, t), math.lerp(stormA, stormB, t)
			end
		end
		start = finish
	end
	return ambienceOf(BiomeManager.getInfo(meters).Def)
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
