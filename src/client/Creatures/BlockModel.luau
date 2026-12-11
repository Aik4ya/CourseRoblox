--!strict
-- Bloc scellé (IMP-183) : cube de la matière de sa zone, fissuré à la couleur de la rareté de la créature enfermée.
-- Purement visuel, pièces ancrées, pivot au sol, au centre. Volontairement simple : c'est ici que se refait son apparence
-- (garder un cube de `height` studs de côté : la pile du sac et le parcours comptent dessus).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local PartUtil = require(ReplicatedStorage.Shared.PartUtil)

local BlockModel = {}

local rgb = Color3.fromRGB
-- Par zone : écorce, grès, lave, cendre, pierre, mousse, neige, glace, ruine, jungle.
local ZONES = { rgb(122, 82, 48), rgb(226, 190, 120), rgb(72, 46, 44), rgb(92, 86, 86), rgb(150, 132, 112), rgb(64, 116, 84), rgb(226, 238, 250), rgb(120, 190, 240), rgb(190, 160, 116), rgb(84, 124, 62) }
-- Fissures d'une face de 1 sur 1 : x, y, largeur, hauteur. Plus la rareté est haute, plus il y en a.
local CRACKS = { { 0.05, 0.1, 0.08, 0.5 }, { -0.1, -0.12, 0.34, 0.08 }, { 0.2, 0.3, 0.3, 0.08 }, { -0.25, -0.28, 0.08, 0.32 }, { -0.22, 0.25, 0.08, 0.36 }, { 0.28, -0.2, 0.28, 0.08 } }
local FACES = { CFrame.identity, CFrame.Angles(0, math.pi, 0), CFrame.Angles(math.pi / 2, 0, 0) } -- avant, arrière, dessus

local SIZE = 3.4 -- studs de côté en taille Normale
local GRAND: { [string]: number } = { Epic = 1.3, Legendary = 1.6 }

function BlockModel.heightOf(species: string, size: number): number
	return SIZE * CreatureConfig.Sizes[size].Scale * (GRAND[CreatureConfig.Species[species].Rarity] or 1)
end

function BlockModel.color(species: string): Color3
	return ZONES[(CreatureConfig.Species[species].Zone - 1) % #ZONES + 1]
end

function BlockModel.new(species: string, height: number): Model
	local rarity = CreatureConfig.Species[species].Rarity
	local base = BlockModel.color(species)
	local model = Instance.new("Model")
	model.Name = "SealedBlock"
	model.WorldPivot = CFrame.identity
	local center = CFrame.new(0, height / 2, 0)
	local function put(size: Vector3, cframe: CFrame, color: Color3, neon: boolean?)
		PartUtil.makeDecor({ Name = if neon then "Crack" else "Block", Size = size * height, CFrame = cframe, Color = color, Material = if neon then Enum.Material.Neon else nil }, model)
	end
	put(Vector3.new(0.94, 0.94, 0.94), center, base)
	for _, y in { -0.43, 0.43 } do
		put(Vector3.new(1, 0.14, 1), center * CFrame.new(0, y * height, 0), base:Lerp(Color3.new(), 0.25))
	end
	local color = CreatureConfig.Rarities[rarity].Color
	for _, face in FACES do
		for i = 1, (table.find(CreatureConfig.RarityOrder, rarity) or 1) + 1 do
			local c = CRACKS[i]
			local out = if face == FACES[3] then 0.5 else 0.48 -- le dessus est la plaque, plus large
			put(Vector3.new(c[3], c[4], 0.04), center * face * CFrame.new(c[1] * height, c[2] * height, -out * height), color, true)
		end
	end
	return model
end

-- Éclats projetés à `at`.
function BlockModel.burst(species: string, at: Vector3, count: number, parent: Instance)
	local rng = Random.new()
	for _ = 1, count do
		local p = PartUtil.makeDecor({ Name = "Shard", Size = Vector3.one * rng:NextNumber(0.4, 1), CFrame = CFrame.new(at), Color = BlockModel.color(species) }, parent)
		p.Anchored = false
		p.AssemblyLinearVelocity = Vector3.new(rng:NextNumber(-22, 22), rng:NextNumber(18, 42), rng:NextNumber(-22, 22))
		p.AssemblyAngularVelocity = rng:NextUnitVector() * 12
		task.delay(0.9, p.Destroy, p)
	end
end

return BlockModel
