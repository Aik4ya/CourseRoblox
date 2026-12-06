--!strict
-- GÉNÉRÉ par art/blender/voxel_to_luau.py depuis art/blender/sky_props.py : ne pas modifier à la main.
-- Unité : la brique. x et z centrés sur le modèle, y depuis le sol. Avant du modèle = -Z.
-- Boxes : 7 nombres par bloc (x0, y0, z0, sx, sy, sz, indice de palette).
return {
	Name = "SkyCloudB",
	Size = Vector3.new(33, 12, 15),
	Palette = {
		Color3.fromRGB(207, 223, 242),
		Color3.fromRGB(233, 241, 251),
		Color3.fromRGB(251, 253, 255),
	},
	Glow = {} :: { number }, -- indices de palette en Neon
	Boxes = {
		-15, 0, -6, 30, 4, 1, 2,
		-15, 0, -5, 1, 4, 11, 2,
		-14, 0, -5, 28, 3, 10, 1,
		14, 0, -5, 1, 4, 11, 2,
		-14, 0, 5, 28, 4, 1, 2,
		-9, 3, -7, 21, 5, 14, 2,
		-14, 3, -5, 28, 1, 10, 3,
		-9, 8, -7, 21, 1, 1, 2,
		-9, 8, -6, 1, 1, 13, 2,
		-8, 8, -6, 19, 1, 12, 3,
		11, 8, -6, 1, 1, 13, 2,
		-8, 8, 6, 19, 1, 1, 2,
		-5, 9, -5, 11, 2, 10, 2,
		-5, 11, -5, 11, 1, 1, 2,
		-5, 11, -4, 1, 1, 9, 2,
		-4, 11, -4, 9, 1, 8, 3,
		5, 11, -4, 1, 1, 9, 2,
		-4, 11, 4, 9, 1, 1, 2,
	},
}
