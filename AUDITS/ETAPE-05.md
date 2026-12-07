# Audit de fin d'étape — ÉTAPE 5 : Créatures

Date : 2026-12-07
Implémentations couvertes : IMP-049 à 057.
Version testée : `bb8590d`. Audit seul : aucun code modifié.

L'étape comprend aussi l'enclos, les revenus et la sauvegarde, prévus à l'origine en étape 6.

## 1. Fonctionnalités prévues

| Prévu | Statut | Implémentation |
|---|---|---|
| Apparition et capture automatique | OK | IMP-050 |
| Sac magique, capacité, pile visible | OK | IMP-050, 054, 055 |
| Pertes par collision, gardien, sécurisation | OK | IMP-050, 051 |
| Retour au hub avec la pile, installation automatique | OK | IMP-056 |
| Collection, enclos, revenus, 24 h hors ligne | OK | IMP-051 |
| Améliorations du sac et de l'enclos | OK, menu et prix élevés provisoires | IMP-051 |
| Modèles des cinq créatures de la forêt | OK | IMP-052, 053, 054, 056 |
| Sauvegarde | OK | IMP-049 |
| Amélioration Chance | Étape 7 : panneau décoratif | — |
| Créatures des zones 2 à 20 | À faire : celles de la forêt en attendant | — |

## 2. Tests de cet audit (Studio, un joueur, courses accélérées avec bouclier)

| Test | Résultat |
|---|---|
| Course sécurisée avec 4 créatures | Collection 11 → 15, pile de 4 au hub, pièces 82 → 117 |
| Nouvelle course lancée avec la pile sur le dos | Pile retirée, sac vide, collection toujours à 15 |
| Abandon de cette course | Collection et pièces inchangées |
| Jeu quitté avec la pile sur le dos | Sauvegarde relue : 19 créatures, 10 dans l'enclos, 147 pièces, comme avant l'arrêt |
| Téléphone simulé (Galaxy A06, 705 × 338) | Menu et course utilisables. Voir P1 à P3 |
| Console | Aucune erreur du projet. Avertissement connu `rbxassetid://203785492` et plafonnements dus aux tests accélérés |
| Checker LihFolk | 113 fichiers, 0 erreur, 0 avertissement, 1 information connue |

Déjà mesurés pendant l'étape : capture par le gardien avec des créatures dans le sac, sac plein, enclos plein, absence simulée de 48 h payée 24 h, récupérations simultanées payées une fois, 840 créatures dans un enclos à 49 à 52 images/s sur PC.

## 3. Problèmes trouvés (non corrigés, à décider)

### P1 — Nom des grandes créatures mélangé au texte du haut (petit écran)
L'étiquette du Colosse passe derrière le nom de la zone. Recommandation : étape ATH, avec le compteur.

### P2 — Boutons du menu Sanctuaire trop petits au doigt
26 à 28 pixels de haut, pour 44 conseillés. Recommandation : étape ATH, qui remplacera ce menu provisoire.

### P3 — Bords assombris de la course visibles comme un cadre (téléphone à encoche) — corrigé (IMP-058)
L'effet de `RunCamera` s'arrête à la zone sûre de l'écran. Recommandation : correction courte, possible tout de suite.

### P4 — Début de partie rapide
Le profil de test gagne 267 pièces/min avec 10 créatures, obtenues en deux courses protégées par un bouclier permanent. Une absence de 24 h lui rapporterait environ 384 000 pièces : assez pour monter le sac et l'enclos au niveau 7, puis le sac au niveau 8. Le propriétaire a choisi d'ajuster après avoir joué.

### P5 — Nombre maximal de joueurs toujours à 60
Huit terrains seulement : à partir du neuvième joueur, pas d'enclos, et ses créatures portées ne peuvent pas être déposées à pied. Action du propriétaire : *Max Players* à 8.

## 4. Multijoueur, sécurité et sauvegarde

- Le serveur décide des espèces, des captures, des revenus et des achats.
- Un client modifié peut encore taire ses collisions et ignorer le gardien. C'est plus important maintenant que les créatures rapportent : à durcir avant une ouverture publique.
- Non testés : vraie session à plusieurs, changement de serveur, arrêt brutal du serveur.

## 5. Non-régression

Départ, voies, bonus, pièces, checkpoints, gardien, fin de course et retour au hub fonctionnent. Boutiques du hub non retestées.

## 6. Documentation et GitHub

Audits IMP-001 à IMP-057 présents, aucun ÉCHEC ni BLOQUÉ dans l'étape. `main` synchronisée avant cet audit.

## 7. Autres réserves

1. Aucun test sur un vrai téléphone.
2. Le menu liste 500 exemplaires au plus.
3. Étiquettes superposées dans un enclos très rempli.

## 8. Conclusion

**VALIDÉ AVEC RÉSERVES.** Aucun problème bloquant sur PC. Étape validée par le propriétaire le 2026-12-07, après les correctifs IMP-058.
