--!strict
-- Décor lointain autour de l'île du hub (IMP-027), dans Map.Scenery. Purement visuel, inaccessible
-- (barrière des collines) et sans collision.
-- Panorama des biomes : un horizon continu de montagnes voxel, un panneau courbe par biome de la course
-- (art/blender/biome_props.py), posés bout à bout sur un anneau face au hub. Rien au nord : la piste part vers -Z.
-- Ciel vivant (IMP-032) : nuages, îles flottantes et créatures volantes, animés par le client (SkyDrift).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local VoxelModel = require(script.Parent.VoxelModel)
local VoxelProps = script.Parent.VoxelProps

local PANELS: { [string]: VoxelModel.VoxelData } = {
	PanoForest = require(VoxelProps.PanoForest),
	PanoDesert = require(VoxelProps.PanoDesert),
	PanoVolcano = require(VoxelProps.PanoVolcano),
	PanoAshDesert = require(VoxelProps.PanoAshDesert),
	PanoHighlands = require(VoxelProps.PanoHighlands),
	PanoIce = require(VoxelProps.PanoIce),
}

-- Ciel vivant (IMP-032) : props chargés à la demande depuis VoxelProps, par nom (MapConfig.SkyDecor.Items).
type SkyItem = { Prop: string, Scale: number, Angle: number, Radius: number, Height: number, Orbit: number, Bob: number?, Bank: number? }

local skyProps: { [string]: VoxelModel.VoxelData } = {}
local function skyProp(name: string): VoxelModel.VoxelData
	local data = skyProps[name]
	if not data then
		local module = VoxelProps:FindFirstChild(name)
		assert(module and module:IsA("ModuleScript"), `SkyDecor : prop voxel introuvable « {name} »`)
		data = require(module) :: VoxelModel.VoxelData
		skyProps[name] = data
	end
	return data
end

local SceneryBuilder = {}

-- Panache de fumée au-dessus du cratère (objet Smoke : aucune texture importée).
local function addSmoke(model: Model, top: CFrame)
	local cfg = MapConfig.Scenery.VolcanoSmoke
	local anchor = PartUtil.makeDecor({ Name = "SmokeAnchor", Size = Vector3.one, CFrame = top, Color = Color3.new(1, 1, 1), Transparency = 1 }, model)
	local smoke = Instance.new("Smoke")
	smoke.Color = cfg.Color
	smoke.Opacity = cfg.Opacity
	smoke.Size = cfg.Size
	smoke.RiseVelocity = cfg.RiseVelocity
	smoke.Parent = anchor
end

local function buildPanorama(parent: Instance)
	local cfg = MapConfig.Scenery
	local y = MapConfig.Water.Level - cfg.SinkBricks * cfg.Scale
	local step = cfg.Span / #cfg.Panels
	for i, name in cfg.Panels do
		local a = math.rad(cfg.StartAngle + step * (i - 0.5)) -- depuis le nord, sens horaire vu du dessus
		local pos = Vector3.new(math.sin(a) * cfg.Radius, y, -math.cos(a) * cfg.Radius)
		local pivot = CFrame.lookAt(pos, Vector3.new(0, y, 0)) -- l'avant (-Z) regarde le hub
		local model = VoxelModel.build(PANELS[name], cfg.Scale, pivot, parent, { CanCollide = false })
		if name == cfg.VolcanoSmoke.Panel then
			for _, c in cfg.VolcanoSmoke.Craters do
				addSmoke(model, pivot * CFrame.new(c * cfg.Scale))
			end
		end
	end
end

-- Nuages et îles regardent le hub ; les créatures regardent dans le sens du vol, penchées vers l'intérieur du virage.
-- Le client (SkyDrift) les fait tourner autour du centre à partir de cette pose.
local function buildSky(parent: Instance)
	local cfg = MapConfig.SkyDecor
	local folder = Instance.new("Folder")
	folder.Name = "Sky"
	for i, entry in cfg.Items do
		local item = entry :: SkyItem
		local a = math.rad(item.Angle)
		local pos = Vector3.new(math.sin(a) * item.Radius, item.Height, -math.cos(a) * item.Radius)
		local pivot
		local bank = item.Bank
		if bank then
			local dir = Vector3.new(math.cos(a), 0, math.sin(a)) * math.sign(item.Orbit) -- tangente, sens horaire si Orbit > 0
			pivot = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, -math.sign(item.Orbit) * math.rad(bank))
		else
			pivot = CFrame.lookAt(pos, Vector3.new(0, item.Height, 0))
		end
		local model = VoxelModel.build(skyProp(item.Prop), item.Scale, pivot, folder, { CanCollide = false })
		model.Name = item.Prop .. "_" .. i
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- toujours présent : le client l'anime en entier
		model:SetAttribute("Orbit", item.Orbit)
		model:SetAttribute("Bob", item.Bob or 0)
		CollectionService:AddTag(model, cfg.Tag)
	end
	folder.Parent = parent
end

function SceneryBuilder.build(map: Instance): Folder
	local folder = Instance.new("Folder")
	folder.Name = "Scenery"
	buildPanorama(folder)
	buildSky(folder)
	folder.Parent = map
	return folder
end

return SceneryBuilder
