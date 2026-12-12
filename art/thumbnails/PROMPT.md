# Prompt des miniatures, style « miniature.png »

À copier dans Claude Code, à la racine du dépôt. Remplacer ce qui est entre crochets.
Les valeurs viennent de mesures sur la référence du propriétaire (1672 × 941) et de rendus comparés côte à côte avec elle.

---

Fais une miniature Roblox dans Blender, dans le style exact de la recette `fuite` (`art/thumbnails/`).

**Sujet :** [le gardien de la zone 3 poursuit l'explorateur, qui s'enfuit en souriant avec un bloc scellé]
**Format :** [large 1920 × 1080 | carre 1080 × 1080]
**Texte :** aucun.

**Outils, dans cet ordre**
1. Lis `art/thumbnails/scenes.py` (fonction `fuite`), `hero15.py`, `themes.py` et `compose.py` (fonction `fuite`). Réutilise-les : ne remodèle rien qui existe déjà.
2. Même scène, autre zone : ajoute seulement une ligne dans `themes.py`. Autre sujet : nouvelle fonction dans `scenes.py`, avec les mêmes lumières, caméra et montage.
3. Aperçu : `blender -b --factory-startup --python art/thumbnails/scenes.py -- fuite3 large .5 32`, puis `python art/thumbnails/compose.py fuite3 large`. Final : `1 160` à la place de `.5 32`.
4. Les créatures, gardiens et blocs viennent des fichiers du jeu (`creature`, `guardian`, `block`). N'invente aucun modèle.

**Composition** (poses exactes : `FUITE` dans `scenes.py`, ajustées sur environ 130 points de la référence ; ne les change pas pour une autre zone)
- Deux sujets, pas plus : le monstre à gauche, le héros à droite. On comprend l'image en une seconde, en tout petit.
- Monstre : tête de face, regard vers l'objectif, 30 % de la largeur, centre à 33 % / 38 %. Ses cornes touchent le haut. Le corps est bas derrière, un bras s'étire vers le bord gauche, une épaule dépasse entre la tête et le héros.
- Héros et bloc : 93 % de la hauteur, centre à 76 % de la largeur, penché de 13°, buste redressé de 14°, en pleine foulée, une semelle vers l'objectif. Ses bras tendus portent le bloc au-dessus de la tête ; on voit deux faces du bloc et le cadenas. Le bloc est un tiers plus large que haut.
- Caméra au téléobjectif : champ vertical 25°, à 1,3 stud de haut et 23 studs du héros, levée de 8,3°, roulis −4,5°. Jamais de grand angle : il déforme le bloc et les bras. Le sol ne prend que les 15 % du bas.
- Au carré : héros réduit à 80 %, centre à 77 % de la largeur ; les deux yeux du monstre restent visibles.

**Personnage** (`hero15`)
- R15 en blocs aux arêtes très arrondies, joints visibles entre avant-bras et mains. Peau presque blanche.
- Cheveux « bacon » : grosses mèches rondes cuivrées et brillantes, raie à gauche, front dégagé.
- Visage classique de Roblox (`smile.png`, relevé sur la référence) : deux ovales noirs étroits et un sourire bas et creusé, aux côtés presque droits et aux bouts amincis. Jamais un arc de cercle. La tête touche le col. Il sourit même en danger : c'est le contraste qui fait la miniature.
- Veste noire ouverte aux pectoraux marqués, t-shirt bleu vif (30, 138, 240) à tache noire, pantalon vert sombre en tissu, baskets blanches rondes.

**Matières et lumière** (Cycles, vue « Standard »)
- Plastique satiné : rugosité 0,3 à 0,45, arêtes biseautées partout, aucune texture réaliste.
- Lumière principale blanche, haute et de face : couleurs franches, ombres douces.
- Contre-jour très saturé, couleur de la zone, venant de la gauche : les faces gauches du héros deviennent orange (zone 3).
- Yeux, gueule et fissures émissifs. Le corps du monstre reste plus sombre que sa tête.
- Le héros est l'élément le plus net et le plus contrasté. Une petite lampe blanche éclaire son visage sous le bloc.

**Montage** (`compose.py`)
- Ciel lumineux dans une seule famille de couleurs : coin haut droit saturé, centre et horizon clairs. Zone 3 : (255, 111, 14) au coin, (254, 178, 65) en haut, (254, 212, 71) au centre. Nappes de fumée floues, aucun nuage dessiné.
- 30 traits de vitesse crème, effilés : pointe vers le centre, larges au bord, jamais devant les sujets.
- Contour du héros : blanc pur, bord lisse, 1,35 % de la hauteur. Contour du monstre : jaune pâle (couleur claire de la zone), 1,15 %.
- Bloom léger sur le monstre et la lave, jamais sur le héros. Saturation × 1,22, contraste × 1,12.

**Méthode**
1. Fais un aperçu, puis pose-le côte à côte avec `Illustrations/miniature.png` (ou `art/promo/miniatures/9-fuite-volcan-1920x1080.jpg` si elle manque).
2. Superpose aussi les deux images à 50 % : tout dédoublement est un écart de pose. Liste les écarts : cadrage, pose, exposition, couleurs, contours. Mesure les couleurs aux mêmes endroits au lieu de juger à l'œil.
3. Corrige et recommence, au moins trois fois. Ensuite seulement, le rendu final.
4. Regarde le final en grand, zoome sur le visage et les contours, puis réduis-le à 320 px de large : il doit rester lisible.

**À refuser :** blancs brûlés sur la peau ou le monstre, visage caché par les cheveux ou le bloc, contours en escalier, peau teintée par la couleur de la zone, sol qui prend trop de place, monstre de la même couleur que le ciel, texte, plus de deux sujets.

---

## Nouvelle zone : choisir les couleurs de `themes.py`

- `corner` → `low` : du plus saturé au plus clair, même famille. Si le monstre a cette couleur, prendre l'opposé (désert : monstre doré, ciel bleu).
- `rim` : couleur de la lave, du givre ou de la végétation, presque pure.
- `ring` : presque blanc, teinté par la zone.
- `key` : 0,45 pour un monstre blanc ; absent sinon.
- `tip` (facultatif) : couleur des pointes du bloc. `dim` (facultatif) : teinte du corps du monstre, plus sombre que sa tête.

Zones déjà réglées : 1 (forêt), 2 (désert), 3 (volcan), 8 (glace), 10 (jungle antique).
