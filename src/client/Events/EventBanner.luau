--!strict
-- Bandeau des événements serveur (IMP-083), en haut au centre ; sous le nom de la zone pendant une course.
-- Le temps restant est toujours recalculé depuis l'heure de fin publiée par le serveur (EventService).
-- Début d'un événement (IMP-088) : à la place de l'indicateur de temps, son nom seul, en plus grand, pendant
-- ANNOUNCE_TIME. Une seule fois, et pas pour un joueur qui arrive pendant l'événement.
-- Masqué quand une fenêtre est ouverte (attribut Open) et pendant tout le tutoriel (IMP-220). Pastilles au style Folk Toybox depuis IMP-185.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventConfig = require(ReplicatedStorage.Shared.Events.EventConfig)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)
local Toy = require(ReplicatedStorage.Shared.UI.Toy)
local K, M = Toy.K, Toy.M

local EventBanner = {}

local W, H = 400, 44
local START_W, START_H = 460, 58 -- annonce de début (RunHud place ses messages en dessous)
local ANNOUNCE_TIME = 3 -- s
local HUB_Y, RUN_Y = 6, 112 -- en course : sous la distance et la zone (RunHud)

function EventBanner.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local gui = M.new("ScreenGui", playerGui, { Name = "EventBanner", ResetOnSpawn = false, DisplayOrder = 6, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	local root = M.new("Frame", gui, { Name = "Top", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(W, RUN_Y + START_H) })
	-- Même échelle que les autres HUD : 1 à 900 px de haut.
	local fit = M.new("UIScale", root, { Name = "Fit" })
	local cam = workspace.CurrentCamera
	local function refit()
		fit.Scale = math.clamp(cam.ViewportSize.Y / UI.HUD_HEIGHT, 0.55, 1.4)
	end
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
	refit()

	-- Pastille arrondie : couleur de l'événement, icône à gauche, texte centré.
	local function pill(name: string, x: number, w: number, h: number, color: string, icon: string, text: string, size: number): Frame
		local pal = (UI.COLOR :: any)[color]
		local p = K.panel(root, name, UDim2.fromOffset(x, HUB_Y), Vector2.new(w, h), ColorSequence.new(pal[1], pal[2]), 3, 0.85)
		p.Visible = false
		for _, d in p:GetDescendants() do
			if d:IsA("UICorner") then
				d.CornerRadius = UDim.new(1, 0) -- pastille, picots compris
			end
		end
		K.icon(p, (Assets :: any)[icon], h - 8, UDim2.fromOffset(h / 2 + 6, h / 2), 6)
		local l = M.text(p, text, size, { name = "Label", anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromOffset(w / 2 + h / 3, h / 2), size = UDim2.fromOffset(w - h - 24, h), z = 7 })
		l.TextScaled = true
		M.new("UITextSizeConstraint", l, { MaxTextSize = size })
		return p
	end

	-- Une pastille par événement : même forme, couleur et icône différentes.
	local plates: { [string]: Frame } = {}
	local starts: { [string]: Frame } = {}
	for _, entry in EventConfig.Rotation do
		local event = entry.Event
		plates[entry.Id] = pill(entry.Id, 0, W, H, event.Color, event.Icon, "", 22)
		starts[entry.Id] = pill(entry.Id .. "Start", (W - START_W) / 2, START_W, START_H, event.Color, event.Icon, event.ActiveName, 34)
	end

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
		gui.Enabled = event ~= nil and type(endsAt) == "number" and (player:GetAttribute("TutorialStep") or "") == "" and not windowOpen() and player:GetAttribute("RunState") ~= "Preparing" and not playerGui:FindFirstChild("RunCapture") and not workspace:FindFirstChild("Hyperspace") -- scène de capture (IMP-123), hyperespace (IMP-205)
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
				((plate :: any).Label :: TextLabel).Text = (if active then `{event.ActiveName} — {clock}` else `{event.Name} dans {clock}`)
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
