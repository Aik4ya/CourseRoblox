--!strict
-- GÉNÉRÉ par art/blender/voxel_to_luau.py depuis art/blender/plot_props.py : ne pas modifier à la main.
-- Unité : la brique. x et z centrés sur le modèle, y depuis le sol. Avant du modèle = -Z.
-- Boxes : 7 nombres par bloc (x0, y0, z0, sx, sy, sz, indice de palette).
return {
	Name = "FencePost",
	Size = Vector3.new(6, 9, 6),
	Palette = {
		Color3.fromRGB(184, 122, 66),
		Color3.fromRGB(220, 203, 164),
		Color3.fromRGB(245, 191, 46),
		Color3.fromRGB(255, 0, 255),
	},
	Glow = {} :: { number }, -- indices de palette en Neon
	Boxes = {
		-2, 0, -2, 4, 1, 4, 2,
		-1, 1, -1, 2, 5, 2, 1,
		-2, 5, -2, 4, 1, 4, 4,
		-1, 6, -1, 2, 1, 2, 3,
	},
}
