--!strict
-- Orchestration côté client d'une course (IMP-008).
--
-- Le serveur décide du départ (franchissement de la ligne) et de la fin ; il envoie la graine
-- du parcours. Le client construit SON parcours (un parcours par joueur, choix validé), fait
-- avancer le personnage, compte la distance et affiche l'interface.
--
-- Hors course : le segment 0 est affiché derrière la ligne de départ (aperçu de la forêt).
-- Les autres coureurs sont affichés en transparence (ils courent sur leur propre parcours).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Janitor = require(ReplicatedStorage.LihFolk.Janitor)
local Net = require(ReplicatedStorage.LihFolk.Net)
local DistanceManager = require(ReplicatedStorage.Shared.Run.DistanceManager)
local RunnerController = require(script.Parent.RunnerController)
local RunHud = require(script.Parent.RunHud)
local SegmentManager = require(script.Parent.SegmentManager)
local TrackGenerator = require(script.Parent.TrackGenerator)

local player = Players.LocalPlayer

local RunController = {}

type Current = {
	RunId: number,
	Seed: number,
	Janitor: Janitor.Janitor,
	Runner: RunnerController.RunnerController,
	Distance: DistanceManager.DistanceManager,
}

local segments: SegmentManager.SegmentManager
local track: TrackGenerator.TrackGenerator
local current: Current? = nil

local GHOST_TRANSPARENCY = 0.6

local function endLocal()
	local run = current
	if not run then
		return
	end
	current = nil
	run.Janitor:Cleanup()
	track:showPreview()
end

local function startLocal(runId: number, seed: number)
	endLocal()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return
	end

	local janitor = Janitor.new()
	track:startRun(seed)
	local distance = DistanceManager.new()
	local runner = RunnerController.new(character, track)
	local hud = RunHud.new()
	janitor:Add(function()
		runner:stop()
		hud:Destroy()
		distance:Destroy()
	end)
	current = { RunId = runId, Seed = seed, Janitor = janitor, Runner = runner, Distance = distance }

	hud:setBiome(distance.Biome.Entry.DisplayName)
	distance.Changed:Connect(function(meters: number)
		hud:setDistance(meters)
	end)
	distance.HundredCrossed:Connect(function(meters: number)
		hud:toast(`{meters} m !`, 1.2)
	end)
	distance.BiomeChanged:Connect(function(info)
		hud:setBiome(if info.NextExpected then `{info.Entry.DisplayName} (bientôt)` else info.Entry.DisplayName)
	end)
	distance.NextBiomeExpected:Connect(function(entry)
		hud:toast(`Fin de la forêt ! Prochain biome : {entry.DisplayName} (en construction)`, 4)
	end)
	runner.Hit:Connect(function()
		hud:setHits(runner.Hits)
	end)
	hud.ReturnRequested:Connect(function()
		Net.Send("RunEndRequest")
	end)

	janitor:Add(RunService.Heartbeat:Connect(function()
		track:update(runner.Z)
		distance:updateFromZ(runner.Z)
	end))
	janitor:Add(humanoid.Died:Connect(endLocal))
	janitor:Add(character.AncestryChanged:Connect(function(_, parent)
		if not parent then
			endLocal()
		end
	end))

	runner:start()
	track:update(runner.Z) -- segment du départ installé tout de suite
end

local function setGhost(other: Player)
	if other == player or not other.Character then
		return
	end
	local value = if other:GetAttribute("RunState") == "Running" then GHOST_TRANSPARENCY else 0
	for _, part in other.Character:GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = value
		end
	end
end

local function watchPlayer(other: Player)
	if other == player then
		return
	end
	other:GetAttributeChangedSignal("RunState"):Connect(function()
		setGhost(other)
	end)
	other.CharacterAdded:Connect(function()
		task.defer(setGhost, other)
	end)
end

-- Banc de test Studio uniquement : piloter et lire la course depuis les outils de test.
local function installStudioTestHooks()
	if not RunService:IsStudio() then
		return
	end
	local input = Instance.new("BindableEvent")
	input.Name = "RunTestInput"
	input.Event:Connect(function(name: string)
		if current then
			current.Runner:action(name)
		end
	end)
	input.Parent = script
	local state = Instance.new("BindableFunction")
	state.Name = "RunTestState"
	state.OnInvoke = function()
		local created, pooled = segments:stats()
		local active = 0
		for _ in track.Active do
			active += 1
		end
		local run = current
		local parts = #segments.Container:GetDescendants()
		if not run then
			return { Running = false, Created = created, Pooled = pooled, Active = active, Instances = parts }
		end
		local r = run.Runner
		return {
			Running = true,
			RunId = run.RunId,
			Seed = run.Seed,
			Z = r.Z,
			X = r.X,
			Y = r.Y,
			Lane = r.Lane,
			Sliding = r.Sliding,
			Hits = r.Hits,
			Meters = run.Distance.Meters,
			Biome = run.Distance.Biome.Entry.Id,
			NextExpected = run.Distance.Biome.NextExpected,
			BuiltAhead = track:builtAhead(r.Z),
			Active = active,
			Created = created,
			Pooled = pooled,
			Instances = parts,
		}
	end
	state.Parent = script
end

function RunController.start()
	segments = SegmentManager.new(workspace)
	track = TrackGenerator.new(segments)
	track:showPreview()

	Net.On("RunStarted", startLocal)
	Net.On("RunEnded", function(runId: number, meters: number)
		if current and current.RunId == runId then
			endLocal()
		end
		pcall(function()
			StarterGui:SetCore("SendNotification", { Title = "Course terminée", Text = `Distance : {meters} m`, Duration = 4 })
		end)
	end)

	for _, other in Players:GetPlayers() do
		watchPlayer(other)
	end
	Players.PlayerAdded:Connect(watchPlayer)
	installStudioTestHooks()
end

return RunController
