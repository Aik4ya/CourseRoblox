--!strict
-- Sessions de course côté serveur (IMP-008). Le serveur reste maître du départ et de la fin.
--
-- Départ : le serveur observe la position (répliquée) de chaque joueur au repos. Une course
-- démarre quand le joueur franchit la ligne en venant du couloir : position précédente devant
-- la ligne (dans les StartApproach derniers studs), position actuelle derrière, dans la largeur
-- du couloir. Déclenchement unique (état Running) puis délai de RestartCooldown après la fin.
--
-- Pendant la course : distance serveur (DistanceManager) bornée par le temps écoulé × vitesse
-- (un client trop rapide est plafonné et signalé), seuils de 100 m et de biome en attributs.
--
-- Attributs du joueur (lecture seule pour les clients, prêts pour checkpoints / statistiques) :
--   RunState ("Idle" | "Running"), RunId, RunDistance (m, par 100), RunBiome,
--   RunNextBiomeExpected, RunLastDistance, RunBestDistance (session).

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage.LihFolk.Net)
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
	Distance: DistanceManager.DistanceManager?,
	CooldownUntil: number,
	LastPos: Vector3?,
	Flagged: boolean,
	Best: number,
}

local sessions: { [Player]: Session } = {}
local rng = Random.new()
local nextRunId = 0
local runStarted: Net.Push
local runEnded: Net.Push

local function getSession(player: Player): Session
	local session = sessions[player]
	if not session then
		session = { State = "Idle", RunId = 0, Seed = 0, StartTime = 0, Distance = nil, CooldownUntil = 0, LastPos = nil, Flagged = false, Best = 0 }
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

function RunSession.endRun(player: Player, reason: string)
	local session = sessions[player]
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

local function startRun(player: Player)
	local session = getSession(player)
	nextRunId += 1
	session.State = "Running"
	session.RunId = nextRunId
	session.Seed = rng:NextInteger(1, 2147483646)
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

	setGroup(player.Character, RUNNER_GROUP)
	player:SetAttribute("RunId", session.RunId)
	player:SetAttribute("RunDistance", 0)
	player:SetAttribute("RunBiome", distance.Biome.Entry.Id)
	player:SetAttribute("RunNextBiomeExpected", nil)
	player:SetAttribute("RunState", "Running")
	runStarted:Fire(player, session.RunId, session.Seed)
end

-- Détection du franchissement de la ligne de départ.
local function checkStart(player: Player, session: Session, root: BasePart)
	local position = root.Position
	local previous = session.LastPos
	session.LastPos = position
	if not previous or os.clock() < session.CooldownUntil then
		return
	end
	local line = RunConfig.StartLineZ
	local crossed = previous.Z > line and position.Z <= line
	local fromCorridor = previous.Z - line <= RunConfig.StartApproach
	local inWidth = math.abs(position.X) <= RunConfig.StartHalfWidth
	local onGround = position.Y < RunConfig.FloorTop + 15
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if crossed and fromCorridor and inWidth and onGround and humanoid and humanoid.Health > 0 then
		startRun(player)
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
	local allowed = (elapsed * RunConfig.Speed * RunConfig.SpeedTolerance + RunConfig.DistanceSlack) / RunConfig.StudsPerMeter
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

	runStarted = Net.Push("RunStarted")
	runEnded = Net.Push("RunEnded")
	Net.Listen("RunEndRequest", {
		rate = { burst = 2, perSecond = 0.5 },
		args = {},
		handler = function(player: Player)
			RunSession.endRun(player, "Request")
		end,
	})

	local function onPlayer(player: Player)
		getSession(player)
		player:SetAttribute("RunState", "Idle")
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
			if root and session.State == "Idle" then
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
