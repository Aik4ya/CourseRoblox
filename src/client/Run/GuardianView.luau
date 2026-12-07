--!strict
-- Gardien provisoire (IMP-043) : blocs simples, visibles seulement par le coureur. Client uniquement.
--
-- Sa position est la vraie distance de GuardianPursuit, mesurée au bout des mains. Les bras passent de
-- chaque côté du joueur, bas (ils ne cachent pas les voies devant) ; le corps reste toujours derrière la
-- caméra (ARM > recul maximal de la caméra). Bifurcation : il garde la piste choisie par le joueur
-- jusqu'à ce qu'il en sorte lui-même.
--
-- Tête (IMP-045) : quand il est tout près (LUNGE_GAP), elle se penche en avant d'un côté du joueur,
-- tournée vers lui, au-dessus de la hauteur de la caméra : elle ne cache que le ciel et le décor. Elle
-- choisit le côté du centre de la piste (jamais dans les arbres) et repasse par l'arrière pour en changer.
--
-- Bifurcation (IMP-087) : la caméra suit le joueur avec un retrait vers le centre du monde, donc la tête se retrouvait
-- presque au milieu de l'écran. Elle y garde au moins FORK_CLEAR studs de côté avec la caméra.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fork = require(ReplicatedStorage.Shared.Run.Fork)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)

local GuardianView = {}
GuardianView.__index = GuardianView

export type GuardianView = typeof(setmetatable(
	{} :: {
		X: number,
		_model: Model, -- corps et bras
		_head: Model,
		_neck: { BasePart },
		_root: Folder,
		_lunge: number, -- 0 = tête au repos, 1 = penchée
		_lean: number, -- côté de la tête, -1 → 1
		_leanTo: number,
		_push: number, -- studs ajoutés sur le côté (bifurcation)
		_zone: Fork.Zone?, -- bifurcation suivie
		_side: number,
	},
	GuardianView
))

local ARM = 26 -- longueur des bras devant le corps
local ARM_X = 14
local MAX_OFFSET = 12 -- suit le joueur sur le côté, sans sortir du couloir libre
local HEAD_REST = Vector3.new(0, 21, ARM + 6)
local HEAD_LUNGE = Vector3.new(20, 18, 12)
local FORK_CLEAR = 23 -- studs entre la caméra et la tête ; 18 à 25 hors bifurcation
local PUSH_SPEED = 30 -- studs/s
local NECK_FROM = Vector3.new(0, 13, ARM + 5)
local LUNGE_GAP = { 20, 6 } -- studs : début et fin du mouvement
local SIDE_SPEED = 30 -- studs/s au plus sur le côté

function GuardianView.new(parent: Instance): GuardianView
	local root = Instance.new("Folder")
	root.Name = "Guardian"
	local model, head = Instance.new("Model"), Instance.new("Model")
	model.Name, head.Name = "Body", "Head"
	model.Parent, head.Parent = root, root
	local bark, dark, eye = Color3.fromRGB(96, 66, 44), Color3.fromRGB(64, 44, 32), Color3.fromRGB(255, 80, 50)
	local function block(into: Instance, name: string, size: Vector3, position: Vector3, color: Color3, material: Enum.Material?): BasePart
		return PartUtil.makeDecor({ Name = name, Size = size, CFrame = CFrame.new(position), Color = color, Material = material }, into)
	end
	block(model, "Torso", Vector3.new(22, 16, 14), Vector3.new(0, 8, ARM + 7), bark)
	block(head, "Skull", Vector3.new(14, 10, 12), Vector3.zero, dark)
	local neck = {}
	for k = 1, 3 do
		neck[k] = block(root, "Neck", Vector3.new(7, 7, 7), Vector3.zero, bark)
	end
	for _, s in { -1, 1 } do
		block(head, "Eye", Vector3.new(3, 3, 1), Vector3.new(s * 3.5, 1, -6), eye, Enum.Material.Neon)
		block(model, "Arm", Vector3.new(3.5, 3, ARM), Vector3.new(s * ARM_X, 1.8, ARM / 2 + 3), bark)
		block(model, "Hand", Vector3.new(5, 3.6, 6), Vector3.new(s * ARM_X, 2, 3), dark)
	end
	model.WorldPivot, head.WorldPivot = CFrame.identity, CFrame.identity
	root.Parent = parent
	return setmetatable({ X = 0, _model = model, _head = head, _neck = neck, _root = root, _lunge = 0, _lean = 1, _leanTo = 1, _push = 0, _zone = nil, _side = 0 }, GuardianView)
end

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

function GuardianView._poseHead(self: GuardianView, dt: number, base: CFrame, gap: number, offset: number)
	local lunge = smooth((LUNGE_GAP[1] - gap) / (LUNGE_GAP[1] - LUNGE_GAP[2]))
	self._lunge += (lunge - self._lunge) * math.min(1, dt * 5)
	if math.abs(offset) > 8 then
		self._leanTo = -math.sign(offset)
	end
	self._lean += math.clamp(self._leanTo - self._lean, -4 * dt, 4 * dt)
	local u = self._lunge * smooth(math.abs(self._lean))
	local side = if self._lean < 0 then -1 else 1
	local push = 0
	if self._zone then
		push = math.max(0, FORK_CLEAR - side * (base.X + side * HEAD_LUNGE.X - workspace.CurrentCamera.CFrame.X))
	end
	-- Tête à l'arrière (changement de côté) : bonne place tout de suite, rien ne se voit.
	self._push = if u < 0.1 then push else self._push + math.clamp(push - self._push, -PUSH_SPEED * dt, PUSH_SPEED * dt)
	local position = HEAD_REST:Lerp(Vector3.new(side * (HEAD_LUNGE.X + self._push), HEAD_LUNGE.Y, HEAD_LUNGE.Z), u)
	local look = (position + Vector3.new(0, 0, -20)):Lerp(Vector3.new(0, 6, 6), u) -- vers le joueur
	self._head:PivotTo(base * CFrame.lookAt(position, look))
	for k, part in self._neck do
		part.CFrame = base * CFrame.new(NECK_FROM:Lerp(position, (k - 0.5) / #self._neck))
	end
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
	local base = CFrame.new(self.X, RunConfig.FloorTop, z)
	self._model:PivotTo(base)
	self:_poseHead(dt, base, z - runnerZ, runnerX - runnerCenter)
end

function GuardianView.Destroy(self: GuardianView)
	self._root:Destroy()
end

return GuardianView
