--!strict
-- Pièces de course côté client (IMP-033) : affichage, animation, ramassage. Client uniquement.
--
-- Les pièces d'un segment sont calculées par CoinGenerator (identiques sur le serveur) quand le
-- segment est installé, et retirées avec lui. Modèles recyclés (réserve), jamais détruits.
--
-- Animation : les pièces proches (SpinRange) tournent et sont placées chaque image ; les plus
-- lointaines sont placées une image sur quatre, sans rotation ; au-delà de DrawRange ou derrière
-- le joueur, elles sont rangées hors de vue. Toutes reçoivent la courbure du monde (bendCFrame) et
-- sont déplacées en un seul appel workspace:BulkMoveTo.
--
-- Ramassage : contact entre la pièce (PickupRadius) et la boîte du personnage. Les identifiants
-- ramassés sont envoyés au serveur par lots (SendInterval), qui les valide et tient le compte
-- officiel (attribut RunCoins). Le compteur affiché est celui du client (immédiat).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.LihFolk.Net)
local Signal = require(ReplicatedStorage.LihFolk.Signal)
local CoinConfig = require(ReplicatedStorage.Shared.Run.CoinConfig)
local CoinGenerator = require(ReplicatedStorage.Shared.Run.CoinGenerator)
local Fork = require(ReplicatedStorage.Shared.Run.Fork)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local SegmentManager = require(script.Parent.SegmentManager)

type Segment = SegmentManager.Segment

type Entry = {
	Id: number,
	Model: Model,
	Parts: { BasePart },
	X: number,
	Y: number, -- hauteur du centre au-dessus du sol
	Z: number,
	Phase: number,
	CollectedAt: number?, -- animation de ramassage
	Parked: boolean,
}

local CoinManager = {}
CoinManager.__index = CoinManager

export type CoinManager = typeof(setmetatable(
	{} :: {
		Count: number, -- pièces ramassées pendant la course (compteur client)
		Collected: Signal.Signal, -- (total)
		_container: Folder,
		_pool: { Model },
		_partsOf: { [Model]: { BasePart } }, -- pièces du modèle, dans l'ordre de RELS
		_bySegment: { [Segment]: { Entry } },
		_taken: { [number]: boolean }, -- identifiants déjà ramassés pendant cette course
		_pending: { number },
		_sendClock: number,
		_seed: number?,
		_frame: number,
		_time: number,
		_parts: { BasePart },
		_cframes: { CFrame },
	},
	CoinManager
))

-- Repère local de chaque pièce du modèle (centre de la pièce = origine, face vers -Z).
local RELS: { CFrame } = {}

local function part(model: Model, size: Vector3, color: Color3, material: Enum.Material, shape: Enum.PartType?): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = model
	return p
end

-- Pièce dorée : disque, liseré lumineux et « G » en relief (blocs qui traversent le disque : le
-- symbole se voit des deux côtés pendant la rotation).
local function buildCoin(): (Model, { BasePart })
	local model = Instance.new("Model")
	model.Name = "Coin"
	local d, t = CoinConfig.Diameter, CoinConfig.Thickness
	local parts = {}
	local defs: { { any } } = {}
	local turn = CFrame.Angles(0, math.pi / 2, 0) -- axe du cylindre (X) vers Z : face vers le joueur
	table.insert(defs, { Vector3.new(t * 0.7, d + 0.25, d + 0.25), CoinConfig.RimColor, Enum.Material.Neon, Enum.PartType.Cylinder, turn })
	table.insert(defs, { Vector3.new(t, d, d), CoinConfig.Color, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder, turn })
	-- « G » : barre haute, barre gauche, barre basse, montant droit bas, barre intérieure.
	local s, w, depth = d * 0.27, d * 0.11, t + 0.14
	local symbol = {
		{ Vector3.new(s * 2, w, depth), CFrame.new(0, s, 0) },
		{ Vector3.new(w, s * 2 + w, depth), CFrame.new(-s, 0, 0) },
		{ Vector3.new(s * 2, w, depth), CFrame.new(0, -s, 0) },
		{ Vector3.new(w, s + w, depth), CFrame.new(s, -s / 2, 0) },
		{ Vector3.new(s * 0.9, w, depth), CFrame.new(s * 0.55, 0, 0) },
	}
	for _, g in symbol do
		table.insert(defs, { g[1], CoinConfig.SymbolColor, Enum.Material.SmoothPlastic, nil, g[2] })
	end
	local first = #RELS == 0
	for _, def in defs do
		table.insert(parts, part(model, def[1], def[2], def[3], def[4]))
		if first then
			table.insert(RELS, def[5])
		end
	end
	model.PrimaryPart = parts[2]
	for _, p in parts do
		p.CFrame = RunConfig.ParkingCFrame
	end
	return model, parts
end

function CoinManager.new(parent: Instance): CoinManager
	local container = Instance.new("Folder")
	container.Name = "RunCoins"
	container.Parent = parent
	return setmetatable({
		Count = 0,
		Collected = Signal.new(),
		_container = container,
		_pool = {},
		_partsOf = {},
		_bySegment = {},
		_taken = {},
		_pending = {},
		_sendClock = 0,
		_seed = nil,
		_frame = 0,
		_time = 0,
		_parts = {},
		_cframes = {},
	}, CoinManager)
end

-- Nouvelle course (nil : hors course, aucune pièce).
function CoinManager.startRun(self: CoinManager, seed: number?)
	self:clear()
	self._seed = seed
	self.Count = 0
	table.clear(self._taken)
	table.clear(self._pending)
end

function CoinManager._take(self: CoinManager): (Model, { BasePart })
	local model = table.remove(self._pool)
	if model then
		return model, self._partsOf[model]
	end
	local fresh, parts = buildCoin()
	fresh.Parent = self._container
	self._partsOf[fresh] = parts
	return fresh, parts
end

function CoinManager.load(self: CoinManager, segment: Segment)
	local seed = self._seed
	if not seed or self._bySegment[segment] then
		return
	end
	local plan = segment.Plan
	local L = RunConfig.segmentLength()
	local startZ = RunConfig.segmentStartZ(plan.Index)
	local entries = {}
	for _, coin in CoinGenerator.coinsFor(seed, plan) do
		if self._taken[coin.Id] then
			continue
		end
		local shift = if coin.Side and plan.Fork then coin.Side * Fork.offsetAt(plan.Fork, plan.Index * L + coin.Offset) else 0
		local model, parts = self:_take()
		table.insert(entries, {
			Id = coin.Id,
			Model = model,
			Parts = parts,
			X = RunConfig.laneX(coin.Lane) + shift,
			Y = coin.Height,
			Z = startZ - coin.Offset,
			Phase = (coin.Id % 7) * 0.45,
			CollectedAt = nil,
			Parked = false,
		})
	end
	self._bySegment[segment] = entries
end

function CoinManager._park(self: CoinManager, entry: Entry)
	if entry.Parked then
		return
	end
	entry.Parked = true
	for _, p in entry.Parts do
		table.insert(self._parts, p)
		table.insert(self._cframes, RunConfig.ParkingCFrame)
		p.Transparency = 0
	end
end

function CoinManager.unload(self: CoinManager, segment: Segment)
	local entries = self._bySegment[segment]
	if not entries then
		return
	end
	self._bySegment[segment] = nil
	for _, entry in entries do
		entry.Parked = false
		self:_park(entry)
		table.insert(self._pool, entry.Model)
	end
	self:_flush()
end

function CoinManager.clear(self: CoinManager)
	for segment in self._bySegment do
		self:unload(segment)
	end
end

function CoinManager._flush(self: CoinManager)
	if #self._parts > 0 then
		workspace:BulkMoveTo(self._parts, self._cframes, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(self._parts)
		table.clear(self._cframes)
	end
end

-- Envoi groupé des pièces ramassées (le serveur tient le compte officiel).
function CoinManager._send(self: CoinManager, force: boolean?)
	if #self._pending == 0 or (not force and self._time - self._sendClock < CoinConfig.SendInterval) then
		return
	end
	self._sendClock = self._time
	local batch = {}
	for i = 1, math.min(#self._pending, 40) do
		batch[i] = self._pending[i]
	end
	for _ = 1, #batch do
		table.remove(self._pending, 1)
	end
	Net.Send("RunCoinPickup", batch)
end

export type Runner = { X: number, Y: number, Z: number, Sliding: boolean }

-- À appeler chaque image pendant la course, après le monde courbé.
function CoinManager.update(self: CoinManager, dt: number, runner: Runner, bendCFrame: (CFrame, number) -> CFrame)
	self._time += dt
	self._frame += 1
	local z0 = runner.Z
	local floor = RunConfig.FloorTop
	local spin = self._time * CoinConfig.SpinSpeed
	local hw = RunConfig.CharacterHalfWidth + CoinConfig.PickupRadius
	local hd = RunConfig.CharacterHalfDepth + CoinConfig.PickupRadius
	local top = runner.Y + (if runner.Sliding then RunConfig.SlideHeight else RunConfig.StandHeight) + CoinConfig.PickupRadius
	local bottom = runner.Y - CoinConfig.PickupRadius
	local parts, cframes = self._parts, self._cframes
	for _, entries in self._bySegment do
		for _, e in entries do
			local ahead = z0 - e.Z -- > 0 : devant le joueur
			if e.CollectedAt then
				-- Ramassée : monte, tourne vite et s'efface, puis rangée.
				local u = (self._time - e.CollectedAt) / CoinConfig.CollectTime
				if u >= 1 then
					self:_park(e)
				else
					local flat = CFrame.new(e.X, floor + e.Y + u * 3.5, e.Z) * CFrame.Angles(0, spin * 4, 0)
					local cf = bendCFrame(flat, z0)
					for i, p in e.Parts do
						p.Transparency = u
						table.insert(parts, p)
						table.insert(cframes, cf * RELS[i])
					end
				end
				continue
			end
			if ahead < -12 or ahead > CoinConfig.DrawRange then
				self:_park(e)
				continue
			end
			-- Ramassage par contact.
			if math.abs(ahead) < hd and math.abs(e.X - runner.X) < hw and e.Y < top and e.Y > bottom then
				e.CollectedAt = self._time
				self._taken[e.Id] = true
				self.Count += CoinConfig.Value
				table.insert(self._pending, e.Id)
				self.Collected:Fire(self.Count)
				continue
			end
			local near = ahead < CoinConfig.SpinRange
			if near or e.Parked or (self._frame + e.Id) % 4 == 0 then
				e.Parked = false
				local flat = CFrame.new(e.X, floor + e.Y, e.Z)
				if near then
					flat *= CFrame.Angles(0, spin + e.Phase, 0)
				end
				local cf = bendCFrame(flat, z0)
				for i, p in e.Parts do
					table.insert(parts, p)
					table.insert(cframes, cf * RELS[i])
				end
			end
		end
	end
	self:_flush()
	self:_send()
end

-- Fin de course : derniers ramassages envoyés, pièces rangées.
function CoinManager.finish(self: CoinManager)
	self:_send(true)
	self:startRun(nil)
end

function CoinManager.Destroy(self: CoinManager)
	self:clear()
	self.Collected:DisconnectAll()
	self._container:Destroy()
end

return CoinManager
