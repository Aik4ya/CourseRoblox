--!strict
-- Écran de chargement (IMP-228), premier script lancé chez le joueur (ReplicatedFirst). Le hub en fond sous un voile, le
-- nom du jeu, une barre, puis un bouton JOUER quand tout est prêt. Autonome : rien d'autre n'est encore arrivé au début.
-- Au clic, l'attribut « Playing » du joueur passe à true : Main.client démarre alors le HUD et le tutoriel.
-- Une étape trop longue est abandonnée (LIMIT) : le joueur n'est jamais bloqué ici.
-- Essais dans Studio : attribut TestSkipLoading = true du workspace, à régler avant Play, pour ne pas l'afficher.

local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local TITLE = { "CARRY PETS", "TO YOUR SANCTUARY" }
local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local INK = Color3.new(0, 0, 0)
local NAVY = Color3.fromRGB(12, 20, 44)
local VEIL = 0.45 -- transparence du voile une fois le hub visible
local W = 960 -- largeur de référence, en px
local BAR_W, BAR_H = 560, 34
local LIMIT = 20 -- s au plus par étape
local VIEW = { Distance = 150, Height = 62, Target = Vector3.new(0, 14, -40), Sweep = math.rad(28), Speed = 0.12 } -- lent balayage du hub
local CAMERA_STEP = "LoadingCamera"

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

if RunService:IsStudio() and workspace:GetAttribute("TestSkipLoading") == true then
	ReplicatedFirst:RemoveDefaultLoadingScreen()
	player:SetAttribute("Playing", true)
	return
end

------------------------------------------------------------------ interface
local function new(class: string, parent: Instance?, props: { [string]: any }): any
	local o = Instance.new(class)
	for key, value in props do
		(o :: any)[key] = value
	end
	o.Parent = parent
	return o
end

local function gradient(parent: Instance, a: string, b: string, c: string)
	new("UIGradient", parent, { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex(a)), ColorSequenceKeypoint.new(0.5, Color3.fromHex(b)), ColorSequenceKeypoint.new(1, Color3.fromHex(c)),
	}) })
end

local function text(parent: Instance, name: string, str: string, size: number, y: number, stroke: number): TextLabel
	local label = new("TextLabel", parent, {
		Name = name, Text = str, FontFace = FONT, TextSize = size, TextColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, y), Size = UDim2.fromOffset(W, size * 1.2), ZIndex = 3,
	})
	new("UIStroke", label, { Color = INK, Thickness = stroke, LineJoinMode = Enum.LineJoinMode.Round })
	return label
end

local gui = new("ScreenGui", nil, {
	Name = "LoadingScreen", ResetOnSpawn = false, DisplayOrder = 1000, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
-- Opaque tant que le hub n'est pas là ; Active : aucun clic ne passe dessous.
local veil = new("Frame", gui, { Name = "Veil", Size = UDim2.fromScale(1, 1), BackgroundColor3 = NAVY, BorderSizePixel = 0, Active = true })
local content = new("CanvasGroup", gui, { Name = "Content", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 })
local stage = new("Frame", content, { Name = "Stage", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, 600) })
local fit = new("UIScale", stage, { Name = "Fit" })

text(stage, "Title1", TITLE[1], 98, -215, 8)
gradient(text(stage, "Title2", TITLE[2], 72, -125, 7), "FFF6B0", "FFD23A", "FF9A1E")

local status = text(stage, "Status", "Chargement…", 26, 168, 2.5)
local track = new("Frame", stage, {
	Name = "Bar", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 208), Size = UDim2.fromOffset(BAR_W, BAR_H),
	BackgroundColor3 = Color3.fromRGB(22, 35, 61), BorderSizePixel = 0, ZIndex = 3,
})
new("UICorner", track, { CornerRadius = UDim.new(1, 0) })
new("UIStroke", track, { Color = INK, Thickness = 4 })
local fill = new("Frame", track, { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 4 })
new("UICorner", fill, { CornerRadius = UDim.new(1, 0) })
gradient(fill, "C9FF92", "66E63C", "2FB21F")

local play = new("TextButton", stage, {
	Name = "Play", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 20),
	Size = UDim2.fromOffset(330, 112), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 5, Visible = false,
})
new("UICorner", play, { CornerRadius = UDim.new(0, 22) })
new("UIStroke", play, { Color = INK, Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
gradient(play, "C9FF92", "66E63C", "2FB21F")
local playLabel = text(play, "Label", "JOUER", 58, 0, 4.5)
playLabel.Size, playLabel.ZIndex = UDim2.fromScale(1, 1), 6
local pop = new("UIScale", play, { Name = "Pop" })

local connections: { RBXScriptConnection } = {}
local camera = workspace.CurrentCamera
local function refit()
	local v = camera.ViewportSize
	fit.Scale = math.clamp(math.min(v.X * 0.94 / W, v.Y / 640), 0.3, 1.5)
end
table.insert(connections, camera:GetPropertyChangedSignal("ViewportSize"):Connect(refit))
refit()
gui.Parent = playerGui
ReplicatedFirst:RemoveDefaultLoadingScreen()

------------------------------------------------------------------ joueur immobile, rien d'autre à l'écran
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
end)
GuiService.TouchControlsEnabled = false
-- Personnage posé au sol puis ancré, chez ce joueur seulement : vaut pour le clavier, le tactile et la manette.
local frozen: BasePart? = nil
local function freeze(character: Model)
	local humanoid = character:WaitForChild("Humanoid", LIMIT) :: Humanoid?
	local root = character:WaitForChild("HumanoidRootPart", LIMIT) :: BasePart?
	local begin = os.clock()
	while humanoid and humanoid.FloorMaterial == Enum.Material.Air and os.clock() - begin < 3 do
		task.wait()
	end
	if root and player:GetAttribute("Playing") ~= true then
		root.Anchored = true
		frozen = root
	end
end
table.insert(connections, player.CharacterAdded:Connect(freeze))
if player.Character then
	task.spawn(freeze, player.Character)
end
local function release()
	if frozen then
		frozen.Anchored = false
	end
end

local calm = GuiService.ReducedMotionEnabled
local started = os.clock()
RunService:BindToRenderStep(CAMERA_STEP, Enum.RenderPriority.Last.Value, function()
	local angle = if calm then 0 else math.sin((os.clock() - started) * VIEW.Speed) * VIEW.Sweep
	camera.CameraType = Enum.CameraType.Scriptable -- le personnage qui arrive la reprend
	camera.CFrame = CFrame.lookAt(Vector3.new(math.sin(angle) * VIEW.Distance, VIEW.Height, math.cos(angle) * VIEW.Distance), VIEW.Target)
end)

------------------------------------------------------------------ chargement
local goal = 0 -- avancement réel, de 0 à 1
local shown = 0
table.insert(connections, RunService.Heartbeat:Connect(function(dt: number)
	shown = math.min(goal, shown + math.max((goal - shown) * 6, 0.05) * dt)
	fill.Size = UDim2.new(shown, 0, 1, 0)
	fill.Visible = shown > 0.06 -- plus étroite que haute, la barre arrondie se déforme
	status.Text = if shown >= 0.999 then "Prêt !" else `Chargement… {math.floor(shown * 100)} %`
end))

-- Attend que `progress` atteigne 1, au plus LIMIT secondes ; `progress` (0 à 1) fait avancer la barre de `from` à `to`.
local function stageUntil(from: number, to: number, progress: () -> number)
	local begin = os.clock()
	while true do
		local p = math.clamp(progress(), 0, 1)
		goal = math.max(goal, from + (to - from) * p)
		if p >= 1 then
			break
		elseif os.clock() - begin > LIMIT then
			warn(`[LoadingScreen] étape abandonnée à {math.floor(p * 100)} % ({from} à {to})`)
			break
		end
		task.wait(0.05)
	end
	goal = math.max(goal, to)
end

-- Images de l'interface, des sols et des effets ; le ciel.
local function images(): { Instance }
	local list: { Instance } = {}
	local seen: { [string]: boolean } = {}
	local function add(id: any)
		if type(id) == "string" and string.find(id, "^rbxassetid://") and not seen[id] then
			seen[id] = true
			table.insert(list, new("ImageLabel", nil, { Image = id }))
		end
	end
	local Shared = ReplicatedStorage:WaitForChild("Shared") :: any
	for _, id in require(Shared.UI.UiAssets) :: any do
		add(id)
	end
	for _, id in (require(Shared.UI.Toy) :: any).ICON do
		add(id)
	end
	for _, zone in (require(Shared.Run.BiomeManager) :: any).Order do
		add(zone.FloorTexture)
	end
	for _, preset in (require(Shared.Fx.PackFx) :: any).Presets do
		for _, spec in preset do
			add(spec.T)
		end
	end
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if sky then
		table.insert(list, sky)
	end
	return list
end

stageUntil(0, 0.15, function()
	return if game:IsLoaded() and workspace:FindFirstChild("Map") and player.Character then 1 else 0
end)
TweenService:Create(veil, TweenInfo.new(0.8), { BackgroundTransparency = VEIL }):Play() -- le hub apparaît

local loaded, total = 0, math.huge
task.spawn(function()
	local ok, list = pcall(images)
	if not ok then
		warn(`[LoadingScreen] images : {list}`)
		total = 0
		return
	end
	total = #list
	for _, item in list do
		task.spawn(function()
			pcall(ContentProvider.PreloadAsync, ContentProvider, { item })
			loaded += 1
		end)
	end
end)
stageUntil(0.15, 0.6, function()
	return if total == 0 then 1 else loaded / total
end)

-- Sauvegarde du joueur, puis créatures de la première zone (fusionnées par CreatureTemplates).
stageUntil(0.6, 0.7, function()
	return if player:GetAttribute("BagCapacity") ~= nil then 1 else 0
end)
local ok, problem = pcall(function()
	local Creatures = (player :: any).PlayerScripts:WaitForChild("Client", LIMIT):WaitForChild("Creatures", LIMIT)
	local templates = require(Creatures:WaitForChild("CreatureTemplates")) :: any
	local first = {}
	for species, def in (require((ReplicatedStorage :: any).Shared.Creatures.CreatureConfig) :: any).Species do
		if def.Zone == 1 then
			table.insert(first, species)
		end
	end
	stageUntil(0.7, 1, function()
		local n = 0
		for _, species in first do
			n += if templates.isSettled(species) then 1 else 0
		end
		return n / #first
	end)
end)
if not ok then
	warn(`[LoadingScreen] créatures : {problem}`)
	goal = 1
end
while shown < 0.999 do
	task.wait()
end

------------------------------------------------------------------ JOUER
pop.Scale = if calm then 1 else 0
play.Visible = true
if not calm then
	TweenService:Create(pop, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(0.5, function()
		if play.Interactable then -- battement léger, jusqu'au clic
			TweenService:Create(pop, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.06 }):Play()
		end
	end)
end
if GuiService:IsTenFootInterface() or game:GetService("UserInputService").PreferredInput == Enum.PreferredInput.Gamepad then
	GuiService.SelectedObject = play
end
play.Activated:Wait()
play.Interactable = false
GuiService.SelectedObject = nil
TweenService:Create(pop, TweenInfo.new(0.12), { Scale = 0.92 }):Play()

RunService:UnbindFromRenderStep(CAMERA_STEP)
camera.CameraType = Enum.CameraType.Custom
GuiService.TouchControlsEnabled = true
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true)
end)
player:SetAttribute("Playing", true) -- Main.client démarre le HUD et le tutoriel sous le voile
release()

local fade = TweenInfo.new(0.5)
TweenService:Create(veil, fade, { BackgroundTransparency = 1 }):Play()
local out = TweenService:Create(content, fade, { GroupTransparency = 1 })
out:Play()
out.Completed:Wait()
for _, connection in connections do
	connection:Disconnect()
end
gui:Destroy()
