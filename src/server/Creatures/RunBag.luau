--!strict
-- Sac magique d'une course (IMP-050), côté serveur. Seul endroit qui modifie le contenu du sac : l'attribut
-- RunBag publié ici sert à la pile affichée par tous les clients, qui correspond donc toujours au vrai contenu.
-- Les créatures du sac sont en jeu, scellées dans des blocs (IMP-183) : à ouvrir au hub si le butin est sécurisé, perdues sinon.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureConfig = require(ReplicatedStorage.Shared.Creatures.CreatureConfig)
local CreatureStore = require(script.Parent.CreatureStore)
local Sanctuary = require(script.Parent.Sanctuary)
local TutorialService = require(script.Parent.Parent.Tutorial.TutorialService)

local RunBag = {}

local rng = Random.new()
local bags: { [Player]: { CreatureConfig.Carried } } = {}

local function publish(player: Player)
	local bag = bags[player] or {}
	player:SetAttribute("RunBag", CreatureConfig.encodeBag(bag))
	local held = false
	for _, c in bag do
		held = held or c.Gift == true
	end
	TutorialService.held(player, held)
end

function RunBag.reset(player: Player)
	bags[player] = {}
	Sanctuary.carry(player, {}) -- créatures encore portées au hub : les blocs vont sur le terrain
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
		local ids = CreatureStore.addBlocks(player, bag) -- même ordre que le sac
		for i, c in bag do
			if c.Gift and ids[i] then
				TutorialService.secured(player, ids[i])
			end
		end
		Sanctuary.carry(player, ids) -- déjà à l'abri, portées jusqu'au terrain
	end
	publish(player)
	return bag
end

return RunBag
