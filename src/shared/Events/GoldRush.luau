--!strict
-- Événement « Ruée vers l'or » : plus de pièces sur le parcours, de même valeur. Aucun autre effet.

return {
	Enabled = true,
	Name = "Ruée vers l'or",
	ActiveName = "RUÉE VERS L'OR",
	Color = "gold",
	Icon = "Coin",
	PrepTime = 20 * 60,
	Duration = 5 * 60,
	-- Environ deux fois plus de pièces (validé par le propriétaire le 2026-12-07, IMP-085, renforcé par IMP-092) : files plus longues et plus
	-- serrées, moins d'espaces vides. Toujours une formation à la fois : tout reste ramassable sans aimant.
	Rules = {
		Coins = {
			FormationChance = 1,
			ArcChance = 0.6,
			SlideChance = 0.6,
			Spacing = 3.4,
			RiskSpacing = 3.2,
			LineCount = { 13, 21 },
			ZigzagCount = { 14, 23 },
			RiskCount = { 13, 20 },
			MaxPerTrack = 95,
			FormationGap = 9,
		},
	},
}
