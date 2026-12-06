# GREEDRUSH - props voxel à studs de la nature du hub : arbres, buisson, rocher, fleurs (IMP-026).
# Même pipeline que spawn_props.py : converti en blocs Roblox par voxel_to_luau.py (pas de mesh importé).
#   blender -b --factory-startup --python nature_props.py -- render <Prop>     (rendu facultatif)
# Coordonnées en briques : x/z centrés, y depuis le sol, avant = -z. ACCENT (magenta) = couleur choisie en jeu
# (feuillage, buisson ou fleurs, depuis MapConfig.Vegetation).
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get('LIHFOLK_VOXEL_SCRIPTS', os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts')))
from bld import Grid, hx

WOOD, WOODD, WOODL = hx('7d5532'), hx('5e3d22'), hx('9a6b40')
ROCK, ROCKD, ROCKL = hx('969aa6'), hx('767a86'), hx('b9bcc6')
MOSS = hx('5cae3c')
STEM = hx('3c962a')
YELLOW, WHITE, RED = hx('ffe65a'), hx('f4f4f0'), hx('e8423a')
ACCENT = hx('ff00ff')


def trunk(g, top):
    g.fbox(-2, 2, 0, 1, -1, 1, WOODD); g.fbox(-1, 1, 0, 1, -2, 2, WOODD)   # racines en croix
    for y in range(1, top):
        g.fbox(-1, 1, y, y + 1, -1, 1, WOOD if y % 3 else WOODL)


def round_tree(g):
    # Arbre rond : tronc à nœuds, grosse boule de feuillage en gradins, petite boule décalée au sommet.
    trunk(g, 9)
    g.fbox(1, 3, 6, 7, -1, 0, WOOD)                    # petite branche
    g.fshape(lambda X, Y, Z: (X / 5.6) ** 2 + ((Y - 11.5) / 4) ** 2 + (Z / 5.6) ** 2 < 1, ACCENT)
    g.fshape(lambda X, Y, Z: ((X - 1.5) / 3) ** 2 + ((Y - 15.5) / 2.2) ** 2 + ((Z + 1) / 3) ** 2 < 1, ACCENT)
    for (x, y, z) in ((-4, 10, -5), (3, 12, -5), (-5, 12, 2), (4, 10, 3)):  # fruits
        g.fbox(x, x + 1, y, y + 1, z, z + 1, RED)


def tier_tree(g):
    # Arbre en étages (sapin cubique) : trois plateaux carrés qui rétrécissent, pointe.
    trunk(g, 6)
    for (y0, h) in ((5, 6), (9, 4), (12, 3)):
        g.fbox(-h, h, y0, y0 + 2, -h, h, ACCENT)
        g.fbox(-h + 1, h - 1, y0 + 2, y0 + 3, -h + 1, h - 1, ACCENT)
    g.fbox(-1, 1, 15, 17, -1, 1, ACCENT)


def bush(g):
    # Buisson en trois boules, quelques baies.
    for (cx, cz, r, h) in ((0, 0, 3.2, 3.6), (3, 1.5, 2.2, 2.6), (-2.5, -2, 2.2, 2.4)):
        g.fshape(lambda X, Y, Z, cx=cx, cz=cz, r=r, h=h: ((X - cx) / r) ** 2 + (Y / h) ** 2 + ((Z - cz) / r) ** 2 < 1, ACCENT)
    for (x, y, z) in ((-1, 2, -3), (2, 1, -1), (-3, 1, -3), (1, 3, 1)):
        g.fbox(x, x + 1, y, y + 1, z, z + 1, RED)


def rock(g):
    # Rocher en blocs empilés, dessus plus clair, touffe de mousse.
    g.fbox(-4, 3, 0, 2, -3, 3, ROCKD)
    g.fbox(-3, 3, 2, 3, -3, 2, ROCK)
    g.fbox(-3, 1, 3, 4, -2, 2, ROCK)
    g.fbox(-2, 1, 4, 5, -1, 1, ROCKL)
    g.fbox(3, 5, 0, 2, 1, 3, ROCK)                     # petit caillou à côté
    g.fbox(3, 5, 2, 3, 1, 3, ROCKL)
    g.fbox(-3, -1, 3, 4, 1, 2, MOSS); g.fbox(0, 2, 2, 3, -3, -2, MOSS)


def flowers(g):
    # Massif de quatre fleurs : tige, pétales en croix (ACCENT), cœur jaune.
    for (x, z, h) in ((-2, -2, 2), (1, -1, 3), (-2, 1, 2), (1, 1, 1)):   # dans la grille (±3)
        g.fbox(x, x + 1, 0, h, z, z + 1, STEM)
        g.fbox(x - 1, x + 2, h, h + 1, z, z + 1, ACCENT)
        g.fbox(x, x + 1, h, h + 1, z - 1, z + 2, ACCENT)
        g.fbox(x, x + 1, h + 1, h + 2, z, z + 1, YELLOW)
    g.fbox(-1, 0, 0, 1, 0, 1, STEM); g.fbox(0, 1, 0, 1, -3, -2, STEM)   # brins d'herbe


# nom -> (fonction, taille de grille en unités de 3 briques (x, y, z), couleurs de lueur)
PROPS = {
    'RoundTree': (round_tree, (4, 6, 4), None),
    'TierTree': (tier_tree, (4, 6, 4), None),
    'Bush': (bush, (4, 2, 4), None),
    'Rock': (rock, (4, 2, 4), None),
    'Flowers': (flowers, (2, 2, 2), None),
}

if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    name = next((a for a in argv if a in PROPS), 'RoundTree')
    fn, size, glow = PROPS[name]
    g = Grid(*size, R=3)
    fn(g)
    g.export(name, HERE, glow=glow)
