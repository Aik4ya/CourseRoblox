--!strict
-- Musiques du jeu (IMP-222), en 2D, côté client : chaque joueur n'entend que la sienne. Une musique au hub, en boucle ;
-- en course, une liste mélangée, une nouvelle à chaque départ. Volume : réglage « Music » (attribut SetMusic, 0 à 100).
-- Séquence de départ (IMP-230) : le hub s'éteint pendant que la course monte en retrait ; elle éclate ligne franchie.

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Music = {}

-- Ids Roblox des fichiers du dossier song/ (0 : pas encore importé, la musique est ignorée).
local HUB = 103131827820755 -- hub (Island Sanctuary)
local HUB_END = 183.6 -- s : la boucle saute le silence de la fin du fichier
local RUN = {
	107572551719976, -- Cartoon Chase
	104563311628423, -- Chase the Clavinet
	126035081466126, -- Chase the Clavinet 2
	111907243184964, -- Jungle Dash
	92875762397202, -- Jungle Pursuit
}
local VOLUME = 0.35 -- sous les effets, qui doivent toujours s'entendre
local FADE_IN, FADE_OUT = TweenInfo.new(0.6), TweenInfo.new(1.2)
local CROSS, BURST = TweenInfo.new(3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), TweenInfo.new(0.15) -- séquence de départ, puis ligne franchie
local UNDER = 0.4 -- part du volume de la course pendant la séquence

local function newPlayer(name: string, fader: AudioFader): AudioPlayer
	local player = Instance.new("AudioPlayer")
	player.Name = name
	player.Volume = 0
	player.Parent = fader
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance = player, fader
	wire.Parent = player
	return player
end

local function fadeTo(player: AudioPlayer, volume: number, info: TweenInfo)
	TweenService:Create(player, info, { Volume = volume }):Play()
end

local function fadeIn(player: AudioPlayer)
	player:Play()
	fadeTo(player, VOLUME, FADE_IN)
end

local function fadeOut(player: AudioPlayer, info: TweenInfo)
	local tween = TweenService:Create(player, info, { Volume = 0 })
	tween.Completed:Once(function(state: Enum.PlaybackState)
		if state == Enum.PlaybackState.Completed then -- annulé : la musique a été relancée entre-temps
			player:Stop()
		end
	end)
	tween:Play()
end

function Music.start()
	local me = Players.LocalPlayer
	local fader = Instance.new("AudioFader")
	fader.Name = "Music"
	local output = Instance.new("AudioDeviceOutput")
	output.Parent = fader
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance = fader, output
	wire.Parent = fader
	local hub, run = newPlayer("Hub", fader), newPlayer("Run", fader)
	hub.Looping = true
	hub.LoopRegion = NumberRange.new(0, HUB_END)
	if HUB ~= 0 then
		hub.Asset = `rbxassetid://{HUB}`
	end
	fader.Parent = SoundService

	local function applyVolume()
		local value = me:GetAttribute("SetMusic")
		fader.Volume = if type(value) == "number" then value / 100 else 0 -- silence tant que le réglage n'est pas chargé
	end
	me:GetAttributeChangedSignal("SetMusic"):Connect(applyVolume)
	applyVolume()

	local rng = Random.new()
	local queue: { number } = {}
	local last = 0
	local function nextTrack()
		if #queue == 0 then
			for _, id in RUN do
				if id ~= 0 then
					table.insert(queue, id)
				end
			end
			rng:Shuffle(queue)
			if #queue > 1 and queue[#queue] == last then -- jamais deux fois la même de suite
				queue[1], queue[#queue] = queue[#queue], queue[1]
			end
		end
		local id = table.remove(queue)
		if id then
			last = id
			run:Stop()
			run.Asset = `rbxassetid://{id}`
			run.TimePosition = 0
			run:Play()
		end
	end

	local shown: string? = nil -- "Idle" (hub), "Preparing" (séquence de départ) ou "Running"
	local function update()
		local state = me:GetAttribute("RunState")
		state = if state == "Running" or state == "Preparing" then state else "Idle"
		if state == shown then
			return
		end
		local before = shown
		shown = state
		if state == "Preparing" then
			fadeOut(hub, CROSS)
			nextTrack()
			fadeTo(run, VOLUME * UNDER, CROSS)
		elseif state == "Running" then
			if before ~= "Preparing" then
				fadeOut(hub, FADE_OUT)
				nextTrack()
			end
			fadeTo(run, VOLUME, BURST)
		else
			fadeOut(run, FADE_OUT)
			if HUB ~= 0 then
				fadeIn(hub)
			end
		end
	end
	run.Ended:Connect(function()
		if shown == "Running" then
			nextTrack()
		end
	end)
	me:GetAttributeChangedSignal("RunState"):Connect(update)
	update()
end

return Music
