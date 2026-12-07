# GREEDRUSH - désert de cendres (zone 4) en voxel : décor, repères et obstacles.
# Même pipeline que volcano_props.py (bld.Grid du skill LihFolk stud-voxel), converti par voxel_to_luau.py dans un seul
# module partagé (src/shared/Run/Biomes/AshProps.luau), construit par le client.
# Coordonnées en briques : x/z centrés, y depuis le sol, avant = -z.
#   * décor et repères à 1 stud par brique ; un repère de bord de piste a son avant (-z) tourné vers la piste ;
#   * obstacles à 0,5 stud par brique (dimensions exactes des ObstacleTypes d'AshDesert.luau) ; le coureur arrive par +z.
# Palette : cendre claire et charbon (lisibilité : obstacles sombres sur dalles claires), braises orange, or des
# œufs de phénix, et un feu d'esprit bleu-cyan qui ne brûle qu'ici (contraste froid dans un monde gris).
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get('LIHFOLK_VOXEL_SCRIPTS', os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts')))
from bld import Grid, hx

OUT = os.path.join(HERE, '..', '..', 'src', 'shared', 'Run', 'Biomes')
BUNDLE = 'AshProps'

EMB, GOLD, SPIRIT, CRACK = '000000', '000001', '000002', '000003'   # lueurs (DECOR_GLOW)
CH, CHD, CHL = hx('2c292b'), hx('1e1c1e'), hx('3e393b')          # charbon
ROCK, ROCKL = hx('4a4446'), hx('5e5658')                          # roche noircie
ASH, ASHD, ASHL, ASHW = hx('8e847c'), hx('7c736c'), hx('a89e94'), hx('cfc6bb')   # cendre
STONE, STONED, STONEL = hx('766c66'), hx('5e5652'), hx('8e847e')  # pierre des ruines
WOOD, WOODL = hx('342c28'), hx('4a3e38')                          # bois brûlé
BONE, BONED, BONEW = hx('bcb4a8'), hx('9a9286'), hx('e6dfd2')     # os
FEATHER, FEATHERD = hx('d8502a'), hx('a83a22')                     # plumes du phénix
RUST = hx('8a5a3c')
ACCENT = hx('ff00ff')                                              # couleur choisie en jeu (fleur)


def drift(g, x0, x1, z0, z1, h=1, c=None):
    """Congère de cendre en gradins (pied d'un prop)."""
    g.fbox(x0, x1, 0, h, z0, z1, c if c is not None else ASH)
    if x1 - x0 > 4 and z1 - z0 > 4:
        g.fbox(x0 + 2, x1 - 2, h, h + 1, z0 + 2, z1 - 2, ASHL)


# --- décor (1 stud par brique) ---------------------------------------------------------------------------------------
def dead_tree(v):
    def build(g):
        drift(g, -4, 4, -3, 4)
        if v == 1:   # tronc droit, deux branches coudées, une cassée
            g.fbox(-1, 1, 0, 11, -1, 1, WOOD)
            g.fbox(1, 4, 6, 7, -1, 0, WOOD); g.fbox(3, 4, 7, 11, -1, 0, WOODL)
            g.fbox(-4, -1, 8, 9, 0, 1, WOOD); g.fbox(-4, -3, 9, 13, 0, 1, WOODL)
            g.fbox(-1, 1, 11, 13, -1, 0, CHL)
            g.fbox(0, 1, 3, 4, -2, -1, EMB, k=2)                                     # braise dans l'écorce
        else:         # tronc penché en escalier, couronne de branches nues
            for i in range(6):
                g.fbox(-1 + i // 2, 1 + i // 2, i * 2, i * 2 + 2, -1, 1, WOOD)
            g.fbox(1, 6, 12, 13, -1, 0, WOOD); g.fbox(5, 6, 13, 16, -1, 0, WOODL)
            g.fbox(-3, 2, 11, 12, 0, 1, WOOD); g.fbox(-3, -2, 12, 15, 0, 1, WOODL)
            g.fbox(2, 3, 12, 17, 0, 1, CHL)
            g.fbox(1, 2, 5, 6, -2, -1, EMB, k=2)
    return build


def buried_rock(g):
    """Rocher noir qui s'enfonce dans une congère, croûte de cendre sur le dessus."""
    drift(g, -6, 7, -5, 5)
    g.fbox(-4, 3, 1, 5, -3, 3, CH)
    g.fbox(-3, 2, 5, 7, -2, 3, CHL)
    g.fbox(-2, 1, 7, 8, -1, 2, ASHW)
    g.fbox(3, 5, 1, 3, -2, 1, ROCK)


def burnt_stump(hot):
    def build(g):
        drift(g, -3, 3, -3, 3)
        g.fbox(-1, 1, 1, 4, -1, 1, WOOD)
        g.fbox(1, 2, 1, 2, -1, 0, WOODL); g.fbox(-2, -1, 1, 2, 0, 1, WOODL)
        if hot:
            g.fbox(-1, 1, 4, 5, -1, 1, EMB, k=2)
        else:
            g.fbox(-1, 1, 4, 5, -1, 1, CHL)
    return build


def ash_dune(g):
    """Dune de poussière en plaques empilées, crête claire."""
    g.fbox(-10, 10, 0, 2, -7, 7, ASHD)
    g.fbox(-8, 7, 2, 4, -5, 6, ASH)
    g.fbox(-5, 4, 4, 6, -3, 4, ASHL)
    g.fbox(-3, 2, 6, 7, -1, 3, ASHW)
    g.fbox(6, 9, 2, 3, -6, -4, CH)                                                   # caillou noir


def crater(hot):
    def build(g):
        g.fbox(-9, 9, 0, 2, -9, 9, CHD)
        g.fbox(-8, 8, 2, 4, -8, 8, CH)
        g.fbox(-7, 7, 4, 5, -7, 7, ROCKL)
        g.fcut(-5, 5, 1, 5, -5, 5)
        g.fbox(-5, 5, 1, 2, -5, 5, ASHD)
        if hot:
            g.fbox(-2, 2, 2, 3, -1, 2, EMB, k=2); g.fbox(-1, 1, 2, 3, 0, 1, GOLD, k=3)
        else:
            g.fbox(-2, 1, 2, 3, -2, 1, ASHL)
    return build


def ruin(g):
    """Carcasse de bâtisse : deux piliers inégaux, linteau tombé, gravats, suie."""
    g.fbox(-8, -4, 0, 13, -2, 2, STONE); g.fbox(-8, -4, 8, 9, -2, 2, CH)
    g.fbox(-9, -3, 13, 14, -3, 3, STONEL)
    g.fbox(4, 8, 0, 6, -2, 2, STONED); g.fbox(4, 8, 6, 7, -2, 2, CHL)
    g.fbox(-6, 8, 0, 2, 3, 6, STONE)                                                 # linteau tombé
    g.fbox(-4, -2, 0, 1, -6, -4, STONEL); g.fbox(1, 3, 0, 1, -5, -3, STONED); g.fbox(9, 11, 0, 1, 1, 3, STONE)
    g.fbox(-2, 2, 0, 1, -1, 2, ASH)


def ash_lily(g):
    """Lys de cendre : tige grise, pétales clairs, cœur de feu d'esprit (rare touche de magie)."""
    g.fbox(0, 1, 0, 3, 0, 1, ASHD)
    g.fbox(-1, 2, 3, 4, -1, 2, ACCENT)
    g.fbox(0, 1, 3, 5, 0, 1, SPIRIT, k=4)
    g.fbox(1, 3, 1, 2, 0, 1, ASHD); g.fbox(2, 3, 2, 3, 0, 1, ASHL)


def giant_bones(g):
    """Côtes géantes à moitié enterrées (détail de bord de piste)."""
    drift(g, -8, 8, -4, 4)
    for i, x in enumerate((-6, -2, 2, 6)):
        h = (5, 8, 7, 4)[i]
        g.fbox(x, x + 2, 1, h, -1, 1, BONE)
        g.fbox(x - 1 if x < 0 else x + 1, x + 1 if x < 0 else x + 3, h - 1, h, -1, 1, BONED)
    g.fbox(-7, 8, 1, 2, -2, 2, BONED)


# --- repère au-dessus de la piste : cage thoracique de titan ---------------------------------------------------------
def titan_ribs(g):
    # Trois côtes en arche qui enjambent la piste, colonne vertébrale au sommet, crâne couché sur le côté droit (yeux en
    # feu d'esprit), braises dans les vertèbres. Pieds hors du couloir du gardien (|x| >= 33) ; rien sous 34 studs
    # au-dessus du couloir (Jetpack à 28 studs, IMP-037).
    steps = ((33, 37, 0, 37), (27, 33, 34, 42), (18, 27, 39, 46), (8, 18, 43, 49), (0, 8, 46, 51))
    for z0 in (-14, -2, 10):
        for s in (-1, 1):
            for i, (a, b, y0, y1) in enumerate(steps):
                x0, x1 = (a, b) if s > 0 else (-b, -a)
                g.fbox(x0, x1, y0, y1, z0, z0 + 4, BONE if i % 2 == 0 else BONEW)
            x0, x1 = (32, 38) if s > 0 else (-38, -32)
            g.fbox(x0, x1, 0, 3, z0 - 1, z0 + 5, BONED)                               # pied enfoncé
            g.fbox(x0 - 1, x1 + 1, 0, 1, z0 - 2, z0 + 6, ASHL)
    # colonne vertébrale
    g.fbox(-3, 3, 50, 54, -17, 17, BONED)
    for z in range(-16, 17, 6):
        g.fbox(-4, 4, 51, 57, z, z + 3, BONE)
        g.fbox(-1, 1, 57, 61, z, z + 3, BONEW)
        g.fbox(-1, 1, 54, 55, z - 1, z, EMB, k=2)                                     # braise entre deux vertèbres
    # crâne posé au sol à droite, gueule vers la piste
    g.fbox(40, 56, 0, 12, -10, 6, BONE)
    g.fbox(41, 55, 12, 15, -8, 5, BONEW)
    g.fbox(41, 55, 0, 6, -16, -10, BONED)                                             # mâchoire
    for x in (42, 45, 49, 52):
        g.fbox(x, x + 2, 6, 8, -16, -14, BONEW)                                        # crocs
    for x in (42, 50):
        g.fcut(x, x + 4, 6, 10, -11, -8)
        g.fbox(x + 1, x + 3, 7, 9, -9, -8, SPIRIT, k=4)
    g.fbox(39, 58, 0, 1, -18, 8, ASHL)
    g.fbox(-46, -36, 0, 3, 4, 14, BONED); g.fbox(-44, -38, 3, 6, 6, 12, BONE)         # os brisé à gauche


# --- repères de bord de piste (avant -z vers la piste) -----------------------------------------------------------------
def ash_tower(v):
    def build(g):
        if v == 1:   # tour ronde (gradins), couronne brisée, fenêtres où rougeoient des braises, gravats
            g.fbox(-12, 12, 0, 3, -12, 12, STONED)
            g.fbox(-9, 9, 3, 30, -9, 9, STONE); g.fbox(-10, 10, 3, 30, -7, 7, STONE); g.fbox(-7, 7, 3, 30, -10, 10, STONE)
            for y in (10, 20):
                g.fbox(-11, 11, y, y + 1, -8, 8, STONEL); g.fbox(-8, 8, y, y + 1, -11, 11, STONEL)
            g.fbox(-10, 10, 18, 22, -10, 10, CH)                                       # suie de l'incendie
            for y in (6, 16, 25):
                g.fcut(-2, 2, y, y + 4, -11, -9)
                g.fbox(-2, 2, y, y + 4, -10, -9, EMB if y != 25 else GOLD, k=2 if y != 25 else 3)
            for x0, x1, top in ((-10, -4, 38), (-4, 2, 34), (2, 7, 36), (7, 10, 32)):   # couronne brisée
                g.fbox(x0, x1, 30, top, -10, 10, STONE if top % 4 else STONEL)
            g.fcut(-7, 7, 31, 38, -7, 7)
            g.fbox(-6, 6, 30, 31, -6, 6, EMB, k=2)                                     # brasier éteint qui rougeoit
            for x, z, s in ((12, -10, 3), (-14, -8, 2), (8, -14, 2), (-9, 12, 3)):
                g.fbox(x, x + s, 0, s, z, z + s, STONEL)
        elif v == 2:  # deux tours reliées par un pont effondré, feu d'esprit dans la lanterne du pont
            for x0 in (-14, 6):
                g.fbox(x0, x0 + 8, 0, 3, -6, 6, STONED)
                g.fbox(x0 + 1, x0 + 7, 3, 32 if x0 < 0 else 26, -4, 4, STONE)
                g.fbox(x0, x0 + 8, 32 if x0 < 0 else 26, 34 if x0 < 0 else 28, -5, 5, STONEL)
                g.fbox(x0 + 2, x0 + 6, 14, 15, -5, -4, CH)
                g.fcut(x0 + 3, x0 + 5, 18, 22, -5, -3); g.fbox(x0 + 3, x0 + 5, 18, 22, -4, -3, EMB, k=2)
            g.fbox(-6, -1, 22, 25, -3, 3, STONE); g.fbox(1, 6, 18, 21, -3, 3, STONE)    # moitiés du pont
            g.fbox(-1, 1, 0, 6, -2, 2, STONED); g.fbox(-3, 3, 0, 2, -4, 4, STONEL)    # morceau tombé
            g.fbox(-3, -2, 16, 22, -1, 0, CH); g.fbox(-4, -1, 13, 16, -2, 1, CH)       # chaîne
            g.fbox(-3, -1, 11, 13, -1, 1, SPIRIT, k=4)                                  # lanterne d'esprit
            for x0 in (-14, 6):
                g.fbox(x0 + 1, x0 + 7, 34 if x0 < 0 else 28, 35 if x0 < 0 else 29, -4, 4, CHL)
        else:         # tour penchée en escalier, cloche fendue au sommet, bannière en lambeaux
            for i in range(8):
                dx = i
                g.fbox(-6 + dx, 6 + dx, i * 4, i * 4 + 4, -6, 6, STONE if i % 2 == 0 else STONED)
            g.fbox(-6, 18, 0, 2, -9, 9, STONED)
            g.fbox(0, 14, 32, 34, -7, 7, STONEL)
            for x in (1, 12):
                g.fbox(x, x + 2, 34, 42, -6, -4, STONE); g.fbox(x, x + 2, 34, 42, 4, 6, STONE)
            g.fbox(0, 15, 42, 44, -7, 7, STONEL)
            g.fbox(4, 10, 35, 40, -3, 3, RUST); g.fbox(5, 9, 40, 41, -2, 2, RUST)       # cloche
            g.fbox(6, 8, 34, 35, -1, 1, GOLD, k=3)
            g.fbox(2, 5, 18, 30, -7, -6, FEATHERD); g.fbox(2, 4, 14, 18, -7, -6, FEATHER)   # bannière
            g.fbox(3, 5, 22, 24, -8, -7, EMB, k=2)
            for x, z in ((-10, -10), (14, -12), (18, 6)):
                g.fbox(x, x + 3, 0, 2, z, z + 3, STONEL)
    return build


def phoenix_nest(v):
    def build(g):
        def nest(cx, cy, cz, r):
            g.fbox(cx - r, cx + r, cy, cy + 2, cz - r, cz + r, WOOD)
            g.fbox(cx - r - 1, cx + r + 1, cy + 2, cy + 4, cz - r - 1, cz + r + 1, WOODL)
            g.fbox(cx - r + 1, cx + r - 1, cy + 4, cy + 5, cz - r - 2, cz + r + 2, WOOD)
            g.fbox(cx - r - 2, cx + r + 2, cy + 4, cy + 5, cz - r + 1, cz + r - 1, WOOD)
            g.fcut(cx - r + 1, cx + r - 1, cy + 2, cy + 5, cz - r + 1, cz + r - 1)
            g.fbox(cx - r + 1, cx + r - 1, cy + 2, cy + 3, cz - r + 1, cz + r - 1, ASHD)

        def egg(cx, cy, cz, c, k):
            g.fbox(cx - 2, cx + 2, cy, cy + 6, cz - 2, cz + 2, c, k=k)
            g.fbox(cx - 3, cx + 3, cy + 1, cy + 5, cz - 1, cz + 1, c, k=k)
            g.fbox(cx - 1, cx + 1, cy + 6, cy + 7, cz - 1, cz + 1, c, k=k)

        if v == 1:   # nid au sommet d'une aiguille de roche, un grand œuf d'or, plumes tombées en bas
            for i, (r, c) in enumerate(((9, CHD), (7, CH), (5, ROCK), (4, CH))):
                g.fbox(-r, r, i * 7, i * 7 + 7, -r, r, c)
            nest(0, 28, 0, 7)
            egg(0, 31, 0, GOLD, 3)
            g.fbox(-1, 1, 30, 31, -3, 3, EMB, k=2)
            for x, z in ((-12, -12), (10, -14), (13, 6)):
                g.fbox(x, x + 3, 0, 1, z, z + 1, FEATHER); g.fbox(x + 1, x + 2, 0, 1, z + 1, z + 3, FEATHERD)
            drift(g, -14, 14, -14, 14)
        elif v == 2:  # grand nid au sol entre deux arbres morts, trois œufs (or, braise, esprit)
            drift(g, -17, 17, -15, 15)
            nest(0, 1, 0, 10)
            egg(-5, 4, 2, GOLD, 3); egg(4, 4, 3, EMB, 2); egg(0, 4, -4, SPIRIT, 4)
            for s in (-1, 1):
                x = s * 15
                g.fbox(x - 1, x + 1, 0, 20, -1, 1, WOOD)
                if s > 0:
                    g.fbox(x, x + 5, 14, 15, -1, 0, WOOD)
                else:
                    g.fbox(x - 5, x, 14, 15, -1, 0, WOOD)
                g.fbox(x - 1, x + 1, 20, 22, -1, 0, WOODL)
            for x, z in ((-9, -12), (8, -13), (12, 10), (-13, 9)):
                g.fbox(x, x + 3, 1, 2, z, z + 1, FEATHER)
        else:         # phénix de pierre qui renaît : ailes déployées incrustées de braises, au-dessus d'un brasier
            g.fbox(-8, 8, 0, 4, -8, 8, STONED); g.fbox(-6, 6, 4, 6, -6, 6, STONE)
            g.fbox(-4, 4, 6, 7, -4, 4, EMB, k=2); g.fbox(-2, 2, 6, 7, -2, 2, GOLD, k=3)
            g.fbox(-3, 3, 7, 20, -3, 3, STONE)                                         # corps
            g.fbox(-2, 2, 20, 26, -4, 2, STONEL)                                       # cou et tête
            g.fbox(-1, 1, 23, 25, -6, -4, RUST)                                        # bec
            g.fbox(-2, -1, 23, 24, -4, -3, SPIRIT, k=4); g.fbox(1, 2, 23, 24, -4, -3, SPIRIT, k=4)
            for s in (-1, 1):   # ailes déployées : plaques qui montent vers l'extérieur, rémiges rouges qui pendent
                for i, (a, b, y0, y1) in enumerate(((2, 9, 15, 19), (8, 15, 18, 22), (13, 19, 21, 25), (17, 22, 24, 28))):
                    x0, x1 = (a, b) if s > 0 else (-b, -a)
                    g.fbox(x0, x1, y0, y1, -2, 3, STONE if i % 2 == 0 else STONEL)
                    g.fbox(x0, x1, y1 - 1, y1, -3, -2, EMB if i < 3 else GOLD, k=2 if i < 3 else 3)
                    g.fbox(x0 + 1, x1 - 1, y0 - 4 + i % 2, y0, -1, 2, FEATHER if i % 2 == 0 else FEATHERD)
            g.fbox(-3, 3, 7, 14, 3, 9, STONED); g.fbox(-2, 2, 4, 8, 9, 12, STONE)       # queue
            g.fbox(-1, 1, 26, 30, -1, 1, FEATHER); g.fbox(-1, 1, 30, 32, -1, 1, EMB, k=2)   # aigrette de feu
    return build


def ash_colossus(g):
    # Colosse de pierre à genoux, à moitié enseveli, la main droite levée tient une lanterne de feu d'esprit ; fissures
    # de braise sur le torse, yeux d'esprit (mélange : statue gardienne + lanterne + ensevelissement).
    drift(g, -22, 22, -20, 20, 2)
    g.fbox(-14, 14, 2, 8, -6, 14, STONED)                                              # genoux et jambes sous la cendre
    g.fbox(-12, 12, 8, 30, -2, 12, STONE)                                              # torse
    g.fbox(-13, 13, 26, 32, -3, 13, STONEL)                                            # épaules
    g.fbox(-6, 6, 32, 44, 0, 10, STONE)                                                # tête
    g.fbox(-7, 7, 44, 46, -1, 11, STONEL); g.fbox(-5, -3, 46, 50, 2, 5, STONE); g.fbox(3, 5, 46, 50, 2, 5, STONE)   # couronne
    g.fbox(-4, -1, 37, 39, -1, 0, SPIRIT, k=4); g.fbox(1, 4, 37, 39, -1, 0, SPIRIT, k=4)
    g.fbox(-3, 3, 33, 34, -1, 0, CH)                                                   # bouche
    for (x0, x1, y0, y1) in ((-7, -5, 10, 13), (-5, -3, 12, 15), (-3, -1, 14, 18), (-2, 0, 17, 20), (0, 2, 19, 22),
                             (1, 3, 21, 25), (3, 5, 24, 27), (-4, -2, 18, 20), (-6, -4, 19, 21)):
        g.fbox(x0, x1, y0, y1, -3, -2, EMB, k=2)                                       # fissure de braise en zigzag
    g.fbox(-20, -13, 12, 30, -1, 9, STONED)                                            # bras gauche posé
    g.fbox(-21, -12, 2, 12, -4, 6, STONE)                                              # main gauche au sol
    g.fbox(13, 20, 22, 30, -1, 9, STONED)                                              # bras droit levé
    g.fbox(15, 21, 30, 46, 0, 7, STONE)
    g.fbox(14, 22, 46, 50, -1, 8, STONEL)                                              # main
    g.fbox(17, 19, 50, 53, 2, 4, CH)
    g.fbox(15, 21, 53, 60, 0, 6, CHL); g.fcut(16, 20, 54, 59, -1, 7)                   # lanterne
    g.fbox(16, 20, 54, 59, 1, 5, SPIRIT, k=4)
    g.fbox(15, 21, 60, 61, 0, 6, CH)
    for x, z in ((-18, -16), (14, -15), (19, 14)):
        g.fbox(x, x + 4, 2, 4, z, z + 3, STONEL)


# --- obstacles (échelle 0,5 : 2 briques par stud) ------------------------------------------------------------------
def half_w(span):
    return span * 10 - 1                # demi-largeur en briques : largeur span × 10 - 1 studs


def charred_rock(v):
    # Rocher calciné : 8 studs de haut (16 briques), 5 de profondeur (10) ; braises côté coureur (+z).
    def build(g):
        if v == 0:
            g.fbox(-8, 8, 0, 10, -5, 5, CH)
            g.fbox(-6, 6, 10, 14, -4, 5, CHL)
            g.fbox(-4, 4, 14, 16, -3, 3, ASHW)
            g.fbox(-5, -3, 3, 5, 5, 6, EMB, k=2); g.fbox(2, 4, 6, 9, 5, 6, EMB, k=2)
        else:
            g.fbox(-9, -1, 0, 15, -5, 5, CH); g.fbox(-8, -2, 15, 16, -4, 4, ASHW)
            g.fbox(1, 9, 0, 11, -4, 5, CHL); g.fbox(2, 8, 11, 12, -3, 4, ASHL)
            g.fbox(-1, 1, 1, 13, 4, 6, EMB, k=2)                                       # rocher fendu, braise au cœur
    return build


def fallen_pillar(g):
    # Colonne brisée : 11 studs (22 briques), 4 de profondeur (8) ; tambours décalés, suie.
    g.fbox(-6, 6, 0, 3, -4, 4, STONED)
    g.fbox(-4, 4, 3, 13, -4, 4, STONE); g.fbox(-5, 5, 3, 13, -3, 3, STONE)
    g.fbox(-5, 5, 9, 11, -4, 4, CH)
    g.fbox(-3, 5, 13, 19, -3, 3, STONEL)
    g.fbox(-3, 2, 19, 22, -2, 3, STONED)
    g.fbox(-1, 1, 5, 7, 4, 5, EMB, k=2)


def burnt_log(span):
    # Tronc carbonisé : 2,5 studs (5 briques), 3 de profondeur (6) ; lignes de braise côté coureur, moignons.
    def build(g):
        w = half_w(span)
        g.fbox(-w, w, 0, 4, -3, 3, WOOD)
        g.fbox(-w + 1, w - 1, 4, 5, -2, 2, WOODL)
        g.fbox(-w, -w + 2, 0, 4, -3, 3, CHL); g.fbox(w - 2, w, 0, 4, -3, 3, CHL)     # bouts du tronc
        step = 2 * w // span
        for i in range(span):
            cx = -w + i * step + step // 2
            g.fbox(cx - 3, cx + 2, 2, 3, 3, 4, EMB, k=2)
            g.fbox(cx + 3, cx + 5, 4, 6, -1, 1, WOOD)
            g.fbox(cx - 6, cx - 3, 4, 5, -2, 0, ASHW)
    return build


def crevasse(span):
    # Crevasse refroidie : 1 stud de haut au plus (2 briques), 4 de profondeur (8) ; lèvres, fond noir, lueur rouge.
    def build(g):
        w = half_w(span)
        g.fbox(-w, w, 0, 2, -4, -2, CHL); g.fbox(-w, w, 0, 2, 2, 4, CH)
        g.fbox(-w, w, 0, 1, -2, 2, CHD)
        step = 2 * w // span
        for i in range(span):
            cx = -w + i * step + step // 2
            g.fbox(cx - 5, cx + 4, 0, 1, -1, 1, CRACK, k=5)
            g.fbox(cx + 5, cx + 7, 1, 2, -3, -1, ASHL)
    return build


def ash_mound(span):
    # Dune de cendres : 2,2 studs (4 briques + crête), 6 de profondeur (12) ; plaques empilées, crête claire.
    def build(g):
        w = half_w(span)
        g.fbox(-w, w, 0, 2, -6, 6, ASHD)
        g.fbox(-w + 2, w - 2, 2, 3, -4, 5, ASH)
        g.fbox(-w + 4, w - 4, 3, 4, -2, 3, ASHL)
        step = 2 * w // span
        for i in range(span):
            cx = -w + i * step + step // 2
            g.fbox(cx - 3, cx + 3, 4, 5, -1, 2, ASHW)
            g.fbox(cx + 4, cx + 6, 2, 4, 5, 7, CH)                                     # caillou noir côté coureur
    return build


def dune_crust(span):
    # Effondrement de dune, partie toujours visible : croûte claire fendue de lignes noires (8 studs = 16 briques).
    def build(g):
        w = half_w(span)
        g.fbox(-w, w, 0, 1, -8, 8, ASHL)
        step = 2 * w // span
        for i in range(span):
            cx = -w + i * step + step // 2
            for j, z in enumerate((-5, 0, 5)):
                dx = (-2, 1, -1)[j]
                g.fbox(cx - 6 + dx, cx + 6 + dx, 0, 1, z, z + 1, CHD)
    return build


def black_arch(span):
    # Arche de roche noire : dessous à 4 studs (8 briques ; la collision est à 3,6), piliers aux bords.
    def build(g):
        w = half_w(span)
        for x0 in (-w - 1, w - 2):
            g.fbox(x0, x0 + 3, 0, 8, -3, 3, CH)
        g.fbox(-w - 1, w + 1, 8, 13, -4, 4, CH)
        g.fbox(-w, w, 8, 9, -4, 4, CHD)
        g.fbox(-w + 2, w - 2, 13, 15, -3, 3, ASHW)
        step = 2 * w // span
        for i in range(span):
            x = -w + i * step + step // 2
            g.fbox(x - 1, x + 1, 10, 12, 4, 5, EMB, k=2)
    return build


def rock_rib(span):
    # Côte de roche : même gabarit que l'arche ; linteau en marches, côtes d'os qui se dressent dessus.
    def build(g):
        w = half_w(span)
        for x0 in (-w - 1, w - 2):
            g.fbox(x0, x0 + 3, 0, 8, -3, 3, CHL)
        g.fbox(-w - 1, w + 1, 8, 12, -4, 4, CHL)
        g.fbox(-w, w, 12, 14, -3, 3, CH)
        n = max(2, span + 1)
        for i in range(n):
            x = -w + (2 * w * i) // (n - 1) if n > 1 else 0
            x = max(-w, min(w - 2, x))
            g.fbox(x, x + 2, 14, 20, -1, 1, BONE)
            g.fbox(x, x + 2, 18, 20, 1, 3, BONEW)
    return build


def dust_pile(g):
    # Tourbillon de poussière, partie toujours visible : tas de poussière cerclé de pierres (colonne en pièces lisses).
    g.fbox(-4, 4, 0, 2, -4, 4, ASHL)
    g.fbox(-2, 2, 2, 3, -2, 2, ASHW)
    for (x, z) in ((-7, -2), (5, -5), (6, 3), (-4, 5)):
        g.fbox(x, x + 2, 0, 2, z, z + 2, CH)


def fall_stones(g):
    # Pierres qui tombent : amas de 6 studs (12 briques), braise dans une fissure.
    g.fbox(-6, 4, 0, 9, -5, 5, STONED)
    g.fbox(-4, 6, 3, 12, -4, 4, STONE)
    g.fbox(-6, -2, 8, 11, -3, 2, CHL)
    g.fbox(0, 2, 4, 10, 4, 5, EMB, k=2)


def ash_bulge(g):
    # Rocher qui émerge, partie toujours visible : bosse de cendre fendue (6 studs de profondeur = 12 briques).
    g.fbox(-7, 7, 0, 1, -6, 6, ASH)
    g.fbox(-5, 5, 1, 2, -4, 4, ASHL)
    for z, dx in ((-3, -1), (0, 1), (3, 0)):
        g.fbox(-4 + dx, 4 + dx, 2, 3, z, z + 1, CHD)


def emerge_boulder(g):
    # Rocher qui sort du sol : 8 studs (16 briques), croûte de cendre, braise au cœur.
    g.fbox(-6, 6, 0, 12, -5, 5, CH)
    g.fbox(-4, 5, 12, 15, -4, 4, CHL)
    g.fbox(-3, 4, 15, 16, -3, 3, ASHW)
    g.fbox(-2, 0, 5, 8, 5, 6, EMB, k=2); g.fbox(-1, 0, 4, 9, 5, 6, GOLD, k=3)


DECOR_GLOW = {2: hx('ff8232'), 3: hx('ffd040'), 4: hx('6fe0ff'), 5: hx('962618')}

# nom -> (fonction, taille de grille en unités de 3 briques (x, y, z), couleurs de lueur)
PROPS = {
    'DeadTree1': (dead_tree(1), (3, 5, 3), DECOR_GLOW),
    'DeadTree2': (dead_tree(2), (5, 6, 3), DECOR_GLOW),
    'BuriedRock': (buried_rock, (5, 3, 4), DECOR_GLOW),
    'BurntStump': (burnt_stump(True), (2, 2, 2), DECOR_GLOW),
    'ColdStump': (burnt_stump(False), (2, 2, 2), DECOR_GLOW),
    'AshDune': (ash_dune, (7, 3, 5), DECOR_GLOW),
    'ColdCrater': (crater(False), (7, 2, 7), DECOR_GLOW),
    'EmberCrater': (crater(True), (7, 2, 7), DECOR_GLOW),
    'Ruin': (ruin, (8, 5, 5), DECOR_GLOW),
    'AshLily': (ash_lily, (2, 2, 1), DECOR_GLOW),
    'GiantBones': (giant_bones, (6, 3, 3), DECOR_GLOW),
    'TitanRibs': (titan_ribs, (39, 21, 12), DECOR_GLOW),
    'AshColossus': (ash_colossus, (15, 21, 14), DECOR_GLOW),
    'CharredRock1': (charred_rock(0), (6, 6, 4), DECOR_GLOW),
    'CharredRock2': (charred_rock(1), (6, 6, 4), DECOR_GLOW),
    'FallenPillar': (fallen_pillar, (4, 8, 3), DECOR_GLOW),
    'DustPile': (dust_pile, (5, 1, 5), DECOR_GLOW),
    'FallStones': (fall_stones, (5, 4, 4), DECOR_GLOW),
    'AshBulge': (ash_bulge, (5, 1, 4), DECOR_GLOW),
    'EmergeBoulder': (emerge_boulder, (4, 6, 4), DECOR_GLOW),
}
for _v in (1, 2, 3):
    PROPS['AshTower%d' % _v] = (ash_tower(_v), (14, 16, 10), DECOR_GLOW)
    PROPS['PhoenixNest%d' % _v] = (phoenix_nest(_v), (15, 13, 12), DECOR_GLOW)
for _s in range(1, 6):
    _wu = (2 * half_w(_s)) // 3 + 2
    PROPS['BurntLog%d' % _s] = (burnt_log(_s), (_wu, 2, 3), DECOR_GLOW)
    PROPS['Crevasse%d' % _s] = (crevasse(_s), (_wu, 1, 3), DECOR_GLOW)
    PROPS['AshMound%d' % _s] = (ash_mound(_s), (_wu, 2, 5), DECOR_GLOW)
    PROPS['DuneCrust%d' % _s] = (dune_crust(_s), (_wu, 1, 6), DECOR_GLOW)
    PROPS['BlackArch%d' % _s] = (black_arch(_s), (_wu, 6, 3), DECOR_GLOW)
    PROPS['RockRib%d' % _s] = (rock_rib(_s), (_wu, 7, 3), DECOR_GLOW)

if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    name = next((a for a in argv if a in PROPS), 'TitanRibs')
    fn, size, glow = PROPS[name]
    g = Grid(*size, R=3)
    fn(g)
    g.export(name, HERE, glow=glow)
