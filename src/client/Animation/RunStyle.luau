--!strict
-- Styles d'animation (IMP-211, choix du propriétaire du 2026-12-12) : cosmétiques qui changent la course et le saut.
-- Affichage seulement : vitesse, hauteur du saut et collisions sont les mêmes ; glissade, choc et vol ne changent pas.
-- Un style remplace la pose de certaines articulations du clip en cours ; les autres gardent l'animation normale.
-- Angles en degrés, comme art/animations/player_moves.py : bras (avant, écart, coude), jambe (cuisse, écart, genou),
-- buste et tête (positif = vers l'arrière, vers la gauche, penché). De dos, le sac cache le milieu du corps :
-- les bras restent écartés pour que le style se voie en jouant.

local RunStyle = {}

export type Overlay = { [string]: CFrame }
export type Style = {
	-- `phase` : 0 à 1 sur deux foulées, pied droit posé à 0.
	Run: (phase: number, time: number) -> Overlay,
	-- `u` : 0 impulsion, 0,5 sommet, 1 sol.
	Jump: (u: number, time: number) -> Overlay,
	Stride: number?, -- ampleur des cuisses en course (1 = normale)
	Beats: number?, -- mouvement saccadé : poses par cycle de course
}

local function turn(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local function pose(chest: CFrame, head: CFrame, right: Vector3, left: Vector3, rightLeg: Vector3?, leftLeg: Vector3?): Overlay
	local out: Overlay = { UpperTorso = chest, Head = head }
	for side, v in { Right = right, Left = left } do
		out[side .. "UpperArm"] = turn(v.X, 0, if side == "Right" then v.Y else -v.Y)
		out[side .. "LowerArm"] = turn(v.Z, 0, 0)
		out[side .. "Hand"] = CFrame.identity
	end
	for side, v in { Right = rightLeg, Left = leftLeg } :: { [string]: Vector3 } do
		out[side .. "UpperLeg"] = turn(v.X, 0, if side == "Right" then v.Y else -v.Y)
		out[side .. "LowerLeg"] = turn(v.Z, 0, 0)
	end
	return out
end

local TAU = math.pi * 2

local STYLES: { [string]: Style } = {
	-- Penché en avant, les deux bras tendus derrière.
	AnimNinja = {
		Run = function(phase)
			local a, b = math.sin(phase * TAU), math.sin(phase * TAU * 2)
			return pose(turn(-30 + b, 5 * a, 0), turn(32, -5 * a, 0), Vector3.new(-62 + 3 * b, 44, 6), Vector3.new(-62 - 3 * b, 44, 6))
		end,
		Jump = function(u)
			local open = math.sin(u * math.pi)
			return pose(turn(-24, 0, 0), turn(24, 0, 0), Vector3.new(-66, 40 + 24 * open, 4), Vector3.new(-66, 40 + 24 * open, 4),
				Vector3.new(96 - 40 * u, 3, -118 + 60 * u), Vector3.new(-20 + 30 * u, 3, -70 + 10 * u))
		end,
	},
	-- Buste droit qui se dandine, coudes écartés à angle droit, un avant-bras en haut et l'autre en bas, tête par crans.
	AnimRobot = {
		Beats = 6,
		Run = function(phase, time)
			local a = math.cos(phase * TAU)
			local look = ({ 0, 35, 0, -35 })[math.floor(time / 0.7) % 4 + 1]
			return pose(turn(0, 0, 8 * a), turn(0, look, -8 * a), Vector3.new(0, 86, 90 - 90 * a), Vector3.new(0, 86, 90 + 90 * a))
		end,
		Jump = function()
			return pose(turn(0, 0, 0), turn(0, 0, 0), Vector3.new(0, 90, 0), Vector3.new(0, 90, 0), Vector3.new(90, 2, -90), Vector3.new(0, 2, 0))
		end,
	},
	-- Poing droit en avant, l'autre sur la hanche, grandes foulées.
	AnimHero = {
		Stride = 1.2,
		Run = function(phase)
			local a, b = math.sin(phase * TAU), math.sin(phase * TAU * 2)
			return pose(turn(-20 + 2 * b, 16 + 4 * a, 0), turn(20, -16 - 4 * a, 0), Vector3.new(158 + 4 * b, 20, 2), Vector3.new(-24, 62, 100))
		end,
		Jump = function(u)
			local fly = math.sin(u * math.pi)
			return pose(turn(-26 - 14 * fly, 14, 0), turn(34 + 8 * fly, -12, 0), Vector3.new(168 + 8 * fly, 16, 0), Vector3.new(-24, 62, 100),
				Vector3.new(70 - 10 * u, 2, -100 + 30 * u), Vector3.new(-38 + 24 * u, 2, -14))
		end,
	},
	-- Bras tendus devant, buste et tête qui ballottent.
	AnimZombie = {
		Stride = 0.85,
		Run = function(phase, time)
			local a, c = math.sin(phase * TAU), math.sin(time * 5)
			return pose(turn(-12, 8 * a, 15 * a), turn(6 + 6 * c, 8 * c, 24 - 16 * a), Vector3.new(112 + 12 * a, 40, 6 + 5 * c), Vector3.new(98 - 12 * a, 40, 12 - 5 * c))
		end,
		Jump = function(_, time)
			local c = math.sin(time * 14)
			return pose(turn(-6, 0, 8 * c), turn(16, 0, 24), Vector3.new(124 + 12 * c, 46, 8), Vector3.new(108 - 12 * c, 46, 14),
				Vector3.new(30 + 10 * c, 5, -32), Vector3.new(8 - 10 * c, 5, -26))
		end,
	},
}

function RunStyle.get(id: string?): Style?
	return if id then STYLES[id] else nil
end

-- Temps d'un mouvement saccadé : chaque pose est atteinte d'un coup, puis tenue.
function RunStyle.beat(style: Style, cycles: number): number
	local beats = style.Beats
	if not beats then
		return cycles
	end
	local at = cycles * beats
	return (math.floor(at) + math.min(1, at % 1 * 2.5)) / beats
end

return RunStyle
