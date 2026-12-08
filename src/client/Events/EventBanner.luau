--!strict
-- Bandeau des événements serveur (IMP-083), en haut au centre ; sous le nom de la zone pendant une course.
-- Le temps restant est toujours recalculé depuis l'heure de fin publiée par le serveur (EventService).
-- Début d'un événement (IMP-088) : à la place de l'indicateur de temps, son nom seul, en plus grand, pendant
-- ANNOUNCE_TIME. Une seule fois, et pas pour un joueur qui arrive pendant l'événement.
-- Masqué quand une fenêtre est ouverte (attribut Open des écrans Folk Stud).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventConfig = require(ReplicatedStorage.Shared.Events.EventConfig)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)

local EventBanner = {}

local W, H = 400, 44
local START_W, START_H = 460, 58 -- annonce de début (RunHud place ses messages en dessous)
local ANNOUNCE_TIME = 3 -- s
local HUB_Y, RUN_Y = 6, 112 -- en course : sous la distance et la zone (RunHud)

function EventBanner.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local gui = UI.new("ScreenGui", { Name = "EventBanner", ResetOnSpawn = false, DisplayOrder = 6, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, Enabled = false }, playerGui)
	local root = UI.corner(gui, "Top", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 4), W, RUN_Y + H)

	-- Une plaque par événement : même forme, couleur et icône différentes.
	local plates: { [string]: Frame } = {}
	local starts: { [string]: Frame } = {}
	for _, entry in EventConfig.Rotation do
		local event = entry.Event
		local plate = UI.plate(root, entry.Id, 0, HUB_Y, W, H, 22, (UI.COLOR :: any)[event.Color], 3)
		plate.Visible = false
		UI.sticker(plate, "Icon", (Assets :: any)[event.Icon], 28, H / 2, 38, 5)
		UI.text(plate, "Label", "", W / 2 + 14, H / 2, 22, 6)
		plates[entry.Id] = plate
		local start = UI.plate(root, entry.Id .. "Start", (W - START_W) / 2, HUB_Y, START_W, START_H, START_H / 2, (UI.COLOR :: any)[event.Color], 3)
		start.Visible = false
		UI.sticker(start, "Icon", (Assets :: any)[event.Icon], 36, START_H / 2, 50, 5)
		UI.text(start, "Label", event.ActiveName, START_W / 2 + 14, START_H / 2, 36, 6)
		starts[entry.Id] = start
	end
	UI.live(gui, nil, UI.HUD_HEIGHT)

	local function windowOpen(): boolean
		for _, screen in playerGui:GetChildren() do
			if screen:GetAttribute("Open") == true then
				return true
			end
		end
		return false
	end

	local wasActive: boolean? = nil -- nil : aucun état reçu
	local announceEnd = 0

	local function refresh()
		local id = workspace:GetAttribute("EventId")
		local event = EventConfig.get(id)
		local endsAt = workspace:GetAttribute("EventEndsAt")
		local active = workspace:GetAttribute("EventActive") == true
		if event and type(endsAt) == "number" then
			if active and wasActive == false then
				announceEnd = os.clock() + ANNOUNCE_TIME
			end
			wasActive = active
		end
		gui.Enabled = event ~= nil and type(endsAt) == "number" and not windowOpen() and not playerGui:FindFirstChild("RunCapture") -- scène de capture (IMP-123)
		if not gui.Enabled or not event then
			return
		end
		local left = math.max(0, math.ceil((endsAt :: number) - workspace:GetServerTimeNow()))
		local clock = string.format("%02d:%02d", left // 60, left % 60)
		local announcing = active and os.clock() < announceEnd
		local y = if player:GetAttribute("RunState") == "Running" then RUN_Y else HUB_Y
		for plateId, plate in plates do
			local start = starts[plateId]
			start.Visible = announcing and plateId == id
			start.Position = UDim2.fromOffset((W - START_W) / 2, y)
			plate.Visible = not announcing and plateId == id
			if plate.Visible then
				plate.Position = UDim2.fromOffset(0, y)
				plate.BackgroundTransparency = if active then 0 else 0.55 -- plus discret pendant l'attente
				UI.setText((plate :: any).Label, if active then `{event.ActiveName} — {clock}` else `{event.Name} dans {clock}`)
			end
		end
	end

	task.spawn(function()
		while true do
			refresh()
			task.wait(0.2)
		end
	end)
end

return EventBanner
