--!strict
-- Animations d'ambiance du hub, côté client uniquement (IMP-020, généralisé en IMP-021) : les modèles marqués du tag
-- « HubSpin » par le serveur (cristal du totem, icônes des stands d'amélioration…) tournent sur eux-mêmes et
-- flottent. Réglages en attributs posés par le serveur : SpinSpeed (rad/s), BobHeight (studs).
-- Aucun trafic réseau ; pas d'animation quand la caméra est loin (pendant les courses, notamment).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)

local HubAmbience = {}

local TAG = MapConfig.HubAmbience.Tag
local BOB_SPEED = 2 -- rad/s de l'oscillation verticale

type State = { Base: CFrame, Spin: number, Bob: number, Angle: number, Phase: number }

function HubAmbience.start()
	local tracked: { [Model]: State } = {}
	local rng = Random.new()

	-- Le pivot vu à l'arrivée est celui posé par le serveur (il ne bouge jamais côté serveur) : c'est l'axe de
	-- rotation. Un modèle recréé par le streaming repasse ici avec le même pivot.
	local function add(inst: Instance)
		if inst:IsA("Model") then
			tracked[inst] = {
				Base = inst:GetPivot(),
				Spin = (inst:GetAttribute("SpinSpeed") :: number?) or 0,
				Bob = (inst:GetAttribute("BobHeight") :: number?) or 0,
				Angle = 0,
				Phase = rng:NextNumber(0, 2 * math.pi), -- les icônes ne flottent pas toutes en même temps
			}
		end
	end
	for _, inst in CollectionService:GetTagged(TAG) do
		add(inst)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(inst)
		tracked[inst :: Model] = nil
	end)

	local maxDistance = MapConfig.HubAmbience.MaxDistance
	local clock = 0
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		local camera = workspace.CurrentCamera
		local camPos = camera and camera.CFrame.Position
		for model, s in tracked do
			if camPos and (camPos - s.Base.Position).Magnitude > maxDistance then
				continue
			end
			s.Angle = (s.Angle + dt * s.Spin) % (2 * math.pi)
			local bob = s.Bob * math.sin(clock * BOB_SPEED + s.Phase)
			model:PivotTo(s.Base * CFrame.new(0, bob, 0) * CFrame.Angles(0, s.Angle, 0))
		end
	end)
end

return HubAmbience
