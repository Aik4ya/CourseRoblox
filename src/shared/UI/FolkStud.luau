-- Style « Folk Stud » de toute l'interface (IMP-063) : feuille blanche à studs, gros contours noirs,
-- couleurs vives, boutons à lèvre qui grossissent au survol. Adapté du kit folk-stud-ui (skill) :
-- seules les briques utiles au jeu sont gardées, et chaque écran est construit par le code au lancement.
--
-- Règles du style (voir le skill) : texte Montserrat Heavy + UIStroke 3.7 en Bevel ; ce qui se presse a
-- une lèvre et des studs, ce qui se lit reste plat ; pas de studs sur le X ; titre posé sur le bord.
-- Les coordonnées sont en pixels sur la toile de l'écran, mise à l'échelle par un UIScale « Fit ».

local Players = game:GetService("Players")
local TS = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Assets = require(script.Parent.UiAssets)

local M = {}
local hex, WHITE, BLACK = Color3.fromHex, Color3.new(1, 1, 1), Color3.new(0, 0, 0)
M.WHITE, M.BLACK = WHITE, BLACK

local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local TEXT_STROKE, TEXT_JOIN = 3.7, Enum.LineJoinMode.Bevel -- Round bouche les trous des O, Miter fait des pointes

-- Couleurs brûlantes uniquement : { haut du dégradé, bas du dégradé, lèvre }. Jamais de pastel.
M.COLOR = {
	lime = { hex("8CFF00"), hex("12E600"), hex("00A81A") },
	purple = { hex("CC00FF"), hex("8A00F0"), hex("5E00B0") },
	red = { hex("FF1F2A"), hex("D8000F"), hex("9E0008") },
	blue = { hex("00BFFF"), hex("0062FF"), hex("003BB3") },
	gold = { hex("FFE600"), hex("FF8A00"), hex("B85A00") },
	orange = { hex("FFA200"), hex("D96A00"), hex("8F4600") },
	pink = { hex("FF2BD6"), hex("A800FF"), hex("6A00B8") },
	sky = { hex("2FD0FF"), hex("0A9CF0"), hex("0564AF") },
	green = { hex("A8FF00"), hex("2BE000"), hex("129E00") },
}
M.GOLD, M.WARN, M.LIME = hex("FFE600"), hex("FF3B3B"), hex("8CFF00")
M.HUD_HEIGHT = 900 -- hauteur d'écran où un HUD est à l'échelle 1 (plus petit = HUD plus gros)

------------------------------------------------------------------ briques
local function new(c: string, p: { [string]: any }, parent: Instance?): any
	local o = Instance.new(c) :: any
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
	end
	for k, v in p do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function round(o: any, r: number): any
	new("UICorner", { CornerRadius = UDim.new(0, r) }, o)
	return o
end
local function ink(o: any, t: number?, col: Color3?): UIStroke
	return new("UIStroke", { Name = "Outline", Thickness = t or 4, Color = col or BLACK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
local function grad(o: any, a: Color3, b: Color3, rot: number?): UIGradient
	o.BackgroundColor3 = WHITE
	return new("UIGradient", { Rotation = rot or 90, Color = ColorSequence.new(a, b) }, o)
end
local function rect(parent: Instance, name: string, x: number, y: number, w: number, h: number, r: number?, z: number?, col: Color3?): Frame
	local f = new("Frame", { Name = name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = z or 2, BackgroundColor3 = col or WHITE }, parent)
	return if r then round(f, r) else f
end
local function studs(parent: any, tile: Vector2, tr: number, r: number?, z: number?): ImageLabel
	local s = new("ImageLabel", {
		Name = "Studs", BackgroundTransparency = 1, Image = Assets.Studs, ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(tile.X, tile.Y), ImageTransparency = tr, Size = UDim2.fromScale(1, 1), ZIndex = z or parent.ZIndex,
	}, parent)
	return if r then round(s, r) else s
end
-- Tout texte a le même contour. Les étiquettes épousent leur texte (AutomaticSize X).
-- Un texte de 30 px et plus reçoit une ombre portée « <Nom>Drop », tenue à jour par M.setText.
local function text(parent: Instance, name: string, str: string, cx: number, cy: number, size: number, z: number?, col: Color3?, align: string?, rot: number?): TextLabel
	local a = if align == "left" then 0 elseif align == "right" then 1 else 0.5
	local l = new("TextLabel", {
		Name = name, BackgroundTransparency = 1, FontFace = FONT, Text = str, TextSize = size, TextColor3 = col or WHITE, ZIndex = z or 5,
		Rotation = rot or 0, AnchorPoint = Vector2.new(a, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(0, size * 1.3),
		AutomaticSize = Enum.AutomaticSize.X, AutoLocalize = false,
	}, parent)
	new("UIStroke", { Name = "UIStroke", Thickness = TEXT_STROKE, Color = BLACK, LineJoinMode = TEXT_JOIN }, l)
	if size >= 30 then
		local d = l:Clone()
		d.Name = name .. "Drop"
		d.Position = UDim2.fromOffset(cx, cy + 4)
		d.TextColor3 = BLACK
		d.Parent = parent
		l.Parent = nil
		l.Parent = parent -- au-dessus de son ombre
	end
	return l
end
local function art(parent: Instance, name: string, id: string, cx: number, cy: number, size: number, z: number?, tr: number?): ImageLabel
	return new("ImageLabel", {
		Name = name, BackgroundTransparency = 1, Image = id, ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(size, size), ZIndex = z or 5, ImageTransparency = tr or 0,
	}, parent)
end
local function shadow(parent: Instance, name: string, x: number, y: number, w: number, h: number, r: number?, z: number?): Frame
	local f = rect(parent, name .. "Shadow", x, y + 6, w, h, r, z, BLACK)
	f.BackgroundTransparency = 0.55
	return f
end
-- Icône avec contour noir et ombre : des copies noires dessous, dans un support qui peut flotter.
local function sticker(parent: Instance, name: string, id: string, cx: number, cy: number, size: number, z: number?, float: boolean?): Frame
	local h = new("Frame", { Name = name, BackgroundTransparency = 1, Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(0, 0), ZIndex = z or 5 }, parent)
	for _, d in { { 0, 6, 0.5 }, { -3, 0 }, { 3, 0 }, { 0, -3 }, { 0, 3 } } do
		art(h, "Ink", id, d[1], d[2], size, z, d[3]).ImageColor3 = BLACK
	end
	art(h, "Art", id, 0, 0, size, z)
	if float then
		h:SetAttribute("Float", cy)
	end
	return h
end
local function rays(parent: Instance, cx: number, cy: number, size: number, z: number?, col: Color3?): ImageLabel
	local r = art(parent, "Rays", Assets.Rays, cx, cy, size, z, 0.1)
	r.ImageColor3 = col or WHITE
	r:SetAttribute("Spin", true)
	return r
end
-- Bouton : contour, lèvre, face en dégradé, studs. Ancré au centre pour grossir depuis son milieu.
-- o = { lip, plain (sans studs), studs (transparence), action, arg }
local function button(parent: Instance, name: string, x: number, y: number, w: number, h: number, r: number, pal: { Color3 }, z: number?, o: { [string]: any }?): TextButton
	local opt = o or {}
	local b = new("TextButton", {
		Name = name, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + w / 2, y + h / 2),
		Size = UDim2.fromOffset(w, h), BackgroundColor3 = pal[3], ZIndex = z or 4,
	}, parent)
	round(b, r)
	ink(b, 4)
	local face = new("Frame", { Name = "Face", Size = UDim2.new(1, 0, 1, -(opt.lip or 4)), ZIndex = b.ZIndex }, b)
	round(face, r - 1)
	grad(face, pal[1], pal[2])
	if not opt.plain then
		studs(face, Vector2.new(48, 48), opt.studs or 0.55, r - 1)
	end
	new("UIScale", { Name = "Pop" }, b)
	b:SetAttribute("Pressable", true)
	if opt.action then
		b:SetAttribute("Action", opt.action)
	end
	if opt.arg then
		b:SetAttribute("Arg", opt.arg)
	end
	return b
end
-- Plaque plate (à lire, pas à presser) : contour et dégradé, sans lèvre ni studs.
local function plate(parent: Instance, name: string, x: number, y: number, w: number, h: number, r: number, pal: { Color3 }, z: number?): Frame
	local f = rect(parent, name, x, y, w, h, r, z)
	grad(f, pal[1], pal[2])
	ink(f, 4)
	return f
end
-- Barre de progression : rail blanc à contour noir, remplissage en dégradé.
local function bar(parent: Instance, name: string, x: number, y: number, w: number, h: number, pal: { Color3 }, z: number?): Frame
	local track = rect(parent, name, x, y, w, h, h // 2, z, WHITE)
	ink(track, 3)
	local fill = rect(track, "Fill", 0, 0, h, h, h // 2, (z or 2) + 1)
	grad(fill, pal[1], pal[2])
	return track
end
local function closeButton(parent: Instance, x: number, y: number): TextButton
	local c = button(parent, "Close", x, y, 66, 70, 12, M.COLOR.red, 9, { plain = true, action = "close" }) -- pas de studs sur le X
	text(c, "X", "X", 33, 32, 56, 10)
	return c
end

M.new, M.round, M.ink, M.grad, M.rect, M.studs = new, round, ink, grad, rect, studs
M.text, M.art, M.shadow, M.sticker, M.rays = text, art, shadow, sticker, rays
M.button, M.plate, M.bar, M.closeButton = button, plate, bar, closeButton

-- Texte d'un panneau dans le monde (IMP-176) : même police et même contour Bevel noir que les écrans.
-- `stroke` en pixels de la toile du panneau : environ 7 % de la hauteur des lettres.
function M.worldText(l: TextLabel, stroke: number)
	l.FontFace = FONT
	l.TextStrokeTransparency = 1
	new("UIStroke", { Name = "UIStroke", Thickness = stroke, Color = BLACK, LineJoinMode = TEXT_JOIN }, l)
end

-- Change un texte et son ombre portée.
function M.setText(label: TextLabel, str: string)
	label.Text = str
	local drop = label.Parent and label.Parent:FindFirstChild(label.Name .. "Drop")
	if drop then
		(drop :: TextLabel).Text = str
	end
end

-- Remplit une barre (0..1), avec une animation si secs est donné.
function M.setBar(track: Frame, frac: number, secs: number?)
	local fill = (track :: any).Fill :: Frame
	local h = track.Size.Y.Offset
	frac = math.clamp(frac, 0, 1)
	fill.Visible = frac > 0
	local size = UDim2.fromOffset(math.max(h, frac * track.Size.X.Offset), h)
	if secs and M.motion() then
		TS:Create(fill, TweenInfo.new(secs, Enum.EasingStyle.Quad), { Size = size }):Play()
	else
		fill.Size = size
	end
end

-- 1234 → « 1 234 », 12 345 678 → « 12,3 M » : trois chiffres significatifs au-delà du million.
function M.number(n: number): string
	n = math.floor(n)
	if n >= 1e6 then
		local units = { { 1e6, " M" }, { 1e9, " Md" }, { 1e12, " T" } }
		local i = 1
		while i < #units and n / units[i][1] >= 999.5 do -- 999 999 999 → « 1,00 Md », pas « 1000 M »
			i += 1
		end
		local v = n / units[i][1]
		local s = if v >= 99.95 then string.format("%.0f", v) elseif v >= 9.995 then string.format("%.1f", v) else string.format("%.2f", v)
		return (string.gsub(s, "%.", ",")) .. units[i][2]
	end
	local s = string.format("%d", n)
	local grouped = string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1 ")))
	return (string.gsub(grouped, "^ ", ""))
end

-- Animations permises ? Non si le joueur a réduit les mouvements (Roblox ou réglage du jeu).
function M.motion(): boolean
	local player = Players.LocalPlayer
	return not GuiService.ReducedMotionEnabled and not (player and player:GetAttribute("SetCalm") == true)
end

------------------------------------------------------------------ fenêtres
-- ScreenGui + Root (UIScale Fit, taille d'écran) + Stage (UIScale Pop, ouverture). Deux échelles
-- séparées : au lancement, la caméra a une taille presque nulle un instant.
function M.screen(parent: Instance, name: string, w: number, h: number, order: number?): (ScreenGui, Frame)
	local gui = new("ScreenGui", {
		Name = name, ResetOnSpawn = false, DisplayOrder = order or 40, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, Enabled = false,
	}, parent)
	gui:SetAttribute("NeedW", w + 64)
	gui:SetAttribute("NeedH", h + 60) -- titre et icône débordent en haut : fenêtre un peu décalée vers le bas (M.live)
	local root = new("Frame", { Name = "Root", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h) }, gui)
	new("UIScale", { Name = "Fit" }, root)
	local s = new("Frame", { Name = "Stage", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }, root)
	new("UIScale", { Name = "Pop" }, s)
	return gui, s
end

-- Fenêtre blanche à studs, sans barre de titre : l'icône déborde du coin, le titre est posé sur le
-- bord du haut et le X déborde du coin droit. Renvoie la fenêtre (feuille) pour y poser le contenu.
function M.window(s: Frame, w: number, h: number, title: string, icon: string, closable: boolean?): Frame
	shadow(s, "Window", -2, 4, w + 4, h + 4, 16, 1)
	local win = rect(s, "Window", 0, 0, w, h, 14, 1)
	ink(win, 4)
	studs(win, Vector2.new(50, 46), 0.8, 12, 1)
	sticker(s, "Icon", icon, 18, -3, 84, 8)
	text(s, "Title", title, 66, -2, 50, 8, WHITE, "left")
	if closable ~= false then
		closeButton(s, w - 42, -26)
	end
	return win
end

------------------------------------------------------------------ vie de l'interface
local BACK = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local QUICK = TweenInfo.new(0.07, Enum.EasingStyle.Quad)

local function blurEffect(): BlurEffect
	local b = Lighting:FindFirstChild("FolkStudBlur") :: BlurEffect? -- lihfolk-ignore: findfirstchild-chain (checked just below)
	if not b then
		b = new("BlurEffect", { Name = "FolkStudBlur", Size = 0 }, Lighting)
	end
	return b :: BlurEffect
end

-- Ouvre ou ferme une fenêtre avec un petit rebond ; blur = flouter le monde derrière.
function M.show(gui: ScreenGui, on: boolean, blur: boolean?)
	local turn = (gui:GetAttribute("ShowTurn") or 0) + 1
	gui:SetAttribute("ShowTurn", turn)
	gui:SetAttribute("Open", on) -- vrai dès l'appel ; Enabled reste vrai pendant l'animation de fermeture
	if blur ~= false then
		TS:Create(blurEffect(), TweenInfo.new(0.25), { Size = if on then 14 else 0 }):Play()
	end
	local pop = (gui :: any).Root.Stage.Pop :: UIScale
	if on then
		gui.Enabled = true
		if M.motion() then
			pop.Scale = 0.82
			TS:Create(pop, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		else
			pop.Scale = 1
		end
	elseif not M.motion() then
		gui.Enabled = false
	else
		local tw = TS:Create(pop, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0.82 })
		tw.Completed:Once(function()
			if gui:GetAttribute("ShowTurn") == turn then -- rouvrir pendant la fermeture l'emporte
				gui.Enabled = false
			end
		end)
		tw:Play()
	end
end

-- Effet de survol et d'appui d'un bouton (et de ceux créés plus tard : appeler sur chacun).
function M.press(b: TextButton, onClick: (() -> ())?)
	local pop = (b :: any).Pop :: UIScale
	-- Croissance plafonnée en pixels : une large rangée grossit de 12 px au plus, sinon elle déborde.
	local w = math.max(b.Size.X.Offset, 1)
	local hover, down = 1 + math.min(0.06, 12 / w), 1 - math.min(0.08, 16 / w)
	local function to(v: number, info: TweenInfo?)
		if M.motion() then
			TS:Create(pop, info or BACK, { Scale = v }):Play()
		end
	end
	b.MouseEnter:Connect(function()
		to(hover)
	end)
	b.MouseLeave:Connect(function()
		to(1)
	end)
	b.MouseButton1Down:Connect(function()
		to(down, QUICK)
	end)
	b.MouseButton1Up:Connect(function()
		to(1)
	end)
	if onClick then
		b.Activated:Connect(onClick)
	end
end

-- Met une interface en vie : boutons (attribut Action → on[action](Arg)), mise à l'échelle de
-- l'écran, et animations au repos (Spin, Float, Wiggle, Beat, Glint) tant qu'elle est affichée.
-- fitHeight : pour un HUD, échelle = hauteur d'écran / fitHeight (bornée) au lieu de « tenir dedans ».
function M.live(gui: ScreenGui, on: { [string]: (any) -> () }?, fitHeight: number?)
	local handlers = on or {}
	for _, b in gui:GetDescendants() do
		if b:IsA("TextButton") and b:GetAttribute("Pressable") then
			local action = b:GetAttribute("Action")
			M.press(b, if action
				then function()
					if action == "close" and not handlers.close then
						M.show(gui, false)
					elseif handlers[action] then
						handlers[action](b:GetAttribute("Arg"))
					end
				end
				else nil)
		end
	end
	-- Chaque bloc de premier niveau qui a un UIScale « Fit » suit la taille de l'écran (Root, coins d'un HUD).
	local scales = {}
	for _, r in gui:GetChildren() do
		local f = r:FindFirstChild("Fit")
		if f and f:IsA("UIScale") then
			table.insert(scales, f)
		end
	end
	local function fit()
		local v = workspace.CurrentCamera.ViewportSize
		local k: number
		if fitHeight then
			k = math.clamp(v.Y / fitHeight, 0.55, 1)
		else
			-- Zone vraiment visible (sans barre du haut ni encoche) : sur téléphone, le bas était coupé (IMP-096).
			local area = if gui.AbsoluteSize.Y > 50 then gui.AbsoluteSize else v
			-- MaxFit > 1 : fenêtre dessinée petite pour rester lisible sur téléphone, agrandie sur grand écran.
			k = math.max(0.3, math.min(tonumber(gui:GetAttribute("MaxFit")) or 1, area.Y / gui:GetAttribute("NeedH"), (area.X - 16) / gui:GetAttribute("NeedW")));
			(gui :: any).Root.Position = UDim2.new(0.5, 0, 0.5, if k < 1 then 16 * k else 0)
		end
		for _, f in scales do
			f.Scale = k
		end
	end
	fit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	local conn = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	gui.Destroying:Once(function()
		conn:Disconnect()
	end)
	M.animate(gui)
end

-- Animations au repos, retrouvées par attribut ; à rappeler après avoir ajouté des éléments animés.
function M.animate(gui: ScreenGui)
	local list = {}
	for _, o in gui:GetDescendants() do
		if o:GetAttribute("Spin") or o:GetAttribute("Float") or o:GetAttribute("Wiggle") or o:GetAttribute("Beat") ~= nil or o:GetAttribute("Glint") ~= nil then
			table.insert(list, o)
		end
	end
	local old = (gui :: any):GetAttribute("AnimId")
	local id = (old or 0) + 1
	gui:SetAttribute("AnimId", id)
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		if gui:GetAttribute("AnimId") ~= id or not gui.Parent then
			conn:Disconnect()
			return
		end
		if not gui.Enabled or not M.motion() then
			return
		end
		local t = os.clock()
		for i, o in list do
			if not o.Parent then
				continue
			end
			if o:GetAttribute("Spin") then
				o.Rotation = (t * 22) % 360
			end
			local f = o:GetAttribute("Float")
			if f then
				o.Position = UDim2.fromOffset(o.Position.X.Offset, f + math.sin(t * 2 + i) * 4)
			end
			local w = o:GetAttribute("Wiggle")
			if w then
				o.Rotation = w + math.sin(t * 3 + i) * 4
			end
			if o:GetAttribute("Beat") then
				local s = o:FindFirstChild("Beat")
				if s then
					s.Scale = 1 + (math.sin(t * 5) + 1) * 0.03
				end
			end
			local g = o:GetAttribute("Glint")
			if g ~= nil then
				local stroke = o:FindFirstChild("Outline")
				if stroke then
					stroke.Color = if g then M.GOLD:Lerp(WHITE, (math.sin(t * 5) + 1) / 2) else BLACK
				end
			end
		end
	end)
end

-- Fait battre un élément. Appeler une première fois (on = false) avant M.live / M.animate,
-- pour que la boucle d'animation le connaisse.
function M.beat(o: GuiObject, on: boolean)
	local s = o:FindFirstChild("Beat") or new("UIScale", { Name = "Beat" }, o)
	o:SetAttribute("Beat", on)
	if not on then
		s.Scale = 1
	end
end

------------------------------------------------------------------ HUD
-- Bloc de HUD ancré à un point de l'écran (anchor = coin ou bord), en pixels sur une toile de w x h,
-- mis à l'échelle avec l'écran par M.live(gui, handlers, M.HUD_HEIGHT).
function M.corner(gui: ScreenGui, name: string, anchor: Vector2, pos: UDim2, w: number, h: number): Frame
	local root = new("Frame", { Name = name, BackgroundTransparency = 1, AnchorPoint = anchor, Position = pos, Size = UDim2.fromOffset(w, h) }, gui)
	new("UIScale", { Name = "Fit" }, root)
	return root
end

------------------------------------------------------------------ bandeau de message
-- Bande sombre transparente qui s'efface aux deux bouts, texte blanc à contour (consignes, alertes).
function M.banner(parent: Instance, name: string, y: UDim): Frame
	local band = new("Frame", {
		Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(UDim.new(0.5, 0), y), Size = UDim2.new(0.8, 0, 0, 58),
		BackgroundColor3 = BLACK, BackgroundTransparency = 0.35, Visible = false,
	}, parent)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0), NumberSequenceKeypoint.new(0.8, 0), NumberSequenceKeypoint.new(1, 1) }) }, band)
	new("UISizeConstraint", { MaxSize = Vector2.new(900, 58) }, band)
	local l = text(band, "Text", "", 0, 0, 28, 6)
	l.Position = UDim2.fromScale(0.5, 0.5)
	new("UIScale", { Name = "Pop" }, l)
	return band
end

-- Affiche un message dans un bandeau ; secs = nil le laisse affiché. Couleur facultative.
function M.flash(band: Frame, str: string, secs: number?, col: Color3?)
	local l = (band :: any).Text :: TextLabel
	local turn = (band:GetAttribute("Turn") or 0) + 1
	band:SetAttribute("Turn", turn)
	l.Text = str
	l.TextColor3 = col or WHITE
	band.Visible = str ~= ""
	if band.Visible and M.motion() then
		l.Pop.Scale = 1.25
		TS:Create(l.Pop, BACK, { Scale = 1 }):Play()
	end
	if secs then
		task.delay(secs, function()
			if band:GetAttribute("Turn") == turn then
				band.Visible = false
			end
		end)
	end
end

------------------------------------------------------------------ rangée de boutons du hub
-- Carrés en dégradé à gauche de l'écran : icône dedans, mot dessous, encore dans le carré.
-- buttons = { { label, icon, color, action, arg } }
function M.rail(parent: Instance, name: string, buttons: { { [string]: any } }): ScreenGui
	local TILE, STEP = 112, 124
	local gui = new("ScreenGui", {
		Name = name, ResetOnSpawn = false, DisplayOrder = 10, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	}, parent)
	local root = new("Frame", { Name = "Root", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 18, 0.5, 0), Size = UDim2.fromOffset(TILE, #buttons * STEP) }, gui)
	new("UIScale", { Name = "Fit" }, root)
	local s = new("Frame", { Name = "Stage", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, root)
	new("UIScale", { Name = "Pop" }, s)
	for i, d in buttons do
		shadow(s, "Tile" .. d.label, 0, (i - 1) * STEP, TILE, 110, 16, 2)
		local b = button(s, "Tile" .. d.label, 0, (i - 1) * STEP, TILE, 110, 16, d.color or M.COLOR.sky, 3, { action = d.action, arg = d.arg, lip = 6, studs = 0.72 })
		art(b, "Icon", d.icon, TILE / 2, 40, 80, b.ZIndex + 1)
		text(b, "Label", d.label, TILE / 2, 85, 19, b.ZIndex + 2) -- même taille sur chaque carré
	end
	-- Téléphone (IMP-096) : boutons en ligne sous les pièces, sinon ils passent sur le joystick tactile.
	local tiles: { { any } } = {}
	for i, d in buttons do
		for _, suffix in { "", "Shadow" } do
			local o = s:FindFirstChild("Tile" .. d.label .. suffix) :: GuiObject?
			if o then
				table.insert(tiles, { o, o.Position, (i - 1) * STEP })
			end
		end
	end
	local function place()
		local inline = UserInputService.TouchEnabled and workspace.CurrentCamera.ViewportSize.Y < 500
		root.AnchorPoint = Vector2.new(0, if inline then 0 else 0.5)
		root.Position = if inline then UDim2.fromOffset(18, 56) else UDim2.new(0, 18, 0.5, 0)
		for _, t in tiles do
			t[1].Position = t[2] + (if inline then UDim2.fromOffset(t[3], -t[3]) else UDim2.new())
		end
	end
	place()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	return gui
end

------------------------------------------------------------------ réglages : interrupteurs ON / OFF
-- rows = { { id, title, desc, value, color, icon } }. Renvoie la fenêtre ; M.setSetting y charge une valeur.
local function setToggle(f: Frame, on: boolean)
	f:SetAttribute("On", on)
	;(f :: any).On.Visible = on
	;(f :: any).Off.Visible = not on
end
function M.settings(parent: Instance, title: string, icon: string, rows: { { [string]: any } }): ScreenGui
	local W = 760
	local H = 70 + #rows * 104
	local gui, s = M.screen(parent, "Settings", W, H)
	local win = M.window(s, W, H, title, icon)
	local y = 52
	for _, r in rows do
		local h, pal = 92, r.color or M.COLOR.blue
		shadow(win, "Set" .. r.id, 24, y, W - 48, h, 16, 2)
		local f = rect(win, "Set" .. r.id, 24, y, W - 48, h, 16, 2, pal[3])
		ink(f, 4)
		local face = rect(f, "Face", 0, 0, W - 48, h - 6, 15, 2)
		grad(face, pal[1], pal[2])
		studs(face, Vector2.new(48, 48), 0.72, 15)
		sticker(f, "Icon", r.icon, 50, 42, 64, 4)
		text(f, "Title", r.title, 100, 28, 26, 5, WHITE, "left")
		text(f, "Desc", r.desc or "", 100, 60, 17, 5, WHITE, "left")
		text(button(f, "On", W - 48 - 170, 14, 150, 60, 14, M.COLOR.lime, 4, { action = "toggle", arg = r.id }), "Label", "OUI", 75, 28, 28, 5)
		text(button(f, "Off", W - 48 - 170, 14, 150, 60, 14, M.COLOR.red, 4, { action = "toggle", arg = r.id }), "Label", "NON", 75, 28, 28, 5)
		setToggle(f, r.value == true)
		y += h + 12
	end
	return gui
end
local function settingRow(gui: ScreenGui, id: string): Frame?
	return (gui :: any).Root.Stage.Window:FindFirstChild("Set" .. id)
end
function M.setSetting(gui: ScreenGui, id: string, on: boolean)
	local f = settingRow(gui, id)
	if f then
		setToggle(f, on)
	end
end
function M.getSetting(gui: ScreenGui, id: string): boolean
	local f = settingRow(gui, id)
	return f ~= nil and f:GetAttribute("On") == true
end

return M
