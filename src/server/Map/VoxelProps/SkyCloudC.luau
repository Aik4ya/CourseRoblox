--!strict
-- GÉNÉRÉ par art/blender/voxel_to_luau.py depuis art/blender/sky_props.py : ne pas modifier à la main.
-- Unité : la brique. x et z centrés sur le modèle, y depuis le sol. Avant du modèle = -Z.
-- Boxes : 7 nombres par bloc (x0, y0, z0, sx, sy, sz, indice de palette).
return {
	Name = "SkyCloudC",
	Size = Vector3.new(51, 9, 15),
	Palette = {
		Color3.fromRGB(207, 223, 242),
		Color3.fromRGB(233, 241, 251),
		Color3.fromRGB(251, 253, 255),
	},
	Glow = {} :: { number }, -- indices de palette en Neon
	Boxes = {
		-24, 0, -6, 48, 3, 1, 2,
		-24, 0, -5, 1, 3, 11, 2,
		-23, 0, -5, 46, 2, 10, 1,
		23, 0, -5, 1, 3, 11, 2,
		-23, 0, 5, 46, 3, 1, 2,
		-18, 2, -7, 22, 3, 14, 2,
		-23, 2, -5, 46, 1, 10, 3,
		6, 3, -5, 12, 3, 10, 2,
		-18, 5, -7, 22, 1, 1, 2,
		-18, 5, -6, 1, 1, 13, 2,
		-17, 5, -6, 20, 1, 12, 3,
		3, 5, -6, 1, 1, 13, 2,
		-17, 5, 6, 20, 1, 1, 2,
		6, 6, -5, 12, 1, 1, 2,
		-12, 6, -4, 11, 2, 8, 2,
		6, 6, -4, 1, 1, 9, 2,
		7, 6, -4, 10, 1, 8, 3,
		17, 6, -4, 1, 1, 9, 2,
		7, 6, 4, 10, 1, 1, 2,
		9, 7, -3, 6, 1, 6, 2,
		-12, 8, -4, 11, 1, 1, 2,
		-12, 8, -3, 1, 1, 7, 2,
		-11, 8, -3, 9, 1, 6, 3,
		-2, 8, -3, 1, 1, 7, 2,
		9, 8, -3, 6, 1, 1, 2,
		9, 8, -2, 1, 1, 5, 2,
		10, 8, -2, 4, 1, 4, 3,
		14, 8, -2, 1, 1, 5, 2,
		10, 8, 2, 4, 1, 1, 2,
		-11, 8, 3, 9, 1, 1, 2,
	},
}
