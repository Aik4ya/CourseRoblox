--!strict
-- Gardien provisoire (IMP-043) : blocs simples, visibles seulement par le coureur. Client uniquement.
--
-- Sa position est la vraie distance de GuardianPursuit, mesurée au bout des mains. Les bras passent de
-- chaque côté du joueur, bas (ils ne cachent pas les voies devant) ; le corps reste toujours derrière la
-- caméra (ARM > recul maximal de la caméra). Bifurcation : il garde la piste choisie par le joueur
-- jusqu'à ce qu'il en sorte lui-même.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fork = require(ReplicatedStorage.Shared.Run.Fork)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)

local GuardianView = {}
GuardianView.__index = GuardianView

export type GuardianView = typeof(setmetatable(
	{} :: {
		X: number,
		_model: Model,
		_zone: Fork.Zone?, -- bifurcation suivie
		_side: number,
	},
	GuardianView
))

local ARM = 26 -- longueur des bras devant le corps
local ARM_X = 14
local MAX_OFFSET = 12 -- suit le joueur sur le côté, sans sortir du couloir libre
local SIDE_SPEED = 30 -- studs/s au plus sur le côté

function GuardianView.new(parent: Instance): GuardianView
	local model = Instance.new("Model")
	model.Name = "Guardian"
	local bark, dark, eye = Color3.fromRGB(96, 66, 44), Color3.fromRGB(64, 44, 32), Color3.fromRGB(255, 80, 50)
	local function block(name: string, size: Vector3, position: Vector3, color: Color3, material: Enum.Material?)
		PartUtil.makeDecor({ Name = name, Size = size, CFrame = CFrame.new(position), Color = color, Material = material }, model)
	end
	block("Body", Vector3.new(22, 16, 14), Vector3.new(0, 8, ARM + 7), bark)
	block("Head", Vector3.new(14, 10, 12), Vector3.new(0, 21, ARM + 6), dark)
	for _, s in { -1, 1 } do
		block("Eye", Vector3.new(3, 3, 1), Vector3.new(s * 3.5, 22, ARM), eye, Enum.Material.Neon)
		block("Arm", Vector3.new(3.5, 3, ARM), Vector3.new(s * ARM_X, 1.8, ARM / 2 + 3), bark)
		block("Hand", Vector3.new(5, 3.6, 6), Vector3.new(s * ARM_X, 2, 3), dark)
	end
	model.WorldPivot = CFrame.identity
	model:PivotTo(RunConfig.ParkingCFrame)
	model.Parent = parent
	return setmetatable({ X = 0, _model = model, _zone = nil, _side = 0 }, GuardianView)
end

-- `z` : avant du gardien ; `runnerX` / `runnerCenter` : position du joueur et centre de sa piste.
function GuardianView.update(self: GuardianView, dt: number, z: number, runnerZ: number, runnerX: number, runnerCenter: number, forkSide: number)
	if forkSide ~= 0 then
		self._zone = Fork.zoneAt(RunConfig.StartLineZ - runnerZ) or self._zone
		self._side = forkSide
	end
	local center = 0
	local zone = self._zone
	if zone then
		local dist = RunConfig.StartLineZ - z
		if dist > zone.End then
			self._zone = nil
		else
			center = self._side * Fork.offsetAt(zone, dist)
		end
	end
	local target = center + math.clamp(runnerX - runnerCenter, -MAX_OFFSET, MAX_OFFSET)
	local step = SIDE_SPEED * dt
	self.X += math.clamp(target - self.X, -step, step)
	self._model:PivotTo(CFrame.new(self.X, RunConfig.FloorTop, z))
end

function GuardianView.Destroy(self: GuardianView)
	self._model:Destroy()
end

return GuardianView
