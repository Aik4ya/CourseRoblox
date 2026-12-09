--!strict
-- Portique de checkpoint provisoire (IMP-042), à la limite exacte de la zone. Client uniquement.
-- Un seul modèle, déplacé de checkpoint en checkpoint et courbé comme le parcours. Poutre au-dessus de
-- la caméra du Jetpack (29 studs). À l'approche, ses anneaux s'allument de bas en haut ; au passage, tout devient vert et
-- des confettis tombent (IMP-138). Les versions par biome viendront plus tard.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Difficulty = require(ReplicatedStorage.Shared.Run.Difficulty)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)

local CheckpointGate = {}
CheckpointGate.__index = CheckpointGate

export type CheckpointGate = typeof(setmetatable({} :: { _model: Model, _parked: boolean, _lights: { { BasePart } }, _line: BasePart, _confetti: ParticleEmitter, _lit: number }, CheckpointGate))

local VIEW = 900 -- studs devant
local BEHIND = 40
local OFF, ON, PASSED = Color3.fromRGB(95, 110, 130), Color3.fromRGB(90, 230, 255), Color3.fromRGB(130, 255, 90)
local RINGS = 5 -- par poteau ; la poutre s'allume en dernier
local LIGHT_FROM, LIGHT_TO = 95, 20 -- studs avant la ligne

function CheckpointGate.new(parent: Instance): CheckpointGate
	local model = Instance.new("Model")
	model.Name = "CheckpointGate"
	local x = RunConfig.trackHalfWidth() + 3
	local stone = Color3.fromRGB(235, 235, 245)
	local lights: { { BasePart } } = {}
	for i = 1, RINGS + 1 do
		lights[i] = {}
	end
	for _, s in { -1, 1 } do
		PartUtil.makeDecor({ Name = "Post", Size = Vector3.new(4, 30, 4), CFrame = CFrame.new(s * x, 15, 0), Color = stone }, model)
		for i = 1, RINGS do
			table.insert(lights[i], PartUtil.makeDecor({ Name = "Ring", Size = Vector3.new(4.6, 1.6, 4.6), CFrame = CFrame.new(s * x, i * 5.4 - 1.5, 0), Color = OFF }, model))
		end
	end
	table.insert(lights[RINGS + 1], PartUtil.makeDecor({ Name = "Ring", Size = Vector3.new(x * 2, 1.4, 4.6), CFrame = CFrame.new(0, 32, 0), Color = OFF }, model))
	PartUtil.makeDecor({ Name = "Beam", Size = Vector3.new(x * 2 + 4, 4, 4), CFrame = CFrame.new(0, 32, 0), Color = stone }, model)
	local line = PartUtil.makeDecor({ Name = "Line", Size = Vector3.new(RunConfig.trackHalfWidth() * 2, 0.2, 3), CFrame = CFrame.new(0, 0.1, 0), Color = ON, Material = Enum.Material.Neon }, model)
	local source = PartUtil.makeDecor({ Name = "Confetti", Size = Vector3.new(x * 2, 1, 1), CFrame = CFrame.new(0, 24, -8), Color = ON, Transparency = 1 }, model)
	local confetti = Instance.new("ParticleEmitter")
	confetti.Enabled = false
	confetti.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	confetti.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 225, 60)), ColorSequenceKeypoint.new(0.5, PASSED), ColorSequenceKeypoint.new(1, ON) })
	confetti.Size = NumberSequence.new(1.3)
	confetti.LightEmission = 0.4
	confetti.Lifetime = NumberRange.new(1, 1.6)
	confetti.Speed = NumberRange.new(4, 10)
	confetti.SpreadAngle = Vector2.new(180, 180)
	confetti.Acceleration = Vector3.new(0, -16, 0)
	confetti.Rotation, confetti.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-200, 200)
	confetti.Parent = source
	model.WorldPivot = CFrame.identity
	model:PivotTo(RunConfig.ParkingCFrame)
	model.Parent = parent
	return setmetatable({ _model = model, _parked = true, _lights = lights, _line = line, _confetti = confetti, _lit = 0 }, CheckpointGate)
end

-- `lit` : 0 éteint, jusqu'à RINGS + 1 allumé, RINGS + 2 franchi.
function CheckpointGate._light(self: CheckpointGate, lit: number)
	if lit == self._lit then
		return
	end
	if lit == RINGS + 2 and self._lit > 0 then
		self._confetti:Emit(50)
	end
	self._lit = lit
	local color = if lit == RINGS + 2 then PASSED else ON
	self._line.Color = color
	for i, parts in self._lights do
		for _, p in parts do
			p.Color = if i <= lit then color else OFF
			p.Material = if i <= lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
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
	local ahead = z - gateZ
	self:_light(if ahead <= 0 then RINGS + 2 else math.floor(math.clamp((LIGHT_FROM - ahead) / (LIGHT_FROM - LIGHT_TO), 0, 1) * (RINGS + 1)))
	self._model:PivotTo(bendCFrame(CFrame.new(0, RunConfig.FloorTop, gateZ), z))
end

function CheckpointGate.Destroy(self: CheckpointGate)
	self._model:Destroy()
end

return CheckpointGate
