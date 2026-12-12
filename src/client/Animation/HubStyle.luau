--!strict
-- Styles d'animation au hub (IMP-213) : un joueur qui a équipé un style (RunStyle) court et saute aussi ainsi au hub, chez
-- chaque client, pour tous les joueurs proches. Fondu avec les animations de Roblox : à l'arrêt, elles restent seules.
-- Pas pendant une course (RunnerController, RunnersView), ni avec un sac (démarche de porteur, CarrierPose).
-- Affichage seulement.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cosmetics = require(ReplicatedStorage.Shared.Shop.Cosmetics)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local RunnerPose = require(script.Parent.RunnerPose)

local HubStyle = {}

local ATTRIBUTE = Cosmetics.attribute("Anim")
local RANGE = 150 -- studs depuis la caméra
local FADE = 8 -- par seconde
local MOVING = 2 -- studs/s
local LEAP = 14 -- studs/s à la verticale : un saut ou une chute, pas une pente
local CLIMB_SCALE = 0.6 -- le saut de Roblox part plus vite que celui de la course

type Walker = { Character: Model, Root: BasePart, Humanoid: Humanoid, Pose: RunnerPose.RunnerPose, Params: RaycastParams, Weight: number, Air: boolean }

local walkers: { [Player]: Walker } = {}

local function find(player: Player): Walker?
	local character = player.Character
	local known = walkers[player]
	if known and known.Character == character then
		return known
	end
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not root or not root:IsA("BasePart") or not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	return { Character = character, Root = root, Humanoid = humanoid, Pose = RunnerPose.new(character, humanoid), Params = params, Weight = 0, Air = false }
end

local function grounded(w: Walker): boolean
	local reach = w.Humanoid.HipHeight + w.Root.Size.Y / 2 + 0.8
	return workspace:Raycast(w.Root.Position, Vector3.new(0, -reach, 0), w.Params) ~= nil
end

-- À appeler dans PreSimulation, avant les gestes ajoutés par-dessus (CarrierPose).
function HubStyle.step(dt: number)
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, player in Players:GetPlayers() do
		local state = player:GetAttribute("RunState")
		local style = player:GetAttribute(ATTRIBUTE)
		local known = walkers[player]
		if state == "Running" or state == "Preparing" or (not known and (style == nil or style == "")) then
			walkers[player] = nil
			continue
		end
		local w = find(player)
		walkers[player] = w :: any
		if not w or (w.Root.Position - eye).Magnitude > RANGE then
			continue
		end
		local velocity = w.Root.AssemblyLinearVelocity
		local speed = (velocity * Vector3.new(1, 0, 1)).Magnitude
		if w.Air or math.abs(velocity.Y) > LEAP then
			w.Air = not grounded(w)
		end
		local on = style ~= nil and style ~= "" and (speed > MOVING or w.Air) and not w.Humanoid.Sit and w.Humanoid.Health > 0 and not w.Character:FindFirstChild("MagicBag")
		w.Weight = math.clamp(w.Weight + (if on then dt else -dt) * FADE, 0, 1)
		if w.Weight > 0 then
			w.Pose.Weight = w.Weight
			w.Pose:step(dt, if w.Air then "Jump" else "Run", speed, 0, velocity.Y * CLIMB_SCALE)
		elseif style == nil or style == "" then
			walkers[player] = nil
		end
	end
end

Players.PlayerRemoving:Connect(function(player: Player)
	walkers[player] = nil
end)

return HubStyle
