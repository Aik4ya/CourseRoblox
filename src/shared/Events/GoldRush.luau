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
	-- Environ deux fois plus de pièces (validé par le propriétaire le 2026-12-07, IMP-085) : files plus longues et plus
	-- serrées, moins d'espaces vides. Toujours une formation à la fois : tout reste ramassable sans aimant.
	Rules = {
		Coins = {
			FormationChance = 1,
			ArcChance = 0.6,
			SlideChance = 0.6,
			Spacing = 4.25,
			RiskSpacing = 4,
			LineCount = { 10, 17 },
			ZigzagCount = { 11, 18 },
			RiskCount = { 10, 16 },
			MaxPerTrack = 75,
			FormationGap = 9,
		},
	},
}
