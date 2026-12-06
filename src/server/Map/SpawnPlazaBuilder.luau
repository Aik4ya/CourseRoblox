--!strict
-- Place du spawn « Portail-boussole » (IMP-020), au centre de la place du hub.
-- Rosace au sol dont la branche nord (l'aiguille rouge) montre l'allée des courses, totem-boussole voxel au centre
-- avec un cristal lumineux, dalles d'apparition au nord du totem (vue dégagée sur l'entrée des courses),
-- lanternes, bancs et bacs à fleurs voxel dans les secteurs libres entre les chemins des terrains.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local VoxelModel = require(script.Parent.VoxelModel)
local VoxelProps = script.Parent.VoxelProps
local TotemData = require(VoxelProps.CompassTotem)
local LanternData = require(VoxelProps.Lantern)
local BenchData = require(VoxelProps.Bench)
local PlanterData = require(VoxelProps.Planter)

local makePart = PartUtil.makePart

local SpawnPlazaBuilder = {}

local FLOOR_TOP = 0.4 -- dessus du sol de la place (IslandBuilder.buildPlaza)

-- Repère tourné vers l'angle donné (degrés depuis le nord, sens horaire vu du ciel) : -Z pointe vers l'extérieur.
local function heading(angle: number): CFrame
	return CFrame.Angles(0, -math.rad(angle), 0)
end

-- Point au sol à cet angle et à ce rayon, tourné face au centre (l'avant -Z regarde le totem).
local function facingCenter(angle: number, radius: number): CFrame
	return heading(angle) * CFrame.new(0, FLOOR_TOP, -radius) * CFrame.Angles(0, math.pi, 0)
end

-- Anneau à studs en bandes parallèles à X, bord en escalier (même principe que PartUtil.makeStudDisc).
local function makeRing(name: string, inner: number, outer: number, top: number, color: Color3, parent: Instance)
	local cfg = MapConfig.SpawnPlaza
	local row = cfg.InlayRowWidth
	local t = cfg.InlayThickness
	local rows = math.floor(outer * 2 / row)
	local start = -rows * row / 2
	for i = 0, rows - 1 do
		local z = start + (i + 0.5) * row
		local ho = math.sqrt(math.max(0, outer * outer - z * z))
		local hi = if math.abs(z) < inner then math.sqrt(inner * inner - z * z) else 0
		local function segment(x0: number, x1: number)
			if x1 - x0 >= 0.5 then
				makePart({
					Name = name,
					Size = Vector3.new(x1 - x0, t, row),
					CFrame = CFrame.new((x0 + x1) / 2, top - t / 2, z),
					Color = color,
					Studs = true,
				}, parent)
			end
		end
		if hi > 0 then
			segment(-ho, -hi)
			segment(hi, ho)
		elseif ho > 0 then
			segment(-ho, ho)
		end
	end
end

-- Branche de la rose des vents : pointe en escalier, de « from » à « to », largeur décroissante vers l'extérieur.
local function makeArm(angle: number, from: number, to: number, width: number, step: number, top: number, color: Color3, parent: Instance)
	local t = MapConfig.SpawnPlaza.InlayThickness
	local base = heading(angle)
	local steps = math.max(1, math.floor((to - from) / step))
	for i = 0, steps - 1 do
		-- largeur paire en studs, au moins 2 : chaque marche reste un bloc net
		local w = math.max(2, 2 * math.floor(width * (1 - i / steps) / 2 + 0.5))
		local r = from + (i + 0.5) * step
		makePart({
			Name = "CompassArm",
			Size = Vector3.new(w, t, step),
			CFrame = base * CFrame.new(0, top - t / 2, -r),
			Color = color,
			Studs = true,
		}, parent)
	end
end

local function buildRosette(parent: Instance)
	local cfg = MapConfig.SpawnPlaza
	local folder = Instance.new("Folder")
	folder.Name = "Rosette"
	makeRing("InnerRing", cfg.InnerRing.Inner, cfg.InnerRing.Outer, cfg.InnerRing.Top, cfg.Gold, folder)
	makeRing("OuterRing", cfg.OuterRing.Inner, cfg.OuterRing.Outer, cfg.OuterRing.Top, cfg.Teal, folder)
	local arms = cfg.MainArms
	for _, angle in { 0, 90, 180, 270 } do
		local isNorth = angle == 0
		makeArm(angle, arms.From, if isNorth then arms.NorthTo else arms.To, arms.Width, arms.Step, arms.Top,
			if isNorth then cfg.Red else cfg.Gold, folder)
	end
	local diag = cfg.DiagonalArms
	for _, angle in { 45, 135, 225, 315 } do
		makeArm(angle, diag.From, diag.To, diag.Width, diag.Step, diag.Top, cfg.Teal, folder)
	end
	folder.Parent = parent
end

local function buildSpawnPads(parent: Instance)
	local pads = MapConfig.SpawnPlaza.Pads
	local folder = Instance.new("Folder")
	folder.Name = "SpawnPads"
	for i, p in pads.Positions do
		local a = math.rad(p.Angle)
		local x, z = math.sin(a) * p.Radius, -math.cos(a) * p.Radius
		local rim = pads.Size + 2 * pads.RimMargin
		makePart({
			Name = "PadRim",
			Size = Vector3.new(rim, pads.RimTop - FLOOR_TOP + 0.2, rim),
			CFrame = CFrame.new(x, (pads.RimTop + FLOOR_TOP - 0.2) / 2, z),
			Color = MapConfig.SpawnPlaza.Teal,
			Studs = true,
		}, folder)
		-- Orientation neutre : le personnage apparaît tourné vers -Z, le nord, face à l'allée des courses.
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = `HubSpawn{i}`
		spawn.Anchored = true
		spawn.Size = Vector3.new(pads.Size, pads.Top - pads.RimTop + 0.2, pads.Size)
		spawn.CFrame = CFrame.new(x, (pads.Top + pads.RimTop - 0.2) / 2, z)
		spawn.Color = pads.Color
		spawn.Material = Enum.Material.Plastic
		spawn.TopSurface = Enum.SurfaceType.Studs
		spawn.BottomSurface = Enum.SurfaceType.Smooth
		spawn.Duration = 0 -- pas de bouclier d'apparition
		spawn.Neutral = true
		spawn.Parent = folder
	end
	folder.Parent = parent
end

-- Lumière, étincelles et colonne de lumière du cristal. Tout reste statique côté serveur ; la rotation du
-- cristal est faite par le client (HubAmbience), sans trafic réseau.
local function decorateCrystal(totem: Model, parent: Instance)
	local cfg = MapConfig.SpawnPlaza.Crystal
	local crystal = totem:FindFirstChild("Glow")
	assert(crystal and crystal:IsA("Model"), "SpawnPlaza : le totem n'a pas de cristal (sous-modèle Glow)")
	crystal.Name = "Crystal"
	crystal.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- jamais à moitié chargé si le streaming est actif
	crystal:SetAttribute("SpinSpeed", cfg.SpinSpeed) -- rotation faite par le client (HubAmbience)
	CollectionService:AddTag(crystal, MapConfig.HubAmbience.Tag)
	local cframe, size = crystal:GetBoundingBox()

	-- Zone invisible et fixe autour du cristal : support de la lumière et des effets (ne tourne pas).
	local zone = makePart({
		Name = "CrystalFx",
		Size = size + Vector3.new(4, 2, 4),
		CFrame = cframe,
		Color = cfg.Color,
		Transparency = 1,
		CanCollide = false,
		CastShadow = false,
	}, parent)
	zone.CanQuery = false

	local light = Instance.new("PointLight")
	light.Color = cfg.Color
	light.Range = cfg.LightRange
	light.Brightness = cfg.LightBrightness
	light.Shadows = false
	light.Parent = zone

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "Sparkles"
	sparkles.Color = ColorSequence.new(cfg.Color, Color3.new(1, 1, 1))
	sparkles.LightEmission = 1
	sparkles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	sparkles.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	sparkles.Lifetime = NumberRange.new(2, 3.5)
	sparkles.Rate = 8
	sparkles.Speed = NumberRange.new(1.5, 3)
	sparkles.SpreadAngle = Vector2.new(25, 25)
	sparkles.EmissionDirection = Enum.NormalId.Top
	sparkles.Parent = zone

	-- Colonne de lumière : repère du spawn visible depuis tout le hub, fondue vers le haut.
	local bottom = Instance.new("Attachment")
	bottom.Name = "BeamBottom"
	bottom.Position = Vector3.new(0, size.Y / 2, 0)
	bottom.Parent = zone
	local top = Instance.new("Attachment")
	top.Name = "BeamTop"
	top.Position = Vector3.new(0, size.Y / 2 + cfg.BeamHeight, 0)
	top.Parent = zone
	local beam = Instance.new("Beam")
	beam.Name = "Beacon"
	beam.Attachment0 = bottom
	beam.Attachment1 = top
	beam.Color = ColorSequence.new(cfg.Color)
	beam.LightEmission = 1
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	beam.Width0 = 3.5
	beam.Width1 = 1
	beam.FaceCamera = true
	beam.Segments = 1
	beam.Parent = zone
end

local function addLanternLight(lantern: Model)
	local cfg = MapConfig.SpawnPlaza.Lanterns
	local glow = lantern:FindFirstChild("Glow")
	local pane = glow and glow:FindFirstChildWhichIsA("BasePart")
	if not pane then
		warn("SpawnPlaza : lanterne sans vitre lumineuse")
		return
	end
	local light = Instance.new("PointLight")
	light.Color = pane.Color
	light.Range = cfg.LightRange
	light.Brightness = cfg.LightBrightness
	light.Shadows = false
	light.Parent = pane
end

local function buildProps(parent: Instance)
	local cfg = MapConfig.SpawnPlaza
	local totem = VoxelModel.build(TotemData, cfg.TotemScale, CFrame.new(0, FLOOR_TOP, 0), parent, { CastShadow = true })
	totem.Name = "CompassTotem"
	decorateCrystal(totem, totem)

	local props = Instance.new("Folder")
	props.Name = "Props"
	for _, angle in cfg.Lanterns.Angles do
		local lantern = VoxelModel.build(LanternData, cfg.Lanterns.Scale, facingCenter(angle, cfg.Lanterns.Radius), props)
		addLanternLight(lantern)
	end
	for _, angle in cfg.Benches.Angles do
		VoxelModel.build(BenchData, cfg.Benches.Scale, facingCenter(angle, cfg.Benches.Radius), props)
	end
	for _, angle in cfg.Planters.Angles do
		VoxelModel.build(PlanterData, cfg.Planters.Scale, facingCenter(angle, cfg.Planters.Radius), props)
	end
	props.Parent = parent
end

function SpawnPlazaBuilder.build(map: Model)
	local folder = Instance.new("Folder")
	folder.Name = "SpawnPlaza"
	buildRosette(folder)
	buildSpawnPads(folder)
	buildProps(folder)
	folder.Parent = map
end

return SpawnPlazaBuilder
