--!strict
-- Portique de checkpoint provisoire (IMP-042), à la limite exacte de la zone. Client uniquement.
-- Un seul modèle, déplacé de checkpoint en checkpoint et courbé comme le parcours. Poutre au-dessus de
-- la caméra du Jetpack (29 studs). Les versions par biome viendront plus tard.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Difficulty = require(ReplicatedStorage.Shared.Run.Difficulty)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)

local CheckpointGate = {}
CheckpointGate.__index = CheckpointGate

export type CheckpointGate = typeof(setmetatable({} :: { _model: Model, _parked: boolean }, CheckpointGate))

local VIEW = 900 -- studs devant
local BEHIND = 40

function CheckpointGate.new(parent: Instance): CheckpointGate
	local model = Instance.new("Model")
	model.Name = "CheckpointGate"
	local x = RunConfig.trackHalfWidth() + 3
	local stone, light = Color3.fromRGB(235, 235, 245), Color3.fromRGB(90, 230, 255)
	for _, s in { -1, 1 } do
		PartUtil.makeDecor({ Name = "Post", Size = Vector3.new(4, 30, 4), CFrame = CFrame.new(s * x, 15, 0), Color = stone }, model)
	end
	PartUtil.makeDecor({ Name = "Beam", Size = Vector3.new(x * 2 + 4, 4, 4), CFrame = CFrame.new(0, 32, 0), Color = stone }, model)
	PartUtil.makeDecor({ Name = "Line", Size = Vector3.new(RunConfig.trackHalfWidth() * 2, 0.2, 3), CFrame = CFrame.new(0, 0.1, 0), Color = light, Material = Enum.Material.Neon }, model)
	model.WorldPivot = CFrame.identity
	model:PivotTo(RunConfig.ParkingCFrame)
	model.Parent = parent
	return setmetatable({ _model = model, _parked = true }, CheckpointGate)
end

function CheckpointGate.update(self: CheckpointGate, z: number, bendCFrame: (CFrame, number) -> CFrame)
	-- Limite la plus proche, portique tout juste franchi compris.
	local behind = math.max(0, RunConfig.metersAt(z) - BEHIND / RunConfig.StudsPerMeter)
	local _, _, finish = Difficulty.zoneAt(behind)
	local gateZ = RunConfig.StartLineZ - finish * RunConfig.StudsPerMeter
	if z - gateZ > VIEW then
		if not self._parked then
			self._parked = true
			self._model:PivotTo(RunConfig.ParkingCFrame)
		end
		return
	end
	self._parked = false
	self._model:PivotTo(bendCFrame(CFrame.new(0, RunConfig.FloorTop, gateZ), z))
end

function CheckpointGate.Destroy(self: CheckpointGate)
	self._model:Destroy()
end

return CheckpointGate
