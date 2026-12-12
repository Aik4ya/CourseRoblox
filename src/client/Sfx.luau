--!strict
-- Sons du jeu (IMP-186), en 2D, côté client : un AudioPlayer par son, relié à la sortie du joueur et réutilisé.
-- Volume général : réglage « Sfx » (attribut SetSfx, 0 à 100, IMP-222).
-- Ids tirés du dossier SFX du vault du propriétaire (choix du 2026-12-11), chargés avec succès dans Studio le 2026-12-11.

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local Sfx = {}

-- Un nom → un ou plusieurs ids (plusieurs : pris à tour de rôle, pour ne pas répéter le même coup).
local IDS: { [string]: { number } } = {
	Hit = { 9117969687, 9117969717, 9116908179 }, -- Punch Kit Beefy Hit 2 et 3, Metal Whomps
	Snap = { 9125819216 }, -- Robot Impact Miscellaneous Metal Clangs (une chaîne saute, IMP-189)
	LockBreak = { 9116546968 }, -- Metal Crash 8 (le cadenas explose, IMP-189)
	Charge = { 9125980459 }, -- Spaceship Pre Blast Electric Charge Up
	ChargeGrand = { 9065783664 }, -- power up sfx
	Shatter = { 9114857307 }, -- Ice Chunk Drop Onto Concrete Some Break
	ShatterGrand = { 9120705982 }, -- Whoosh Explosion
	Boom = { 9125401975 }, -- Boom Impact Deep Distant Thumping Hits (légendaires, IMP-187)
	Poof = { 9116406151 }, -- Magic Poofs Short Breathy Bursts
	Sparkle = { 9119834423 }, -- Synth Sparkle Tone Burst
	Reveal = { 9116395085 }, -- Magic Glows Soft Clusters Of Chiming Hits
	RevealGrand = { 74216560469867 }, -- Victory!
	-- Trou noir (IMP-205)
	Suction = { 411286671 }, -- Air Pressure Suction
	Warp = { 119600335076441 }, -- decayed red teleport 3
	Rumble = { 9125351901 }, -- Afterworld Ambience Weird Rumbling (boucle de l'hyperespace)
	Roar = { 9119386571 }, -- Spacecraft Engine Idle Constant Mild Roar (boucle de l'hyperespace)
	Whoosh = { 9120728815 }, -- Whoosh Heavy Punches (débris frôlé)
	Blast = { 6290067239 }, -- Sci-Fi Explosion (débris reçu)
}

local players: { [string]: { AudioPlayer } } = {}
local turn: { [string]: number } = {}

function Sfx.start()
	local folder = Instance.new("Folder")
	folder.Name = "Sfx"
	local output = Instance.new("AudioDeviceOutput")
	output.Parent = folder
	local fader = Instance.new("AudioFader")
	fader.Parent = folder
	local out = Instance.new("Wire")
	out.SourceInstance, out.TargetInstance = fader, output
	out.Parent = fader
	local me = Players.LocalPlayer
	local function applyVolume()
		local value = me:GetAttribute("SetSfx")
		fader.Volume = if type(value) == "number" then value / 100 else 1
	end
	me:GetAttributeChangedSignal("SetSfx"):Connect(applyVolume)
	applyVolume()
	for name, ids in IDS do
		players[name] = {}
		for i, id in ids do
			local player = Instance.new("AudioPlayer")
			player.Name = `{name}{i}`
			player.Asset = `rbxassetid://{id}`
			player.Parent = folder
			local wire = Instance.new("Wire")
			wire.SourceInstance, wire.TargetInstance = player, fader
			wire.Parent = player
			table.insert(players[name], player)
		end
	end
	folder.Parent = SoundService
end

-- `speed` change aussi la hauteur (1 = normal).
function Sfx.play(name: string, speed: number?, volume: number?): AudioPlayer?
	local list = players[name]
	if not list then
		return nil
	end
	local i = (turn[name] or 0) % #list + 1
	turn[name] = i
	local player = list[i]
	player:Stop()
	player.TimePosition = 0
	player.PlaybackSpeed = speed or 1
	player.Volume = volume or 0.6
	player:Play()
	return player
end

return Sfx
