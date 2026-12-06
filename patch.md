# GREEDRUSH — Tâches et corrections à déléguer

Ce fichier sert à se confier des tâches et à voir où chacun en est. L'historique détaillé du développement reste dans `PROGRESSION.md`.

## Aperçu

| N° | Tâche | Type | Priorité | Demandé par | Pour | Statut |
|---|---|---|---|---|---|---|
| P-001 | Apparence du gardien de chaque zone | Ajout | Moyenne | Yaokiz | Aik4ya | 🔴 À faire |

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

- Demandé par / pour : Yaokiz / Aik4ya
- Date : 2026-12-07
- Où : `src/client/Run/GuardianView.luau` (apparence seulement)
- Problème ou besoin : le gardien est un assemblage de blocs provisoire, identique dans toutes les zones.
- Résultat attendu : un gardien gigantesque propre à chaque zone, reconnaissable tout de suite, qui change avec le biome. Style cubique, low-poly et coloré, sans contours ni cel shading.
- Étapes (une zone = une implémentation, avec son audit) :
  - [ ] Choisir avec Yaokiz le concept des gardiens marqués « à définir »
  - [ ] Choisir avec Yaokiz comment un gardien remplace l'autre au changement de zone
  - [ ] Zone 1, Forêt enchantée : Gardien des racines
  - [ ] Zone 2, Désert : Dévoreur des sables
  - [ ] Zone 3, Terres volcaniques : Colosse incandescent
  - [ ] Zone 4, Désert de cendres : à définir
  - [ ] Zone 5, Hautes Terres Rocheuses : à définir
  - [ ] Zone 6, Montagnes glacées : Prédateur du givre (zone pas encore construite)
  - [ ] Zone 7, Monde des titans : à définir (zone pas encore construite)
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
- IMP / commit :
