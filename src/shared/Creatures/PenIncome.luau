--!strict
-- Réserve de pièces du sanctuaire (IMP-051). Calcul pur, sans boucle ni horloge : l'appelant donne l'heure du
-- serveur (os.time). settle doit être appelé avant tout changement de l'enclos et avant toute récupération.
--
-- Reserve : pièces accumulées (fraction comprise). Accrued : secondes déjà payées depuis la dernière
-- récupération, 24 h au plus. Since : heure du dernier calcul. Un enclos vide ne consomme pas les 24 h.

local CreatureConfig = require(script.Parent.CreatureConfig)

local PenIncome = {}

PenIncome.MaxSeconds = 24 * 3600

-- V : variante (nil = Normal), O : « 1 sur N » à la capture (nil : chances de base), IMP-169.
export type Owned = { S: string, Z: number, P: boolean?, V: string?, O: number?, K: boolean? } -- K : bloc d'une voie céleste
export type Pen = { Owned: { [string]: Owned }, Reserve: number, Accrued: number, Since: number }
-- Avantages achetés (IMP-178, Shop/Perks) : Mult s'applique tout le temps (VIP), BoostUntil double encore les secondes
-- avant cette heure (boost de revenus), MaxSeconds remplace les 24 h (Réserve 48 h).
export type Boost = { Mult: number, BoostUntil: number, MaxSeconds: number }

-- Pièces par minute des créatures placées, et leur nombre.
function PenIncome.rate(owned: { [string]: Owned }): (number, number)
	local total, count = 0, 0
	for _, c in owned do
		if c.P then
			count += 1
			if CreatureConfig.Species[c.S] then
				total += CreatureConfig.income(c.S, c.Z, c.V)
			end
		end
	end
	return total, count
end

function PenIncome.settle(pen: Pen, now: number, boost: Boost?)
	local rate = PenIncome.rate(pen.Owned)
	if rate > 0 then
		local max = if boost then boost.MaxSeconds else PenIncome.MaxSeconds
		local seconds = math.clamp(now - pen.Since, 0, math.max(0, max - pen.Accrued))
		local paid = seconds
		if boost then
			-- secondes de la période réglée encore sous le boost : comptées une deuxième fois
			paid = (seconds + math.clamp(boost.BoostUntil - pen.Since, 0, seconds)) * boost.Mult
		end
		pen.Reserve += rate * paid / 60
		pen.Accrued += seconds
	end
	pen.Since = math.max(pen.Since, now) -- horloges de deux serveurs légèrement différentes : jamais compté deux fois
end

-- Pièces entières récupérables (la fraction reste dans la réserve).
function PenIncome.available(pen: Pen): number
	return math.floor(pen.Reserve + 1e-6)
end

-- À appeler une fois `amount` versé au portefeuille : une nouvelle période de 24 h commence.
function PenIncome.collected(pen: Pen, amount: number)
	pen.Reserve = math.max(0, pen.Reserve - amount)
	pen.Accrued = 0
end

return PenIncome
