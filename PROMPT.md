# GREEDRUSH — Prompts prêts à l'emploi

Des demandes déjà écrites, à réutiliser pour avancer plus vite.

## Quel prompt choisir ?

| N° | Je veux… | À remplir | Quand |
|---|---|---|---|
| [PR-001](#pr-001--créatures-dune-zone) | Créer les 5 créatures d'une zone | Zone, nom, ambiance, illustrations | En premier, pour chaque nouvelle zone |
| [PR-002](#pr-002--gardien-dune-zone) | Créer le gardien d'une zone | Zone, nom, illustrations | Après les créatures de la zone |

## Comment s'en servir ?

**Le plus rapide :** donner à Claude le numéro et les informations à remplir. Pas besoin de copier le texte.

> Utilise PR-001 pour la zone 3, Terres volcaniques. Ambiance : à toi de proposer. Illustrations : aucune.

**Ou bien :** copier le bloc de texte, remplir les lignes du début, puis l'envoyer.

## Pour Claude

- Quand un numéro PR est cité, lire ce prompt en entier et le suivre comme si le propriétaire l'avait écrit dans son message.
- S'il manque une information à remplir, la demander avant de commencer.
- Ne jamais lancer un prompt de ce fichier sans demande.
- Si un prompt contredit `CLAUDE.md` ou une décision plus récente, le signaler.

## Ajouter un prompt

1. Ajouter une ligne dans le tableau, avec le numéro suivant.
2. Ajouter une section en bas du fichier : à quoi il sert, ce qu'on obtient, puis le texte.
3. Mettre entre [crochets] ce qui change à chaque fois.
4. Ne pas y écrire de prix, de chances ou de revenus : ils changent, et Claude les lit dans le projet.

---

## PR-001 — Créatures d'une zone

- **À quoi il sert :** imaginer puis ajouter les 5 créatures d'une zone.
- **Ce qu'on obtient :** d'abord des propositions à valider, puis des images à valider, et enfin les créatures dans le jeu.
- **Déjà utilisé pour :** le Désert (zone 2), dans sa première version.

```text
# GREEDRUSH — Créatures d'une nouvelle zone

NUMÉRO DE LA ZONE : [ex. 3]
NOM DE LA ZONE : [ex. Terres volcaniques]
BIOME ET AMBIANCE : [quelques mots, ou « à toi de proposer »]
ILLUSTRATIONS : [nom du fichier dans Illustrations/, ou « aucune »]

## 1. Avant de commencer
- Lis CLAUDE.md en entier et respecte-le. Ne le modifie jamais.
- Fais un git pull, puis lis PROGRESSION.md.
- Examine le système de créatures actuel, les créatures et les gardiens
  déjà créés, et le décor de cette zone s'il est construit.
- Vérifie les vraies API de Lihfolk. N'invente rien.
- Cette première phase est une analyse. Ne modifie aucun fichier, script,
  objet ou configuration avant mon accord explicite.

## 2. Source de vérité
- Le projet actuel est la seule source de vérité pour les valeurs et les
  règles : raretés, chances, tailles, revenus, multiplicateur de la zone,
  rencontres, capture, sac, enclos, prix, réserve, sauvegarde.
- Retrouve ces valeurs dans le projet et présente-les. N'en change aucune
  sans mon accord.
- Si une valeur est introuvable ou contradictoire, signale-le.
- Mes décisions les plus récentes passent avant les anciennes.

## 3. Réutilisation
- Réutilise tous les systèmes qui fonctionnent. Pas de sac, d'inventaire,
  d'enclos, de réserve ou de sauvegarde propre à une zone.
- Le revenu dépend de la zone d'origine de la créature, pas de la zone où
  se trouve le joueur.
- Ne développe que ce qui manque vraiment. Signale les bugs connus qui
  pourraient toucher les nouvelles créatures.
- Les créatures déjà possédées par les joueurs doivent rester intactes.

## 4. Conception des créatures
- Une créature par rareté existante, donc cinq si la structure n'a pas
  changé. Pas de nouvelle rareté sans mon accord.
- Si des illustrations sont fournies, sois-y fidèle. Sinon, imagine tout
  librement : formes, matières, couleurs, détails et noms.
- Style : celui des créatures déjà dans le jeu et de mes dernières décisions
  artistiques (cubique, coloré, lisible, sans contour noir ni cel shading).
- Créatures originales, dans l'esprit des fakemon, sans copier une créature
  existante.
- Chaque créature a une silhouette, une anatomie et un détail mémorable qui
  lui sont propres. Ne recolore pas les créatures d'une autre zone.
- Les cinq partagent des matières et des couleurs qui donnent son identité
  au biome.
- La richesse du design augmente avec la rareté, pas seulement la taille.
  L'épique et la légendaire sont nettement plus impressionnantes.
- Prévois des éléments qui pourront inspirer le gardien de la zone, sans le
  concevoir maintenant.
- Pas d'animations élaborées, d'effets, de sons ou de nouvelle interface.

## 5. Ce que tu me présentes
A. État actuel : systèmes réutilisables et valeurs réelles.
B. Les créatures, chacune avec : nom provisoire, rareté, concept, silhouette,
   anatomie, matériaux, couleurs, détail reconnaissable, justification de la
   rareté, lien avec le biome.
C. Cohérence entre elles, et différences avec les zones précédentes.
D. Intégration, gestion de la zone d'origine et éléments manquants.
E. Risques techniques, économiques et de sauvegarde.
F. Plan d'implémentation.
G. Questions et décisions, avec ta recommandation.
Puis attends ma validation. Ne décide rien d'important à ma place.

## 6. Après ma validation
1. Modélise les créatures, aussi détaillées que celles du Désert, et montre-moi
   les images avec le contour de rareté.
2. Après mon accord sur les images, ajoute-les à la zone.
3. Teste l'apparition, la capture, le sac, l'enclos, les revenus, la
   sauvegarde et les créatures des autres zones. Ne déclare jamais réussi un
   test non effectué.
4. Mets à jour PROGRESSION.md, crée l'audit dans AUDITS/, puis fais le commit
   et le push selon CLAUDE.md.
5. Attends mon accord avant de passer au gardien de la zone, qui s'inspirera
   de ces créatures.
```

---

## PR-002 — Gardien d'une zone

- **À quoi il sert :** créer l'apparence du gardien d'une zone, inspirée de ses créatures.
- **Ce qu'on obtient :** le gardien dans le jeu, testé en course, et des images pour donner son avis.
- **Déjà utilisé pour :** rien encore. Il reprend la méthode des gardiens de la Forêt et du Désert.

```text
# GREEDRUSH — Gardien d'une zone

NUMÉRO DE LA ZONE : [ex. 3]
NOM DU GARDIEN : [ex. Colosse incandescent, ou « à toi de proposer »]
ILLUSTRATIONS : [nom du fichier dans Illustrations/, ou « aucune »]

## 1. Avant de commencer
- Lis CLAUDE.md en entier et respecte-le. Ne le modifie jamais.
- Fais un git pull, puis lis PROGRESSION.md et la tâche P-001 de PATCH.md.
- Les créatures de cette zone doivent déjà être dans le jeu. Sinon,
  arrête-toi et dis-le-moi.

## 2. Conception
- Inspire-toi des créatures de la zone : formes, matières, couleurs, lueurs.
  Chacune doit se retrouver dans le gardien.
- Il doit être gigantesque, menaçant et reconnaissable tout de suite, et ne
  ressembler à aucun gardien déjà créé.
- Style : cubique, coloré, lisible, sans contour noir ni cel shading.
- Soigne d'abord ce que le joueur voit en course : la tête, les avant-bras
  et les mains.

## 3. À ne pas changer
- Le squelette commun, la marche rampante et les règles de poursuite
  (distances, vitesses, capture).
- Respecte les limites écrites au début de GuardianSkins.luau. Utilise le
  moins de blocs possible, pour les téléphones.

## 4. Tests dans une vraie course
- Changement de gardien à l'entrée et à la sortie de la zone.
- Gardien à 1 m et à 4 m, au centre, sur une voie du bord et dans la
  bifurcation de la zone : visage lisible et voies visibles.
- Ne déclare jamais réussi un test non effectué.

## 5. À la fin
1. Mets à jour PROGRESSION.md et PATCH.md, crée l'audit dans AUDITS/, puis
   fais le commit et le push selon CLAUDE.md.
2. Montre-moi les images, et attends mon avis avant la zone suivante.
```
