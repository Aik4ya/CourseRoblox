--!strict
-- Événements serveur (IMP-083) : liste et ordre de passage. Partagé client / serveur.
--
-- Ajouter un événement :
--   1. créer son fichier dans ce dossier, sur le modèle de GoldRush ;
--   2. l'ajouter à Rotation, à la place voulue.
-- Son champ Rules liste les réglages de RunRules qu'il change. Un effet qui n'existe pas encore s'ajoute dans
-- RunRules et dans le système concerné ; EventService et EventBanner ne changent pas.
-- Mettre un événement en pause : Enabled = false dans son fichier.

local CreatureConfig = require(script.Parent.Parent.Creatures.CreatureConfig)
local RunRules = require(script.Parent.Parent.Run.RunRules)

local EventConfig = {}

export type Event = {
	Enabled: boolean,
	Name: string,
	ActiveName: string,
	Color: string,
	Icon: string,
	PrepTime: number,
	Duration: number,
	Rules: { [string]: any },
}

EventConfig.Rotation = {
	{ Id = "LastChance", Event = require(script.Parent.LastChance) :: Event },
	{ Id = "GoldRush", Event = require(script.Parent.GoldRush) :: Event },
}

local events: { [string]: Event } = {}
local rules: { [string]: RunRules.Rules } = {}
for _, entry in EventConfig.Rotation do
	local event = entry.Event
	assert(event.PrepTime > 0 and event.Duration > 0, `EventConfig : durées de {entry.Id}`)
	events[entry.Id] = event
	local made = RunRules.with(entry.Id, event.Rules)
	rules[entry.Id] = made
	if #made.SizeChances > 0 then
		local total = 0
		for _, chance in made.SizeChances do
			total += chance
		end
		assert(total == 100 and #made.SizeChances == #CreatureConfig.Sizes, `EventConfig : tailles de {entry.Id}`)
	end
end

function EventConfig.get(id: any): Event?
	return events[id]
end

-- Règles d'une course lancée pendant l'événement `id` ("" ou inconnu : course normale).
function EventConfig.rulesFor(id: string): RunRules.Rules
	return rules[id] or RunRules.Normal
end

-- Événement activé qui suit la place `index` de la rotation (0 pour le premier), nil si tous sont en pause.
function EventConfig.after(index: number): number?
	local n = #EventConfig.Rotation
	for step = 0, n - 1 do
		local i = (index + step) % n + 1
		if EventConfig.Rotation[i].Event.Enabled then
			return i
		end
	end
	return nil
end

return EventConfig
