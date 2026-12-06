--!strict
-- Poursuite du gardien (IMP-043, validé par le propriétaire le 2026-12-06). Partagé, sans instance.
-- Un seul système pour toutes les zones ; seule l'apparence (GuardianView) changera par biome.
--
-- Le gardien a une vraie position sur le parcours et n'est jamais déplacé d'un coup :
--   * il court à la vitesse de la zone : un recul (~28 studs perdus en zone 1) ou un ralentissement
--     (~20) le rapproche donc naturellement, sans pénalité ajoutée ;
--   * après CleanDelay s sans collision, il perd Regain studs/s sur le joueur…
--   * …jusqu'à un plafond de distance qui baisse avec le temps (CapStart → CapEnd en CapTime s) : même
--     un joueur parfait le voit revenir, mais il n'est jamais rattrapé sans erreur ;
--   * checkpoint (hold) : capture impossible ; le gardien avance moins vite que le joueur jusqu'à être
--     à StartGap, puis reprend sa poursuite normale (plafond remis à neuf).

local Difficulty = require(script.Parent.Difficulty)

local GuardianPursuit = {}
GuardianPursuit.__index = GuardianPursuit

GuardianPursuit.StartGap = 90 -- studs au départ et après chaque checkpoint
GuardianPursuit.CapStart = 120
GuardianPursuit.CapEnd = 70
GuardianPursuit.CapTime = 100
GuardianPursuit.CleanDelay = 2
GuardianPursuit.RegainFirst = 3 -- studs/s regagnés en zone 1…
GuardianPursuit.RegainLast = 2 -- …et en zone 20
GuardianPursuit.SafeFactor = 0.5 -- allure du gardien par rapport au joueur, tant qu'il est protégé
GuardianPursuit.SafeMinGap = 2

export type GuardianPursuit = typeof(setmetatable(
	{} :: {
		Z: number, -- avant du gardien (bout des mains)
		Gap: number, -- studs entre lui et le joueur
		Safe: boolean, -- capture impossible (checkpoint et retour à StartGap)
		_clean: number,
		_clock: number,
		_lastZ: number,
	},
	GuardianPursuit
))

function GuardianPursuit.new(runnerZ: number): GuardianPursuit
	return setmetatable({
		Z = runnerZ + GuardianPursuit.StartGap,
		Gap = GuardianPursuit.StartGap,
		Safe = false,
		_clean = 0,
		_clock = 0,
		_lastZ = runnerZ,
	}, GuardianPursuit)
end

-- Collision du joueur : il ne regagne plus de terrain pendant CleanDelay s.
function GuardianPursuit.hit(self: GuardianPursuit)
	self._clean = 0
end

-- `speed` : vitesse de course normale ici (studs/s) ; `hold` : décision de checkpoint en cours.
-- Renvoie true si le gardien atteint le joueur.
function GuardianPursuit.step(self: GuardianPursuit, dt: number, runnerZ: number, zone: number, speed: number, hold: boolean): boolean
	local G = GuardianPursuit
	local moved = math.max(0, self._lastZ - runnerZ)
	self._lastZ = runnerZ
	local gap = self.Z - runnerZ
	if hold then
		self.Safe = true
	end
	if self.Safe then
		self.Z -= moved * (if gap < G.StartGap then G.SafeFactor else 1)
		self.Z = math.max(self.Z, runnerZ + G.SafeMinGap)
		self.Gap = self.Z - runnerZ
		self._clock, self._clean = 0, 0
		if not hold and self.Gap >= G.StartGap - 0.5 then
			self.Safe = false
		end
		return false
	end
	self._clock += dt
	self._clean += dt
	local advance = speed * dt
	if self._clean > G.CleanDelay then
		local cap = G.CapStart + (G.CapEnd - G.CapStart) * math.min(1, self._clock / G.CapTime)
		local t = math.clamp((zone - 1) / (Difficulty.ZoneCount - 1), 0, 1)
		local regain = (G.RegainFirst + (G.RegainLast - G.RegainFirst) * t) * dt
		-- Vers le plafond, d'au plus `regain` par pas, dans les deux sens.
		advance -= math.clamp(cap - gap, -regain, regain)
	end
	self.Z -= advance
	self.Gap = self.Z - runnerZ
	return self.Gap <= 0
end

return GuardianPursuit
