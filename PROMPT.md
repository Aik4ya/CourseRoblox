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
| [PR-007](#pr-007--zone-10--jungle-antique) | Créer la zone 10, Jungle antique | Rien | Fait : décor, créatures et gardien |
| [PR-008](#pr-008--boutique-robux--audit-et-conception) | Auditer le projet et concevoir la boutique Robux | Rien | En attente : audit seulement, aucune modification sans accord |
| [PR-009](#pr-009--système-audio) | Créer les musiques et les sons du jeu | Rien | Repris de zéro le 2026-12-12 : musiques du hub et de course en jeu (IMP-222), effets à refaire |
| [PR-010](#pr-010--tutoriel-dintroduction) | Créer le tutoriel des nouveaux joueurs | Rien | 4 parties sur 4 faites, reste le test sur un vrai téléphone |

## Où en sont les zones ?

| Zone | Décor et obstacles | Embellissement (Aik4ya) | Créatures | Gardien |
|---|---|---|---|---|
| 1 à 5 | Faits | — | Faites et animées | Faits et animés |
| 6, Forêt montagneuse | Faits (IMP-117) | Fait (IMP-128) | Faites et animées (IMP-129) | Fait et animé (IMP-130) |
| 7, Montagnes enneigées | Faits (IMP-127) | Fait (IMP-142) | Faites et animées (IMP-144) | Fait et animé (IMP-146) |
| 8, Royaume de glace | Faits (IMP-131) | Fait (IMP-143) | Faites et animées (IMP-150) | Fait et animé (IMP-151) |
| 9, Ruines dégelées | Faits (IMP-132) | Fait (IMP-154) | Faites et animées (IMP-157) | Fait et animé (IMP-158) |
| 10, Jungle antique | Faits (IMP-134), refaits en voxel (IMP-156) | — | Faites et animées (IMP-173) | Fait et animé (IMP-174) |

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
- **Déjà utilisé pour :** le Désert (zone 2), dans sa première version, les Terres volcaniques (zone 3), le Désert de cendres (zone 4), les Hautes terres rocheuses (zone 5), la Forêt montagneuse (zone 6), les Montagnes enneigées (zone 7), le Royaume de glace (zone 8), les Ruines dégelées (zone 9) et la Jungle antique (zone 10).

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
- **Déjà utilisé pour :** les Terres volcaniques (zone 3), le Désert de cendres (zone 4), les Hautes terres rocheuses (zone 5), la Forêt montagneuse (zone 6), les Montagnes enneigées (zone 7), le Royaume de glace (zone 8), les Ruines dégelées (zone 9) et la Jungle antique (zone 10). Il reprend la méthode des gardiens de la Forêt et du Désert.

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
- **Déjà utilisé pour :** décor et obstacles (IMP-134), refaits en voxel (IMP-156) ; créatures (IMP-173), gardien (IMP-174).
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

## PR-008 — Boutique Robux : audit et conception

- **À quoi il sert :** faire l'audit du projet et proposer l'architecture de la boutique Robux. Elle comprend les achats, les cadeaux, les offres spéciales, la fidélité et les déblocages par zone.
- **Comment l'utiliser :** dire « lance la boutique Robux ». Claude analyse seulement. Il ne modifie aucun fichier sans l'accord explicite du propriétaire.
- **Déjà utilisé pour :** rien encore. Enregistré le 2026-12-10, en attente.
- **À savoir :** le propriétaire prépare peut-être un autre prompt à faire passer avant celui-ci.

```text
# GREEDRUSH — Audit et conception de la boutique Robux

Je souhaite maintenant travailler sur la création de la boutique Robux de GREEDRUSH.

Nous avons déjà défini précisément son fonctionnement et ses fonctionnalités. Ton objectif est de réaliser un audit complet du projet, de comprendre l'architecture existante et de me proposer une solution technique cohérente avec le jeu.

## 1. Consignes obligatoires avant de commencer

Avant toute analyse :

1. Lis intégralement le fichier `CLAUDE.md` et respecte toutes ses instructions.
2. Effectue un `git pull` pour récupérer la dernière version du projet.
3. Examine l'architecture actuelle du jeu avant de proposer des changements.
4. Identifie les systèmes déjà existants et les possibilités de les réutiliser.

**ATTENTION : TU NE DOIS MODIFIER AUCUN FICHIER ET NE DOIS COMMENCER AUCUNE IMPLÉMENTATION SANS MON AUTORISATION EXPLICITE.**

Pour cette première intervention, tu dois uniquement analyser, comprendre et préparer une proposition.

## 2. Accès à la boutique depuis l'ATH

Une boutique physique Robux existe déjà dans le hub de GREEDRUSH.

Il ne faut surtout pas en créer une nouvelle ni modifier inutilement son emplacement ou son apparence.

Fonctionnement souhaité :

- Le joueur doit se trouver dans la zone physique précise de cette boutique pour accéder à la boutique Robux.
- Un bouton avec le symbole officiel Robux apparaît dans l'ATH uniquement lorsque le joueur entre dans cette zone.
- Le bouton disparaît lorsqu'il quitte cette zone.
- Si la boutique est ouverte, elle se ferme automatiquement lorsque le joueur quitte la zone.
- Elle se ferme également lorsqu'une course commence.
- Elle se ferme lorsqu'une autre interface principale est ouverte.
- Une seule interface principale peut être ouverte à la fois.

Le bouton Robux doit également comporter :
- Un indicateur visuel lorsqu'une offre spéciale est active.
- Une petite étiquette « OFFRES » pendant les promotions.
- Un effet animé discret et temporaire lorsqu'une nouvelle offre spéciale apparaît.
- Aucun compteur de nouveautés.

La boutique doit être intégrée au système d'interfaces déjà utilisé dans GREEDRUSH.

## 3. Organisation de la boutique

La boutique comporte cinq catégories :

1. Cosmétiques
2. Boosts
3. Avantages
4. Offres spéciales
5. Nouveautés

Les produits pourront être :
- Des articles individuels.
- Des packs regroupant plusieurs articles.
- Des offres spéciales limitées dans le temps.

Les produits pourront être permanents ou temporaires.

Les produits permanents restent acquis après reconnexion. Les produits temporaires et consommables peuvent être achetés plusieurs fois.

Les réductions ne sont autorisées que pendant les offres spéciales. En dehors de ces périodes, chaque produit conserve son prix fixe.

Il n'y a :
- Aucun moteur de recherche.
- Aucun filtre.
- Aucun système de favoris.
- Aucun historique général des achats visible.
- Aucune statistique publique sur les ventes.
- Aucune catégorie « Recommandés ».
- Aucune catégorie d'offres passées.

Les offres spéciales sont indépendantes des événements de gameplay.

### Présentation

La boutique doit reprendre exactement l'identité visuelle et les composants des interfaces Amélioration et Enclos.

Il faut notamment conserver :
- Les mêmes couleurs.
- La même typographie.
- Les mêmes bordures.
- Les mêmes boutons.
- Le même comportement des fonds.
- La même organisation générale de navigation.

La structure doit être adaptée aux catégories de la boutique, sans inventer une nouvelle identité graphique.

La grille des produits doit être responsive :
- PC : 4 produits par ligne.
- Tablette : 3 produits par ligne.
- Mobile : 2 produits par ligne.
- Console : adaptation à l'écran et aux commandes disponibles.

La boutique s'ouvre instantanément, sans animation particulière.

À chaque ouverture, elle revient sur sa page d'accueil, sans conserver la dernière catégorie consultée.

### Cartes des produits

Chaque carte présente :
- Un visuel.
- Le nom du produit.
- Une description courte.
- Le prix en Robux.
- Un compte à rebours lorsqu'une offre spéciale est limitée dans le temps.

Les produits permanents déjà possédés affichent « POSSÉDÉ » et ne peuvent plus être achetés.

Les produits temporaires et consommables restent achetables plusieurs fois.

Les nouveaux produits affichent une indication « NOUVEAU » pendant une durée configurable. Ils sont également regroupés dans la catégorie Nouveautés.

Les produits verrouillés restent visibles avec :
- Leur visuel.
- Leur nom.
- Leur prix.
- Un cadenas.
- Leur condition de déblocage, par exemple « Débloqué à la zone 8 ».

**La progression est obligatoire : aucun joueur ne peut acheter un produit verrouillé avant d'avoir atteint la zone nécessaire, même en dépensant des Robux.**

### Fiches détaillées

Lorsqu'un joueur sélectionne un produit, une fiche détaillée s'ouvre avant tout achat.

Elle reprend le style et les composants des fiches déjà présentes dans GREEDRUSH.

Elle contient :
- Le visuel.
- Le nom.
- La description complète.
- Le prix en Robux.
- Les conditions d'obtention.
- Les limites éventuelles.
- La durée pour les produits temporaires.
- Le bouton d'achat.

Les produits qui peuvent être représentés en 3D doivent proposer un aperçu 3D.

Pour les cosmétiques :
- Prévisualisation sur le personnage du joueur.
- Possibilité de faire tourner le personnage pour observer le cosmétique.
- Aperçu isolé qui ne modifie jamais le véritable personnage ni son inventaire.
- Aucun équipement automatique après achat.

Pour les boosts et avantages qui ne se prêtent pas à une représentation 3D, une simple description suffit.

## 4. Achats Robux

Les achats doivent utiliser exclusivement les systèmes officiels de Roblox.

Lorsqu'un joueur clique sur Acheter :
- Le système de paiement officiel Roblox s'ouvre directement.
- Il n'y a pas de confirmation supplémentaire créée par GREEDRUSH.
- Le produit n'est accordé qu'après validation serveur de la transaction.
- Le joueur reçoit ensuite une notification discrète avec le visuel et le nom du produit acheté.

Le solde Robux du joueur ne doit pas être affiché dans l'interface.

Les achats permanents ne doivent pas être facturés plusieurs fois inutilement.

Pour les packs, il faut étudier la possibilité d'éviter de facturer les éléments que le joueur possède déjà.

Tu dois examiner les différents types de produits Roblox et déterminer la meilleure architecture selon leur fonctionnement :
- Developer Products.
- Game Passes.
- Autres mécanismes officiels pertinents.

Ne pars pas du principe que tous les types d'achats ont les mêmes possibilités.

## 5. Système de cadeaux

Les joueurs peuvent offrir certains produits à d'autres joueurs.

Règles :

- Seuls les cosmétiques et les packs sont éligibles.
- Les boosts, consommables et avantages permanents de gameplay ne sont pas offerts.
- Le destinataire doit être présent dans le même serveur.
- Le joueur sélectionne le destinataire dans une liste des joueurs présents.
- Le paiement se fait via le système officiel Roblox.
- Le produit n'est accordé au destinataire qu'après confirmation serveur de la transaction.
- Le destinataire reçoit une notification avec le nom de l'expéditeur, le nom du produit et son visuel.
- Aucun historique des cadeaux n'est affiché.
- Aucune limite arbitraire de cadeaux n'est prévue.

La sécurité doit néanmoins empêcher les abus, les doublons et les erreurs d'attribution.

**Point technique important :** étudie attentivement les contraintes des API Roblox concernant les cadeaux. Ne suppose pas qu'un Game Pass puisse être transféré d'un compte à un autre.

Il faut notamment étudier :
- La gestion sécurisée du destinataire.
- L'association entre paiement et cadeau.
- Le traitement des reçus.
- Les achats interrompus.
- Les déconnexions pendant une transaction.
- La prévention des doubles attributions.
- Les éventuelles limites imposées par Roblox.

Si une fonctionnalité n'est pas réalisable de manière fiable avec les API officielles, explique-le et propose une alternative.

## 6. Offres spéciales

Les offres spéciales doivent :
- Être limitées dans le temps, jamais en quantité.
- Tourner automatiquement.
- Avoir des dates de début et de fin configurables.
- Afficher un compte à rebours.
- Disparaître automatiquement à leur expiration.
- Ne pas être liées aux événements de gameplay.

Une notification discrète doit avertir le joueur lorsqu'une nouvelle offre apparaît.

Une autre notification discrète doit prévenir le joueur avant l'expiration d'une offre. Le délai de rappel doit être configurable.

Les réductions affichent l'ancien prix barré et le nouveau prix.

Les consommables et produits temporaires peuvent être achetés plusieurs fois pendant une offre. Les produits permanents déjà possédés restent non achetables.

## 7. Système de fidélité Robux

Je souhaite un système de fidélité basé sur le montant total de Robux dépensés dans GREEDRUSH.

### Fonctionnement général

- Les achats Robux réalisés dans toute l'expérience comptent, pas uniquement ceux de la boutique ATH.
- Les cadeaux comptent également pour la fidélité de celui qui paie.
- Le destinataire d'un cadeau ne reçoit aucun crédit de fidélité grâce à ce cadeau.
- Les seuils sont identiques pour tous les joueurs.
- Les paliers sont progressifs et de plus en plus élevés.
- Le système comporte un nombre défini de paliers.
- Il existe une récompense finale particulièrement prestigieuse.
- Le montant total nécessaire pour atteindre le dernier palier ne doit pas être affiché.
- Chaque palier affiche son propre seuil.

Claude devra proposer une grille de paliers et des récompenses après avoir analysé les prix des produits et l'économie du jeu. Ne fixe pas de montants arbitraires sans justification.

### Récompenses

Les récompenses sont exclusivement cosmétiques et destinées au personnage du joueur.

Elles peuvent prendre des formes variées :
- Accessoires.
- Tenues.
- Effets visuels.
- Auras.
- Autres cosmétiques compatibles avec le personnage Roblox.

Chaque palier débloque un seul cosmétique exclusif.

Il n'y a pas de thème visuel obligatoire commun à toutes les récompenses.

La récompense finale doit être exceptionnelle, immédiatement reconnaissable et impossible à obtenir autrement dans GREEDRUSH.

Les récompenses :
- Sont ajoutées automatiquement à l'inventaire cosmétique habituel.
- Ne sont jamais équipées automatiquement.
- Ne peuvent pas être offertes.
- Ne peuvent pas être transférées.
- Ne peuvent pas être revendues.
- Ne peuvent pas être achetées dans une autre boutique.
- Ne donnent aucun avantage de gameplay.

Elles doivent être compatibles avec PC, mobile, tablette et console.

### Présentation dans la boutique

Le système de fidélité est intégré directement à la boutique Robux, sans page séparée.

Il affiche :
- Le montant total de Robux comptabilisé.
- La progression vers le prochain palier.
- Le montant restant avant le prochain palier.
- Tous les paliers, même ceux qui sont encore très éloignés.
- Les récompenses de chaque palier.
- Les paliers déjà atteints.
- L'historique des paliers débloqués et les dates correspondantes.

Les cosmétiques peuvent être prévisualisés en 3D avant leur obtention.

Les récompenses de fidélité sont uniquement visibles dans la progression de fidélité et dans l'inventaire cosmétique habituel après obtention. Il ne faut pas créer d'onglet spécial dans le Bestiaire ou dans l'ATH.

Il n'y a :
- Aucun classement de fidélité.
- Aucun badge de fidélité sur le profil.
- Aucune statistique publique de possession.
- Aucune boutique spéciale de points.
- Aucune animation prestigieuse particulière à chaque palier.

Chaque palier déclenche la même notification discrète.

### Remboursements

Les remboursements confirmés doivent être pris en compte dans le calcul du montant total dépensé.

Une fois une récompense de palier attribuée, elle reste définitivement acquise, même si le montant cumulé diminue ensuite à cause d'un remboursement.

Les remboursements peuvent donc réduire la progression vers les futurs paliers, mais ne doivent pas retirer les récompenses déjà obtenues.

Il faut étudier les possibilités réelles de détection et de traitement des remboursements avec les systèmes Roblox. Ne suppose pas qu'un mécanisme de remboursement ou de notification soit disponible sans vérification.

### Historique des anciens achats

Les anciens achats réalisés avant l'introduction du système de fidélité doivent être pris en compte si les données sont récupérables.

C'est une exigence importante : les joueurs ayant déjà dépensé des Robux dans GREEDRUSH ne doivent pas être pénalisés par l'arrivée tardive de ce système.

Il faut donc examiner :
- Les historiques de transactions déjà enregistrés.
- Les systèmes de sauvegarde existants.
- Les éventuelles données de reçus.
- Les possibilités de reconstitution de l'historique.
- Les identifiants de transaction disponibles.
- Les possibilités de détection des remboursements.

Chaque transaction doit être comptabilisée une seule fois.

Si les données historiques sont insuffisantes pour reconstituer fidèlement les anciens achats, indique précisément ce qui est récupérable et ce qui ne l'est pas. Ne fabrique jamais de données et ne prétends pas pouvoir récupérer des informations que Roblox ne fournit pas.

Les anciens joueurs ne reçoivent aucune notification spéciale lors de l'activation du système. Leur progression est simplement recalculée en arrière-plan.

## 8. Déblocages et notifications de progression

Certains produits sont accessibles uniquement après avoir atteint une zone précise.

Lorsqu'un joueur atteint une nouvelle zone pendant une course, aucun message de boutique ne doit apparaître pendant la course.

Le système doit attendre le retour du joueur au hub à la fin de sa course.

À ce moment :
- Le jeu vérifie les nouveaux produits débloqués.
- Si plusieurs produits sont débloqués, ils sont regroupés dans une seule notification.
- La notification présente les nouveaux produits disponibles.
- Elle propose une possibilité de rejoindre directement la boutique.

Si le joueur choisit « Oui », son personnage est téléporté directement devant l'emplacement physique de la boutique Robux déjà existante.

Il peut immédiatement se déplacer librement, sans immobilisation.

La boutique ne s'ouvre pas automatiquement : le joueur doit se trouver dans la zone physique de la boutique et utiliser le bouton Robux de l'ATH.

La notification ne doit pas réapparaître sans nouveau déblocage.

## 9. Compatibilité multiplateforme

La boutique doit fonctionner sur :
- PC.
- Mobile.
- Tablette.
- Console.

Il faut adapter :
- Les dimensions.
- La grille de produits.
- Les interactions.
- Les contrôles.
- Les aperçus 3D.
- Les fenêtres de paiement.
- Les navigations.

Il ne doit pas y avoir de différence de contenu entre les plateformes.

Vérifie les contraintes des achats officiels Roblox sur chacune de ces plateformes et signale toute limitation réelle.

## 10. Audit technique demandé

Avant de proposer une implémentation, examine attentivement les systèmes existants.

Je veux notamment que tu analyses :

### Interfaces et ATH
- Le fonctionnement de l'ATH.
- Le système d'ouverture et de fermeture des interfaces.
- La gestion des interfaces simultanées.
- La détection des zones physiques du hub.
- Le fonctionnement de la boutique physique existante.
- Le système de téléportation.

### Économie et inventaire
- Les boutiques déjà présentes.
- Les achats avec monnaie classique.
- Les achats avec gemmes.
- Les systèmes d'inventaire.
- Les cosmétiques et leur équipement.
- Les boosts et consommables.
- Les packs et avantages permanents.

### Sauvegardes et sécurité
- Le système de sauvegarde des joueurs.
- La structure des données persistantes.
- La validation serveur des transactions.
- Les mécanismes anti-doublons.
- Les mécanismes anti-exploit.
- Les possibilités de conserver un historique fiable des achats.

### Personnages et prévisualisations
- Les systèmes existants de cosmétiques.
- Les modèles 3D.
- Les méthodes de prévisualisation.
- Les possibilités de faire tourner un personnage dans une interface.
- Les contraintes liées aux différentes plateformes.

### Roblox et monétisation
- Les API officielles de paiement.
- Les Developer Products.
- Les Game Passes.
- Le traitement des reçus avec ProcessReceipt.
- Les cadeaux.
- Les remboursements.
- Les possibilités de récupérer les anciennes transactions.

Vérifie les documentations Roblox actuelles lorsque cela est nécessaire. Ne te base pas uniquement sur des souvenirs d'anciennes API.

## 11. Ce que j'attends de ton retour

Après ton audit, présente-moi ton analyse selon ta méthode habituelle de travail sur GREEDRUSH.

Je veux notamment comprendre :

1. Comment l'architecture actuelle fonctionne.
2. Quels scripts, modules et composants peuvent être réutilisés.
3. Quels éléments doivent être créés ou adaptés.
4. Comment organiser techniquement la boutique.
5. Comment sécuriser les achats et les cadeaux.
6. Comment intégrer le système de fidélité aux achats existants.
7. Comment gérer les anciens achats.
8. Quels sont les risques, limites ou incompatibilités éventuels.
9. Quel plan de développement tu proposes.

Sois précis et appuie-toi sur les fichiers et systèmes réellement présents dans le projet.

Ne crée pas de système parallèle si un système existant peut être réutilisé.

Ne modifie aucun fichier, ne crée aucun script et ne commence aucune implémentation avant ma validation explicite.

**Pour cette première étape, ton travail s'arrête à l'audit, à tes recommandations et à ta proposition de développement.**
```

---

## PR-009 — Système audio

- **À quoi il sert :** créer les musiques et les sons de GREEDRUSH, puis les intégrer au jeu.
- **Comment l'utiliser :** dire « reprends l'audio ». Claude reprend à la première étape non cochée.
- **Origine :** repris de zéro à la demande du propriétaire le 2026-12-12. Les musiques sont maintenant générées avec un outil IA, et tous les effets sonores sont à refaire. Les brouillons d'IMP-175 sont abandonnés.

**Avancement :**

- [x] 1. Musiques du hub (1) et de course (5, ordre mélangé) en jeu, avec les deux réglages de volume (IMP-222). Écoute du propriétaire à faire.
- [ ] 2. Premier lot de 5 effets : choc, pièce, saut, créature sauvée, ouverture du bloc.
- [ ] 3. Les autres effets de priorité 1, et le remplacement des effets actuels.
- [ ] 4. Les couches du gardien.
- [ ] 5. La musique de NO MERCY, la musique étouffée au checkpoint, et les musiques par zone si le propriétaire les veut.
- [ ] 6. Les effets de priorité 2, puis de priorité 3.

```text
# GREEDRUSH — Musiques et sons

## 1. Méthode
- Lis CLAUDE.md, fais un git pull, puis lis PROGRESSION.md.
- Suis les étapes de l'avancement dans l'ordre. Attends mon accord à la fin de chacune.
- Claude écrit les prompts, je génère et je choisis à l'oreille, puis Claude découpe, règle les volumes et intègre.
- Tu n'entends pas le résultat : ne dis jamais qu'un son est réussi avant mon avis.
- Un ancien son reste dans le jeu jusqu'à ce que j'aie validé son remplaçant.
- Tous les sons doivent pouvoir être utilisés dans un jeu Roblox payant.

Défauts des anciens sons, à ne pas refaire :
- Pas dans l'ambiance : viser un son de jouet, cartoon et coloré, jamais réaliste ni industriel.
- Qualité faible : pas de son synthétique bon marché ni de souffle de fond.
- Pas assez d'impact : une attaque nette dès le début, et un corps rond dans le grave pour les gros chocs.
- Répétitifs : 3 à 5 versions de chaque son fréquent, jamais deux fois la même de suite, hauteur légèrement variée.

## 2. Ambiance
- Style choisi par le propriétaire le 2026-12-12 : funk d'aventure, malicieux et plein d'assurance. Refusé : électro cartoon.
- Aventure joyeuse et entraînante, qui se tend quand le gardien se rapproche.
- Unique à GREEDRUSH : ne copie aucun jeu.
- Instruments : trompette bouchée, clavinet, basse slap, batterie funk serrée, guitare wah, cloche à vache, bongos, claquements de mains.
- Pas de grand orchestre épique.

## 3. La signature
Une mélodie de 5 notes, très simple, tirée de la musique de zone 1 que j'aurai choisie, qu'on retrouve partout :
- Musiques : elle sert de mélodie principale, en course comme au hub.
- Créature sauvée : commune 1 note, peu commune 2, rare 3, épique 4, légendaire la signature entière.
- Capture par le gardien : à l'envers, en grave.

## 4. Musiques
- Hub : la signature, calme et chaleureuse.
- Course : la signature, rapide (130 BPM en zones 1 à 5, 135 en zones 6 à 10). Même mélodie dans toutes les zones, avec un instrument principal différent par zone.
- NO MERCY : la musique de course en version sombre.
- Checkpoint : la musique de course continue, étouffée, le temps du choix.

Couches du gardien, pendant la course : plus il est proche, plus il prend le dessus.
  1. Un tambour sourd, au rythme de ses pas.
  2. Une basse menaçante.
  3. La mélodie devient inquiétante.
Quand on le sème, la musique redevient joyeuse. Toutes les couches restent parfaitement synchronisées.

## 5. Sons
Priorité 1
- Bloc scellé : coups, chaînes qui sautent, cadenas qui explose, créature révélée (plus fort selon la rareté).
- Pièce : petite note de kalimba, qui monte à chaque pièce enchaînée.
- Saut, changement de voie, glissade : souffles courts et discrets.
- Choc : gros « bonk » de bois.
- Créature sauvée : notes de la signature selon la rareté.
- Créature perdue : petit « pouf » triste qui descend.
- Gardien : ses pas (dans la musique), et un rugissement à son arrivée.
- Capture : la signature à l'envers, en grave.
- Checkpoint : carillon à l'arrivée, petite fanfare si on sécurise.
- Menus : clic de bois, achat réussi, achat refusé.

Priorité 2
- Portail trou noir : aspiration, hyperespace, débris frôlé ou reçu, caisse attrapée, retour.
- Tutoriel : apparition du guide et des bulles.
- Gemme : tintement de cristal, plus précieux qu'une pièce.
- Bonus : un son commun au ramassage, un son propre à chaque bonus à l'activation.
- Choc bloqué par le bouclier : « ting » métallique.
- Piège au sol : son étouffé et collant tant qu'on est ralenti.
- Nouvelle zone : gong en bois.
- Récupération des revenus : cascade de pièces.
- Événements : annonce joyeuse pour la Ruée vers l'or, sinistre pour NO MERCY.

Priorité 3
- Variantes rares, de Diamond à Rainbow : étincelles en plus du son de rareté.
- Bestiaire : un cri à l'ouverture d'une fiche, une fanfare quand une zone est complète.
- Amélioration achetée, créatures déposées dans l'enclos.
- Bruits de pas du joueur, très légers.

Pas de bruits de décor (vent, oiseaux), ni de cris de créatures en course.

## 6. Règles dans le jeu
- Chaque joueur n'entend que sa musique et ses sons de course.
- Paramètres : deux volumes séparés, musique et sons, jusqu'à 0 %, sauvegardés.
- Le danger et les sons importants doivent toujours s'entendre.

## 7. Fabrication
- Musiques : générées avec un outil IA, avec un abonnement qui autorise l'usage commercial.
- Mélodie commune : la musique de zone 1 sert d'audio de référence aux autres.
- Couches du gardien : pistes séparées (stems) de la musique choisie, pour rester synchronisées.
- Effets sonores : générateur d'effets IA ou sons libres de droits, à choisir avec moi au premier lot.
- Import dans Roblox : sur le compte xAikaya, puis partage de chaque son avec le jeu (définitif, fait par le propriétaire du son).
```

---

## PR-010 — Tutoriel d'introduction

- **À quoi il sert :** créer le tutoriel obligatoire des nouveaux joueurs.
- **Comment l'utiliser :** dire « reprends le tutoriel ». Claude reprend à la première partie non cochée.
- **Origine :** prompt du propriétaire du 2026-12-12, corrigé avec lui après l'audit. Audit et déroulement validés le même jour.

**Avancement :**

- [x] 1. Étapes, sauvegarde, bloc garanti, règles normales pendant un événement (IMP-218).
- [x] 2. Guide, gestes et bulles (IMP-219).
- [x] 3. Repères, consignes en course, blocage des menus (IMP-220).
- [x] 4. Cas particuliers, deux joueurs, téléphone et tablette simulés (IMP-221).
- [ ] Vrai téléphone, avec le propriétaire.

```text
# GREEDRUSH — Tutoriel d'introduction

## 1. Règles générales
- Automatique à la toute première connexion, obligatoire, sans bouton pour passer ou fermer. Jamais rejouable.
- Dans le hub actuel et sur le parcours normal de la zone 1 : aucune nouvelle carte, aucune nouvelle course.
- Chaque étape est vraiment faite par le joueur : ni bouton « Suivant », ni barre de progression.
- Environ 4 minutes. Bulles d'une ou deux phrases.
- Les joueurs qui ont déjà une progression en sont dispensés.
- Réutiliser les systèmes existants (course, blocs, Sanctuaire, sauvegarde, interfaces).

## 2. Guide : le Gardien creux
- Même guide pour tous, affiché un peu plus grand (environ 4,5 studs). Il reste trouvable normalement et n'entre pas dans la collection.
- Il marche jusqu'aux lieux, attend, se tourne vers le joueur, montre du bras et saute de joie quand une étape importante est réussie.
- Il parle par bulles : texte entier tout de suite, affiché jusqu'à l'action. Ni voix, ni effet machine à écrire.
- Si le joueur ne suit pas, il attend puis répète la même phrase. Jamais de nouvel indice, jamais de téléportation.
- Il accompagne aussi le joueur pendant la course du tutoriel (demande du propriétaire du 2026-12-12), juste à côté de lui, en sautant par-dessus les obstacles. Les consignes y passent par le bandeau.

## 3. Bloc garanti : la Graine errante
- Taille Normale, variante Normal, la même pour tous.
- Perdue avant d'être sécurisée, elle revient à la rencontre suivante, dans la même course, autant de fois qu'il le faut.
- Jamais en double. Aucun effet sur les chances des autres joueurs.

## 4. Course
- Règles normales : le joueur peut être touché, perdre son bloc et être attrapé.
- Les événements (NO MERCY…) ne font pas partie du tutoriel et ne s'y expliquent pas : si l'un d'eux est en cours, la course du tutoriel reste une course normale.

## 5. Déroulement
1. Rejoindre le départ : « Bienvenue ! Suis-moi, des créatures ont besoin de toi ! »
2. Franchir la ligne : « Franchis la ligne : tu courras tout seul ! »
3. Esquiver : bandeau avec les commandes exactes de l'appareil (changer de voie, sauter, glisser). Pas de blocage.
4. Prendre le bloc : « Passe sur la voie du bloc pour le sauver ! » puis « Un choc te fait perdre un bloc, et le gardien te poursuit ! »
5. Sécuriser au checkpoint : « Sécuriser garde tes blocs. Continuer mène à la zone suivante, mais tu risques tout ! » Affiché avant le checkpoint, car le choix ne dure que 5 s. Sans le bloc garanti, le bandeau conseille de continuer.
6. Rapporter le bloc : « Bravo ! Ramenons ton bloc chez toi. »
7. L'ouvrir : « Frappe-le 5 fois ! » La créature rejoint l'enclos toute seule : c'est le placement.
8. Voir sa fiche : « Ouvre ton Sanctuaire pour voir ta créature. Elle te rapporte des pièces ! »
9. Fin : « Tu sais tout. À toi de jouer ! » Saut de joie, le guide disparaît, tout se débloque.

## 6. Contenu interdit
- Ne jamais dire « équiper » ni « inventaire » : on parle d'enclos, de collection et de Sanctuaire.
- Ne pas expliquer les chances, les tailles, les variantes, les boutiques, les améliorations, le Bestiaire ni les événements.

## 7. Affichage
- Guide, bulles et repères visibles seulement par le joueur concerné.
- Une seule flèche dorée, en relief, flotte à côté du joueur et indique la direction (demande du propriétaire du 2026-12-12).
- L'élément utile est mis en évidence (contour, anneau), puis le repère disparaît dès que l'étape change.
- Seuls le menu de l'étape et les Réglages peuvent s'ouvrir. Tout redevient accessible à la fin.
- Style actuel du jeu. PC, téléphone et tablette. La manette et la console sont un autre projet.

## 8. Sécurité et sauvegarde
- L'étape se déduit côté serveur des faits réels. Le client ne déclare jamais une étape faite.
- Elle survit à une déconnexion. Une course interrompue se recommence depuis le départ.
- Limite acceptée : la lecture de la fiche n'est pas vérifiable, l'étape 8 se valide à l'ouverture du Sanctuaire.

## 9. Tests
- Déroulement complet, joueur immobile, attrapé, bloc perdu plusieurs fois, course quittée, déconnexion à chaque étape.
- Plusieurs joueurs à la fois, joueurs expérimentés à côté, petits écrans, performances.
```
