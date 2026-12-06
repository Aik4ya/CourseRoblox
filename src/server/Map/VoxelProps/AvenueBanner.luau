--!strict
-- GÉNÉRÉ par art/blender/voxel_to_luau.py depuis art/blender/avenue_props.py : ne pas modifier à la main.
-- Unité : la brique. x et z centrés sur le modèle, y depuis le sol. Avant du modèle = -Z.
-- Boxes : 7 nombres par bloc (x0, y0, z0, sx, sy, sz, indice de palette).
return {
	Name = "AvenueBanner",
	Size = Vector3.new(6, 21, 12),
	Palette = {
		Color3.fromRGB(122, 74, 40),
		Color3.fromRGB(184, 163, 124),
		Color3.fromRGB(201, 143, 23),
		Color3.fromRGB(220, 203, 164),
		Color3.fromRGB(245, 191, 46),
		Color3.fromRGB(255, 0, 255),
		Color3.fromRGB(255, 217, 102),
	},
	Glow = {} :: { number }, -- indices de palette en Neon
	Boxes = {
		-2, 0, -2, 4, 1, 4, 4,
		-1, 1, -1, 2, 1, 2, 2,
		-1, 2, -1, 2, 5, 2, 1,
		-1, 7, -4, 1, 1, 3, 5,
		0, 7, -1, 1, 10, 2, 1,
		-1, 7, 1, 1, 1, 3, 5,
		-1, 8, -4, 1, 8, 3, 6,
		-1, 8, 1, 1, 8, 3, 6,
		-1, 9, -1, 1, 7, 2, 6,
		-2, 10, -2, 1, 1, 1, 7,
		-2, 10, 1, 1, 1, 1, 7,
		-2, 11, -1, 2, 3, 2, 7,
		-2, 12, -2, 1, 1, 1, 7,
		-2, 12, 1, 1, 1, 1, 7,
		-1, 16, -4, 1, 1, 8, 5,
		-1, 17, -5, 2, 1, 10, 3,
		-1, 18, -1, 2, 1, 2, 1,
		-1, 19, -1, 2, 1, 2, 5,
		-1, 20, -1, 2, 1, 2, 7,
	},
}
