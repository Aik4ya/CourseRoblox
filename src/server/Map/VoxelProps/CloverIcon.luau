--!strict
-- GÉNÉRÉ par art/blender/voxel_to_luau.py depuis art/blender/plot_props.py : ne pas modifier à la main.
-- Unité : la brique. x et z centrés sur le modèle, y depuis le sol. Avant du modèle = -Z.
-- Boxes : 7 nombres par bloc (x0, y0, z0, sx, sy, sz, indice de palette).
return {
	Name = "CloverIcon",
	Size = Vector3.new(12, 15, 6),
	Palette = {
		Color3.fromRGB(47, 154, 58),
		Color3.fromRGB(70, 200, 80),
		Color3.fromRGB(255, 230, 90),
	},
	Glow = {} :: { number }, -- indices de palette en Neon
	Boxes = {
		2, 0, -1, 1, 2, 1, 1,
		1, 1, -1, 1, 3, 1, 1,
		-1, 3, -1, 2, 4, 2, 2,
		-2, 4, -1, 1, 9, 2, 2,
		1, 4, -1, 1, 9, 2, 2,
		-1, 5, -2, 2, 1, 2, 1,
		-1, 7, -2, 2, 3, 3, 3,
		-5, 7, -1, 3, 3, 2, 2,
		2, 7, -1, 3, 3, 2, 2,
		-4, 8, -2, 2, 1, 2, 1,
		2, 8, -2, 2, 1, 2, 1,
		-4, 10, -1, 2, 1, 2, 2,
		-1, 10, -1, 2, 4, 2, 2,
		2, 10, -1, 2, 1, 2, 2,
		-1, 11, -2, 2, 1, 2, 1,
	},
}
