--!strict
-- Paysage de chaque zone dans la liste du Bestiaire (IMP-155) : ciel, sol et quelques éléments du décor de la zone (les
-- mêmes modèles voxel que la course), vus de côté dans une vignette. Zone pas encore atteinte : seulement sa silhouette.
-- Chaque paysage est construit une fois, puis copié à chaque affichage.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VoxelModel = require(ReplicatedStorage.Shared.VoxelModel)

local BestiaryScenes = {}

local hex = Color3.fromHex
local HEIGHT = 21 -- studs visibles en hauteur
local TALL = 17 -- hauteur maximale d'un élément (il est réduit au besoin)
local FOV = 20
local DEPTH = 40 -- profondeur du sol

-- U : place de gauche (0) à droite (1) ; Z : recul (0 = devant) ; S : échelle. Le texte occupe la gauche de la ligne :
-- les grands éléments vont à droite, seuls de petits éléments passent dessous.
type Item = { Module: string, Prop: string, U: number, Z: number?, S: number? }
type Scene = { Sky: { Color3 }, Ground: Color3, Items: { Item } }

local SCENES: { [number]: Scene } = {
	{ -- Forêt verdoyante
		Sky = { hex("9BE8FF"), hex("43B2F0"), hex("1F7FC0") }, Ground = hex("5DBB46"),
		Items = {
			{ Module = "ForestProps", Prop = "Flowers", U = 0.08 }, { Module = "ForestProps", Prop = "Bush", U = 0.3 },
			{ Module = "ForestProps", Prop = "Mushrooms", U = 0.48 }, { Module = "ForestProps", Prop = "TreeRoundA", U = 0.62, Z = 8 },
			{ Module = "ForestProps", Prop = "TreeMagicPink", U = 0.74 }, { Module = "ForestProps", Prop = "Stump", U = 0.82 },
			{ Module = "ForestProps", Prop = "PortalTree", U = 0.92, Z = 3, S = 0.8 },
		},
	},
	{ -- Désert
		Sky = { hex("FFE7A6"), hex("FFAE52"), hex("C9751E") }, Ground = hex("E9C27A"),
		Items = {
			{ Module = "DesertProps", Prop = "DesertRock", U = 0.1 }, { Module = "DesertProps", Prop = "Pots", U = 0.36 },
			{ Module = "DesertProps", Prop = "SaguaroA", U = 0.6 }, { Module = "DesertProps", Prop = "Obelisk", U = 0.7, Z = 4, S = 0.7 },
			{ Module = "DesertProps", Prop = "Barrel", U = 0.78 }, { Module = "DesertProps", Prop = "FormationMesa", U = 0.88, Z = 6 },
			{ Module = "DesertProps", Prop = "Palm", U = 0.97 },
		},
	},
	{ -- Terres volcaniques
		Sky = { hex("FF9C5C"), hex("A8322A"), hex("6A1A14") }, Ground = hex("3B2C2C"),
		Items = {
			{ Module = "VolcanoProps", Prop = "FireFlower", U = 0.12 }, { Module = "VolcanoProps", Prop = "EmberBush", U = 0.4 },
			{ Module = "VolcanoProps", Prop = "CharredTree", U = 0.58 }, { Module = "VolcanoProps", Prop = "LavaPool", U = 0.66 },
			{ Module = "VolcanoProps", Prop = "MiniVolcano1", U = 0.8, Z = 3, S = 0.6 }, { Module = "VolcanoProps", Prop = "ObsidianSpire", U = 0.9 },
			{ Module = "VolcanoProps", Prop = "BasaltPillar", U = 0.98, S = 0.8 },
		},
	},
	{ -- Désert de cendres
		Sky = { hex("D6C6D2"), hex("7A6478"), hex("4A3A4A") }, Ground = hex("8C8592"),
		Items = {
			{ Module = "AshProps", Prop = "AshLily", U = 0.1 }, { Module = "AshProps", Prop = "BurntStump", U = 0.38 },
			{ Module = "AshProps", Prop = "DeadTree1", U = 0.58 }, { Module = "AshProps", Prop = "GiantBones", U = 0.68 },
			{ Module = "AshProps", Prop = "AshTower1", U = 0.82, Z = 5, S = 0.6 }, { Module = "AshProps", Prop = "Ruin", U = 0.95 },
		},
	},
	{ -- Hautes terres rocheuses
		Sky = { hex("B4E4FF"), hex("5CA8E2"), hex("2F72AE") }, Ground = hex("A08D6A"),
		Items = {
			{ Module = "HighlandsProps", Prop = "Shrub1", U = 0.12 }, { Module = "HighlandsProps", Prop = "Scree1", U = 0.4 },
			{ Module = "HighlandsProps", Prop = "Cairn1", U = 0.58 }, { Module = "HighlandsProps", Prop = "Hoodoo1", U = 0.68 },
			{ Module = "HighlandsProps", Prop = "WindShrine1", U = 0.82, Z = 5, S = 0.6 }, { Module = "HighlandsProps", Prop = "Mesa1", U = 0.96, Z = 3, S = 0.8 },
		},
	},
	{ -- Forêt montagneuse
		Sky = { hex("A6F0E6"), hex("3EAAA2"), hex("1F726C") }, Ground = hex("4F8C4A"),
		Items = {
			{ Module = "MountainForestProps", Prop = "MfPlant1", U = 0.12 }, { Module = "MountainForestProps", Prop = "MfBush1", U = 0.4 },
			{ Module = "MountainForestProps", Prop = "MfTree1", U = 0.6, S = 0.8 }, { Module = "MountainForestProps", Prop = "MfRock1", U = 0.7 },
			{ Module = "MountainForestProps", Prop = "MfWaterfall1", U = 0.82, Z = 5, S = 0.65 }, { Module = "MountainForestProps", Prop = "MfSpire1", U = 0.96, S = 0.8 },
		},
	},
	{ -- Montagnes enneigées
		Sky = { hex("EAF7FF"), hex("9CCBEB"), hex("5E93BE") }, Ground = hex("F2F8FF"),
		Items = {
			{ Module = "SnowMountainsProps", Prop = "SnPlant1", U = 0.12 }, { Module = "SnowMountainsProps", Prop = "SnBush1", U = 0.4 },
			{ Module = "SnowMountainsProps", Prop = "SnPine1", U = 0.58, S = 0.75 }, { Module = "SnowMountainsProps", Prop = "SnRock1", U = 0.67 },
			{ Module = "SnowMountainsProps", Prop = "SnIcefall1", U = 0.8, Z = 5, S = 0.6 }, { Module = "SnowMountainsProps", Prop = "SnPine1", U = 0.92, Z = 3, S = 0.85 },
			{ Module = "SnowMountainsProps", Prop = "SnGlacier1", U = 0.99 },
		},
	},
	{ -- Royaume de glace
		Sky = { hex("D2EAFF"), hex("6E9EE0"), hex("3A62A8") }, Ground = hex("3F70C0"),
		Items = {
			{ Module = "IceKingdomProps", Prop = "IkLamp1", U = 0.14, S = 0.8 }, { Module = "IceKingdomProps", Prop = "IkLife1", U = 0.42, S = 0.8 },
			{ Module = "IceKingdomProps", Prop = "IkHouse1", U = 0.6, S = 0.8 }, { Module = "IceKingdomProps", Prop = "IkTurret1", U = 0.72, S = 0.7 },
			{ Module = "IceKingdomProps", Prop = "IkPalace1", U = 0.88, Z = 5, S = 0.45 },
		},
	},
	{ -- Ruines dégelées
		Sky = { hex("C6EBDD"), hex("7CB89E"), hex("4A8068") }, Ground = hex("8A9B6A"),
		Items = {
			{ Module = "ThawedRuinsProps", Prop = "RuGrass1", U = 0.12 }, { Module = "ThawedRuinsProps", Prop = "RuBit1", U = 0.4 },
			{ Module = "ThawedRuinsProps", Prop = "RuHouse1", U = 0.6 }, { Module = "ThawedRuinsProps", Prop = "RuTower1", U = 0.72, S = 0.75 },
			{ Module = "ThawedRuinsProps", Prop = "RuTemple1", U = 0.9, Z = 5, S = 0.5 },
		},
	},
	{ -- Jungle antique
		Sky = { hex("A8F0A0"), hex("2E9A58"), hex("1A6236") }, Ground = hex("3E7A30"),
		Items = {
			{ Module = "AncientJungleProps", Prop = "AjBush1", U = 0.12 }, { Module = "AncientJungleProps", Prop = "AjPlant1", U = 0.4 },
			{ Module = "AncientJungleProps", Prop = "AjTree1", U = 0.6, S = 0.8 }, { Module = "AncientJungleProps", Prop = "AjRuin1", U = 0.7 },
			{ Module = "AncientJungleProps", Prop = "AjTemple1", U = 0.88, Z = 5, S = 0.5 },
		},
	},
}
-- Zones sans décor : un ciel neutre, sans paysage.
local EMPTY_SKY = { hex("8C93AA"), hex("5A6078"), hex("3A3F55") }
local LOCKED_SKY = { hex("4A5068"), hex("2A2E40"), hex("1A1D2A") } -- zone pas encore atteinte : la silhouette se découpe dessus

local templates: { [number]: Model } = {}

-- Couleurs du fond de la ligne (haut, bas, lèvre).
function BestiaryScenes.sky(zone: number, locked: boolean): { Color3 }
	if locked then
		return LOCKED_SKY
	end
	local scene = SCENES[zone]
	return if scene then scene.Sky else EMPTY_SKY
end

local function build(zone: number, aspect: number): Model?
	local scene = SCENES[zone]
	if not scene then
		return nil
	end
	local width = HEIGHT * aspect
	local model = Instance.new("Model")
	model.Name = "Scene" .. zone
	local ground = Instance.new("Part")
	ground.Anchored, ground.CanCollide, ground.CanQuery, ground.CanTouch = true, false, false, false
	ground.Size = Vector3.new(width + 20, 4, DEPTH)
	ground.CFrame = CFrame.new(0, -2, DEPTH / 2 - 6)
	ground.Color = scene.Ground
	ground.Material = Enum.Material.SmoothPlastic
	ground.Parent = model
	local biomes = ReplicatedStorage.Shared.Run.Biomes
	for _, item in scene.Items do
		local source = biomes:FindFirstChild(item.Module)
		local props = if source and source:IsA("ModuleScript") then (require(source) :: any) else nil
		local data = props and props[item.Prop]
		if not data then
			warn(`[BestiaryScenes] décor absent : {item.Module}.{item.Prop}`)
			continue
		end
		-- L'écran va de +X (gauche) à -X (droite) : la caméra regarde vers +Z, l'avant des décors (-Z) face à elle.
		local x = (0.5 - item.U) * width
		local scale = math.min(item.S or 1, TALL / data.Size.Y)
		VoxelModel.build(data, scale, CFrame.new(x, 0, item.Z or 0), model, { CanCollide = false })
	end
	return model
end

-- Paysage de la zone dans une vignette (nil si la zone n'a pas encore de décor). `silhouette` : tout noir.
function BestiaryScenes.view(parent: Instance, zone: number, x: number, y: number, w: number, h: number, z: number, silhouette: boolean): ViewportFrame?
	local aspect = w / h
	local template = templates[zone]
	if not template then
		local built = build(zone, aspect)
		if not built then
			return nil
		end
		template = built
		templates[zone] = built
	end
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Scene"
	vp.BackgroundTransparency = 1
	vp.Position, vp.Size, vp.ZIndex = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), z
	vp.Ambient, vp.LightColor, vp.LightDirection = Color3.fromRGB(190, 190, 190), Color3.new(1, 1, 1), Vector3.new(-1, -1, 1)
	vp.ImageColor3 = if silhouette then Color3.new(0, 0, 0) else Color3.new(1, 1, 1)
	template:Clone().Parent = vp
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	local dist = (HEIGHT / 2) / math.tan(math.rad(FOV / 2))
	camera.CFrame = CFrame.lookAt(Vector3.new(0, HEIGHT / 2 - 2, -dist), Vector3.new(0, HEIGHT / 2 - 2, 0))
	camera.Parent = vp
	vp.CurrentCamera = camera
	vp.Parent = parent
	return vp
end

return BestiaryScenes
