# Audit de fin d'étape — ÉTAPE 3 : Parcours et obstacles

Date : 2026-12-06
Implémentations de course couvertes : IMP-014 à IMP-019, IMP-022, IMP-025, IMP-028, IMP-030, IMP-033, IMP-034, IMP-035.
Version testée : `885c53d`. Audit seul : aucun code modifié.

## 1. Fonctionnalités prévues (CLAUDE.md §14)

| Prévu | Statut | Implémentation |
|---|---|---|
| Génération du parcours | OK : segments de 100 m, 5 zones construites (0 à 5 000 m), transitions, une bifurcation par zone à partir du désert | IMP-008, 014, 017, 018, 022, 025 |
| Obstacles de la forêt | OK, refaits en voxel | IMP-008, 034 |
| Détection des collisions | OK : une collision comptée par contact | IMP-008, 030 |
| Pénalités | OK : recul (obstacle physique) ou ralentissement (sol). La perte de créatures viendra avec les créatures | IMP-030 |
| Progression de la difficulté | OK : courbe sur 20 zones, montée renforcée dès la zone 3 | IMP-019, 028 |

En plus, à la demande du propriétaire : pièces (IMP-033), aimant, bouclier et Jetpack (IMP-035).

## 2. Tests d'ensemble (réellement effectués pour cet audit)

| Test | Résultat |
|---|---|
| Équité des obstacles, 30 parcours de 6 000 m | 12 698 rangées, 0 configuration impossible |
| Pièces au sol par segment (tronc ou piste gauche), zones 1 à 5 | 12,5 / 10,7 / 10,8 / 12,0 / 9,0 ; au plus 29 par piste (limite 30) |
| Pièces dans un obstacle, 15 parcours (contrôle du 2026-12-06 après fusion d'IMP-034) | 10 465 pièces, 0 |
| Course à vitesse normale, actions au hasard, 542 m | 8 collisions, pièces client 19 = serveur 19, 58 FPS |
| Course accélérée (×4), de 542 à 5 157 m | 5 zones et 4 bifurcations traversées, course jamais interrompue, 103 collisions au total, 56 FPS |
| Fin de course | Retour au hub (z = −70), état Repos, champ de vision 70 |
| Nouvelle course après la première | OK |
| Anti-triche de distance | La course accélérée est plafonnée par le serveur : 3 211 m retenus pour 5 157 m |
| Console | Aucune erreur du projet. Avertissement connu `rbxassetid://203785492` et messages de plafonnement attendus |
| Checker LihFolk (`--scan src`) | 88 fichiers, 0 erreur, 0 avertissement, 1 information (`SegmentManager.luau:185`) |

## 3. Problèmes trouvés (non corrigés, à décider)

### P1 — Jetpack et arche de racines de la forêt (visible en jeu)
L'arche d'IMP-034 (décor 2) traverse la piste à partir de 21 studs de haut. En vol, le joueur est entre 17 et 23 et la caméra vers 26 : il passe dans une lanterne, et l'arche avec la tige de la lanterne masque la vue un instant. Aucune collision. Observé sur capture. Les deux implémentations ont été faites en parallèle. Les arches des Hautes Terres (29 et plus) ne gênent pas.
Solutions : relever l'arche au-dessus de 29 studs (recommandé), ou la masquer pendant le vol.

### P2 — Mémoire du parcours qui ne redescend pas
Les modèles des zones passées restent en réserve et ne sont jamais détruits : 6 309 instances à 664 m, 14 059 à 2 006 m, 28 590 à 5 005 m, et 29 395 une fois revenu au hub. Sans effet visible sur PC, risque sur téléphone, et chaque nouvelle zone l'augmente.
Solution : vider la réserve des zones quittées, petit à petit pour éviter les à-coups.

### P3 — Coût serveur d'un message de pièces forgé
Le serveur génère le segment avant de vérifier que la pièce est proche. 40 identifiants lointains coûtent 5,8 ms ; à la limite de 6 messages par seconde, environ 35 ms par seconde et par tricheur, et les segments restent en mémoire jusqu'à la fin de la course. Aucune pièce n'est gagnée. Le message des bonus a le même ordre de contrôle, à 1 par seconde.
Solution : vérifier la distance du segment avant de le générer (quelques lignes).

## 4. Non-régression

Départ, course, fin, retour au hub et nouvelle course fonctionnent. Les fonctions du hub (terrains, boutiques) n'ont pas été retestées ici.

## 5. Multijoueur et sauvegarde

- Parcours propre à chaque joueur, construit côté client ; départ, distance, pièces et bonus contrôlés par le serveur.
- Vraie session à plusieurs joueurs : **non testée**.
- Les pièces ne sont pas conservées après la session (sauvegarde à l'étape 6).

## 6. Documentation et GitHub

- Audits IMP-001 à IMP-035 présents, aucun ÉCHEC ni BLOQUÉ. `main` synchronisée avec GitHub avant cet audit.
- `PROGRESSION.md` place désormais les checkpoints et gardiens en étape 4 et les créatures en étape 5 (commit `885c53d`). CLAUDE.md §14 garde l'ordre inverse : à confirmer.

## 7. Autres réserves

1. Aucun test sur un vrai téléphone (contrôles, performances). La courbure coûte 4,5 à 6,6 ms par image sur PC en course accélérée, contre environ 3,1 ms à l'étape 2.
2. Après 5 000 m, les Hautes Terres continuent : zones Glace et Titans non construites.
3. Jetpack ramassé juste avant une bifurcation : non observé.
4. Validation du propriétaire encore notée « en attente » pour plusieurs implémentations de course, et pour l'étape 2.

## 8. Conclusion

**ÉTAPE 3 : VALIDÉE AVEC RÉSERVES**

Tout ce qui était prévu est présent et fonctionne ensemble. Aucun problème n'est bloquant ; P1, P2 et P3 sont à corriger de préférence avant l'étape suivante, qui attend la validation du propriétaire.

## Rectificatif (IMP-039)

Pendant les courses de test, le robot envoyait des noms d'action invalides : il courait tout droit, sans changer de voie, sauter ni glisser. Courses refaites correctement dans `AUDITS/IMP-039.md` : traversée des zones et mémoire confirmées ; en revanche, le serveur refuse à tort certaines pièces quand le joueur change de voie ou recule.
