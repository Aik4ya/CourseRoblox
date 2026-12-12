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

-- Boîtes minuscules autour de centres de blocs (x, y, z, x, y, z…) : os écrits par les générateurs de art/creatures.
local function centers(...: number): ...number
	local v, out = { ... }, {}
	for i = 1, #v, 3 do
		for _, n in { v[i] - 0.05, v[i + 1] - 0.05, v[i + 2] - 0.05, v[i] + 0.05, v[i + 1] + 0.05, v[i + 2] + 0.05 } do
			table.insert(out, n)
		end
	end
	return table.unpack(out)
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
	b("*Eye", "Head", 1.36, 33.9, -12.1, around(1.36, 33.8, -12.2, 1.25, 0.6, 0.4))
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
	b("*Eye", "Head", 2.25, 32.8, -16.1, around(2.25, 32.6, -16.4, 2, 1.5, 0.6))
	b("*Brow", "Head", 2.4, 34.6, -16.4, around(2.45, 35, -16.4, 2.4, 0.7, 0.4))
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

-- Montagnes enneigées (zone 7) : squelettes générés, les mêmes règles (strict nécessaire, puis le plus d'os possible pour l'épique et la légendaire).

do -- Sapinot (os écrits par art/creatures/snow_mountains_creatures.py : modifier les deux ensemble)
	local b = skeleton("FirHare")
	b("Body", nil, 0, 6, 1)
	b("*BackLeg", "Body", 6.5, 5, 4, centers(6.5, 1.3, 5.2, 6.5, 4.4, 4.7, 5.2, 0.45, 0.5, 7.2, 0.45, 0.5))
	b("*FrontLeg", "Body", 3.4, 5, -6.4, centers(3.4, 1.3, -6.2, 3.4, 4.1, -6))
	b("Head", "Body", 0, 9.5, -5, centers(0, 12.9, -7, 0, 12.8, -7, 0, 17.3, -7.2, 0, 10.7, -11.6, 0, 11.8, -12.2, 0, 10.05, -12.25, 0, 9.6, -12.3, 4.5, 10.8, -11.55, -4.5, 10.8, -11.55, 2.9, 13.6, -11.7, -2.9, 13.6, -11.7, 2.88, 14.25, -12, -2.88, 14.25, -12, 3.71, 12.88, -12, -3.71, 12.88, -12))
	b("*Ear", "Head", 3, 17, -6.8, centers(3, 21.7, -6.8, 3, 21.4, -8.05, 3, 26.9, -6.8))
	b("Tree", "Body", 0, 12.4, 3.4, centers(0, 13.48, 3.4, 0, 16.2, 3.4, 0, 18.36, 3.4, 0, 19.72, 3.4, 0, 21.88, 3.4, 0, 23.24, 3.4, 0, 25.4, 3.4, 0, 25.96, 3.4))
	b("Tail", "Body", 0, 5.6, 8.2, centers(0, 5.7, 9, 0, 5.7, 10.8, 0, 6, 9.6, 0, 8.05, 9.2))
end

do -- Luglutre (os écrits par art/creatures/snow_mountains_creatures.py : modifier les deux ensemble)
	local b = skeleton("SledOtter")
	b("Sled", nil, 0, 1.4, 0)
	b("Body", "Sled", 0, 3, 2, centers(0, 5.4, 2.3, 0, 4.9, 8.8, 0, 8.3, 2.5, 5.5, 3.8, 7.7, -5.5, 3.8, 7.7, 5.4, 3.1, 9.9, -5.4, 3.1, 9.9, 0, 7.6, -4.9, 0, 7.5, -8.7, -2, 8.8, 2.4, 1.9, 8.8, 4.9, -0.1, 8.8, 0.3, 4.82, 9.7, -5.3, -4.82, 9.7, -5.3))
	b("*Arm", "Body", 4.7, 11, -8.8, centers(4.7, 9.3, -8.8, 4.7, 5, -11.2, 3.9, 3.7, -13.1, 4.9, 3.7, -13.1))
	b("Head", "Body", 0, 12, -6.4, centers(0, 15.3, -6.4, 0, 18.9, -6.4, 0, 19.2, -6.5, 0, 13.8, -11.1, 0, 15.15, -12.1, 0, 13.2, -12, 4.4, 14, -11.9, -4.4, 14, -11.9, 4.15, 13.1, -11.9, -4.15, 13.1, -11.9, 5.8, 13.35, -11.9, -5.8, 13.35, -11.9, 5, 12.55, -11.9, -5, 12.55, -11.9, 3.9, 15.6, -10.5, -3.9, 15.6, -10.5, 2.3, 16.6, -10.7, -2.3, 16.6, -10.7, 2.28, 17.16, -11, -2.28, 17.16, -11, 2.98, 15.96, -11, -2.98, 15.96, -11, 4.3, 18.9, -6.5, -4.3, 18.9, -6.5))
	b("Tail1", "Body", 0, 4.8, 9.6, centers(0, 4.8, 12.1))
	b("Tail2", "Tail1", 0, 4.4, 14.4, centers(0, 4.4, 16.4, 0, 4, 19.3))
end

do -- Chouragan (os écrits par art/creatures/snow_mountains_creatures.py : modifier les deux ensemble)
	local b = skeleton("StormOwl")
	b("Body", nil, 0, 3, 0)
	b("*Foot", "Body", 3, 2.5, -4, centers(3, 0.7, -4.3, 3, 2.4, -3.8, 1.85, 0.4, -6.4, 3.75, 0.4, -6.4))
	b("*Wing", "Body", 7, 14, -0.5, centers(7, 10.5, 0.6, 7.1, 10.2, -3.3, 7, 16, 0.5, 9.7, 12.3, 0, 11.2, 12.4, -0.1, 9.5, 14.9, 0))
	b("*Swirl", "*Wing", 15, 10.3, -1, centers(15, 6.84, -1, 17.76, 10.68, -1, 15.84, 12.84, -1, 13.92, 10.56, -1, 15.84, 9.96, -1.1, 12.1, 9.28, -1, 19.92, 14.52, -1.4, 20.54, 10.58, -1.3, 20.06, 5.3, -1.5, 15.45, 15.09, -1.35))
	b("Head", "Body", 0, 15.6, -0.5, centers(0, 20.1, -0.5, 0, 19.9, -6.1, 0, 25, -0.5, 2.5, 20.6, -6.9, -2.5, 20.6, -6.9, 2.48, 21.26, -7.2, -2.48, 21.26, -7.2, 3.3, 19.88, -7.2, -3.31, 19.88, -7.2, 0, 18.4, -7.1, 0, 17.1, -7.1, 5, 25.6, -2.2, -5, 25.6, -2.2, 5.6, 27.5, -2.2, -5.6, 27.5, -2.2, 6, 28.9, -2.4, -6, 28.9, -2.4))
	b("Tail", "Body", 0, 5, 5, centers(0, 5.2, 7, 0, 3.8, 9.8, 0, 2.8, 11.4, 1.5, 1.9, 12.8, -1.3, 1.1, 14.1, 0.6, 0.8, 15.25))
end

do -- Givrélan (os écrits par art/creatures/snow_mountains_creatures.py : modifier les deux ensemble)
	local b = skeleton("FrostMoose")
	b("Body", nil, 0, 20, 0)
	b("*FrontLeg", "Body", 5.6, 16.4, -9.8, centers(5.6, 13.2, -9.8))
	b("*FrontShin", "*FrontLeg", 5.6, 10, -10, centers(5.6, 6.4, -10))
	b("*FrontHoof", "*FrontShin", 5.6, 2.8, -10, centers(5.7, 2.9, -10, 5.7, 1.1, -10, 5.6, 0.7, -12.5))
	b("*BackLeg", "Body", 5.6, 16.4, 10.2, centers(5.6, 13.2, 10.2))
	b("*BackShin", "*BackLeg", 5.6, 10, 10, centers(5.6, 6.4, 10))
	b("*BackHoof", "*BackShin", 5.6, 2.8, 10, centers(5.7, 2.9, 10, 5.7, 1.1, 10, 5.6, 0.7, 7.5))
	b("*SideIcicle1", "Body", 7.5, 24, -12, centers(7.5, 23.4, -12))
	b("*SideIcicle2", "Body", 7.5, 24, -3, centers(7.5, 23.2, -3))
	b("*SideIcicle3", "Body", 7.5, 24, 7, centers(7.5, 23.5, 7))
	b("Mane", "Body", 0, 29, -15, centers(0, 23.5, -15.1, 0, 15.9, -16.5, 0, 30.5, -13.5))
	b("Icicle1", "Mane", -4.2, 13.4, -18, centers(-4.2, 12.6, -18))
	b("Icicle2", "Mane", -2.6, 13.4, -18, centers(-2.6, 12.1, -18))
	b("Icicle3", "Mane", -1, 13.4, -18, centers(-1, 12.8, -18))
	b("Icicle4", "Mane", 0.6, 13.4, -18, centers(0.6, 12.4, -18))
	b("Icicle5", "Mane", 2.2, 13.4, -18, centers(2.2, 12.7, -18))
	b("Icicle6", "Mane", 3.8, 13.4, -18, centers(3.8, 12.2, -18))
	b("Neck", "Body", 0, 25, -17, centers(0, 28.5, -17))
	b("Head", "Neck", 0, 30, -22, centers(0, 32.7, -22.5, 0, 37.7, -22.5))
	b("Snout", "Head", 0, 30, -27, centers(0, 29.4, -30.3, 0, 32.6, -30.2, 2.2, 31, -34.1, -2.2, 31, -34.1, 0, 27.65, -34.05))
	b("Beard1", "Head", 0, 27, -28.5, centers(0, 24.3, -28.5))
	b("Beard2", "Beard1", 0, 21.6, -28.6, centers(0, 20.6, -28.6))
	b("Beard3", "Beard2", 0, 19.4, -28.8, centers(0, 18.7, -28.8))
	b("*Eye", "Head", 2.85, 34.2, -27, centers(2.85, 34.2, -27.1, 2.85, 34.2, -27.5, 2.45, 33.7, -27.75, 2.15, 34.25, -27.95))
	b("*Brow", "Head", 2.8, 36, -27.4, centers(1.7, 36.05, -27.4, 4, 36.65, -27.4))
	b("*Ear", "Head", 5, 36, -22.5, centers(6.3, 36, -22.5, 8.3, 36.2, -22.6))
	b("*AntlerBase", "Head", 3.7, 37.6, -23.7, centers(3.7, 39.2, -23.7))
	b("*Palm", "*AntlerBase", 5, 40.5, -23.5, centers(9.9, 41, -23.5, 9.6, 42.2, -23.5, 15.4, 40.3, -23.5))
	b("*Tine1", "*Palm", 6, 42, -24.2, centers(6, 44.5, -24.2))
	b("*TineTip1", "*Tine1", 6, 47, -24.2, centers(6, 47.6, -24.2))
	b("*Tine2", "*Palm", 8.8, 42, -24.2, centers(8.8, 45.7, -24.2))
	b("*TineTip2", "*Tine2", 8.8, 49.4, -24.2, centers(8.8, 50, -24.2))
	b("*Tine3", "*Palm", 11.6, 42, -24.2, centers(11.6, 45.1, -24.2))
	b("*TineTip3", "*Tine3", 11.6, 48.2, -24.2, centers(11.6, 48.8, -24.2))
	b("*Tine4", "*Palm", 14.2, 42, -24.2, centers(14.2, 44.2, -24.2))
	b("*TineTip4", "*Tine4", 14.2, 46.4, -24.2, centers(14.2, 47, -24.2))
	b("*FrontTine1", "*Palm", 7.1, 42, -26.9, centers(7.1, 44.1, -26.9))
	b("*FrontTine2", "*Palm", 10.3, 42, -26.9, centers(10.3, 44.7, -26.9))
	b("*FrontTine3", "*Palm", 13.1, 42, -26.9, centers(13.1, 43.7, -26.9))
	b("*Drip1", "*Palm", 5.25, 40, -26.95, centers(5.25, 38.4, -26.95, 5.25, 36.4, -26.95))
	b("*Drip2", "*Palm", 6.85, 40, -26.95, centers(6.85, 37.3, -26.95, 6.85, 34.2, -26.95))
	b("*Drip3", "*Palm", 8.45, 40, -26.95, centers(8.45, 38, -26.95, 8.45, 35.6, -26.95))
	b("*Drip4", "*Palm", 10.05, 40, -26.95, centers(10.05, 36.6, -26.95, 10.05, 32.8, -26.95))
	b("*Drip5", "*Palm", 11.65, 40, -26.95, centers(11.65, 37.5, -26.95, 11.65, 34.6, -26.95))
	b("*Drip6", "*Palm", 13.25, 40, -26.95, centers(13.25, 36.2, -26.95, 13.25, 32, -26.95))
	b("*Drip7", "*Palm", 15.05, 40, -26.95, centers(15.05, 35.3, -26.95, 15.05, 30.2, -26.95))
	b("*Drip8", "*Palm", 16.65, 40, -26.95, centers(16.65, 36.7, -26.95, 16.65, 33, -26.95))
	b("*SideDrip", "*Palm", 15.9, 39, -25.5, centers(15.9, 35, -25.5, 15.9, 30.6, -25.5))
	b("Tree1", "Body", 0, 28.2, -8, centers(0, 28.88, -8, 0, 30.32, -8, 0, 31.47, -7.99))
	b("TreeTop1", "Tree1", 0, 31.26, -8, centers(0, 32.2, -8, 0, 33.34, -8, 0, 34.07, -8, 0.01, 35.21, -8, 0.01, 35.51, -8))
	b("Tree2", "Body", -3.8, 28.2, -1, centers(-3.8, 28.76, -1, -3.8, 29.95, -1, -3.8, 30.89, -1))
	b("TreeTop2", "Tree2", -3.8, 30.72, -1, centers(-3.8, 31.49, -1, -3.8, 32.43, -1, -3.8, 33.03, -1, -3.8, 33.97, -1, -3.8, 34.22, -1))
	b("Tree3", "Body", 3.8, 28.2, 1.6, centers(3.79, 28.73, 1.59, 3.8, 29.85, 1.6, 3.8, 30.74, 1.6))
	b("TreeTop3", "Tree3", 3.8, 30.58, 1.6, centers(3.8, 31.3, 1.6, 3.8, 32.2, 1.6, 3.8, 32.76, 1.6, 3.8, 33.64, 1.6, 3.8, 33.88, 1.6))
	b("Tree4", "Body", 0, 28.2, 6.4, centers(0, 28.82, 6.4, 0, 30.15, 6.4, 0, 31.21, 6.4))
	b("TreeTop4", "Tree4", 0, 31.01, 6.4, centers(0, 31.87, 6.39, -0.01, 32.91, 6.4, 0, 33.58, 6.4, 0, 34.63, 6.4, 0, 34.91, 6.4))
	b("Tree5", "Body", -3.6, 28.2, 11, centers(-3.6, 28.68, 11, -3.6, 29.7, 11, -3.6, 30.51, 11))
	b("TreeTop5", "Tree5", -3.6, 30.36, 11, centers(-3.6, 31.02, 11, -3.6, 31.83, 11, -3.6, 32.34, 11, -3.6, 33.15, 11, -3.6, 33.36, 11))
	b("Tree6", "Body", 3.6, 28.2, 12.6, centers(3.59, 28.65, 12.6, 3.6, 29.59, 12.6, 3.6, 30.36, 12.6))
	b("TreeTop6", "Tree6", 3.6, 30.22, 12.6, centers(3.6, 30.83, 12.6, 3.6, 31.59, 12.6, 3.6, 32.06, 12.61, 3.6, 32.82, 12.61, 3.6, 33.02, 12.6))
	b("Tail", "Body", 0, 26.5, 15, centers(0, 24.3, 15.2, 0, 21.9, 16.4))
end

do -- Aurorynx (os écrits par art/creatures/snow_mountains_creatures.py : modifier les deux ensemble)
	local b = skeleton("AuroraLynx")
	b("Body", nil, 0, 21, 0)
	b("*FrontLeg", "Body", 6.8, 20, -14, centers(6.6, 16, -13))
	b("*FrontShin", "*FrontLeg", 6.6, 12, -13.1, centers(6.6, 7.7, -13.1))
	b("*FrontPaw", "*FrontShin", 6.6, 3, -13.5, centers(6.6, 1.7, -13.9))
	b("*FrontToe1", "*FrontPaw", 4.7, 1, -17.4, centers(4.7, 0.5, -17.5))
	b("*FrontToe2", "*FrontPaw", 6.7, 1, -17.4, centers(6.7, 0.5, -17.5))
	b("*FrontToe3", "*FrontPaw", 8.7, 1, -17.4, centers(8.7, 0.5, -17.5))
	b("*FrontCloud1", "*FrontPaw", 6.7, 3.7, -17.5, centers(6.7, 3.7, -17.5))
	b("*FrontCloud2", "*FrontPaw", 10.1, 4.5, -14.5, centers(10.1, 4.5, -14.5))
	b("*FrontCloud3", "*FrontPaw", 6.5, 3.9, -10.5, centers(6.5, 3.9, -10.5))
	b("*FrontCloud4", "*FrontPaw", 10.1, 5.9, -15.5, centers(10.1, 5.9, -15.5))
	b("*FrontCloud5", "*FrontPaw", 2.7, 2.1, -19.1, centers(2.7, 2.1, -19.1))
	b("*BackLeg", "Body", 6.8, 20, 11, centers(7.2, 17, 12.5, 10.2, 17, 12))
	b("*BackShin", "*BackLeg", 6.6, 12, 11.9, centers(6.6, 7.7, 11.9))
	b("*BackPaw", "*BackShin", 6.6, 3, 11.5, centers(6.6, 1.7, 11.1))
	b("*BackToe1", "*BackPaw", 4.7, 1, 7.6, centers(4.7, 0.5, 7.5))
	b("*BackToe2", "*BackPaw", 6.7, 1, 7.6, centers(6.7, 0.5, 7.5))
	b("*BackToe3", "*BackPaw", 8.7, 1, 7.6, centers(8.7, 0.5, 7.5))
	b("*BackCloud1", "*BackPaw", 6.7, 3.7, 7.5, centers(6.7, 3.7, 7.5))
	b("*BackCloud2", "*BackPaw", 10.1, 4.5, 10.5, centers(10.1, 4.5, 10.5))
	b("*BackCloud3", "*BackPaw", 6.5, 3.9, 14.5, centers(6.5, 3.9, 14.5))
	b("*BackCloud4", "*BackPaw", 10.1, 5.9, 9.5, centers(10.1, 5.9, 9.5))
	b("*BackCloud5", "*BackPaw", 2.7, 2.1, 5.9, centers(2.7, 2.1, 5.9))
	b("Peak1", "Body", 0, 28, 1.5, centers(0, 31, 1.5, 6.4, 30.1, -1, -6.4, 30.1, -1, 0, 34, 1.5, 6.4, 32.6, -4, -6.4, 32.6, -4))
	b("Peak2", "Peak1", 0, 34, 2, centers(0, 37, 2, 0, 40.1, 2, 4.6, 38.4, -2.3, -4.6, 38.4, -2.3))
	b("Peak3", "Peak2", 0, 40, 2, centers(0, 42.5, 2, 0, 45.6, 2, 0, 47, 1.6))
	b("Wisp1", "Peak3", 0, 47, 5.6, centers(0, 47.1, 7.6))
	b("Wisp2", "Wisp1", 0, 47.6, 9.4, centers(0.1, 47.6, 10.9))
	b("Wisp3", "Wisp2", 0, 48, 12.4, centers(0, 48.1, 13.4))
	b("Tree1", "Peak1", -6, 34.6, -5.4, centers(-6, 34.92, -5.4, -6, 35.6, -5.4, -6, 36.14, -5.4))
	b("TreeTop1", "Tree1", -6, 36.04, -5.4, centers(-6, 36.48, -5.4, -6, 37.02, -5.4, -6, 37.36, -5.4, -6, 37.9, -5.4, -6, 38.04, -5.4))
	b("Tree2", "Peak1", 6.2, 34.6, 6.4, centers(6.2, 34.94, 6.4, 6.2, 35.65, 6.4, 6.2, 36.21, 6.4))
	b("TreeTop2", "Tree2", 6.2, 36.11, 6.4, centers(6.21, 36.57, 6.41, 6.21, 37.14, 6.41, 6.2, 37.5, 6.4, 6.2, 38.06, 6.4, 6.2, 38.21, 6.4))
	b("Neck", "Body", 0, 26, -17, centers(0, 30, -18, 0, 25, -23.2))
	b("Head", "Neck", 0, 30, -23, centers(0, 35.5, -25.5, 0, 41.5, -25.6))
	b("*Ruff1", "Head", 7.5, 29, -26, centers(9, 29.6, -26))
	b("*Ruff2", "*Ruff1", 11, 28, -26, centers(11.9, 27.3, -26))
	b("*Ruff3", "*Ruff2", 12.8, 26.5, -26, centers(13.6, 25.5, -25.9))
	b("Ruff", "Head", 0, 29, -27.4, centers(0, 27.7, -27.4))
	b("Snout", "Head", 0, 31, -31, centers(0, 31.9, -32.1, 0, 34.2, -33.7, 0, 31.05, -33.7, 0, 32.3, -33.7))
	b("Jaw", "Head", 0, 30.4, -30.6, centers(1.6, 30.3, -33.85, -1.6, 30.3, -33.85, 0, 28.8, -31.8, 0, 29.75, -33))
	b("*Eye", "Head", 3.25, 36.8, -31, centers(3.25, 36.8, -31.1, 3.25, 36.8, -31.5, 2.85, 36.3, -31.75, 2.55, 36.85, -31.95))
	b("*Brow", "Head", 3.2, 38.8, -31.4, centers(2.1, 38.65, -31.4, 4.4, 39.25, -31.4))
	b("Mark", "Head", 0, 38.4, -31, centers(0, 39.6, -31.1, 0, 41.2, -31.05))
	b("*Ear", "Head", 5.4, 42, -25.5, centers(5.4, 44.5, -25.5, 5.4, 44.4, -27.15))
	b("*EarTuft", "*Ear", 5.5, 47, -25.7, centers(5.5, 48.3, -25.7, 5.5, 50.2, -25.7))
	b("Aurora1_1", "Neck", -19, 22, -15.8, centers(-19, 23.45, -15.8, -17.85, 26.15, -15.2))
	b("Aurora1_2", "Aurora1_1", -17.4, 27.4, -14.6, centers(-17.4, 28.85, -14.6, -17.92, 31.55, -14))
	b("Aurora1_3", "Aurora1_2", -19.09, 32.8, -13.4, centers(-19.09, 34.25, -13.4, -20.21, 36.95, -12.8))
	b("Aurora1_4", "Aurora1_3", -20.59, 38.2, -12.2, centers(-20.59, 39.65, -12.2))
	b("Aurora2_1", "Neck", -14.29, 22.83, -16.47, centers(-14.29, 24.28, -16.47, -14.45, 26.98, -15.87))
	b("Aurora2_2", "Aurora2_1", -15.45, 28.23, -15.27, centers(-15.45, 29.68, -15.27, -16.68, 32.38, -14.67))
	b("Aurora2_3", "Aurora2_2", -17.4, 33.63, -14.07, centers(-17.4, 35.08, -14.07, -17.16, 37.78, -13.47))
	b("Aurora2_4", "Aurora2_3", -16.12, 39.03, -12.87, centers(-16.12, 40.48, -12.87, -14.91, 43.18, -12.27))
	b("Aurora3_1", "Neck", -11.84, 23.67, -17.13, centers(-11.84, 25.12, -17.13, -13.08, 27.82, -16.53))
	b("Aurora3_2", "Aurora3_1", -14.06, 29.07, -15.93, centers(-14.06, 30.52, -15.93, -14.2, 33.22, -15.33))
	b("Aurora3_3", "Aurora3_2", -13.41, 34.47, -14.73, centers(-13.41, 35.92, -14.73, -12.17, 38.62, -14.13))
	b("Aurora3_4", "Aurora3_3", -11.23, 39.87, -13.53, centers(-11.23, 41.32, -13.53, -11.16, 44.02, -12.93))
	b("Aurora3_5", "Aurora3_4", -12.01, 45.27, -12.33, centers(-12.01, 46.72, -12.33))
	b("Aurora4_1", "Neck", -10.6, 24.5, -17.8, centers(-10.6, 25.95, -17.8, -11.1, 28.65, -17.2))
	b("Aurora4_2", "Aurora4_1", -10.63, 29.9, -16.6, centers(-10.63, 31.35, -16.6, -9.47, 34.05, -16))
	b("Aurora4_3", "Aurora4_2", -8.33, 35.3, -15.4, centers(-8.33, 36.75, -15.4, -7.9, 39.45, -14.8))
	b("Aurora4_4", "Aurora4_3", -8.44, 40.7, -14.2, centers(-8.44, 42.15, -14.2, -9.62, 44.85, -13.6))
	b("Aurora4_5", "Aurora4_4", -10.73, 46.1, -13, centers(-10.73, 47.55, -13))
	b("Aurora5_1", "Neck", -7.75, 25.33, -18.47, centers(-7.75, 26.78, -18.47, -6.78, 29.48, -17.87))
	b("Aurora5_2", "Aurora5_1", -5.54, 30.73, -17.27, centers(-5.54, 32.18, -17.27, -4.78, 34.88, -16.67))
	b("Aurora5_3", "Aurora5_2", -4.97, 36.13, -16.07, centers(-4.97, 37.58, -16.07, -5.98, 40.28, -15.47))
	b("Aurora5_4", "Aurora5_3", -7.2, 41.53, -14.87, centers(-7.2, 42.98, -14.87, -7.9, 45.68, -14.27))
	b("Aurora5_5", "Aurora5_4", -7.65, 46.93, -13.67, centers(-7.65, 48.38, -13.67, -6.6, 51.08, -13.07))
	b("Aurora6_1", "Neck", -2.82, 26.17, -19.13, centers(-2.82, 27.62, -19.13, -1.81, 30.32, -18.53))
	b("Aurora6_2", "Aurora6_1", -1.61, 31.57, -17.93, centers(-1.61, 33.02, -17.93, -2.37, 35.72, -17.33))
	b("Aurora6_3", "Aurora6_2", -3.6, 36.97, -16.73, centers(-3.6, 38.42, -16.73, -4.57, 41.12, -16.13))
	b("Aurora6_4", "Aurora6_3", -4.69, 42.37, -15.53, centers(-4.69, 43.82, -15.53, -3.89, 46.52, -14.93))
	b("Aurora6_5", "Aurora6_4", -2.64, 47.77, -14.33, centers(-2.64, 49.22, -14.33, -1.72, 51.92, -13.73))
	b("Aurora6_6", "Aurora6_5", -1.67, 53.17, -13.13, centers(-1.67, 54.62, -13.13))
	b("Aurora7_1", "Neck", 1.6, 27, -19.8, centers(1.6, 28.45, -19.8, 1.18, 31.15, -19.2))
	b("Aurora7_2", "Aurora7_1", 0.04, 32.4, -18.6, centers(0.04, 33.85, -18.6, -1.12, 36.55, -18))
	b("Aurora7_3", "Aurora7_2", -1.6, 37.8, -17.4, centers(-1.6, 39.25, -17.4, -1.11, 41.95, -16.8))
	b("Aurora7_4", "Aurora7_3", 0.05, 43.2, -16.2, centers(0.05, 44.65, -16.2, 1.18, 47.35, -15.6))
	b("Aurora7_5", "Aurora7_4", 1.6, 48.6, -15, centers(1.6, 50.05, -15, 1.04, 52.75, -14.4))
	b("Aurora7_6", "Aurora7_5", -0.15, 54, -13.8, centers(-0.15, 55.45, -13.8))
	b("Aurora8_1", "Neck", 3.68, 26.17, -19.13, centers(3.68, 27.62, -19.13, 2.43, 30.32, -18.53))
	b("Aurora8_2", "Aurora8_1", 1.64, 31.57, -17.93, centers(1.64, 33.02, -17.93, 1.77, 35.72, -17.33))
	b("Aurora8_3", "Aurora8_2", 2.75, 36.97, -16.73, centers(2.75, 38.42, -16.73, 3.98, 41.12, -16.13))
	b("Aurora8_4", "Aurora8_3", 4.72, 42.37, -15.53, centers(4.72, 43.82, -15.53, 4.52, 46.52, -14.93))
	b("Aurora8_5", "Aurora8_4", 3.5, 47.77, -14.33, centers(3.5, 49.22, -14.33, 2.27, 51.92, -13.73))
	b("Aurora8_6", "Aurora8_5", 1.59, 53.17, -13.13, centers(1.59, 54.62, -13.13))
	b("Aurora9_1", "Neck", 5.01, 25.33, -18.47, centers(5.01, 26.78, -18.47, 4.77, 29.48, -17.87))
	b("Aurora9_2", "Aurora9_1", 5.47, 30.73, -17.27, centers(5.47, 32.18, -17.27, 6.7, 34.88, -16.67))
	b("Aurora9_3", "Aurora9_2", 7.71, 36.13, -16.07, centers(7.71, 37.58, -16.07, 7.88, 40.28, -15.47))
	b("Aurora9_4", "Aurora9_3", 7.11, 41.53, -14.87, centers(7.11, 42.98, -14.87, 5.87, 45.68, -14.27))
	b("Aurora9_5", "Aurora9_4", 4.91, 46.93, -13.67, centers(4.91, 48.38, -13.67, 4.82, 51.08, -13.07))
	b("Aurora10_1", "Neck", 8.28, 24.5, -17.8, centers(8.28, 25.95, -17.8, 9.39, 28.65, -17.2))
	b("Aurora10_2", "Aurora10_1", 10.57, 29.9, -16.6, centers(10.57, 31.35, -16.6, 11.1, 34.05, -16))
	b("Aurora10_3", "Aurora10_2", 10.66, 35.3, -15.4, centers(10.66, 36.75, -15.4, 9.51, 39.45, -14.8))
	b("Aurora10_4", "Aurora10_3", 8.36, 40.7, -14.2, centers(8.36, 42.15, -14.2, 7.9, 44.85, -13.6))
	b("Aurora10_5", "Aurora10_4", 8.41, 46.1, -13, centers(8.41, 47.55, -13))
	b("Aurora11_1", "Neck", 13.34, 23.67, -17.13, centers(13.34, 25.12, -17.13, 14.18, 27.82, -16.53))
	b("Aurora11_2", "Aurora11_1", 14.1, 29.07, -15.93, centers(14.1, 30.52, -15.93, 13.15, 33.22, -15.33))
	b("Aurora11_3", "Aurora11_2", 11.91, 34.47, -14.73, centers(11.91, 35.92, -14.73, 11.13, 38.62, -14.13))
	b("Aurora11_4", "Aurora11_3", 11.28, 39.87, -13.53, centers(11.28, 41.32, -13.53, 12.27, 44.02, -12.93))
	b("Aurora11_5", "Aurora11_4", 13.5, 45.27, -12.33, centers(13.5, 46.72, -12.33))
	b("Aurora12_1", "Neck", 17.41, 22.83, -16.47, centers(17.41, 24.28, -16.47, 16.75, 26.98, -15.87))
	b("Aurora12_2", "Aurora12_1", 15.53, 28.23, -15.27, centers(15.53, 29.68, -15.27, 14.49, 32.38, -14.67))
	b("Aurora12_3", "Aurora12_2", 14.27, 33.63, -14.07, centers(14.27, 35.08, -14.07, 15, 37.78, -13.47))
	b("Aurora12_4", "Aurora12_3", 16.23, 39.03, -12.87, centers(16.23, 40.48, -12.87, 17.22, 43.18, -12.27))
	b("Aurora13_1", "Neck", 19.17, 22, -15.8, centers(19.17, 23.45, -15.8, 17.98, 26.15, -15.2))
	b("Aurora13_2", "Aurora13_1", 17.4, 27.4, -14.6, centers(17.4, 28.85, -14.6, 17.8, 31.55, -14))
	b("Aurora13_3", "Aurora13_2", 18.92, 32.8, -13.4, centers(18.92, 34.25, -13.4, 20.09, 36.95, -12.8))
	b("Aurora13_4", "Aurora13_3", 20.6, 38.2, -12.2, centers(20.6, 39.65, -12.2))
	b("Tail1", "Body", 0, 24, 12.3, centers(0, 24, 15.63))
	b("Tail2", "Tail1", 1.43, 25.73, 14.77, centers(1.43, 25.73, 17.95))
	b("Tail3", "Tail2", 1.29, 27.87, 16.91, centers(1.3, 27.87, 19.94))
	b("Tail4", "Tail3", -0.25, 30.31, 18.8, centers(-0.25, 30.31, 21.68, -0.25, 30.36, 21.84))
	b("Tail5", "Tail4", -1.52, 32.96, 20.52, centers(-1.52, 32.97, 23.25, -1.53, 33.01, 23.41))
	b("Tail6", "Tail5", -1.13, 35.72, 22.16, centers(-1.13, 35.73, 24.74, -1.13, 35.77, 24.88))
	b("Tail7", "Tail6", 0.5, 38.5, 23.8, centers(0.5, 38.5, 26.23, 0.5, 38.55, 26.36))
	b("Tail8", "Tail7", 1.58, 41.19, 25.52, centers(1.59, 41.19, 27.8, 1.58, 41.24, 27.93))
	b("Tail9", "Tail8", 0.94, 43.7, 27.41, centers(0.94, 43.71, 29.54, 0.94, 43.75, 29.66))
	b("Tail10", "Tail9", -0.73, 45.94, 29.55, centers(-0.73, 45.94, 31.53, -0.73, 45.99, 31.64))
	b("Tail11", "Tail10", -1.6, 47.8, 32.02, centers(-1.59, 47.8, 33.85, -1.6, 47.85, 33.96))
	b("Tail12", "Tail11", -0.72, 49.18, 34.91, centers(-0.72, 49.19, 36.59, -0.73, 49.23, 36.68))
	b("Tail13", "Tail12", 0.95, 50, 38.3, centers(0.95, 50, 39.83, 0.95, 50.05, 39.91))
end

-- Royaume de glace (zone 8) : squelettes générés, mêmes règles.

do -- Sablingouin (os écrits par art/creatures/ice_kingdom_creatures.py : modifier les deux ensemble)
	local b = skeleton("HourglassPenguin")
	b("Body", nil, 0, 8, 0)
	b("*Foot", "Body", 2.9, 1, -2.5, centers(2.9, 0.6, -2.7, 2.8, 1.7, -0.8))
	b("*Flipper", "Body", 6, 15.6, 0, centers(6.4, 11, -0.1, 6.4, 6.1, -0.2))
	b("Head", "Body", 0, 17, -0.5, centers(0, 20.8, -0.5, 0, 20.3, -5.1, 0, 25, -0.5, 0, 19.2, -6.6, 0, 18.3, -6.5, 3.3, 19.05, -5.6, -3.3, 19.05, -5.6, 2.1, 21.4, -5.9, -2.1, 21.4, -5.9, 2.08, 21.96, -6.2, -2.08, 21.96, -6.2, 2.78, 20.76, -6.2, -2.78, 20.76, -6.2, 0, 25.9, -0.8, 1.9, 27.1, -2.7, -1.9, 27.1, -2.7, 0, 27.4, -2.7, 0, 28.7, -2.7))
end

do -- Tourmorse (os écrits par art/creatures/ice_kingdom_creatures.py : modifier les deux ensemble)
	local b = skeleton("TowerWalrus")
	b("Body", nil, 0, 6, 0)
	b("Tail", "Body", 0, 2, 14, centers(2.8, 0.7, 16.5, -2.8, 0.7, 16.5, 4.7, 0.5, 19, -4.7, 0.5, 19))
	b("*Flipper", "Body", 7.6, 3, -4, centers(9.3, 0.7, -4, 8, 2.7, -3.9))
	b("Head", "Body", 0, 8, -7, centers(0, 10, -10, 0, 14.4, -10, 2, 7.5, -14.8, -2, 7.5, -14.8, 0, 9.8, -15, 1.45, 8.05, -15.75, -1.45, 8.05, -15.75, 2.85, 8.45, -15.75, -2.85, 8.45, -15.75, 2.05, 6.85, -15.75, -2.05, 6.85, -15.75, 3.45, 7.05, -15.75, -3.45, 7.05, -15.75, 1.9, 3.7, -15.1, -1.9, 3.7, -15.1, 1.9, 1, -15.1, -1.9, 1, -15.1, 4.6, 9.65, -14, -4.6, 9.65, -14, 2.5, 11.7, -14.3, -2.5, 11.7, -14.3, 2.48, 12.25, -14.6, -2.48, 12.25, -14.6, 3.18, 11.12, -14.6, -3.18, 11.12, -14.6))
	b("Tower", "Body", 0, 10, 1, centers(0, 10.5, 1, 0, 15, 1, 0, 15.8, 1, 0, 19.7, 1, -3.4, 21.2, -2.4, -3.4, 21.2, 4.4, 0, 21.2, -2.4, 0, 21.2, 4.4, 3.4, 21.2, -2.4, 3.4, 21.2, 4.4, 3.4, 21.2, 1, -3.4, 21.2, 1, 0, 13.9, -2.7, 0, 15.7, -2.7, 0, 13.4, -2.85, 0, 21.5, 0.8, 0, 23.6, 0.8, 0, 25.4, 0.8, 0, 26.6, 0.8))
end

do -- Herminute (os écrits par art/creatures/ice_kingdom_creatures.py : modifier les deux ensemble)
	local b = skeleton("ClockErmine")
	b("Body", nil, 0, 8, 2)
	b("*FrontLeg", "Body", 3.2, 6, -7.5, centers(3.3, 3.5, -7.5, 3.3, 0.7, -8.3))
	b("*BackLeg", "Body", 3.6, 7, 6, centers(4, 5, 6.5, 3.8, 1, 5.3))
	b("Neck", "Body", 0, 11, -9, centers(0, 14.5, -10.5))
	b("Head", "Neck", 0, 17, -12, centers(0, 19.5, -14, 0, 23.3, -14, 0, 18, -19.1, 0, 19.3, -20.5, 0, 17, -20.55, 3.6, 18, -18, -3.6, 18, -18, 2.2, 20.4, -18.3, -2.2, 20.4, -18.3, 2.17, 20.99, -18.6, -2.17, 20.99, -18.6, 2.94, 19.77, -18.6, -2.95, 19.77, -18.6, 3.8, 24.2, -14.2, -3.8, 24.2, -14.2, 3.8, 24.2, -15.1, -3.8, 24.2, -15.1))
	b("Tail1", "Body", 0, 9, 10, centers(0, 9, 10, 2.45, 9, 10, -2.45, 9, 10))
	b("Tail2", "Tail1", 0, 11.64, 14.53, centers(0, 11.63, 14.53, 2.34, 11.64, 14.53, -2.34, 11.64, 14.53))
	b("Tail3", "Tail2", 0, 15.02, 17.81, centers(0, 15.02, 17.81, 2.22, 15.02, 17.81, -2.22, 15.02, 17.81))
	b("Tail4", "Tail3", 0, 18.81, 19.84, centers(0, 18.81, 19.84, 2.11, 18.81, 19.84, -2.11, 18.81, 19.84))
	b("Tail5", "Tail4", 0, 22.66, 20.59, centers(0, 22.65, 20.59, 1.99, 22.66, 20.59, -1.99, 22.66, 20.59))
	b("Tail6", "Tail5", 0, 26.2, 20.04, centers(0, 26.2, 20.05, 1.88, 26.2, 20.04, -1.88, 26.2, 20.04))
	b("Tail7", "Tail6", 0, 29.1, 18.19, centers(0, 29.09, 18.18, 1.76, 29.1, 18.19, -1.76, 29.1, 18.19))
	b("Tail8", "Tail7", 0, 31, 15, centers(0, 31, 15, 1.65, 31, 15, -1.65, 31, 15))
	b("Hand", "Tail8", 0, 31, 13.6, centers(0, 31, 11.4, 0, 31, 8.5, 0, 31, 7.4))
end

do -- Cygnelustre (os écrits par art/creatures/ice_kingdom_creatures.py : modifier les deux ensemble)
	local b = skeleton("ChandelierSwan")
	b("Body", nil, 0, 14, 2)
	b("*Leg", "Body", 3.7, 8, 0.1, centers(3.7, 4.5, 0.1))
	b("*Foot", "*Leg", 3.7, 1, 0, centers(3.7, 0.5, -1.8, 2.6, 0.3, -4.3, 4.8, 0.3, -4.3))
	b("Tail1", "Body", 0, 13, 12, centers(0, 14, 15))
	b("Tail2", "Tail1", 0, 15, 16, centers(0, 16, 17.5))
	b("TailFeather1", "Tail2", -2.4, 17, 17.8, centers(-2.4, 19.28, 17.8, -2.4, 21.96, 17.8))
	b("TailFeather2", "Tail2", 0, 17, 17.8, centers(0, 20, 17.8, 0, 23.4, 17.8))
	b("TailFeather3", "Tail2", 2.4, 17, 17.8, centers(2.4, 19.28, 17.8, 2.4, 21.96, 17.8))
	b("Neck1", "Body", 0, 17, -11, centers(0, 17.2, -11, 0, 17.9, -11))
	b("Neck2", "Neck1", 0, 21, -13, centers(0, 21.2, -13))
	b("Neck3", "Neck2", 0, 25, -14, centers(0, 25.2, -14))
	b("Neck4", "Neck3", 0, 29, -13, centers(0, 29.2, -13))
	b("Neck5", "Neck4", 0, 33, -11.5, centers(0, 33.2, -11.5))
	b("Neck6", "Neck5", 0, 37, -11, centers(0, 37.2, -11))
	b("Neck7", "Neck6", 0, 40.5, -12, centers(0, 40.7, -12))
	b("Neck8", "Neck7", 0, 43, -14, centers(0, 43.2, -14))
	b("Head", "Neck8", 0, 44, -14, centers(0, 46.1, -15, 0, 49.4, -15))
	b("Beak", "Head", 0, 44, -19, centers(0, 43.6, -21.5, 0, 44.9, -19.4))
	b("Jaw", "Head", 0, 43, -19, centers(0, 42.25, -21.2))
	b("*Eye", "Head", 3.65, 46.8, -19, centers(3.65, 46.8, -19.1, 3.65, 46.8, -19.5, 3.25, 46.3, -19.75, 2.95, 46.85, -19.95))
	b("*Brow", "Head", 3.8, 48.4, -19.6, centers(2.5, 48.65, -19.4, 4.8, 49.25, -19.4))
	b("Crown", "Head", 0, 49.6, -15, centers(0, 50.3, -15.2, 0, 49.9, -18.3))
	b("CrownSpire1", "Crown", 0, 51, -17.6, centers(0, 54.2, -17.6, 0, 57.9, -17.6))
	b("CrownSpire2", "Crown", 2.8, 51, -17.2, centers(2.8, 53.2, -17.2, 2.8, 55.9, -17.2))
	b("CrownSpire3", "Crown", -2.8, 51, -17.2, centers(-2.8, 53.2, -17.2, -2.8, 55.9, -17.2))
	b("CrownSpire4", "Crown", 3.6, 51, -13, centers(3.6, 52.6, -13, 3.6, 54.7, -13))
	b("CrownSpire5", "Crown", -3.6, 51, -13, centers(-3.6, 52.6, -13, -3.6, 54.7, -13))
	b("CrownSpire6", "Crown", 0, 51, -12.8, centers(0, 53.2, -12.8, 0, 55.9, -12.8))
	b("*Wing", "Body", 9, 17, 0, centers(10, 17, 0))
	b("*WingArm", "*Wing", 12, 20, -1, centers(17, 20.2, -1, 16.5, 22.9, -1, 17.3, 17.6, -1, 13.5, 16.8, -1))
	b("*Pendant1", "*WingArm", 14, 17.2, -4.8, centers(14, 15.7, -4.8, 14, 13.5, -4.8))
	b("*Pendant2", "*WingArm", 14, 17.2, -0.8, centers(14, 14.6, -0.8, 14, 11.3, -0.8))
	b("*Pendant3", "*WingArm", 14, 17.2, 3.2, centers(14, 15.3, 3.2, 14, 12.7, 3.2))
	b("*Pendant4", "*WingArm", 16.6, 17.2, -4.8, centers(16.6, 14.9, -4.8, 16.6, 11.9, -4.8))
	b("*Pendant5", "*WingArm", 16.6, 17.2, -0.8, centers(16.6, 14.2, -0.8, 16.6, 10.5, -0.8))
	b("*Pendant6", "*WingArm", 16.6, 17.2, 3.2, centers(16.6, 15.5, 3.2, 16.6, 13.1, 3.2))
	b("*Pendant7", "*WingArm", 19.2, 17.2, -4.8, centers(19.2, 15.1, -4.8, 19.2, 12.3, -4.8))
	b("*Pendant8", "*WingArm", 19.2, 17.2, -0.8, centers(19.2, 14.4, -0.8, 19.2, 10.9, -0.8))
	b("*Pendant9", "*WingArm", 19.2, 17.2, 3.2, centers(19.2, 15.4, 3.2, 19.2, 12.9, 3.2))
	b("*Pendant10", "*WingArm", 21.6, 17.2, -4.8, centers(21.6, 15.6, -4.8, 21.6, 13.3, -4.8))
	b("*Pendant11", "*WingArm", 21.6, 17.2, -0.8, centers(21.6, 14.8, -0.8, 21.6, 11.7, -0.8))
	b("*Pendant12", "*WingArm", 21.6, 17.2, 3.2, centers(21.6, 15.2, 3.2, 21.6, 12.5, 3.2))
	b("*WingTip", "*WingArm", 20.5, 22.4, -1, centers(20.7, 26.9, -1, 20.7, 26.8, -5.15, 23, 29.4, -1))
	b("*Feather1", "*WingTip", 20.6, 31.4, -3.8, centers(20.6, 33.52, -3.8, 20.6, 36.04, -3.8))
	b("*Feather2", "*WingTip", 20.6, 31.4, -1.4, centers(20.6, 34.24, -1.4, 20.6, 37.48, -1.4))
	b("*Feather3", "*WingTip", 20.6, 31.4, 1, centers(20.6, 34.24, 1, 20.6, 37.48, 1))
	b("*Feather4", "*WingTip", 20.6, 31.4, 3.4, centers(20.6, 33.52, 3.4, 20.6, 36.04, 3.4))
	b("*TipPendant1", "*WingTip", 23.2, 29, -4.6, centers(23.2, 27.8, -4.6, 23.1, 26, -4.6))
	b("*TipPendant2", "*WingTip", 23.2, 29, -2.2, centers(23.2, 27.2, -2.2, 23.1, 24.8, -2.2))
	b("*TipPendant3", "*WingTip", 23.2, 29, 0.2, centers(23.2, 27.6, 0.2, 23.1, 25.6, 0.2))
	b("*TipPendant4", "*WingTip", 23.2, 29, 2.6, centers(23.2, 27.4, 2.6, 23.1, 25.2, 2.6))
	b("Drop1", "Body", 12, 6, -14, centers(12, 6, -14, 12, 7.3, -14))
	b("Drop2", "Body", -13, 9, -10, centers(-13, 9, -10, -13, 10.3, -10))
	b("Drop3", "Body", 11, 32, 8, centers(11, 32, 8, 11, 33.3, 8))
	b("Drop4", "Body", -10, 35, 5, centers(-10, 35, 5, -10, 36.3, 5))
	b("Drop5", "Body", 0, 38, 10, centers(0, 38, 10, 0, 39.3, 10))
	b("Drop6", "Body", 14, 10, 10, centers(14, 10, 10, 14, 11.3, 10))
	b("Drop7", "Body", -24, 13, -9, centers(-24, 13, -9, -24, 14.3, -9))
end

do -- Chronocorne (os écrits par art/creatures/ice_kingdom_creatures.py : modifier les deux ensemble)
	local b = skeleton("ChronoUnicorn")
	b("Body", nil, 0, 24, 0)
	b("*FrontLeg", "Body", 5.2, 20, -11.6, centers(5.2, 17, -12))
	b("*FrontShin", "*FrontLeg", 5.2, 13, -12, centers(5.2, 9.7, -11.9, 5.2, 6.2, -11.9))
	b("*FrontHoof", "*FrontShin", 5.2, 6, -12, centers(5, 4.5, -12, 5, 6.1, -12))
	b("*FrontRipple", "*FrontHoof", 5, 1.8, -12, centers(5, 1.8, -12))
	b("*BackLeg", "Body", 5.2, 20, 14.4, centers(5.5, 17, 12))
	b("*BackShin", "*BackLeg", 5.2, 13, 14, centers(5.2, 9.7, 14.1, 5.2, 6.2, 14.1))
	b("*BackHoof", "*BackShin", 5.2, 6, 14, centers(5, 4.5, 14, 5, 6.1, 14))
	b("*BackRipple", "*BackHoof", 5, 1.8, 14, centers(5, 1.8, 14))
	b("*Drape1", "Body", 9, 27, -5.4, centers(9, 23, -5.4, 9.1, 18.6, -5.4))
	b("*Drape2", "Body", 9, 27, 0, centers(9, 23, 0, 9.1, 18.6, 0, 9.5, 24.6, 0.6, 9.5, 20.6, 0.6, 9.5, 22.6, 0.6))
	b("*Drape3", "Body", 9, 27, 5.4, centers(9, 23, 5.4, 9.1, 18.6, 5.4, 9.5, 24.6, 4.8, 9.5, 20.6, 4.8, 9.5, 22.6, 4.8))
	b("*Drape4", "Body", 9, 27, 10.8, centers(9, 23, 10.8, 9.1, 18.6, 10.8))
	b("Hourglass", "Body", 0, 23, -21.2, centers(0, 19.1, -21.1, 0, 26.9, -21.1, 0, 21.1, -21, 0, 20.5, -21.5, 0, 23.1, -21.15, 0, 25, -21, 0, 25.4, -21.5))
	b("Neck1", "Body", 0, 27, -17, centers(0, 30, -19, 0, 29, -23.3))
	b("Neck2", "Neck1", 0, 34, -21, centers(0, 37.5, -23.5, 0, 36, -27.2))
	b("Head", "Neck2", 0, 41, -25, centers(0, 44, -27.5, 0, 48.4, -27.5))
	b("Snout", "Head", 0, 42, -32, centers(0, 41, -35.3, 1.9, 42.1, -39.1, -1.9, 42.1, -39.1, 0, 39.05, -39.1, 0, 44.4, -35))
	b("Jaw", "Head", 0, 38.5, -33, centers(0, 37.4, -35.9))
	b("*Eye", "Head", 3, 45.4, -32, centers(2.85, 45.4, -32.1, 2.85, 45.4, -32.5, 2.45, 44.9, -32.75, 2.15, 45.45, -32.95))
	b("*Brow", "Head", 3, 47, -32.6, centers(1.7, 47.25, -32.4, 4, 47.85, -32.4))
	b("*Ear", "Head", 4, 48, -27.5, centers(4, 50, -27.6, 4, 49.9, -28.7))
	b("Horn1", "Head", 0, 48.8, -30, centers(0, 50.3, -30, 0, 50.4, -31.7))
	b("Horn2", "Horn1", 0, 51.8, -30.4, centers(0, 53.8, -30.4, 0, 53.9, -30.4))
	b("Horn3", "Horn2", 0, 55.8, -30.8, centers(0, 57.4, -30.8, 0, 59.9, -30.8))
	b("Mane1_1", "Head", -0.6, 48.6, -25.5, centers(-0.6, 49.9, -23.8))
	b("Mane1_2", "Mane1_1", -0.6, 50, -22.5, centers(-0.6, 51.3, -20.8, -0.6, 52.7, -17.8))
	b("Mane2_1", "Neck2", 0.6, 45, -23, centers(0.6, 46.3, -21.3))
	b("Mane2_2", "Mane2_1", 0.6, 46.4, -20, centers(0.6, 47.7, -18.3, 0.6, 49.1, -15.3))
	b("Mane3_1", "Neck2", -0.6, 42, -21, centers(-0.6, 43.3, -19.3))
	b("Mane3_2", "Mane3_1", -0.6, 43.4, -18, centers(-0.6, 44.7, -16.3, -0.6, 46.1, -13.3))
	b("Mane4_1", "Neck1", 0.6, 39, -19, centers(0.6, 40.3, -17.3))
	b("Mane4_2", "Mane4_1", 0.6, 40.4, -16, centers(0.6, 41.7, -14.3, 0.6, 43.1, -11.3))
	b("Mane5_1", "Neck1", -0.6, 36, -17, centers(-0.6, 37.3, -15.3))
	b("Mane5_2", "Mane5_1", -0.6, 37.4, -14, centers(-0.6, 38.7, -12.3, -0.6, 40.1, -9.3))
	b("Mane6_1", "Neck1", 0.6, 33, -15.5, centers(0.6, 34.3, -13.8))
	b("Mane6_2", "Mane6_1", 0.6, 34.4, -12.5, centers(0.6, 35.7, -10.8, 0.6, 37.1, -7.8))
	b("Mane7_1", "Neck1", -0.6, 30, -14, centers(-0.6, 31.3, -12.3))
	b("Mane7_2", "Mane7_1", -0.6, 31.4, -11, centers(-0.6, 32.7, -9.3, -0.6, 34.1, -6.3))
	b("Tail1", "Body", 0, 26, 14.5, centers(0, 26, 16.75))
	b("Tail2", "Tail1", 1.07, 27.48, 17.21, centers(1.07, 27.48, 19.33))
	b("Tail3", "Tail2", 0.97, 29.44, 19.7, centers(0.97, 29.44, 21.68))
	b("Tail4", "Tail3", -0.19, 31.76, 22.05, centers(-0.19, 31.76, 23.89))
	b("Tail5", "Tail4", -1.14, 34.32, 24.33, centers(-1.14, 34.32, 26.04, -1.14, 34.32, 26.04))
	b("Tail6", "Tail5", -0.85, 37, 26.62, centers(-0.85, 37, 28.2, -0.85, 37, 28.2))
	b("Tail7", "Tail6", 0.37, 39.68, 29.01, centers(0.37, 39.68, 30.45, 0.37, 39.68, 30.45))
	b("Tail8", "Tail7", 1.19, 42.24, 31.56, centers(1.19, 42.24, 32.87, 1.19, 42.24, 32.87))
	b("Tail9", "Tail8", 0.7, 44.56, 34.36, centers(0.7, 44.56, 35.53, 0.7, 44.56, 35.53))
	b("Tail10", "Tail9", -0.55, 46.52, 37.48, centers(-0.55, 46.52, 38.51, -0.55, 46.52, 38.52))
	b("Tail11", "Tail10", -1.2, 48, 41, centers(-1.2, 48, 41.9))
	b("Ring1", "Body", 0, 12, 0, centers(0, 12.3, 20, 5.18, 12.2, 19.32, 5.18, 13.3, 19.32, 10, 12.2, 17.32, 14.14, 12.2, 14.14, 14.14, 13.3, 14.14, 17.32, 12.2, 10, 19.32, 12.2, 5.18, 19.32, 13.3, 5.18, 20, 12.3, 0, 19.32, 12.2, -5.18, 19.32, 13.3, -5.18, 17.32, 12.2, -10, 14.14, 12.2, -14.14, 14.14, 13.3, -14.14, 10, 12.2, -17.32, 5.18, 12.2, -19.32, 5.18, 13.3, -19.32, 0, 12.3, -20, -5.18, 12.2, -19.32, -5.18, 13.3, -19.32, -10, 12.2, -17.32, -14.14, 12.2, -14.14, -14.14, 13.3, -14.14, -17.32, 12.2, -10, -19.32, 12.2, -5.18, -19.32, 13.3, -5.18, -20, 12.3, 0, -19.32, 12.2, 5.18, -19.32, 13.3, 5.18, -17.32, 12.2, 10, -14.14, 12.2, 14.14, -14.14, 13.3, 14.14, -10, 12.2, 17.32, -5.18, 12.2, 19.32, -5.18, 13.3, 19.32))
	b("Ring2", "Body", 0, 40, 8, centers(0, 49, 8, 3.44, 48.31, 8, 6.36, 46.36, 8, 8.31, 43.44, 8, 9, 40, 8, 8.31, 36.56, 8, 6.36, 33.64, 8, 3.44, 31.69, 8, 0, 31, 8, -3.44, 31.69, 8, -6.36, 33.64, 8, -8.31, 36.56, 8, -9, 40, 8, -8.31, 43.44, 8, -6.36, 46.36, 8, -3.44, 48.31, 8, 0, 40, 8))
	b("HandLong", "Ring2", 0, 40, 7.6, centers(0, 43.6, 7.65))
	b("HandShort", "Ring2", 0, 40, 7.8, centers(2.8, 40, 7.85))
end

-- Ruines dégelées (zone 9) : squelettes générés, mêmes règles.

do -- Pavortue (os écrits par art/creatures/thawed_ruins_creatures.py : modifier les deux ensemble)
	local b = skeleton("CobbleTortoise")
	b("Body", nil, 0, 10.8, 0)
	b("*FrontLeg", "Body", 9.9, 7.2, -8.1, centers(9.9, 3.96, -8.1, 9.9, 0.9, -11.16))
	b("*BackLeg", "Body", 9.9, 7.2, 8.1, centers(9.9, 3.96, 8.1, 9.9, 0.9, 11.16))
	b("Tail", "Body", 0, 7.2, 12.6, centers(0, 6.84, 14.76))
	b("Head", "Body", 0, 10.8, -13.5, centers(0, 11.16, -13.5, 0, 11.88, -18.36, 0, 17.1, -18.18, 0, 8.91, -22.59, 4.68, 10.26, -22.59, -4.68, 10.26, -22.59, 2.61, 13.77, -23.04, -2.61, 13.77, -23.04, 2.58, 14.37, -23.58, -2.58, 14.37, -23.58, 3.33, 13.06, -23.58, -3.34, 13.06, -23.58))
end

do -- Tuilangolin (os écrits par art/creatures/thawed_ruins_creatures.py : modifier les deux ensemble)
	local b = skeleton("TilePangolin")
	b("Body", nil, 0, 14.7, 0)
	b("*FrontLeg", "Body", 8.82, 10.5, -9.45, centers(9.03, 5.25, -9.66, 9.03, 0.84, -13.44))
	b("*BackLeg", "Body", 8.82, 10.5, 9.45, centers(9.45, 5.25, 9.87, 9.45, 0.84, 6.09))
	b("Head", "Body", 0, 14.7, -14.7, centers(0, 15.12, -18.48, 0, 22.47, -18.48, 0, 22.89, -14.7, 0, 12.18, -26.46, 0, 15.96, -26.25, 0, 13.02, -30.66, 7.77, 19.74, -17.43, -7.77, 19.74, -17.43, 5.99, 13.23, -23.41, -5.98, 13.23, -23.41, 4.62, 17.85, -23.73, -4.62, 17.85, -23.73, 4.58, 18.8, -24.36, -4.58, 18.8, -24.36, 5.79, 16.8, -24.36, -5.79, 16.8, -24.36))
	b("Tail1", "Body", 0, 14.7, 11.34, centers(0, 14.7, 15.12, 0, 20.08, 18.69))
	b("Tail2", "Tail1", 0, 15.58, 16.62, centers(0, 15.58, 20.4, 0, 20.22, 23.97))
	b("Tail3", "Tail2", 0, 13.83, 21.32, centers(0, 13.84, 25.1, 0, 17.74, 28.67))
	b("Tail4", "Tail3", 0, 10, 25.22, centers(0, 10, 29, 0, 13.18, 32.57))
	b("Tail5", "Tail4", 0, 4.62, 28.14, centers(0, 4.62, 31.92, 0, 7.06, 35.49))
end

do -- Anneléon (os écrits par art/creatures/thawed_ruins_creatures.py : modifier les deux ensemble)
	local b = skeleton("RingChameleon")
	b("Body", nil, 0, 14.5, 0)
	b("*FrontLeg", "Body", 6.09, 11.6, -7.25, centers(6.52, 7.54, -7.54, 6.81, 2.17, -7.69, 6.81, 0.72, -10.44))
	b("*BackLeg", "Body", 6.09, 11.6, 6.52, centers(6.52, 7.54, 6.67, 6.81, 2.17, 6.81, 6.81, 0.72, 4.06))
	b("Crest", "Body", 0, 21.75, 0, centers(8.12, 30.16, 0.15, 7.32, 33.68, 0.15, 5.06, 36.51, 0.15, 1.81, 38.08, 0.15, -1.81, 38.08, 0.15, -5.06, 36.51, 0.15, -7.32, 33.68, 0.15, -8.12, 30.16, 0.15, -7.32, 26.64, 0.15, -5.06, 23.81, 0.15, -1.81, 22.24, 0.15, 1.81, 22.24, 0.15, 5.06, 23.81, 0.15, 7.32, 26.64, 0.15, 0, 38.13, -1.16, 0, 23.05, 0.14, 0, 30.02, -1.45, 0, 30.01, -1.95, 0, 30.01, -2.33))
	b("Head", "Body", 0, 17.4, -11.6, centers(0, 16.68, -15.66, 0, 22.91, -14.5, 0, 13.85, -20.38, 0, 19.72, -20.59, 0, 19.73, -21.09, 0, 19.72, -21.46, 3.84, 14.94, -20.38, -3.85, 14.94, -20.38))
	b("*Eye", "Head", 5.65, 17.11, -15.95, centers(6.23, 16.96, -15.95, 6.24, 20.08, -15.95, 6.16, 17.11, -18.71, 6.14, 17.8, -19.14, 7.02, 16.32, -19.14))
	b("Tail1", "Body", 0, 13.63, 12.47, centers(0, 13.63, 12.47))
	b("Tail2", "Tail1", 0, 11.91, 21.52, centers(0, 11.91, 21.52))
	b("Tail3", "Tail2", 0, 7.86, 22.87, centers(0, 7.86, 22.87))
	b("Tail4", "Tail3", 0, 4.35, 21.2, centers(-0.01, 4.36, 21.2))
	b("Tail5", "Tail4", 0, 3.13, 17.92, centers(0, 3.13, 17.91))
	b("Tail6", "Tail5", 0, 4.4, 15.06, centers(0, 4.41, 15.07))
	b("Tail7", "Tail6", 0, 6.95, 14.06, centers(0, 6.96, 14.07))
	b("Tail8", "Tail7", 0, 9.12, 15, centers(0, 9.12, 15))
	b("Tail9", "Tail8", 0, 9.83, 16.86, centers(0, 9.82, 16.86))
	b("Tail10", "Tail9", 0, 9.12, 18.31, centers(0, 9.12, 18.31))
end

do -- Héronnade (os écrits par art/creatures/thawed_ruins_creatures.py : modifier les deux ensemble)
	local b = skeleton("ColonnadeHeron")
	b("Body", nil, 0, 28, 2)
	b("*Leg", "Body", 3.8, 23, 2, centers(4, 20.8, 2))
	b("*Shin", "*Leg", 3.8, 17.6, 2, centers(3.8, 10.5, 2, 2.7, 10.5, 2, 5.1, 10.5, 2, 3.8, 10.5, 0.9, 3.8, 17.2, 2, 3.8, 17.35, 2, 3.8, 3.6, 2, 3.8, 3.6, 2))
	b("*Foot", "*Shin", 3.8, 3, 2, centers(3.8, 0.5, -0.6, 3.8, 0.4, -3.7, 3.8, 0.5, 4.4, 3.8, 2, 1.6))
	b("*Wing", "Body", 8.2, 22, -1, centers(8.8, 29, -0.5, 8.8, 37.7, -0.5, 8.8, 38.9, -0.5, 10.35, 23.7, -0.5, 10.35, 34.6, -0.5, 10.35, 28.8, -3, 10.6, 28.8, -3, 10.75, 28.8, -3, 10.35, 28.8, 2.8, 10.6, 28.8, 2.8, 10.75, 28.8, 2.8, 7.7, 38.7, -8.5, 9.9, 38.7, -8.5, 8.9, 40.4, -8.4))
	b("*WingTip", "*Wing", 8.6, 26, 7, centers(8.6, 25.5, 10, 9.9, 21.5, 10, 9.9, 30.5, 10))
	b("*Feather1", "*WingTip", 8.6, 20.1, 13, centers(8.6, 20.2, 16.5, 8.6, 20, 19.5))
	b("*Feather2", "*WingTip", 8.6, 22.3, 13.4, centers(8.6, 22.4, 17.6, 8.6, 22.2, 21.3))
	b("*Feather3", "*WingTip", 8.6, 24.7, 13.8, centers(8.6, 24.8, 18.4, 8.6, 24.6, 22.5))
	b("*Feather4", "*WingTip", 8.6, 27.1, 14, centers(8.6, 27.2, 18, 8.6, 27, 21.5))
	b("*Feather5", "*WingTip", 8.6, 29.3, 13.6, centers(8.6, 29.4, 16.8, 8.6, 29.2, 19.5))
	b("Tail", "Body", 0, 25, 12, centers(0, 24.9, 13.5))
	b("TailFeather1", "Tail", -3, 24, 15, centers(-3, 22.5, 17.95, -3, 22.2, 20.6))
	b("TailFeather2", "Tail", -1, 24, 15, centers(-1, 23.1, 18.45, -1, 22.8, 21.6))
	b("TailFeather3", "Tail", 1, 24, 15, centers(1, 23.1, 18.45, 1, 22.8, 21.6))
	b("TailFeather4", "Tail", 3, 24, 15, centers(3, 22.5, 17.95, 3, 22.2, 20.6))
	b("Neck1", "Body", 0, 31, -9, centers(0, 31, -9))
	b("Neck2", "Neck1", 0, 34.94, -11.42, centers(0, 34.94, -11.42))
	b("Neck3", "Neck2", 0, 38.31, -11.56, centers(0, 38.31, -11.56, 0, 38.31, -11.56))
	b("Neck4", "Neck3", 0, 41.26, -10.34, centers(0, 41.26, -10.34))
	b("Neck5", "Neck4", 0, 43.94, -8.66, centers(0, 43.94, -8.66))
	b("Neck6", "Neck5", 0, 46.52, -7.44, centers(0, 46.52, -7.44, 0, 46.52, -7.44))
	b("Neck7", "Neck6", 0, 49.16, -7.58, centers(0, 49.16, -7.58))
	b("Neck8", "Neck7", 0, 52, -10, centers(0, 52, -10))
	b("Head", "Neck8", 0, 53, -10, centers(0, 53.9, -10.8, 0, 57.7, -10.8, 0, 52.4, -7.4))
	b("Beak", "Head", 0, 52.2, -15, centers(0, 52, -21, 0, 51.9, -27.4, 0, 52.9, -15.8, 0, 52, -21.7))
	b("Jaw", "Head", 0, 51, -15, centers(0, 50.5, -20.5))
	b("*Eye", "Head", 2.95, 55.2, -15, centers(2.95, 55.2, -15.1, 2.95, 55.2, -15.5, 2.55, 54.7, -15.75, 2.25, 55.25, -15.95))
	b("*Brow", "Head", 3.1, 56.8, -15.6, centers(1.8, 57.05, -15.4, 4.1, 57.65, -15.4))
	b("Crest", "Head", 0, 57.8, -12, centers(0, 58.6, -12.3, 0, 58.9, -14.4, 0, 58.9, -14.75, 0, 58.9, -15))
	b("CrestFeather1", "Crest", -3.6, 59.2, -11.6, centers(-3.6, 61.7, -11.7, -3.6, 64.8, -11.7, -3.6, 61.85, -9.5))
	b("CrestFeather2", "Crest", -1.8, 59.2, -11.6, centers(-1.8, 62.9, -11.7, -1.8, 67.2, -11.7, -1.8, 62.93, -9.5))
	b("CrestFeather3", "Crest", 0, 59.2, -11.6, centers(0, 63.7, -11.7, 0, 68.8, -11.7, 0, 63.65, -9.5))
	b("CrestFeather4", "Crest", 1.8, 59.2, -11.6, centers(1.8, 62.9, -11.7, 1.8, 67.2, -11.7, 1.8, 62.93, -9.5))
	b("CrestFeather5", "Crest", 3.6, 59.2, -11.6, centers(3.6, 61.7, -11.7, 3.6, 64.8, -11.7, 3.6, 61.85, -9.5))
end

do -- Serpanthéon (os écrits par art/creatures/thawed_ruins_creatures.py : modifier les deux ensemble)
	local b = skeleton("PantheonSerpent")
	b("Body", nil, 0, 13, 6.5)
	b("Neck1", "Body", 3, 16, 3, centers(3, 16, 3, 7.85, 16, 3, -1.85, 16, 3, 9.5, 16, 3, 11.9, 16.1, 3, -3.5, 16, 3, -5.9, 16.1, 3))
	b("Neck2", "Neck1", 5.5, 20, 0, centers(5.5, 20, 0, 5.5, 20, -5.1, 5.5, 20, 5.1, 0.4, 20, 0, 10.6, 20, 0, 5.5, 20, -5.7, 12, 20, 0, 14.4, 20.1, 0, -1, 20, 0, -3.4, 20.1, 0))
	b("Neck3", "Neck2", 6, 25, -3, centers(6, 25, -3, 10.85, 25, -3, 1.15, 25, -3, 12.5, 25, -3, 14.9, 25.1, -3, -0.5, 25, -3, -2.9, 25.1, -3))
	b("Neck4", "Neck3", 4.5, 30, -6, centers(4.5, 30, -6, 4.5, 30, -11.1, 4.5, 30, -0.9, -0.6, 30, -6, 9.6, 30, -6, 4.5, 30, -11.7, 11, 30, -6, 13.4, 30.1, -6, -2, 30, -6, -4.4, 30.1, -6))
	b("Neck5", "Neck4", 2, 35, -8, centers(2, 35, -8, 6.85, 35, -8, -2.85, 35, -8, 8.5, 35, -8, 10.9, 35.1, -8, -4.5, 35, -8, -6.9, 35.1, -8))
	b("Neck6", "Neck5", 0, 40, -9, centers(0, 40, -9, 0, 40, -14.1, 0, 40, -3.9, -5.1, 40, -9, 5.1, 40, -9, 0, 40, -14.7))
	b("Tail1", "Body", -3.5, 11, 10, centers(-3.5, 11, 10, 1.02, 11, 10, -8.02, 11, 10))
	b("Tail2", "Tail1", -7, 10, 13.5, centers(-7, 10, 13.5, -6.99, 5.57, 13.5, -6.99, 14.43, 13.5, -11.43, 10, 13.5, -2.57, 10, 13.5, -7, 14.43, 12.85))
	b("Tail3", "Tail2", -9, 10, 17.5, centers(-9, 10, 17.5, -5.15, 10, 17.5, -12.85, 10, 17.5))
	b("Tail4", "Tail3", -9, 11, 21.5, centers(-9.01, 11, 21.5, -9, 7.23, 21.5, -9, 14.77, 21.5, -12.77, 11, 21.5, -5.23, 11, 21.5, -9, 14.77, 20.85))
	b("Tail5", "Tail4", -7, 13, 25, centers(-7, 13, 25.01, -3.82, 13, 25, -10.18, 13, 25))
	b("Tail6", "Tail5", -4, 16, 28, centers(-4, 16, 28, -4, 16, 24.9, -4, 16, 31.1, -7.1, 16, 28, -0.9, 16, 28, -4, 16, 24.3))
	b("Tail7", "Tail6", -1, 20, 30, centers(-1.01, 20, 30, 1.52, 20, 30, -3.52, 20, 30))
	b("Tail8", "Tail7", 1, 24, 31, centers(1, 24.01, 31.01, 1.01, 24, 28.57, 1.01, 24, 33.43, -1.43, 24, 31, 3.43, 24, 31, 1, 24, 27.97))
	b("Tail9", "Tail8", 2, 28, 31.5, centers(2, 28, 31.5, 3.85, 28, 31.5, 0.15, 28, 31.5, 2, 31.5, 31.6, 2, 34, 31.6, 2, 35.7, 31.6))
	b("Head", "Neck6", 0, 44, -11, centers(0, 44.7, -14, 0, 49.7, -14, 0, 41.2, -12))
	b("Snout", "Head", 0, 42, -20, centers(0, 41.9, -23.2, 0, 44.5, -23.1, 2.3, 42.9, -26.5, -2.3, 42.9, -26.5))
	b("Jaw", "Head", 0, 39.6, -18, centers(0, 38.3, -20.7, 3.45, 40.05, -24.55, -3.45, 40.05, -24.55, 1.45, 39.95, -25.15, -1.45, 39.95, -25.15))
	b("Beard1", "Jaw", 0, 37, -19.4, centers(0, 35.7, -19.2, 0, 33.9, -19.4))
	b("Beard2", "Beard1", 0, 33.4, -20, centers(0, 32, -19.5, 0, 30.2, -19.6))
	b("*Eye", "Head", 3.85, 46.2, -20, centers(3.85, 46.2, -20.1, 3.85, 46.2, -20.5, 3.45, 45.7, -20.75, 3.15, 46.25, -20.95))
	b("*Brow", "Head", 4, 47.8, -20.6, centers(2.7, 48.05, -20.4, 5, 48.65, -20.4))
	b("Emblem", "Head", 0, 46.4, -20.4, centers(0, 46.2, -20.2, 0, 46.2, -20.5, 0, 46.2, -20.85))
	b("*Horn1", "Head", 8.4, 47.4, -13.6, centers(8.4, 47.4, -13.04))
	b("*Horn2", "*Horn1", 10, 49.6, -10.8, centers(10, 49.6, -10.32))
	b("*Horn3", "*Horn2", 11, 52.2, -8.4, centers(11, 52.2, -8))
	b("*Horn4", "*Horn3", 11.4, 55, -6.8, centers(11.4, 55, -6.48))
	b("*Horn5", "*Horn4", 11.2, 57.6, -6, centers(11.2, 57.6, -5.76))
	b("Crown", "Head", 0, 49.6, -14, centers(0, 50.1, -14))
	b("CrownTower1", "Crown", 0, 50.6, -17.6, centers(0, 52.8, -17.6, 0, 55.8, -17.6, 0, 57.1, -17.6, -1.1, 58, -18.7, 1.1, 58, -18.7, -1.1, 58, -16.5, 1.1, 58, -16.5, 0, 58.2, -17.6))
	b("CrownTower2", "Crown", -3.8, 50.6, -16.8, centers(-3.8, 52.2, -16.8, -3.8, 54.6, -16.8, -3.8, 55.9, -16.8, -4.9, 56.8, -17.9, -2.7, 56.8, -17.9, -4.9, 56.8, -15.7, -2.7, 56.8, -15.7, -3.8, 57, -16.8))
	b("CrownTower3", "Crown", 3.8, 50.6, -16.8, centers(3.8, 52.2, -16.8, 3.8, 54.6, -16.8, 3.8, 55.9, -16.8, 2.7, 56.8, -17.9, 4.9, 56.8, -17.9, 2.7, 56.8, -15.7, 4.9, 56.8, -15.7, 3.8, 57, -16.8))
	b("CrownTower4", "Crown", -4.2, 50.6, -12, centers(-4.2, 51.8, -12, -4.2, 53.8, -12, -4.2, 55.1, -12, -5.3, 56, -13.1, -3.1, 56, -13.1, -5.3, 56, -10.9, -3.1, 56, -10.9, -4.2, 56.2, -12))
	b("CrownTower5", "Crown", 4.2, 50.6, -12, centers(4.2, 51.8, -12, 4.2, 53.8, -12, 4.2, 55.1, -12, 3.1, 56, -13.1, 5.3, 56, -13.1, 3.1, 56, -10.9, 5.3, 56, -10.9, 4.2, 56.2, -12))
	b("Halo", "Head", 0, 47, -8, centers(14, 47, -7.5, 14, 47, -8.7, 13.65, 50.12, -7.5, 12.61, 53.07, -7.5, 12.61, 53.07, -8.7, 10.95, 55.73, -7.5, 8.73, 57.95, -7.5, 8.73, 57.95, -8.7, 6.07, 59.61, -7.5, 3.12, 60.65, -7.5, 3.12, 60.65, -8.7, 0, 61, -7.5, -3.12, 60.65, -7.5, -3.12, 60.65, -8.7, -6.07, 59.61, -7.5, -8.73, 57.95, -7.5, -8.73, 57.95, -8.7, -10.95, 55.73, -7.5, -12.61, 53.07, -7.5, -12.61, 53.07, -8.7, -13.65, 50.12, -7.5, -14, 47, -7.5, -14, 47, -8.7, -13.65, 43.88, -7.5, -12.61, 40.93, -7.5, -12.61, 40.93, -8.7, -10.95, 38.27, -7.5, 10.95, 38.27, -7.5, 12.61, 40.93, -7.5, 12.61, 40.93, -8.7, 13.65, 43.88, -7.5, 16.18, 50.49, -7.5, 16.18, 52.19, -7.5, 16.18, 53.19, -7.5, 7.2, 61.76, -7.5, 7.2, 63.46, -7.5, 7.2, 64.46, -7.5, -7.2, 61.76, -7.5, -7.2, 63.46, -7.5, -7.2, 64.46, -7.5, -16.18, 50.49, -7.5, -16.18, 52.19, -7.5, -16.18, 53.19, -7.5))
end

-- Jungle antique (zone 10) : squelettes générés, mêmes règles.

do -- Capybrome (os écrits par art/creatures/ancient_jungle_creatures.py : modifier les deux ensemble)
	local b = skeleton("BromeliadCapybara")
	b("Body", nil, 0, 10.8, 0)
	b("*FrontLeg", "Body", 6.48, 7.2, -8.1, centers(6.66, 3.24, -9, 6.66, 0.72, -11.7, 6.66, 5.58, -9, 5.04, 0.45, -12.06, 6.48, 0.45, -12.06, 7.92, 0.45, -12.06))
	b("*BackLeg", "Body", 6.48, 7.2, 8.1, centers(6.84, 3.24, 8.46, 6.84, 0.72, 5.58, 6.84, 9.36, 8.28, 6.48, 12.78, 8.46, 5.04, 0.45, 5.22, 6.66, 0.45, 5.22, 8.28, 0.45, 5.22))
	b("Head", "Body", 0, 14.4, -12.6, centers(0, 13.68, -17.64, 0, 19.62, -17.82, 0, 11.88, -25.2, 0, 9.18, -27.54, 2.16, 15.21, -27, -2.16, 15.21, -27, 5.58, 20.16, -16.02, -5.58, 20.16, -16.02, 5.94, 14.67, -23.67, -5.94, 14.67, -23.67, 3.6, 17.1, -23.94, -3.6, 17.1, -23.94, 3.56, 17.81, -24.48, -3.58, 17.81, -24.48, 4.49, 16.39, -24.48, -4.49, 16.39, -24.48, 6.75, 12.42, -18.72, -6.75, 12.42, -18.72, 3.96, 19.17, -23.4, -3.96, 19.17, -23.4, 6.66, 12.06, -27.36, -6.66, 12.06, -27.36, 6.48, 13.14, -27, -6.48, 13.14, -27, 0, 8.1, -27.63, 0, 15.84, -25.2, 5.4, 20.07, -17.1, -5.4, 20.07, -17.1, 5.58, 21.24, -16.02, -5.58, 21.24, -16.02, 0, 19.89, -17.64))
	b("Plant", "Body", 0, 18, 0, centers(0, 20.16, 0, 0, 22.32, 0, 4.32, 22.14, 0, 6.12, 25.38, 0, 3.05, 22.14, 3.05, 4.33, 25.38, 4.33, 0, 22.14, 4.32, 0, 25.38, 6.12, -3.05, 22.14, 3.05, -4.33, 25.38, 4.33, -4.32, 22.14, 0, -6.12, 25.38, 0, -3.05, 22.14, -3.05, -4.33, 25.38, -4.33, 0, 22.14, -4.32, 0, 25.38, -6.12, 3.05, 22.14, -3.05, 4.33, 25.38, -4.33, 4.07, 19.98, 4.07, 5.6, 21.24, 5.6, -4.07, 19.98, 4.07, -5.6, 21.24, 5.6, -4.07, 19.98, -4.07, -5.6, 21.24, -5.6, 4.07, 19.98, -4.07, 5.6, 21.24, -5.6, 0, 23.76, 0, 1.8, 24.48, 1.8, -2.52, 24.48, 1.08, 1.62, 24.48, -2.34, 7.41, 19.35, 1.47, 9, 18.63, 1.79, 4.2, 19.35, 6.29, 5.1, 18.63, 7.63, -1.47, 19.35, 7.41, -1.79, 18.63, 9, -6.29, 19.35, 4.2, -7.63, 18.63, 5.1, -7.41, 19.35, -1.47, -9, 18.63, -1.79, -4.2, 19.35, -6.29, -5.1, 18.63, -7.63, 1.47, 19.35, -7.41, 1.79, 18.63, -9, 6.29, 19.35, -4.2, 7.63, 18.63, -5.1))
	b("Frog", "Plant", 0, 23.76, 0, centers(0, 24.57, 0, 0.54, 25.56, -1.17, -0.54, 25.56, -1.17, 0.77, 25.7, -0.86, -0.77, 25.7, -0.86, 0.72, 25.83, -1.35, -0.72, 25.83, -1.35, 1.35, 24.03, -1.26, -1.35, 24.03, -1.26, 1.53, 24.12, 1.17, -1.53, 24.12, 1.17, 0, 24.21, -1.26))
end

do -- Toucanjade (os écrits par art/creatures/ancient_jungle_creatures.py : modifier les deux ensemble)
	local b = skeleton("JadeToucan")
	b("Body", nil, 0, 15.2, 0)
	b("*Leg", "Body", 3.04, 7.6, 0, centers(2.85, 4.75, 0, 2.85, 0.95, -0.95, 1.61, 0.38, -3.51, 4.08, 0.38, -3.51, 2.85, 7.6, 0, 2.66, 0.57, 2.47))
	b("*Wing", "Body", 6.46, 20.9, 0, centers(7.41, 15.58, 1.14, 7.51, 11.78, 6.46, 7.4, 19.19, 0.57, 7.41, 8.36, 7.03, 7.41, 6.27, 9.69, 8.54, 11.88, 0.57, 8.54, 14.91, 0.95))
	b("Tail", "Body", 0, 11.4, 6.84, centers(2.47, 8.74, 13.87, -2.47, 8.74, 13.87, 2.47, 9.69, 13.49, -2.47, 9.69, 13.49, 2.47, 7.98, 21.09, -2.47, 7.98, 21.09, 1.52, 9.69, 9.88, -1.52, 9.69, 9.88, 3.61, 9.69, 11.02, -3.61, 9.69, 11.02, 1.52, 9.69, 13.68, -1.52, 9.69, 13.68, 3.61, 9.69, 14.82, -3.61, 9.69, 14.82, 1.52, 9.69, 17.48, -1.52, 9.69, 17.48, 3.61, 9.69, 18.62, -3.61, 9.69, 18.62, 0.39, 8.64, 12.35, -0.38, 8.64, 12.35, 4.28, 8.64, 16.91, -4.27, 8.64, 16.91))
	b("Head", "Body", 0, 22.8, -1.9, centers(0, 28.5, -1.9, 7.03, 28.31, -3.23, -7.02, 28.31, -3.23, 5.13, 30.97, -8.17, -5.13, 30.97, -8.17, 5.1, 31.64, -8.74, -5.11, 31.64, -8.74, 5.96, 30.18, -8.74, -5.95, 30.18, -8.74, 0, 34.77, -1.9, 5.22, 30.97, -7.6, -5.22, 30.97, -7.6, 0, 28.5, 3.8))
	b("Beak", "Head", 0, 26.6, -7.6, centers(0, 27.17, -15.2, 0, 31.35, -14.63, 0, 26.22, -24.13, 0, 27.17, -13.49, 0, 27.17, -18.81, 3.51, 26.6, -16.91, -3.51, 26.6, -16.91, 3.51, 28.69, -15.2, -3.51, 28.69, -15.2, 0, 27.36, -9.69, 0, 25.75, -17.86, 1.52, 31.45, -10.26, -1.52, 31.45, -10.26, 0, 23.56, -25.84, 0, 32.2, -14.82, 3.51, 23.85, -15.39, -3.51, 23.85, -15.39, 3.51, 23.85, -17.29, -3.51, 23.85, -17.29, 3.51, 23.85, -21.09, -3.51, 23.85, -21.09, 3.51, 23.85, -22.99, -3.51, 23.85, -22.99, 3.71, 27.17, -21.47, -3.71, 27.17, -21.47, 3.71, 27.55, -15.77, -3.71, 27.55, -15.77))
end

do -- Masquapir (os écrits par art/creatures/ancient_jungle_creatures.py : modifier les deux ensemble)
	local b = skeleton("MaskTapir")
	b("Body", nil, 0, 14.4, 0)
	b("*FrontLeg", "Body", 5.76, 9.6, -8.8, centers(6.24, 4.48, -8.8, 6.24, 0.8, -11.04, 6.24, 5.76, -8.8, 4.4, 0.64, -11.68, 5.84, 0.64, -11.68, 7.28, 0.64, -11.68))
	b("*BackLeg", "Body", 5.76, 9.6, 9.6, centers(6.24, 4.48, 9.76, 6.24, 0.8, 7.52, 6.24, 7.84, 9.76, 4.4, 0.64, 6.88, 5.84, 0.64, 6.88, 7.28, 0.64, 6.88))
	b("Tail", "Body", 0, 17.6, 14.4, centers(0, 17.28, 15.2))
	b("Head", "Body", 0, 16, -12.8, centers(0, 15.52, -16.48, 0, 16.64, -21.44, 0, 23.52, -21.28, 0, 11.84, -22.32, 0, 17.12, -22.32, 4, 17.6, -22.32, -4, 17.6, -22.32, 4, 17.6, -23.04, -4, 17.6, -23.04, 3.97, 18.45, -23.52, -3.96, 18.45, -23.52, 5.08, 16.86, -23.52, -5.09, 16.86, -23.52, 7.2, 17.6, -17.6, -7.2, 17.6, -17.6, 8, 17.6, -17.6, -8, 17.6, -17.6, 6.4, 16.48, -22.4, -6.4, 16.48, -22.4, 2.56, 10.4, -22.4, -2.56, 10.4, -22.4, 5.12, 10.4, -22.4, -5.12, 10.4, -22.4, 4.32, 20.48, -22.48, -4.32, 20.48, -22.48, 0, 21.28, -22.8, 0, 21.28, -23.12, 4.8, 12.8, -22.64, -4.8, 12.8, -22.64, -4.96, 23.52, -22.48, -2.72, 23.52, -22.48, 2.72, 23.52, -22.48, 4.96, 23.52, -22.48, 5.76, 25.76, -17.76, -5.76, 25.76, -17.76, 5.76, 27.2, -17.68, -5.76, 27.2, -17.68, 7.36, 13.76, -18.08, -7.36, 13.76, -18.08, 7.04, 19.2, -17.92, -7.04, 19.2, -17.92))
	b("Trunk", "Head", 0, 12.16, -22.72, centers(0, 12.16, -22.72, 0, 11.53, -23.95))
	b("Trunk2", "Trunk", 0, 10.85, -25.01, centers(0, 10.85, -25.01, 0, 10.11, -25.9))
	b("Trunk3", "Trunk2", 0, 9.32, -26.64, centers(0, 9.32, -26.64, 0, 8.49, -27.23))
	b("Trunk4", "Trunk3", 0, 7.62, -27.67, centers(0, 7.62, -27.67, 0, 6.7, -27.98))
	b("TrunkTip", "Trunk4", 0, 5.76, -28.16, centers(0, 5.76, -28.16, 0, 4.48, -28.72))
	b("Crest", "Head", 0, 24, -17.6, centers(0, 27.04, -19.2, 1.76, 27.54, -19.28, -1.76, 27.54, -19.28, 0, 30.4, -18.08, 0, 26.64, -15.04, 1.76, 27.22, -15.12, -1.76, 27.22, -15.12, 0, 29.6, -13.92, 0, 26.24, -10.88, 1.76, 26.9, -10.96, -1.76, 26.9, -10.96, 0, 28.8, -9.76, 0, 25.84, -6.72, 1.76, 26.58, -6.8, -1.76, 26.58, -6.8, 0, 28, -5.6, 2.08, 24.96, -19.2, -2.08, 24.96, -19.2, 2.08, 24.96, -15.04, -2.08, 24.96, -15.04, 2.08, 24.96, -10.88, -2.08, 24.96, -10.88, 2.08, 24.96, -6.72, -2.08, 24.96, -6.72))
end

do -- Jaguaroi (os écrits par art/creatures/ancient_jungle_creatures.py : modifier les deux ensemble)
	local b = skeleton("JaguarKing")
	b("Body", nil, 0, 17, 0)
	b("Plate1", "Body", 0, 23, -7.4, centers(0, 24.8, -7.4, 0, 26.95, -7.4, 0, 27.8, -7.4, 3.75, 24.9, -7.4, -3.75, 24.9, -7.4, 4, 24.9, -7.4, -4, 24.9, -7.4))
	b("Plate2", "Body", 0, 23, -3.4, centers(0, 24.8, -3.4, 0, 26.95, -3.4, 0, 27.8, -3.4, 3.75, 24.9, -3.4, -3.75, 24.9, -3.4, 4, 24.9, -3.4, -4, 24.9, -3.4))
	b("Plate3", "Body", 0, 23, 0.6, centers(0, 24.8, 0.6, 0, 26.95, 0.6, 0, 27.8, 0.6, 3.75, 24.9, 0.6, -3.75, 24.9, 0.6, 4, 24.9, 0.6, -4, 24.9, 0.6))
	b("Plate4", "Body", 0, 23, 4.6, centers(0, 24.8, 4.6, 0, 26.95, 4.6, 0, 27.8, 4.6, 3.75, 24.9, 4.6, -3.75, 24.9, 4.6, 4, 24.9, 4.6, -4, 24.9, 4.6))
	b("Plate5", "Body", 0, 23, 8.6, centers(0, 24.8, 8.6, 0, 26.95, 8.6, 0, 27.8, 8.6, 3.75, 24.9, 8.6, -3.75, 24.9, 8.6, 4, 24.9, 8.6, -4, 24.9, 8.6))
	b("*Shoulder", "Body", 6, 22, -8, centers(7.1, 21.3, -8.2, 7.1, 23.8, -8.2, 8.6, 21.4, -8.4, 8.8, 21.5, -10.1, 8.8, 21.5, -7.1, 8.8, 19.8, -7.6))
	b("*FrontLeg", "Body", 4.6, 13, -8, centers(5, 7.5, -8.2, 5, 5.7, -8.2, 7.6, 5.75, -8.85, 7.3, 8, -9, 7.3, 10.1, -7.9, 7.3, 12, -9.2))
	b("*FrontPaw", "*FrontLeg", 5, 2, -8, centers(4.8, 1.2, -8.9, 3.2, 0.4, -11.7, 4.8, 0.4, -11.7, 3.73, 0.8, -11.6, 5.33, 0.8, -11.6))
	b("*BackLeg", "Body", 4.6, 14, 9.5, centers(5.1, 8, 9.7, 7.5, 8.9, 9.3, 5.1, 4.7, 9.7, 7.5, 11.3, 10.3, 7.5, 13, 8.4, 5, 11.5, 9.5))
	b("*BackPaw", "*BackLeg", 5, 2, 9.5, centers(5, 1.2, 9.4, 3.83, 0.8, 6.6, 5.53, 0.8, 6.6))
	b("Neck", "Body", 0, 20, -10, centers(0, 20.8, -11.9, 0, 18.3, -12, 0, 16.8, -12))
	b("Pendant", "Neck", 0, 16.4, -15.2, centers(0, 15.1, -15.2, 0, 15.1, -15.75))
	b("Head", "Neck", 0, 24, -15, centers(0, 24.3, -18.2, 0, 28.75, -19.4, 2.1, 28.75, -18.1, -2.1, 28.75, -18.1, 5.2, 21.5, -21.2, -5.2, 21.5, -21.2, 4.1, 21.5, -25.2, -4.1, 21.5, -25.2, 4, 22.1, -25, -4, 22.1, -25, 1.2, 27.35, -22.55, -1.2, 27.35, -22.55, 2.6, 27.75, -22.55, -2.6, 27.75, -22.55))
	b("Snout", "Head", 0, 21.6, -22.4, centers(0, 21.9, -23.7, 0, 23.4, -24.9, 0, 22.2, -25.2))
	b("Jaw", "Head", 0, 20.2, -20.6, centers(0, 19.4, -22.1, 1.1, 18.45, -24.4, -1.1, 18.45, -24.4, 0, 18.2, -22.3))
	b("*Ear", "Head", 3.6, 28.4, -17.6, centers(4.1, 31.3, -16.8, 4.1, 31.15, -17.65, 4.1, 32.8, -16.9, 5.35, 25.8, -18.3))
	b("*Eye", "Head", 2.85, 25.2, -22.4, centers(2.85, 25, -22.5, 2.85, 25, -22.9, 2.45, 24.5, -23.15, 2.15, 25.05, -23.35))
	b("*Brow", "Head", 3, 27.2, -23.2, centers(1.7, 26.85, -22.8, 4, 27.45, -22.8))
	b("Crown", "Head", 0, 29, -18.6, centers(0, 29.6, -19.4, 0, 30.5, -22.9, 0, 30.4, -23.25, 3.5, 29.6, -22.7, -3.5, 29.6, -22.7, 4.9, 29.6, -22.65, -4.9, 29.6, -22.65))
	b("Plume1", "Crown", -2.4, 30.6, -18.6, centers(-2.4, 31.87, -18.6, -4.2, 34.2, -18.6, -6, 36.54, -18.6, -7.8, 38.3, -18.6, -6, 35.5, -19.3))
	b("Plume2", "Crown", -1.6, 30.6, -18.6, centers(-1.6, 32.29, -18.6, -2.8, 35.46, -18.6, -4, 38.62, -18.6, -5.2, 40.8, -18.6, -4, 37.25, -19.3))
	b("Plume3", "Crown", -0.8, 30.6, -18.6, centers(-0.8, 32.62, -18.6, -1.4, 36.45, -18.6, -2, 40.29, -18.6, -2.6, 42.8, -18.6, -2, 38.66, -19.3))
	b("Plume4", "Crown", 0, 30.6, -18.6, centers(0, 32.87, -18.6, 0, 37.2, -18.6, 0, 41.54, -18.6, 0, 44.3, -18.6, 0, 39.7, -19.3))
	b("Plume5", "Crown", 0.8, 30.6, -18.6, centers(0.8, 32.62, -18.6, 1.4, 36.45, -18.6, 2, 40.29, -18.6, 2.6, 42.8, -18.6, 2, 38.66, -19.3))
	b("Plume6", "Crown", 1.6, 30.6, -18.6, centers(1.6, 32.29, -18.6, 2.8, 35.46, -18.6, 4, 38.62, -18.6, 5.2, 40.8, -18.6, 4, 37.25, -19.3))
	b("Plume7", "Crown", 2.4, 30.6, -18.6, centers(2.4, 31.87, -18.6, 4.2, 34.2, -18.6, 6, 36.54, -18.6, 7.8, 38.3, -18.6, 6, 35.5, -19.3))
	b("Tail1", "Body", 0, 19, 11.5, centers(0, 19, 11.5))
	b("Tail2", "Tail1", 0, 17.76, 15.13, centers(0, 17.76, 15.13, 0, 19.04, 15.13))
	b("Tail3", "Tail2", 0, 16.76, 18.32, centers(0, 16.76, 18.32))
	b("Tail4", "Tail3", 0, 16.48, 21.26, centers(0, 16.48, 21.26, 0, 17.52, 21.26))
	b("Tail5", "Tail4", 0, 17.4, 24.09, centers(0, 17.4, 24.09))
	b("Tail6", "Tail5", 0, 20, 27, centers(0, 20, 27))
	b("Flower", "Tail6", 0, 21.6, 27, centers(-1.4, 22.2, 27.2, -3, 22.95, 27.2, 1.4, 24, 27.2, 3, 24.75, 27.2, -1.4, 25.8, 27.2, -3, 26.55, 27.2, 1.4, 27.6, 27.2, 3, 28.35, 27.2, -1.4, 29.4, 27.2, -3, 30.15, 27.2, 1.4, 31.2, 27.2, 3, 31.95, 27.2, 0, 26.7, 27.2, 0, 32.4, 27.2, -0.8, 21.5, 27.2, 0.8, 23.3, 27.2, -0.8, 25.1, 27.2, 0.8, 26.9, 27.2, -0.8, 28.7, 27.2, 0.8, 30.5, 27.2))
end

do -- Gorillamide (os écrits par art/creatures/ancient_jungle_creatures.py : modifier les deux ensemble)
	local b = skeleton("PyramidGorilla")
	b("Body", nil, 0, 20, 2)
	b("Step1", "Body", 0, 26, 5, centers(0, 27.6, 5, 0, 28.9, 5, 0, 27.6, -3.25, 0, 26.85, -3.6, -5, 27.5, -3.15, -5, 27.5, -3.4, 5, 27.5, -3.15, 5, 27.5, -3.4, 9.5, 27.3, -2.7, -9.5, 27.3, -2.7, 9.5, 27.3, 12.7, -9.5, 27.3, 12.7, 10, 27.5, 5, -10, 27.5, 5, 7.6, 29.45, -1.9, -8, 29.45, 11.6, 0, 26.54, -3.65, 0, 27.61, -3.5, 0, 28.66, -3.35, -7.8, 30, -2.8, -7.8, 29.9, -3.7, -8.2, 30.6, -3.65, -7.4, 30.6, -3.65, -8.2, 31.1, -3.1, -7.4, 31.1, -3.1, 7.8, 30, -2.8, 7.8, 29.9, -3.7, 7.4, 30.6, -3.65, 8.2, 30.6, -3.65, 7.4, 31.1, -3.1, 8.2, 31.1, -3.1, 9.7, 26.55, 3.9, 9.7, 25.45, 4.2, 9.7, 24.35, 3.9, 9.7, 23.25, 4.2, 9.6, 22.1, 3.9, 10, 25.2, 4.7, 9.7, 26.55, 7.7, 9.7, 25.45, 8, 9.7, 24.35, 7.7, 9.6, 23.1, 7.7, 10, 25.2, 8.5, -9.7, 26.55, 4.7, -9.7, 25.45, 5, -9.7, 24.35, 4.7, -9.2, 22.5, 4.7, -9.8, 25.2, 5.5, -9.7, 26.55, 8.7, -9.7, 25.45, 9, -9.2, 23.5, 8.7, -9.8, 25.2, 9.5))
	b("Step2", "Step1", 0, 29.2, 5, centers(0, 30.8, 5, 0, 32.1, 5, 0, 30.8, -1.95, 0, 30.05, -2.3, -4.15, 30.7, -1.85, -4.15, 30.7, -2.1, 4.15, 30.7, -1.85, 4.15, 30.7, -2.1, 7.8, 30.5, -1.4, -7.8, 30.5, -1.4, 7.8, 30.5, 11.4, -7.8, 30.5, 11.4, 8.3, 30.7, 5, -8.3, 30.7, 5, 5.9, 32.65, -0.6, -6.3, 32.65, 10.3))
	b("Step3", "Step2", 0, 32.4, 5, centers(0, 34, 5, 0, 35.3, 5, 0, 34, -0.65, 0, 33.25, -1, -3.3, 33.9, -0.55, -3.3, 33.9, -0.8, 3.3, 33.9, -0.55, 3.3, 33.9, -0.8, 6.1, 33.7, -0.1, -6.1, 33.7, -0.1, 6.1, 33.7, 10.1, -6.1, 33.7, 10.1, 6.6, 33.9, 5, -6.6, 33.9, 5, 4.2, 35.85, 0.7, -4.6, 35.85, 9))
	b("Step4", "Step3", 0, 35.6, 5, centers(0, 37.2, 5, 0, 38.5, 5, 0, 37.2, 0.65, 0, 36.45, 0.3, -2.45, 37.1, 0.75, -2.45, 37.1, 0.5, 2.45, 37.1, 0.75, 2.45, 37.1, 0.5, 4.4, 36.9, 1.2, -4.4, 36.9, 1.2, 4.4, 36.9, 8.8, -4.4, 36.9, 8.8, 4.9, 37.1, 5, -4.9, 37.1, 5, 2.5, 39.05, 2, -2.9, 39.05, 7.7))
	b("Step5", "Step4", 0, 38.8, 5, centers(0, 40.4, 5, 0, 41.7, 5, 0, 40.4, 1.95, -1.6, 40.3, 2.05, -1.6, 40.3, 1.8, 1.6, 40.3, 2.05, 1.6, 40.3, 1.8, 2.7, 40.1, 2.5, -2.7, 40.1, 2.5, 2.7, 40.1, 7.5, -2.7, 40.1, 7.5, 3.2, 40.3, 5, -3.2, 40.3, 5, 0.8, 42.25, 3.3, -1.2, 42.25, 6.4))
	b("Vine1", "Step1", 7.8, 30.4, -3.2, centers(7.8, 28.7, -3.2, 7.8, 27.3, -3.2, 8.7, 28.8, -3.3, 6.9, 29.8, -3.3, 7.5, 28.5, -4))
	b("Vine2", "Step1", -7.8, 30.8, -3.2, centers(-7.8, 29.1, -3.2, -7.8, 27.7, -3.2, -6.9, 29.2, -3.3, -8.7, 30.2, -3.3, -8.1, 28.9, -4))
	b("Vine3", "Step2", 5.6, 34, -2, centers(5.6, 32.3, -2, 5.6, 30.9, -2, 6.5, 32.4, -2.1, 4.7, 33.4, -2.1, 5.3, 32.1, -2.8))
	b("Vine4", "Step3", -5.2, 37, -0.6, centers(-5.2, 35.3, -0.6, -5.2, 33.9, -0.6, -4.3, 35.4, -0.7, -6.1, 36.4, -0.7, -5.5, 35.1, -1.4))
	b("Vine5", "Step4", 3.6, 40.2, 0.6, centers(3.6, 38.5, 0.6, 3.6, 37.1, 0.6, 4.5, 38.6, 0.5, 2.7, 39.6, 0.5, 3.3, 38.3, -0.2))
	b("Shrine", "Step5", 0, 42, 3.4, centers(0, 44.5, 3.9, 0, 47.6, 3.9, 0, 48.8, 3.9, 0, 50.1, 3.9, 0, 44.1, 1.1, 2.6, 44.5, 0.6, -2.6, 44.5, 0.6, 0, 46.5, 0.85, 0, 47.2, 3.9, 0, 51.4, 3.9, -1.9, 46.5, 0.45, -0.3, 46.5, 0.45, 1.3, 46.5, 0.45))
	b("Petal1", "Shrine", -1.05, 43, 1.15, centers(-1.05, 43, 1.15))
	b("Petal2", "Shrine", 1.05, 43, 1.15, centers(1.05, 43, 1.15))
	b("Petal3", "Shrine", -1.05, 44.2, 1.15, centers(-1.05, 44.2, 1.15))
	b("Petal4", "Shrine", 1.05, 44.2, 1.15, centers(1.05, 44.2, 1.15))
	b("Petal5", "Shrine", -1.05, 45.2, 1.15, centers(-1.05, 45.2, 1.15))
	b("Petal6", "Shrine", 1.05, 45.2, 1.15, centers(1.05, 45.2, 1.15))
	b("*Door", "Shrine", 2.1, 44, 0.4, centers(1.07, 44.1, 0.6, 1.1, 44, 0.3))
	b("*Arm", "Body", 8.6, 24, -1, centers(11.1, 19, -1, 11.9, 20.6, -1, 14.7, 20.6, -2, 14, 16.4, -2, 14, 18.6, -0.6, 8.4, 15.8, -3.2))
	b("*Fern", "*Arm", 11, 24.5, -1, centers(11, 24.5, -1, 10.9, 25.4, -1.1))
	b("*Forearm", "*Arm", 11, 13, -1, centers(12.1, 8.2, -1.3, 15.2, 8, -1.6, 12.1, 9.5, -1.3, 15.15, 9.5, -2.5, 15.15, 5.9, -3.1, 10.6, 11.8, -4.7))
	b("*Vine", "*Forearm", 15.2, 4.4, -1.6, centers(15.5, 1.3, -1.5, 15.5, 3.2, -1.5, 15.8, 3.4, -1.9, 14.7, 1.7, -1.1))
	b("*Hand", "*Forearm", 12, 3, -1, centers(12.2, 1.5, -1.7, 8.9, 1.1, -4))
	b("*Knuckle1", "*Hand", 10, 1.4, -5.4, centers(10, 2, -5.55))
	b("*Knuckle2", "*Hand", 11.6, 1.4, -5.4, centers(11.6, 2, -5.55))
	b("*Knuckle3", "*Hand", 13.2, 1.4, -5.4, centers(13.2, 2, -5.55))
	b("*Leg", "Body", 5, 12, 4, centers(5.6, 7.2, 4.5, 5.6, 1, 3.7, 5.6, 10.4, 0.4, 3.1, 0.4, -0.7, 4.6, 0.4, -0.7, 6.1, 0.4, -0.7))
	b("Head", "Body", 0, 25, -6, centers(0, 25, -8.5, 0, 24.1, -12.1, 0, 28.7, -12.1, 5.1, 23, -9.6, -5.1, 23, -9.6, 0, 22, -14.15))
	b("Crest", "Head", 0, 30, -7.5, centers(0, 31, -7.5, 0, 32.5, -7.5))
	b("*Ear", "Head", 5.2, 26, -8, centers(5.5, 26, -8, 5.8, 26, -8.8))
	b("Jaw", "Head", 0, 21.4, -11.6, centers(0, 20.4, -12.4, 0.95, 21.5, -14.05, -0.95, 21.5, -14.05, 0, 19.35, -14.05, 0, 18.7, -14.15, 1.55, 19.1, -14.2, -1.55, 19.1, -14.2))
	b("*Eye", "Head", 2.85, 25.4, -12.4, centers(2.65, 25.4, -12.5, 2.65, 25.4, -12.9, 2.25, 24.9, -13.15, 1.95, 25.45, -13.35))
	b("*Brow", "Head", 3, 27.4, -13.2, centers(1.5, 27.25, -12.8, 3.8, 27.85, -12.8))
end

do -- Quetzastral (os écrits par art/creatures/secret_creatures.py : modifier les deux ensemble)
	local b = skeleton("StarQuetzal")
	b("Body", nil, 0, 13, 6.5)
	b("Neck1", "Body", 3, 16, 3, centers(3, 16, 3, 3, 16, -1.95, 3, 12.9, -2.25, 3, 16.5, -2.25, 3, 16, 8.9, 3, 16, 10.6, -1.65, 16, 3.19, -1.65, 15.84, 5.83, -1.65, 19.4, -0.11))
	b("Neck2", "Neck1", 5.5, 20, 0, centers(5.5, 20, 0, 5.5, 20, -4.95, 5.5, 16.9, -5.25, 5.5, 20.5, -5.25, 5.5, 20, 5.9, 5.5, 20, 7.6, 0.85, 20.11, 0.57, 0.85, 22.63, -2.11, 0.85, 18.42, -1.5))
	b("Neck3", "Neck2", 6, 25, -3, centers(6, 25, -3, 6, 25, -7.95, 6, 21.9, -8.25, 6, 25.5, -8.25, 6, 25, 2.9, 6, 25, 4.6, 1.35, 22.24, 0.25, 10.65, 28.35, -6.51, 1.35, 22.92, -1.82, 8.12, 21.96, -7.9))
	b("Neck4", "Neck3", 4.5, 30, -6, centers(4.5, 30, -6, 4.5, 30, -10.95, 4.5, 26.9, -11.25, 4.5, 30.5, -11.25, 4.5, 30, -0.1, 4.5, 30, 1.6, -0.15, 30.8, -8.96, -0.15, 26.47, -2.94, 9.15, 26.47, -4.4))
	b("Neck5", "Neck4", 2, 35, -8, centers(2, 35, -8, 2, 35, -12.95, 2, 31.9, -13.25, 2, 35.5, -13.25, 2, 35, -2.1, 2, 35, -0.4, -2.65, 36.08, -11.25, -2.65, 34.64, -11.53, -2.65, 35.89, -5.93))
	b("Neck6", "Neck5", 0, 40, -9, centers(0, 40, -9, 0, 40, -13.95, 0, 36.9, -14.25, 0, 40.5, -14.25, 0, 40, -3.1, 0, 40, -1.4, -4.65, 38.16, -11.21, 4.65, 40.76, -8.24, -4.65, 37.87, -9.36, 1.86, 37.73, -13.9))
	b("Tail1", "Body", -3.5, 11, 10, centers(-3.5, 11, 10, -3.5, 6.36, 10, -3.5, 16.59, 10.2, -3.5, 18.39, 10.1, -7.84, 13.86, 8.01, 0.84, 13.56, 10.48))
	b("Tail2", "Tail1", -7, 10, 13.5, centers(-7, 10, 13.5, -7, 5.67, 13.5, -7, 15.28, 13.7, -7, 17.08, 13.6, -2.97, 11.6, 13.68, -2.97, 6.9, 15.59))
	b("Tail3", "Tail2", -9, 10, 17.5, centers(-9, 10, 17.5, -9, 5.98, 17.5, -9, 14.97, 17.7, -9, 16.77, 17.6, -5.28, 10.79, 19.26, -12.72, 7.38, 19.56, -9.67, 8.14, 13.53))
	b("Tail4", "Tail3", -9, 11, 21.5, centers(-9.01, 11, 21.5, -9.01, 7.29, 21.49, -9, 15.66, 21.7, -9, 17.46, 21.6, -5.59, 10.54, 19.53, -5.59, 11.76, 21.28))
	b("Tail5", "Tail4", -7, 13, 25, centers(-7, 13, 25.01, -7, 9.61, 25, -7, 17.34, 25.2, -7, 19.14, 25.1, -3.91, 13.79, 23.61, -3.91, 12.75, 25.48))
	b("Tail6", "Tail5", -4, 16, 28, centers(-3.99, 16, 28, -3.99, 16.01, 24.92, -4, 14.77, 24.62, -4, 18.37, 24.62, -4, 16, 32.03, -4, 16, 33.73, -6.78, 16.69, 29.59, -1.22, 16.57, 28.28, -4.09, 17.16, 24.97))
	b("Tail7", "Tail6", -1, 20, 30, centers(-1, 20, 30, -1, 20, 27.23, -1, 19.08, 26.93, -1, 22.68, 26.93, -1, 20, 33.72, -1, 20, 35.42, 1.47, 20.74, 30.56, 1.47, 19.64, 30.93))
	b("Tail8", "Tail7", 1, 24, 31, centers(1, 24, 31, 1, 24, 28.54, 1, 23.39, 28.24, 1, 26.99, 28.24, 1, 24, 34.41, 1, 24, 36.11, -1.16, 23.53, 31.27, -1.16, 24.66, 30.11))
	b("Tail9", "Tail8", 2, 28, 31.5, centers(2, 28, 31.5, 2, 28, 29.35, 2, 27.7, 29.05, 2, 31.3, 29.05, 2, 28, 34.6, 2, 28, 36.3, 0.15, 27.77, 31.43, 0.15, 27.81, 31.51, 1.73, 27.75, 29.4))
	b("TailFan1", "Tail9", 0.68, 29.5, 31.5, centers(-2.4, 32.2, 31.5, -3.5, 36.7, 32.6, -3.94, 39.2, 32.7))
	b("TailFan2", "Tail9", 2, 29.5, 32.5, centers(2, 33.1, 32.5, 2, 39.1, 33.6, 2, 42.2, 33.7))
	b("TailFan3", "Tail9", 3.32, 29.5, 31.5, centers(6.4, 32.2, 31.5, 7.5, 36.7, 32.6, 7.94, 39.2, 32.7))
	b("TailFan4", "Tail9", 1.34, 29.5, 33.1, centers(-0.2, 32.65, 33.1, -0.75, 37.9, 34.2, -0.97, 40.7, 34.3))
	b("TailFan5", "Tail9", 2.66, 29.5, 33.1, centers(4.2, 32.65, 33.1, 4.75, 37.9, 34.2, 4.97, 40.7, 34.3))
	b("Head", "Neck6", 0, 44, -11, centers(0, 44.4, -14, 0, 49.1, -14, 0, 41.2, -12, -3.8, 46.4, -20.05, 3.8, 44.6, -20.05, -0.8, 48, -20.05))
	b("Snout", "Head", 0, 42, -20, centers(0, 42, -23.2, 0, 44.5, -23.1, 0, 42, -27.8, 0, 41.8, -29.8, 2.1, 43.05, -26.5, -2.1, 43.05, -26.5))
	b("Jaw", "Head", 0, 39.6, -18, centers(0, 38.5, -21.8, 0, 37.3, -22.8, 2.85, 40.2, -26.55, -2.85, 40.2, -26.55, 1.2, 40.05, -27, -1.2, 40.05, -27))
	b("*Eye", "Head", 3.85, 46, -20, centers(3.85, 46, -20.1, 3.85, 46, -20.5, 3.45, 45.5, -20.75, 3.15, 46.05, -20.95))
	b("*Brow", "Head", 4, 47.6, -20.6, centers(2.7, 47.85, -20.4, 5, 48.45, -20.4))
	b("Crown", "Head", 0, 49.4, -14, centers(0, 50.1, -14.2, 0, 49.4, -14.2, -3.6, 51.4, -19.3, -1.2, 51.4, -19.3, 1.2, 51.4, -19.3, 3.6, 51.4, -19.3, 0, 51.6, -14.1, 0, 53.1, -14.1, 0, 54.4, -14.1))
	b("Gem", "Crown", 0, 52.6, -19.6, centers(0, 52.5, -19.6, 0, 52.5, -20, 0, 52.5, -20.25))
	b("Plume1", "Head", -4.92, 45.69, -8.6, centers(-4.92, 45.69, -8.6, -6.1, 45.9, -8.6, -7.27, 46.1, -8.6, -8.44, 46.32, -8.6, -9.6, 46.52, -8.6, -10.78, 46.73, -8.6, -11.95, 46.93, -8.6, -13.12, 47.13, -8.6, -14.28, 47.35, -8.6, -15.46, 47.55, -8.9))
	b("Plume2", "Head", -4.33, 47, -8.6, centers(-4.33, 47, -8.6, -5.37, 47.6, -8.6, -6.41, 48.2, -8.6, -7.45, 48.8, -8.6, -8.49, 49.4, -8.6, -9.53, 50, -8.6, -10.57, 50.6, -8.6, -11.6, 51.2, -8.6, -12.64, 51.8, -8.6, -13.68, 52.4, -8.6, -14.72, 53, -8.9))
	b("Plume3", "Head", -3.21, 48.06, -8.6, centers(-3.21, 48.06, -8.6, -3.97, 48.97, -8.6, -4.73, 49.88, -8.6, -5.5, 50.79, -8.6, -6.27, 51.7, -8.6, -7.03, 52.61, -8.6, -7.79, 53.52, -8.6, -8.56, 54.44, -8.6, -9.32, 55.34, -8.6, -10.08, 56.25, -8.6, -10.85, 57.17, -8.6, -11.61, 58.07, -8.9))
	b("Plume4", "Head", -1.71, 48.76, -8.6, centers(-1.71, 48.76, -8.6, -2.1, 49.83, -8.6, -2.5, 50.91, -8.6, -2.88, 51.99, -8.6, -3.29, 53.07, -8.6, -3.67, 54.15, -8.6, -4.06, 55.22, -8.6, -4.46, 56.3, -8.6, -4.85, 57.38, -8.6, -5.23, 58.46, -8.6, -5.64, 59.54, -8.6, -6.02, 60.61, -8.6, -6.42, 61.69, -8.9))
	b("Plume5", "Head", 0, 49, -8.6, centers(0, 49, -8.6, 0, 50.16, -8.6, 0.01, 51.34, -8.6, 0, 52.5, -8.6, -0.01, 53.66, -8.6, 0, 54.84, -8.6, 0, 56, -8.6, 0, 57.17, -8.6, 0.01, 58.34, -8.6, -0.01, 59.5, -8.6, -0.01, 60.66, -8.6, 0, 61.83, -8.6, 0, 63, -8.9))
	b("Plume6", "Head", 1.71, 48.76, -8.6, centers(1.71, 48.76, -8.6, 2.1, 49.83, -8.6, 2.5, 50.91, -8.6, 2.88, 51.99, -8.6, 3.27, 53.07, -8.6, 3.67, 54.15, -8.6, 4.06, 55.22, -8.6, 4.45, 56.3, -8.6, 4.84, 57.38, -8.6, 5.24, 58.46, -8.6, 5.62, 59.54, -8.6, 6.03, 60.61, -8.6, 6.42, 61.69, -8.9))
	b("Plume7", "Head", 3.21, 48.06, -8.6, centers(3.21, 48.06, -8.6, 3.97, 48.97, -8.6, 4.75, 49.88, -8.6, 5.51, 50.79, -8.6, 6.26, 51.7, -8.6, 7.03, 52.61, -8.6, 7.8, 53.52, -8.6, 8.55, 54.44, -8.6, 9.32, 55.34, -8.6, 10.09, 56.25, -8.6, 10.85, 57.17, -8.6, 11.61, 58.07, -8.9))
	b("Plume8", "Head", 4.33, 47, -8.6, centers(4.33, 47, -8.6, 5.37, 47.6, -8.6, 6.41, 48.2, -8.6, 7.45, 48.8, -8.6, 8.49, 49.4, -8.6, 9.53, 50, -8.6, 10.57, 50.6, -8.6, 11.6, 51.2, -8.6, 12.64, 51.8, -8.6, 13.68, 52.4, -8.6, 14.72, 53, -8.9))
	b("Plume9", "Head", 4.92, 45.69, -8.6, centers(4.92, 45.69, -8.6, 6.09, 45.9, -8.6, 7.27, 46.1, -8.6, 8.44, 46.32, -8.6, 9.61, 46.52, -8.6, 10.77, 46.73, -8.6, 11.95, 46.93, -8.6, 13.12, 47.13, -8.6, 14.29, 47.35, -8.6, 15.46, 47.55, -8.9))
	b("*Wing", "Neck2", 5, 28, -4, centers(6.33, 28, -4, 6.33, 29.3, -4, 8.57, 29.25, -4.13, 8.58, 30.55, -4.12, 10.82, 30.5, -4.25, 10.83, 31.8, -4.25, 13.07, 31.75, -4.38, 13.08, 33.05, -4.37, 8.4, 29.2, -5.35, 17.4, 34, -5.35, 11.4, 30.8, -5.35))
	b("*Feather1", "*Wing", 6.5, 27.63, -4.08, centers(6.5, 26.05, -3.68, 6.8, 23.26, -3.18, 7.1, 21.33, -2.78, 7.3, 20.63, -2.58))
	b("*Feather2", "*Wing", 9.5, 29.3, -4.25, centers(9.5, 27.45, -3.85, 9.8, 24.17, -3.35, 10.1, 21.92, -2.95, 10.3, 21.1, -2.75))
	b("*Feather3", "*Wing", 12.5, 30.97, -4.42, centers(12.5, 28.85, -4.02, 12.8, 25.09, -3.52, 13.1, 22.51, -3.12, 13.3, 21.57, -2.92))
	b("*Wing2", "*Wing", 14, 33, -4.5, centers(15.32, 33, -4.5, 17.57, 34.12, -4.63, 19.82, 35.25, -4.75, 22.07, 36.37, -4.88))
	b("*Feather4", "*Wing2", 15.5, 32.55, -4.58, centers(15.5, 30.21, -4.18, 15.8, 26.05, -3.68, 16.1, 23.19, -3.28, 16.3, 22.15, -3.08))
	b("*Feather5", "*Wing2", 18.5, 34.05, -4.75, centers(18.5, 31.44, -4.35, 18.8, 26.8, -3.85, 19.1, 23.61, -3.45, 19.3, 22.45, -3.25))
	b("*Feather6", "*Wing2", 21.5, 35.55, -4.92, centers(21.5, 32.67, -4.52, 21.8, 27.55, -4.02, 22.1, 24.03, -3.62, 22.3, 22.75, -3.42))
	b("*Wing3", "*Wing2", 23, 37.5, -5, centers(24.14, 37.5, -5, 26.02, 38.12, -5.13, 27.89, 38.75, -5.25, 29.76, 39.37, -5.38))
	b("*Feather7", "*Wing3", 24.25, 36.72, -5.08, centers(24.25, 33.62, -4.68, 24.55, 28.09, -4.18, 24.85, 24.3, -3.78, 25.05, 22.92, -3.58))
	b("*Feather8", "*Wing3", 26.75, 37.55, -5.25, centers(26.75, 34.17, -4.85, 27.05, 28.18, -4.35, 27.35, 24.05, -3.95, 27.55, 22.55, -3.75))
	b("*Feather9", "*Wing3", 29.25, 38.38, -5.42, centers(29.25, 34.73, -5.02, 29.55, 28.26, -4.52, 29.85, 23.8, -4.12, 30.05, 22.18, -3.92, 31.5, 40, -5.5, 35, 40.1, -5.5, 37.2, 40.2, -5.5))
end

do -- Aiglastre (os écrits par art/creatures/celestial_creatures.py : modifier les deux ensemble)
	local b = skeleton("PeakEagle")
	b("Body", nil, 0, 27, 2)
	b("Neck", "Body", 0, 35, -4, centers(0, 37.3, -4.6, 0, 34.8, -4.5, -4.5, 33.6, -10.1, -1.5, 33.6, -10.1, 1.5, 33.6, -10.1, 4.5, 33.6, -10.1))
	b("Head", "Neck", 0, 40, -8, centers(0, 43.9, -8.1, 0, 49.1, -8.1, 0, 42.2, -1.6, -4.6, 47, -14.5, 5, 42, -14.5, -4.2, 41, -14.5))
	b("*Eye", "Head", 3.85, 44.2, -14.4, centers(3.85, 44.4, -14.5, 3.85, 44.4, -14.9, 3.45, 43.9, -15.15, 3.15, 44.45, -15.35, 2.7, 46.25, -14.8, 5, 46.85, -14.8))
	b("Beak", "Head", 0, 43, -14.4, centers(0, 43.6, -16.9, 0, 45.4, -15.8, 0, 40.6, -20.3, 0, 38.6, -21.5, 1.7, 43.8, -19.7, -1.7, 43.8, -19.7))
	b("Jaw", "Head", 0, 40.6, -14.4, centers(0, 40.3, -16.5, 0, 39.3, -17.5))
	b("Crest", "Head", 0, 48, -4, centers(-3.6, 49.38, -1.9, -3.6, 51.36, -1.4, -1.2, 50.66, -1.1, -1.2, 53.12, -0.6, 1.2, 50.66, -1.1, 1.2, 53.12, -0.6, 3.6, 49.38, -1.9, 3.6, 51.36, -1.4))
	b("*HeadWing", "Head", 6.4, 44, -9, centers(7.1, 46.1, -6.2, 8.3, 48.8, -5.8, 9.5, 51.7, -5.3, 10.5, 54.3, -4.8, 7.5, 44.2, -3.3, 8.4, 45, -2, 9.1, 45.6, -0.9))
	b("Halo", "Head", 0, 55.4, -9, centers(0, 55.8, -13.65, 0, 55.8, -4.35, -4.65, 55.8, -9, 4.65, 55.8, -9))
	b("*Thigh", "Body", 4.6, 18, 1.4, centers(5, 14.7, 1.4, 5, 12, 1.4))
	b("*Shin", "*Thigh", 4.8, 11, 1.2, centers(4.8, 7.3, 1.2))
	b("*Foot", "*Shin", 4.8, 3.2, 1.2, centers(5.2, 1, -0.6, 3.1, 0.8, -4.4, 4.9, 0.8, -4.4, 6.8, 0.7, -3.6, 4.4, 0.7, 3.5))
	b("*Wing", "Body", 9, 33, 2, centers(10.44, 33, 2, 10.44, 34.5, 2, 10.44, 31.45, 0.3, 12.82, 34.88, 2.35, 12.82, 36.38, 2.35, 12.82, 33.33, 0.65, 15.19, 36.75, 2.7, 15.19, 38.25, 2.7, 15.19, 35.2, 1, 17.56, 38.63, 3.05, 17.56, 40.13, 3.05, 17.56, 37.08, 1.35))
	b("*Feather1", "*Wing", 10.58, 32.45, 2.23, centers(10.58, 29.97, 1.43, 10.58, 26.37, 1.53, 10.58, 24.3, 1.63, 10.58, 29.9, 0.83))
	b("*Feather2", "*Wing", 13.75, 34.95, 2.7, centers(13.75, 32.04, 1.9, 13.75, 27.8, 2, 13.75, 25.4, 2.1, 13.75, 31.91, 1.3))
	b("*Feather3", "*Wing", 16.92, 37.45, 3.17, centers(16.92, 34.1, 2.37, 16.92, 29.24, 2.47, 16.92, 26.5, 2.57, 16.92, 33.92, 1.77))
	b("*Wing2", "*Wing", 18.5, 40.5, 3.4, centers(19.94, 40.5, 3.4, 19.94, 42, 3.4, 19.94, 38.95, 1.7, 22.32, 41.75, 3.8, 22.32, 43.25, 3.8, 22.32, 40.2, 2.1, 24.69, 43, 4.2, 24.69, 44.5, 4.2, 24.69, 41.45, 2.5, 27.06, 44.25, 4.6, 27.06, 45.75, 4.6, 27.06, 42.7, 2.9))
	b("*Feather4", "*Wing2", 20.08, 39.53, 3.67, centers(20.08, 36.12, 2.87, 20.08, 31.17, 2.97, 20.08, 28.38, 3.07, 20.08, 35.93, 2.27))
	b("*Feather5", "*Wing2", 23.25, 41.2, 4.2, centers(23.25, 37.35, 3.4, 23.25, 31.77, 3.5, 23.25, 28.65, 3.6, 23.25, 37.11, 2.8))
	b("*Feather6", "*Wing2", 26.42, 42.87, 4.73, centers(26.42, 38.59, 3.93, 26.42, 32.38, 4.03, 26.42, 28.92, 4.13, 26.42, 38.29, 3.33))
	b("*Wing3", "*Wing2", 28, 45.5, 5, centers(29.38, 45.5, 5, 29.38, 47, 5, 29.38, 43.95, 3.3, 31.62, 45.13, 5.4, 31.62, 46.63, 5.4, 31.62, 43.58, 3.7, 33.88, 44.75, 5.8, 33.88, 46.25, 5.8, 33.88, 43.2, 4.1, 36.12, 44.38, 6.2, 36.12, 45.88, 6.2, 36.12, 42.83, 4.5))
	b("*Feather7", "*Wing3", 29.5, 43.45, 5.27, centers(29.5, 39.11, 4.47, 29.5, 32.81, 4.57, 29.5, 29.3, 4.67, 29.5, 38.8, 3.87))
	b("*Feather8", "*Wing3", 32.5, 42.95, 5.8, centers(32.5, 38.17, 5, 32.5, 31.25, 5.1, 32.5, 27.4, 5.2, 32.5, 37.81, 4.4))
	b("*Feather9", "*Wing3", 35.5, 42.45, 6.33, centers(35.5, 37.24, 5.53, 35.5, 29.68, 5.63, 35.5, 25.5, 5.73, 35.5, 36.82, 4.93, 37.5, 44, 6.6, 39.8, 44.4, 6.6, 41.2, 44.4, 6.6))
	b("Tail", "Body", 0, 20, 13, centers(0, 19.2, 14.6, 0, 19.6, 14.6, 0, 16.9, 18.7))
	b("TailFan1", "Tail", -3.6, 16.6, 18, centers(-6, 16.2, 21.4, -6.9, 14.4, 26.6, -7.5, 12.9, 29.9, -6, 17.05, 19.65))
	b("TailFan2", "Tail", -1.8, 16.6, 18, centers(-3, 16.2, 22.1, -3.45, 14.4, 28.6, -3.75, 12.9, 32.5, -3, 17.05, 19.65))
	b("TailFan3", "Tail", 0, 16.6, 18, centers(0, 16.2, 22.62, 0, 14.4, 30.1, 0, 12.9, 34.45, 0, 17.05, 19.65))
	b("TailFan4", "Tail", 1.8, 16.6, 18, centers(3, 16.2, 22.1, 3.45, 14.4, 28.6, 3.75, 12.9, 32.5, 3, 17.05, 19.65))
	b("TailFan5", "Tail", 3.6, 16.6, 18, centers(6, 16.2, 21.4, 6.9, 14.4, 26.6, 7.5, 12.9, 29.9, 6, 17.05, 19.65))
	b("Peak", "Body", 0, 42, 10, centers(0, 41.5, 10.3, 0, 39, 10.3, 0, 37.3, 10.2, 0, 43.4, 10.3, 0, 44.7, 10.3, 0, 46.7, 10.3, 0, 48.2, 10.3, 0, 49.9, 10.3, 0, 51.7, 10.3, 3.4, 45.6, 7.6, 3.4, 48, 7.6, -3.3, 45.2, 12.3, -3.3, 47.1, 12.3, -4.6, 46.8, 13.85, -4.4, 48, 13.85, -2.2, 47.3, 13.85, -2, 48.5, 13.85, 0.2, 47.8, 13.85, 0.4, 49, 13.85, 2.6, 47.3, 13.85, 2.8, 48.5, 13.85, 5, 46.8, 13.85, 5.2, 48, 13.85))
end

do -- Carpastre (os écrits par art/creatures/celestial_creatures.py : modifier les deux ensemble)
	local b = skeleton("SkyKoi")
	b("Body", nil, 0, 30.4, -13)
	b("Seg1", "Body", 0, 27.6, -8, centers(0, 27.6, -5.3, 0, 27.6, -5.3, 0, 35, -5.3, 0, 20.2, -5.3, -2.29, 35.45, -5.3, -7.15, 30.4, -5.3, 7.7, 30.2, -5.4, -7.7, 30.2, -5.4, 0, 26.6, -0.3, 0, 26.6, -0.3, 0, 33.4, -0.3, 0, 19.8, -0.3, 7.15, 25.65, -6.4, -7.15, 25.65, -6.4, 7.15, 25.25, -4, -7.15, 25.25, -4, 6.55, 24.86, -1.4, -6.55, 24.86, -1.4, 6.55, 24.46, 1, -6.55, 24.46, 1, 0, 39.4, -6, 0, 44.1, -6, 0, 38.2, -3.5, 0, 37.5, -1, 0, 41.9, -1, 0, 36.39, 1.5))
	b("Seg2", "Seg1", 0, 26.2, 2, centers(0, 26.2, 4.7, 0, 26.2, 4.7, 0, 32.4, 4.7, 0, 20, 4.7, 0.25, 32.85, 4.7, -5.95, 28.52, 4.7, 5.95, 28.52, 4.7, 6.5, 28.44, 4.6, -6.5, 28.44, 4.6, 0, 26.6, 9.7, 0, 26.6, 9.7, 0, 32, 9.7, 0, 21.2, 9.7, 0, 32.45, 9.7, -5.35, 28.6, 9.7, 5.35, 28.6, 9.7, 5.95, 24.67, 3.6, -5.95, 24.67, 3.6, 5.95, 24.27, 6, -5.95, 24.27, 6, 5.35, 25.35, 8.6, -5.35, 25.35, 8.6, 5.35, 24.95, 11, -5.35, 24.95, 11, 0, 36.1, 4, 0, 40.1, 4, 0, 35.11, 6.5, 0, 35.2, 9, 0, 38.7, 9, 0, 34.36, 11.5))
	b("Seg3", "Seg2", 0, 27.8, 12, centers(0, 27.8, 14.7, 0, 27.8, 14.7, 0, 32.4, 14.7, 0, 23.2, 14.7, 0.95, 32.85, 14.7, 4.75, 29.48, 14.7, 5.3, 29.56, 14.6, -5.3, 29.56, 14.6, 0, 29.6, 19.7, 0, 29.6, 19.7, 0, 33.6, 19.7, 0, 25.6, 19.7, 4.75, 26.83, 13.6, -4.75, 26.83, 13.6, 4.75, 26.43, 16, -4.75, 26.43, 16, 4.15, 28.84, 18.6, -4.15, 28.84, 18.6, 4.15, 28.44, 21, -4.15, 28.44, 21, 0, 35.1, 14, 0, 38.1, 14, 0, 34.41, 16.5))
	b("Seg4", "Seg3", 0, 32, 22, centers(0, 32, 24.7, 0, 32, 24.7, 0, 35.4, 24.7, 0, 28.6, 24.7, 0, 35.85, 24.7, -3.55, 33.2, 24.7, 3.55, 33.2, 24.7, 4.1, 33.4, 24.6, -4.1, 33.4, 24.6))
	b("Head", "Body", 0, 32, -18, centers(0, 32.5, -24, 0, 32.5, -24, 0, 39.35, -24.4, 0, 38.3, -30.25, 0, 36.8, -30.4, 0, 39.85, -25, 0, 29.5, -31.5, 0, 33.4, -31, 0, 29, -33.3, 0, 29, -33.9, 5.1, 30, -30.1, -5.1, 30, -30.1, 6.9, 32, -22.5, -6.9, 32, -22.5, 7.05, 32.1, -23, -7.05, 32.1, -23))
	b("*Eye", "Head", 3.4, 35.4, -30, centers(3.25, 35.4, -30.1, 3.25, 35.4, -30.5, 2.85, 34.9, -30.75, 2.55, 35.45, -30.95, 2.1, 37.25, -30.4, 4.4, 37.85, -30.4))
	b("Jaw", "Head", 0, 27, -31, centers(0, 26.6, -31.8, 0, 25.7, -31.3))
	b("*Whisker", "Head", 3, 28.6, -33.6, centers(4.8, 28.8, -33.6, 8.1, 28.2, -33.4))
	b("*Whisker2", "*Whisker", 9.4, 28, -33.4, centers(9.8, 27.8, -32.1, 9.8, 26.9, -30.4, 9.8, 25.3, -30.2, 9.8, 23.9, -30.2))
	b("*Horn", "Head", 2.6, 39.6, -25, centers(2.8, 41.1, -25, 3.2, 43.8, -24.2, 3.5, 45.7, -23.4, 2.25, 41.4, -26.05))
	b("Crest", "Head", 0, 40, -19, centers(0, 41.6, -20.2, 0, 44.1, -20.2, 0, 42.1, -18.2, 0, 45.1, -18.2, 0, 41.8, -16.2, 0, 44.5, -16.2))
	b("*HeadWing", "Head", 7.2, 33, -27, centers(7.9, 35.1, -24.2, 9.1, 37.8, -23.8, 10.3, 40.7, -23.3, 11.3, 43.3, -22.8, 8.3, 33.2, -21.3, 9.2, 34, -20, 9.9, 34.6, -18.9))
	b("Halo", "Head", 0, 47.4, -27, centers(0, 47.8, -31.65, 0, 47.8, -22.35, -4.65, 47.8, -27, 4.65, 47.8, -27))
	b("Pearl", "Head", 0, 22, -31, centers(0, 21.4, -31.2, 0, 21.4, -33.1, -0.2, 22.8, -33.4, -1.9, 21.4, -31.2, 1.9, 21.4, -31.2))
	b("*PecFin", "Body", 7.4, 25, -14, centers(9.9, 24.1, -13, 9.6, 24.7, -15.7))
	b("*PecFin2", "*PecFin", 12.4, 23.6, -13, centers(14.7, 23.1, -11, 18.5, 22.3, -9.9, 20.6, 21.7, -10, 16.4, 23.4, -14.8, 15.4, 23.4, -8.6))
	b("*Fin2", "Seg1", 5, 20.6, 0, centers(6.4, 19.1, 0.3, 9.1, 18.1, 1, 10.7, 17.5, 1))
	b("TailFin", "Seg4", 0, 33, 27, centers(0, 36, 29.1, 0, 41, 32.1, 0, 45.7, 34.9, 0, 49.8, 37.2, 0, 52.6, 38.6, 0, 39.5, 28, 0, 44.9, 31.4, 0, 49.4, 35))
	b("TailFin2", "Seg4", 0, 30.4, 27, centers(0, 27.9, 29.3, 0, 24.5, 32.5, 0, 21.4, 35.6, 0, 19.6, 38.4, 0, 26, 28.4))
end

do -- Bouquetastre (os écrits par art/creatures/celestial_creatures.py : modifier les deux ensemble)
	local b = skeleton("SkyIbex")
	b("Body", nil, 0, 29, 0)
	b("Neck", "Body", 0, 35, -14, centers(0, 36.5, -16.5, 0, 34.5, -20.8, 0, 39.9, -16.4, 0, 41.5, -16.4))
	b("Head", "Neck", 0, 45, -22, centers(0, 46.5, -25, 0, 52.3, -25, 0, 43.5, -25, 0, 43.6, -31.8, 0, 43, -34.7, 0, 47, -31.7, 0, 44.4, -35.65, 0.6, 44.7, -36.05, -0.6, 44.7, -36.05, 0, 41.85, -35.6, 4.9, 42.6, -30.1, -4.9, 42.6, -30.1))
	b("*Eye", "Head", 3.2, 48.2, -30, centers(3.05, 48.2, -30.1, 3.05, 48.2, -30.5, 2.65, 47.7, -30.75, 2.35, 48.25, -30.95, 1.9, 50.05, -30.4, 4.2, 50.65, -30.4))
	b("*Ear", "Head", 6, 49, -25, centers(7.5, 48.8, -24.7, 9.5, 48.2, -24.8))
	b("Jaw", "Head", 0, 41, -30, centers(0, 39.5, -32))
	b("Beard", "Jaw", 0, 38.6, -32, centers(0, 36.6, -32.1, 0, 33.3, -32.1, -1.2, 30.3, -32.6, -1.2, 28.2, -32.6, 0, 29.5, -32.6, 0, 26.6, -32.6, 1.2, 30, -32.6, 1.2, 27.6, -32.6))
	b("*Horn", "Head", 2.8, 51, -26, centers(2.8, 51, -25.31, 2.8, 51.88, -27.85, 3.22, 52.97, -24.29, 3.64, 54.89, -23.25, 3.64, 55.71, -25.59, 4.06, 56.73, -22.23, 4.49, 58.44, -21.19, 4.48, 59.19, -23.32, 4.91, 59.97, -20.16, 5.33, 61.29, -19.14, 5.33, 61.98, -21.06, 5.75, 62.36, -18.11, 6.17, 63.2, -17.08, 6.17, 63.83, -18.8, 6.59, 63.74, -16.05))
	b("*Horn2", "*Horn", 7.01, 63.98, -15.47, centers(7.01, 63.98, -15.02, 7.01, 64.56, -16.53, 7.43, 63.93, -13.99, 7.86, 63.58, -12.96, 7.85, 64.1, -14.27, 8.28, 62.95, -11.94, 8.7, 62.02, -10.91, 8.7, 62.48, -12.01, 9.12, 60.84, -9.88, 9.54, 59.44, -8.84, 9.54, 59.84, -9.74, 9.96, 57.86, -7.82, 10.38, 56.1, -6.79, 10.38, 56.43, -7.48, 10.8, 54.23, -5.76, 10.9, 54, -5.4, 10.9, 52.7, -4.7))
	b("*HeadWing", "Head", 5.8, 47, -28, centers(6.5, 49.1, -25.2, 7.7, 51.8, -24.8, 8.9, 54.7, -24.3, 9.9, 57.3, -23.8, 6.9, 47.2, -22.3, 7.8, 48, -21, 8.5, 48.6, -19.9))
	b("Halo", "Head", 0, 67, -28, centers(0, 67.4, -32.65, 0, 67.4, -23.35, -4.65, 67.4, -28, 4.65, 67.4, -28))
	b("Scarf", "Neck", 0, 42, -16, centers(0, 42.5, -21.5, 5.9, 42.5, -17, -5.9, 42.5, -17, 0, 42.5, -12.5, 0, 43.65, -21.5))
	b("Scarf2", "Scarf", 0, 42, -12, centers(0, 42.4, -9, 0, 42.5, -3, 0, 43, 2.5, 0, 43.4, -3))
	b("Scarf3", "Scarf2", 0, 42.6, 5, centers(0, 43.2, 7.5, 0, 43.7, 12, 0, 44.2, 14.4))
	b("*Arm", "Body", 5.2, 26, -9, centers(5.3, 20.5, -9.2, 5.3, 23.5, -9.2))
	b("*Forearm", "*Arm", 5.2, 15, -9, centers(5.2, 9.7, -9.2, 5.2, 12.7, -9.2))
	b("*Hoof", "*Forearm", 5.2, 4.4, -9, centers(5.2, 1.6, -9.3, 5.2, 3.7, -9.3, 7.8, 3.9, -10.1, 2.3, 4, -9.1))
	b("*Thigh", "Body", 5.2, 27, 8, centers(5.2, 21, 8.3, 5.2, 23.5, 8.3))
	b("*Shin", "*Thigh", 5.2, 15, 9.6, centers(5.2, 9.7, 10.2, 5.2, 12.7, 10.2))
	b("*HindHoof", "*Shin", 5.2, 4.4, 10.2, centers(5.2, 1.6, 10.3, 5.2, 3.7, 10.3, 7.8, 3.9, 9.5, 2.3, 4, 11.3))
	b("Tail", "Body", 0, 33, 16, centers(0, 32.8, 17.9, 0, 34.6, 18.6))
end

do -- Médusastre (os écrits par art/creatures/celestial_creatures.py : modifier les deux ensemble)
	local b = skeleton("SkyJelly")
	b("Body", nil, 0, 38, 0)
	b("*Eye", "Body", 3.4, 35, -11, centers(3.25, 34.8, -11.1, 3.25, 34.8, -11.5, 2.85, 34.3, -11.75, 2.55, 34.85, -11.95, 2.1, 36.65, -11.4, 4.4, 37.25, -11.4))
	b("Clock", "Body", 0, 42, -10, centers(0, 42.2, -9.2, 0, 42.2, -9.2, 0, 42.2, -9.2, 0, 45.9, -10.5, 0, 38.9, -10.5, -3.7, 42.1, -10.5, 3.7, 42.1, -10.5, 0, 44.7, -10.7, 0, 39.9, -10.7, -2.7, 42.3, -10.7, 2.7, 42.3, -10.7))
	b("Hand", "Clock", 0, 42.2, -11, centers(0, 43.5, -11))
	b("Hand2", "Clock", 0, 42.2, -11, centers(0.9, 42.2, -11.1, 0, 42.2, -11.3))
	b("Crown", "Body", 0, 48, 0, centers(0, 48.7, 0, -3, 50.4, -3, -3, 51.9, -3, 3, 50.4, -3, 3, 51.9, -3, -3, 50.4, 3, -3, 51.9, 3, 3, 50.4, 3, 3, 51.9, 3, 0, 51.4, 0, 0, 54.2, 0, 0, 50.2, -4.1))
	b("*HeadWing", "Body", 9.8, 38.6, -4, centers(10.5, 40.7, -1.2, 11.7, 43.4, -0.8, 12.9, 46.3, -0.3, 13.9, 48.9, 0.2, 10.9, 38.8, 1.7, 11.8, 39.6, 3, 12.5, 40.2, 4.1))
	b("Halo", "Body", 0, 56, -4, centers(0, 56.4, -8.65, 0, 56.4, 0.65, -4.65, 56.4, -4, 4.65, 56.4, -4))
	b("Tent1", "Body", 7.76, 29, 3.21, centers(7.76, 26.3, 3.21, 7.75, 21.9, 3.91, 7.76, 17.6, 3.21, 7.76, 23.7, 3.21))
	b("Tent1b", "Tent1", 7.76, 15.4, 3.21, centers(7.78, 13.3, 2.51, 7.76, 9, 3.21, 7.78, 6, 2.51))
	b("Tent2", "Body", 3.21, 29, 7.76, centers(3.21, 26.3, 7.76, 2.71, 21.9, 8.24, 3.21, 17.6, 7.76, 3.21, 23.7, 7.76))
	b("Tent2b", "Tent2", 3.21, 15.4, 7.76, centers(3.72, 13.3, 7.28, 3.21, 9, 7.76, 3.72, 6, 7.28))
	b("Tent3", "Body", -3.21, 29, 7.76, centers(-3.21, 26.3, 7.76, -3.91, 21.9, 7.75, -3.21, 17.6, 7.76, -3.21, 23.7, 7.76))
	b("Tent3b", "Tent3", -3.21, 15.4, 7.76, centers(-2.51, 13.3, 7.78, -3.21, 9, 7.76, -2.51, 6, 7.78))
	b("Tent4", "Body", -7.76, 29, 3.21, centers(-7.76, 26.3, 3.21, -8.24, 21.9, 2.71, -7.76, 17.6, 3.21, -7.76, 23.7, 3.21))
	b("Tent4b", "Tent4", -7.76, 15.4, 3.21, centers(-7.28, 13.3, 3.72, -7.76, 9, 3.21, -7.28, 6, 3.72))
	b("Tent5", "Body", -7.76, 29, -3.21, centers(-7.76, 26.3, -3.21, -7.75, 21.9, -3.91, -7.76, 17.6, -3.21, -7.76, 23.7, -3.21))
	b("Tent5b", "Tent5", -7.76, 15.4, -3.21, centers(-7.78, 13.3, -2.51, -7.76, 9, -3.21, -7.78, 6, -2.51))
	b("Tent6", "Body", -3.21, 29, -7.76, centers(-3.21, 26.3, -7.76, -2.71, 21.9, -8.24, -3.21, 17.6, -7.76, -3.21, 23.7, -7.76))
	b("Tent6b", "Tent6", -3.21, 15.4, -7.76, centers(-3.72, 13.3, -7.28, -3.21, 9, -7.76, -3.72, 6, -7.28))
	b("Tent7", "Body", 3.21, 29, -7.76, centers(3.21, 26.3, -7.76, 3.91, 21.9, -7.75, 3.21, 17.6, -7.76, 3.21, 23.7, -7.76))
	b("Tent7b", "Tent7", 3.21, 15.4, -7.76, centers(2.51, 13.3, -7.78, 3.21, 9, -7.76, 2.51, 6, -7.78))
	b("Tent8", "Body", 7.76, 29, -3.21, centers(7.76, 26.3, -3.21, 8.24, 21.9, -2.71, 7.76, 17.6, -3.21, 7.76, 23.7, -3.21))
	b("Tent8b", "Tent8", 7.76, 15.4, -3.21, centers(7.28, 13.3, -3.72, 7.76, 9, -3.21, 7.28, 6, -3.72))
	b("Ribbon", "Body", 0, 30, 0, centers(0, 24.5, 0, 0, 24.5, 0, 0, 24.3, 0))
	b("Ribbon2", "Ribbon", 0, 19, 0, centers(0, 14.5, 0, 0, 14.5, 0, 0, 9.2, 0, 0, 12.4, -3, 0, 15.4, -3, 0, 18.4, -3))
end

do -- Papillastre (os écrits par art/creatures/celestial_creatures.py : modifier les deux ensemble)
	local b = skeleton("SkyMoth")
	b("Body", nil, 0, 30, 0)
	b("Abdomen", "Body", 0, 29, 4, centers(0, 29, 5.2, 0, 29, 7.8, 0, 29, 10.4, 0, 29, 13))
	b("Abdomen2", "Abdomen", 0, 28.6, 14.4, centers(0, 28.6, 15.5, 0, 28.6, 17.9, 0, 28.6, 20.3, 0, 28.8, 22.2))
	b("Head", "Body", 0, 31, -4, centers(0, 31.5, -7.7, 0, 37.5, -7.6, 0, 38.9, -7.9, 0, 39, -11.5, 0, 40.2, -11.5, 0, 41.4, -11.5, 0, 41, -12, 0, 27.85, -11.6, 5.2, 28.75, -11.45, -5.2, 28.75, -11.45))
	b("*Eye", "Head", 3, 32, -11.4, centers(2.85, 32.2, -11.5, 2.85, 32.2, -11.9, 2.45, 31.7, -12.15, 2.15, 32.25, -12.35, 1.7, 34.05, -11.8, 4, 34.65, -11.8))
	b("*Antenna", "Head", 1.6, 39.4, -9, centers(1.8, 41.2, -9, 2.2, 44.1, -9.8))
	b("*Antenna2", "*Antenna", 2.6, 45.2, -11, centers(2.8, 46.4, -11, 4, 47.6, -11.8, 5, 46.8, -11.8, 4.2, 45.6, -11.8))
	b("*HeadWing", "Head", 6.5, 30.6, -9.4, centers(7.2, 32.7, -6.6, 8.4, 35.4, -6.2, 9.6, 38.3, -5.7, 10.6, 40.9, -5.2, 7.6, 30.8, -3.7, 8.5, 31.6, -2.4, 9.2, 32.2, -1.3))
	b("Halo", "Head", 0, 51, -9.4, centers(0, 51.4, -14.05, 0, 51.4, -4.75, -4.65, 51.4, -9.4, 4.65, 51.4, -9.4))
	b("*Leg1", "Body", 3, 26, -2.6, centers(3.4, 24.7, -2.6, 4, 21.9, -2.6))
	b("*Leg2", "Body", 3, 26, 0, centers(3.4, 24.7, 0, 4, 21.6, 0))
	b("*Leg3", "Body", 3, 26, 2.6, centers(3.4, 24.7, 2.6, 4, 21.9, 2.6))
	b("*Wing", "Body", 3, 30, 0, centers(9, 28.5, 0, 4.5, 28.5, 0, 7.5, 28.5, 0, 10.5, 28.5, 0, 13.5, 28.5, 0, 10, 31.5, 0, 4.5, 31.5, 0, 7.5, 31.5, 0, 10.5, 31.5, 0, 13.5, 31.5, 0, 16.5, 31.5, 0, 10, 34.5, 0, 4.5, 34.5, 0, 7.5, 34.5, 0, 10.5, 34.5, 0, 13.5, 34.5, 0, 16.5, 34.5, 0, 10, 37.5, 0, 4.5, 37.5, 0, 7.5, 37.5, 0, 10.5, 37.5, 0, 13.5, 37.5, 0, 16.5, 37.5, 0, 10, 40.5, 0, 4.5, 40.5, 0, 7.5, 40.5, 0, 10.5, 40.5, 0, 13.5, 40.5, 0, 16.5, 40.5, 0, 10.5, 43.5, 0, 5.5, 43.5, 0, 8.5, 43.5, 0, 11.5, 43.5, 0, 14.5, 43.5, 0, 11, 46.5, 0, 6.5, 46.5, 0, 9.5, 46.5, 0, 12.5, 46.5, 0, 15.5, 46.5, 0, 12, 49.5, 0, 8.5, 49.5, 0, 11.5, 49.5, 0, 14.5, 49.5, 0, 13.5, 52.5, 0, 11.5, 52.5, 0, 14.5, 52.5, 0, 15.5, 55.5, 0, 15.5, 55.5, 0))
	b("*WingTip", "*Wing", 17, 42, 0, centers(17.5, 31.5, 0, 20.5, 34.5, 0, 19.5, 34.5, 0, 22.5, 34.5, 0, 22.5, 34.5, -0.8, 22, 37.5, 0, 19.5, 37.5, 0, 22.5, 37.5, 0, 25.5, 37.5, 0, 25.5, 37.5, -0.8, 23.5, 40.5, 0, 19.5, 40.5, 0, 22.5, 40.5, 0, 25.5, 40.5, 0, 28.5, 40.5, 0, 28.5, 40.5, -0.8, 24, 43.5, 0, 17.5, 43.5, 0, 20.5, 43.5, 0, 23.5, 43.5, 0, 26.5, 43.5, 0, 29.5, 43.5, 0, 24.5, 46.5, 0, 18.5, 46.5, 0, 21.5, 46.5, 0, 24.5, 46.5, 0, 27.5, 46.5, 0, 30.5, 46.5, 0, 30.5, 46.5, -0.8, 25.5, 49.5, 0, 17.5, 49.5, 0, 20.5, 49.5, 0, 23.5, 49.5, 0, 26.5, 49.5, 0, 29.5, 49.5, 0, 32.5, 49.5, 0, 24, 52.5, 0, 17.5, 52.5, 0, 20.5, 52.5, 0, 23.5, 52.5, 0, 26.5, 52.5, 0, 29.5, 52.5, 0, 29.5, 52.5, -0.8, 21.5, 55.5, 0, 18.5, 55.5, 0, 18.5, 55.5, -0.8, 21.5, 55.5, 0, 24.5, 55.5, 0, 24.5, 55.5, -0.8))
	b("*HindWing", "Body", 3, 25, 0, centers(7.5, 22.5, 0, 4.5, 22.5, 0, 7.5, 22.5, 0, 10.5, 22.5, 0, 7.5, 19.5, 0, 4.5, 19.5, 0, 7.5, 19.5, 0, 10.5, 19.5, 0, 7.5, 16.5, 0, 4.5, 16.5, 0, 7.5, 16.5, 0, 10.5, 16.5, 0, 7.5, 13.5, 0, 4.5, 13.5, 0, 7.5, 13.5, 0, 10.5, 13.5, 0, 8, 10.5, 0, 5.5, 10.5, 0, 8.5, 10.5, 0, 11.5, 10.5, 0, 8.5, 7.5, 0, 6.5, 7.5, 0, 9.5, 7.5, 0, 9.5, 7.5, -0.8))
	b("*HindTip", "*HindWing", 12, 12, 0, centers(16.5, 22.5, 0, 13.5, 22.5, 0, 16.5, 22.5, 0, 19.5, 22.5, 0, 16.5, 19.5, 0, 13.5, 19.5, 0, 16.5, 19.5, 0, 19.5, 19.5, 0, 19.5, 19.5, -0.8, 16.5, 16.5, 0, 13.5, 16.5, 0, 16.5, 16.5, 0, 19.5, 16.5, 0, 15, 13.5, 0, 13.5, 13.5, 0, 16.5, 13.5, 0, 14, 10.5, 0, 14.5, 10.5, 0, 13, 7.5, 0, 12.5, 7.5, 0, 12.3, 6.5, 0, 13.3, 3.5, 0, 14.3, 0.5, 0, 15.3, -2.5, 0, 15.3, -5.3, 0, 15.3, -7, 0))
	b("Ruins", "Body", 0, 4, 0, centers(17.5, 2.5, 7.4, 17.5, 5.5, 7.4, 17.5, -0.5, 7.4, 17.5, 6.4, 7.4, 17.5, 7.2, 7.4, -7.4, 3.2, 17.5, -7.4, 4.7, 17.5, -7.4, 1.6, 17.5, -17.5, 2.5, -7.4, -17.5, 5.5, -7.4, -17.5, -0.5, -7.4, -17.5, 6.4, -7.4, -17.5, 7.2, -7.4, 7.4, 3.2, -17.5, 7.4, 4.7, -17.5, 7.4, 1.6, -17.5))
end

do -- Paresseastre (os écrits par art/creatures/celestial_creatures.py : modifier les deux ensemble)
	local b = skeleton("SkySloth")
	b("Body", nil, 0, 40, 0)
	b("Sun", "Body", 0, 30, 7.6, centers(0, 9, 8.9, 0, 11, 8.9, 0, 13, 8.9, 0, 15, 8.9, 0, 17, 8.9, 0, 19, 8.9, 0, 21, 8.9, 0, 23, 8.9, 0, 25, 8.9, 0.01, 27, 8.9, 0, 29, 8.9, 0, 31, 8.9, 0.01, 33, 8.9, 0, 35, 8.9, 0, 37, 8.9, 0, 39, 8.9, 0, 41, 8.9, 0, 43, 8.9, 0, 45, 8.9, 0, 47, 8.9, 0, 49, 8.9, 0, 51, 8.9, 0, 11, 8.3, 0, 13, 8.3, 0, 15, 8.3, 0, 17, 8.3, 0, 19, 8.3, 0, 21, 8.3, 0, 23, 8.3, 0, 25, 8.3, 0, 27, 8.3, 0.01, 29, 8.3, 0.01, 31, 8.3, 0, 33, 8.3, 0, 35, 8.3, 0, 37, 8.3, 0, 39, 8.3, 0, 41, 8.3, 0, 43, 8.3, 0, 45, 8.3, 0, 47, 8.3, 0, 49, 8.3))
	b("SunCore", "Sun", 0, 30, 7.6, centers(0, 14.6, 7.9, -0.01, 16.6, 7.9, 0, 18.6, 7.9, 0, 20.6, 7.9, -0.01, 22.6, 7.9, -0.01, 24.6, 7.9, 0.01, 26.6, 7.9, 0, 28.6, 7.9, 0, 30.6, 7.9, 0, 32.6, 7.9, 0, 34.6, 7.9, 0.01, 36.6, 7.9, 0, 38.6, 7.9, 0.01, 40.6, 7.9, 0, 42.6, 7.9, 0, 44.6, 7.9, 0, 17.6, 7.5, 0, 19.6, 7.5, 0, 21.6, 7.5, 0.01, 23.6, 7.5, -0.01, 25.6, 7.5, 0.01, 27.6, 7.5, 0, 29.6, 7.5, 0, 31.6, 7.5, -0.01, 33.6, 7.5, 0.01, 35.6, 7.5, 0, 37.6, 7.5, 0, 39.6, 7.5, 0, 41.6, 7.5, 0, 21, 7.2, 0, 23, 7.2, 0, 25, 7.2, 0, 27, 7.2, 0, 29, 7.2, 0, 31, 7.2, 0, 33, 7.2, 0, 35, 7.2, 0, 37, 7.2, 0, 39, 7.2, 0, 24.5, 6.9, 0, 25.5, 6.9, 0, 26.5, 6.9, 0, 27.5, 6.9, 0, 28.5, 6.9, 0, 29.5, 6.9, 0, 30.5, 6.9, 0, 31.5, 6.9, 0, 32.5, 6.9, 0, 33.5, 6.9, 0, 34.5, 6.9, 0, 35.5, 6.9, 16.81, 36.96, 7.5, 6.96, 46.81, 7.5, -6.96, 46.81, 7.5, -16.81, 36.96, 7.5, -16.81, 23.04, 7.5, -6.96, 13.19, 7.5, 6.96, 13.19, 7.5, 16.81, 23.04, 7.5))
	b("SunRays", "Sun", 0, 30, 7.6, centers(23.6, 30, 8.9, 26.6, 30, 8.9, 20.44, 41.8, 8.9, 23.04, 43.3, 8.9, 11.8, 50.44, 8.9, 13.3, 53.04, 8.9, 0, 53.6, 8.9, 0, 56.6, 8.9, -11.8, 50.44, 8.9, -13.3, 53.04, 8.9, -20.44, 41.8, 8.9, -23.04, 43.3, 8.9, -23.6, 30, 8.9, -26.6, 30, 8.9, -20.44, 18.2, 8.9, -23.04, 16.7, 8.9, -11.8, 9.56, 8.9, -13.3, 6.96, 8.9, 0, 6.4, 8.9, 0, 3.4, 8.9, 11.8, 9.56, 8.9, 13.3, 6.96, 8.9, 20.44, 18.2, 8.9, 23.04, 16.7, 8.9))
	b("Sloth", "Body", 0, 48, -1, centers(0, 25, 0.5, 0, 24.5, -5.1, 0, 26, 0.5, 0, 34, 1, 0, 30, 4, 0, 27, 6.2, -3.3, 35.7, -0.3, -3.3, 36.5, -0.3, 2.7, 35.7, 1.7, 2.7, 36.5, 1.7, -6.1, 31.7, 4.7, -6.1, 32.5, 4.7, 6.3, 29.7, 5.1, 6.3, 30.5, 5.1, 0.7, 27.7, 7.3, 0.7, 28.5, 7.3, 4.3, 36.1, 2.3, -4.3, 36.1, 2.3, 0, 36.8, 3.1, 0, 39, 3.1))
	b("Tail", "Sloth", 0, 18, 6, centers(0, 17.8, 6.8, 0, 17.8, 8.1))
	b("Head", "Sloth", 0, 26, -6, centers(0, 26.8, -7.8, 0, 26.2, -12, -4.4, 25.7, -12.3, 2.8, 25.7, -12.3, 0, 25.2, -12.4, 0, 22.65, -12.4, 5.6, 23.15, -12.25, -5.6, 23.15, -12.25, 0, 33.6, -12.1, 0, 20.8, -12.1, 7.4, 27, -12.1, -7.4, 27, -12.1, 0, 35.4, -12, 0, 37, -11.9, 0, 38.4, -11.8, 0, 34.2, -13.1, 0, 34.2, -13.6, 8.4, 26, -11.4, -8.4, 26, -11.4, 8.4, 22.7, -11.4, -8.4, 22.7, -11.4, 8.4, 20.8, -11.4, -8.4, 20.8, -11.4))
	b("*Eye", "Head", 3, 26, -12, centers(3.05, 26.6, -12.1, 3.05, 26.6, -12.5, 2.65, 26.1, -12.75, 2.35, 26.65, -12.95, 1.9, 28.45, -12.4, 4.2, 29.05, -12.4))
	b("*HeadWing", "Head", 8, 25, -10, centers(8.7, 27.1, -7.2, 9.9, 29.8, -6.8, 11.1, 32.7, -6.3, 12.1, 35.3, -5.8, 9.1, 25.2, -4.3, 10, 26, -3, 10.7, 26.6, -1.9))
	b("Halo", "Head", 0, 41, -10, centers(0, 41.4, -14.65, 0, 41.4, -5.35, -4.65, 41.4, -10, 4.65, 41.4, -10))
	b("*Arm", "Sloth", 7, 31, -1, centers(8.9, 32, -1, 10.7, 42.3, -1.1, 10.7, 42, -3.5, 10.8, 50.6, -3.1, 10.8, 52.8, -0.2, 8.85, 46.9, -3.75, 8.85, 44.6, -4.25, 10.55, 46.6, -3.75, 10.55, 44.3, -4.25, 12.25, 46.3, -3.75, 12.25, 44, -4.25))
	b("*Leg", "Sloth", 4.6, 17, -1, centers(4.9, 12.6, -0.9, 4.9, 6.4, -1.1, 3.25, 4.3, -4.15, 4.85, 4.3, -4.15, 6.45, 4.3, -4.15))
	b("Vine1", "Body", -19, 47.4, 0, centers(-19, 43.4, 0, -19.3, 42.2, -0.3))
	b("Vine1b", "Vine1", -19, 39.4, 0, centers(-19, 35.4, 0, -17.8, 36.1, -0.2, -19, 30.7, 0, -19, 29.4, 0))
	b("Vine2", "Body", -14, 47.4, 0, centers(-14, 44.65, 0, -14.3, 44.7, -0.3))
	b("Vine2b", "Vine2", -14, 41.9, 0, centers(-14, 39.15, 0, -12.8, 39.85, -0.2, -14, 35.7, 0, -14, 34.4, 0))
	b("Vine3", "Body", 14, 47.4, 0, centers(14, 44.4, 0, 13.7, 44.2, -0.3))
	b("Vine3b", "Vine3", 14, 41.4, 0, centers(14, 38.4, 0, 15.2, 39.1, -0.2, 14, 34.7, 0, 14, 33.4, 0))
	b("Vine4", "Body", 19, 47.4, 0, centers(19, 43.15, 0, 18.7, 41.7, -0.3))
	b("Vine4b", "Vine4", 19, 38.9, 0, centers(19, 34.65, 0, 20.2, 35.35, -0.2, 19, 29.7, 0, 19, 28.4, 0))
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
