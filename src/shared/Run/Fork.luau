--!strict
-- Bifurcations (IMP-016). Partagé client / serveur, sans état.
--
-- Une seule bifurcation par biome, décrite par `def.Fork` (distances relatives au début du biome) :
-- la piste se sépare en Y en deux pistes complètes de 5 voies (sûre à gauche, risquée à droite),
-- séparées par un ravin, puis elles se rejoignent. Les deux pistes ont exactement la même longueur :
-- la distance comptée et le contrôle du serveur ne changent pas.
--
-- Profil latéral (studs) : centre de chaque piste à ±offsetAt(dist), qui monte linéairement de 0 à
-- Offset sur Ramp studs après Start, reste à Offset, puis redescend à 0 sur Ramp studs avant End.
-- Tant que offset < Clearance, les deux pistes se recouvrent (sol commun) ; la pointe du ravin
-- (« nez ») est à l'endroit où elles se séparent.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BiomeManager = require(script.Parent.BiomeManager)
local Common = require(script.Parent.Biomes.Common)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local RunConfig = require(script.Parent.RunConfig)

local makePart = PartUtil.makePart
local makeDecor = PartUtil.makeDecor

export type ForkDef = {
	StartMeters: number, -- depuis le début du biome
	EndMeters: number,
	Offset: number, -- écart latéral du centre de chaque piste (studs)
	Ramp: number, -- longueur des diagonales (studs)
	-- Difficulté des deux pistes : Difficulty.luau (IMP-019).
}

-- Zone de bifurcation en distances absolues (studs depuis la ligne de départ).
export type Zone = {
	Def: ForkDef,
	Start: number,
	End: number,
	NoseIn: number, -- pointe du ravin à la séparation : choix définitif
	NoseOut: number, -- fin du ravin à la réunion
}

local Fork = {}

Fork.Clearance = RunConfig.trackHalfWidth() + 1 -- écart à partir duquel les deux pistes ne se touchent plus
Fork.SafeSide = -1
Fork.RiskySide = 1

local zones: { [number]: Zone | false } = {}

-- Zone de bifurcation du biome qui contient `dist` (studs), si `dist` est dans cette zone.
-- Seulement dans un biome réellement construit (pas dans le désert prolongé au-delà de 2 000 m).
function Fork.zoneAt(dist: number): Zone?
	local info = BiomeManager.getInfo(dist / RunConfig.StudsPerMeter)
	local cached = zones[info.Index]
	if cached == nil then
		local def = if info.Entry.Def == info.Def then (info.Def :: any).Fork :: ForkDef? else nil
		if def then
			local start = (info.StartMeters + def.StartMeters) * RunConfig.StudsPerMeter
			local finish = (info.StartMeters + def.EndMeters) * RunConfig.StudsPerMeter
			local nose = def.Ramp * Fork.Clearance / def.Offset
			cached = { Def = def, Start = start, End = finish, NoseIn = start + nose, NoseOut = finish - nose }
		else
			cached = false
		end
		zones[info.Index] = cached
	end
	if cached and dist >= cached.Start and dist <= cached.End then
		return cached
	end
	return nil
end

-- Zone qui recoupe le segment `index`, s'il y en a une.
function Fork.zoneForSegment(index: number): Zone?
	local L = RunConfig.segmentLength()
	for _, d in { index * L + 1, (index + 0.5) * L, (index + 1) * L - 1 } do
		local zone = Fork.zoneAt(d)
		if zone then
			return zone
		end
	end
	return nil
end

-- Écart latéral (≥ 0) du centre de chaque piste à la distance `dist`.
function Fork.offsetAt(zone: Zone, dist: number): number
	if dist <= zone.Start or dist >= zone.End then
		return 0
	end
	local ramp = zone.Def.Ramp
	return zone.Def.Offset * math.clamp(math.min(dist - zone.Start, zone.End - dist) / ramp, 0, 1)
end

-- Vérifie une définition (appelé au chargement par ObstacleGenerator).
function Fork.validate(biomeId: string, def: ForkDef)
	local spm = RunConfig.StudsPerMeter
	local strip = RunConfig.BendStrip
	local s, e = def.StartMeters * spm, def.EndMeters * spm
	assert(s % strip == 0 and e % strip == 0 and def.Ramp % strip == 0, `Bifurcation ({biomeId}) : début, fin et diagonales doivent tomber sur un tronçon de {strip} studs`)
	assert(def.Offset >= Fork.Clearance + 4, `Bifurcation ({biomeId}) : pistes trop proches pour un ravin`)
	local length = 0
	for _, entry in BiomeManager.Order do
		if entry.Id == biomeId then
			length = entry.LengthMeters
		end
	end
	assert(length == 0 or def.EndMeters <= length - 50, `Bifurcation ({biomeId}) : doit finir 50 m avant le checkpoint (gardien compris, IMP-042)`)
	assert(e - s >= 2 * def.Ramp + 2 * RunConfig.EdgeBuffer + RunConfig.EntryGap, `Bifurcation ({biomeId}) : trop courte`)
end

---------------------------------------------------------------------------
-- Construction (client)
---------------------------------------------------------------------------

local SAFE_TINT = Color3.fromRGB(120, 210, 90)
local RISKY_TINT = Color3.fromRGB(235, 90, 70)

local function sign(zone: Zone, localZ: number, signs: { { string } }, parent: Instance)
	-- Portique au-dessus de la piste, avant la séparation : « ◀ SÛR » sur les voies 1-2,
	-- « RISQUÉ ▶ » sur les voies 4-5 (au-dessus de la hauteur de saut, poteaux hors des voies).
	local half = RunConfig.trackHalfWidth()
	local wood = Color3.fromRGB(150, 105, 60)
	for _, s in { -1, 1 } do
		makeDecor({ Name = "SignPost", Size = Vector3.new(1.2, 17, 1.2), CFrame = CFrame.new(s * (half + 2), 8.5, localZ), Color = wood }, parent)
	end
	makeDecor({ Name = "SignBeam", Size = Vector3.new(half * 2 + 5, 1, 1), CFrame = CFrame.new(0, 16.5, localZ), Color = wood }, parent)
	for i, info in signs do
		local x = (if i == 1 then -1 else 1) * RunConfig.LaneWidth * 1.5
		local board = makeDecor({ Name = "ForkSign", Size = Vector3.new(18, 4, 0.6), CFrame = CFrame.new(x, 14, localZ), Color = wood }, parent)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back -- face +Z, vers le joueur
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 20
		gui.LightInfluence = 0
		gui.Parent = board
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy) -- police des menus (IMP-082)
		label.TextSize = 60
		label.TextColor3 = if i == 1 then Color3.fromRGB(150, 255, 120) else Color3.fromRGB(255, 110, 90)
		label.TextStrokeTransparency = 0
		label.Text = info[1]
		label.Parent = gui
	end
end

-- Biseau de sol à plat : triangle de `w` studs de large (vers l'extérieur, à partir de `u`) sur un tronçon, dont
-- le bout large (w studs) est du côté `tip` (-1 = vers l'avant), l'autre bout en pointe. Coin couché sur le flanc, sommet à -0,2 stud.
local function bevel(u: number, w: number, side: number, zc: number, tip: number, color: Color3, texture: string?, tint: Color3?, tileU: number, parent: Instance)
	local strip = RunConfig.BendStrip
	local up, back = Vector3.new(side, 0, 0), Vector3.new(0, 0, tip) -- côté haut du coin (+Z local) = bout large
	local right = up:Cross(back)
	local face = if right.Y > 0 then Enum.NormalId.Right else Enum.NormalId.Left -- face tournée vers le ciel
	local wedge = Instance.new("WedgePart")
	wedge.Name = "GroundEdge"
	wedge.Anchored, wedge.CanTouch = true, false
	wedge.Size = Vector3.new(20, w, strip)
	wedge.CFrame = CFrame.fromMatrix(Vector3.new(side * (u + w / 2), -10.2, zc), right, up, back)
	wedge.Color = color
	wedge.Material = Enum.Material.Plastic
	wedge.TopSurface = Enum.SurfaceType.Smooth
	if face == Enum.NormalId.Right then
		wedge.RightSurface = Enum.SurfaceType.Studs
	else
		wedge.LeftSurface = Enum.SurfaceType.Studs
	end
	if texture then
		local t = Instance.new("Texture")
		t.Texture = texture
		t.Color3 = tint or Color3.new(1, 1, 1)
		t.Face = face
		t.StudsPerTileU = tileU
		t.StudsPerTileV = strip
		t.Parent = wedge
	end
	wedge.Parent = parent
end

-- Socle d'un segment qui recoupe la zone : tronc normal hors zone ; dans la zone, un tronçon pour
-- chaque piste, orienté le long de sa diagonale. Là où les pistes se recouvrent, la piste risquée est
-- abaissée de 0,12 stud (sous la sûre : pas de scintillement). Ravin entre les pistes séparées,
-- nez de rocher à ses deux bouts, portique d'annonce avant la séparation.
-- `decorate` (optionnel, fourni par le biome, IMP-024) : habillage propre au biome, ajouté au socle
-- (décor seulement : ne change ni les pistes, ni les distances, ni les collisions).
-- `floorTexture` (optionnel) : sol peint du biome, posé aussi sur le sol de la bifurcation.
export type Decorate = (model: Model, zone: Zone, index: number) -> ()
function Fork.buildShell(c: Common.ShellColors, zone: Zone, index: number, decorate: Decorate?, floorTexture: string?, floorTint: Color3?): Model
	local L = RunConfig.segmentLength()
	local strip = RunConfig.BendStrip
	local segStart = index * L
	local model = Instance.new("Model")
	model.Name = "ForkShell"
	local rng = Random.new(index * 97 + 13)
	local half = RunConfig.trackHalfWidth()
	for i = 0, math.floor(L / strip) - 1 do
		local a, b = segStart + i * strip, segStart + (i + 1) * strip
		local o0, o1 = Fork.offsetAt(zone, a), Fork.offsetAt(zone, b)
		if a < zone.Start or a >= zone.End then
			Common.strip(c, model, CFrame.new(0, 0, -(i + 0.5) * strip), strip)
			continue
		end
		local separated = math.min(o0, o1) >= Fork.Clearance
		-- Teinte verte / rouge qui monte sur les 100 premiers studs (et redescend à la fin) au lieu d'apparaître d'un coup.
		local fade = 0.22 * math.clamp(math.min(b - zone.Start, zone.End - a) / (4 * strip), 0, 1)
		for _, side in { Fork.SafeSide, Fork.RiskySide } do
			local p0 = Vector3.new(side * o0, 0, -(a - segStart))
			local p1 = Vector3.new(side * o1, 0, -(b - segStart))
			local mid = (p0 + p1) / 2
			local lower = if side == Fork.RiskySide and not separated then -0.12 else 0
			local cf = CFrame.lookAt(mid, mid + (p1 - p0)) + Vector3.new(0, lower, 0)
			local first = #model:GetChildren()
			Common.strip(c, model, cf, (p1 - p0).Magnitude + 0.4, {
				Side = side,
				InnerCurb = separated,
				Lane = c.Lane:Lerp(if side == Fork.SafeSide then SAFE_TINT else RISKY_TINT, fade),
				LaneCenter = c.LaneCenter:Lerp(if side == Fork.SafeSide then SAFE_TINT else RISKY_TINT, fade),
				NoGround = true,
			})
			-- Pistes encore jointives : la piste où n'est pas le joueur passe sous la sienne (WorldBend, IMP-168).
			if not separated then
				local children = model:GetChildren()
				for k = first + 1, #children do
					children[k]:SetAttribute("ForkBranch", side)
				end
			end
			-- Poteau à chaque coude de la bordure : bouche l'encoche entre deux tronçons penchés.
			local bends = {}
			if math.abs((o1 - o0) - (o0 - Fork.offsetAt(zone, a - strip))) > 0.01 then
				table.insert(bends, p0)
			end
			if b == zone.End then
				table.insert(bends, p1) -- dernier coude, au retour sur la piste commune
			end
			local curbs: { number } = if separated then { side, -side } else { side }
			for _, at in bends do
				for _, s in curbs do
					local post = makePart({ Name = "Curb", Size = Vector3.new(1.4, 1.4, 1.4), CFrame = CFrame.new(at.X + s * (half + 0.5), lower, at.Z), Color = c.Curb }, model)
					if not separated then
						post:SetAttribute("ForkBranch", side)
					end
				end
			end
			-- Sol à plat (pas penché comme la branche : ni marches ni pointes), sous la piste risquée abaissée (-0,12).
			-- Bande proche de 24 studs puis sol lointain de 60, comme Common.strip ; sur une diagonale, leurs bords
			-- suivent la piste grâce à un biseau (coin) au lieu de faire des marches.
			local u = math.min(o0, o1) + half + 1 -- bord intérieur, sous la bordure
			local w = math.abs(o1 - o0)
			local zc = -(i + 0.5) * strip
			makePart({ Name = "GroundNear", Size = Vector3.new(24, 20, strip), CFrame = CFrame.new(side * (u + 12), -10.2, zc), Color = c.GroundNear, Studs = true }, model)
			makePart({ Name = "GroundFar", Size = Vector3.new(60, 20, strip), CFrame = CFrame.new(side * (u + 54), -10.25, zc), Color = c.GroundFar, Studs = true }, model)
			if w > 0 then
				bevel(u + 24, w, side, zc, if o1 > o0 then -1 else 1, c.GroundNear, floorTexture, floorTint, 24, model)
				bevel(u + 84, w, side, zc, if o1 > o0 then -1 else 1, c.GroundFar, floorTexture, floorTint, 30, model)
			end
		end
		-- Ravin : fond de sable 7 studs plus bas, sous les bords des pistes (aucun vide visible).
		local om = (o0 + o1) / 2
		if om > Fork.Clearance then
			local z = -(i + 0.5) * strip
			local w = 2 * (om - Fork.Clearance) + 10
			makePart({ Name = "RavineFloor", Size = Vector3.new(w, 2, strip + 0.4), CFrame = CFrame.new(0, -8, z), Color = c.GroundFar, Studs = true }, model)
			if rng:NextNumber() < 0.7 and om - Fork.Clearance > 4 then
				local x = rng:NextNumber(-1, 1) * (om - Fork.Clearance - 3)
				local s = rng:NextNumber(1.5, 3)
				makeDecor({ Name = "RavineRock", Size = Vector3.new(s * 1.6, s, s * 1.3), CFrame = CFrame.new(x, -7 + s / 2, z + rng:NextNumber(-8, 8)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = c.Cliff }, model)
			end
		end
	end
	-- Nez de rocher : il s'élargit avec le ravin (côté séparation, il fait face au joueur).
	for _, nose in { { zone.NoseIn, -1 }, { zone.NoseOut, 1 } } do
		local d, dir = nose[1], nose[2]
		if d >= segStart and d < segStart + L then
			local z0 = -(d - segStart)
			for k, w in { 2.6, 4.4, 6.2 } do
				makePart({ Name = "Nose", Size = Vector3.new(w, 7 - k, 4), CFrame = CFrame.new(0, (7 - k) / 2, z0 + dir * (k - 0.5) * 4), Color = c.Cliff }, model)
			end
		end
	end
	-- Portique d'annonce 40 studs avant la séparation.
	local signDist = zone.Start - 40
	if signDist >= segStart and signDist < segStart + L then
		sign(zone, -(signDist - segStart), { { "◀ SÛR" }, { "RISQUÉ ▶" } }, model)
	end
	if floorTexture then
		Common.paintFloor(model, floorTexture, floorTint) -- avant l'habillage : seulement le sol du socle
	end
	if decorate then
		decorate(model, zone, index)
	end
	model.WorldPivot = CFrame.new(0, 0, -L / 2)
	return model
end

-- Écarte le décor d'un segment (construit à plat, repère du segment) vers l'extérieur de la piste
-- de son côté, du même écart que les pistes : le décor reste au bord de chaque piste.
-- Un repère « OverTrack » (au-dessus des voies) serait coupé en deux : il est retiré (IMP-117).
function Fork.shiftDecor(model: Model, zone: Zone, index: number)
	local segStart = index * RunConfig.segmentLength()
	for _, d in model:GetChildren() do
		if d:GetAttribute("OverTrack") then
			d:Destroy()
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local p = d.Position
			local o = Fork.offsetAt(zone, segStart - p.Z)
			if o > 0 and p.X ~= 0 then
				d.CFrame += Vector3.new(math.sign(p.X) * o, 0, 0)
			end
		end
	end
end

return Fork
