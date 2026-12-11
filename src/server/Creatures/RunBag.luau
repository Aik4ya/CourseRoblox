--!strict
-- Sac magique d'une course (IMP-050), côté serveur. Seul endroit qui modifie le contenu du sac : l'attribut
-- RunBag publié ici sert à la pile affichée par tous les clients, qui correspond donc toujours au vrai contenu.
-- Les créatures du sac sont en jeu : ajoutées à la collection si le butin est sécurisé, perdues sinon.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local Bestiary = require(script.Parent.Bestiary)
local CreatureStore = require(script.Parent.CreatureStore)
local Sanctuary = require(script.Parent.Sanctuary)

local RunBag = {}

local rng = Random.new()
local bags: { [Player]: { CreatureConfig.Carried } } = {}

local function publish(player: Player)
	player:SetAttribute("RunBag", CreatureConfig.encodeBag(bags[player] or {}))
end

function RunBag.reset(player: Player)
	bags[player] = {}
	Sanctuary.carry(player, {}) -- créatures encore portées au hub : elles restent dans la collection
	publish(player)
end

-- Ajoute la créature s'il reste assez de place pour sa taille.
function RunBag.tryAdd(player: Player, creature: CreatureConfig.Carried): boolean
	local size = creature.Size
	local bag = bags[player]
	if not bag or CreatureConfig.usedSlots(bag) + CreatureConfig.slots(size) > CreatureStore.bagCapacity(player) then
		return false
	end
	table.insert(bag, creature)
	publish(player)
	return true
end

-- Récompense de voie céleste (IMP-180) : elle entre toujours. Les créatures qui rapportent le moins lui laissent la place,
-- juste assez.
function RunBag.forceAdd(player: Player, creature: CreatureConfig.Carried)
	local bag = bags[player]
	if not bag then
		return
	end
	local room = CreatureStore.bagCapacity(player) - CreatureConfig.slots(creature.Size)
	while #bag > 0 and CreatureConfig.usedSlots(bag) > room do
		local worst, least = 1, math.huge
		for i, c in bag do
			local income = CreatureConfig.income(c.Species, c.Size, c.Variant)
			if income < least then
				worst, least = i, income
			end
		end
		table.remove(bag, worst)
	end
	table.insert(bag, creature)
	publish(player)
end

-- Collision : perd `count` créatures tirées au hasard, à chances égales (IMP-106 : impossible de choisir laquelle).
function RunBag.lose(player: Player, count: number)
	local bag = bags[player]
	if not bag or #bag == 0 then
		return
	end
	for _ = 1, math.min(count, #bag) do
		table.remove(bag, rng:NextInteger(1, #bag))
	end
	publish(player)
end

-- Fin de course : vide le sac (une seule fois) et renvoie son contenu.
function RunBag.finish(player: Player, kept: boolean): { CreatureConfig.Carried }
	local bag = bags[player] or {}
	bags[player] = nil
	if kept and #bag > 0 then
		Sanctuary.carry(player, CreatureStore.add(player, bag)) -- déjà à l'abri, portées jusqu'à l'enclos
		Bestiary.discover(player, bag) -- premières sécurisées : découvertes (IMP-153)
	end
	publish(player)
	return bag
end

return RunBag
