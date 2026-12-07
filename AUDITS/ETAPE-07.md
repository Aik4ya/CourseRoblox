# Audit de fin d'étape — ÉTAPE 7 : Progression et bonus

Date : 2026-12-07
Implémentations couvertes : IMP-067, 069 à 075, 078 et 079. Bonus d'origine : IMP-035.
Version testée : `4ce26ee`. Audit seul : aucun code modifié.

## 1. Fonctionnalités prévues

| Prévu | Statut | Implémentation |
|---|---|---|
| Amélioration de capacité (sac, enclos) | OK | IMP-051, 069 |
| Amélioration de chance | OK, 10 niveaux | IMP-071 |
| Bonus temporaires | OK : Aimant, Bouclier, Jetpack, un seul stocké, activation manuelle | IMP-067 |
| Durée des bonus | OK, 10 niveaux | IMP-069 |
| Multiplicateur de Gold et Gold par zone | OK, 20 niveaux | IMP-073 |
| Résistance du bouclier | OK, 5 niveaux | IMP-074 |
| Gemmes et chance de gemmes | OK, 10 niveaux | IMP-075, 079 |
| Créature garantie sur la piste risquée | OK | IMP-078 |
| **Équilibrage économique** | **Reporté par le propriétaire** | — |
| **Ruée, Super saut, pièces ×2** | **Reportés par le propriétaire** | — |

## 2. Tests de cet audit (copie locale dans Studio, PC, un joueur, sauvegarde simulée)

| Test | Résultat |
|---|---|
| Achat des cinq améliorations de l'étape jusqu'au maximum, plus 3 niveaux de sac et d'enclos | 2 477 300 pièces débitées, le total exact des prix |
| Course de 5 zones, vitesse ×2, tout au maximum, trois bonus en alternance | Terminée, aucun choc subi |
| Gold affiché et compté par le serveur | Identiques à la fin (2 151) ; 4 d'écart passager au checkpoint 3 |
| Butin sécurisé | +2 151 pièces, +1 gemme, 8 créatures portées au hub |
| Entrée dans le terrain | 8 créatures installées |
| Reconnexion simulée avec la sauvegarde obtenue | Pièces, gemme, sept niveaux et enclos retrouvés ; récolte OK |
| Fluidité, vitesse ×2 | 52 à 60 images/s selon la zone, plus basse en zones 3 et 4 ; pire image 69 ms |
| Console | Aucune erreur du projet. Avertissement connu `rbxassetid://203785492` et plafonnement dû au test accéléré |
| Checker LihFolk | 120 fichiers, 0 erreur, 0 avertissement, 1 information connue |

Deux joueurs en course en même temps : testé dans l'audit IMP-075 (Gold, gemmes et niveaux séparés).

## 3. Points ouverts

1. **Prix :** à ajuster après de vraies parties. Sac et enclos provisoires au-delà du niveau 6.
2. **Pièces et créatures :** dans les zones avancées, les pièces de course rapporteront très peu à côté des créatures (environ 1 300 Gold pour toute la zone 20, contre 10 000 par minute pour une commune de cette zone).
3. **Gemmes :** sans utilisation tant que les skins Premium n'existent pas.
4. **Max Players** à régler à 8 par le propriétaire (60 au dernier contrôle).
5. **Triche :** collisions et gardien, prévus à l'étape 12.
6. **Fluidité sur téléphone :** les pièces ont 11 blocs au lieu de 7, coût non mesuré sur mobile.

## 4. Non testés

Vrai téléphone, vraie sauvegarde en ligne, latence réelle, plus de deux joueurs, manette.

## 5. Documentation et GitHub

Audits IMP-059 à IMP-079 présents, aucun ÉCHEC ni BLOQUÉ. `main` synchronisée avant cet audit. `CLAUDE.md` à jour des décisions de l'étape.

## 6. Conclusion

**VALIDÉ AVEC RÉSERVES.** Aucun problème bloquant sur PC. En attente de la validation du propriétaire.
