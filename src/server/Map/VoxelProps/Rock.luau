--!strict
-- GÉNÉRÉ par art/blender/voxel_to_luau.py depuis art/blender/nature_props.py : ne pas modifier à la main.
-- Unité : la brique. x et z centrés sur le modèle, y depuis le sol. Avant du modèle = -Z.
-- Boxes : 7 nombres par bloc (x0, y0, z0, sx, sy, sz, indice de palette).
return {
	Name = "Rock",
	Size = Vector3.new(12, 6, 12),
	Palette = {
		Color3.fromRGB(92, 174, 60),
		Color3.fromRGB(118, 122, 134),
		Color3.fromRGB(150, 154, 166),
		Color3.fromRGB(185, 188, 198),
	},
	Glow = {} :: { number }, -- indices de palette en Neon
	Boxes = {
		-4, 0, -3, 7, 2, 6, 2,
		3, 0, 1, 2, 2, 2, 3,
		-3, 2, -3, 3, 1, 5, 3,
		0, 2, -3, 2, 1, 1, 1,
		2, 2, -3, 1, 1, 5, 3,
		1, 2, -2, 1, 1, 4, 3,
		0, 2, 1, 1, 2, 1, 3,
		3, 2, 1, 2, 1, 2, 4,
		-3, 3, -2, 4, 1, 3, 3,
		-3, 3, 1, 2, 1, 1, 1,
		-1, 3, 1, 1, 1, 1, 3,
		-2, 4, -1, 3, 1, 2, 4,
	},
}
