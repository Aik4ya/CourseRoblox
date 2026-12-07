--!strict
-- Règles d'une course (IMP-083) : ce qu'un événement serveur a le droit de changer. Choisies par le serveur au
-- départ, en même temps que la graine, puis jamais modifiées : client et serveur génèrent le même parcours.
-- Les valeurs par défaut sont celles d'une course normale. Rien n'est écrit dans la sauvegarde.
--
-- Nouvel effet : un champ ici, avec sa valeur normale, lu par le système concerné.

local RunRules = {}

export type Rules = {
	Id: string, -- identifiant de l'événement, "" pour une course normale
}

RunRules.Normal = table.freeze({
	Id = "",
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
