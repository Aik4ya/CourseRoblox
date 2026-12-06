--!strict
-- Décor lointain autour de l'île du hub (IMP-027), dans Map.Scenery. Purement visuel, inaccessible
-- (barrière des collines) et sans collision.
-- Panorama des biomes : un horizon continu de montagnes voxel, un panneau courbe par biome de la course
-- (art/blender/biome_props.py), posés bout à bout sur un anneau face au hub. Rien au nord : la piste part vers -Z.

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

function SceneryBuilder.build(map: Instance): Folder
	local folder = Instance.new("Folder")
	folder.Name = "Scenery"
	buildPanorama(folder)
	folder.Parent = map
	return folder
end

return SceneryBuilder
