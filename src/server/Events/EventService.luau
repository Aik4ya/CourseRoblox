--!strict
-- Cycle des événements de ce serveur (IMP-083) : préparation, événement, préparation du suivant, et ainsi de
-- suite. Une seule phase à la fois, donc jamais deux événements ensemble. Aucun message client n'est écouté.
--
-- État publié en attributs du workspace, reçus par tous les joueurs, y compris ceux qui arrivent en route :
--   EventId (événement en cours ou à venir), EventActive, EventEndsAt (fin de la phase, heure GetServerTimeNow).
-- Chaque phase part de la fin prévue de la précédente : le cycle ne dérive pas.
--
-- Essais dans Studio : attributs du workspace TestEventPrep et TestEventDuration (s), à régler avant Play.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EventConfig = require(ReplicatedStorage.Shared.Events.EventConfig)

local EventService = {}

local index: number? = nil -- place dans la rotation, nil si aucun événement
local active = false
local endsAt = 0

local function seconds(value: number, testName: string): number
	local test = if RunService:IsStudio() then workspace:GetAttribute(testName) else nil
	return if type(test) == "number" and test > 0 then test else value
end

-- Commence une phase à l'heure `from`.
local function enter(place: number, on: boolean, from: number)
	local entry = EventConfig.Rotation[place]
	local event = entry.Event
	index, active = place, on
	endsAt = from + (if on then seconds(event.Duration, "TestEventDuration") else seconds(event.PrepTime, "TestEventPrep"))
	workspace:SetAttribute("EventId", entry.Id)
	workspace:SetAttribute("EventActive", on)
	workspace:SetAttribute("EventEndsAt", endsAt)
end

-- Passe les phases terminées.
local function advance()
	local now = workspace:GetServerTimeNow()
	while index and now >= endsAt do
		if active then
			enter(EventConfig.after(index) :: number, false, endsAt)
		else
			enter(index, true, endsAt)
		end
	end
end

-- Événement en cours à cet instant ("" si aucun).
function EventService.current(): string
	advance()
	return if index and active then EventConfig.Rotation[index].Id else ""
end

function EventService.start()
	local first = EventConfig.after(0)
	if not first then
		return
	end
	enter(first, false, workspace:GetServerTimeNow())
	task.spawn(function()
		while true do
			task.wait(math.clamp(endsAt - workspace:GetServerTimeNow(), 0, 1))
			advance()
		end
	end)
end

return EventService
