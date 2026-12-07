--!strict
-- Panneaux d'amélioration Capacité / Enclos / Chance (IMP-004, déplacés devant l'enclos en IMP-005), un jeu par terrain.
-- Purement visuels ici : Capacité et Enclos sont remplis et rendus cliquables côté client (UpgradePanels, IMP-059).
-- Chaque panneau garde des TextLabels nommés « Level » et « Cost » pour afficher plus tard
-- le niveau actuel et le coût de la prochaine amélioration (étape 7).
-- Stand et icônes en voxel à studs depuis IMP-021 (art/blender/plot_props.py).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)

local VoxelModel = require(script.Parent.VoxelModel)
local VoxelProps = script.Parent.VoxelProps
local StandData = require(VoxelProps.UpgradeStand)

local makePart = PartUtil.makePart

-- Icône voxel posée sur le toit de chaque stand.
local ICONS: { [string]: VoxelModel.VoxelData } = {
	Capacity = require(VoxelProps.BagIcon), -- sac magique d'où dépassent deux créatures
	Pen = require(VoxelProps.PenIcon), -- créature dans un petit enclos
	Luck = require(VoxelProps.CloverIcon), -- trèfle à quatre feuilles
}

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

local function addSparkles(model: Model, color: Color3)
	local anchor = model:FindFirstChildWhichIsA("BasePart")
	if not anchor then
		return
	end
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "Sparkles"
	sparkles.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	sparkles.LightEmission = 1
	sparkles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0) })
	sparkles.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	sparkles.Lifetime = NumberRange.new(1.2, 2)
	sparkles.Rate = 3
	sparkles.Speed = NumberRange.new(1, 2)
	sparkles.SpreadAngle = Vector2.new(60, 60)
	sparkles.Parent = anchor
end

local function buildPanel(skill: Skill, cf: CFrame, parent: Instance)
	local cfg = MapConfig.UpgradePanels
	local panel = Instance.new("Model")
	panel.Name = "UpgradePanel_" .. skill.Id
	panel:SetAttribute("Skill", skill.Id)

	VoxelModel.build(StandData, cfg.StandScale, cf, panel, { Accent = skill.Color })
	local board = makePart({
		Name = "Board",
		Size = Vector3.new(cfg.Width, cfg.Height, 0.8),
		CFrame = cf * CFrame.new(0, cfg.BottomY + cfg.Height / 2, 0),
		Color = skill.Color,
	}, panel)
	panel.PrimaryPart = board
	buildGui(board, skill)

	local icon = ICONS[skill.Id]
	if icon then
		local model = VoxelModel.build(icon, cfg.IconScale, cf * CFrame.new(0, cfg.IconY * cfg.StandScale, 0), panel, { CanCollide = false })
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		-- L'icône tourne et flotte côté client (HubAmbience) ; quelques étincelles à la couleur de l'amélioration.
		model:SetAttribute("SpinSpeed", cfg.IconSpinSpeed)
		model:SetAttribute("BobHeight", cfg.IconBobHeight)
		CollectionService:AddTag(model, MapConfig.HubAmbience.Tag)
		addSparkles(model, skill.Color)
	else
		warn(`UpgradePanelBuilder : pas d'icône voxel pour {skill.Id}`)
	end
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
	for _, skill in cfg.Skills do
		-- Vu du chemin (on regarde vers +Z local), +X est à gauche.
		buildPanel(skill, origin * CFrame.new(skill.Side * (x + skill.Slot * cfg.SlotSpacing), 0, z - skill.Slot * cfg.SlotForward), folder)
	end
	folder.Parent = parent
	return folder
end

return UpgradePanelBuilder
