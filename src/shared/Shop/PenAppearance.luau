--!strict
-- Apparence de l'enclos selon son niveau (IMP-061) : un grand changement tous les 5 niveaux.
-- Niveaux 1 à 5 : bois (aspect d'origine) ; 6 à 10 : pierre ; 11 à 15 : or ; 16 à 20 : cristal.
-- La clôture, l'arche et le damier sont recolorés, et des ornements sans collision s'ajoutent sur les poteaux
-- d'angle et l'arche. La couleur du terrain (bordure, chapeaux, panneau du nom) reste la même.
-- Un enclos personnalisé (IMP-210, thèmes dans Shared/Shop/PenThemes) remplace ces aspects par le sien.
-- Appliqué par le serveur sur les terrains ; l'aperçu de la boutique (client) s'en sert sur sa copie (IMP-212).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.MapConfig)
local PenThemes = require(ReplicatedStorage.Shared.Shop.PenThemes)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)
local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)

local PenAppearance = {}

local LEVELS_PER_TIER = 5
local LAST_TIER = 4
local GRAND_X, GRAND_OUT = 24, 8 -- grandes pièces d'un thème : de chaque côté de l'entrée, devant la clôture
local STAR_COUNT = 28
local DECOR = "TierDecor"
local ACCENT = Color3.fromRGB(255, 0, 255) -- remplacé par la couleur du terrain (VoxelModel)

type Tier = {
	Colors: { [string]: string }, -- couleur d'origine → couleur du palier
	Neon: { [string]: boolean }?, -- couleurs d'origine qui deviennent lumineuses
	Corner: VoxelModel.VoxelData, -- posé sur chaque poteau d'angle
	Gate: VoxelModel.VoxelData, -- posé au milieu de l'arche
	GateFloat: number?, -- l'ornement de l'arche tourne et flotte, à cette hauteur au-dessus de la poutre
	Side: VoxelModel.VoxelData?, -- au sol, à l'extérieur des trois côtés fermés
	Floor: string?, -- couleur du sol (thèmes)
	Stars: { string }?,
	Float: VoxelModel.VoxelData?, -- flotte au-dessus des poteaux d'angle, à la hauteur FloatY
	FloatY: number?,
	Grand: VoxelModel.VoxelData?,
}

-- Couleurs d'origine : VoxelProps FencePost, CornerPost, PlotGate et MapConfig.Plot.
local WOOD, DARK_WOOD, RAIL = "b87a42", "7a4a28", "d29a5c"
local STONE_DARK, STONE, STONE_LIGHT = "b8a37c", "dccba4", "f2e6c8"
local GOLD, GOLD_LIGHT, LAMP = "f5bf2e", "ffd966", "ffcf6a"
local CHECKER = MapConfig.Plot.CheckerColor:ToHex()

local function hex(...: string): { Color3 }
	local out = {}
	for _, h in { ... } do
		table.insert(out, Color3.fromHex(h))
	end
	return out
end

local function data(name: string, palette: { Color3 }, glow: { number }, boxes: { number }): VoxelModel.VoxelData
	return { Name = name, Size = Vector3.zero, Palette = palette, Glow = glow, Boxes = boxes }
end

local crystalColors = hex("1fa2d6", "8a46e6", "7fdcf5", "5a35b0")

local TIERS: { [number]: Tier } = {
	[2] = { -- pierre : braseros et blason
		Colors = {
			[WOOD] = "8c929c", [DARK_WOOD] = "5e646e", [RAIL] = "a3a9b3",
			[STONE_DARK] = "6e747e", [STONE] = "9aa0aa", [STONE_LIGHT] = "c3c8d0",
			[GOLD] = "d8dce2", [GOLD_LIGHT] = "f0f2f5", [CHECKER] = "b4bac2",
		},
		Corner = data("Brazier", hex("5e646e", "ff8a2a", "ffe066"), { 2, 3 }, {
			-1, 10, -1, 2, 1, 2, 1,
			-2, 11, -2, 4, 1, 4, 1,
			-1, 12, -1, 2, 2, 2, 2,
			-0.5, 14, -0.5, 1, 1, 1, 3,
		}),
		Gate = data("Shield", { Color3.fromHex("c3c8d0"), ACCENT }, {}, {
			-3, 1, -1, 6, 3, 2, 1,
			-2, 0, -1, 4, 1, 2, 1,
			-2, 1.5, -1.4, 4, 2, 0.5, 2,
		}),
	},
	[3] = { -- or et marbre : obélisques à étendard et couronne
		Colors = {
			[WOOD] = "ffbf24", [DARK_WOOD] = "c98512", [RAIL] = "ffd24a",
			[STONE_DARK] = "e0a52a", [STONE] = "fff3d6", [STONE_LIGHT] = "ffffff",
			[GOLD] = "ffc21f", [GOLD_LIGHT] = "ffe680", [CHECKER] = "ffe58a",
		},
		Neon = { [GOLD_LIGHT] = true },
		Corner = data("Obelisk", { Color3.fromHex("ffc21f"), Color3.fromHex("ffffff"), Color3.fromHex("fff0a0"), ACCENT }, { 3 }, {
			-2, 10, -2, 4, 1, 4, 2,
			-1, 11, -1, 2, 6, 2, 1,
			-1.5, 12, -1.5, 3, 3, 3, 4,
			-1.5, 17, -1.5, 3, 1, 3, 2,
			-1, 18, -1, 2, 2, 2, 3,
		}),
		Gate = data("Crown", { Color3.fromHex("ffc21f"), Color3.fromHex("fff0a0"), ACCENT }, { 2 }, {
			-4, 0, -1, 8, 2, 2, 1,
			-4, 2, -1, 1, 2, 2, 1,
			-2, 2, -1, 1, 1, 2, 1,
			-0.5, 2, -1, 1, 3, 2, 1,
			1, 2, -1, 1, 1, 2, 1,
			3, 2, -1, 1, 2, 2, 1,
			-4, 4, -0.5, 1, 1, 1, 2,
			-0.5, 5, -0.5, 1, 1, 1, 2,
			3, 4, -0.5, 1, 1, 1, 2,
			-0.5, 0.5, -1.4, 1, 1, 0.5, 3,
			-3, 0.5, -1.4, 1, 1, 0.5, 3,
			2, 0.5, -1.4, 1, 1, 0.5, 3,
		}),
	},
	[4] = { -- cristal : grappes lumineuses et cristal flottant
		Colors = {
			[WOOD] = "8a5be0", [DARK_WOOD] = "5a35b0", [RAIL] = "8fe4fa",
			[STONE_DARK] = "4b3a8c", [STONE] = "7c6ad6", [STONE_LIGHT] = "b9a8ff",
			[GOLD] = "1fa2d6", [GOLD_LIGHT] = "7fdcf5", [LAMP] = "3fb8e0", [CHECKER] = "a9c8ff",
		},
		Neon = { [GOLD] = true, [GOLD_LIGHT] = true },
		Corner = data("CrystalCluster", crystalColors, { 1, 2, 3 }, {
			-3, 10, -3, 6, 1, 6, 4,
			-1, 11, -1, 2, 9, 2, 1,
			-0.5, 20, -0.5, 1, 2, 1, 3,
			-3, 11, -1, 2, 5, 2, 2,
			1, 11, 0, 2, 6, 2, 2,
			0, 11, -3, 2, 3, 2, 1,
			-1, 11, 1, 2, 4, 2, 1,
		}),
		Gate = data("FloatingCrystal", crystalColors, { 1, 2, 3 }, {
			-0.5, 0, -0.5, 1, 1, 1, 2,
			-1, 1, -1, 2, 1, 2, 2,
			-1.5, 2, -1.5, 3, 3, 3, 1,
			-1, 5, -1, 2, 1, 2, 2,
			-0.5, 6, -0.5, 1, 1, 1, 3,
		}),
		GateFloat = 2,
		Side = data("CrystalPatch", crystalColors, { 1, 2, 3 }, {
			-3, 0, -2, 6, 1, 4, 4,
			-1, 1, -1, 2, 5, 2, 1,
			-0.5, 6, -0.5, 1, 1, 1, 3,
			-3, 1, -1, 2, 3, 2, 2,
			1, 1, 0, 2, 2, 2, 2,
		}),
	},
}

-- Aspect d'un thème à un palier : mêmes couleurs, ornements de plus en plus nombreux.
local function themed(id: string, index: number): Tier
	local theme = PenThemes[id]
	return {
		Colors = theme.Colors, Neon = theme.Neon, Corner = theme.Corner, Gate = theme.Gate, GateFloat = theme.GateFloat,
		Floor = theme.Floor, Stars = theme.Stars, FloatY = theme.FloatY,
		Side = if index >= 2 then theme.Side else nil,
		Float = if index >= 3 then theme.Float else nil,
		Grand = if index >= 4 then theme.Grand else nil,
	}
end

-- Couleur et matière d'origine, notées avant le premier changement.
local originals: { [BasePart]: { Color: Color3, Material: Enum.Material } } = {}

local function recolor(root: Instance?, tier: Tier?)
	for _, part in if root then root:GetDescendants() else {} do
		if not part:IsA("BasePart") or part.Name == "Board" then -- panneau du nom : couleur du terrain
			continue
		end
		local original = originals[part]
		if not original then
			original = { Color = part.Color, Material = part.Material }
			originals[part] = original
		end
		local key = original.Color:ToHex()
		local color = tier and tier.Colors[key]
		part.Color = if color then Color3.fromHex(color) else original.Color
		part.Material = if tier and tier.Neon and tier.Neon[key] then Enum.Material.Neon else original.Material
	end
end

-- Ornement qui tourne et flotte (animé chez chaque client par HubAmbience).
local function spin(model: Model)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("SpinSpeed", MapConfig.Plot.GateSpinSpeed)
	model:SetAttribute("BobHeight", MapConfig.Plot.GateBobHeight)
	CollectionService:AddTag(model, MapConfig.HubAmbience.Tag)
end

-- Petits carreaux lumineux semés sur le sol, toujours aux mêmes places.
local function sow(colors: { string }, floor: BasePart, decor: Instance)
	local rng = Random.new(7)
	local half = floor.Size.X / 2 - 3
	for i = 1, STAR_COUNT do
		local size = rng:NextNumber(0.5, 1.3)
		PartUtil.makeDecor({
			Name = "Star",
			Size = Vector3.new(size, 0.1, size),
			CFrame = floor.CFrame * CFrame.new(rng:NextNumber(-half, half), floor.Size.Y / 2 + 0.12, rng:NextNumber(-half, half)) * CFrame.Angles(0, math.pi / 4, 0),
			Color = Color3.fromHex(colors[i % #colors + 1]),
			Material = Enum.Material.Neon,
		}, decor)
	end
end

local function decorate(plot: Model, floor: BasePart, tier: Tier)
	local cfg = MapConfig.Plot
	local options = { CanCollide = false, Accent = cfg.Colors[plot:GetAttribute("PlotIndex") :: number] }
	local origin = floor.CFrame * CFrame.new(0, -floor.Size.Y / 2, 0) -- sol du terrain, -Z vers le centre de l'île
	local decor = Instance.new("Folder")
	decor.Name = DECOR
	local corner = cfg.Size / 2 - cfg.BorderWidth / 2
	for _, x in { -corner, corner } do
		for _, z in { -corner, corner } do
			VoxelModel.build(tier.Corner, cfg.CornerPostScale, origin * CFrame.new(x, 0, z), decor, options)
			if tier.Float then
				spin(VoxelModel.build(tier.Float, 1, origin * CFrame.new(x, tier.FloatY or 0, z), decor, options))
			end
		end
	end
	local beamTop = 14 * cfg.GateScale
	local gateFrame = origin * CFrame.new(0, beamTop + (tier.GateFloat or 0), -cfg.Size / 2 - cfg.SignArchDistance)
	local gate = VoxelModel.build(tier.Gate, cfg.GateScale, gateFrame, decor, options)
	if tier.GateFloat then
		spin(gate)
	end
	if tier.Side then
		local out = cfg.Size / 2 + 3
		for _, along in { -20, 0, 20 } do
			for _, at in { CFrame.new(-out, 0, along), CFrame.new(out, 0, along), CFrame.new(along, 0, out) } do
				VoxelModel.build(tier.Side, 1, origin * at, decor, options)
			end
		end
	end
	if tier.Grand then
		for _, x in { -GRAND_X, GRAND_X } do
			VoxelModel.build(tier.Grand, 1, origin * CFrame.new(x, 0, -cfg.Size / 2 - GRAND_OUT), decor, options)
		end
	end
	if tier.Stars then
		sow(tier.Stars, floor, decor)
	end
	decor.Parent = plot
end

function PenAppearance.tierOf(level: number): number
	return math.clamp((level - 1) // LEVELS_PER_TIER + 1, 1, LAST_TIER)
end

-- `theme` : enclos personnalisé équipé (identifiant de PenThemes) ; sans thème, l'aspect suit le niveau.
-- Sans effet si le terrain a déjà cet aspect.
function PenAppearance.set(plot: Model, level: number, theme: string?)
	local index = PenAppearance.tierOf(level)
	local id = if theme and PenThemes[theme] then theme else ""
	local look = `{id}{index}`
	local floor = plot:FindFirstChild("Floor")
	if (plot:GetAttribute("PenLook") or "1") == look or not floor or not floor:IsA("BasePart") then
		return
	end
	plot:SetAttribute("PenLook", look)
	local old = plot:FindFirstChild(DECOR)
	if old then
		old:Destroy()
	end
	local tier = if id ~= "" then themed(id, index) else TIERS[index]
	for _, name in { "Fence", "Sign", "Checker" } do
		recolor(plot:FindFirstChild(name), tier)
	end
	floor.Color = if tier and tier.Floor then Color3.fromHex(tier.Floor) else MapConfig.Plot.FloorColor
	if tier then
		decorate(plot, floor, tier)
	end
end

return PenAppearance
