--!strict
-- Marche rampante du gardien (IMP-097) : calcul seulement, aucune instance. Client uniquement.
--
-- Repère : z = 0 au bout des mains le plus avancé (GuardianPursuit.Z), z positif vers l'arrière.
--   * Le cycle avance avec la distance réellement parcourue, pas avec le temps : il suit toutes les vitesses, s'arrête
--     avec le gardien et se joue à l'envers quand il recule.
--   * Une main posée garde sa place dans le monde pendant que le corps avance de STROKE studs ; l'autre est décalée
--     d'un demi-cycle. Les mains ne dépassent jamais z = 0 : elles ne peuvent pas traverser le joueur.
--   * Si le corps s'éloigne trop sur le côté, la main fait un petit pas rapide au lieu de glisser.
--   * Ruée : appuis plus courts dans un cycle plus long, donc de grands bonds (aucune main au sol entre deux).
--   * Le corps ne fait que prendre du retard sur `base`, jamais d'avance : en dernière chance, la caméra est à 2 studs.

local GuardianGait = {}
GuardianGait.__index = GuardianGait

GuardianGait.HandX = 14
local STROKE = 20 -- studs parcourus pendant un appui
local DUTY, DUTY_LEAP = 0.55, 0.3 -- part du cycle où une main est au sol
local LEAP_SPEED = { 50, 70 } -- studs/s : début et fin du passage aux bonds (course normale : 30 à 40,5)
local REACH = 0.55 -- part du temps en l'air pour revenir devant ; la main reste ensuite levée puis s'abat (toujours une main visible)
local LIFT = 3 -- hauteur d'une main en l'air
local MAX_IN, MAX_OUT = 6, 9 -- écart d'une main posée, vers l'intérieur et l'extérieur
local STEP_TIME = 0.16 -- s : petit pas de correction
local RESET = 20 -- studs en une image : gardien replacé d'un coup
local LAG = 2.5 -- studs : élan du corps à chaque poussée

type Hand = {
	Side: number,
	Planted: boolean,
	Position: Vector3, -- bout de la main, au sol (monde)
	Offset: Vector3, -- écart avec la position idéale, rattrapé en l'air
	Step: number, -- s de petit pas restantes
	Air: number, -- 0 = au sol, 1 = au plus haut
}

export type GuardianGait = typeof(setmetatable(
	{} :: {
		Hands: { Hand },
		Speed: number, -- vitesse lissée du gardien (studs/s)
		Leap: number, -- 0 = rampe, 1 = bonds
		_phase: number,
		_last: Vector3?,
	},
	GuardianGait
))

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

function GuardianGait.new(): GuardianGait
	local hands: { Hand } = {}
	for _, side in { -1, 1 } do
		table.insert(hands, { Side = side, Planted = false, Position = Vector3.zero, Offset = Vector3.zero, Step = 0, Air = 0 })
	end
	return setmetatable({ Hands = hands, Speed = 0, Leap = 0, _phase = 0, _last = nil }, GuardianGait)
end

-- `base` : position du gardien au sol. Renvoie la position du corps par rapport à `base`.
function GuardianGait.update(self: GuardianGait, dt: number, base: Vector3): CFrame
	local last = self._last or base
	self._last = base
	local moved = last.Z - base.Z
	local reset = math.abs(moved) > RESET
	if reset then
		moved = 0
	elseif dt > 0 then
		self.Speed += (math.abs(moved) / dt - self.Speed) * math.min(1, dt * 10)
	end
	self.Leap = smooth((self.Speed - LEAP_SPEED[1]) / (LEAP_SPEED[2] - LEAP_SPEED[1]))
	local duty = DUTY + (DUTY_LEAP - DUTY) * self.Leap
	self._phase = (self._phase + moved * duty / STROKE) % 1
	local live = math.min(1, self.Speed / 12) -- à l'arrêt : mains reposées, corps immobile

	for i, hand in self.Hands do
		local p = (self._phase + (i - 1) * 0.5) % 1
		local swinging = p >= duty
		local u = if swinging then (p - duty) / (1 - duty) else 0
		local ideal = base + Vector3.new(hand.Side * GuardianGait.HandX, 0, if swinging then STROKE * (1 - smooth(u / REACH)) else STROKE * p / duty)
		if reset then
			hand.Planted, hand.Offset, hand.Step = false, Vector3.zero, 0
		end
		if hand.Planted then
			local out = (hand.Position.X - ideal.X) * hand.Side
			local z = hand.Position.Z - base.Z
			if swinging or out < -MAX_IN or out > MAX_OUT or z < -0.1 or z > STROKE + 4 then
				hand.Planted = false
				hand.Offset = hand.Position - ideal
				hand.Step = if swinging then 0 else STEP_TIME
			end
		end
		if not hand.Planted then
			hand.Step = math.max(0, hand.Step - dt)
			hand.Offset *= math.exp(-dt * 18)
			local at = ideal + hand.Offset
			hand.Position = Vector3.new(at.X, base.Y, math.max(at.Z, base.Z))
			hand.Planted = not swinging and hand.Step <= 0
		end
		local air = if hand.Planted then 0 elseif swinging then math.sin(math.pi * u) else math.sin(math.pi * hand.Step / STEP_TIME) * 0.5
		hand.Air = air * live
	end

	-- Corps : en retard quand une main vient de se poser, il revient pendant la poussée. Léger balancement vers le bras
	-- qui pousse, et saut entre deux appuis pendant les bonds.
	local q = self._phase * 2 % 1
	local swing = math.sin(self._phase * 2 * math.pi) * live
	local lag = LAG * (0.5 + 0.5 * math.cos(q * 2 * math.pi)) * live
	local ground = math.min(1, duty * 2)
	local hop = if q > ground then 3 * math.sin(math.pi * (q - ground) / (1 - ground)) * self.Leap else 0
	local bob = 0.8 * (0.5 - 0.5 * math.cos(q * 2 * math.pi)) * live
	return CFrame.new(-swing * 0.8, bob + hop, lag) * CFrame.Angles(0, math.rad(3) * swing, math.rad(3) * swing)
end

function GuardianGait.lift(hand: Hand): number
	return hand.Air * LIFT
end

return GuardianGait
