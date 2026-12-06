--!strict
-- GÉNÉRÉ par art/blender/voxel_to_luau.py depuis art/blender/spawn_props.py : ne pas modifier à la main.
-- Unité : la brique. x et z centrés sur le modèle, y depuis le sol. Avant du modèle = -Z.
-- Boxes : 7 nombres par bloc (x0, y0, z0, sx, sy, sz, indice de palette).
return {
	Name = "Bench",
	Size = Vector3.new(15, 9, 9),
	Palette = {
		Color3.fromRGB(122, 74, 40),
		Color3.fromRGB(184, 122, 66),
		Color3.fromRGB(184, 163, 124),
		Color3.fromRGB(210, 154, 92),
		Color3.fromRGB(220, 203, 164),
	},
	Glow = {} :: { number }, -- indices de palette en Neon
	Boxes = {
		-5, 0, -3, 2, 1, 6, 3,
		4, 0, -3, 2, 1, 6, 3,
		-5, 1, -2, 2, 2, 4, 5,
		4, 1, -2, 2, 2, 4, 5,
		-7, 3, -2, 14, 1, 1, 4,
		-7, 3, -1, 14, 1, 1, 2,
		-7, 3, 0, 14, 1, 1, 4,
		-7, 3, 1, 14, 1, 1, 2,
		-6, 3, 2, 1, 2, 1, 1,
		5, 3, 2, 1, 2, 1, 1,
		-7, 4, 2, 1, 1, 1, 1,
		-5, 4, 2, 10, 1, 1, 1,
		6, 4, 2, 1, 1, 1, 1,
		-7, 5, 2, 14, 1, 1, 4,
		-7, 6, 2, 14, 1, 1, 1,
		-7, 7, 2, 14, 1, 1, 2,
	},
}
