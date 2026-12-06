--!strict
-- Décor lointain autour de l'île du hub (IMP-027), dans Map.Scenery. Purement visuel, inaccessible
-- (barrière des collines) et sans collision.
-- Îles des biomes : une île voxel par biome de la course (art/blender/biome_props.py), en anneau sur la mer,
-- face au hub. Construites à grande échelle (1 brique = Scale studs) pour dépasser des collines vues du hub.
-- Rien au nord : la piste part vers -Z depuis la ligne de départ.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local VoxelModel = require(script.Parent.VoxelModel)
local VoxelProps = script.Parent.VoxelProps

local ISLES: { [string]: VoxelModel.VoxelData } = {
	ForestIsle = require(VoxelProps.ForestIsle),
	DesertIsle = require(VoxelProps.DesertIsle),
	VolcanoIsle = require(VoxelProps.VolcanoIsle),
	HighlandsIsle = require(VoxelProps.HighlandsIsle),
	IceIsle = require(VoxelProps.IceIsle),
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

local function buildBiomeIsles(parent: Instance)
	local cfg = MapConfig.Scenery
	local water = MapConfig.Water.Level
	for _, isle in cfg.BiomeIsles do
		local data = ISLES[isle.Model]
		local a = math.rad(isle.Angle) -- depuis le nord, sens horaire vu du dessus
		local y = water - cfg.SinkBricks * isle.Scale
		local pos = Vector3.new(math.sin(a) * isle.Radius, y, -math.cos(a) * isle.Radius)
		local pivot = CFrame.lookAt(pos, Vector3.new(0, y, 0)) -- l'avant (-Z) regarde le hub
		local model = VoxelModel.build(data, isle.Scale, pivot, parent, { CanCollide = false })
		if isle.Model == "VolcanoIsle" then
			addSmoke(model, pivot * CFrame.new(0, cfg.VolcanoSmoke.Y * isle.Scale, 0))
		end
	end
end

function SceneryBuilder.build(map: Instance): Folder
	local folder = Instance.new("Folder")
	folder.Name = "Scenery"
	buildBiomeIsles(folder)
	folder.Parent = map
	return folder
end

return SceneryBuilder
