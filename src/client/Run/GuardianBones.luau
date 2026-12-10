--!strict
-- Squelettes détaillés des gardiens (IMP-124), par zone : presque tous les os possibles, comme les créatures épiques et
-- légendaires (demande du propriétaire). Ils s'ajoutent aux 13 os communs de GuardianRig, qui les anime.
--
-- Un os : nom, parent (pièce de GuardianRig ou os déjà écrit), articulation, balancement et déploiement (degrés), puis les
-- blocs portés : des points { x, y, z }, centres de blocs de GuardianSkins. Tout est dans le repère de la pièce de
-- GuardianRig (avant = -Z). Un nom commençant par « * » crée la paire Right / Left, valeurs du côté droit ; « * » devant
-- le parent désigne le même côté.
-- Balancement : amplitude permanente. Déploiement : angle atteint quand le gardien rugit.
-- Noms compris par GuardianRig : Jaw, *Brow, *Pupil, Gong, *Finger<n>A/B/C, *ThumbA/B, CrystalBurst<n> et RayBurst (sortent à la capture).

local GuardianBones = {}

export type Bone = {
	Name: string,
	Parent: string,
	Part: string, -- pièce de GuardianRig dont le repère sert
	Pivot: Vector3,
	Sway: Vector3, -- radians
	Flare: Vector3,
	Side: number,
	Depth: number, -- rang dans sa chaîne : les mouvements se propagent
	Points: { Vector3 },
	Fill: Vector3?, -- taille d'une phalange cachée au repos, de la couleur de l'os parent
}

local NONE = Vector3.zero
local NEAR = 0.16 -- écart accepté entre un point et le centre d'un bloc

local zones: { [number]: { Bone } } = {}

type Add = (name: string, parent: string, pivot: Vector3, sway: Vector3, flare: Vector3, ...Vector3) -> ()

local function skeleton(zone: number): (Add, { Bone })
	local bones: { Bone } = {}
	local byName: { [string]: Bone } = {}
	zones[zone] = bones
	local function one(name: string, parent: string, side: number, pivot: Vector3, sway: Vector3, flare: Vector3, points: { Vector3 })
		local up = byName[parent]
		local mirror = Vector3.new(side, 1, 1)
		local turn = Vector3.new(1, side, side) * math.rad(1)
		local placed = {}
		for k, p in points do
			placed[k] = p * mirror
		end
		local bone: Bone = {
			Name = name, Parent = parent, Part = if up then up.Part else parent, Pivot = pivot * mirror, Sway = sway * turn, Flare = flare * turn,
			Side = side, Depth = if up then up.Depth + 1 else 0, Points = placed, Fill = nil,
		}
		byName[name] = bone
		table.insert(bones, bone)
	end
	return function(name, parent, pivot, sway, flare, ...)
		if string.sub(name, 1, 1) ~= "*" then
			one(name, parent, 1, pivot, sway, flare, { ... })
			return
		end
		for prefix, side in { Right = 1, Left = -1 } do
			one((string.gsub(name, "^%*", prefix)), (string.gsub(parent, "^%*", prefix)), side, pivot, sway, flare, { ... })
		end
	end, bones
end

local v = Vector3.new

-- Doigts d'une main : 3 doigts de 3 phalanges et un pouce de 2. La phalange du milieu est cachée dans la première ;
-- GuardianRig la fait sortir pour allonger les doigts (prise).
local function fingers(b: Add, bones: { Bone }, hand: string, x: number, knuckle: Vector3, claw: Vector3, thumb: Vector3)
	for k = -1, 1 do
		local at, n = v(x * k, 0, 0), "Finger" .. (k + 2)
		local up = if k == 0 then v(0, 0.2, 0) else NONE
		b(hand .. n .. "A", hand .. "Hand", at + v(0, 0.5, 0), NONE, NONE, at + knuckle, at + knuckle + up)
		b(hand .. n .. "B", hand .. n .. "A", at + v(0, 0.5, 0.4), NONE, NONE)
		b(hand .. n .. "C", hand .. n .. "B", at + v(0, -0.2, -1.3), NONE, NONE, at + claw, at + claw + up / 2)
	end
	b(hand .. "ThumbA", hand .. "Hand", thumb + v(0, 0, 1.2), NONE, NONE, thumb)
	b(hand .. "ThumbB", hand .. "ThumbA", thumb + v(0, 0, 1.1), NONE, NONE)
	for _, bone in bones do
		if string.find(bone.Name, "Finger%dB$") then
			bone.Fill = v(1.3, 1.5, 2.2)
		elseif string.find(bone.Name, "ThumbB$") then
			bone.Fill = v(1.1, 1.5, 2.2)
		end
	end
end

do -- Zone 1 : Gardien des racines
	local b, bones = skeleton(1)
	b("Jaw", "Head", v(0, -4.6, 3.5), NONE, NONE, v(0, -5.5, -0.6), v(0, -5.4, -6.6), v(2.6, -4.2, -5.4), v(-2.6, -4.2, -5.4), v(5, -4.4, -2), v(-5, -4.4, -2))
	b("*Brow", "Head", v(1, 3.4, -5.4), NONE, NONE, v(3.6, 4, -5.8))
	b("*Pupil", "Head", v(2.9, 1.3, -5.85), NONE, NONE, v(2.9, 1.3, -5.85))
	b("*Cheek", "Head", v(5.6, 0, -1), v(0, 1, 1), v(8, 6, 8), v(5.6, -1.2, -3.4), v(4.4, -2.7, -4.6))
	b("Snout", "Head", v(0, -0.6, -4), v(1, 0, 0), v(9, 0, 0), v(0, -0.7, -6.4), v(0, 0.9, -5.9), v(1.7, -2.8, -7.8), v(-1.7, -2.8, -7.8))
	b("Nose", "Snout", v(0, 0, -8.4), v(3, 0, 0), v(12, 0, 0), v(0, 0, -8.8))
	b("*Antler", "Head", v(4.8, 5, 2), v(1.5, 1, 2), v(0, 0, -14), v(6, 7.2, 2))
	b("*AntlerTop", "*Antler", v(7.8, 8.8, 2), v(2, 0, 3), v(0, 0, -10), v(8.2, 11, 2))
	b("*AntlerSide", "*Antler", v(8, 8.4, 2), v(2, 0, 3), v(0, 0, 14), v(10, 9.2, 2))
	b("*LeafTop", "*AntlerTop", v(8, 12.8, 2), v(5, 6, 6), v(0, 25, -14), v(8, 14, 2))
	b("*LeafSide", "*AntlerSide", v(11, 9.8, 2), v(5, 6, 6), v(0, 25, 14), v(12, 11, 2))
	b("Mushroom", "Head", v(1.8, 6.2, 2), v(4, 0, 5), v(14, 0, 0), v(1.8, 6.9, 2))
	b("MushroomCap", "Mushroom", v(1.8, 7.6, 2), v(5, 0, 6), v(16, 0, 0), v(1.8, 8, 2))
	b("Heart", "Torso", v(0, -1, -6.75), v(0, 0, 18), v(0, 0, 90), v(0, -1, -6.75))
	b("Tree", "Torso", v(1.5, 7.8, 4), v(2, 0, 3), v(8, 0, 0), v(1.5, 11, 4))
	b("TreeLeaves", "Tree", v(1.5, 13.8, 4), v(2, 4, 3), v(8, 12, 0), v(1.5, 15.5, 4))
	b("TreeTop", "TreeLeaves", v(1.5, 17.4, 4), v(3, 4, 4), v(10, 12, 0), v(1.5, 18.8, 4))
	b("RightStone", "Torso", v(8.5, 5.4, 5), v(1, 0, 1), v(0, 0, -10), v(8.5, 7, 5))
	b("LeftStone", "Torso", v(-7.5, 5.8, 4.5), v(1, 0, 1), v(0, 0, 10), v(-7.5, 8, 4.5))
	b("*Root", "Torso", v(5, -3.4, 6.5), v(1, 4, 0), v(0, 14, 0), v(6, -4, 11))
	b("*RootTip", "*Root", v(7, -5.4, 14.5), v(1, 8, 0), v(0, 22, 0), v(8.5, -6.2, 18))
	b("Tail", "Torso", v(0, -3.4, 6.5), v(1, 4, 0), v(4, 0, 0), v(0, -4.2, 13))
	b("TailTip", "Tail", v(0, -6, 18.5), v(1, 9, 0), v(6, 0, 0), v(0.5, -6.4, 22))
	b("*ShoulderMoss", "*Shoulder", v(0, 2.4, 0), v(2, 0, 2), v(0, 0, -12), v(0.4, 3.2, 0), v(2.6, 1.6, 0))
	b("*Elbow", "*UpperArm", v(0, 1.4, -6), v(3, 0, 0), v(18, 0, 0), v(0, 2.1, -7))
	fingers(b, bones, "*", 1.9, v(0, 0.5, -0.9), v(0, -0.8, -2), v(3.1, -0.7, 0.6))
end

do -- Zone 2 : Dévoreur des sables
	local b, bones = skeleton(2)
	b("Jaw", "Head", v(0, -4.4, 3), NONE, NONE, v(0, -5.4, -2.2), v(0, -5.2, -8), v(2.4, -4.1, -8.4), v(-2.4, -4.1, -8.4), v(3.6, -4, -5), v(-3.6, -4, -5))
	b("Beard", "Jaw", v(0, -6, -5.6), v(6, 0, 5), v(-20, 0, 0), v(0, -7.6, -5.6))
	b("BeardTip", "Beard", v(0, -9, -5.6), v(8, 0, 7), v(-20, 0, 0), v(0, -9.4, -5.6))
	b("*Brow", "Head", v(1.4, 3.8, -3.4), NONE, NONE, v(3.9, 4.5, -3.6))
	b("*Pupil", "Head", v(3.1, 2, -4.2), NONE, NONE, v(3.1, 2, -4.2))
	b(
		"Snout", "Head", v(0, -0.6, -2.4), v(0.8, 0, 0), v(8, 0, 0), v(0, -0.4, -6.4), v(0, 1.1, -5.8), v(3.2, -2.5, -9.4), v(-3.2, -2.5, -9.4),
		v(3.2, -2.5, -7.2), v(-3.2, -2.5, -7.2), v(3.2, -2.5, -5), v(-3.2, -2.5, -5)
	)
	b("Nose", "Snout", v(0, 0, -8.6), v(2, 0, 0), v(7, 0, 0), v(0, 0.5, -9.4))
	b("*Nostril", "Nose", v(1.6, 1.4, -9.2), v(6, 0, 0), v(16, 0, 0), v(1.6, 1.7, -9.6))
	b("*Cloth1", "Head", v(7, 4.4, 3), v(2, 0, 3), v(0, 0, 12), v(7.6, 3.2, 3))
	b("*Cloth2", "*Cloth1", v(7.8, 1.9, 3), v(3, 0, 3), v(0, 0, 10), v(8.05, 0.6, 3))
	b("*Cloth3", "*Cloth2", v(8.3, -0.7, 3), v(4, 0, 4), v(0, 0, 10), v(8.5, -2, 3))
	b("*Cloth4", "*Cloth3", v(8.7, -3.3, 3), v(5, 0, 5), v(0, 0, 10), v(8.95, -4.6, 3))
	b("Horn", "Head", v(0, 6.4, -2), v(2, 0, 0), v(-14, 0, 0), v(0, 8, -2.4))
	b("HornTip", "Horn", v(0, 9.2, -2.8), v(3, 0, 0), v(-18, 0, 0), v(0, 10.2, -2.6))
	b("Jewel", "Head", v(0, 5.4, -3.6), v(0, 0, 15), v(0, 0, 90), v(0, 5.4, -3.6))
	b("Sun", "Head", v(0, 7, 4.6), v(1, 0, 3), v(-8, 0, 0), v(0, 8.8, 4.6), v(0, 8.8, 4.3))
	b("*RaySide", "Sun", v(9.4, 8.8, 4.6), v(0, 0, 8), v(0, 0, 16), v(10.6, 8.8, 4.6))
	b("*RayUp", "Sun", v(7.4, 13.8, 4.6), v(0, 0, 8), v(0, 0, 16), v(8.2, 14.6, 4.6))
	b("RayTop", "Sun", v(0, 16.2, 4.6), v(0, 0, 8), v(0, 0, 0), v(0, 17.2, 4.6))
	b("Heart", "Torso", v(0, -1, -6.6), v(0, 0, 18), v(0, 0, 90), v(0, -1, -6.6))
	for k, z in { -3.4, 0.6, 4.6 } do
		b("*Rib" .. k, "Torso", v(7.4, 5.4, z), v(0, 0, 1.2), v(0, 0, 9), v(11.2, -1.4, z), v(9.2, 4.4, z))
	end
	b("Roof1", "Torso", v(0.6, 13.2, 1.6), v(1, 0, 1), v(-4, 0, 0), v(0.6, 14, 1.6))
	b("Roof2", "Roof1", v(0.6, 14.7, 2), v(1, 2, 1), v(-4, 6, 0), v(0.6, 15.6, 2))
	b("Roof3", "Roof2", v(0.6, 16.5, 2.4), v(1, 3, 1), v(-4, 8, 0), v(0.6, 17.2, 2.4))
	b("Cactus", "Torso", v(-8.6, 8, 4.4), v(3, 0, 4), v(0, 0, 12), v(-8.6, 10.4, 4.4), v(-10.4, 11, 4.4))
	b("Flower", "Cactus", v(-8.6, 12.9, 4.4), v(6, 0, 6), v(0, 90, 0), v(-8.6, 13.3, 4.4))
	b("Tail1", "Torso", v(0, -3.6, 7.6), v(1, 3, 0), v(3, 0, 0), v(0, -3.8, 10), v(0, -3.8, 12.3), v(0, -0.2, 10))
	b("Tail2", "Tail1", v(0, -4.2, 12.8), v(1, 5, 0), v(3, 0, 0), v(0, -4.4, 15), v(0, -4.4, 17.3), v(0, -1.4, 15))
	b("Tail3", "Tail2", v(0, -4.8, 17.6), v(1, 7, 0), v(3, 0, 0), v(0, -5, 19.6), v(0, -5, 21.9), v(0, -2.6, 19.6))
	b("Tail4", "Tail3", v(0, -5.3, 21.6), v(1, 8, 0), v(3, 0, 0), v(0, -5.5, 23.4), v(0, -5.5, 25.7), v(0, -3.6, 23.4))
	b("TailTip", "Tail4", v(0, -5.6, 25.6), v(2, 10, 0), v(6, 0, 0), v(0, -5.6, 26.4))
	b("*Shell", "*Shoulder", v(-2, 2, 0), v(0, 0, 1.5), v(0, 0, 14), v(0.5, 2.4, 0), v(0.5, 4.1, 0))
	b("*ShellHorn", "*Shell", v(2.8, 2.4, 0), v(0, 0, 4), v(0, 0, -22), v(3.2, 3, 0))
	b("*Elbow", "*UpperArm", v(0, 1.4, -6), v(3, 0, 0), v(18, 0, 0), v(0, 2.3, -7))
	fingers(b, bones, "*", 1.9, v(0, 0.6, -0.9), v(0, -0.75, -2), v(3.1, -0.7, 0.6))
end

do -- Zone 3 : Colosse incandescent
	local b, bones = skeleton(3)
	b("Jaw", "Head", v(0, -5.2, 3.8), NONE, NONE, v(0, -6.1, -1), v(0, -5.2, -6.1), v(2.6, -4.3, -5.3), v(-2.6, -4.3, -5.3), v(0, -4.3, -5.3))
	b("*Tusk", "Jaw", v(4.9, -5, -6), v(0, 0, 1), v(-6, 0, -12), v(4.9, -2.8, -6))
	b("*TuskTip", "*Tusk", v(4.9, -0.4, -6), v(0, 0, 2), v(0, 0, -10), v(4.9, 0.2, -6))
	b("Drop", "Jaw", v(0, -7, -5), v(8, 0, 8), v(-14, 0, 0), v(0, -8, -5))
	b("*Drop", "Jaw", v(2.8, -7, -5), v(8, 0, 8), v(-14, 0, 0), v(2.8, -7.7, -5))
	b("*Brow", "Head", v(1, 3.4, -4.6), NONE, NONE, v(3.8, 4.2, -4.9))
	b("*Pupil", "Head", v(2.8, 1.8, -5), NONE, NONE, v(2.8, 1.8, -5))
	b("*Cheek", "Head", v(5.6, 0.6, 0), v(0, 1, 1), v(0, 5, 7), v(5.7, -0.6, -2.4), v(6.85, -0.6, -2.4), v(6.85, 0.5, -1))
	b("Anvil", "Head", v(0, 5.2, -1.5), v(1, 0, 0), v(-7, 0, 0), v(0, 5.9, -2.8), v(0, 7.4, -3), v(5.4, 7.5, -3), v(-5.4, 7.5, -3), v(0, 5.9, -4.7))
	b("Snout", "Head", v(0, -0.6, -4.2), v(1.5, 0, 0), v(12, 0, 0), v(0, 0, -5.4))
	b("Nose", "Snout", v(0, 0.8, -6.4), v(3, 0, 0), v(10, 0, 0), v(0, 1, -6.7))
	b("Pipe0", "Head", v(0, 7.4, 4.4), v(3, 0, 0), v(-16, 0, 0), v(0, 11.7, 4.4), v(0, 16.4, 4.4))
	b("*Pipe1", "Head", v(2.44, 6.88, 4.4), v(3, 0, 1.5), v(-15, 0, -6), v(3.99, 10.35, 4.4), v(5.69, 14.19, 4.4))
	b("*Pipe2", "Head", v(4.46, 5.42, 4.4), v(3, 0, 1.5), v(-12, 10, -7), v(6.84, 7.56, 4.4), v(9.51, 9.96, 4.4))
	b("*Pipe3", "Head", v(5.71, 3.26, 4.4), v(2, 3, 1.5), v(-6, 14, -7), v(8.18, 4.06, 4.4), v(11.03, 4.98, 4.4))
	b("*Pipe4", "Head", v(5.97, 0.77, 4.4), v(0, 3, 1.5), v(0, 16, -7), v(8.16, 0.54, 4.4), v(10.74, 0.27, 4.4))
	b("*Match", "Head", v(5.8, 3.6, 0), v(1.5, 0, 2), v(-8, 0, -12), v(7.4, 6, 0))
	b("*MatchHead", "*Match", v(9, 8.4, 0), v(2, 0, 3), v(0, 0, -6), v(9.4, 9.4, 0))
	b("*Flame", "*MatchHead", v(9.4, 11, 0), v(10, 20, 10), v(16, 60, 0), v(9.4, 11.8, 0))
	b("*FlameTip", "*Flame", v(9.4, 12.7, 0), v(14, 30, 14), v(20, 60, 0), v(9.4, 13.3, 0))
	b("Grate", "Torso", v(0, 1.7, -6.8), v(1, 0, 0), v(7, 0, 0), v(0, -1.5, -6.8), v(2.6, -1.5, -6.8), v(-2.6, -1.5, -6.8))
	b("Volcano", "Torso", v(0, 9.6, 2.8), v(1, 1, 1), v(-4, 0, 0), v(0, 11, 2.8), v(1, 11, -1.95), v(-1, 11, 7.55))
	b("Crater", "Volcano", v(0, 12.4, 3), v(1, 2, 1), v(-4, 0, 0), v(0, 13.8, 3), v(1, 13.8, -0.5), v(-1, 13.8, 6.5), v(0, 15.4, 3))
	b("Smoke", "Crater", v(0, 15.8, 3), v(6, 12, 6), v(10, 40, 0), v(0, 17.2, 3))
	b("SmokeTop", "Smoke", v(0.8, 18.4, 3.2), v(9, 16, 9), v(14, 40, 0), v(1.4, 19.4, 3.4))
	b("*Wing", "Torso", v(9, 3.6, 7.4), v(0, 6, 3), v(0, 0, -26), v(11.2, 9, 7.4))
	b("*WingWeb", "*Wing", v(12, 8, 7.5), v(0, 9, 2), v(0, 18, -14), v(14.6, 7.4, 7.6), v(15.6, 7, 7.3))
	b("Tail1", "Torso", v(0, -3.6, 7.6), v(1, 3, 0), v(3, 0, 0), v(0, -3.8, 10), v(0, -3.8, 12.3), v(0, 0.2, 10))
	b("Tail2", "Tail1", v(0, -4.3, 12.8), v(1, 6, 0), v(3, 0, 0), v(0, -4.6, 14.8), v(0, -4.6, 17.1), v(0, -1.4, 14.8))
	b("Tail3", "Tail2", v(0, -5, 17.4), v(1, 8, 0), v(3, 0, 0), v(0, -5.3, 19.2), v(0, -5.3, 21.5), v(0, -2.8, 19.2))
	b("Tail4", "Tail3", v(0, -5.4, 21.2), v(1, 9, 0), v(3, 0, 0), v(0, -5.5, 23))
	b("TailTip", "Tail4", v(0, -5.5, 25), v(2, 12, 0), v(6, 0, 0), v(0, -5.5, 25.8))
	b("*ShoulderAnvil", "*Shoulder", v(-2, 3, 0), v(0, 0, 1.5), v(0, 0, 12), v(0.6, 4.2, 0), v(5, 4.3, 0), v(0.6, 3.1, 0))
	b("*Elbow", "*UpperArm", v(0, 1.4, -6), v(3, 0, 0), v(18, 0, 0), v(0, 2.4, -7))
	b("*Blade", "*Forearm", v(0, 1.8, 0), v(1, 0, 0), v(14, 0, 0), v(0, 2.5, -3.2), v(0, 3.1, -3.2))
	fingers(b, bones, "*", 1.9, v(0, 0.5, -1.2), v(0, -0.85, -2.1), v(3.1, -0.7, 0.6))
end

do -- Zone 4 : Veilleur des cendres
	local b, bones = skeleton(4)
	b("Jaw", "Head", v(0, -3.4, 2.6), NONE, NONE, v(0, -7.4, -0.8), v(2.6, -6, -4.6), v(-2.6, -6, -4.6), v(4.6, -4.8, 1), v(-4.6, -4.8, 1))
	b("*Brow", "Head", v(1, 4.4, -4.2), NONE, NONE, v(3.6, 5, -4.6))
	b("*Pupil", "Head", v(2.9, 2.1, -4.65), NONE, NONE, v(2.9, 2.1, -4.65))
	b("Mark", "Head", v(0, 6.2, -4.1), v(0, 0, 15), v(0, 0, 90), v(0, 6.2, -4.1))
	b("Snout", "Head", v(0, 0, -2), v(1, 0, 0), v(7, 0, 0), v(0, -1.2, -3.4), v(0, 0.5, -5.6), v(0, -4.1, -4.9), v(1.8, -4.3, -4.9), v(-1.8, -4.3, -4.9))
	b("*Tusk1", "Head", v(5, -2.4, -3.4), v(1, 1, 1), v(8, 0, 10), v(5.2, -2.9, -4.6), v(6.8, -5.2, -5.2))
	b("*Tusk2", "*Tusk1", v(7.6, -6.8, -5.5), v(0, 1, 1.5), v(0, 0, 6), v(9.2, -7, -5.8))
	b("*Tusk3", "*Tusk2", v(10.9, -6.8, -6), v(0, 1, 2), v(0, 0, -6), v(11.2, -4.4, -6.2))
	b("*Tusk4", "*Tusk3", v(11.4, -2, -6.3), v(0, 1, 3), v(0, 0, -8), v(11.3, -0.7, -6.4), v(10.9, 1.4, -6.5))
	b("HoodTail", "Head", v(0, 9.6, 7.6), v(3, 4, 0), v(14, 0, 0), v(0, 9.4, 9))
	b("HoodTip", "HoodTail", v(0, 9, 10.4), v(5, 8, 0), v(18, 0, 0), v(0, 8.4, 12))
	b("*HoodSide", "Head", v(8.3, -3.6, 3.2), v(4, 0, 4), v(0, 0, 18), v(8.4, -5.4, 3.2))
	b("*HoodEye", "Head", v(9.2, 3.4, 2.8), v(6, 0, 0), v(90, 0, 0), v(9.25, 3.4, 2.8), v(9.5, 3.4, 2.8))
	b("*HeadQuill", "Head", v(3.1, 11, 1), v(2, 0, 2), v(-10, 0, -16), v(3.6, 12.6, 1))
	b("*HeadQuillSide", "Head", v(5.8, 10.2, 3.6), v(2, 0, 2), v(-10, 0, -18), v(6.6, 11.4, 3.6))
	b("HeadQuillTop", "Head", v(0, 11.6, 1), v(3, 0, 2), v(-18, 0, 0), v(0, 13.8, 1), v(0, 16.7, 1))
	for k = 0, 3 do
		local x, z = 10.4 - k * 0.7, -5 + k * 4
		b("*Rib" .. k, "Torso", v(x, 6, z), v(0, 0, 1.5), v(0, 0, 22 - 3 * k), v(x, 0.2, z))
		b("*RibTip" .. k, "*Rib" .. k, v(x, -5.6, z), v(0, 0, 2), v(0, 0, 26), v(x - 2.4, -5.6, z))
	end
	b("Fire", "Torso", v(0, -6, 1), v(4, 10, 4), v(0, 45, 0), v(0, -3, 1), v(0, -3.6, 1))
	b("FireTip", "Fire", v(0, 0, 1), v(9, 20, 9), v(0, 60, 0), v(0, 1.2, 1))
	for k, p in { v(0, 10, -5), v(0, 10.8, -1.6), v(0, 11.4, 1.8), v(0, 10.8, 5.2), v(0, 10, 8.4) } do
		local at = v(0, 7.8, p.Z)
		if k == 3 then
			b("Quill3", "Torso", at, v(3, 0, 2), v(-16, 0, 0), p, v(0, 15.6, 2.5))
		else
			b("Quill" .. k, "Torso", at, v(3, 0, 2), v(-16, 0, 0), p)
		end
	end
	b("*Cape", "Torso", v(5.6, 5, 9.2), v(0, 7, 2), v(0, -10, 14), v(11.2, 6.6, 9.2), v(12, 7.6, 9.2))
	b("*CapeTop", "*Cape", v(7.6, 11, 9.2), v(0, 3, 2), v(0, 0, 8), v(13.2, 12.6, 9.2))
	b("*CapeLow", "Torso", v(4.4, -1, 9.4), v(0, 8, 2), v(0, -10, 16), v(8.4, -2.8, 9.4), v(8.8, -3, 9.4))
	b("Train1", "Torso", v(0, -4, 8.6), v(1, 4, 0), v(4, 0, 0), v(0, -4.6, 11))
	b("Train2", "Train1", v(0, -5.6, 13.4), v(1, 7, 0), v(4, 0, 0), v(0, -6, 16))
	b("Train3", "Train2", v(0, -6.6, 18.8), v(1, 9, 0), v(4, 0, 0), v(0, -6.8, 21), v(0, -6.8, 24))
	b("*ShoulderCape", "*Shoulder", v(3.6, 3, 0), v(0, 0, 4), v(0, 0, 26), v(3.9, 0.8, 0), v(4.5, 0.8, 0))
	b("*ShoulderQuill", "*Shoulder", v(0.4, 3.4, 0), v(3, 0, 3), v(0, 0, -20), v(0.4, 4.5, 0))
	b("LeftQuill1", "LeftForearm", v(0, 1.6, -0.6), v(3, 0, 0), v(22, 0, 0), v(0, 2.2, -1))
	b("LeftQuill2", "LeftForearm", v(0, 1.7, -4.6), v(3, 0, 0), v(22, 0, 0), v(0, 2.4, -5))
	b("ArmFlame", "RightUpperArm", v(0, 2, -6.6), v(4, 6, 0), v(22, 0, 0), v(0, 2.5, -5))
	for k, p in { v(0, 2.3, 3.4), v(0, 2.5, -0.8), v(0, 2.7, -5) } do
		b("Feather" .. k, "RightForearm", p + v(0, -0.5, -2), v(-4, 5, 0), v(-26, 0, 0), p)
	end
	fingers(b, bones, "*", 1.8, v(0, 0.5, -1.2), v(0, -0.85, -2.1), v(3, -0.6, 0.6))
end

do -- Zone 5 : Bélier des cimes
	local b, bones = skeleton(5)
	b("Jaw", "Head", v(0, -4.8, 0.8), NONE, NONE, v(0, -6, -3.4), v(2.6, -4.6, -7.4), v(-2.6, -4.6, -7.4))
	b("Beard", "Jaw", v(0, -6.9, -6), v(7, 0, 5), v(-22, 0, 0), v(0, -8.6, -6))
	b("*Beard1", "Jaw", v(1.5, -6.9, -5.9), v(7, 0, 5), v(-20, 0, 6), v(1.5, -8.2, -5.9))
	b("*Beard2", "Jaw", v(2.9, -6.9, -5.8), v(7, 0, 5), v(-18, 0, 10), v(2.9, -7.8, -5.8))
	b("*Brow", "Head", v(1, 3.5, -4.8), NONE, NONE, v(3.7, 4.3, -5.1))
	b("*Pupil", "Head", v(2.8, 1.8, -5.1), NONE, NONE, v(2.8, 1.8, -5.1))
	b(
		"Snout", "Head", v(0, -0.6, -3), v(1, 0, 0), v(8, 0, 0), v(0, 1, -5.4), v(0, -0.6, -6), v(0, -2.4, -6), v(0, 0.5, -6), v(0, -3.7, -8),
		v(1.25, -3.7, -8), v(-1.25, -3.7, -8), v(2.5, -3.7, -7.8), v(-2.5, -3.7, -7.8)
	)
	b("Nose", "Snout", v(0, -0.2, -8.5), v(3, 0, 0), v(10, 0, 0), v(0, -0.2, -8.9), v(1.9, -0.3, -8.85), v(-1.9, -0.3, -8.85))
	b("Gong", "Head", v(0, 9.8, -4.8), v(1.5, 0, 0), v(0, 0, 0), v(0, 6.8, -5), v(0, 6.8, -5.4), v(0, 6.8, -5.7))
	b("*Horn1", "Head", v(3, 6.8, 2.2), v(0, 0.6, 0.6), v(0, 5, -5), v(4.97, 8.63, 2.2), v(8.82, 9.86, 1.6))
	b("*Horn2", "*Horn1", v(10.6, 9.3, 1.3), v(0, 0.8, 0.8), v(0, 5, -4), v(12.16, 8.24, 1), v(13.36, 5.06, 0.4))
	b("*Horn3", "*Horn2", v(12.9, 3.4, 0.1), v(0, 1, 1), v(0, 6, -3), v(12.15, 2.23, -0.2), v(9.61, 1.15, -0.8))
	b("*Horn4", "*Horn3", v(8.3, 1.4, -1.1), v(0, 1.2, 1), v(0, 7, 0), v(7.33, 2.03, -1.4), v(6.46, 3.97, -2))
	b("*Horn5", "*Horn4", v(6.7, 4.9, -2.3), v(0, 1.5, 1), v(0, 8, 0), v(7.09, 5.66, -2.6), v(8.46, 6.25, -3.2), v(9.55, 5.78, -3.8))
	for k, y in { [0] = 10, [1] = 10.41, [2] = 11.62 } do
		local star = if k == 0 then "" else "*"
		b(star .. "Plank" .. k, "Head", v(2.6 * k, y, 1), v(3, 0, 2), v(10, 0, 0), v(2.6 * k, y, 1), v(2.6 * k, y + 2, -0.7))
		b(star .. "Flag" .. k, star .. "Plank" .. k, v(2.6 * k, y + 1.9, -0.8), v(14, 0, 4), v(45, 0, 0), v(2.6 * k, y + 1, -0.9))
	end
	b("*Ear", "Head", v(5.8, -1.1, 1.6), v(2, 4, 6), v(0, 10, 28), v(7.4, -1.8, 1.6))
	b("ChestGong", "Torso", v(0, 4.4, -6.2), v(0.6, 0, 0), v(0, 0, 0), v(0, -1, -6.4), v(0, -1, -6.58), v(0, -1, -6.69))
	b("Peak1", "Torso", v(0, 11.8, 3), v(0.5, 0, 0.5), v(-2, 0, 0), v(0, 14.6, 3))
	b("Peak2", "Peak1", v(0, 17.4, 3.2), v(0.8, 0.6, 0.8), v(-3, 0, 0), v(0, 19.6, 3.2), v(2.8, 20.6, -0.3), v(-2.8, 20.6, -0.3))
	b("Peak3", "Peak2", v(0, 21.7, 3.4), v(1, 1, 1), v(-4, 0, 0), v(0, 23.6, 3.4))
	b("Peak4", "Peak3", v(0, 25.5, 3.6), v(1.5, 2, 1.5), v(-5, 0, 0), v(0, 27.2, 3.6))
	b("*Tree1", "Torso", v(7.4, 8.1, -2.6), v(2, 0, 3), v(0, 0, -10), v(7.4, 9.4, -2.6))
	b("*Tree2", "*Tree1", v(7.4, 10.6, -2.6), v(2, 4, 3), v(0, 0, -8), v(7.4, 11.8, -2.6))
	b("*Tree3", "*Tree2", v(7.4, 12.9, -2.6), v(3, 4, 4), v(0, 0, -8), v(7.4, 13.8, -2.6))
	b("Rump", "Torso", v(0, -3.8, 6.8), v(0.6, 2, 0), v(3, 0, 0), v(0, -3.8, 9.8))
	b("Tail", "Rump", v(0, -2.8, 12.4), v(4, 12, 0), v(20, 0, 0), v(0, -2.8, 14))
	b("*Crystal1", "*Shoulder", v(0.2, 3.6, 0), v(1, 0, 1), v(0, 0, -8), v(0.6, 5.8, 0))
	b("*Crystal2", "*Shoulder", v(2.2, 3.6, -1.6), v(1, 0, 1), v(0, 0, -16), v(2.8, 4.9, -1.6))
	b("*Crystal3", "*Shoulder", v(-0.5, 3.6, 1.8), v(1, 0, 1), v(0, 0, 14), v(-0.8, 4.7, 1.8))
	b("*Sleeve1", "*Forearm", v(0, 0, 5.8), v(2, 2, 0), v(3, 0, 0), v(0, 0, 4.4))
	b("*Sleeve2", "*Forearm", v(0, 0, 3), v(2, 2, 0), v(4, 0, 0), v(0, 0, 1.5))
	b("*Sleeve3", "*Forearm", v(0, 0, 0.1), v(3, 3, 0), v(5, 0, 0), v(0, 0, -1.4))
	b("*Sleeve4", "*Forearm", v(0, 0, -2.8), v(3, 3, 0), v(5, 0, 0), v(0, 0, -4.3))
	b("*Sleeve5", "*Forearm", v(0, 0, -5.8), v(2, 2, 4), v(5, 0, 0), v(0, 0, -6.6), v(0, 2.6, -6.4))
	fingers(b, bones, "Left", -1.8, v(0, 0.5, -1.2), v(0, -0.85, -2.1), v(-3, -0.6, 0.6))
	b("Mallet", "RightHand", v(0, 0.4, 2.6), v(1, 0, 2), v(0, 0, 0), v(0, 0.4, 0.2), v(-2.2, 0.4, 0.2), v(2.2, 0.4, 0.2), v(3.2, 0.4, 0.2), v(-2.95, 0.4, 0.2), v(0, 2.8, 0.2))
end

do -- Zone 6 : Ours des cascades
	local b, bones = skeleton(6)
	b("Jaw", "Head", v(0, -4.9, 3), NONE, NONE, v(0, -5.7, -0.6), v(0, -5.6, -6.4), v(1.9, -4.1, -7.5), v(-1.9, -4.1, -7.5))
	b("Tongue", "Jaw", v(0, -4.6, -2.4), v(4, 3, 0), v(8, 0, 0), v(0, -4.5, -4.6))
	b("*Brow", "Head", v(1, 3.4, -5), NONE, NONE, v(3.7, 4.1, -5.3))
	b("*Pupil", "Head", v(3, 1.5, -5.45), NONE, NONE, v(3, 1.5, -5.45), v(3.9, 2.3, -5.45))
	b("Snout", "Head", v(0, 0, -4), v(1, 0, 0), v(8, 0, 0), v(0, -0.6, -6.6), v(0, 1.6, -5.8), v(2.3, -3.3, -8.4), v(-2.3, -3.3, -8.4), v(0.8, -2.9, -8.8), v(-0.8, -2.9, -8.8))
	b("Nose", "Snout", v(0, 1.2, -8.6), v(4, 2, 0), v(12, 0, 0), v(0, 0.9, -9.3), v(0.7, 1.4, -9.95))
	b("*Ear", "Head", v(5.8, 5.6, 1), v(3, 4, 4), v(14, 0, -14), v(6.6, 7.6, 1), v(6.6, 7.6, -0.4), v(6.6, 10.4, 1))
	b("*Mane1", "Head", v(6.4, 2, -1.6), v(0, 3, 3), v(0, 10, 18), v(7.3, -0.6, -1.6))
	b("*Mane2", "Head", v(6.8, 0.8, 1.6), v(0, 3, 4), v(0, 10, 22), v(8.3, -2.2, 1.6))
	b("*Mane3", "Head", v(5.4, -3.2, -1.4), v(0, 3, 4), v(0, 10, 20), v(6.2, -5, -1.4))
	b("*Mane4", "Head", v(7, 1.6, 2.4), v(0, 3, 3), v(0, 8, -16), v(8.6, 3.4, 2.4))
	b("Crown", "Head", v(0, 6.6, -2.8), v(1, 0, 1), v(-8, 0, 0), v(0, 9, -2.8))
	b("*Crown", "Head", v(2, 6.6, -2.6), v(1, 0, 1), v(0, 0, -16), v(2.1, 7.9, -2.6))
	b("Rune", "Head", v(0, 6.1, -4.9), v(0, 0, 12), v(0, 0, 90), v(0, 6.1, -4.9))
	-- Éventail : 7 plumes de 3 os, repliées vers l'arrière ; il s'ouvre quand l'ours rugit.
	b("Fan", "Head", v(0, 3.4, 4.6), v(1.5, 0, 0), v(-24, 0, 0), v(0, 4.2, 6.4))
	for k = 0, 3 do
		local star = if k == 0 then "" else "*"
		local angle, tilt, length = math.rad(9 * k), math.rad(28), 14.5 - 0.9 * k
		local function at(r: number, depth: number): Vector3
			local up = math.cos(angle) * r * length
			return v(math.sin(angle) * r * length, 3.4 + up * math.cos(tilt) - depth * math.sin(tilt), 4.6 + 0.45 * k + up * math.sin(tilt) + depth * math.cos(tilt))
		end
		local n = "Feather" .. k
		b(star .. n .. "A", "Fan", at(0, 0), v(0, 0, 1), v(0, 9.4 * k, -17.7 * k), at(0.36, 0))
		b(star .. n .. "B", star .. n .. "A", at(0.5, 0), v(3, 0, 1), v(-5, 0, 0), at(0.7, 0), at(0.76, -0.6), at(0.76, -0.95))
		b(star .. n .. "C", star .. n .. "B", at(0.89, 0), v(5, 0, 2), v(-10, 0, 0), at(0.98, 0))
	end
	b("*Bib", "Torso", v(4.2, 8, -5), v(3, 0, 2), v(-12, 0, 8), v(4.6, 6.6, -5.6))
	b("Bib", "Torso", v(0, 8, -5), v(3, 0, 0), v(-12, 0, 0), v(0, 6, -5.8))
	b("*Tuft1", "Torso", v(8, -3.4, -5.6), v(3, 0, 3), v(-8, 0, 12), v(8.6, -5.4, -5.9))
	b("*Tuft2", "Torso", v(4.8, -5.4, -5.6), v(3, 0, 3), v(-8, 0, 8), v(5, -7, -5.8))
	b("*Tuft3", "Torso", v(10, 1, -5.2), v(2, 0, 3), v(0, 0, 12), v(10.4, -1.4, -5.4))
	b("RayBurst", "Torso", v(0, -0.6, -5.6), NONE, NONE, v(0, -0.6, -5.6))
	for k, c in { v(0, 10.2, 4.2), v(3.4, 8.7, 2.6), v(-3.6, 9.1, 3.4), v(2.1, 8.6, 7.2), v(-2.1, 8, 7.4) } do
		local size, turn = ({ 19, 15, 16, 15, 14 })[k], math.rad(({ 0, -16, 15, -9, 10 })[k])
		local d = size / 2 + 0.8
		b("CrystalBurst" .. k, "Torso", v(c.X, 8.6, c.Z), v(0.5, 0, 0.5), NONE, c, c + v(-math.sin(turn) * d, math.cos(turn) * d, 0))
	end
	b("Rump", "Torso", v(0, -2, 6.8), v(0.6, 2, 0), v(3, 0, 0), v(0, -3, 10), v(0, 2.1, 10))
	b("Tail", "Rump", v(0, 0.6, 13), v(6, 14, 0), v(24, 0, 0), v(0, 0.6, 14.4))
	b("LeftFalls", "LeftShoulder", v(-0.6, 5.6, -4), v(1.5, 0, 1.5), v(-5, 0, 0), v(-0.6, 3, -4), v(-0.2, 2.4, -4.5))
	b("LeftSpiral", "LeftShoulder", v(-3.8, -0.4, 0.4), v(0, 0, 0), v(40, 0, 0), v(-3.8, 2.6, 0), v(-3.8, 0, 2.6), v(-3.8, -2.4, -0.4), v(-3.8, -0.6, -2.6), v(-3.8, 0.8, -1), v(-3.8, -0.4, 0.4))
	b("LeftShard1", "LeftShoulder", v(1.6, 5.6, 1), v(1, 0, 1), v(0, 0, -12), v(1.6, 7.2, 1))
	b("LeftShard2", "LeftShoulder", v(-1.4, 5.6, 1.6), v(1, 0, 1), v(0, 0, 14), v(-1.4, 6.9, 1.6))
	b("RightShard1", "RightShoulder", v(1.2, 4.2, 0.4), v(1, 0, 1), v(0, 0, -14), v(1.4, 6, 0.4))
	b("RightShard2", "RightShoulder", v(-0.8, 4.2, -1.4), v(1, 0, 1), v(0, 0, 14), v(-0.9, 5.5, -1.4))
	b("LeftLeaf1", "LeftForearm", v(0, 0.6, -1.6), v(0, 0, 4), v(0, 0, 10), v(0, 0.6, -2.6))
	b("LeftLeaf2", "LeftForearm", v(0, 0.6, -4), v(0, 0, 5), v(0, 0, -12), v(0, 0.6, -5.2))
	for k, z in { -6, -3.6, -1, 1.6, 4.2, 6.6 } do -- l'eau ondule le long du bras
		b("RightUpperWave" .. k, "RightUpperArm", v(0, 0, z), v(2, 2, 10), v(0, 0, 20), v(0, 0, z))
	end
	for k, z in { 5.6, 3, 0.4, -2.2, -4.6, -7 } do
		b("RightWave" .. k, "RightForearm", v(0, 0, z), v(2, 2, 10), v(0, 0, 20), v(0, 0, z))
	end
	fingers(b, bones, "*", 1.8, v(0, 0.5, -1.2), v(0, -0.85, -2.1), v(-3, -0.6, 0.6))
end

do -- Zone 7 : Yéti des avalanches (écrit par art/guardians/snow_yeti_guardian.py)
	local b, bones = skeleton(7)
	b("*Pupil", "Head", v(2.5, 1.4, -6.1), NONE, NONE, v(2.5, 1.4, -6.1), v(3.5, 2.2, -6.1))
	b("*Brow", "Head", v(1, 3.6, -5.6), NONE, NONE, v(3.2, 4, -5.8))
	b("Snout", "Head", v(0, -0.4, -5.2), v(1, 0, 0), v(8, 0, 0), v(0, -1, -6.4), v(0, 1, -5.9), v(2.3, -3.4, -7), v(-2.3, -3.4, -7), v(0.8, -3, -7.4), v(-0.8, -3, -7.4))
	b("Nose", "Snout", v(0, 0.2, -7.4), v(4, 2, 0), v(12, 0, 0), v(0, 0.2, -7.9), v(0.6, 0.6, -8.35))
	b("Jaw", "Head", v(0, -4.9, 3), NONE, NONE, v(0, -5.7, -0.6), v(0, -5.6, -6), v(1.9, -4.2, -7.2), v(-1.9, -4.2, -7.2))
	b("Tongue", "Jaw", v(0, -4.6, -2.2), v(4, 3, 0), v(8, 0, 0), v(0, -4.5, -4.4))
	b("Beard1", "Jaw", v(0, -6.6, -6.2), v(6, 0, 5), v(-20, 0, 0), v(0, -7.4, -6.2))
	b("Beard2", "Beard1", v(0, -8.2, -6.2), v(8, 0, 6), v(-14, 0, 0), v(0, -8.9, -6.2))
	b("Beard3", "Beard2", v(0, -9.6, -6.2), v(10, 0, 8), v(-10, 0, 0), v(0, -10.1, -6.2))
	b("*Cheek", "Head", v(6, 2.4, -1.6), v(0, 0, 3), v(0, 0, 10), v(6.6, -0.8, -1.6))
	b("*Shag", "Head", v(6.8, 0, 1.4), v(0, 0, 4), v(0, 0, 14), v(7.4, -3.6, 1.4))
	b("Tuft", "Head", v(0, 6.6, 1), v(2, 0, 3), v(-8, 0, 0), v(0, 7.3, 1), v(0, 8.5, 0.2))
	b("*AntlerBase", "Head", v(4.6, 5.4, 0.6), v(1, 0, 1), v(0, 0, -8), v(4.6, 7, 0.6))
	b("*Palm", "*AntlerBase", v(5.2, 9, 0.6), v(0, 0, 1.5), v(0, 0, -6), v(8.4, 9.4, 0.6), v(8.4, 10.35, 0.6))
	b("*Tine1", "*Palm", v(6.2, 10.2, 0.6), v(2, 0, 2), v(0, 0, -5), v(6.2, 12, 0.6))
	b("*Tine2", "*Palm", v(8.6, 10.2, 0.6), v(2, 0, 2), v(0, 0, -5), v(8.6, 12.4, 0.6))
	b("*Tine3", "*Palm", v(11, 10.2, 0.6), v(2, 0, 2), v(0, 0, -5), v(11, 11.7, 0.6))
	b("*TineTip", "*Tine2", v(8.6, 14.6, 0.6), v(3, 0, 3), v(0, 0, -8), v(8.6, 15.05, 0.6))
	b("*Drip1", "*Palm", v(6.6, 8.6, -1.2), v(5, 0, 5), v(16, 0, 0), v(6.6, 7.6, -1.2))
	b("*Drip2", "*Palm", v(8.8, 8.6, -1.2), v(5, 0, 5), v(16, 0, 0), v(8.8, 7.2, -1.2), v(8.8, 5.6, -1.2))
	b("*Drip3", "*Palm", v(10.8, 8.6, -1.2), v(5, 0, 5), v(16, 0, 0), v(10.8, 7.7, -1.2))
	b("*Tuft1", "Torso", v(8, -3.4, -5.6), v(3, 0, 3), v(-8, 0, 12), v(8.4, -5.2, -6))
	b("*Tuft2", "Torso", v(4.8, -5.4, -5.6), v(3, 0, 3), v(-8, 0, 8), v(4.8, -7, -5.8))
	b("*Tuft3", "Torso", v(10, 1, -5.2), v(2, 0, 3), v(0, 0, 12), v(10.4, -1.2, -5.4))
	b("Peak1", "Torso", v(0, 6, 8), v(0.4, 0, 0.4), NONE, v(0, 8, 8), v(4.6, 7.4, 6.5), v(-4.6, 7.4, 6.5), v(0, 10.3, 8))
	b("Peak2", "Peak1", v(0, 10.3, 8.4), v(0.6, 0, 0.6), NONE, v(0, 11.9, 8.4), v(0, 13.8, 8.4))
	b("Peak3", "Peak2", v(0, 14, 8.6), v(0.8, 0, 0.8), NONE, v(0, 15.4, 8.6), v(0, 17.2, 8.6))
	b("Wisp", "Peak3", v(0, 17.8, 9), v(4, 8, 4), v(0, 12, 0), v(0, 18, 10.2))
	b("*Tree", "Torso", v(8.6, 5.9, 6.6), v(2, 0, 2), v(0, 0, -6), v(8.6, 6.7, 6.6), v(8.6, 8.4, 6.6), v(8.6, 9.5, 6.6))
	b("*TreeTop", "*Tree", v(8.6, 9.6, 6.6), v(4, 0, 4), v(0, 0, -8), v(8.6, 10.6, 6.6), v(8.6, 11.7, 6.6), v(8.6, 12.8, 6.6), v(8.6, 14.2, 6.6))
	b("*Ribbon1A", "Torso", v(1.8, 5.7, 2.6), v(2, 0, 2), v(-10, 0, -8), v(1.8, 7, 2.6))
	b("*Ribbon1B", "*Ribbon1A", v(2.25, 8.3, 3.1), v(6, 0, 4), v(-8, 0, -6), v(2.25, 9.6, 3.1))
	b("*Ribbon1C", "*Ribbon1B", v(2.2, 10.9, 3.6), v(6, 0, 4), v(-8, 0, -6), v(2.2, 12.2, 3.6))
	b("*Ribbon1D", "*Ribbon1C", v(1.72, 13.5, 4.1), v(6, 0, 4), v(-8, 0, -6), v(1.72, 14.8, 4.1))
	b("*Ribbon1E", "*Ribbon1D", v(1.32, 16.1, 4.6), v(6, 0, 4), v(-8, 0, -6), v(1.32, 17.4, 4.6))
	b("*Ribbon2A", "Torso", v(5.02, 5.7, 0.8), v(2, 0, 2), v(-10, 0, -14), v(5.02, 7, 0.8))
	b("*Ribbon2B", "*Ribbon2A", v(5.03, 8.3, 1.3), v(6, 0, 4), v(-8, 0, -6), v(5.03, 9.6, 1.3))
	b("*Ribbon2C", "*Ribbon2B", v(4.57, 10.9, 1.8), v(6, 0, 4), v(-8, 0, -6), v(4.57, 12.2, 1.8))
	b("*Ribbon2D", "*Ribbon2C", v(4.14, 13.5, 2.3), v(6, 0, 4), v(-8, 0, -6), v(4.14, 14.8, 2.3))
	b("*Ribbon2E", "*Ribbon2D", v(4.21, 16.1, 2.8), v(6, 0, 4), v(-8, 0, -6), v(4.21, 17.4, 2.8))
	b("*Ribbon3A", "Torso", v(7.65, 5.7, 0.4), v(2, 0, 2), v(-10, 0, -20), v(7.65, 7, 0.4))
	b("*Ribbon3B", "*Ribbon3A", v(7.22, 8.3, 0.9), v(6, 0, 4), v(-8, 0, -6), v(7.22, 9.6, 0.9))
	b("*Ribbon3C", "*Ribbon3B", v(6.76, 10.9, 1.4), v(6, 0, 4), v(-8, 0, -6), v(6.76, 12.2, 1.4))
	b("*Ribbon3D", "*Ribbon3C", v(6.78, 13.5, 1.9), v(6, 0, 4), v(-8, 0, -6), v(6.78, 14.8, 1.9))
	b("*Ribbon3E", "*Ribbon3D", v(7.26, 16.1, 2.4), v(6, 0, 4), v(-8, 0, -6), v(7.26, 17.4, 2.4))
	b("*Ribbon4A", "Torso", v(9.87, 5.7, 0.2), v(2, 0, 2), v(-10, 0, -26), v(9.87, 7, 0.2))
	b("*Ribbon4B", "*Ribbon4A", v(9.39, 8.3, 0.7), v(6, 0, 4), v(-8, 0, -6), v(9.39, 9.6, 0.7))
	b("*Ribbon4C", "*Ribbon4B", v(9.36, 10.9, 1.2), v(6, 0, 4), v(-8, 0, -6), v(9.36, 12.2, 1.2))
	b("*Ribbon4D", "*Ribbon4C", v(9.81, 13.5, 1.7), v(6, 0, 4), v(-8, 0, -6), v(9.81, 14.8, 1.7))
	b("*Ribbon4E", "*Ribbon4D", v(10.25, 16.1, 2.2), v(6, 0, 4), v(-8, 0, -6), v(10.25, 17.4, 2.2))
	b("Rump", "Torso", v(0, -2, 6.8), v(0.6, 2, 0), v(3, 0, 0), v(0, -3, 9.4))
	b("Tail", "Rump", v(0, 0.4, 11.4), v(6, 14, 0), v(24, 0, 0), v(0, 0.4, 12.6))
	b("*ShoulderTree", "*Shoulder", v(0.6, 4.8, 0.6), v(2, 0, 2), v(0, 0, -6), v(0.6, 5.28, 0.6), v(0.6, 6.3, 0.6), v(0.6, 6.96, 0.6))
	b("*ShoulderTreeTop", "*ShoulderTree", v(0.6, 7, 0.6), v(4, 0, 4), v(0, 0, -8), v(0.6, 7.62, 0.6), v(0.6, 8.28, 0.6), v(0.6, 8.94, 0.6), v(0.6, 9.78, 0.6))
	b("*ShoulderIcicle1", "*Shoulder", v(2.4, -3.7, -2.4), v(6, 0, 6), v(14, 0, 0), v(2.4, -4.5, -2.4))
	b("*ShoulderIcicle2", "*Shoulder", v(3.3, -3.7, 0), v(6, 0, 6), v(14, 0, 0), v(3.3, -4.8, 0))
	b("*ShoulderIcicle3", "*Shoulder", v(2.4, -3.7, 2.4), v(6, 0, 6), v(14, 0, 0), v(2.4, -4.4, 2.4))
	b("*SwirlA", "*Forearm", v(0, 0, -2.4), v(0, 0, 25), v(0, 0, 90), v(0, 2.45, -2.4), v(2.55, 0.3, -2.4), v(0, -2.45, -2.4), v(-2.55, -0.3, -2.4), v(2.55, 1.9, -3.3))
	b("*SwirlB", "*Forearm", v(0, 0, 3), v(0, 0, 25), v(0, 0, 90), v(0, 2.45, 3), v(2.55, 0.3, 3), v(0, -2.45, 3), v(-2.55, -0.3, 3), v(2.55, 1.9, 2.1))
	fingers(b, bones, "*", 1.8, v(0, 0.5, -1.2), v(0, -0.85, -2.1), v(-3, -0.6, 0.6))
end

do -- Zone 8 : Prédateur du givre (écrit par art/guardians/ice_predator_guardian.py)
	local b, bones = skeleton(8)
	b("*Pupil", "Head", v(2.6, 1.6, -6.25), NONE, NONE, v(2.6, 1.6, -6.25), v(3.6, 2.3, -6.25))
	b("*Brow", "Head", v(1, 3.6, -5.7), NONE, NONE, v(3.2, 3.9, -5.9))
	b("Snout", "Head", v(0, -0.4, -5.4), v(1, 0, 0), v(8, 0, 0), v(0, -0.6, -6.8), v(0, 1.4, -6.2), v(2.4, -1, -8.05), v(-2.4, -1, -8.05), v(2.6, -0.4, -8.05), v(-2.6, -0.4, -8.05))
	b("Nose", "Snout", v(0, 0.4, -8.2), v(4, 2, 0), v(12, 0, 0), v(0, 0.5, -8.6), v(0.6, 0.9, -9.05))
	b("RightSaber", "Snout", v(2.2, -2, -7), v(2, 0, 0), v(-6, 0, 0), v(2.2, -2.3, -7), v(2.2, -4.6, -7), v(2.2, -7.4, -7))
	b("LeftSaber", "Snout", v(-2.2, -2, -7), v(2, 0, 0), v(-6, 0, 0), v(-2.2, -2.3, -7), v(-2.2, -4.6, -7), v(-2.2, -7.4, -7))
	b("Jaw", "Head", v(0, -4.9, 3), NONE, NONE, v(0, -5.7, -0.6), v(0, -5.6, -6), v(1.2, -4.3, -7.3), v(-1.2, -4.3, -7.3))
	b("Tongue", "Jaw", v(0, -4.6, -2.2), v(4, 3, 0), v(8, 0, 0), v(0, -4.5, -4.4))
	b("Chin1", "Jaw", v(0, -6.6, -6.2), v(6, 0, 5), v(-20, 0, 0), v(0, -7.3, -6.2))
	b("Chin2", "Chin1", v(0, -8, -6.2), v(8, 0, 6), v(-14, 0, 0), v(0, -8.5, -6.2))
	b("Chin3", "Chin2", v(0, -9, -6.2), v(10, 0, 8), v(-10, 0, 0), v(0, -9.5, -6.2))
	b("*Cheek", "Head", v(6, 2.4, -1.6), v(0, 0, 3), v(0, 0, 10), v(6.6, -0.6, -1.6), v(7.7, -0.2, -1.6))
	b("*Pendant1", "*Cheek", v(6.8, -3.6, -3.2), v(6, 0, 6), v(14, 0, 0), v(6.8, -4.4, -3.2), v(6.8, -5.7, -3.2))
	b("*Pendant2", "*Cheek", v(6.8, -3.6, 0), v(6, 0, 6), v(14, 0, 0), v(6.8, -4.8, 0), v(6.8, -6.5, 0))
	b("*Ear", "Head", v(4.6, 6, 2), v(2, 0, 3), v(0, 0, -10), v(4.9, 7.2, 2), v(4.9, 7.2, 1.05))
	b("Crown", "Head", v(0, 6.2, 0.4), v(0.5, 0, 0.5), NONE, v(0, 6.6, 0.4), v(0, 6.6, -2.95))
	b("CrownSpire1", "Crown", v(0, 7, -2.2), v(2, 0, 2), v(-4, 0, 0), v(0, 9.2, -2.2), v(0, 11.8, -2.2))
	b("CrownSpire2", "Crown", v(2.6, 7, -1.8), v(2, 0, 2), v(-4, 0, 0), v(2.6, 8.6, -1.8), v(2.6, 10.6, -1.8))
	b("CrownSpire3", "Crown", v(-2.6, 7, -1.8), v(2, 0, 2), v(-4, 0, 0), v(-2.6, 8.6, -1.8), v(-2.6, 10.6, -1.8))
	b("CrownSpire4", "Crown", v(1.6, 7, 2.4), v(2, 0, 2), v(-4, 0, 0), v(1.6, 8.2, 2.4), v(1.6, 9.8, 2.4))
	b("CrownSpire5", "Crown", v(-1.6, 7, 2.4), v(2, 0, 2), v(-4, 0, 0), v(-1.6, 8.2, 2.4), v(-1.6, 9.8, 2.4))
	b("Dial", "Head", v(0, 9.6, 5.4), v(0, 0, 2), v(0, 0, 20), v(0, 13.2, 5.4), v(1.8, 12.72, 5.4), v(3.12, 11.4, 5.4), v(3.6, 9.6, 5.4), v(3.12, 7.8, 5.4), v(1.8, 6.48, 5.4), v(0, 6, 5.4), v(-1.8, 6.48, 5.4), v(-3.12, 7.8, 5.4), v(-3.6, 9.6, 5.4), v(-3.12, 11.4, 5.4), v(-1.8, 12.72, 5.4), v(0, 9.6, 5.2))
	b("HandLong", "Dial", v(0, 9.6, 5), v(0, 0, 30), v(0, 0, 160), v(0, 11.1, 5.05))
	b("HandShort", "Dial", v(0, 9.6, 4.95), v(0, 0, 14), v(0, 0, -90), v(1, 9.6, 5))
	b("Hourglass", "Torso", v(0, 0, -6.6), v(0, 0, 2), v(0, 0, 180), v(0, 3.6, -6.6), v(0, -3.6, -6.6), v(0, 1.9, -6.5), v(0, -1.9, -6.5), v(0, 0, -6.5), v(0, 2.4, -6.82), v(0, -2.6, -6.82), v(0, 0, -6.82))
	b("*Drape1", "Torso", v(11.4, 1, -3), v(2, 0, 2), v(0, 0, 8), v(11.4, -2.4, -3), v(11.45, -6.2, -3), v(11.8, -2, -3))
	b("*Drape2", "Torso", v(11.4, 1, 2.6), v(2, 0, 2), v(0, 0, 8), v(11.4, -2.4, 2.6), v(11.45, -6.2, 2.6), v(11.8, -2, 2.6))
	b("Rump", "Torso", v(0, -2, 6.8), v(0.6, 2, 0), v(3, 0, 0), v(0, -3, 9.4), v(0, 1.6, 9.4))
	b("Tail1", "Rump", v(0, 0.6, 11.2), v(6, 12, 0), v(16, 0, 0), v(0, 0.6, 12.4), v(1.7, 0.6, 12.4), v(-1.7, 0.6, 12.4))
	b("Tail2", "Tail1", v(0, 0.88, 13.68), v(4, 8, 0), v(6, 0, 0), v(0, 0.88, 14.88), v(1.61, 0.88, 14.88), v(-1.61, 0.88, 14.88))
	b("Tail3", "Tail2", v(0, 1.72, 15.92), v(4, 8, 0), v(6, 0, 0), v(0, 1.72, 17.12), v(1.52, 1.72, 17.12), v(-1.52, 1.72, 17.12))
	b("Tail4", "Tail3", v(0, 3.12, 17.92), v(4, 8, 0), v(6, 0, 0), v(0, 3.12, 19.12), v(1.43, 3.12, 19.12), v(-1.43, 3.12, 19.12))
	b("Tail5", "Tail4", v(0, 5.08, 19.68), v(4, 8, 0), v(6, 0, 0), v(0, 5.08, 20.88), v(1.34, 5.08, 20.88), v(-1.34, 5.08, 20.88))
	b("Tail6", "Tail5", v(0, 7.6, 21.2), v(4, 8, 0), v(6, 0, 0), v(0, 7.6, 22.4), v(1.25, 7.6, 22.4), v(-1.25, 7.6, 22.4))
	b("TailHand", "Tail6", v(0, 7.6, 23.6), v(6, 6, 0), v(-20, 0, 0), v(0, 7.6, 25.4), v(0, 7.6, 27.3))
	b("*ShoulderPendant1", "*Shoulder", v(2.4, -3.7, -2.4), v(6, 0, 6), v(14, 0, 0), v(2.4, -4.5, -2.4), v(2.4, -5.8, -2.4))
	b("*ShoulderPendant2", "*Shoulder", v(3.3, -3.7, 0), v(6, 0, 6), v(14, 0, 0), v(3.3, -4.9, 0), v(3.3, -6.6, 0))
	b("*ShoulderPendant3", "*Shoulder", v(2.4, -3.7, 2.4), v(6, 0, 6), v(14, 0, 0), v(2.4, -4.4, 2.4), v(2.4, -5.6, 2.4))
	b("*DropA", "*Forearm", v(0, 0, 2.4), v(0, 0, 25), v(0, 0, 90), v(2.9, 1.2, 2.4), v(-2.9, -1, 2.4), v(2.9, 2.1, 2.4))
	b("*DropB", "*Forearm", v(0, 0, 5.4), v(0, 0, 25), v(0, 0, 90), v(2.9, 1.2, 5.4), v(-2.9, -1, 5.4), v(2.9, 2.1, 5.4))
	fingers(b, bones, "*", 1.8, v(0, 0.5, -1.2), v(0, -0.85, -2.1), v(-3, -0.6, 0.6))
end

-- Os d'une zone, et leur choix pour un bloc : celui dont un point est au centre du bloc.
function GuardianBones.get(zone: number): { Bone }
	return zones[zone] or {}
end

function GuardianBones.find(bones: { Bone }, part: string, center: Vector3): Bone?
	for _, bone in bones do
		if bone.Part == part then
			for _, point in bone.Points do
				if (point - center).Magnitude < NEAR then
					return bone
				end
			end
		end
	end
	return nil
end

return GuardianBones
