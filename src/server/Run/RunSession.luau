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
--      séquence est annulée : RunEnded(runId, 0, "Cancelled").
--
-- Pendant la course : distance serveur (DistanceManager) bornée par le temps écoulé × vitesse
-- (un client trop rapide est plafonné et signalé), seuils de 100 m et de biome en attributs.
--
-- Attributs du joueur (lecture seule pour les clients, prêts pour checkpoints / statistiques) :
--   RunState ("Idle" | "Preparing" | "Running"), RunId, RunDistance (m, par 100), RunBiome,
--   RunNextBiomeExpected, RunLastDistance, RunBestDistance (session).

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage.LihFolk.Net)
local Difficulty = require(ReplicatedStorage.Shared.Run.Difficulty)
local DistanceManager = require(ReplicatedStorage.Shared.Run.DistanceManager)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)

local RunSession = {}

local RUNNER_GROUP = "Runner"
local CHECK_INTERVAL = 0.2

type Session = {
	State: string,
	RunId: number,
	Seed: number,
	StartTime: number,
	PrepUntil: number,
	Distance: DistanceManager.DistanceManager?,
	CooldownUntil: number,
	LastPos: Vector3?,
	Flagged: boolean,
	Best: number,
}

local sessions: { [Player]: Session } = {}
local rng = Random.new()
local nextRunId = 0
local runPrepare: Net.Push
local runStarted: Net.Push
local runEnded: Net.Push

local function getSession(player: Player): Session
	local session = sessions[player]
	if not session then
		session = { State = "Idle", RunId = 0, Seed = 0, StartTime = 0, PrepUntil = 0, Distance = nil, CooldownUntil = 0, LastPos = nil, Flagged = false, Best = 0 }
		sessions[player] = session
	end
	return session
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
	session.CooldownUntil = os.clock() + RunConfig.RestartCooldown
	setGroup(player.Character, "Default")
	player:SetAttribute("RunState", "Idle")
	runEnded:Fire(player, session.RunId, 0, "Cancelled")
end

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
	session.Best = math.max(session.Best, meters)
	setGroup(player.Character, "Default")
	player:SetAttribute("RunState", "Idle")
	player:SetAttribute("RunLastDistance", meters)
	player:SetAttribute("RunBestDistance", session.Best)
	runEnded:Fire(player, session.RunId, meters, reason)
	if reason == "Request" or reason == "Fell" then
		-- Retour au hub, après que le client a rendu la main sur son personnage.
		task.delay(0.25, function()
			local character = player.Character
			if character and session.State == "Idle" then
				character:PivotTo(RunConfig.HubReturnCFrame)
			end
		end)
	end
end

-- Entrée dans la zone de départ : séquence côté client, la course n'a pas encore commencé.
local function startPrepare(player: Player)
	local session = getSession(player)
	nextRunId += 1
	session.State = "Preparing"
	session.RunId = nextRunId
	session.Seed = rng:NextInteger(1, 2147483646)
	session.PrepUntil = os.clock() + RunConfig.PrepTimeout
	setGroup(player.Character, RUNNER_GROUP) -- l'élan n'est pas gêné par les autres joueurs
	player:SetAttribute("RunId", session.RunId)
	player:SetAttribute("RunState", "Preparing")
	runPrepare:Fire(player, session.RunId, session.Seed)
end

-- Franchissement de la ligne : lancement officiel, la distance part de 0.
local function startRun(player: Player)
	local session = getSession(player)
	session.State = "Running"
	session.StartTime = os.clock()
	session.Flagged = false
	local distance = DistanceManager.new()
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

	player:SetAttribute("RunDistance", 0)
	player:SetAttribute("RunBiome", distance.Biome.Entry.Id)
	player:SetAttribute("RunNextBiomeExpected", nil)
	player:SetAttribute("RunState", "Running")
	runStarted:Fire(player, session.RunId)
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
		if os.clock() >= session.CooldownUntil and crossedPlane(player, previous, position, zone) then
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
	local allowed = (Difficulty.distanceAfter(elapsed * RunConfig.SpeedTolerance) + RunConfig.DistanceSlack) / RunConfig.StudsPerMeter
	if observed > allowed + 10 and not session.Flagged then
		session.Flagged = true
		warn(`[RunSession] {player.UserId} avance plus vite que la vitesse de course ({math.floor(observed)} m pour {math.floor(allowed)} m autorisés) : distance plafonnée`)
	end
	distance:setMeters(math.min(observed, allowed))
end

function RunSession.start()
	PhysicsService:RegisterCollisionGroup(RUNNER_GROUP)
	PhysicsService:CollisionGroupSetCollidable(RUNNER_GROUP, "Default", false)
	PhysicsService:CollisionGroupSetCollidable(RUNNER_GROUP, RUNNER_GROUP, false)

	runPrepare = Net.Push("RunPrepare")
	runStarted = Net.Push("RunStarted")
	runEnded = Net.Push("RunEnded")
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
			end
		end
		accumulator += dt
		if accumulator < CHECK_INTERVAL then
			return
		end
		accumulator = 0
		for player, session in sessions do
			local root = rootOf(player)
			if root and session.State == "Running" then
				checkRunning(player, session, root)
			end
		end
	end)
end

return RunSession
