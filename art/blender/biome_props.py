# GREEDRUSH - îles lointaines du hub qui annoncent les biomes de la course (IMP-027).
# Même pipeline que spawn_props.py : converti en blocs Roblox par voxel_to_luau.py (pas de mesh importé).
#   blender -b --factory-startup --python biome_props.py -- render <Prop>     (rendu facultatif)
# Décor de fond, construit à grande échelle (1 brique = plusieurs studs) : peu de blocs pour une grande silhouette.
# Coordonnées en briques : x/z centrés, y depuis le pied de l'île (sous l'eau), avant = -z (tourné vers le hub).
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get('LIHFOLK_VOXEL_SCRIPTS', os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts')))
from bld import Grid, hx

DIRT, DIRTD = hx('96693f'), hx('7a5230')
GRASS, GRASSD = hx('64c82d'), hx('4ea524')
WOOD = hx('7d5532')
SAND, SANDL, SANDD = hx('f0d28c'), hx('f8e3aa'), hx('d9b56a')
STONE, STONED = hx('e3c48a'), hx('c4a26a')
ROCK, ROCKD, ROCKL = hx('5a4b46'), hx('3f3431'), hx('7a6a62')
LAVA = '000000'                                        # lueur (k=2), couleur dans PROPS
HIGH, HIGHD, HIGHL = hx('a98a6a'), hx('86684c'), hx('c4a885')
SNOW, ICE, ICED = hx('f6fbff'), hx('bfe3f5'), hx('8fb9d6')
PINK, PINKL = hx('ff8cc8'), hx('ffb3dc')
GOLD, CACTUS, WATER = hx('f5bf2e'), hx('3f9b3a'), hx('46aaeb')
DARK = hx('3a2a1c')


def radius(X, Z, cx=0, cz=0):
    return np.sqrt((X - cx) ** 2 + (Z - cz) ** 2)


def base(g, top, side, cap, r=16):
    # Pied de l'île : terre sous l'eau, couche de surface.
    g.fshape(lambda X, Y, Z: (radius(X, Z) < r) & (Y < top), side)
    g.fshape(lambda X, Y, Z: (radius(X, Z) < r) & (Y >= top) & (Y < top + 1), cap)


def forest_isle(g):
    # Forêt enchantée : arbre géant au feuillage rose, petits arbres verts, champignons lumineux.
    base(g, 3, DIRT, GRASS)
    g.fshape(lambda X, Y, Z: (radius(X, Z) < 2.6) & (Y >= 4) & (Y < 22), WOOD)
    for (x, z) in ((-3, 0), (2, 0), (0, -3), (0, 2)):
        g.fbox(x, x + 1, 4, 6, z, z + 1, WOOD)         # racines
    g.fshape(lambda X, Y, Z: (X / 11) ** 2 + ((Y - 25) / 6.5) ** 2 + (Z / 11) ** 2 < 1, PINK)
    g.fshape(lambda X, Y, Z: ((X + 1) / 7) ** 2 + ((Y - 30.5) / 4.5) ** 2 + ((Z - 1) / 7) ** 2 < 1, PINKL)
    for (x, y, z) in ((-8, 23, -7), (6, 26, -8), (-10, 26, 2), (9, 22, 4), (2, 31, -5)):
        g.fbox(x, x + 1, y, y + 1, z, z + 1, LAVA, k=2)          # lucioles
    for (x, z) in ((-11, -6), (10, -7), (-7, 10), (11, 6)):
        g.fbox(x, x + 1, 4, 8, z, z + 1, WOOD)
        g.fbox(x - 1, x + 2, 8, 11, z - 1, z + 2, GRASSD)
    for (x, z) in ((-5, -10), (5, -11), (-13, 2), (13, -1)):
        g.fbox(x, x + 1, 4, 5, z, z + 1, SANDL)
        g.fbox(x - 1, x + 2, 5, 6, z - 1, z + 2, '000000', k=3)  # chapeau lumineux


def desert_isle(g):
    # Désert : dunes, temple en gradins à coiffe d'or, cactus, petite oasis.
    base(g, 3, SANDD, SAND)
    g.fshape(lambda X, Y, Z: (((X - 7) / 8) ** 2 + ((Y - 4) / 3) ** 2 + ((Z + 6) / 6) ** 2 < 1) & (Y >= 4), SANDL)
    g.fshape(lambda X, Y, Z: (((X + 9) / 6) ** 2 + ((Y - 4) / 2.5) ** 2 + ((Z + 8) / 5) ** 2 < 1) & (Y >= 4), SANDL)
    for i, h in enumerate((7, 5, 3)):
        g.fbox(-h, h, 4 + 4 * i, 8 + 4 * i, -h + 3, h + 3, STONE if i % 2 == 0 else STONED)
    g.fbox(-1, 1, 16, 18, 2, 4, GOLD)
    g.fbox(-1, 1, 4, 7, -5, -4, DARK)                  # porte, face au hub
    g.fbox(11, 12, 4, 10, 6, 7, CACTUS)
    g.fbox(9, 11, 7, 8, 6, 7, CACTUS); g.fbox(9, 10, 8, 10, 6, 7, CACTUS)
    g.fbox(12, 14, 6, 7, 6, 7, CACTUS); g.fbox(13, 14, 7, 9, 6, 7, CACTUS)
    g.fshape(lambda X, Y, Z: (radius(X, Z, -8, 8) < 3) & (Y >= 3) & (Y < 4), WATER)
    g.fbox(-12, -11, 4, 11, 8, 9, WOOD)                # palmier
    g.fbox(-14, -9, 11, 12, 8, 9, GRASS); g.fbox(-12, -11, 11, 12, 6, 11, GRASS)


def volcano_isle(g):
    # Volcan : cône de roche en bandes, cratère de lave, coulées lumineuses face au hub.
    base(g, 3, ROCKD, ROCK, r=17)
    cone = lambda X, Y, Z: (radius(X, Z) < 16 - (Y - 3) * 0.38) & (Y >= 3) & (Y < 30)
    g.fshape(cone, lambda X, Y, Z: np.where(((Y // 4) % 2 == 0)[:, None], ROCK, ROCKL))
    g.fshape(lambda X, Y, Z: (radius(X, Z) < 5.8) & (radius(X, Z) >= 4.4) & (Y >= 30) & (Y < 32), ROCKD)
    g.fshape(lambda X, Y, Z: (radius(X, Z) < 4.4) & (Y >= 29) & (Y < 30), LAVA, k=2)
    for y in range(4, 29, 2):                          # coulée de lave sur le flanc avant
        r = int(16 - (y - 3) * 0.38)
        g.fbox(-1, 1, y, y + 2, -r - 1, -r + 1, LAVA, k=2)
        if y < 16:
            g.fbox(4, 5, y, y + 2, -r, -r + 2, LAVA, k=2)


def highlands_isle(g):
    # Hautes Terres rocheuses : plateaux en colonnes rayées, sommets herbeux, cascade.
    base(g, 3, DIRT, GRASS)
    for (x, z, w, h) in ((-6, -2, 8, 22), (5, 4, 8, 16), (8, -8, 6, 12), (-9, 8, 6, 10), (1, 10, 4, 8)):
        x0, z0 = x - w // 2, z - w // 2
        for y in range(4, 4 + h):
            g.fbox(x0, x0 + w, y, y + 1, z0, z0 + w, HIGH if (y // 3) % 2 else HIGHD)
        g.fbox(x0, x0 + w, 4 + h, 5 + h, z0, z0 + w, GRASS)
        g.fbox(x0 + 1, x0 + w - 1, 5 + h, 6 + h, z0 + 1, z0 + w - 1, GRASSD)
    g.fbox(-7, -5, 4, 25, -7, -6, WATER)                 # cascade sur la face avant du grand plateau
    g.fshape(lambda X, Y, Z: (radius(X, Z, -6, -9) < 2.5) & (Y >= 3) & (Y < 4), WATER)


def ice_isle(g):
    # Montagnes glacées : trois pics en losange, neige au sommet, cristaux de glace lumineux.
    base(g, 3, ICED, ICE)
    def peak(cx, cz, top, s):
        return lambda X, Y, Z: (np.abs(X - cx) + np.abs(Z - cz) < s * (top - Y)) & (Y >= 4)
    def snowy(top):
        return lambda X, Y, Z: np.where((Y > top - 12)[:, None], SNOW, np.where((Y > top - 18)[:, None], ICE, ICED))
    for (cx, cz, top, s) in ((-2, 1, 39, 0.42), (8, 6, 27, 0.5), (-9, -6, 23, 0.5)):
        g.fshape(peak(cx, cz, top, s), snowy(top))
    for (x, z, h) in ((-12, -10, 6), (11, -9, 8), (13, 3, 5), (-14, 4, 7), (4, -13, 5)):
        g.fbox(x, x + 2, 4, 4 + h, z, z + 2, '000000', k=2)


ROSE_GLOW = hx('fff2a8')
# nom -> (fonction, taille de grille en unités de 3 briques (x, y, z), couleurs de lueur)
PROPS = {
    'ForestIsle': (forest_isle, (12, 12, 12), {2: ROSE_GLOW, 3: hx('7cf2e6')}),
    'DesertIsle': (desert_isle, (12, 7, 12), None),
    'VolcanoIsle': (volcano_isle, (12, 11, 12), {2: hx('ff7a1a')}),
    'HighlandsIsle': (highlands_isle, (12, 10, 12), None),
    'IceIsle': (ice_isle, (12, 14, 12), {2: hx('a8f0ff')}),
}

if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    name = next((a for a in argv if a in PROPS), 'VolcanoIsle')
    fn, size, glow = PROPS[name]
    g = Grid(*size, R=3)
    fn(g)
    g.export(name, HERE, glow=glow)
