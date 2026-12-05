# Audit de fin d'étape — ÉTAPE 1 : Hub et map de départ

Date : 2026-12-05
Implémentations couvertes : IMP-001 à IMP-007 (plus IMP-000 et IMP-000b pour la mise en place du dépôt et de Rojo).

## 1. Fonctionnalités prévues (feuille de route, CLAUDE.md §14)

| Élément prévu | Présent | Où |
|---|---|---|
| Grande île circulaire | Oui | IMP-001, restylée en IMP-003 (pelouse à studs, falaise à damier) |
| Spawn central | Oui | IMP-001 : place centrale, `HubSpawn` |
| Huit terrains personnels | Oui | IMP-002 : 8 terrains de 80 × 80 en cercle, intégrés à l'île, sans murs imposants |
| Attribution dynamique des terrains | Oui | IMP-002 : `PlotService`, côté serveur |
| Grande ouverture vers les courses | Oui | IMP-001 / IMP-004 : ouverture de 80° au nord, avenue, arche des courses visible depuis le spawn |
| Chemins et espaces de circulation | Oui | IMP-002 / IMP-004 : un chemin par terrain, avenue, passages larges entre terrains |
| Végétation cubique légère | Oui | IMP-003 : arbres, buissons, rochers, fleurs cubiques, hors des zones de passage |
| Style artistique Roblox enfantin | Oui | IMP-003 à IMP-006 : studs, damiers, couleurs franches, collines en terrasses (egg3) |
| Première entrée vers la forêt enchantée | Oui | IMP-003 : couloir à murs damiers, panneau « FORÊT ENCHANTÉE » |

Ajouts demandés par le propriétaire pendant l'étape : panneaux d'amélioration Capacité / Chance sur chaque terrain, deux boutiques, collines et barrière invisible (IMP-004, IMP-005), panneaux de classement visuels (IMP-007). Tous sont **visuels uniquement**, et leur logique est prévue aux étapes 6 et 7.

Essai abandonné à la demande du propriétaire : le style cartoon (contours et textures peintes) a été testé puis entièrement retiré. Il n'a laissé aucune trace dans le code, le dépôt ou la place.

## 2. Fonctionnement d'ensemble (test d'intégration en Play, réellement effectué)

| Test | Résultat |
|---|---|
| Génération complète de la map au démarrage du serveur | OK : les 11 dossiers sont présents, 2 895 pièces |
| Toutes les pièces sont ancrées | OK |
| Scripts, ProximityPrompt ou ClickDetector dans la map | 0 (le décor est inerte, comme voulu) |
| Remotes dans le jeu | 0 (aucune surface d'attaque client → serveur à ce stade) |
| Apparition du joueur | OK : au centre de la place |
| Attribution du terrain | OK : terrain 1 attribué, `OwnerUserId` et `PlotIndex` renseignés, pseudo affiché sur l'arche |
| Marche spawn → couloir de la forêt | OK : point atteint (z = -254) |
| Marche spawn → son terrain | OK : centre du terrain 1 atteint |
| Sortir de la map par-delà les collines | Impossible : la navigation ne trouve aucun chemin, la barrière est bien fermée |
| **Simulation de 9 joueurs** (copie isolée de `PlotService`, faux joueurs) | OK : joueurs 1 à 8 → terrains 1 à 8. Le 9ᵉ n'a pas de terrain et le message d'avertissement prévu s'affiche |
| Départ d'un joueur puis nouvelle arrivée | OK : le terrain 3 repasse à « Libre » (`OwnerUserId` = 0), puis est attribué au joueur en attente |
| Double arrivée d'un même joueur | OK : il garde un seul terrain |
| Console | Aucune erreur du projet. Seul l'avertissement déjà connu `rbxassetid://203785492` apparaît (hors projet, voir IMP-001) |
| Checker LihFolk (`--scan src`) | 12 fichiers, 0 erreur, 0 avertissement |

Le cas du 9ᵉ joueur était une réserve depuis IMP-002. Il est maintenant vérifié par simulation.

## 3. Non-régression

Chaque implémentation a été vérifiée en Play sur les fonctionnalités précédentes : attribution, panneau propriétaire, circulation, collisions des falaises. Le test d'intégration ci-dessus confirme qu'IMP-001 à IMP-007 fonctionnent ensemble sur la version actuelle (`ba26a6f`).

## 4. Performances

- La map est statique, générée une seule fois au démarrage, et toutes les pièces sont ancrées. Il n'y a aucune boucle, aucun script actif dans le décor et aucun coût par joueur.
- Elle compte 2 895 pièces, dont 905 pour les collines (la plus grosse part).
- **Limite de la mesure** : Studio a affiché environ 15 images/s et 1,7 Go de mémoire pendant le test. Ces chiffres **ne sont pas représentatifs**. Studio fait tourner l'éditeur, le serveur et le client dans le même processus, et ralentit l'affichage quand sa fenêtre n'est pas au premier plan, ce qui était le cas pendant mes tests pilotés à distance.
- **Non testé** : performances sur un vrai téléphone. C'est la principale réserve de l'étape. À faire par le propriétaire sur un mobile (ou avec le MicroProfiler) avant d'ajouter la course, qui sera plus exigeante.

## 5. Multijoueur

- L'attribution est faite côté serveur, sans remote. Les attributs sont répliqués à tous les clients, et chaque joueur voit les terrains et les pseudos des autres.
- Le comportement à 8 joueurs, au 9ᵉ joueur et au départ d'un joueur est vérifié par simulation (§2).
- **Non testé** : une session réelle à plusieurs clients (Studio → Test → Clients and Servers). La simulation couvre la logique, mais pas la réplication réelle.
- **Action propriétaire requise** : `Players.MaxPlayers` vaut toujours **60** (mesuré en Play). Il faut le régler à **8** dans *Game Settings → Places → Max Players*, sinon des joueurs pourraient rejoindre sans terrain.

## 6. Sauvegarde des données

- Non concernée à l'étape 1 : aucune donnée de joueur n'existe encore. Les terrains sont attribués par session, ce qui est voulu. La sauvegarde des sanctuaires est prévue à l'étape 6 (CLAUDE.md §4).

## 7. Documentation et audits

- PROGRESSION.md : à jour, avec les entrées IMP-000 à IMP-007.
- Audits individuels : `AUDITS/IMP-001.md` à `IMP-007.md`, tous présents. Statuts : IMP-007 VALIDÉ, les six autres VALIDÉ AVEC RÉSERVES, aucun ÉCHEC ni BLOQUÉ.
- Toute la map vient du code (`src/`) et des réglages de `MapConfig.luau`. Une retouche faite à la main dans `Workspace.Map` serait perdue au démarrage (IMP-001).

## 8. GitHub

- La branche `main` est synchronisée avec `origin/main` (vérifié avec `git fetch` puis `git status`). Le dernier commit validé, `ba26a6f`, est sur GitHub. L'arbre de travail est propre avant cet audit.

## 9. Réserves consolidées (non bloquantes)

| # | Réserve | Origine | Qui |
|---|---|---|---|
| 1 | Performances mobiles non testées | IMP-003 → IMP-007 | Propriétaire (test sur téléphone) |
| 2 | Max Players = 60, à régler à 8 | IMP-002 | Propriétaire (Game Settings) |
| 3 | Session réelle multi-clients non testée (la logique l'est par simulation) | IMP-002 | Test Studio *Clients and Servers*, quand le propriétaire le souhaite |
| 4 | Clignotement des collines : confirmation visuelle en bougeant la caméra | IMP-006 | Propriétaire |
| 5 | Petit creux près du couloir (y ≈ -3, on en ressort à pied), barrière visible au bord nord, perspective de l'arche | IMP-004, IMP-005 | Esthétique, à reprendre au polissage si besoin |
| 6 | Unité de TOP EARNERS (total ou par seconde), fonction de la 2ᵉ boutique | IMP-004, IMP-007 | Décision du propriétaire, plus tard |
| 7 | Avertissement d'asset `rbxassetid://203785492` | IMP-001 | Hors projet (avatar de test) |

## 10. Conclusion

**VALIDÉ AVEC RÉSERVES**

Toutes les fonctionnalités de l'étape 1 sont présentes et fonctionnent ensemble. Aucune régression n'a été détectée, et la logique d'attribution est vérifiée jusqu'au 9ᵉ joueur. GitHub a la dernière version validée.

Aucune réserve ne bloque l'étape 2. Je recommande toutefois de régler **Max Players à 8** et de faire **un test rapide sur téléphone** avant ou au début de l'étape 2.

**Le passage à l'étape 2 (système de course) attend la validation du propriétaire** (CLAUDE.md §12).
