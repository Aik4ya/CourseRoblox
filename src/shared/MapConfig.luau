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

	-- Réservé pour IMP-002 : anneau des 8 terrains (l'axe nord reste libre).
	PlotRing = {
		Radius = 170,
		Count = 8,
	},

	Water = {
		Radius = 900,
		Level = -18,
		Color = Color3.fromRGB(70, 170, 235),
	},
}

return MapConfig
