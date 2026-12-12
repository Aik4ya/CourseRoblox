--!strict
-- Gemme : icône de l'interface, image du pack FOLK (IMP-081). Modèle du parcours : BonusModel.gem (IMP-223).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(ReplicatedStorage.Shared.UI.FolkStud)
local Assets = require(ReplicatedStorage.Shared.UI.UiAssets)

local GemModel = {}

-- Icône de l'interface (IMP-081) : gemme violette du pack FOLK, contour et ombre de UI.sticker, centrée en (cx, cy).
function GemModel.icon(parent: Instance, name: string, cx: number, cy: number, size: number, z: number): Frame
	return UI.sticker(parent, name, Assets.Gem, cx, cy, size, z)
end

return GemModel
