--!strict
-- Fenêtre « Bestiaire » du hub (IMP-153), au style Folk Stud du sanctuaire et des améliorations. Trois écrans dans la
-- même fenêtre : les 20 zones, la grille d'une zone, la fiche 3D d'une créature découverte. Tout est lu dans l'attribut
-- « Bestiary » publié par le serveur (BestiaryConfig.decode) : le client ne décide de rien.
-- Les nouvelles du serveur (« BestiaryNews ») s'affichent en petites cartes en haut à droite de l'écran.
-- La fiche anime le maillage à os de CreatureAnimator dans un WorldModel : rugissement une fois à l'ouverture
-- (le geste des épiques et légendaires, un cri commun pour les autres), puis attente.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local BestiaryConfig = require(ReplicatedStorage.Shared.Creatures.BestiaryConfig)
local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local CreatureProps = require(ReplicatedStorage.Shared.Creatures.CreatureProps)
local Net = require(ReplicatedStorage.LihFolk.Net)
local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)
local CreatureAnimator = require(script.Parent.CreatureAnimator)
local CreatureModel = require(script.Parent.CreatureModel)
local CreatureTemplates = require(script.Parent.CreatureTemplates)
local BestiaryScenes = require(script.Parent.BestiaryScenes)
local CreatureViews = require(script.Parent.CreatureViews)
local CreatureMotion = require(script.Parent.Parent.Animation.CreatureMotion)
local GrandMotion = require(script.Parent.Parent.Animation.GrandMotion)
local GemModel = require(script.Parent.Parent.Run.GemModel)

local BestiaryMenu = {}

local W, H = 900, 600
local LIST_W = W - 32 - 26 -- comme le sanctuaire : marge de survol et barre de défilement
local ROW_H, GAP = 124, 10 -- ligne haute : le paysage de la zone se voit bien (IMP-155)
local DARK = { Color3.fromHex("6E7387"), Color3.fromHex("454A5E"), Color3.fromHex("2A2E3D") } -- créature inconnue
local RARITY = CreatureViews.RARITY
local SHEET_H = 4 -- studs : hauteur de la créature dans la fiche
local CRY = 1.4 -- s : cri des communes, peu communes et rares

-- Cartes par ligne : 4 sur ordinateur, 3 sur tablette, 2 sur téléphone.
local function columns(): number
	if not UserInputService.TouchEnabled then
		return 4
	end
	local v = workspace.CurrentCamera.ViewportSize
	return if math.min(v.X, v.Y) < 500 then 2 else 3
end

-- Taille de texte qui tient dans `width` (Montserrat Heavy : environ 0,6 × taille par caractère).
local function fitSize(str: string, width: number, max: number): number
	return math.clamp(math.floor(width / ((utf8.len(str) or #str) * 0.6)), 14, max)
end

-- Cadenas dessiné en blocs (aucune icône de cadenas dans le pack).
local function padlock(parent: Instance, cx: number, cy: number, z: number)
	local shackle = UI.rect(parent, "Shackle", cx - 13, cy - 26, 26, 30, 13, z, UI.WHITE)
	shackle.BackgroundTransparency = 1
	UI.ink(shackle, 6, UI.WHITE)
	local body = UI.rect(parent, "Lock", cx - 19, cy - 8, 38, 30, 7, z + 1, UI.GOLD)
	UI.ink(body, 3)
	UI.rect(body, "Hole", 16, 8, 6, 12, 3, z + 2, UI.BLACK)
end

-- Décalage du cri (communes, peu communes, rares) à l'instant `t` : se tasse, bondit en se cabrant, tremble, retombe.
local function cry(t: number): CFrame
	if t < 0 or t >= CRY then
		return CFrame.identity
	end
	local crouch = if t < 0.2 then math.sin(t / 0.2 * math.pi / 2) else math.max(0, 1 - (t - 0.2) / 0.1)
	local leap = if t >= 0.2 and t < 0.75 then math.sin((t - 0.2) / 0.55 * math.pi) else 0
	local hop = if t >= 0.85 and t < 1.2 then math.sin((t - 0.85) / 0.35 * math.pi) else 0
	local shake = math.sin(t * 42) * 0.06 * leap
	return CFrame.new(0, SHEET_H * (0.2 * leap + 0.06 * hop - 0.05 * crouch), 0) * CFrame.Angles(0.32 * leap - 0.06 * crouch, 0, shake)
end

function BestiaryMenu.new(): ScreenGui
	local player = Players.LocalPlayer
	local gui, s = UI.screen(player:WaitForChild("PlayerGui"), "BestiaryMenu", W, H, 40)
	local win = UI.window(s, W, H, "Bestiaire", Assets.Trophy)

	local header = UI.new("Frame", { Name = "Header", BackgroundTransparency = 1, Size = UDim2.fromOffset(W, 120), ZIndex = 2 }, win)
	local message = UI.text(win, "Message", "", W / 2, 112, 20, 6, UI.WARN)
	local scroll = UI.new("ScrollingFrame", {
		Name = "Scroll", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 128), Size = UDim2.fromOffset(W - 32, H - 140), ZIndex = 2,
		ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.fromHex("9A9A9A"), BottomImage = "", TopImage = "",
		ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(),
	}, win)
	local content = UI.new("Frame", { Name = "Content", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(LIST_W, 10), ZIndex = 2 }, scroll)
	local sheet = UI.new("Frame", { Name = "Sheet", BackgroundTransparency = 1, Size = UDim2.fromOffset(W, H), ZIndex = 2, Visible = false }, win)

	local state = BestiaryConfig.decode(player:GetAttribute("Bestiary"))
	local view: "Zones" | "Zone" | "Sheet" = "Zones"
	local zone = 1
	local species = ""
	local stage: RBXScriptConnection? = nil
	local messageTurn = 0
	local render: () -> ()

	local function say(str: string)
		messageTurn += 1
		local mine = messageTurn
		UI.setText(message, str)
		task.delay(2.5, function()
			if messageTurn == mine then
				UI.setText(message, "")
			end
		end)
	end

	local function stopSheet()
		if stage then
			stage:Disconnect()
			stage = nil
		end
		sheet:ClearAllChildren()
		sheet.Visible = false
	end

	local function go(to: "Zones" | "Zone" | "Sheet")
		if view == "Sheet" and to ~= "Sheet" then
			stopSheet()
		end
		view = to
		render()
	end

	local function back(parent: Instance, to: "Zones" | "Zone")
		local b = UI.button(parent, "Back", 24, 40, 180, 60, 14, UI.COLOR.sky, 6)
		UI.text(b, "Label", "◀ RETOUR", 90, 28, 24, 7)
		UI.press(b, function()
			go(to)
		end)
	end

	-- Écran 1 : les 20 zones.
	local function renderZones()
		UI.text(header, "Hint", "Toutes les créatures que tu as déjà sauvées, zone par zone", W / 2, 70, 22, 6, UI.WHITE)
		local y = 0
		for z = 1, BestiaryConfig.ZoneCount do
			local list = BestiaryConfig.species(z)
			local total, seen = #list, BestiaryConfig.seenCount(state, z)
			local open, done = z <= state.MaxZone, state.Done[z] == true
			local pal = BestiaryScenes.sky(z, not open) -- chaque zone a son ciel (IMP-155)
			UI.shadow(content, "Zone" .. z, 0, y, LIST_W, ROW_H, 16, 2)
			local row: GuiObject
			if open and total > 0 then
				row = UI.button(content, "Zone" .. z, 0, y, LIST_W, ROW_H, 16, pal, 3, { lip = 6, studs = 0.72 })
				UI.press(row :: TextButton, function()
					zone = z
					go("Zone")
				end)
			else
				row = UI.plate(content, "Zone" .. z, 0, y, LIST_W, ROW_H, 16, pal, 3)
			end
			local zi = row.ZIndex
			-- Paysage de la zone sous le texte ; pas encore atteinte : sa silhouette seulement.
			BestiaryScenes.view(row, z, 6, 6, LIST_W - 12, ROW_H - 16, zi, not open)
			local badge = UI.rect(row, "Number", 18, 26, 64, 64, 32, zi + 1, UI.BLACK)
			badge.BackgroundTransparency = 0.6
			UI.text(row, "Num", tostring(z), 50, 58, 32, zi + 2)
			UI.text(row, "ZoneName", BestiaryConfig.zoneName(z), 104, 42, 30, zi + 2, UI.WHITE, "left")
			if total == 0 then
				UI.text(row, "Soon", "Bientôt", LIST_W - 40, 60, 30, zi + 2, UI.WHITE, "right")
			else
				local track = UI.bar(row, "Progress", 104, 72, 420, 20, if done then UI.COLOR.lime else UI.COLOR.gold, zi + 1)
				UI.setBar(track, seen / total)
				UI.text(row, "Count", `{seen}/{total}`, LIST_W - 40, 60, 36, zi + 2, UI.WHITE, "right")
			end
			if done then -- zone complète : contour doré qui brille, et une coche
				UI.sticker(row, "Done", Assets.Check, LIST_W - 150, 60, 56, zi + 3)
				local outline = row:FindFirstChild("Outline") :: UIStroke?
				if outline then
					outline.Thickness = 6
				end
				row:SetAttribute("Glint", true)
			end
			if not open then
				padlock(row, if total == 0 then LIST_W - 230 else LIST_W - 150, 62, zi + 5) -- à gauche de « Bientôt »
			end
			y += ROW_H + GAP
		end
		content.Size = UDim2.fromOffset(LIST_W, y)
		scroll.CanvasSize = UDim2.fromOffset(0, y + 16)
	end

	-- Écran 2 : les créatures d'une zone, dans un ordre fixe ; les inconnues restent visibles, en silhouette.
	local function renderZone()
		back(header, "Zones")
		local list = BestiaryConfig.species(zone)
		UI.text(header, "ZoneName", `{zone}. {BestiaryConfig.zoneName(zone)}`, W / 2 + 60, 70, 34, 6, UI.WHITE)
		UI.text(header, "Count", `{BestiaryConfig.seenCount(state, zone)}/{#list}`, W - 40, 70, 34, 6, UI.GOLD, "right")
		local cols = columns()
		local cw = math.floor((LIST_W - (cols - 1) * GAP) / cols)
		local pic = math.min(cw - 24, 220)
		local ch = pic + 84
		for i, id in list do
			local def = CreatureConfig.Species[id]
			local known = state.Seen[id] == true
			local x, y = ((i - 1) % cols) * (cw + GAP), ((i - 1) // cols) * (ch + GAP)
			UI.shadow(content, "Card" .. i, x, y, cw, ch, 16, 2)
			local card: GuiObject
			if known then
				card = UI.button(content, "Card" .. i, x, y, cw, ch, 16, RARITY[def.Rarity] or UI.COLOR.blue, 3, { lip = 6, studs = 0.72 })
				UI.press(card :: TextButton, function()
					species = id
					go("Sheet")
				end)
			else
				card = UI.plate(content, "Card" .. i, x, y, cw, ch, 16, DARK, 3)
			end
			local zi = card.ZIndex
			CreatureViews.preview(card, id, (cw - pic) / 2, 6, pic, zi + 1, not known)
			local name = if known then def.Name else "???"
			UI.text(card, "CreatureName", name, cw / 2, pic + 24, fitSize(name, cw - 16, 26), zi + 2)
			local rarity = string.upper(CreatureConfig.Rarities[def.Rarity].Name)
			local rl = UI.text(card, "Rarity", if known then rarity else `{rarity} · ZONE {def.Zone}`, cw / 2, pic + 56, 17, zi + 2)
			if not known then
				rl.TextColor3 = (RARITY[def.Rarity] or UI.COLOR.blue)[1]
			end
		end
		local rows = math.ceil(#list / cols)
		local height = rows * (ch + GAP)
		content.Size = UDim2.fromOffset(LIST_W, height)
		scroll.CanvasSize = UDim2.fromOffset(0, height + 16)
	end

	-- Écran 3 : fiche d'une créature découverte, en 3D, face au joueur.
	local function renderSheet()
		sheet.Visible = true
		back(sheet, "Zone")
		local def = CreatureConfig.Species[species]
		local pal = RARITY[def.Rarity] or UI.COLOR.blue
		local frame = UI.plate(sheet, "Stage", W / 2 - 280, 104, 560, 360, 18, pal, 3)
		UI.studs(frame, Vector2.new(48, 48), 0.75, 17, 3)
		local vp = UI.new("ViewportFrame", {
			Name = "Model", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4,
			Ambient = Color3.fromRGB(200, 200, 200), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-1, -1, 1),
		}, frame)
		local world = Instance.new("WorldModel")
		world.Parent = vp
		local camera = CreatureViews.camera(species, SHEET_H, Vector3.new(1, 0.4, -2.4), 1.2)
		camera.Parent = vp
		vp.CurrentCamera = camera
		UI.text(sheet, "CreatureName", def.Name, W / 2, 500, fitSize(def.Name, W - 80, 48), 6)
		local tag = UI.plate(sheet, "Rarity", W / 2 - 120, 532, 240, 46, 14, pal, 5)
		UI.text(tag, "Label", string.upper(CreatureConfig.Rarities[def.Rarity].Name), 120, 21, 24, 6)

		-- Maillage à os s'il est prêt, sinon le modèle fusionné (il bondit quand même).
		local unit = SHEET_H / (CreatureProps :: any)[species].Size.Y
		local template = CreatureAnimator.mesh(species)
		local model: Model
		local bones: { [Bone]: string } = {}
		if template then
			model = template:Clone()
			model:ScaleTo(unit / CreatureTemplates.Scale)
			for _, bone in model:GetDescendants() do
				if bone:IsA("Bone") then
					bones[bone] = bone.Name
				end
			end
		else
			model = CreatureModel.new(species, SHEET_H)
		end
		model:PivotTo(CFrame.identity)
		model.Parent = world
		local grand = GrandMotion.Species[species]
		local simple = CreatureMotion.Species[species]
		local pose: CreatureMotion.Pose = {}
		local t = 0
		stage = RunService.RenderStepped:Connect(function(dt: number)
			t += dt
			if not gui.Enabled then
				return
			end
			local roar = UI.motion()
			if grand then
				grand(pose, t, 0, 0, if roar and t < GrandMotion.GESTURE then t else -1)
			elseif simple then
				simple(pose, t, 0, 0)
				model:PivotTo(if roar then cry(t) else CFrame.identity)
			end
			for bone, name in bones do
				local value = pose[name]
				if value then
					bone.Transform = value.Rotation + value.Position * unit
				end
			end
		end)
	end

	function render()
		header:ClearAllChildren()
		content:ClearAllChildren()
		scroll.CanvasPosition = Vector2.zero
		scroll.Visible = view ~= "Sheet"
		if view == "Zones" then
			renderZones()
		elseif view == "Zone" then
			renderZone()
		else
			renderSheet()
		end
		UI.animate(gui)
	end

	player:GetAttributeChangedSignal("Bestiary"):Connect(function()
		state = BestiaryConfig.decode(player:GetAttribute("Bestiary"))
		if gui:GetAttribute("Open") == true and view ~= "Sheet" then
			render()
		end
	end)
	-- Fermée : la fiche s'arrête et son modèle est détruit ; la prochaine ouverture repart de la liste des zones.
	gui:GetAttributeChangedSignal("Open"):Connect(function()
		if gui:GetAttribute("Open") == true then
			if view == "Sheet" then
				stopSheet()
			end
			view = "Zones"
			UI.setText(message, "")
			render()
		elseif view == "Sheet" then
			stopSheet()
			view = "Zone"
		end
	end)
	UI.live(gui)
	task.defer(function()
		-- Une plaque n'est pas pressable : un clic sur une zone fermée donne la consigne.
		UserInputService.InputBegan:Connect(function(input: InputObject)
			if view ~= "Zones" or gui:GetAttribute("Open") ~= true then
				return
			end
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			local p = Vector2.new(input.Position.X, input.Position.Y)
			for z = state.MaxZone + 1, BestiaryConfig.ZoneCount do
				local row = content:FindFirstChild("Zone" .. z) :: GuiObject? -- lihfolk-ignore: findfirstchild-chain (vérifié juste dessous)
				if row and row:IsA("Frame") then
					local a, sz = row.AbsolutePosition, row.AbsoluteSize
					if p.X >= a.X and p.X <= a.X + sz.X and p.Y >= a.Y and p.Y <= a.Y + sz.Y then
						say("Atteins cette zone en course pour la débloquer !")
						return
					end
				end
			end
		end)
	end)
	render()
	return gui
end

------------------------------------------------------------------ nouvelles du serveur
-- Petites cartes en haut à droite, l'une après l'autre : nouvelle créature, zone complétée.
function BestiaryMenu.startNews()
	local player = Players.LocalPlayer
	local gui = UI.new("ScreenGui", { Name = "BestiaryNews", ResetOnSpawn = false, DisplayOrder = 30, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets }, player:WaitForChild("PlayerGui"))
	local CW, CH = 420, 120
	local corner = UI.corner(gui, "Toast", Vector2.new(1, 0), UDim2.new(1, -16, 0, 64), CW, CH)
	UI.live(gui, nil, UI.HUD_HEIGHT)
	local queue: { () -> (Frame, number) } = {}
	local running = false

	local function play()
		if running then
			return
		end
		running = true
		while #queue > 0 do
			local card, secs = table.remove(queue, 1)()
			local motion = UI.motion()
			card.Position = UDim2.fromOffset(if motion then CW + 40 else 0, 0)
			if motion then
				TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(0, 0) }):Play()
			end
			UI.animate(gui)
			task.wait(secs)
			if motion then
				local out = TweenService:Create(card, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Position = UDim2.fromOffset(CW + 40, 0) })
				out:Play()
				out.Completed:Wait()
			end
			card:Destroy()
		end
		running = false
	end

	local function holder(): Frame
		return UI.new("Frame", { Name = "Card", BackgroundTransparency = 1, Size = UDim2.fromOffset(CW, CH) }, corner)
	end

	Net.On("BestiaryNews", function(kind: string, a: any, coins: number?, gems: number?)
		if kind == "Discover" and type(a) == "string" then
			for _, id in string.split(a, ",") do
				local def = CreatureConfig.Species[id]
				if not def then
					continue
				end
				table.insert(queue, function()
					local h = holder()
					UI.shadow(h, "Plate", 0, 0, CW, CH, 16, 2)
					local plate = UI.plate(h, "Plate", 0, 0, CW, CH, 16, RARITY[def.Rarity] or UI.COLOR.blue, 3)
					CreatureViews.preview(plate, id, 6, 6, CH - 12, 4)
					UI.text(plate, "Title", "NOUVELLE CRÉATURE !", 128, 26, 20, 6, UI.GOLD, "left")
					UI.text(plate, "CreatureName", def.Name, 128, 60, fitSize(def.Name, CW - 140, 30), 6, UI.WHITE, "left")
					UI.text(plate, "Rarity", string.upper(CreatureConfig.Rarities[def.Rarity].Name), 128, 94, 18, 6, UI.WHITE, "left")
					return h, 3.5
				end)
			end
		elseif kind == "Complete" and type(a) == "number" then
			table.insert(queue, function()
				local h = holder()
				UI.shadow(h, "Plate", 0, 0, CW, CH, 16, 2)
				local plate = UI.plate(h, "Plate", 0, 0, CW, CH, 16, UI.COLOR.gold, 3)
				UI.rays(plate, 58, 60, 130, 4)
				UI.sticker(plate, "Icon", Assets.Trophy, 58, 60, 76, 5)
				UI.text(plate, "Title", "ZONE COMPLÉTÉE !", 118, 24, 22, 6, UI.WHITE, "left")
				local zoneName = BestiaryConfig.zoneName(a)
				UI.text(plate, "ZoneName", zoneName, 118, 54, fitSize(zoneName, CW - 130, 24), 6, UI.WHITE, "left")
				UI.art(plate, "Coin", Assets.Coin, 132, 92, 30, 6)
				UI.text(plate, "Coins", "+" .. UI.number(coins or 0), 152, 92, 24, 6, UI.GOLD, "left")
				GemModel.icon(plate, "Gem", 316, 92, 30, 6)
				UI.text(plate, "Gems", "+" .. tostring(gems or 0), 336, 92, 24, 6, UI.WHITE, "left")
				return h, 5
			end)
		end
		task.spawn(play)
	end)
end

return BestiaryMenu
