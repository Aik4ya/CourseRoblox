# GREEDRUSH - props voxel à studs de la place du spawn (Portail-boussole).
# Pipeline brick du skill lihfolk-stud-voxel (scripts/bld.py). Un modèle par exécution :
#   blender -b --factory-startup --python spawn_props.py -- render <Prop>
# Props : CompassTotem Lantern Bench Planter. Sortie : out_<Prop>/<Prop>_rig.glb (+ render/).
# Grille fine R=3 : 1 brique = 0,83 stud. x/z centrés, y vers le haut, avant = -z (le nord en jeu).
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get('LIHFOLK_VOXEL_SCRIPTS', os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts')))
from bld import Grid, hx

# Palette de la place : pierre crème (comme le sol de la place), or, bois, accent turquoise magique.
STONE, STONEM, STONED = hx('f2e6c8'), hx('dccba4'), hx('b8a37c')
GOLD, GOLDD, GOLDL = hx('f5bf2e'), hx('c98f17'), hx('ffd966')
RED, REDD = hx('e8423a'), hx('b0281f')
WOOD, WOODD, WOODL = hx('b87a42'), hx('7a4a28'), hx('d29a5c')
SLATE, SLATED = hx('4b5d73'), hx('33404f')
SOIL = hx('6b4528')
LEAF = [hx('2f7a2c'), hx('3f9a35'), hx('5cbf45'), hx('8ee05a')]
TEAL, TEALD = hx('4ff0e0'), hx('2b9e95')                   # cristal du totem (Neon dans Studio)
WARM = hx('ffcf6a')                   # vitres des lanternes


def octagon(r, cut):
    """section octogonale : carré de demi-côté r aux coins coupés (|x|+|z| < cut)."""
    return lambda X, Z: (np.abs(X) < r) & (np.abs(Z) < r) & (np.abs(X) + np.abs(Z) < cut)


def tier(g, y0, y1, r, cut, c_top, c_side):
    """marche octogonale ; la rangée du haut prend la teinte claire (dessus éclairé)."""
    sec = octagon(r, cut)
    g.fshape(lambda X, Y, Z: (Y >= y0) & (Y < y1) & sec(X, Z),
             lambda X, Y, Z: np.where((Y >= y1 - 1)[:, None], c_top, c_side))


def compass_totem(g):
    # Socle : 3 marches octogonales en pierre, liseré or sur la dernière.
    tier(g, 0, 2, 13, 19, STONEM, STONED)
    tier(g, 2, 4, 10.5, 15, STONE, STONEM)
    tier(g, 4, 6, 8, 11.5, GOLD, GOLDD)
    # Rose des vents incrustée dans le dessus de la 1re marche : 4 pointes or, celle du nord (-z) en rouge.
    for (dx, dz) in ((0, -1), (0, 1), (-1, 0), (1, 0)):
        c = RED if dz == -1 else GOLD
        for i in range(3):                                         # pointe en escalier vers l'extérieur
            w, a, b = 3 - i, 10 + i, 11 + i
            if dx == 0:
                z0, z1 = (-b, -a) if dz < 0 else (a, b)
                g.fbox(-w, w, 1, 2, z0, z1, c)
            else:
                x0, x1 = (-b, -a) if dx < 0 else (a, b)
                g.fbox(x0, x1, 1, 2, -w, w, c)
    # Fût : pierre en assises alternées, légèrement effilé en 2 étages, bagues or.
    def shaft(X, Y, Z):
        r = np.where(Y < 16, 4, 3)
        return (Y >= 6) & (Y < 26) & (np.abs(X) < r) & (np.abs(Z) < r)
    g.fshape(shaft, lambda X, Y, Z: np.where(((Y.astype(int) // 2) % 2 == 0)[:, None], STONE, STONEM))
    for y, h in ((10, 5), (16, 5), (22, 4)):                               # bagues : 1 brique en saillie
        g.fbox(-h, h, y, y + 1, -h, h, GOLD)
    # Chevrons gravés dans les 4 faces (flèches vers le haut), affleurants : nord rouge, autres turquoise sombre.
    for y0, h in ((11, 4), (18, 3)):                                       # h = demi-côté du fût à cet étage
        for s in range(3):
            yy, w = y0 + s, 2 - s
            for face in range(4):
                col = RED if face == 0 else TEALD
                if face == 0: g.fbox(-w - 1, w + 1, yy, yy + 1, -h, -h + 1, col)       # nord (-z)
                elif face == 1: g.fbox(-w - 1, w + 1, yy, yy + 1, h - 1, h, col)      # sud
                elif face == 2: g.fbox(-h, -h + 1, yy, yy + 1, -w - 1, w + 1, col)    # ouest
                else: g.fbox(h - 1, h, yy, yy + 1, -w - 1, w + 1, col)                # est
    # Chapiteau en 2 marches or.
    g.fbox(-4, 4, 26, 27, -4, 4, GOLDD)
    g.fbox(-5, 5, 27, 28, -5, 5, GOLD)
    # Coupe qui porte le cristal + 4 griffes d'or pleines (2x2) qui montent puis se referment sur lui.
    g.fbox(-2, 2, 28, 29, -2, 2, GOLDD)
    for (sx, sz) in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        for y, r in ((28, 5), (29, 5), (30, 5), (31, 5), (32, 5), (33, 4), (34, 4), (35, 3), (36, 3)):
            x0 = r - 2 if sx > 0 else -r
            z0 = r - 2 if sz > 0 else -r
            g.fbox(x0, x0 + 2, y, y + 1, z0, z0 + 2, GOLDL if y == 36 else GOLD)
    # Cristal : octaèdre en escalier, pointe posée sur la coupe (tourne sur lui-même en jeu).
    cy = 35.5
    g.fshape(lambda X, Y, Z: (np.abs(X) + np.abs(Z) + np.abs(Y - cy) * .55 < 4.2) & (Y >= 29),
             '000000', k=2)


def lantern(g):
    g.fbox(-3, 3, 0, 1, -3, 3, STONED); g.fbox(-2, 2, 1, 2, -2, 2, STONEM)   # socle
    g.fbox(-1, 1, 2, 13, -1, 1, SLATE)                                     # poteau
    for y in (5, 10): g.fbox(-2, 2, y, y + 1, -2, 2, GOLD)                 # bagues
    g.fbox(-3, 3, 13, 14, -3, 3, SLATED)                                   # fond de la cage
    for (a, b) in ((-3, -3), (2, -3), (-3, 2), (2, 2)):                    # 4 montants
        g.fbox(a, a + 1, 14, 19, b, b + 1, SLATED)
    g.fbox(-2, 2, 14, 19, -2, 2, '000000', k=2)                            # vitre lumineuse
    g.fbox(-3, 3, 19, 20, -3, 3, SLATED)                                   # toit en escalier
    g.fbox(-2, 2, 20, 21, -2, 2, GOLD)                                     # pyramide à marches, pas de cube posé
    g.fbox(-1, 1, 21, 22, -1, 1, GOLD)


def bench(g):
    for x in (-5, 4):                                                      # 2 pieds en pierre
        g.fbox(x, x + 1 + (1 if x < 0 else 1), 0, 3, -2, 2, STONEM)
        g.fbox(x, x + 2, 0, 1, -3, 3, STONED)
    for i, z in enumerate(range(-2, 2)):                                   # assise : 4 lattes
        g.fbox(-7, 7, 3, 4, z, z + 1, WOOD if i % 2 else WOODL)
    for x in (-6, 5):                                                      # montants du dossier
        g.fbox(x, x + 1, 3, 8, 2, 3, WOODD)
    for i, y in enumerate((5, 7)):                                         # 2 lattes du dossier
        g.fbox(-7, 7, y, y + 1, 2, 3, WOOD if i % 2 else WOODL)
    g.fbox(-7, 7, 4, 5, 2, 3, WOODD); g.fbox(-7, 7, 6, 7, 2, 3, WOODD)


def planter(g):
    # Bac en pierre (bord or) rempli de terre, buisson fleuri par-dessus.
    g.fbox(-5, 5, 0, 4, -5, 5, STONEM)
    g.fbox(-5, 5, 0, 1, -5, 5, STONED)
    g.fbox(-6, 6, 4, 5, -6, 6, GOLD)
    g.fcut(-4, 4, 4, 5, -4, 4)
    g.fbox(-4, 4, 3, 5, -4, 4, SOIL)
    def leaf(cy, ry):
        def c(X, Y, Z):
            t = (Y - cy) / ry
            idx = np.clip(np.floor((t + 1) * 1.5 + .25 * np.sin(X * 1.3 + Z * .9)), 0, len(LEAF) - 2).astype(int)
            return np.array(LEAF)[idx]
        return c
    for (x, y, z, rx, ry, rz, s) in ((0, 7, 0, 4.5, 3.5, 4.5, 1), (-2, 9, 1, 3, 2.5, 3, 2), (2, 9, -1, 3, 2.5, 3, 3)):
        g.blob(x, y, z, rx, ry, rz, leaf(y, ry), seed=s)
    rng = np.random.default_rng(4)
    for _ in range(9):                                                     # fleurs : croix de pétales + cœur jaune
        a = rng.uniform(0, 6.28); x = int(round(np.cos(a) * 4)); z = int(round(np.sin(a) * 4)); y = int(6 + rng.uniform(0, 4))
        pc = [hx('ff6fa8'), hx('f4efe2'), hx('b57cff')][rng.integers(3)]
        g.fbox(x - 1, x + 2, y, y + 1, z, z + 1, pc); g.fbox(x, x + 1, y, y + 1, z - 1, z + 2, pc)
        g.fbox(x, x + 1, y + 1, y + 2, z, z + 1, hx('ffd34a'))


# nom -> (fonction, taille de grille en unités (x, y, z), couleurs de lueur)
PROPS = {
    'CompassTotem': (compass_totem, (9, 15, 9), {2: TEAL}),
    'Lantern': (lantern, (2, 8, 2), {2: WARM}),
    'Bench': (bench, (5, 3, 3), None),
    'Planter': (planter, (4, 5, 4), None),
}

if __name__ == '__main__':                         # Blender ; voxel_to_luau.py importe PROPS sans exporter
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    name = next((a for a in argv if a in PROPS), 'CompassTotem')
    fn, size, glow = PROPS[name]
    g = Grid(*size, R=3)
    fn(g)
    g.export(name, HERE, glow=glow)
