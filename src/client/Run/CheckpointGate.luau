--!strict
-- Arche de checkpoint (IMP-152, à la place du portique provisoire d'IMP-042), à la limite exacte de la zone. Client uniquement.
-- Une seule arche voxel commune à toutes les zones (art/blender/checkpoint_props.py), déplacée de checkpoint en
-- checkpoint et courbée comme le parcours. Rien sous 34 studs au-dessus du couloir (Jetpack à 28). Ses bandeaux,
-- son médaillon et ses drapeaux prennent la couleur de la zone qu'on quitte. À l'approche, ses lanternes
-- s'allument de bas en haut, puis celles du linteau ; au passage, tout devient vert et des confettis tombent (IMP-138).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CheckpointProps = require(ReplicatedStorage.Shared.Run.CheckpointProps)
local Difficulty = require(ReplicatedStorage.Shared.Run.Difficulty)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)

local CheckpointGate = {}
CheckpointGate.__index = CheckpointGate

export type CheckpointGate = typeof(setmetatable(
	{} :: {
		_model: Model,
		_parked: boolean,
		_lights: { { BasePart } },
		_accent: { BasePart },
		_zone: number,
		_line: BasePart,
		_confetti: ParticleEmitter,
		_lit: number,
	},
	CheckpointGate
))

local VIEW = 900 -- studs devant
local BEHIND = 40
local OFF, ON, PASSED = Color3.fromRGB(95, 110, 130), Color3.fromRGB(90, 230, 255), Color3.fromRGB(130, 255, 90)
local RINGS = 5 -- lanternes par tour ; celles du linteau s'allument en dernier
local LIGHT_FROM, LIGHT_TO = 95, 20 -- studs avant la ligne
local ACCENT = Color3.fromRGB(255, 0, 255) -- couleur réservée dans les données voxel
-- Couleur de la zone qu'on quitte ; au-delà, l'or.
local ZONE_COLORS: { Color3 } = {
	Color3.fromRGB(88, 190, 72), -- forêt verdoyante
	Color3.fromRGB(240, 168, 58), -- désert
	Color3.fromRGB(232, 86, 40), -- terres volcaniques
	Color3.fromRGB(150, 98, 196), -- désert de cendres
	Color3.fromRGB(70, 160, 210), -- hautes terres rocheuses
	Color3.fromRGB(46, 150, 110), -- forêt montagneuse
	Color3.fromRGB(110, 196, 250), -- montagnes enneigées
	Color3.fromRGB(56, 104, 222), -- royaume de glace
	Color3.fromRGB(214, 146, 64), -- ruines dégelées
	Color3.fromRGB(36, 178, 96), -- jungle antique
}
local DEFAULT_COLOR = Color3.fromRGB(242, 200, 74)

function CheckpointGate.new(parent: Instance): CheckpointGate
	local model = VoxelModel.build(CheckpointProps.CheckpointArch, 1, CFrame.identity, parent, { CanCollide = false, CastShadow = true })
	model.Name = "CheckpointGate"
	local lights: { { BasePart } } = {}
	for i = 1, RINGS + 1 do
		lights[i] = {}
	end
	local accent: { BasePart } = {}
	for _, part in model:GetDescendants() do
		if not part:IsA("BasePart") then
			continue
		end
		if part.Material == Enum.Material.Neon then
			-- Lanternes des tours (|x| >= 33), de bas en haut ; le reste est au linteau.
			local p = part.Position
			local i = if math.abs(p.X) >= 33 then math.clamp(math.floor((p.Y - 8) / 6) + 1, 1, RINGS) else RINGS + 1
			table.insert(lights[i], part)
		elseif part.Color == ACCENT then
			table.insert(accent, part)
		end
	end
	local line = PartUtil.makeDecor({ Name = "Line", Size = Vector3.new(RunConfig.trackHalfWidth() * 2, 0.2, 3), CFrame = CFrame.new(0, 0.1, 0), Color = ON, Material = Enum.Material.Neon }, model)
	local source = PartUtil.makeDecor({ Name = "Confetti", Size = Vector3.new(RunConfig.trackHalfWidth() * 2 + 6, 1, 1), CFrame = CFrame.new(0, 30, -8), Color = ON, Transparency = 1 }, model)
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
	local gate = setmetatable({ _model = model, _parked = true, _lights = lights, _accent = accent, _zone = 0, _line = line, _confetti = confetti, _lit = -1 }, CheckpointGate)
	gate:_light(0)
	return gate
end

-- Bandeaux, médaillon et drapeaux à la couleur de la zone `zone`.
function CheckpointGate._paint(self: CheckpointGate, zone: number)
	if zone == self._zone then
		return
	end
	self._zone = zone
	local color = ZONE_COLORS[zone] or DEFAULT_COLOR
	for _, part in self._accent do
		part.Color = color
	end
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
	local zone, _, finish = Difficulty.zoneAt(behind)
	local gateZ = RunConfig.StartLineZ - finish * RunConfig.StudsPerMeter
	if z - gateZ > VIEW then
		if not self._parked then
			self._parked = true
			self._model:PivotTo(RunConfig.ParkingCFrame)
		end
		return
	end
	self._parked = false
	self:_paint(zone)
	local ahead = z - gateZ
	self:_light(if ahead <= 0 then RINGS + 2 else math.floor(math.clamp((LIGHT_FROM - ahead) / (LIGHT_FROM - LIGHT_TO), 0, 1) * (RINGS + 1)))
	self._model:PivotTo(bendCFrame(CFrame.new(0, RunConfig.FloorTop, gateZ), z))
end

function CheckpointGate.Destroy(self: CheckpointGate)
	self._model:Destroy()
end

return CheckpointGate
