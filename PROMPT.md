# GREEDRUSH — Prompts prêts à l'emploi

Des demandes déjà écrites, à réutiliser pour avancer plus vite.

## Quel prompt choisir ?

| N° | Je veux… | À remplir | Quand |
|---|---|---|---|
| [PR-001](#pr-001--créatures-dune-zone) | Créer les 5 créatures d'une zone | Zone, nom, ambiance, illustrations | En premier, pour chaque nouvelle zone |
| [PR-002](#pr-002--gardien-dune-zone) | Créer le gardien d'une zone | Zone, nom, illustrations | Après les créatures de la zone |
| [PR-003](#pr-003--zone-6--forêt-montagneuse) | Créer la zone 6, Forêt montagneuse | Rien | Quand le propriétaire lance la zone 6 |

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
- **Déjà utilisé pour :** le Désert (zone 2), dans sa première version, et les Terres volcaniques (zone 3).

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
- **Déjà utilisé pour :** les Terres volcaniques (zone 3). Il reprend la méthode des gardiens de la Forêt et du Désert.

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

---

## PR-003 — Zone 6 : Forêt montagneuse

- **À quoi il sert :** donner l'identité de la zone 6, sur laquelle se basent ses 5 créatures et son gardien.
- **Comment l'utiliser :** dire « lance la zone 6 ». Claude construit d'abord un décor de base avec ses obstacles, puis suit PR-001 (créatures) et PR-002 (gardien), avec ce texte comme ambiance (ordre validé par le propriétaire le 2026-12-08). Les validations de ces deux prompts restent valables.
- **Déjà utilisé pour :** rien encore.
- **À savoir :** la partie 6 demande des contours noirs, du cel shading et des textures peintes à la main. Ne pas en tenir compte : pas de contour noir (confirmé par le propriétaire le 2026-12-08), pas de cel shading (décision du 2026-12-06), et le style cubique aux textures discrètes de `CLAUDE.md`.

```text
# GREEDRUSH — IDENTITÉ DE LA ZONE 6 : FORÊT MONTAGNEUSE

## 1. Objectif

La zone 6 de GREEDRUSH est une Forêt montagneuse fantastique.

Cette description sert de référence environnementale et artistique pour la création des 5 créatures et du gardien de cette zone.

Tu dois utiliser cette identité comme base pour concevoir les créatures et le gardien, afin que leurs apparences soient directement inspirées de l'environnement dans lequel ils vivent.

**Important :** cette description définit la direction artistique et les fondamentaux du biome. Elle ne constitue pas un cahier des charges détaillé pour construire l'intégralité du décor. L'environnement sera ensuite enrichi et embelli séparément.

## 2. Identité générale du biome

La Forêt montagneuse est une région verdoyante et fantastique dans laquelle la végétation, les cristaux et les cours d'eau sont imprégnés d'une mystérieuse énergie cristalline.

L'environnement doit donner l'impression d'une forêt naturelle qui aurait évolué au contact d'une énergie magique.

La zone doit être lumineuse, colorée et accueillante visuellement, tout en conservant une identité fantastique distincte de la première zone, la Forêt verdoyante.

## 3. Caractéristiques fondamentales

### Relief
- Montagnes aux formes douces et verdoyantes.
- Collines couvertes de végétation.
- Vallées naturelles.
- Relief montagneux sans falaises excessivement abruptes.

### Végétation
- Arbres et plantes intégrant naturellement des cristaux.
- Feuillages pouvant présenter des propriétés translucides ou lumineuses.
- Végétation majoritairement verte.
- Quelques éléments végétaux aux formes inhabituelles évoquant l'énergie cristalline.

### Cristaux
- Petits cristaux intégrés naturellement dans les arbres, les plantes et les rochers.
- Quelques grandes formations cristallines dans le paysage.
- Cristaux principalement turquoise et cyan.
- Les cristaux doivent sembler faire partie intégrante de la nature et non être simplement déposés dans le décor.

### Eau
- Rivières et cascades turquoise.
- Eau légèrement lumineuse.
- Petites particules lumineuses présentes à la surface et dans les cours d'eau.
- L'eau semble elle aussi imprégnée de l'énergie cristalline.

## 4. Palette de couleurs

Couleurs dominantes :
- Vert émeraude.
- Vert profond.
- Turquoise.
- Cyan lumineux.

Les couleurs secondaires peuvent inclure quelques nuances naturelles supplémentaires, mais le vert et les teintes cristallines doivent rester immédiatement reconnaissables.

## 5. Ambiance et éclairage

La zone se déroule en pleine journée.

- Ciel lumineux.
- Lumière naturelle abondante.
- Végétation verdoyante.
- Bioluminescence visible même en plein jour.
- Cristaux et plantes diffusant une lumière douce.

Éviter une ambiance nocturne ou trop sombre.

## 6. Direction artistique

Respecter la direction artistique générale de GREEDRUSH :
- Univers fantastique cartoon 3D.
- Formes stylisées et expressives.
- Contours noirs suivant les formes.
- Textures peintes à la main avec des détails illustrés.
- Cel shading.
- Couleurs lisibles et visuellement attractives.

Les créations doivent être originales et ne pas reprendre directement le design de créatures ou personnages issus d'autres licences.

## 7. Ligne directrice pour les créatures et le gardien

Les 5 créatures et le gardien de cette zone doivent être directement inspirés de l'identité du biome.

Ils peuvent notamment reprendre :
- Les formes de végétaux cristallisés.
- Les cristaux turquoise et cyan.
- Les racines et les arbres fantastiques.
- Les particules lumineuses.
- L'énergie mystérieuse présente dans les rivières et la végétation.

Attention : ne pas simplement donner une apparence verte et bleue aux créations. Leur anatomie, leurs matériaux, leurs motifs et leurs détails doivent véritablement évoquer la Forêt montagneuse.

Le gardien doit lui aussi avoir une identité propre à cette zone tout en respectant les contraintes structurelles et fonctionnelles communes aux gardiens de GREEDRUSH.

## 8. Cohérence avec les autres zones

Cette zone est la sixième étape de progression de GREEDRUSH.

Elle doit :
- Se distinguer clairement de la Forêt verdoyante de la zone 1.
- Introduire une identité cristalline et bioluminescente forte.
- Préparer progressivement la transition vers les Montagnes enneigées de la zone 7.

Ne pas anticiper les caractéristiques des zones suivantes.

**Identité à retenir : une forêt montagneuse verdoyante, lumineuse et fantastique, dans laquelle la végétation et les cours d'eau sont imprégnés d'une mystérieuse énergie cristalline.**
```
