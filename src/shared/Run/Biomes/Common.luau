--!strict
-- Constructions communes à tous les biomes (IMP-014). Partagé client / serveur, sans état.
--
-- buildShell : socle d'un segment (voies, séparations, bordures, sol de chaque côté, fond), avec
-- les couleurs du biome. Repris tel quel de la forêt (IMP-008, 5 voies depuis IMP-011) : le socle
-- de la forêt est identique à avant, et tous les biomes se raccordent exactement.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(script.Parent.Parent.RunConfig)

local makePart = PartUtil.makePart
local makeDecor = PartUtil.makeDecor

local Common = {}

export type ShellColors = {
	Lane: Color3,
	LaneCenter: Color3,
	Divider: Color3,
	Curb: Color3,
	GroundNear: Color3,
	GroundFar: Color3,
	Cliff: Color3,
}

export type StripOptions = {
	Side: number?, -- branche de bifurcation : côté extérieur (-1 / 1) ; nil = piste complète
	InnerCurb: boolean?, -- branche : bordure aussi côté intérieur (branches séparées)
	Lane: Color3?,
	LaneCenter: Color3?,
	NoGround: boolean?, -- branche : le sol est posé à part, droit (Fork.buildShell)
}

-- Un tronçon de socle de longueur `length`, posé en `cf` (centre de la piste, au niveau du sol, axe
-- -Z dans le sens de la course) : voies, séparations, bordures, sol de chaque côté, fond.
-- Pour une branche de bifurcation (IMP-016), le sol n'est posé que du côté extérieur.
function Common.strip(c: ShellColors, parent: Instance, cf: CFrame, length: number, opts: StripOptions?)
	local half = RunConfig.trackHalfWidth()
	local side = opts and opts.Side
	local laneColor = (opts and opts.Lane) or c.Lane
	local centerColor = (opts and opts.LaneCenter) or c.LaneCenter
	for lane = 1, RunConfig.LaneCount do
		makePart({
			Name = "Lane",
			Size = Vector3.new(RunConfig.LaneWidth, 4, length),
			CFrame = cf * CFrame.new(RunConfig.laneX(lane), -2, 0),
			-- Voie centrale plus claire, dans l'axe du départ (voie 3 sur 5 ; c'était la voie 2,
			-- reste de la version à 3 voies, corrigé en IMP-015).
			Color = if lane == (RunConfig.LaneCount + 1) / 2 then centerColor else laneColor,
			Studs = true,
		}, parent)
	end
	for lane = 1, RunConfig.LaneCount - 1 do
		makeDecor({
			Name = "Divider",
			Size = Vector3.new(0.4, 0.1, length),
			CFrame = cf * CFrame.new(RunConfig.laneX(lane) + RunConfig.LaneWidth / 2, 0.05, 0),
			Color = c.Divider,
		}, parent)
	end
	for _, s in { -1, 1 } do
		local outer = side == nil or s == side
		if outer or (opts and opts.InnerCurb) then
			makePart({ Name = "Curb", Size = Vector3.new(1, 1.2, length), CFrame = cf * CFrame.new(s * (half + 0.5), 0, 0), Color = c.Curb }, parent)
		end
		if outer and not (opts and opts.NoGround) then
			-- Sol : bande proche (plus claire) puis sol lointain, jusque sous l'eau.
			makePart({ Name = "GroundNear", Size = Vector3.new(24, 20, length), CFrame = cf * CFrame.new(s * (half + 1 + 12), -10, 0), Color = c.GroundNear, Studs = true }, parent)
			makePart({ Name = "GroundFar", Size = Vector3.new(60, 20, length), CFrame = cf * CFrame.new(s * (half + 25 + 30), -10, 0), Color = c.GroundFar, Studs = true }, parent)
		end
	end
	-- Fond sous les voies (masque l'eau entre le sol et les voies).
	makePart({ Name = "Underside", Size = Vector3.new(half * 2 + 2, 16, length), CFrame = cf * CFrame.new(0, -12, 0), Color = c.Cliff }, parent)
end

-- Socle découpé en tronçons de BendStrip studs : chacun peut s'incliner séparément pour le
-- « monde courbé » de la caméra (IMP-009). Tronçons jointifs, rendu identique à plat.
-- Repère : y = 0 au sol du parcours, de z = 0 à z = -longueur ; pivot au centre du segment.
function Common.buildShell(c: ShellColors): Model
	local L = RunConfig.segmentLength()
	local model = Instance.new("Model")
	model.Name = "Shell"
	local strip = RunConfig.BendStrip
	for i = 0, math.floor(L / strip) - 1 do
		Common.strip(c, model, CFrame.new(0, 0, -(i + 0.5) * strip), strip)
	end
	model.WorldPivot = CFrame.new(0, 0, -L / 2)
	return model
end

-- Colline cubique en terrasse (arrière-plan) : pied et terre en deux tons, chapeau d'herbe ou de
-- sable à studs, légèrement débordant côté piste. `x0` = face intérieure, `side` = -1 / 1,
-- z de `z0` à `z0 - length`. Renvoie la hauteur du dessus (pour poser un arbre ou un cactus).
function Common.terrace(side: number, x0: number, depth: number, z0: number, length: number, height: number, bottom: number, dirtA: Color3, dirtB: Color3, cap: Color3, parent: Instance): number
	local xc = side * (x0 + depth / 2)
	local zc = z0 - length / 2
	local capH = 3
	local dirtTop = height - capH
	local split = dirtTop / 2
	makeDecor({ Name = "BackDirt", Size = Vector3.new(depth, split - bottom, length), CFrame = CFrame.new(xc, (split + bottom) / 2, zc), Color = dirtA }, parent)
	makeDecor({ Name = "BackDirt", Size = Vector3.new(depth, dirtTop - split, length), CFrame = CFrame.new(xc, (dirtTop + split) / 2, zc), Color = dirtB, Studs = true }, parent)
	makeDecor({ Name = "BackCap", Size = Vector3.new(depth + 1, capH, length), CFrame = CFrame.new(xc - side * 0.5, height - capH / 2, zc), Color = cap, Studs = true }, parent)
	return height
end

-- Sol peint (IMP-038, partagé depuis IMP-042) : Texture sur le dessus des bandes de sol, aucune pièce de plus à
-- courber. Motif aligné sur les bandes (buildShell) pour ne pas laisser de couture : 25 studs dans la longueur
-- (= RunConfig.BendStrip, une bande), largeur divisant celle de la bande (24 ou 60).
local FLOOR_TILE = { GroundNear = 24, GroundFar = 30 }

-- Texture de sol peint sur le dessus d'une pièce (socle, ou plaque d'une transition entre deux zones, IMP-065).
-- `tint` : teinte de la texture (IMP-117).
function Common.paintPart(part: BasePart, texture: string, tileU: number?, tint: Color3?)
	local t = Instance.new("Texture")
	t.Texture = texture
	t.Face = Enum.NormalId.Top
	t.StudsPerTileU = tileU or FLOOR_TILE.GroundNear
	t.StudsPerTileV = RunConfig.BendStrip
	t.Color3 = tint or Color3.new(1, 1, 1)
	t.Parent = part
end

function Common.paintFloor(shell: Model, texture: string, tint: Color3?)
	for _, part in shell:GetDescendants() do
		if part:IsA("BasePart") and FLOOR_TILE[part.Name] then
			Common.paintPart(part, texture, FLOOR_TILE[part.Name], tint)
		end
	end
end

return Common
