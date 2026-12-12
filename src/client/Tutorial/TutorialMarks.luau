--!strict
-- Repères du tutoriel (IMP-220), chez le joueur seulement : une flèche dorée en relief, qui flotte à côté du joueur et tourne vers
-- l'endroit où aller, contour d'un modèle, anneau autour d'un bouton.
-- TutorialController donne à chaque image ce qu'il faut montrer ; tout le reste disparaît.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Toy = require(ReplicatedStorage.Shared.UI.Toy)
local M, S = Toy.M, Toy.S

local TutorialMarks = {}

export type Show = {
	From: Vector3?, -- le joueur
	To: Vector3?, -- l'endroit à rejoindre : la flèche tourne vers lui
	Close: boolean?, -- la garder même tout près (course)
	Side: number?, -- -1 = à gauche du joueur (par défaut), 1 = à droite
	Outline: Model?,
	Ring: GuiObject?,
}

local GOLD, AMBER = Color3.fromRGB(255, 201, 58), Color3.fromRGB(205, 122, 20)
-- Flèche en escalier, comme le reste du jeu : largeur et longueur de chaque étage, de la pointe vers l'arrière.
local ROWS = { { 0.6, 0.4 }, { 1.5, 0.4 }, { 2.4, 0.4 }, { 3.3, 0.4 }, { 1, 2.1 } }
local THICK, RIM = 0.45, 0.25 -- studs ; RIM : socle plus foncé qui dépasse, pour le relief
local SIDE, LIFT = 5.2, 1 -- studs : à côté du joueur, un peu au-dessus de son buste ; jamais devant lui
local NEAR = 12 -- studs : arrivé, la flèche s'efface
local TILT = math.rad(38) -- inclinée vers la caméra, sinon elle se verrait par la tranche
local BOB, TURN = 0.35, 9 -- studs, le long de sa direction ; par seconde
local RING_GAP = 10 -- px autour du bouton

local arrow: Model? = nil
local heading = 0 -- direction affichée (rad), rejoint doucement la vraie
local outline: Highlight? = nil
local ring: Frame? = nil
local ringOn: GuiObject? = nil
local shownAt = 0

-- Pointe vers -Z, centrée sur son milieu.
local function buildArrow(): Model
	local model = Instance.new("Model")
	model.Name = "TutorialArrow"
	local length = 0
	for _, row in ROWS do
		length += row[2]
	end
	for layer, color in { AMBER, GOLD } do
		local grow = if layer == 1 then RIM else 0
		local z = -length / 2
		for _, row in ROWS do
			local part = Instance.new("Part")
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
			part.Material = Enum.Material.SmoothPlastic
			part.Color = color
			part.Size = Vector3.new(row[1] + grow, THICK, row[2] + grow)
			part.CFrame = CFrame.new(0, (layer - 1.5) * THICK, z + row[2] / 2)
			part.Parent = model
			z += row[2]
		end
	end
	model.WorldPivot = CFrame.identity
	model.Parent = workspace
	return model
end

local function showArrow(from: Vector3?, to: Vector3?, close: boolean?, side: number, now: number, dt: number)
	if not from or not to or (not close and ((to - from) * Vector3.new(1, 0, 1)).Magnitude < NEAR) then
		if arrow then
			arrow:Destroy()
			arrow = nil
		end
		return
	end
	local way = (to - from) * Vector3.new(1, 0, 1)
	local yaw = math.atan2(-way.X, -way.Z)
	local model = arrow
	if not model then
		model = buildArrow()
		arrow, heading = model, yaw
	end
	heading += ((yaw - heading + math.pi) % (2 * math.pi) - math.pi) * math.min(1, dt * TURN)
	local right = workspace.CurrentCamera.CFrame.RightVector
	local push = if S.reduced() then 0 else math.sin(now * 5) * BOB
	local tilt = CFrame.fromAxisAngle(right, TILT);
	(model :: Model):PivotTo(CFrame.new(from + right * side * SIDE + Vector3.yAxis * LIFT) * tilt * CFrame.Angles(0, heading, 0) * CFrame.new(0, 0, push))
end

local function showOutline(model: Model?)
	if not model then
		if outline then
			outline:Destroy()
			outline = nil
		end
		return
	end
	local h = outline
	if not h then
		h = Instance.new("Highlight")
		h.Name = "TutorialOutline"
		h.FillTransparency, h.OutlineColor = 1, GOLD
		h.Parent = workspace
		outline = h
	end
	(h :: Highlight).Adornee = model
end

local function showRing(target: GuiObject?, now: number)
	if target ~= ringOn then
		if ring then
			ring:Destroy()
			ring = nil
		end
		ringOn = target
		if target and target.Parent then
			local size = target.Size
			local shift = Vector2.new(0.5, 0.5) - target.AnchorPoint
			local frame = M.new("Frame", target.Parent, {
				Name = "TutorialRing", BackgroundTransparency = 1, ZIndex = target.ZIndex + 5, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = target.Position + UDim2.new(size.X.Scale * shift.X, size.X.Offset * shift.X, size.Y.Scale * shift.Y, size.Y.Offset * shift.Y),
				Size = size + UDim2.fromOffset(2 * RING_GAP, 2 * RING_GAP),
			})
			M.new("UICorner", frame, { CornerRadius = UDim.new(0, 26) })
			M.stroke(frame, GOLD, 8)
			M.new("UIScale", frame, { Name = "Pulse" })
			ring = frame
		end
	end
	if ring then
		local frame = ring :: any
		frame.Pulse.Scale = if S.reduced() then 1 else 1 + 0.04 * math.sin(now * 6)
		frame.Visible = (target :: GuiObject).Visible
	end
end

-- À chaque image : montre exactement ces repères.
function TutorialMarks.show(what: Show)
	local now = os.clock()
	showArrow(what.From, what.To, what.Close, what.Side or -1, now, now - shownAt)
	shownAt = now
	showOutline(what.Outline)
	showRing(what.Ring, now)
end

function TutorialMarks.clear()
	TutorialMarks.show({})
end

return TutorialMarks
