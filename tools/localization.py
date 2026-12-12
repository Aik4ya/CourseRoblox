"""Table de traduction français → anglais (IMP-228) : écrit src/localization/Game.csv.

Le jeu garde ses textes en français ; Roblox les traduit à l'affichage (AutoLocalize).
{1}, {2}… : parties variables. {1:translate} : partie variable elle-même traduite.
Nouveau texte affiché : ajouter sa ligne ici, puis « python tools/localization.py ».
"""
import csv, pathlib

T = """
Commune|Common
Peu commune|Uncommon
Rare|Rare
Épique|Epic
Légendaire|Legendary
Céleste|Celestial
Secrète|Secret
Petite|Small
Normale|Medium
Gardien creux|Hollow Guardian
Graine errante|Wandering Seed
Fragment|Fragment
Ancien sylvestre|Sylvan Elder
Colosse oublié|Forgotten Colossus
Fennépine|Dune Fennec
Scarajarre|Jar Scarab
Raie des mirages|Mirage Ray
Naja solaire|Solar Cobra
Dernière Oasis|Last Oasis
Allumelotl|Match Axolotl
Enclumard|Anvil Duck
Mante d'obsidienne|Obsidian Mantis
Léorgue|Organ Lion
Draconflagre|Forge Dragon
Hérissuie|Soot Hedgehog
Bernanterne|Lantern Crab
Cendrelys|Ash Moth
Mammossature|Ossuary Mammoth
Phénécendre|Ash Phoenix
Marmocairn|Cairn Marmot
Tatougong|Gong Armadillo
Furevent|Windsock Ferret
Tissepont|Bridge Spider
Balaltitude|Mountain Whale
Grenode|Geode Frog
Escarcade|Cascade Snail
Lougemme|Crystal Wolf
Paoprisme|Prism Peacock
Trisource|Spring Hydra
Sapinot|Fir Hare
Luglutre|Sled Otter
Chouragan|Storm Owl
Givrélan|Frost Moose
Aurorynx|Aurora Lynx
Sablingouin|Hourglass Penguin
Tourmorse|Tower Walrus
Herminute|Clock Ermine
Cygnelustre|Chandelier Swan
Chronocorne|Chrono Unicorn
Pavortue|Cobble Tortoise
Tuilangolin|Tile Pangolin
Anneléon|Ring Chameleon
Héronnade|Colonnade Heron
Serpanthéon|Pantheon Serpent
Capybrome|Bromeliad Capybara
Toucanjade|Jade Toucan
Masquapir|Mask Tapir
Jaguaroi|Jaguar King
Gorillamide|Pyramid Gorilla
Quetzastral|Star Quetzal
Aiglastre|Peak Eagle
Carpastre|Sky Koi
Bouquetastre|Sky Ibex
Médusastre|Sky Jelly
Papillastre|Sky Moth
Paresseastre|Sky Sloth
Un petit gardien de bois creux qui veille sur la forêt.|A small hollow wood guardian that watches over the forest.
Une graine vivante qui roule au gré du vent.|A living seed that rolls wherever the wind goes.
Un éclat de pierre ancienne réveillé par la magie des bois.|A shard of ancient stone woken by the magic of the woods.
Un vieil esprit de la forêt, couvert de mousse et de racines.|An old forest spirit covered in moss and roots.
Un géant de pierre endormi depuis des siècles sous les arbres.|A stone giant that slept under the trees for centuries.
Un fennec des dunes au dos hérissé d'épines de cactus.|A dune fennec with cactus spines on its back.
Un scarabée qui transporte sa maison dans une jarre.|A scarab that carries its home in a jar.
Une raie qui nage dans l'air brûlant du désert.|A ray that swims through the burning desert air.
Un cobra dont la collerette brille comme le soleil.|A cobra whose hood shines like the sun.
Une oasis vivante, la dernière source du désert.|A living oasis, the last spring in the desert.
Un axolotl dont les branchies brûlent comme des allumettes.|An axolotl whose gills burn like matches.
Un canard lourd comme une enclume, forgé dans la lave.|A duck as heavy as an anvil, forged in lava.
Une mante aux lames tranchantes d'obsidienne.|A mantis with sharp obsidian blades.
Un lion dont la crinière gronde comme des tuyaux d'orgue.|A lion whose mane rumbles like organ pipes.
Le dragon de la forge, né au cœur du volcan.|The forge dragon, born in the heart of the volcano.
Un hérisson couvert de suie aux piquants fumants.|A sooty hedgehog with smoking spines.
Un bernard-l'ermite qui vit dans une lanterne.|A hermit crab that lives in a lantern.
Un papillon de cendre aux ailes de braise.|An ash moth with ember wings.
Un mammouth d'os blanchis par les cendres.|A mammoth of bones bleached by the ashes.
Le phénix qui renaît sans fin de ses cendres.|The phoenix forever reborn from its ashes.
Une marmotte qui empile des pierres en cairns.|A marmot that stacks stones into cairns.
Un tatou dont la carapace sonne comme un gong.|An armadillo whose shell rings like a gong.
Un furet qui flotte au vent comme une manche à air.|A ferret that floats in the wind like a windsock.
Une araignée géante qui tisse des ponts entre les sommets.|A giant spider that weaves bridges between the peaks.
Une baleine qui nage entre les montagnes.|A whale that swims between the mountains.
Une grenouille au dos de géode cristalline.|A frog with a crystal geode on its back.
Un escargot dont la coquille déverse une cascade.|A snail with a waterfall pouring from its shell.
Un loup couvert de gemmes étincelantes.|A wolf covered in sparkling gems.
Un paon dont la roue décompose la lumière.|A peacock whose tail splits the light.
Une hydre à trois têtes, gardienne des sources.|A three-headed hydra, guardian of the springs.
Un lièvre déguisé en petit sapin enneigé.|A hare disguised as a small snowy fir tree.
Une loutre qui dévale les pentes sur sa luge.|An otter that races down the slopes on its sled.
Une chouette qui fait tourner les tempêtes de neige.|An owl that spins up snowstorms.
Un élan aux bois couverts de givre.|A moose with frost-covered antlers.
Un lynx qui porte les aurores sur son pelage.|A lynx that wears the northern lights on its fur.
Un manchot qui garde un sablier dans le ventre.|A penguin that keeps an hourglass in its belly.
Un morse qui porte une tour de glace sur le dos.|A walrus that carries an ice tower on its back.
Une hermine qui compte les minutes du palais.|An ermine that counts the minutes of the palace.
Un cygne paré d'un lustre de cristal.|A swan dressed in a crystal chandelier.
Une licorne qui fait tourner le temps.|A unicorn that makes time turn.
Une tortue à la carapace de vieux pavés.|A tortoise with a shell of old cobblestones.
Un pangolin couvert de tuiles anciennes.|A pangolin covered in ancient tiles.
Un caméléon qui se cache dans les anneaux des ruines.|A chameleon that hides in the rings of the ruins.
Un héron haut perché sur les colonnes.|A heron perched high on the columns.
Un serpent géant enroulé autour d'un temple.|A giant serpent coiled around a temple.
Un capybara qui fait pousser des fleurs sur sa tête.|A capybara that grows flowers on its head.
Un toucan au bec de jade sculpté.|A toucan with a carved jade beak.
Un tapir caché derrière un masque ancien.|A tapir hidden behind an ancient mask.
Le jaguar roi de la jungle antique.|The jaguar king of the ancient jungle.
Un gorille aussi massif qu'une pyramide.|A gorilla as massive as a pyramid.
Un serpent à plumes venu des étoiles, couronné d'or.|A feathered serpent from the stars, crowned with gold.
Un aigle des sommets qui vole jusqu'aux étoiles.|A mountain eagle that flies up to the stars.
Une carpe koï céleste qui devient dragon.|A heavenly koi that becomes a dragon.
Un bouquetin qui bondit de nuage en nuage.|An ibex that leaps from cloud to cloud.
Une méduse-horloge qui flotte dans le palais de glace.|A clock jellyfish that floats through the ice palace.
Un papillon aux ailes en mosaïque de fresque.|A moth with fresco mosaic wings.
Un paresseux-idole suspendu à une poutre de temple.|A sloth idol hanging from a temple beam.
Forêt verdoyante|Lush Forest
Désert|Desert
Terres volcaniques|Volcanic Lands
Désert de cendres|Ash Desert
Hautes terres rocheuses|Rocky Highlands
Forêt montagneuse|Mountain Forest
Montagnes enneigées|Snowy Mountains
Royaume de glace|Ice Kingdom
Ruines dégelées|Thawed Ruins
Jungle antique|Ancient Jungle
Jungle profonde|Deep Jungle
Marais enchanté|Enchanted Swamp
Cité oubliée|Forgotten City
Royaume des temples|Temple Kingdom
Montagnes suspendues|Floating Mountains
Royaume céleste|Sky Kingdom
Royaume des cristaux|Crystal Kingdom
Dimension instable|Unstable Dimension
Terres des titans|Titan Lands
Royaume des titans|Titan Kingdom
Feuilles|Leaves
Sable doré|Golden Sand
Braises|Embers
Cendres|Ashes
Vent des cimes|Peak Wind
Cristal vert|Green Crystal
Aurore|Aurora
Givre|Frost
Mosaïque|Mosaic
Pétales de jungle|Jungle Petals
Arc-en-ciel|Rainbow
Bonbon|Candy
Volcan|Volcano
Palais de glace|Ice Palace
Galaxie|Galaxy
Super-héros|Superhero
Traînées|Trails
Enclos|Pen
Styles|Styles
Cosmétiques|Cosmetics
Pas assez de gemmes.|Not enough gems.
Pas assez de pièces.|Not enough coins.
Chargement de ta sauvegarde…|Loading your save…
Tu l'as déjà !|You already have it!
Sort de ton dos quand tu cours.|Flows from your back as you run.
S'embellit tous les 5 niveaux d'enclos.|Gets fancier every 5 pen levels.
Change ta course et ton saut.|Changes your run and your jump.
Glisse pour tourner|Drag to rotate
ÉQUIPÉ|EQUIPPED
À TOI|OWNED
ZONE {1}|ZONE {1}
ACHETER · {1} GEMMES|BUY · {1} GEMS
ACHETER · {1} PIÈCES|BUY · {1} COINS
RETIRER|REMOVE
ÉQUIPER|EQUIP
ATTEINS LA ZONE {1}|REACH ZONE {1}
Niveau 20|Level 20
Ton niveau : {1}|Your level: {1}
Atteins d'abord la zone {1} en course.|Reach zone {1} in a run first.
Impossible, réessaie.|Failed, try again.
Acheté ! Touche « Équiper » pour le porter.|Bought! Tap "Equip" to wear it.
Bestiaire|Bestiary
Pas encore de créatures ici|No creatures here yet
Créatures encore cachées|Creatures still hidden
{1:translate} · Sauve-la en course !|{1:translate} · Save it in a run!
RÉCOMPENSE|REWARD
REÇUE !|CLAIMED!
TROUVÉES|FOUND
BIENTÔT|SOON
ZONE VERROUILLÉE|ZONE LOCKED
De nouvelles créatures arrivent !|New creatures are coming!
Atteins-la en course !|Reach it in a run!
{1} DÉCOUVERTES|{1} DISCOVERED
TAILLES|SIZES
Revenu ×{1}|Income ×{1}
{1} place dans le sac|{1} bag slot
{1} places dans le sac|{1} bag slots
VARIANTES|VARIANTS
NOUVELLE CRÉATURE !|NEW CREATURE!
ZONE COMPLÉTÉE !|ZONE COMPLETE!
ZONE {1} · {2:translate}|ZONE {1} · {2:translate}
★ {1:translate} ★|★ {1:translate} ★
<font color="{1}">{2:translate}</font> — <font color="{3}">{4:translate}</font> — <font color="{5}">{6}</font>|<font color="{1}">{2:translate}</font> — <font color="{3}">{4:translate}</font> — <font color="{5}">{6}</font>
{1:translate} · {2:translate}|{1:translate} · {2:translate}
{1} pièces/min|{1} coins/min
Enclos plein : choisis la créature à remplacer.|Pen full: pick the creature to replace.
Rien à récupérer pour l'instant.|Nothing to collect yet.
Sanctuaire|Sanctuary
RÉCUPÉRER|COLLECT
RÉSERVE PLEINE !|STORAGE FULL!
MEILLEURS|BEST
ANNULER|CANCEL
Choisis une créature, puis place-la dans ton enclos.|Pick a creature, then place it in your pen.
Action impossible, réessaie.|Action failed, try again.
PLACER|PLACE
REMPLACER|REPLACE
Qui laisse sa place ?|Who gives up its spot?
Pars en course sauver des créatures !|Go on a run and save creatures!
Aucune créature pour l'instant|No creatures yet
{1} blocs posés : tape dessus pour les ouvrir !|{1} blocks placed: hit them to open them!
Bloc posé : tape dessus pour l'ouvrir !|Block placed: hit it to open it!
Enclos plein : elle t'attend dans ta collection.|Pen full: it is waiting in your collection.
Ramène tes blocs sur ton terrain pour les ouvrir !|Carry your blocks to your plot to open them!
Ruée vers l'or dans {1}|Gold Rush in {1}
RUÉE VERS L'OR — {1}|GOLD RUSH — {1}
RUÉE VERS L'OR|GOLD RUSH
NO MERCY dans {1}|NO MERCY in {1}
AMÉLIORER|UPGRADE
RÉGLAGES|SETTINGS
Réglages|Settings
Musique|Music
Volume de la musique.|Music volume.
Effets sonores|Sound effects
Volume des bruitages.|Sound effects volume.
Animations calmes|Calm animations
Moins de mouvements dans les menus.|Less movement in the menus.
Aide aux contrôles|Control hints
Rappel des touches au départ d'une course.|Shows the keys when a run starts.
OUI|YES
NON|NO
Déjà acheté.|Already bought.
Indisponible dans ton pays.|Not available in your country.
Pas encore en vente.|Not on sale yet.
Chance max : Légendaire {1} % · Épique {2} % · Rare {3} % · Peu commune {4} % · Commune {5} %|Max luck: Legendary {1}% · Epic {2}% · Rare {3}% · Uncommon {4}% · Common {5}%
Boutique|Shop
POSSÉDÉ|OWNED
ACHETÉ|BOUGHT
Avantages|Perks
Offres|Offers
Gemmes|Gems
Touche une carte pour lire son détail.|Tap a card to read its details.
Achat impossible, réessaie.|Purchase failed, try again.
Merci pour ton achat !|Thanks for your purchase!
Course|Run
Butin|Loot
Sac magique|Magic bag
Places pour les créatures dans ton sac pendant la course.|Creature slots in your bag during a run.
Bouclier|Shield
Bouclier ×{1}|Shield ×{1}
Aimant|Magnet
Chocs encaissés par le bouclier avant qu'il se brise.|Hits the shield takes before it breaks.
{1} chocs|{1} hits
{1} chocs → {2} chocs|{1} hits → {2} hits
Durée des bonus|Bonus time
Les bonus ramassés en course durent plus longtemps.|Bonuses picked up in a run last longer.
Endurance|Stamina
Le gardien te rattrape moins vite. Conseillée : 5 par zone, affichée à chaque checkpoint.|The guardian catches up more slowly. Advised: 5 per zone, shown at each checkpoint.
Chance|Luck
Plus de créatures rares. Valeur : chance de tomber sur une légendaire.|More rare creatures. Value: chance of finding a legendary.
Plus de pièces ramassées en course (pas les revenus de l'enclos).|More coins picked up in runs (not your pen income).
Chance de trouver une gemme tous les 100 m.|Chance of finding a gem every 100 m.
Places pour les créatures dans ton enclos du sanctuaire.|Creature slots in your sanctuary pen.
{1} places|{1} slots
{1} places → {2} places|{1} slots → {2} slots
Pas assez de pièces !|Not enough coins!
Niveau maximal atteint.|Max level reached.
Améliorations|Upgrades
NIV. {1}/{2}|LV. {1}/{2}
MAXIMUM|MAX
{1:translate} : amélioré !|{1:translate}: upgraded!
TU ES PRÊT !|YOU'RE READY!
Ton Endurance suffit : le gardien ne te rattrape que si tu te cognes.|You have enough Stamina: the guardian only catches up if you get hit.
RISQUÉ|RISKY
Le gardien te rattrapera doucement, même sans choc.|The guardian will slowly catch up, even without a hit.
TRÈS RISQUÉ|VERY RISKY
Le gardien te rattrapera vite. Presque aucune erreur permise !|The guardian will catch up fast. Almost no mistakes allowed!
TU SERAS RATTRAPÉ !|YOU'LL BE CAUGHT!
Améliore ton Endurance au hub avant d'aller plus loin.|Upgrade your Stamina in the hub before going further.
Checkpoint !|Checkpoint!
SÉCURISER|SECURE
Je garde tout et je rentre|Keep everything and go home
CONTINUER|CONTINUE
En route vers la zone {1} !|On to zone {1}!
EN JEU :|AT STAKE:
ZONE {1} : {2:translate}|ZONE {1}: {2:translate}
Ton Endurance : {1} sur {2}|Your Stamina: {1} of {2}
Attention : au moindre choc, tu perds tout !|Careful: a single hit and you lose everything!
Attention : si le gardien t'attrape, tu perds tout !|Careful: if the guardian catches you, you lose everything!
Butin sécurisé ! Retour au hub…|Loot secured! Back to the hub…
C'est reparti !|Here we go again!
HYPERESPACE|HYPERSPACE
Voie céleste !|Sky path!
Voie céleste réussie !|Sky path complete!
Tu l'as semé !|You lost it!
Caisse cosmique dans le sac !|Cosmic crate in the bag!
Caisse perdue…|Crate lost…
Il est juste derrière toi !|It's right behind you!
{1} m !|{1} m!
{1:translate} (bientôt)|{1:translate} (soon)
Prochain biome : {1:translate} (en construction)|Next biome: {1:translate} (under construction)
Bloc scellé dans le sac !|Sealed block in the bag!
Tu as perdu un bloc scellé !|You lost a sealed block!
Sac magique plein !|Magic bag full!
Gemme trouvée !|Gem found!
Bouclier ! Encore {1}|Shield! {1} left
Bouclier détruit !|Shield destroyed!
LE GARDIEN TE SUIT|THE GUARDIAN IS AFTER YOU
IL SE RAPPROCHE !|IT'S GETTING CLOSER!
FUIS !|RUN!
TOI|YOU
1 VIE|1 LIFE
SÛR ?|SURE?
Appuie encore pour rentrer : tu perds ton butin !|Press again to go back: you lose your loot!
Glisse ton doigt : ← → changer de voie · ↑ sauter · ↓ glisser|Swipe: ← → change lane · ↑ jump · ↓ slide
Q / D : changer de voie · Espace : sauter · S : glisser · E : bonus|A / D: change lane · Space: jump · S: slide · E: bonus
Butin sécurisé !|Loot secured!
Attrapé !|Caught!
Course terminée|Run over
RECORD|BEST
NOUVEAU !|NEW!
PIÈCES GAGNÉES|COINS EARNED
PIÈCES PERDUES|COINS LOST
CRÉATURES SAUVÉES|CREATURES SAVED
CRÉATURES PERDUES|CREATURES LOST
GEMMES GAGNÉES|GEMS EARNED
GEMMES PERDUES|GEMS LOST
BONUS RAMASSÉS|BONUSES PICKED UP
Aucun|None
Zone {1}|Zone {1}
Zone {1} : {2:translate}|Zone {1}: {2:translate}
{1} blocs scellés|{1} sealed blocks
1 bloc scellé|1 sealed block
SUPER !|GREAT!
Départ|Start
DÉPART|START
MARCHÉ|MARKET
Libre|Free
Distance max en une course|Longest distance in one run
Revenus générés par les créatures|Income earned by creatures
Revenu/min|Income/min
Record (m)|Best (m)
◀ SÛR|◀ SAFE
RISQUÉ ▶|RISKY ▶
Glisse ton doigt à gauche ou à droite pour changer de voie,\\nvers le haut pour sauter, vers le bas pour glisser !|Swipe left or right to change lane,\\nup to jump, down to slide!
Q / D ou flèches : changer de voie\\nEspace : sauter   •   S : glisser|A / D or arrows: change lane\\nSpace: jump   •   S: slide
Bienvenue ! Suis-moi, des créatures ont besoin de toi !|Welcome! Follow me, creatures need you!
Franchis la ligne : tu courras tout seul !|Cross the line: you'll run on your own!
Bravo ! Ramenons ton bloc chez toi.|Well done! Let's take your block home.
Frappe-le 5 fois !|Hit it 5 times!
Ton bloc t'attend chez toi, suis-moi !|Your block is waiting at your place, follow me!
Ouvre ton Sanctuaire pour voir ta créature. Elle te rapporte des pièces !|Open your Sanctuary to see your creature. It earns you coins!
Tu sais tout. À toi de jouer !|You know it all. Your turn to play!
Passe sur la voie du bloc pour le sauver !|Run in the block's lane to save it!
Un choc te fait perdre un bloc, et le gardien te poursuit !|A hit makes you lose a block, and the guardian is chasing you!
Sécuriser garde tes blocs. Continuer mène à la zone suivante, mais tu risques tout !|Secure keeps your blocks. Continue leads to the next zone, but you risk everything!
Tu n'as pas encore sauvé ton bloc : choisis Continuer !|You haven't saved your block yet: choose Continue!
Grand sac|Big bag
Réserve 48 h|48 h storage
Revenus × 2|Income × 2
Chance max|Max luck
Pack de départ|Starter pack
1 FOIS|ONCE
Revenus des créatures × 2, pour toujours.|Creature income × 2, forever.
10 places de plus dans le sac, pour toujours.|10 more bag slots, forever.
Pièces de course × 2, pour toujours.|Run coins × 2, forever.
Réserve de l'enclos : 48 h au lieu de 24 h.|Pen storage: 48 h instead of 24 h.
Revenus × 2, même hors ligne. La durée s'ajoute.|Income × 2, even offline. Time adds up.
Chances du niveau 10 de l'amélioration Chance.|Odds of level 10 of the Luck upgrade.
1 h de revenus × 2 et 200 gemmes.|1 h of income × 2 and 200 gems.
{1} gemmes|{1} gems
+ {1} OFFERTES|+ {1} FREE
Pour les traînées, les enclos et les styles d'animation.|For trails, pens and animation styles.
JOUER|PLAY
Chargement…|Loading…
Chargement… {1} %|Loading… {1}%
Prêt !|Ready!
{1} Md|{1} B
+{1} Md|+{1} B
{1} Md / min|{1} B / min
"""
# Textes aussi affichés en majuscules par le code (Toy.upper, string.upper).
UPPER = set("""Commune|Peu commune|Rare|Épique|Légendaire|Céleste|Secrète|Petite|Normale|Sanctuaire|Bestiaire|Boutique|Enclos
Forêt verdoyante|Désert|Terres volcaniques|Désert de cendres|Hautes terres rocheuses|Forêt montagneuse|Montagnes enneigées|Royaume de glace
Ruines dégelées|Jungle antique|Jungle profonde|Marais enchanté|Cité oubliée|Royaume des temples|Montagnes suspendues|Royaume céleste
Royaume des cristaux|Dimension instable|Terres des titans|Royaume des titans|Avantages|Offres|Gemmes|Course|Butin|Traînées|Styles|Cosmétiques""".replace("\n", "|").split("|"))

rows, seen = [], set()
for line in T.strip().split("\n"):
    fr, en = line.replace("\\n", "\n").split("|")
    for s, e in [(fr, en)] + ([(fr.upper(), en.upper())] if fr in UPPER else []):
        assert s not in seen, s
        seen.add(s)
        rows.append(["", s, "", "", e])
for u in UPPER:
    assert u in seen, u
out = pathlib.Path(__file__).parent.parent / "src/localization/Game.csv"
with out.open("w", encoding="utf-8", newline="") as f:
    w = csv.writer(f, lineterminator="\n")
    w.writerow(["Key", "Source", "Context", "Example", "en"])
    w.writerows(rows)
print(len(rows), "textes")
