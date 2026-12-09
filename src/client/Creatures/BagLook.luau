--!strict
-- Apparence du sac magique (IMP-140) : sac en tissu violet, rabat à gemme, coutures dorées, sangles d'épaule
-- et socle sur le dessus, où se pose la pile de créatures (IMP-141).
-- Il évolue avec l'amélioration Capacité, par paliers (niveaux 1, 5, 10 et 15) : il grossit un peu et gagne des détails.
-- Purement visuel, construit chez chaque client : pièces sans collision ni masse, soudées au pivot du sac
-- (le corps) ou au buste (les sangles, qui suivent exactement les épaules).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local CreatureAnimator = require(script.Parent.CreatureAnimator)

local BagLook = {}

export type Shape = { Size: Vector3, Back: number, Top: number }

local FRONT = 0.85 -- studs derrière le centre du personnage : face du sac collée au dos
local Y = 0.2 -- hauteur du centre du sac
local TIER_LEVELS = { 1, 5, 10, 15 }
local SOCLE_TOP = 0.39 -- dessus du socle au-dessus du sac, où se pose la première créature
local SIZES = { Vector3.new(1.7, 1.8, 1), Vector3.new(1.8, 1.9, 1.05), Vector3.new(1.9, 2, 1.1), Vector3.new(2, 2.1, 1.15) }

local CLOTH = { Color3.fromRGB(125, 70, 190), Color3.fromRGB(125, 70, 190), Color3.fromRGB(115, 60, 185), Color3.fromRGB(95, 50, 170) }
local FLAP = { Color3.fromRGB(155, 100, 220), Color3.fromRGB(155, 100, 220), Color3.fromRGB(150, 95, 225), Color3.fromRGB(135, 85, 225) }
local DARK = Color3.fromRGB(70, 35, 120)
local GOLD = Color3.fromRGB(255, 200, 60)
local GEM = { Color3.fromRGB(90, 230, 255), Color3.fromRGB(90, 230, 255), Color3.fromRGB(120, 255, 200), Color3.fromRGB(255, 120, 220) }
local WING = Color3.fromRGB(255, 250, 235)

-- Palier (1 à 4) d'une capacité de sac.
function BagLook.tier(capacity: number?): number
	local level = ((capacity or CreatureConfig.BagBase) - CreatureConfig.BagBase) / CreatureConfig.BagPerLevel + 1
	local tier = 1
	for i, from in TIER_LEVELS do
		if level >= from then
			tier = i
		end
	end
	return tier
end

-- Dimensions du sac d'un palier : taille, distance du centre au dos du coureur, hauteur où se pose la première créature.
function BagLook.shape(tier: number): Shape
	local size = SIZES[tier]
	return { Size = size, Back = FRONT + size.Z / 2, Top = Y + size.Y / 2 + SOCLE_TOP }
end

local function block(holder: Instance, to: BasePart, size: Vector3, color: Color3, at: CFrame, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Size, p.Color, p.CastShadow = size, color, false
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	CreatureAnimator.weld(p, to, at, holder)
	return p
end

-- Construit le sac du palier `tier` dans `holder`, sur `pivot`, et ses sangles sur `torso` s'il existe.
function BagLook.build(holder: Instance, pivot: BasePart, torso: BasePart?, tier: number): Shape
	local shape = BagLook.shape(tier)
	local s, z = shape.Size, shape.Back
	local w, h, d = s.X, s.Y, s.Z
	local back = z + d / 2 -- face vue par la caméra
	local function at(x: number, y: number, dz: number): CFrame
		return CFrame.new(x, Y + y, z + dz)
	end

	-- Corps aux coins cassés : deux blocs croisés, base sombre, rabat clair bordé d'or.
	block(holder, pivot, Vector3.new(w, h - 0.35, d), CLOTH[tier], at(0, -0.05, 0))
	block(holder, pivot, Vector3.new(w - 0.3, h - 0.1, d - 0.2), CLOTH[tier], at(0, 0.02, 0))
	block(holder, pivot, Vector3.new(w + 0.06, 0.25, d + 0.06), DARK, at(0, -h / 2 + 0.1, 0))
	block(holder, pivot, Vector3.new(w + 0.08, 0.2, d + 0.08), FLAP[tier], at(0, h / 2 - 0.05, 0))
	block(holder, pivot, Vector3.new(w - 0.1, 0.75, 0.14), FLAP[tier], CFrame.new(0, Y + h / 2 - 0.45, back + 0.03))
	block(holder, pivot, Vector3.new(w - 0.06, 0.08, 0.16), GOLD, CFrame.new(0, Y + h / 2 - 0.84, back + 0.04))
	block(holder, pivot, Vector3.new(w + 0.1, 0.06, d + 0.1), GOLD, at(0, h / 2 - 0.17, 0))

	-- Socle sur le dessus (IMP-141) : pied doré, plateau bordé d'or plus large que le sac, coussin où se posent les créatures.
	block(holder, pivot, Vector3.new(w * 0.5, 0.14, d * 0.5), GOLD, at(0, h / 2 + 0.11, 0))
	block(holder, pivot, Vector3.new(w + 0.4, 0.14, d + 0.4), GOLD, at(0, h / 2 + 0.24, 0))
	block(holder, pivot, Vector3.new(w + 0.2, 0.12, d + 0.2), FLAP[tier], at(0, h / 2 + 0.33, 0))

	-- Gemme en losange, sertie d'or, au milieu du rabat ; plus grosse et lumineuse aux paliers suivants.
	local gem = 0.3 + 0.06 * tier
	block(holder, pivot, Vector3.new(gem + 0.18, gem + 0.18, 0.08), GOLD, CFrame.new(0, Y + h / 2 - 0.45, back + 0.12) * CFrame.Angles(0, 0, math.pi / 4))
	local stone = block(holder, pivot, Vector3.new(gem, gem, 0.14), GEM[tier], CFrame.new(0, Y + h / 2 - 0.45, back + 0.15) * CFrame.Angles(0, 0, math.pi / 4), tier >= 3)

	-- Poche dorsale à bouton.
	block(holder, pivot, Vector3.new(w * 0.6, 0.55, 0.14), FLAP[tier], CFrame.new(0, Y - h / 2 + 0.55, back + 0.03))
	block(holder, pivot, Vector3.new(w * 0.6 + 0.04, 0.06, 0.16), GOLD, CFrame.new(0, Y - h / 2 + 0.8, back + 0.04))
	block(holder, pivot, Vector3.new(0.16, 0.16, 0.1), GOLD, CFrame.new(0, Y - h / 2 + 0.68, back + 0.13))

	if tier >= 2 then -- poches latérales
		for _, side in { -1, 1 } do
			local x = side * (w / 2 + 0.07)
			block(holder, pivot, Vector3.new(0.18, 0.7, d * 0.62), FLAP[tier], at(x, -h / 2 + 0.6, 0))
			block(holder, pivot, Vector3.new(0.2, 0.06, d * 0.62 + 0.04), GOLD, at(x, -h / 2 + 0.92, 0))
			block(holder, pivot, Vector3.new(0.08, 0.14, 0.14), GOLD, at(x + side * 0.1, -h / 2 + 0.78, 0))
		end
	end

	if tier >= 3 then -- coins d'or et lueur de la gemme
		for _, x in { -1, 1 } do
			for _, dz in { -1, 1 } do
				block(holder, pivot, Vector3.one * 0.22, GOLD, at(x * (w / 2 - 0.02), h / 2 - 0.05, dz * (d / 2 - 0.02)))
				block(holder, pivot, Vector3.one * 0.22, GOLD, at(x * (w / 2 - 0.02), -h / 2 + 0.1, dz * (d / 2 - 0.02)))
			end
		end
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = GEM[tier], 5, 0.8, false
		light.Parent = stone
	end

	if tier >= 4 then -- petites ailes de plumes cubiques et étincelles
		for _, side in { -1, 1 } do
			for i, feather in { Vector3.new(1, 0.26, 0.12), Vector3.new(0.8, 0.24, 0.12), Vector3.new(0.6, 0.22, 0.12) } do
				local tilt = side * (0.55 - (i - 1) * 0.3)
				local x = side * (w / 2 + 0.05) + math.cos(tilt) * side * feather.X / 2
				local y = Y + h / 2 - 0.3 - (i - 1) * 0.24 + math.sin(math.abs(tilt)) * feather.X / 2
				block(holder, pivot, feather, if i == 1 then GOLD else WING, CFrame.new(x, y, back - 0.2) * CFrame.Angles(0, 0, tilt))
			end
		end
		local sparkles = Instance.new("ParticleEmitter")
		sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkles.Color = ColorSequence.new(GOLD, GEM[tier])
		sparkles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) })
		sparkles.Transparency = NumberSequence.new(0.2, 1)
		sparkles.Lifetime = NumberRange.new(0.6, 1)
		sparkles.Rate, sparkles.Speed, sparkles.SpreadAngle = 3, NumberRange.new(0.5, 1), Vector2.new(180, 180)
		sparkles.LightEmission = 1
		sparkles.Parent = stone
	end

	-- Sangles sur les épaules : du rabat jusqu'au bas de la poitrine.
	if torso then
		local t = torso.Size
		for _, side in { -1, 1 } do
			local x = side * t.X * 0.27
			local reach = t.Z / 2 + 0.45 -- jusqu'au sac
			block(holder, torso, Vector3.new(0.32, 0.12, t.Z + reach - t.Z / 2 + 0.1), DARK, CFrame.new(x, t.Y / 2 + 0.05, (reach - t.Z / 2) / 2))
			block(holder, torso, Vector3.new(0.32, t.Y * 0.8, 0.1), DARK, CFrame.new(x, t.Y * 0.1, -t.Z / 2 - 0.05))
			block(holder, torso, Vector3.new(0.22, 0.16, 0.06), GOLD, CFrame.new(x, -t.Y * 0.05, -t.Z / 2 - 0.12))
		end
	end
	return shape
end

return BagLook
