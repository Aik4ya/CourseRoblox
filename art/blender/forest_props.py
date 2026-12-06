# GREEDRUSH - forêt enchantée de la course en voxel (IMP-034) : décor, repères magiques et obstacles.
# Même pipeline que les props du hub (bld.Grid du skill LihFolk stud-voxel), converti par voxel_to_luau.py.
# Les props de la course sont construits par le client : ils vont dans un seul module partagé
# (src/shared/Run/Biomes/ForestProps.luau), pas dans les VoxelProps du serveur.
#   blender -b --factory-startup --python forest_props.py -- render <Prop>     (rendu facultatif)
# Coordonnées en briques : x/z centrés, y depuis le sol, avant = -z.
# Échelles (studs par brique) dans Forest.luau : décor et repères 1 (× hasard), obstacles 0,5 (dimensions exactes).
# Budget : la courbure du monde déplace chaque bloc à chaque image ; formes en gradins à peu de blocs.
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get('LIHFOLK_VOXEL_SCRIPTS', os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts')))
from bld import Grid, hx

OUT = os.path.join(HERE, '..', '..', 'src', 'shared', 'Run', 'Biomes')
BUNDLE = 'ForestProps'

GLOW, GLOW2 = '000000', '000001'   # couleurs de lueur (remplacées par le dict de chaque prop)
WOOD, WOODD, WOODL, CREAM = hx('7d5532'), hx('5e3d22'), hx('9a6b40'), hx('e1be82')
G, GD, GL = hx('5ac83c'), hx('3f9a32'), hx('8ee04a')            # feuillage clair
F, FD, FL = hx('3c9a46'), hx('2c7a3a'), hx('5cbf5a')            # feuillage sombre (sapins, ronces)
PINK, PINKD, PINKL = hx('ff8cc8'), hx('e066a8'), hx('ffb3dc')
PURP, PURPD, PURPL = hx('aa6ee6'), hx('8650c0'), hx('c99af5')
ROCK, ROCKD, ROCKL = hx('969aa6'), hx('767a86'), hx('b9bcc6')
STONE, STONED = hx('c9c2b0'), hx('a59d8a')
MOSS = hx('5cae3c')
STEM, WHITE, RED, YELLOW = hx('f5ebd2'), hx('ffffff'), hx('e8423a'), hx('ffe65a')
THORN = hx('d8283c')
ORANGE = hx('f39a3c')
ACCENT = hx('ff00ff')                                            # couleur choisie en jeu (Forest.Colors)


# --- décor ---------------------------------------------------------------------------------------------------------
def trunk(g, top, w=1):
    g.fbox(-w, w, 0, top, -w, w, WOOD)
    g.fbox(-w - 1, w + 1, 0, 1, -w - 1, w + 1, WOODD)                                         # pied évasé (1 bloc)


def canopy(g, y, r, h, main, dark, light, cross=True):
    """Feuillage : ventre sombre dessous, chapeau clair dessus, posés à l'extérieur du bloc principal pour ne pas
    le découper (peu de blocs) ; en croix (coins abattus) pour le grand étage, carré sinon."""
    if cross:
        g.fbox(-r, r, y, y + h, -r + 2, r - 2, main); g.fbox(-r + 2, r - 2, y, y + h, -r, r, main)
    else:
        g.fbox(-r, r, y, y + h, -r, r, main)
    g.fbox(-r + 2, r - 2, y - 1, y, -r + 2, r - 2, dark)
    g.fbox(-r + 2, r - 2, y + h, y + h + 1, -r + 2, r - 2, light)


def tree_round(main, dark, light):
    def build(g):
        trunk(g, 9)
        g.fbox(1, 4, 6, 7, -1, 0, WOOD)
        canopy(g, 8, 6, 5, main, dark, light)
        canopy(g, 13, 3, 3, main, dark, light, cross=False)
        g.fbox(-7, -6, 10, 11, -2, -1, RED); g.fbox(6, 7, 11, 12, 2, 3, RED)   # fruits posés hors du feuillage
        g.fbox(3, 4, 0, 1, 2, 3, STEM); g.fbox(2, 5, 1, 2, 1, 4, RED)         # champignon au pied (IMP-038)
        g.fbox(3, 4, 2, 3, 2, 3, WHITE)
    return build


def tree_tall(g):
    trunk(g, 6)
    for (y0, r) in ((5, 6), (9, 5), (12, 3)):
        g.fbox(-r, r, y0, y0 + 3, -r, r, F)
        g.fbox(-r + 1, r - 1, y0 + 3, y0 + 4, -r + 1, r - 1, FL)
    g.fbox(-1, 1, 16, 18, -1, 1, FL)
    g.fbox(-5, -4, 4, 5, 2, 3, WOODL); g.fbox(4, 5, 8, 9, -3, -2, WOODL)      # pommes de pin (IMP-038)


def tree_magic(main, dark, light):
    def build(g):
        trunk(g, 11, 2)
        g.fbox(2, 5, 7, 9, -1, 1, WOODD); g.fbox(4, 6, 9, 11, -1, 1, WOODD)   # branche tordue
        canopy(g, 10, 8, 3, main, dark, light)
        canopy(g, 13, 5, 3, main, dark, light, cross=False)
        g.fbox(-2, 2, 16, 18, -2, 2, light)
        for (x, y, z) in ((-9, 9, -5), (8, 12, -6), (-6, 15, 5), (8, 8, 4)):  # lucioles, hors du feuillage
            g.fbox(x, x + 1, y, y + 1, z, z + 1, GLOW, k=2)
        for (x, z, n) in ((-6, -3, 4), (5, 5, 3)):                             # lianes lumineuses
            g.fbox(x, x + 1, 10 - n, 10, z, z + 1, GLOW2, k=3)
    return build


def tree_far(main, light):
    def build(g):
        g.fbox(-1, 1, 0, 7, -1, 1, WOODD)
        g.fbox(-5, 5, 6, 13, -5, 5, main)
        g.fbox(-3, 3, 13, 16, -3, 3, light)
    return build


def mushrooms(g):
    for (x, z, h, r) in ((0, 0, 5, 3), (5, 3, 2, 2), (-4, 3, 3, 2)):
        g.fbox(x - 1, x + 1, 0, h, z - 1, z + 1, STEM)
        g.fbox(x - r, x + r, h, h + 2, z - r, z + r, ACCENT)
        g.fbox(x - r + 1, x + r - 1, h + 2, h + 3, z - r + 1, z + r - 1, ACCENT)
        if r > 2: g.fbox(x, x + 1, h + 3, h + 4, z - 1, z, WHITE)               # point blanc (IMP-038)


def bush(g):
    g.fbox(-4, 4, 0, 3, -2, 2, ACCENT); g.fbox(-2, 2, 0, 3, -4, 4, ACCENT)
    g.fbox(-2, 2, 3, 5, -2, 2, ACCENT)
    for (x, y, z) in ((-3, 2, -3), (2, 3, -3), (3, 1, 2)):
        g.fbox(x, x + 1, y, y + 1, z, z + 1, RED)
    g.fbox(-1, 0, 5, 6, 0, 1, YELLOW); g.fbox(1, 2, 5, 6, -2, -1, WHITE)        # fleurs sur le dessus (IMP-038)


def rock(g):
    g.fbox(-4, 4, 0, 2, -3, 3, ROCKD)
    g.fbox(-3, 3, 2, 4, -3, 2, ROCK)
    g.fbox(-2, 1, 4, 5, -2, 1, ROCKL)
    g.fbox(-3, 0, 4, 5, 0, 2, MOSS); g.fbox(0, 3, 2, 3, -4, -3, MOSS)
    g.fbox(4, 6, 0, 2, 1, 3, ROCK)
    g.fbox(5, 6, 2, 3, 2, 3, STEM); g.fbox(4, 7, 3, 4, 1, 4, GLOW, k=2)        # champignon lumineux (IMP-038)
    g.fbox(-6, -5, 0, 1, -1, 0, STEM); g.fbox(-7, -4, 1, 2, -2, 1, GLOW, k=2)


def flowers(g):
    for (x, z, h) in ((-2, -1, 2), (1, -2, 3), (0, 2, 2)):
        g.fbox(x, x + 1, 0, h, z, z + 1, MOSS)
        g.fbox(x - 1, x + 2, h, h + 1, z - 1, z + 2, ACCENT)
        g.fbox(x, x + 1, h + 1, h + 2, z, z + 1, YELLOW)


def stump(g):
    """Souche moussue (IMP-038) : cernes sur le dessus, champignons en console, petit champignon lumineux."""
    g.fbox(-4, 4, 0, 1, -4, 4, WOODD)
    g.fbox(-3, 3, 1, 4, -3, 3, WOOD)
    g.fbox(-2, 2, 4, 5, -2, 2, WOODL); g.fbox(-1, 1, 4, 5, -1, 1, CREAM)
    g.fbox(-3, -1, 4, 5, 1, 3, MOSS); g.fbox(-4, -3, 1, 3, -2, 1, MOSS)
    g.fbox(3, 5, 2, 3, -2, 0, ORANGE); g.fbox(3, 4, 3, 4, 1, 2, ORANGE)
    g.fbox(-6, -5, 0, 1, 3, 4, STEM); g.fbox(-7, -4, 1, 2, 2, 5, GLOW, k=2)


def crystal(g):
    g.fbox(-2, 3, 0, 1, -2, 3, ROCKD)
    g.fbox(0, 2, 1, 6, 0, 2, GLOW, k=2)
    g.fbox(2, 3, 1, 4, 1, 2, GLOW, k=2); g.fbox(-1, 0, 1, 3, 0, 1, GLOW, k=2)


# --- repères magiques ----------------------------------------------------------------------------------------------
def root_arch(g):
    # Arche de racines au-dessus de la piste : piliers hors du couloir du gardien (|x| >= 33). Lanternes à 29 studs ou plus :
    # au-dessus du Jetpack et de sa caméra (vers 26, IMP-037).
    for s in (-1, 1):
        x0 = 33 if s > 0 else -40
        g.fbox(x0 - 1, x0 + 8, 0, 4, -4, 4, WOODD)                    # pied évasé
        g.fbox(x0, x0 + 7, 4, 34, -3, 3, WOOD)
        g.fbox(x0 + 2, x0 + 4, 6, 32, -4, -3, WOODD)                 # racine torse en façade
        g.fbox(x0 + (0 if s > 0 else 5), x0 + (2 if s > 0 else 7), 34, 38, -3, 3, WOOD)
        g.fbox(x0 - 1, x0 + 8, 10, 12, -4, 4, MOSS)                  # anneau de mousse
    g.fbox(-38, 38, 38, 42, -3, 3, WOOD)                              # linteau
    g.fbox(-31, 31, 36, 38, -3, 3, WOOD)
    g.fbox(-36, 36, 42, 43, -3, 3, MOSS)
    for (x, n) in ((-18, 3), (0, 4), (18, 3)):                         # lanternes suspendues
        g.fbox(x, x + 1, 36 - n, 36, 0, 1, WOODD)
        g.fbox(x - 1, x + 2, 33 - n, 36 - n, -1, 2, GLOW, k=2)
    for (x, z) in ((-30, -2), (-10, 0), (12, -1), (28, 0)):            # touffes roses sur le dessus
        g.fbox(x - 3, x + 3, 43, 45, z - 2, z + 2, PINK)
        g.fbox(x - 2, x + 2, 45, 46, z - 1, z + 1, PINKL)


def portal_tree(g):
    # Arbre-portail géant : tronc creusé d'une arche lumineuse (face -z, tournée vers la piste), couronne rose.
    g.fbox(-6, 6, 0, 3, -6, 6, WOODD)
    g.fbox(-5, 5, 3, 26, -5, 5, WOOD)
    g.fcut(-3, 3, 0, 9, -6, -1)                                       # arche
    g.fcut(-2, 2, 9, 11, -6, -1)
    g.fbox(-3, 3, 0, 9, -1, 0, GLOW2, k=3); g.fbox(-2, 2, 9, 11, -1, 0, GLOW2, k=3)
    g.fbox(-4, -3, 0, 10, -6, -5, WOODL); g.fbox(3, 4, 0, 10, -6, -5, WOODL)
    for (x, z) in ((-9, 2), (8, -1), (1, 8)):                          # racines
        g.fbox(min(0, x), max(0, x) + 1, 0, 2, z, z + 2, WOODD)
    g.fbox(4, 10, 18, 20, -1, 1, WOODD)
    canopy(g, 24, 14, 5, PINK, PINKD, PINKL)
    canopy(g, 29, 9, 4, PINK, PINKD, PINKL, cross=False)
    g.fbox(-3, 3, 33, 36, -3, 3, PINKL)
    for (x, y, z) in ((-13, 22, -6), (12, 25, -9), (-9, 31, 7), (10, 30, 6), (0, 23, -13)):
        g.fbox(x, x + 1, y, y + 1, z, z + 1, GLOW, k=2)


def ruins(g):
    # Ruines moussues : deux colonnes et un linteau brisé, colonne couchée, marches, pierre à rune lumineuse.
    g.fbox(-12, 12, 0, 1, -6, 6, STONED)
    g.fbox(-10, 10, 1, 2, -5, 5, STONE)
    for (x, h) in ((-8, 16), (6, 11)):
        g.fbox(x - 1, x + 3, 2, 3, -2, 2, STONED)
        g.fbox(x, x + 2, 3, h, -1, 1, STONE)
        g.fbox(x - 1, x + 3, h, h + 1, -2, 2, STONED)
    g.fbox(-10, 1, 17, 19, -2, 2, STONE); g.fbox(-10, -2, 19, 20, -1, 1, MOSS)
    g.fbox(-3, 9, 2, 4, 7, 9, STONE); g.fbox(9, 11, 2, 4, 7, 9, STONED)   # colonne couchée
    g.fbox(-7, -4, 3, 6, -2, -1, MOSS); g.fbox(6, 8, 11, 12, -2, 2, MOSS)
    g.fbox(10, 13, 2, 5, -4, -1, ROCKD); g.fbox(11, 12, 5, 6, -3, -2, GLOW2, k=3)   # pierre à rune


# --- obstacles (échelle 0,5 : 2 briques par stud) ------------------------------------------------------------------
def half_w(span):
    return span * 10 - 1                # demi-largeur en briques (0,5 stud) : largeur span × 10 - 1 studs, comme avant


def log(span):
    def build(g):
        w = half_w(span)
        g.fbox(-w, w, 1, 5, -3, 3, WOOD); g.fbox(-w, w, 0, 6, -2, 2, WOOD)   # section octogonale, 3 studs
        g.fbox(-w, w, 4, 5, -3, -2, WOODL)                                     # reflet
        for s in (-1, 1):                                                       # bouts sciés
            x0 = w - 1 if s > 0 else -w
            g.fbox(x0, x0 + 1, 1, 5, -2, 2, CREAM)
            g.fbox(x0, x0 + 1, 2, 4, -1, 1, WOODL)
    return build


def roots(span):
    def build(g):
        w = half_w(span)
        g.fbox(-w, w, 0, 1, -4, 4, WOODD)
        n = span
        step = 2 * w // n
        for i in range(n):
            x = -w + i * step
            c = WOOD if i % 2 == 0 else WOODD
            g.fbox(x + 1, x + 3, 1, 4, -3 + (i % 2), -1 + (i % 2), c)          # pied avant
            g.fbox(x + step - 3, x + step - 1, 1, 4, 1 - (i % 2), 3 - (i % 2), c)  # pied arrière
            g.fbox(x + 1, x + step - 1, 4, 5, -3 + (i % 2), 3 - (i % 2), c)     # dessus à 2,5 studs
    return build


def branch(span):
    def build(g):
        w = half_w(span)
        g.fbox(-w, w, 8, 12, -2, 2, WOOD)                                    # bas à 4 studs, 2 studs d'épaisseur
        g.fbox(-w, w, 8, 9, -2, 2, WOODD)
        for s in (-1, 1):
            x0 = w - 2 if s > 0 else -w
            g.fbox(x0, x0 + 2, 0, 8, -1, 1, WOODD)                           # poteaux
        n = span * 3
        for i in range(n):
            x = -w + 1 + i * (2 * w - 4) // n
            g.fbox(x, x + 3, 12, 14, -2, 2, G if i % 2 else GL)
    return build


def boulder(variant):
    def build(g):
        if variant == 0:
            g.fbox(-9, 9, 0, 6, -5, 5, ROCKD)
            g.fbox(-8, 8, 6, 11, -4, 5, ROCK)
            g.fbox(-6, 6, 11, 15, -3, 4, ROCKL)
            g.fbox(-3, 3, 15, 16, -1, 3, ROCKL)
            g.fbox(-5, 4, 15, 16, -3, -1, MOSS); g.fbox(4, 8, 11, 12, -2, 3, MOSS)
            g.fbox(-2, -1, 2, 10, -5, -4, ROCKD)                             # fissure
        else:
            g.fbox(-9, 2, 0, 8, -5, 5, ROCKD); g.fbox(-8, 1, 8, 16, -4, 4, ROCK)
            g.fbox(1, 9, 0, 11, -4, 5, ROCK); g.fbox(2, 8, 11, 13, -3, 4, ROCKL)
            g.fbox(-7, 0, 16, 17, -3, 3, MOSS); g.fbox(3, 7, 13, 14, -2, 2, MOSS)
    return build


def thorn_bush(variant):
    def build(g):
        g.fbox(-9, 9, 0, 8, -4, 4, FD); g.fbox(-8, 8, 0, 9, -5, 5, F)
        g.fbox(-6, 6, 9, 12, -3, 4, FL)
        thorns = ((-7, 3), (-3, 6), (2, 2), (6, 5), (-5, 9), (4, 9), (0, 10)) if variant == 0 else \
                 ((-6, 2), (-2, 5), (3, 3), (7, 7), (-7, 7), (2, 9), (-2, 10))
        for (x, y) in thorns:                                                  # épines rouges côté coureur
            g.fbox(x, x + 1, y, y + 1, -6, -5, THORN)
        for (x, y, z) in ((-3, 11, 2),):                                       # épine sur le dessus
            g.fbox(x, x + 1, y, y + 1, z, z + 1, THORN)
        g.fbox(-1, 1, 12, 13, 0, 2, PURP)                                      # baie
    return build


DECOR_GLOW = {2: hx('fff078'), 3: hx('78fff0')}

# nom -> (fonction, taille de grille en unités de 3 briques (x, y, z), couleurs de lueur)
PROPS = {
    'TreeRoundA': (tree_round(G, GD, GL), (5, 6, 5), None),
    'TreeRoundB': (tree_round(F, FD, FL), (5, 6, 5), None),
    'TreeTall': (tree_tall, (5, 6, 5), None),
    'TreeMagicPink': (tree_magic(PINK, PINKD, PINKL), (6, 7, 6), DECOR_GLOW),
    'TreeMagicPurple': (tree_magic(PURP, PURPD, PURPL), (6, 7, 6), DECOR_GLOW),
    'TreeFarA': (tree_far(G, GL), (4, 6, 4), None),
    'TreeFarB': (tree_far(F, FL), (4, 6, 4), None),
    'Mushrooms': (mushrooms, (5, 3, 4), None),
    'Bush': (bush, (3, 2, 3), None),
    'Rock': (rock, (5, 2, 3), DECOR_GLOW),
    'Flowers': (flowers, (3, 2, 3), None),
    'Crystal': (crystal, (2, 2, 2), DECOR_GLOW),
    'Stump': (stump, (5, 2, 5), DECOR_GLOW),
    'RootArch': (root_arch, (28, 16, 3), DECOR_GLOW),
    'PortalTree': (portal_tree, (10, 13, 10), DECOR_GLOW),
    'Ruins': (ruins, (9, 7, 7), DECOR_GLOW),
    'Boulder1': (boulder(0), (6, 6, 4), None),
    'Boulder2': (boulder(1), (6, 6, 4), None),
    'Thorn1': (thorn_bush(0), (6, 5, 5), None),
    'Thorn2': (thorn_bush(1), (6, 5, 5), None),
}
for _s in range(1, 6):
    _wu = (2 * half_w(_s)) // 3 + 2
    PROPS['Log%d' % _s] = (log(_s), (_wu, 3, 3), None)
    PROPS['Roots%d' % _s] = (roots(_s), (_wu, 2, 3), None)
    PROPS['Branch%d' % _s] = (branch(_s), (_wu, 5, 2), None)

if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    name = next((a for a in argv if a in PROPS), 'PortalTree')
    fn, size, glow = PROPS[name]
    g = Grid(*size, R=3)
    fn(g)
    g.export(name, HERE, glow=glow)
