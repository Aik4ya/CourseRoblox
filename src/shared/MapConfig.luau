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

	-- Place du spawn « Portail-boussole » (IMP-020). Angles en degrés depuis le nord (-Z), sens horaire vu du ciel.
	-- Le totem et les props voxel viennent de art/blender/spawn_props.py (données dans src/server/Map/VoxelProps).
	SpawnPlaza = {
		InlayThickness = 0.3,
		InlayRowWidth = 2, -- bandes des anneaux : bord en escalier, style cubique
		-- Rosace au sol (dessus au-dessus du sol de la place à 0.4, hauteurs distinctes : pas de z-fighting)
		InnerRing = { Inner = 15, Outer = 17, Top = 0.55 },
		OuterRing = { Inner = 41, Outer = 43, Top = 0.55 },
		MainArms = { From = 17, To = 41, NorthTo = 47, Width = 10, Step = 2, Top = 0.6 },
		DiagonalArms = { From = 17, To = 32, Width = 6, Step = 2, Top = 0.58 },
		Gold = Color3.fromRGB(245, 191, 46),
		GoldDark = Color3.fromRGB(201, 143, 23),
		Red = Color3.fromRGB(232, 66, 58), -- l'aiguille : la branche nord, vers l'allée des courses
		Teal = Color3.fromRGB(43, 158, 149),
		-- Dalles d'apparition : au nord du totem, de part et d'autre de l'aiguille. Les joueurs regardent le nord.
		Pads = {
			Size = 6,
			Top = 0.95,
			RimMargin = 0.6,
			RimTop = 0.75,
			Color = Color3.fromRGB(255, 205, 60),
			Positions = { { Angle = -22.5, Radius = 24 }, { Angle = 22.5, Radius = 24 }, { Angle = -22.5, Radius = 34 }, { Angle = 22.5, Radius = 34 } },
		},
		-- Échelle des props voxel : studs par brique.
		TotemScale = 1, -- ~43 studs de haut : repère visible de toute l'île
		Lanterns = { Scale = 0.75, Radius = 46, Angles = { -60, 60, -100, 100, -140, 140, 180 }, LightRange = 16, LightBrightness = 1.2 },
		-- Bancs et bacs à fleurs dans les secteurs libres entre les chemins des terrains (chemins à ±40, ±80,
		-- ±120, ±160 ; à r = 34 chaque secteur libre fait ~12 studs). Chaque groupe a sa lanterne derrière, à r = 46.
		Benches = { Scale = 0.6, Radius = 34, Angles = { -100, 100, -140, 140 } },
		Planters = { Scale = 0.7, Radius = 34, Angles = { -60, 60, 180 } },
		Crystal = {
			Color = Color3.fromRGB(79, 240, 224),
			LightRange = 24,
			LightBrightness = 2,
			BeamHeight = 90, -- colonne de lumière au-dessus du cristal, visible de loin
			SpinSpeed = 0.6, -- radians par seconde (client, HubAmbience)
		},
	},

	RunEntrance = {
		AvenueWidth = 60,
		-- Même couleur que la place, dessus à 0.35 (entre la bordure 0.3 et la place 0.4) et départ
		-- sous la place : raccord sans vide ni décalage (IMP-004).
		AvenueColor = Color3.fromRGB(245, 225, 170),
		AvenueTop = 0.35,
		AvenueStartZ = -38, -- les coins de l'allée (x = ±30) sont sous la place (r = 48,4 < 50)
		-- Décor de l'allée (IMP-023, AvenueBuilder) : tapis rouge dans le prolongement de l'aiguille de la rosace,
		-- liseré or, bordures en pierre, chevrons dorés vers le départ, lanternes et étendards voxel sur les côtés.
		-- Le tapis s'arrête avant les marquages des voies de la ligne de départ (StartLine.LaneGuideLength).
		RunnerFromZ = -50,
		RunnerWidth = 6,
		RunnerTop = 0.5,
		RunnerColor = Color3.fromRGB(232, 66, 58),
		TrimWidth = 8,
		TrimTop = 0.45,
		TrimColor = Color3.fromRGB(245, 191, 46),
		CurbWidth = 2,
		CurbTop = 0.5,
		CurbColor = Color3.fromRGB(220, 203, 164),
		ChevronZ = { -80, -110, -140, -170, -200 },
		ChevronColor = Color3.fromRGB(235, 160, 25), -- or foncé : lisible sur le crème de l'allée
		ChevronTop = 0.55,
		PropX = 33, -- sur la pelouse, juste au bord de l'allée (x = ±30)
		PropZ = { -70, -95, -120, -145, -170, -220 }, -- lanterne et étendard en alternance ; rien devant les boutiques (z -179 à -201)
		LanternScale = 0.75,
		BannerScale = 0.8,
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
		-- Clôture basse, non imposante (IMP-021) : poteaux voxel (VoxelProps/FencePost, ~7 studs avec le bouton),
		-- poteaux d'angle plus gros, deux planches à studs entre eux.
		FencePostSpacing = 10,
		FencePostScale = 1,
		CornerPostScale = 1,
		RailHeights = { 2.2, 3.9 },
		RailColor = Color3.fromRGB(210, 154, 92),
		PathWidth = 12,
		PathColor = Color3.fromRGB(235, 210, 150),
		PathCurbColor = Color3.fromRGB(220, 203, 164), -- bordures en pierre des chemins (IMP-023)
		SignArchDistance = 14, -- arche du panneau propriétaire, en avant de l'enclos (IMP-005)
		GateScale = 1, -- arche voxel (VoxelProps/PlotGate) : passage libre de 14 studs, 19 de haut
		SignBoardSize = Vector3.new(13.8, 3.6, 0.8), -- panneau du nom, entre les piliers, sous la poutre
		SignBoardY = 9.2,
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

	-- Ligne de départ des courses (IMP-008), accolée au bord nord de l'île depuis IMP-012
	-- (le couloir de la forêt a été supprimé). Son plan z est RunConfig.StartLineZ (= StartLine.Z).
	StartLine = {
		Z = -262, -- bord extérieur de la falaise de l'île (Cliff.OuterRadius)
		ApronColor = Color3.fromRGB(150, 105, 65), -- socle sous le prolongement de l'allée (terre de l'île)
		CheckerRows = 2,
		CheckerCell = 2.5, -- damier de 24 × 2 cases sur toute la largeur du passage
		-- Arche voxel (VoxelProps/StartArch, IMP-023) : passage libre |x| < 26 (5 voies jusqu'à ±25), piliers contre
		-- les flancs des collines (x = ±30). Les blocs voxel n'ont pas de collision : un bloc invisible par pilier.
		ArchZ = 2, -- centre de l'arche, côté île de la ligne
		ArchScale = 1,
		PillarX = 29,
		PillarSize = Vector3.new(6, 22, 4),
		BannerSize = Vector3.new(30, 5, 0.6),
		BannerY = 16.5,
		BannerColor = Color3.fromRGB(255, 120, 60),
		BannerTextColor = Color3.fromRGB(255, 255, 255),
		BannerText = "DÉPART",
		CapColors = { Color3.fromRGB(230, 60, 60), Color3.fromRGB(70, 140, 240) }, -- champignons lanternes voxel
		MushroomX = 29,
		MushroomZ = 11, -- côté île, derrière le socle des piliers
		MushroomScale = 0.6,
		LaneGuideLength = 40, -- marquage des 3 voies sur le sol avant la ligne
		GuideColor = Color3.fromRGB(255, 246, 222),
	},

	-- Végétation cubique légère (IMP-003). Placement calculé, graine fixe.
	Vegetation = {
		Seed = 7,
		-- Modèles voxel (VoxelProps, IMP-026 : art/blender/nature_props.py) ; tronc, rocher et tiges colorés dans le script.
		TreeScale = 1,
		TierTreeChance = 0.35, -- part des arbres en étages (les autres sont ronds)
		TrunkHeight = 9, -- bloc de collision invisible du tronc (en briques, avant l'échelle)
		LeafColors = {
			Color3.fromRGB(80, 190, 50),
			Color3.fromRGB(60, 160, 45),
			Color3.fromRGB(255, 150, 200), -- arbre en fleurs : touche « enchantée »
		},
		BushColor = Color3.fromRGB(65, 170, 45),
		FlowerColors = {
			Color3.fromRGB(255, 90, 90),
			Color3.fromRGB(255, 220, 60),
			Color3.fromRGB(255, 255, 255),
			Color3.fromRGB(180, 110, 255),
		},
		MushroomScale = 0.45, -- champignon lanterne (VoxelProps/MushroomLamp), un par espace entre terrains
		MushroomColors = { Color3.fromRGB(230, 60, 60), Color3.fromRGB(70, 140, 240), Color3.fromRGB(180, 110, 255) },
	},

	-- Panneaux d'amélioration, un jeu par terrain, devant l'enclos de part et d'autre de l'entrée (IMP-004, déplacés en IMP-005).
	-- Affichage et achat côté client (UpgradePanels) ; LevelText / CostText : terrain libre ou panneau pas encore actif.
	UpgradePanels = {
		Width = 14,
		Height = 11,
		BottomY = 2, -- bas du panneau au-dessus du sol (dans le cadre du stand voxel, IMP-021)
		StandScale = 1, -- stand voxel (VoxelProps/UpgradeStand) : cadre en bois, toit à la couleur de l'amélioration
		IconScale = 0.7, -- icône voxel (sac, trèfle) posée sur le toit
		IconY = 17,
		IconSpinSpeed = 0.8, -- rad/s : l'icône tourne et flotte au-dessus du toit (client, HubAmbience)
		IconBobHeight = 0.6,
		FrontOffset = 3, -- devant la clôture avant, côté centre (IMP-005)
		EntranceMargin = 7, -- espace entre l'entrée de l'enclos et chaque panneau : hors de l'axe des piliers de l'arche (IMP-021)
		SlotSpacing = 21, -- entre deux panneaux du même côté (toit de 20 studs)
		SlotForward = 4, -- avancée de chaque rang vers le centre : dégage le poteau d'angle et ses ornements
		LevelText = "Niveau —",
		CostText = "Coût : —",
		Skills = {
			{
				Id = "Capacity",
				Title = "CAPACITÉ",
				Description = "Transporte plus de créatures",
				Icon = "🎒",
				Color = Color3.fromRGB(255, 150, 40),
				Side = 1, -- vu du chemin : 1 = à gauche de l'entrée, -1 = à droite
				Slot = 0, -- rang en partant de l'entrée
			},
			{
				Id = "Pen",
				Title = "ENCLOS",
				Description = "Plus de places",
				Icon = "🏡",
				Color = Color3.fromRGB(60, 150, 240),
				Side = 1,
				Slot = 1,
			},
			{
				Id = "Luck",
				Title = "CHANCE",
				Description = "Plus de créatures rares",
				Icon = "🍀",
				Color = Color3.fromRGB(70, 190, 90),
				Side = -1,
				Slot = 0,
			},
		},
	},

	-- Deux boutiques de part et d'autre de l'allée, comptoir tourné vers l'allée (IMP-004). Visuel uniquement.
	Shops = {
		Z = -190,
		Width = 22, -- le long de l'allée
		Depth = 14,
		Clearance = 8, -- distance entre le bord de l'allée et la boutique
		-- Modèles voxel (VoxelProps, IMP-024 : art/blender/shop_props.py, couleurs dans le script). Enseigne = pièce Roblox.
		CounterTop = 5, -- dessus du plateau du comptoir voxel : emplacements « Display »
		CounterZ = -5.5,
		SignSize = Vector3.new(16, 3.6, 0.8),
		Shop1 = { -- côté ouest : échoppe, enseigne au fond, au-dessus de l'auvent
			Model = "ShopStall",
			Sign = "BOUTIQUE",
			SignY = 15.2, -- liseré posé sur l'auvent (dessus à y = 13)
			SignZ = 6,
			SignColor = Color3.fromRGB(240, 70, 70),
			SignTrim = Color3.fromRGB(255, 205, 60),
		},
		Shop2 = { -- côté est : kiosque, enseigne en fronton devant le toit
			Model = "MarketKiosk",
			Sign = "MARCHÉ",
			SignY = 13,
			SignZ = -10.8,
			SignColor = Color3.fromRGB(140, 80, 220),
			SignTrim = Color3.fromRGB(255, 200, 60),
		},
	},

	-- Collines en terrasses (référence Illustrations/egg3) autour de l'île (IMP-004, refaites en IMP-005).
	-- Terre en damier, rebord d'herbe en dents irrégulières, arbres cubiques sur le dessus.
	-- Au nord, elles s'ouvrent juste à la largeur de la ligne de départ (GapHalfWidth, IMP-012) :
	-- leurs flancs touchent les piliers de l'arche, en gradins vers la piste.
	Hills = {
		Seed = 11,
		Segments = 64,
		GapHalfWidth = 30, -- = RunConfig.StartHalfWidth : face des collines contre les piliers de l'arche (x = ±30)
		GapTierStep = 24, -- la terrasse haute est en retrait d'autant : gradins, la forêt reste visible depuis la ligne
		GapCheckLength = 12, -- longueur des blocs de damier sur les flancs côté piste
		Bottom = -21,
		DirtRows = 2,
		CapMin = 2, -- épaisseur minimale du rebord d'herbe
		CapDrops = { 0, 1.5, 3 }, -- longueurs des « coulures » d'herbe sous le rebord
		CapSubBlocks = 3, -- dents par segment
		CapLip = 0.4, -- débord de l'herbe côté île (évite le z-fighting avec la terre)
		LipDepth = 1, -- profondeur de la bande avant (dents) ; la dalle d'herbe commence derrière
		SeamOffset = 0.1, -- décalage d'un segment sur deux : supprime le z-fighting entre segments voisins (IMP-005b)
		DirtA = Color3.fromRGB(150, 95, 55),
		DirtB = Color3.fromRGB(125, 78, 45),
		GrassA = Color3.fromRGB(90, 210, 40),
		GrassB = Color3.fromRGB(115, 230, 55),
		Tiers = {
			{ Inner = 256, Depth = 40, Top = 16, TreeEvery = 5 },
			{ Inner = 284, Depth = 50, Top = 34, TreeEvery = 3 },
		},
		-- Barrière invisible : en haut des collines, fermée au nord par deux murs au-dessus des flancs côté piste.
		BoundaryTopRadius = 320,
		BoundaryBottom = -10, -- au-dessus de l'eau : sous l'eau translucide, les murs invisibles créent des zones sombres
		BoundaryTop = 300,
		BoundaryThickness = 4,
		BoundaryArcStep = 6, -- degrés par segment de barrière
	},

	-- Deux panneaux de classement au sud de la place, face au spawn (IMP-007). Visuel uniquement :
	-- les lignes affichent des données FICTIVES de présentation (Sample). Les parts sont nommées
	-- « LeaderboardBoard » avec l'attribut « Board » (convention du module Leaderboard de LihFolk),
	-- et chaque ligne « Row1 » … « Row10 » contient « Rank », « Name », « Value » à remplir plus tard.
	Leaderboards = {
		Radius = 125, -- distance au centre, dans l'axe sud (entre les chemins des Plot1 et Plot8)
		Spacing = 23, -- entre les centres des deux panneaux (cadres voxel de 22 : 1 stud entre eux)
		Width = 14,
		Height = 22,
		BaseY = 2, -- Width, Height et BaseY sont ceux du cadre voxel (VoxelProps/BoardFrame, IMP-024) : ne pas changer seuls
		IconY = 27.5, -- au-dessus du socle d'icône du cadre (y = 27)
		IconScale = 0.8,
		IconSpinSpeed = 0.8,
		IconBobHeight = 0.6,
		Gold = Color3.fromRGB(255, 200, 40),
		Silver = Color3.fromRGB(200, 205, 215),
		Bronze = Color3.fromRGB(215, 135, 70),
		SampleNote = "Aperçu — données fictives",
		Boards = {
			{
				Id = "BestDistance",
				Title = "BEST DISTANCE",
				Subtitle = "Distance max en une course",
				Unit = " m",
				BoardColor = Color3.fromRGB(35, 60, 110),
				Accent = Color3.fromRGB(60, 190, 230),
				Sample = {
					{ "Aventurier01", "5 240" }, { "Aventurier02", "4 810" }, { "Aventurier03", "4 475" },
					{ "Aventurier04", "3 990" }, { "Aventurier05", "3 620" }, { "Aventurier06", "3 305" },
					{ "Aventurier07", "2 980" }, { "Aventurier08", "2 710" }, { "Aventurier09", "2 455" },
					{ "Aventurier10", "2 190" },
				},
			},
			{
				Id = "TopEarners",
				Title = "TOP EARNERS",
				Subtitle = "Revenus générés par les créatures",
				Unit = " 💰",
				BoardColor = Color3.fromRGB(80, 45, 110),
				Accent = Color3.fromRGB(255, 200, 40),
				Sample = {
					{ "Aventurier03", "152 400" }, { "Aventurier07", "128 950" }, { "Aventurier01", "97 300" },
					{ "Aventurier10", "84 120" }, { "Aventurier05", "71 800" }, { "Aventurier02", "63 450" },
					{ "Aventurier09", "52 000" }, { "Aventurier04", "41 760" }, { "Aventurier08", "33 900" },
					{ "Aventurier06", "25 310" },
				},
			},
		},
	},

	-- Animations client du hub (HubAmbience, IMP-021) : modèles marqués de ce tag par le serveur.
	HubAmbience = {
		Tag = "HubSpin",
		MaxDistance = 300, -- au-delà, la caméra ne voit plus le détail : pas d'animation
	},

	-- Décor lointain autour de l'île (IMP-027, SceneryBuilder) : visuel seulement, hors de portée, sans collision.
	Scenery = {
		-- Panorama des biomes (art/blender/biome_props.py) : six panneaux courbes posés bout à bout sur un anneau,
		-- dans l'ordre du parcours, sens horaire depuis StartAngle (angles depuis le nord ; rien autour du nord : la piste).
		-- Couplé au script voxel : Span = 280° et 6 panneaux (HALF), Radius = RM (93) * Scale. Ne changer qu'ensemble.
		-- Bande de 400 à 550 studs du centre : derrière les collines (334) et en deçà de la distance où Roblox
		-- cesse de dessiner les blocs (~600, testé en Studio). Pied sous l'eau de SinkBricks briques.
		Panels = { "PanoForest", "PanoDesert", "PanoVolcano", "PanoAshDesert", "PanoHighlands", "PanoIce" },
		StartAngle = 40,
		Span = 280,
		Radius = 465,
		Scale = 5,
		SinkBricks = 2,
		-- Fumée des cratères du panneau volcan, en briques dans le repère du panneau (sorties de biome_props.at()).
		VolcanoSmoke = {
			Panel = "PanoVolcano",
			Craters = { Vector3.new(0, 37, 8.6), Vector3.new(-24.5, 21, 1.9), Vector3.new(24.9, 25, 3.6) },
			Color = Color3.fromRGB(120, 110, 110),
			Opacity = 0.5,
			Size = 100,
			RiseVelocity = 25,
		},
	},

	-- Ciel vivant du hub (IMP-032, SceneryBuilder + client SkyDrift) : nuages, îles flottantes et créatures volantes
	-- voxel (art/blender/sky_props.py), dans Map.Scenery.Sky : visuels, sans collision, masqués pendant les courses.
	-- Le serveur les pose ; chaque client les fait tourner autour du centre du hub (aucun trafic réseau).
	-- Angle : degrés depuis le nord, sens horaire. Orbit : rad/s (> 0 = sens horaire vu du dessus).
	-- Height : bas du modèle. Bob : amplitude de flottement (studs). Les hauteurs séparent les familles :
	-- oiseaux 55-95, raies 100-155, îles 70-225, nuages au-dessus de 250 (vitesses différentes : elles se croisent
	-- en plan, jamais en hauteur). Bank exige Orbit ≠ 0 (direction du vol).
	SkyDecor = {
		Tag = "SkyDrift",
		MaxDistance = 1500, -- caméra plus loin du centre (en course) : pas d'animation
		Items = {
			{ Prop = "SkyCloudA", Scale = 4, Angle = 30, Radius = 330, Height = 255, Orbit = 0.008 },
			{ Prop = "SkyCloudB", Scale = 4, Angle = 95, Radius = 250, Height = 265, Orbit = 0.008 },
			{ Prop = "SkyCloudC", Scale = 4, Angle = 150, Radius = 420, Height = 285, Orbit = 0.008 },
			{ Prop = "SkyCloudA", Scale = 4, Angle = 205, Radius = 300, Height = 250, Orbit = 0.008 },
			{ Prop = "SkyCloudB", Scale = 4, Angle = 255, Radius = 400, Height = 275, Orbit = 0.008 },
			{ Prop = "SkyCloudC", Scale = 4, Angle = 310, Radius = 260, Height = 260, Orbit = 0.008 },
			{ Prop = "SkyCloudA", Scale = 4, Angle = 350, Radius = 440, Height = 290, Orbit = 0.008 },
			{ Prop = "SkyCloudB", Scale = 4, Angle = 175, Radius = 170, Height = 300, Orbit = 0.008 },
			{ Prop = "SkyIsleTree", Scale = 3, Angle = 110, Radius = 300, Height = 85, Orbit = 0.002, Bob = 5 },
			{ Prop = "SkyIsleCrystal", Scale = 3, Angle = 200, Radius = 290, Height = 110, Orbit = 0.002, Bob = 5 },
			{ Prop = "SkyIsleTree", Scale = 3, Angle = 285, Radius = 300, Height = 75, Orbit = 0.002, Bob = 5 },
			{ Prop = "SkyManta", Scale = 2, Angle = 0, Radius = 170, Height = 110, Orbit = 0.1, Bob = 4, Bank = 12 },
			{ Prop = "SkyManta", Scale = 2, Angle = 120, Radius = 190, Height = 125, Orbit = 0.09, Bob = 4, Bank = 12 },
			{ Prop = "SkyManta", Scale = 2, Angle = 240, Radius = 150, Height = 140, Orbit = 0.11, Bob = 4, Bank = 12 },
			{ Prop = "SkyLeafBird", Scale = 1.5, Angle = 60, Radius = 120, Height = 60, Orbit = -0.16, Bob = 4, Bank = 18 },
			{ Prop = "SkyLeafBird", Scale = 1.5, Angle = 150, Radius = 140, Height = 70, Orbit = -0.14, Bob = 4, Bank = 18 },
			{ Prop = "SkyLeafBird", Scale = 1.5, Angle = 250, Radius = 110, Height = 55, Orbit = -0.17, Bob = 4, Bank = 18 },
			{ Prop = "SkyLeafBird", Scale = 1.5, Angle = 330, Radius = 160, Height = 65, Orbit = -0.12, Bob = 4, Bank = 18 },
		},
	},

	-- Ciel et lumière du hub (IMP-031) : préréglage « clear_day_cumulus_003 » du LihFolk Asset Pack
	-- (Skies/clear_day_cumulus_003/lighting.json). Faces envoyées sur le compte du propriétaire.
	-- Le soleil est peint dans les faces : CelestialBodiesShown = false évite deux soleils.
	Sky = {
		Faces = {
			SkyboxBk = "rbxassetid://116118710010921",
			SkyboxDn = "rbxassetid://80653101452713",
			SkyboxFt = "rbxassetid://122234415974232",
			-- Roblox inverse Lf/Rt par rapport au pack, et la face du haut est tournée de 90° (raccords vérifiés en Studio).
			SkyboxLf = "rbxassetid://115457720028667", -- SkyRt.png du pack
			SkyboxRt = "rbxassetid://138728786130763", -- SkyLf.png du pack
			SkyboxUp = "rbxassetid://108419703959421", -- SkyUp.png tourné de 90°
		},
		Lighting = {
			ClockTime = 13.5,
			Brightness = 2.5,
			Ambient = Color3.fromRGB(106, 110, 130),
			OutdoorAmbient = Color3.fromRGB(143, 149, 168),
			ColorShift_Top = Color3.fromRGB(242, 235, 219),
			EnvironmentDiffuseScale = 0.3,
			EnvironmentSpecularScale = 0,
		},
		Atmosphere = {
			Density = 0.25,
			Offset = 0.1,
			Color = Color3.fromRGB(192, 216, 242),
			Decay = Color3.fromRGB(190, 215, 241),
			Glare = 0,
			Haze = 0.5,
		},
		ColorCorrection = { Brightness = 0.02, Contrast = 0.08, Saturation = 0.15 },
		Bloom = { Intensity = 0.4, Size = 24, Threshold = 1.6 },
	},

	Water = {
		Radius = 900,
		Level = -18,
		Color = Color3.fromRGB(70, 170, 235),
	},
}

return MapConfig
