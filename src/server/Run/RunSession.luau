--!strict
-- Sessions de course côté serveur (IMP-008). Le serveur reste maître du départ et de la fin.
--
-- Départ en deux temps (IMP-009) : le serveur observe la position (répliquée) de chaque joueur.
--   1. Idle → Preparing : le joueur entre dans la zone de départ (les PrepZoneDepth derniers
--      studs avant la ligne) en venant de l'allée, dans la largeur de la ligne. Le serveur choisit la graine
--      et envoie RunPrepare : le client joue la séquence (arrêt, posture, élan). Déclenchement
--      unique (état), puis délai de RestartCooldown après chaque fin.
--   2. Preparing → Running : le personnage franchit la ligne. La distance commence là (0 m).
--      Sans franchissement dans les PrepTimeout secondes (ou mort, départ, demande de fin), la
--      séquence est annulée : RunEnded(runId, nil).
--
-- Pendant la course : distance serveur (DistanceManager) bornée par le temps écoulé × vitesse
-- (un client trop rapide est plafonné et signalé), seuils de 100 m et de biome en attributs.
--
-- Événements (IMP-083) : l'événement en cours à l'entrée dans la zone de départ fixe les règles de toute la course
-- (RunRules), envoyées au client avec la graine. Une course commencée avant ou après l'événement reste normale.
--
-- Attributs du joueur (lecture seule pour les clients, prêts pour checkpoints / statistiques) :
--   RunState ("Idle" | "Preparing" | "Running"), RunId, RunDistance (m, par 100), RunBiome,
--   RunNextBiomeExpected, RunLastDistance, RunBestDistance (session), RunCoins (pièces de la course
--   en cours, validées), RunLastCoins. Portefeuille sauvegardé : attribut Coins (PlayerStore, IMP-049).
--
-- Butin (IMP-041, validé le 2026-12-06) : les pièces restent en jeu toute la course et ne sont versées
-- qu'une fois (bank), quand la course finit par "Secured". Toute autre fin (capture, retour au hub,
-- mort, chute, déconnexion) les perd. Rien d'autre que les pièces de la course n'est jamais touché.
--
-- Checkpoints (IMP-042) : à chaque fin de zone vue par le serveur, une décision s'ouvre pour
-- DecisionTime + ServerGrace s. Un seul choix accepté (RunCheckpointChoice) ; sans choix : "Secured".
-- Mort, chute, départ ou demande de fin pendant la décision : choix par défaut, donc "Secured" aussi.
--
-- Gardien (IMP-043) : la capture est calculée par le client (RunCaught). Le serveur refait la poursuite
-- d'après les positions observées et signale (warn, une fois par course) un joueur qui aurait dû être
-- rattrapé depuis longtemps. Aucune sanction : un joueur qui lague peut y ressembler.
--
-- Pièces (IMP-033) : le client envoie par lots les identifiants des pièces ramassées. Le serveur
-- recalcule les pièces de la course (CoinGenerator, même graine) et n'en compte une que si elle
-- existe, n'a pas déjà été comptée, se trouve près de la distance vue par le serveur (qui ne peut
-- pas dépasser la vitesse de course), si le joueur est réellement passé sur sa voie (trace des
-- positions observées à chaque image, CoinLateralTolerance) et si le rythme reste plausible
-- (RateLimit). Une pièce annoncée avant que le serveur ait vu le joueur la dépasser (latence) est
-- mise en attente CoinQueueTime secondes.
--
-- Bonus (IMP-035) : RunBonusPickup est validé de la même façon (existence, doublon, distance,
-- passage sur la voie), puis stocké dans l'unique emplacement du joueur (IMP-067) : il remplace le précédent,
-- expire après StoreTime et est refusé si le même type est déjà stocké. RunBonusUse l'active en désignant son
-- numéro : expiré, remplacé ou déjà utilisé, il est refusé. Le client n'applique l'effet qu'à la réponse
-- (RunBonusUsed). Un bonus activé compte côté serveur pendant sa durée (+ ServerGrace) :
--   * aimant : la tolérance latérale des pièces s'élargit de MagnetRadius ;
--   * Jetpack : sa traînée est créée à l'activation (airTrail), et ses pièces ne sont acceptées que pendant le vol.
--
-- Créatures (IMP-050) : le serveur tire l'espèce et la taille de chaque rencontre et ne les annonce qu'à
-- l'approche (RunCreature). RunCreaturePickup est validé comme un bonus, puis la place du sac est vérifiée
-- (RunBag). RunHit annonce une collision et ne peut que faire perdre des créatures ; un client modifié
-- pourrait la taire, à durcir avec la poursuite du gardien.
--
-- Gemmes (IMP-075) : une chance par segment, tirée à l'approche (niveau sauvegardé, lu au départ de la course).
-- Le client ne reçoit que la place (RunGem). RunGemPickup est validé comme une créature, une fois par gemme.
-- Versées avec les pièces, seulement si le butin est gardé (attribut RunGems pendant la course).

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage.LihFolk.Net)
local BiomeManager = require(ReplicatedStorage.Shared.Run.BiomeManager)
local BonusConfig = require(ReplicatedStorage.Shared.Run.BonusConfig)
local RateLimit = require(ReplicatedStorage.LihFolk.RateLimit)
local CheckpointConfig = require(ReplicatedStorage.Shared.Run.CheckpointConfig)
local CoinConfig = require(ReplicatedStorage.Shared.Run.CoinConfig)
local CoinGenerator = require(ReplicatedStorage.Shared.Run.CoinGenerator)
local Difficulty = require(ReplicatedStorage.Shared.Run.Difficulty)
local Fork = require(ReplicatedStorage.Shared.Run.Fork)
local DistanceManager = require(ReplicatedStorage.Shared.Run.DistanceManager)
local GemConfig = require(ReplicatedStorage.Shared.Run.GemConfig)
local GuardianPursuit = require(ReplicatedStorage.Shared.Run.GuardianPursuit)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local RunRules = require(ReplicatedStorage.Shared.Run.RunRules)
local EventConfig = require(ReplicatedStorage.Shared.Events.EventConfig)
local EventService = require(script.Parent.Parent.Events.EventService)

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local CreatureSpawns = require(ReplicatedStorage.Shared.Creatures.CreatureSpawns)
local SkyPath = require(ReplicatedStorage.Shared.Run.SkyPath)
local BlackHole = require(ReplicatedStorage.Shared.Run.BlackHole)
local Bestiary = require(script.Parent.Parent.Creatures.Bestiary)
local CreatureStore = require(script.Parent.Parent.Creatures.CreatureStore)
local Perks = require(script.Parent.Parent.Shop.Perks)
local PlayerStore = require(script.Parent.Parent.Data.PlayerStore)
local RunBag = require(script.Parent.Parent.Creatures.RunBag)
local TutorialService = require(script.Parent.Parent.Tutorial.TutorialService)

local RunSession = {}

local RUNNER_GROUP = "Runner"
local CHECK_INTERVAL = 0.2
local GUARDIAN_TOLERANCE = 260 -- studs au-delà de la capture avant de signaler (dernière chance, IMP-045, et scène de capture, IMP-124, comprises)

type Session = {
	State: string,
	RunId: number,
	Seed: number,
	Rules: RunRules.Rules, -- fixées avec la graine, normales hors course (IMP-083)
	StartTime: number,
	StartZone: number, -- départ au choix (P-004), validé à la demande et au départ
	StartStuds: number, -- distance de la ligne au départ choisi, fixée au départ
	PrepUntil: number,
	Distance: DistanceManager.DistanceManager?,
	CooldownUntil: number,
	LastPos: Vector3?,
	Flagged: boolean,
	Best: number,
	Pursuit: GuardianPursuit.GuardianPursuit?, -- poursuite vue par le serveur (surveillance, IMP-043)
	GuardianFlagged: boolean,
	WatchZ: number,
	Decision: Decision?, -- checkpoint ouvert (IMP-042)
	EarlyChoice: { Zone: number, Choice: string }?, -- choix reçu avant que le serveur voie le passage
	BonusCount: { [string]: number }, -- bonus utilisés pendant la course (bilan)
	Coins: number, -- Gold validé de la course en cours (IMP-033)
	GoldUnits: number, -- le même, avec ses fractions (CoinConfig.goldUnits, IMP-073)
	GoldLevel: number, -- fixé au départ de la course
	CoinTaken: { [number]: boolean },
	CoinCache: { [number]: CoinGenerator.Layout }, -- pièces et bonus par segment, calculés à la demande
	BonusTaken: { [number]: boolean }, -- IMP-035
	BonusUntil: { [string]: number }, -- fin de validité de chaque bonus actif (os.clock)
	Slot: Slot?, -- bonus stocké (IMP-067)
	SlotSerial: number, -- numéro du dernier bonus stocké, jamais réutilisé
	AirCoins: { [number]: CoinGenerator.AirCoin }, -- traînées des Jetpacks activés
	AirSerial: number,
	CreatureNext: number, -- prochaine rencontre à annoncer (IMP-050)
	CreatureRolls: { [number]: CreatureConfig.Carried }, -- par segment, retirée une fois capturée ou refusée
	SkyPaths: { SkyPath.Path }, -- voies célestes de la course (IMP-180)
	SkyNext: number, -- prochaine récompense à annoncer
	Portals: { BlackHole.Portal }, -- portails trou noir de la course (IMP-195)
	PortalUsed: { [number]: boolean },
	Warp: { Portal: BlackHole.Portal, At: number }?, -- dans l'hyperespace depuis At (os.clock) : course en pause
	GemNext: number, -- prochain segment à tirer (IMP-075)
	GemLevel: number,
	GemPending: boolean, -- tirage gagné dans un segment sans place libre : reporté au suivant
	GemSpots: { [number]: { X: number, Z: number } }, -- par segment, retirée une fois ramassée
	Gems: number, -- ramassées pendant la course
	CoinQueue: { QueuedCoin }, -- annoncées, en attente du passage du joueur vu par le serveur
	TrailZ: { number }, -- trace circulaire des positions observées (z, x), une par image
	TrailX: { number },
	TrailHead: number,
}

-- Until : fin de conservation (os.clock).
type Slot = { Id: number, Kind: string, StoredAt: number, Until: number }

type Decision = { Zone: number, OpenedAt: number, Until: number, Choice: string? }

type QueuedCoin = { Id: number, Z: number, X: number, Until: number, Bonus: string?, Air: boolean, Creature: boolean?, Gem: boolean?, Sky: boolean? }

local CREATURE_AHEAD = 1100 -- studs : rencontre annoncée au client avant d'être visible (900)
local CREATURE_REACH = 6 -- studs dans l'axe (capture à CaptureDepth)
local CREATURE_MAX_HEIGHT = 12 -- studs au-dessus du sol : au-delà, le joueur vole (saut : 6)

local TRAIL_SIZE = 300 -- ~5 s à 60 images/s

local sessions: { [Player]: Session } = {}
local rng = Random.new()
local nextRunId = 0
local runPrepare: Net.Push
local runStarted: Net.Push
local runEnded: Net.Push
local runCreature: Net.Push
local runGem: Net.Push
local runBonusSlot: Net.Push
local runBonusUsed: Net.Push

local function getSession(player: Player): Session
	local session = sessions[player]
	if not session then
		session = { State = "Idle", RunId = 0, Seed = 0, Rules = RunRules.Normal, StartTime = 0, StartZone = 1, StartStuds = 0, PrepUntil = 0, Distance = nil, CooldownUntil = 0, LastPos = nil, Flagged = false, Best = 0, Pursuit = nil, GuardianFlagged = false, WatchZ = 0, Decision = nil, EarlyChoice = nil, BonusCount = {}, Coins = 0, GoldUnits = 0, GoldLevel = 0, CoinTaken = {}, CoinCache = {}, BonusTaken = {}, BonusUntil = {}, Slot = nil, SlotSerial = 0, AirCoins = {}, AirSerial = 0, CreatureNext = 1, CreatureRolls = {}, SkyPaths = {}, SkyNext = 1, Portals = {}, PortalUsed = {}, Warp = nil, GemNext = 0, GemLevel = 0, GemPending = false, GemSpots = {}, Gems = 0, CoinQueue = {}, TrailZ = {}, TrailX = {}, TrailHead = 0 }
		sessions[player] = session
	end
	return session
end

-- Annonce au joueur le contenu de son emplacement (heure d'expiration en temps serveur partagé).
local function sendSlot(player: Player, session: Session)
	local slot = session.Slot
	if slot then
		runBonusSlot:Fire(player, session.RunId, slot.Id, slot.Kind, workspace:GetServerTimeNow() + slot.Until - os.clock())
	else
		runBonusSlot:Fire(player, session.RunId)
	end
end

local function storeBonus(player: Player, session: Session, kind: string)
	local now = os.clock()
	session.SlotSerial += 1
	session.Slot = { Id = session.SlotSerial, Kind = kind, StoredAt = now, Until = now + BonusConfig.StoreTime }
	sendSlot(player, session)
end

-- Bonus oubliés : début et fin de course.
local function clearBonuses(session: Session)
	session.Slot = nil
	session.AirSerial = 0
	table.clear(session.AirCoins)
	table.clear(session.BonusTaken)
	table.clear(session.BonusUntil)
end

local function setGroup(character: Model?, group: string)
	if not character then
		return
	end
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = group
		end
	end
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- Annule une séquence de départ (aucune distance, aucune course enregistrée).
local function cancelPrepare(player: Player, session: Session)
	session.State = "Idle"
	session.Rules = RunRules.Normal
	session.CooldownUntil = os.clock() + RunConfig.RestartCooldown
	setGroup(player.Character, "Default")
	player:SetAttribute("RunState", "Idle")
	runEnded:Fire(player, session.RunId, nil)
end

-- Fins de course qui ramènent le joueur au hub (mort et départ : Roblox s'en charge).
local TELEPORT = { Secured = true, Caught = true, Hit = true, Request = true, Fell = true }

-- `reason` : "Secured" | "Caught" | "Hit" (une seule vie, IMP-084) | "Request" | "Fell" | "Died" | "Left".
function RunSession.endRun(player: Player, reason: string)
	local session = sessions[player]
	if session and session.State == "Preparing" then
		cancelPrepare(player, session)
		return
	end
	if not session or session.State ~= "Running" then
		return
	end
	local meters = if session.Distance then math.floor(session.Distance.Meters) else 0
	if session.Distance then
		session.Distance:Destroy()
		session.Distance = nil
	end
	session.State = "Idle"
	session.CooldownUntil = os.clock() + RunConfig.RestartCooldown
	session.LastPos = nil
	-- Record sauvegardé entre les sessions (IMP-176) : c'est lui que lit le classement BEST DISTANCE.
	local saved = PlayerStore.recordDistance(player, 0)
	local newBest = meters > math.max(session.Best, saved)
	session.Best = math.max(session.Best, PlayerStore.recordDistance(player, meters), meters)
	local coins = session.Coins
	local gems = session.Gems
	session.Coins, session.Gems = 0, 0 -- versées ci-dessous ou perdues : jamais deux fois
	local kept = reason == "Secured" or (session.Decision ~= nil and reason ~= "Caught" and reason ~= "Hit")
	session.Decision, session.EarlyChoice = nil, nil
	local creatures = RunBag.finish(player, kept)
	-- Zone atteinte : débloquée dans le Bestiaire (IMP-153). Sécuriser pile au checkpoint n'ouvre pas encore la suivante.
	Bestiary.reach(player, (Difficulty.zoneAt(math.max(0, meters - 1))))
	if kept then
		PlayerStore.earn(player, coins, "Run")
		PlayerStore.earnGems(player, gems)
		PlayerStore.saveSoon(player)
	end
	local info = BiomeManager.getInfo(meters)
	local summary = {
		Reason = reason,
		Kept = kept,
		Meters = meters,
		Zone = (Difficulty.zoneAt(meters)),
		ZoneName = if info.NextExpected then nil else info.Entry.DisplayName,
		Coins = coins,
		Gems = gems,
		Creatures = CreatureConfig.encodeBag(creatures),
		Secured = PlayerStore.coins(player),
		Bonuses = table.clone(session.BonusCount),
		Best = session.Best,
		NewBest = newBest,
	}
	table.clear(session.CoinTaken)
	table.clear(session.CoinCache)
	table.clear(session.CoinQueue)
	clearBonuses(session)
	session.Rules = RunRules.Normal
	setGroup(player.Character, "Default")
	player:SetAttribute("RunState", "Idle")
	player:SetAttribute("RunLastDistance", meters)
	player:SetAttribute("RunBestDistance", session.Best)
	player:SetAttribute("RunLastCoins", coins)
	runEnded:Fire(player, session.RunId, summary)
	if TELEPORT[reason] then
		-- Retour au hub, après que le client a rendu la main sur son personnage.
		task.delay(0.25, function()
			local character = player.Character
			if character and session.State == "Idle" then
				character:PivotTo(RunConfig.HubReturnCFrame)
			end
		end)
	end
end

-- Bonus en pause depuis `since` (décision au checkpoint, hyperespace) : leur validité est prolongée d'autant.
local function pauseBonuses(player: Player, session: Session, since: number)
	local now = os.clock()
	for kind, limit in session.BonusUntil do
		if limit > since then
			session.BonusUntil[kind] = limit + now - since
		end
	end
	local slot = session.Slot
	if slot then
		slot.Until += now - math.max(since, slot.StoredAt)
		sendSlot(player, session)
	end
end

-- Applique le choix du joueur à la décision ouverte (le premier seulement).
local function choose(player: Player, session: Session, decision: Decision, choice: string)
	if decision.Choice then
		return
	end
	decision.Choice = choice
	local now = os.clock()
	if choice == "Continue" then
		pauseBonuses(player, session, decision.OpenedAt)
		session.Decision = nil
	else
		decision.Until = math.min(decision.Until, now + CheckpointConfig.DrainTime)
	end
end

local function openDecision(player: Player, session: Session, zone: number)
	local now = os.clock()
	local decision: Decision = { Zone = zone, OpenedAt = now, Until = now + CheckpointConfig.DecisionTime + CheckpointConfig.ServerGrace, Choice = nil }
	session.Decision = decision
	local early = session.EarlyChoice
	session.EarlyChoice = nil
	if early and early.Zone == zone then
		choose(player, session, decision, early.Choice)
	end
end

-- Entrée dans la zone de départ : séquence côté client, la course n'a pas encore commencé.
local function startPrepare(player: Player)
	local session = getSession(player)
	nextRunId += 1
	session.State = "Preparing"
	session.RunId = nextRunId
	session.Seed = rng:NextInteger(1, 2147483646)
	session.Rules = if TutorialService.active(player) then RunRules.Normal else EventConfig.rulesFor(EventService.current()) -- tutoriel : jamais d'événement (IMP-218)
	session.PrepUntil = os.clock() + RunConfig.PrepTimeout
	session.StartZone = math.min(session.StartZone, CheckpointConfig.maxStart(Bestiary.maxZone(player)))
	session.StartStuds = CheckpointConfig.startMeters(session.StartZone) * RunConfig.StudsPerMeter
	setGroup(player.Character, RUNNER_GROUP) -- l'élan n'est pas gêné par les autres joueurs
	player:SetAttribute("RunId", session.RunId)
	player:SetAttribute("RunState", "Preparing")
	runPrepare:Fire(player, session.RunId, session.Seed, session.Rules.Id, session.StartZone)
end

-- Tire et annonce la créature garantie d'une voie céleste proche (IMP-180) : rareté imposée, taille et variante normales.
local function announceRewards(player: Player, session: Session, studs: number)
	while session.SkyNext <= #session.SkyPaths and session.SkyPaths[session.SkyNext].Spring.At <= studs + CREATURE_AHEAD do
		local path = session.SkyPaths[session.SkyNext]
		session.SkyNext += 1
		local rules = session.Rules
		local species, size, variant = CreatureConfig.roll(rng, path.Zone, 0, 1, rules.SizeChances, CreatureConfig.skyRarities(CreatureStore.luck(player)))
		-- « 1 sur N » d'une rencontre ordinaire (choix du propriétaire) : garantie ici, elle paraîtrait banale.
		local odds = CreatureConfig.oddsOf(CreatureConfig.chanceOf(species, size, variant, path.Zone, CreatureStore.luck(player), rules.RarityBoost, rules.SizeChances))
		local segment = SkyPath.rewardSegment(path)
		session.CreatureRolls[segment] = { Species = species, Size = size, Variant = variant, Odds = odds, Sky = true }
		runCreature:Fire(player, session.RunId, segment, species, size, variant, odds)
	end
end

-- Tire et annonce les rencontres proches (espèce et taille inconnues du client avant).
local function announceCreatures(player: Player, session: Session, studs: number)
	local list = CreatureSpawns.schedule(session.Seed, session.Rules).List
	while session.CreatureNext <= #list and list[session.CreatureNext].At <= studs + CREATURE_AHEAD do
		local encounter = list[session.CreatureNext]
		session.CreatureNext += 1
		local luck = CreatureStore.luck(player)
		if Perks.luckActive(player) or CoinGenerator.creatureOnTrap(session.Seed, encounter.Segment, session.Rules, session.CoinCache) then
			luck = math.max(luck, #CreatureConfig.LuckCosts) -- piège au sol (IMP-159) ou boost Chance max acheté (IMP-178) : chances du dernier niveau
		end
		local rules = session.Rules
		local species, size, variant = CreatureConfig.roll(rng, encounter.Zone, luck, rules.RarityBoost, rules.SizeChances)
		if RunService:IsStudio() then
			local forced = workspace:GetAttribute("TestVariant") -- banc de test : variante imposée (IMP-170)
			if type(forced) == "string" and CreatureConfig.VariantById[forced] then
				variant = forced
			end
		end
		-- « 1 sur N » réel de cette combinaison, avec la chance utilisée par ce tirage (IMP-169).
		local odds = CreatureConfig.oddsOf(CreatureConfig.chanceOf(species, size, variant, encounter.Zone, luck, rules.RarityBoost, rules.SizeChances))
		session.CreatureRolls[encounter.Segment] = { Species = species, Size = size, Variant = variant, Odds = odds }
		runCreature:Fire(player, session.RunId, encounter.Segment, species, size, variant, odds)
	end
end

-- Tire les gemmes des segments proches et annonce la place de celles qui apparaissent.
local function announceGems(player: Player, session: Session, studs: number)
	local L = RunConfig.segmentLength()
	while session.GemNext * L <= studs + CREATURE_AHEAD do
		local index = session.GemNext
		session.GemNext += 1
		local chance = GemConfig.chance(session.GemLevel)
		if RunService:IsStudio() then
			chance = (workspace:GetAttribute("TestGemChance") :: number?) or chance -- banc de test
		end
		if session.GemPending or rng:NextNumber(0, 100) < chance then
			local lane, offset = CoinGenerator.gemSpot(session.Seed, index, session.Rules, session.CoinCache)
			session.GemPending = lane == nil
			if lane and offset then
				local spot = { X = RunConfig.laneX(lane), Z = RunConfig.segmentStartZ(index) - offset }
				session.GemSpots[index] = spot
				runGem:Fire(player, session.RunId, index, spot.X, spot.Z)
			end
		end
	end
end

-- Franchissement de la ligne : lancement officiel, la distance part du début de la zone choisie (0 en zone 1).
local function startRun(player: Player)
	local session = getSession(player)
	local studs = session.StartStuds
	local startZ = RunConfig.StartLineZ - studs
	session.State = "Running"
	session.StartTime = os.clock()
	session.Flagged = false
	session.Pursuit = GuardianPursuit.new(startZ, nil, CreatureStore.endurance(player))
	session.GuardianFlagged = false
	session.WatchZ = startZ
	session.Coins = 0
	session.GoldUnits = 0
	session.GoldLevel = CreatureStore.gold(player)
	session.Decision, session.EarlyChoice = nil, nil
	table.clear(session.BonusCount)
	table.clear(session.CoinTaken)
	table.clear(session.CoinCache)
	table.clear(session.CoinQueue)
	clearBonuses(session)
	table.clear(session.TrailZ)
	table.clear(session.TrailX)
	session.TrailHead = 0
	-- Rencontres, voies célestes et gemmes déjà derrière le départ choisi : sautées.
	local encounters = CreatureSpawns.schedule(session.Seed, session.Rules).List
	session.CreatureNext = 1
	while session.CreatureNext <= #encounters and encounters[session.CreatureNext].At < studs do
		session.CreatureNext += 1
	end
	table.clear(session.CreatureRolls)
	session.SkyPaths = SkyPath.forRun(session.Seed, session.Rules)
	session.SkyNext = 1
	while session.SkyNext <= #session.SkyPaths and session.SkyPaths[session.SkyNext].Spring.At < studs do
		session.SkyNext += 1
	end
	session.Portals = BlackHole.forRun(session.Seed, session.Rules, session.SkyPaths)
	table.clear(session.PortalUsed)
	session.Warp = nil
	session.GemNext = math.max(GemConfig.FirstSegment, math.ceil(studs / RunConfig.segmentLength()))
	session.GemLevel = CreatureStore.gem(player)
	session.GemPending = false
	session.Gems = 0
	table.clear(session.GemSpots)
	RunBag.reset(player)
	player:SetAttribute("RunCoins", 0)
	player:SetAttribute("RunGems", 0)
	local distance = DistanceManager.new(studs / RunConfig.StudsPerMeter)
	session.Distance = distance
	distance.HundredCrossed:Connect(function(meters: number)
		player:SetAttribute("RunDistance", meters)
	end)
	distance.BiomeChanged:Connect(function(info)
		player:SetAttribute("RunBiome", info.Entry.Id)
	end)
	distance.NextBiomeExpected:Connect(function(entry)
		player:SetAttribute("RunNextBiomeExpected", entry.Id)
	end)

	CheckpointConfig.watch(distance, function(zone: number)
		openDecision(player, session, zone)
	end)

	player:SetAttribute("RunDistance", math.floor(distance.Meters / 100) * 100)
	player:SetAttribute("RunBiome", distance.Biome.Entry.Id)
	player:SetAttribute("RunNextBiomeExpected", nil)
	player:SetAttribute("RunState", "Running")
	runStarted:Fire(player, session.RunId)
	announceCreatures(player, session, studs)
	announceRewards(player, session, studs)
	announceGems(player, session, studs)
end

-- Franchissement du plan z = `planeZ` entre deux images, en venant de l'allée, dans la largeur de la ligne.
local function crossedPlane(player: Player, previous: Vector3, position: Vector3, planeZ: number): boolean
	local crossed = previous.Z > planeZ and position.Z <= planeZ
	local fromCorridor = previous.Z - RunConfig.StartLineZ <= RunConfig.StartApproach
	local inWidth = math.abs(position.X) <= RunConfig.StartHalfWidth
	local onGround = position.Y < RunConfig.FloorTop + 15
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return crossed and fromCorridor and inWidth and onGround and humanoid ~= nil and humanoid.Health > 0
end

-- Au repos : entrée dans la zone de départ. En préparation : franchissement de la ligne.
local function checkStart(player: Player, session: Session, root: BasePart)
	local position = root.Position
	local previous = session.LastPos
	session.LastPos = position
	if not previous then
		return
	end
	if session.State == "Idle" then
		local zone = RunConfig.StartLineZ + RunConfig.PrepZoneDepth
		-- Pas de course avant le chargement de la sauvegarde : rien ne pourrait être versé.
		if os.clock() >= session.CooldownUntil and PlayerStore.ready(player) and crossedPlane(player, previous, position, zone) then
			startPrepare(player)
			-- Zone et ligne franchies d'un coup (téléportation, très forte latence) : départ direct.
			if position.Z <= RunConfig.StartLineZ then
				startRun(player)
			end
		end
	elseif session.State == "Preparing" then
		if crossedPlane(player, previous, position, RunConfig.StartLineZ) then
			startRun(player)
		elseif os.clock() > session.PrepUntil then
			cancelPrepare(player, session)
		end
	end
end

local function watchGuardian(player: Player, session: Session, z: number, dt: number)
	local pursuit = session.Pursuit
	if not pursuit or session.GuardianFlagged then
		return
	end
	local warp = session.Warp
	if warp then -- hyperespace : le gardien attend (filet si le client ne revient jamais)
		session.WatchZ = z
		if os.clock() > warp.At + BlackHole.DodgeTime + BlackHole.CatchTime + 20 then
			session.Warp = nil
		end
		return
	end
	local meters = RunConfig.metersAt(z)
	local speed = Difficulty.speedAt(meters)
	if session.WatchZ - z < speed * dt * 0.75 then
		pursuit:hit(true) -- nettement plus lent que la course : collision
	end
	session.WatchZ = z
	pursuit:step(dt, z, (Difficulty.zoneAt(meters)), speed, session.Decision ~= nil)
	if pursuit.Gap < -GUARDIAN_TOLERANCE then
		session.GuardianFlagged = true
		warn(`[RunSession] {player.UserId} aurait dû être rattrapé par le gardien ({math.floor(meters)} m) : signalé, sans sanction`)
	end
end

-- Distance serveur, plafonnée par le temps écoulé.
local function checkRunning(player: Player, session: Session, root: BasePart)
	local distance = session.Distance
	if not distance then
		return
	end
	local position = root.Position
	if position.Y < RunConfig.FallLimitY then
		RunSession.endRun(player, "Fell")
		return
	end
	local observed = RunConfig.metersAt(position.Z)
	local elapsed = os.clock() - session.StartTime
	-- Distance maximale atteignable en `elapsed` secondes selon le profil de vitesse (IMP-019).
	local allowed = (Difficulty.distanceAfter(Difficulty.timeToReach(session.StartStuds) + elapsed * RunConfig.SpeedTolerance) + RunConfig.DistanceSlack) / RunConfig.StudsPerMeter
	if observed > allowed + 10 and not session.Flagged then
		session.Flagged = true
		warn(`[RunSession] {player.UserId} avance plus vite que la vitesse de course ({math.floor(observed)} m pour {math.floor(allowed)} m autorisés) : distance plafonnée`)
	end
	if RunService:IsStudio() then
		allowed *= (workspace:GetAttribute("TestDistanceTolerance") :: number?) or 1 -- banc de test : course accélérée
	end
	distance:setMeters(math.min(observed, allowed))
	announceCreatures(player, session, distance.Meters * RunConfig.StudsPerMeter)
	announceRewards(player, session, distance.Meters * RunConfig.StudsPerMeter)
	announceGems(player, session, distance.Meters * RunConfig.StudsPerMeter)
end

-- Le joueur est-il passé près de l'objet (x, z) ? Cherche dans la trace observée un point à `reach` studs
-- au plus devant ou derrière l'objet et à `tolerance` studs au plus sur le côté (IMP-040 : le ramassage a
-- lieu un peu avant la hauteur de l'objet, et le joueur peut aussitôt changer de voie ou reculer).
-- Renvoie true (passé près), false (dépassé sans être passé près) ou nil (pas encore dépassé).
local function passedNear(session: Session, x: number, z: number, reach: number, tolerance: number): boolean?
	local zs, xs = session.TrailZ, session.TrailX
	local n = #zs
	if n < 2 then
		return nil
	end
	local head = session.TrailHead
	for k = 0, n - 2 do
		local i = (head - k - 1) % n + 1 -- du plus récent au plus ancien
		local j = (head - k - 2) % n + 1
		local z1, z2 = zs[i], zs[j]
		if math.min(z1, z2) <= z + reach and math.max(z1, z2) >= z - reach then
			-- Part du trajet (z2 → z1) comprise dans la fenêtre, puis point le plus proche sur le côté.
			local a, b = 0, 1
			if z1 ~= z2 then
				local t1, t2 = (z - reach - z2) / (z1 - z2), (z + reach - z2) / (z1 - z2)
				a, b = math.max(0, math.min(t1, t2)), math.min(1, math.max(t1, t2))
			end
			local xa = xs[j] + (xs[i] - xs[j]) * a - x
			local xb = xs[j] + (xs[i] - xs[j]) * b - x
			if xa * xb <= 0 or math.min(math.abs(xa), math.abs(xb)) <= tolerance then
				return true
			end
		end
	end
	return if zs[(head - 1) % n + 1] < z - reach then false else nil
end

-- Le segment de l'objet `id` recoupe-t-il la fenêtre acceptée autour du joueur ? À vérifier AVANT de
-- générer le segment : un message forgé ne coûte ni calcul ni mémoire (IMP-037).
local function segmentInWindow(id: number, progress: number): boolean
	local L = RunConfig.segmentLength()
	local start = (id // 1000) * L
	return start <= progress + CoinConfig.ServerAheadTolerance and start + L >= progress - CoinConfig.ServerBehindTolerance
end

local coinRate: RateLimit.Limiter
local function processCoins(player: Player, session: Session)
	local queue = session.CoinQueue
	if #queue == 0 then
		return
	end
	local now = os.clock()
	-- Bonus, créatures et gemmes d'abord.
	for i = #queue, 1, -1 do
		local q = queue[i]
		local kind = q.Bonus
		if q.Creature then
			local near = passedNear(session, q.X, q.Z, CREATURE_REACH, if q.Sky then SkyPath.RewardReach + CoinConfig.CoinLateralTolerance else CoinConfig.CoinLateralTolerance)
			if near ~= nil or now > q.Until then
				table.remove(queue, i)
				local segment = q.Id // 1000
				local roll = session.CreatureRolls[segment]
				if near and roll then
					session.CreatureRolls[segment] = nil -- une seule tentative par rencontre
					if q.Sky then
						RunBag.forceAdd(player, roll)
					else
						RunBag.tryAdd(player, TutorialService.gift(player) or roll) -- bloc garanti du tutoriel (IMP-218)
					end
				end
			end
		elseif q.Gem then
			local near = passedNear(session, q.X, q.Z, CREATURE_REACH, CoinConfig.CoinLateralTolerance)
			if near ~= nil or now > q.Until then
				table.remove(queue, i)
				local segment = q.Id // 1000
				if near and session.GemSpots[segment] then
					session.GemSpots[segment] = nil -- comptée une seule fois
					session.Gems += 1
					player:SetAttribute("RunGems", session.Gems)
				end
			end
		elseif kind then
			local near = passedNear(session, q.X, q.Z, CoinConfig.CoinReach, CoinConfig.CoinLateralTolerance)
			if near ~= nil then
				table.remove(queue, i)
				if near and not (session.Slot and session.Slot.Kind == kind) then
					session.BonusTaken[q.Id] = true
					storeBonus(player, session, kind)
				end
			elseif now > q.Until then
				table.remove(queue, i)
			end
		end
	end
	local magnet = (session.BonusUntil.Magnet or 0) > now
	local jet = (session.BonusUntil.Jetpack or 0) > now
	local added = 0
	for i = #queue, 1, -1 do
		local q = queue[i]
		if q.Bonus or q.Creature or q.Gem then
			continue
		end
		local extra = if magnet then BonusConfig.MagnetRadius else 0
		local near = passedNear(session, q.X, q.Z, CoinConfig.CoinReach + extra, CoinConfig.CoinLateralTolerance + extra)
		if near ~= nil then
			table.remove(queue, i)
			if near and (not q.Air or jet) and coinRate:Allow(player) then
				session.CoinTaken[q.Id] = true
				session.AirCoins[q.Id] = nil
				added += CoinConfig.goldUnits((Difficulty.zoneAt(RunConfig.metersAt(q.Z))), session.GoldLevel) * Perks.goldMult(player)
			end
		elseif now > q.Until then
			table.remove(queue, i) -- jamais vu passer : refusée
		end
	end
	if added > 0 then
		session.GoldUnits += added
		session.Coins = CoinConfig.goldTotal(session.GoldUnits)
		player:SetAttribute("RunCoins", session.Coins)
	end
end

-- Active le bonus stocké numéro `id`, s'il est toujours là. Sinon, rappelle au client l'état réel.
local function useBonus(player: Player, session: Session, id: number)
	local slot = session.Slot
	local root = rootOf(player)
	local now = os.clock()
	if not slot or slot.Id ~= id or now >= slot.Until or session.Decision or not root or session.Rules.BlockedBonus[slot.Kind] then
		sendSlot(player, session)
		return
	end
	session.Slot = nil
	local kind = slot.Kind
	local level = player:GetAttribute("BonusDurationLevel")
	local duration = BonusConfig.durationFor(kind, if type(level) == "number" then level else 0)
	local trail: { CoinGenerator.AirCoin }? = nil
	if kind == "Jetpack" then
		duration += BonusConfig.JetUpTime + BonusConfig.JetDownTime
		local coins = CoinGenerator.airTrail(RunConfig.StartLineZ - root.Position.Z, root.Position.X, session.AirSerial)
		session.AirSerial += #coins
		for _, coin in coins do
			session.AirCoins[coin.Id] = coin
			session.CoinTaken[coin.Id] = nil
		end
		trail = coins
	end
	session.BonusCount[kind] = (session.BonusCount[kind] or 0) + 1
	session.BonusUntil[kind] = now + duration + BonusConfig.ServerGrace
	runBonusUsed:Fire(player, session.RunId, kind, trail)
	sendSlot(player, session)
end

function RunSession.start()
	PhysicsService:RegisterCollisionGroup(RUNNER_GROUP)
	PhysicsService:CollisionGroupSetCollidable(RUNNER_GROUP, "Default", false)
	PhysicsService:CollisionGroupSetCollidable(RUNNER_GROUP, RUNNER_GROUP, false)

	runPrepare = Net.Push("RunPrepare")
	runStarted = Net.Push("RunStarted")
	runEnded = Net.Push("RunEnded")
	runCreature = Net.Push("RunCreature")
	runGem = Net.Push("RunGem")
	runBonusSlot = Net.Push("RunBonusSlot")
	runBonusUsed = Net.Push("RunBonusUsed")
	-- Pièces ramassées (IMP-033) : identifiants par lots de 40 au plus.
	coinRate = RateLimit.new(30, 18) -- pièces par seconde : ~1,5 × le rythme maximal des formations (Ruée vers l'or en zone 20, IMP-092)
	Net.Listen("RunCoinPickup", {
		rate = { burst = 8, perSecond = 6 },
		args = { Net.T.array(Net.T.integer(1, 10_000_000), 40) },
		handler = function(player: Player, ids: { number })
			local session = sessions[player]
			local distance = session and session.Distance
			if not session or session.State ~= "Running" or not distance then
				return
			end
			-- Position vue par le serveur (plafonnée par la vitesse de course), en studs depuis la ligne.
			local progress = distance.Meters * RunConfig.StudsPerMeter
			local L = RunConfig.segmentLength()
			local queued: { [number]: boolean } = {}
			for _, q in session.CoinQueue do
				queued[q.Id] = true
			end
			for _, id in ids do
				if session.CoinTaken[id] or queued[id] or #session.CoinQueue >= 120 or not segmentInWindow(id, progress) then
					continue
				end
				local air = session.AirCoins[id]
				local coin = if air then nil else CoinGenerator.find(session.Seed, id, session.Rules, session.CoinCache)
				if not coin and not air then
					continue
				end
				local at = if air then air.At elseif coin then id // 1000 * L + coin.Offset else 0
				if at > progress + CoinConfig.ServerAheadTolerance or at < progress - CoinConfig.ServerBehindTolerance then
					continue
				end
				-- Position monde de la pièce (piste de bifurcation comprise), comme sur le client.
				local x = if air then air.X elseif coin then RunConfig.laneX(coin.Lane) else 0
				if coin and coin.Side then
					local zone = Fork.zoneAt(at)
					if zone then
						x += coin.Side * Fork.offsetAt(zone, at)
					end
				end
				queued[id] = true
				table.insert(session.CoinQueue, { Id = id, Z = RunConfig.StartLineZ - at, X = x, Until = os.clock() + CoinConfig.CoinQueueTime, Bonus = nil, Air = air ~= nil })
			end
			processCoins(player, session)
		end,
	})
	-- Bonus ramassés (IMP-035) : un identifiant par appel.
	Net.Listen("RunBonusPickup", {
		rate = { burst = 3, perSecond = 1 },
		args = { Net.T.integer(1, 10_000_000) },
		handler = function(player: Player, id: number)
			local session = sessions[player]
			local distance = session and session.Distance
			if not session or session.State ~= "Running" or not distance or session.BonusTaken[id] then
				return
			end
			for _, q in session.CoinQueue do
				if q.Id == id then
					return
				end
			end
			local progress = distance.Meters * RunConfig.StudsPerMeter
			if not segmentInWindow(id, progress) then
				return
			end
			local bonus = CoinGenerator.findBonus(session.Seed, id, session.Rules, session.CoinCache)
			if not bonus then
				return
			end
			local at = (id // 1000) * RunConfig.segmentLength() + bonus.Offset
			if at > progress + CoinConfig.ServerAheadTolerance or at < progress - CoinConfig.ServerBehindTolerance then
				return
			end
			local x = RunConfig.laneX(bonus.Lane)
			if bonus.Side then
				local zone = Fork.zoneAt(at)
				if zone then
					x += bonus.Side * Fork.offsetAt(zone, at)
				end
			end
			table.insert(session.CoinQueue, { Id = id, Z = RunConfig.StartLineZ - at, X = x, Until = os.clock() + CoinConfig.CoinQueueTime, Bonus = bonus.Kind, Air = false })
			processCoins(player, session)
		end,
	})
	-- Bonus stocké activé par le joueur (IMP-067).
	Net.Listen("RunBonusUse", {
		rate = { burst = 4, perSecond = 2 },
		args = { Net.T.integer(1, 1_000_000_000) },
		handler = function(player: Player, id: number)
			local session = sessions[player]
			if session and session.State == "Running" then
				useBonus(player, session, id)
			end
		end,
	})
	if RunService:IsStudio() then
		-- Banc de test : range un bonus dans l'emplacement sans le ramasser.
		local give = Instance.new("BindableEvent")
		give.Name = "RunTestGiveBonus"
		give.Event:Connect(function(player: Player, kind: string)
			local session = sessions[player]
			if session and session.State == "Running" and BonusConfig.BaseDuration[kind] then
				storeBonus(player, session, kind)
			end
		end)
		give.Parent = script
	end
	-- Créature touchée (IMP-050).
	Net.Listen("RunCreaturePickup", {
		rate = { burst = 2, perSecond = 0.5 },
		args = { Net.T.integer(1, 10_000_000) },
		handler = function(player: Player, id: number)
			local session = sessions[player]
			local distance = session and session.Distance
			local root = rootOf(player)
			if not session or session.State ~= "Running" or not distance or not root then
				return
			end
			local segment = id // 1000
			if not session.CreatureRolls[segment] then
				return
			end
			-- Récompense d'une voie céleste (IMP-180) : il faut être là-haut, au bout.
			local reward: SkyPath.Path? = nil
			for _, path in session.SkyPaths do
				if SkyPath.rewardSegment(path) == segment then
					reward = path
				end
			end
			local height = root.Position.Y - RunConfig.FloorTop
			if (reward and height < SkyPath.Height - 4) or (not reward and height > CREATURE_MAX_HEIGHT) then
				return
			end
			for _, q in session.CoinQueue do
				if q.Creature then
					return
				end
			end
			local progress = distance.Meters * RunConfig.StudsPerMeter
			if reward then
				local at = SkyPath.rewardAt(reward)
				if at <= progress + CoinConfig.ServerAheadTolerance and at >= progress - CoinConfig.ServerBehindTolerance then
					table.insert(session.CoinQueue, { Id = id, Z = RunConfig.StartLineZ - at, X = 0, Until = os.clock() + CoinConfig.CoinQueueTime, Bonus = nil, Air = false, Creature = true, Sky = true })
					processCoins(player, session)
				end
				return
			elseif not segmentInWindow(id, progress) then
				return
			end
			local spot = CoinGenerator.findCreature(session.Seed, id, session.Rules, session.CoinCache)
			if not spot then
				return
			end
			local at = (id // 1000) * RunConfig.segmentLength() + spot.Offset
			if at > progress + CoinConfig.ServerAheadTolerance or at < progress - CoinConfig.ServerBehindTolerance then
				return
			end
			local x = RunConfig.laneX(spot.Lane)
			local zone = if spot.Side then Fork.zoneAt(at) else nil
			if spot.Side and zone then
				x += spot.Side * Fork.offsetAt(zone, at)
			end
			table.insert(session.CoinQueue, { Id = id, Z = RunConfig.StartLineZ - at, X = x, Until = os.clock() + CoinConfig.CoinQueueTime, Bonus = nil, Air = false, Creature = true })
			processCoins(player, session)
		end,
	})
	-- Portail trou noir (IMP-195) : le client annonce l'entrée, le serveur vérifie qu'il existe, n'a pas servi et que le
	-- joueur est bien là, au sol. La course est alors en pause jusqu'à RunPortalDone.
	Net.Listen("RunPortalEnter", {
		rate = { burst = 2, perSecond = 0.2 },
		args = { Net.T.integer(1, 100) },
		handler = function(player: Player, index: number)
			local session = sessions[player]
			local distance = session and session.Distance
			local root = rootOf(player)
			local portal = session and session.Portals[index]
			if not session or session.State ~= "Running" or not distance or not root or not portal or session.PortalUsed[index] or session.Warp or session.Decision then
				return
			end
			local progress = distance.Meters * RunConfig.StudsPerMeter
			if portal.At > progress + CoinConfig.ServerAheadTolerance or portal.At < progress - CoinConfig.ServerBehindTolerance or root.Position.Y - RunConfig.FloorTop > CREATURE_MAX_HEIGHT then
				return
			end
			session.PortalUsed[index] = true
			session.Warp = { Portal = portal, At = os.clock() }
		end,
	})
	-- Sortie de l'hyperespace : `caught` = 1 si la caisse a été attrapée. Pas avant la fin de l'esquive (moins la latence).
	-- shortcut: l'esquive est jugée par le client (comme RunHit) ; un client modifié peut toujours réussir. À durcir si on
	-- voit des Secrètes en trop (rejouer les vagues côté serveur avec la même graine).
	Net.Listen("RunPortalDone", {
		rate = { burst = 2, perSecond = 0.2 },
		args = { Net.T.integer(0, 1) },
		handler = function(player: Player, caught: number)
			local session = sessions[player]
			local warp = session and session.Warp
			if not session or session.State ~= "Running" or not warp then
				return
			end
			session.Warp = nil
			pauseBonuses(player, session, warp.At)
			local zone = BlackHole.rewardZone(warp.Portal.Zone)
			if caught ~= 1 or not zone or os.clock() - warp.At < BlackHole.DodgeTime + BlackHole.CatchTime * 0.5 - 1 then
				return
			end
			local rules = session.Rules
			local species, size, variant = CreatureConfig.roll(rng, zone, 0, 1, rules.SizeChances, { Secret = 1 })
			local odds = CreatureConfig.oddsOf(CreatureConfig.chanceOf(species, size, variant, zone, 0, 1, rules.SizeChances))
			RunBag.forceAdd(player, { Species = species, Size = size, Variant = variant, Odds = odds })
		end,
	})
	-- Gemme touchée (IMP-075).
	Net.Listen("RunGemPickup", {
		rate = { burst = 2, perSecond = 0.5 },
		args = { Net.T.integer(0, 10_000) },
		handler = function(player: Player, segment: number)
			local session = sessions[player]
			local root = rootOf(player)
			local spot = session and session.GemSpots[segment]
			if not session or session.State ~= "Running" or not root or not spot or root.Position.Y - RunConfig.FloorTop > CREATURE_MAX_HEIGHT then
				return
			end
			for _, q in session.CoinQueue do
				if q.Gem then
					return
				end
			end
			table.insert(session.CoinQueue, { Id = segment * 1000 + 999, Z = spot.Z, X = spot.X, Until = os.clock() + CoinConfig.CoinQueueTime, Bonus = nil, Air = false, Gem = true })
			processCoins(player, session)
		end,
	})
	-- Collision annoncée par le client : fait perdre des créatures (IMP-050).
	Net.Listen("RunHit", {
		rate = { burst = 5, perSecond = 2 },
		args = { Net.T.key(CreatureConfig.LossByCategory) },
		handler = function(player: Player, category: string)
			local session = sessions[player]
			if session and session.State == "Running" and session.Rules.OneLife then
				RunSession.endRun(player, "Hit") -- une seule vie (IMP-084)
			elseif session and session.State == "Running" and not session.Decision then
				RunBag.lose(player, CreatureConfig.LossByCategory[category])
			end
		end,
	})
	-- Départ au choix (P-004) : retenu pour les prochaines courses s'il est permis ; refusé pendant une course.
	Net.Listen("RunStartZone", {
		rate = { burst = 4, perSecond = 1 },
		args = { Net.T.integer(1, 1000) },
		handler = function(player: Player, zone: number)
			local session = getSession(player)
			if session.State == "Idle" and zone <= CheckpointConfig.maxStart(Bestiary.maxZone(player)) then
				session.StartZone = zone
				player:SetAttribute("RunStartZone", zone)
			end
		end,
	})
	Net.Listen("RunCheckpointChoice", {
		rate = { burst = 4, perSecond = 1 },
		args = { Net.T.integer(1, 1000), Net.T.oneOf(CheckpointConfig.Choices) },
		handler = function(player: Player, zone: number, choice: string)
			local session = sessions[player]
			local distance = session and session.Distance
			if not session or session.State ~= "Running" or not distance then
				return
			end
			local decision = session.Decision
			if decision then
				if decision.Zone == zone then
					choose(player, session, decision, choice)
				end
				return
			end
			local here, _, finish = Difficulty.zoneAt(distance.Meters)
			if here == zone and finish - distance.Meters <= CheckpointConfig.EarlyMeters then
				session.EarlyChoice = { Zone = zone, Choice = choice }
			end
		end,
	})
	-- Capture par le gardien (IMP-043), vue par le client : elle ne peut que faire perdre le joueur.
	Net.Listen("RunCaught", {
		rate = { burst = 2, perSecond = 0.5 },
		args = {},
		handler = function(player: Player)
			RunSession.endRun(player, "Caught")
		end,
	})
	Net.Listen("RunEndRequest", {
		rate = { burst = 2, perSecond = 0.5 },
		args = {},
		handler = function(player: Player)
			RunSession.endRun(player, "Request")
		end,
	})

	local function watchCharacter(player: Player, character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			-- Mort : fin (ou annulation de la séquence de départ) tout de suite, sans attendre
			-- la réapparition.
			humanoid.Died:Connect(function()
				RunSession.endRun(player, "Died")
			end)
		end
	end

	local function onPlayer(player: Player)
		getSession(player)
		player:SetAttribute("RunState", "Idle")
		if player.Character then
			task.spawn(watchCharacter, player, player.Character)
		end
		player.CharacterAdded:Connect(function(character)
			watchCharacter(player, character)
		end)
		player.CharacterRemoving:Connect(function()
			RunSession.endRun(player, "Died")
			local session = sessions[player]
			if session then
				session.LastPos = nil
			end
		end)
	end
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerAdded:Connect(onPlayer)
	-- Départ : butin réglé avant la dernière sauvegarde.
	PlayerStore.beforeRelease(function(player: Player)
		RunSession.endRun(player, "Left")
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		RunSession.endRun(player, "Left")
		sessions[player] = nil
	end)

	local accumulator = 0
	RunService.Heartbeat:Connect(function(dt: number)
		for player, session in sessions do
			local root = rootOf(player)
			if root and (session.State == "Idle" or session.State == "Preparing") then
				checkStart(player, session, root) -- chaque image : aucun franchissement manqué
			elseif root and session.State == "Running" then
				-- Trace des positions (validation des pièces, IMP-033).
				local head = session.TrailHead % TRAIL_SIZE + 1
				session.TrailHead = head
				session.TrailZ[head] = root.Position.Z
				session.TrailX[head] = root.Position.X
				local slot = session.Slot
				if slot and not session.Decision and os.clock() >= slot.Until then
					session.Slot = nil
					sendSlot(player, session)
				end
				processCoins(player, session)
				-- Décision expirée, ou « Sécuriser » choisi et dernières pièces validées.
				local decision = session.Decision
				if decision and (os.clock() >= decision.Until or (decision.Choice and #session.CoinQueue == 0)) then
					RunSession.endRun(player, "Secured")
				end
			end
		end
		accumulator += dt
		if accumulator < CHECK_INTERVAL then
			return
		end
		local elapsed = accumulator
		accumulator = 0
		for player, session in sessions do
			local root = rootOf(player)
			if root and session.State == "Running" then
				watchGuardian(player, session, root.Position.Z, elapsed)
				checkRunning(player, session, root)
			end
		end
	end)
end

return RunSession
