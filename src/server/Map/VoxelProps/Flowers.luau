--!strict
-- GÉNÉRÉ par art/blender/voxel_to_luau.py depuis art/blender/nature_props.py : ne pas modifier à la main.
-- Unité : la brique. x et z centrés sur le modèle, y depuis le sol. Avant du modèle = -Z.
-- Boxes : 7 nombres par bloc (x0, y0, z0, sx, sy, sz, indice de palette).
return {
	Name = "Flowers",
	Size = Vector3.new(6, 6, 6),
	Palette = {
		Color3.fromRGB(60, 150, 42),
		Color3.fromRGB(255, 0, 255),
		Color3.fromRGB(255, 230, 90),
	},
	Glow = {} :: { number }, -- indices de palette en Neon
	Boxes = {
		0, 0, -3, 1, 1, 1, 1,
		-2, 0, -2, 1, 3, 1, 1,
		1, 0, -1, 1, 4, 1, 1,
		-1, 0, 0, 1, 1, 1, 1,
		-2, 0, 1, 1, 3, 1, 1,
		1, 0, 1, 1, 2, 1, 1,
		1, 1, 0, 1, 1, 3, 2,
		0, 1, 1, 3, 1, 1, 2,
		-2, 2, -3, 1, 1, 6, 2,
		-3, 2, -2, 3, 1, 1, 2,
		-3, 2, 1, 3, 1, 1, 2,
		1, 2, 1, 1, 1, 1, 3,
		-2, 3, -2, 1, 1, 1, 3,
		1, 3, -2, 1, 1, 3, 2,
		0, 3, -1, 3, 1, 1, 2,
		-2, 3, 1, 1, 1, 1, 3,
		1, 4, -1, 1, 1, 1, 3,
	},
}
