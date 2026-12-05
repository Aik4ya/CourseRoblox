--!strict
-- Dimensions et couleurs du hub. Tout le hub est généré à partir de ces valeurs.
-- Convention : le nord est -Z (vers l'entrée des courses). Unités en studs.

local MapConfig = {
	Island = {
		Radius = 260, -- diamètre 520
		GrassThickness = 4,
		DirtDepth = 30,
		CliffBlockCount = 56, -- blocs rocheux autour du bord
		GrassColor = Color3.fromRGB(110, 200, 80),
		DirtColor = Color3.fromRGB(150, 105, 65),
		RockColor = Color3.fromRGB(140, 140, 150),
	},

	Plaza = {
		Radius = 50,
		Color = Color3.fromRGB(245, 225, 170),
		BorderColor = Color3.fromRGB(230, 190, 120),
	},

	Spawn = {
		Size = Vector3.new(12, 1, 12),
		Color = Color3.fromRGB(255, 205, 60),
	},

	RunEntrance = {
		AvenueWidth = 60,
		AvenueColor = Color3.fromRGB(235, 210, 150),
		GateDistance = 235, -- distance du centre au portail
		GateHeight = 40,
		PillarSize = 8,
		GateColor = Color3.fromRGB(255, 120, 60),
		GateTrimColor = Color3.fromRGB(255, 220, 80),
	},

	-- Anneau des 8 terrains (IMP-002). Ouverture de 80° réservée au nord pour l'allée des courses :
	-- les terrains sont à ±40°, ±80°, ±120°, ±160° du nord (espacement de 40°).
	PlotRing = {
		Radius = 185, -- distance centre de l'île → centre d'un terrain
		Count = 8,
		AngleStep = 40, -- degrés entre deux terrains
		FirstAngle = 40, -- degrés depuis le nord pour le premier terrain de chaque côté
	},

	Plot = {
		Size = 80, -- terrain carré 80 x 80
		BorderWidth = 2,
		FloorColor = Color3.fromRGB(130, 215, 95),
		EntranceWidth = 16, -- ouverture de la clôture côté centre
		FenceHeight = 3.5, -- clôture basse, non imposante
		FencePostSpacing = 8,
		FenceWoodColor = Color3.fromRGB(245, 240, 225),
		PathWidth = 12,
		PathColor = Color3.fromRGB(235, 210, 150),
		SignColor = Color3.fromRGB(120, 80, 50),
		FreeText = "Libre",
		-- Une couleur franche par terrain (bordure, chapeaux de poteaux, panneau).
		Colors = {
			Color3.fromRGB(255, 90, 90),
			Color3.fromRGB(255, 160, 50),
			Color3.fromRGB(255, 215, 50),
			Color3.fromRGB(90, 200, 90),
			Color3.fromRGB(60, 190, 230),
			Color3.fromRGB(90, 120, 255),
			Color3.fromRGB(170, 100, 240),
			Color3.fromRGB(255, 110, 200),
		},
	},

	Water = {
		Radius = 900,
		Level = -18,
		Color = Color3.fromRGB(70, 170, 235),
	},
}

return MapConfig
