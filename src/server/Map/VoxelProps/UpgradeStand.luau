--!strict
-- GÉNÉRÉ par art/blender/voxel_to_luau.py depuis art/blender/plot_props.py : ne pas modifier à la main.
-- Unité : la brique. x et z centrés sur le modèle, y depuis le sol. Avant du modèle = -Z.
-- Boxes : 7 nombres par bloc (x0, y0, z0, sx, sy, sz, indice de palette).
return {
	Name = "UpgradeStand",
	Size = Vector3.new(24, 18, 6),
	Palette = {
		Color3.fromRGB(122, 74, 40),
		Color3.fromRGB(184, 122, 66),
		Color3.fromRGB(220, 203, 164),
		Color3.fromRGB(245, 191, 46),
		Color3.fromRGB(255, 0, 255),
	},
	Glow = {} :: { number }, -- indices de palette en Neon
	Boxes = {
		-10, 0, -2, 4, 1, 4, 3,
		6, 0, -2, 4, 1, 4, 3,
		-9, 1, -1, 18, 1, 2, 1,
		-9, 2, -1, 2, 11, 2, 2,
		7, 2, -1, 2, 11, 2, 2,
		-9, 13, -1, 18, 1, 2, 1,
		-10, 14, -2, 20, 1, 4, 5,
		-8, 15, -2, 16, 1, 4, 5,
		-5, 16, -1, 10, 1, 2, 4,
	},
}
