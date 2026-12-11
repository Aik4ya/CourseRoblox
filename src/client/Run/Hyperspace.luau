--!strict
-- Hyperespace du portail trou noir (IMP-195). Client uniquement ; règles et durées dans BlackHole, Secrète tirée par le serveur.
--
-- La scène est construite loin au-dessus de la piste, à la même distance : la course est en pause (RunnerController.warp),
-- le serveur voit le joueur immobile. Le joueur plane sur 5 voies × 3 hauteurs (saut = monter, glissade = descendre) ;
-- les débris (astéroïdes et comètes voxel de PortalProps) sortent du trou noir et foncent vers lui. À chaque vague, une case
-- libre reste à un pas de la précédente : il y a toujours un chemin. Une comète vise la case du joueur quand elle n'est pas
-- la case libre. Au bout de DodgeTime, la caisse cosmique arrive : il l'attrape, est projeté en arrière, se débat, puis la
-- lève (CatchTime). Toutes ses vies perdues : la caisse est perdue. `onDone(caught)` rend la main à RunController.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BlackHole = require(ReplicatedStorage.Shared.Run.BlackHole)
local PackFx = require(ReplicatedStorage.Shared.Fx.PackFx)
local PortalProps = require(ReplicatedStorage.Shared.Run.PortalProps)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local VfxPresets = require(ReplicatedStorage.Shared.Run.VfxPresets)
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)
local RunnerController = require(script.Parent.RunnerController)

local Hyperspace = {}
Hyperspace.__index = Hyperspace

local ALTITUDE = 1800 -- studs au-dessus de la piste
local LEVEL_GAP = 7 -- studs entre deux hauteurs
local SPEED = 150 -- studs/s des débris
local SPAWN_DEPTH = 420 -- studs devant le joueur : ils sortent du vortex
local WAVE_GAP = { 1.0, 0.62 } -- s entre deux vagues, du début à la fin
local BLOCKED = { 5, 10 } -- cases occupées par vague (sur 15), du début à la fin
local HIT_X, HIT_Y, HIT_DEPTH = RunConfig.LaneWidth * 0.5, 3.4, 3
local SAFE_TIME = 0.9 -- s sans touche après une touche
local MOVE_TIME = 0.16 -- s pour changer de case
local DEBRIS_SIZE = 6.5 -- studs
local CHEST_SIZE = 6 -- studs
local RING_COUNT, RING_RADIUS, RING_SPEED = 6, 46, 170
local TUNNEL = 560 -- studs : longueur parcourue par les anneaux avant de revenir
local STEEL = Color3.fromRGB(138, 144, 168) -- chaînes de la caisse (portal_props.py)
local NEBULA, PINK, CYAN = Color3.fromRGB(177, 76, 255), Color3.fromRGB(255, 79, 216), Color3.fromRGB(95, 242, 255)
local KINDS = { "Rock1", "Rock2", "Rock3" }

type Debris = { Root: BasePart, Kind: string, Lane: number, Level: number, Z: number, Spin: Vector3, Angle: Vector3, Done: boolean }

export type Hyperspace = typeof(setmetatable(
	{} :: {
		Runner: RunnerController.RunnerController,
		_onDone: (boolean) -> (),
		_folder: Folder,
		_gui: ScreenGui,
		_flash: Frame,
		_hearts: { Frame },
		_bar: Frame,
		_base: Vector3, -- centre de la case du bas, voie du milieu
		_t: number,
		_lane: number,
		_level: number,
		_x: number,
		_y: number,
		_hits: number,
		_safe: number,
		_shake: number,
		_nextWave: number,
		_safeCell: Vector2,
		_rng: Random,
		_debris: { Debris },
		_free: { [string]: { Debris } },
		_rings: { { Part: BasePart, Z: number } },
		_moved: { BasePart },
		_moves: { CFrame },
		_chest: BasePart,
		_chains: { BasePart },
		_chestFx: { ParticleEmitter },
		_lost: number?, -- s depuis la dernière vie perdue
		_finished: boolean,
		_restore: () -> (),
	},
	Hyperspace
))

-- Racine invisible ancrée, le modèle soudé dessus : un seul CFrame à écrire pour tout déplacer.
local function rig(model: Model, size: Vector3): BasePart
	local center = model:GetBoundingBox()
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Anchored, root.CanCollide, root.CanQuery, root.CanTouch, root.CastShadow = true, false, false, false, false
	root.Transparency = 1
	root.Size = size
	root.CFrame = center
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.Massless = false, false, false, false, true
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = root, d
			weld.Parent = root
		end
	end
	root.Parent = model
	model.PrimaryPart = root
	return root
end

local function voxel(name: string, size: number, parent: Instance): (Model, BasePart)
	local data = (PortalProps :: any)[name]
	local scale = size / math.max(data.Size.X, data.Size.Y, data.Size.Z)
	local model = VoxelModel.build(data, scale, CFrame.identity, parent, { CanCollide = false })
	return model, rig(model, data.Size * scale)
end

local function neon(parent: Instance, size: Vector3, color: Color3): BasePart
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Size, p.Color = size, color
	p.Parent = parent
	return p
end

local function ball(parent: Instance, size: number, color: Color3, material: Enum.Material, at: Vector3): Part
	local p = neon(parent, Vector3.one * size, color) :: Part
	p.Shape = Enum.PartType.Ball
	p.Material = material
	p.Position = at
	return p
end

local function invisible(parent: Instance, size: Vector3): BasePart
	local p = neon(parent, size, Color3.new())
	p.Transparency = 1
	return p
end

-- Cercle lumineux lisse : 4 Beams courbés en quarts de cercle (points de contrôle à 0,5523 × rayon), un large et doux,
-- un fin et vif. Tout tient sur une pièce invisible : la déplacer suffit.
local function halo(parent: Instance, radius: number, width: number, color: Color3): BasePart
	local part = invisible(parent, Vector3.one)
	local points = {}
	for k = 0, 3 do
		local a = k * math.pi / 2
		local attachment = Instance.new("Attachment")
		attachment.CFrame = CFrame.new(math.cos(a) * radius, math.sin(a) * radius, 0) * CFrame.Angles(0, 0, a + math.pi / 2) -- axe X = tangente
		attachment.Parent = part
		table.insert(points, attachment)
	end
	for _, layer in { { Width = width * 3, Alpha = 0.78, Color = color }, { Width = width, Alpha = 0.1, Color = color:Lerp(Color3.new(1, 1, 1), 0.45) } } do
		for k = 1, 4 do
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = points[k], points[k % 4 + 1]
			beam.CurveSize0, beam.CurveSize1 = radius * 0.5523, radius * 0.5523
			beam.Width0, beam.Width1 = layer.Width, layer.Width
			beam.FaceCamera, beam.Segments = true, 16
			beam.LightEmission, beam.LightInfluence = 1, 0
			beam.Color = ColorSequence.new(layer.Color)
			beam.Transparency = NumberSequence.new(layer.Alpha)
			beam.Parent = part
		end
	end
	return part
end

-- Flux de particules venu du fond du tunnel vers le joueur (bord de la scène : nébuleuse, traits de vitesse, étoiles).
local function stream(parent: BasePart, props: { [string]: any })
	local e = Instance.new("ParticleEmitter")
	e.EmissionDirection = Enum.NormalId.Back -- +Z : vers le joueur
	e.LockedToPart, e.LightInfluence, e.Shape = false, 0, Enum.ParticleEmitterShape.Box
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Rate *= VfxPresets.Quality
	e.Parent = parent
end

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Portail posé sur la piste, avant l'entrée : une pièce invisible et les émetteurs du pack. À déplacer chaque image (courbure).
function Hyperspace.portal(parent: Instance): BasePart
	local part = Instance.new("Part")
	part.Name = "BlackHole"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(BlackHole.Size * 0.6, BlackHole.Size * 0.6, 1)
	PackFx.build(part, "Portal", BlackHole.Size / 15)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = PINK, 28, 3
	light.Parent = part
	part.Parent = parent
	return part
end

function Hyperspace.new(runner: RunnerController.RunnerController, onDone: (boolean) -> ()): Hyperspace
	local folder = Instance.new("Folder")
	folder.Name = "Hyperspace"
	local base = Vector3.new(0, RunConfig.FloorTop + ALTITUDE, runner.Z)

	-- Coque noire autour de la scène (néon noir : aucun éclairage, donc aucune arête visible), le ciel du jeu ne se voit plus.
	local shell = Color3.new()
	for _, w in { { Vector3.new(400, 4, 900), Vector3.new(0, -90, -300) }, { Vector3.new(400, 4, 900), Vector3.new(0, 170, -300) }, { Vector3.new(4, 264, 900), Vector3.new(-200, 40, -300) }, { Vector3.new(4, 264, 900), Vector3.new(200, 40, -300) }, { Vector3.new(400, 264, 4), Vector3.new(0, 40, -750) }, { Vector3.new(400, 264, 4), Vector3.new(0, 40, 150) } } do
		local p = neon(folder, w[1], shell)
		p.CFrame = CFrame.new(base + w[2])
	end
	-- Trou noir au fond : sphère noire, anneau de photons et disque d'accrétion incliné, derrière le portail du pack.
	local hole = base + Vector3.new(0, 7, -SPAWN_DEPTH - 75)
	ball(folder, 50, Color3.new(), Enum.Material.Neon, hole)
	halo(folder, 28, 2.5, CYAN).CFrame = CFrame.new(hole + Vector3.new(0, 0, 8))
	halo(folder, 40, 5, PINK).CFrame = CFrame.new(hole) * CFrame.Angles(math.rad(72), 0, math.rad(-12))
	halo(folder, 54, 3, NEBULA).CFrame = CFrame.new(hole) * CFrame.Angles(math.rad(72), 0, math.rad(-12))
	-- Bords du tunnel : nébuleuse qui défile, traits de vitesse et étoiles, émis loin devant, autour du couloir de jeu.
	for _, band in { { Vector3.new(0, 66, 0), Vector3.new(220, 30, 1) }, { Vector3.new(0, -54, 0), Vector3.new(220, 30, 1) }, { Vector3.new(-96, 7, 0), Vector3.new(30, 110, 1) }, { Vector3.new(96, 7, 0), Vector3.new(30, 110, 1) } } do
		local source = invisible(folder, band[2])
		source.CFrame = CFrame.new(base + band[1] + Vector3.new(0, 0, -SPAWN_DEPTH - 20))
		stream(source, {
			Texture = VfxPresets.Textures.Glow, Rate = 6, Lifetime = NumberRange.new(4.5, 5.5), Speed = NumberRange.new(110, 130),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 24), NumberSequenceKeypoint.new(1, 55) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.78), NumberSequenceKeypoint.new(0.8, 0.84), NumberSequenceKeypoint.new(1, 1) }),
			Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, NEBULA), ColorSequenceKeypoint.new(0.5, PINK), ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 70, 255)) }),
			LightEmission = 0.5, Brightness = 1, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-20, 20),
		})
		stream(source, {
			Texture = VfxPresets.Textures.Streak, Rate = 45, Lifetime = NumberRange.new(1.3), Speed = NumberRange.new(420, 480),
			Size = NumberSequence.new(3.5), Squash = NumberSequence.new(-1.5), Orientation = Enum.ParticleOrientation.VelocityParallel,
			Color = ColorSequence.new(Color3.new(1, 1, 1), CYAN), LightEmission = 1, Brightness = 2,
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.1), NumberSequenceKeypoint.new(1, 0.3) }),
		})
		stream(source, {
			Texture = VfxPresets.Textures.Glint, Rate = 10, Lifetime = NumberRange.new(5), Speed = NumberRange.new(80, 110),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.5, 2.2), NumberSequenceKeypoint.new(1, 0.6) }),
			Color = ColorSequence.new(Color3.new(1, 1, 1), PINK), LightEmission = 1, Brightness = 3, Rotation = NumberRange.new(0, 45),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0), NumberSequenceKeypoint.new(1, 0.4) }),
		})
	end
	-- Vortex devant le trou noir : le grand portail du pack, d'où sortent les débris.
	local vortex = Hyperspace.portal(folder)
	vortex.Size = Vector3.new(60, 60, 1)
	for _, e in vortex:GetChildren() do
		e:Destroy()
	end
	PackFx.build(vortex, "Portal", 7)
	vortex.CFrame = CFrame.new(base + Vector3.new(0, 7, -SPAWN_DEPTH - 60))
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness = NEBULA, 60, 4
	glow.Parent = vortex

	local rng = Random.new()
	local self = setmetatable({
		Runner = runner,
		_onDone = onDone,
		_folder = folder,
		_base = base,
		_t = 0,
		_lane = (RunConfig.LaneCount + 1) // 2,
		_level = 2,
		_x = RunConfig.laneX((RunConfig.LaneCount + 1) // 2),
		_y = LEVEL_GAP,
		_hits = 0,
		_safe = 0,
		_shake = 0,
		_nextWave = 1.2,
		_safeCell = Vector2.new((RunConfig.LaneCount + 1) // 2, 2),
		_rng = rng,
		_debris = {},
		_free = {},
		_rings = {},
		_moved = {},
		_moves = {},
		_chains = {},
		_chestFx = {},
		_lost = nil,
		_finished = false,
	}, Hyperspace) :: any

	-- Anneaux lumineux du tunnel, déplacés chaque image (BulkMoveTo).
	for i = 1, RING_COUNT do
		local part = halo(folder, RING_RADIUS, 1.4, ({ NEBULA, PINK, CYAN })[(i - 1) % 3 + 1])
		table.insert(self._rings, { Part = part, Z = -i * TUNNEL / RING_COUNT })
	end

	-- Caisse cosmique, rangée hors de vue jusqu'à la fin de l'esquive.
	local chest, chestRoot = voxel("Chest", CHEST_SIZE, folder)
	for _, d in chest:GetDescendants() do
		if d:IsA("BasePart") and d.Color == STEEL then
			table.insert(self._chains, d)
		end
	end
	self._chestFx = PackFx.build(chestRoot, "Aura", CHEST_SIZE)
	for _, e in self._chestFx do
		e.Enabled = false
	end
	chestRoot.CFrame = CFrame.new(base + Vector3.new(0, 0, 2000))
	self._chest = chestRoot

	-- Écran : vies, progression et voile des transitions.
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hyperspace"
	gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = false, true, 60
	local panel = UI.new("Frame", { Name = "Panel", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Size = UDim2.fromOffset(420, 120) }, gui)
	UI.new("UIScale", { Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / UI.HUD_HEIGHT, 0.6, 1.4) }, panel)
	UI.text(panel, "Title", "HYPERESPACE", 210, 18, 34, 5, PINK)
	self._hearts = {}
	for i = 1, BlackHole.Lives do
		table.insert(self._hearts, UI.plate(panel, `Life{i}`, 210 + (i - 2) * 56 - 22, 44, 44, 34, 10, UI.COLOR.red, 4))
	end
	self._bar = UI.bar(panel, "Progress", 40, 92, 340, 22, UI.COLOR.pink, 4)
	UI.setBar(self._bar, 0)
	local flash = UI.new("Frame", { Name = "Flash", BackgroundColor3 = Color3.fromRGB(235, 200, 255), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, ZIndex = 20 }, gui)
	self._flash = flash
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	self._gui = gui

	-- Ambiance : pas de brume (elle blanchirait l'espace), teinte violette, champ de vision large. Rendue à la sortie.
	local camera = workspace.CurrentCamera
	local fov = camera.FieldOfView
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	local density, haze = if atmosphere then atmosphere.Density else 0, if atmosphere then atmosphere.Haze else 0
	if atmosphere then
		atmosphere.Density, atmosphere.Haze = 0, 0
	end
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "HyperspaceTint"
	tint.TintColor, tint.Saturation, tint.Contrast = Color3.fromRGB(235, 215, 255), 0.25, 0.12
	tint.Parent = Lighting
	camera.FieldOfView = 80
	-- Le HUD de course (gardien, distance) est en pause : caché, sinon il chevauche les vies.
	local runHud = Players.LocalPlayer.PlayerGui:FindFirstChild("RunHud") :: ScreenGui?
	local hudShown = runHud ~= nil and runHud.Enabled
	if runHud then
		runHud.Enabled = false
	end
	self._restore = function()
		camera.FieldOfView = fov
		if runHud then
			runHud.Enabled = hudShown
		end
		tint:Destroy()
		if atmosphere then
			atmosphere.Density, atmosphere.Haze = density, haze
		end
	end

	folder.Parent = workspace
	return self
end

function Hyperspace.input(self: Hyperspace, name: string)
	if self._t >= BlackHole.DodgeTime or self._lost then
		return -- la caisse arrive : le joueur est placé au centre
	end
	if name == "RunLeft" then
		self._lane = math.max(1, self._lane - 1)
	elseif name == "RunRight" then
		self._lane = math.min(RunConfig.LaneCount, self._lane + 1)
	elseif name == "RunJump" then
		self._level = math.min(BlackHole.Levels, self._level + 1)
	elseif name == "RunSlide" then
		self._level = math.max(1, self._level - 1)
	end
end

local function cellPosition(self: Hyperspace, lane: number, level: number): Vector3
	return self._base + Vector3.new(RunConfig.laneX(lane), (level - 1) * LEVEL_GAP, 0)
end

function Hyperspace._spawn(self: Hyperspace, lane: number, level: number, kind: string)
	local pool = self._free[kind]
	local d: Debris = pool and table.remove(pool) or (nil :: any)
	if not d then
		local _, root = voxel(kind, if kind == "Comet" then DEBRIS_SIZE * 0.8 else DEBRIS_SIZE * self._rng:NextNumber(0.85, 1.1), self._folder)
		d = { Root = root, Kind = kind, Lane = 0, Level = 0, Z = 0, Spin = Vector3.zero, Angle = Vector3.zero, Done = false }
	end
	local rng = self._rng
	d.Lane, d.Level, d.Z, d.Done = lane, level, -SPAWN_DEPTH, false
	d.Spin = if kind == "Comet" then Vector3.zero else Vector3.new(rng:NextNumber(-3, 3), rng:NextNumber(-3, 3), rng:NextNumber(-3, 3))
	d.Angle = Vector3.new(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
	table.insert(self._debris, d)
end

-- Une vague : la case libre avance d'un pas au plus ; d'autres cases au hasard sont prises, dont celle du joueur si possible.
function Hyperspace._wave(self: Hyperspace, progress: number)
	local rng = self._rng
	local safe = self._safeCell
	local steps = { Vector2.zero, Vector2.new(1, 0), Vector2.new(-1, 0), Vector2.new(0, 1), Vector2.new(0, -1) }
	local options = {}
	for _, s in steps do
		local c = safe + s
		if c.X >= 1 and c.X <= RunConfig.LaneCount and c.Y >= 1 and c.Y <= BlackHole.Levels then
			table.insert(options, c)
		end
	end
	safe = options[rng:NextInteger(1, #options)]
	self._safeCell = safe
	local cells = {}
	for lane = 1, RunConfig.LaneCount do
		for level = 1, BlackHole.Levels do
			if Vector2.new(lane, level) ~= safe then
				table.insert(cells, Vector2.new(lane, level))
			end
		end
	end
	rng:Shuffle(cells)
	local count = math.round(math.lerp(BLOCKED[1], BLOCKED[2], progress))
	local mine = Vector2.new(self._lane, self._level)
	if mine ~= safe then
		self:_spawn(self._lane, self._level, "Comet") -- elle vise le joueur
		count -= 1
	end
	for i = 1, count do
		local c = cells[i]
		if c ~= mine then
			self:_spawn(c.X, c.Y, KINDS[rng:NextInteger(1, #KINDS)])
		end
	end
end

function Hyperspace._hit(self: Hyperspace)
	self._hits += 1
	self._safe, self._shake = SAFE_TIME, 0.35
	local heart = self._hearts[BlackHole.Lives - self._hits + 1]
	if heart then
		heart.BackgroundColor3 = UI.WHITE
		local gradient = heart:FindFirstChildOfClass("UIGradient")
		if gradient then
			gradient:Destroy()
		end
	end
	self._flash.BackgroundColor3 = UI.WARN
	self._flash.BackgroundTransparency = 0.55
	if self._hits >= BlackHole.Lives then
		self._lost = 0
	end
end

function Hyperspace._finish(self: Hyperspace, caught: boolean)
	if not self._finished then
		self._finished = true
		self._onDone(caught)
	end
end

-- Un pas de l'hyperespace (RunnerController.OnWarp).
function Hyperspace.step(self: Hyperspace, dt: number)
	if self._finished then
		return
	end
	self._t += dt
	local t = self._t
	local base = self._base
	local catching = t >= BlackHole.DodgeTime and not self._lost
	if catching then
		self._lane, self._level = (RunConfig.LaneCount + 1) // 2, 2
	end

	-- Joueur : glisse vers sa case.
	local target = cellPosition(self, self._lane, self._level)
	local rate = (RunConfig.LaneWidth / MOVE_TIME) * dt
	local dx = math.clamp(target.X - self._x, -rate, rate)
	self._x += dx
	self._y += math.clamp(target.Y - base.Y - self._y, -rate, rate)
	self._safe = math.max(0, self._safe - dt)

	-- Vagues de débris, jusqu'à ce que les dernières arrivent pile à la fin de l'esquive.
	if not self._lost and t >= self._nextWave and t < BlackHole.DodgeTime - SPAWN_DEPTH / SPEED then
		local progress = t / BlackHole.DodgeTime
		self:_wave(progress)
		self._nextWave = t + math.lerp(WAVE_GAP[1], WAVE_GAP[2], progress)
	end
	UI.setBar(self._bar, math.min(1, t / BlackHole.DodgeTime))

	local moved, moves = self._moved, self._moves
	table.clear(moved)
	table.clear(moves)
	local px, py = self._x, base.Y + self._y
	for i = #self._debris, 1, -1 do
		local d = self._debris[i]
		d.Z += SPEED * dt
		d.Angle += d.Spin * dt
		local cell = cellPosition(self, d.Lane, d.Level)
		if not d.Done and math.abs(d.Z) <= HIT_DEPTH then
			if self._safe <= 0 and not self._lost and math.abs(cell.X - px) < HIT_X and math.abs(cell.Y - py) < HIT_Y then
				d.Done = true
				d.Z = 1000 -- brisé : rangé tout de suite
				self:_hit()
			end
		elseif d.Z > HIT_DEPTH then
			d.Done = true
		end
		if d.Z > 60 then
			table.remove(self._debris, i)
			self._free[d.Kind] = self._free[d.Kind] or {}
			table.insert(self._free[d.Kind], d)
			table.insert(moved, d.Root)
			table.insert(moves, CFrame.new(base + Vector3.new(0, 0, 2000)))
		else
			table.insert(moved, d.Root)
			table.insert(moves, CFrame.new(cell.X, cell.Y, base.Z + d.Z) * CFrame.fromOrientation(d.Angle.X, d.Angle.Y, d.Angle.Z))
		end
	end
	for i, ring in self._rings do
		ring.Z += RING_SPEED * dt
		if ring.Z > 80 then
			ring.Z -= TUNNEL
		end
		table.insert(moved, ring.Part)
		table.insert(moves, CFrame.new(base + Vector3.new(0, 7, ring.Z)) * CFrame.Angles(math.sin(t * 0.9 + i) * 0.18, math.cos(t * 0.7 + i) * 0.18, 0))
	end

	-- Caisse : arrive en tournoyant, percute le joueur, il se débat, puis la lève.
	local body = CFrame.new(px, py, base.Z)
	local state: any, side = "Fly", if math.abs(dx) > 1e-3 then math.sign(dx) else 0
	local look = Vector3.new(px, py + 1, base.Z - 30)
	local camOffset = Vector3.new(0, 5.5, 21)
	if catching then
		local c = t - BlackHole.DodgeTime
		local ARRIVE, PUSH, STRUGGLE, LIFT = 1.3, 0.55, 1.5, BlackHole.CatchTime
		local chest: CFrame
		if c < ARRIVE then
			local u = smooth(c / ARRIVE)
			local from = base.Z - 320
			chest = CFrame.new(px, py + 1, math.lerp(from, base.Z - 3, u)) * CFrame.Angles(c * 7, c * 11, 0)
			look = Vector3.new(px, py + 1, math.lerp(from, base.Z, u * 0.8))
			camOffset = Vector3.new(13, 5, 10)
			for _, e in self._chestFx do
				e.Enabled = true
			end
		else
			local k = c - ARRIVE
			if k < dt + 1e-3 then
				self._shake = 0.5
				self._flash.BackgroundColor3 = Color3.new(1, 1, 1)
				self._flash.BackgroundTransparency = 0.2
			end
			local push = smooth(k / PUSH)
			local flip = -math.pi * 2 * smooth(k / (PUSH + 0.1))
			local wobble = if k > PUSH then math.sin(k * 26) * math.rad(22) * math.max(0, 1 - (k - PUSH) / STRUGGLE) else 0
			local lift = smooth((k - PUSH - STRUGGLE * 0.6) / 0.5)
			body = CFrame.new(px + wobble * 2, py + lift * 1.5, base.Z + 7 * push) * CFrame.Angles(flip, wobble * 0.5, wobble)
			chest = body * CFrame.new(math.sin(k * 31) * 0.6 * (1 - lift), 0.4 + 3.6 * lift, -2.4 * (1 - lift)) * CFrame.Angles(0, math.sin(k * 17) * 0.4 * (1 - lift), 0)
			state = if k < PUSH then "Hit" elseif lift > 0 then "Jump" else "Fly"
			local glowing = math.clamp((k - PUSH) / STRUGGLE, 0, 1)
			for _, part in self._chains do
				part.Material = if glowing > 0.3 then Enum.Material.Neon else Enum.Material.SmoothPlastic
				part.Color = STEEL:Lerp(PINK, glowing)
			end
			look = Vector3.new(px, py + 1.5, base.Z + 3)
			camOffset = Vector3.new(9, 4, -15) -- de face : on voit le joueur se débattre
			if c >= LIFT - 0.3 then
				self._flash.BackgroundColor3 = Color3.new(1, 1, 1)
				self._flash.BackgroundTransparency = math.min(self._flash.BackgroundTransparency, 1 - (c - (LIFT - 0.3)) / 0.3)
			end
			if c >= LIFT then
				self:_finish(true)
				return
			end
		end
		table.insert(moved, self._chest)
		table.insert(moves, chest)
	elseif self._lost then
		self._lost = (self._lost :: number) + dt
		state = "Fall"
		body = body * CFrame.Angles(math.rad(-40) * smooth(self._lost :: number / 0.4), 0, 0)
		if (self._lost :: number) > 0.9 then
			self:_finish(false)
			return
		end
	else
		body = body * CFrame.Angles(math.rad(-18), 0, -dx / math.max(rate, 1e-3) * math.rad(18))
	end
	workspace:BulkMoveTo(moved, moves, Enum.BulkMoveMode.FireCFrameChanged)
	self.Runner:placeRoot(body, dt, state, side)

	-- Caméra derrière le joueur (de côté puis de face pour l'attrape), secouée après une touche.
	self._shake = math.max(0, self._shake - dt)
	local shake = if self._shake > 0 then Vector3.new(self._rng:NextNumber(-1, 1), self._rng:NextNumber(-1, 1), 0) * self._shake * 2.4 else Vector3.zero
	local camera = workspace.CurrentCamera
	local want = CFrame.lookAt(Vector3.new(px, py, base.Z) + camOffset + shake, look)
	camera.CFrame = if t < 0.05 then want else camera.CFrame:Lerp(want, math.min(1, dt * 6))
	local flash = self._flash
	flash.BackgroundTransparency = math.min(1, flash.BackgroundTransparency + dt * 1.6)
end

-- Fin : la scène disparaît, le voile blanc s'efface pendant que le joueur retombe dans la course.
function Hyperspace.Destroy(self: Hyperspace)
	self._finished = true
	self._restore()
	self._folder:Destroy()
	local gui, flash = self._gui, self._flash
	for _, child in gui:GetChildren() do
		if child ~= flash then
			child:Destroy()
		end
	end
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 0
	task.spawn(function()
		for a = 0, 1, 0.05 do
			flash.BackgroundTransparency = a
			task.wait(0.03)
		end
		gui:Destroy()
	end)
end

return Hyperspace
