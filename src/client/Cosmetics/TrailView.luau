--!strict
-- Traînées des joueurs (IMP-207) : rubans et particules derrière les pieds, chez chaque client, pour tous les joueurs
-- proches. Le modèle équipé est lu dans l'attribut du joueur ; rien d'autre ne passe par le réseau.
-- L'ancre suit les pieds sans suivre les rotations du corps (glissade, chocs, vol). Tout reste bas et court : ni les
-- voies ni les obstacles ne sont cachés.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Cosmetics = require(ReplicatedStorage.Shared.Shop.Cosmetics)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local VfxPresets = require(ReplicatedStorage.Shared.Run.VfxPresets)

local TrailView = {}

local RANGE = 250 -- studs depuis la caméra
local JUMP = 25 -- studs en une image : téléportation, le ruban ne doit pas la dessiner
local MOVING = 5 -- studs/s : en dessous, pas de particules
local LIFT = 0.25 -- studs au-dessus du sol

type Ribbon = { X: number, Width: number, Y: number?, Color: ColorSequence, Glow: number, Fade: number, Life: number }
type Look = { Ribbons: { Ribbon }, Emitters: { string } }

local function two(a: string, b: string): ColorSequence
	return ColorSequence.new(Color3.fromHex(a), Color3.fromHex(b))
end

local LOOKS: { [string]: Look } = {
	TrailLeaf = {
		Ribbons = {
			{ X = -1.05, Width = 0.6, Color = two("7be03a", "2f8f34"), Glow = 0, Fade = 0.05, Life = 0.6 },
			{ X = 1.05, Width = 0.6, Color = two("7be03a", "2f8f34"), Glow = 0, Fade = 0.05, Life = 0.6 },
			{ X = 0, Width = 1.5, Color = two("c8f58a", "5cc247"), Glow = 0, Fade = 0.5, Life = 0.45 },
		},
		Emitters = { "TrailLeaf" },
	},
	TrailEmber = {
		Ribbons = {
			{ X = 0, Width = 2.9, Color = two("ff6a14", "b81c0c"), Glow = 0.1, Fade = 0.1, Life = 0.6 },
			{ X = 0, Width = 1.3, Y = 0.06, Color = two("ffe45c", "ff8a1a"), Glow = 0.3, Fade = 0, Life = 0.4 },
		},
		Emitters = { "TrailEmber" },
	},
	TrailFrost = {
		Ribbons = {
			{ X = 0, Width = 2.6, Color = two("6fd3ff", "2a7fe0"), Glow = 0, Fade = 0.2, Life = 0.65 },
			{ X = -1.35, Width = 0.35, Y = 0.06, Color = two("ffffff", "8fdcff"), Glow = 0.2, Fade = 0, Life = 0.5 },
			{ X = 1.35, Width = 0.35, Y = 0.06, Color = two("ffffff", "8fdcff"), Glow = 0.2, Fade = 0, Life = 0.5 },
		},
		Emitters = { "TrailFrost", "TrailSnow" },
	},
	TrailRainbow = { Ribbons = {}, Emitters = { "TrailStar" } },
}
for i, hex in { "ff2e3e", "ff8a1a", "ffd814", "2fcf3a", "1f8fff", "9440ff" } do
	local color = ColorSequence.new(Color3.fromHex(hex))
	table.insert(LOOKS.TrailRainbow.Ribbons, { X = (i - 3.5) * 0.55, Width = 0.56, Color = color, Glow = 0, Fade = 0, Life = 0.75 })
end

export type Rig = { Id: string, Part: BasePart, Trails: { Trail }, Emitters: { ParticleEmitter } }

local rigs: { [Player]: Rig } = {}

local function attachment(part: BasePart, x: number, y: number): Attachment
	local a = Instance.new("Attachment")
	a.Position = Vector3.new(x, y, 0)
	a.Parent = part
	return a
end

-- Traînée `id` sur une ancre neuve, regardant -Z ; nil si l'identifiant est inconnu. Sert aussi à l'aperçu.
function TrailView.build(id: string, parent: Instance): Rig?
	local look = LOOKS[id]
	if not look then
		return nil
	end
	local part = Instance.new("Part")
	part.Name = "CosmeticTrail"
	part.Size = Vector3.new(1.6, 0.2, 0.6)
	part.Transparency = 1
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	local trails, emitters = {}, {}
	for _, r in look.Ribbons do
		local y = r.Y or 0
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = attachment(part, r.X - r.Width / 2, y), attachment(part, r.X + r.Width / 2, y)
		t.Color = r.Color
		t.LightEmission, t.LightInfluence = r.Glow, 1 - r.Glow
		t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, r.Fade), NumberSequenceKeypoint.new(0.55, r.Fade + 0.1), NumberSequenceKeypoint.new(1, 1) })
		t.Lifetime = r.Life
		t.MinLength = 0.2
		t.Parent = part
		table.insert(trails, t)
	end
	for _, name in look.Emitters do
		local e = VfxPresets.emitter(name, part)
		e.Enabled = false
		table.insert(emitters, e)
	end
	part.Parent = parent
	return { Id = id, Part = part, Trails = trails, Emitters = emitters }
end

local function drop(player: Player)
	local rig = rigs[player]
	if rig then
		rig.Part:Destroy()
		rigs[player] = nil
	end
end

-- Place de la traînée : aux pieds du joueur ; en course, jamais sous le sol, même corps couché.
local function feet(player: Player, root: BasePart, humanoid: Humanoid): Vector3
	local p = root.Position
	local y = p.Y - humanoid.HipHeight - root.Size.Y / 2
	if player:GetAttribute("RunState") == "Running" then
		y = math.max(y, RunConfig.FloorTop)
	end
	return Vector3.new(p.X, y + LIFT, p.Z)
end

local function step(dt: number)
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, player in Players:GetPlayers() do
		local id = player:GetAttribute(Cosmetics.attribute("Trail")) :: string?
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not id or id == "" or not root or not humanoid or (root.Position - eye).Magnitude > RANGE then
			drop(player)
			continue
		end
		local rig = rigs[player]
		if rig and rig.Id ~= id then
			drop(player)
			rig = nil :: any
		end
		local at = feet(player, root, humanoid)
		if not rig then
			local made = TrailView.build(id, workspace.CurrentCamera)
			if not made then
				continue
			end
			made.Part.CFrame = CFrame.new(at)
			rigs[player] = made
			continue
		end
		local moved = at - rig.Part.Position
		local flat = Vector3.new(moved.X, 0, moved.Z)
		if moved.Magnitude > JUMP then
			rig.Part.CFrame = rig.Part.CFrame.Rotation + at
			for _, t in rig.Trails do
				t:Clear()
			end
		elseif player:GetAttribute("RunState") == "Running" then
			rig.Part.CFrame = CFrame.new(at) -- la course va vers -Z
		else
			rig.Part.CFrame = if flat.Magnitude > 0.02 then CFrame.lookAlong(at, flat) else rig.Part.CFrame.Rotation + at
		end
		local moving = moved.Magnitude <= JUMP and flat.Magnitude > MOVING * dt
		for _, e in rig.Emitters do
			e.Enabled = moving
		end
	end
end

function TrailView.start()
	RunService.PreRender:Connect(step)
	Players.PlayerRemoving:Connect(drop)
end

return TrailView
