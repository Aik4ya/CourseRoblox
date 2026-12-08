--!strict
-- Squelettes des créatures (IMP-111), en unités de CreatureProps (la brique ; y depuis le sol, avant = -Z, droite = +X).
-- Épiques et légendaires : le plus d'os possible ; les autres : le strict nécessaire (décision du propriétaire).
-- Un os : nom, parent, articulation (x, y, z), puis une ou plusieurs boîtes de sélection (x0, y0, z0, x1, y1, z1).
-- Un bloc suit l'os dont la boîte contient son centre, la plus petite s'il y en a plusieurs, sinon le premier os (racine).
-- Une tache (bloc très mince) suit le bloc qui la porte. Un nom commençant par « * » crée la paire Left / Right :
-- valeurs du côté droit, et « * » devant le parent désigne le même côté.

local CreatureBones = {}

export type Bone = { Name: string, Parent: string?, Pivot: Vector3, Boxes: { number } }

local SPOT = 0.45 -- épaisseur maximale d'une tache
local THICK_SPOT: { [string]: number } = { SylvanElder = 0.75, ForgottenColossus = 0.79 }

local species: { [string]: { Bone } } = {}

local function skeleton(name: string): (string, string?, number, number, number, ...number) -> ()
	local bones: { Bone } = {}
	species[name] = bones
	return function(bone: string, parent: string?, x: number, y: number, z: number, ...: number)
		local boxes = { ... }
		assert(#boxes % 6 == 0, `CreatureBones {name}.{bone} : boîte incomplète`)
		if string.sub(bone, 1, 1) ~= "*" then
			table.insert(bones, { Name = bone, Parent = parent, Pivot = Vector3.new(x, y, z), Boxes = boxes })
			return
		end
		local left = {}
		for i = 1, #boxes, 6 do
			for k, v in { -boxes[i + 3], boxes[i + 1], boxes[i + 2], -boxes[i], boxes[i + 4], boxes[i + 5] } do
				left[i + k - 1] = v
			end
		end
		local function side(text: string, prefix: string): string
			return (string.gsub(text, "^%*", prefix))
		end
		table.insert(bones, { Name = side(bone, "Right"), Parent = parent and side(parent, "Right"), Pivot = Vector3.new(x, y, z), Boxes = boxes })
		table.insert(bones, { Name = side(bone, "Left"), Parent = parent and side(parent, "Left"), Pivot = Vector3.new(-x, y, z), Boxes = left })
	end
end

-- Boîte de sélection autour d'un centre.
local function around(x: number, y: number, z: number, rx: number, ry: number, rz: number): (number, number, number, number, number, number)
	return x - rx, y - ry, z - rz, x + rx, y + ry, z + rz
end

-- Communes, peu communes et rares : le strict nécessaire ---------------------------------------------------------

do -- Gardien creux
	local b = skeleton("HollowGuardian")
	b("Body", nil, 0, 4, 0)
	b("Head", "Body", 0, 9, 0, -12.6, 9.01, -6, 12.6, 24, 7)
	b("*Arm", "Body", 4.5, 7, 0, 4.4, 0, -6, 13, 9, 3)
	b("*Leg", "Body", 2.5, 4, 0, 0.5, 0, -4, 4.3, 4, 3)
end

do -- Graine errante
	local b = skeleton("WanderingSeed")
	b("Body", nil, 0, 14, 0)
	b("*Leaf", "Body", 0.5, 20, 0, 1.6, 17.9, -2, 11, 22, 2)
	b("*Lantern", "*Leaf", 7.5, 19, 0, 7, 10, -1.5, 8.5, 17, 1.5)
	b("Sprout", "Body", 0, 21, 0, -1, 21.5, -1.5, 4.5, 27, 1.5)
	b("Roots", "Body", 0, 10, 0, -6, 2.9, -2.5, 6, 9.9, 3)
end

do -- Fragment
	local b = skeleton("Fragment")
	b("Hips", nil, 0, 7, 0)
	b("Body", "Hips", 0, 8.5, 0, -7.5, 9, -6, 7.5, 29, 7)
	b("*Arm", "Body", 9.5, 16, 0, 7.6, 0, -6, 16, 20, 4)
	b("*Leg", "Hips", 3.5, 6, 0, 0.5, 0, -4, 6.5, 6, 4)
end

do -- Fennépine
	local b = skeleton("DuneFennec")
	b("Body", nil, 0, 6.5, 1.5)
	b("Head", "Body", 0, 8.5, -3, -10, 7.7, -11, 10, 27, -2.1)
	b("*Ear", "Head", 3.5, 14.4, -5.4, 2, 14.7, -7, 10, 26, -4)
	b("Tail", "Body", 0, 7.6, 6, -7, 6.4, 5.6, 7, 25, 11)
	b("*FrontLeg", "Body", 2, 4.2, -1.7, 0.5, 0, -4, 3.4, 3.6, 0)
	b("*BackLeg", "Body", 2, 4.2, 4.7, 0.5, 0, 3, 3.4, 3.6, 6)
end

do -- Scarajarre
	local b = skeleton("JarScarab")
	b("Body", nil, 0, 5, -5)
	b("Head", "Body", 0, 4.5, -9, -5.2, 1, -16, 5.2, 13, -8.9)
	b("Jar", "Body", 0, 5, 0, -11, 4.5, -2.7, 11, 22.5, 12)
	for i, z in { -6.8, -1.8, 3.8 } do
		b(`*Leg{i}`, "Body", 5.2, 3.8, z, 5, 0, z - 1.5, 11, 4.9, z + 1.5)
	end
end

do -- Raie des mirages
	local b = skeleton("MirageRay")
	b("Body", nil, 0, 11.5, 0)
	b("*Wing1", "Body", 4.2, 11.5, -1, 4.1, 10, -9.5, 13.5, 18.5, 8)
	b("*Wing2", "*Wing1", 13.8, 13, -1.2, 13.5, 10, -9.5, 22.5, 18.5, 8)
	b("Tail1", "Body", 0, 12, 9, -3, 10, 8.6, 3, 22, 17.2)
	b("Tail2", "Tail1", 0, 12.3, 17.3, -3, 10, 17.2, 3, 22, 23)
end

do -- Allumelotl
	local b = skeleton("MatchAxolotl")
	b("Body", nil, 0, 6, 3.4)
	b("Head", "Body", 0, 7, -1, -16, 4.5, -11, 16, 24, -1)
	b("*Gills", "Head", 6, 10, -3.5, 7.5, 5, -6, 16, 15, -1, 4, 13, -5, 7.5, 24, -2.5)
	b("Tail", "Body", 0, 5.8, 8, -2, 2, 7.5, 2, 12, 18)
	b("*FrontLeg", "Body", 3.9, 4, -0.2, 2.5, 0, -3.2, 6, 4, 2)
	b("*BackLeg", "Body", 3.9, 4, 6.4, 2.5, 0, 3.5, 6, 4, 8.2)
end

do -- Enclumard
	local b = skeleton("AnvilDuck")
	b("Body", nil, 0, 10, 2)
	b("Head", "Body", 0, 16, -2, -6, 15.6, -18, 6, 32, 1)
	b("Jaw", "Head", 0, 16.5, -7, -4, 15.5, -12.5, 4, 16.3, -6.5)
	b("*Wing", "Body", 3.8, 11.5, -2, 3.2, 8, -2, 6.3, 11, 10)
	b("Tail", "Body", 0, 16, 13.3, -1.5, 14.9, 13.3, 1.5, 22.2, 17)
	b("*Leg", "Body", 2.4, 4, -0.8, 1, 0, -6, 4.7, 2.9, 1)
end

do -- Mante d'obsidienne
	local b = skeleton("ObsidianMantis")
	b("Body", nil, 0, 12, 2)
	b("Abdomen", "Body", 0, 12, 4.5, -3.6, 9, 4.4, 3.6, 17.5, 22.5)
	b("Bust", "Body", 0, 13.5, 0, -2.6, 13.4, -5.4, 2.6, 26.7, 1.5)
	b("Head", "Bust", 0, 26.8, -4, -8, 24.2, -10, 8, 41, -3.1)
	b("*Arm", "Bust", 3.5, 22.5, -3.5, 2.7, 18, -7.5, 8.5, 23.5, -2.4)
	b("*Forearm", "*Arm", 6.6, 15.5, -6, 5, 12.9, -14, 8.3, 16.5, -7.9)
	b("*Blade", "*Forearm", 6.8, 16.4, -12.4, 4.5, 16.6, -14, 14.5, 38, -11)
	b("*Wing", "Body", 2.8, 15.6, 5.1, 2, 15, 4.2, 13, 32.5, 6)
	b("*FrontLeg", "Body", 2.8, 11.2, 1, 3.9, 0, -0.9, 9, 12.5, 2.6)
	b("*BackLeg", "Body", 2.8, 11.2, 4.2, 3.9, 0, 2.7, 10.1, 12.5, 5.4)
end

do -- Hérissuie
	local b = skeleton("SootHedgehog")
	b("Body", nil, 0, 5.6, 1.5)
	b("Head", "Body", 0, 6, -5, -7.1, 2, -17, 7.1, 12.5, -7.1)
	b("Quills", "Body", 0, 8, 2, -12, 5.9, -5, 12, 26, 14)
	b("*FrontLeg", "Body", 3.9, 2.2, -5, 2.5, 0, -7.1, 6, 2.3, -3)
	b("*BackLeg", "Body", 4.3, 2.2, 6.6, 2.5, 0, 4, 6, 2.3, 8.5)
end

do -- Bernanterne
	local b = skeleton("LanternCrab")
	b("Body", nil, 0, 4.5, -4)
	b("*Eye", "Body", 2.6, 7.8, -8.3, 1, 8.5, -11, 4.3, 15, -6.9)
	b("BigClaw", "Body", 6, 4.5, -7.5, 5, 2, -24.5, 12.5, 9, -8)
	b("BigPincer", "BigClaw", 7, 7, -17.6, 5.5, 7, -24, 8.2, 8, -17)
	b("SmallClaw", "Body", -6, 4.3, -7.6, -9.7, 2, -20, -5, 7, -8)
	b("SmallPincer", "SmallClaw", -8.4, 5.5, -15.8, -9.6, 5, -19.5, -8, 6.5, -16)
	for i, z in { -4.6, -1, 2.6 } do
		b(`*Leg{i}`, "Body", 5.4, 4.4, z, 5, 0, z - 0.8, 11, 5.4, z + 0.8)
	end
	b("Lantern", "Body", 0, 5, 0, -8.2, 4.5, -3.5, 8.2, 31.5, 12.5)
	b("Flame", "Lantern", 0, 9, 4.4, -4.1, 8.8, -0.3, 4.1, 20.3, 8.5)
end

do -- Cendrelys
	local b = skeleton("AshMoth")
	b("Body", nil, 0, 16, 0)
	b("Abdomen", "Body", 0, 13, 0, -3.2, 0, -3.3, 3.2, 13, 3)
	b("Head", "Body", 0, 20.5, -2, -5, 20.4, -6.5, 5, 28, 1.2)
	b("*Antenna", "Head", 2, 27.4, -3, 1, 28, -4.3, 7.2, 36, -2.6)
	b("*UpperWing", "Body", 3, 20, 1.3, 5, 19, -1, 22, 41, 3, 5, 16, 0.3, 14.5, 21, 1.65)
	b("*LowerWing", "Body", 2.4, 13, 2.9, 4, 2, 1.7, 18, 19, 4)
end

do -- Marmocairn
	local b = skeleton("CairnMarmot")
	b("Body", nil, 0, 5, 0)
	b("*Foot", "Body", 4, 1.8, -4, 2.5, 0, -9, 5.6, 1.5, -5)
	b("Tail", "Body", 0, 4.2, 6, -1, 3, 7, 1, 6, 13)
	b("Chest", "Body", 0, 9, 0, -8.6, 9.3, -9, 8.6, 16.2, 6)
	b("*Arm", "Chest", 6.8, 12, -2, 3, 10.2, -9, 9, 13.4, -1.5)
	b("Head", "Chest", 0, 16.2, 0, -8.5, 16.3, -9, 8.5, 25, 6, -1, 15.5, -8, 1, 16.3, -7)
	b("Hat", "Head", 0.6, 24.8, 0, -1, 25.5, -4, 5, 32, 1)
end

do -- Tatougong
	local b = skeleton("GongArmadillo")
	b("Body", nil, 0, 7, 1)
	b("Head", "Body", 0, 7, -7.6, -5, 3, -20, 5, 16, -9)
	b("*FrontLeg", "Body", 5.1, 4.6, -5, 3.5, 0, -9, 6.7, 3.2, -4.5)
	b("*BackLeg", "Body", 5.1, 4.6, 7, 3.5, 0, 3, 6.7, 3.2, 7.5)
	b("Gong", "Body", 0, 28.4, 1.2, -4, 19, 0.8, 4, 28, 1.6)
	b("Tail1", "Body", 0, 6.2, 12.4, -1, 5.5, 13.5, 1, 14.5, 18)
	b("Tail2", "Tail1", 0, 15.5, 17, -1, 16, 10, 1, 21.5, 19)
end

do -- Furevent
	local b = skeleton("WindsockFerret")
	b("Body", nil, 0, 25, -1)
	b("Head", "Body", 0, 25.2, -6, -7, 20, -20, 7, 36, -7.7)
	b("*Paw", "Body", 4, 22.2, -7.6, 3, 17, -10.5, 4.8, 20.5, -7.5)
	b("Tail1", "Body", 2, 22, 5.5, -6, 14, 6, 8, 23, 11)
	b("Tail2", "Tail1", -1.5, 14.5, 12.2, -9, 11, 12, 5, 17, 18)
	b("Tail3", "Tail2", -1.6, 14.8, 19, -7, 11, 20, 6, 18, 41)
	b("Whirl", "Body", 1, 5.5, 3.5, -6, 0, -2, 8, 10.2, 10)
end

do -- Grenode
	local b = skeleton("GeodeFrog")
	b("Body", nil, 0, 6, 2)
	b("Head", "Body", 0, 10, -2, -11, 9, -12.5, 11, 24, -3.5)
	b("Throat", "Body", 0, 6, -6, -1, 5, -12, 1, 7, -8)
	b("*FrontLeg", "Body", 8.5, 6.4, -7, 5.9, 0, -12.8, 12, 5, -6)
	b("*BackLeg", "Body", 11.3, 6, 7, 9.5, 0, -5.5, 16, 11, 7)
end

do -- Escarcade
	local b = skeleton("CascadeSnail")
	b("Body", nil, 0, 1, 0)
	b("Shell", "Body", 0, 3.4, 4, -10, 3.2, -8, 10, 40, 18)
	b("Head", "Body", 0, 4, -9.5, -7, 3, -21, 7, 19, -9)
	b("*Eye", "Head", 3.4, 18, -16.6, 0.4, 19.5, -21, 6.5, 31, -15)
end

do -- Lougemme
	local b = skeleton("CrystalWolf")
	b("Body", nil, 0, 14, 2)
	b("Head", "Body", 0, 22, -11, -9.5, 18.5, -28, 9.5, 37, -12.2)
	b("*FrontLeg", "Body", 4.3, 11, -6.4, 2, 0, -11.5, 6.6, 8.2, -4)
	b("*BackLeg", "Body", 4.9, 13, 11, 2.5, 0, 7.5, 8, 10.6, 15)
	b("Tail1", "Body", 0, 15.5, 14.5, -5, 10, 15.3, 5, 28, 23.6)
	b("Tail2", "Tail1", 0, 24, 23.6, -5, 10, 23.6, 5, 30, 31.6)
	b("Tail3", "Tail2", 0, 24, 31.6, -5, 0, 31.6, 5, 30, 40)
end

-- Épiques et légendaires : le plus d'os possible -----------------------------------------------------------------

do -- Ancien sylvestre
	local b = skeleton("SylvanElder")
	b("Body", nil, 0, 17, 5.5)
	b("Chest", "Body", 0, 18, -3, -5.5, 12, -11.5, 5.5, 21.5, -4.01)
	b("*Cape", "Body", 5.2, 20, 0, 5, 12, -6, 6.5, 19, 6.5)
	b("*CapeFront", "*Cape", 5.5, 15, -2.5, around(5.5, 13.8, -2.5, 0.4, 0.5, 0.5))
	b("*CapeBack", "*Cape", 5.5, 15, 2.5, around(5.5, 14, 2.5, 0.4, 0.5, 0.5))
	b("Neck", "Chest", 0, 22.5, -5, -3.8, 23, -7, 3.8, 29, -5.5)
	b("Mane", "Neck", 0, 27, -8, around(0, 24, -8.8, 1, 1, 0.5))
	b("Head", "Neck", 0, 31, -6, -3, 30, -17, 3, 36.2, -5)
	b("Snout", "Head", 0, 32, -11.6, -2.5, 30, -17, 2.5, 33, -12.5)
	b("*Eye", "Head", 2.3, 32.9, -11, around(2.3, 32.9, -11, 0.4, 0.5, 1))
	b("*Ear", "Head", 2.6, 34.2, -6.2, around(4.2, 34.2, -6.2, 1, 0.5, 0.5))
	b("*Antler1", "Head", 2.1, 35, -7.6, 1, 35.2, -8.5, 6, 39.5, -7)
	b("*AntlerFront", "*Antler1", 3.4, 38.9, -8.5, 2, 38, -12.5, 4.5, 43.5, -9.5)
	b("*AntlerInner", "*Antler1", 4.8, 39.6, -7.6, 4, 41, -8, 5.5, 46.5, -7)
	b("*Antler2", "*Antler1", 7.5, 38.9, -7.6, 7, 40, -8.5, 8.6, 45.5, -7)
	b("*Antler3", "*Antler2", 8.6, 42.8, -7.6, 9.5, 40.5, -8.5, 12.6, 43.5, -7)
	b("*AntlerTine", "*Antler3", 10.2, 43.4, -7.6, 9.5, 45, -8, 11, 50.5, -7)
	b("*Antler4", "*Antler3", 13.2, 42.8, -7.6, 12.8, 43.6, -8.5, 14, 50, -7)
	b("*AntlerTip", "*Antler4", 14, 45.6, -7.5, 14.5, 45, -8, 17.4, 46.5, -7)
	b("Star", "Head", 0, 44.5, -7.5, around(0, 44.5, -7.5, 1, 1, 1))
	b("Tree1", "Body", 0, 21, 12, around(0, 23.5, 12, 1, 1, 1))
	b("Tree2", "Tree1", 0, 26, 12, -5, 25, 7.5, 5, 28.9, 16.5)
	b("Tree3", "Tree2", 0, 29, 12, around(0, 30, 11.8, 1, 0.8, 1))
	b("Tail", "Body", 0, 20, 14.6, around(0, 19, 15.5, 0.5, 1, 0.5))
	for name, z in { Front = -2.8, Back = 12.2 } do
		b(`*{name}Leg`, "Body", 3.3, 13.5, z, around(3.3, 10.8, z, 0.6, 1, 1))
		b(`*{name}Shin`, `*{name}Leg`, 3.2, 7.6, z, 2, 3, z - 1.2, 4.5, 7, z + 1.2)
		b(`*{name}Hoof`, `*{name}Shin`, 3.2, 1.8, z, around(3.2, 0.8, z, 0.6, 0.6, 1))
	end
end

do -- Colosse oublié
	local b = skeleton("ForgottenColossus")
	b("Hips", nil, 0, 14, 0)
	b("Spine", "Hips", 0, 17, 0, -8, 17.1, -4.5, 8, 21, 4.5)
	b("Chest", "Spine", 0, 21, 0, -13.6, 21.4, -8.7, 13.6, 34, 7.7)
	b("Heart", "Chest", 0, 24.5, -7, around(0, 24.5, -7.6, 1, 1, 0.4))
	b("Head", "Chest", 0, 31, -7, -5.1, 29.5, -18, 5.1, 39.2, -10)
	b("Snout", "Head", 0, 30, -15, around(0, 28.8, -17, 1, 1, 1))
	b("Jaw", "Head", 0, 26.6, -13.8, -2.6, 25, -19.5, 2.6, 27, -13.5)
	b("*Eye", "Head", 2.6, 32.2, -15.5, around(2.6, 32.2, -16.1, 0.4, 0.4, 0.4))
	b("*Brow", "Head", 2.8, 33.9, -15, around(2.8, 33.9, -16.1, 0.4, 0.4, 0.4))
	b("*Horn1", "Head", 4.6, 34, -11.9, around(6.5, 34.1, -11.9, 1, 0.6, 0.6))
	b("*Horn2", "*Horn1", 8.6, 35, -11.9, 6, 36, -13, 9.8, 41, -10.6)
	b("*Shoulder", "Chest", 13.5, 29, 0, 13.6, 21.9, -8, 23, 36, 8)
	b("*ShoulderHorn", "*Shoulder", 21.2, 35.4, -1.5, around(21.2, 37.5, -1.5, 0.5, 1, 0.6))
	b("*Mushroom", "*Shoulder", 16.5, 36, -4.5, 16, 36, -5, 17, 39, -4)
	b("*SideTree1", "*Shoulder", 16.5, 36, 1.5, around(16.5, 37.8, 1.5, 1, 1, 1))
	b("*SideTree2", "*SideTree1", 17, 40, 1.5, 17, 40.5, 0, 20, 43, 3, 21, 38.5, -3, 22.5, 40, -1.5)
	b("*SideTree3", "*SideTree2", 18, 44, 1.5, around(18, 45, 1.5, 1, 0.8, 1))
	b("*Arm", "*Shoulder", 18, 23, 0, around(18, 19.2, 0, 1, 1, 1))
	b("*Forearm", "*Arm", 18.5, 17, 0, 13.4, 6.5, -9, 25.1, 18, 5)
	b("*ForearmHorn", "*Forearm", 24, 12, -1, around(24, 16, -1, 0.5, 1, 0.6))
	for i, x in { 15, 18.5, 22 } do
		b(`*Finger{i}`, "*Forearm", x, 5.6, -5, around(x, 3, -6.5, 0.6, 1, 1))
	end
	b("Tree1", "Chest", 0, 33, 4, around(0, 37.5, 4, 1, 1, 1))
	b("Tree2", "Tree1", 0, 41.5, 3.5, -9.5, 40.5, -5.5, 9.5, 47.8, 10)
	b("Tree3", "Tree2", 0, 47, 3, around(0, 49, 3, 1, 0.8, 1))
	b("Tree4", "Tree3", 0, 51, 3, around(0, 52.2, 3, 1, 0.8, 1))
	b("*Vine", "Tree2", 10.7, 42, -5, around(10.7, 39.5, -5, 0.4, 1, 0.4))
	b("*Leg", "Hips", 7, 13, 0, 3.5, 3.1, -5.2, 11.2, 11.6, 4.2)
	b("*Foot", "*Leg", 7, 3, 0, 3, 0, -5, 11, 3, 5)
	for i, x in { 5, 9 } do
		b(`*Toe{i}`, "*Foot", x, 1, -5.6, around(x, 1, -6.8, 0.5, 0.5, 0.5))
	end
end

do -- Naja solaire
	local b = skeleton("SolarCobra")
	b("Coil", nil, 0, 3, 0)
	b("*CoilSide", "Coil", 10.2, 3, -4, 8, 0, -3.5, 14, 6.4, 5.5)
	b("CoilBack", "Coil", 0, 3, 8.8, around(0, 3, 8.8, 1, 1, 1))
	b("CoilTop", "Coil", 0, 6, 0, -10.5, 6.5, -7, 10.5, 11.2, -1.9)
	b("*CoilTopSide", "CoilTop", 7.3, 8.3, -1, around(7.3, 8.3, 2.6, 1, 1, 1))
	b("CoilTopBack", "CoilTop", 0, 8.3, 6.6, around(0, 8.3, 6.6, 1, 1, 1))
	b("Tail1", "Coil", 11.6, 2, -7.3, around(14.6, 2.1, -7.3, 1, 0.6, 0.6))
	b("Tail2", "Tail1", 17.5, 1.8, -7.3, around(18.9, 1.5, -7.3, 1, 0.6, 0.6))
	b("Neck1", "CoilTop", 0, 8.5, 1.4, -5, 10, -3.2, 5, 17, 3.2)
	b("Neck2", "Neck1", 0, 16.4, 0.5, -4.6, 17, -4, 4.6, 24.5, 3)
	b("Neck3", "Neck2", 0, 23.8, -0.3, -4.6, 24.5, -6, 4.6, 31.5, 2)
	b("Neck4", "Neck3", 0, 31, -1.5, -4.6, 31.5, -6.2, 4.6, 34.9, 1)
	b("Amulet", "Neck3", 0, 30, -5, -1, 27.5, -6.1, 1, 30.2, -5)
	b("*Hood1", "Neck3", 5, 24, -0.5, 5.5, 20.7, -2, 11.5, 27, 1)
	b("*Hood2", "Neck4", 6, 31, -0.5, 5.5, 27.8, -2, 15.2, 34.6, 1)
	b("*Hood3", "Neck4", 6.5, 38.7, -0.5, 5.5, 35, -2, 16.2, 42.5, 1)
	b("HoodTop", "Neck4", 0, 47, -0.5, -4.5, 47, -2, 4.5, 53, 1)
	b("Head", "Neck4", 0, 37, -3, -6, 36.5, -17, 6, 46.5, -2.5)
	b("Jaw", "Head", 0, 36.4, -6, around(0, 35.7, -10.8, 0.5, 0.4, 1))
	b("*Fang", "Head", 2.4, 36.4, -15.6, around(2.4, 34.9, -15.6, 0.4, 0.5, 0.4))
	b("Tongue", "Jaw", 0, 35.7, -15.6, around(0, 35.7, -17.7, 0.4, 0.3, 1))
	b("*TongueTip", "Tongue", 0.4, 35.7, -19.9, around(0.8, 35.7, -20.5, 0.3, 0.3, 0.5))
	b("*Eye", "Head", 3.3, 42, -13.4, 2, 41.5, -14.3, 4, 42.6, -13.6)
	b("*Brow", "Head", 3.5, 44, -12.6, around(3.5, 44, -13.3, 0.5, 0.5, 0.5))
	b("Uraeus", "Head", 0, 46, -14, -1, 45.2, -16, 1, 48.5, -13.5)
	b("Sun", "Neck4", 0, 41, 2.4, -16, 24, 1.05, 16, 57, 3.9)
	b("RayTop", "Sun", 0, 56, 2.4, around(0, 58.6, 2.4, 0.5, 0.5, 0.5))
	for i, r in { { 17.3, 41, 15, 41 }, { 13.4, 52.6, 12.5, 51.5 }, { 7.7, 56.3, 7.3, 55 }, { 16.2, 47.1, 15, 46.6 } } do
		b(`*Ray{i}`, "Sun", r[3], r[4], 2.4, around(r[1], r[2], 2.4, 0.4, 0.4, 0.5))
	end
	b("*Shard1", "Coil", 16, 18, -4, 15, 16, -5, 17, 21.5, -3)
	b("*Shard2", "Coil", 13.2, 12.2, -8.2, around(13.2, 12.2, -8.2, 0.5, 0.5, 0.5))
	b("*Shard3", "Coil", 18.3, 27.5, -1.3, 17.5, 26, -2, 19, 30, -0.5)
	b("*Shard4", "Coil", 8.9, 24.5, -8.5, around(8.9, 24.5, -8.5, 0.5, 0.5, 0.5))
end

do -- Dernière Oasis
	local b = skeleton("LastOasis")
	b("Body", nil, 0, 28.5, 8.5)
	for i, z in { -4.4, 9, 13.4, 17.8, 22.2 } do
		b(`*Rib{i}`, "Body", 11.5, 33, z, 10.5, 21, z - 0.5, 12.5, 28.5, z + 0.5)
	end
	for name, z in { Front = -2.1, Back = 19.9 } do
		b(`*{name}Leg`, "Body", 8.6, 23, z, 5, 4, z - 4, 12.5, 20.5, z + 3.5)
		b(`*{name}Foot`, `*{name}Leg`, 8.6, 2.6, z, 4.8, 1, z - 4, 12.5, 3, z + 4)
		for i, x in { 6.5, 10.5 } do
			b(`*{name}Toe{i}`, `*{name}Foot`, x, 0.8, z - 4, around(x, 0.8, z - 4.6, 0.5, 0.4, 0.5))
		end
	end
	b("Neck1", "Body", 0, 30, -7.5, -5, 27, -16.5, 5, 32, -10)
	b("Neck2", "Neck1", 0, 33, -12.5, -5, 32.5, -17, 5, 38, -15)
	b("Neck3", "Neck2", 0, 40.5, -16.5, around(0, 43.5, -18, 1, 1, 1))
	b("Head", "Neck3", 0, 45.5, -19, -5.5, 44.6, -36, 5.5, 55.5, -20)
	b("*Veil1", "Head", 5.2, 52, -21.2, 5, 46.5, -22, 6.9, 53, -21)
	b("*Veil2", "*Veil1", 5.4, 46, -21.2, 5, 42, -22, 6.9, 46.5, -21)
	b("*Ear", "Head", 4.8, 50.1, -22.6, 5.5, 49.5, -23, 7.8, 50.7, -22.2)
	b("Jaw", "Head", 0, 44, -25.6, around(0, 43.4, -29.4, 0.6, 0.5, 1))
	b("Beard1", "Jaw", 0, 42.8, -31, around(0, 41.3, -31, 0.5, 0.5, 0.5))
	b("Beard2", "Beard1", 0, 39.9, -31, around(0, 39.2, -31, 0.5, 0.4, 0.5))
	b("*Eye", "Head", 3, 51.1, -29.4, around(3, 51.1, -29.85, 0.3, 0.3, 0.15))
	b("*Eyelid", "Head", 3.1, 52.5, -28.8, around(3.1, 52.5, -29.6, 0.4, 0.4, 0.4))
	b("Crest", "Head", 0, 53, -25.9, around(0, 54.2, -25.9, 0.5, 0.5, 1))
	b("Tail1", "Body", 0, 31.5, 27, around(0, 26, 27.5, 0.5, 1, 0.5))
	b("Tail2", "Tail1", 0, 20.4, 27.5, around(0, 18.2, 27.5, 0.5, 1, 0.5))
	b("*Waterfall", "Body", 13.1, 37.5, 1.3, 12.9, 18, -0.5, 14.2, 32, 2.5)
	b("*Drop1", "*Waterfall", 13.6, 18.4, 0.6, around(13.6, 16.9, 0.6, 0.3, 0.5, 0.4))
	b("*Drop2", "*Waterfall", 13.4, 14.6, 2.1, around(13.4, 13.6, 2.1, 0.3, 0.5, 0.4))
	b("TempleRoof", "Body", 0, 49, 18, -9, 49.3, 11, 9, 57, 25)
	b("TempleDoor", "Body", 0, 40, 15.7, around(0, 42.5, 15.7, 0.5, 0.5, 0.3))
	-- Palmiers : bas du tronc (x, y), haut du tronc (x, y), hauteur des palmes, z.
	for i, p in { { 7.6, 40.8, 8.1, 48.2, 53, -5 }, { -9.6, 42.5, -9.1, 53.5, 60, 6 }, { -8.6, 39.2, -8.1, 43.8, 47, -5.6 } } do
		local x, top, z = p[3], p[5], p[6]
		b(`Palm{i}_1`, "Body", p[1], 37, z, around(p[1], p[2], z, 0.4, 0.6, 0.4))
		b(`Palm{i}_2`, `Palm{i}_1`, x, (p[2] + p[4]) / 2, z, x - 0.4, p[4] - 0.6, z - 0.4, x + 0.4, top - 0.8, z + 0.4)
		for d, way in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
			local base, mid, tip = Vector3.new(x, top, z) + way * 2.3, Vector3.new(x, top - 0.9, z) + way * 5.7, Vector3.new(x, top - 2.2, z) + way * 7.5
			local boxes = { around(mid.X, mid.Y, mid.Z, 0.4, 0.4, 0.4) }
			for _, v in { around(tip.X, tip.Y, tip.Z, 0.4, 0.4, 0.4) } do
				table.insert(boxes, v)
			end
			b(`Frond{i}_{d}_1`, `Palm{i}_2`, x, top, z, around(base.X, base.Y, base.Z, 0.4, 0.4, 0.4))
			b(`Frond{i}_{d}_2`, `Frond{i}_{d}_1`, x + way.X * 4.3, top - 0.4, z + way.Z * 4.3, table.unpack(boxes))
		end
	end
	for i, p in { { -3.9, -0.9 }, { 3.7, 4.1 }, { -0.9, 5.7 } } do
		b(`Lily{i}`, "Body", p[1], 38, p[2], around(p[1], 38.4, p[2], 0.4, 0.6, 0.4))
	end
end

do -- Léorgue
	local b = skeleton("OrganLion")
	b("Body", nil, 0, 20, 15)
	b("Chest", "Body", 0, 21, 3.5, -6.5, 12, -5.5, 6.5, 22, 0.5)
	b("Head", "Chest", 0, 34, -3, -7.7, 29.3, -18.5, 7.7, 43, -4)
	b("Mane0", "Chest", 0, 21, 2.7, -0.5, 19, 2, 0.5, 61, 3.5) -- crinière : une colonne par os, avec la lave voisine
	for i, y in { 20, 22, 22.5, 27, 32 } do
		b(`*Mane{i}`, "Chest", 4 * i, y, 2.7, 4 * i - 2.3, 19, 2, 4 * i + 0.5, 61, 3.5)
	end
	b("ManeFront0", "Head", 0, 24, -1.2, -0.4, 30, -2, 0.4, 42, -0.6)
	for i, y in { 25, 25, 29, 33 } do
		local x = 4 * i - 2
		b(`*ManeFront{i}`, "Head", x, y, -1.3, x - (if i == 1 then 0.5 else 2.3), 24, -2, x + 0.5, 54, -0.6)
	end
	b("Jaw", "Head", 0, 28.8, -11.6, around(0, 27.3, -13.9, 0.5, 0.8, 0.5))
	b("Beard1", "Jaw", 0, 25.8, -13.9, around(0, 24.8, -13.9, 0.5, 0.4, 0.5))
	b("Beard2", "Beard1", 0, 23.8, -13.9, around(0, 23, -13.9, 0.5, 0.4, 0.5))
	b("*Fang", "Head", 3, 29.6, -17.2, around(3, 28.6, -17.2, 0.4, 0.4, 0.4))
	b("Nose", "Head", 0, 34.3, -17, around(0, 34.3, -17.8, 0.5, 0.5, 0.4))
	b("*Eye", "Head", 4.1, 37.1, -13.4, 3.5, 36.8, -14.3, 4.4, 37.3, -13.6)
	b("*Brow", "Head", 4.2, 39.6, -12.8, 3.8, 39.2, -14, 4.6, 40, -13.4, 6.1, 40.3, -13.8, 6.9, 41.1, -13)
	b("*Ear", "Head", 6.4, 42, -7.2, 6, 43, -9, 7.2, 44.5, -6.5)
	b("Crown", "Head", 0, 42.6, -9, -5, 41.5, -15.2, 5, 48.5, -8.7)
	for i, z in { 8, 12.2, 16.4, 20.6, 24.6 } do -- tuyaux d'orgue du dos
		b(`Pipe{i}`, "Body", 0, 28.8, z, -0.5, 28.5, z - 0.5, 0.5, 36, z + 0.5)
		b(`*SidePipe{i}`, "Body", 3.5, 28.8, z, 3, 28.5, z - 0.5, 4, 33, z + 0.6)
	end
	b("Tail1", "Body", 0, 24.9, 27, around(0, 24.9, 29.3, 0.5, 0.5, 1))
	b("Tail2", "Tail1", 0, 25, 31, around(0, 30.6, 30.9, 0.5, 1, 0.5))
	b("Tail3", "Tail2", 0, 35, 30.8, -0.5, 34.5, 30, 0.5, 37.6, 31.5)
	b("TailFlame1", "Tail3", 0, 39.4, 30.8, around(0, 40.7, 30.8, 0.5, 0.5, 0.5))
	b("TailFlame2", "TailFlame1", 0, 41.9, 30.8, around(0, 43.1, 30.8, 0.5, 0.5, 0.5))
	b("*FrontLeg", "Chest", 6.8, 17, 1.5, 3.5, 5.3, -2.5, 10.5, 14, 5)
	b("*FrontPaw", "*FrontLeg", 6.8, 5, 1.5, around(6.8, 2.6, 0.2, 0.5, 0.5, 0.5))
	b("*Thigh", "Body", 7, 19, 22.4, 6, 14, 20, 10.5, 17, 24)
	b("*Shin", "*Thigh", 7, 10.5, 23, 6.5, 4.8, 22, 7.5, 8, 24)
	b("*BackPaw", "*Shin", 7, 4.6, 23, around(7, 2.3, 21.6, 0.5, 0.5, 0.5))
	for i, x in { 4.3, 6.8, 9.3 } do
		b(`*FrontToe{i}`, "*FrontPaw", x, 1.4, -4.8, x - 0.3, 0.3, -7, x + 0.3, 1.5, -5)
	end
	for i, x in { 4.8, 6.9, 9 } do
		b(`*BackToe{i}`, "*BackPaw", x, 1.2, 17, x - 0.3, 0.3, 14.9, x + 0.3, 1.5, 16.6)
	end
end

do -- Draconflagre
	local b = skeleton("ForgeDragon")
	b("Hips", nil, 0, 12, 17)
	b("Spine", "Hips", 0, 10, 8, -8.2, 6, -4.5, 8.2, 22.5, 5)
	b("Chest", "Spine", 0, 23, 2, -7.2, 23.5, -7.7, 7.2, 31.4, 1)
	b("Neck1", "Chest", 0, 32, -3, -5.5, 32.5, -11.5, 5.5, 38.2, 0)
	b("Neck2", "Neck1", 0, 38.5, -8, -5, 39.5, -14, 5, 45.6, -3.5)
	b("Head", "Neck2", 0, 47, -12, -7, 47, -31, 7, 55.2, -10.4, -4.5, 44.8, -30.5, 4.5, 46, -22.9)
	b("Jaw", "Head", 0, 45, -15, -1, 43, -22.8, 1, 45.5, -21)
	b("*Eye", "Head", 3.5, 50.9, -22.3, 3.1, 50.6, -23.4, 3.7, 51.2, -22.6)
	b("*Brow", "Head", 3.7, 53, -21.2, around(3.7, 53, -22.4, 0.4, 0.4, 0.4))
	b("*Horn1", "Head", 4, 54, -14.5, around(4.1, 55, -13.3, 0.5, 0.5, 0.5))
	b("*Horn2", "*Horn1", 4.6, 56, -11.5, around(4.8, 57, -10.4, 0.5, 0.5, 0.5))
	b("*Horn3", "*Horn2", 5.4, 58.3, -9.3, 5, 59.4, -9.4, 6.2, 63, -8.4)
	b("*CheekHorn", "Head", 5.4, 51.5, -12.6, 6, 51.4, -12.5, 8.6, 53.2, -11.2)
	b("CrownHorn", "Head", 0, 55.2, -20, -0.5, 55.8, -20.5, 0.5, 58.5, -19.5)
	b("*Shoulder", "Chest", 7, 29, -2, around(9.6, 28, -3.8, 0.5, 1, 0.5))
	b("*UpperArm", "*Shoulder", 9.4, 26, -4.5, 8, 14.5, -9.5, 12.2, 23, -5)
	b("*Forearm", "*UpperArm", 9.2, 12, -6, 8, 6.5, -12, 10, 12.5, -5.5)
	b("*Hand", "*Forearm", 9.1, 3.8, -8.5, around(9.1, 1.9, -10.2, 0.5, 0.5, 0.5))
	for i, x in { 7.2, 9.1, 10.8 } do
		b(`*Claw{i}`, "*Hand", x, 1.4, -14.2, x - 0.3, 0.3, -16.8, x + 0.3, 1.5, -14.5)
	end
	b("*Thigh", "Hips", 10, 9, 14, 10.5, 8, 5, 14.6, 16, 9)
	b("*Foot", "*Thigh", 10.9, 3, 5, around(10.9, 2, 0.6, 0.5, 0.5, 0.5))
	for i, x in { 8.6, 10.8, 13 } do
		b(`*Toe{i}`, "*Foot", x, 1.4, -5.2, x - 0.3, 0.3, -7.8, x + 0.3, 1.5, -5.6)
	end
	b("*Wing1", "Chest", 6, 31, 2, around(9, 32.4, 2.3, 0.5, 1, 0.5))
	b("*Wing2", "*Wing1", 10, 36, 2.3, around(10.8, 40.1, 2.3, 0.5, 1, 0.5))
	b("*Wing3", "*Wing2", 11.6, 44, 2.4, around(12.3, 47.3, 2.4, 0.5, 1, 0.5))
	b("*Wing4", "*Wing3", 13, 50, 2.4, 12.9, 49.8, 2, 19.5, 50.6, 2.8)
	b("*Wing5", "*Wing4", 24, 49, 2.4, 23.8, 25, 2, 24.4, 38.5, 2.8)
	b("*WingClaw", "*Wing4", 23.8, 51.8, 2.4, 23.5, 52.5, 2, 24.1, 56, 2.8)
	for i, y in { 26.3, 21.3, 17.3, 15.9, 20.3 } do -- cascades de lave des ailes, et leur goutte
		local x = 11.92 + 2.05 * i
		b(`*Lava{i}`, "*Wing4", x, 49, 2.1, x - 0.5, 12, 1.2, x + 0.5, 47, 2.45)
		b(`*LavaDrop{i}`, `*Lava{i}`, x, y + 1, 2.1, x - 0.4, y - 3.8, 1.8, x + 0.4, y + 0.4, 2.45)
	end
	b("Volcano", "Hips", 0, 22.4, 17, -13, 22, 5, 13, 49.5, 29.5)
	b("Crater", "Volcano", 0, 45, 17, -6, 45.5, 11.5, 6, 49, 22.5)
	b("Eruption1", "Crater", 0, 49, 17, around(0, 51.5, 17, 0.5, 0.5, 0.5))
	b("Eruption2", "Eruption1", 0, 54, 17, around(0, 55.3, 17, 0.5, 0.5, 0.5))
	b("*Splash", "Crater", 2.8, 51.4, 16.8, around(3.3, 53.1, 16.8, 0.4, 0.4, 0.4))
	for i, p in { { 5.2, 55.2, 17 }, { 7.6, 51.8, 16.2 }, { 3.6, 57.8, 18.2 } } do
		b(`*Bomb{i}`, "Crater", p[1], p[2], p[3], around(p[1], p[2], p[3], 0.4, 0.4, 0.4))
	end
	for i, p in { { 0, 58.4, 17.1 }, { -2.2, 61.1, 17.8 }, { 2.8, 61.8, 17.2 }, { 0, 63.9, 17.5 } } do
		b(`Smoke{i}`, if i == 1 then "Crater" else "Smoke1", p[1], p[2], p[3], around(p[1], p[2], p[3], 0.4, 0.4, 0.4))
	end
	b("Temple", "Volcano", 12.4, 28.6, 11, 9.6, 28.6, 6, 15.3, 41.3, 16)
	for i, p in { { -12, 33.6, 8.4 }, { -13.2, 30.4, 11.8 }, { -10.75, 34.7, 12.55 }, { -12.6, 29.8, 14.6 } } do
		b(`Crystal{i}`, "Volcano", p[1], 28.6, p[3], around(p[1], p[2], p[3], 0.4, 2.6, 0.4))
	end
	b("Tail1", "Hips", 7, 2.7, 26.5, around(10.5, 2.7, 26.7, 0.5, 0.5, 0.5))
	b("Tail2", "Tail1", 15, 2.4, 26, 15, 2, 15.5, 16.5, 6, 21.5)
	b("Tail3", "Tail2", 16, 2.2, 10.5, 15, 2, -1.5, 16.5, 5.2, 9.5)
	b("Tail4", "Tail3", 16, 1.7, -3.5, 15.5, 1.5, -7, 16.5, 4.3, -5.5)
	b("Tail5", "Tail4", 16, 1.7, -9.6, 15.5, 1.3, -17.2, 16.5, 2, -11)
end

do -- Mammossature
	local b = skeleton("OssuaryMammoth")
	b("Body", nil, 0, 25, 11.5)
	for i, z in { 5.9, 11.5, 17.1 } do
		b(`*Rib{i}`, "Body", 10, 30.5, z, 9, 15.5, z - 0.5, 11.2, 30.5, z + 0.5, 5, 13.5, z - 0.5, 6, 14.6, z + 0.5)
	end
	b("Spirit1", "Body", 0, 15.4, 11.6, -8, 16, 4, 8, 23, 19) -- feu follet du cœur
	b("Spirit2", "Spirit1", 0, 23.8, 11.6, around(0, 25.3, 11.6, 1, 0.6, 1))
	b("Spirit3", "Spirit2", 0, 27, 11.6, around(0, 28, 11.6, 1, 0.6, 1))
	for i, p in { { -5.2, 26.5 }, { -3.1, 24.8 }, { -0.9, 27 }, { 1.3, 29 }, { 21.1, 28 }, { 23.3, 26 }, { 25.5, 23.7 }, { 27.8, 24.5 } } do
		b(`*Wool{i}`, "Body", 10.5, 32, p[1], around(10.5, p[2], p[1], 0.3, 0.5, 0.4))
	end
	b("*WoolSide", "Body", 10.8, 32.5, 11.2, 10.5, 30.6, 3, 11.2, 32, 19.4)
	for i, p in { { 1.4, 17.5 }, { 3.8, 16 }, { 6.2, 18 }, { 8.6, 16.5 } } do
		b(`*Bib{i}`, "Body", p[1], 21.6, -6, around(p[1], p[2], -6.3, 0.4, 0.4, 0.3))
	end
	for name, z in { Front = -1, Back = 24 } do
		b(`*{name}Leg`, "Body", 6.7, 16, z, 6.3, 9, z - 1, 7.3, 12, z + 1)
		b(`*{name}Foot`, `*{name}Leg`, 6.7, 3.8, z, around(6.7, 1.8, z, 0.5, 0.5, 0.5))
		for i, x in { 4.1, 6.6, 9.1 } do
			b(`*{name}Toe{i}`, `*{name}Foot`, x, 1, z - 4.2, around(x, 1, z - 4.8, 0.4, 0.4, 0.4))
		end
	end
	b("Head", "Body", 0, 35, -5, -8.5, 30.5, -21.2, 8.5, 50, -9)
	b("Tuft1", "Head", -1.9, 47.8, -13.7, around(-1.9, 48.8, -13.7, 0.4, 0.4, 0.4))
	b("Tuft2", "Head", 1.8, 47.8, -12.7, around(1.8, 48.5, -12.7, 0.4, 0.4, 0.4))
	b("*Eye", "Head", 3.7, 36.5, -20.2, 3, 36.2, -21, 3.9, 37.3, -20.5)
	b("*Brow", "Head", 3.9, 39.9, -19.6, around(3.9, 39.9, -20.3, 0.4, 0.4, 0.4))
	b("*Ear", "Head", 8.2, 37, -11.2, 10.5, 35, -13, 11.4, 36, -11)
	b("*EarTip", "*Ear", 11, 30, -11.2, 10.3, 28, -12, 13.2, 29.8, -11)
	for i, p in { { 26.7, -20.3, 30, -19.6 }, { 19.2, -21.5, 23, -21 }, { 11.5, -22.6, 15, -22 }, { 6.5, -25.8, 7.5, -23.5 }, { 10, -30.3, 7, -29.5 } } do
		b(`Trunk{i}`, if i == 1 then "Head" else `Trunk{i - 1}`, 0, p[3], p[4], around(0, p[1], p[2], 0.5, 1.3, 0.5))
	end
	b("*Tusk", "Head", 6.8, 28, -17.5, 5.5, 15, -40, 11.1, 30, -20.9)
	b("*TuskFlame", "*Tusk", 6.4, 30, -38, around(6.1, 31, -38, 0.4, 0.4, 0.4))
	-- Bougies : x, z, base, flamme.
	for i, p in { { -3.4, -1.6, 43.1, 47.8 }, { 1.8, 0.2, 43.1, 49.6 }, { 4.8, 4.8, 43.1, 47 }, { -1, 5.8, 43.1, 48.2 }, { -5.2, 18.8, 38.9, 42.6 }, { 3.8, 19.8, 38.9, 43.8 } } do
		local x, z = p[1], p[2]
		b(`Candle{i}`, "Body", x, p[3], z, x - 0.4, p[3] - 0.3, z - 0.5, x + 1.2, p[4] - 0.9, z + 0.5)
		b(`CandleFlame{i}`, `Candle{i}`, x, p[4] - 1, z, x - 0.4, p[4] - 0.5, z - 0.4, x + 0.4, p[4] + 1.7, z + 0.4)
	end
	b("Tail1", "Body", 0, 27.8, 31.4, around(0, 23, 31.8, 0.5, 1, 0.5))
	b("Tail2", "Tail1", 0, 18.4, 31.8, around(0, 15.9, 31.8, 0.5, 1, 0.5))
end

do -- Phénécendre
	local b = skeleton("AshPhoenix")
	b("Hips", nil, 0, 20, 6)
	b("Spine", "Hips", 0, 22, 4, -9, 15, -3.9, 9, 33, 4.9)
	b("Chest", "Spine", 0, 25, -4, -8.5, 19, -17, 8.5, 32.5, -3.9)
	b("Neck1", "Chest", 0, 32, -11, -6, 32.5, -18, 6, 36.9, -6)
	b("Neck2", "Neck1", 0, 37.5, -14, -6, 36.9, -20, 6, 41.9, -9)
	b("Head", "Neck2", 0, 43, -16, -7, 41.9, -26, 7, 52, -11)
	b("Beak", "Head", 0, 46, -25, -3, 42, -35, 3, 48, -26)
	b("Jaw", "Head", 0, 41, -24.5, -3, 39, -31, 3, 41, -26)
	b("Flame", "Jaw", 0, 41, -25, -2, 41, -31, 2, 43, -26)
	b("*Eye", "Head", 3.8, 46.6, -24, 2.8, 45, -25.8, 5, 48, -25.4)
	b("*Brow", "Head", 3.9, 48.6, -23.4, 1.6, 48.2, -26, 6.2, 49, -24)
	b("Crest1", "Head", 0, 50.4, -20, around(0, 52.7, -20.3, 1, 1, 1))
	b("Crest2", "Crest1", 0, 54.4, -19, around(0, 55.8, -18, 1, 1, 1))
	b("Crest3", "Crest2", 0, 57.4, -16.8, around(0, 58.3, -15.5, 1, 1, 1))
	b("*CrestSide1", "Head", 3, 49.8, -18.6, around(3, 51.5, -18.4, 0.5, 1, 1))
	b("*CrestSide2", "*CrestSide1", 3, 53, -17.2, around(3.1, 54, -16.1, 0.5, 1, 1))
	b("*Nape", "Head", 2.2, 49, -15, around(2.2, 49.5, -13.4, 0.5, 1, 1))
	for i = 0, 5 do -- ailes : une plume par os, de l'épaule vers la pointe
		local x, z = 6.8 + 2.75 * i, -4 + 1.5 * i
		b(`*Wing{i + 1}`, if i == 0 then "Chest" else `*Wing{i}`, x, 28 + 4.6 * i, z + 1, x + 1, 15, z - 2, x + 1.8, 64, z + 3.5)
	end
	b("Ash1", "LeftWing4", -16.6, 54, 1.8, around(-16.6, 55.4, 1.8, 0.5, 0.5, 0.5))
	b("Ash2", "LeftWing4", -14.8, 56, 2, around(-14.8, 58, 2, 0.5, 0.5, 0.5))
	b("Ash3", "LeftWing6", -21.6, 58, 5.2, around(-21.6, 60, 5.2, 0.5, 0.5, 0.5))
	for i, t in { { 0.2, 0, 24 }, { 3, 1.6, 20 }, { 5.6, 3.6, 15 } } do -- traîne : trois plumes par côté, cinq segments
		local x, spread, length, drop = t[1], t[2], t[3], (i - 1) * 1.2
		for k, y in { 21, 17.4, 13, 10, 9.4 } do
			local cx, cy, z = x + spread * (k - 1) / 4 + 1.3, y - drop + 1.6, 14 + length * (k - 1) / 5
			local boxes = { around(cx, cy, z + length / 10 + 0.8, 0.6, 1, 0.9) }
			if k == 5 then
				for _, v in { around(x + spread + 1.3, 10.5 - drop, 16.6 + length, 0.6, 1, 1.5) } do
					table.insert(boxes, v)
				end
			end
			b(`*Tail{i}_{k}`, if k == 1 then "Hips" else `*Tail{i}_{k - 1}`, cx, cy, z + 0.6, table.unpack(boxes))
		end
	end
	for _, leg in { { "Right", 1, -6 }, { "Left", -1, 5 } } do -- une patte en avant, l'autre en arrière
		local name, s, z = leg[1] :: string, leg[2] :: number, leg[3] :: number
		local t, x = z * 0.45, 5.7 * s
		b(name .. "Thigh", "Hips", x, 18.5, t + 2, around(x, 15, t + 2, 0.5, 1, 1))
		b(name .. "Knee", name .. "Thigh", x, 10.5, t + 1.6, around(x, 8.5, t + 2.4 + z * 0.2, 0.5, 0.5, 1))
		b(name .. "Shin", name .. "Knee", x, 7, z + 1.4, around(x, 5.2, z + 1.4, 0.5, 0.6, 1))
		b(name .. "Foot", name .. "Shin", x, 3, z + 1.2, around(x, 2.2, z + 1.1, 0.5, 0.5, 1))
		for i, toe in { { 2.8, -5 }, { 5.8, -6.4 }, { 8.8, -5 } } do
			b(`{name}Toe{i}`, name .. "Foot", toe[1] * s, 1.4, z + 0.4, around(toe[1] * s, 1, z + toe[2] / 2, 0.5, 0.6, -toe[2] / 2 + 1.5))
		end
		b(name .. "ToeBack", name .. "Foot", x, 1.2, z + 2.6, around(x, 0.9, z + 5.3, 0.5, 0.5, 2))
	end
end

do -- Tissepont
	local b = skeleton("BridgeSpider")
	b("Body", nil, 0, 28, -3)
	b("Abdomen", "Body", 0, 30, 5, -13, 21.6, 6, 13, 44, 28)
	b("Crystal", "Abdomen", 0, 43.4, 14.6, -1, 47, 10, 1, 59, 15)
	b("*CrystalFront", "Abdomen", 6.4, 43.4, 10.9, around(6.4, 48, 10.9, 0.4, 3, 0.4))
	b("*CrystalBack", "Abdomen", 5.7, 43.4, 19.3, around(5.7, 47, 19.3, 0.4, 2.5, 0.4))
	b("CrystalTail", "Abdomen", 0, 43.4, 21.1, around(0, 44.9, 21.1, 0.4, 0.5, 0.4))
	b("Spinneret", "Abdomen", 0, 28.6, 27, -1, 28, 28, 1, 29.2, 30.8)
	b("Rope", "Spinneret", 0, 27.2, 31.1, around(0, 20.7, 31.1, 0.4, 0.5, 0.4))
	b("Coil", "Rope", 0, 14.2, 31.1, around(0, 12.3, 31.1, 0.4, 0.6, 0.4))
	b("Head", "Body", 0, 29, -10.4, -11, 16, -23, 11, 38, -14.7)
	b("*Eye", "Head", 4.5, 29, -21.4, 2.8, 27, -22.5, 6.4, 31.5, -21.5)
	b("*SmallEye1", "Head", 3.2, 36.4, -19.8, around(3.2, 36.4, -20.2, 0.3, 0.3, 0.3))
	b("*SmallEye2", "Head", 6.2, 35.6, -19.8, around(6.2, 35.6, -20.1, 0.3, 0.3, 0.3))
	b("*Fang", "Head", 4, 21.2, -19.2, around(3.9, 18.5, -19.2, 0.3, 2, 0.3))
	b("*Palp1", "Head", 8.1, 20, -16.8, around(8.1, 19.9, -19.9, 0.3, 0.3, 0.3))
	b("*Palp2", "*Palp1", 8.2, 18.8, -23, around(8.2, 15.5, -23, 0.3, 2, 0.3))
	b("*Tassel", "Head", 10, 33, -14.9, around(10, 27.5, -14.9, 0.2, 2.6, 0.2))
	-- Pattes : position du pied en z, hauteur du genou (Z et H de highlands_creatures.py).
	for i, p in { { -22, 40 }, { -8, 45 }, { 9, 45 }, { 25, 41 } } do
		local foot, h = p[1], p[2]
		local hip = foot * 0.28 - 2
		local function at(along: number): number
			return hip + (foot - hip) * along
		end
		local leg = `Leg{i}`
		b(`*{leg}Hip`, "Body", 7.8, 28.8, hip, around(9.9, 28.8, hip, 0.5, 0.5, 0.6))
		b(`*{leg}Femur`, `*{leg}Hip`, 11.8, 31, at(0.1), 12.4, 31.5, at(0.28) - 2, 16.6, h - 3, at(0.28) + 2)
		b(`*{leg}Knee`, `*{leg}Femur`, 17.4, h - 2, at(0.43), around(19.5, h + 2.1, at(0.5), 0.5, 3.6, 0.8))
		b(`*{leg}Tibia`, `*{leg}Knee`, 21.4, h - 3.6, at(0.6), around(22, h - 10.7, at(0.62), 0.5, 3.4, 0.8))
		b(`*{leg}Shin`, `*{leg}Tibia`, 23.2, h - 13.8, at(0.72), around(24.2, 20, at(0.8), 0.4, 4, 0.8))
		b(`*{leg}Ankle`, `*{leg}Shin`, 25.4, 13.4, at(0.88), around(26.1, 8.5, at(0.93), 0.4, 0.5, 0.8))
		b(`*{leg}Foot`, `*{leg}Ankle`, 26.6, 3.2, at(0.97), 26.5, 0.5, foot - 3.8, 27.6, 2.2, foot + 0.6)
	end
	-- Pont de devant : hauteur de chaque planche, de gauche à droite. Drapeaux à part.
	for i, y in { 17.6, 14.4, 12, 10.6, 10, 10.6, 12, 14.4, 17.6 } do
		local x = (i - 5) * 5
		b(`Plank{i}`, "Body", x, y + 0.5, -19.5, x - 0.6, y, -22.1, x + 0.6, y + 4.6, -16.8)
		b(`PlankFlag{i}`, `Plank{i}`, x, y + 4, -22.3, x - 0.3, y + 2, -22.6, x + 0.3, y + 3, -22.2)
	end
	-- Ponts des côtés : trois planches entre deux pattes, avec leur drapeau.
	for i, zs in { { -15.4, -12.8, -10.1 }, { -3.1, 0.4, 3.9 }, { 11.2, 14.4, 17.6 } } do
		for j, z in zs do
			b(`*Side{i}Plank{j}`, "Body", 24, 21, z, 23.5, 19.8, z - 0.6, 26.8, 25.5, z + 0.6)
		end
	end
end

do -- Balaltitude
	local b = skeleton("MountainWhale")
	b("Body", nil, 0, 26, 1)
	b("Neck", "Body", 0, 28, -4.5, around(0, 29, -7, 0.5, 0.5, 0.5))
	b("Head", "Neck", 0, 31, -8, -13.5, 29.9, -30, 13.5, 46, -14.9, -11.5, 28.3, -18, 11.5, 28.7, -17)
	b("Jaw", "Neck", 0, 27, -7.4, -12, 17, -28.5, 12, 27, -15)
	b("*Eye", "Head", 9.2, 33.7, -28.8, 8, 32, -29.5, 10, 35.5, -28.9)
	b("*SideEye", "Head", 12, 33.7, -24.7, 12, 32, -26.5, 13, 35.5, -24)
	b("*Brow", "Head", 9.6, 37, -28, around(9.6, 37, -28.3, 0.3, 0.3, 0.3))
	for i = 1, 5 do
		local x = 2.2 * i - 1.15
		b(`*Baleen{i}`, "Head", x, 30, -27, around(x, 28.6, -27, 0.3, 0.3, 0.3))
	end
	b("Shrine", "Head", -5.9, 44.3, -12.5, -8, 44.4, -15, -4, 48, -12)
	b("ShrineRoof", "Shrine", -5.9, 48.6, -12.5, -10.5, 48.5, -16, -1.5, 53.5, -12)
	b("Spout", "Head", 2.6, 44.6, -18.8, around(2.6, 48.1, -18.8, 0.4, 0.5, 0.4))
	b("SpoutTop", "Spout", 2.6, 51.4, -18.8, around(2.6, 52.3, -18.8, 0.4, 0.5, 0.4))
	b("SpoutDrop", "SpoutTop", 2.6, 53.4, -18.8, around(2.6, 54.1, -18.8, 0.4, 0.4, 0.4))
	for name, s in { Left = -1, Right = 1 } do
		b(`Spout{name}1`, "SpoutTop", 2.6 + 2.6 * s, 52, -18.9, around(2.6 + 3.7 * s, 51, -18.9, 0.3, 0.3, 0.3))
		b(`Spout{name}2`, `Spout{name}1`, 2.6 + 4.5 * s, 49.8, -18.9, around(2.6 + 5.2 * s, 48.7, -18.9, 0.3, 0.3, 0.3))
	end
	b("Rear", "Body", 0, 22, 9.5, -11.5, 8.6, 13, 11.5, 33, 15)
	b("Tail1", "Rear", 0, 17, 18.7, -9, 14, 22, 9, 20, 22.8)
	b("Tail2", "Tail1", 0, 14, 26.2, around(0, 12.5, 29.5, 0.5, 0.8, 0.5))
	b("Tail3", "Tail2", 0, 13.4, 32.7, around(0, 13.7, 35.2, 0.5, 0.5, 0.5))
	b("Tail4", "Tail3", 0, 17, 37.6, around(0, 18.6, 39.5, 0.5, 0.5, 0.5))
	b("Fluke", "Tail4", 0, 23.2, 39.5, around(0, 25.5, 39.1, 0.5, 0.5, 0.5))
	b("*Fluke1", "Fluke", 4.3, 26.5, 38.7, 6.5, 22.5, 37, 8, 30.2, 39)
	b("*Fluke2", "*Fluke1", 10.3, 28.2, 38, 12, 24.5, 37, 13.5, 31.8, 38)
	b("*Fluke3", "*Fluke2", 15.7, 30.2, 36.8, around(17.6, 31, 36.3, 0.3, 0.3, 0.3))
	b("*FlukeTip", "*Fluke3", 19.5, 32.8, 35, around(20.3, 33.4, 34.7, 0.3, 0.3, 0.3))
	b("*Fin1", "Body", 12.6, 21.5, -4, 15, 20, -5, 16.8, 25, -4)
	b("*Fin2", "*Fin1", 18.5, 19.8, -3.4, 21, 18, -3, 21.8, 22.4, -2)
	b("*Fin3", "*Fin2", 24, 17, -1, 26, 15, -0.5, 26.8, 19, 0.5)
	b("*Fin4", "*Fin3", 28.4, 14, 1.4, around(29.3, 12.8, 1.7, 0.3, 0.3, 0.3))
	for i, p in { { 20.2, 13.6, -4.6, 2 }, { 22.8, 14.2, 1.4, 2 }, { 25.8, 11.1, -1.6, 3 }, { 27.6, 11.5, 3.4, 3 }, { 15.6, 16.6, -5.6, 1 } } do -- rochers pendants
		b(`*FinRock{i}`, `*Fin{p[4]}`, p[1], p[2] + 1.5, p[3], around(p[1], p[2], p[3], 0.3, 0.3, 0.3))
	end
	b("Mountain", "Body", 0, 40.2, 4.6, -7.5, 42, 4.2, 7.5, 51, 5.4)
	b("Peak", "Mountain", 0, 51, 5.2, -4, 52, 0.5, 4, 55.5, 10)
	b("Snow", "Peak", 0, 55.8, 5.3, -1, 57, 5, 1, 61.5, 5.6)
	b("Waterfall1", "Mountain", 4.4, 50.2, -2.4, 3.5, 45, -3.4, 4.8, 46, -2)
	b("Waterfall2", "Body", 13.2, 40, -4.4, 13.2, 32, -4.8, 14.2, 33, -4)
	b("Foam", "Waterfall2", 14, 24.4, -4.4, around(14.1, 23.8, -4.4, 0.3, 0.3, 0.3))
	b("Isle", "Body", 22, 43, 5, 21.7, 36, 4.6, 22.3, 46, 5.4)
	b("IsleTree", "Isle", 21.9, 46, 4.7, 21.6, 46.5, 4.4, 22.2, 51.6, 5)
	for i = 1, 4 do
		local x = 7.4 + 2.4 * i
		b(`Bridge{i}`, "Body", x, 45, 4.8, x - 0.5, 44, 2.5, x + 0.5, 48.6, 7)
	end
	b("CrystalIsle", "Body", -21.9, 37, 1.5, -22.3, 33, 1, -21.5, 39.5, 2)
	b("CrystalGem", "CrystalIsle", -21.9, 39.3, 1.5, -22.3, 40, 1, -19.3, 46, 3.8)
	for i = 0, 8 do -- guirlande, du sommet vers la queue
		local y, z = 52.35 - 3.5 * i + 0.16 * i * i, 12.2 + 2.75 * i
		b(`Garland{i + 1}`, if i == 0 then "Peak" else `Garland{i}`, 0, y, z - 1.5, around(0, y, z, 0.2, 0.3, 0.3))
		b(`GarlandFlag{i + 1}`, `Garland{i + 1}`, 0, y - 0.3, z, around(0, y - 1.8, z, 0.2, 0.3, 0.3))
	end
	for i, p in { { -15.7, 5.6, 12.3 }, { 17.1, 3.6, 16.3 }, { -3.2, 6.5, -14.2 }, { 7.7, 7.5, -10.7 }, { -19.3, 21.4, 21.7 }, { 19.1, 18.8, 23.5 } } do -- rochers flottants
		b(`Rock{i}`, "Body", p[1], p[2], p[3], around(p[1], p[2], p[3], 0.4, 1.6, 0.4))
	end
end

do -- Paoprisme : chaque plume de la roue a sa tige, son œil et sa pointe
	local b = skeleton("PrismPeacock")
	b("Hips", nil, 0, 18, 1)
	b("Chest", "Hips", 0, 21, -6, -6, 17, -13, 6, 27, -8)
	b("Gem", "Chest", 0, 17.1, -10, around(0, 17.1, -11.2, 0.3, 0.3, 0.3))
	for row, count in { 3, 4, 3 } do -- plastron
		for i = 1, count do
			local x, y = 2.5 * (i - (count + 1) / 2), 16.2 + 3 * row
			b(`Scale{row}_{i}`, "Chest", x, y + 1, -11.4, around(x, y, -11.7, 0.2, 0.2, 0.2))
		end
	end
	b("*Wing1", "Chest", 8.4, 25, -4, 8.5, 21, -3.5, 11, 27, -0.6)
	b("*Wing2", "*Wing1", 9.4, 22, 1.5, 9.2, 19.8, 4.1, 10, 20.6, 4.9, around(10.9, 20.5, 1.4, 0.4, 0.4, 0.4))
	b("*Wing3", "*Wing2", 9.8, 19.6, 7, 9.4, 18, 9.3, 10.2, 18.8, 10.1, around(10.9, 19, 5.6, 0.4, 0.4, 0.4))
	b("*Thigh", "Hips", 4.3, 16.5, -0.8, around(4.3, 14.5, -0.8, 0.5, 0.5, 0.5))
	b("*Shin", "*Thigh", 4.1, 12.5, -0.9, 3.5, 5, -2.5, 4.8, 9, 0)
	b("*Foot", "*Shin", 4.1, 2.6, -0.4, around(4.2, 1.7, 0.3, 0.4, 0.4, 0.4))
	b("*InnerToe", "*Foot", 2.7, 0.8, -0.6, around(2.7, 0.7, -2.6, 0.3, 0.3, 0.3))
	b("*OuterToe", "*Foot", 5.1, 0.8, -0.6, around(5.1, 0.7, -2.3, 0.3, 0.3, 0.3))
	b("Neck1", "Chest", 0, 26.5, -5.8, -1, 28, -7.2, 1, 31, -5)
	b("Neck2", "Neck1", 0, 31, -6.8, -1, 32, -8.2, 1, 35.2, -6.5)
	b("Neck3", "Neck2", 0, 35.3, -7.8, around(0, 37.3, -7.9, 0.5, 0.5, 0.5))
	b("Head", "Neck3", 0, 39.4, -8.4, -6, 38.6, -14.4, 6, 47, -7.5)
	b("Beak", "Head", 0, 41, -13.6, -0.5, 39.9, -17.5, 0.5, 41.5, -14.8)
	b("Jaw", "Head", 0, 39.8, -13.2, around(0, 39.5, -14.6, 0.3, 0.3, 0.3))
	b("*Eye", "Head", 3, 43.1, -13.8, 2.2, 42.9, -14.7, 3.2, 43.3, -13.95)
	b("*Brow", "Head", 3, 45, -13.6, 1.5, 44.5, -14.5, 4.6, 46, -13.6)
	b("Crown", "Head", 0, 47, -9.1, around(0, 47.5, -9.1, 0.3, 0.3, 0.3))
	for i, x in { 0, -2.6, 2.6, -4.4, 4.4 } do
		local z = -9.4 + math.abs(x) * 0.4
		b(`CrownTip{i}`, "Crown", x, 47.8, z, x - 0.86, 48, z - 1.2, x + 0.4, 60, z + 0.5)
	end
	b("FanBase", "Hips", 0, 21, 10, -1, 20.5, 11, 1, 24.5, 14.5)
	-- Mêmes formules que feather() dans mountain_forest_creatures.py.
	local function feather(name: string, degrees: number, radius: number, z: number, size: number)
		local dx, dy = math.sin(math.rad(degrees)) * radius * 0.8, math.cos(math.rad(degrees)) * radius
		local boxes = {}
		for _, stem in { { 0.28, 5.4 }, { 0.45, 7.6 }, { 0.63, 9.8 } } do
			for _, v in { around(dx * stem[1], 23 + dy * stem[1] + stem[2] * size * 0.075, z, 0.15, 0.15, 0.1) } do
				table.insert(boxes, v)
			end
		end
		b(name, "FanBase", 0, 23, z, table.unpack(boxes))
		b(`{name}Eye`, name, dx * 0.72, 23 + dy * 0.72, z, around(dx * 0.84, 23 + dy * 0.84, z, 0.15, 0.15, 0.1))
		local function tip(f: number, up: number): (number, number, number, number, number, number)
			return around(dx * f, 23 + dy * f + up * size, z, 0.15, 0.15, 0.1)
		end
		local t1, t2 = { tip(1.02, 0.1) }, { tip(1.08, 0.2) }
		table.move(t2, 1, 6, 7, t1)
		b(`{name}Tip`, `{name}Eye`, dx * 0.96, 23 + dy * 0.96, z, table.unpack(t1))
	end
	for i = 0, 10 do
		feather(`Fan{i}`, -100 + 20 * i, 41, 13.6 + 0.35 * (i % 2) + 0.06 * i, 1)
	end
	for i = 0, 7 do
		feather(`Small{i}`, -84 + 24 * i, 26, 11.2 + 0.35 * (i % 2) + 0.06 * i, 0.74)
	end
	for i = 0, 4 do -- traîne
		local y, z, side = math.max(13.4 - 2.6 * i, 0.6), 15 + 3.6 * i, (11 - 1.5 * i) / 2 + 0.5
		b(`Train{i + 1}`, if i == 0 then "Hips" else `Train{i}`, 0, y + 2, z, -0.5, y + 1, z + 2.1, 0.5, y + 2, z + 2.5)
		b(`*TrainLeaf{i + 1}`, `Train{i + 1}`, side - 0.8, y + 1.4, z + 2.4, around(side, y + 1.4, z + 2.4, 0.2, 0.2, 0.2))
		b(`TrainGem{i + 1}`, `Train{i + 1}`, 0, y + 3.2, z + 2, around(0, y + 3.5, z + 2, 0.2, 0.2, 0.2))
	end
end

do -- Trisource : trois cous de neuf vertèbres
	local b = skeleton("SpringHydra")
	b("Body", nil, 0, 14, 2)
	b("Chest", "Body", 0, 14, -12, -1, 10, -17, 1, 17, -14)
	for i = 1, 3 do
		b(`Plate{i}`, "Chest", 0, 7.5 + 3 * i, -16, around(0, 7.5 + 3 * i, -16.4, 0.3, 0.3, 0.3))
	end
	for name, leg in { Front = { -13, 1 }, Back = { 9, 1.05 } } do
		local z, s = leg[1], leg[2]
		b(`*{name}Leg`, "Body", 13, 16.5, z + 5 * s, 12.5, 10.5, z + 3, 19, 17.6, z + 6)
		b(`*{name}Foot`, `*{name}Leg`, 14.8, 6, z + 4.5 * s, around(10 + 4.8 * s, 3, z - 1 + 5.5 * s, 0.4, 0.4, 0.4))
		for i, x in { 11.45, 14.65, 17.85 } do
			b(`*{name}Toe{i}`, `*{name}Foot`, x, 1.4, z - 0.6, around(x, 1.4, z - 1.5, 0.3, 0.3, 0.3))
		end
	end
	b("Peak1", "Body", 0, 23.4, 7.5, -10, 26, -0.5, 10, 31, 9, around(0, 31.05, 15.2, 0.3, 0.3, 0.3))
	b("Peak2", "Peak1", 0, 30.2, 7.5, -8, 32, 1.5, 8, 37, 9, around(0, 36.65, 13.2, 0.3, 0.3, 0.3))
	b("Peak3", "Peak2", 0, 36, 7.5, -6, 38, 7, 6, 42, 8)
	for i, p in { { 24, 15.4 }, { 31, 13.4 }, { 36.8, 11.4 } } do -- cascade du dos
		b(`BackFall{i}`, `Peak{i}`, 0, p[1] + 5, p[2], -2, p[1] + 2, p[2] + 0.5, 2, p[1] + 4.5, p[2] + 1.6)
	end
	b("BackFall4", "Body", 0, 23, 18, around(0, 17.5, 18.1, 0.4, 0.4, 0.4))
	b("*SideFallTop", "Peak1", 9.1, 30, 1.8, around(9.1, 27.1, 1.8, 0.3, 0.3, 0.3))
	b("*SideFall", "Body", 14.4, 22, 1.1, 14.2, 16, -0.2, 15.6, 17.2, 2.7)
	b("*SideFoam", "Body", 15.1, 10.4, 1.1, around(15.1, 10.4, 1.1, 0.3, 0.3, 0.3))
	-- Cristal du générateur : fût, arête et pointe.
	local function crystal(name: string, parent: string, x: number, y: number, z: number, w: number, h: number)
		b(name, parent, x, y, z, x - w * 0.5, y + h * 0.2, z - w * 0.5, x + 0.3, y + h * 0.95, z + 0.3)
	end
	for i, c in { { 0, 41.6, 7.6, 5, 19, 3 }, { -4, 41.4, 9, 3, 10.6, 3 }, { 4, 41.4, 6, 3, 12, 3 }, { -8, 30.6, 6, 3, 9, 1 }, { 8.2, 30.6, 10, 3, 10, 1 }, { -6.6, 36.4, 5, 2, 5.6, 2 }, { 10.6, 23.4, 13, 2.8, 8, 0 }, { -11, 23.4, 13.6, 2.8, 7, 0 } } do
		crystal(`Crystal{i}`, if c[6] == 0 then "Body" else `Peak{c[6]}`, c[1], c[2], c[3], c[4], c[5])
	end
	for i, t in { { -9.4, 23.4, -4.6, 0.95 }, { 9.6, 23.4, -6, 0.85 }, { 8.4, 30.8, 4.6, 0.8 }, { -8.2, 30.8, 11.4, 0.8 } } do
		local x, y, z, s = t[1], t[2], t[3], t[4]
		b(`Tree{i}`, if i <= 2 then "Body" else "Peak1", x, y, z, x - 0.2, y, z - 0.2, x + 0.2, y + 4.5 * s, z + 0.2)
		b(`TreeTop{i}`, `Tree{i}`, x, y + 4.5 * s, z, x - 0.2, y + 4.5 * s, z - 0.2, x + 0.2, y + 9 * s, z + 0.2)
	end
	for i = 0, 6 do
		local w, y, z = 14 - 1.7 * i, 8 - 0.95 * i + 0.17 * i * i, 17 + 4.3 * i
		local top = y + 0.8 * w
		b(`Tail{i + 1}`, if i == 0 then "Body" else `Tail{i}`, 0, y + 0.4 * w, z, -0.5, y, z + 2.1, 0.5, top + 0.9, z + 2.7)
		if i % 2 == 1 then
			crystal(`TailCrystal{(i + 1) // 2}`, `Tail{i + 1}`, 0, top, z + 2.4, 1.9, 5.4)
		end
	end
	for i, x in { 0, -2.4, 2.4 } do
		crystal(`TailTip{i}`, "Tail7", x, 8.6, 47.6, 2.2, if i == 1 then 9 else 6)
	end
	-- Cous : même courbe de Bézier que neck(). Têtes : mêmes décalages que head().
	local function headAndNeck(name: string, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, open: number, gold: number, crest: { { number } })
		for i = 1, 9 do
			local t = (i - 1) / 8
			local u = 1 - t
			local c = p0 * u ^ 3 + p1 * (3 * u * u * t) + p2 * (3 * u * t * t) + p3 * t ^ 3
			local w = 9.4 - 3 * t
			b(`{name}Neck{i}`, if i == 1 then "Chest" else `{name}Neck{i - 1}`, c.X, c.Y - 2, c.Z, c.X - 0.2, c.Y - 0.2, c.Z - w / 2 - 0.2, c.X + 0.2, c.Y + 0.2, c.Z + 0.2)
		end
		local h = p3 + Vector3.yAxis
		local function bone(suffix: string, parent: string, px: number, py: number, pz: number, ...: number)
			local boxes = { ... }
			for k, v in boxes do
				boxes[k] = v + (h :: any)[({ "X", "Y", "Z" })[(k - 1) % 3 + 1]]
			end
			b(name .. suffix, name .. parent, h.X + px, h.Y + py, h.Z + pz, table.unpack(boxes))
		end
		bone("Head", "Neck9", 0, 1.5, 0, -6.2, -1.5, -8.5, 6.2, 11, 1)
		bone("Snout", "Head", 0, 2.4, -6, -4, -0.3, -14.5, 4, 3.5, -8.9)
		if open > 0 then
			bone("Jaw", "Head", 0, -0.5, 0, -0.3, -1.2 - open, -6.6, 0.3, -0.6 - open, -6, 3.2, -2.3, -12.6, 3.5, -1.9, -12.1, -3.5, -2.3, -12.6, -3.2, -1.9, -12.1)
			bone("Tongue", "Jaw", 0, -2.5, -6, around(0, -2.55, -9.8, 0.3, 0.3, 0.3))
		else
			bone("Jaw", "Head", 0, 0, 0, around(0, -0.9, -6.3, 0.2, 0.2, 0.2))
		end
		for side, s in { Right = 1, Left = -1 } do
			local function across(x0: number, x1: number): (number, number)
				return math.min(s * x0, s * x1), math.max(s * x0, s * x1)
			end
			local e0, e1 = across(2.2, 3.2)
			bone(`{side}Eye`, "Head", s * 3, gold, -6.2, e0, gold - 0.2, -7.1, e1, gold + 0.2, -6.35)
			local b0, b1 = across(1.5, 4.6)
			bone(`{side}Brow`, "Head", s * 3, 8, -6, b0, 7.5, -6.7, b1, 9, -6.1)
			bone(`{side}Fin1`, "Head", s * 5.6, 5.5, 1.4, around(s * 7.2, 6.1, 1.8, 0.3, 0.3, 0.3))
			bone(`{side}Fin2`, `{side}Fin1`, s * 8.6, 6.4, 2.4, around(s * 9.6, 6.8, 2.7, 0.3, 0.3, 0.3))
		end
		for i, c in crest do
			crystal(`{name}Crest{i}`, `{name}Head`, h.X + c[1], h.Y + 9.4, h.Z + c[2], c[3], c[4])
		end
	end
	local V = Vector3.new
	headAndNeck("Proud", V(0, 20, -11), V(0, 32, -20), V(0, 36, -2), V(0, 52, -11), 0, 6.2, { { 0, -2, 3.2, 13 }, { -3.4, -0.4, 2.4, 9 }, { 3.4, -0.4, 2.4, 9 }, { 0, 3, 2.4, 8 } })
	headAndNeck("Sleepy", V(-8, 18, -11), V(-22, 20, -20), V(-17, 30, -8), V(-19, 37, -15), 0, 5.6, { { 0, 0, 2.6, 7 }, { -3, 1.6, 2, 5 }, { 3, 2, 2, 4.6 } })
	headAndNeck("Fierce", V(8, 18, -11), V(22, 18, -22), V(17, 32, -8), V(19, 43, -17), 3.2, 6.2, { { 0, -3, 2.4, 8 }, { 0, 0, 2.4, 9.4 }, { 0, 3, 2.2, 7 } })
	b("Flower", "SleepyHead", -14.3, 46.8, -18.5, -14.5, 47.2, -18.7, -14.1, 48.4, -18.3)
end

function CreatureBones.get(name: string): { Bone }?
	return species[name]
end

-- Os de chaque bloc de la créature, `boxes` (7 nombres par bloc) : indices dans la liste d'os.
function CreatureBones.assign(name: string, boxes: { number }): { number }
	local bones, spot = species[name], THICK_SPOT[name] or SPOT
	local result: { number } = {}
	for b = 1, #boxes, 7 do
		local sx, sy, sz = boxes[b + 3], boxes[b + 4], boxes[b + 5]
		local x, y, z = boxes[b] + sx / 2, boxes[b + 1] + sy / 2, boxes[b + 2] + sz / 2
		local best, bestVolume = 1, math.huge
		if math.min(sx, sy, sz) < spot then
			for h = 1, b - 7, 7 do
				local volume = boxes[h + 3] * boxes[h + 4] * boxes[h + 5]
				local inside = math.abs(x - boxes[h] - boxes[h + 3] / 2) <= boxes[h + 3] / 2 + 0.02
					and math.abs(y - boxes[h + 1] - boxes[h + 4] / 2) <= boxes[h + 4] / 2 + 0.02
					and math.abs(z - boxes[h + 2] - boxes[h + 5] / 2) <= boxes[h + 5] / 2 + 0.02
				if inside and math.min(boxes[h + 3], boxes[h + 4], boxes[h + 5]) >= spot and volume < bestVolume then
					best, bestVolume = result[(h + 6) / 7], volume
				end
			end
		end
		if bestVolume == math.huge then
			for i, bone in bones do
				local r = bone.Boxes
				for k = 1, #r, 6 do
					local volume = (r[k + 3] - r[k]) * (r[k + 4] - r[k + 1]) * (r[k + 5] - r[k + 2])
					if volume < bestVolume and x >= r[k] and y >= r[k + 1] and z >= r[k + 2] and x <= r[k + 3] and y <= r[k + 4] and z <= r[k + 5] then
						best, bestVolume = i, volume
					end
				end
			end
		end
		table.insert(result, best)
	end
	return result
end

return CreatureBones
