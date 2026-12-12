--!strict
-- Traînées des joueurs (IMP-207) : rubans et particules qui sortent du dos (IMP-209), chez chaque client, pour tous les
-- joueurs proches. Le modèle équipé est lu dans l'attribut du joueur ; rien d'autre ne passe par le réseau.
-- L'ancre suit la hauteur du buste (saut, glissade, vol) sans ses rotations. Les rubans ont une longueur constante, quelle
-- que soit la vitesse : ils s'arrêtent avant la caméra et ne cachent ni les voies ni les obstacles.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Cosmetics = require(ReplicatedStorage.Shared.Shop.Cosmetics)
local VfxPresets = require(ReplicatedStorage.Shared.Run.VfxPresets)

local TrailView = {}

local RANGE = 250 -- studs depuis la caméra
local JUMP = 25 -- studs en une image : téléportation, le ruban ne doit pas la dessiner
local MOVING = 5 -- studs/s : en dessous, pas de particules
local BEHIND = 0.7 -- studs derrière le centre du joueur : les rubans sortent de dessous le sac
local LENGTH = 7.5 -- studs : la caméra de course est à 14 studs derrière le joueur
local SWAY, TWIST, WAVE = 0.75, math.rad(30), 11 -- studs, rad, studs : les rubans ondulent, sinon on ne les verrait pas de dos
local LIFE = { 0.12, 0.6 } -- s : durée d'un ruban, selon la vitesse

-- Rubans verticaux (IMP-213). X : hauteur dans le dos ; Width : hauteur du ruban ; Y : décalage de côté ; Fade : transparence au départ ; Length : part de LENGTH.
type Ribbon = { X: number, Width: number, Y: number, Color: ColorSequence, Glow: number, Fade: number, Length: number }
type Dust = { Recipe: string, Color: ColorSequence } -- recette de VfxPresets, recolorée
type Look = { Ribbons: { Ribbon }, Dust: { Dust } }

local function two(a: string, b: string): ColorSequence
	return ColorSequence.new(Color3.fromHex(a), Color3.fromHex(b))
end

local LOOKS: { [string]: Look } = {
	TrailLeaf = { -- Forêt verdoyante : deux brins de liane
		Ribbons = {
			{ X = 0, Width = 1.3, Y = -0.03, Color = two("c8f58a", "5cc247"), Glow = 0, Fade = 0.35, Length = 0.8 },
			{ X = -0.8, Width = 0.45, Y = 0, Color = two("7be03a", "2f8f34"), Glow = 0, Fade = 0, Length = 1 },
			{ X = 0.8, Width = 0.45, Y = 0, Color = two("7be03a", "2f8f34"), Glow = 0, Fade = 0, Length = 1 },
		},
		Dust = { { Recipe = "TrailPetal", Color = two("a8f060", "3f9a3a") } },
	},
	TrailSand = { -- Désert : sable doré strié
		Ribbons = {
			{ X = 0, Width = 2.1, Y = 0, Color = two("ffd873", "d99a3c"), Glow = 0, Fade = 0.15, Length = 1 },
			{ X = -0.5, Width = 0.3, Y = 0.04, Color = two("fff3c4", "ffcf5a"), Glow = 0.1, Fade = 0, Length = 0.7 },
			{ X = 0.5, Width = 0.3, Y = 0.04, Color = two("fff3c4", "ffcf5a"), Glow = 0.1, Fade = 0, Length = 0.7 },
		},
		Dust = { { Recipe = "TrailMist", Color = two("f5cf80", "d9a654") }, { Recipe = "TrailSquare", Color = two("fff0b0", "ffc040") } },
	},
	TrailEmber = { -- Terres volcaniques : lave au cœur jaune
		Ribbons = {
			{ X = 0, Width = 2.2, Y = 0, Color = two("ff6a14", "b81c0c"), Glow = 0.1, Fade = 0.05, Length = 1 },
			{ X = 0, Width = 1, Y = 0.04, Color = two("ffe45c", "ff8a1a"), Glow = 0.3, Fade = 0, Length = 0.7 },
		},
		Dust = { { Recipe = "TrailSquare", Color = two("fff096", "ff5a14") } },
	},
	TrailAsh = { -- Désert de cendres : cendre grise, braise bleue
		Ribbons = {
			{ X = 0, Width = 2.1, Y = 0, Color = two("8d8894", "4b4653"), Glow = 0, Fade = 0.1, Length = 1 },
			{ X = 0, Width = 0.6, Y = 0.04, Color = two("b8f6ff", "2ea8ff"), Glow = 0.4, Fade = 0, Length = 0.8 },
		},
		Dust = { { Recipe = "TrailMist", Color = two("a8a2ac", "605a66") }, { Recipe = "TrailGlint", Color = two("d0faff", "46b8ff") } },
	},
	TrailWind = { -- Hautes terres : trois courants d’air
		Ribbons = {
			{ X = -0.85, Width = 0.35, Y = 0, Color = two("ffffff", "a8d8e8"), Glow = 0.1, Fade = 0, Length = 1 },
			{ X = 0, Width = 0.5, Y = 0.3, Color = two("ffffff", "8cc8e0"), Glow = 0.1, Fade = 0, Length = 1.1 },
			{ X = 0.85, Width = 0.35, Y = 0, Color = two("ffffff", "a8d8e8"), Glow = 0.1, Fade = 0, Length = 1 },
		},
		Dust = { { Recipe = "TrailMist", Color = two("ffffff", "d4e6ee") } },
	},
	TrailCrystal = { -- Forêt montagneuse : émeraude et cristal
		Ribbons = {
			{ X = 0, Width = 2, Y = 0, Color = two("1fa860", "0c5c40"), Glow = 0, Fade = 0.1, Length = 1 },
			{ X = -0.45, Width = 0.4, Y = 0.04, Color = two("8dffe0", "22d8d0"), Glow = 0.4, Fade = 0, Length = 0.8 },
			{ X = 0.45, Width = 0.4, Y = 0.04, Color = two("8dffe0", "22d8d0"), Glow = 0.4, Fade = 0, Length = 0.8 },
		},
		Dust = { { Recipe = "TrailGlint", Color = two("d8fff4", "28dcd8") } },
	},
	TrailAurora = { -- Montagnes enneigées : neige et aurore
		Ribbons = {
			{ X = -0.65, Width = 0.7, Y = 0, Color = two("ffffff", "c8dcf4"), Glow = 0, Fade = 0.05, Length = 1 },
			{ X = 0, Width = 0.7, Y = 0.04, Color = two("d6a8ff", "8a4cf0"), Glow = 0.2, Fade = 0, Length = 1.1 },
			{ X = 0.65, Width = 0.7, Y = 0, Color = two("ffffff", "c8dcf4"), Glow = 0, Fade = 0.05, Length = 1 },
		},
		Dust = { { Recipe = "TrailMist", Color = two("ffffff", "dcebfa") }, { Recipe = "TrailGlint", Color = two("ecd4ff", "a470ff") } },
	},
	TrailFrost = { -- Royaume de glace : glace bleue bordée de givre
		Ribbons = {
			{ X = 0, Width = 1.9, Y = 0, Color = two("6fd3ff", "2a7fe0"), Glow = 0, Fade = 0.1, Length = 1 },
			{ X = -1.05, Width = 0.25, Y = 0.04, Color = two("ffffff", "8fdcff"), Glow = 0.2, Fade = 0, Length = 0.8 },
			{ X = 1.05, Width = 0.25, Y = 0.04, Color = two("ffffff", "8fdcff"), Glow = 0.2, Fade = 0, Length = 0.8 },
		},
		Dust = { { Recipe = "TrailGlint", Color = two("ffffff", "82d7ff") } },
	},
	TrailRuins = { -- Ruines dégelées : mosaïque turquoise et or
		Ribbons = {
			{ X = -0.8, Width = 0.35, Y = 0, Color = two("ffd24a", "c98a1c"), Glow = 0.1, Fade = 0, Length = 1 },
			{ X = -0.3, Width = 0.6, Y = 0, Color = two("2fc8bc", "16807e"), Glow = 0, Fade = 0, Length = 1 },
			{ X = 0.3, Width = 0.6, Y = 0, Color = two("f2e4c4", "c8a878"), Glow = 0, Fade = 0, Length = 1 },
			{ X = 0.8, Width = 0.35, Y = 0, Color = two("ffd24a", "c98a1c"), Glow = 0.1, Fade = 0, Length = 1 },
		},
		Dust = { { Recipe = "TrailSquare", Color = two("ffe490", "2fc8bc") } },
	},
	TrailJungle = { -- Jungle antique : jade et fleurs de feu
		Ribbons = {
			{ X = 0, Width = 1.5, Y = 0, Color = two("18a06a", "0c5a44"), Glow = 0, Fade = 0.05, Length = 1 },
			{ X = -0.9, Width = 0.45, Y = 0.03, Color = two("ff9a2a", "e03a2c"), Glow = 0, Fade = 0, Length = 1 },
			{ X = 0.9, Width = 0.45, Y = 0.03, Color = two("ff9a2a", "e03a2c"), Glow = 0, Fade = 0, Length = 1 },
		},
		Dust = { { Recipe = "TrailPetal", Color = two("ff9a30", "e23a34") }, { Recipe = "TrailGlint", Color = two("fff0a0", "ffc030") } },
	},
	TrailRainbow = { Ribbons = {}, Dust = { { Recipe = "TrailGlint", Color = two("ffffff", "fff5aa") } } },
}
for i, hex in { "ff2e3e", "ff8a1a", "ffd814", "2fcf3a", "1f8fff", "9440ff" } do
	table.insert(LOOKS.TrailRainbow.Ribbons, { X = (3.5 - i) * 0.38, Width = 0.39, Y = 0, Color = two(hex, hex), Glow = 0, Fade = 0, Length = 1.1 })
end

export type Rig = { Id: string, Part: BasePart, Ribbons: { { Trail: Trail, Length: number } }, Emitters: { ParticleEmitter }, At: CFrame, Phase: number, Speed: number, Shown: number }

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
	part.Size = Vector3.new(1.4, 0.6, 0.3)
	part.Transparency = 1
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	local ribbons, emitters = {}, {}
	for _, r in look.Ribbons do
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = attachment(part, r.Y, r.X - r.Width / 2), attachment(part, r.Y, r.X + r.Width / 2)
		t.Color = r.Color
		t.LightEmission, t.LightInfluence = r.Glow, 1 - r.Glow
		t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, r.Fade), NumberSequenceKeypoint.new(0.6, r.Fade + 0.2), NumberSequenceKeypoint.new(1, 1) })
		t.WidthScale = NumberSequence.new(1, 0.6) -- le ruban s'effile
		t.Lifetime = LIFE[2]
		t.MinLength = 0.2
		t.Parent = part
		table.insert(ribbons, { Trail = t, Length = r.Length })
	end
	for _, d in look.Dust do
		local e = VfxPresets.emitter(d.Recipe, part)
		e.Color = d.Color
		e.Enabled = false
		table.insert(emitters, e)
	end
	part.Parent = parent
	return { Id = id, Part = part, Ribbons = ribbons, Emitters = emitters, At = CFrame.identity, Phase = 0, Speed = 0, Shown = 0 }
end

local function drop(player: Player)
	local rig = rigs[player]
	if rig then
		rig.Part:Destroy()
		rigs[player] = nil
	end
end

-- Adapte la durée des rubans à la vitesse (lissée) : même longueur à 16 ou à 49 studs/s.
local function setSpeed(rig: Rig, speed: number, dt: number)
	rig.Speed += (speed - rig.Speed) * math.min(1, 6 * dt)
	speed = rig.Speed
	if math.abs(speed - rig.Shown) < 2 then
		return
	end
	rig.Shown = speed
	for _, r in rig.Ribbons do
		r.Trail.Lifetime = math.clamp(LENGTH * r.Length / math.max(speed, 1), LIFE[1], LIFE[2])
	end
end

-- Pose la traînée en `at` (centre du buste, regard vers l'avant) et la fait onduler avec la distance parcourue.
function TrailView.place(rig: Rig, at: CFrame, speed: number, dt: number)
	rig.At = at
	rig.Phase += (speed * dt + dt) / WAVE * math.pi * 2
	rig.Part.CFrame = at * CFrame.new(SWAY * math.sin(rig.Phase), 0, BEHIND) * CFrame.Angles(0, 0, TWIST * math.cos(rig.Phase * 0.7))
	setSpeed(rig, speed, dt)
end

local function step(dt: number)
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, player in Players:GetPlayers() do
		local id = player:GetAttribute(Cosmetics.attribute("Trail")) :: string?
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not id or id == "" or not root or (root.Position - eye).Magnitude > RANGE then
			drop(player)
			continue
		end
		local rig = rigs[player]
		if rig and rig.Id ~= id then
			drop(player)
			rig = nil :: any
		end
		local torso = (character :: Model):FindFirstChild("UpperTorso") or root
		local at = Vector3.new(root.Position.X, (torso :: BasePart).Position.Y, root.Position.Z)
		local running = player:GetAttribute("RunState") == "Running"
		if not rig then
			local made = TrailView.build(id, workspace.CurrentCamera)
			if not made then
				continue
			end
			TrailView.place(made, CFrame.new(at), 0, 0)
			rigs[player] = made
			continue
		end
		local facing = rig.At.Rotation
		local moved = at - rig.At.Position
		local flat = Vector3.new(moved.X, 0, moved.Z)
		local jumped = moved.Magnitude > JUMP
		if running then
			facing = CFrame.identity -- la course va vers -Z
		elseif not jumped and flat.Magnitude > 0.02 then
			facing = CFrame.lookAlong(Vector3.zero, flat)
		end
		TrailView.place(rig, CFrame.new(at) * facing, if jumped then 0 else flat.Magnitude / math.max(dt, 1e-3), dt)
		if jumped then
			for _, r in rig.Ribbons do
				r.Trail:Clear()
			end
		end
		local moving = not jumped and flat.Magnitude > MOVING * dt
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
