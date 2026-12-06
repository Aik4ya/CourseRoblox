--!strict
-- GÉNÉRÉ par art/blender/voxel_to_luau.py depuis art/blender/shop_props.py : ne pas modifier à la main.
-- Unité : la brique. x et z centrés sur le modèle, y depuis le sol. Avant du modèle = -Z.
-- Boxes : 7 nombres par bloc (x0, y0, z0, sx, sy, sz, indice de palette).
return {
	Name = "FlagIcon",
	Size = Vector3.new(12, 15, 6),
	Palette = {
		Color3.fromRGB(38, 38, 43),
		Color3.fromRGB(244, 244, 240),
		Color3.fromRGB(245, 191, 46),
	},
	Glow = {} :: { number }, -- indices de palette en Neon
	Boxes = {
		-5, 0, 0, 1, 14, 1, 2,
		4, 5, 0, 2, 2, 1, 1,
		-4, 6, 0, 2, 2, 1, 1,
		2, 6, 0, 2, 2, 1, 2,
		-2, 7, 0, 2, 2, 1, 2,
		0, 7, 0, 2, 2, 1, 1,
		4, 7, 0, 2, 2, 1, 2,
		-4, 8, 0, 2, 2, 1, 2,
		2, 8, 0, 2, 2, 1, 1,
		-2, 9, 0, 2, 2, 1, 1,
		0, 9, 0, 2, 2, 1, 2,
		4, 9, 0, 2, 2, 1, 1,
		-4, 10, 0, 2, 2, 1, 1,
		2, 10, 0, 2, 2, 1, 2,
		-2, 11, 0, 2, 2, 1, 2,
		0, 11, 0, 2, 2, 1, 1,
		-6, 13, -1, 3, 2, 3, 3,
	},
}
