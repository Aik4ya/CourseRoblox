# GREEDRUSH — Progression

## Suivi des étapes

### Étape 1 — Hub et map de départ

- [ ] Grande île circulaire.
- [ ] Spawn central.
- [ ] Huit terrains personnels.
- [ ] Attribution dynamique des terrains.
- [ ] Grande ouverture vers les courses.
- [ ] Chemins et espaces de circulation.
- [ ] Végétation cubique légère.
- [ ] Style artistique Roblox enfantin.
- [ ] Première entrée vers la forêt enchantée.

### Étapes suivantes

- [ ] Étape 2 — Système de course.
- [ ] Étape 3 — Parcours et obstacles.
- [ ] Étape 4 — Créatures.
- [ ] Étape 5 — Checkpoints et gardiens.
- [ ] Étape 6 — Sanctuaires et économie.
- [ ] Étape 7 — Progression et bonus.
- [ ] Étape 8 — Multijoueur.
- [ ] Étape 9 — Polissage.

## Historique des implémentations

#### IMP-000 — Initialisation du dépôt

- Date : 2026-12-05
- Description : Premier commit avec les instructions du projet (CLAUDE.md) et ce fichier de suivi.
- Fichiers créés : PROGRESSION.md
- Fichiers modifiés : aucun (CLAUDE.md ajouté au suivi Git)
- Bibliothèque utilisée : aucune
- Tests réalisés : aucun (documentation uniquement)
- Résultat de l'audit : non applicable (aucun code)
- Commit : voir historique Git (« chore: initialize project docs »)
- Push GitHub : réussi
- Statut : Terminé

#### IMP-000b — Mise en place de Rojo (synchronisation fichiers ↔ Studio)

- Date : 2026-12-05
- Description : Choix validé par le propriétaire (option B). Rojo synchronise le code du dépôt vers Studio, pour que GitHub reste la source de vérité. Installation via Rokit (gestionnaire d'outils officiel de rojo-rbx), version figée dans rokit.toml.
- Fichiers créés : default.project.json, rokit.toml, .gitignore, src/server, src/client, src/shared
- Fichiers modifiés : PROGRESSION.md
- Dépendances ajoutées (validées) : Rokit 1.2.0, Rojo 7.7.1 + plugin Studio Rojo
- Correspondance : src/server → ServerScriptService.Server, src/client → StarterPlayer.StarterPlayerScripts.Client, src/shared → ReplicatedStorage.Shared
- Tests réalisés : `rojo build` OK ; `rojo serve` + Connect dans Studio ; vérification dans Studio que les 3 dossiers sont présents (OK).
- Limite connue : Rojo synchronise le code, pas les pièces construites à la main dans Studio. La méthode pour versionner la map sera définie dans IMP-001.
- Pour un nouveau poste : installer Rokit, puis `rokit install`, `rojo plugin install`, `rojo serve`.
- Résultat de l'audit : non applicable (configuration uniquement, aucun code de jeu)
- Commit : « chore: set up Rojo project sync »
- Push GitHub : voir historique Git
- Statut : Terminé
