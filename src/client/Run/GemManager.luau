--!strict
-- Gemmes sur le parcours (IMP-075), côté client : affichage et ramassage. Le serveur annonce chaque gemme et sa
-- place (announce) ; la toucher la retire et prévient le serveur, qui seul la compte.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local GemConfig = require(ReplicatedStorage.Shared.Run.GemConfig)
local Net = require(ReplicatedStorage.LihFolk.Net)
local RunConfig = require(ReplicatedStorage.Shared.Run.RunConfig)
local BonusModel = require(script.Parent.BonusModel)
local RunnerController = require(script.Parent.RunnerController)

local DRAW_RANGE = 900

type Gem = { X: number, Z: number, Model: Model? }

local GemManager = {}
GemManager.__index = GemManager

export type GemManager = typeof(setmetatable({} :: { _container: Folder, _gems: { [number]: Gem } }, GemManager))

function GemManager.new(parent: Instance): GemManager
	local container = Instance.new("Folder")
	container.Name = "RunGems"
	container.Parent = parent
	return setmetatable({ _container = container, _gems = {} }, GemManager)
end

-- Début et fin de course.
function GemManager.clear(self: GemManager)
	self._container:ClearAllChildren()
	table.clear(self._gems)
end

function GemManager.announce(self: GemManager, segment: number, x: number, z: number)
	self._gems[segment] = { X = x, Z = z, Model = nil }
end

-- À appeler chaque image pendant la course, après le monde courbé. Même règle de capture que les créatures.
function GemManager.update(self: GemManager, runner: RunnerController.RunnerController, bendCFrame: (CFrame, number) -> CFrame)
	local t = os.clock()
	for segment, gem in self._gems do
		local ahead = runner.Z - gem.Z
		local taken = not runner.Flying and math.abs(ahead) < CreatureConfig.CaptureDepth and math.abs(gem.X - runner.X) < CreatureConfig.CaptureHalfWidth
		if taken or ahead < -15 then
			if taken then
				Net.Send("RunGemPickup", segment)
			end
			if gem.Model then
				gem.Model:Destroy()
			end
			self._gems[segment] = nil
		elseif ahead < DRAW_RANGE then
			local model = gem.Model
			if not model then
				model = BonusModel.gem(GemConfig.Height)
				local sparkles = Instance.new("Sparkles")
				sparkles.SparkleColor = Color3.fromRGB(205, 125, 255)
				sparkles.Parent = model:FindFirstChildWhichIsA("BasePart")
				model.Parent = self._container
				gem.Model = model
			end
			local y = RunConfig.FloorTop + GemConfig.Height + math.sin(t * 3) * 0.35;
			(model :: Model):PivotTo(bendCFrame(CFrame.new(gem.X, y, gem.Z) * CFrame.Angles(0, t * 2, 0), runner.Z))
		end
	end
end

return GemManager
