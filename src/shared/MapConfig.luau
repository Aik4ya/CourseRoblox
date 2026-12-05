--!strict
-- Dimensions et couleurs du hub. Tout le hub est généré à partir de ces valeurs.
-- Convention : le nord est -Z (vers l'entrée des courses). Unités en studs.

local MapConfig = {
	Island = {
		Radius = 260, -- diamètre 520
		GrassThickness = 4,
		DirtDepth = 30,
		GrassColor = Color3.fromRGB(100, 200, 45), -- vert vif (références Illustrations/)
		DirtColor = Color3.fromRGB(150, 105, 65),
		StudRowWidth = 4, -- largeur des bandes à studs de la pelouse
		StudRadius = 256, -- pelouse à studs jusqu'à la face intérieure de la falaise
	},

	-- Falaise en damier terracotta avec rebord d'herbe autour de l'île (IMP-003, remplace les rochers gris).
	Cliff = {
		Segments = 64,
		OuterRadius = 262,
		Depth = 6,
		RowHeight = 9,
		Rows = 2, -- de -21 à -3 (l'eau est à -18)
		CapHeight = 3.4, -- rebord d'herbe de -3 à +0.4
		ColorA = Color3.fromRGB(215, 130, 75),
		ColorB = Color3.fromRGB(185, 105, 60),
		CapColor = Color3.fromRGB(85, 185, 40),
	},

	Plaza = {
		Radius = 50,
		StudRowWidth = 1, -- bandes fines : bord du cercle plus régulier (IMP-004)
		Color = Color3.fromRGB(245, 225, 170),
		BorderColor = Color3.fromRGB(230, 190, 120),
	},

	Spawn = {
		Size = Vector3.new(12, 1, 12),
		Color = Color3.fromRGB(255, 205, 60),
	},

	RunEntrance = {
		AvenueWidth = 60,
		-- Même couleur que la place, dessus à 0.35 (entre la bordure 0.3 et la place 0.4) et départ
		-- sous la place : raccord sans vide ni décalage (IMP-004).
		AvenueColor = Color3.fromRGB(245, 225, 170),
		AvenueTop = 0.35,
		AvenueStartZ = -38, -- les coins de l'allée (x = ±30) sont sous la place (r = 48,4 < 50)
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
		FloorColor = Color3.fromRGB(150, 230, 70),
		CheckerColor = Color3.fromRGB(125, 212, 55), -- damier 2 tons (IMP-003)
		CheckerCells = 8, -- 8 x 8 cases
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

	-- Couloir vers la forêt enchantée, au-delà du portail, hors de l'île (IMP-003).
	ForestGate = {
		StartZ = -239, -- dos des piliers du portail
		Length = 140,
		WallThickness = 8, -- murs alignés sur les piliers (x = ±34)
		WallHeight = 20,
		BaseY = -24, -- pied des murs et du sol, sous l'eau
		CheckLength = 14,
		CheckRowHeight = 12, -- 2 rangées visibles de -4 à 20
		FloorColor = Color3.fromRGB(110, 215, 50),
		SignText = "FORÊT ENCHANTÉE",
		SignColor = Color3.fromRGB(90, 60, 40),
		SignTextColor = Color3.fromRGB(255, 225, 90),
		ForestColor = Color3.fromRGB(45, 140, 50), -- lisière qui ferme le couloir
	},

	-- Végétation cubique légère (IMP-003). Placement calculé, graine fixe.
	Vegetation = {
		Seed = 7,
		TrunkColor = Color3.fromRGB(125, 85, 50),
		LeafColors = {
			Color3.fromRGB(80, 190, 50),
			Color3.fromRGB(60, 160, 45),
			Color3.fromRGB(255, 150, 200), -- arbre en fleurs : touche « enchantée »
		},
		BushColor = Color3.fromRGB(65, 170, 45),
		RockColor = Color3.fromRGB(150, 150, 160),
		FlowerColors = {
			Color3.fromRGB(255, 90, 90),
			Color3.fromRGB(255, 220, 60),
			Color3.fromRGB(255, 255, 255),
			Color3.fromRGB(180, 110, 255),
		},
		StemColor = Color3.fromRGB(60, 150, 40),
	},

	-- Panneaux d'amélioration, un jeu par terrain, le long du côté extérieur -X local (IMP-004).
	-- Purement visuels : aucun clic, aucune logique. LevelText / CostText sont des emplacements réservés.
	UpgradePanels = {
		Width = 14,
		Height = 11,
		BottomY = 2.5, -- bas du panneau au-dessus du sol
		Offset = 4, -- distance au bord du terrain
		FrontStart = 8, -- premier panneau à 8 studs du coin avant
		Gap = 4, -- espace entre les deux panneaux
		PostColor = Color3.fromRGB(120, 80, 50),
		FrameColor = Color3.fromRGB(255, 255, 255),
		LevelText = "Niveau —",
		CostText = "Coût : —",
		Skills = {
			{
				Id = "Capacity",
				Title = "CAPACITÉ",
				Description = "Transporte plus de créatures",
				Icon = "🎒",
				Color = Color3.fromRGB(255, 150, 40),
			},
			{
				Id = "Luck",
				Title = "CHANCE",
				Description = "Plus de créatures rares",
				Icon = "🍀",
				Color = Color3.fromRGB(70, 190, 90),
			},
		},
	},

	-- Deux boutiques de part et d'autre de l'allée, comptoir tourné vers l'allée (IMP-004). Visuel uniquement.
	Shops = {
		Z = -190,
		Width = 22, -- le long de l'allée
		Depth = 14,
		Clearance = 8, -- distance entre le bord de l'allée et la boutique
		WoodColor = Color3.fromRGB(150, 100, 60),
		PlatformColor = Color3.fromRGB(235, 205, 150),
		Shop1 = { -- côté ouest
			Sign = "BOUTIQUE",
			StripeA = Color3.fromRGB(240, 70, 70),
			StripeB = Color3.fromRGB(255, 255, 255),
			Accent = Color3.fromRGB(255, 205, 60),
		},
		Shop2 = { -- côté est, identité distincte
			Sign = "MARCHÉ",
			RoofA = Color3.fromRGB(140, 80, 220),
			RoofB = Color3.fromRGB(255, 200, 60),
			Accent = Color3.fromRGB(60, 190, 230),
		},
	},

	-- Collines arrondies autour de l'île + barrière invisible sur leur crête (IMP-004).
	Hills = {
		Seed = 11,
		InnerCount = 40,
		InnerFootRadius = 252, -- pied intérieur des collines (juste derrière les rochers du bord)
		InnerCenterY = -30,
		InnerRadiusMin = 65,
		InnerRadiusMax = 85,
		OuterCount = 28,
		OuterFootRadius = 330,
		OuterCenterY = -60,
		OuterRadiusMin = 110,
		OuterRadiusMax = 150,
		TreeEvery = 3, -- un arbre toutes les 3 collines intérieures
		InnerColors = { Color3.fromRGB(95, 195, 55), Color3.fromRGB(80, 180, 50) },
		OuterColor = Color3.fromRGB(120, 195, 105), -- plus clair : effet de distance
		CorridorMargin = 2, -- jeu laissé autour du couloir de la forêt
		BoundaryRadius = 312, -- au niveau de la crête des collines intérieures
		BoundarySegments = 64,
		BoundaryBottom = -30,
		BoundaryTop = 300,
		BoundaryThickness = 4,
	},

	Water = {
		Radius = 900,
		Level = -18,
		Color = Color3.fromRGB(70, 170, 235),
	},
}

return MapConfig
