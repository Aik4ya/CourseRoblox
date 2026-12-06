--!strict
-- GÉNÉRÉ par art/blender/voxel_to_luau.py depuis art/blender/nature_props.py : ne pas modifier à la main.
-- Unité : la brique. x et z centrés sur le modèle, y depuis le sol. Avant du modèle = -Z.
-- Boxes : 7 nombres par bloc (x0, y0, z0, sx, sy, sz, indice de palette).
return {
	Name = "Bush",
	Size = Vector3.new(12, 6, 12),
	Palette = {
		Color3.fromRGB(232, 66, 58),
		Color3.fromRGB(255, 0, 255),
	},
	Glow = {} :: { number }, -- indices de palette en Neon
	Boxes = {
		-4, 0, -4, 3, 1, 4, 2,
		-5, 0, -3, 1, 1, 2, 2,
		-1, 0, -3, 3, 1, 6, 2,
		2, 0, -2, 1, 1, 6, 2,
		3, 0, -1, 1, 1, 5, 2,
		-3, 0, 0, 2, 1, 2, 2,
		4, 0, 0, 1, 1, 3, 2,
		-2, 0, 2, 1, 1, 1, 2,
		-3, 1, -4, 1, 1, 1, 2,
		-4, 1, -3, 1, 1, 2, 2,
		-3, 1, -3, 1, 1, 1, 1,
		-2, 1, -3, 3, 1, 5, 2,
		-3, 1, -2, 5, 1, 3, 2,
		2, 1, -1, 1, 1, 1, 1,
		2, 1, 0, 2, 1, 3, 2,
		1, 1, 1, 4, 1, 1, 2,
		-1, 1, 2, 2, 1, 1, 2,
		-1, 2, -3, 1, 1, 1, 1,
		-2, 2, -2, 4, 1, 4, 2,
		2, 2, 1, 2, 1, 1, 2,
		-1, 3, -1, 2, 1, 2, 2,
		1, 3, 1, 1, 1, 1, 1,
	},
}
