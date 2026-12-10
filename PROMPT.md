# GREEDRUSH — Prompts prêts à l'emploi

Des demandes déjà écrites, à réutiliser pour avancer plus vite.

## Quel prompt choisir ?

| N° | Je veux… | À remplir | Quand |
|---|---|---|---|
| [PR-001](#pr-001--créatures-dune-zone) | Créer les 5 créatures d'une zone | Zone, nom, ambiance, illustrations | En premier, pour chaque nouvelle zone |
| [PR-002](#pr-002--gardien-dune-zone) | Créer le gardien d'une zone | Zone, nom, illustrations | Après les créatures de la zone |
| [PR-003](#pr-003--zone-6--forêt-montagneuse) | Créer la zone 6, Forêt montagneuse | Rien | Fait ; reste le test sur un vrai téléphone |
| [PR-004](#pr-004--zone-7--montagnes-enneigées) | Créer la zone 7, Montagnes enneigées | Rien | Fait : décor, créatures et gardien |
| [PR-005](#pr-005--zone-8--royaume-de-glace) | Créer la zone 8, Royaume de glace | Rien | Fait : décor, créatures et gardien |
| [PR-006](#pr-006--zone-9--ruines-dégelées) | Créer la zone 9, Ruines dégelées | Rien | Fait : décor, créatures et gardien |
| [PR-007](#pr-007--zone-10--jungle-antique) | Créer la zone 10, Jungle antique | Rien | Décor fait ; reste les créatures et le gardien |

## Où en sont les zones ?

| Zone | Décor et obstacles | Embellissement (Aik4ya) | Créatures | Gardien |
|---|---|---|---|---|
| 1 à 5 | Faits | — | Faites et animées | Faits et animés |
| 6, Forêt montagneuse | Faits (IMP-117) | Fait (IMP-128) | Faites et animées (IMP-129) | Fait et animé (IMP-130) |
| 7, Montagnes enneigées | Faits (IMP-127) | Fait (IMP-142) | Faites et animées (IMP-144) | Fait et animé (IMP-146) |
| 8, Royaume de glace | Faits (IMP-131) | Fait (IMP-143) | Faites et animées (IMP-150) | Fait et animé (IMP-151) |
| 9, Ruines dégelées | Faits (IMP-132) | Fait (IMP-154) | Faites et animées (IMP-157) | Fait et animé (IMP-158) |
| 10, Jungle antique | Faits (IMP-134) | À faire | À faire, après l'embellissement | À faire, après les créatures |

## Comment s'en servir ?

**Le plus rapide :** donner à Claude le numéro et les informations à remplir. Pas besoin de copier le texte.

> Utilise PR-001 pour la zone 3, Terres volcaniques. Ambiance : à toi de proposer. Illustrations : aucune.

**Ou bien :** copier le bloc de texte, remplir les lignes du début, puis l'envoyer.

## Pour Claude

- Quand un numéro PR est cité, lire ce prompt en entier et le suivre comme si le propriétaire l'avait écrit dans son message.
- S'il manque une information à remplir, la demander avant de commencer.
- Ne jamais lancer un prompt de ce fichier sans demande.
- Dès qu'une partie d'une zone est finie (décor, embellissement, créatures, gardien), mettre à jour ce fichier dans le même commit : le tableau « Où en sont les zones ? » et la ligne « Déjà utilisé pour » du prompt (demande du propriétaire du 2026-12-08).
- Si un prompt contredit `CLAUDE.md` ou une décision plus récente, le signaler.

## Ajouter un prompt

1. Ajouter une ligne dans le tableau, avec le numéro suivant.
2. Ajouter une section en bas du fichier : à quoi il sert, ce qu'on obtient, puis le texte.
3. Mettre entre [crochets] ce qui change à chaque fois.
4. Ne pas y écrire de prix, de chances ou de revenus : ils changent, et Claude les lit dans le projet.

---

## PR-001 — Créatures d'une zone

- **À quoi il sert :** imaginer puis ajouter les 5 créatures d'une zone.
- **Ce qu'on obtient :** d'abord des propositions à valider, puis des images à valider, et enfin les créatures dans le jeu, avec leur squelette et leurs animations.
- **Déjà utilisé pour :** le Désert (zone 2), dans sa première version, les Terres volcaniques (zone 3), le Désert de cendres (zone 4), les Hautes terres rocheuses (zone 5), la Forêt montagneuse (zone 6), les Montagnes enneigées (zone 7), le Royaume de glace (zone 8) et les Ruines dégelées (zone 9).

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
- Pas d'effets, de sons ou de nouvelle interface.
- Dès la conception, découpe les membres en blocs séparés aux articulations
  que le squelette devra plier, et pense à la façon dont la créature bouge
  (voir la partie 6).

## 5. Ce que tu me présentes
A. État actuel : systèmes réutilisables et valeurs réelles.
B. Les créatures, chacune avec : nom provisoire, rareté, concept, silhouette,
   anatomie, matériaux, couleurs, détail reconnaissable, justification de la
   rareté, lien avec le biome, idée de repos et de marche. Pour l'épique et
   la légendaire, ajoute leur geste spectaculaire.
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
3. Crée le squelette de chaque créature dans CreatureBones, sans me le
   redemander :
   - épique et légendaire : le plus d'os possible (colonne, cou, mâchoire,
     yeux, doigts, queue, ailes, plumes, accessoires...) ;
   - commune, peu commune et rare : le strict nécessaire (corps, tête,
     membres, et ce qui doit vraiment bouger).
   Construis chaque version articulée avec CreatureRig et mets-la en pose :
   même aspect au repos, aucun os vide, aucun bloc oublié ou détaché. Donne
   le nombre d'os de chacune dans l'audit.
4. Anime les cinq créatures avec le système existant (CreatureAnimator), sans
   me le redemander :
   - toutes : un repos et une marche propres à l'espèce, jamais un mouvement
     recopié d'une autre créature ;
   - commune, peu commune et rare : simples et expressifs, dans
     CreatureMotion ;
   - épique et légendaire : dans GrandMotion, avec en plus un geste
     spectaculaire qui utilise leurs nombreux os et raconte leur identité ;
   - rien ne se détache, ne traverse le corps ou ne s'enfonce dans le sol ;
   - garde les limites de créatures animées en même temps, pour les
     téléphones.
   Vérifie-les dans l'enclos et sur le parcours, puis montre-moi une vidéo et
   attends mon avis sur le style.
5. Teste l'apparition, la capture, le sac, l'enclos, les revenus, la
   sauvegarde et les créatures des autres zones. Ne déclare jamais réussi un
   test non effectué.
6. Mets à jour PROGRESSION.md et PROMPT.md, crée l'audit dans AUDITS/, puis
   fais le commit et le push selon CLAUDE.md.
7. Attends mon accord avant de passer au gardien de la zone, qui s'inspirera
   de ces créatures.
```

---

## PR-002 — Gardien d'une zone

- **À quoi il sert :** créer l'apparence et les animations du gardien d'une zone, inspirées de ses créatures.
- **Ce qu'on obtient :** le gardien animé dans le jeu, sa scène de capture, testés en course, avec des images et une vidéo pour donner son avis.
- **Déjà utilisé pour :** les Terres volcaniques (zone 3), le Désert de cendres (zone 4), les Hautes terres rocheuses (zone 5), la Forêt montagneuse (zone 6), les Montagnes enneigées (zone 7), le Royaume de glace (zone 8) et les Ruines dégelées (zone 9). Il reprend la méthode des gardiens de la Forêt et du Désert.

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
- Mets la partie lumineuse des yeux dans `Eyes` (GuardianSkins) : elle devient
  rouge toute seule en NO MERCY. Vérifie qu'ils se lisent bien en rouge.

- Dès la conception, découpe la mâchoire, les sourcils, les pupilles, les
  doigts et les ornements en blocs séparés, pour pouvoir les animer.

## 3. Squelette et animations
- Ajoute ses os détaillés dans GuardianBones, presque autant que possible,
  comme ceux des gardiens déjà animés : mâchoire, sourcils, pupilles, chaque
  phalange, ornements, queue... Aucun os vide, aucun bloc détaché. Donne le
  nombre d'os dans l'audit.
- En course : la gueule, les yeux, les doigts et les ornements vivent, sans
  gêner la vue des voies.
- Capture : donne-lui sa propre prise et son propre dernier geste dans
  CaptureScene, inspirés de sa zone et différents des autres gardiens. Garde
  le déroulé commun et sa durée : il se dresse et rugit, saisit le joueur, le
  soulève, fait son dernier geste.

## 4. À ne pas changer
- Les 13 os communs, la marche rampante et les règles de poursuite
  (distances, vitesses, moment de la capture).
- Respecte les limites écrites au début de GuardianSkins.luau. Utilise le
  moins de blocs possible, pour les téléphones.

## 5. Tests dans une vraie course
- Changement de gardien à l'entrée et à la sortie de la zone.
- Gardien à 1 m et à 4 m, au centre, sur une voie du bord et dans la
  bifurcation de la zone : visage lisible et voies visibles.
- Une vraie capture dans la zone, en course normale et en NO MERCY : scène
  complète, yeux rouges en NO MERCY, retour au hub.
- Ne déclare jamais réussi un test non effectué.

## 6. À la fin
1. Mets à jour PROGRESSION.md, PATCH.md et PROMPT.md, crée l'audit dans
   AUDITS/, puis fais le commit et le push selon CLAUDE.md.
2. Montre-moi les images et une vidéo de la course et de la capture, et attends mon avis avant la zone suivante.
```

---

## PR-003 — Zone 6 : Forêt montagneuse

- **À quoi il sert :** donner l'identité de la zone 6, sur laquelle se basent ses 5 créatures et son gardien.
- **Comment l'utiliser :** dire « lance la zone 6 ». Claude construit d'abord un décor de base avec ses obstacles, puis suit PR-001 (créatures) et PR-002 (gardien), avec ce texte comme ambiance (ordre validé par le propriétaire le 2026-12-08). Les validations de ces deux prompts restent valables.
- **Déjà utilisé pour :** décor et obstacles (IMP-117), embellissement par Aik4ya (IMP-128), créatures (IMP-129), gardien (IMP-130).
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

---

## PR-004 — Zone 7 : Montagnes enneigées

- **À quoi il sert :** créer la zone 7 : son décor et ses obstacles, puis ses 5 créatures et son gardien. Le collègue du propriétaire embellit le décor ensuite.
- **Comment l'utiliser :** dire « lance la zone 7 ». Claude construit d'abord la zone, puis suit PR-001 (créatures) et PR-002 (gardien), avec ce texte comme ambiance. Les validations de ces deux prompts restent valables.
- **Déjà utilisé pour :** décor et obstacles (IMP-127), embellissement par Aik4ya (IMP-142), créatures (IMP-144), gardien (IMP-146).
- **À savoir :** La partie 7 demande aussi du cel shading et des textures peintes à la main. Ne pas en tenir compte : ni contour noir ni cel shading (décisions du propriétaire des 2026-12-06 et 2026-12-08), et le style cubique aux textures discrètes de `CLAUDE.md`.

```text
# GREEDRUSH — CRÉATION DE LA ZONE 7 : MONTAGNES ENNEIGÉES

## 1. Objectif

Créer la zone 7 de GREEDRUSH : **les Montagnes enneigées**.

Cette description définit l'identité environnementale et artistique de la zone. Elle doit servir de référence pour sa création ainsi que pour les 5 créatures et le gardien associés.

## 2. Méthode de création et répartition du travail

**C'est toi, Claude, qui dois créer intégralement cette zone, exactement comme tu as créé les zones précédentes.**

Je souhaite que tu reprennes la même méthode de travail, les mêmes systèmes, les mêmes structures et les mêmes conventions que ceux que tu as utilisés pour créer les zones précédentes.

- Tu es responsable de la création initiale de l'environnement de cette zone.
- Tu dois créer toi-même les éléments nécessaires à son environnement, en respectant les méthodes déjà utilisées dans le projet.
- Tu dois garantir que la zone fonctionne correctement et s'intègre à la progression existante de GREEDRUSH.
- Ne crée pas une nouvelle architecture ou un nouveau système de génération si les systèmes existants peuvent être réutilisés.
- Ne cherche pas à réaliser une version définitive ou extrêmement détaillée de l'environnement.

**Intervention de mon collègue :**

Une fois que tu auras terminé la création de la zone, mon collègue interviendra dans un second temps pour améliorer, enrichir et embellir l'environnement que tu auras créé.

Il ne doit donc pas être considéré comme le responsable de la création initiale de la zone. Cette responsabilité t'appartient entièrement.

Ton objectif est de livrer une première version fonctionnelle, cohérente et suffisamment aboutie visuellement pour que mon collègue puisse ensuite travailler dessus et l'améliorer.

Concentre-toi sur les fondamentaux, l'identité visuelle et la cohérence générale du biome, sans consacrer inutilement du temps à des détails décoratifs très poussés.

## 3. Identité générale du biome

Les Montagnes enneigées constituent une immense région montagneuse sauvage et glaciale.

L'environnement est dominé par de grandes montagnes recouvertes de neige, des vallées gelées et des forêts de sapins.

La zone doit transmettre une sensation de froid intense, de nature sauvage et de conditions climatiques difficiles.

Elle possède également quelques éléments fantastiques naturels qui lui donnent une identité propre à l'univers de GREEDRUSH.

## 4. Caractéristiques fondamentales

### Relief
- Grandes montagnes aux sommets enneigés.
- Vallées glacées.
- Reliefs montagneux variés.
- Sommets exposés aux vents et aux tempêtes.
- Quelques glaciers et formations rocheuses recouvertes de neige.

### Végétation
- Forêts de sapins relativement denses dans les vallées.
- Sapins recouverts de neige.
- Végétation beaucoup plus clairsemée sur les sommets.
- Quelques plantes hivernales aux formes inhabituelles.
- Arbres présentant parfois des formes étranges et fantastiques.

### Eau
- Lacs gelés.
- Rivières partiellement prises dans la glace.
- Cascades entièrement ou partiellement figées.
- Formations de glace naturelles autour des cours d'eau.

### Éléments fantastiques
- Quelques plantes hivernales inhabituelles.
- Arbres aux formes mystérieuses.
- Phénomènes naturels étranges liés au froid et aux tempêtes.
- Quelques détails fantastiques intégrés naturellement à l'environnement.

Attention à conserver une identité principalement montagneuse et hivernale. Les éléments fantastiques doivent enrichir le biome sans le transformer en royaume de glace magique : cette identité sera réservée à la zone 8.

## 5. Palette de couleurs

Couleurs dominantes :
- Blanc neige.
- Bleu glacier.
- Bleu profond.
- Vert sapin.

Les nuances de gris et quelques couleurs secondaires peuvent être utilisées pour les rochers et les éléments naturels.

L'ensemble doit rester froid et hivernal.

## 6. Ambiance et éclairage

La zone est constamment balayée par des tempêtes de neige.

- Ciel couvert.
- Lumière froide et diffuse.
- Vent puissant.
- Neige emportée dans l'air.
- Atmosphère hivernale sauvage.
- Visibilité pouvant être légèrement réduite par les chutes de neige, sans nuire à la lisibilité du parcours.

Éviter une ambiance ensoleillée ou chaleureuse.

## 7. Direction artistique

Respecter la direction artistique générale de GREEDRUSH :

- Univers fantastique cartoon 3D.
- Formes stylisées et expressives.
- Textures peintes à la main avec des détails illustrés.
- Cel shading.
- Couleurs lisibles et visuellement attractives.
- Modèles cohérents avec l'univers et les proportions de GREEDRUSH.

Ne pas ajouter de contours noirs comme contrainte artistique.

## 8. Cohérence avec les créatures et le gardien

Les 5 créatures et le gardien de cette zone doivent être directement inspirés de l'identité du biome.

Ils peuvent notamment reprendre :
- Les formes des sapins enneigés.
- Les matériaux et textures de la neige et de la glace.
- Les rochers et formations montagneuses.
- Les plantes hivernales fantastiques.
- Les phénomènes naturels liés au froid et aux tempêtes.

Ne te contente pas de donner une apparence blanche et bleue aux créations. Leur anatomie, leurs matériaux, leurs motifs et leurs détails doivent véritablement évoquer les Montagnes enneigées.

Le gardien doit lui aussi avoir une identité propre à cette zone tout en respectant les contraintes structurelles et fonctionnelles communes aux gardiens de GREEDRUSH.

## 9. Cohérence avec les autres zones

Cette zone est la septième étape de progression de GREEDRUSH.

Elle doit :
- Se distinguer clairement de la Forêt montagneuse de la zone 6.
- Introduire un environnement hivernal sauvage et enneigé.
- Conserver quelques éléments fantastiques naturels.
- Préparer progressivement la transition vers le Royaume de glace de la zone 8.

**Important :** ne pas anticiper les caractéristiques du Royaume de glace. Les Montagnes enneigées doivent rester un biome montagneux hivernal, tandis que la zone suivante aura une identité davantage centrée sur la glace et son univers fantastique.

## 10. Résultat attendu

Tu dois livrer toi-même la création initiale complète de la zone 7, en reprenant la même méthode que pour les zones précédentes.

Mon collègue interviendra uniquement après ton travail pour améliorer et embellir l'environnement que tu auras créé.

**Identité à retenir : une immense région montagneuse sauvage et glaciale, où les forêts de sapins occupent les vallées tandis que les sommets sont balayés par des tempêtes de neige. Quelques éléments naturels fantastiques viennent donner au biome une identité particulière.**
```

---

## PR-005 — Zone 8 : Royaume de glace

- **À quoi il sert :** créer la zone 8 : son décor et ses obstacles, puis ses 5 créatures et son gardien. Le collègue du propriétaire embellit le décor ensuite.
- **Comment l'utiliser :** dire « lance la zone 8 ». Claude construit d'abord la zone, puis suit PR-001 (créatures) et PR-002 (gardien), avec ce texte comme ambiance. Les validations de ces deux prompts restent valables.
- **Déjà utilisé pour :** décor et obstacles (IMP-131), embellissement par Aik4ya (IMP-143), créatures (IMP-150), gardien (IMP-151).
- **À savoir :** La partie 7 demande du cel shading et des textures peintes à la main. Ne pas en tenir compte : ni contour noir ni cel shading (décisions du propriétaire des 2026-12-06 et 2026-12-08), et le style cubique aux textures discrètes de `CLAUDE.md`.

```text
# GREEDRUSH — CRÉATION DE LA ZONE 8 : ROYAUME DE GLACE

## 1. Objectif

Créer la zone 8 de GREEDRUSH : **le Royaume de glace**.

Cette description définit l'identité environnementale et artistique de la zone. Elle doit servir de référence pour sa création ainsi que pour les 5 créatures et le gardien associés.

## 2. Méthode de création et répartition du travail

**C'est toi, Claude, qui dois créer intégralement cette zone, exactement comme tu as créé les zones précédentes.**

Je souhaite que tu reprennes la même méthode de travail, les mêmes systèmes, les mêmes structures et les mêmes conventions que ceux que tu as utilisés pour créer les zones précédentes.

- Tu es responsable de la création initiale de l'environnement de cette zone.
- Tu dois créer toi-même les éléments nécessaires à son environnement, en respectant les méthodes déjà utilisées dans le projet.
- Tu dois garantir que la zone fonctionne correctement et s'intègre à la progression existante de GREEDRUSH.
- Ne crée pas une nouvelle architecture ou un nouveau système de génération si les systèmes existants peuvent être réutilisés.
- Ne cherche pas à réaliser une version définitive ou extrêmement détaillée de l'environnement.

**Intervention de mon collègue :**

Une fois que tu auras terminé la création de la zone, mon collègue interviendra dans un second temps pour améliorer, enrichir et embellir l'environnement que tu auras créé.

Il ne doit donc pas être considéré comme le responsable de la création initiale de la zone. Cette responsabilité t'appartient entièrement.

Ton objectif est de livrer une première version fonctionnelle, cohérente et suffisamment aboutie visuellement pour que mon collègue puisse ensuite travailler dessus et l'améliorer.

Concentre-toi sur les fondamentaux, l'identité visuelle et la cohérence générale du biome, sans consacrer inutilement du temps à des détails décoratifs très poussés.

## 3. Identité générale du biome

Le Royaume de glace est un ancien royaume monumental entièrement construit autour de la glace.

Il donne l'impression d'avoir autrefois accueilli une civilisation puissante, dont les palais, les bâtiments et les infrastructures sont restés intacts.

Cependant, une mystérieuse magie temporelle a figé l'intégralité du royaume dans le temps.

L'environnement doit donner l'impression que le temps s'est arrêté au milieu de la vie quotidienne de cette ancienne civilisation.

La zone doit être majestueuse, mystérieuse et surnaturelle.

Elle doit se distinguer clairement des Montagnes enneigées de la zone 7 : ici, l'environnement n'est plus principalement naturel, mais dominé par une ancienne architecture monumentale.

## 4. Caractéristiques fondamentales

### Relief
- Grandes plaines gelées.
- Montagnes de glace.
- Immenses glaciers.
- Espaces suffisamment vastes pour mettre en valeur les constructions monumentales du royaume.

### Architecture
- Palais de glace gigantesques.
- Murailles épaisses et imposantes.
- Immenses colonnes de glace.
- Grandes portes monumentales.
- Tours massives dominant le paysage.
- Ponts et escaliers gelés.
- Structures architecturales évoquant une ancienne civilisation puissante.

L'architecture doit être immédiatement reconnaissable et donner une impression de grandeur.

### Magie temporelle
La particularité principale du royaume est sa magie temporelle.

- Objets suspendus dans les airs.
- Éléments architecturaux figés dans des positions impossibles.
- Phénomènes donnant l'impression que le temps s'est arrêté.
- Certains éléments du décor semblent avoir été immobilisés au moment précis où la magie a frappé le royaume.

La magie temporelle doit être un élément central de l'identité de la zone, et pas simplement un détail décoratif.

### État du royaume
- Le royaume est intact dans son ensemble.
- Les bâtiments ne sont pas principalement détruits ou abandonnés.
- La civilisation semble avoir été figée instantanément.
- L'environnement conserve l'impression d'un royaume qui existait autrefois normalement.

## 5. Palette de couleurs

Couleurs dominantes :
- Blanc lumineux.
- Bleu glacier.
- Cyan.
- Bleu profond.

Quelques touches de violet peuvent être utilisées pour représenter les manifestations de la magie temporelle.

L'ensemble doit évoquer un royaume entièrement dominé par la glace et une magie ancienne.

## 6. Ambiance et éclairage

L'ambiance doit être majestueuse, mystérieuse et surnaturelle.

- Éclairage froid.
- Reflets bleutés sur les structures de glace.
- Atmosphère légèrement magique.
- Impression de silence et d'immobilité.
- Les constructions monumentales doivent rester bien visibles et lisibles.

Éviter de donner l'impression d'une simple tempête de neige comme dans la zone 7.

## 7. Direction artistique

Respecter la direction artistique générale de GREEDRUSH :

- Univers fantastique cartoon 3D.
- Formes stylisées et expressives.
- Textures peintes à la main avec des détails illustrés.
- Cel shading.
- Couleurs lisibles et visuellement attractives.
- Modèles cohérents avec l'univers et les proportions de GREEDRUSH.

## 8. Cohérence avec les créatures et le gardien

Les 5 créatures et le gardien de cette zone doivent être directement inspirés de l'identité du biome.

Ils peuvent notamment reprendre :
- Les formes des palais et des architectures monumentales.
- Les matériaux et textures de glace.
- Les colonnes et structures cristallines.
- Les phénomènes liés à la magie temporelle.
- Les éléments figés dans le temps.

Ne te contente pas de donner une apparence blanche et bleue aux créations. Leur anatomie, leurs matériaux, leurs motifs et leurs détails doivent véritablement évoquer le Royaume de glace.

La magie temporelle peut également influencer leur apparence, avec des éléments visuellement suspendus, des formes figées ou des détails évoquant une distorsion du temps.

Le gardien doit lui aussi avoir une identité propre à cette zone tout en respectant les contraintes structurelles et fonctionnelles communes aux gardiens de GREEDRUSH.

## 9. Cohérence avec les autres zones

Cette zone est la huitième étape de progression de GREEDRUSH.

Elle doit :
- Se distinguer clairement des Montagnes enneigées de la zone 7.
- Introduire un environnement architectural monumental.
- Donner une place centrale à la glace et à la magie temporelle.
- Préparer progressivement la transition vers les Ruines dégelées de la zone 9.

Ne pas anticiper les caractéristiques des zones suivantes.

## 10. Résultat attendu

Tu dois livrer toi-même la création initiale complète de la zone 8, en reprenant la même méthode que pour les zones précédentes.

Mon collègue interviendra uniquement après ton travail pour améliorer et embellir l'environnement que tu auras créé.

**Identité à retenir : un ancien royaume monumental entièrement construit autour de la glace, dont la civilisation et les structures ont été figées dans le temps par une mystérieuse magie temporelle.**
```

---

## PR-006 — Zone 9 : Ruines dégelées

- **À quoi il sert :** créer la zone 9 : son décor et ses obstacles. Le collègue du propriétaire embellit le décor ensuite.
- **Comment l'utiliser :** dire « lance la zone 9 ». Claude construit d'abord la zone, puis suit PR-001 (créatures) et PR-002 (gardien), avec ce texte comme ambiance. Les validations de ces deux prompts restent valables.
- **Déjà utilisé pour :** décor et obstacles (IMP-132), embellissement par Aik4ya (IMP-154), créatures (IMP-157), gardien (IMP-158).
- **À savoir :** La partie 7 demande du cel shading et des textures peintes à la main. Ne pas en tenir compte : ni contour noir ni cel shading (décisions du propriétaire des 2026-12-06 et 2026-12-08), et le style cubique aux textures discrètes de `CLAUDE.md`.

```text
# GREEDRUSH — CRÉATION DE LA ZONE 9 : RUINES DÉGELÉES

## 1. Objectif

Créer la zone 9 de GREEDRUSH : **les Ruines dégelées**.

Cette zone représente les vestiges d'une ancienne civilisation fantastique, longtemps ensevelie sous la glace et désormais presque entièrement libérée de celle-ci.

L'objectif est de créer un environnement qui marque une transition visuelle nette avec le Royaume de glace de la zone 8.

Cette description définit uniquement l'identité environnementale et artistique de la zone. Les créatures et le gardien seront conçus séparément à partir de cette identité grâce au prompt spécialisé déjà utilisé dans le projet.

## 2. Méthode de création et répartition du travail

**C'est toi, Claude, qui dois créer intégralement cette zone initiale, exactement comme tu as créé les zones précédentes.**

Je souhaite que tu reprennes la même méthode de travail, les mêmes systèmes, les mêmes structures et les mêmes conventions que ceux que tu as utilisés pour créer les zones précédentes.

- Tu es responsable de la création initiale de l'environnement.
- Tu dois créer toi-même les éléments fondamentaux nécessaires à l'identité de cette zone.
- Tu dois garantir que la zone fonctionne correctement et s'intègre à la progression existante de GREEDRUSH.
- Réutilise les systèmes et méthodes déjà présents dans le projet.
- Ne crée pas une nouvelle architecture ou un nouveau système de génération si les systèmes existants peuvent être réutilisés.
- Ne cherche pas à réaliser une version définitive ou extrêmement détaillée de l'environnement.

### Intervention de mon collègue

Une fois que tu auras terminé la création initiale de la zone, mon collègue interviendra dans un second temps pour améliorer, enrichir et embellir l'environnement que tu auras créé.

Il ne doit donc pas être considéré comme le responsable de la création initiale de la zone. **Cette responsabilité t'appartient entièrement.**

Ton objectif est de livrer une première version fonctionnelle, cohérente et visuellement identifiable, que mon collègue pourra ensuite améliorer.

Concentre-toi sur les fondamentaux, l'identité visuelle et la cohérence générale du biome, sans consacrer inutilement du temps à des détails décoratifs très poussés.

## 3. Identité générale du biome

La zone 9 est une ancienne cité fantastique retrouvée après avoir été longtemps ensevelie sous la glace.

La glace a désormais presque entièrement disparu, laissant apparaître les vestiges d'une civilisation oubliée.

Cette cité possède une architecture fantastique et originale, différente des constructions classiques. Elle doit donner l'impression d'avoir autrefois appartenu à une civilisation avancée et mystérieuse.

Cependant, la cité est aujourd'hui partiellement détruite et abandonnée.

Certains bâtiments sont encore debout, tandis que d'autres se sont effondrés avec le temps.

L'environnement doit principalement être composé de pierres anciennes, de constructions abandonnées et de vestiges architecturaux.

L'identité de cette zone repose sur trois éléments essentiels :
- Une ancienne civilisation fantastique.
- Des ruines partiellement effondrées.
- Une cité désormais dégelée, dont l'histoire a été oubliée.

## 4. Caractéristiques fondamentales

### Architecture

L'architecture doit être fantastique, originale et reconnaissable.

On doit notamment retrouver :
- D'anciens bâtiments en pierre.
- Des tours partiellement détruites.
- De grandes arches anciennes.
- Des colonnes brisées.
- Des structures architecturales originales.
- Des murs fissurés et des morceaux de bâtiments effondrés.
- Des vestiges de rues et d'anciennes constructions.

L'ensemble doit évoquer une ancienne cité qui possédait autrefois une véritable civilisation organisée.

Il faut conserver un équilibre entre les bâtiments encore debout et les structures détruites.

Ne transforme pas toute la zone en un immense champ de décombres : le joueur doit pouvoir reconnaître les vestiges d'une véritable cité.

### État des ruines

La cité est partiellement effondrée.

- Certains bâtiments sont encore relativement bien conservés.
- D'autres sont partiellement détruits.
- Certaines structures sont complètement effondrées.
- Des pierres et fragments architecturaux peuvent être dispersés dans l'environnement.
- Les rues et les anciennes infrastructures doivent rester identifiables.

L'environnement doit donner l'impression que la civilisation a disparu depuis longtemps.

### Glace

**La glace doit être presque totalement absente de cette zone.**

C'est un point très important pour différencier cette zone du Royaume de glace précédent.

- La majorité des surfaces doivent être constituées de pierre et de terre.
- Les bâtiments ne doivent plus être recouverts de glace.
- Les rues et les espaces doivent être largement dégagés.
- Quelques traces de glace peuvent exceptionnellement subsister dans certains recoins, mais elles doivent rester très discrètes.

Ne crée surtout pas une zone enneigée ou glacée.

Le joueur doit immédiatement comprendre qu'il a quitté le Royaume de glace.

### Végétation

La végétation doit rester légère et discrète.

On peut retrouver :
- Quelques petites herbes.
- De petits buissons.
- Des plantes poussant entre les pierres.
- Quelques touches de verdure dans les fissures et les zones abandonnées.

Ne crée pas une végétation abondante.

La cité doit rester principalement minérale et architecturale. Elle ne doit pas donner l'impression d'être envahie par une forêt ou une jungle.

### Magie

Contrairement au Royaume de glace, cette zone ne doit présenter aucune manifestation magique visible.

- Pas de cristaux lumineux.
- Pas de phénomènes temporels.
- Pas de magie glaciale résiduelle.
- Pas d'effets surnaturels visibles.

Il s'agit désormais de vestiges d'une ancienne civilisation, et non d'un royaume encore enchanté.

Le mystère doit provenir de l'histoire oubliée de la cité et de son architecture.

## 5. Palette de couleurs

La palette doit principalement s'inspirer des matériaux anciens.

Couleurs dominantes :
- Gris pierre.
- Brun.
- Ocre.
- Tons de pierre ancienne.
- Quelques touches de vert provenant de la végétation.

Évite les couleurs bleues et cyan dominantes de la zone précédente.

L'ensemble doit donner une impression de pierre ancienne, de bâtiments abandonnés et d'une civilisation disparue.

## 6. Ambiance et éclairage

La zone doit se dérouler en pleine journée.

- Ciel bleu.
- Lumière naturelle et ensoleillée.
- Bonne visibilité sur les bâtiments et les ruines.
- Ombres naturelles.
- Ambiance lumineuse malgré l'ancienneté et l'abandon de la cité.

Il faut éviter une ambiance trop sombre, nocturne ou inquiétante.

Le contraste recherché est celui d'une ancienne cité mystérieuse, mais désormais exposée à la lumière du jour après la disparition de la glace.

## 7. Direction artistique

Respecter la direction artistique générale de GREEDRUSH :

- Univers fantastique cartoon 3D.
- Formes stylisées et expressives.
- Textures peintes à la main avec des détails illustrés.
- Cel shading.
- Couleurs lisibles et visuellement attractives.
- Environnement cohérent avec les proportions et l'identité visuelle générale du jeu.

Les ruines doivent être stylisées et agréables visuellement, sans chercher un réalisme architectural excessif.

## 8. Cohérence avec les créatures et le gardien

Les 5 créatures et le gardien de cette zone seront conçus séparément à l'aide du prompt spécialisé déjà utilisé dans le projet.

Leur conception devra s'inspirer de l'identité environnementale de cette zone.

Ils pourront notamment reprendre :
- Les formes de l'architecture fantastique.
- Les matériaux de pierre ancienne.
- Les motifs des anciennes constructions.
- Les éléments architecturaux brisés.
- L'identité d'une civilisation oubliée.

Ne crée pas toi-même les créatures ou le gardien dans le cadre de ce travail environnemental si leur création relève du prompt spécialisé.

L'environnement doit simplement fournir une identité suffisamment claire pour inspirer leur conception.

## 9. Cohérence avec les autres zones

Cette zone est la neuvième étape de progression de GREEDRUSH.

Elle doit :
- Se distinguer clairement du Royaume de glace de la zone 8.
- Faire disparaître presque totalement la glace.
- Introduire un environnement dominé par les anciennes constructions et les ruines.
- Donner l'impression de découvrir une civilisation oubliée.
- Préparer progressivement la transition vers la Jungle antique de la zone 10.

La transition doit être cohérente : après les ruines dégelées, le joueur pourra progressivement découvrir un environnement plus ancien, naturel et végétal.

Ne commence pas à intégrer massivement la jungle dans cette zone. Cela appartient à la zone suivante.

## 10. Résultat attendu

Tu dois livrer toi-même la création initiale complète de la zone 9, en reprenant exactement la méthode utilisée pour les zones précédentes.

L'environnement doit être fonctionnel, identifiable et cohérent avec l'univers de GREEDRUSH.

Mon collègue interviendra uniquement après ton travail pour améliorer, enrichir et embellir la zone que tu auras créée.

**Identité finale à retenir : une ancienne cité fantastique, partiellement effondrée et longtemps ensevelie sous la glace, désormais presque entièrement dégelée. Ses bâtiments de pierre ancienne, ses tours brisées et ses vestiges architecturaux témoignent de la grandeur d'une civilisation oubliée. La zone est lumineuse, ensoleillée, avec une végétation légère et aucune manifestation magique visible.**
```

---

## PR-007 — Zone 10 : Jungle antique

- **À quoi il sert :** créer la zone 10 : son décor et ses obstacles. Le collègue du propriétaire embellit le décor ensuite.
- **Comment l'utiliser :** dire « lance la zone 10 ». Claude construit d'abord la zone, puis suit PR-001 (créatures) et PR-002 (gardien), avec ce texte comme ambiance. Les validations de ces deux prompts restent valables.
- **Déjà utilisé pour :** décor et obstacles (IMP-134). Restent l'embellissement par Aik4ya, puis les créatures et le gardien.
- **À savoir :** La partie 7 demande du cel shading et des textures peintes à la main. Ne pas en tenir compte : ni contour noir ni cel shading (décisions du propriétaire des 2026-12-06 et 2026-12-08), et le style cubique aux textures discrètes de `CLAUDE.md`.

```text
# GREEDRUSH — CRÉATION DE LA ZONE 10 : JUNGLE ANTIQUE

## 1. Objectif

Créer la zone 10 de GREEDRUSH : **la Jungle antique**.

Cette zone représente une immense jungle tropicale qui a progressivement englouti les vestiges d'une ancienne civilisation.

L'environnement doit être dense, luxuriant, coloré et humide, avec d'immenses temples antiques qui constituent les éléments majeurs du paysage.

Cette description définit l'identité environnementale et artistique de la zone. Elle doit également servir de référence pour inspirer la création des 5 créatures et du gardien associés, qui seront conçus séparément grâce au prompt spécialisé déjà utilisé dans le projet.

## 2. Méthode de création et répartition du travail

**C'est toi, Claude, qui dois créer intégralement cette zone initiale, exactement comme tu as créé les zones précédentes.**

Je souhaite que tu reprennes la même méthode de travail, les mêmes systèmes, les mêmes structures et les mêmes conventions que ceux que tu as utilisés pour créer les zones précédentes.

- Tu es responsable de la création initiale de l'environnement.
- Tu dois créer toi-même les éléments fondamentaux nécessaires à l'identité de cette zone.
- Tu dois garantir que la zone fonctionne correctement et s'intègre à la progression existante de GREEDRUSH.
- Réutilise les systèmes et méthodes déjà présents dans le projet.
- Ne crée pas une nouvelle architecture ou un nouveau système de génération si les systèmes existants peuvent être réutilisés.
- Ne cherche pas à réaliser une version définitive ou extrêmement détaillée de l'environnement.

### Intervention de mon collègue

Une fois que tu auras terminé la création initiale de la zone, mon collègue interviendra dans un second temps pour améliorer, enrichir et embellir l'environnement que tu auras créé.

Il ne doit donc pas être considéré comme le responsable de la création initiale de la zone. **Cette responsabilité t'appartient entièrement.**

Ton objectif est de livrer une première version fonctionnelle, cohérente et visuellement identifiable, que mon collègue pourra ensuite améliorer.

Concentre-toi sur les fondamentaux, l'identité visuelle et la cohérence générale du biome, sans consacrer inutilement du temps à des détails décoratifs très poussés.

## 3. Identité générale du biome

La Jungle antique est une immense jungle tropicale dense et luxuriante, qui a progressivement recouvert les vestiges d'une ancienne civilisation.

L'environnement doit donner l'impression que la nature a repris ses droits sur un territoire autrefois occupé par une civilisation possédant une architecture monumentale.

La végétation est abondante, les arbres sont rapprochés et les feuillages imposants encadrent le paysage.

D'immenses temples antiques, des statues monumentales et de grandes constructions de pierre dominent l'environnement. Ils sont progressivement envahis par les racines, les lianes et les plantes tropicales.

La zone doit être vivante, colorée et visuellement riche, tout en conservant une identité ancienne et mystérieuse.

Les trois éléments essentiels de cette zone sont :
- Une jungle tropicale dense et humide.
- Une végétation exotique particulièrement colorée.
- D'immenses temples antiques engloutis par la nature.

## 4. Caractéristiques fondamentales

### Végétation et densité

La jungle doit être dense.

On doit notamment retrouver :
- De grands arbres tropicaux rapprochés.
- Des feuillages imposants et abondants.
- De grandes plantes tropicales.
- Des lianes suspendues entre les arbres et les constructions.
- Des racines épaisses visibles à la surface du sol.
- Des buissons et des plantes de différentes tailles.
- Une végétation qui encadre fortement l'environnement.

La jungle doit donner l'impression d'être sauvage et luxuriante.

Il faut éviter les grandes zones totalement dégagées qui donneraient l'impression d'une forêt ouverte.

### Eau et humidité

La jungle doit avoir une atmosphère tropicale humide.

On peut retrouver :
- Des flaques d'eau entre les racines.
- De petits marécages peu profonds.
- Des sols boueux et humides.
- Des zones où l'eau s'accumule naturellement.
- Des feuilles et des plantes donnant une impression d'humidité.

L'eau doit rester un élément secondaire du paysage.

Ne transforme pas cette zone en marécage géant ou en région dominée par de grandes rivières.

### Temples antiques et architecture

**Les temples antiques doivent être des éléments majeurs du paysage.**

Ils doivent être suffisamment imposants pour être immédiatement reconnaissables.

On doit notamment retrouver :
- D'immenses temples antiques en pierre.
- De gigantesques escaliers.
- De grandes colonnes anciennes.
- Des statues monumentales.
- Des plateformes et structures surélevées.
- Des façades et constructions anciennes.
- Des éléments architecturaux partiellement détruits ou usés par le temps.

Les temples doivent sembler avoir été construits par une ancienne civilisation particulièrement avancée.

La végétation doit progressivement avoir repris possession de ces constructions :
- Racines épaisses entourant certaines structures.
- Lianes recouvrant les colonnes et les murs.
- Feuillages poussant sur les plateformes.
- Plantes présentes entre les pierres et les escaliers.
- Certaines parties des temples partiellement dissimulées par la végétation.

**La jungle doit sembler s'être construite autour des temples et les avoir progressivement engloutis.**

Les temples ne doivent pas être de simples petits éléments décoratifs placés en arrière-plan. Ils constituent une partie essentielle de l'identité visuelle de cette zone.

Il faut cependant conserver une bonne lisibilité générale de l'environnement.

### Touche fantastique

La jungle doit rester principalement naturelle, mais quelques éléments légèrement fantastiques peuvent apporter de l'originalité.

On peut retrouver :
- Quelques plantes aux formes inhabituelles.
- Des fleurs tropicales particulièrement originales.
- Certains arbres aux silhouettes étranges.
- Quelques végétaux ayant des formes ou des couleurs moins ordinaires.

Cette touche fantastique doit rester subtile.

**Aucun phénomène magique visible ne doit être ajouté.**

Pas de plantes lumineuses magiques, de cristaux enchantés ou d'effets surnaturels.

L'objectif est de créer une jungle tropicale originale, pas une dimension magique.

## 5. Palette de couleurs

La palette doit être riche, tropicale et colorée.

Couleurs dominantes :
- Vert intense.
- Vert clair.
- Vert profond.
- Brun pour les troncs et les racines.
- Gris et brun pierre pour les temples.

Couleurs secondaires :
- Rouge pour certaines fleurs.
- Orange.
- Jaune.
- Quelques autres couleurs tropicales pour varier les plantes et les fleurs.

Les fleurs et les plantes colorées doivent apporter de la diversité sans rendre l'environnement désordonné.

L'ensemble doit être visuellement vivant et immédiatement identifiable comme une jungle tropicale.

## 6. Ambiance et éclairage

La zone doit se dérouler en pleine journée, dans une ambiance tropicale ensoleillée.

- Ciel lumineux.
- Lumière naturelle.
- Rayons de soleil traversant les feuillages.
- Jeux d'ombres naturels sur le sol.
- Reflets lumineux sur les feuilles humides.
- Bonne visibilité générale.

Même si la végétation est dense, l'environnement ne doit pas devenir trop sombre.

L'objectif est de créer une jungle chaleureuse, lumineuse et accueillante, tout en conservant son caractère sauvage.

## 7. Direction artistique

Respecter la direction artistique générale de GREEDRUSH :

- Univers fantastique cartoon 3D.
- Formes stylisées et expressives.
- Textures peintes à la main avec des détails illustrés.
- Cel shading.
- Couleurs lisibles et visuellement attractives.
- Environnement cohérent avec les proportions et l'identité visuelle générale du jeu.

Les arbres, les plantes, les fleurs et les temples doivent être stylisés et facilement reconnaissables.

Éviter un rendu trop réaliste ou trop détaillé qui ne correspondrait pas à l'identité visuelle de GREEDRUSH.

## 8. Cohérence avec les créatures et le gardien

Les 5 créatures et le gardien de cette zone seront conçus séparément à l'aide du prompt spécialisé déjà utilisé dans le projet.

Leur conception devra s'inspirer directement de l'identité environnementale de la Jungle antique.

Ils pourront notamment reprendre :
- Les formes de la végétation tropicale.
- Les plantes et les fleurs colorées.
- Les arbres et les racines.
- Les matériaux des temples antiques.
- Les motifs de l'architecture ancienne.
- L'identité d'une ancienne civilisation recouverte par la jungle.

Leur apparence doit véritablement évoquer ce biome et ne pas se limiter à une simple coloration verte.

Ne crée pas toi-même les créatures ou le gardien dans le cadre de ce travail environnemental si leur création relève du prompt spécialisé.

L'environnement doit simplement fournir une identité suffisamment claire pour inspirer leur conception.

## 9. Cohérence avec les autres zones

Cette zone est la dixième étape de progression de GREEDRUSH.

Elle doit :
- Se distinguer clairement des Ruines dégelées de la zone 9.
- Introduire une végétation tropicale dense et abondante.
- Faire évoluer progressivement l'environnement vers un univers plus naturel.
- Conserver les vestiges d'une ancienne civilisation à travers les temples monumentaux.
- Préparer la transition vers la Jungle profonde de la zone 11.

La zone 9 était principalement composée de constructions anciennes et de ruines exposées à la lumière du jour.

La zone 10 doit représenter une évolution importante : la nature a progressivement recouvert ces constructions et domine désormais le paysage.

Ne commence pas à intégrer les caractéristiques spécifiques de la Jungle profonde de la zone 11.

## 10. Résultat attendu

Tu dois livrer toi-même la création initiale complète de la zone 10, en reprenant exactement la méthode utilisée pour les zones précédentes.

L'environnement doit être fonctionnel, identifiable et cohérent avec l'univers de GREEDRUSH.

Mon collègue interviendra uniquement après ton travail pour améliorer, enrichir et embellir la zone que tu auras créée.

**Identité finale à retenir : une jungle tropicale dense, luxuriante et humide, baignée de soleil, avec une végétation exotique colorée et d'immenses temples antiques progressivement engloutis par la nature. Quelques plantes aux formes inhabituelles apportent une légère touche fantastique, mais l'environnement reste principalement naturel et ne présente aucune manifestation magique visible.**
```
