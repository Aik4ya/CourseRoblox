--!strict
-- Conséquences des collisions avec les obstacles (IMP-030, validé par le propriétaire le 2026-12-06).
-- Aucune collision n'élimine le joueur : seul le gardien pourra finir une course.
--
-- Deux catégories :
--   * "Physical" (par défaut) : recul identique pour tous les obstacles, dans l'axe de la course
--     (jamais latéral), puis reprise automatique de la course ;
--   * "Ground" : obstacles au sol (lave, sables mouvants, crevasses, effondrements…) : ralentissement
--     temporaire identique pour tous, jamais de recul.
--
-- Pour classer un nouvel obstacle au sol : l'ajouter à Ground (biome → types). Tout type absent de
-- la table est physique.

local CollisionConfig = {}

-- Recul (choc physique).
CollisionConfig.KnockbackDistance = 12 -- studs vers l'arrière (< MinRowGap / 2 : jamais dans la rangée précédente)
CollisionConfig.KnockbackTime = 0.35 -- s, décélération douce (sortie rapide puis arrêt)
CollisionConfig.KnockbackTilt = 22 -- degrés : le corps bascule en arrière pendant le recul
CollisionConfig.RecoverTime = 0.4 -- s pour retrouver la vitesse de course après le recul
CollisionConfig.HitInvulnerability = 1.2 -- s après un recul : clignote et traverse (pas de choc en boucle)

-- Ralentissement (obstacle au sol).
CollisionConfig.SlowFactor = 0.55 -- part de la vitesse conservée
CollisionConfig.SlowDuration = 1.2 -- s à vitesse réduite (un nouveau contact relance, sans cumul)
CollisionConfig.SlowRecoverTime = 0.5 -- s pour retrouver la vitesse normale

-- Obstacles au sol, par biome. Les grandes fosses de 30 studs (douve, torrent, rivière, rue effondrée, mare, gouffre)
-- en font partie depuis IMP-167 : elles restent des murs pour le générateur, mais ne font que ralentir.
CollisionConfig.Ground = {
	Desert = { Quicksand = true },
	Volcano = { Crack = true, Flow = true, Flood = true },
	AshDesert = { Crevasse = true, DuneCollapse = true },
	Highlands = { Crevasse = true, CollapseSlab = true, Chasm = true },
	MountainForest = { Stream = true, CrystalSheet = true, Torrent = true },
	SnowMountains = { FrozenStream = true, ThinIce = true, IceRiver = true },
	IceKingdom = { RoyalCanal = true, TimeTiles = true, IceMoat = true },
	ThawedRuins = { MeltGutter = true, CrackedPaving = true, SunkenStreet = true },
	AncientJungle = { MudPuddle = true, LeafPit = true, JungleSwamp = true },
} :: { [string]: { [string]: boolean } }

function CollisionConfig.categoryOf(biomeId: string, typeName: string): string
	local ground = CollisionConfig.Ground[biomeId]
	return if ground and ground[typeName] then "Ground" else "Physical"
end

return CollisionConfig
