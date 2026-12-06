--!strict
-- GÉNÉRÉ par art/blender/voxel_to_luau.py depuis art/blender/nature_props.py : ne pas modifier à la main.
-- Unité : la brique. x et z centrés sur le modèle, y depuis le sol. Avant du modèle = -Z.
-- Boxes : 7 nombres par bloc (x0, y0, z0, sx, sy, sz, indice de palette).
return {
	Name = "TierTree",
	Size = Vector3.new(12, 18, 12),
	Palette = {
		Color3.fromRGB(94, 61, 34),
		Color3.fromRGB(125, 85, 50),
		Color3.fromRGB(154, 107, 64),
		Color3.fromRGB(255, 0, 255),
	},
	Glow = {} :: { number }, -- indices de palette en Neon
	Boxes = {
		-1, 0, -2, 2, 1, 4, 1,
		-2, 0, -1, 1, 1, 2, 1,
		1, 0, -1, 1, 1, 2, 1,
		-1, 1, -1, 2, 2, 2, 2,
		-1, 3, -1, 2, 1, 2, 3,
		-1, 4, -1, 2, 3, 2, 2,
		-6, 5, -6, 12, 2, 12, 4,
		-5, 7, -5, 10, 1, 10, 4,
		-4, 9, -4, 8, 2, 8, 4,
		-3, 11, -3, 6, 3, 6, 4,
		-2, 14, -2, 4, 1, 4, 4,
		-1, 15, -1, 2, 2, 2, 4,
	},
}
