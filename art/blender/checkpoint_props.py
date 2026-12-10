# GREEDRUSH - arche de checkpoint commune à toutes les zones (IMP-152), en voxel (voxel_kit), 1 stud par brique.
#   py art/blender/checkpoint_props.py   -> src/shared/Run/CheckpointProps.luau
# Coordonnées en briques : x/z centrés, y depuis le sol ; le coureur arrive par +z.
# Deux tours de pierre blanche, un linteau et un médaillon à patte (le sanctuaire) ; drapeaux à damier au sommet.
# Le magenta (ACCENT) prend la couleur de la zone qu'on quitte (CheckpointGate).
# Lanternes : 5 par tour sur la face avant et la face intérieure (s'allument de bas en haut), puis la rangée sous
# le linteau. CheckpointGate les reconnaît à leur place : |x| >= 33 et hauteur pour les tours, |x| < 33 pour le linteau.
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voxel_kit import GLOW, Grid, luau  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'src', 'shared', 'Run', 'CheckpointProps.luau')


def hx(s):
    return int(s, 16)


WHITE, WHITES, BASE = hx('f6f6fa'), hx('dcdde8'), hx('b4b9cc')     # pierre : face, côté ombré, socle
GOLD, GOLDD = hx('f2c84a'), hx('c8963a')
ACCENT = hx('ff00ff')                                              # couleur de la zone
DARK = hx('2a3550')
LAMP = hx('5adcff') + GLOW
RINGS_Y = (8, 14, 20, 26, 32)                                      # bas de chaque lanterne (4 de haut)


def arch(g):
    for s in (-1, 1):
        def b(x0, x1, *r):
            xs = (x0, x1) if s > 0 else (-x1, -x0)
            g.box(*xs, *r)

        # socle à deux marches, puis la tour et son côté ombré (vers l'extérieur)
        b(32, 47, 0, 3, -8, 8, BASE); b(33, 46, 3, 5, -7, 7, WHITES); b(33, 46, 4, 5, 7, 8, GOLDD)
        b(34, 45, 5, 40, -6, 6, WHITE); b(43, 45, 5, 40, -6, 6, WHITES)
        # bandeaux de la couleur de la zone, filet d'or
        b(33, 46, 18, 19, -7, 7, ACCENT); b(33, 46, 38, 42, -7, 7, ACCENT); b(33, 46, 42, 43, -7, 7, GOLD)
        # créneaux
        for x in (33, 38, 43):
            b(x, x + 3, 43, 46, -7, -4, WHITE); b(x, x + 3, 43, 46, 4, 7, WHITE)
        b(33, 36, 43, 46, -1, 1, WHITE); b(43, 46, 43, 46, -1, 1, WHITE)
        # lanternes : face avant (+z) dans un cadre sombre, et face intérieure
        for y in RINGS_Y:
            b(37, 42, y - 1, y + 5, 6, 7, DARK); b(38, 41, y, y + 4, 6, 8, LAMP)
            b(33, 34, y, y + 4, -2, 2, LAMP)
        # mât d'or et drapeau à damier, flottant vers l'extérieur
        b(39, 41, 46, 62, -1, 1, GOLD); b(39, 41, 62, 64, -1, 1, GOLDD)
        for i in range(4):
            for j in range(3):
                b(41 + 2 * i, 43 + 2 * i, 55 + 2 * j, 57 + 2 * j, 0, 1, WHITE if (i + j) % 2 else ACCENT)
        # consoles sous le linteau (hors du couloir de ±31 studs)
        b(31, 34, 30, 36, -4, 4, WHITES); b(29, 31, 34, 36, -4, 4, WHITES)

    # linteau : pierre blanche, bandeau de couleur dessous, or dessus ; rien sous 34 studs au-dessus du couloir
    g.box(-34, 34, 36, 42, -5, 5, WHITE); g.box(-34, 34, 36, 37, -5, 5, ACCENT); g.box(-34, 34, 41, 42, -6, 6, GOLD)
    for x in range(-27, 28, 9):
        g.box(x - 2, x + 2, 34, 36, -2, 2, GOLDD); g.box(x - 1, x + 1, 34, 36, -3, 3, LAMP)
    # médaillon : couronne d'or, disque de la zone, patte blanche (sanctuaire), de face et de dos
    for r, y0, y1 in ((5, 42, 44), (8, 44, 47), (9, 47, 55), (8, 55, 58), (5, 58, 60)):
        g.box(-r, r, y0, y1, -3, 3, GOLD)
    for r, y0, y1 in ((5, 45, 47), (7, 47, 55), (5, 55, 57)):
        g.box(-r, r, y0, y1, -4, 4, ACCENT)
    for z0, z1 in ((-5, -4), (4, 5)):
        g.box(-3, 3, 46, 50, z0, z1, WHITE); g.box(-2, 2, 50, 51, z0, z1, WHITE)
        for x, y in ((-5, 51), (-2, 53), (1, 53), (4, 51)):
            g.box(x, x + 2, y, y + 3, z0, z1, WHITE)
    g.box(-1, 1, 60, 63, -1, 1, GOLD); g.box(-1, 1, 63, 64, -1, 1, LAMP)


def check(ops):
    for x0, x1, y0, y1, z0, z1, c in ops:
        assert y0 >= 34 or x0 >= 31 or x1 <= -31, ('couloir', x0, x1, y0)    # Jetpack à 28 studs


if __name__ == '__main__':
    g = Grid()
    arch(g)
    check(g.ops)
    rows, n = luau('CheckpointArch', g)
    lines = ['--!strict', '-- GÉNÉRÉ par art/blender/checkpoint_props.py : ne pas modifier à la main.',
             '-- Arche de checkpoint (même format que les VoxelProps) : x et z centrés, y depuis le sol.', 'local Props = {}']
    with open(OUT, 'w', encoding='utf8', newline='\n') as f:
        f.write('\n'.join(lines + rows + ['return Props', '']))
    print('CheckpointArch', n, 'blocs')
