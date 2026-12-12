# GREEDRUSH — Tâches et corrections à déléguer

Ce fichier sert à se confier des tâches et à voir où chacun en est. L'historique détaillé du développement reste dans `PROGRESSION.md`.

## Aperçu

| N° | Tâche | Type | Priorité | Demandé par | Pour | Statut |
|---|---|---|---|---|---|---|
| P-001 | Apparence du gardien de chaque zone | Ajout | Moyenne | Yaokiz | Yaokiz (Claude) | 🟡 En cours |
| P-002 | Problèmes de texture aux transitions entre les zones | Correction | Moyenne | Yaokiz | Aik4ya | 🔴 À faire |
| P-004 | Rééquilibrer la progression : zone 10 en 15 h de jeu environ | Correction | À définir | Yaokiz | À définir | 🔴 À faire |
| P-005 | Nouvelle apparence des bonus et des gemmes en course | Ajout | À définir | Yaokiz | À définir | 🔴 À faire |

**Statuts :** 🔴 À faire · 🟡 En cours · 🔵 À vérifier · ⛔ Bloqué · ✅ Terminé

**Types :** Correction · Ajout · Test

**Priorités :** Haute · Moyenne · Basse

## Mode d'emploi

1. **Avant de modifier ce fichier :** `git pull --rebase`.
2. **Déléguer :** ajouter une ligne dans l'aperçu avec le numéro suivant (P-001, P-002…), puis copier le modèle ci-dessous dans « Détail des tâches ».
3. **Prendre une tâche :** passer le statut à 🟡 et pousser tout de suite, pour ne pas travailler à deux sur la même chose.
4. **Avancer :** cocher les étapes et ajouter une ligne datée dans « Suivi ».
5. **Finir :** passer à 🔵 et noter le numéro IMP ou le commit. Celui qui a demandé la tâche vérifie, puis passe à ✅.
6. **Après chaque changement :** commit et push. Sans push, l'autre ne voit rien.

Ne jamais mettre de mot de passe, de clé ou d'information privée dans ce fichier.

## Modèle à copier

```markdown
### P-001 — Titre court

- Demandé par / pour :
- Date :
- Où : (zone, distance, écran ou fichier)
- Problème ou besoin :
- Résultat attendu :
- Étapes :
  - [ ] …
- Suivi :
  - AAAA-MM-JJ, prénom : …
- IMP / commit :
```

## Détail des tâches

### P-001 — Apparence du gardien de chaque zone

- Demandé par / pour : Yaokiz / Yaokiz (Claude), repris à Aik4ya le 2026-12-07
- Date : 2026-12-07
- Où : `src/client/Run/GuardianView.luau` (apparence seulement)
- Problème ou besoin : le gardien est un assemblage de blocs provisoire, identique dans toutes les zones.
- Résultat attendu : un gardien gigantesque propre à chaque zone, reconnaissable tout de suite, qui change avec le biome. Style cubique, low-poly et coloré, sans contours ni cel shading.
- Étapes (une zone = une implémentation, avec son audit) :
  - [ ] Choisir avec Yaokiz le concept des gardiens marqués « à définir »
  - [x] Choisir avec Yaokiz comment un gardien remplace l'autre au changement de zone
  - [x] Zone 1, Forêt verdoyante : Gardien des racines (IMP-098, IMP-099)
  - [x] Zone 2, Désert : Dévoreur des sables (IMP-101, style validé le 2026-12-08)
  - [x] Zone 3, Terres volcaniques : Colosse incandescent (IMP-108, style validé le 2026-12-08)
  - [x] Zone 4, Désert de cendres : Veilleur des cendres (IMP-112, style validé le 2026-12-08)
  - [x] Zone 5, Hautes Terres Rocheuses : Bélier des cimes (IMP-116, style validé le 2026-12-08)
  - [x] Zone 6, Forêt montagneuse : Ours des cascades (IMP-130, style validé le 2026-12-08)
  - [x] Zone 7, Montagnes enneigées : Yéti des avalanches (IMP-146, style validé le 2026-12-09)
  - [x] Zone 8, Royaume de glace : Prédateur du givre (IMP-151)
  - [x] Zone 9, Ruines dégelées : Basilic des ruines (IMP-158, style validé le 2026-12-10)
  - [x] Zone 10, Jungle antique : Crapaud-idole (IMP-174)
  - [ ] Zones 11 à 20 : à définir (zones pas encore construites)
- À respecter :
  - Ne pas toucher à la poursuite (`GuardianPursuit.luau`) : distances et vitesses sont validées.
  - Le point le plus avancé (bout des mains) reste à z = 0 du modèle : c'est lui qui mesure la distance et la capture.
  - Les mains, les avant-bras et la tête sont ce que le joueur voit en course : les soigner en priorité. Ils restent sur les côtés (x = ±14 environ) et bas (moins de 4 studs), pour ne pas cacher les voies.
  - Le corps reste au moins 26 studs derrière le bout des mains, sinon il passe devant la caméra (limite stricte depuis IMP-045 : caméra à 27 studs). Il n'est visible qu'au départ, donc en forêt.
  - Tête (IMP-045) : modèle séparé, environ 14 × 10 × 12 studs. Près du joueur, elle se penche d'un côté et se tourne vers lui : visage et yeux doivent se lire de trois quarts. Ne pas la descendre, elle cacherait les voies. Garder le cou, qui la relie au corps.
  - Hauteur totale sous 29 studs (arches), largeur dans le couloir libre de ±31 studs, déplacement latéral compris (±12).
  - Pièces sans collision, et le moins nombreuses possible (téléphone).
- À vérifier : séquence de départ, gardien à moins de 4 m, bifurcation, checkpoint, changement de zone.
- Suivi :
  - 2026-12-07, Yaokiz : tâche créée.
  - 2026-12-07, Yaokiz : la tête est maintenant visible en course (IMP-045), contraintes mises à jour.
  - 2026-12-07, Yaokiz : repris avec Claude. Méthode : les créatures de la zone d'abord, puis son gardien. Apparences dans `GuardianSkins.luau`.
  - 2026-12-09, Yaokiz (Claude) : zone 7, Yéti des avalanches (IMP-146), prise « boule de neige » ajoutée à la capture.
  - 2026-12-10, Yaokiz (Claude) : zone 8, Prédateur du givre (IMP-151), prise « sablier » ajoutée à la capture.
  - 2026-12-10, Yaokiz (Claude) : zone 9, Basilic des ruines (IMP-158), prise « statue » ajoutée à la capture.
- IMP / commit :

### P-002 — Problèmes de texture aux transitions entre les zones

- Demandé par / pour : Yaokiz / Aik4ya
- Date : 2026-12-07
- Où : chaque changement de zone (1 000 m, 2 000 m, 3 000 m, 4 000 m)
- Problème ou besoin : les textures posent problème au passage d'une zone à l'autre (Aik4ya sait de quoi il s'agit).
- Résultat attendu : un passage propre d'un biome à l'autre, sans défaut de texture visible.
- Étapes :
  - [ ] Relever les défauts à chaque transition (captures)
  - [ ] Forêt → Désert (1 000 m)
  - [ ] Désert → Terres volcaniques (2 000 m)
  - [ ] Terres volcaniques → Désert de cendres (3 000 m)
  - [ ] Désert de cendres → Hautes Terres (4 000 m)
- Piste à vérifier : le sol peint (`Common.paintFloor`) n'existe qu'en forêt et dans le désert, et chaque segment garde le sol de son propre biome. Il change donc d'un coup à la limite.
- À respecter : ne pas changer les limites des zones, les obstacles ni les 30 m dégagés après chaque checkpoint.
- Suivi :
  - 2026-12-07, Yaokiz : tâche créée.
- IMP / commit :

### P-004 — Rééquilibrer la progression : zone 10 en 15 h de jeu environ

- Demandé par / pour : Yaokiz / à définir
- Date : 2026-12-07
- Où : tout l'équilibrage (prix, revenus, améliorations, difficulté)
- Problème ou besoin : le rythme de progression n'est pas réglé sur un temps de jeu précis.
- Résultat attendu :
  - Un joueur qui joue environ 3 h par jour arrive à la zone 10 après environ 15 h de jeu, soit 5 jours.
  - La progression n'est pas une ligne droite : plus le joueur avance, plus la zone suivante est longue à atteindre.
- Exemple de courbe (proposition de Claude, à valider) :

| Pour atteindre | Temps depuis la zone d'avant | Temps de jeu total |
|---|---|---|
| Zone 2 | 15 min | 15 min |
| Zone 3 | 24 min | 39 min |
| Zone 4 | 36 min | 1 h 15 |
| Zone 5 | 54 min | 2 h 09 |
| Zone 6 | 1 h 15 | 3 h 24 |
| Zone 7 | 1 h 42 | 5 h 06 |
| Zone 8 | 2 h 18 | 7 h 24 |
| Zone 9 | 3 h 12 | 10 h 36 |
| Zone 10 | 4 h 24 | 15 h |

- Difficulté à régler d'abord : aujourd'hui, seule l'habileté du joueur décide jusqu'où il va. La zone 10 commence à 9 000 m, soit environ un quart d'heure de course sans se faire attraper. Changer seulement les prix et les revenus ne suffira donc pas à garantir 15 h.
- Étapes :
  - [ ] Choisir avec Yaokiz ce qui ralentit l'arrivée dans les zones suivantes
  - [ ] Valider la courbe
  - [ ] Mesurer la progression actuelle (revenus, prix, distance moyenne)
  - [ ] Proposer les nouvelles valeurs et les faire valider
  - [ ] Les appliquer, puis vérifier avec de vrais joueurs
  - [x] Faire apparaître aussi les créatures sur les pièges au sol qui ralentissent (IMP-159) (lave, sables mouvants, crevasses…) : le joueur choisit entre sauver la créature et être ralenti, ou l'éviter
- À respecter : aucune valeur déjà validée ne change sans l'accord de Yaokiz. L'habileté reste déterminante et aucune amélioration de vitesse n'est vendue (`CLAUDE.md`).
- À savoir : seules les zones 1 à 5 sont construites. Le réglage des zones 6 à 10 restera théorique jusque-là.
- Suivi :
  - 2026-12-07, Yaokiz : tâche créée.
  - 2026-12-10, Yaokiz : ajout des créatures sur les pièges au sol qui ralentissent. Aujourd'hui, `creatureSpot` (`src/shared/Run/CoinGenerator.luau`) ne garde que les voies libres de tout obstacle : il faudra y accepter les obstacles de catégorie « Ground » (`CollisionConfig`), sans les autres. Le choc avec un piège au sol fait déjà perdre une créature (`CreatureConfig.LossByCategory`) : à décider en même temps.
  - 2026-12-10, Yaokiz (Claude) : fait (IMP-159). Les pièges au sol ne font plus que ralentir (ni choc ni perte), et une créature proche d'un piège y est posée 3 fois sur 4, avec les chances de Chance niveau 10.
  - 2026-12-10, Yaokiz (Claude) : la vitesse monte de +1 stud/s à chaque checkpoint (IMP-160) et les zones s'allongent de 500 m toutes les 5 zones (IMP-161). La zone 10 commence désormais à 11 000 m.
  - 2026-12-11, Yaokiz : nouvel objectif, remplace les 15 h : le tour du jeu (20 zones) en 2 semaines à 3 h par jour, soit 42 h. Moyen retenu : une statistique « Vitesse », achetée en pièces, qui ralentit le rattrapage du gardien (plus on va loin, plus il rattrape vite) ; elle ne change pas la vitesse de course.
  - 2026-12-11, Claude : simulateur dans `tools/balance` (`python prix.py`). Réglage proposé, à valider : joueur moyen en zone 10 à 12 h 30 et en zone 20 à 40 h 30. Chocs par minute supposés, à mesurer.
  - 2026-12-11, Yaokiz : réglage gardé pour plus tard, rien n'est changé dans le jeu. À valider à la reprise :
    - Vitesse : 120 niveaux, 5 par zone (conseillée : 0 en zone 1, 20 en zone 5, 45 en zone 10, 95 en zone 20). En retard d'une zone : le gardien se rapproche doucement ; deux : il faut presque un sans-faute ; trois : rattrapé avant le checkpoint. En avance : le joueur distance le gardien plus vite après un choc.
    - Prix de la Vitesse, de l'enclos et du sac : affichés par `python prix.py`. Revenus et autres prix inchangés.
    - À afficher au checkpoint : vitesse conseillée et vitesse du joueur. `CLAUDE.md` (« aucune amélioration de vitesse ») à mettre à jour.
    - À discuter : une course jusqu'en zone 20 dure 45 minutes, car on repart toujours de la zone 1.
  - 2026-12-11, Yaokiz : reprise. Validés : Vitesse (120 niveaux, 5 par zone), prix, affichage au checkpoint. La statistique s'appelle « Endurance ». L'Endurance conseillée et celle du joueur s'affichent dans la fenêtre « Sécuriser / Continuer » du checkpoint. Départ au choix avant chaque course : n'importe quel checkpoint atteint, au plus 5 zones avant la meilleure zone ; la zone 1 reste toujours possible (pour finir sa collection).
  - 2026-12-11, Claude : avec le départ au choix, la 2e moitié du jeu coûte jusqu'à 2,5 fois plus (`LATE` dans `prix.py`) : joueur moyen en zone 10 à 12 h 18, en zone 20 à 39 h 34. Validé par Yaokiz.
  - 2026-12-11, Claude : Endurance, affichage au checkpoint et prix du sac et de l'enclos faits (IMP-191). Reste : le départ au choix, puis la vérification avec de vrais joueurs.
  - 2026-12-11, Yaokiz : test sur un profil vide, trop facile (zone 4 sans difficulté). Réglé (IMP-192) : zone 2 de justesse sans Endurance, rattrapé vite en zone 3, dernière chance de 4 s à partir de 2 zones de retard, sac de 5 places au départ.
  - 2026-12-11, Yaokiz : réglage IMP-192 validé.
  - 2026-12-11, Claude : départ au choix fait (IMP-194), avec une fenêtre « Départ » à l'entrée de l'allée. Reste : la vérification avec de vrais joueurs.
  - 2026-12-11, Yaokiz : IMP-194 validé tel quel. Le record BEST DISTANCE compte depuis la ligne, et le choix de départ n'est pas sauvegardé entre les sessions.
- IMP / commit :

### P-005 — Nouvelle apparence des bonus et des gemmes en course

- Demandé par / pour : Yaokiz / à définir
- Date : 2026-12-10
- Où : en course, les bonus à ramasser (ailes / vol, bouclier, aimant, éclair / ruée, super saut) et les gemmes
- Problème ou besoin : l'apparence actuelle des bonus et des gemmes sur le parcours doit changer.
- Résultat attendu : à définir avec Yaokiz. Chaque bonus et la gemme se reconnaissent tout de suite pendant la course, dans le style cubique, low-poly et coloré du jeu.
- Étapes :
  - [x] Choisir avec Yaokiz la nouvelle apparence de chaque bonus et de la gemme
  - [x] Refaire les bonus
  - [x] Refaire la gemme
  - [ ] Vérifier la lisibilité en course, sur PC et sur téléphone
- À respecter : apparence seulement. Le fonctionnement des bonus et des gemmes ne change pas (`CLAUDE.md`).
- Suivi :
  - 2026-12-10, Yaokiz : tâche créée.
  - 2026-12-12, Claude : aimant, bouclier, Jetpack et gemme refaits. Reste : la lisibilité sur un vrai téléphone.
- IMP / commit : IMP-223
