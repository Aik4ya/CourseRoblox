--!strict
-- Animations d'ambiance du hub, côté client uniquement (IMP-020) : le cristal du totem-boussole tourne sur
-- lui-même. Aucun trafic réseau ; arrêt quand la caméra est loin (pendant les courses, notamment).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)

local HubAmbience = {}

local WAIT_TIMEOUT = 30

local function lookup(): Model?
	local map = workspace:FindFirstChild("Map")
	local plaza = map and map:FindFirstChild("SpawnPlaza")
	local totem = plaza and plaza:FindFirstChild("CompassTotem")
	local crystal = totem and totem:FindFirstChild("Crystal")
	return if crystal and crystal:IsA("Model") then crystal else nil
end

function HubAmbience.start()
	task.spawn(function()
		local map = workspace:WaitForChild("Map", WAIT_TIMEOUT)
		local plaza = map and map:WaitForChild("SpawnPlaza", WAIT_TIMEOUT)
		local totem = plaza and plaza:WaitForChild("CompassTotem", WAIT_TIMEOUT)
		if not (totem and totem:WaitForChild("Crystal", WAIT_TIMEOUT)) then
			warn("HubAmbience : cristal du totem introuvable, pas d'animation")
			return
		end
		local cfg = MapConfig.SpawnPlaza.Crystal
		local crystal: Model? = nil
		local base = CFrame.identity
		local angle = 0
		RunService.Heartbeat:Connect(function(dt)
			local current = crystal
			if not (current and current.Parent) then
				-- premier passage, ou cristal recréé par le streaming : on le retrouve et on reprend son axe
				current = lookup()
				if not current then
					return
				end
				crystal = current
				base = current:GetPivot() -- axe du totem (WorldPivot posé par le serveur)
			end
			local camera = workspace.CurrentCamera
			if camera and (camera.CFrame.Position - base.Position).Magnitude > cfg.SpinMaxDistance then
				return
			end
			angle = (angle + dt * cfg.SpinSpeed) % (2 * math.pi)
			current:PivotTo(base * CFrame.Angles(0, angle, 0))
		end)
	end)
end

return HubAmbience
