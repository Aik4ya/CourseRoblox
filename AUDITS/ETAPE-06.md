# Audit de fin d'étape — ÉTAPE 6 : Sanctuaires et économie

Date : 2026-12-07
Implémentations couvertes : IMP-059 à 062. Enclos, revenus et sauvegarde : IMP-049, 051 et 056 (voir `ETAPE-05.md`).
Version testée : `9616e5e`. Audit seul : aucun code modifié.

## 1. Fonctionnalités prévues

| Prévu | Statut | Implémentation |
|---|---|---|
| Attribution des sanctuaires | OK | IMP-002 |
| Enclos, placement des créatures | OK, dépôt automatique à pied ou par le menu | IMP-051, 056 |
| Production et récupération des pièces | OK, par un bouton (décision du propriétaire) | IMP-051 |
| Sauvegarde | OK | IMP-049 |
| Amélioration du sac et de l'enclos | OK, panneaux cliquables en surbrillance quand l'achat est possible | IMP-059, 060, 062 |
| Enclos qui évolue | OK : bois, pierre, or, cristal | IMP-061 |
| **Ajustement des prix** | **À faire** : attend de vraies parties du propriétaire | — |

## 2. Tests de cet audit (Studio, PC, un joueur, course accélérée avec bouclier)

| Test | Résultat |
|---|---|
| Course sécurisée avec 4 créatures | Collection 25 → 29, pile au hub |
| Entrée dans le terrain | 4 créatures installées, pile retirée, 57 pièces/min |
| Récolte | Pièces 504 → 2 483, réserve remise à zéro |
| Huit enclos en bois puis en cristal, même vue, deux fois | 60 et 60 images/s en bois, 60 et 58 en cristal |
| Console | Aucune erreur du projet. Avertissement connu `rbxassetid://203785492` et plafonnement dû au test accéléré |
| Checker LihFolk | 116 fichiers, 0 erreur, 0 avertissement, 1 information connue |

Une première mesure des huit enclos en cristal donnait 15 images/s. Non reproduite : ce ralentissement de Studio a déjà été vu sur des scènes identiques, cause non prouvée.

Achats, refus et reconnexion : testés dans les audits IMP-059 à 062.

## 3. Points ouverts

1. **Prix :** début de partie rapide (`ETAPE-05.md`, P4). Prix au-delà du niveau 6 provisoires.
2. **Max Players toujours à 60** pour huit terrains. Action du propriétaire : le régler à 8.
3. Un client modifié peut encore taire ses collisions et ignorer le gardien : à durcir avant une ouverture publique.
4. Menu Sanctuaire provisoire, boutons trop petits au doigt : étape ATH.
5. Panneau « Chance » décoratif : étape 7.

## 4. Non testés

Vrai téléphone, plusieurs joueurs, vrai départ d'un joueur (retour du terrain au bois), changement de serveur, arrêt brutal du serveur, niveau 20 sur les panneaux.

## 5. Documentation et GitHub

Audits IMP-001 à IMP-062 présents, aucun ÉCHEC ni BLOQUÉ dans l'étape. `main` synchronisée avant cet audit.

## 6. Conclusion

**VALIDÉ AVEC RÉSERVES.** Aucun problème bloquant sur PC. L'étape reste ouverte jusqu'à l'ajustement des prix et la validation du propriétaire.
