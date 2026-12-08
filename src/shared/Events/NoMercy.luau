--!strict
-- Événement « NO MERCY » (« Dernière Chance » avant IMP-088) : plus d'obstacles, une seule vie, plus de créatures rares et Big.

return {
	Enabled = true,
	Name = "NO MERCY",
	ActiveName = "NO MERCY",
	Color = "red", -- FolkStud.COLOR
	Icon = "Skull", -- UiAssets
	PrepTime = 20 * 60, -- s d'attente avant l'événement
	Duration = 5 * 60, -- s
	-- Valeurs validées par le propriétaire le 2026-12-07 (IMP-084).
	Rules = {
		LevelBonus = 5, -- comme la piste risquée d'une bifurcation
		Calm = false,
		OneLife = true,
		GuardianClose = true, -- demande du propriétaire (IMP-086)
		RedEyes = true, -- demande du propriétaire (IMP-114)
		BlockedBonus = { Shield = true },
		Encounters = { Start = 12, End = 10.5, Jitter = 0.5, Max = 340 }, -- une créature toutes les 11 s environ
		RarityBoost = 1.5, -- sans amélioration « Chance » : 35,8 / 24,4 / 14,6 / 15,4 / 9,9 %
		SizeChances = { 10, 50, 40 }, -- Petite, Normale, Big
	},
}
