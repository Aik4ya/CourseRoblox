# Audit de fin d'étape — ÉTAPE 2 : Système de course

Date : 2026-12-06
Implémentations de l'étape : IMP-008, IMP-009, IMP-010, IMP-011.

## 1. Fonctionnalités prévues (feuille de route, CLAUDE.md §14)

| Prévu | Statut | Implémentation |
|---|---|---|
| Déplacement automatique | OK : vitesse constante de 30 studs/s (10 m/s, 1 m = 3 studs), jamais accélérée | IMP-008 |
| Voies | OK : 5 voies jouables (3 au départ, passage à 5 demandé par le propriétaire) | IMP-008, IMP-011 |
| Changement de voie | OK : 0,15 s par voie, bloqué aux bords | IMP-008 |
| Saut | OK : 5,75 studs, pas de double saut | IMP-008 |
| Glissade | OK : 0,8 s ; retombée rapide en l'air | IMP-008 |
| Caméra | OK : basse, légère contre-plongée, monde courbé à horizon arrondi, horizon au-dessus de la tête | IMP-009, IMP-010 |
| Contrôles PC et mobile | PC testé (Q/A/←, D/→, Z/W/↑/Espace, S/↓). Mobile : glissements du doigt programmés, **non testés sur appareil** | IMP-008 |

**Réalisé en plus, à la demande du propriétaire :**
- ligne de départ fonctionnelle (IMP-008) ;
- séquence de départ animée (IMP-009) ;
- prototype de parcours de la forêt : génération par segments, obstacles, distance et biomes (IMP-008). Il couvre déjà une grande partie de l'étape 3.

## 2. Fonctionnement d'ensemble (test d'intégration en Play, version finale)

| Vérification | Résultat |
|---|---|
| Hub au lancement | Map complète (île, place, terrains, boutiques, classements, collines, couloir, ligne de départ, eau) ; 8 terrains, dont un seul attribué au joueur présent |
| Zone de départ | État Préparation, séquence jouée, puis Course au franchissement |
| Placement au départ | Voie 3 (centrale), x = 0 ; distance qui démarre à la ligne |
| 5 voies | Gauche ×2 → voie 1, droite ×4 → voie 5 |
| Actions | Saut et glissade OK |
| Monde courbé et génération | Courbure à 100 % ; 5 segments construits devant |
| Fin de course | Retour au hub (z = −70) ; état Repos ; distance retenue 83 m, meilleure 83 m ; caméra Custom et FOV 70 restaurés |
| Console | Aucune erreur du projet (seul l'avertissement connu `rbxassetid://203785492`) |

Tests de chaque implémentation (détails dans les audits individuels) :
- robot joueur : 0 collision sur 1 600 m (3 voies) puis sur 1 562 m (5 voies) ;
- équité vérifiée sur 7 315 rangées enchaînées ;
- course de 1 848 m stable ;
- annulations de la séquence de départ (fin demandée, mort) ;
- triche simulée plafonnée par le serveur.

## 3. Non-régression

- **Hub, terrains, boutiques, classements :** inchangés depuis l'étape 1.
- **Attribution des terrains :** toujours fonctionnelle.
- **Seules modifications hors du parcours, toutes autorisées :**
  - la lisière de forêt du couloir, remplacée par la ligne de départ (IMP-008) ;
  - la position des piliers de l'arche et des lanternes (IMP-011).
- **Code partagé :** `PartUtil` a été déplacé dans `src/shared` (IMP-008), avec le même rendu pour le hub.

## 4. Performances

- **Parcours :** construit côté client, donc aucune réplication réseau. Les objets sont réutilisés : plus aucune création après la mise en route.
- **Monde courbé :** environ 3,1 ms par image sur PC.
- **Images par seconde :** 59 à 60 avec Studio au premier plan, avec ou sans courbure. Studio en arrière-plan se bride à 15 images/s, y compris au repos : ce n'est pas un problème du jeu.
- **Serveur :** léger (détection de la ligne et contrôle de distance toutes les 0,2 s).
- **Risque mobile principal :** le coût de la courbure, environ 3 ms sur PC, à mesurer sur un vrai téléphone.

## 5. Multijoueur

- Un parcours par joueur, construit à partir d'une graine choisie par le serveur. Les autres coureurs sont affichés en transparence, et masqués quand ils sont loin devant (monde courbé).
- Le départ et la fin sont décidés par le serveur ; la distance est plafonnée selon le temps écoulé.
- Les coureurs ne se gênent pas : groupe de collision dédié.
- **Non testé :** une vraie session à plusieurs joueurs.

## 6. Sauvegarde des données

Aucune donnée persistante dans cette étape. La distance et le record sont gardés en attributs pendant la session seulement. La sauvegarde est prévue à l'étape 6.

## 7. Documentation et audits

- Audits individuels présents : IMP-008, IMP-009, IMP-010, IMP-011.
- PROGRESSION.md est à jour : liste de l'étape 2 et historique.
- Notes pour l'étape 5 (gardien), validées par le propriétaire :
  - au moins 300 studs de parcours toujours chargés derrière le joueur ;
  - couloir libre d'environ ±30 studs ;
  - le monstre devra entrer dans l'image par le haut et les côtés.
- Checker LihFolk : 32 fichiers, 0 erreur.

## 8. GitHub

Branche `main` à jour avec IMP-011 (`87a40ed`). Cet audit est poussé dans un commit dédié.

## 9. Réserves consolidées (non bloquantes)

1. Contrôles tactiles et performances non testés sur un vrai téléphone ou une vraie tablette. Coût de la courbure à surveiller ; un réglage qualité est possible.
2. Voies extérieures au bord de l'image près du personnage sur un écran étroit (4:3), à vérifier sur tablette.
3. Multijoueur réel non testé.
4. Collisions sans pénalité : prévu à l'étape 3 (pénalités) et à l'étape 4 (perte de créatures).
5. Tolérance anti-triche de la distance à resserrer avant les récompenses.
6. Animations provisoires : posture de départ générée par le code, animations de l'avatar. Prévu à l'étape Animations.
7. Après 1 000 m, le prochain biome est signalé mais la forêt continue. Les autres biomes restent à construire.

## 10. Conclusion

**ÉTAPE 2 : VALIDÉE AVEC RÉSERVES**

Toutes les fonctionnalités prévues sont présentes et fonctionnent ensemble, sans régression du hub. Les réserves concernent surtout les tests sur appareils mobiles, impossibles dans cet environnement.

L'étape 3 (parcours et obstacles) pourra commencer après validation de cet audit par le propriétaire.
