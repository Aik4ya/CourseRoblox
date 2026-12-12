--!strict
-- Tutoriel d'introduction (IMP-218, PROMPT.md PR-010), côté serveur : seul endroit qui connaît l'étape d'un joueur.
--
-- L'étape n'est jamais déclarée par le client ni mémorisée telle quelle : elle se déduit à chaque fois des faits réels
-- (course en cours, sac, blocs et créatures sauvegardés). Une reconnexion retombe donc toujours sur la bonne étape.
-- Attribut publié, TutorialStep :
--   "Start" (rejoindre le départ) → "Line" (franchir la ligne) → "Run" (sauver le bloc garanti) → "Secure" (le sécuriser)
--   → "Deposit" (le rapporter au terrain) → "Open" (l'ouvrir) → "Menu" (ouvrir le Sanctuaire) → "" (terminé).
-- TutorialBlock : numéro du bloc garanti, une fois sécurisé.
--
-- Bloc garanti : tant que le joueur ne le porte pas, la créature qu'il touche en course devient celle du tutoriel (RunSession).
-- Décidé au ramassage, donc redonné dès la rencontre suivante après une perte, et jamais deux fois. Une fois sécurisé : plus jamais.
-- Pendant le tutoriel, les événements (NO MERCY) ne s'appliquent pas : règles normales (décision du propriétaire du 2026-12-12).
--
-- Sauvegarde (partie « Tutorial ») : Started (tutoriel commencé), Done (terminé), Block (numéro du bloc garanti sécurisé).
-- Joueurs d'avant le tutoriel : toute progression les en dispense.
-- Essais dans Studio : attribut TestTutorial = true du workspace, à régler avant Play, pour le recommencer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local PlayerStore = require(script.Parent.Parent.Data.PlayerStore)

local TutorialService = {}

local SPECIES, SIZE, VARIANT = "WanderingSeed", 2, "Normal" -- bloc garanti (choix du propriétaire du 2026-12-12)
local START_REACH = 60 -- studs avant la ligne : le joueur a rejoint le départ
local CHECK_INTERVAL = 0.5

type Data = { Started: boolean, Done: boolean, Block: string? }
type Facts = { Reached: boolean, Held: boolean } -- au départ ; bloc garanti dans le sac de la course

PlayerStore.registerSlice("Tutorial", function(): Data
	return { Started = false, Done = false, Block = nil }
end)

local facts: { [Player]: Facts } = {}

local function dataOf(player: Player): Data?
	return PlayerStore.slice(player, "Tutorial") :: Data?
end

-- Le joueur doit-il suivre le tutoriel ? Faux tant que sa sauvegarde n'est pas chargée.
function TutorialService.active(player: Player): boolean
	local d = dataOf(player)
	return d ~= nil and d.Started and not d.Done and facts[player] ~= nil
end

local function stepOf(player: Player, d: Data, f: Facts): string
	local creatures = PlayerStore.slice(player, "Creatures")
	if d.Done then
		return ""
	elseif d.Block and creatures.Blocks[d.Block] then
		return if (player:GetAttribute("HubBag") or "") ~= "" then "Deposit" else "Open"
	elseif d.Block and creatures.Owned[d.Block] then
		return "Menu"
	elseif player:GetAttribute("RunState") == "Running" then
		return if f.Held then "Secure" else "Run"
	end
	return if f.Reached then "Line" else "Start"
end

-- Recalcule et publie l'étape. À appeler après tout changement d'un des faits ci-dessus.
function TutorialService.refresh(player: Player)
	local d, f = dataOf(player), facts[player]
	if d and f then
		player:SetAttribute("TutorialBlock", if d.Done then nil else d.Block)
		player:SetAttribute("TutorialStep", stepOf(player, d, f))
	end
end

-- Créature à donner à la place de celle que le joueur vient de toucher, ou nil (hors tutoriel, déjà portée ou sécurisée).
function TutorialService.gift(player: Player): CreatureConfig.Carried?
	local d, f = dataOf(player), facts[player]
	if not d or not f or not TutorialService.active(player) or f.Held or d.Block then
		return nil
	end
	local odds = CreatureConfig.defaultOdds(SPECIES, SIZE, VARIANT)
	return { Species = SPECIES, Size = SIZE, Variant = VARIANT, Odds = odds, Gift = true }
end

-- Contenu du sac de la course changé : le bloc garanti y est-il ?
function TutorialService.held(player: Player, held: boolean)
	local f = facts[player]
	if f and f.Held ~= held then
		f.Held = held
		TutorialService.refresh(player)
	end
end

-- Bloc garanti sécurisé et sauvegardé sous le numéro `id`.
function TutorialService.secured(player: Player, id: string)
	local d = dataOf(player)
	if d and TutorialService.active(player) and not d.Block then
		d.Block = id
		PlayerStore.markDirty(player)
	end
end

-- Menu Sanctuaire ouvert (il demande alors son état au serveur) : dernière étape.
function TutorialService.viewed(player: Player)
	local d, f = dataOf(player), facts[player]
	if d and f and TutorialService.active(player) and stepOf(player, d, f) == "Menu" then
		d.Done = true
		PlayerStore.markDirty(player)
		PlayerStore.saveSoon(player)
		TutorialService.refresh(player)
	end
end

local function hasProgress(player: Player): boolean
	local creatures, stats, bestiary = PlayerStore.slice(player, "Creatures"), PlayerStore.slice(player, "Stats"), PlayerStore.slice(player, "Bestiary")
	return creatures.NextId > 1 or stats.BestDistance > 0 or bestiary.MaxZone > 1 or PlayerStore.coins(player) > 0
end

local function load(player: Player)
	local d = dataOf(player)
	if not d or not player.Parent then
		return
	end
	if RunService:IsStudio() and workspace:GetAttribute("TestTutorial") == true then
		d.Started, d.Done, d.Block = true, false, nil
	elseif not d.Started then
		d.Started = true
		d.Done = hasProgress(player)
		PlayerStore.markDirty(player)
	end
	facts[player] = { Reached = false, Held = false }
	player:GetAttributeChangedSignal("RunState"):Connect(function()
		TutorialService.refresh(player)
	end)
	TutorialService.refresh(player)
end

function TutorialService.start()
	PlayerStore.onLoaded(load)
	Players.PlayerRemoving:Connect(function(player: Player)
		facts[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(CHECK_INTERVAL)
			for player, f in facts do
				local root = player.Character and player.Character.PrimaryPart
				if not f.Reached and root and root.Position.Z < RunConfig.StartLineZ + START_REACH then
					f.Reached = true
					TutorialService.refresh(player)
				end
			end
		end
	end)
end

return TutorialService
