--!strict
-- Chargement, recyclage et retrait des segments (IMP-008). Client uniquement.
--
-- Tout est réutilisé : socles, décors et obstacles sont rangés dans des réserves (pools) par
-- biome, variante et type. Un segment retiré n'est pas détruit : ses modèles retournent dans
-- leur réserve, déplacés hors de vue (RunConfig.ParkingCFrame). Une fois les réserves remplies
-- (premiers segments), la course ne crée plus aucune instance.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BiomeManager = require(ReplicatedStorage.Shared.Run.BiomeManager)
local ObstacleGenerator = require(ReplicatedStorage.Shared.Run.ObstacleGenerator)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)

type SegmentPlan = ObstacleGenerator.SegmentPlan

export type ActiveObstacle = {
	Kind: string,
	MinX: number,
	MaxX: number,
	FrontZ: number, -- face avant (z le plus grand)
	BackZ: number,
	Height: number?,
	Bottom: number?,
}

export type Segment = {
	Index: number,
	Plan: SegmentPlan,
	Shell: Model,
	Decor: Model,
	Obstacles: { Model },
	Hitboxes: { ActiveObstacle },
}

local SegmentManager = {}
SegmentManager.__index = SegmentManager

export type SegmentManager = typeof(setmetatable(
	{} :: {
		Container: Folder,
		_pools: { [string]: { Model } },
		_created: number,
	},
	SegmentManager
))

function SegmentManager.new(parent: Instance): SegmentManager
	local container = Instance.new("Folder")
	container.Name = "RunTrack"
	container.Parent = parent
	return setmetatable({ Container = container, _pools = {}, _created = 0 }, SegmentManager)
end

-- Prend un modèle dans la réserve `key`, ou le construit si la réserve est vide.
function SegmentManager._take(self: SegmentManager, key: string, build: () -> Model): Model
	local pool = self._pools[key]
	if pool and #pool > 0 then
		return table.remove(pool) :: Model
	end
	local model = build()
	model:SetAttribute("PoolKey", key)
	model.Parent = self.Container
	self._created += 1
	return model
end

function SegmentManager._give(self: SegmentManager, model: Model)
	local key = model:GetAttribute("PoolKey") :: string
	model:PivotTo(RunConfig.ParkingCFrame)
	local pool = self._pools[key]
	if not pool then
		pool = {}
		self._pools[key] = pool
	end
	table.insert(pool, model)
end

-- Installe le segment décrit par `plan`.
function SegmentManager.load(self: SegmentManager, plan: SegmentPlan, withObstacles: boolean): Segment
	local def = BiomeManager.getDef(plan.BiomeId)
	assert(def, `SegmentManager : biome « {plan.BiomeId} » non construit`)
	local L = RunConfig.segmentLength()
	local startZ = RunConfig.segmentStartZ(plan.Index)
	local center = CFrame.new(0, RunConfig.FloorTop, startZ - L / 2)

	local shell = self:_take(def.Id .. ":Shell", def.buildShell)
	shell:PivotTo(center)
	local decor = self:_take(def.Id .. ":Decor" .. plan.Decor, function()
		return def.buildDecor(plan.Decor)
	end)
	-- Décor retourné de 180° une fois sur deux : deux fois plus de variété pour le même coût.
	decor:PivotTo(if plan.Mirrored then center * CFrame.Angles(0, math.pi, 0) else center)

	local segment: Segment = { Index = plan.Index, Plan = plan, Shell = shell, Decor = decor, Obstacles = {}, Hitboxes = {} }
	if withObstacles then
		local half = RunConfig.LaneWidth / 2
		for _, o in plan.Obstacles do
			local span = o.LaneTo - o.LaneFrom + 1
			local model = self:_take(`{def.Id}:{o.Type}:{span}`, function()
				return def.buildObstacle(o.Type, span, Random.new(plan.Index * 31 + o.LaneFrom))
			end)
			local x = (RunConfig.laneX(o.LaneFrom) + RunConfig.laneX(o.LaneTo)) / 2
			local frontZ = startZ - o.Offset
			model:PivotTo(CFrame.new(x, RunConfig.FloorTop, frontZ))
			table.insert(segment.Obstacles, model)
			table.insert(segment.Hitboxes, {
				Kind = o.Kind,
				MinX = RunConfig.laneX(o.LaneFrom) - half + 0.5,
				MaxX = RunConfig.laneX(o.LaneTo) + half - 0.5,
				FrontZ = frontZ,
				BackZ = frontZ - o.Depth,
				Height = o.Height,
				Bottom = o.Bottom,
			})
		end
	end
	return segment
end

-- Rend tous les modèles du segment à leurs réserves.
function SegmentManager.unload(self: SegmentManager, segment: Segment)
	self:_give(segment.Shell)
	self:_give(segment.Decor)
	for _, model in segment.Obstacles do
		self:_give(model)
	end
	table.clear(segment.Obstacles)
	table.clear(segment.Hitboxes)
end

-- Statistiques pour les tests : modèles créés depuis le début, modèles en réserve.
function SegmentManager.stats(self: SegmentManager): (number, number)
	local pooled = 0
	for _, pool in self._pools do
		pooled += #pool
	end
	return self._created, pooled
end

function SegmentManager.Destroy(self: SegmentManager)
	self.Container:Destroy()
	table.clear(self._pools)
end

return SegmentManager
