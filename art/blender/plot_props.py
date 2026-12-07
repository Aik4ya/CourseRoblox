# GREEDRUSH - props voxel à studs des terrains personnels (clôture, arche).
# Même pipeline que spawn_props.py : converti en blocs Roblox par voxel_to_luau.py (pas de mesh importé).
#   blender -b --factory-startup --python plot_props.py -- render <Prop>     (rendu facultatif)
# Coordonnées en briques : x/z centrés, y depuis le sol, avant = -z (côté chemin / centre de l'île).
# ACCENT (magenta) est remplacé en jeu par la couleur du terrain (VoxelModel, option Accent).
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get('LIHFOLK_VOXEL_SCRIPTS', os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts')))
from bld import Grid, hx

STONE, STONEM, STONED = hx('f2e6c8'), hx('dccba4'), hx('b8a37c')
GOLD, GOLDD, GOLDL = hx('f5bf2e'), hx('c98f17'), hx('ffd966')
WOOD, WOODD, WOODL = hx('b87a42'), hx('7a4a28'), hx('d29a5c')
WARM = hx('ffcf6a')
ACCENT = hx('ff00ff')


def fence_post(g):
    g.fbox(-2, 2, 0, 1, -2, 2, STONEM)                 # pied en pierre
    g.fbox(-1, 1, 1, 5, -1, 1, WOOD)                   # poteau
    g.fbox(-2, 2, 5, 6, -2, 2, ACCENT)                 # chapeau à la couleur du terrain
    g.fbox(-1, 1, 6, 7, -1, 1, GOLD)                   # bouton


def corner_post(g):
    g.fbox(-3, 3, 0, 2, -3, 3, STONED)
    g.fbox(-2, 2, 2, 7, -2, 2, STONE)
    g.fbox(-2, 2, 4, 5, -2, 2, STONEM)                 # assise plus sombre
    g.fbox(-3, 3, 7, 8, -3, 3, ACCENT)
    g.fbox(-2, 2, 8, 9, -2, 2, GOLD)
    g.fbox(-1, 1, 9, 10, -1, 1, GOLDL)


def plot_gate(g):
    for sx in (-1, 1):
        x0 = 7 if sx > 0 else -11                      # pilier de 4 briques, passage libre |x| < 7
        g.fbox(x0 - 1, x0 + 5, 0, 2, -3, 3, STONED)    # socle
        for y in range(2, 13):                         # fût en assises alternées
            g.fbox(x0, x0 + 4, y, y + 1, -2, 2, STONE if y % 2 == 0 else STONEM)
        g.fbox(x0, x0 + 4, 5, 11, -2, -1, ACCENT)      # bande verticale à la couleur du terrain (face avant)
        g.fbox(x0 - 1, x0 + 5, 13, 14, -3, 3, GOLD)    # bague
        for (a, b) in ((0, 0), (3, 0), (0, 3), (3, 3)):   # lanterne : 4 montants autour d'une vitre
            g.fbox(x0 + a, x0 + a + 1, 14, 17, -2 + b, -1 + b, WOODD)
        g.fbox(x0 + 1, x0 + 3, 14, 17, -1, 1, '000000', k=2)
        g.fbox(x0, x0 + 4, 17, 18, -2, 2, GOLD)
        g.fbox(x0 + 1, x0 + 3, 18, 19, -1, 1, GOLDL)
    g.fbox(-7, 7, 12, 14, -1, 1, WOOD)                 # poutre entre les piliers
    g.fbox(-7, 7, 12, 13, -1, 1, WOODD)
    for x in (-5, -1, 3):                              # fanions sous la poutre, côté chemin
        g.fbox(x, x + 2, 11, 12, -2, -1, ACCENT)


# nom -> (fonction, taille de grille en unités de 3 briques (x, y, z), couleurs de lueur)
PROPS = {
    'FencePost': (fence_post, (2, 3, 2), None),
    'CornerPost': (corner_post, (2, 4, 2), None),
    'PlotGate': (plot_gate, (8, 7, 2), {2: WARM}),
}

if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    name = next((a for a in argv if a in PROPS), 'PlotGate')
    fn, size, glow = PROPS[name]
    g = Grid(*size, R=3)
    fn(g)
    g.export(name, HERE, glow=glow)
