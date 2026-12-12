--!strict
-- Thèmes des enclos personnalisés (IMP-210, choix du propriétaire du 2026-12-12), en données. Un thème remplace l'aspect
-- bois, pierre, or ou cristal de l'enclos ; tous les 5 niveaux, des ornements s'ajoutent :
--   niveaux 1 à 5 : couleurs, poteaux d'angle (Corner) et arche (Gate) ; 6 à 10 : décors autour (Side) ;
--   11 à 15 : objets flottants au-dessus des angles (Float) ; 16 à 20 : deux grandes pièces à l'entrée (Grand).
-- Posé par PenAppearance (serveur). Partagé : l'aperçu de la boutique lit les mêmes données.
-- Blocs : x, y, z, largeur, hauteur, profondeur, couleur ; -Z vers le centre de l'île ; y = 10 : dessus d'un poteau d'angle.

local VoxelModel = require(script.Parent.Parent.VoxelModel)

export type Theme = {
	Colors: { [string]: string }, -- couleur d'origine → couleur du thème
	Neon: { [string]: boolean }?, -- couleurs d'origine qui deviennent lumineuses
	Floor: string,
	Stars: { string }?, -- petits carreaux lumineux semés sur le sol
	Corner: VoxelModel.VoxelData,
	Gate: VoxelModel.VoxelData,
	GateFloat: number?,
	Side: VoxelModel.VoxelData,
	Float: VoxelModel.VoxelData,
	FloatY: number,
	Grand: VoxelModel.VoxelData,
}

-- Couleurs d'origine : VoxelProps FencePost, CornerPost, PlotGate et MapConfig.Plot (comme PenAppearance).
local function colors(list: { string }): { [string]: string }
	local from = { "b87a42", "7a4a28", "d29a5c", "b8a37c", "dccba4", "f2e6c8", "f5bf2e", "ffd966", "ffcf6a", "7dd437" }
	local out = {}
	for i, hex in from do
		out[hex] = list[i]
	end
	return out
end

local function data(name: string, palette: { string }, glow: { number }, boxes: { number }): VoxelModel.VoxelData
	local list = {}
	for _, hex in palette do
		table.insert(list, Color3.fromHex(hex))
	end
	return { Name = name, Size = Vector3.zero, Palette = list, Glow = glow, Boxes = boxes }
end

-- 1 rose, 2 blanc, 3 rouge, 4 menthe, 5 biscuit, 6 jaune, 7 gaufre foncée
local CANDY = { "ff6fb0", "ffffff", "ff3f5f", "6fe8d2", "e2a76a", "ffd84a", "b8733c" }
-- 1 basalte foncé, 2 roche, 3 lave, 4 orange, 5 jaune
local LAVA = { "2c252b", "574a50", "ff4a14", "ff8a2a", "ffe066" }
-- 1 neige, 2 glace, 3 glace profonde, 4 lumière
local ICE = { "f6fdff", "a5dcf7", "4d8fd0", "c8f4ff" }
-- 1 nuit, 2 violet, 3 cyan, 4 rose, 5 or, 6 orange, 7 bleu, 8 blanc
local SPACE = { "251a52", "6a4fd0", "7df3ff", "ff6ae0", "ffe27a", "ff9a4a", "4a8cff", "f4f2ff" }

local PenThemes: { [string]: Theme } = {
	PenCandy = {
		Colors = colors({ "ffffff", "ff4f7d", "ff8fc4", "b8733c", "e2a76a", "f7d3a0", "ff5fa8", "8ff0e0", "fff3a0", "ffa9d6" }),
		Floor = "ffd3ea",
		Corner = data("Lollipop", CANDY, {}, {
			-0.5, 10, -0.5, 1, 4, 1, 2,
			-2, 14, -0.75, 4, 6, 1.5, 1,
			-3, 15, -0.75, 6, 4, 1.5, 1,
			-2, 15, -1, 4, 1, 2, 2,
			-2, 16, -1, 1, 2, 2, 2,
			-2, 18, -1, 3, 1, 2, 2,
			0, 16.5, -1, 1, 1.5, 2, 2,
		}),
		Gate = data("Cupcake", CANDY, {}, {
			-2.5, 0, -2, 5, 2, 4, 5,
			-3.5, 2, -2.5, 7, 1.5, 5, 1,
			-2.5, 3.5, -1.5, 5, 1.5, 3, 2,
			-1, 5, -1, 2, 2, 2, 3,
			-2.5, 2.5, -2.7, 1, 0.5, 0.4, 6,
			1, 2.8, -2.7, 1, 0.5, 0.4, 4,
		}),
		Side = data("CandyCane", CANDY, {}, {
			-0.75, 0, -0.75, 1.5, 2, 1.5, 2,
			-0.75, 2, -0.75, 1.5, 2, 1.5, 3,
			-0.75, 4, -0.75, 1.5, 2, 1.5, 2,
			-0.75, 6, -0.75, 4, 1.5, 1.5, 3,
			1.75, 4.5, -0.75, 1.5, 1.5, 1.5, 2,
			-4.5, 0, -1.5, 3, 2, 3, 4,
			-4, 2, -1, 2, 1, 2, 4,
		}),
		Float = data("WrappedCandy", CANDY, {}, {
			-1.5, 0, -1.5, 3, 3, 3, 6,
			-0.5, -0.1, -1.6, 1, 3.2, 3.2, 2,
			-3, 0.5, -1, 1.5, 2, 2, 1,
			1.5, 0.5, -1, 1.5, 2, 2, 1,
		}),
		FloatY = 23,
		Grand = data("IceCream", CANDY, {}, {
			-2, 0, -2, 4, 3, 4, 7,
			-3, 3, -3, 6, 3, 6, 5,
			-3.5, 6, -3.5, 7, 4, 7, 1,
			-3, 5, -3.7, 1.5, 1.5, 1, 1,
			1, 4.5, -3.7, 1.5, 2, 1, 1,
			-3, 10, -3, 6, 3, 6, 4,
			-2.5, 13, -2.5, 5, 3, 5, 2,
			-1, 16, -1, 2, 2, 2, 3,
			2, 12, 0.5, 1, 7, 1, 7,
		}),
	},
	PenVolcano = {
		Colors = colors({ "574a50", "2c252b", "7a5450", "2c252b", "4a3f46", "6a5a60", "ff6a1a", "ffd24a", "ff8a3a", "74504a" }),
		Neon = { f5bf2e = true, ffd966 = true },
		Floor = "5e4345",
		Corner = data("LavaBrazier", LAVA, { 3, 4, 5 }, {
			-2.5, 10, -2.5, 5, 1.5, 5, 1,
			-2, 11.5, -2, 4, 0.4, 4, 3,
			-2.5, 11.5, -2.5, 1, 1.5, 1, 2,
			1.5, 11.5, -2.5, 1, 1.5, 1, 2,
			-2.5, 11.5, 1.5, 1, 1.5, 1, 2,
			1.5, 11.5, 1.5, 1, 1.5, 1, 2,
			-1, 11.9, -1, 2, 2.5, 2, 4,
			-0.5, 14.4, -0.5, 1, 1.6, 1, 5,
		}),
		Gate = data("SmallVolcano", LAVA, { 3, 4, 5 }, {
			-4, 0, -2, 8, 1.5, 4, 1,
			-3, 1.5, -1.5, 6, 1.5, 3, 2,
			-2, 3, -1, 4, 1.5, 2, 1,
			-1, 4.5, -0.7, 2, 1, 1.4, 4,
			-0.6, 1.5, -1.8, 1.2, 3, 0.9, 3,
			-0.6, 0, -2.3, 1.2, 1.6, 0.5, 3,
		}),
		Side = data("LavaPool", LAVA, { 3, 4, 5 }, {
			-3, 0, -2, 6, 0.6, 4, 1,
			-2.5, 0.6, -1.5, 5, 0.2, 3, 3,
			-3.5, 0, -2.5, 2, 4, 2, 2,
			1.5, 0, 0.5, 2, 6, 2, 2,
			2.5, 0, -2, 1.5, 2.5, 1.5, 1,
			-0.5, 0.8, -0.5, 1, 1, 1, 5,
		}),
		Float = data("MoltenRock", LAVA, { 3, 4, 5 }, {
			-1.5, 0, -1.5, 3, 3, 3, 1,
			-2, 0.5, -1, 4, 2, 2, 2,
			-0.6, -0.3, -1.7, 1.2, 3.6, 3.4, 3,
		}),
		FloatY = 19,
		Grand = data("Volcano", LAVA, { 3, 4, 5 }, {
			-6, 0, -6, 12, 3, 12, 1,
			-5, 3, -5, 10, 3, 10, 2,
			-3.5, 6, -3.5, 7, 3, 7, 1,
			-2.5, 9, -2.5, 5, 2, 5, 2,
			-1.75, 11, -1.75, 3.5, 0.4, 3.5, 3,
			-1, 9, -2.8, 2, 2.2, 0.5, 3,
			-1, 6, -3.8, 2, 3.1, 1.4, 3,
			0, 3, -5.3, 2, 3.1, 1.9, 3,
			0, 0, -6.3, 2, 3.1, 1.4, 3,
			-1, 11.4, -1, 2, 2.6, 2, 4,
			-0.5, 14, -0.5, 1, 2, 1, 5,
		}),
	},
	PenIce = {
		Colors = colors({ "bfe9fb", "5aa6e0", "e6f8ff", "4d8fd0", "a5dcf7", "e9f9ff", "3f7fd8", "c8f4ff", "9fe8ff", "b4e4f8" }),
		Neon = { ffd966 = true },
		Floor = "dcf4ff",
		Corner = data("IceSpire", ICE, { 4 }, {
			-2, 10, -2, 4, 1, 4, 1,
			-1.5, 11, -1.5, 3, 4, 3, 2,
			-1, 15, -1, 2, 3, 2, 3,
			-0.5, 18, -0.5, 1, 3, 1, 4,
			1, 11, -2, 1.5, 2.5, 1.5, 3,
			-2.5, 11, 0.5, 1.5, 3, 1.5, 2,
		}),
		Gate = data("Snowflake", ICE, { 4 }, {
			-1, 3, -0.6, 2, 2, 1.2, 4,
			-0.5, 0, -0.4, 1, 8, 0.8, 1,
			-4, 3.5, -0.4, 8, 1, 0.8, 1,
			-1.5, 6, -0.4, 3, 1, 0.8, 2,
			-1.5, 1, -0.4, 3, 1, 0.8, 2,
			-3, 2.5, -0.4, 1, 3, 0.8, 2,
			2, 2.5, -0.4, 1, 3, 0.8, 2,
		}),
		GateFloat = 1,
		Side = data("IceCrystals", ICE, { 4 }, {
			-3.5, 0, -2.5, 7, 1, 5, 1,
			-1.25, 1, -1.25, 2.5, 6, 2.5, 2,
			-0.75, 7, -0.75, 1.5, 2, 1.5, 4,
			-3, 1, -0.5, 1.75, 3, 1.75, 3,
			1.5, 1, -1.5, 1.75, 4, 1.75, 3,
		}),
		Float = data("IceStar", ICE, { 4 }, {
			-1.5, 0, -1.5, 3, 3, 3, 2,
			-0.75, -1.5, -0.75, 1.5, 6, 1.5, 4,
			-2.5, 0.75, -0.75, 5, 1.5, 1.5, 3,
		}),
		FloatY = 25,
		Grand = data("IceTower", ICE, { 4 }, {
			-4, 0, -4, 8, 2, 8, 3,
			-3, 2, -3, 6, 9, 6, 2,
			-3.5, 11, -3.5, 7, 1, 7, 1,
			-3.5, 12, -3.5, 1.5, 1.5, 1.5, 1,
			2, 12, -3.5, 1.5, 1.5, 1.5, 1,
			-3.5, 12, 2, 1.5, 1.5, 1.5, 1,
			2, 12, 2, 1.5, 1.5, 1.5, 1,
			-2, 12, -2, 4, 3, 4, 3,
			-1.25, 15, -1.25, 2.5, 3, 2.5, 2,
			-0.5, 18, -0.5, 1, 3.5, 1, 4,
			-1, 5, -3.2, 2, 4, 0.5, 4,
		}),
	},
	PenGalaxy = {
		Colors = colors({ "4a36a0", "251a52", "8a6af5", "251a52", "3d2c80", "6a52c0", "ff6ae0", "7df3ff", "c9a2ff", "35277a" }),
		Neon = { f5bf2e = true, ffd966 = true },
		Floor = "261c58",
		Stars = { "ffffff", "7df3ff", "ffe27a", "ff9aea" },
		Corner = data("RingedPlanet", SPACE, { 3, 4 }, {
			-0.5, 10, -0.5, 1, 1.5, 1, 3,
			-2, 11.5, -2, 4, 4, 4, 6,
			-2.4, 12.2, -1.5, 4.8, 2.6, 3, 6,
			-1.5, 12.2, -2.4, 3, 2.6, 4.8, 6,
			-4, 13.2, -4, 8, 0.6, 8, 5,
		}),
		Gate = data("GoldStar", SPACE, { 3, 4 }, {
			-1, 0, -0.75, 2, 7, 1.5, 5,
			-3.5, 2.5, -0.75, 7, 2, 1.5, 5,
			-2, 1.5, -0.75, 4, 4, 1.5, 5,
		}),
		GateFloat = 1.5,
		Side = data("Meteor", SPACE, { 3, 4, 5 }, {
			-2.5, 0, -2, 5, 2.5, 4, 1,
			-1.5, 2.5, -1, 3, 1.2, 2.5, 2,
			-1.5, 1, -2.3, 1.5, 1, 0.6, 4,
			1, 2.5, 0.2, 1, 3.5, 1, 3,
			-2.4, 2.5, 0.6, 1, 2.2, 1, 4,
		}),
		Float = data("Moon", SPACE, { 3, 4, 5 }, {
			-1.5, 0, -1.5, 3, 3, 3, 7,
			-2.75, 1.2, -2.75, 5.5, 0.5, 5.5, 4,
		}),
		FloatY = 21,
		Grand = data("Rocket", SPACE, { 3, 5, 6 }, {
			-4.5, 0, -4.5, 9, 1, 9, 1,
			-2, 3, -2, 4, 9, 4, 8,
			-2.1, 10, -2.1, 4.2, 1, 4.2, 4,
			-1.5, 12, -1.5, 3, 2, 3, 4,
			-0.75, 14, -0.75, 1.5, 2, 1.5, 4,
			-1, 7, -2.3, 2, 2, 0.5, 3,
			-4, 1, -0.5, 2, 5, 1, 4,
			2, 1, -0.5, 2, 5, 1, 4,
			-0.5, 1, -4, 1, 4, 2, 4,
			-0.5, 1, 2, 1, 5, 2, 4,
			-1, 1, -1, 2, 2, 2, 6,
		}),
	},
}

return PenThemes
