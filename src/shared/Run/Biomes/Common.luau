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

-- Socle découpé en tronçons de BendStrip studs : chacun peut s'incliner séparément pour le
-- « monde courbé » de la caméra (IMP-009). Tronçons jointifs, rendu identique à plat.
-- Repère : y = 0 au sol du parcours, de z = 0 à z = -longueur ; pivot au centre du segment.
function Common.buildShell(c: ShellColors): Model
	local L = RunConfig.segmentLength()
	local model = Instance.new("Model")
	model.Name = "Shell"
	local half = RunConfig.trackHalfWidth()
	local strip = RunConfig.BendStrip
	for i = 0, math.floor(L / strip) - 1 do
		local z = -(i + 0.5) * strip
		for lane = 1, RunConfig.LaneCount do
			makePart({
				Name = "Lane",
				Size = Vector3.new(RunConfig.LaneWidth, 4, strip),
				CFrame = CFrame.new(RunConfig.laneX(lane), -2, z),
				-- Voie centrale plus claire, dans l'axe du départ (voie 3 sur 5 ; c'était la voie 2,
				-- reste de la version à 3 voies, corrigé en IMP-015).
				Color = if lane == (RunConfig.LaneCount + 1) / 2 then c.LaneCenter else c.Lane,
				Studs = true,
			}, model)
		end
		for lane = 1, RunConfig.LaneCount - 1 do
			makeDecor({
				Name = "Divider",
				Size = Vector3.new(0.4, 0.1, strip),
				CFrame = CFrame.new(RunConfig.laneX(lane) + RunConfig.LaneWidth / 2, 0.05, z),
				Color = c.Divider,
			}, model)
		end
		for _, side in { -1, 1 } do
			makePart({ Name = "Curb", Size = Vector3.new(1, 1.2, strip), CFrame = CFrame.new(side * (half + 0.5), 0.6 - 0.6, z), Color = c.Curb }, model)
			-- Sol : bande proche (plus claire) puis sol lointain, jusque sous l'eau.
			makePart({ Name = "GroundNear", Size = Vector3.new(24, 20, strip), CFrame = CFrame.new(side * (half + 1 + 12), -10, z), Color = c.GroundNear, Studs = true }, model)
			makePart({ Name = "GroundFar", Size = Vector3.new(60, 20, strip), CFrame = CFrame.new(side * (half + 25 + 30), -10, z), Color = c.GroundFar, Studs = true }, model)
		end
		-- Fond sous les voies (masque l'eau entre le sol et les voies).
		makePart({ Name = "Underside", Size = Vector3.new(half * 2 + 2, 16, strip), CFrame = CFrame.new(0, -12, z), Color = c.Cliff }, model)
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

return Common
