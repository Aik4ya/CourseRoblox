--!strict
-- Animations des autres coureurs (IMP-120). Rien n'est envoyé sur le réseau : leur mouvement suffit à savoir
-- ce qu'ils font (RunnerController couche le corps en glissade, le bascule au choc, le penche en vol).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local RunnerPose = require(script.Parent.RunnerPose)

local RunnersView = {}

local RANGE = 250 -- studs depuis la caméra
local SMOOTH = 12 -- lissage des vitesses mesurées
local SLIDE_PITCH = 0.4 -- au-delà de l'angle d'un choc
local RISE_TIME = 0.4 -- s : encore penché après, c'est un choc
local HIT_DELAY = 0.1 -- s : en se couchant pour glisser, le corps passe un instant par l'angle d'un choc

type Runner = { Character: Model, Root: BasePart, Pose: RunnerPose.RunnerPose, Ground: number, Last: Vector3, Velocity: Vector3, State: RunnerPose.State, Tilted: number, Lying: boolean }

local runners: { [Player]: Runner } = {}

local function find(player: Player): Runner?
	local character = player.Character
	local state = player:GetAttribute("RunState")
	if not character or (state ~= "Running" and state ~= "Preparing") then
		return nil
	end
	local known = runners[player]
	if known and known.Character == character then
		return known
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return nil
	end
	return {
		Character = character,
		Root = root,
		Pose = RunnerPose.new(character, humanoid),
		Ground = RunConfig.FloorTop + humanoid.HipHeight + root.Size.Y / 2,
		Last = root.Position,
		Velocity = Vector3.zero,
		State = "Run" :: RunnerPose.State,
		Tilted = 0,
		Lying = false, -- tout à fait couché : il ne peut plus que se relever
	}
end

local function stateOf(runner: Runner): RunnerPose.State
	local pitch = runner.Root.CFrame.LookVector.Y
	local rising = pitch < 0.85 and (runner.State == "Slide" and runner.Lying or runner.State == "Rise")
	runner.Lying = pitch > 0.85
	if pitch > SLIDE_PITCH and not rising then
		return "Slide"
	elseif pitch > 0.1 and rising and runner.Tilted < RISE_TIME then
		return "Rise"
	elseif pitch > 0.1 then
		return "Hit"
	elseif pitch < -0.12 then
		return "Fly"
	end
	return if runner.Root.Position.Y - runner.Ground > 0.3 then "Jump" else "Run"
end

local function step(dt: number)
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, player in Players:GetPlayers() do
		if player == Players.LocalPlayer then
			continue
		end
		local runner = find(player)
		runners[player] = runner :: any
		if not runner then
			continue
		end
		local position = runner.Root.Position
		local moved = (position - runner.Last) / math.max(dt, 1e-3)
		runner.Last = position
		runner.Velocity = runner.Velocity:Lerp(moved, math.min(1, SMOOTH * dt))
		local v = runner.Velocity
		-- Avant l'élan, l'animation d'attente de Roblox reste en place.
		if (position - eye).Magnitude < RANGE and (player:GetAttribute("RunState") == "Running" or -v.Z > 4) then
			local state = stateOf(runner)
			runner.Tilted = if state == "Hit" or state == "Rise" then runner.Tilted + dt else 0
			if state ~= "Hit" or runner.Tilted > HIT_DELAY then
				runner.State = state
			end
			runner.Pose:step(dt, runner.State, math.max(0, -v.Z), if math.abs(v.X) > 20 then math.sign(v.X) else 0, v.Y)
		end
	end
end

function RunnersView.start()
	RunService.PreSimulation:Connect(step)
	Players.PlayerRemoving:Connect(function(player: Player)
		runners[player] = nil
	end)
end

return RunnersView
