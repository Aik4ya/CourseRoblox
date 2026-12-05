--!strict
-- Panneaux de classement BEST DISTANCE et TOP EARNERS (IMP-007), dans Map.Leaderboards.
-- Visuel uniquement : aucun DataStore, aucune mise à jour, aucune interaction.
-- Les valeurs affichées sont des données FICTIVES de présentation (MapConfig.Leaderboards.*.Sample).
--
-- Pour l'étape « système de classement » :
--   * le panneau est la part « LeaderboardBoard », attribut « Board » = Id (convention LihFolk) ;
--   * chaque ligne est un Frame « Row1 » … « Row10 » avec les TextLabels « Rank », « Name », « Value » ;
--   * Row1 à Row3 forment le podium, Row4 à Row10 la liste ; le label « SampleNote » est à retirer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)

local makePart = PartUtil.makePart
local makeDecor = PartUtil.makeDecor

local LeaderboardBuilder = {}

type BoardDef = typeof(MapConfig.Leaderboards.Boards[1])

local WHITE = Color3.new(1, 1, 1)

local function label(name: string, text: string, pos: UDim2, size: UDim2, parent: Instance, align: Enum.TextXAlignment?): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.Position = pos
	l.Size = size
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = WHITE
	l.TextStrokeTransparency = 0.2
	l.TextXAlignment = align or Enum.TextXAlignment.Center
	l.Text = text
	l.Parent = parent
	return l
end

local function frame(name: string, pos: UDim2, size: UDim2, color: Color3, transparency: number, parent: Instance, corner: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Position = pos
	f.Size = size
	f.BackgroundColor3 = color
	f.BackgroundTransparency = transparency
	f.BorderSizePixel = 0
	f.Parent = parent
	if corner then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, corner)
		c.Parent = f
	end
	return f
end

local function medalColor(rank: number): Color3
	local cfg = MapConfig.Leaderboards
	return if rank == 1 then cfg.Gold elseif rank == 2 then cfg.Silver else cfg.Bronze
end

-- Podium : colonnes 2 - 1 - 3, la première place au centre et plus haute.
local function buildPodium(def: BoardDef, gui: SurfaceGui)
	local podium = frame("Podium", UDim2.fromScale(0.03, 0.19), UDim2.fromScale(0.94, 0.31), WHITE, 1, gui)
	local layout = { { rank = 2, x = 0, block = 0.32 }, { rank = 1, x = 0.34, block = 0.44 }, { rank = 3, x = 0.68, block = 0.24 } }
	for _, col in layout do
		local entry = def.Sample[col.rank]
		local row = frame("Row" .. col.rank, UDim2.fromScale(col.x, 0), UDim2.fromScale(0.32, 1), WHITE, 1, podium)
		local blockTop = 1 - col.block
		local block = frame("Block", UDim2.fromScale(0.04, blockTop), UDim2.fromScale(0.92, col.block), medalColor(col.rank), 0, row, 10)
		label("Rank", tostring(col.rank), UDim2.fromScale(0, 0.1), UDim2.fromScale(1, 0.8), block)
		label("Value", entry[2] .. def.Unit, UDim2.fromScale(0, blockTop - 0.15), UDim2.fromScale(1, 0.13), row)
		local name = label("Name", entry[1], UDim2.fromScale(0, blockTop - 0.32), UDim2.fromScale(1, 0.16), row)
		name.TextColor3 = medalColor(col.rank)
	end
end

-- Liste : places 4 à 10, lignes alternées.
local function buildList(def: BoardDef, gui: SurfaceGui)
	local list = frame("List", UDim2.fromScale(0.04, 0.52), UDim2.fromScale(0.92, 0.43), WHITE, 1, gui)
	local rowH = 1 / 7
	for rank = 4, 10 do
		local entry = def.Sample[rank]
		local i = rank - 4
		local row = frame("Row" .. rank, UDim2.fromScale(0, i * rowH), UDim2.new(1, 0, rowH, -4), WHITE, if i % 2 == 0 then 0.85 else 0.93, list, 8)
		label("Rank", "#" .. rank, UDim2.fromScale(0.02, 0.12), UDim2.fromScale(0.15, 0.76), row)
		label("Name", entry[1], UDim2.fromScale(0.19, 0.12), UDim2.fromScale(0.43, 0.76), row, Enum.TextXAlignment.Left)
		label("Value", entry[2] .. def.Unit, UDim2.fromScale(0.6, 0.12), UDim2.fromScale(0.37, 0.76), row, Enum.TextXAlignment.Right)
	end
end

local function buildGui(def: BoardDef, board: Part)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "BoardGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 25
	gui.LightInfluence = 0
	gui.Active = false -- non interactif
	gui.Parent = board

	local header = frame("Header", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.17), def.Accent, 0, gui)
	label("Title", def.Title, UDim2.fromScale(0.04, 0.06), UDim2.fromScale(0.92, 0.62), header)
	local sub = label("Subtitle", def.Subtitle, UDim2.fromScale(0.06, 0.68), UDim2.fromScale(0.88, 0.26), header)
	sub.TextStrokeTransparency = 0.6

	buildPodium(def, gui)
	buildList(def, gui)

	local note = label("SampleNote", MapConfig.Leaderboards.SampleNote, UDim2.fromScale(0.1, 0.955), UDim2.fromScale(0.8, 0.035), gui)
	note.TextTransparency = 0.35
	note.TextStrokeTransparency = 1
end

-- Ornement 3D au sommet, dans le repère du panneau (X = largeur, -Z = face avant).
local function buildIcon(def: BoardDef, top: CFrame, parent: Instance)
	if def.Id == "BestDistance" then
		-- Drapeau d'arrivée à damier.
		makeDecor({ Name = "FlagPole", Size = Vector3.new(0.5, 7, 0.5), CFrame = top * CFrame.new(-2, 3.5, 0), Color = WHITE }, parent)
		for cx = 0, 2 do
			for cy = 0, 1 do
				makeDecor({
					Name = "FlagCell",
					Size = Vector3.new(1.3, 1.3, 0.4),
					CFrame = top * CFrame.new(-1.1 + cx * 1.3, 5.6 + cy * 1.3, 0),
					Color = if (cx + cy) % 2 == 0 then Color3.fromRGB(30, 30, 35) else WHITE,
				}, parent)
			end
		end
	else
		-- Grosse pièce dressée face avant + petite pile de pièces.
		local gold = MapConfig.Leaderboards.Gold
		makeDecor({
			Name = "Coin",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.8, 5, 5),
			CFrame = top * CFrame.new(0, 3, 0) * CFrame.Angles(0, math.rad(90), 0), -- axe X du cylindre → Z
			Color = gold,
			Material = Enum.Material.SmoothPlastic,
		}, parent)
		for k = 0, 2 do
			makeDecor({
				Name = "CoinStack",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.6, 2.6, 2.6),
				CFrame = top * CFrame.new(3.6, 0.3 + k * 0.65, 0) * CFrame.Angles(0, 0, math.rad(90)), -- axe vertical
				Color = gold:Lerp(Color3.new(1, 1, 1), 0.1 * k),
			}, parent)
		end
	end
end

local function buildBoard(def: BoardDef, origin: CFrame, parent: Instance)
	local cfg = MapConfig.Leaderboards
	local model = Instance.new("Model")
	model.Name = "Leaderboard_" .. def.Id

	local W, H = cfg.Width, cfg.Height
	local boardMid = cfg.BaseY + H / 2
	-- Socle à studs, piliers aux couleurs du classement, chapeau.
	makePart({ Name = "Plinth", Size = Vector3.new(W + 5, cfg.BaseY, 4), CFrame = origin * CFrame.new(0, cfg.BaseY / 2, 0), Color = cfg.PlinthColor, Studs = true }, model)
	for _, side in { -1, 1 } do
		makePart({
			Name = "Pillar",
			Size = Vector3.new(1.5, H + 1.5, 1.5),
			CFrame = origin * CFrame.new(side * (W / 2 + 0.75), cfg.BaseY + (H + 1.5) / 2, 0),
			Color = def.Accent,
		}, model)
	end
	makePart({ Name = "Cap", Size = Vector3.new(W + 5, 1.5, 2.2), CFrame = origin * CFrame.new(0, cfg.BaseY + H + 0.75, 0), Color = cfg.PillarColor }, model)

	local board = makePart({ Name = "LeaderboardBoard", Size = Vector3.new(W, H, 1), CFrame = origin * CFrame.new(0, boardMid, 0), Color = def.BoardColor }, model)
	board:SetAttribute("Board", def.Id)
	model.PrimaryPart = board
	buildGui(def, board)
	buildIcon(def, origin * CFrame.new(0, cfg.BaseY + H + 1.5, 0), model)
	model.Parent = parent
end

function LeaderboardBuilder.build(map: Instance): Folder
	local cfg = MapConfig.Leaderboards
	local folder = Instance.new("Folder")
	folder.Name = "Leaderboards"
	-- Axe sud (+Z), face au spawn. Vu du spawn (on regarde vers +Z), +X est à gauche.
	for i, def in cfg.Boards do
		local x = (if i == 1 then 1 else -1) * cfg.Spacing / 2
		local pos = Vector3.new(x, 0, cfg.Radius)
		buildBoard(def, CFrame.lookAt(pos, Vector3.new(0, 0, 0)), folder)
	end
	folder.Parent = map
	return folder
end

return LeaderboardBuilder
