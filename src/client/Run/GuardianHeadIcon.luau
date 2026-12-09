--!strict
-- Tête du gardien de la zone, en petit, pour la jauge de poursuite du HUD (IMP-149).
-- Construite une fois par zone dans un ViewportFrame, à partir des blocs de tête de GuardianSkins (yeux rouges en
-- NO MERCY). Zone sans gardien dessiné : la tête de mort.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)
local GuardianSkins = require(script.Parent.GuardianSkins)

local GuardianHeadIcon = {}

local RED_EYE = Color3.fromRGB(255, 0, 0)

local function block(model: Model, b: { number }, color: Color3, glow: boolean)
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Size = Vector3.new(b[4], b[5], b[6])
	part.CFrame = CFrame.new(b[1], b[2], b[3]) * CFrame.Angles(math.rad(b[8] or 0), math.rad(b[9] or 0), math.rad(b[10] or 0))
	part.Color = color
	part.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Parent = model
end

-- Remplit `viewport` avec la tête du gardien de `zone`. `fallback` : image affichée sans gardien dessiné.
function GuardianHeadIcon.show(viewport: ViewportFrame, fallback: ImageLabel, zone: number, redEyes: boolean)
	viewport:ClearAllChildren()
	local skin = GuardianSkins[zone]
	viewport.Visible = skin ~= nil
	fallback.Visible = skin == nil
	fallback.Image = Assets.Skull
	if not skin then
		return
	end
	local model = Instance.new("Model")
	for _, b in skin.Bones.Head or {} do
		block(model, b, skin.Palette[b[7]], skin.Glow[b[7]] == true)
	end
	for _, b in skin.Eyes do
		block(model, b, if redEyes then RED_EYE else skin.Palette[b[7]], true)
	end
	model.Parent = viewport
	-- Visage tourné vers -Z : caméra devant, un peu de trois quarts et au-dessus, cadrée sur la tête.
	local box, size = model:GetBoundingBox()
	local center = box.Position
	local radius = size.Magnitude / 2
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local distance = radius / math.tan(math.rad(camera.FieldOfView / 2)) * 0.95
	camera.CFrame = CFrame.lookAt(center + Vector3.new(-0.35, 0.25, -1).Unit * distance, center)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
end

return GuardianHeadIcon
