--!strict
-- Poursuite du gardien (IMP-043, validé par le propriétaire le 2026-12-06). Partagé, sans instance.
-- Un seul système pour toutes les zones ; seule l'apparence (GuardianView) changera par biome.
--
-- Le gardien a une vraie position sur le parcours et n'est jamais déplacé d'un coup :
--   * il court à la vitesse de la zone : un recul (~28 studs perdus en zone 1) ou un ralentissement
--     (~20) le rapproche donc naturellement ;
--   * à chaque erreur il accélère en plus pendant SurgeTime (IMP-093) : SurgeFirst studs gagnés en zone 1,
--     SurgeLast en zone 20. Une nouvelle erreur relance l'accélération, sans cumul ;
--   * ruée (IMP-094) : à partir de la zone RushZone, la première erreur après RushAfter s sans collision (compté
--     depuis le dernier checkpoint) le fait foncer jusqu'à RushGap, sans déclencher la dernière chance ;
--   * après CleanDelay s sans collision, il perd Regain studs/s sur le joueur…
--   * …jusqu'à un plafond de distance qui baisse avec le temps (CapStart → CapEnd en CapTime s) : même
--     un joueur parfait le voit revenir, mais il n'est jamais rattrapé sans erreur ;
--   * dernière chance (IMP-045, une par zone, rendue au checkpoint) : l'erreur qui devait le faire capturer
--     l'amène à LastGap studs (1 m) et il y reste (Holding) ; le joueur s'échappe en regagnant du terrain
--     normalement. Une autre erreur lève la retenue : capture s'il est encore trop proche. Pendant un
--     recul, il recule avec le joueur au lieu de le traverser ;
--   * départ et checkpoint (hold), capture impossible (IMP-102 et IMP-103, demandes du propriétaire du 2026-12-08) :
--     il reste en retrait pendant la décision. Course lancée ou reprise, il se montre : il vient à ShowGap, y reste
--     ShowTime s, se laisse distancer jusqu'à StartGap, et reprend sa poursuite normale (plafond remis à neuf).
--
-- Gardien collé (`close`, RunRules.GuardianClose, IMP-086) : il rejoint le joueur dès le départ (CloseSpeed), puis
-- reste à LastGap toute la course, checkpoints compris. Il ne capture jamais : c'est le premier choc qui la termine.
--
-- Endurance (P-004) : selon l'écart avec l'Endurance conseillée de la zone, le gardien gagne en plus du terrain en
-- continu (retard), ou le joueur regagne plus vite vers le plafond (avance). Voir Endurance.drift. À partir de
-- Endurance.LateZones de retard, la dernière chance ne dure que LateHoldTime s, puis il attrape le joueur.

local Difficulty = require(script.Parent.Difficulty)
local Endurance = require(script.Parent.Endurance)

local GuardianPursuit = {}
GuardianPursuit.__index = GuardianPursuit

GuardianPursuit.StartGap = 90 -- studs quand la poursuite commence, au départ et après chaque checkpoint
GuardianPursuit.CapStart = 120
GuardianPursuit.CapEnd = 70
GuardianPursuit.CapTime = 100
GuardianPursuit.CleanDelay = 2
GuardianPursuit.RegainFirst = 2 -- studs/s regagnés en zone 1 (3 avant IMP-046 : trop tolérant)…
GuardianPursuit.RegainLast = 2 -- …et en zone 20
GuardianPursuit.SurgeTime = 1 -- s d'accélération après une erreur (IMP-093)…
GuardianPursuit.SurgeFirst = 6 -- …studs gagnés en zone 1…
GuardianPursuit.SurgeLast = 12 -- …et en zone 20
GuardianPursuit.RushZone = 3 -- ruée (demande du propriétaire du 2026-12-07, IMP-094)
GuardianPursuit.RushAfter = 20 -- s sans collision
GuardianPursuit.RushGap = 12 -- studs (4 m) : il s'arrête là
GuardianPursuit.RushSpeed = 45 -- studs/s gagnés sur le joueur
GuardianPursuit.RushTime = 2.5 -- s au plus
GuardianPursuit.ShowGap = 6 -- studs (2 m) : tête penchée, bien visible au départ et au checkpoint (à 4 m, presque rien à l'écran ; IMP-102)
GuardianPursuit.ShowSpeed = 90 -- studs/s gagnés sur le joueur pour y venir : 1 s environ
GuardianPursuit.ShowTime = 3.5 -- s à cette distance
GuardianPursuit.SafeFactor = 0.2 -- allure du gardien par rapport au joueur, quand il se laisse distancer
GuardianPursuit.LastGap = 3 -- studs (1 m) : distance tenue en dernière chance, et minimum tant qu'il est protégé
GuardianPursuit.LateHoldTime = 4 -- s de dernière chance quand l'Endurance est très en retard (propriétaire, 2026-12-11)

GuardianPursuit.EscapeGap = 45 -- studs (15 m) : hors de danger après une dernière chance (affichage seulement, IMP-095)
GuardianPursuit.CloseSpeed = 45 -- studs/s gagnés sur le joueur au départ : collé en 2 s environ

export type GuardianPursuit = typeof(setmetatable(
	{} :: {
		Z: number, -- avant du gardien (bout des mains)
		Gap: number, -- studs entre lui et le joueur
		Safe: boolean, -- capture impossible (départ, checkpoint et retour à StartGap)
		Charge: boolean, -- dernière chance disponible
		Close: boolean, -- collé au joueur toute la course
		Holding: boolean, -- retenu à LastGap par la dernière chance
		Endurance: number, -- niveau d'Endurance du joueur, fixé au départ
		_holdLeft: number?, -- s de dernière chance restantes ; nil : jusqu'au prochain choc
		_show: number, -- s restantes à se montrer
		_clean: number,
		_surge: number, -- s d'accélération restantes
		_rush: number, -- s de ruée restantes
		_clock: number,
		_lastZ: number,
	},
	GuardianPursuit
))

function GuardianPursuit.new(runnerZ: number, close: boolean?, endurance: number?): GuardianPursuit
	return setmetatable({
		Endurance = endurance or 0,
		_holdLeft = nil,
		Z = runnerZ + GuardianPursuit.StartGap,
		Gap = GuardianPursuit.StartGap,
		Safe = close ~= true,
		Close = close == true,
		Charge = close ~= true, -- collé : ni dernière chance, ni sa protection
		Holding = false,
		_show = GuardianPursuit.ShowTime,
		_clean = 0,
		_surge = 0,
		_rush = 0,
		_clock = 0,
		_lastZ = runnerZ,
	}, GuardianPursuit)
end

-- Collision du joueur : il ne regagne plus de terrain pendant CleanDelay s, et le gardien n'est plus retenu.
-- `noSurge` : surveillance du serveur, qui devine les collisions et peut compter la même plusieurs fois.
function GuardianPursuit.hit(self: GuardianPursuit, noSurge: boolean?)
	if not noSurge then
		self._surge = GuardianPursuit.SurgeTime
		self._rush = if self._clean >= GuardianPursuit.RushAfter then GuardianPursuit.RushTime else 0
	end
	self._clean = 0
	self.Holding = false
end

-- Dernière chance utilisée et gardien encore proche : avancement de la fuite, 0 → 1. nil hors danger.
function GuardianPursuit.escape(self: GuardianPursuit): number?
	local G = GuardianPursuit
	if self.Close or self.Safe or self.Charge or self.Gap >= G.EscapeGap then
		return nil
	end
	return math.clamp((self.Gap - G.LastGap) / (G.EscapeGap - G.LastGap), 0, 1)
end

-- `speed` : vitesse de course normale ici (studs/s) ; `hold` : décision de checkpoint en cours.
-- Renvoie true si le gardien atteint le joueur.
function GuardianPursuit.step(self: GuardianPursuit, dt: number, runnerZ: number, zone: number, speed: number, hold: boolean): boolean
	local G = GuardianPursuit
	local moved = math.max(0, self._lastZ - runnerZ)
	self._lastZ = runnerZ
	local gap = self.Z - runnerZ
	if self.Close then
		self.Z = math.max(self.Z - moved - G.CloseSpeed * dt, runnerZ + G.LastGap)
		self.Gap = self.Z - runnerZ
		return false
	end
	if hold then
		self.Safe, self._show = true, G.ShowTime
	end
	if self.Safe then
		local target: number
		if self._show > 0 and not hold then
			-- Il vient à ShowGap ; déjà plus près, il attend que le joueur s'éloigne.
			target = math.max(gap - moved - G.ShowSpeed * dt, math.min(gap, G.ShowGap))
			if target <= G.ShowGap then
				self._show -= dt
			end
		else
			-- Ralenti jusqu'à StartGap exactement, quel que soit le pas (IMP-093 : il restait bloqué juste avant à 30 images/s).
			target = math.min(gap - moved * G.SafeFactor, math.max(G.StartGap, gap - moved))
		end
		self.Z = runnerZ + math.max(target, G.LastGap)
		self.Gap = self.Z - runnerZ
		self._clock, self._clean, self._surge, self._rush = 0, 0, 0, 0
		self.Charge, self.Holding = true, false
		if self._show <= 0 and self.Gap >= G.StartGap - 0.5 then
			self.Safe = false
		end
		return false
	end
	self._clock += dt
	self._clean += dt
	local advance = speed * dt
	local t = math.clamp((zone - 1) / (Difficulty.ZoneCount - 1), 0, 1)
	if zone < G.RushZone then
		self._rush = 0
	end
	if self._rush > 0 then
		-- Jamais plus près que RushGap pendant la ruée, même si le joueur est encore ralenti ; il ne recule jamais.
		self._rush -= dt
		self.Z = math.max(self.Z - advance - G.RushSpeed * dt, math.min(self.Z, runnerZ + G.RushGap))
		self.Gap = self.Z - runnerZ
		self._surge = 0
		return self.Gap <= 0
	end
	if self._surge > 0 then
		advance += (G.SurgeFirst + (G.SurgeLast - G.SurgeFirst) * t) * math.min(dt, self._surge) / G.SurgeTime
		self._surge -= dt
	end
	local drift = Endurance.drift(self.Endurance, zone)
	if drift > 0 then
		advance += drift * dt
	end
	if self._clean > G.CleanDelay then
		local cap = G.CapStart + (G.CapEnd - G.CapStart) * math.min(1, self._clock / G.CapTime)
		local regain = (G.RegainFirst + (G.RegainLast - G.RegainFirst) * t) * dt
		-- Vers le plafond, d'au plus `regain` par pas (plus l'avance d'Endurance en remontant).
		advance -= math.clamp(cap - gap, -regain, regain + math.max(0, -drift) * dt)
	end
	self.Z -= advance
	if self.Charge and self.Z - runnerZ <= G.LastGap then
		self.Charge, self.Holding = false, true
		self._holdLeft = if Endurance.late(self.Endurance, zone) >= Endurance.LateZones then G.LateHoldTime else nil
	end
	if self.Holding then
		local left = self._holdLeft
		if left then
			left -= dt
			self._holdLeft = left
			if left <= 0 then
				self.Z, self.Gap, self.Holding = runnerZ, 0, false
				return true
			end
		end
		self.Z = math.max(self.Z, runnerZ + G.LastGap)
	end
	self.Gap = self.Z - runnerZ
	return self.Gap <= 0
end

return GuardianPursuit
