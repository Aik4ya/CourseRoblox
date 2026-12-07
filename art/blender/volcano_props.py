# GREEDRUSH - terres volcaniques de la course en voxel (IMP-065) : décor, repères et obstacles.
# Même pipeline que desert_props.py (bld.Grid du skill LihFolk stud-voxel), converti par voxel_to_luau.py dans un seul
# module partagé (src/shared/Run/Biomes/VolcanoProps.luau), construit par le client.
# Coordonnées en briques : x/z centrés, y depuis le sol, avant = -z.
#   * décor et repères à 1 stud par brique ; un repère de bord de piste a son avant (-z) tourné vers la piste ;
#   * obstacles à 0,5 stud par brique (dimensions exactes des ObstacleTypes de Volcano.luau) ; le coureur arrive par +z.
# Budget : la courbure du monde déplace chaque bloc à chaque image ; formes en gradins à peu de blocs.
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get('LIHFOLK_VOXEL_SCRIPTS', os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts')))
from bld import Grid, hx

OUT = os.path.join(HERE, '..', '..', 'src', 'shared', 'Run', 'Biomes')
BUNDLE = 'VolcanoProps'

LAVA, HOT = '000000', '000001'   # lueurs : lave orange, lave jaune (DECOR_GLOW)
BAS, BASD, BASL = hx('4c4450'), hx('3a333e'), hx('665c6a')       # basalte
RED, REDD, REDL = hx('a8442e'), hx('7e3224'), hx('c85a3a')       # roche rouge
OBS, OBSL = hx('3e2a58'), hx('6a48a0')                           # obsidienne
ASH, ASHD, ASHL = hx('a09694'), hx('7e7676'), hx('c4bcb8')       # cendre, fumée
CHAR, CHARL = hx('2e2626'), hx('4a3c38')                         # bois calciné
BONE, BONED = hx('efe6d2'), hx('c8baa0')
TEMPLE, TEMPLED, TEMPLEL = hx('c8643c'), hx('9a4a2c'), hx('e08458')
GOLD, GOLDD = hx('ffc83c'), hx('d4961e')
WHITE = hx('ffffff')
ACCENT = hx('ff00ff')                                            # couleur choisie en jeu (Volcano.Colors)


def flame(g, x, z, y, h, w=2):
    """Flamme en gradins : orange à l'extérieur, cœur jaune, pointe fine."""
    g.fbox(x - w, x + w + 1, y, y + h // 2, z - w, z + w + 1, LAVA, k=2)
    g.fbox(x - w + 1, x + w, y + h // 2, y + h - 1, z - w + 1, z + w, LAVA, k=2)
    g.fbox(x, x + 1, y + h - 1, y + h, z, z + 1, LAVA, k=2)
    g.fbox(x - 1, x + 2, y, y + h // 2 + 1, z - 1, z + 2, HOT, k=3)


def smoke_puff(g, x, y, z, s):
    """Nuage de cendre en cubes (fige un panache au-dessus d'un cratère)."""
    g.fbox(x - s, x + s, y, y + s, z - s, z + s, ASH)
    g.fbox(x - s + 1, x + s + 2, y + s, y + 2 * s - 1, z - s + 1, z + s - 1, ASHL)
    g.fbox(x - s - 2, x - s + 1, y + 1, y + s - 1, z - 1, z + 2, ASHD)


# --- décor ---------------------------------------------------------------------------------------------------------
def basalt_rock(g):
    """Rocher de basalte en gradins, veine de lave en façade."""
    g.fbox(-4, 4, 0, 3, -3, 3, BASD)
    g.fbox(-3, 3, 3, 5, -3, 2, BAS)
    g.fbox(-2, 1, 5, 6, -2, 1, BASL)
    g.fbox(-3, 2, 2, 3, -4, -3, LAVA, k=2)
    g.fbox(4, 6, 0, 2, 0, 2, RED); g.fbox(-6, -4, 0, 1, -1, 1, BASL)


def obsidian_spire(g):
    """Aiguilles d'obsidienne : trois pics, un cœur violet clair."""
    g.fbox(-3, 4, 0, 1, -3, 3, BASD)
    g.fbox(-1, 2, 1, 11, -1, 2, OBS); g.fbox(0, 1, 11, 13, 0, 1, OBSL)
    g.fbox(2, 4, 1, 7, -2, 0, OBS); g.fbox(2, 3, 7, 8, -2, -1, OBSL)
    g.fbox(-3, -1, 1, 5, 0, 2, OBSL)


def charred_tree(g):
    """Arbre calciné : tronc noir, branches nues coudées, braises au bout."""
    g.fbox(-2, 2, 0, 1, -2, 2, ASHD)
    g.fbox(-1, 1, 0, 9, -1, 1, CHAR)
    g.fbox(1, 4, 5, 6, -1, 0, CHAR); g.fbox(3, 4, 6, 9, -1, 0, CHARL)
    g.fbox(-4, -1, 7, 8, 0, 1, CHAR); g.fbox(-4, -3, 8, 11, 0, 1, CHARL)
    g.fbox(0, 1, 9, 10, -1, 0, LAVA, k=2); g.fbox(3, 4, 9, 10, -1, 0, LAVA, k=2)


def ember_bush(g):
    """Buisson de cendre aux baies de braise (fréquent : peu de blocs)."""
    g.fbox(-2, 2, 0, 2, -2, 2, ASHD)
    g.fbox(-1, 1, 2, 3, -1, 1, ASH)
    g.fbox(1, 2, 2, 3, -2, -1, LAVA, k=2); g.fbox(-2, -1, 1, 2, 1, 2, LAVA, k=2)


def lava_pool(g):
    """Mare de lave : rebord de basalte en gradins, lave, cœur jaune, croûtes."""
    g.fbox(-8, 8, 0, 1, -6, 6, BASD)
    g.fbox(-7, 7, 0, 2, -6, -5, BAS); g.fbox(-7, 7, 0, 2, 5, 6, BAS)
    g.fbox(-8, -7, 0, 2, -5, 5, BAS); g.fbox(7, 8, 0, 2, -5, 5, BAS)
    g.fbox(-6, 6, 1, 2, -4, 4, LAVA, k=2)
    g.fbox(-3, 3, 1, 2, -2, 2, HOT, k=3)
    g.fbox(-5, -3, 1, 2, 2, 3, BASL); g.fbox(3, 5, 1, 2, -3, -2, BASL)


def crater(g):
    """Cratère fumant : anneau en gradins, lave au centre, petit panache."""
    g.fbox(-9, 9, 0, 2, -9, 9, BASD)
    g.fbox(-8, 8, 2, 5, -8, 8, BAS)
    g.fbox(-7, 7, 5, 6, -7, 7, REDL)
    g.fcut(-5, 5, 3, 6, -5, 5)
    g.fbox(-5, 5, 2, 3, -5, 5, LAVA, k=2)
    g.fbox(-2, 2, 2, 3, -2, 2, HOT, k=3)
    smoke_puff(g, 0, 9, 0, 3)


def dark_formation(g):
    """Formation de roche sombre : empilement décalé, chapeau rouge, veine lumineuse."""
    g.fbox(-6, 6, 0, 6, -5, 5, BAS)
    g.fbox(-5, 4, 6, 12, -4, 4, BASD)
    g.fbox(-4, 5, 12, 17, -3, 4, BAS)
    g.fbox(-6, 6, 17, 19, -5, 5, RED); g.fbox(-4, 4, 19, 20, -3, 3, REDL)
    g.fbox(-1, 1, 3, 15, -6, -5, LAVA, k=2)


def bones(g):
    """Côtes et petit crâne noircis (détail au sol)."""
    g.fbox(-1, 2, 0, 2, -1, 1, BONED); g.fbox(-1, 0, 1, 2, -2, -1, CHAR); g.fbox(1, 2, 1, 2, -2, -1, CHAR)
    g.fbox(3, 4, 0, 3, 0, 1, BONED); g.fbox(5, 6, 0, 3, 0, 1, BONED); g.fbox(3, 6, 3, 4, 0, 1, BONE)
    g.fbox(-5, -2, 0, 1, 1, 2, BONED)


def fire_flower(g):
    """Fleur de feu : tige sombre, corolle orange, cœur jaune (rare touche gaie)."""
    g.fbox(0, 1, 0, 3, 0, 1, CHARL)
    g.fbox(-1, 2, 3, 4, -1, 2, ACCENT)
    g.fbox(0, 1, 3, 5, 0, 1, HOT, k=3)
    g.fbox(1, 3, 1, 2, 0, 1, CHARL)


# --- repères de bord de piste (avant -z vers la piste) -----------------------------------------------------------------
def mini_volcano(v):
    def build(g):
        if v == 1:   # cône en gradins, cratère de lave, coulée qui descend vers la piste, panache
            for i, (r, c) in enumerate(((20, BASD), (16, BAS), (12, RED), (8, BAS))):
                g.fbox(-r, r, i * 6, i * 6 + 6, -r, r, c)
            g.fbox(-6, 6, 24, 26, -6, 6, BASL)
            g.fcut(-4, 4, 22, 26, -4, 4)
            g.fbox(-4, 4, 22, 23, -4, 4, HOT, k=3)
            for i, r in enumerate((8, 12, 16, 20)):                            # coulée en escalier
                y = 24 - i * 6
                g.fbox(-2, 2, y - 6, y, -r - 1, -r, LAVA, k=2)
                g.fbox(-2, 2, y - 1, y, -r - 4 if i < 3 else -r - 1, -r, LAVA, k=2)
            g.fbox(-6, 6, 0, 1, -26, -20, LAVA, k=2); g.fbox(-3, 3, 0, 1, -24, -21, HOT, k=3)
            smoke_puff(g, 2, 29, 1, 4); smoke_puff(g, -2, 36, 3, 3)
        elif v == 2:  # deux sommets, le plus grand en éruption, rivière de lave entre eux
            for i, r in enumerate((18, 14, 10, 7)):
                g.fbox(-r - 6, r - 6, i * 6, i * 6 + 6, -r, r, (BASD, BAS, RED, BAS)[i])
            g.fbox(-11, -1, 24, 26, -5, 5, BASL); g.fcut(-9, -3, 22, 26, -3, 3)
            g.fbox(-9, -3, 22, 23, -3, 3, HOT, k=3)
            for i, r in enumerate((12, 9, 6)):
                g.fbox(12 - r, 12 + r, i * 5, i * 5 + 5, -r + 6, r + 6, (BAS, BASD, RED)[i])
            g.fbox(9, 15, 15, 16, 3, 9, LAVA, k=2)
            g.fbox(-1, 3, 0, 1, -22, 4, LAVA, k=2)                             # rivière vers la piste
            g.fbox(0, 2, 0, 1, -20, 0, HOT, k=3)
            flame(g, -6, 0, 26, 8, 2)
            smoke_puff(g, -5, 36, 2, 4)
        else:         # cône éventré côté piste : on voit la lave à l'intérieur, lac de lave devant
            for i, (r, c) in enumerate(((20, BASD), (16, BAS), (12, RED), (8, BAS))):
                g.fbox(-r, r, i * 6, i * 6 + 6, -r, r, c)
            g.fbox(-6, 6, 24, 26, -6, 6, BASL)
            g.fcut(-7, 7, 0, 18, -21, -2)                                      # brèche
            g.fbox(-7, 7, 0, 18, -3, -2, LAVA, k=2)
            g.fbox(-4, 4, 2, 14, -4, -3, HOT, k=3)
            g.fcut(-4, 4, 22, 26, -4, 4); g.fbox(-4, 4, 22, 23, -4, 4, LAVA, k=2)
            g.fbox(-12, 12, 0, 1, -30, -20, LAVA, k=2); g.fbox(-6, 6, 0, 1, -28, -21, HOT, k=3)
            g.fbox(-14, 14, 0, 2, -32, -30, BASD)
            smoke_puff(g, 0, 29, 0, 4)
    return build


def fire_temple(v):
    def build(g):
        if v == 1:   # plateforme, quatre colonnes rouges à chapiteau d'or, toit, grand brasier, escalier vers la piste
            g.fbox(-16, 16, 0, 3, -14, 14, TEMPLED)
            g.fbox(-14, 14, 3, 5, -12, 12, TEMPLE)
            for i, z in enumerate((-20, -18, -16)):
                g.fbox(-6, 6, 0, i + 1, z, -14, TEMPLEL)                        # marches
            for x in (-11, 8):
                for z in (-10, 7):
                    g.fbox(x, x + 3, 5, 21, z, z + 3, TEMPLE)
                    g.fbox(x - 1, x + 4, 21, 23, z - 1, z + 4, GOLD)
            g.fbox(-15, 15, 23, 26, -13, 13, TEMPLED)
            g.fbox(-12, 12, 26, 28, -10, 10, TEMPLE)
            g.fbox(-8, 8, 28, 29, -6, 6, GOLD)
            g.fbox(-4, 4, 5, 8, -4, 4, BASD); g.fbox(-5, 5, 8, 9, -5, 5, GOLDD)   # coupe du brasier
            flame(g, 0, 0, 9, 10, 3)
            g.fbox(-14, 14, 5, 6, -13, -12, GOLDD)
        elif v == 2:  # pyramide à degrés, flamme au sommet, canaux de lave sur les côtés
            for i in range(5):
                r = 16 - i * 3
                g.fbox(-r, r, i * 4, i * 4 + 4, -r, r, TEMPLE if i % 2 == 0 else TEMPLED)
                g.fbox(-r, r, i * 4 + 3, i * 4 + 4, -r - 1, -r, GOLD)
            g.fbox(-3, 3, 0, 20, -17, -14, TEMPLEL)                             # escalier central
            for s in (-1, 1):
                g.fbox(s * 9 - 1, s * 9 + 1, 0, 16, -14, -13, LAVA, k=2)
            g.fbox(-3, 3, 20, 22, -3, 3, GOLD)
            flame(g, 0, 0, 22, 12, 2)
        else:         # cercle de colonnes autour d'une grande vasque, statue-gardienne de feu derrière
            g.fbox(-17, 17, 0, 2, -17, 17, TEMPLED)
            g.fbox(-14, 14, 2, 3, -14, 14, TEMPLE)
            for x, z in ((-13, -4), (-9, -12), (0, -15), (9, -12), (13, -4), (-13, 6), (13, 6)):
                g.fbox(x - 1, x + 2, 3, 16, z - 1, z + 2, TEMPLE)
                g.fbox(x - 2, x + 3, 16, 18, z - 2, z + 3, GOLD)
            g.fbox(-6, 6, 3, 6, -6, 6, BASD); g.fbox(-7, 7, 6, 7, -7, 7, GOLD)
            g.fbox(-5, 5, 6, 7, -5, 5, LAVA, k=2)
            flame(g, 0, 0, 7, 9, 3)
            g.fbox(-5, 5, 3, 22, 9, 15, TEMPLED)                                 # statue : corps
            g.fbox(-4, 4, 22, 30, 9, 15, TEMPLE)                                 # tête
            g.fbox(-3, -1, 25, 27, 8, 9, HOT, k=3); g.fbox(1, 3, 25, 27, 8, 9, HOT, k=3)
            g.fbox(-6, -4, 30, 34, 10, 14, GOLD); g.fbox(4, 6, 30, 34, 10, 14, GOLD)
            flame(g, 0, 12, 30, 7, 2)
    return build


# --- repères retenus par le propriétaire (2026-12-07) : arche et crâne « les 3 mélangés » ------------------------------
def lava_arch_mixed(g):
    # Pilier gauche en orgues de basalte (v2), pilier droit massif à veines et cascade extérieure (v1), linteau complet
    # à clé de voûte jaune (v1), morceaux qui flottent au-dessus et cristaux d'obsidienne (v3, v2).
    # Piliers hors du couloir du gardien (|x| >= 33) ; rien sous 28 studs au-dessus des voies (Jetpack, IMP-037).
    for i, (dx, top) in enumerate(((0, 40), (3, 45), (6, 38), (8, 34))):
        x = -35 - dx
        g.fbox(x, x + 3, 0, top, -4, 4, (BAS, BASD, BASL, BAS)[i])
        g.fbox(x, x + 3, top - 1, top, -4, 4, BASL)
    g.fbox(-37, -35, 4, 32, -5, -4, LAVA, k=2); g.fbox(-37, -35, 4, 32, 4, 5, LAVA, k=2)
    g.fbox(31, 43, 0, 4, -5, 5, BASD)
    g.fbox(33, 41, 4, 38, -4, 4, BAS)
    for y in (14, 26):
        g.fbox(32, 42, y, y + 2, -5, 5, BASL)
    g.fbox(36, 38, 6, 34, -5, -4, LAVA, k=2); g.fbox(36, 38, 6, 34, 4, 5, LAVA, k=2)
    g.fbox(41, 44, 4, 40, -2, 2, LAVA, k=2)                                # cascade extérieure
    g.fbox(40, 48, 0, 1, -5, 5, HOT, k=3)
    g.fbox(-41, 42, 36, 42, -4, 4, BAS)
    g.fbox(-33, 33, 34, 36, -3, 3, BASD)
    g.fbox(-38, 40, 42, 44, -4, 4, RED)
    g.fbox(-3, 3, 35, 43, -5, -4, HOT, k=3); g.fbox(-3, 3, 35, 43, 4, 5, HOT, k=3)
    for x0, x1, y0 in ((-26, -18, 48), (12, 20, 50), (24, 30, 47)):
        g.fbox(x0, x1, y0, y0 + 4, -3, 3, BAS)                              # morceaux qui flottent
        g.fbox(x0 + 1, x1 - 1, y0 - 1, y0, -2, 2, LAVA, k=2)
    for x, h in ((-10, 7), (4, 5), (32, 6)):
        g.fbox(x, x + 2, 44, 44 + h, -1, 1, OBS); g.fbox(x, x + 2, 44 + h, 46 + h, -1, 1, OBSL)
    g.fbox(-1, 2, 44, 51, -1, 2, OBSL)


def dragon_skull_mixed(g):
    # Crâne à cornes (v1) dans un lac de lave (v3), lave qui coule de la gueule vers la piste et vertèbres (v2).
    g.fbox(-17, 17, 0, 1, -28, 28, BASD)
    g.fbox(-15, 15, 0, 1, -16, 14, LAVA, k=2)
    g.fbox(-8, 8, 0, 1, -10, 6, HOT, k=3)
    g.fbox(-9, 9, 1, 19, -4, 12, BONE)
    g.fbox(-10, 10, 15, 18, -6, -3, BONED)
    for x in (-7, 3):
        g.fcut(x, x + 4, 9, 15, -5, -2)
        g.fbox(x + 1, x + 3, 10, 13, -3, -2, HOT, k=3)
    g.fbox(-6, 6, 7, 12, -18, -4, BONE)
    g.fbox(-4, -2, 10, 12, -19, -17, LAVA, k=2); g.fbox(2, 4, 10, 12, -19, -17, LAVA, k=2)
    for x in (-5, -2, 1, 4):
        g.fbox(x, x + 1, 5, 7, -17, -15, WHITE)
    g.fbox(-6, 6, 1, 3, -16, -4, BONED)
    for x in (-4, 2):
        g.fbox(x, x + 1, 3, 5, -15, -13, WHITE)
    g.fbox(-5, 5, 1, 3, -14, -5, HOT, k=3)                                  # gueule pleine de lave
    g.fbox(-6, 6, 0, 1, -24, -16, LAVA, k=2); g.fbox(-3, 3, 0, 1, -27, -24, LAVA, k=2)
    for s in (-1, 1):
        x = 9 if s > 0 else -11
        g.fbox(x, x + 2, 16, 22, 4, 7, BONED)
        g.fbox(x, x + 2, 21, 24, 7, 11, BONE)
        g.fbox(x, x + 2, 22, 23, 11, 14, BONED)
    for i, z in enumerate((14, 18, 22)):
        g.fbox(-2, 2, 1, 5 - i // 2, z, z + 3, BONE)
        g.fbox(-1, 1, 5 - i // 2, 8 - i, z + 1, z + 2, BONED)
    for x, z in ((-13, 8), (11, -12), (-14, -10)):
        g.fbox(x, x + 3, 1, 2, z, z + 3, BASL)                                # croûtes


# --- obstacles (échelle 0,5 : 2 briques par stud) ------------------------------------------------------------------
def half_w(span):
    return span * 10 - 1                # demi-largeur en briques : largeur span × 10 - 1 studs


def basalt_obstacle(v):
    # Rocher de basalte : 8 studs de haut (16 briques), 5 de profondeur (10) ; veines de lave côté coureur (+z).
    def build(g):
        if v == 0:
            g.fbox(-8, 8, 0, 9, -5, 5, BASD)
            g.fbox(-7, 7, 9, 14, -4, 5, BAS)
            g.fbox(-4, 5, 14, 16, -3, 3, BASL)
            g.fbox(-6, 4, 5, 6, 5, 6, LAVA, k=2); g.fbox(1, 2, 6, 12, 5, 6, LAVA, k=2)
        else:
            g.fbox(-9, 1, 0, 11, -5, 5, BAS); g.fbox(-8, 0, 11, 16, -4, 4, BASL)
            g.fbox(1, 9, 0, 8, -4, 5, BASD); g.fbox(2, 7, 8, 10, -3, 4, RED)
            g.fbox(-7, -6, 2, 13, 5, 6, LAVA, k=2); g.fbox(2, 8, 4, 5, 5, 6, LAVA, k=2)
    return build


def spikes_obstacle(g):
    # Pics d'obsidienne : 9 studs (18 briques) au pic central, 4 de profondeur (8).
    g.fbox(-9, 9, 0, 2, -4, 4, BASD)
    for (x, h) in ((-7, 12), (-1, 18), (5, 13)):
        g.fbox(x, x + 4, 2, h - 3, -2, 2, OBS)
        g.fbox(x + 1, x + 3, h - 3, h, -1, 1, OBSL)
    g.fbox(0, 1, 6, 14, 2, 3, LAVA, k=2)                                     # reflet lumineux côté coureur
    g.fbox(-8, -4, 2, 4, 2, 4, OBSL)


def pillar_obstacle(g):
    # Colonne de basalte : 14 studs (28 briques), 4 de profondeur ; anneau de lave au tiers, chapeau rouge.
    g.fbox(-5, 5, 0, 2, -4, 4, BASD)
    g.fbox(-4, 4, 2, 26, -3, 3, BAS); g.fbox(-3, 3, 2, 26, -4, 4, BAS)
    g.fbox(-4, 4, 9, 10, -4, 4, LAVA, k=2)
    g.fbox(-1, 1, 12, 24, 3, 4, BASL)
    g.fbox(-5, 5, 26, 28, -4, 4, RED)


def crack_obstacle(span):
    # Fissure de lave : 1 stud de haut au plus (2 briques), 3 de profondeur (6). Lèvres sombres, lave au fond.
    def build(g):
        w = half_w(span)
        g.fbox(-w, w, 0, 2, -3, -2, BASD); g.fbox(-w, w, 0, 2, 2, 3, BAS)
        g.fbox(-w, w, 0, 1, -2, 2, LAVA, k=2)
        step = 2 * w // span
        for i in range(span):
            cx = -w + i * step + step // 2
            g.fbox(cx - 2, cx + 3, 0, 1, -1, 1, HOT, k=3)
            g.fbox(cx + 4, cx + 6, 1, 2, -2, 0, BASL)                       # croûte
    return build


def flow_obstacle(span):
    # Coulée de lave : 1 stud de haut, 8 de profondeur (16 briques). Bords de croûte, plaques flottantes.
    def build(g):
        w = half_w(span)
        g.fbox(-w, w, 0, 2, -8, -7, BASD); g.fbox(-w, w, 0, 2, 7, 8, BAS)
        g.fbox(-w, w, 0, 1, -7, 7, LAVA, k=2)
        step = 2 * w // span
        for i in range(span):
            cx = -w + i * step + step // 2
            g.fbox(cx - 4, cx + 4, 0, 1, -3, 3, HOT, k=3)
            g.fbox(cx - 7, cx - 4, 1, 2, 3, 6, BASD); g.fbox(cx + 3, cx + 6, 1, 2, -6, -4, BASL)
    return build


def ledge_obstacle(span):
    # Surplomb : dessous à 4 studs (8 briques), comme l'arche du désert ; piliers aux bords, gouttes figées.
    def build(g):
        w = half_w(span)
        g.fbox(-w, w, 8, 13, -4, 4, BAS)
        g.fbox(-w, w, 8, 9, -4, 4, BASD)
        g.fbox(-w - 1, w + 1, 13, 15, -4, 4, RED)
        for x0 in (-w - 1, w - 1):
            g.fbox(x0, x0 + 2, 0, 8, -3, 3, BASD)
        g.fbox(-w + 2, w - 2, 10, 11, 4, 5, LAVA, k=2)                         # fissure lumineuse côté coureur
        step = 2 * w // span
        for i in range(span):
            x = -w + i * step + step // 2
            g.fbox(x - 1, x + 1, 13, 15, 4, 5, HOT, k=3)
    return build


def geyser_vent(g):
    # Évent du geyser de lave (le jet et la lave « Prep » restent en pièces lisses dans Volcano.luau).
    g.fbox(-6, 6, 0, 2, -5, 5, BASD)
    g.fbox(-5, 5, 2, 4, -4, 4, BAS)
    g.fcut(-3, 3, 3, 4, -3, 3)
    g.fbox(-3, 3, 3, 4, -3, 3, LAVA, k=2)
    g.fbox(-1, 1, 3, 9, -1, 1, REDD)                                           # pilier repère
    g.fbox(-1, 1, 9, 10, -1, 1, HOT, k=3)
    for (x, z) in ((-5, 3), (4, -4), (3, 4)):
        g.fbox(x, x + 2, 4, 5, z, z + 1, BASL)


def fire_ball(g):
    # Rocher de feu : boule en gradins de 14 briques (7 studs), veines de lave ; tourne autour de x en roulant.
    def ball(x0, x1, c):
        g.fbox(x0, x1, 0, 14, -4, 4, c); g.fbox(x0, x1, 2, 12, -6, 6, c); g.fbox(x0, x1, 4, 10, -7, 7, c)
        g.fbox(x0, x1, 1, 13, -5, 5, c)
    ball(-6, 6, BAS)
    g.fbox(-7, 7, 4, 10, -3, 3, BAS)
    ball(-1, 1, LAVA)
    g.fbox(-7, 7, 6, 8, -1, 1, LAVA, k=2)
    g.fbox(2, 5, 13, 14, -2, 2, BASL); g.fbox(-5, -2, 0, 1, -2, 2, BASL)


def meteor_rock(g):
    # Roche qui tombe : bloc rouge en gradins (7 studs), flammes au sommet (elle tombe flammes en haut).
    g.fbox(-6, 6, 0, 12, -5, 5, REDD); g.fbox(-5, 5, 1, 11, -6, 6, REDD); g.fbox(-7, 7, 3, 9, -4, 4, RED)
    g.fbox(-4, 4, 12, 14, -4, 4, LAVA, k=2)
    g.fbox(-2, 2, 14, 17, -2, 2, HOT, k=3)
    g.fbox(-6, -3, 5, 7, -7, -6, LAVA, k=2); g.fbox(3, 6, 7, 9, 6, 7, LAVA, k=2)


def flood_bed(g):
    # Voie envahie (16 studs = 32 briques) : rebord côté coureur et fissures lumineuses en travers.
    g.fbox(-9, 9, 0, 1, 15, 16, BASD)
    for i, z in enumerate((-12, -5, 2, 9)):
        dx = (-2, 1, -1, 2)[i]
        g.fbox(-7 + dx, 7 + dx, 0, 1, z, z + 1, LAVA, k=2)
        g.fbox(-2 + dx, 2 + dx, 0, 1, z - 1, z, LAVA, k=2)


DECOR_GLOW = {2: hx('ff7a1e'), 3: hx('ffd040')}

# nom -> (fonction, taille de grille en unités de 3 briques (x, y, z), couleurs de lueur)
PROPS = {
    'BasaltRock': (basalt_rock, (5, 2, 3), DECOR_GLOW),
    'ObsidianSpire': (obsidian_spire, (3, 5, 3), None),
    'CharredTree': (charred_tree, (3, 4, 2), DECOR_GLOW),
    'EmberBush': (ember_bush, (2, 1, 2), DECOR_GLOW),
    'LavaPool': (lava_pool, (6, 1, 4), DECOR_GLOW),
    'Crater': (crater, (7, 6, 7), DECOR_GLOW),
    'DarkFormation': (dark_formation, (5, 7, 4), DECOR_GLOW),
    'CharBones': (bones, (4, 2, 2), None),
    'FireFlower': (fire_flower, (2, 2, 1), DECOR_GLOW),
    'Basalt1': (basalt_obstacle(0), (6, 6, 4), DECOR_GLOW),
    'Basalt2': (basalt_obstacle(1), (6, 6, 4), DECOR_GLOW),
    'ObsidianSpikes': (spikes_obstacle, (6, 6, 3), DECOR_GLOW),
    'BasaltPillar': (pillar_obstacle, (4, 10, 3), DECOR_GLOW),
    'LavaVent': (geyser_vent, (4, 4, 4), DECOR_GLOW),
    'FireBall': (fire_ball, (5, 5, 5), DECOR_GLOW),
    'MeteorRock': (meteor_rock, (5, 6, 5), DECOR_GLOW),
    'FloodBed': (flood_bed, (7, 1, 11), DECOR_GLOW),
}
PROPS['LavaArch'] = (lava_arch_mixed, (34, 19, 4), DECOR_GLOW)
PROPS['DragonSkull'] = (dragon_skull_mixed, (12, 9, 20), DECOR_GLOW)
for _v in (1, 2, 3):
    PROPS['MiniVolcano%d' % _v] = (mini_volcano(_v), (16, 15, 22), DECOR_GLOW)
    PROPS['FireTemple%d' % _v] = (fire_temple(_v), (12, 13, 14), DECOR_GLOW)
for _s in range(1, 6):
    _wu = (2 * half_w(_s)) // 3 + 2
    PROPS['LavaCrack%d' % _s] = (crack_obstacle(_s), (_wu, 1, 3), DECOR_GLOW)
    PROPS['LavaFlow%d' % _s] = (flow_obstacle(_s), (_wu, 1, 6), DECOR_GLOW)
    PROPS['Ledge%d' % _s] = (ledge_obstacle(_s), (_wu, 6, 3), DECOR_GLOW)

if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    name = next((a for a in argv if a in PROPS), 'LavaArch1')
    fn, size, glow = PROPS[name]
    g = Grid(*size, R=3)
    fn(g)
    g.export(name, HERE, glow=glow)
