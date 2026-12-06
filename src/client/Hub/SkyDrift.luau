--!strict
-- Ciel vivant du hub, côté client uniquement (IMP-032) : les modèles marqués « SkyDrift » par le serveur (nuages,
-- îles flottantes, créatures volantes) tournent autour du centre du hub et flottent. Réglages en attributs :
-- Orbit (rad/s, > 0 = sens horaire vu du dessus), Bob (studs). Aucun trafic réseau.
-- Position tirée de l'heure du serveur : tous les joueurs voient le ciel au même endroit.
-- Un seul workspace:BulkMoveTo par image ; nuages et îles (lents) une image sur quatre ; rien quand la caméra est loin (course).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)

local SkyDrift = {}

local BOB_SPEED = 0.9 -- rad/s de l'oscillation verticale
local SLOW_ORBIT = 0.05 -- rad/s : en dessous (nuages, îles), mis à jour une image sur SLOW_EVERY, mouvement imperceptible
local SLOW_EVERY = 4

type State = { Base: CFrame, Parts: { BasePart }, Offsets: { CFrame }, Orbit: number, Bob: number, Phase: number, Slow: boolean }

function SkyDrift.start()
	local cfg = MapConfig.SkyDecor
	local tracked: { [Model]: State } = {}

	-- La pose vue à l'arrivée est celle du serveur (elle ne bouge jamais côté serveur) : elle sert de repère.
	local function add(inst: Instance)
		if not inst:IsA("Model") or tracked[inst] then
			return -- déjà suivi : sa pose actuelle est animée, elle ne doit pas redevenir le repère
		end
		local base = inst:GetPivot()
		local parts: { BasePart }, offsets: { CFrame } = {}, {}
		for _, d in inst:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(parts, d)
				table.insert(offsets, base:ToObjectSpace(d.CFrame))
			end
		end
		local orbit = (inst:GetAttribute("Orbit") :: number?) or 0
		tracked[inst] = {
			Base = base,
			Parts = parts,
			Offsets = offsets,
			Orbit = orbit,
			Slow = math.abs(orbit) < SLOW_ORBIT,
			Bob = (inst:GetAttribute("Bob") :: number?) or 0,
			Phase = base.Position.X * 0.37 + base.Position.Z * 0.11, -- déterministe : même phase pour tous
		}
	end
	for _, inst in CollectionService:GetTagged(cfg.Tag) do
		add(inst)
	end
	CollectionService:GetInstanceAddedSignal(cfg.Tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(cfg.Tag):Connect(function(inst)
		tracked[inst :: Model] = nil
	end)

	local parts: { BasePart } = {}
	local cframes: { CFrame } = {}
	local frame = 0
	RunService.Heartbeat:Connect(function()
		local camera = workspace.CurrentCamera
		if camera and camera.CFrame.Position.Magnitude > cfg.MaxDistance then
			return
		end
		frame += 1
		local slowFrame = frame % SLOW_EVERY == 0
		local t = workspace:GetServerTimeNow()
		table.clear(parts)
		table.clear(cframes)
		for _, s in tracked do
			if s.Slow and not slowFrame then
				continue
			end
			-- CFrame.Angles(0, θ) tourne dans le sens antihoraire vu du dessus : -θ pour le sens horaire.
			-- Modulo en double avant CFrame (float32) : t vaut ~1,7e9, l'angle brut perdrait toute précision.
			local angle = (s.Orbit * t) % (2 * math.pi)
			local bob = CFrame.new(0, s.Bob * math.sin(t * BOB_SPEED + s.Phase), 0) -- vertical du monde, même incliné
			local pose = bob * CFrame.Angles(0, -angle, 0) * s.Base
			for i, part in s.Parts do
				table.insert(parts, part)
				table.insert(cframes, pose * s.Offsets[i])
			end
		end
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

return SkyDrift
