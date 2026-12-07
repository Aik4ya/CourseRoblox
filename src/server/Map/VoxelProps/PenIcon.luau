--!strict
-- Icône du panneau Enclos (IMP-062) : une créature dans un petit enclos. Écrite à la main (pas de script Blender).
-- Unité : la brique. x et z centrés sur le modèle, y depuis le sol. Avant du modèle = -Z.
-- Boxes : 7 nombres par bloc (x0, y0, z0, sx, sy, sz, indice de palette).
return {
	Name = "PenIcon",
	Size = Vector3.new(12, 9, 12),
	Palette = {
		Color3.fromRGB(125, 212, 55),
		Color3.fromRGB(184, 122, 66),
		Color3.fromRGB(245, 191, 46),
		Color3.fromRGB(210, 154, 92),
		Color3.fromRGB(255, 140, 190),
		Color3.fromRGB(51, 64, 79),
	},
	Glow = {} :: { number }, -- indices de palette en Neon
	Boxes = {
		-6, 0, -6, 12, 1, 12, 1,
		-6, 1, -6, 2, 4, 2, 2,
		4, 1, -6, 2, 4, 2, 2,
		-6, 1, 4, 2, 4, 2, 2,
		4, 1, 4, 2, 4, 2, 2,
		-6, 5, -6, 2, 1, 2, 3,
		4, 5, -6, 2, 1, 2, 3,
		-6, 5, 4, 2, 1, 2, 3,
		4, 5, 4, 2, 1, 2, 3,
		-4, 2, -5.5, 8, 1, 1, 4,
		-4, 2, 4.5, 8, 1, 1, 4,
		-5.5, 2, -4, 1, 1, 8, 4,
		4.5, 2, -4, 1, 1, 8, 4,
		-2.5, 1, -2.5, 5, 5, 5, 5,
		-2.5, 6, -1, 1, 2, 1, 5,
		1.5, 6, -1, 1, 2, 1, 5,
		-1.5, 4, -2.7, 1, 1, 0.4, 6,
		0.5, 4, -2.7, 1, 1, 0.4, 6,
	},
}
