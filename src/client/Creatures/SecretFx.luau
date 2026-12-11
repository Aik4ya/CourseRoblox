--!strict
-- Aura des créatures Secrètes (IMP-193, décision du propriétaire du 2026-12-11 : « grand avec plein d'effets VFX ») :
-- flammes d'énergie violettes et roses du SoulShroud VFX Pack (PackFx.Aura), étoiles qui scintillent, brume de
-- nébuleuse et lumière violette. Tout tient dans une pièce invisible du modèle, qui suit donc ses déplacements
-- (PivotTo) ; l'attribut Fx la laisse invisible quand CreatureAnimator passe au maillage à os.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureProps = require(ReplicatedStorage.Shared.Creatures.CreatureProps)
local PackFx = require(ReplicatedStorage.Shared.Fx.PackFx)
local VfxPresets = require(ReplicatedStorage.Shared.Run.VfxPresets)

local SecretFx = {}

local NS, NR = NumberSequence.new, NumberRange.new

local function emitter(parent: Instance, name: string, props: { [string]: any })
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
end

-- Ajoute l'aura au modèle `model` d'une Secrète, haut de `height` studs, pivot au sol.
function SecretFx.attach(model: Model, species: string, height: number)
	local data = (CreatureProps :: any)[species]
	local unit = height / data.Size.Y
	local q = VfxPresets.Quality
	local part = Instance.new("Part")
	part.Name = "SecretAura"
	part:SetAttribute("Fx", true)
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(data.Size.X * unit * 0.6, height * 0.8, data.Size.Z * unit * 0.6)
	part.CFrame = model:GetPivot() * CFrame.new(0, height * 0.5, 0)
	PackFx.build(part, "Aura", height * 0.45, q)
	emitter(part, "Stars", {
		Texture = VfxPresets.Textures.Glint, LightEmission = 1, Brightness = 3,
		Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("FFFFFF")), ColorSequenceKeypoint.new(0.5, Color3.fromHex("AEF4FF")), ColorSequenceKeypoint.new(1, Color3.fromHex("FFB8F0")) }),
		Size = NS({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, height * 0.07), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NR(1, 2), Rate = 10 * q, Speed = NR(0.3, 1.2), SpreadAngle = Vector2.new(180, 180),
		RotSpeed = NR(-90, 90), Rotation = NR(0, 360), Shape = Enum.ParticleEmitterShape.Box,
	})
	emitter(part, "Nebula", {
		Texture = VfxPresets.Textures.Glow, LightEmission = 0.6, Brightness = 2, ZOffset = -2,
		Color = ColorSequence.new(Color3.fromHex("B24CFF"), Color3.fromHex("FF5AC8")),
		Size = NS({ NumberSequenceKeypoint.new(0, height * 0.3), NumberSequenceKeypoint.new(1, height * 0.55) }),
		Transparency = NS({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.82), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NR(2.5, 4), Rate = 3 * q, Speed = NR(0.2, 0.6), RotSpeed = NR(-20, 20), Rotation = NR(0, 360),
	})
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromHex("C08CFF"), height * 1.2, 1.4, false
	light.Parent = part
	part.Parent = model
end

return SecretFx
