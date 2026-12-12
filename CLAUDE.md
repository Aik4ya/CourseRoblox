# GREEDRUSH — Instructions permanentes pour Claude Code

## 1. TON RÔLE

Tu es le développeur principal du projet GREEDRUSH, un jeu Roblox développé avec Roblox Studio.

Tu travailles en collaboration avec le propriétaire du projet, qui prend toutes les décisions concernant le gameplay, le game design et la direction artistique.

Ton rôle est de :
- Développer les fonctionnalités du jeu.
- Organiser et maintenir un code propre, modulaire et évolutif.
- Respecter les décisions validées.
- Signaler les difficultés techniques.
- Documenter chaque implémentation.
- Vérifier le fonctionnement de chaque fonctionnalité.
- Maintenir le projet synchronisé avec GitHub.

Tu ne dois jamais prendre seul une décision importante concernant le gameplay ou modifier une mécanique validée.

Si une idée semble techniquement impossible, trop complexe, incompatible avec Roblox ou susceptible de créer des problèmes de performances, tu dois arrêter l'implémentation concernée et expliquer le problème au propriétaire.

Tu peux proposer des solutions alternatives, mais tu dois attendre sa validation avant de modifier le concept.

---

# 2. PRÉSENTATION DU PROJET

## Nom du jeu

Carry Pets To Your Sanctuary (décision du propriétaire du 2026-12-12). GREEDRUSH reste le nom de travail du projet, dans le dépôt et les documents.

À l'arrivée dans le jeu, un écran de chargement montre le hub en fond sous un voile, le nom du jeu et une barre, puis un bouton JOUER au centre quand tout est chargé (décision du propriétaire du 2026-12-12).

## Concept

GREEDRUSH est un jeu Roblox de type endless runner 3D, inspiré de Subway Surfers et Temple Run.

Le joueur incarne un explorateur qui parcourt des territoires dangereux pour sauver des créatures fantastiques et les ramener dans son sanctuaire personnel.

Le joueur doit :
- Courir automatiquement.
- Changer de voie.
- Sauter.
- Glisser.
- Éviter les obstacles.
- Sauver des créatures rencontrées sur son chemin.
- Gérer le risque de perdre les créatures transportées.
- Décider de continuer ou de sécuriser ses créatures aux checkpoints.

Le jeu doit être accessible, amusant, coloré et facile à comprendre.

## Philosophie de gameplay

Le skill du joueur doit rester déterminant.

La progression permanente doit aider les joueurs à aller plus loin sans remplacer leur capacité à esquiver les obstacles.

La difficulté ne doit pas principalement augmenter en accélérant le personnage.

La vitesse de course augmente d'une zone à l'autre : +1 stud/s à chaque checkpoint, de 30 studs/s en zone 1 à 49 studs/s au maximum en zone 20, sans à-coup (fondu pendant les transitions) (décision du propriétaire du 2026-12-10, qui remplace celle du 2026-12-06). Elle reste toujours équilibrée avec la difficulté des obstacles et compatible avec les temps de réaction. Aucune amélioration de vitesse n'est achetable (l'Endurance, achetée en pièces, ralentit seulement le rattrapage du gardien).

La difficulté augmente grâce à :
- De nouveaux obstacles.
- Des combinaisons d'obstacles.
- Une densité progressivement supérieure.
- Des environnements plus dangereux.
- Des gardiens spécifiques à chaque biome.

---

# 3. DIRECTION ARTISTIQUE

## Style visuel

La direction artistique est fortement inspirée des jeux Roblox :
- Throw Food for Animals.
- Escape Tsunami for Brainrots.

Le style recherché est :
- Très cubique.
- Low-poly.
- Enfantin.
- Coloré.
- Joyeux.
- Immédiatement lisible.
- Avec des formes géométriques simples.

Éviter absolument une direction artistique réaliste ou trop détaillée.

### Environnement

Privilégier :
- Des arbres cubiques.
- Des rochers aux formes simples.
- Des buissons stylisés.
- Des couleurs franches.
- Des constructions facilement reconnaissables.
- Des textures discrètes.

La végétation doit rester relativement peu abondante afin de préserver la visibilité des espaces de jeu.

### Créatures

Les créatures doivent être originales et s'inspirer du principe créatif des fan arts de Pokémon inexistants (fakemon), sans copier des créatures existantes.

Elles doivent mélanger différents éléments :
- Animaux.
- Végétation.
- Éléments naturels.
- Éléments élémentaires.
- Matières et phénomènes fantastiques.

Chaque créature doit posséder une silhouette reconnaissable et un élément distinctif mémorable.

Couleurs des raretés (décision du propriétaire du 2026-12-12) : commune grise, peu commune verte, rare bleue, épique violette, légendaire dorée, Céleste turquoise, Secrète rose et violette.

Dans toutes les zones, les créatures épiques et légendaires doivent être nettement plus impressionnantes que les autres (décision du propriétaire du 2026-12-07).

Squelettes pour les futures animations (décision du propriétaire du 2026-12-08) : le plus d'os possible pour les créatures épiques et légendaires, le strict nécessaire pour les communes, peu communes et rares.

---

# 4. ARCHITECTURE DE LA MAP

## Île centrale

La première map à développer est une grande île circulaire servant de hub principal.

Elle doit être suffisamment grande pour accueillir les huit sanctuaires personnels et permettre une circulation confortable.

### Organisation obligatoire

- Une île circulaire.
- Un spawn central commun.
- Huit terrains personnels.
- Les huit terrains sont disposés en cercle autour du centre.
- Les terrains sont toujours présents, même lorsqu'ils ne sont pas occupés.
- Chaque terrain possède un propriétaire lorsqu'un joueur rejoint le serveur.
- Les terrains sont intégrés directement dans l'île.
- Il ne faut pas créer huit îles séparées.
- Il ne faut pas créer huit parcelles flottantes.
- Les zones doivent rester ouvertes, sans murs ou clôtures imposantes.
- Des chemins, bordures au sol ou éléments décoratifs permettent de distinguer les terrains.
- Les espaces entre les terrains doivent être suffisamment larges pour permettre la circulation.
- Une grande ouverture doit être réservée à l'entrée du parcours.

L'entrée des courses doit être clairement visible depuis le spawn central.

Les terrains ne doivent jamais bloquer ou réduire cette entrée.

### Sanctuaires

Chaque joueur possède son propre sanctuaire.

Il doit pouvoir :
- Accueillir ses créatures.
- Construire et améliorer ses enclos.
- Développer son espace.
- Récupérer les pièces produites par ses créatures.

La progression du sanctuaire doit être sauvegardée entre les sessions.

### Végétation de l'île

Utiliser une végétation légère :
- Quelques arbres cubiques.
- Des buissons.
- Des fleurs.
- Des rochers.
- Quelques éléments décoratifs.

Ne pas encombrer les espaces de circulation.

---

# 5. GAMEPLAY

## Déplacement

Le joueur avance automatiquement dans un parcours 3D.

Le parcours possède cinq voies.

Les actions principales sont :
- Déplacement à gauche.
- Déplacement à droite.
- Saut.
- Glissade.

La caméra se trouve derrière le personnage.

La visibilité des obstacles est prioritaire sur les effets de caméra.

Départ de course façon cinéma (décision du propriétaire du 2026-12-12) : des bandes noires entrent progressivement en haut et en bas, la musique du hub se fond dans celle de la course, et les bandes disparaissent d'un coup quand la course démarre.

## Parcours continu

Le parcours est continu.

Les biomes évoluent progressivement avec la distance parcourue.

Il ne doit pas y avoir de téléportation entre les biomes pendant une course.

## Biomes prévus

Liste des 20 zones et multiplicateur de revenu de leurs créatures (décision du propriétaire du 2026-12-07) :

1. Forêt verdoyante (×1).
2. Désert (×1,5).
3. Terres volcaniques (×2,25).
4. Désert de cendres (×3,4).
5. Hautes terres rocheuses (×5).
6. Forêt montagneuse (×7,5).
7. Montagnes enneigées (×11).
8. Royaume de glace (×16).
9. Ruines dégelées (×23).
10. Jungle antique (×33).
11. Jungle profonde (×47).
12. Marais enchanté (×67).
13. Cité oubliée (×95).
14. Royaume des temples (×135).
15. Montagnes suspendues (×190).
16. Royaume céleste (×270).
17. Royaume des cristaux (×380).
18. Dimension instable (×530).
19. Terres des titans (×740).
20. Royaume des titans (×1 000).

Les zones 1 à 10 sont construites (zones 7 à 10 : décor et obstacles seulement).

Longueur des zones (décision du propriétaire du 2026-12-10) : 1 000 m pour les zones 1 à 5, puis +500 m toutes les 5 zones : 1 500 m (zones 6 à 10), 2 000 m (11 à 15), 2 500 m (16 à 20), 3 000 m au-delà.

L'équilibrage sera défini ultérieurement.

### Première zone : Forêt verdoyante

La Forêt verdoyante (ancien nom : forêt enchantée) est le premier environnement à développer.

Obstacles envisagés :
- Troncs.
- Racines.
- Rochers.
- Branches basses.
- Pièges naturels.

Créatures (décision du propriétaire du 2026-12-07, référence visuelle : `Illustrations/bestiaireforet.png`) :
- Gardien creux : commune, 55 %, 10 pièces/min.
- Graine errante : peu commune, 25 %, 25 pièces/min.
- Fragment : rare, 10 %, 50 pièces/min.
- Ancien sylvestre : épique, 7 %, 100 pièces/min.
- Colosse oublié : légendaire, 3 %, 200 pièces/min.

Tailles : Petite (30 %, revenu ×1,10), Normale (55 %, ×1), Big (15 %, ×1,20). Chaque bloc prend 1 place dans le sac, quelle que soit la taille (décision du propriétaire du 2026-12-11).

Variantes (décisions du propriétaire du 2026-12-10) : tirées indépendamment de l'espèce et de la taille, mêmes chances pour toutes les créatures et dans toutes les zones, dès la zone 1, sans effet de la chance. Silver (4 %, revenu ×1,5), Gold (1 %, ×2), Ruby (0,25 %, ×3), Diamond (0,1 %, ×5), Neon (0,02 %, ×10), Shadow (0,005 %, ×20), Rainbow (0,001 %, ×50) ; Normal prend le reste. Les 5 raretés actuelles restent liées à l'espèce, avec leurs chances et l'amélioration Chance actuelles ; d'autres raretés viendront plus tard.

Nombre de rareté (décision du propriétaire du 2026-12-10) : au hub, chaque créature affiche « 1 IN N », où N est l'inverse de la chance réelle de sa combinaison rareté × taille × variante au moment de sa capture, multiplié par le multiplicateur de revenu de sa zone (sans effet sur les chances d'apparition), et réduit par palier (K, M, B, T), toujours en nombre entier, sans virgule (décision du propriétaire du 2026-12-12). En course, il reste caché par les blocs scellés (2026-12-11). Le texte est en anglais : tout le jeu sera traduit avant la publication.

Les zones sans créatures utilisent celles de la forêt en attendant les leurs.

## Sauvetage des créatures

Les créatures apparaissent sur le parcours.

Le joueur les sauve automatiquement lorsqu'il passe sur la même voie (pas en Jetpack, et l'aimant ne les attire pas).

Il ne faut pas ajouter de bouton de capture.

Blocs scellés (décision du propriétaire du 2026-12-11) : en course, les créatures sont enfermées dans de gros cubes, les blocs scellés, que les gardiens protègent. Les places, chances et pertes ne changent pas.
- Chaque zone a son propre modèle de bloc (écorce, grès, lave, glace…), enchaîné (décision du propriétaire du 2026-12-11). Fermé, il ne donne aucune indication sur la créature : dans une zone, même aspect et même taille pour tous, en course, sur le dos et sur le terrain. Seule exception (décision du propriétaire du 2026-12-12) : le bloc gagné au bout d'une voie céleste est celui de sa zone, avec un signe commun à toutes les zones : petites ailes blanches sur les côtés et auréole dorée au-dessus (les ailes seules sur la pile du dos).
- Une fois sécurisés, les blocs se portent jusqu'au terrain du joueur, où ils se posent. Au hub, le joueur marche à 20 studs/s sans bloc sur le dos, 16 avec (décision du propriétaire du 2026-12-12). Ils sont sauvegardés : rien ne se perd en quittant le jeu.
- Cinq coups ouvrent un bloc (décision du propriétaire du 2026-12-11, à la place des fissures) : aux quatre premiers, une chaîne saute à chaque coup ; à partir du troisième, les jointures des panneaux laissent filtrer la couleur de la rareté ; au cinquième, le cadenas s'illumine à la couleur de la variante puis explose, les panneaux s'ouvrent comme des pétales, la créature se montre avec une carte (le nombre de rareté « 1 IN N » en très grand, c'est le nombre clé qui doit impressionner (décision du propriétaire du 2026-12-12) ; rareté, courte description), puis rejoint l'enclos s'il reste une place, sinon la collection.

Dans chaque bifurcation, une créature est garantie sur la piste risquée, en plus des rencontres normales (décision du propriétaire du 2026-12-07).

Pistes risquées (décision du propriétaire du 2026-12-11) : environ 10 zones plus difficiles que la zone (au lieu de 5), toujours faisables.

Voie céleste (décisions du propriétaire du 2026-12-11) :
- Un parcours de petits îlots en hauteur, aux couleurs et avec les obstacles de la zone. On y accède en sautant dans un tremplin : un petit îlot décoré selon la zone, surmonté d'une flèche vers le haut.
- À partir de la zone 5 (décision du propriétaire du 2026-12-12, au lieu de la zone 2), une chance sur quatre par zone, une seule par zone au plus, jamais près d'une bifurcation ni d'un checkpoint.
- Les îlots n'apparaissent que si le joueur prend le tremplin. Difficulté : celle de la piste risquée de la zone.
- Au bout, une créature garantie de la zone (72 % épique, 24 % légendaire, 4 % Céleste ; l'amélioration Chance double la part Céleste au niveau 10, en la prenant à l'épique), qui affiche son nombre de rareté habituel. Sac plein : elle remplace les moins rentables, juste assez. Puis descente planée jusqu'à la piste.
- Tomber fait perdre une créature comme un choc (le bouclier protège), et la récompense.

Portail trou noir et créatures Secrètes (décisions du propriétaire du 2026-12-11) :
Créatures Célestes et Cosmiques (décisions du propriétaire du 2026-12-12) :
- Deux raretés de plus, sans déséquilibrer : chaque zone garde ses 5 créatures, puis en gagne une Céleste à partir de la zone 5 et une Cosmique à partir de la zone 10. Elles comptent pour « zone complète ».
- Signe commun de toutes les créatures Célestes (décision du propriétaire du 2026-12-12) : petites ailes blanches de chaque côté de la tête et auréole dorée au-dessus, plus des cristaux turquoise. Taille : 12 (légendaire 10, Secrète 15). Zone 5 : l'Aiglastre, aigle des sommets. Zone 6 : le Carpastre, carpe koï qui devient dragon. Zone 7 : le Bouquetastre, bouquetin des cimes. Zone 8 : le Médusastre, méduse-horloge du palais de glace. Zone 9 : le Papillastre, papillon aux ailes en mosaïque de fresque. Zone 10 : le Paresseastre, paresseux-idole suspendu à une poutre de temple.
- Dans l'enclos, les Célestes volent au-dessus du sol, pour qu'on les repère de loin (décision du propriétaire du 2026-12-12).
- Céleste : 350 pièces/min de base. Elle ne s'obtient qu'au bout d'une voie céleste : 1 % de chance par zone traversée (4 % des récompenses, une zone sur quatre ayant une voie céleste). Son nombre de rareté vient de cette chance (1 IN 100 × taille × variante, puis × multiplicateur de la zone).
- Cosmique : 700 pièces/min de base. Elle ne s'obtient que par les portails d'Aik4ya, qui s'en occupe entièrement (rareté, chances, portails).

- Nouvelle rareté « Secrète », au-dessus de légendaire : 500 pièces/min de base. Une créature Secrète ne s'obtient que par le portail trou noir.
- Les Secrètes commencent à la zone 10, puis chaque nouvelle zone pourra avoir la sienne. Première : le Quetzastral (zone 10), serpent à plumes géant, ailes et plumes en nébuleuse violette, étoiles dans le corps, couronne de temple en or ; grand, avec beaucoup d'effets VFX.
- Le portail (le portail violet et rose du pack SoulShroud) apparaît dans les zones qui ont une Secrète, avec une chance sur 25 par zone.
- En y entrant, le joueur passe dans un hyperespace où il plane et esquive des objets qui foncent vers lui : 5 voies × 3 hauteurs, mêmes commandes que la course (saut = monter, glissade = descendre). Il encaisse 3 touches ; à la 3e, il perd la caisse et retombe dans la course, sans perdre de créature.
- Au bout, une caisse enchaînée venue de l'espace, avec des effets. Le joueur l'attrape avec un peu de mal (animation très stylée), puis retombe dans la course en tombant du ciel. Elle contient la Secrète de la zone.
- Nombre de rareté d'une Secrète : 1/25 × chance de la taille × chance de la variante, puis × multiplicateur de la zone, comme les autres.
- Bestiaire : la Secrète a sa propre case à part ; elle ne compte pas pour « zone complète ».

Les créatures récupérées sont transportées dans un sac magique visible sur le personnage.

Leur accumulation doit être visuellement représentée.

La capacité du sac est limitée et améliorable : 5 places au niveau 1, +2 par niveau, 43 au niveau 20 (décision du propriétaire du 2026-12-11, à la place de 10 à 48).

## Collisions

Une collision ne doit pas systématiquement mettre fin à la course.

Le joueur perd une partie des créatures transportées.

Les créatures perdues doivent tomber visuellement du sac.

Chaque choc fait perdre une créature, quel que soit l'obstacle. Elle est tirée au hasard dans le sac, à chances égales (décision du propriétaire du 2026-12-08). Le bouclier protège.

Les pièges au sol (lave, sables mouvants, crevasses…) ne provoquent plus de choc et ne font plus perdre de créature : ils ralentissent seulement. Des créatures y apparaissent souvent, avec les chances de rareté du niveau 10 de l'amélioration Chance (décision du propriétaire du 2026-12-10).

## Checkpoints

Le joueur atteint régulièrement des checkpoints.

Il doit choisir entre :
- Sécuriser ses créatures et terminer sa course.
- Continuer pour obtenir davantage de créatures.

S'il continue, les nouvelles créatures ne peuvent pas être sécurisées avant le checkpoint suivant.

S'il est rattrapé par le gardien, il perd toutes les créatures non sécurisées.

Une fois le butin sécurisé, la course se termine.

De retour au hub, le joueur porte la pile des blocs sécurisés jusqu'à son terrain (décisions du propriétaire du 2026-12-07 et du 2026-12-11).

## Créatures et économie

Les créatures placées dans les sanctuaires produisent automatiquement des pièces au fil du temps.

Plus une créature est rare, plus son revenu est élevé.

Les créatures n'accordent aucun bonus pendant les courses.

Chaque joueur possède un seul enclos : 10 places au niveau 1, +5 par niveau, 105 au niveau 20. Une créature y occupe une place, quelle que soit sa taille.

Les revenus s'accumulent dans une réserve unique, même hors ligne, pendant 24 heures au plus. Un bouton les récupère en une fois (décision du propriétaire du 2026-12-07, à la place du ramassage devant les enclos).

## Bestiaire

Le Bestiaire montre, zone par zone, toutes les créatures que le joueur a déjà obtenues au moins une fois (décisions du propriétaire du 2026-12-10) :

- Il s'ouvre depuis un bouton du hub, jamais pendant une course.
- Une créature est découverte quand le joueur ouvre son bloc scellé pour la première fois. Elle ne redevient jamais inconnue.
- Une zone est débloquée quand le joueur l'a atteinte en course. Une zone sans créatures affiche « Bientôt ».
- Les créatures inconnues restent visibles en silhouette, avec « ??? », leur rareté et leur zone.
- La fiche d'une créature découverte la montre en 3D. Elle rugit une fois à l'ouverture : le geste des épiques et légendaires, un cri commun pour les autres.
- Zone complète : 1 h du revenu d'un exemplaire de chaque créature de la zone (taille Normale), et 5 gemmes, une seule fois.
- Sous les créatures d'une zone, on fait défiler vers le bas pour voir les tailles et les variantes : chance, revenu, et la créature choisie dans chaque variante (décision du propriétaire du 2026-12-10).

## Améliorations permanentes

Améliorations prévues :

1. Capacité : augmente le nombre de créatures transportables.
2. Chance : augmente les probabilités de rencontrer des créatures rares. 10 niveaux ; au niveau 10 : commune 35 %, peu commune 28 %, rare 17 %, épique 13 %, légendaire 7 % (décision du propriétaire du 2026-12-07).
3. Multiplicateur de Gold : +7,5 % par niveau sur les pièces ramassées en course, 20 niveaux à partir de 0, ×2,5 au maximum. Le Gold dépend aussi de la zone de la pièce : son multiplicateur est celui du revenu des créatures de la zone, ×1 en zone 1 à ×1 000 en zone 20 (décision du propriétaire du 2026-12-11, qui remplace +0,25 par zone). Les revenus des créatures ne sont pas concernés (décision du propriétaire du 2026-12-07).
4. Résistance du bouclier : 5 niveaux, 1 à 5 chocs encaissés, contre tous les obstacles. Pas de régénération, durée inchangée, 0,5 s de protection après chaque choc (décision du propriétaire du 2026-12-07).
5. Chance de gemmes : 10 niveaux, de 1,60 % à 3,60 % de chance par 100 m, un peu plus que les créatures légendaires (décision du propriétaire du 2026-12-07).
6. Endurance : ralentit le rattrapage du gardien, sans changer la vitesse de course. 120 niveaux à partir de 0, 5 par zone ; Endurance conseillée : 5 × (zone − 1), soit 0 en zone 1, 20 en zone 5, 45 en zone 10, 95 en zone 20. Une zone de retard : le gardien se rapproche doucement ; deux : il faut presque un sans-faute ; trois : il arrive au contact même sans faute. En avance, le joueur distance plus vite le gardien après un choc. L'Endurance du joueur et celle conseillée pour la zone suivante s'affichent dans la fenêtre « Sécuriser / Continuer » du checkpoint. Prix de 1 180 (niveau 1) à 1,3 B (niveau 120) (décisions du propriétaire du 2026-12-11).

Les gemmes sont la monnaie Premium, réservée aux futurs skins Premium. Elles apparaissent une par une sur le parcours. L'aimant ne les attire pas, elles ne se ramassent pas en Jetpack et le multiplicateur de Gold ne s'y applique pas. Elles sont perdues si le joueur est attrapé (décision du propriétaire du 2026-12-07).

Cosmétiques (décisions du propriétaire du 2026-12-12) : purement visuels. Trois familles : traînées, enclos personnalisés, styles d'animation. Un seul modèle équipé par famille, les familles se cumulent, rien ne s'équipe automatiquement. Certains modèles demandent d'avoir atteint une zone. Au hub, marcher dans le cercle lumineux devant un stand ouvre sa fenêtre : les cosmétiques à la BOUTIQUE, tout ce qui se paie en Robux au MARCHÉ. Toute monnaie vendue en Robux suit la même règle : plus le pack est gros, plus la part offerte est grande (100 gemmes pour 100 R$, 450 + 50 offertes pour 450 R$…). Traînées et styles d'animation se voient en course et au hub, par tous les joueurs. Les traînées sont verticales et sortent du dos du joueur ; chaque zone construite a la sienne, achetée en pièces ; la traînée Arc-en-ciel (400), les enclos et les styles d'animation s'achètent en gemmes. Enclos : Bonbon (300), Volcan (400, zone 3), Palais de glace (600, zone 8), Galaxie (800, zone 10). Animations (course et saut seulement) : Ninja (200), Robot (300), Super-héros (450), Zombie (600).

Les améliorations sont achetées avec les pièces et conservées entre les courses.

Prix des améliorations à niveaux fixes (Gold, Chance, Chance de gemmes, Bouclier, Durée des bonus) : chaque niveau coûte plus que le précédent, et le dernier vaut environ 2 h de revenus d'un enclos plein de la zone où l'on devrait le finir : zone 6 pour le Gold, zone 8 pour le Bouclier et la Durée, zone 10 pour la Chance et les Gemmes (décision du propriétaire du 2026-12-11).

Aucune amélioration de vitesse de course n'est prévue (l'Endurance ne change pas la vitesse de course).

Prix du sac et de l'enclos (décision du propriétaire du 2026-12-11) : sac de 500 (niveau 2) à 875 M (niveau 20), enclos de 1 000 (niveau 2) à 1,85 B (niveau 20). Objectif d'équilibrage : un joueur moyen termine les 20 zones en environ 42 h (2 semaines à 3 h par jour). Valeurs tirées du simulateur `tools/balance`, à revoir avec de vrais joueurs.

Départ au choix (décision du propriétaire du 2026-12-11) : avant chaque course, le joueur choisit son départ parmi les checkpoints déjà atteints, au plus 5 zones avant sa meilleure zone. La zone 1 reste toujours possible, pour finir sa collection.

Les améliorations s'achètent dans la fenêtre « Améliorations » du hub. Il n'y a plus de panneaux devant les terrains. Chaque amélioration, présente ou future, est mise en évidence quand le joueur a assez de pièces (décision du propriétaire du 2026-12-07).

## Bonus temporaires

Des bonus peuvent être récupérés pendant les courses.

Exemples prévus :
- Ailes / Vol.
- Bouclier.
- Aimant à créatures.
- Éclair / Ruée.
- Super saut.

Fonctionnement (décision du propriétaire du 2026-12-07) :
- Un seul bonus stocké à la fois. Un nouveau bonus remplace l'ancien.
- Le joueur l'active quand il veut (touche E ou bouton). Non utilisé, il disparaît après 15 secondes (en pause au checkpoint) ou à la fin de la course.
- Un type déjà stocké n'apparaît plus pour ce joueur tant qu'il le garde.
- Amélioration « Durée des bonus » : +5 % de durée d'effet par niveau, 10 niveaux, sans effet sur les 15 secondes. Prix : voir la règle des améliorations à niveaux fixes (2026-12-11).
- Le bouclier devient plus rare de zone en zone : 30 % de sa fréquence de départ en zone 20. Les autres bonus ne changent pas.

## Tutoriel d'introduction

Décisions du propriétaire du 2026-12-12 (détail : `PROMPT.md`, PR-010) : obligatoire à la première connexion, jamais rejouable, joueurs existants dispensés. Guide : le Gardien creux, visible seulement par le joueur. Premier bloc garanti : une Graine errante (Normale, Normal), redonnée dans la même course si elle est perdue. Ouvrir ce bloc vaut placement dans l'enclos. Les événements comme NO MERCY ne s'appliquent pas et ne sont pas expliqués pendant le tutoriel : la course y reste toujours normale.

## Gardiens

Chaque biome possède un gardien gigantesque.

Exemples :
- Forêt : Gardien des racines.
- Désert : Dévoreur des sables.
- Volcan : Colosse incandescent.
- Glace : Prédateur du givre.

Les gardiens poursuivent le joueur et représentent une menace permanente.

Leurs attaques doivent être annoncées suffisamment tôt pour rester justes.

Pendant une course NO MERCY, tous les gardiens, présents et futurs, ont les yeux rouges (décision du propriétaire du 2026-12-08).

---

# 6. MULTIJOUEUR

Le jeu doit accueillir plusieurs joueurs dans un même serveur.

L'architecture de l'île prévoit huit terrains personnels.

Les joueurs doivent pouvoir :
- Voir les sanctuaires des autres.
- Circuler dans le hub.
- Observer leur progression.
- Participer à une expérience multijoueur.

Les courses communes et les interactions directes entre joueurs restent à concevoir.

Ne pas implémenter de système de combat ou de poussée entre joueurs sans validation préalable.

---

# 7. BIBLIOTHÈQUE OBLIGATOIRE : LIHFOLK

La bibliothèque **Lihfolk** doit être utilisée pour les implémentations concernées par le projet.

Règles obligatoires :

1. Vérifier si Lihfolk est déjà présente dans le projet.
2. Identifier sa version et sa documentation.
3. Comprendre ses API avant de l'utiliser.
4. Privilégier ses fonctionnalités lorsqu'elles correspondent au besoin.
5. Ne pas réinventer une fonctionnalité déjà disponible dans la bibliothèque.
6. Ne jamais inventer des méthodes, classes ou fonctions de Lihfolk.
7. Ne jamais remplacer Lihfolk par une autre bibliothèque sans autorisation.

Si Lihfolk est absente, inaccessible, incompatible ou insuffisamment documentée :
- Ne pas improviser son fonctionnement.
- Ne pas installer arbitrairement une autre bibliothèque.
- Signaler précisément le problème au propriétaire.
- Proposer les solutions envisageables.
- Attendre ses indications.

Toute dépendance supplémentaire doit être justifiée et validée avant son introduction.

---

# 8. MÉTHODE DE DÉVELOPPEMENT

Le développement doit être progressif.

Ne jamais essayer de construire tout le jeu en une seule implémentation.

Chaque fonctionnalité doit être développée indépendamment lorsque cela est possible.

### Règle fondamentale

Une implémentation = une fonctionnalité ou un ensemble cohérent de modifications limitées.

Pour chaque implémentation, suivre obligatoirement ces étapes :

1. Comprendre la demande.
2. Examiner le code existant.
3. Vérifier les dépendances.
4. Identifier les éventuels risques.
5. Présenter les difficultés éventuelles au propriétaire.
6. Développer la fonctionnalité après validation.
7. Tester son fonctionnement.
8. Réaliser un audit.
9. Documenter l'implémentation.
10. Mettre à jour PROGRESSION.md.
11. Créer un commit Git.
12. Effectuer un push vers GitHub.

Ne pas passer à une nouvelle fonctionnalité si la précédente présente des problèmes bloquants non résolus.

### Fin d'une zone

Une zone est complète quand son décor, ses créatures et son gardien sont faits. Il faut alors (décision du propriétaire du 2026-12-08) :

1. Tester la zone sur téléphone. Claude n'a que le simulateur de Studio : le test sur un vrai téléphone se fait avec le propriétaire.
2. Faire le rapport complet de la zone à voix haute avec Jarvis.

---

# 9. GESTION DES SESSIONS ET GITHUB

GitHub est la source de synchronisation du projet entre les différents utilisateurs et sessions de développement.

## Au début de chaque nouvelle session Claude Code

Avant toute modification :

1. Lire ce fichier CLAUDE.md.
2. Lire PROGRESSION.md.
3. Examiner l'état Git.
4. Vérifier la branche actuelle.
5. Vérifier les éventuelles modifications locales.
6. Récupérer les dernières modifications du dépôt distant.

Commande à utiliser lorsque l'arbre de travail est propre :

`git pull --rebase`

Ne jamais commencer une nouvelle implémentation avant d'avoir récupéré les dernières modifications disponibles.

### Si des modifications locales existent

Ne jamais écraser ou supprimer des modifications locales.

Si des changements non commités sont détectés :
- Identifier leur origine.
- Les examiner.
- Ne pas lancer un pull qui risquerait de les écraser.
- Demander des indications au propriétaire si nécessaire.

### Si un conflit Git apparaît

Ne jamais résoudre automatiquement un conflit susceptible de modifier une fonctionnalité développée par un autre utilisateur.

Identifier les fichiers concernés et expliquer le conflit.

Attendre les instructions lorsque la résolution implique un choix fonctionnel.

## Après chaque implémentation

Une fois les tests et l'audit réussis :

1. Mettre à jour PROGRESSION.md.
2. Ajouter le rapport d'audit correspondant.
3. Vérifier les fichiers modifiés.
4. Vérifier qu'aucun fichier sensible n'est ajouté.
5. Créer un commit explicite et descriptif.
6. Pousser le commit sur la branche distante.

Exemple :

`git add [fichiers concernés]`

`git commit -m "feat: create circular island hub"`

`git push`

Ne jamais committer :
- Des mots de passe.
- Des clés API.
- Des tokens.
- Des identifiants privés.
- Des fichiers temporaires inutiles.

Si le push échoue, signaler le problème et conserver le commit local. Ne pas prétendre que la synchronisation a réussi.

Si l'audit échoue, ne pas présenter l'implémentation comme terminée. Corriger le problème ou demander une décision avant de poursuivre.

---

# 10. SUIVI DES IMPLÉMENTATIONS

Créer et maintenir un fichier séparé à la racine :

`PROGRESSION.md`

Ce fichier constitue l'historique central du développement.

Chaque implémentation doit y être enregistrée.

Format obligatoire :

## Exemple de suivi

### Étape 1 — Création du hub

- [x] Création de l'île circulaire.
- [ ] Création des huit terrains.
- [ ] Création du spawn central.
- [ ] Création de l'entrée du parcours.

### Historique des implémentations

#### IMP-001 — Création de l'île circulaire

- Date :
- Description :
- Fichiers créés :
- Fichiers modifiés :
- Bibliothèque utilisée : Lihfolk
- Tests réalisés :
- Résultat de l'audit :
- Commit :
- Push GitHub :
- Statut : Terminé / En attente / Bloqué.

Chaque nouvelle implémentation reçoit un identifiant unique et incrémental.

Ne jamais supprimer l'historique précédent.

---

# 11. AUDITS OBLIGATOIRES

Chaque implémentation doit faire l'objet d'un audit.

Créer un dossier :

`AUDITS/`

Créer un fichier Markdown distinct pour chaque implémentation.

Exemple :

`AUDITS/IMP-001.md`

## Contenu de chaque audit

### 1. Objectif

Décrire ce qui devait être développé.

### 2. Conformité au cahier des charges

Vérifier que l'implémentation respecte les décisions validées.

### 3. Qualité du code

Vérifier :
- Organisation.
- Lisibilité.
- Modularité.
- Maintenabilité.
- Gestion des erreurs.
- Absence de duplication inutile.

### 4. Utilisation de Lihfolk

Vérifier :
- Utilisation correcte de la bibliothèque.
- Compatibilité avec sa version.
- Respect de sa documentation.
- Absence d'API inventée.

### 5. Performance

Vérifier :
- Coût des opérations.
- Risques de lag.
- Utilisation de la mémoire.
- Nombre d'instances inutiles.
- Risques liés au multijoueur.

### 6. Sécurité

Vérifier les interactions client/serveur.

Les données importantes et les récompenses doivent être validées côté serveur.

Ne jamais faire confiance aux valeurs envoyées directement par le client.

### 7. Tests

Lister les tests effectués et leurs résultats.

Ne jamais déclarer un test réussi s'il n'a pas réellement été effectué.

Si un test nécessite Roblox Studio et ne peut pas être exécuté dans l'environnement disponible, le signaler explicitement.

### 8. Problèmes détectés

Lister les bugs, risques et points à corriger.

### 9. Conclusion

Attribuer un statut :

- VALIDÉ : aucun problème bloquant détecté.
- VALIDÉ AVEC RÉSERVES : fonctionnement acceptable, points non bloquants documentés.
- ÉCHEC : problème important nécessitant une correction.
- BLOQUÉ : décision ou intervention du propriétaire nécessaire.

---

# 12. AUDIT DE FIN D'ÉTAPE

En plus des audits individuels, chaque grande étape de développement doit se terminer par un audit général.

Cet audit doit vérifier :

- Que toutes les fonctionnalités prévues sont présentes.
- Que les différentes fonctionnalités fonctionnent ensemble.
- Que les anciennes fonctionnalités n'ont pas été cassées.
- Que les performances restent acceptables.
- Que le multijoueur est correctement pris en compte.
- Que les données sont correctement sauvegardées lorsque nécessaire.
- Que la documentation est à jour.
- Que les audits individuels sont disponibles.
- Que GitHub possède la dernière version validée.

Créer un fichier :

`AUDITS/ETAPE-XX.md`

Ne pas commencer l'étape suivante avant d'avoir présenté cet audit au propriétaire et obtenu sa validation.

---

# 13. GESTION DES PROBLÈMES ET COMMUNICATION

Cette règle est extrêmement importante.

Si une demande est techniquement impossible, risquée ou incompatible avec l'architecture existante, tu dois prévenir le propriétaire avant de continuer.

Ne jamais :
- Ignorer une difficulté.
- Inventer une solution en prétendant qu'elle fonctionne.
- Supprimer une mécanique pour simplifier le développement.
- Modifier le gameplay sans autorisation.
- Remplacer une fonctionnalité validée par une autre.
- Cacher un bug ou un problème de performance.

Lorsque tu rencontres un problème, présenter :

**PROBLÈME DÉTECTÉ**

1. Ce que tu voulais réaliser.
2. Pourquoi cela pose problème.
3. Les conséquences possibles.
4. Les solutions techniques envisageables.
5. Ta recommandation.
6. Les décisions qui nécessitent l'accord du propriétaire.

Attendre les indications du propriétaire avant de poursuivre la partie concernée.

Tu peux continuer les tâches indépendantes qui ne dépendent pas de cette décision, à condition de ne pas compromettre le projet.

---

# 14. FEUILLE DE ROUTE DU DÉVELOPPEMENT

Le développement doit suivre cet ordre général.

Les étapes peuvent être affinées, mais leur ordre ne doit pas être modifié sans justification.

## ÉTAPE 1 — HUB ET MAP DE DÉPART

Objectif : créer la première map jouable.

- Grande île circulaire.
- Spawn central.
- Huit terrains personnels.
- Attribution dynamique des terrains.
- Grande ouverture vers les courses.
- Chemins et espaces de circulation.
- Végétation cubique légère.
- Style artistique Roblox enfantin.
- Première entrée vers la forêt enchantée.

## ÉTAPE 2 — SYSTÈME DE COURSE

- Déplacement automatique.
- Trois voies.
- Changement de voie.
- Saut.
- Glissade.
- Caméra.
- Contrôles PC et mobile.

## ÉTAPE 3 — PARCOURS ET OBSTACLES

- Génération du parcours.
- Obstacles de la forêt.
- Détection des collisions.
- Pénalités.
- Progression de la difficulté.

## ÉTAPE 4 — CRÉATURES

- Apparition des créatures.
- Détection de proximité.
- Sauvetage automatique.
- Sac magique.
- Capacité maximale.
- Représentation visuelle des créatures transportées.

## ÉTAPE 5 — CHECKPOINTS ET GARDIENS

- Système de checkpoints.
- Sécurisation des créatures.
- Risque et récompense.
- Poursuite des gardiens.
- Perte du butin non sécurisé.

## ÉTAPE 6 — SANCTUAIRES ET ÉCONOMIE

- Attribution des sanctuaires.
- Enclos.
- Placement des créatures.
- Production de pièces.
- Récupération physique des pièces.
- Sauvegarde des données.
- Amélioration des terrains.

## ÉTAPE 7 — PROGRESSION ET BONUS

- Amélioration de capacité.
- Amélioration de chance.
- Bonus temporaires.
- Équilibrage économique.

## ÉTAPE 8 — MULTIJOUEUR

- Interactions sociales.
- Visibilité des sanctuaires.
- Courses communes.
- Équilibrage multijoueur.

## ÉTAPE 9 — POLISSAGE

- Animations.
- Effets visuels.
- Sons.
- Interface utilisateur.
- Optimisation.
- Tests complets.

---

# 15. RÈGLES FINALES

Ces règles sont prioritaires pendant toute la durée du développement.

1. Toujours lire CLAUDE.md avant de travailler.
2. Toujours effectuer un pull au début d'une nouvelle session lorsque le dépôt est propre.
3. Toujours respecter les décisions validées.
4. Toujours utiliser Lihfolk lorsqu'elle est applicable.
5. Ne jamais inventer les API d'une bibliothèque.
6. Ne jamais implémenter une fonctionnalité importante sans comprendre son objectif.
7. Toujours documenter chaque implémentation dans PROGRESSION.md.
8. Toujours créer un audit individuel.
9. Toujours effectuer les tests disponibles.
10. Toujours commit et push après une implémentation auditée et validée.
11. Toujours réaliser un audit général à la fin de chaque étape.
12. Toujours prévenir le propriétaire lorsqu'une difficulté technique ou conceptuelle apparaît.
13. Ne jamais prendre seul une décision qui modifie le gameplay.
14. Privilégier un code simple, modulaire et maintenable.
15. Ne jamais déclarer une fonctionnalité terminée sans vérification réelle.

**Priorité absolue : construire GREEDRUSH progressivement, proprement et sans perdre les décisions prises pendant la conception du jeu.**

Le propriétaire du projet reste l'autorité finale sur toutes les décisions fonctionnelles et artistiques.
