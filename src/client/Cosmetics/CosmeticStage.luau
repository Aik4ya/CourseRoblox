--!strict
-- Cabine d'essayage des cosmétiques (IMP-212) : une petite scène locale, loin au-dessus de la mer, filmée par la caméra.
-- Une copie du personnage y court avec la traînée et le style choisis ; les enclos se voient sur une copie de terrain.
-- Ce n'est pas une ViewportFrame : Roblox n'y affiche ni les rubans ni les particules.
-- La scène avance vraiment (un ruban ne se dessine que derrière un objet qui bouge) ; le sol la suit par pas réguliers.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Cosmetics = require(ReplicatedStorage.Shared.Shop.Cosmetics)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local PenAppearance = require(ReplicatedStorage.Shared.Shop.PenAppearance)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local RunnerPose = require(script.Parent.Parent.Animation.RunnerPose)
local TrailView = require(script.Parent.TrailView)

local CosmeticStage = {}

local ORIGIN = Vector3.new(4000, 1200, 0)
local PEN_AT = CFrame.new(ORIGIN + Vector3.new(2000, 0, 0))
local SPEED = RunConfig.Speed
local PERIOD, REPEAT = 48, 8 -- studs : motif du sol, répété
local JUMP_EVERY = 2.2 -- s, pour montrer aussi le saut d'un style
local FOV = 50
local VIEWS = {
	Trail = { Yaw = 35, Pitch = 16, Distance = 15, Height = 0.2 },
	Anim = { Yaw = 140, Pitch = 10, Distance = 16, Height = 0.6 }, -- vu de face
	Pen = { Yaw = 28, Pitch = 24, Distance = 130, Height = -8 },
}
local PITCH = { 4, 60 }
local PEN_SPIN = 8 -- degrés/s, jusqu'à ce que le joueur tourne lui-même la vue

type Runner = { Model: Model, Root: BasePart, Pose: RunnerPose.RunnerPose, Ground: number }

local folder: Folder? = nil -- gardé d'une ouverture à l'autre, hors du monde quand la cabine est fermée
local ground: Model
local groundPivot = CFrame.identity
local pen: Model?
local runner: Runner? = nil
local rig: TrailView.Rig? = nil
local links: { RBXScriptConnection } = {}
local kind: Cosmetics.Kind = "Trail"
local yaw, pitch = 0, 0
local turned = false
local travelled, height, climb, sinceJump = 0, 0, 0, 0
local panel = 0 -- largeur de l'écran cachée par la fenêtre, à droite

local function box(name: string, size: Vector3, at: Vector3, color: string, parent: Instance, studs: boolean?)
	PartUtil.makePart({ Name = name, Size = size, CFrame = CFrame.new(at), Color = Color3.fromHex(color), Studs = studs, CanCollide = false }, parent)
end

local function build(): Folder
	local made = Instance.new("Folder")
	made.Name = "CosmeticStage"
	ground = Instance.new("Model")
	ground.Name = "Ground"
	for i = -REPEAT, REPEAT - 1 do
		local z = i * PERIOD
		for half = 0, 1 do
			local at = z + half * PERIOD / 2 + PERIOD / 4
			box("Grass", Vector3.new(220, 2, PERIOD / 2), Vector3.new(0, -1.2, at), if half == 0 then "7dd437" else "96e646", ground, true)
			box("Path", Vector3.new(18, 2, PERIOD / 2), Vector3.new(0, -1, at), if half == 0 then "fbeecb" else "f2dfae", ground, true)
		end
		for side = -1, 1, 2 do
			local x = side * (26 + 8 * (side + 1))
			box("Trunk", Vector3.new(3, 8, 3), Vector3.new(x, 4, z + 10 * side), "7a4a28", ground)
			box("Leaves", Vector3.new(11, 8, 11), Vector3.new(x, 11, z + 10 * side), "38b54a", ground)
			box("Top", Vector3.new(7, 4, 7), Vector3.new(x, 17, z + 10 * side), "5fd04f", ground)
		end
	end
	groundPivot = ground:GetPivot()
	ground.Parent = made

	local model = ReplicatedStorage:FindFirstChild("PenPreview")
	if model and model:IsA("Model") then
		local copy = model:Clone()
		local floor = copy:FindFirstChild("Floor") :: BasePart
		copy:PivotTo(PEN_AT * floor.CFrame:ToObjectSpace(copy:GetPivot()))
		copy.Parent = made
		pen = copy
		box("PenGrass", Vector3.new(400, 2, 400), PEN_AT.Position - Vector3.new(0, 1.2, 0), "96e646", made, true)
		box("PenPath", Vector3.new(14, 0.2, 160), PEN_AT.Position - Vector3.new(0, 0.2, 120), "fbeecb", made, true)
	end
	return made
end

local function dressRunner(character: Model, parent: Instance): Runner?
	local archivable = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = archivable
	for _, d in copy:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Animator") or d.Name == "MagicBag" then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide, d.CanTouch, d.CanQuery = false, false, false
		end
	end
	local root = copy:FindFirstChild("HumanoidRootPart")
	local humanoid = copy:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		copy:Destroy()
		return nil
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.EvaluateStateMachine = false
	root.Anchored = true
	root.CFrame = CFrame.new(ORIGIN)
	copy.Name = "CosmeticRunner"
	copy.Parent = parent
	return { Model = copy, Root = root, Pose = RunnerPose.new(copy, humanoid), Ground = humanoid.HipHeight + root.Size.Y / 2 }
end

local function dropTrail()
	if rig then
		rig.Part:Destroy()
		rig = nil
	end
end

local function run(dt: number)
	local r = runner
	if not r then
		return
	end
	travelled += SPEED * dt
	sinceJump += dt
	if height <= 0 and kind == "Anim" and sinceJump > JUMP_EVERY then
		climb, sinceJump = RunConfig.JumpVelocity, 0
	end
	if climb ~= 0 or height > 0 then
		height = math.max(0, height + climb * dt)
		climb = if height > 0 then climb - RunConfig.Gravity * dt else 0
	end
	local at = ORIGIN + Vector3.new(0, r.Ground + height, -travelled)
	r.Root.CFrame = CFrame.new(at)
	r.Pose:step(dt, if height > 0 then "Jump" else "Run", SPEED, 0, climb)
	ground:PivotTo(CFrame.new(ORIGIN - Vector3.new(0, 0, travelled // PERIOD * PERIOD)) * groundPivot)
	if rig then
		local torso = r.Model:FindFirstChild("UpperTorso") :: BasePart?
		rig.Part.CFrame = CFrame.new(at.X, if torso then torso.Position.Y else at.Y, at.Z + TrailView.BEHIND)
		TrailView.setSpeed(rig, SPEED, dt)
		for _, e in rig.Emitters do
			e.Enabled = true
		end
	end
end

local function film(dt: number)
	local camera = workspace.CurrentCamera
	local view = VIEWS[kind]
	if kind == "Pen" and not turned then
		yaw += PEN_SPIN * dt
	end
	local target = if kind == "Pen" then PEN_AT.Position elseif runner then runner.Root.Position - Vector3.new(0, height * 0.6, 0) else ORIGIN
	target += Vector3.new(0, view.Height, 0)
	local turn = CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(-pitch), 0, 0)
	-- La caméra se décale : le sujet reste au milieu de la partie de l'écran que la fenêtre ne couvre pas.
	local size = camera.ViewportSize
	local half = view.Distance * math.tan(math.rad(FOV / 2))
	local shift = half * size.X / math.max(size.Y, 1) * panel / math.max(size.X, 1)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = FOV
	camera.CFrame = CFrame.new(target) * turn * CFrame.new(shift, 0, view.Distance)
end

-- Montre une famille avec les modèles donnés ("" : aucun). `level` : niveau de l'enclos montré.
function CosmeticStage.show(shown: Cosmetics.Kind, trail: string, anim: string, theme: string, level: number)
	if shown ~= kind or yaw == 0 then
		kind, turned = shown, false
		yaw, pitch = VIEWS[shown].Yaw, VIEWS[shown].Pitch
		sinceJump = JUMP_EVERY - 1
	end
	if runner then
		runner.Pose.Style = anim
	end
	if (rig and rig.Id or "") ~= trail then
		dropTrail()
		if trail ~= "" and folder then
			rig = TrailView.build(trail, folder)
			if rig and runner then
				rig.Part.CFrame = runner.Root.CFrame * CFrame.new(0, 0, TrailView.BEHIND)
			end
		end
	end
	if pen then
		PenAppearance.set(pen, level, theme)
	end
end

-- Fait tourner la vue ; dx et dy en pixels.
function CosmeticStage.turn(dx: number, dy: number)
	turned = true
	yaw -= dx * 0.4
	pitch = math.clamp(pitch + dy * 0.25, PITCH[1], PITCH[2])
end

function CosmeticStage.setPanel(width: number)
	panel = width
end

function CosmeticStage.open()
	if #links > 0 then
		return
	end
	local made = folder or build()
	folder = made
	made.Parent = workspace
	travelled, height, climb, yaw = 0, 0, 0, 0
	local character = Players.LocalPlayer.Character
	runner = if character then dressRunner(character, made) else nil
	table.insert(links, RunService.PreSimulation:Connect(run))
	RunService:BindToRenderStep("CosmeticStage", Enum.RenderPriority.Camera.Value + 1, film)
end

function CosmeticStage.close()
	if #links == 0 then
		return
	end
	RunService:UnbindFromRenderStep("CosmeticStage")
	for _, link in links do
		link:Disconnect()
	end
	table.clear(links)
	dropTrail()
	if runner then
		runner.Model:Destroy()
		runner = nil
	end
	if folder then
		folder.Parent = nil
	end
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
end

return CosmeticStage
