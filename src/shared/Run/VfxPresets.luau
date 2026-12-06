--!strict
-- Effets de particules de la course (IMP-036) : recettes nommées, textures du LihFolk Asset Pack (VFX/Textures,
-- importées en privé sur le compte du jeu, comme la licence le permet). Utilisé par la forêt (repères et obstacles
-- vivants) et par RunVFX côté client (ambiance, effets du coureur).
-- Règles LihFolk VFX : tout est côté client, rafales par Emit, trois tons (blanc, couleur, sombre), effets courts.
-- Les émetteurs posés sur des pièces courbées par WorldBend sont LockedToPart : leurs particules suivent la pièce.

local UserInputService = game:GetService("UserInputService")

local VfxPresets = {}

VfxPresets.Textures = {
	Glow = "rbxassetid://124094370114815", -- glow_soft
	Glint = "rbxassetid://114134294688329", -- glint_star4
	Petals = "rbxassetid://85521511860931", -- flip_petals_8x8 (forme fixe tirée au hasard)
	Streak = "rbxassetid://88628990722021", -- spark_streak
	Square = "rbxassetid://87933498559937", -- spark_square
	Flash = "rbxassetid://79315324589885", -- flash_hot
	Disc = "rbxassetid://93407013808733", -- ground_disc_faint
}

-- Appareils tactiles : 60 % des particules (budget LihFolk VFX).
VfxPresets.Quality = if UserInputService.TouchEnabled then 0.6 else 1

local rgb = Color3.fromRGB
local NS = NumberSequence.new
local NR = NumberRange.new
local CS = ColorSequence.new

local function nsk(points: { { number } }): NumberSequence
	local keys = {}
	for _, p in points do
		table.insert(keys, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	return NumberSequence.new(keys)
end

-- Clignotement doux (lucioles, étincelles magiques) : apparaît, scintille, s'éteint.
local TWINKLE = nsk({ { 0, 1 }, { 0.15, 0.1 }, { 0.35, 0.6 }, { 0.55, 0.05 }, { 0.8, 0.5 }, { 1, 1 } })
local FADE_IN_OUT = nsk({ { 0, 1 }, { 0.2, 0.2 }, { 0.8, 0.3 }, { 1, 1 } })

export type Preset = { [string]: any }

VfxPresets.List = {
	-- Ambiance autour du coureur (émetteur en boîte, non courbé, devant le joueur).
	Firefly = {
		Texture = "Glow", Color = CS(rgb(255, 245, 140), rgb(190, 255, 120)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0.7 }, { 0.5, 1.3 }, { 1, 0.5 } }), Transparency = TWINKLE, Lifetime = NR(3, 5), Rate = 12,
		Speed = NR(0.5, 2), SpreadAngle = Vector2.new(180, 180), Drag = 1, Acceleration = Vector3.new(0, 0.4, 0),
	},
	Pollen = {
		Texture = "Glow", Color = CS(rgb(255, 170, 225), rgb(150, 240, 255)), LightEmission = 0.8, LightInfluence = 0.2,
		Size = NS(0.45, 0.2), Transparency = FADE_IN_OUT, Lifetime = NR(4, 6), Rate = 14,
		Speed = NR(0.3, 1.2), SpreadAngle = Vector2.new(180, 180), Drag = 0.6, Acceleration = Vector3.new(0.3, 0.6, 0),
	},
	Leaf = {
		Texture = "Petals", Flipbook = true, Color = CS(rgb(110, 210, 70), rgb(70, 160, 60)), LightEmission = 0, LightInfluence = 1,
		Size = NS(1.4, 1.1), Transparency = nsk({ { 0, 1 }, { 0.1, 0 }, { 0.85, 0 }, { 1, 1 } }), Lifetime = NR(5, 7), Rate = 8,
		Speed = NR(1, 3), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(1.5, -2.5, 0), Drag = 0.8,
		RotSpeed = NR(-120, 120), Rotation = NR(0, 360),
	},
	PinkPetal = {
		Texture = "Petals", Flipbook = true, Color = CS(rgb(255, 160, 210), rgb(240, 110, 180)), LightEmission = 0.1, LightInfluence = 1,
		Size = NS(0.9, 0.7), Transparency = nsk({ { 0, 1 }, { 0.1, 0 }, { 0.85, 0 }, { 1, 1 } }), Lifetime = NR(5, 7), Rate = 3,
		Speed = NR(1, 2), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(1, -2, 0), Drag = 0.8,
		RotSpeed = NR(-150, 150), Rotation = NR(0, 360),
	},
	-- Rayons de soleil : grandes taches douces étirées (Squash), très transparentes, additives.
	Shaft = {
		Texture = "Glow", Color = CS(rgb(255, 240, 190)), LightEmission = 0.7, LightInfluence = 0,
		Size = NS(9, 11), Squash = NS(-2.2), Transparency = nsk({ { 0, 1 }, { 0.3, 0.86 }, { 0.7, 0.86 }, { 1, 1 } }),
		Lifetime = NR(5, 7), Rate = 0.7, Speed = NR(0, 0), Rotation = NR(-28, -18), ZOffset = -2,
	},

	-- Repères et décor (LockedToPart, posés sur une pièce lumineuse du prop).
	MagicFirefly = {
		Texture = "Glow", Color = CS(rgb(255, 250, 170), rgb(150, 255, 240)), LightEmission = 1, LightInfluence = 0,
		Size = NS(0.6, 0.2), Transparency = TWINKLE, Lifetime = NR(2, 3.5), Rate = 2.5, Locked = true,
		Speed = NR(1.5, 3.5), SpreadAngle = Vector2.new(180, 180), Drag = 1.5,
	},
	Glint = {
		Texture = "Glint", Color = CS(rgb(255, 255, 255), rgb(255, 245, 170)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.4, 1.1 }, { 1, 0 } }), Transparency = NS(0.1), Lifetime = NR(0.5, 0.8), Rate = 1.4, Locked = true,
		Speed = NR(0, 0), RotSpeed = NR(-90, 90), Rotation = NR(0, 90),
	},
	PortalSwirl = {
		Texture = "Glow", Color = CS(rgb(220, 255, 250), rgb(90, 230, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0.3 }, { 0.5, 1.2 }, { 1, 0 } }), Transparency = FADE_IN_OUT, Lifetime = NR(1.2, 2), Rate = 14, Locked = true,
		Speed = NR(1, 3), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 1.5, 0), Drag = 1,
		RotSpeed = NR(-200, 200),
	},
	LanternTwinkle = {
		Texture = "Glow", Color = CS(rgb(255, 245, 160), rgb(255, 200, 110)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0.8 }, { 0.5, 2.4 }, { 1, 0.8 } }), Transparency = nsk({ { 0, 1 }, { 0.5, 0.55 }, { 1, 1 } }),
		Lifetime = NR(0.8, 1.2), Rate = 2, Locked = true, Speed = NR(0, 0),
	},
	RunePulse = {
		Texture = "Glow", Color = CS(rgb(140, 255, 245)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0.5 }, { 1, 4 } }), Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }), Lifetime = NR(1.4, 1.4), Rate = 0.8,
		Locked = true, Speed = NR(0, 0),
	},
	-- Obstacles vivants : les rendent aussi plus faciles à repérer.
	BranchLeaf = {
		Texture = "Petals", Flipbook = true, Color = CS(rgb(140, 225, 80), rgb(90, 200, 60)), LightEmission = 0, LightInfluence = 1,
		Size = NS(0.7, 0.5), Transparency = nsk({ { 0, 1 }, { 0.1, 0 }, { 0.8, 0 }, { 1, 1 } }), Lifetime = NR(1.6, 2.4), Rate = 3,
		Speed = NR(0.5, 1.5), SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -3, 0), Drag = 1,
		RotSpeed = NR(-160, 160), Rotation = NR(0, 360), Locked = true, Direction = Enum.NormalId.Bottom,
	},
	RockDust = {
		Texture = "Glow", Color = CS(rgb(205, 200, 185), rgb(160, 155, 145)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 0.6 }, { 1, 2.2 } }), Transparency = nsk({ { 0, 1 }, { 0.2, 0.7 }, { 1, 1 } }), Lifetime = NR(1, 1.6),
		Rate = 1.5, Speed = NR(0.5, 1.5), SpreadAngle = Vector2.new(70, 70), Locked = true,
	},
	ThornGlint = {
		Texture = "Glint", Color = CS(rgb(255, 120, 130), rgb(255, 60, 80)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.4, 0.8 }, { 1, 0 } }), Transparency = NS(0.15), Lifetime = NR(0.4, 0.7), Rate = 3, Locked = true,
		Speed = NR(0, 0), RotSpeed = NR(-120, 120),
	},

	-- Coureur (rafales par Emit, sur une ancre au niveau des pieds).
	Dust = {
		Texture = "Glow", Color = CS(rgb(175, 140, 95), rgb(130, 100, 70)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 1.2 }, { 1, 4.5 } }), Transparency = nsk({ { 0, 0.1 }, { 1, 1 } }), Lifetime = NR(0.4, 0.7), Rate = 0,
		Speed = NR(4, 9), SpreadAngle = Vector2.new(80, 20), Drag = 5, Direction = Enum.NormalId.Top,
	},
	LandRing = {
		Texture = "Disc", Color = CS(rgb(255, 245, 220)), LightEmission = 0.3, LightInfluence = 0.7,
		Size = nsk({ { 0, 1 }, { 1, 6 } }), Transparency = nsk({ { 0, 0.4 }, { 1, 1 } }), Lifetime = NR(0.35, 0.35), Rate = 0,
		Speed = NR(0.01, 0.01), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Direction = Enum.NormalId.Top,
	},
	SlideTrail = {
		Texture = "Glow", Color = CS(rgb(180, 145, 100), rgb(140, 110, 75)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 1 }, { 1, 3.2 } }), Transparency = nsk({ { 0, 0.2 }, { 1, 1 } }), Lifetime = NR(0.3, 0.5), Rate = 0,
		Speed = NR(1, 3), SpreadAngle = Vector2.new(60, 10), Drag = 3, Direction = Enum.NormalId.Top,
	},
	SlideSpark = {
		Texture = "Square", Color = CS(rgb(255, 255, 255), rgb(255, 230, 150)), LightEmission = 1, LightInfluence = 0,
		Size = NS(0.45, 0), Transparency = NS(0, 1), Lifetime = NR(0.2, 0.35), Rate = 0,
		Speed = NR(6, 10), SpreadAngle = Vector2.new(35, 10), Acceleration = Vector3.new(0, -20, 0), Direction = Enum.NormalId.Back,
	},
	HitSpark = {
		Texture = "Streak", Color = CS(rgb(255, 255, 255), rgb(255, 170, 60)), LightEmission = 1, LightInfluence = 0,
		Size = NS(0.9, 0.2), Transparency = NS(0, 1), Lifetime = NR(0.18, 0.3), Rate = 0, Squash = NS(1.5),
		Speed = NR(18, 30), SpreadAngle = Vector2.new(70, 50), Drag = 6, Orientation = Enum.ParticleOrientation.VelocityParallel,
		Direction = Enum.NormalId.Back,
	},
	HitFlash = {
		Texture = "Flash", Color = CS(rgb(255, 250, 230)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 2 }, { 1, 4 } }), Transparency = nsk({ { 0, 0 }, { 1, 1 } }), Lifetime = NR(0.1, 0.1), Rate = 0,
		Speed = NR(0, 0), Rotation = NR(0, 360),
	},
	HitDebris = {
		Texture = "Square", Color = CS(rgb(120, 80, 50), rgb(60, 45, 35)), LightEmission = 0, LightInfluence = 1,
		Size = NS(0.45, 0.2), Transparency = NS(0, 0.6), Lifetime = NR(0.4, 0.6), Rate = 0, RotSpeed = NR(-300, 300),
		Speed = NR(8, 15), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, -40, 0), Direction = Enum.NormalId.Back,
	},
	LanePuff = {
		Texture = "Glow", Color = CS(rgb(255, 255, 255), rgb(200, 240, 255)), LightEmission = 0.6, LightInfluence = 0.4,
		Size = nsk({ { 0, 0.9 }, { 1, 2.6 } }), Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }), Lifetime = NR(0.25, 0.35), Rate = 0,
		Speed = NR(3, 6), SpreadAngle = Vector2.new(25, 25), Drag = 6,
	},
} :: { [string]: Preset }

-- Crée l'émetteur de la recette `name` sur `parent` (BasePart ou Attachment). Les émetteurs à Rate > 0 tournent
-- en continu ; les autres servent aux rafales (:Emit).
function VfxPresets.emitter(name: string, parent: Instance): ParticleEmitter
	local p = VfxPresets.List[name]
	assert(p, `VfxPresets : recette inconnue {name}`)
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = VfxPresets.Textures[p.Texture]
	e.Color = p.Color
	e.LightEmission = p.LightEmission
	e.LightInfluence = p.LightInfluence
	e.Size = p.Size
	e.Transparency = p.Transparency
	e.Lifetime = p.Lifetime
	e.Rate = (p.Rate or 0) * VfxPresets.Quality
	e.Speed = p.Speed
	e.SpreadAngle = p.SpreadAngle or Vector2.zero
	e.Acceleration = p.Acceleration or Vector3.zero
	e.Drag = p.Drag or 0
	e.RotSpeed = p.RotSpeed or NR(0, 0)
	e.Rotation = p.Rotation or NR(0, 0)
	e.Squash = p.Squash or NS(0)
	e.ZOffset = p.ZOffset or 0
	e.LockedToPart = p.Locked == true
	e.EmissionDirection = p.Direction or Enum.NormalId.Top
	if p.Orientation then
		e.Orientation = p.Orientation
	end
	if p.Flipbook then
		-- Une forme du flipbook 8×8 tirée au hasard, fixe pendant la vie de la particule (_textures.json du pack) :
		-- Loop à cadence quasi nulle (StartRandom n'agit pas en OneShot).
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid8x8
		e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
		e.FlipbookFramerate = NR(0.001, 0.001)
		e.FlipbookStartRandom = true
	end
	e.Parent = parent
	return e
end

-- Nombre de particules d'une rafale, réduit sur appareil tactile (au moins 1).
function VfxPresets.count(n: number): number
	return math.max(1, math.round(n * VfxPresets.Quality))
end

return VfxPresets
