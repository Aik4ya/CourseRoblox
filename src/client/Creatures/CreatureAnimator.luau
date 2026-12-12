--!strict
-- Créatures animées (IMP-121) : les plus proches de la caméra passent du modèle fusionné au maillage à os (CreatureMesh),
-- et leurs os suivent CreatureMotion, ou GrandMotion pour les épiques et légendaires, qui font un geste spectaculaire de
-- temps en temps (IMP-122). Les autres gardent le modèle fusionné, bien moins cher à afficher.
-- Créatures du sac du joueur local (`ride`, IMP-135) : les dernières capturées, en plus des autres, sans grand geste.
-- Maillages indisponibles (option « Allow Mesh / Image APIs » coupée) : tout reste en modèle fusionné, immobile comme avant.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local CreatureMesh = require(script.Parent.CreatureMesh)
local CreatureMotion = require(script.Parent.Parent.Animation.CreatureMotion)
local GrandMotion = require(script.Parent.Parent.Animation.GrandMotion)
local CreatureProps = require(ReplicatedStorage.Shared.Creatures.CreatureProps)
local CreatureTemplates = require(script.Parent.CreatureTemplates)
local CreatureVariants = require(script.Parent.CreatureVariants)

local CreatureAnimator = {}

local MAX_ACTIVE = 12
local MAX_GRAND = 6 -- dont épiques et légendaires : 50 à 120 os chacune
local MAX_RIDE, MAX_RIDE_GRAND = 6, 2 -- en plus, sur le sac
local GESTURE_WAIT = { 7, 15 } -- s entre deux gestes
local GREET_DISTANCE = 100 -- studs : sur le parcours, premier geste à l'approche du joueur
local RANGE = 130 -- studs depuis la caméra
local KEEP = 1.15 -- une créature déjà animée le reste un peu plus loin : pas d'aller-retour
local SELECT_INTERVAL = 0.25
local WALK_FADE = 5 -- par seconde

export type Actor = {
	Model: Model,
	Species: string,
	Walking: boolean, -- réglé par l'appelant
	Active: boolean, -- animée en ce moment
	Held: boolean, -- en plein bond, à une autre échelle : pas d'os (réglé par l'appelant)
	Busy: boolean, -- geste en cours : l'appelant la laisse sur place
	Pace: number, -- cadence des pas : 1 = créature d'enclos (réglé par l'appelant)
	Overlay: ((pose: CreatureMotion.Pose) -> ())?, -- geste ajouté à la pose, hors épiques et légendaires (guide du tutoriel, IMP-219)
	_seat: BasePart?, -- créature du sac : pièce qui la porte, au niveau de ses pieds
	_grand: GrandMotion.Motion?,
	_gesture: number, -- temps depuis le début du geste, -1 hors geste
	_wait: number, -- s avant le prochain
	_greet: boolean,
	_unit: number, -- studs par brique
	_time: number,
	_phase: number,
	_walk: number,
	_meshes: { BasePart },
	_bones: { [Bone]: string },
	_pose: CreatureMotion.Pose,
	_distance: number,
	_variant: string?, -- variante (attribut du modèle, IMP-170)
}

local actors: { Actor } = {}
local meshes: { [string]: Model } = {}
local tintedMeshes: { [string]: Model | false } = {} -- variantes teintes (IMP-170), construites à la première demande

-- Maillage à os à copier pour cette espèce et cette variante, ou nil (pas encore prêt : modèle fusionné en attendant).
local function meshFor(species: string, variant: string?): Model?
	local base = meshes[species]
	local data = CreatureVariants.data(species, variant)
	if not base or data == (CreatureProps :: any)[species] then
		return base
	end
	local key = `{species}:{variant}`
	local done = tintedMeshes[key]
	if done == nil then
		tintedMeshes[key] = false
		task.spawn(function()
			local ok, result = pcall(CreatureMesh.build, species, data)
			if ok then
				tintedMeshes[key] = result
			else
				warn(`[CreatureAnimator] {key} : {result}`)
			end
		end)
	end
	return done or nil
end
local rng = Random.new()

-- `model` : modèle de CreatureModel, déjà à l'échelle. `greet` : geste à l'approche du joueur. Rien à retirer : un modèle détruit est oublié.
function CreatureAnimator.add(model: Model, species: string, height: number, greet: boolean?): Actor
	local actor: Actor = {
		Model = model,
		Species = species,
		Walking = false,
		Active = false,
		Held = false,
		Busy = false,
		Pace = 1,
		Overlay = nil,
		_seat = nil,
		_grand = GrandMotion.Species[species],
		_gesture = -1,
		_wait = rng:NextNumber(1, GESTURE_WAIT[2]),
		_greet = greet == true,
		_unit = height / (CreatureProps :: any)[species].Size.Y,
		_time = rng:NextNumber(0, 60),
		_phase = 0,
		_walk = 0,
		_meshes = {},
		_bones = {},
		_pose = {},
		_distance = 0,
		_variant = model:GetAttribute("Variant") :: string?,
	}
	if CreatureMotion.Species[species] or actor._grand then
		table.insert(actors, actor)
	end
	return actor
end

-- Pièce soudée à `seat`, sans collision ni masse.
function CreatureAnimator.weld(part: BasePart, seat: BasePart, offset: CFrame, parent: Instance)
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.Massless = true
	part.Anchored = false
	part.CFrame = seat.CFrame * offset
	part.LocalTransparencyModifier = seat.LocalTransparencyModifier -- autre coureur : déjà en transparence
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1 = seat, part
	weld.C0 = offset
	weld.Parent = part
	part.Parent = parent
end

local function setActive(actor: Actor, active: boolean)
	actor.Active = active
	for _, part in actor.Model:GetChildren() do
		if part:IsA("BasePart") and not table.find(actor._meshes, part) and not part:GetAttribute("Fx") then -- Fx : aura d'une Secrète, toujours invisible
			part.Transparency = if active then 1 else 0
		end
	end
	if not active then
		for _, part in actor._meshes do
			part:Destroy()
		end
		table.clear(actor._meshes)
		table.clear(actor._bones)
		actor.Busy, actor._gesture = false, -1
		return
	end
	local copy = (meshFor(actor.Species, actor._variant) :: Model):Clone()
	for _, part in copy:GetChildren() do
		if part:IsA("BasePart") then
			CreatureVariants.paintPart(part, actor._variant)
		end
	end
	copy:ScaleTo(actor._unit / CreatureTemplates.Scale)
	local seat = actor._seat
	copy:PivotTo(if seat then CFrame.identity else actor.Model:GetPivot())
	for _, part in copy:GetChildren() do
		if part:IsA("BasePart") then
			table.insert(actor._meshes, part)
			for _, bone in part:GetDescendants() do
				if bone:IsA("Bone") then
					actor._bones[bone] = bone.Name
				end
			end
			if seat then
				CreatureAnimator.weld(part, seat, part.CFrame, actor.Model)
			else
				part.Parent = actor.Model
			end
		end
	end
	copy:Destroy()
end

local function select()
	local eye = workspace.CurrentCamera.CFrame.Position
	local near: { Actor } = {}
	for i = #actors, 1, -1 do
		local actor = actors[i]
		if not actor.Model.Parent then
			actors[i] = actors[#actors]
			actors[#actors] = nil
			continue
		end
		if actor._seat then
			continue -- choisie par ride
		end
		local distance = (actor.Model:GetPivot().Position - eye).Magnitude / (if actor.Active then KEEP else 1)
		actor._distance = distance
		if distance < RANGE and not actor.Held and meshFor(actor.Species, actor._variant) then
			table.insert(near, actor)
		end
	end
	table.sort(near, function(a: Actor, b: Actor): boolean
		return a._distance < b._distance
	end)
	local chosen: { [Actor]: boolean } = {}
	local count, grand = 0, 0
	for _, actor in near do
		if count >= MAX_ACTIVE then
			break
		elseif not actor._grand or grand < MAX_GRAND then
			chosen[actor] = true
			count += 1
			grand += if actor._grand then 1 else 0
		end
	end
	for _, actor in actors do
		if not actor._seat and actor.Active ~= (chosen[actor] == true) then
			setActive(actor, chosen[actor] == true)
		end
	end
end

-- Créatures du sac, de la plus ancienne à la plus récente. Celles de l'appel précédent sont oubliées avec leur modèle.
-- Temps commun : la pile est reconstruite à chaque capture sans que les poses sautent.
function CreatureAnimator.ride(riders: { { Model: Model, Seat: BasePart, Species: string, Height: number } })
	local count, grand = 0, 0
	for i = #riders, 1, -1 do
		local r = riders[i]
		local isGrand = GrandMotion.Species[r.Species] ~= nil
		if count >= MAX_RIDE then
			return
		elseif meshFor(r.Species, r.Model:GetAttribute("Variant") :: string?) and (not isGrand or grand < MAX_RIDE_GRAND) then
			local actor = CreatureAnimator.add(r.Model, r.Species, r.Height)
			actor._seat, actor._wait, actor._time = r.Seat, math.huge, os.clock() % 1000 + i * 1.7
			setActive(actor, true)
			count += 1
			grand += if isGrand then 1 else 0
		end
	end
end

local function animate(actor: Actor, dt: number)
	actor._time += dt
	actor._phase += dt * (GrandMotion.Rates[actor.Species] or CreatureMotion.Rates[actor.Species] or CreatureMotion.WALK_RATE) * actor.Pace
	actor._walk = math.clamp(actor._walk + (if actor.Walking then dt else -dt) * WALK_FADE, 0, 1)
	local pose, unit = actor._pose, actor._unit
	local motion = actor._grand
	if motion then
		if actor._gesture >= 0 then
			actor._gesture += dt
			if actor._gesture >= GrandMotion.GESTURE then
				actor.Busy, actor._gesture = false, -1
				actor._wait = rng:NextNumber(GESTURE_WAIT[1], GESTURE_WAIT[2])
			end
		else
			actor._wait -= dt
			local ready = if actor._greet then actor._distance < GREET_DISTANCE else actor._wait <= 0
			if ready and actor._walk <= 0 then
				actor._greet = false
				actor.Busy, actor._gesture = true, 0
			end
		end
		motion(pose, actor._time, actor._phase, actor._walk, actor._gesture)
	else
		CreatureMotion.Species[actor.Species](pose, actor._time, actor._phase, actor._walk)
		if actor.Overlay then
			actor.Overlay(pose)
		end
	end
	for bone, name in actor._bones do
		local value = pose[name]
		if value then
			bone.Transform = value.Rotation + value.Position * unit
		end
	end
end

-- Maillage à os prêt pour `species` (modèle à copier, échelle CreatureTemplates.Scale), ou nil. Fiche du Bestiaire (IMP-153).
function CreatureAnimator.mesh(species: string): Model?
	return meshes[species]
end

function CreatureAnimator.start()
	-- Un maillage à la fois, après les modèles fusionnés, pour étaler le travail.
	task.spawn(function()
		for _, species in CreatureTemplates.order() do
			if not CreatureMotion.Species[species] and not GrandMotion.Species[species] then
				continue
			end
			while not CreatureTemplates.isSettled(species) do
				task.wait(0.2)
			end
			local ok, result = pcall(CreatureMesh.build, species)
			if not ok then
				warn(`[CreatureAnimator] {CreatureConfig.Species[species].Name} : {result}`)
				continue -- les autres espèces gardent leurs animations
			end
			meshes[species] = result
			task.wait()
		end
	end)
	local elapsed = 0
	RunService.PreSimulation:Connect(function(dt: number)
		elapsed += dt
		if elapsed >= SELECT_INTERVAL then
			elapsed = 0
			select()
		end
		for _, actor in actors do
			if actor.Active then
				animate(actor, dt)
			end
		end
	end)
end

return CreatureAnimator
