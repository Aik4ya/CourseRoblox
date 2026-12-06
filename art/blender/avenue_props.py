# GREEDRUSH - props voxel à studs de l'allée des courses et de la ligne de départ (IMP-023).
# Même pipeline que spawn_props.py : converti en blocs Roblox par voxel_to_luau.py (pas de mesh importé).
#   blender -b --factory-startup --python avenue_props.py -- render <Prop>     (rendu facultatif)
# Coordonnées en briques : x/z centrés, y depuis le sol, avant = -z. ACCENT (magenta) = couleur choisie en jeu.
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get('LIHFOLK_VOXEL_SCRIPTS', os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts')))
from bld import Grid, hx

STONE, STONEM, STONED = hx('f2e6c8'), hx('dccba4'), hx('b8a37c')
GOLD, GOLDD, GOLDL = hx('f5bf2e'), hx('c98f17'), hx('ffd966')
WOOD, WOODD = hx('b87a42'), hx('7a4a28')
WHITE, BLACK = hx('f4f4f0'), hx('26262b')
RED = hx('e8423a')
CREAM = hx('f5ebd2')
ACCENT = hx('ff00ff')


def avenue_banner(g):
    # Étendard le long de l'allée : mât, potence, tissu à la couleur d'un terrain avec étoile et queue d'aronde.
    g.fbox(-2, 2, 0, 1, -2, 2, STONEM); g.fbox(-1, 1, 1, 2, -1, 1, STONED)
    g.fbox(-1, 1, 2, 19, -1, 1, WOODD)                 # mât
    g.fbox(-1, 1, 19, 20, -1, 1, GOLD); g.fbox(-1, 1, 20, 21, -1, 1, GOLDL)
    g.fbox(-1, 1, 17, 18, -5, 5, GOLDD)                # potence (le tissu pend des deux côtés de l'axe z)
    g.fbox(-1, 0, 7, 17, -4, 4, ACCENT)                # tissu, face côté -x (vers l'allée)
    g.fbox(-1, 0, 16, 17, -4, 4, GOLD)                 # galon haut
    g.fbox(-1, 0, 7, 8, -4, 4, GOLD)                   # galon bas
    g.fcut(-1, 0, 7, 9, -1, 1)                         # queue d'aronde
    for (y, z0, z1) in ((13, -1, 1), (12, -2, 2), (11, -1, 1), (10, -2, -1), (10, 1, 2)):
        g.fbox(-2, -1, y, y + 1, z0, z1, GOLDL)        # étoile en relief


def start_arch(g):
    # Grande arche de départ : passage libre |x| < 26 (5 voies jusqu'à ±25), piliers contre les collines (x = ±30).
    for sx in (-1, 1):
        x0 = 26 if sx > 0 else -32
        g.fbox(x0 - 1, x0 + 7, 0, 3, -3, 3, STONED)                    # socle
        for y in range(3, 20):                                          # fût en assises alternées
            g.fbox(x0, x0 + 6, y, y + 1, -2, 2, STONE if y % 2 else STONEM)
        for i in range(3):                                              # bande à damier (2 rangées)
            for j in range(2):
                c = BLACK if (i + j) % 2 == 0 else WHITE
                g.fbox(x0 + 2 * i, x0 + 2 * i + 2, 14 + 2 * j, 16 + 2 * j, -3, -2, c)
                g.fbox(x0 + 2 * i, x0 + 2 * i + 2, 14 + 2 * j, 16 + 2 * j, 2, 3, c)
        g.fbox(x0 - 1, x0 + 7, 20, 21, -3, 3, GOLDD)                    # chapiteau
        g.fbox(x0 - 1, x0 + 7, 21, 22, -3, 3, GOLD)
        # drapeau à damier sur le chapiteau, flottant vers le centre (vers l'extérieur, il sortirait de la grille)
        px = x0 + 3
        g.fbox(px - 1, px, 22, 34, -1, 0, WHITE)                        # mât en [px-1, px)
        for i in range(3):
            for j in range(2):
                cx0 = px - 3 - 2 * i if sx > 0 else px + 2 * i
                g.fbox(cx0, cx0 + 2, 29 + 2 * j, 31 + 2 * j, -1, 0, BLACK if (i + j) % 2 == 0 else WHITE)
    g.fbox(-33, 33, 22, 25, -2, 2, GOLDD)              # linteau
    g.fbox(-33, 33, 23, 25, -2, 2, GOLD)
    g.fbox(-30, 30, 25, 26, -1, 1, GOLDL)
    for x in range(-24, 25, 8):                        # rivets du linteau, côté île (+z) et côté parcours (-z)
        g.fbox(x - 1, x + 1, 23, 24, 2, 3, RED); g.fbox(x - 1, x + 1, 23, 24, -3, -2, RED)
    for x in (-20, -10, 0, 10, 20):                    # lanternes au-dessus des 5 voies, derrière la bannière
        g.fbox(x, x + 1, 20, 22, -3, -2, BLACK)
        g.fbox(x - 1, x + 2, 19, 20, -3, -1, GOLD)            # z <= -1 : la bannière DÉPART (pièce Roblox) est en z ±0,3
        g.fbox(x - 1, x + 2, 17, 19, -3, -1, '000000', k=2)
        g.fbox(x - 1, x + 2, 16, 17, -3, -1, GOLD)


def mushroom_lamp(g):
    # Champignon lanterne : pied crème, chapeau en dôme à pois (ACCENT), lueur chaude sous le chapeau.
    g.fbox(-2, 2, 0, 5, -2, 2, CREAM)
    g.fbox(-3, 3, 0, 1, -3, 3, STONEM)
    g.fbox(-3, 3, 5, 6, -3, 3, '000000', k=2)
    g.fshape(lambda X, Y, Z: ((X / 5.6) ** 2 + ((Y - 6) / 3.6) ** 2 + (Z / 5.6) ** 2 < 1) & (Y >= 6), ACCENT)
    for (x, y, z) in ((-3, 7, -4), (2, 8, -4), (-4, 7, 2), (3, 7, 3), (0, 9, 0), (-1, 8, 4), (4, 7, -1)):
        g.fbox(x, x + 1, y, y + 1, z, z + 1, WHITE)


PROPS = {
    'AvenueBanner': (avenue_banner, (2, 7, 4), None),
    'StartArch': (start_arch, (22, 12, 2), {2: hx('ffcf6a')}),
    'MushroomLamp': (mushroom_lamp, (4, 4, 4), {2: hx('ffdf8a')}),
}

if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    name = next((a for a in argv if a in PROPS), 'StartArch')
    fn, size, glow = PROPS[name]
    g = Grid(*size, R=3)
    fn(g)
    g.export(name, HERE, glow=glow)
