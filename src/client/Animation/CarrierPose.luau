--!strict
-- Démarche de porteur au hub (IMP-136) : un joueur qui ramène des créatures se penche, tient les bretelles du sac et se
-- dandine, d'autant plus que le sac est lourd. Ajouté par-dessus les animations de Roblox, chez chaque client, pour tous
-- les joueurs proches. Affichage seulement.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local HubStyle = require(script.Parent.HubStyle)

local CarrierPose = {}

local RANGE = 150 -- studs depuis la caméra
local FADE = 4 -- par seconde
local STRIDE = 0.55 -- rad par stud parcouru
local LEAN, SWAY = math.rad(22), math.rad(9) -- au plus lourd
local SHOULDER = CFrame.Angles(math.rad(28), 0, 0)
local ELBOW = CFrame.Angles(math.rad(118), 0, 0)
local PARTS = { "LowerTorso", "UpperTorso", "Head", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm" }

type Joint = Motor6D | AnimationConstraint
type Carrier = { Character: Model, Root: BasePart, Joints: { [string]: Joint }, Weight: number, Phase: number }

local carriers: { [Player]: Carrier } = {}

local function find(player: Player): Carrier?
	local character = player.Character
	local known = carriers[player]
	if known and known.Character == character then
		return known
	end
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not root or not root:IsA("BasePart") or not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return nil
	end
	local joints: { [string]: Joint } = {}
	for _, name in PARTS do
		local part = character:FindFirstChild(name)
		local joint = part and (part:FindFirstChildOfClass("AnimationConstraint") or part:FindFirstChildOfClass("Motor6D"))
		if joint then
			joints[name] = joint :: Joint
		end
	end
	return { Character = character, Root = root, Joints = joints, Weight = 0, Phase = 0 }
end

local function pose(c: Carrier, dt: number, load: number)
	local velocity = c.Root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	c.Phase += velocity.Magnitude * STRIDE * dt
	local w = c.Weight
	local lean = LEAN * w * (0.45 + 0.55 * load)
	local sway = SWAY * w * (0.4 + 0.6 * load) * math.min(1, velocity.Magnitude / 8) * math.sin(c.Phase)
	local function set(name: string, change: (CFrame) -> CFrame)
		local joint = c.Joints[name]
		if joint then
			joint.Transform = change(joint.Transform)
		end
	end
	set("LowerTorso", function(t)
		return t * CFrame.Angles(0, 0, sway * 0.5)
	end)
	set("UpperTorso", function(t)
		return t * CFrame.Angles(-lean, 0, sway * 0.5)
	end)
	set("Head", function(t)
		return t * CFrame.Angles(lean * 0.8, 0, -sway)
	end)
	for _, side in { "Left", "Right" } do
		set(side .. "UpperArm", function(t)
			return t:Lerp(SHOULDER, w)
		end)
		set(side .. "LowerArm", function(t)
			return t:Lerp(ELBOW, w)
		end)
	end
end

function CarrierPose.start()
	RunService.PreSimulation:Connect(function(dt: number)
		HubStyle.step(dt) -- d'abord : la démarche de porteur s'ajoute par-dessus
		local eye = workspace.CurrentCamera.CFrame.Position
		for _, player in Players:GetPlayers() do
			local state = player:GetAttribute("RunState")
			local bag = player.Character and player.Character:FindFirstChild("MagicBag")
			local carrying = bag ~= nil and state ~= "Running" and state ~= "Preparing"
			if not carrying and not carriers[player] then
				continue
			end
			local c = find(player)
			carriers[player] = c :: any
			if not c then
				continue
			end
			c.Weight = math.clamp(c.Weight + (if carrying then dt else -dt) * FADE, 0, 1)
			if c.Weight <= 0 or state == "Running" or state == "Preparing" then
				carriers[player] = nil
			elseif (c.Root.Position - eye).Magnitude < RANGE then
				pose(c, dt, (bag and bag:GetAttribute("Load") :: number?) or 0)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		carriers[player] = nil
	end)
end

return CarrierPose
