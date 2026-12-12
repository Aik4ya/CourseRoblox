--!strict
-- Effets de particules de la course (IMP-036) : recettes nommées, textures du LihFolk Asset Pack (VFX/Textures,
-- importées en privé sur le compte du jeu, comme la licence le permet). Utilisé par la forêt, le désert (IMP-045) et le
-- volcan (IMP-066), le désert de cendres (IMP-077) et les hautes terres (IMP-091)
-- pour les repères et les obstacles vivants, et par RunVFX côté client (ambiance, effets du coureur).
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

	-- Désert (IMP-045). Ambiance : sable soufflé de côté, voile de sable au ras du sol, poussière dorée, rayons de chaleur,
	-- petites tornades de sable au loin (ancres de RunVFX).
	BlownSand = {
		Texture = "Streak", Color = CS(rgb(250, 228, 180), rgb(225, 190, 130)), LightEmission = 0.2, LightInfluence = 0.8,
		Size = NS(0.5, 0.3), Squash = NS(1.2), Transparency = nsk({ { 0, 1 }, { 0.2, 0.35 }, { 0.8, 0.45 }, { 1, 1 } }),
		Lifetime = NR(1, 1.6), Rate = 26, Speed = NR(14, 22), SpreadAngle = Vector2.new(8, 8), Direction = Enum.NormalId.Right,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Acceleration = Vector3.new(0, -1, 0),
	},
	SandMist = {
		Texture = "Glow", Color = CS(rgb(245, 220, 165)), LightEmission = 0, LightInfluence = 1,
		Size = NS(5, 8), Transparency = nsk({ { 0, 1 }, { 0.3, 0.82 }, { 0.7, 0.85 }, { 1, 1 } }), Lifetime = NR(3, 4), Rate = 5,
		Speed = NR(3, 6), SpreadAngle = Vector2.new(10, 10), Direction = Enum.NormalId.Right, ZOffset = -1,
	},
	GoldDust = {
		Texture = "Glow", Color = CS(rgb(255, 230, 140), rgb(255, 200, 90)), LightEmission = 1, LightInfluence = 0,
		Size = NS(0.4, 0.15), Transparency = TWINKLE, Lifetime = NR(2.5, 4), Rate = 10,
		Speed = NR(0.5, 2), SpreadAngle = Vector2.new(180, 180), Drag = 1, Acceleration = Vector3.new(1, 0.3, 0),
	},
	HeatShaft = {
		Texture = "Glow", Color = CS(rgb(255, 225, 165)), LightEmission = 0.7, LightInfluence = 0,
		Size = NS(9, 12), Squash = NS(-2.2), Transparency = nsk({ { 0, 1 }, { 0.3, 0.88 }, { 0.7, 0.88 }, { 1, 1 } }),
		Lifetime = NR(5, 7), Rate = 0.6, Speed = NR(0, 0), Rotation = NR(-28, -18), ZOffset = -2,
	},
	DustDevil = {
		Texture = "Glow", Color = CS(rgb(235, 200, 140), rgb(200, 160, 105)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 1 }, { 1, 4.5 } }), Transparency = nsk({ { 0, 1 }, { 0.15, 0.45 }, { 1, 1 } }), Lifetime = NR(2, 3),
		Rate = 16, Speed = NR(6, 9), SpreadAngle = Vector2.new(10, 10), Acceleration = Vector3.new(0, 2, 0), Drag = 0.4,
		RotSpeed = NR(-300, 300), Rotation = NR(0, 360), Locked = true, -- l'ancre suit le coureur : la colonne reste droite
	},
	-- Obstacles vivants du désert.
	QuicksandBubble = {
		Texture = "Glow", Color = CS(rgb(200, 155, 90), rgb(150, 105, 55)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 0 }, { 0.6, 0.9 }, { 1, 1.2 } }), Transparency = nsk({ { 0, 0.3 }, { 0.8, 0.4 }, { 1, 1 } }),
		Lifetime = NR(0.6, 1), Rate = 3, Speed = NR(0.3, 0.8), SpreadAngle = Vector2.new(20, 20), Locked = true,
	},
	VentPuff = {
		Texture = "Glow", Color = CS(rgb(240, 200, 130), rgb(210, 165, 95)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 1 }, { 1, 3 } }), Transparency = nsk({ { 0, 0.5 }, { 1, 1 } }), Lifetime = NR(0.8, 1.2), Rate = 3,
		Speed = NR(2, 4), SpreadAngle = Vector2.new(25, 25), Locked = true,
	},
	GeyserSpray = { -- allumé à l'éruption par TrackGenerator, avec le jet
		Texture = "Glow", Color = CS(rgb(255, 235, 180), rgb(225, 170, 95)), LightEmission = 0.1, LightInfluence = 0.9,
		Size = nsk({ { 0, 1.2 }, { 1, 0.4 } }), Transparency = nsk({ { 0, 0.2 }, { 1, 1 } }), Lifetime = NR(0.8, 1.2), Rate = 30,
		Speed = NR(8, 13), SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -25, 0), Locked = true,
	},
	RollDust = { -- allumé pendant que le rocher roule (TrackGenerator)
		Texture = "Glow", Color = CS(rgb(235, 200, 140), rgb(190, 150, 95)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 1.5 }, { 1, 4 } }), Transparency = nsk({ { 0, 0.4 }, { 1, 1 } }), Lifetime = NR(0.6, 1), Rate = 22,
		Speed = NR(1, 3), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 1, 0), Drag = 2,
	},
	SandDust = {
		Texture = "Glow", Color = CS(rgb(240, 210, 150), rgb(205, 165, 110)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 0.6 }, { 1, 2.2 } }), Transparency = nsk({ { 0, 1 }, { 0.2, 0.7 }, { 1, 1 } }), Lifetime = NR(1, 1.6),
		Rate = 1.5, Speed = NR(0.5, 1.5), SpreadAngle = Vector2.new(70, 70), Locked = true,
	},
	-- Repères du désert : glyphes turquoise, cristaux violets, lucioles de l'oasis.
	GlyphTwinkle = {
		Texture = "Glow", Color = CS(rgb(170, 255, 250), rgb(90, 230, 230)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0.8 }, { 0.5, 2.6 }, { 1, 0.8 } }), Transparency = nsk({ { 0, 1 }, { 0.5, 0.55 }, { 1, 1 } }),
		Lifetime = NR(0.9, 1.4), Rate = 1.2, Locked = true, Speed = NR(0, 0),
	},
	CrystalMote = {
		Texture = "Glow", Color = CS(rgb(240, 210, 255), rgb(190, 120, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0.3 }, { 0.5, 1.1 }, { 1, 0 } }), Transparency = FADE_IN_OUT, Lifetime = NR(1.4, 2.2), Rate = 10, Locked = true,
		Speed = NR(1, 2.5), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -0.8, 0), Drag = 1,
		RotSpeed = NR(-200, 200),
	},
	OasisFirefly = {
		Texture = "Glow", Color = CS(rgb(200, 255, 245), rgb(90, 230, 230)), LightEmission = 1, LightInfluence = 0,
		Size = NS(0.6, 0.2), Transparency = TWINKLE, Lifetime = NR(2, 3.5), Rate = 3, Locked = true,
		Speed = NR(1.5, 3.5), SpreadAngle = Vector2.new(180, 180), Drag = 1.5,
	},

	-- Terres volcaniques (IMP-066). Ambiance : braises qui montent, cendre qui tombe, brume chaude au ras du sol,
	-- rayons rougeoyants, deux panaches de fumée sur les côtés (ancres de RunVFX).
	Ember = {
		Texture = "Glow", Color = CS(rgb(255, 220, 90), rgb(255, 90, 30)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0.45 }, { 1, 0 } }), Transparency = nsk({ { 0, 1 }, { 0.15, 0 }, { 0.8, 0.2 }, { 1, 1 } }),
		Lifetime = NR(2, 3.5), Rate = 16, Speed = NR(1, 3), SpreadAngle = Vector2.new(180, 180), Drag = 0.6,
		Acceleration = Vector3.new(0.6, 2.5, 0),
	},
	AshFall = {
		Texture = "Square", Color = CS(rgb(190, 182, 180), rgb(120, 112, 112)), LightEmission = 0, LightInfluence = 1,
		Size = NS(0.3, 0.22), Transparency = nsk({ { 0, 1 }, { 0.1, 0.2 }, { 0.85, 0.3 }, { 1, 1 } }), Lifetime = NR(4, 6),
		Rate = 12, Speed = NR(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Drag = 0.8, Acceleration = Vector3.new(0.8, -1.4, 0),
		RotSpeed = NR(-140, 140), Rotation = NR(0, 360),
	},
	HeatMist = {
		Texture = "Glow", Color = CS(rgb(255, 120, 60)), LightEmission = 0.3, LightInfluence = 0.7,
		Size = NS(6, 9), Transparency = nsk({ { 0, 1 }, { 0.3, 0.86 }, { 0.7, 0.88 }, { 1, 1 } }), Lifetime = NR(3, 4), Rate = 4,
		Speed = NR(0.5, 1.5), SpreadAngle = Vector2.new(30, 30), ZOffset = -1,
	},
	LavaShaft = {
		Texture = "Glow", Color = CS(rgb(255, 150, 90)), LightEmission = 0.7, LightInfluence = 0,
		Size = NS(9, 12), Squash = NS(-2.2), Transparency = nsk({ { 0, 1 }, { 0.3, 0.9 }, { 0.7, 0.9 }, { 1, 1 } }),
		Lifetime = NR(5, 7), Rate = 0.5, Speed = NR(0, 0), Rotation = NR(-28, -18), ZOffset = -2,
	},
	VentSmoke = { -- panache sombre : ancres des côtés (ambiance), cratères et repères
		Texture = "Glow", Color = CS(rgb(95, 88, 92), rgb(55, 50, 54)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 2.5 }, { 1, 9 } }), Transparency = nsk({ { 0, 1 }, { 0.12, 0.35 }, { 1, 1 } }), Lifetime = NR(4, 6),
		Rate = 6, Speed = NR(5, 8), SpreadAngle = Vector2.new(12, 12), Acceleration = Vector3.new(1.2, 0.6, 0), Drag = 0.3,
		RotSpeed = NR(-40, 40), Rotation = NR(0, 360), Locked = true,
	},
	-- Obstacles vivants du volcan.
	LavaBubble = { -- fissures, coulées, lit de l'inondation, lacs de lave des repères
		Texture = "Glow", Color = CS(rgb(255, 225, 110), rgb(255, 110, 30)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.6, 1 }, { 1, 1.4 } }), Transparency = nsk({ { 0, 0.2 }, { 0.8, 0.3 }, { 1, 1 } }),
		Lifetime = NR(0.5, 0.9), Rate = 3, Speed = NR(0.3, 0.8), SpreadAngle = Vector2.new(20, 20), Locked = true,
	},
	LavaSpark = { -- petites étincelles qui jaillissent d'une veine de lave et retombent
		Texture = "Square", Color = CS(rgb(255, 235, 140), rgb(255, 110, 30)), LightEmission = 1, LightInfluence = 0,
		Size = NS(0.3, 0), Transparency = NS(0, 0.4), Lifetime = NR(0.6, 1), Rate = 2, Speed = NR(4, 7),
		SpreadAngle = Vector2.new(30, 30), Acceleration = Vector3.new(0, -14, 0), Locked = true,
	},
	ObsidianGlint = {
		Texture = "Glint", Color = CS(rgb(255, 255, 255), rgb(200, 150, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.4, 1 }, { 1, 0 } }), Transparency = NS(0.1), Lifetime = NR(0.5, 0.8), Rate = 1.6, Locked = true,
		Speed = NR(0, 0), RotSpeed = NR(-90, 90), Rotation = NR(0, 90),
	},
	LavaDrip = { -- gouttes sous les surplombs
		Texture = "Glow", Color = CS(rgb(255, 200, 80), rgb(255, 90, 30)), LightEmission = 1, LightInfluence = 0,
		Size = NS(0.5, 0.25), Transparency = NS(0, 0.5), Lifetime = NR(0.4, 0.6), Rate = 3, Speed = NR(0, 1),
		Acceleration = Vector3.new(0, -22, 0), Direction = Enum.NormalId.Bottom, Locked = true,
	},
	LavaSpray = { -- allumé à l'éruption par TrackGenerator, avec le jet (geyser, inondation)
		Texture = "Glow", Color = CS(rgb(255, 230, 120), rgb(255, 90, 25)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 1.3 }, { 1, 0.3 } }), Transparency = nsk({ { 0, 0.1 }, { 1, 1 } }), Lifetime = NR(0.8, 1.2), Rate = 30,
		Speed = NR(8, 13), SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -25, 0), Locked = true,
	},
	FireTrail = { -- boule de feu (émetteur nommé « RollDust » : TrackGenerator l'allume pendant qu'elle roule) et météore
		Texture = "Glow", Color = CS({ ColorSequenceKeypoint.new(0, rgb(255, 235, 120)), ColorSequenceKeypoint.new(0.4, rgb(255, 100, 30)), ColorSequenceKeypoint.new(1, rgb(60, 50, 55)) }),
		LightEmission = 0.8, LightInfluence = 0.2, Size = nsk({ { 0, 2 }, { 1, 4.5 } }), Transparency = nsk({ { 0, 0.15 }, { 1, 1 } }),
		Lifetime = NR(0.5, 0.9), Rate = 26, Speed = NR(1, 3), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 4, 0), Drag = 2,
	},
	-- Repères du volcan.
	Flame = { -- braseros des temples
		Texture = "Glow", Color = CS({ ColorSequenceKeypoint.new(0, rgb(255, 245, 160)), ColorSequenceKeypoint.new(0.5, rgb(255, 130, 30)), ColorSequenceKeypoint.new(1, rgb(200, 40, 20)) }),
		LightEmission = 1, LightInfluence = 0, Size = nsk({ { 0, 2.2 }, { 1, 0.2 } }), Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }),
		Lifetime = NR(0.6, 1), Rate = 18, Speed = NR(3, 6), SpreadAngle = Vector2.new(12, 12), Locked = true,
	},
	HeatPulse = { -- yeux du crâne, clé de l'arche : halo qui bat
		Texture = "Glow", Color = CS(rgb(255, 180, 60)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0.5 }, { 1, 5 } }), Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }), Lifetime = NR(1.2, 1.2), Rate = 0.9,
		Locked = true, Speed = NR(0, 0),
	},
	Eruption = { -- jets de lave des petits volcans
		Texture = "Square", Color = CS(rgb(255, 225, 110), rgb(255, 80, 20)), LightEmission = 1, LightInfluence = 0,
		Size = NS(1.2, 0.5), Transparency = NS(0, 0.3), Lifetime = NR(1.2, 1.8), Rate = 8, Speed = NR(14, 20),
		SpreadAngle = Vector2.new(22, 22), Acceleration = Vector3.new(0, -24, 0), RotSpeed = NR(-200, 200), Locked = true,
	},

	-- Désert de cendres (IMP-077). Ambiance : flocons de cendre qui tombent en tourbillonnant, voile gris au ras du
	-- sol, feux follets bleus qui montent (le feu d'esprit, seule magie de la zone), rayons pâles, deux colonnes de
	-- cendre sur les côtés (ancres de RunVFX).
	AshFlake = {
		Texture = "Square", Color = CS(rgb(235, 228, 220), rgb(170, 160, 152)), LightEmission = 0, LightInfluence = 1,
		Size = NS(0.35, 0.25), Transparency = nsk({ { 0, 1 }, { 0.1, 0.15 }, { 0.85, 0.25 }, { 1, 1 } }), Lifetime = NR(5, 7),
		Rate = 18, Speed = NR(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Drag = 0.8, Acceleration = Vector3.new(1.6, -1.1, 0),
		RotSpeed = NR(-180, 180), Rotation = NR(0, 360),
	},
	AshHaze = {
		Texture = "Glow", Color = CS(rgb(190, 182, 176)), LightEmission = 0, LightInfluence = 1,
		Size = NS(6, 9), Transparency = nsk({ { 0, 1 }, { 0.3, 0.84 }, { 0.7, 0.86 }, { 1, 1 } }), Lifetime = NR(3, 4.5), Rate = 4,
		Speed = NR(2, 4), SpreadAngle = Vector2.new(10, 10), Direction = Enum.NormalId.Right, ZOffset = -1,
	},
	SpiritWisp = {
		Texture = "Glow", Color = CS(rgb(190, 250, 255), rgb(80, 200, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.2, 0.5 }, { 1, 0 } }), Transparency = TWINKLE, Lifetime = NR(3, 5), Rate = 3,
		Speed = NR(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Drag = 0.8, Acceleration = Vector3.new(0, 1.2, 0),
	},
	AshShaft = {
		Texture = "Glow", Color = CS(rgb(235, 228, 215)), LightEmission = 0.6, LightInfluence = 0,
		Size = NS(9, 12), Squash = NS(-2.2), Transparency = nsk({ { 0, 1 }, { 0.3, 0.9 }, { 0.7, 0.9 }, { 1, 1 } }),
		Lifetime = NR(5, 7), Rate = 0.5, Speed = NR(0, 0), Rotation = NR(-28, -18), ZOffset = -2,
	},
	AshColumn = { -- colonnes de cendre au loin (ancres des côtés), panaches des volcans éteints
		Texture = "Glow", Color = CS(rgb(170, 162, 158), rgb(110, 104, 104)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 2 }, { 1, 8 } }), Transparency = nsk({ { 0, 1 }, { 0.12, 0.45 }, { 1, 1 } }), Lifetime = NR(4, 6),
		Rate = 5, Speed = NR(5, 8), SpreadAngle = Vector2.new(10, 10), Acceleration = Vector3.new(1.5, 0.5, 0), Drag = 0.3,
		RotSpeed = NR(-60, 60), Rotation = NR(0, 360), Locked = true,
	},
	-- Obstacles vivants du désert de cendres.
	EmberRise = { -- braises qui s'échappent des rochers calcinés, troncs, colonnes ; quelques-unes, de loin
		Texture = "Glow", Color = CS(rgb(255, 210, 90), rgb(255, 100, 40)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0.35 }, { 1, 0 } }), Transparency = nsk({ { 0, 0.1 }, { 0.8, 0.3 }, { 1, 1 } }), Lifetime = NR(1, 1.8),
		Rate = 3, Speed = NR(1.5, 3), SpreadAngle = Vector2.new(25, 25), Acceleration = Vector3.new(0.5, 1.5, 0), Locked = true,
	},
	CrackSmoke = { -- filets de fumée qui sortent des crevasses
		Texture = "Glow", Color = CS(rgb(150, 140, 138), rgb(100, 94, 96)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 0.6 }, { 1, 2.6 } }), Transparency = nsk({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }), Lifetime = NR(1.4, 2),
		Rate = 3, Speed = NR(2, 3.5), SpreadAngle = Vector2.new(12, 12), Drag = 0.4, Locked = true,
	},
	AshSwirl = { -- tourbillon de cendre : allumé avec la colonne (TrackGenerator), au sommet
		Texture = "Glow", Color = CS(rgb(200, 192, 184), rgb(140, 132, 128)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 1.2 }, { 1, 3.5 } }), Transparency = nsk({ { 0, 0.4 }, { 1, 1 } }), Lifetime = NR(0.8, 1.3), Rate = 26,
		Speed = NR(5, 8), SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, -4, 0), RotSpeed = NR(-300, 300),
		Rotation = NR(0, 360), Locked = true,
	},
	AshBurst = { -- effondrement de dune : nuage de cendre qui jaillit du trou (allumé avec la fosse)
		Texture = "Glow", Color = CS(rgb(190, 182, 174), rgb(120, 112, 110)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 1.5 }, { 1, 4 } }), Transparency = nsk({ { 0, 0.35 }, { 1, 1 } }), Lifetime = NR(0.8, 1.2), Rate = 18,
		Speed = NR(3, 6), SpreadAngle = Vector2.new(50, 50), Acceleration = Vector3.new(0, -3, 0), Drag = 1, Locked = true,
	},
	AshTrail = { -- traînée de poussière des pierres qui tombent
		Texture = "Glow", Color = CS(rgb(200, 190, 182), rgb(120, 112, 110)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 1.5 }, { 1, 3.5 } }), Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }), Lifetime = NR(0.5, 0.8), Rate = 20,
		Speed = NR(0.5, 2), SpreadAngle = Vector2.new(180, 180), Drag = 2,
	},
	-- Repères du désert de cendres.
	SpiritFlame = { -- lanternes du colosse et du pont, flamme bleue
		Texture = "Glow", Color = CS({ ColorSequenceKeypoint.new(0, rgb(230, 255, 255)), ColorSequenceKeypoint.new(0.5, rgb(90, 210, 255)), ColorSequenceKeypoint.new(1, rgb(40, 90, 220)) }),
		LightEmission = 1, LightInfluence = 0, Size = nsk({ { 0, 2 }, { 1, 0.2 } }), Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }),
		Lifetime = NR(0.6, 1), Rate = 16, Speed = NR(2.5, 5), SpreadAngle = Vector2.new(12, 12), Locked = true,
	},
	SpiritPulse = { -- yeux du crâne et du colosse : halo bleu qui bat
		Texture = "Glow", Color = CS(rgb(120, 230, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0.5 }, { 1, 4.5 } }), Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }), Lifetime = NR(1.4, 1.4), Rate = 0.8,
		Locked = true, Speed = NR(0, 0),
	},
	PhoenixSpark = { -- œufs et aigrette du phénix : étincelles dorées qui montent en spirale
		Texture = "Glint", Color = CS(rgb(255, 245, 170), rgb(255, 150, 50)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.3, 0.8 }, { 1, 0 } }), Transparency = NS(0.1), Lifetime = NR(1.2, 2), Rate = 5,
		Speed = NR(1.5, 3), SpreadAngle = Vector2.new(35, 35), Acceleration = Vector3.new(0, 2, 0), RotSpeed = NR(-120, 120),
		Rotation = NR(0, 90), Locked = true,
	},

	-- Hautes terres rocheuses (IMP-091). Ambiance : traînées de vent qui traversent la piste, aigrettes de fleurs
	-- d'altitude qui volent, éclats du cristal du vent (la magie de la zone), rayons de soleil pâles, et deux nappes de
	-- brume de montagne sur les côtés (ancres de RunVFX).
	WindStreak = {
		Texture = "Streak", Color = CS(rgb(255, 255, 255), rgb(215, 235, 245)), LightEmission = 0.3, LightInfluence = 0.7,
		Size = NS(1.4, 0.6), Squash = NS(-0.6), Transparency = nsk({ { 0, 1 }, { 0.25, 0.55 }, { 0.75, 0.6 }, { 1, 1 } }),
		Lifetime = NR(0.7, 1.1), Rate = 9, Speed = NR(26, 36), SpreadAngle = Vector2.new(4, 4), Direction = Enum.NormalId.Right,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
	},
	AlpineFluff = {
		Texture = "Glow", Color = CS(rgb(255, 255, 250), rgb(240, 236, 220)), LightEmission = 0.2, LightInfluence = 0.8,
		Size = NS(0.3, 0.2), Transparency = nsk({ { 0, 1 }, { 0.15, 0.2 }, { 0.85, 0.3 }, { 1, 1 } }), Lifetime = NR(4, 6),
		Rate = 10, Speed = NR(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Drag = 0.6, Acceleration = Vector3.new(3, 0.4, 0),
	},
	WindMote = { -- éclats du cristal du vent : ambiance, cristaux des cairns, arches et manches à air
		Texture = "Glint", Color = CS(rgb(230, 255, 255), rgb(120, 220, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.3, 0.6 }, { 1, 0 } }), Transparency = TWINKLE, Lifetime = NR(1.5, 2.5), Rate = 3,
		Speed = NR(1, 2.5), SpreadAngle = Vector2.new(180, 180), Drag = 0.5, Acceleration = Vector3.new(2, 0.8, 0),
		RotSpeed = NR(-120, 120), Rotation = NR(0, 90),
	},
	AlpineShaft = {
		Texture = "Glow", Color = CS(rgb(255, 248, 225)), LightEmission = 0.6, LightInfluence = 0,
		Size = NS(9, 12), Squash = NS(-2.2), Transparency = nsk({ { 0, 1 }, { 0.3, 0.88 }, { 0.7, 0.88 }, { 1, 1 } }),
		Lifetime = NR(5, 7), Rate = 0.5, Speed = NR(0, 0), Rotation = NR(-28, -18), ZOffset = -2,
	},
	MountainMist = { -- nappes de brume qui glissent au loin (ancres des côtés)
		Texture = "Glow", Color = CS(rgb(245, 248, 252), rgb(215, 222, 232)), LightEmission = 0.1, LightInfluence = 0.9,
		Size = nsk({ { 0, 6 }, { 1, 14 } }), Transparency = nsk({ { 0, 1 }, { 0.25, 0.6 }, { 0.75, 0.65 }, { 1, 1 } }),
		Lifetime = NR(5, 7), Rate = 2.5, Speed = NR(3, 5), SpreadAngle = Vector2.new(20, 20), Acceleration = Vector3.new(1.5, 0.3, 0),
		Direction = Enum.NormalId.Top, RotSpeed = NR(-20, 20), Rotation = NR(0, 360),
	},
	-- Obstacles vivants des hautes terres.
	CrystalGlint = { -- cristaux violets (bloc fendu, mesa, crevasse, géode) : éclats qui scintillent
		Texture = "Glint", Color = CS(rgb(245, 230, 255), rgb(180, 140, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.4, 0.9 }, { 1, 0 } }), Transparency = NS(0.1), Lifetime = NR(0.6, 1), Rate = 2.5,
		Speed = NR(0, 0.5), SpreadAngle = Vector2.new(180, 180), RotSpeed = NR(-90, 90), Rotation = NR(0, 90), Locked = true,
	},
	ChasmMist = { -- brume qui monte du vide, sous le pont rocheux
		Texture = "Glow", Color = CS(rgb(200, 205, 215), rgb(140, 140, 150)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 1.5 }, { 1, 4 } }), Transparency = nsk({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }), Lifetime = NR(1.5, 2.2),
		Rate = 2, Speed = NR(1.5, 2.5), SpreadAngle = Vector2.new(15, 15), Drag = 0.5, Locked = true,
	},
	GritPuff = { -- souffle de poussière qui sort des crevasses
		Texture = "Glow", Color = CS(rgb(196, 180, 160), rgb(140, 124, 108)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 0.6 }, { 1, 2.4 } }), Transparency = nsk({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }), Lifetime = NR(1, 1.6),
		Rate = 2.5, Speed = NR(1.5, 3), SpreadAngle = Vector2.new(20, 20), Acceleration = Vector3.new(1.5, 0, 0), Locked = true,
	},
	SlabBurst = { -- dalle qui s'effondre : nuage de poussière de pierre qui jaillit du trou (allumé avec la fosse)
		Texture = "Glow", Color = CS(rgb(210, 196, 176), rgb(140, 124, 108)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 1.5 }, { 1, 4 } }), Transparency = nsk({ { 0, 0.35 }, { 1, 1 } }), Lifetime = NR(0.8, 1.2), Rate = 18,
		Speed = NR(3, 6), SpreadAngle = Vector2.new(50, 50), Acceleration = Vector3.new(0, -3, 0), Drag = 1, Locked = true,
	},
	GustSwirl = { -- rafale de vent : traînées qui tournent dans la colonne (allumé avec le couloir de vent)
		Texture = "Streak", Color = CS(rgb(255, 255, 255), rgb(200, 230, 245)), LightEmission = 0.4, LightInfluence = 0.6,
		Size = NS(1.6, 0.6), Squash = NS(-0.5), Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }), Lifetime = NR(0.4, 0.7), Rate = 30,
		Speed = NR(10, 16), SpreadAngle = Vector2.new(90, 20), Acceleration = Vector3.new(0, 6, 0),
		Orientation = Enum.ParticleOrientation.VelocityParallel, Locked = true,
	},
	GritTrail = { -- traînée de poussière des pierres de l'éboulement
		Texture = "Glow", Color = CS(rgb(200, 186, 168), rgb(130, 118, 106)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 1.5 }, { 1, 3.5 } }), Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }), Lifetime = NR(0.5, 0.8), Rate = 20,
		Speed = NR(0.5, 2), SpreadAngle = Vector2.new(180, 180), Drag = 2,
	},
	RockRoll = { -- rocher roulant (émetteur nommé « RollDust » : TrackGenerator l'allume pendant qu'il roule)
		Texture = "Glow", Color = CS(rgb(196, 182, 164), rgb(128, 116, 104)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 1.5 }, { 1, 4 } }), Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }), Lifetime = NR(0.5, 0.9), Rate = 16,
		Speed = NR(1, 3), SpreadAngle = Vector2.new(70, 70), Drag = 2,
	},
	-- Repères des hautes terres.
	WindPulse = { -- cristaux du vent des repères, yeux du totem : halo cyan qui bat
		Texture = "Glow", Color = CS(rgb(160, 240, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0.5 }, { 1, 5 } }), Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }), Lifetime = NR(1.6, 1.6), Rate = 0.7,
		Locked = true, Speed = NR(0, 0),
	},
	CrystalPulse = { -- géode, yeux du bélier : halo violet qui bat
		Texture = "Glow", Color = CS(rgb(200, 160, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0.5 }, { 1, 4.5 } }), Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }), Lifetime = NR(1.4, 1.4), Rate = 0.8,
		Locked = true, Speed = NR(0, 0),
	},
	WindSwirl = { -- cristal du sanctuaire, moyeu du moulin : traînées de vent qui s'enroulent
		Texture = "Streak", Color = CS(rgb(240, 255, 255), rgb(140, 225, 255)), LightEmission = 0.8, LightInfluence = 0.2,
		Size = NS(1.2, 0.3), Squash = NS(-0.5), Transparency = nsk({ { 0, 0.2 }, { 1, 1 } }), Lifetime = NR(0.8, 1.2), Rate = 10,
		Speed = NR(4, 7), SpreadAngle = Vector2.new(180, 180), Drag = 1.5, Acceleration = Vector3.new(0, 2, 0),
		Orientation = Enum.ParticleOrientation.VelocityParallel, RotSpeed = NR(-200, 200), Locked = true,
	},
	PrayerConfetti = { -- petits carrés de couleur arrachés aux drapeaux de prière par le vent
		Texture = "Square", Color = CS({ ColorSequenceKeypoint.new(0, rgb(216, 80, 60)), ColorSequenceKeypoint.new(0.25, rgb(242, 198, 76)), ColorSequenceKeypoint.new(0.5, rgb(74, 138, 216)), ColorSequenceKeypoint.new(0.75, rgb(92, 184, 96)), ColorSequenceKeypoint.new(1, rgb(242, 238, 228)) }),
		LightEmission = 0.2, LightInfluence = 0.8, Size = NS(0.4, 0.3), Transparency = nsk({ { 0, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }),
		Lifetime = NR(3, 4.5), Rate = 4, Speed = NR(1, 3), SpreadAngle = Vector2.new(60, 60), Drag = 0.6,
		Acceleration = Vector3.new(3, -1, 0), RotSpeed = NR(-240, 240), Rotation = NR(0, 360), Locked = true,
	},
	SunGlint = { -- fenêtres et flèche du monastère, cristal solaire du bélier : éclats dorés qui montent
		Texture = "Glint", Color = CS(rgb(255, 245, 190), rgb(255, 190, 70)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.3, 0.8 }, { 1, 0 } }), Transparency = NS(0.1), Lifetime = NR(1.2, 2), Rate = 4,
		Speed = NR(1, 2.5), SpreadAngle = Vector2.new(35, 35), Acceleration = Vector3.new(0, 1.5, 0), RotSpeed = NR(-120, 120),
		Rotation = NR(0, 90), Locked = true,
	},

	-- Forêt montagneuse (IMP-117) : spores de cristal dans l'air, particules du ruisseau, éclats des cristaux.
	ForestSpore = {
		Texture = "Glow", Color = CS(rgb(170, 250, 255), rgb(60, 235, 190)), LightEmission = 0.9, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.3, 0.5 }, { 1, 0 } }), Transparency = TWINKLE, Lifetime = NR(3, 5), Rate = 14,
		Speed = NR(0.4, 1.4), SpreadAngle = Vector2.new(180, 180), Drag = 0.4, Acceleration = Vector3.new(0, 0.5, 0),
	},
	BrookMote = {
		Texture = "Glint", Color = CS(rgb(225, 255, 255), rgb(70, 230, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.3, 0.8 }, { 1, 0 } }), Transparency = TWINKLE, Lifetime = NR(1.5, 2.5), Rate = 4,
		Speed = NR(0.8, 2), SpreadAngle = Vector2.new(20, 20), Rotation = NR(0, 90),
	},
	SapGlint = {
		Texture = "Glint", Color = CS(rgb(235, 255, 255), rgb(60, 225, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.3, 0.9 }, { 1, 0 } }), Transparency = TWINKLE, Lifetime = NR(1, 1.8), Rate = 2,
		Speed = NR(0.8, 2), SpreadAngle = Vector2.new(180, 180), RotSpeed = NR(-90, 90), Rotation = NR(0, 90),
	},
	-- Forêt montagneuse en voxel (IMP-128). Ambiance : feuilles émeraude, éclats de cristal qui dérivent, rayons verts
	-- sous les arbres, et deux nappes de brume de vallée sur les côtés (ancres de RunVFX).
	EmeraldLeaf = {
		Texture = "Petals", Flipbook = true, Color = CS(rgb(86, 204, 114), rgb(44, 190, 160)), LightEmission = 0, LightInfluence = 1,
		Size = NS(1.3, 1), Transparency = nsk({ { 0, 1 }, { 0.1, 0 }, { 0.85, 0 }, { 1, 1 } }), Lifetime = NR(5, 7), Rate = 7,
		Speed = NR(1, 3), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(1.2, -2.5, 0), Drag = 0.8,
		RotSpeed = NR(-120, 120), Rotation = NR(0, 360),
	},
	CrystalDrift = { -- éclats de cristal cyan qui dérivent lentement : l'énergie de la forêt
		Texture = "Glint", Color = CS(rgb(225, 255, 255), rgb(40, 220, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.3, 0.6 }, { 1, 0 } }), Transparency = TWINKLE, Lifetime = NR(2, 3), Rate = 4,
		Speed = NR(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Drag = 0.5, Acceleration = Vector3.new(0, 0.8, 0),
		RotSpeed = NR(-120, 120), Rotation = NR(0, 90),
	},
	CanopyShaft = {
		Texture = "Glow", Color = CS(rgb(235, 255, 225)), LightEmission = 0.6, LightInfluence = 0,
		Size = NS(9, 12), Squash = NS(-2.2), Transparency = nsk({ { 0, 1 }, { 0.3, 0.88 }, { 0.7, 0.88 }, { 1, 1 } }),
		Lifetime = NR(5, 7), Rate = 0.5, Speed = NR(0, 0), Rotation = NR(-28, -18), ZOffset = -2,
	},
	ValleyMist = { -- nappes de brume qui montent des vallées au loin (ancres des côtés)
		Texture = "Glow", Color = CS(rgb(240, 255, 250), rgb(200, 236, 222)), LightEmission = 0.1, LightInfluence = 0.9,
		Size = nsk({ { 0, 6 }, { 1, 14 } }), Transparency = nsk({ { 0, 1 }, { 0.25, 0.62 }, { 0.75, 0.68 }, { 1, 1 } }),
		Lifetime = NR(5, 7), Rate = 2.5, Speed = NR(2, 4), SpreadAngle = Vector2.new(20, 20), Acceleration = Vector3.new(0.8, 0.4, 0),
		Direction = Enum.NormalId.Top, RotSpeed = NR(-20, 20), Rotation = NR(0, 360),
	},
	-- Obstacles et repères de la forêt montagneuse.
	CrystalHum = { -- grands cristaux (amas, arches, cœurs) : halo cyan qui bat
		Texture = "Glow", Color = CS(rgb(120, 235, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0.5 }, { 1, 5 } }), Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }), Lifetime = NR(1.5, 1.5), Rate = 0.7,
		Locked = true, Speed = NR(0, 0),
	},
	SapDrip = { -- gouttes de sève turquoise qui tombent des troncs et des lianes
		Texture = "Glow", Color = CS(rgb(150, 255, 225), rgb(20, 230, 180)), LightEmission = 1, LightInfluence = 0,
		Size = NS(0.35, 0.2), Transparency = nsk({ { 0, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }), Lifetime = NR(0.8, 1.2), Rate = 2,
		Speed = NR(0, 0.3), SpreadAngle = Vector2.new(10, 10), Acceleration = Vector3.new(0, -12, 0), Direction = Enum.NormalId.Bottom,
	},
	StreamSplash = { -- ruisseau et torrent : petites gerbes d'écume
		Texture = "Glow", Color = CS(rgb(240, 255, 255), rgb(120, 220, 240)), LightEmission = 0.2, LightInfluence = 0.8,
		Size = nsk({ { 0, 0.5 }, { 1, 0.2 } }), Transparency = nsk({ { 0, 0.2 }, { 1, 1 } }), Lifetime = NR(0.5, 0.8), Rate = 6,
		Speed = NR(3, 5), SpreadAngle = Vector2.new(35, 35), Acceleration = Vector3.new(0, -18, 0), Locked = true,
	},
	ShardBurst = { -- plaque de cristal qui cède : éclats qui jaillissent du trou (allumé avec la fosse)
		Texture = "Glint", Color = CS(rgb(235, 255, 255), rgb(82, 200, 230)), LightEmission = 0.8, LightInfluence = 0.2,
		Size = nsk({ { 0, 0.9 }, { 1, 0.2 } }), Transparency = nsk({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }), Lifetime = NR(0.7, 1), Rate = 20,
		Speed = NR(5, 9), SpreadAngle = Vector2.new(45, 45), Acceleration = Vector3.new(0, -20, 0), RotSpeed = NR(-300, 300),
		Rotation = NR(0, 360), Locked = true,
	},
	ShardTrail = { -- traînée scintillante des cristaux qui tombent
		Texture = "Glint", Color = CS(rgb(235, 255, 255), rgb(40, 220, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0.8 }, { 1, 0 } }), Transparency = NS(0.15), Lifetime = NR(0.4, 0.7), Rate = 16,
		Speed = NR(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Drag = 2, RotSpeed = NR(-120, 120), Rotation = NR(0, 90),
	},
	GeodeRoll = { -- géode roulante (émetteur nommé « RollDust » : TrackGenerator l'allume pendant qu'elle roule)
		Texture = "Glow", Color = CS(rgb(190, 214, 206), rgb(110, 200, 220)), LightEmission = 0.2, LightInfluence = 0.8,
		Size = nsk({ { 0, 1.5 }, { 1, 4 } }), Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }), Lifetime = NR(0.5, 0.9), Rate = 16,
		Speed = NR(1, 3), SpreadAngle = Vector2.new(70, 70), Drag = 2,
	},
	SpringSpray = { -- source qui jaillit : gerbe d'eau turquoise (allumée à l'éruption par TrackGenerator, avec le jet)
		Texture = "Glow", Color = CS(rgb(235, 255, 255), rgb(60, 200, 230)), LightEmission = 0.3, LightInfluence = 0.7,
		Size = nsk({ { 0, 1.2 }, { 1, 0.4 } }), Transparency = nsk({ { 0, 0.15 }, { 1, 1 } }), Lifetime = NR(0.8, 1.2), Rate = 30,
		Speed = NR(8, 13), SpreadAngle = Vector2.new(30, 30), Acceleration = Vector3.new(0, -25, 0), Locked = true,
	},
	FallMist = { -- pied des cascades : embruns qui montent
		Texture = "Glow", Color = CS(rgb(245, 255, 255), rgb(190, 235, 245)), LightEmission = 0.2, LightInfluence = 0.8,
		Size = nsk({ { 0, 2 }, { 1, 6 } }), Transparency = nsk({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }), Lifetime = NR(1.5, 2.5),
		Rate = 4, Speed = NR(1.5, 3), SpreadAngle = Vector2.new(40, 40), Drag = 0.5, Locked = true,
	},
	SporeRise = { -- cœurs de la forêt : spores turquoise qui montent en spirale
		Texture = "Glow", Color = CS(rgb(180, 255, 235), rgb(20, 230, 180)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.3, 0.5 }, { 1, 0 } }), Transparency = TWINKLE, Lifetime = NR(2.5, 4), Rate = 6,
		Speed = NR(1, 2), SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, 1.2, 0), RotSpeed = NR(-120, 120),
		Locked = true,
	},

	-- Montagnes enneigées (IMP-127) : neige emportée par le vent, voiles de tempête, boule de neige, givre vivant.
	SnowFall = {
		Texture = "Glow", Color = CS(rgb(255, 255, 255), rgb(226, 240, 255)), LightEmission = 0.3, LightInfluence = 0.5,
		Size = NS(0.55, 0.4), Transparency = nsk({ { 0, 1 }, { 0.15, 0.05 }, { 0.85, 0.15 }, { 1, 1 } }), Lifetime = NR(2, 3.2),
		Rate = 70, Speed = NR(6, 11), SpreadAngle = Vector2.new(25, 25), Acceleration = Vector3.new(7, -1.5, 0), Direction = Enum.NormalId.Bottom,
	},
	SnowStreak = {
		Texture = "Streak", Color = CS(rgb(255, 255, 255), rgb(220, 236, 250)), LightEmission = 0.3, LightInfluence = 0.6,
		Size = NS(1.6, 0.8), Squash = NS(-0.6), Transparency = nsk({ { 0, 1 }, { 0.25, 0.45 }, { 0.75, 0.5 }, { 1, 1 } }),
		Lifetime = NR(0.7, 1.1), Rate = 18, Speed = NR(34, 46), SpreadAngle = Vector2.new(6, 6), Direction = Enum.NormalId.Right,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
	},
	SnowVeil = { -- voiles de neige très légers, au-dessus des voies
		Texture = "Glow", Color = CS(rgb(244, 249, 255)), LightEmission = 0.2, LightInfluence = 0.8,
		Size = NS(12, 18), Squash = NS(0.8), Transparency = nsk({ { 0, 1 }, { 0.3, 0.86 }, { 0.7, 0.86 }, { 1, 1 } }),
		Lifetime = NR(3, 4), Rate = 2, Speed = NR(10, 16), SpreadAngle = Vector2.new(5, 5), Direction = Enum.NormalId.Right,
	},
	SnowRoll = { -- émetteur nommé « RollDust » : TrackGenerator l'allume pendant que la boule roule
		Texture = "Glow", Color = CS(rgb(255, 255, 255), rgb(206, 224, 244)), LightEmission = 0.1, LightInfluence = 0.9,
		Size = nsk({ { 0, 1.5 }, { 1, 4 } }), Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }), Lifetime = NR(0.5, 0.9), Rate = 16,
		Speed = NR(1, 3), SpreadAngle = Vector2.new(70, 70), Drag = 2,
	},
	FrostGlint = {
		Texture = "Glint", Color = CS(rgb(240, 252, 255), rgb(140, 228, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.3, 0.9 }, { 1, 0 } }), Transparency = TWINKLE, Lifetime = NR(1, 1.8), Rate = 2,
		Speed = NR(0.8, 2), SpreadAngle = Vector2.new(180, 180), RotSpeed = NR(-90, 90), Rotation = NR(0, 90),
	},
	-- Montagnes enneigées en voxel (IMP-142) : éclats d'aurore dans la tempête, panaches de neige soufflés des crêtes
	-- (ancres des côtés), neige qui glisse des branches, vapeur froide des bassins gelés, gerbe du blizzard.
	AuroraMote = { -- éclats violets et cyan qui dérivent : l'aurore derrière la tempête
		Texture = "Glint", Color = CS(rgb(230, 200, 255), rgb(140, 228, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.3, 0.55 }, { 1, 0 } }), Transparency = TWINKLE, Lifetime = NR(2, 3), Rate = 3,
		Speed = NR(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Drag = 0.5, Acceleration = Vector3.new(0, 0.6, 0),
		RotSpeed = NR(-120, 120), Rotation = NR(0, 90),
	},
	Spindrift = { -- panaches de neige arrachés aux crêtes lointaines (ancres des côtés)
		Texture = "Glow", Color = CS(rgb(255, 255, 255), rgb(226, 238, 252)), LightEmission = 0.2, LightInfluence = 0.8,
		Size = nsk({ { 0, 4 }, { 1, 12 } }), Transparency = nsk({ { 0, 1 }, { 0.2, 0.55 }, { 0.7, 0.7 }, { 1, 1 } }),
		Lifetime = NR(2.5, 3.5), Rate = 3, Speed = NR(10, 16), SpreadAngle = Vector2.new(15, 25), Acceleration = Vector3.new(4, 1.5, 0),
		Direction = Enum.NormalId.Top, RotSpeed = NR(-30, 30), Rotation = NR(0, 360),
	},
	SnowSift = { -- neige qui glisse des branches et des corniches, par petits paquets
		Texture = "Glow", Color = CS(rgb(255, 255, 255), rgb(230, 240, 252)), LightEmission = 0.3, LightInfluence = 0.7,
		Size = nsk({ { 0, 0.4 }, { 1, 1.4 } }), Transparency = nsk({ { 0, 0.2 }, { 0.7, 0.4 }, { 1, 1 } }), Lifetime = NR(1, 1.6),
		Rate = 2, Speed = NR(0, 0.5), SpreadAngle = Vector2.new(30, 30), Acceleration = Vector3.new(1.5, -9, 0), Drag = 0.6,
		Direction = Enum.NormalId.Bottom,
	},
	ColdVapor = { -- vapeur froide qui rampe sur la glace des bassins
		Texture = "Glow", Color = CS(rgb(244, 252, 255), rgb(200, 232, 250)), LightEmission = 0.2, LightInfluence = 0.8,
		Size = nsk({ { 0, 2 }, { 1, 6 } }), Transparency = nsk({ { 0, 1 }, { 0.3, 0.7 }, { 1, 1 } }), Lifetime = NR(2.5, 4),
		Rate = 2, Speed = NR(0.5, 1.5), SpreadAngle = Vector2.new(80, 10), Acceleration = Vector3.new(0.6, 0.2, 0), Locked = true,
		RotSpeed = NR(-20, 20), Rotation = NR(0, 360),
	},
	AuroraPulse = { -- cristaux d'aurore (repères, plantes étranges) : halo violet qui bat
		Texture = "Glow", Color = CS(rgb(210, 160, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0.5 }, { 1, 5 } }), Transparency = nsk({ { 0, 0.35 }, { 1, 1 } }), Lifetime = NR(1.8, 1.8), Rate = 0.6,
		Locked = true, Speed = NR(0, 0),
	},
	BlizzardJet = { -- bouche de blizzard : neige qui jaillit en tourbillon (allumée à l'éruption par TrackGenerator, avec le jet)
		Texture = "Glow", Color = CS(rgb(255, 255, 255), rgb(190, 226, 250)), LightEmission = 0.3, LightInfluence = 0.7,
		Size = nsk({ { 0, 1 }, { 1, 2.6 } }), Transparency = nsk({ { 0, 0.15 }, { 0.7, 0.4 }, { 1, 1 } }), Lifetime = NR(0.7, 1.1),
		Rate = 34, Speed = NR(9, 14), SpreadAngle = Vector2.new(25, 25), Acceleration = Vector3.new(3, -6, 0), Drag = 1,
		RotSpeed = NR(-200, 200), Rotation = NR(0, 360), Locked = true,
	},

	-- Royaume de glace (IMP-131) : le temps est arrêté, les flocons restent en l'air.
	StillSnow = {
		Texture = "Glow", Color = CS(rgb(255, 255, 255), rgb(200, 232, 255)), LightEmission = 0.5, LightInfluence = 0.4,
		Size = NS(0.5, 0.5), Transparency = nsk({ { 0, 1 }, { 0.15, 0.05 }, { 0.85, 0.05 }, { 1, 1 } }), Lifetime = NR(3, 4),
		Rate = 45, Speed = NR(0, 0.05), SpreadAngle = Vector2.new(180, 180),
	},
	TimeMote = {
		Texture = "Glint", Color = CS(rgb(230, 210, 255), rgb(160, 80, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.3, 0.9 }, { 0.7, 0.9 }, { 1, 0 } }), Transparency = NS(0.15), Lifetime = NR(2, 3), Rate = 5,
		Speed = NR(0, 0.05), SpreadAngle = Vector2.new(180, 180), Rotation = NR(0, 90),
	},
	IceShaft = { -- voiles de lumière froide, presque immobiles
		Texture = "Glow", Color = CS(rgb(190, 228, 255), rgb(206, 190, 255)), LightEmission = 0.5, LightInfluence = 0.3,
		Size = NS(12, 16), Squash = NS(-1), Transparency = nsk({ { 0, 1 }, { 0.3, 0.9 }, { 0.7, 0.9 }, { 1, 1 } }),
		Lifetime = NR(4, 5), Rate = 1.5, Speed = NR(0, 0.5), SpreadAngle = Vector2.new(5, 5),
	},
	TimeGlint = {
		Texture = "Glint", Color = CS(rgb(240, 226, 255), rgb(160, 80, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.3, 1.2 }, { 1, 0 } }), Transparency = TWINKLE, Lifetime = NR(1.2, 2), Rate = 2,
		Speed = NR(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), RotSpeed = NR(-60, 60), Rotation = NR(0, 90),
	},
	-- Royaume de glace en voxel (IMP-143) : grands flocons arrêtés, ondes du temps sur les horloges et les sabliers,
	-- sable suspendu, éclats d'or des ornements, faille et dalles qui cèdent, traînée de la sphère-horloge.
	FrozenFlake = { -- grands flocons cristallins arrêtés en l'air, qui tournent à peine
		Texture = "Glint", Color = CS(rgb(255, 255, 255), rgb(190, 232, 255)), LightEmission = 0.6, LightInfluence = 0.3,
		Size = nsk({ { 0, 0 }, { 0.2, 0.7 }, { 0.8, 0.7 }, { 1, 0 } }), Transparency = NS(0.2), Lifetime = NR(4, 6), Rate = 4,
		Speed = NR(0, 0.1), SpreadAngle = Vector2.new(180, 180), RotSpeed = NR(-10, 10), Rotation = NR(0, 90),
	},
	TimeRipple = { -- onde violette qui s'élargit lentement depuis la magie du temps (repères)
		Texture = "Glow", Color = CS(rgb(200, 150, 255), rgb(150, 210, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 1 }, { 1, 9 } }), Transparency = nsk({ { 0, 0.4 }, { 1, 1 } }), Lifetime = NR(2.6, 2.6), Rate = 0.4,
		Locked = true, Speed = NR(0, 0),
	},
	SuspendedSand = { -- grains d'or et de violet qui tombent au ralenti, puis s'arrêtent
		Texture = "Square", Color = CS(rgb(255, 220, 120), rgb(190, 140, 255)), LightEmission = 0.8, LightInfluence = 0.2,
		Size = NS(0.25, 0.25), Transparency = nsk({ { 0, 1 }, { 0.1, 0.1 }, { 0.9, 0.1 }, { 1, 1 } }), Lifetime = NR(3, 4), Rate = 8,
		Speed = NR(0.6, 1), SpreadAngle = Vector2.new(25, 25), Drag = 1.2, Direction = Enum.NormalId.Bottom, Rotation = NR(0, 90),
	},
	RoyalSparkle = { -- éclats d'or sur les ornements du palais
		Texture = "Glint", Color = CS(rgb(255, 244, 200), rgb(255, 204, 90)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.3, 0.8 }, { 1, 0 } }), Transparency = TWINKLE, Lifetime = NR(0.8, 1.4), Rate = 1.5,
		Speed = NR(0, 0.3), SpreadAngle = Vector2.new(180, 180), RotSpeed = NR(-90, 90), Rotation = NR(0, 90),
	},
	RiftBurst = { -- faille du temps : éclats violets et cyan projetés (allumée à l'éruption par TrackGenerator, avec le jet)
		Texture = "Square", Color = CS(rgb(220, 180, 255), rgb(120, 220, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0.6 }, { 1, 0 } }), Transparency = NS(0.1), Lifetime = NR(0.5, 0.9), Rate = 40,
		Speed = NR(10, 16), SpreadAngle = Vector2.new(30, 30), Acceleration = Vector3.new(0, -10, 0), Drag = 1,
		RotSpeed = NR(-300, 300), Rotation = NR(0, 360), Locked = true,
	},
	TileShatter = { -- dalles du temps qui cèdent : fragments pâles qui tombent dans le vide (allumée avec le jet)
		Texture = "Square", Color = CS(rgb(236, 230, 255), rgb(170, 120, 240)), LightEmission = 0.4, LightInfluence = 0.6,
		Size = nsk({ { 0, 0.7 }, { 1, 0.3 } }), Transparency = nsk({ { 0, 0.1 }, { 0.8, 0.3 }, { 1, 1 } }), Lifetime = NR(0.6, 1),
		Rate = 30, Speed = NR(3, 6), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, -24, 0),
		RotSpeed = NR(-300, 300), Rotation = NR(0, 360), Locked = true,
	},
	TimeTrail = { -- émetteur nommé « RollDust » : traînée violette de la sphère-horloge qui roule
		Texture = "Glint", Color = CS(rgb(230, 210, 255), rgb(150, 90, 255)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0.9 }, { 1, 0 } }), Transparency = NS(0.15), Lifetime = NR(0.6, 1), Rate = 18,
		Speed = NR(0, 0.5), SpreadAngle = Vector2.new(180, 180), RotSpeed = NR(-90, 90), Rotation = NR(0, 90),
	},

	-- Ruines dégelées (IMP-132) : poussière dorée au soleil, graines portées par le vent. Rien de magique.
	RuinDust = {
		Texture = "Glow", Color = CS(rgb(255, 240, 206), rgb(236, 208, 156)), LightEmission = 0.3, LightInfluence = 0.6,
		Size = NS(0.35, 0.2), Transparency = nsk({ { 0, 1 }, { 0.2, 0.35 }, { 0.8, 0.4 }, { 1, 1 } }), Lifetime = NR(3, 4.5),
		Rate = 22, Speed = NR(0.5, 2), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0.6, 0.15, 0),
	},
	RuinSeed = {
		Texture = "Glow", Color = CS(rgb(250, 252, 236), rgb(206, 222, 160)), LightEmission = 0.1, LightInfluence = 0.9,
		Size = NS(0.5, 0.35), Transparency = nsk({ { 0, 1 }, { 0.2, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }), Lifetime = NR(3, 4),
		Rate = 4, Speed = NR(3, 6), SpreadAngle = Vector2.new(25, 25), Acceleration = Vector3.new(0, -0.4, 0), Direction = Enum.NormalId.Right,
	},
	RuinRoll = { -- émetteur nommé « RollDust » : TrackGenerator l'allume pendant que la sphère roule
		Texture = "Glow", Color = CS(rgb(226, 204, 166), rgb(170, 142, 106)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 1.5 }, { 1, 4 } }), Transparency = nsk({ { 0, 0.35 }, { 1, 1 } }), Lifetime = NR(0.5, 0.9), Rate = 16,
		Speed = NR(1, 3), SpreadAngle = Vector2.new(70, 70), Drag = 2,
	},

	-- Ruines dégelées en voxel (IMP-154) : papillons, rafales de poussière, graviers et poussière des parties brisées,
	-- eau de fonte (gouttes, ronds, chute de l'aqueduc), reflets du soleil sur le bronze. Rien de magique ni de lumineux.
	RuinButterfly = { -- petits papillons pâles qui volettent au soleil
		Texture = "Petals", Flipbook = true, Color = CS(rgb(255, 250, 230), rgb(250, 214, 110)), LightEmission = 0, LightInfluence = 1,
		Size = NS(0.6, 0.4), Transparency = nsk({ { 0, 1 }, { 0.1, 0 }, { 0.9, 0 }, { 1, 1 } }), Lifetime = NR(4, 6), Rate = 3,
		Speed = NR(1, 2.5), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0.5, 0.6, 0), Drag = 0.6,
		RotSpeed = NR(-400, 400), Rotation = NR(0, 360),
	},
	RuinGust = { -- rafales de poussière ocre qui balaient les ruines au loin (ancres des côtés)
		Texture = "Glow", Color = CS(rgb(236, 214, 172), rgb(204, 176, 132)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 4 }, { 1, 11 } }), Transparency = nsk({ { 0, 1 }, { 0.25, 0.7 }, { 0.75, 0.75 }, { 1, 1 } }),
		Lifetime = NR(4, 6), Rate = 2.5, Speed = NR(4, 6), SpreadAngle = Vector2.new(20, 15), Acceleration = Vector3.new(2, 0.2, 0),
		RotSpeed = NR(-20, 20), Rotation = NR(0, 360),
	},
	PebbleFall = { -- graviers qui se détachent d'une pierre brisée
		Texture = "Square", Color = CS(rgb(214, 204, 182), rgb(150, 138, 116)), LightEmission = 0, LightInfluence = 1,
		Size = NS(0.35, 0.2), Transparency = NS(0), Lifetime = NR(1.2, 1.8), Rate = 1.5, Speed = NR(0.5, 1.5),
		SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -30, 0), RotSpeed = NR(-200, 200), Rotation = NR(0, 360),
	},
	CrumbleDust = { -- bouffées de poussière de pierre qui s'échappent lentement
		Texture = "Glow", Color = CS(rgb(232, 220, 196), rgb(196, 180, 150)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 2 }, { 1, 6 } }), Transparency = nsk({ { 0, 1 }, { 0.2, 0.65 }, { 1, 1 } }), Lifetime = NR(2.5, 3.5),
		Rate = 0.8, Speed = NR(0.5, 1.5), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0.6, 0.3, 0),
		RotSpeed = NR(-20, 20), Rotation = NR(0, 360),
	},
	MeltDrip = { -- gouttes d'eau de fonte
		Texture = "Glow", Color = CS(rgb(236, 250, 248), rgb(184, 222, 214)), LightEmission = 0.3, LightInfluence = 0.6,
		Size = NS(0.25, 0.15), Transparency = NS(0.2), Lifetime = NR(0.8, 1.2), Rate = 3, Speed = NR(0, 0.5),
		Acceleration = Vector3.new(0, -24, 0), Direction = Enum.NormalId.Bottom,
	},
	AqueductFall = { -- l'eau qui s'échappe du canal brisé de l'aqueduc et tombe dans le bassin
		Texture = "Glow", Color = CS(rgb(240, 252, 250), rgb(150, 200, 192)), LightEmission = 0.2, LightInfluence = 0.8,
		Size = nsk({ { 0, 1.2 }, { 1, 2.2 } }), Transparency = nsk({ { 0, 0.3 }, { 0.85, 0.4 }, { 1, 1 } }), Lifetime = NR(1.6, 1.9),
		Rate = 40, Speed = NR(2, 3), SpreadAngle = Vector2.new(6, 6), Acceleration = Vector3.new(0, -30, 0), Direction = Enum.NormalId.Bottom,
	},
	AqueductSplash = { -- écume au pied de la chute
		Texture = "Glow", Color = CS(rgb(255, 255, 255), rgb(200, 230, 224)), LightEmission = 0.2, LightInfluence = 0.8,
		Size = nsk({ { 0, 1 }, { 1, 3 } }), Transparency = nsk({ { 0, 0.4 }, { 1, 1 } }), Lifetime = NR(0.6, 1), Rate = 10,
		Speed = NR(3, 6), SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -15, 0),
	},
	MeltRipple = { -- ronds qui s'élargissent sur l'eau de fonte
		Texture = "Disc", Color = CS(rgb(236, 250, 246)), LightEmission = 0.2, LightInfluence = 0.8,
		Size = nsk({ { 0, 0.5 }, { 1, 4 } }), Transparency = nsk({ { 0, 0.5 }, { 1, 1 } }), Lifetime = NR(1.4, 1.8), Rate = 1.2,
		Speed = NR(0.01, 0.01), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Direction = Enum.NormalId.Top,
	},
	BronzeGlint = { -- reflet du soleil sur le bronze vert-de-gris des coupoles et des mécanismes
		Texture = "Glint", Color = CS(rgb(255, 250, 230), rgb(255, 226, 160)), LightEmission = 0.6, LightInfluence = 0.4,
		Size = nsk({ { 0, 0 }, { 0.4, 1.2 }, { 1, 0 } }), Transparency = NS(0.2), Lifetime = NR(0.6, 1), Rate = 0.8,
		Speed = NR(0, 0.2), SpreadAngle = Vector2.new(180, 180), RotSpeed = NR(-60, 60), Rotation = NR(0, 90),
	},
	KeystoneDust = { -- traînée de poussière du chapiteau qui tombe
		Texture = "Glow", Color = CS(rgb(232, 220, 196), rgb(200, 184, 152)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 1 }, { 1, 3 } }), Transparency = nsk({ { 0, 0.4 }, { 1, 1 } }), Lifetime = NR(0.5, 0.8), Rate = 18,
		Speed = NR(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Drag = 2,
	},
	PavingCollapse = { -- pavés qui cèdent : fragments de pierre qui tombent dans le vide (allumé avec le jet)
		Texture = "Square", Color = CS(rgb(226, 214, 190), rgb(158, 132, 100)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 0.7 }, { 1, 0.3 } }), Transparency = nsk({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }), Lifetime = NR(0.6, 1),
		Rate = 30, Speed = NR(3, 6), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, -24, 0),
		RotSpeed = NR(-300, 300), Rotation = NR(0, 360), Locked = true,
	},
	StoneBurst = { -- le pilier sort du sol : éclats de pierre et d'ocre projetés (allumé avec le jet)
		Texture = "Square", Color = CS(rgb(228, 220, 200), rgb(208, 145, 60)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 0.6 }, { 1, 0.2 } }), Transparency = NS(0), Lifetime = NR(0.5, 0.9), Rate = 35,
		Speed = NR(8, 14), SpreadAngle = Vector2.new(35, 35), Acceleration = Vector3.new(0, -30, 0), Drag = 1,
		RotSpeed = NR(-300, 300), Rotation = NR(0, 360), Locked = true,
	},

	-- Jungle antique (IMP-134) : feuilles et pétales tropicaux qui tombent, gouttes au soleil. Rien de magique.
	JungleLeaf = {
		Texture = "Petals", Flipbook = true, Color = CS(rgb(126, 208, 74), rgb(46, 158, 62)), LightEmission = 0, LightInfluence = 1,
		Size = NS(1.4, 1.1), Transparency = nsk({ { 0, 1 }, { 0.1, 0 }, { 0.85, 0 }, { 1, 1 } }), Lifetime = NR(5, 7), Rate = 8,
		Speed = NR(1, 3), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(1, -2.5, 0), Drag = 0.8,
		RotSpeed = NR(-120, 120), Rotation = NR(0, 360),
	},
	JunglePetal = {
		Texture = "Petals", Flipbook = true, Color = CS(rgb(245, 138, 36), rgb(226, 58, 52)), LightEmission = 0, LightInfluence = 1,
		Size = NS(1, 0.8), Transparency = nsk({ { 0, 1 }, { 0.1, 0 }, { 0.85, 0 }, { 1, 1 } }), Lifetime = NR(5, 7), Rate = 4,
		Speed = NR(1, 3), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(1.2, -2.2, 0), Drag = 0.8,
		RotSpeed = NR(-120, 120), Rotation = NR(0, 360),
	},
	JungleDrop = {
		Texture = "Glow", Color = CS(rgb(240, 255, 246), rgb(190, 232, 214)), LightEmission = 0.4, LightInfluence = 0.5,
		Size = NS(0.28, 0.2), Transparency = NS(0.25), Lifetime = NR(1, 1.6), Rate = 14, Speed = NR(8, 12), SpreadAngle = Vector2.new(4, 4),
		Acceleration = Vector3.new(0, -20, 0), Direction = Enum.NormalId.Bottom,
	},
	-- Jungle antique en voxel (IMP-156) : papillons bleus, feuilles qui tombent des cimes, pollen de la fleur géante,
	-- bulles de boue, reflets sur le jade ; feuilles et spores projetées par les pièges. Rien de magique ni de lumineux.
	JungleButterfly = { -- grands papillons bleus et orange
		Texture = "Petals", Flipbook = true, Color = CS(rgb(70, 150, 240), rgb(250, 150, 50)), LightEmission = 0, LightInfluence = 1,
		Size = NS(0.9, 0.6), Transparency = nsk({ { 0, 1 }, { 0.1, 0 }, { 0.9, 0 }, { 1, 1 } }), Lifetime = NR(4, 6), Rate = 2,
		Speed = NR(1, 2.5), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0.4, 0.5, 0), Drag = 0.6,
		RotSpeed = NR(-400, 400), Rotation = NR(0, 360),
	},
	LeafDrop = { -- quelques feuilles qui se détachent d'une cime
		Texture = "Petals", Flipbook = true, Color = CS(rgb(126, 208, 74), rgb(46, 158, 62)), LightEmission = 0, LightInfluence = 1,
		Size = NS(1, 0.8), Transparency = nsk({ { 0, 1 }, { 0.1, 0 }, { 0.85, 0 }, { 1, 1 } }), Lifetime = NR(4, 6), Rate = 1,
		Speed = NR(0.5, 1.5), SpreadAngle = Vector2.new(80, 80), Acceleration = Vector3.new(0.8, -2, 0), Drag = 0.8,
		RotSpeed = NR(-150, 150), Rotation = NR(0, 360),
	},
	PollenDrift = { -- pollen doré qui monte lentement du cœur de la fleur géante
		Texture = "Glow", Color = CS(rgb(255, 230, 110), rgb(250, 190, 60)), LightEmission = 0.1, LightInfluence = 0.9,
		Size = NS(0.35, 0.2), Transparency = nsk({ { 0, 1 }, { 0.2, 0.2 }, { 0.8, 0.3 }, { 1, 1 } }), Lifetime = NR(3, 5), Rate = 6,
		Speed = NR(0.5, 1.5), SpreadAngle = Vector2.new(50, 50), Acceleration = Vector3.new(0.5, 0.8, 0), Drag = 0.5, Direction = Enum.NormalId.Top,
	},
	MudBubble = { -- bulles qui crèvent à la surface de la boue et de la mare
		Texture = "Disc", Color = CS(rgb(150, 122, 90), rgb(110, 140, 110)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 0.2 }, { 0.8, 1 }, { 1, 1.3 } }), Transparency = nsk({ { 0, 0.3 }, { 0.8, 0.4 }, { 1, 1 } }), Lifetime = NR(0.8, 1.2),
		Rate = 1.5, Speed = NR(0.01, 0.01), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Direction = Enum.NormalId.Top,
	},
	JadeGlint = { -- reflet du soleil sur le jade et l'or des statues
		Texture = "Glint", Color = CS(rgb(230, 255, 240), rgb(170, 240, 210)), LightEmission = 0.6, LightInfluence = 0.4,
		Size = nsk({ { 0, 0 }, { 0.4, 1.1 }, { 1, 0 } }), Transparency = NS(0.2), Lifetime = NR(0.6, 1), Rate = 0.8,
		Speed = NR(0, 0.2), SpreadAngle = Vector2.new(180, 180), RotSpeed = NR(-60, 60), Rotation = NR(0, 90),
	},
	LeafScatter = { -- la fosse s'ouvre : les feuilles qui la cachaient s'envolent (allumé avec le jet)
		Texture = "Petals", Flipbook = true, Color = CS(rgb(126, 208, 74), rgb(252, 208, 56)), LightEmission = 0, LightInfluence = 1,
		Size = NS(1, 0.6), Transparency = nsk({ { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }), Lifetime = NR(0.8, 1.2), Rate = 30,
		Speed = NR(4, 8), SpreadAngle = Vector2.new(50, 50), Acceleration = Vector3.new(0, -8, 0), Drag = 1.5, Direction = Enum.NormalId.Top,
		RotSpeed = NR(-300, 300), Rotation = NR(0, 360),
	},
	SporeBurst = { -- la plante carnivore jaillit : bouffée de spores et de débris verts (allumé avec le jet)
		Texture = "Glow", Color = CS(rgb(220, 240, 120), rgb(120, 190, 70)), LightEmission = 0, LightInfluence = 1,
		Size = nsk({ { 0, 0.6 }, { 1, 2.4 } }), Transparency = nsk({ { 0, 0.3 }, { 1, 1 } }), Lifetime = NR(0.6, 1), Rate = 25,
		Speed = NR(5, 9), SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -6, 0), Drag = 2, Direction = Enum.NormalId.Top,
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
	-- Traînées cosmétiques (IMP-207) : derrière les pieds, basses et brèves.
	TrailLeaf = {
		Texture = "Petals", Flipbook = true, Color = CS(rgb(150, 235, 80), rgb(70, 165, 60)), LightEmission = 0, LightInfluence = 1,
		Size = NS(1.3, 0.8), Transparency = nsk({ { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }), Lifetime = NR(0.5, 0.8), Rate = 26,
		Speed = NR(3, 6), SpreadAngle = Vector2.new(50, 50), Acceleration = Vector3.new(0, -7, 0), Drag = 2, RotSpeed = NR(-220, 220), Rotation = NR(0, 360),
	},
	TrailEmber = {
		Texture = "Square", Color = CS(rgb(255, 240, 150), rgb(255, 90, 20)), LightEmission = 1, LightInfluence = 0,
		Size = NS(0.5, 0), Transparency = nsk({ { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }), Lifetime = NR(0.4, 0.7), Rate = 32,
		Speed = NR(3, 7), SpreadAngle = Vector2.new(45, 45), Acceleration = Vector3.new(0, 4, 0), Drag = 2, RotSpeed = NR(-200, 200), Rotation = NR(0, 360),
	},
	TrailFrost = {
		Texture = "Glint", Color = CS(rgb(255, 255, 255), rgb(130, 215, 255)), LightEmission = 0.8, LightInfluence = 0.2,
		Size = nsk({ { 0, 0 }, { 0.25, 1.1 }, { 1, 0 } }), Transparency = NS(0, 0.4), Lifetime = NR(0.4, 0.7), Rate = 18,
		Speed = NR(1, 4), SpreadAngle = Vector2.new(70, 70), Drag = 2, RotSpeed = NR(-120, 120), Rotation = NR(0, 90),
	},
	TrailSnow = {
		Texture = "Glow", Color = CS(rgb(245, 252, 255), rgb(170, 220, 255)), LightEmission = 0.2, LightInfluence = 0.8,
		Size = nsk({ { 0, 0.5 }, { 1, 1.7 } }), Transparency = nsk({ { 0, 0.45 }, { 1, 1 } }), Lifetime = NR(0.35, 0.55), Rate = 16,
		Speed = NR(1, 3), SpreadAngle = Vector2.new(70, 30), Drag = 3,
	},
	TrailStar = {
		Texture = "Glint", Color = CS(rgb(255, 255, 255), rgb(255, 245, 170)), LightEmission = 1, LightInfluence = 0,
		Size = nsk({ { 0, 0 }, { 0.3, 1.2 }, { 1, 0 } }), Transparency = NS(0, 0.3), Lifetime = NR(0.4, 0.7), Rate = 16,
		Speed = NR(2, 5), SpreadAngle = Vector2.new(60, 60), Drag = 2, RotSpeed = NR(-150, 150), Rotation = NR(0, 90),
	},
} :: { [string]: Preset }

-- Couleurs des effets du coureur selon le biome (IMP-045) ; les autres biomes gardent celles des recettes.
VfxPresets.RunnerTint = {
	Desert = {
		Dust = CS(rgb(240, 208, 145), rgb(205, 168, 105)),
		SlideTrail = CS(rgb(240, 210, 150), rgb(205, 165, 105)),
		HitDebris = CS(rgb(225, 182, 112), rgb(170, 125, 75)),
	},
	Volcano = { -- cendre grise et éclats de basalte (IMP-066)
		Dust = CS(rgb(150, 140, 140), rgb(95, 88, 92)),
		SlideTrail = CS(rgb(140, 130, 130), rgb(90, 82, 86)),
		HitDebris = CS(rgb(90, 80, 90), rgb(255, 110, 30)),
	},
	AshDesert = { -- cendre pâle et éclats de charbon (IMP-077)
		Dust = CS(rgb(205, 198, 190), rgb(150, 142, 136)),
		SlideTrail = CS(rgb(200, 192, 184), rgb(140, 132, 128)),
		HitDebris = CS(rgb(60, 56, 58), rgb(190, 182, 174)),
	},
	MountainForest = { -- terre claire et éclats de cristal (IMP-117)
		Dust = CS(rgb(206, 226, 212), rgb(140, 176, 154)),
		SlideTrail = CS(rgb(196, 220, 206), rgb(130, 168, 146)),
		HitDebris = CS(rgb(122, 90, 70), rgb(82, 200, 230)),
	},
	SnowMountains = { -- neige et éclats de roche (IMP-127)
		Dust = CS(rgb(255, 255, 255), rgb(206, 224, 244)),
		SlideTrail = CS(rgb(250, 253, 255), rgb(198, 218, 240)),
		HitDebris = CS(rgb(242, 248, 255), rgb(102, 118, 140)),
	},
	IceKingdom = { -- givre et éclats de glace (IMP-131)
		Dust = CS(rgb(240, 250, 255), rgb(168, 212, 244)),
		SlideTrail = CS(rgb(230, 246, 255), rgb(150, 204, 244)),
		HitDebris = CS(rgb(244, 250, 255), rgb(62, 142, 210)),
	},
	ThawedRuins = { -- poussière de pierre et éclats ocre (IMP-132)
		Dust = CS(rgb(222, 202, 166), rgb(168, 142, 108)),
		SlideTrail = CS(rgb(216, 196, 160), rgb(158, 132, 100)),
		HitDebris = CS(rgb(200, 190, 168), rgb(208, 145, 60)),
	},
	AncientJungle = { -- terre humide et éclats de feuilles (IMP-134)
		Dust = CS(rgb(170, 182, 128), rgb(112, 118, 80)),
		SlideTrail = CS(rgb(160, 172, 118), rgb(104, 110, 74)),
		HitDebris = CS(rgb(126, 208, 74), rgb(148, 138, 120)),
	},
	Highlands = { -- poussière de pierre beige et éclats gris veinés d'ocre (IMP-091)
		Dust = CS(rgb(214, 200, 180), rgb(160, 142, 122)),
		SlideTrail = CS(rgb(206, 192, 172), rgb(150, 134, 116)),
		HitDebris = CS(rgb(124, 117, 112), rgb(196, 124, 72)),
	},
} :: { [string]: { [string]: ColorSequence } }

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

-- Pièces d'un prop voxel (VoxelModel) où poser un émetteur, sans ajouter de pièce ni rien de plus à courber.
-- `glow` : parmi les blocs lumineux (sous-modèle Glow) ou parmi les blocs ordinaires.
function VfxPresets.propParts(model: Model, glow: boolean): { BasePart }
	local list = {}
	local holder = if glow then model:FindFirstChild("Glow") else model
	if holder then
		for _, child in holder:GetChildren() do
			if child:IsA("BasePart") then
				table.insert(list, child)
			end
		end
	end
	return list
end

function VfxPresets.largest(list: { BasePart }): BasePart?
	local best, volume = nil, -1
	for _, part in list do
		local v = part.Size.X * part.Size.Y * part.Size.Z
		if v > volume then
			best, volume = part, v
		end
	end
	return best
end

-- Blocs d'une couleur donnée (palette du prop, hexadécimal en minuscules), ou le plus haut / le plus bas d'une liste
-- (désert IMP-045, volcan IMP-066).
function VfxPresets.byColor(list: { BasePart }, hex: string): { BasePart }
	local out = {}
	for _, part in list do
		if part.Color:ToHex() == hex then
			table.insert(out, part)
		end
	end
	return out
end

function VfxPresets.extreme(list: { BasePart }, top: boolean): BasePart?
	local best = nil
	for _, part in list do
		if not best or (top and part.Position.Y > best.Position.Y) or (not top and part.Position.Y < best.Position.Y) then
			best = part
		end
	end
	return best
end

-- Émetteur `name` sur `part` s'il existe, cadence multipliée par `rateScale`.
function VfxPresets.attach(name: string, part: BasePart?, rateScale: number?): ParticleEmitter?
	if not part then
		return nil
	end
	local e = VfxPresets.emitter(name, part)
	e.Rate *= rateScale or 1
	return e
end

return VfxPresets
