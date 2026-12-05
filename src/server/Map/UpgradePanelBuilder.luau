--!strict
-- Panneaux d'amélioration Capacité / Chance (IMP-004, déplacés devant l'enclos en IMP-005), un jeu par terrain.
-- Purement visuels : aucun ClickDetector, aucun ProximityPrompt, aucune logique.
-- Chaque panneau garde des TextLabels nommés « Level » et « Cost » pour afficher plus tard
-- le niveau actuel et le coût de la prochaine amélioration (étape 7).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)

local makePart = PartUtil.makePart
local makeDecor = PartUtil.makeDecor

local UpgradePanelBuilder = {}

type Skill = typeof(MapConfig.UpgradePanels.Skills[1])

local function addCorner(parent: GuiObject, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function makeLabel(name: string, text: string, pos: UDim2, size: UDim2, color: Color3, parent: Instance): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Position = pos
	label.Size = size
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.Text = text
	label.Parent = parent
	return label
end

local function buildGui(board: Part, skill: Skill)
	local cfg = MapConfig.UpgradePanels
	local gui = Instance.new("SurfaceGui")
	gui.Name = "PanelGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Active = false -- non interactif
	gui.Parent = board

	local white = Color3.new(1, 1, 1)
	makeLabel("Title", skill.Title, UDim2.fromScale(0.05, 0.03), UDim2.fromScale(0.9, 0.2), white, gui)
	local icon = makeLabel("Icon", skill.Icon, UDim2.fromScale(0.3, 0.22), UDim2.fromScale(0.4, 0.33), white, gui)
	icon.TextStrokeTransparency = 1
	makeLabel("Description", skill.Description, UDim2.fromScale(0.05, 0.56), UDim2.fromScale(0.9, 0.12), white, gui)

	-- Zone réservée : niveau actuel + coût de la prochaine amélioration.
	local info = Instance.new("Frame")
	info.Name = "Info"
	info.Position = UDim2.fromScale(0.06, 0.72)
	info.Size = UDim2.fromScale(0.88, 0.23)
	info.BackgroundColor3 = white
	info.BackgroundTransparency = 0.15
	info.BorderSizePixel = 0
	info.Parent = gui
	addCorner(info, 16)
	local dark = Color3.fromRGB(60, 60, 70)
	local level = makeLabel("Level", cfg.LevelText, UDim2.fromScale(0.04, 0.15), UDim2.fromScale(0.44, 0.7), dark, info)
	level.TextStrokeTransparency = 1
	local cost = makeLabel("Cost", cfg.CostText, UDim2.fromScale(0.52, 0.15), UDim2.fromScale(0.44, 0.7), dark, info)
	cost.TextStrokeTransparency = 1
end

-- Icône 3D au-dessus du panneau, dans le repère du panneau (X = largeur, -Z = face avant).
local function buildIcon(skill: Skill, top: CFrame, parent: Instance)
	if skill.Id == "Capacity" then
		-- Sac magique : corps, rabat, lien doré et deux petites créatures qui dépassent.
		makeDecor({ Name = "Bag", Size = Vector3.new(4.5, 4, 3), CFrame = top * CFrame.new(0, 2, 0), Color = Color3.fromRGB(170, 110, 60), Studs = true }, parent)
		makeDecor({ Name = "BagTie", Size = Vector3.new(4.7, 0.6, 3.2), CFrame = top * CFrame.new(0, 3.3, 0), Color = Color3.fromRGB(255, 205, 60) }, parent)
		makeDecor({ Name = "CreatureA", Size = Vector3.new(1.4, 1.4, 1.4), CFrame = top * CFrame.new(-0.9, 4.6, 0), Color = Color3.fromRGB(120, 210, 90) }, parent)
		makeDecor({ Name = "CreatureB", Size = Vector3.new(1.2, 1.2, 1.2), CFrame = top * CFrame.new(1, 4.4, 0.2), Color = Color3.fromRGB(255, 140, 190) }, parent)
	else
		-- Trèfle à quatre feuilles : quatre feuilles en losange autour d'un cœur, et une tige.
		local green = Color3.fromRGB(70, 200, 80)
		local center = top * CFrame.new(0, 3.2, 0)
		for _, offset in { Vector2.new(0, 1.3), Vector2.new(0, -1.3), Vector2.new(1.3, 0), Vector2.new(-1.3, 0) } do
			makeDecor({
				Name = "Leaf",
				Size = Vector3.new(1.8, 1.8, 0.8),
				CFrame = center * CFrame.new(offset.X, offset.Y, 0) * CFrame.Angles(0, 0, math.rad(45)),
				Color = green,
				Studs = true,
			}, parent)
		end
		makeDecor({ Name = "Heart", Size = Vector3.new(1, 1, 0.9), CFrame = center, Color = Color3.fromRGB(255, 230, 90) }, parent)
		makeDecor({ Name = "Stem", Size = Vector3.new(0.5, 2, 0.5), CFrame = top * CFrame.new(0.4, 1, 0) * CFrame.Angles(0, 0, math.rad(-15)), Color = Color3.fromRGB(50, 150, 50) }, parent)
	end
end

local function buildPanel(skill: Skill, cf: CFrame, parent: Instance)
	local cfg = MapConfig.UpgradePanels
	local panel = Instance.new("Model")
	panel.Name = "UpgradePanel_" .. skill.Id
	panel:SetAttribute("Skill", skill.Id)

	local boardY = cfg.BottomY + cfg.Height / 2
	for _, x in { -cfg.Width / 2 + 1.5, cfg.Width / 2 - 1.5 } do
		makePart({
			Name = "Post",
			Size = Vector3.new(1.2, boardY + cfg.Height / 2, 1.2),
			CFrame = cf * CFrame.new(x, (boardY + cfg.Height / 2) / 2, 1),
			Color = cfg.PostColor,
		}, panel)
	end
	local board = makePart({
		Name = "Board",
		Size = Vector3.new(cfg.Width, cfg.Height, 0.8),
		CFrame = cf * CFrame.new(0, boardY, 0),
		Color = skill.Color,
	}, panel)
	panel.PrimaryPart = board
	-- Cadre blanc épais (haut et bas) pour l'effet « panneau cartoon ».
	for _, dy in { cfg.Height / 2 + 0.4, -cfg.Height / 2 - 0.4 } do
		makePart({
			Name = "Frame",
			Size = Vector3.new(cfg.Width + 0.8, 0.8, 1.2),
			CFrame = cf * CFrame.new(0, boardY + dy, 0),
			Color = cfg.FrameColor,
		}, panel)
	end
	buildGui(board, skill)
	buildIcon(skill, cf * CFrame.new(0, boardY + cfg.Height / 2 + 0.8, 0), panel)
	panel.Parent = parent
end

-- origin : repère du terrain au sol (-Z local vers le centre de l'île). half : demi-côté du terrain.
-- Les panneaux sont devant la clôture avant, de part et d'autre de l'entrée, face au centre :
-- le joueur qui arrive par le chemin les a sous les yeux (IMP-005).
function UpgradePanelBuilder.build(origin: CFrame, half: number, parent: Instance): Folder
	local cfg = MapConfig.UpgradePanels
	local folder = Instance.new("Folder")
	folder.Name = "UpgradePanels"
	local z = -half - cfg.FrontOffset
	local x = MapConfig.Plot.EntranceWidth / 2 + cfg.EntranceMargin + cfg.Width / 2
	for i, skill in cfg.Skills do
		-- Vu du chemin (on regarde vers +Z local), +X est à gauche : Capacité à gauche, Chance à droite.
		local side = if i == 1 then 1 else -1
		buildPanel(skill, origin * CFrame.new(side * x, 0, z), folder)
	end
	folder.Parent = parent
	return folder
end

return UpgradePanelBuilder
