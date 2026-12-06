--!strict
-- GÉNÉRÉ par art/blender/voxel_to_luau.py depuis art/blender/sky_props.py : ne pas modifier à la main.
-- Unité : la brique. x et z centrés sur le modèle, y depuis le sol. Avant du modèle = -Z.
-- Boxes : 7 nombres par bloc (x0, y0, z0, sx, sy, sz, indice de palette).
return {
	Name = "SkyLeafBird",
	Size = Vector3.new(30, 9, 18),
	Palette = {
		Color3.fromRGB(30, 30, 40),
		Color3.fromRGB(78, 165, 36),
		Color3.fromRGB(100, 200, 45),
		Color3.fromRGB(142, 224, 74),
		Color3.fromRGB(255, 154, 60),
		Color3.fromRGB(255, 194, 122),
		Color3.fromRGB(255, 210, 63),
		Color3.fromRGB(255, 255, 255),
	},
	Glow = {} :: { number }, -- indices de palette en Neon
	Boxes = {
		-3, 0, -4, 1, 4, 8, 5,
		-2, 0, -4, 4, 2, 7, 6,
		2, 0, -4, 1, 4, 8, 5,
		-2, 0, 3, 4, 6, 1, 5,
		-1, 2, -6, 2, 2, 9, 7,
		-2, 2, -4, 4, 3, 7, 5,
		-7, 3, -3, 14, 1, 6, 3,
		-11, 3, -2, 4, 1, 5, 3,
		7, 3, -2, 4, 1, 5, 3,
		-14, 3, -1, 3, 1, 3, 3,
		11, 3, -1, 3, 1, 3, 3,
		-7, 3, 3, 4, 1, 1, 3,
		3, 3, 3, 4, 1, 1, 3,
		-2, 3, 4, 4, 1, 4, 2,
		-2, 4, -5, 1, 1, 8, 1,
		1, 4, -5, 1, 1, 8, 1,
		-3, 4, -4, 2, 2, 1, 8,
		2, 4, -4, 1, 2, 1, 8,
		-3, 4, -3, 6, 2, 6, 5,
		-14, 4, 0, 28, 1, 1, 2,
		-3, 4, 3, 1, 2, 1, 5,
		2, 4, 3, 1, 2, 1, 5,
		-1, 5, -4, 2, 1, 1, 5,
		1, 5, -4, 1, 1, 1, 8,
		-1, 6, -1, 2, 2, 2, 4,
	},
}
