--!strict
-- Bords de l'écran après une dernière chance (IMP-095) : rouges, battant comme un cœur, de plus en plus légers à
-- mesure que le joueur s'éloigne du gardien ; éclat vert quand il est hors de danger. Client uniquement.
-- Réglage « calme » ou mouvements réduits : rouge fixe, sans battement.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(ReplicatedStorage.Shared.UI.FolkStud)

local DangerView = {}
DangerView.__index = DangerView

local BEAT = 0.9 -- s entre deux battements
local FLASH = 0.9 -- s d'éclat vert
local GREEN = Color3.fromRGB(70, 255, 90)
local RED = Color3.fromRGB(255, 20, 30)

export type DangerView = typeof(setmetatable(
	{} :: {
		_gui: ScreenGui,
		_edges: { Frame },
		_alpha: number,
		_clock: number,
		_flash: number, -- s d'éclat vert restantes
	},
	DangerView
))

function DangerView.new(): DangerView
	local gui = UI.new("ScreenGui", { Name = "RunDanger", ResetOnSpawn = false, DisplayOrder = -9, ScreenInsets = Enum.ScreenInsets.None, Enabled = false })
	local edges = {}
	for _, spec in { { 1, 0.2, 0, 0, 90 }, { 1, 0.2, 0, 0.8, -90 }, { 0.14, 1, 0, 0, 0 }, { 0.14, 1, 0.86, 0, 180 } } do
		local frame = UI.new("Frame", { BorderSizePixel = 0, Size = UDim2.fromScale(spec[1], spec[2]), Position = UDim2.fromScale(spec[3], spec[4]) }, gui)
		UI.new("UIGradient", { Rotation = spec[5], Transparency = NumberSequence.new(0, 1) }, frame)
		table.insert(edges, frame)
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return setmetatable({ _gui = gui, _edges = edges, _alpha = 0, _clock = 0, _flash = 0 }, DangerView)
end

function DangerView.escaped(self: DangerView)
	self._flash = FLASH
end

-- `progress` : 0 (gardien collé) → 1 (hors de danger), nil hors danger.
function DangerView.update(self: DangerView, dt: number, progress: number?)
	local color = RED
	if progress then
		self._flash = 0
		self._clock += dt
		local beat = if UI.motion() then math.exp(-5 * (self._clock % BEAT) / BEAT) else 0.4
		local target = (0.35 + 0.4 * beat) * (1 - 0.6 * progress)
		self._alpha += (target - self._alpha) * math.min(1, dt * 14)
	elseif self._flash > 0 then
		color = GREEN
		self._alpha = 0.6 * self._flash / FLASH
		self._flash -= dt
	else
		self._clock = 0
		self._alpha = math.max(0, self._alpha - 2 * dt)
	end
	self._gui.Enabled = self._alpha > 0.01
	if self._gui.Enabled then
		for _, frame in self._edges do
			frame.BackgroundColor3 = color
			frame.BackgroundTransparency = 1 - self._alpha
		end
	end
end

function DangerView.Destroy(self: DangerView)
	self._gui:Destroy()
end

return DangerView
