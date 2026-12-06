# GREEDRUSH - ciel vivant du hub (IMP-032) : gros nuages cubiques, îles flottantes, créatures volantes.
# Même pipeline que biome_props.py : converti en blocs Roblox par voxel_to_luau.py (pas de mesh importé).
#   blender -b --factory-startup --python sky_props.py -- render <Prop>     (rendu facultatif)
# Coordonnées en briques : x/z centrés, y depuis le bas du modèle, avant = -z (sens du vol pour les créatures).
# L'échelle (studs par brique) de chaque prop est dans MapConfig.SkyDecor.
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get('LIHFOLK_VOXEL_SCRIPTS', os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts')))
from bld import Grid, hx

GLOW = '000000'
CLOUD, CLOUDS, CLOUDU = hx('fbfdff'), hx('e9f1fb'), hx('cfdff2')
GRASS, GRASSD, GRASSL = hx('64c82d'), hx('4ea524'), hx('8ee04a')
DIRT, DIRTD, ROCK, ROCKD = hx('96693f'), hx('7a5233'), hx('8a8a96'), hx('6c6c7a')
WOOD, PINK, PINKL = hx('7d5532'), hx('ff8cc8'), hx('ffb3dc')
WATER, WATERL = hx('46aaeb'), hx('9bd8ff')
EYE, WHITE = hx('1e1e28'), hx('ffffff')


# --- nuages : couches empilées, dessus blanc, ventre bleuté -------------------------------------------------------
def cloud_layers(g, layers):
    """layers : (x0, x1, z0, z1, y0, y1) en briques ; le ventre (y0 == 0) est teinté, les flancs restent clairs."""
    for (x0, x1, z0, z1, y0, y1) in layers:
        g.fbox(x0, x1, y0, y1, z0, z1, CLOUDS)
        g.fbox(x0 + 1, x1 - 1, y1 - 1, y1, z0 + 1, z1 - 1, CLOUD)       # dessus éclairé
        if y0 == 0:
            g.fbox(x0 + 1, x1 - 1, 0, 1, z0 + 1, z1 - 1, CLOUDU)         # ventre à l'ombre


def cloud_a(g):
    cloud_layers(g, [(-21, 21, -7, 7, 0, 4), (-15, 9, -9, 9, 3, 8), (-6, 15, -6, 8, 6, 11),
                     (-12, -2, -5, 5, 8, 12), (3, 11, -4, 4, 10, 14)])


def cloud_b(g):
    cloud_layers(g, [(-15, 15, -6, 6, 0, 4), (-9, 12, -7, 7, 3, 9), (-5, 6, -5, 5, 8, 12)])


def cloud_c(g):
    cloud_layers(g, [(-24, 24, -6, 6, 0, 3), (-18, 4, -7, 7, 2, 6), (6, 18, -5, 5, 2, 7),
                     (-12, -1, -4, 4, 5, 9), (9, 15, -3, 3, 6, 9)])


# --- îles flottantes : socle en cône renversé (pointe en bas), dessus d'herbe ----------------------------------
def isle_base(g, r, depth, top):
    """Socle : rayon r au sommet (y = top), qui rétrécit par paliers jusqu'à la pointe (y = top - depth)."""
    def shape(X, Y, Z):
        d = np.sqrt(X ** 2 + Z ** 2)
        frac = (Y - (top - depth)) / depth                  # 0 à la pointe, 1 au sommet
        step = np.floor(frac * 6) / 6                       # paliers : silhouette cubique
        lump = 1 + 0.12 * np.sin(np.arctan2(Z, X) * 5)
        return (Y >= top - depth) & (Y < top) & (d < r * (0.18 + 0.82 * step) * lump)

    def paint(X, Y, Z):
        out = np.empty((len(X), 3))
        band = ((top - Y) // 3) % 2 == 0
        out[:] = np.where(band[:, None], DIRT, DIRTD)
        out[Y < top - depth * 0.45] = ROCK
        out[(Y < top - depth * 0.45) & (((top - Y) // 3) % 2 == 1)] = ROCKD
        return out
    g.fshape(shape, paint)

    def grass(X, Y, Z):
        d = np.sqrt(X ** 2 + Z ** 2)
        lump = 1 + 0.12 * np.sin(np.arctan2(Z, X) * 5)
        return (Y >= top) & (Y < top + 2) & (d < r * lump)
    g.fshape(grass, lambda X, Y, Z: np.where((Y >= top + 1)[:, None], GRASSL, GRASS))


def pine(g, x, y, z):
    g.fbox(x, x + 1, y, y + 3, z, z + 1, WOOD)
    g.fbox(x - 3, x + 4, y + 3, y + 5, z - 3, z + 4, GRASSD)
    g.fbox(x - 2, x + 3, y + 5, y + 7, z - 2, z + 3, GRASSD)
    g.fbox(x - 1, x + 2, y + 7, y + 9, z - 1, z + 2, GRASS)
    g.fbox(x, x + 1, y + 9, y + 10, z, z + 1, GRASS)


def isle_tree(g):
    top = 24
    isle_base(g, 16, 22, top)
    # arbre rose de la forêt enchantée, lucioles
    g.fbox(-2, 1, top + 2, top + 12, -1, 2, WOOD)
    g.blob(-0.5, top + 15, 0.5, 9, 4, 9, PINK, seed=3)
    g.blob(-0.5, top + 18, 0.5, 5.5, 2.5, 5.5, PINKL, seed=5)
    for (dx, dy, dz) in ((-8, 13, -5), (7, 15, -6), (-6, 17, 5), (8, 12, 4), (0, 20, -4)):
        g.fbox(dx, dx + 1, top + dy, top + dy + 1, dz, dz + 1, GLOW, k=2)
    pine(g, 9, top + 2, 6)
    # cascade : du bord vers le vide, elle s'affine en gouttes
    g.fbox(10, 13, top + 1, top + 2, -14, -10, WATER)
    g.fbox(10, 13, top - 14, top + 1, -15, -14, WATER)
    g.fbox(11, 12, top - 20, top - 14, -15, -14, WATERL)
    g.fbox(11, 12, top - 23, top - 21, -15, -14, WATERL)


def isle_crystal(g):
    top = 20
    isle_base(g, 12, 18, top)
    for (x, z, h) in ((-2, -1, 9), (1, 1, 6), (-4, 2, 5), (2, -3, 4)):
        g.fbox(x, x + 2, top + 2, top + 2 + h, z, z + 2, GLOW, k=2)
    pine(g, -8, top + 2, -5)
    pine(g, 6, top + 2, 6)
    # lianes qui pendent sous l'île
    for (x, z, n) in ((-9, 4, 7), (8, -5, 9), (3, 9, 6)):
        g.fbox(x, x + 1, top - n, top, z, z + 1, GRASSD)


# --- créatures volantes (originales) -----------------------------------------------------------------------------
def eyes(g, xs, y, z):
    for x in xs:
        g.fbox(x, x + 2, y, y + 2, z, z + 1, WHITE)
        g.fbox(x + (1 if x < 0 else 0), x + (2 if x < 0 else 1), y, y + 1, z - 1, z, EYE)


def sky_manta(g):
    # Raie-nuage : grandes ailes en losange bleu ciel, ventre blanc, queue-traînée et taches lumineuses
    body, belly = hx('7ec8f5'), hx('eaf6ff')
    def wing(X, Y, Z):
        return (np.abs(X) + np.abs(Z + 2) * 1.3 < 15) & (Y >= 1) & (Y < 3)
    g.fshape(wing, lambda X, Y, Z: np.where((Y >= 2)[:, None], body, belly))
    g.fbox(-3, 3, 0, 4, -10, 6, body)                              # corps
    g.fbox(-2, 2, 0, 1, -9, 5, belly)
    g.fbox(-4, -2, 0, 3, -13, -10, body); g.fbox(2, 4, 0, 3, -13, -10, body)   # cornes frontales
    g.fbox(-1, 1, 2, 3, 6, 18, CLOUD)                              # queue en traînée de nuage
    g.fbox(-1, 1, 2, 3, 18, 21, CLOUDS)
    eyes(g, (-3, 1), 3, -10)
    for (x, z) in ((-8, -1), (7, -1), (-5, 3), (4, 3)):
        g.fbox(x, x + 2, 3, 4, z, z + 1, GLOW, k=2)


def leaf_bird(g):
    # Oiseau-feuille : corps rond orange, ailes-feuilles vertes à nervure, bec jaune, plumet-bourgeon
    body, bodyl, beak = hx('ff9a3c'), hx('ffc27a'), hx('ffd23f')
    g.fbox(-3, 3, 0, 6, -4, 4, body)
    g.fbox(-2, 2, 0, 2, -4, 3, bodyl)                              # ventre clair
    g.fbox(-1, 1, 2, 4, -6, -4, beak)
    eyes(g, (-3, 1), 4, -4)
    for side in (-1, 1):                                           # ailes-feuilles déployées
        x0 = 3 if side > 0 else -3
        for i, (w, z0, z1) in enumerate(((4, -3, 4), (4, -2, 3), (3, -1, 2))):
            xa = x0 + side * 4 * i
            g.fbox(min(xa, xa + side * w), max(xa, xa + side * w), 3, 4, z0, z1, GRASS)
        g.fbox(min(x0, x0 + side * 11), max(x0, x0 + side * 11), 4, 5, 0, 1, GRASSD)   # nervure
    g.fbox(-1, 1, 6, 8, -1, 1, GRASSL)                             # plumet-bourgeon
    g.fbox(-2, 2, 3, 4, 4, 8, GRASSD)                              # queue-feuille


# nom -> (fonction, taille de grille en unités de 3 briques (x, y, z), couleurs de lueur)
PROPS = {
    'SkyCloudA': (cloud_a, (15, 5, 7), None),
    'SkyCloudB': (cloud_b, (11, 4, 5), None),
    'SkyCloudC': (cloud_c, (17, 3, 5), None),
    'SkyIsleTree': (isle_tree, (12, 15, 12), {2: hx('fff2a8')}),
    'SkyIsleCrystal': (isle_crystal, (9, 11, 9), {2: hx('a8f0ff')}),
    'SkyManta': (sky_manta, (11, 2, 12), {2: hx('fff6b0')}),
    'SkyLeafBird': (leaf_bird, (10, 3, 6), None),
}

if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    name = next((a for a in argv if a in PROPS), 'SkyIsleTree')
    fn, size, glow = PROPS[name]
    g = Grid(*size, R=3)
    fn(g)
    g.export(name, HERE, glow=glow)
