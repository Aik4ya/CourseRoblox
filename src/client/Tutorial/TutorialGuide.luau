--!strict
-- Guide du tutoriel (IMP-219) : un Gardien creux un peu plus grand, visible seulement par ce joueur, sans collision.
-- Il marche jusqu'à un but par un chemin calculé, attend le joueur s'il traîne, se tourne vers lui, montre du bras et
-- saute de joie. En course (IMP-220), il court à côté du joueur et saute par-dessus les obstacles, à la place donnée par TutorialController,
-- qui décide aussi où il va et ce qu'il dit.

local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureAnimator = require(script.Parent.Parent.Creatures.CreatureAnimator)
local CreatureModel = require(script.Parent.Parent.Creatures.CreatureModel)
local CreatureMotion = require(script.Parent.Parent.Animation.CreatureMotion)
local Sfx = require(script.Parent.Parent.Sfx)
local SpeechBubble = require(script.Parent.SpeechBubble)
local CreatureTemplates = require(script.Parent.Parent.Creatures.CreatureTemplates)

local TutorialGuide = {}
TutorialGuide.__index = TutorialGuide

local SPECIES = CreatureTemplates.First -- préparé avant les autres : il apparaît dès l'arrivée du joueur
local HEIGHT = 4.5 -- studs (3 dans le jeu)
local SPEED, HURRY = 21, 29 -- studs/s : un peu plus vite que le joueur (20) ; quand le joueur est passé devant
local WAIT_AT, RESUME_AT = 22, 14 -- studs : il s'arrête si le joueur est plus loin, et repart quand il revient
local NEAR_GOAL = 30 -- studs : si près du but, il finit sa route sans attendre
local TURN_SPEED = 9 -- rad/s
local ARRIVED = 1
local STRIDE = 2.2 -- cadence des pas, par rapport à une créature d'enclos (3 studs/s)
local RUN_STRIDE = 3.4 -- même chose en course
local JOY_TIME, JOY_HOPS = 1.5, 3
local BUBBLE_LIFT = 0.8 -- studs au-dessus de la tête
local POP_TIME = 0.3

export type TutorialGuide = typeof(setmetatable(
	{} :: {
		Arrived: boolean,
		Waiting: boolean, -- arrêté en route : le joueur est trop loin
		_folder: Instance,
		_model: Model,
		_actor: CreatureAnimator.Actor,
		_anchor: Part,
		_bubble: SpeechBubble.SpeechBubble,
		_at: Vector3,
		_yaw: number,
		_path: { Vector3 },
		_next: number,
		_goal: Vector3?,
		_target: Vector3?, -- ce qu'il montre du bras
		_point: number, -- 0 à 1
		_joy: number, -- temps depuis le début du saut de joie, -1 sinon
		_born: number,
		_full: number,
	},
	TutorialGuide
))

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

-- Sol sous `at`, ou `at` lui-même si rien n'est chargé.
local function ground(at: Vector3): Vector3
	local map = workspace:FindFirstChild("Map")
	if map then
		rayParams.FilterDescendantsInstances = { map }
		local hit = workspace:Raycast(at + Vector3.yAxis * 4, -Vector3.yAxis * 30, rayParams)
		if hit then
			return hit.Position
		end
	end
	return at
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function TutorialGuide.new(at: Vector3, parent: Instance): TutorialGuide
	local folder = Instance.new("Folder")
	folder.Name = "TutorialGuide"
	local model = CreatureModel.new(SPECIES, HEIGHT)
	model.Parent = folder
	local anchor = Instance.new("Part")
	anchor.Name = "BubbleAnchor"
	anchor.Size, anchor.Transparency, anchor.Anchored = Vector3.one * 0.1, 1, true
	anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = false, false, false
	anchor.Parent = folder
	local attachment = Instance.new("Attachment")
	attachment.Parent = anchor
	local self = setmetatable({
		Arrived = true,
		Waiting = false,
		_folder = folder,
		_model = model,
		_actor = CreatureAnimator.add(model, SPECIES, HEIGHT),
		_anchor = anchor,
		_bubble = SpeechBubble.new(attachment, folder),
		_at = ground(at),
		_yaw = 0,
		_path = {},
		_next = 1,
		_goal = nil,
		_target = nil,
		_point = 0,
		_joy = -1,
		_born = os.clock(),
		_full = model:GetScale(),
	}, TutorialGuide)
	self._actor.Held = true -- pas d'os pendant qu'il grandit
	self._actor.Overlay = function(pose: CreatureMotion.Pose)
		self:_gesture(pose)
	end
	folder.Parent = parent
	Sfx.play("Poof", 1, 0.4)
	return self
end

TutorialGuide.Height = HEIGHT

function TutorialGuide.position(self: TutorialGuide): Vector3
	return self._at
end

function TutorialGuide.say(self: TutorialGuide, text: string)
	self._bubble:say(text)
end

-- Montre `target` du bras quand il est à l'arrêt (nil : plus rien).
function TutorialGuide.point(self: TutorialGuide, target: Vector3?)
	self._target = target
end

function TutorialGuide.joy(self: TutorialGuide)
	self._joy = 0
	Sfx.play("Sparkle", 1.1, 0.35)
end

-- Va jusqu'à `goal` par un chemin libre. Chemin introuvable : tout droit (il n'a pas de collision).
function TutorialGuide.goTo(self: TutorialGuide, goal: Vector3)
	if self._goal and (self._goal - goal).Magnitude < 1 then
		return
	end
	self._goal = goal
	self._path, self._next = {}, 1
	self.Arrived = false
	task.spawn(function()
		local path = PathfindingService:CreatePath({ AgentRadius = 3, AgentHeight = 6, AgentCanJump = false })
		local ok = pcall(function()
			path:ComputeAsync(self._at + Vector3.yAxis, goal)
		end)
		if self._goal ~= goal then
			return -- autre but entre-temps
		end
		local points = {}
		if ok and path.Status == Enum.PathStatus.Success then
			for _, waypoint in path:GetWaypoints() do
				table.insert(points, waypoint.Position)
			end
		end
		table.insert(points, goal)
		self._path = points
	end)
end

-- Gestes ajoutés à la pose de marche ou de repos (décalages en briques, voir CreatureMotion).
function TutorialGuide._gesture(self: TutorialGuide, pose: CreatureMotion.Pose)
	local now = os.clock()
	local target = self._target
	if self._point > 0.01 and target then
		local toward = CFrame.new(self._at) * CFrame.Angles(0, self._yaw, 0)
		local to = toward:VectorToObjectSpace(flat(target - self._at))
		local side = if to.X >= 0 then "Right" else "Left"
		-- Le bras pend vers le bas : il tourne jusqu'à la direction voulue, un peu relevée, avec un petit va-et-vient.
		local aim = (to.Unit + Vector3.yAxis * (0.15 + 0.12 * math.sin(now * 6))).Unit
		local turn = CFrame.new(aim * 3) * CFrame.fromRotationBetweenVectors(-Vector3.yAxis, aim) -- écarté du corps, pour ne pas entrer dans la tête
		pose[`{side}Arm`] = (pose[`{side}Arm`] or CFrame.identity):Lerp(turn, self._point)
	end
	if self._joy >= 0 then
		local u = self._joy / JOY_TIME
		local hop = math.abs(math.sin(u * math.pi * JOY_HOPS))
		local up = math.sin(math.min(u * 6, 1, (1 - u) * 6) * math.pi / 2)
		pose.Body = CFrame.new(0, hop * 6, 0) * (pose.Body or CFrame.identity)
		for name, s in { RightArm = 1, LeftArm = -1 } do
			pose[name] = CFrame.new(s * up * 6, 0, 0) * CFrame.Angles(0, 0, s * up * (1.9 + 0.35 * math.sin(now * 18)))
		end
	end
end

-- À chaque image. `player` : position du joueur.
function TutorialGuide.step(self: TutorialGuide, dt: number, player: Vector3)
	local away = flat(player - self._at).Magnitude
	local waypoint = self._path[self._next]
	local moving = false
	local look = flat(player - self._at)
	if not self.Arrived and waypoint and self._joy < 0 then
		local goal = self._goal :: Vector3
		local ahead = flat(goal - player).Magnitude < flat(goal - self._at).Magnitude -- le joueur est devant lui
		local near = flat(goal - self._at).Magnitude < NEAR_GOAL
		self.Waiting = not ahead and not near and away > (if self.Waiting then RESUME_AT else WAIT_AT)
		if not self.Waiting then
			local left = (if ahead then HURRY else SPEED) * dt
			local before = self._at
			while waypoint and left > 0 do
				local to = flat(waypoint - self._at)
				if to.Magnitude <= left then
					left -= to.Magnitude
					self._at = Vector3.new(waypoint.X, self._at.Y, waypoint.Z)
					self._next += 1
					waypoint = self._path[self._next]
				else
					self._at += to.Unit * left
					left = 0
				end
			end
			self.Arrived = not waypoint or flat(goal - self._at).Magnitude < ARRIVED
			if self.Arrived then
				self.Waiting = false
			end
			local step = flat(self._at - before)
			if step.Magnitude > 0.001 then
				look = step
				moving = true
			end
		end
	end
	local floor = ground(self._at).Y -- même à l'arrêt : au retour d'une course, le sol du hub se charge après lui
	self._at = Vector3.new(self._at.X, self._at.Y + (floor - self._at.Y) * math.min(1, dt * 15), self._at.Z)
	local pointing = self._target ~= nil and flat(self._target - self._at).Magnitude > 3 and not moving
	self:_animate(dt, moving, STRIDE, pointing, look)
	self:_place(CFrame.new(self._at))
end

-- En course : à `at` (sa hauteur comprise : saut par-dessus un obstacle), tourné vers `look`. `speed` : 1 = pleine course.
-- Il peut montrer du bras en courant. Trop près du coureur pour que la courbure du parcours compte (RunConfig.BendStart).
function TutorialGuide.run(self: TutorialGuide, dt: number, at: Vector3, look: Vector3, speed: number)
	self._goal, self._path, self._next = nil, {}, 1
	self.Arrived, self.Waiting = true, false
	local rate = if at.Y > self._at.Y then 12 else 7 -- monte vite, retombe plus doucement
	self._at = Vector3.new(at.X, self._at.Y + (at.Y - self._at.Y) * math.min(1, dt * rate), at.Z)
	self:_animate(dt, speed > 0.05, RUN_STRIDE * math.max(speed, 0.3), self._target ~= nil, look)
	self:_place(CFrame.new(self._at))
end

function TutorialGuide._animate(self: TutorialGuide, dt: number, moving: boolean, pace: number, pointing: boolean, look: Vector3)
	self._actor.Walking = moving
	self._actor.Pace = pace
	pointing = pointing and self._joy < 0
	self._point = math.clamp(self._point + (if pointing then dt else -dt) * 5, 0, 1)
	if self._joy >= 0 then
		self._joy += dt
		if self._joy >= JOY_TIME then
			self._joy = -1
		end
	end
	if look.Magnitude > 0.1 then
		local turn = (math.atan2(-look.X, -look.Z) - self._yaw + math.pi) % (2 * math.pi) - math.pi
		self._yaw += math.clamp(turn, -TURN_SPEED * dt, TURN_SPEED * dt)
	end
end

function TutorialGuide._place(self: TutorialGuide, at: CFrame)
	local grow = math.min((os.clock() - self._born) / POP_TIME, 1)
	if self._actor.Held then
		self._model:ScaleTo(self._full * math.max(0.05, math.sin(grow * 2.1) / math.sin(2.1)))
		self._actor.Held = grow < 1
	end
	self._model:PivotTo(at * CFrame.Angles(0, self._yaw, 0))
	self._anchor.CFrame = CFrame.new(at.Position + Vector3.yAxis * (HEIGHT + BUBBLE_LIFT))
end

-- Disparaît dans un petit « pouf ».
function TutorialGuide.Destroy(self: TutorialGuide)
	self._goal = nil
	self._folder:Destroy()
	Sfx.play("Poof", 1, 0.4)
end

return TutorialGuide
