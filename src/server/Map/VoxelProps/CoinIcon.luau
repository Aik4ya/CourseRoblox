--!strict
-- GÉNÉRÉ par art/blender/voxel_to_luau.py depuis art/blender/shop_props.py : ne pas modifier à la main.
-- Unité : la brique. x et z centrés sur le modèle, y depuis le sol. Avant du modèle = -Z.
-- Boxes : 7 nombres par bloc (x0, y0, z0, sx, sy, sz, indice de palette).
return {
	Name = "CoinIcon",
	Size = Vector3.new(12, 12, 6),
	Palette = {
		Color3.fromRGB(201, 143, 23),
		Color3.fromRGB(245, 191, 46),
		Color3.fromRGB(255, 217, 102),
	},
	Glow = {} :: { number }, -- indices de palette en Neon
	Boxes = {
		-1, 0, -1, 2, 2, 2, 1,
		-3, 1, -1, 2, 1, 2, 1,
		1, 1, -1, 2, 1, 2, 1,
		-4, 2, -1, 2, 1, 2, 1,
		-2, 2, -1, 4, 8, 2, 2,
		2, 2, -1, 2, 1, 2, 1,
		-1, 3, -2, 2, 6, 4, 3,
		-5, 3, -1, 2, 1, 2, 1,
		-3, 3, -1, 1, 6, 2, 2,
		2, 3, -1, 1, 6, 2, 2,
		3, 3, -1, 2, 1, 2, 1,
		-5, 4, -1, 1, 5, 2, 1,
		-4, 4, -1, 1, 4, 2, 2,
		3, 4, -1, 1, 4, 2, 2,
		4, 4, -1, 1, 5, 2, 1,
		-3, 5, -2, 2, 2, 4, 3,
		1, 5, -2, 2, 2, 4, 3,
		-6, 5, -1, 1, 2, 2, 1,
		5, 5, -1, 1, 2, 2, 1,
		-4, 8, -1, 1, 2, 2, 1,
		3, 8, -1, 1, 2, 2, 1,
		-3, 9, -1, 1, 2, 2, 1,
		2, 9, -1, 1, 2, 2, 1,
		-2, 10, -1, 4, 1, 2, 1,
		-1, 11, -1, 2, 1, 2, 1,
	},
}
