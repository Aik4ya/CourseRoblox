# Audit de fin d'étape — ÉTAPE 4 : Checkpoints et gardiens

Date : 2026-12-07
Implémentations couvertes : IMP-041, 042, 043, 045, 046.
Version testée : `7e40d12` (avec le désert d'Aik4ya, IMP-044 et 047). Audit seul : aucun code modifié.

## 1. Fonctionnalités prévues

| Prévu | Statut | Implémentation |
|---|---|---|
| Checkpoints | OK : un par fin de zone | IMP-042 |
| Sécurisation, risque et récompense | OK, avec les pièces en attendant les créatures | IMP-041, 042 |
| Poursuite du gardien | OK, avec dernière chance à 1 m | IMP-043, 045, 046 |
| Perte du butin non sécurisé | OK pour les pièces ; créatures à l'étape 5 | IMP-041 |
| Apparence des gardiens | Provisoire (blocs), déléguée : `patch.md` P-001 | — |

## 2. Tests effectués (Studio, PC, un joueur)

| Test | Résultat |
|---|---|
| Course pilotée par un script, vitesse normale, 3 007 m | 0 collision, 3 checkpoints, « Continuer » deux fois puis « Sécuriser » : 169 pièces ramassées, 169 versées |
| Avance sur le gardien pendant cette course | 69 à 113 studs sans collision |
| Images par seconde pendant cette course | 58 en moyenne, image la plus longue 57 ms |
| Course accélérée jusqu'à 8 051 m (gardien tenu à distance, bouclier) | 8 checkpoints, course jamais interrompue |
| Instances | 12 884 à 18 667 aux checkpoints (maximum dans le désert), 8 854 au retour au hub : plus d'accumulation |
| Jetpack avec le gardien à 1 m | Écart jamais sous 3 studs, 14 studs après 5,5 s, course en cours |
| Piste risquée avec le gardien à 1 m | Le gardien suit la bonne branche (écart latéral maximal 7,9 studs) |
| Connexion lente (ping mesuré 469 ms, gigue, pertes) : « Continuer » tout de suite, puis à 4,85 s | Acceptés tous les deux |
| Connexion lente : aucun choix | Course terminée à 5,56 s, 94 pièces versées = 94 affichées |
| Captures par le gardien (IMP-046, 4 courses sans action) | 174 à 660 m, retour au hub normal |
| Écran 4:3 (VGA), gardien à 1 m | Voies dégagées, tête visible à droite |
| Téléphone simulé, paysage (705 × 338) | Voies dégagées, boutons du menu lisibles (254 × 45). Voir P1 et P3 |
| Téléphone simulé, portrait | Voir P2 |
| Console | Aucune erreur du projet. Avertissement connu `rbxassetid://203785492` et plafonnements dus aux tests accélérés |
| Checker LihFolk | 97 fichiers, 0 erreur, 0 avertissement, 1 information connue |

L'aide affiche les touches du clavier sur le téléphone simulé parce que le clavier du PC reste détecté (`RunHud.luau:87`). À confirmer sur un vrai téléphone.

## 3. Problèmes trouvés (non corrigés, à décider)

### P1 — Joystick et bouton de saut Roblox affichés pendant la course (téléphone)
Ils restent visibles. Les balayages « déjà traités » par Roblox sont ignorés par le jeu : ceux qui commencent sur le bouton de saut ou dans la zone du joystick pourraient donc être perdus. Non vérifié au doigt.
Solution recommandée : masquer ces contrôles pendant la course et les rendre au hub.

### P2 — Course injouable en portrait (téléphone)
Le jeu autorise la rotation. En portrait, les textes se chevauchent et les voies de côté sortent en partie de l'écran.
Solution recommandée : imposer le paysage.

### P3 — Menu du checkpoint par-dessus d'autres textes (petit écran)
Sur téléphone, il recouvre l'annonce « 1000 m » et la barre de bonus. Le choix reste lisible.
Solution recommandée : masquer l'annonce et décaler le menu, ou attendre l'étape ATH.

### P4 — Nombre maximal de joueurs toujours à 60
Déjà signalé dans `ETAPE-01.md`. L'île n'a que huit terrains.
Action du propriétaire : régler *Max Players* à 8 dans les paramètres du jeu.

## 4. Multijoueur, sécurité et sauvegarde

- La poursuite est calculée chez le joueur. Le serveur décide des checkpoints et du versement des pièces, et refait le calcul de la poursuite, mais il ne fait que signaler une anomalie : un tricheur peut encore ignorer le gardien. À durcir avant que les pièces aient une vraie valeur (étape 6).
- Vraie session à plusieurs joueurs : **non testée**.
- Les pièces ne sont pas conservées après la session (étape 6).

## 5. Non-régression

Départ, bifurcation, bonus, pièces, fin de course et retour au hub fonctionnent. Terrains et boutiques du hub non retestés.

## 6. Documentation et GitHub

Audits IMP-001 à IMP-047 présents, aucun ÉCHEC ni BLOQUÉ parmi ceux de l'étape. `main` synchronisée avant cet audit. Arches et textures de transition suivies dans `patch.md` (P-002, P-003).

## 7. Autres réserves

1. Aucun test sur un vrai téléphone (contrôles, performances).
2. Zones 6 et suivantes : décor des Hautes Terres, Glace et Titans non construits.

## 8. Conclusion

**VALIDÉ AVEC RÉSERVES.** Aucun problème bloquant sur PC. P1 et P2 sont à corriger avant un essai sur téléphone. L'étape 5 attend la validation du propriétaire.
