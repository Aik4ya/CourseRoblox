--!strict
-- Règles d'une course (IMP-083) : ce qu'un événement serveur a le droit de changer. Choisies par le serveur au
-- départ, en même temps que la graine, puis jamais modifiées : client et serveur génèrent le même parcours.
-- Les valeurs par défaut sont celles d'une course normale. Rien n'est écrit dans la sauvegarde.
--
-- Nouvel effet : un champ ici, avec sa valeur normale, lu par le système concerné.

local RunRules = {}

export type Rules = {
	Id: string, -- identifiant de l'événement, "" pour une course normale
	LevelBonus: number, -- niveaux de difficulté ajoutés partout (1 = une zone plus loin, Difficulty)
	Calm: boolean, -- segments calmes
	OneLife: boolean, -- le premier obstacle touché termine la course, sans bouclier possible
	GuardianClose: boolean, -- gardien collé au joueur toute la course (GuardianPursuit)
	RedEyes: boolean, -- gardiens aux yeux rouges (GuardianRig, affichage seulement)
	BlockedBonus: { [string]: boolean }, -- bonus qui n'apparaissent pas (non remplacés)
	Encounters: { Start: number?, End: number?, Jitter: number?, Max: number? }, -- rythme des créatures (CreatureConfig)
	RarityBoost: number, -- chaque rareté est favorisée d'autant par rapport à la précédente (CreatureConfig.rarityWeight)
	SizeChances: { number }, -- % par taille, total 100 ; vide : chances normales
	Coins: { [string]: any }, -- disposition des pièces : réglages de CoinConfig remplacés (jamais leur valeur)
}

RunRules.Normal = table.freeze({
	Id = "",
	LevelBonus = 0,
	Calm = true,
	OneLife = false,
	GuardianClose = false,
	RedEyes = false,
	BlockedBonus = {},
	Encounters = {},
	RarityBoost = 1,
	SizeChances = {},
	Coins = {},
}) :: Rules

-- Règles normales avec les changements d'un événement.
function RunRules.with(id: string, changes: { [string]: any }): Rules
	local rules = table.clone(RunRules.Normal) :: any
	for key, value in changes do
		assert(key ~= "Id" and rules[key] ~= nil, `RunRules : réglage inconnu « {key} » ({id})`)
		rules[key] = value
	end
	rules.Id = id
	return table.freeze(rules)
end

return RunRules
