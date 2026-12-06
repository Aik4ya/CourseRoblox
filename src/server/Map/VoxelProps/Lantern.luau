--!strict
-- GÉNÉRÉ par art/blender/voxel_to_luau.py depuis art/blender/spawn_props.py : ne pas modifier à la main.
-- Unité : la brique. x et z centrés sur le modèle, y depuis le sol. Avant du modèle = -Z.
-- Boxes : 7 nombres par bloc (x0, y0, z0, sx, sy, sz, indice de palette).
return {
	Name = "Lantern",
	Size = Vector3.new(6, 24, 6),
	Palette = {
		Color3.fromRGB(51, 64, 79),
		Color3.fromRGB(75, 93, 115),
		Color3.fromRGB(184, 163, 124),
		Color3.fromRGB(220, 203, 164),
		Color3.fromRGB(245, 191, 46),
		Color3.fromRGB(255, 207, 106),
	},
	Glow = { 6 }, -- indices de palette en Neon
	Boxes = {
		-3, 0, -3, 6, 1, 6, 3,
		-2, 1, -2, 4, 1, 4, 4,
		-1, 2, -1, 2, 12, 2, 2,
		-2, 5, -2, 4, 1, 4, 5,
		-2, 10, -2, 4, 1, 4, 5,
		-3, 13, -3, 6, 1, 6, 1,
		-3, 14, -3, 1, 6, 1, 1,
		2, 14, -3, 1, 6, 1, 1,
		-2, 14, -2, 4, 5, 4, 6,
		-3, 14, 2, 1, 6, 1, 1,
		2, 14, 2, 1, 6, 1, 1,
		-2, 19, -3, 4, 1, 6, 1,
		-3, 19, -2, 6, 1, 4, 1,
		-2, 20, -2, 4, 1, 4, 5,
		-1, 21, -1, 2, 1, 2, 5,
	},
}
