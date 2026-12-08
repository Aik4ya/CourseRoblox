--!strict
-- Chargement, recyclage et retrait des segments (IMP-008). Client uniquement.
--
-- Tout est réutilisé : socles, décors et obstacles sont rangés dans des réserves (pools) par
-- biome, variante et type. Un segment retiré n'est pas détruit : ses modèles retournent dans
-- leur réserve, déplacés hors de vue (RunConfig.ParkingCFrame).
--
-- Mémoire (IMP-037) : les réserves des biomes quittés (trim) et les modèles de bifurcation, qui ne
-- servent qu'une fois par course, sont détruits petit à petit (DESTROY_BATCH instances par image).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BiomeManager = require(ReplicatedStorage.Shared.Run.BiomeManager)
local CollisionConfig = require(ReplicatedStorage.Shared.Run.CollisionConfig)
local Fork = require(ReplicatedStorage.Shared.Run.Fork)
local ObstacleGenerator = require(ReplicatedStorage.Shared.Run.ObstacleGenerator)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)

type SegmentPlan = ObstacleGenerator.SegmentPlan

export type ActiveObstacle = {
	Kind: string,
	Category: string?, -- IMP-030 : "Physical" (recul, par défaut) | "Ground" (ralentissement)
	MinX: number,
	MaxX: number,
	FrontZ: number, -- face avant (z le plus grand)
	BackZ: number,
	Height: number?,
	Bottom: number?,
	-- Rocher roulant (IMP-014) : FrontZ / BackZ suivent la position du joueur (rollShiftAt).
	RestFrontZ: number?, -- face avant au repos (z monde)
	RollSpeed: number?,
	RollTrigger: number?, -- distance joueur → face avant au repos où le rocher se met à rouler
	RollMax: number?, -- course maximale
	RunSpeed: number?, -- vitesse du joueur prévue sur ce segment (IMP-019)
	Scale: number?, -- distances d'alerte étirées comme le segment (IMP-019)
}

-- Obstacle animé (IMP-014) : rocher roulant (déplacé chaque image) ou geyser (jet affiché à l'approche).
export type Dynamic = {
	Kind: string, -- "Roll" | "Geyser" | "Fall" | "Emerge"
	Model: Model,
	X: number,
	Box: ActiveObstacle,
	Radius: number,
	Jets: { BasePart },
	Erupted: boolean?,
	Preps: { BasePart }?, -- volcan (IMP-018) : pièces allumées à PrepDistance
	Prepped: boolean?,
	Rock: Model?, -- roche qui tombe / rocher qui émerge
}

export type Segment = {
	Index: number,
	Plan: SegmentPlan,
	Shell: Model,
	Decor: Model,
	Obstacles: { Model },
	Hitboxes: { ActiveObstacle },
	Dynamics: { Dynamic },
}

local DESTROY_BATCH = 40 -- instances détruites par image (IMP-037)

local SegmentManager = {}
SegmentManager.__index = SegmentManager

export type SegmentManager = typeof(setmetatable(
	{} :: {
		Container: Folder,
		_pools: { [string]: { Model } },
		_trash: { Model }, -- modèles à détruire petit à petit
		_emptying: boolean,
		_created: number,
	},
	SegmentManager
))

function SegmentManager.new(parent: Instance): SegmentManager
	local container = Instance.new("Folder")
	container.Name = "RunTrack"
	container.Parent = parent
	return setmetatable({ Container = container, _pools = {}, _trash = {}, _emptying = false, _created = 0 }, SegmentManager)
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

-- Détruit les modèles en attente, par lots : un gros décor détruit d'un coup coûte jusqu'à 10 ms.
function SegmentManager._emptyTrash(self: SegmentManager)
	if self._emptying or #self._trash == 0 then
		return
	end
	self._emptying = true
	task.spawn(function()
		while #self._trash > 0 do
			local model = table.remove(self._trash) :: Model
			for i, d in model:GetDescendants() do
				if i % DESTROY_BATCH == 1 then
					RunService.Heartbeat:Wait()
				end
				d:Destroy()
			end
			model:Destroy()
		end
		self._emptying = false
	end)
end

-- Libère les réserves des biomes absents de `keep` (identifiants de biome).
function SegmentManager.trim(self: SegmentManager, keep: { [string]: boolean })
	for key, pool in self._pools do
		if not keep[string.split(key, ":")[1]] then
			table.move(pool, 1, #pool, #self._trash + 1, self._trash)
			self._pools[key] = nil
		end
	end
	self:_emptyTrash()
end

function SegmentManager._give(self: SegmentManager, model: Model)
	local key = model:GetAttribute("PoolKey") :: string
	model:PivotTo(RunConfig.ParkingCFrame)
	if string.find(key, ":Fork", 1, true) then
		table.insert(self._trash, model) -- propre à un seul segment de la course
		self:_emptyTrash()
		return
	end
	local pool = self._pools[key]
	if not pool then
		pool = {}
		self._pools[key] = pool
	end
	table.insert(pool, model)
end

-- Décalage d'un rocher roulant (studs vers le joueur, +Z) quand le joueur est en `z`. Fonction de la
-- seule position du joueur (pas du temps) : même résultat à chaque image, sans dérive. Le rocher part
-- quand le joueur est à RollTrigger studs, et atteint son point de rencontre (décalage RollShift) au
-- moment exact où le joueur y arrive, à vitesse constante (RunConfig.Speed).
function SegmentManager.rollShiftAt(box: ActiveObstacle, z: number): number
	local progress = ((box.RestFrontZ :: number) + (box.RollTrigger :: number)) - z
	return math.clamp(progress * (box.RollSpeed :: number) / (box.RunSpeed or RunConfig.Speed), 0, box.RollMax :: number)
end

-- Installe le segment décrit par `plan`.
function SegmentManager.load(self: SegmentManager, plan: SegmentPlan, withObstacles: boolean): Segment
	local def = BiomeManager.getDef(plan.BiomeId)
	assert(def, `SegmentManager : biome « {plan.BiomeId} » non construit`)
	local L = RunConfig.segmentLength()
	local startZ = RunConfig.segmentStartZ(plan.Index)
	local center = CFrame.new(0, RunConfig.FloorTop, startZ - L / 2)

	-- Bifurcation (IMP-016) : socle et décor propres à chaque segment de la zone.
	local zone = plan.Fork
	local shell = if zone
		then self:_take(`{def.Id}:ForkShell{plan.Index}`, function()
			return Fork.buildShell((def :: any).Colors, zone, plan.Index, (def :: any).decorateFork, (def :: any).FloorTexture, (def :: any).FloorTint)
		end)
		else self:_take(def.Id .. ":Shell", def.buildShell)
	shell:PivotTo(center)
	-- Décor : celui du biome du segment, ou celui du biome qui arrive pour une transition (IMP-014).
	local decorDef = if plan.DecorBiome then BiomeManager.getDef(plan.DecorBiome) else def
	assert(decorDef, `SegmentManager : biome de décor « {plan.DecorBiome} » non construit`)
	local decor = if zone
		then self:_take(`{decorDef.Id}:ForkDecor{plan.Index}`, function()
			local model = decorDef.buildDecor(plan.Decor)
			Fork.shiftDecor(model, zone, plan.Index)
			return model
		end)
		else self:_take(decorDef.Id .. ":Decor" .. plan.Decor, function()
			return decorDef.buildDecor(plan.Decor)
		end)
	-- Décor retourné de 180° une fois sur deux : deux fois plus de variété pour le même coût.
	decor:PivotTo(if plan.Mirrored then center * CFrame.Angles(0, math.pi, 0) else center)

	local segment: Segment = { Index = plan.Index, Plan = plan, Shell = shell, Decor = decor, Obstacles = {}, Hitboxes = {}, Dynamics = {} }
	if withObstacles then
		local half = RunConfig.LaneWidth / 2
		for _, o in plan.Obstacles do
			local span = o.LaneTo - o.LaneFrom + 1
			local model = self:_take(`{def.Id}:{o.Type}:{span}`, function()
				return def.buildObstacle(o.Type, span, Random.new(plan.Index * 31 + o.LaneFrom))
			end)
			-- Piste de bifurcation : décalée de son écart latéral (constant sur la portion parallèle).
			local shift = if o.Side and zone then o.Side * Fork.offsetAt(zone, plan.Index * L + o.Offset) else 0
			local x = (RunConfig.laneX(o.LaneFrom) + RunConfig.laneX(o.LaneTo)) / 2 + shift
			local frontZ = startZ - o.Offset
			local box: ActiveObstacle = {
				Kind = o.Kind,
				Category = CollisionConfig.categoryOf(def.Id, o.Type),
				MinX = RunConfig.laneX(o.LaneFrom) - half + 0.5 + shift,
				MaxX = RunConfig.laneX(o.LaneTo) + half - 0.5 + shift,
				FrontZ = frontZ,
				BackZ = frontZ - o.Depth,
				Height = o.Height,
				Bottom = o.Bottom,
				Scale = plan.Scale,
			}
			if o.RollShift and o.RollSpeed then
				-- Au repos RollShift studs plus loin ; pivot du modèle au centre de la boule.
				local rest = frontZ - o.RollShift
				local radius = (o.Height or o.Depth) / 2
				box.RestFrontZ = rest
				box.RollSpeed = o.RollSpeed
				-- Vitesse du joueur sur ce segment (IMP-019) : le rocher arrive toujours au rendez-vous.
				local runSpeed = RunConfig.Speed * plan.Scale
				box.RunSpeed = runSpeed
				box.RollTrigger = o.RollShift * (runSpeed + o.RollSpeed) / o.RollSpeed
				box.RollMax = o.RollShift + 60 -- continue de rouler derrière le joueur, puis s'arrête
				box.FrontZ, box.BackZ = rest, rest - o.Depth
				model:SetAttribute("Dynamic", true) -- exclu du monde courbé : courbé par TrackGenerator.animate
				model:PivotTo(CFrame.new(x, RunConfig.FloorTop + radius, rest - o.Depth / 2))
				table.insert(segment.Dynamics, { Kind = "Roll", Model = model, X = x, Box = box, Radius = radius, Jets = {} })
			elseif o.Fall or o.Emerge then
				-- Roche qui tombe (IMP-018) / rocher qui émerge (IMP-020) : modèle entier exclu du monde
				-- courbé, placé chaque image.
				local rock = model:FindFirstChild("Rock") :: Model
				model:SetAttribute("Dynamic", true)
				model:PivotTo(CFrame.new(x, RunConfig.FloorTop, frontZ))
				table.insert(segment.Dynamics, { Kind = if o.Emerge then "Emerge" else "Fall", Model = model, X = x, Box = box, Radius = (o.Height or o.Depth) / 2, Jets = {}, Rock = rock })
			else
				model:PivotTo(CFrame.new(x, RunConfig.FloorTop, frontZ))
				if o.Erupt then
					local jets, preps = {}, {}
					for _, d in model:GetDescendants() do
						if d:IsA("BasePart") and (d.Name == "Jet" or d.Name == "Prep") then
							d.Transparency = 1 -- modèle recyclé : éteint
							table.insert(if d.Name == "Jet" then jets else preps, d)
						elseif d:IsA("ParticleEmitter") and d.Parent and d.Parent.Name == "Jet" then
							d.Enabled = false -- gerbe de sable (IMP-047) : éteinte aussi sur un modèle recyclé
						end
					end
					table.insert(segment.Dynamics, { Kind = "Geyser", Model = model, X = x, Box = box, Radius = 0, Jets = jets, Erupted = false, Preps = preps, Prepped = false })
				end
			end
			table.insert(segment.Obstacles, model)
			table.insert(segment.Hitboxes, box)
		end
		-- Voile de poussière (désert de cendres, IMP-020) : segments calmes hors bifurcation, posé au
		-- milieu du plus grand espace sans obstacle (jamais sur un obstacle).
		local buildVeil = (def :: any).buildVeil
		if buildVeil and plan.Calm and not zone then
			local veilDepth = (def :: any).VeilDepth :: number
			local spans = {}
			for _, o in plan.Obstacles do
				table.insert(spans, { o.Offset, o.Offset + o.Depth })
			end
			table.sort(spans, function(a, b)
				return a[1] < b[1]
			end)
			local cursor, best, bestAt = RunConfig.EdgeBuffer, 0, 0
			for _, s in spans do
				if s[1] - cursor > best then
					best, bestAt = s[1] - cursor, cursor
				end
				cursor = math.max(cursor, s[2])
			end
			if L - RunConfig.EdgeBuffer - cursor > best then
				best, bestAt = L - RunConfig.EdgeBuffer - cursor, cursor
			end
			if best >= veilDepth + 40 then
				local veil = self:_take(def.Id .. ":Veil", buildVeil)
				veil:PivotTo(CFrame.new(0, RunConfig.FloorTop, startZ - (bestAt + best / 2)))
				table.insert(segment.Obstacles, veil)
			end
		end
		-- Nez du ravin à la séparation : un mur sur la voie centrale du tronc (le modèle fait partie du
		-- socle). Seul un joueur resté au centre peut le heurter : les autres suivent déjà leur piste.
		if zone and zone.NoseIn >= plan.Index * L and zone.NoseIn < (plan.Index + 1) * L then
			local front = startZ - (zone.NoseIn - plan.Index * L)
			table.insert(segment.Hitboxes, { Kind = "Wall", MinX = -half + 0.5, MaxX = half - 0.5, FrontZ = front, BackZ = front - 12, Height = 6 })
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
	table.clear(segment.Dynamics)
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
	table.clear(self._trash)
end

return SegmentManager
