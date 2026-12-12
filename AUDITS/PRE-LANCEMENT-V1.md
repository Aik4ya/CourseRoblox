# Audit avant lancement de la v1

Date : 2026-12-12. Lancement prévu : mercredi 2026-12-16. Corrections faites : voir IMP-229.

## Résultat
Relecture du serveur, du client et des modules LihFolk. Aucun problème bloquant connu dans le code. Vérificateur LihFolk : 0 erreur, 0 avertissement, 24 notes d'information non traitées une par une.

| Point critique | État |
|---|---|
| Sauvegarde : un seul serveur à la fois, réessais, fermeture du serveur | Conforme à la lecture |
| Achats : attribution et numéro de reçu dans la même écriture | Conforme à la lecture, **aucun vrai achat testé** |
| Monnaies, créatures et améliorations décidées par le serveur | Conforme à la lecture |
| Boost de Chance : chances affichées avant l'achat, refus dans les pays concernés | Conforme à la lecture |
| Zones 1 à 10 parcourues en accéléré | Aucune erreur de script |
| 8 joueurs au plus par serveur | Vérifié sur Roblox |

## À faire par le propriétaire avant mercredi
1. Publier la place depuis Studio : elle est enregistrée, pas publiée.
2. Tester un vrai achat avec Azerk0, le compte créateur du jeu : le Pack test n'est visible que pour lui, pas pour xAikaya.
3. Jouer sur un vrai téléphone, si possible d'entrée de gamme, jusqu'aux zones 8 à 10.
4. Creator Hub : nom (encore « GREEDRUSH »), description (vide), icône, miniatures, questionnaire de maturité (classement actuel : 13 ans et plus), puis passage en public (le jeu est privé).
   La VR et le chat vocal sont activés. La VR n'a jamais été testée : la désactiver est plus sûr.
5. Creator Hub, Localisation : langue source français, et traduction automatique pour les autres langues. Sans elle, les joueurs ni français ni anglais voient le jeu en français.

## Risques restants
| Niveau | Risque |
|---|---|
| Moyen | Triche : un client modifié peut ignorer les chocs ou le gardien. Le serveur le signale, sans sanction, pour ne pas punir un joueur qui a du lag. |
| Moyen | Téléphones : jusqu'à environ 35 000 objets chargés pendant la course. Fluidité et mémoire réelles non mesurées. |
| Faible | Pas de manette en course. La console est désactivée, mais un joueur PC à la manette ne peut pas jouer. |
| Faible | Sous 9 images/s environ, le serveur croit le joueur ralenti et peut écrire un avertissement. Aucune créature perdue, aucune sanction. |
| Faible | Droit à l'effacement : une demande de Roblox se traite à la main (`GreedrushData_v1`, `LB_BestDistance_v1`, `LB_CreatureCoins_v1`). |
| Faible | Course arrêtée pendant l'hyperespace : les effets de sortie peuvent apparaître 2,5 s au hub. |
| Faible | Module `_Preview` présent dans Studio, absent du dépôt, inutilisé par le code. Origine inconnue : laissé en place. |
| Faible | Message « asset 203785492 » dans la console. Origine non trouvée, sans effet visible. |
