--!nonstrict
-- Raccourcis du style Folk Toybox pour GREEDRUSH (IMP-179) : le kit (Toybox/), nos icônes et couleurs communes, et
-- paint, qui change un dégradé en gardant la correction de couleur du kit.

local Toybox = script.Parent.Toybox
local K = require(Toybox.ScreenKit)
local S = require(Toybox.ScreenMotion)

local Toy = { K = K, S = S, M = K.M }

-- Icônes du kit Toybox (publiées par l'auteur du kit : à remplacer par nos propres copies avant la sortie).
-- gem : la gemme violette de UiAssets, partout la même qu'en course (IMP-224).
Toy.ICON = {
	bag = "rbxassetid://100502433134221", trophy = "rbxassetid://94922324878489", coins = "rbxassetid://78190095108772",
	clock = "rbxassetid://109263089239848", cash = "rbxassetid://77689842675584", moneybag = "rbxassetid://135411772831771",
	paw = "rbxassetid://78304869865198", chest = "rbxassetid://79466628555036", gem = "rbxassetid://136010721958243",
	bolt = "rbxassetid://82448039577598", book = "rbxassetid://88251876852077", gear = "rbxassetid://124331924736766",
	strength = "rbxassetid://121134385003943", speed = "rbxassetid://124057758130514", lock = "rbxassetid://81851082928770",
	music = "rbxassetid://124496008605478", sfx = "rbxassetid://94659535052457", scroll = "rbxassetid://132069584048529",
	calendar = "rbxassetid://76107714179216", gifts = "rbxassetid://132412812403924",
}

Toy.TAB = K.cs("2E6FC4", "1F57A8", "17418A") -- onglet au repos (actif : K.C.gold)
Toy.SLATE = K.cs("8C9AB3", "66748C", "4A566B") -- en attente, indisponible
Toy.MUTED = Color3.fromHex("B9C6DD") -- texte secondaire sur le fond bleu nuit
Toy.CREAM = Color3.fromHex("FFF3B0")
Toy.GOOD = Color3.fromHex("8CFF6A")
Toy.BAD = Color3.fromHex("FF6A6A")
Toy.GOLD = Color3.fromHex("FFC93A")
-- Couleur de chaque rareté (mêmes teintes que CreatureConfig.Rarities : commune grise, peu commune verte… légendaire dorée).
Toy.RARITY = {
	Common = K.cs("D5DAE0", "9AA3AE", "6B747F"),
	Uncommon = K.cs("A6F57A", "4CCB3A", "2A9A24"),
	Rare = K.cs("86DCFF", "3FA8F2", "2276D4"),
	Epic = K.cs("D7A6FF", "9C55F0", "6A28C8"),
	Legendary = K.cs("FFE27A", "FFB52E", "E8801A"),
	Celestial = K.cs("A6FFEC", "46E6C8", "1A9C9A"), -- ciel turquoise
	Secret = K.cs("FF7AE6", "B24CFF", "5A1FC8"), -- nébuleuse : rose, violet, nuit
}
Toy.PURPLE = Toy.RARITY.Epic

-- Majuscules, accents compris (string.upper ne les connaît pas).
local ACCENTS = { ["é"] = "É", ["è"] = "È", ["ê"] = "Ê", ["à"] = "À", ["â"] = "Â", ["î"] = "Î", ["ï"] = "Ï", ["ô"] = "Ô", ["û"] = "Û", ["ù"] = "Ù", ["ç"] = "Ç" } :: { [string]: string }
function Toy.upper(text: string): string
	local out = string.upper(text)
	for low, up in ACCENTS do
		out = string.gsub(out, low, up)
	end
	return out
end

-- Change le dégradé d'un objet. Une fois la fenêtre passée en 3D (Card3D) ou le HUD sur son plan (Flat3D), le kit
-- a corrigé toutes les couleurs une fois pour toutes : une nouvelle couleur doit être corrigée ici.
function Toy.paint(gui: Instance, o: GuiObject, seq: ColorSequence)
	if gui:FindFirstChild("Card3D") or gui:FindFirstChild("Flat3D") then
		local ks = {}
		for _, k in seq.Keypoints do
			table.insert(ks, ColorSequenceKeypoint.new(k.Time, S.gradeColor(k.Value)))
		end
		seq = ColorSequence.new(ks)
	end
	K.grad(o, seq)
end

-- Rangée d'onglets centrée (IMP-180) : list = { { Id, Label?, Icon } }. Renvoie les boutons par Id et une fonction
-- select(id) qui colore l'onglet choisi (à appeler une fois la fenêtre finie, et à chaque changement).
function Toy.tabs(gui: Instance, pop: Instance, W: number, y: number, list: { any }, onPick: (id: string) -> ())
	local w = math.min(214, math.floor((W - 48 - (#list - 1) * 16) / #list))
	local h = 58
	local tight = w < 170 -- cinq onglets : icône et texte plus petits, même taille partout
	local x0 = (W - (#list * w + (#list - 1) * 16)) / 2
	local tabs = {}
	for i, t in list do
		local b = K.button(pop, "Tab_" .. t.Id, UDim2.fromOffset(x0 + (i - 1) * (w + 16), y), Vector2.new(w, h), Toy.TAB, nil, nil, 4)
		b.Studs:Destroy()
		b.Base:Destroy()
		K.icon(b, t.Icon, if tight then 38 else 46, UDim2.fromOffset(if tight then 25 else 34, h / 2), 6, -8)
		local lb = Toy.M.text(b, t.Label or t.Id, 24, { name = "Label", pos = UDim2.fromOffset(if tight then 46 else 62, 0), size = UDim2.new(1, if tight then -52 else -70, 1, 0), alignX = Enum.TextXAlignment.Left, z = 9, w = 2.5 })
		lb.TextScaled = true
		Toy.M.new("UITextSizeConstraint", lb, { MaxTextSize = if tight then 17 else 24 })
		K.tight(b, 4)
		tabs[t.Id] = b
	end
	local function choose(id: string)
		for tid, b in tabs do
			Toy.paint(gui, b, if tid == id then K.C.gold else Toy.TAB)
		end
	end
	for id, b in tabs do
		S.press(b, function()
			choose(id)
			onPick(id)
		end, 1.05)
	end
	return tabs, choose
end

-- Ligne de détail en bas d'une fenêtre (une seule ligne, réduite si trop longue).
function Toy.detail(pop: Instance, W: number, H: number): TextLabel
	local d = Toy.M.text(pop, "", 20, { name = "Detail", pos = UDim2.fromOffset(32, H - 54), size = UDim2.fromOffset(W - 64, 34), z = 6, w = 2, color = Toy.MUTED })
	d.TextScaled = true
	Toy.M.new("UITextSizeConstraint", d, { MaxTextSize = 20 })
	return d
end

-- Jauge arrondie : piste sombre, remplissage « Fill » (frac 0..1 via Toy.setBar).
function Toy.bar(p: Instance, name: string, pos: UDim2, size: Vector2, seq: ColorSequence?, z: number?): Frame
	local track = Toy.M.new("Frame", p, { Name = name, Position = pos, Size = UDim2.fromOffset(size.X, size.Y), BackgroundColor3 = Color3.fromHex("1B2438"), BorderSizePixel = 0, ZIndex = z or 5, ClipsDescendants = true })
	Toy.M.new("UICorner", track, { CornerRadius = UDim.new(1, 0) })
	Toy.M.stroke(track, Color3.new(0, 0, 0), 3)
	local fill = Toy.M.new("Frame", track, { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = (z or 5) + 1 })
	Toy.M.new("UICorner", fill, { CornerRadius = UDim.new(1, 0) })
	K.grad(fill, seq or K.C.buy)
	return track
end
function Toy.setBar(track: Instance, frac: number)
	local fill = track:FindFirstChild("Fill") :: Frame
	S.tw(fill, 0.3, { Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1) })
end

-- Bandeau de message (IMP-180) : pastille bleu nuit centrée, à `y` px du haut, qui épouse son texte.
function Toy.toast(parent: Instance, name: string, y: number): Frame
	local band = Toy.M.new("Frame", parent, { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, y), Size = UDim2.fromOffset(0, 56),
		AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.fromHex("1F3050"), BackgroundTransparency = 0.08, Visible = false, ZIndex = 20 })
	Toy.M.new("UICorner", band, { CornerRadius = UDim.new(1, 0) })
	Toy.M.stroke(band, Color3.new(0, 0, 0), 4)
	Toy.M.new("UIPadding", band, { PaddingLeft = UDim.new(0, 30), PaddingRight = UDim.new(0, 30) })
	local l = Toy.M.text(band, "", 26, { name = "Text", size = UDim2.fromScale(0, 1), z = 21, w = 3 })
	l.AutomaticSize = Enum.AutomaticSize.X
	Toy.M.new("UIScale", band, { Name = "Pop" })
	return band
end
-- Affiche `str` dans un bandeau ; secs = nil le laisse affiché ; "" le cache.
function Toy.flash(band: Frame, str: string, secs: number?, col: Color3?)
	local l = band:FindFirstChild("Text") :: TextLabel
	local turn = ((band:GetAttribute("Turn") :: number?) or 0) + 1
	band:SetAttribute("Turn", turn)
	l.Text = str
	l.TextColor3 = col or Color3.new(1, 1, 1)
	local wasVisible = band.Visible
	band.Visible = str ~= ""
	if band.Visible and not wasVisible and not S.reduced() then
		local pop = band:FindFirstChild("Pop") :: UIScale
		pop.Scale = 0.6
		S.tw(pop, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	if secs then
		task.delay(secs, function()
			if band:GetAttribute("Turn") == turn then
				band.Visible = false
			end
		end)
	end
end

-- Enfants visibles d'une page, sans les ombres : pour S.cascade.
function Toy.cards(page: Instance): { GuiObject }
	local list = {}
	for _, c in page:GetChildren() do
		if c:IsA("GuiObject") and not c.Name:find("_Shadow$") then
			table.insert(list, c)
		end
	end
	return list
end

return Toy
