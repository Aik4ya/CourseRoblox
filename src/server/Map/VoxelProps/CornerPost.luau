--!strict
-- GÉNÉRÉ par art/blender/voxel_to_luau.py depuis art/blender/plot_props.py : ne pas modifier à la main.
-- Unité : la brique. x et z centrés sur le modèle, y depuis le sol. Avant du modèle = -Z.
-- Boxes : 7 nombres par bloc (x0, y0, z0, sx, sy, sz, indice de palette).
return {
	Name = "CornerPost",
	Size = Vector3.new(6, 12, 6),
	Palette = {
		Color3.fromRGB(184, 163, 124),
		Color3.fromRGB(220, 203, 164),
		Color3.fromRGB(242, 230, 200),
		Color3.fromRGB(245, 191, 46),
		Color3.fromRGB(255, 0, 255),
		Color3.fromRGB(255, 217, 102),
	},
	Glow = {} :: { number }, -- indices de palette en Neon
	Boxes = {
		-3, 0, -3, 6, 2, 6, 1,
		-2, 2, -2, 4, 2, 4, 3,
		-2, 4, -2, 4, 1, 4, 2,
		-2, 5, -2, 4, 3, 4, 3,
		-3, 7, -3, 6, 1, 6, 5,
		-2, 8, -2, 4, 1, 4, 4,
		-1, 9, -1, 2, 1, 2, 6,
	},
}
