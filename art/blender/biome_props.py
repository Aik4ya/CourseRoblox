# GREEDRUSH - panorama des biomes autour du hub (IMP-027) : un horizon continu de montagnes voxel,
# un panneau courbe par biome de la course, posés bout à bout en anneau (rien au nord : la piste).
# Même pipeline que spawn_props.py : converti en blocs Roblox par voxel_to_luau.py (pas de mesh importé).
#   blender -b --factory-startup --python biome_props.py -- render <Prop>     (rendu facultatif)
# Construit à grande échelle (1 brique = MapConfig.Scenery.Scale studs). Coordonnées en briques : x/z centrés,
# y depuis le pied (sous l'eau, eau à y = 2), avant = -z (vers le hub). Le hub est en (0, -RM) dans ce repère :
# chaque panneau couvre un secteur d'anneau, ses bords tombent sur des rayons, donc les panneaux se raccordent.
import os, sys, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get('LIHFOLK_VOXEL_SCRIPTS', os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts')))
from bld import Grid, hx

RM = 93                         # rayon du pivot en briques (MapConfig.Scenery.Radius = RM * Scale)
RIN, ROUT = 80, 110             # bande de l'anneau, en briques depuis le hub
HALF = math.radians(280 / 6 / 2)  # 6 panneaux sur 280° (de 40° à 320°)
SIZE = (30, 14, 14)             # unités de 3 briques : 90 x 42 x 42
EDGE = 16                       # hauteur de la crête aux bords : identique partout, l'horizon est continu
GLOW = '000000'

WATER = hx('46aaeb')
GRASS, GRASSD, GRASSL = hx('64c82d'), hx('4ea524'), hx('8ee04a')
DIRT, WOOD = hx('96693f'), hx('7d5532')
PINK, PINKL = hx('ff8cc8'), hx('ffb3dc')
SAND, SANDL, SANDD, SANDO = hx('f0d28c'), hx('f8e3aa'), hx('d9b56a'), hx('e8a860')
GOLD, CACTUS, STONE = hx('f5bf2e'), hx('3f9b3a'), hx('e3c48a')
ROCK, ROCKD, ROCKL = hx('5a4b46'), hx('3f3431'), hx('7a6a62')
ASH, ASHD, ASHL, OBSID = hx('8a8580'), hx('6b6662'), hx('aba6a0'), hx('2e2833')
HIGH, HIGHD, HIGHL, HIGHR = hx('a98a6a'), hx('86684c'), hx('c4a885'), hx('b8704a')
SNOW, ICE, ICED = hx('f6fbff'), hx('bfe3f5'), hx('8fb9d6')


# --- repère de l'anneau -----------------------------------------------------------------------------------------
def polar(X, Z):
    zz = Z + RM
    return np.arctan2(X, zz) / HALF, (np.sqrt(X ** 2 + zz ** 2) - RIN) / (ROUT - RIN)


def at(t, u):
    # t : -1 (bord gauche vu du hub) .. 1, u : 0 (rivage) .. 1 (fond)
    a, d = t * HALF, RIN + u * (ROUT - RIN)
    return d * math.sin(a), d * math.cos(a) - RM


def dist(X, Z, p):
    return np.sqrt((X - p[0]) ** 2 + (Z - p[1]) ** 2)


# --- reliefs (hauteur en briques) ------------------------------------------------------------------------------
def cone(t, u, h, slope):
    p = at(t, u)
    return lambda X, Z: h - slope * dist(X, Z, p)


def crater(t, u, h, slope, r):
    p = at(t, u)
    return lambda X, Z: np.where(dist(X, Z, p) < r, h - 4, h - slope * dist(X, Z, p))


def dome(t, u, h, r):
    p = at(t, u)
    return lambda X, Z: h * np.sqrt(np.clip(1 - (dist(X, Z, p) / r) ** 2, 0, 1))


def pyramid(t, u, h, slope=1.0):
    p = at(t, u)
    return lambda X, Z: h - slope * np.maximum(np.abs(X - p[0]), np.abs(Z - p[1]))




def mesa(t, u, h, r):
    p = at(t, u)
    return lambda X, Z: np.where(dist(X, Z, p) < r, h, np.where(dist(X, Z, p) < r + 2.5, h * 0.45, 0))


def terrain(seed, shapes, step=3):
    """hauteur totale : rivage, crête de fond (EDGE aux bords) et reliefs du biome, en gradins."""
    def H(X, Z):
        t, u = polar(X, Z)
        h = np.where(u < 0.07, 3.0, 4.0)
        ridge = (EDGE + 6 * np.sin(t * 5.3 + seed) * (1 - t ** 2)) * np.clip((u - 0.42) / 0.4, 0, 1)
        h = np.maximum(h, ridge)
        for s in shapes:
            h = np.maximum(h, s(X, Z))
        inside = (np.abs(t) <= 1) & (u >= 0) & (u <= 1)
        return np.where(inside, np.floor(h / step) * step, -1)
    return H


def ground(g, H, paint):
    """le relief plein, couleurs par paint(Y, H) -> (N,3)."""
    g.fshape(lambda X, Y, Z: Y < H(X, Z), lambda X, Y, Z: paint(Y, H(X, Z)))


def pick(Y, rules, default):
    out = np.tile(default, (len(Y), 1))
    for m, c in rules:
        out[m] = c
    return out


def top_of(H, t, u):
    x, z = at(t, u)
    return int(round(x)), int(H(np.array(x), np.array(z))), int(round(z))




# --- petits éléments ---------------------------------------------------------------------------------------------
def pine(g, x, y, z, leaf=GRASSD):
    g.fbox(x, x + 1, y, y + 2, z, z + 1, WOOD)
    g.fbox(x - 2, x + 3, y + 2, y + 4, z - 2, z + 3, leaf)
    g.fbox(x - 1, x + 2, y + 4, y + 6, z - 1, z + 2, leaf)
    g.fbox(x, x + 1, y + 6, y + 7, z, z + 1, leaf)


def round_tree(g, x, y, z, leaf):
    g.fbox(x, x + 1, y, y + 3, z, z + 1, WOOD)
    g.fbox(x - 2, x + 3, y + 3, y + 6, z - 2, z + 3, leaf)
    g.fbox(x - 1, x + 2, y + 6, y + 7, z - 1, z + 2, leaf)


def giant_tree(g, x, y, z):
    # arbre de la forêt enchantée : tronc large, feuillage rose en champignon, lucioles
    g.fbox(x - 1, x + 2, y, y + 10, z - 1, z + 2, WOOD)
    g.blob(x + .5, y + 12, z + .5, 7, 3.5, 7, PINK, seed=x)
    g.blob(x + .5, y + 15, z + .5, 4.5, 2.5, 4.5, PINKL, seed=z)
    for (dx, dy, dz) in ((-6, 11, -4), (5, 13, -5), (-4, 15, 3), (6, 10, 3)):
        g.fbox(x + dx, x + dx + 1, y + dy, y + dy + 1, z + dz, z + dz + 1, GLOW, k=2)


def palm(g, x, y, z):
    g.fbox(x, x + 1, y, y + 6, z, z + 1, WOOD)
    g.fbox(x - 3, x + 4, y + 6, y + 7, z, z + 1, GRASS)
    g.fbox(x, x + 1, y + 6, y + 7, z - 3, z + 4, GRASS)
    g.fbox(x - 1, x + 2, y + 7, y + 8, z - 1, z + 2, GRASSD)


def cactus(g, x, y, z):
    g.fbox(x, x + 1, y, y + 5, z, z + 1, CACTUS)
    g.fbox(x - 2, x, y + 2, y + 3, z, z + 1, CACTUS); g.fbox(x - 2, x - 1, y + 3, y + 4, z, z + 1, CACTUS)
    g.fbox(x + 1, x + 3, y + 3, y + 4, z, z + 1, CACTUS); g.fbox(x + 2, x + 3, y + 4, y + 5, z, z + 1, CACTUS)


def dead_tree(g, x, y, z):
    g.fbox(x, x + 1, y, y + 6, z, z + 1, OBSID)
    g.fbox(x - 2, x, y + 4, y + 5, z, z + 1, OBSID); g.fbox(x - 2, x - 1, y + 5, y + 6, z, z + 1, OBSID)
    g.fbox(x + 1, x + 3, y + 3, y + 4, z, z + 1, OBSID); g.fbox(x + 2, x + 3, y + 4, y + 6, z, z + 1, OBSID)


def crystal(g, x, y, z, h):
    g.fbox(x, x + 2, y, y + h, z, z + 2, GLOW, k=2)
    g.fbox(x + 2, x + 3, y, y + h // 2, z, z + 1, GLOW, k=2)
    g.fbox(x - 1, x, y, y + h // 2 + 1, z + 1, z + 2, GLOW, k=2)


# --- les six biomes ----------------------------------------------------------------------------------------------
def forest(g):
    H = terrain(0.0, [dome(-0.55, 0.78, 30, 15), dome(0.08, 0.86, 36, 17), dome(0.62, 0.72, 26, 13),
                      dome(-0.25, 0.4, 14, 9), dome(0.4, 0.35, 12, 8)])
    ground(g, H, lambda Y, h: pick(Y, [((Y // 6) % 2 == 1, GRASSD), (Y < 4, DIRT), (Y >= h - 1, GRASS),
                                       ((Y >= h - 1) & (Y >= 28), GRASSL)], GRASS))
    for (t, u) in ((-0.78, 0.25), (0.0, 0.25), (0.78, 0.3)):
        giant_tree(g, *top_of(H, t, u))
    for i, (t, u) in enumerate(((-0.9, 0.55), (-0.62, 0.45), (-0.4, 0.62), (-0.12, 0.55), (0.22, 0.6),
                                (0.45, 0.62), (0.6, 0.45), (0.9, 0.6), (-0.3, 0.85), (0.35, 0.88))):
        x, y, z = top_of(H, t, u)
        (pine if i % 2 else round_tree)(g, x, y, z, GRASSD if i % 2 else (PINK if i % 3 == 0 else GRASSL))
    for (t, u) in ((-0.5, 0.1), (-0.15, 0.12), (0.3, 0.1), (0.6, 0.14)):
        x, y, z = top_of(H, t, u)
        g.fbox(x, x + 1, y, y + 1, z, z + 1, SANDL)
        g.fbox(x - 1, x + 2, y + 1, y + 2, z - 1, z + 2, GLOW, k=3)     # champignons lumineux


def desert(g):
    def dunes(X, Z):
        t, u = polar(X, Z)
        return 6 + 3 * (np.sin(t * 7) * np.sin(u * 5 + 1) > 0.2)
    H = terrain(1.3, [dunes, pyramid(0.0, 0.6, 30), pyramid(-0.6, 0.5, 20), pyramid(0.58, 0.78, 26),
                      mesa(-0.3, 0.9, 24, 7), mesa(0.85, 0.9, 20, 5)])
    ground(g, H, lambda Y, h: pick(Y, [((Y // 6) % 2 == 1, SANDD), (Y >= h - 1, SAND), (Y >= 18, SANDO),
                                       ((Y >= 18) & ((Y // 6) % 2 == 1), STONE)], SANDL))
    for (t, u, h) in ((0.0, 0.6, 30), (-0.6, 0.5, 20), (0.58, 0.78, 26)):
        x, z = (int(round(v)) for v in at(t, u))
        g.fbox(x - 1, x + 2, h - 2, h + 1, z - 1, z + 2, GOLD)            # coiffe d'or des pyramides
    p = at(0.0, 0.6)
    g.fbox(int(p[0]) - 1, int(p[0]) + 2, 4, 9, int(p[1]) - 27, int(p[1]) - 21, hx('3a2a1c'))  # porte, face au hub
    px, pz = at(-0.25, 0.15)
    g.fshape(lambda X, Y, Z: (dist(X, Z, (px, pz)) < 4) & (Y >= 2) & (Y < 4), WATER)          # oasis
    for (t, u) in ((-0.32, 0.08), (-0.16, 0.2), (-0.36, 0.25)):
        palm(g, *top_of(H, t, u))
    for (t, u) in ((-0.85, 0.2), (0.3, 0.2), (0.75, 0.3), (-0.45, 0.4), (0.9, 0.15)):
        cactus(g, *top_of(H, t, u))


def volcano(g):
    H = terrain(2.1, [crater(0.0, 0.72, 40, 1.05, 4.5), crater(-0.62, 0.6, 24, 1.1, 3),
                      crater(0.62, 0.66, 28, 1.1, 3), cone(-0.25, 0.3, 10, 1.4), cone(0.3, 0.25, 8, 1.4)])
    ground(g, H, lambda Y, h: pick(Y, [((Y // 6) % 2 == 1, ROCKL), (Y < 4, ROCKD), (Y >= h - 1, ROCKD)], ROCK))
    for (t, u, top, r) in ((0.0, 0.72, 40, 4.5), (-0.62, 0.6, 24, 3), (0.62, 0.66, 28, 3)):
        p = at(t, u)
        g.fshape(lambda X, Y, Z, p=p, top=top, r=r: (dist(X, Z, p) < r) & (Y >= top - 6) & (Y < top - 4), GLOW, k=2)
        hub = np.array((0 - p[0], -RM - p[1])); hub /= np.linalg.norm(hub)
        for side in (-1.6, 1.6):                                      # coulées vers le hub
            ax, az = p[0] + side * hub[1], p[1] - side * hub[0]
            g.fshape(lambda X, Y, Z, ax=ax, az=az, hub=hub, top=top:
                     (np.abs((X - ax) * hub[1] - (Z - az) * hub[0]) < 0.9) & (((X - ax) * hub[0] + (Z - az) * hub[1]) > 0)
                     & (Y >= H(X, Z) - 1) & (Y < H(X, Z)) & (Y > 5), GLOW, k=2)
    for (t, u) in ((-0.85, 0.15), (-0.4, 0.12), (0.15, 0.1), (0.5, 0.15), (0.85, 0.2)):
        x, y, z = top_of(H, t, u)
        g.fbox(x, x + 2, y - 1, y, z, z + 2, GLOW, k=2)                  # mares de lave sur le rivage


def ash_desert(g):
    spikes = [pyramid(t, u, h, 2.0) for (t, u, h) in ((-0.7, 0.55, 26), (-0.45, 0.75, 34), (-0.1, 0.5, 22),
                                                       (0.15, 0.8, 38), (0.4, 0.6, 28), (0.7, 0.75, 32),
                                                       (0.88, 0.45, 18), (-0.88, 0.8, 22))]
    def dunes(X, Z):
        t, u = polar(X, Z)
        return 6 + 2 * (np.sin(t * 6) > 0.3)
    H = terrain(3.7, [dunes] + spikes)
    ground(g, H, lambda Y, h: pick(Y, [((Y // 6) % 2 == 1, ASHD), (Y >= 12, OBSID), ((Y >= 12) & ((Y // 6) % 2 == 1), ROCKD),
                                       (Y >= h - 1, ASHL)], ASH))
    for (t, u) in ((-0.6, 0.2), (-0.25, 0.3), (0.05, 0.18), (0.3, 0.32), (0.6, 0.22), (0.85, 0.3)):
        dead_tree(g, *top_of(H, t, u))
    for i, (t, u) in enumerate(((-0.8, 0.1), (-0.45, 0.4), (-0.1, 0.25), (0.2, 0.45), (0.45, 0.12),
                                (0.72, 0.4), (-0.3, 0.12), (0.9, 0.12))):
        x, y, z = top_of(H, t, u)
        g.fbox(x, x + 1 + i % 2, y - 1, y, z, z + 2 - i % 2, GLOW, k=2)    # braises
    for (t, u) in ((-0.45, 0.75), (0.15, 0.8), (0.7, 0.75)):
        x, z = (int(round(v)) for v in at(t, u))
        top = int(H(np.array(x + .5), np.array(z + .5)))
        g.fbox(x, x + 1, top - 2, top, z, z + 1, GLOW, k=2)              # pointes incandescentes


def highlands(g):
    shapes = [mesa(t, u, h, r) for (t, u, h, r) in ((-0.62, 0.7, 30, 7), (-0.15, 0.82, 38, 8), (0.35, 0.62, 26, 6),
                                                     (0.75, 0.8, 34, 7), (-0.4, 0.35, 14, 4), (0.62, 0.3, 12, 4))]
    H = terrain(4.4, shapes)
    ground(g, H, lambda Y, h: pick(Y, [((Y // 6) % 3 == 1, HIGHD), ((Y // 6) % 3 == 2, HIGHR), (Y < 4, DIRT),
                                       (Y >= h - 1, GRASS)], HIGHL))
    for (t, u, h, r) in ((-0.15, 0.82, 38, 8), (0.75, 0.8, 34, 7), (-0.62, 0.7, 30, 7)):
        p = at(t, u)
        hub = np.array((0 - p[0], -RM - p[1])); hub /= np.linalg.norm(hub)
        fx, fz = p[0] + hub[0] * (r + 0.3), p[1] + hub[1] * (r + 0.3)
        g.fshape(lambda X, Y, Z, fx=fx, fz=fz, h=h: (np.abs(X - fx) < 1.5) & (np.abs(Z - fz) < 1.2) & (Y < h) & (Y >= 3), WATER)
        g.fshape(lambda X, Y, Z, fx=fx, fz=fz, hub=hub: (dist(X, Z, (fx + hub[0] * 3, fz + hub[1] * 3)) < 3.5)
                 & (Y >= 3) & (Y < 5), WATER)                             # cascade et bassin
        x, y, z = top_of(H, t, u)
        pine(g, x - 2, y, z - 1); round_tree(g, x + 3, y, z + 2, GRASSL)
    for (t, u) in ((-0.85, 0.3), (0.05, 0.3), (0.2, 0.15), (0.92, 0.4)):
        pine(g, *top_of(H, t, u))


def ice(g):
    peaks = [pyramid(t, u, h, s) for (t, u, h, s) in ((-0.6, 0.7, 30, 1.0), (-0.05, 0.82, 40, 0.95),
                                                      (0.55, 0.72, 34, 1.0), (-0.3, 0.45, 18, 1.2),
                                                      (0.3, 0.4, 16, 1.2), (0.85, 0.55, 22, 1.1))]
    H = terrain(5.2, peaks)
    ground(g, H, lambda Y, h: pick(Y, [(Y >= 6, ICE), ((Y // 6) % 2 == 1, ICED), (Y >= 22, SNOW),
                                       (Y >= h - 1, SNOW)], ICED))
    for (t, u, h) in ((-0.82, 0.2, 7), (-0.45, 0.15, 5), (-0.1, 0.3, 8), (0.15, 0.2, 6), (0.45, 0.2, 7),
                      (0.75, 0.3, 5), (0.95, 0.15, 6)):
        x, y, z = top_of(H, t, u)
        crystal(g, x, y, z, h)
    for (t, u) in ((-0.75, 0.45), (0.05, 0.4), (0.7, 0.4)):
        pine(g, *top_of(H, t, u), leaf=hx('3f8a6a'))


# nom -> (fonction, taille de grille en unités de 3 briques (x, y, z), couleurs de lueur)
PROPS = {
    'PanoForest': (forest, SIZE, {2: hx('fff2a8'), 3: hx('7cf2e6')}),
    'PanoDesert': (desert, SIZE, None),
    'PanoVolcano': (volcano, SIZE, {2: hx('ff7a1a')}),
    'PanoAshDesert': (ash_desert, SIZE, {2: hx('ff5a1f')}),
    'PanoHighlands': (highlands, SIZE, None),
    'PanoIce': (ice, SIZE, {2: hx('a8f0ff')}),
}

if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    name = next((a for a in argv if a in PROPS), 'PanoVolcano')
    fn, size, glow = PROPS[name]
    g = Grid(*size, R=3)
    fn(g)
    g.export(name, HERE, glow=glow)
