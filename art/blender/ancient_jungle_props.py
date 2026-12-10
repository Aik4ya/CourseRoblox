# GREEDRUSH - jungle antique (zone 10) en voxel : décor, repères et obstacles, 3 versions de chaque modèle.
# Version 2 (embellissement, IMP-156) : même pipeline que thawed_ruins_props.py (bld.Grid du skill LihFolk stud-voxel),
# converti par voxel_to_luau.py dans un seul module partagé (src/shared/Run/Biomes/AncientJungleProps.luau).
#   py art/blender/voxel_to_luau.py ancient_jungle_props              -> AncientJungleProps.luau seulement
# Coordonnées en briques : x/z centrés, y depuis le sol, avant = -z. La taille de grille est calculée (size()).
#   * décor et repères à 1 stud par brique ; un repère de bord de piste a son avant (-z) tourné vers la piste ;
#   * arches au-dessus de la piste : le coureur voit leur face +z ;
#   * obstacles à 0,5 stud par brique (dimensions exactes des ObstacleTypes d'AncientJungle.luau) ; le coureur arrive par +z.
# Jungle tropicale ensoleillée (PROMPT PR-007) : pyramides à degrés, masques de pierre aux yeux de jade, statues de jaguar
# et de serpent prises par les racines et les lianes, fleurs vives, quelques plantes étranges. AUCUN bloc lumineux.
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get('LIHFOLK_VOXEL_SCRIPTS', os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts')))
from bld import Grid

OUT = os.path.join(HERE, '..', '..', 'src', 'shared', 'Run', 'Biomes')
BUNDLE = 'AncientJungleProps'

LEAF, LEAFD, LEAFL, MOSS = '2e9e3e', '1a6e34', '7ed04a', '4f7a2e'          # feuillage : vert intense, profond, clair ; mousse
BARK, BARKD, BARKL, ROPE = '7a5234', '573a26', 'a0724a', 'c8a46a'
STONE, STONES, STONED, STONEL = '948a78', '80786a', '6c6456', 'b8ae98'    # pierre : face, côté ombré, socle, dessus
PAINT, DARK, GOLD, JADE = 'b0523a', '2a2a20', 'd8a838', '4cb89a'          # peinture rouge, creux, or, jade (sans lueur)
RED, ORANGE, YELLOW, PINK, PINKL, PURPLE, BLUE = 'e23a34', 'f58a24', 'fcd038', 'f2649c', 'f8a0c4', '8a4cb8', '3a8ee0'
WATER, WATERL, FOAM, MUD, SWAMP, CREAM = '3e7a5c', '5aa08a', 'a8d8c8', '5e4630', '1e4a3e', 'e8dcc0'


class _Bounds:
    """Faux Grid qui relève l'étendue des boîtes (en briques) : la taille de grille en découle."""
    def __init__(s):
        s.m = [0, 0, 0]

    def fbox(s, x0, x1, y0, y1, z0, z1, *_a, **_k):
        assert x1 > x0 and y1 > y0 and z1 > z0 and y0 >= 0, (x0, x1, y0, y1, z0, z1)
        s.m = [max(s.m[0], -x0, x1), max(s.m[1], y1), max(s.m[2], -z0, z1)]

    fcut = fbox


def shape(g, bbox, fn, c):
    """Forme libre (masque en briques) ; `bbox` sert seulement au calcul de la taille de grille."""
    if isinstance(g, _Bounds):
        g.fbox(*bbox)
    else:
        g.fshape(fn, c)


def ring_xy(g, cx, cy, r0, r1, z0, z1, c, step=3, keep=None):
    """Anneau debout (plan xy), en marches de `step` briques ; `keep(X, Y)` peut en retirer une part."""
    def fn(X, Y, Z):
        qx = (np.floor((X - cx) / step) + .5) * step
        qy = (np.floor((Y - cy) / step) + .5) * step
        d = qx * qx + qy * qy
        m = (d >= r0 * r0) & (d <= r1 * r1) & (Z > z0) & (Z < z1) & (Y >= 0)
        return m & keep(X, Y) if keep else m
    shape(g, (cx - r1 - step, cx + r1 + step, max(0, cy - r1 - step), cy + r1 + step, z0, z1), fn, c)


def blob(g, cx, y, cz, r, c, top=None):
    """Boule de feuillage (ou de fleurs) en trois boîtes : croix épaisse et dessus plus clair."""
    g.fbox(cx - r, cx + r, y + 1, y + 2 * r - 1, cz - r + 1, cz + r - 1, c)
    g.fbox(cx - r + 1, cx + r - 1, y, y + 2 * r, cz - r, cz + r, c)
    if top:
        g.fbox(cx - r + 2, cx + r - 2, y + 2 * r, y + 2 * r + 1, cz - r + 2, cz + r - 2, top)


def vine(g, x, y_top, n, z0, z1):
    """Liane qui pend sur une face ; feuilles claires en quinconce."""
    g.fbox(x, x + 1, y_top - n, y_top, z0, z1, LEAF)
    for i in range(1, n, 3):
        g.fbox(x + (1 if i % 2 else -1), x + (2 if i % 2 else 0), y_top - i - 1, y_top - i, z0, z1, LEAFL)


def fern(g, x, z, r=4, c=LEAF):
    """Fougère au sol : quatre frondes en croix."""
    g.fbox(x - r, x + r, 1, 2, z - 1, z + 1, c); g.fbox(x - 1, x + 1, 1, 2, z - r, z + r, LEAFL); g.fbox(x - 1, x + 1, 0, 3, z - 1, z + 1, LEAFD)


def mask(g, x, y, z, r, eyes=JADE):
    """Masque de pierre sur une face avant (-z, plaque en z-1..z) : yeux de jade, nez, bouche sombre, bandeau, ornements d'or."""
    e, mh, band = max(1, r // 3), max(2, r // 2), max(2, r // 4)
    g.fbox(x - r, x + r, y, y + 2 * r, z - 1, z, STONEL)
    g.fbox(x - r - 1, x + r + 1, y + 2 * r - band, y + 2 * r + 1, z - 2, z, PAINT)
    for x0, x1 in ((x - r + 1, x - 1), (x + 1, x + r - 1)):
        g.fbox(x0, x1, y + r + 1, y + r + 1 + e, z - 2, z - 1, DARK)
        p = (x0 + x1) // 2
        g.fbox(p, p + max(1, e // 2), y + r + 1, y + r + 1 + max(1, e // 2 + e % 2), z - 2, z - 1, eyes)
    g.fbox(x - max(1, r // 4), x + max(1, r // 4), y + mh + 1, y + r + 1, z - 2, z - 1, STONE)
    g.fbox(x - r + 2, x + r - 2, y + 1, y + 1 + mh, z - 2, z - 1, DARK)
    g.fbox(x - r - 2, x - r, y + r - 1, y + r + 2, z - 2, z, GOLD); g.fbox(x + r, x + r + 2, y + r - 1, y + r + 2, z - 2, z, GOLD)


def tiers(g, levels, cz):
    """Pyramide à degrés : (demi-largeur, demi-profondeur, hauteur) ; rebord de mousse, panneau en retrait sur l'avant."""
    y = 0
    for i, (w, d, h) in enumerate(levels):
        g.fbox(-w, w, y, y + h, cz - d, cz + d, STONE if i % 2 else STONED)
        g.fbox(-w, w, y + h - 1, y + h, cz - d, cz + d, MOSS if i % 2 == 0 else STONEL)
        g.fbox(-w + 2, w - 2, y + 2, y + h - 3, cz - d - 1, cz - d, STONES if i % 2 else STONE)
        y += h
    return y


def rubble(g, pts):
    """Blocs tombés : (x, z, taille, hauteur, couleur)."""
    for x, z, s, h, c in pts:
        g.fbox(x, x + s, 0, h, z, z + s, c)


# --- décor (1 stud par brique ; arbres, plantes et buissons sont tournés au hasard) --------------------------------------
def tree(v):
    def build(g):
        if v == 1:     # fromager géant : contreforts, couronne étagée, lianes et fleurs roses
            g.fbox(-9, 9, 0, 4, -1, 1, BARKD); g.fbox(-1, 1, 0, 4, -9, 9, BARKD)
            g.fbox(-2, 2, 0, 26, -2, 2, BARK); g.fbox(2, 10, 20, 22, -1, 1, BARK)
            g.fbox(-12, 12, 24, 28, -10, 10, LEAFD); g.fbox(-14, -4, 26, 30, -6, 6, LEAF); g.fbox(4, 15, 25, 29, -7, 5, LEAF)
            g.fbox(-9, 9, 28, 32, -8, 8, LEAF); g.fbox(-5, 6, 32, 36, -4, 4, LEAFL)
            vine(g, -10, 24, 10, -9, -8)
            g.fbox(6, 8, 32, 33, -6, -4, PINK); g.fbox(-8, -6, 30, 31, 5, 7, PINK)
        elif v == 2:   # palmier penché, noix de coco et perroquet
            for i in range(4):
                g.fbox(-2 + i * 2, 1 + i * 2, i * 7, i * 7 + 7, -1, 2, BARKL if i % 2 else BARK)
            g.fbox(6, 14, 28, 30, 0, 2, LEAF); g.fbox(14, 18, 25, 28, 0, 2, LEAFD)
            g.fbox(-4, 5, 28, 30, 0, 2, LEAF); g.fbox(-8, -4, 25, 28, 0, 2, LEAFD)
            g.fbox(4, 6, 28, 30, 2, 10, LEAFL); g.fbox(4, 6, 25, 28, 10, 13, LEAF)
            g.fbox(4, 6, 28, 30, -8, 0, LEAFL); g.fbox(4, 6, 25, 28, -11, -8, LEAF); g.fbox(3, 8, 30, 32, -1, 3, LEAF)
            g.fbox(3, 5, 25, 28, -2, 0, BARKD)
            g.fbox(11, 13, 30, 33, 0, 2, RED); g.fbox(11, 13, 33, 34, 0, 2, YELLOW)
        else:          # arbre étrange : tronc tordu, boules roses, cosses violettes
            g.fbox(-2, 1, 0, 8, -1, 2, BARKL); g.fbox(0, 3, 8, 15, -1, 2, BARKL); g.fbox(-2, 1, 15, 22, -1, 2, BARK)
            g.fbox(1, 9, 14, 16, 0, 2, BARK); g.fbox(8, 10, 16, 20, 0, 2, BARK); g.fbox(-9, -1, 19, 21, 0, 2, BARK); g.fbox(-10, -8, 21, 24, 0, 2, BARK)
            blob(g, 0, 22, 1, 6, PINK, PINKL); blob(g, 9, 20, 1, 4, LEAFL); blob(g, -9, 24, 1, 4, PINK)
            g.fbox(6, 8, 17, 20, -2, 0, PURPLE)
    return build


def far(v):
    """Lointain, en quelques blocs : 1 à 3 cimes, 4 à 6 pyramides au-dessus de la jungle."""
    def build(g):
        if v <= 3:
            w, h = ((11, 9), (9, 13), (13, 7))[v - 1]
            g.fbox(-w, w, 0, h, -w + 1, w - 1, LEAFD); g.fbox(-w + 3, w - 2, h, h + 5, -w + 3, w - 3, LEAF); g.fbox(-w + 6, w - 5, h + 5, h + 8, -3, 3, LEAFL)
            g.fbox(w - 4, w + 1, h - 3, h + 3, -2, 5, LEAFL)
            if v == 2:
                g.fbox(-3, 0, h + 8, h + 9, -2, 1, PINK)
        else:
            a, n = ((19, 4), (23, 5), (22, 3))[v - 4]
            for i in range(n):
                w = a - i * 4
                g.fbox(-w, w, i * 8, i * 8 + 8, -w + 3, w - 3, STONE if i % 2 else STONED)
                g.fbox(-3, 3, i * 8, i * 8 + 8, -w + 1, -w + 3, STONEL)
            g.fbox(-5, 5, n * 8, n * 8 + 7, -3, 4, STONE); g.fbox(-6, 6, n * 8 + 7, n * 8 + 9, -4, 5, PAINT); g.fbox(-4, 4, n * 8 + 9, n * 8 + 13, 0, 2, STONEL)
            g.fbox(-a, -4, 8, 11, -a + 3, -a + 7, LEAF)
    return build


def plant(v):
    """Grandes plantes tropicales."""
    def build(g):
        if v == 1:     # bananier, régime et fleur violette
            g.fbox(-1, 1, 0, 9, -1, 1, LEAFL)
            g.fbox(-8, -1, 8, 10, -1, 2, LEAF); g.fbox(-10, -8, 6, 8, -1, 2, LEAFD); g.fbox(1, 8, 9, 11, -2, 1, LEAF); g.fbox(8, 10, 7, 9, -2, 1, LEAFD)
            g.fbox(-2, 1, 10, 12, -8, 0, LEAFL); g.fbox(-2, 1, 8, 10, -10, -8, LEAF)
            g.fbox(1, 3, 5, 8, 1, 3, YELLOW); g.fbox(1, 3, 3, 5, 1, 3, PURPLE)
        elif v == 2:   # balisier : bractées rouges et jaunes en zigzag, grandes feuilles
            g.fbox(-1, 1, 0, 13, -1, 1, LEAFD)
            for i, y in enumerate((4, 7, 10)):
                x0 = 1 if i % 2 else -4
                g.fbox(x0, x0 + 3, y, y + 2, -1, 1, YELLOW if i == 1 else RED)
            g.fbox(2, 4, 0, 10, -6, -1, LEAF); g.fbox(-5, -3, 0, 8, 1, 6, LEAFL); g.fbox(-1, 1, 13, 14, -1, 1, YELLOW)
        else:          # oreilles d'éléphant et crosse étrange aux fruits violets
            g.fbox(-4, -3, 0, 8, 0, 1, LEAFD); g.fbox(0, 1, 0, 10, -4, -3, LEAFD)
            g.fbox(-9, -1, 8, 9, -4, 4, LEAF); g.fbox(0, 7, 6, 7, -1, 7, LEAFL); g.fbox(-3, 4, 10, 11, -9, -2, LEAF)
            g.fbox(4, 5, 0, 12, -4, -3, LEAFL); g.fbox(5, 8, 12, 13, -4, -3, LEAFL); g.fbox(7, 8, 9, 12, -4, -3, PURPLE)
    return build


def bush(v):
    def build(g):
        if v == 1:     # fougère
            g.fbox(-6, 6, 0, 3, -1, 1, LEAF); g.fbox(-1, 1, 0, 3, -6, 6, LEAFL); g.fbox(-2, 2, 2, 5, -2, 2, LEAFD)
        elif v == 2:   # buisson fleuri
            g.fbox(-4, 4, 0, 4, -3, 3, LEAFD); g.fbox(-3, 3, 4, 6, -2, 2, LEAF)
            g.fbox(-2, 0, 6, 7, -1, 1, RED); g.fbox(2, 3, 4, 5, -3, -2, ORANGE); g.fbox(1, 2, 5, 6, 1, 2, YELLOW)
        else:          # racines et champignons
            g.fbox(-6, 5, 0, 2, 0, 2, BARKD); g.fbox(-1, 1, 0, 3, -4, 4, BARK); g.fbox(1, 4, 0, 4, -3, 0, LEAFL)
            g.fbox(-4, -3, 0, 2, -3, -2, CREAM); g.fbox(-5, -2, 2, 3, -4, -1, ORANGE); g.fbox(3, 5, 0, 1, 2, 4, LEAF)
    return build


def ruin(v):
    """Petits vestiges pris par la végétation (avant -z vers la piste)."""
    def build(g):
        if v == 1:     # stèle au masque, glyphes, liane
            g.fbox(-5, 5, 0, 2, -4, 4, STONED); g.fbox(-4, 4, 2, 18, -2, 2, STONE); g.fbox(3, 4, 2, 18, -2, 2, STONES)
            mask(g, 0, 9, -2, 3)
            g.fbox(-3, -1, 4, 6, -3, -2, PAINT); g.fbox(1, 3, 4, 6, -3, -2, STONEL)
            g.fbox(-5, 5, 18, 20, -3, 3, STONEL); g.fbox(-5, 1, 20, 21, -3, 3, MOSS); vine(g, 3, 18, 8, -3, -2); fern(g, -6, -6, 3)
        elif v == 2:   # tête de masque tombée, à moitié enterrée
            g.fbox(-9, 9, 0, 1, -6, 7, LEAFD); g.fbox(-8, 8, 0, 10, -3, 6, STONE); g.fbox(7, 8, 0, 10, -3, 6, STONES)
            mask(g, 0, 0, -3, 4)
            g.fbox(-8, 1, 10, 12, -2, 5, LEAF); g.fbox(-6, -2, 12, 13, 0, 3, LEAFL); g.fbox(4, 7, 7, 10, -4, -3, LEAFL); fern(g, 10, -4, 3)
        else:          # autel et jaguar de pierre
            g.fbox(-7, 7, 0, 2, -6, 6, STONED); g.fbox(-5, 5, 2, 4, -4, 4, STONE); g.fbox(-5, 5, 3, 4, -5, -4, PAINT)
            g.fbox(-2, 2, 4, 9, 0, 4, STONEL); g.fbox(-2, 2, 9, 13, -2, 2, STONEL); g.fbox(-1, 1, 9, 11, -3, -2, STONE)
            g.fbox(-2, -1, 13, 14, -1, 1, STONEL); g.fbox(1, 2, 13, 14, -1, 1, STONEL)
            g.fbox(-2, -1, 11, 12, -3, -2, JADE); g.fbox(1, 2, 11, 12, -3, -2, JADE); g.fbox(-2, 2, 4, 6, -1, 0, STONE)
            g.fbox(2, 3, 4, 6, 4, 7, STONEL); g.fbox(-8, -6, 0, 6, 2, 4, BARK); g.fbox(-8, -2, 5, 6, 2, 4, BARK); fern(g, 6, -6, 3)
    return build


# --- repères au-dessus de la piste : pieds hors du couloir (|x| >= 34), rien sous 34 studs au-dessus (Jetpack à 28) ------
def arch(v):
    def build(g):
        if v == 1:      # deux fromagers géants, pont de lianes et de planches, voûte de feuillage, toucan
            for s in (-1, 1):
                def b(x0, x1, *r):
                    g.fbox(*((x0, x1) if s > 0 else (-x1, -x0)), *r)
                b(40, 48, 0, 50, -4, 4, BARK); b(40, 42, 4, 46, -5, -4, BARKL)
                b(34, 56, 0, 4, -2, 2, BARKD); b(42, 46, 0, 5, -10, 10, BARKD); b(36, 40, 4, 10, -2, 2, BARKD); b(48, 53, 4, 9, -2, 2, BARKD)
                b(34, 52, 37, 39, -6, 6, BARKL)
                b(32, 62, 46, 54, -13, 13, LEAFD); b(36, 58, 54, 60, -10, 10, LEAF); b(40, 54, 60, 64, -6, 6, LEAFL); b(22, 36, 48, 55, -9, 9, LEAF)
                b(44, 47, 62, 64, -5, -2, PINK)
                vine(g, 39 * s, 46, 14, -5, -4); vine(g, 49 * s if s > 0 else -50, 46, 10, 4, 5)
            for x0, x1, y in ((-34, -22, 38), (-22, -10, 37), (-10, 10, 36), (10, 22, 37), (22, 34, 38)):
                g.fbox(x0, x1, y, y + 1, -3, 3, BARKL)
                for x in range(x0 + 2, x1, 4):
                    g.fbox(x, x + 1, y, y + 1, -3, 3, BARK)
                g.fbox(x0, x1, y + 4, y + 5, -4, -3, ROPE); g.fbox(x0, x1, y + 4, y + 5, 3, 4, ROPE)
                g.fbox(x0, x0 + 1, y + 1, y + 4, -4, -3, ROPE); g.fbox(x0, x0 + 1, y + 1, y + 4, 3, 4, ROPE)
            g.fbox(-22, 22, 52, 57, -8, 8, LEAFD); g.fbox(-14, 14, 57, 60, -5, 5, LEAF); g.fbox(-6, 6, 60, 62, -3, 3, LEAFL)
            vine(g, -18, 52, 11, 7, 8); vine(g, -4, 52, 9, 7, 8); vine(g, 12, 52, 12, 7, 8)
            g.fbox(-31, -29, 55, 58, -2, 0, DARK); g.fbox(-31, -29, 57, 58, -3, -2, YELLOW); g.fbox(-34, -31, 56, 58, -2, 0, ORANGE)
            g.fbox(5, 7, 41, 44, 0, 2, ORANGE); g.fbox(5, 7, 44, 46, 0, 2, BARKL)                     # petit singe sur le pont
        elif v == 2:    # porte du temple : deux tours à degrés, linteau au serpent à plumes, racines
            for s in (-1, 1):
                def b(x0, x1, *r):
                    g.fbox(*((x0, x1) if s > 0 else (-x1, -x0)), *r)
                b(34, 58, 0, 10, -12, 12, STONED); b(34, 58, 9, 10, -12, 12, MOSS)
                b(36, 56, 10, 22, -10, 10, STONE); b(36, 56, 18, 20, 10, 11, PAINT)
                b(38, 54, 22, 34, -8, 8, STONED); b(38, 54, 33, 34, -8, 8, MOSS)
                b(40, 52, 34, 44, -7, 7, STONE)
                g.fbox(s * 46 - 3, s * 46 + 3, 0, 7, 12, 13, DARK); g.fbox(s * 46 - 4, s * 46 + 4, 7, 8, 12, 13, PAINT)
                b(38, 54, 44, 48, -6, 6, LEAF); b(42, 50, 48, 51, -4, 4, LEAFL)
                b(52, 56, 0, 46, -11, -8, BARK); b(30, 52, 46, 49, -10, -6, BARK)
                vine(g, 37 * s if s > 0 else -38, 34, 12, 8, 9)
            for x in (-46, 46):                                                     # masques des tours, sur les deux faces
                for f in (1, -1):
                    z = (lambda a, b: (a, b) if f > 0 else (-b, -a))
                    g.fbox(x - 4, x + 4, 23, 31, *z(8, 9), STONEL); g.fbox(x - 3, x - 1, 27, 29, *z(9, 10), JADE); g.fbox(x + 1, x + 3, 27, 29, *z(9, 10), JADE)
                    g.fbox(x - 2, x + 2, 24, 26, *z(9, 10), DARK); g.fbox(x - 5, x + 5, 30, 32, *z(8, 10), PAINT)
            g.fbox(-54, 54, 44, 50, -7, 7, STONE); g.fbox(-54, 54, 44, 45, -8, 8, STONED)
            g.fbox(-54, 54, 47, 48, -8, -7, PAINT); g.fbox(-54, 54, 47, 48, 7, 8, PAINT)
            g.fbox(-10, 10, 50, 64, -6, 6, STONEL)
            for z0, z1, f0, f1 in ((6, 7, 6, 8), (-7, -6, -8, -6)):                        # tête du serpent, sur les deux faces
                g.fbox(-8, -3, 57, 60, z0, z1, DARK); g.fbox(3, 8, 57, 60, z0, z1, DARK); g.fbox(-6, -4, 57, 59, z0, z1, JADE); g.fbox(4, 6, 57, 59, z0, z1, JADE)
                g.fbox(-2, 2, 53, 57, z0, z1, STONE); g.fbox(-7, 7, 51, 53, z0, z1, DARK)
                g.fbox(-5, -3, 46, 51, f0, f1, STONEL); g.fbox(3, 5, 46, 51, f0, f1, STONEL)          # crocs
            g.fbox(-12, 12, 64, 67, -4, 4, JADE); g.fbox(-8, 8, 67, 70, -3, 3, RED); g.fbox(-4, 4, 70, 72, -2, 2, YELLOW)
            g.fbox(-13, -10, 56, 62, -2, 2, GOLD); g.fbox(10, 13, 56, 62, -2, 2, GOLD)
            vine(g, -20, 44, 8, 7, 8); vine(g, 16, 44, 9, 7, 8); vine(g, -32, 44, 7, 7, 8)
            g.fbox(-30, -14, 50, 52, -5, 4, MOSS)
        else:           # serpent de pierre couché en arche au-dessus de la piste : tête à droite, queue à gauche
            bands = lambda X, Y: (np.floor(np.arctan2(Y + .5, X + .5) * 7) % 2) == 0
            ring_xy(g, 0, 0, 48, 57, -5, 5, STONE)
            ring_xy(g, 0, 0, 48, 57, -6, 6, JADE, keep=bands)
            ring_xy(g, 0, 0, 54, 57, -4, 4, STONEL, keep=lambda X, Y: ~bands(X, Y) & (Y > 20))
            g.fbox(-58, -42, 0, 3, -10, 10, STONED); g.fbox(42, 66, 0, 3, -10, 20, STONED)
            g.fbox(47, 63, 3, 17, -7, 10, STONE); g.fbox(49, 61, 10, 14, 10, 18, STONE); g.fbox(49, 61, 3, 6, 10, 18, STONED)
            g.fbox(50, 60, 6, 10, 10, 17, DARK); g.fbox(50, 52, 7, 10, 16, 18, STONEL); g.fbox(58, 60, 7, 10, 16, 18, STONEL)
            g.fbox(54, 56, 3, 7, 14, 19, RED)                                                         # langue
            g.fbox(47, 48, 11, 14, 4, 8, JADE); g.fbox(62, 63, 11, 14, 4, 8, JADE); g.fbox(47, 63, 14, 16, 3, 9, PAINT)
            g.fbox(48, 62, 16, 19, -6, 6, JADE); g.fbox(50, 60, 19, 22, -4, 3, RED); g.fbox(52, 58, 22, 24, -2, 1, YELLOW)
            g.fbox(-62, -54, 3, 6, -3, 3, STONE); g.fbox(-64, -60, 6, 12, -2, 2, STONE); g.fbox(-65, -61, 12, 16, -2, 2, GOLD)
            g.fbox(-18, 12, 57, 58, -4, 3, MOSS); g.fbox(-6, 4, 58, 60, -3, 2, LEAF)
            vine(g, -24, 42, 6, 4, 5); vine(g, 18, 44, 8, 4, 5); vine(g, -40, 30, 10, 4, 5)
            fern(g, -50, 14, 4); fern(g, 40, -14, 4); fern(g, 64, -6, 3)
    return build


# --- repères de bord de piste (avant -z vers la piste) -----------------------------------------------------------------
def temple(v):
    def build(g):
        if v == 1:      # grande pyramide : escalier, masques, sanctuaire et crête ajourée
            y = tiers(g, ((24, 14, 8), (20, 12, 8), (16, 10, 8), (12, 8, 8)), 4)
            for i in range(8):
                g.fbox(-5, 5, 4 * i, 4 * i + 4, -14 + i, 0, STONEL if i % 2 else STONE)
            g.fbox(-8, -5, 0, 5, -16, -12, STONEL); g.fbox(5, 8, 0, 5, -16, -12, STONEL)
            g.fbox(-8, -5, 3, 4, -17, -16, JADE); g.fbox(5, 8, 3, 4, -17, -16, JADE)
            mask(g, -15, 1, -10, 3); mask(g, 15, 1, -10, 3)
            g.fbox(-8, 8, y, y + 10, -2, 10, STONE); g.fbox(-3, 3, y, y + 7, -3, -2, DARK)
            g.fbox(-9, 9, y + 10, y + 13, -3, 11, PAINT); g.fbox(-9, 9, y + 12, y + 13, -4, -3, GOLD)
            g.fbox(-6, 6, y + 13, y + 21, 3, 6, STONEL); g.fcut(-4, -2, y + 15, y + 18, 2, 7); g.fcut(2, 4, y + 15, y + 18, 2, 7)
            g.fbox(-2, 2, y + 21, y + 23, 3, 6, GOLD)
            blob(g, -20, 8, 12, 4, LEAF, LEAFL); blob(g, 19, 16, 10, 3, LEAFD, LEAF); blob(g, -14, 24, 8, 3, LEAF, LEAFL)
            vine(g, -18, 16, 7, -9, -8); vine(g, 12, 24, 6, -7, -6); vine(g, 20, 8, 6, -11, -10)
            fern(g, -24, -14, 4); fern(g, 22, -15, 3)
        elif v == 2:    # temple au masque : on entre par la bouche ; racines et braseros
            g.fbox(-22, 22, 0, 4, -12, 18, STONED); g.fbox(-18, 18, 4, 38, -2, 18, STONE); g.fbox(17, 18, 4, 38, -2, 18, STONES)
            g.fbox(-20, 20, 24, 27, -3, 18, MOSS)
            mask(g, 0, 6, -2, 12)
            g.fbox(-8, 8, 0, 4, -9, -3, STONE); g.fbox(-7, 7, 4, 7, -6, -3, STONEL)
            g.fbox(-14, 14, 38, 46, 2, 16, STONED); g.fbox(-10, 10, 46, 54, 6, 9, PAINT); g.fcut(-6, -2, 48, 52, 5, 10); g.fcut(2, 6, 48, 52, 5, 10)
            g.fbox(-16, 8, 46, 50, 2, 16, LEAF); blob(g, -10, 48, 10, 4, LEAF, LEAFL)
            g.fbox(16, 19, 0, 40, -5, -1, BARK); g.fbox(-19, -16, 10, 44, -4, 0, BARK); g.fbox(-19, 4, 42, 45, -3, 1, BARK)
            vine(g, 9, 37, 9, -4, -3); vine(g, -6, 37, 6, -4, -3)
            for s in (-1, 1):
                g.fbox(s * 19 - 2, s * 19 + 2, 0, 6, -10, -6, STONED); g.fbox(s * 19 - 3, s * 19 + 3, 6, 8, -11, -5, STONEL); g.fbox(s * 19 - 2, s * 19 + 2, 7, 8, -10, -6, DARK)
            fern(g, -24, -8, 3); fern(g, 24, -10, 4)
        else:           # pyramide étranglée par un arbre géant, coin droit effondré
            y = tiers(g, ((22, 14, 10), (17, 11, 10), (12, 8, 9)), 6)
            g.fcut(9, 23, 17, 30, -9, 21); g.fbox(9, 18, 16, 17, -6, 16, MOSS)
            g.fbox(-3, 3, 0, 8, -9, -8, DARK); g.fbox(-4, 4, 8, 9, -9, -8, PAINT)
            g.fbox(-4, 4, y, y + 18, 2, 10, BARK); g.fbox(-13, 13, y - 1, y + 3, -2, 1, BARKD)
            for x, w in ((-15, 3), (-6, 3), (5, 3)):
                g.fbox(x, x + w, 0, 12, -11, -8, BARKD); g.fbox(x, x + w, 10, 21, -8, -5, BARK); g.fbox(x, x + w, 19, y, -5, -2, BARKD)
            g.fbox(-16, 16, y + 16, y + 23, -6, 18, LEAFD); g.fbox(-12, 12, y + 23, y + 28, -3, 15, LEAF); g.fbox(-6, 7, y + 28, y + 31, 1, 11, LEAFL)
            g.fbox(-10, -8, y + 23, y + 24, -4, -2, PINK); g.fbox(6, 8, y + 28, y + 29, 0, 2, PINK)
            vine(g, -13, y + 16, 12, -7, -6); vine(g, 9, y + 16, 9, -7, -6); vine(g, -2, y + 16, 7, -7, -6)
            rubble(g, ((24, -14, 5, 4, STONE), (20, -8, 4, 3, STONEL), (26, 2, 6, 5, STONED), (21, 12, 3, 2, PAINT), (28, -6, 3, 2, STONE)))
            fern(g, 25, -18, 3); fern(g, -24, -16, 4)
    return build


def heart(v):
    """Curiosités de la jungle (avant -z vers la piste)."""
    def build(g):
        g.fbox(-15, 15, 0, 2, -13, 13, LEAFD)
        if v == 1:      # jaguar de pierre assis, collier d'or, yeux de jade
            g.fbox(-11, 11, 2, 8, -9, 10, STONED); g.fbox(-12, 12, 7, 8, -10, 11, STONEL); g.fbox(-11, 11, 4, 6, -10, -9, PAINT)
            g.fbox(-9, 9, 8, 16, 1, 10, STONEL); g.fbox(-6, 6, 8, 26, -3, 4, STONEL)
            g.fbox(-6, -3, 8, 18, -6, -2, STONE); g.fbox(3, 6, 8, 18, -6, -2, STONE); g.fbox(-7, -2, 8, 10, -8, -5, STONE); g.fbox(2, 7, 8, 10, -8, -5, STONE)
            g.fbox(-7, 7, 26, 37, -6, 4, STONEL); g.fbox(-4, 4, 26, 31, -9, -6, STONE)
            g.fbox(-2, 2, 30, 31, -10, -9, DARK); g.fbox(-3, 3, 27, 28, -10, -9, DARK)
            g.fbox(-6, -2, 32, 34, -7, -6, JADE); g.fbox(2, 6, 32, 34, -7, -6, JADE); g.fbox(-4, -3, 32, 34, -7, -6, DARK); g.fbox(3, 4, 32, 34, -7, -6, DARK)
            g.fbox(-7, 7, 34, 35, -7, -6, STONED)
            g.fbox(-7, -4, 37, 40, -3, 1, STONEL); g.fbox(4, 7, 37, 40, -3, 1, STONEL); g.fbox(-6, -5, 37, 39, -4, -3, PAINT); g.fbox(5, 6, 37, 39, -4, -3, PAINT)
            g.fbox(-7, 7, 24, 26, -7, 5, GOLD); g.fbox(-2, 2, 20, 24, -4, -3, JADE)
            for x, y, z in ((-10, 11, 3), (-10, 13, 7), (9, 12, 5), (-7, 20, 0), (6, 21, 1)):
                g.fbox(x, x + 1, y, y + 2, z, z + 2, DARK)
            g.fbox(9, 11, 8, 10, -6, 10, STONEL); g.fbox(9, 11, 10, 14, -8, -6, STONEL)
            g.fbox(-3, 4, 37, 39, -4, 2, LEAF); g.fbox(7, 9, 2, 30, -2, 0, BARK); vine(g, -7, 34, 9, -7, -6)
            fern(g, -12, -11, 3); fern(g, 12, -11, 3)
        elif v == 2:    # fleur géante étrange, boutons autour
            g.fbox(-2, 2, 2, 20, -2, 2, LEAF); g.fbox(-11, -2, 4, 6, -3, 3, LEAFL); g.fbox(2, 12, 7, 9, -3, 3, LEAFL); g.fbox(-3, 3, 9, 11, -11, -2, LEAF)
            g.fbox(-12, -10, 2, 6, -3, 3, LEAF); g.fbox(10, 12, 5, 9, -3, 3, LEAF)
            g.fbox(-5, 5, 18, 22, -5, 5, ORANGE)
            for x0, x1, z0, z1 in ((-14, -5, -4, 4), (5, 14, -4, 4), (-4, 4, -13, -5), (-4, 4, 5, 13)):
                g.fbox(x0, x1, 20, 23, z0, z1, RED)
            for x0, x1, z0, z1 in ((-11, -5, -9, -5), (5, 11, -9, -5), (-11, -5, 5, 9), (5, 11, 5, 9)):
                g.fbox(x0, x1, 21, 22, z0, z1, ORANGE)
            for x0, x1, z0, z1 in ((-14, -12, -4, 4), (12, 14, -4, 4), (-4, 4, -13, -11), (-4, 4, 11, 13)):
                g.fbox(x0, x1, 23, 26, z0, z1, PINK)
            g.fbox(-4, 4, 22, 26, -4, 4, YELLOW); g.fbox(-2, 2, 26, 29, -2, 2, ORANGE); g.fbox(-1, 1, 29, 30, -1, 1, YELLOW)
            for x, z, c in ((-10, -9, PINK), (9, 8, PURPLE), (10, -10, PINK)):
                g.fbox(x, x + 1, 2, 7, z, z + 1, LEAFD); g.fbox(x - 1, x + 2, 7, 10, z - 1, z + 2, c)
        else:           # bassin sacré : tête de serpent qui crache une cascade, colonnes, nénuphars
            g.fbox(-14, 14, 2, 26, 6, 13, STONED); g.fbox(-12, 12, 26, 30, 8, 13, STONE); g.fbox(-14, 14, 30, 32, 7, 13, LEAF)
            g.fbox(-14, -8, 2, 30, 5, 6, STONES); g.fbox(8, 14, 2, 30, 5, 6, STONES)
            g.fbox(-4, 4, 19, 26, 2, 6, STONEL); g.fbox(-4, 4, 26, 28, 3, 6, JADE); g.fbox(-3, 3, 20, 21, 1, 2, STONEL)
            g.fbox(-3, -1, 23, 25, 1, 2, JADE); g.fbox(1, 3, 23, 25, 1, 2, JADE)
            g.fbox(-2, 2, 19, 20, 0, 2, FOAM)                                                          # bec de la cascade
            g.fbox(-2, 2, 4, 19, 0, 2, WATERL)
            g.fbox(-12, 12, 2, 4, -11, 6, STONE); g.fbox(-10, 10, 3, 4, -9, 5, WATER)
            for x, z in ((-7, -6), (4, -4), (-2, 1)):
                g.fbox(x, x + 3, 4, 5, z, z + 3, LEAFL)
            g.fbox(-6, -5, 5, 6, -5, -4, PINK); g.fbox(5, 6, 5, 6, -3, -2, PINKL)
            g.fbox(-13, -9, 2, 18, -12, -8, STONE); g.fbox(-14, -8, 18, 20, -13, -7, STONEL); g.fbox(-14, -8, 14, 15, -13, -12, PAINT)
            g.fbox(9, 13, 2, 11, -12, -8, STONE); g.fbox(9, 13, 10, 11, -12, -8, MOSS)
            rubble(g, ((12, -2, 4, 3, STONE), (13, 3, 2, 2, STONEL)))
            vine(g, -11, 30, 12, 4, 5); vine(g, 10, 30, 9, 4, 5)
            g.fbox(-13, -10, 32, 34, 8, 11, RED); g.fbox(9, 12, 32, 33, 8, 11, ORANGE)
    return build


# --- obstacles (0,5 stud par brique ; le coureur arrive par +z) ----------------------------------------------------------
def lanes(span):
    w = span * 10 - 1                   # demi-largeur en briques : largeur span × 10 - 1 studs
    step = 2 * w // span
    return w, [-w + i * step + step // 2 for i in range(span)]


def o_idol(v):      # tête d'idole : 9 studs (18 briques), 6 de profondeur (12), une voie
    def build(g):
        g.fbox(-8, 8, 0, 3, -5, 5, STONED); g.fbox(-7, 7, 3, 14, -4, 4, STONEL); g.fbox(6, 7, 3, 14, -4, 4, STONE)
        g.fbox(-8, 8, 13, 16, -5, 5, PAINT); g.fbox(-8, 8, 13, 14, 5, 6, GOLD)
        g.fbox(-5, -2, 9, 11, 4, 5, DARK); g.fbox(2, 5, 9, 11, 4, 5, DARK); g.fbox(-4, -3, 9, 10, 4, 5, JADE); g.fbox(3, 4, 9, 10, 4, 5, JADE)
        g.fbox(-1, 1, 6, 9, 4, 5, STONE); g.fbox(-4, 4, 4, 6, 4, 5, DARK); g.fbox(-3, -2, 5, 6, 4, 5, STONEL); g.fbox(2, 3, 5, 6, 4, 5, STONEL)
        g.fbox(-8, -7, 7, 10, -1, 2, GOLD); g.fbox(7, 8, 7, 10, -1, 2, GOLD)
        if v == 1:     # plumes de jade
            g.fbox(-6, 6, 16, 18, -3, 3, JADE); g.fbox(-2, 2, 16, 18, 3, 4, RED)
        elif v == 2:   # couronne de feuilles, mousse sur la joue
            g.fbox(-8, 2, 16, 18, -4, 4, LEAF); g.fbox(-5, -1, 16, 17, 4, 5, LEAFL); g.fbox(4, 7, 3, 9, 4, 5, LEAFL)
        else:          # disque d'or et plumes rouges
            g.fbox(-3, 3, 16, 18, -2, 2, GOLD); g.fbox(-7, -4, 16, 17, -2, 2, RED); g.fbox(4, 7, 16, 17, -2, 2, RED)
    return build


def o_strangler(v):  # pilier étranglé par un figuier : 15 studs (30 briques), 4 de profondeur (8)
    def build(g):
        g.fbox(-7, 7, 0, 3, -4, 4, STONED); g.fbox(-4, 4, 3, 20, -3, 3, STONE); g.fbox(3, 4, 3, 20, -3, 3, STONES)
        g.fbox(-4, 4, 8, 10, -4, 4, PAINT); g.fbox(-4, 4, 15, 16, -4, 4, STONEL)
        g.fbox(-2, 2, 11, 14, 3, 4, STONEL); g.fbox(-2, -1, 12, 13, 3, 4, JADE); g.fbox(1, 2, 12, 13, 3, 4, JADE)
        rx = (-6, 3, -6)[v - 1]
        g.fbox(rx, rx + 3, 0, 21, 0, 4, BARK); g.fbox(*((2, 5), (-5, -2), (1, 3))[v - 1], 3, 15, 2, 4, BARKL)
        g.fbox(-6, 6, 17, 19, 2, 4, BARK); g.fbox(rx - 1, rx + 4, 0, 2, -4, 4, BARKD)
        g.fbox(-8, 8, 19, 25, -4, 4, LEAFD); g.fbox(-7, 6, 25, 28, -4, 4, LEAF); g.fbox(-4, 4, 28, 30, -3, 3, LEAFL)
        g.fbox(*((2, 5), (-6, -3), (-1, 2))[v - 1], 21, 24, 3, 4, (RED, ORANGE, YELLOW)[v - 1])
        g.fbox(*((-6, -5), (5, 6), (6, 7))[v - 1], 12, 19, 3, 4, LEAF)
    return build


def o_pitcher(v):   # plante-urne géante : 12 studs (24 briques), 5 de profondeur (10)
    def build(g):
        a, b, s = ((RED, ORANGE, YELLOW), (ORANGE, YELLOW, RED), (PURPLE, PINK, PINKL))[v - 1]
        g.fbox(-8, 8, 0, 2, -4, 4, LEAFD); g.fbox(-3, 3, 2, 5, -2, 2, LEAFL)
        g.fbox(-5, 5, 5, 8, -3, 3, a); g.fbox(-6, 6, 8, 16, -4, 4, a); g.fbox(-7, 7, 10, 14, -3, 3, a)
        g.fbox(-7, 7, 16, 18, -5, 5, b); g.fbox(-5, 5, 17, 18, -3, 3, DARK)
        g.fbox(-1, 1, 5, 16, 4, 5, b)
        for x, y in ((-4, 10), (3, 12), (-3, 14), (4, 8)):
            g.fbox(x, x + 1, y, y + 1, 4, 5, s)
        g.fbox(-1, 1, 18, 21, -5, -3, LEAF); g.fbox(-6, 6, 21, 23, -5, 1, b); g.fbox(-6, 6, 22, 23, -5, -4, a)
        g.fbox(-8, -6, 2, 8, -2, 2, LEAFL); g.fbox(6, 8, 2, 8, -2, 2, LEAFL); g.fbox(7, 8, 8, 12, -1, 1, LEAF)
    return build


def o_puddle(v, span):   # flaque de boue : 1 stud au plus (2 briques), 5 de profondeur (10)
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 2, -5, -3, BARKL); g.fbox(-w, w, 0, 2, 3, 5, BARKL); g.fbox(-w, w, 1, 2, 4, 5, LEAF)
        g.fbox(-w, w, 0, 1, -3, 3, MUD)
        for i, cx in enumerate(xs):
            g.fbox(cx - 5 + v, cx - 1 + v, 0, 1, -2, 1, WATER); g.fbox(cx - 4 + v, cx - 3 + v, 1, 2, -1, 0, WATERL)
            g.fbox(cx + 4, cx + 7, 1, 2, 2, 5, (YELLOW, ORANGE, PINK)[(i + v) % 3]); g.fbox(cx + 2, cx + 3, 0, 1, -3, -1, BARKD)
    return build


def o_root(v, span):     # grosse racine : 2,5 studs (5 briques), 4 de profondeur (8)
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 4, -3, 3, BARK); g.fbox(-w, w, 1, 3, -4, 4, BARKD); g.fbox(-w, w, 3, 4, 2, 3, BARKL)
        for i, cx in enumerate(xs):
            g.fbox(cx - 8 + v, cx - 2 + v, 4, 5, -3, 3, BARKL); g.fbox(cx + 3, cx + 4, 0, 4, -4, 4, BARKD)
            g.fbox(cx + 2, cx + 5, 2, 5, 1, 4, (RED, YELLOW, PINK)[(i + v) % 3])
            if (i + v) % 2:
                g.fbox(cx - 3, cx - 1, 4, 5, -1, 1, MOSS)
            else:
                g.fbox(cx - 4, cx - 3, 3, 4, 3, 4, CREAM)
    return build


def o_leaves(v, span):   # tapis de feuilles sur une fosse, toujours visible : 8 studs de profondeur (16)
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 1, -8, 8, BARKL); g.fbox(-w, w, 0, 1, -8, -7, STONEL); g.fbox(-w, w, 0, 1, 7, 8, STONEL)
        for cx in xs:
            for z, dx, c in (((-6, -1, LEAFL), (-1, 1, YELLOW), (3, -2, LEAF)), ((-6, 1, LEAF), (-1, -2, LEAFL), (3, 1, ORANGE)), ((-6, 0, LEAFL), (-2, -1, LEAF), (3, 1, YELLOW)))[v - 1]:
                g.fbox(cx - 5 + dx, cx + 5 + dx, 1, 2, z, z + 3, c)
            g.fbox(cx - 1, cx + 1, 1, 2, -7, 7, LEAFD)
    return build


def o_trunk(v, span):    # tronc tombé en travers, lianes : dessous à 4 studs (8 briques ; collision à 3,6)
    def build(g):
        w, xs = lanes(span)
        for x0 in (-w - 1, w - 2):
            g.fbox(x0, x0 + 3, 0, 8, -4, 4, STONED); g.fbox(x0, x0 + 3, 0, 2, -5, 5, STONE); g.fbox(x0, x0 + 3, 6, 8, -5, 5, PAINT)
        g.fbox(-w - 1, w + 1, 8, 13, -4, 4, BARK); g.fbox(-w - 1, w + 1, 9, 12, -5, 5, BARKL); g.fbox(-w - 1, w + 1, 8, 9, -4, 5, BARKD)
        vine(g, w - 1, 8, 6, 5, 6); vine(g, -w, 8, 5, 5, 6)
        for i, cx in enumerate(xs):
            g.fbox(cx - 6 + v, cx + 1 + v, 13, 15, -4, 4, LEAF); g.fbox(cx - 4 + v, cx - 1 + v, 15, 16, -2, 2, LEAFL)
            g.fbox(cx + 4, cx + 6, 9, 13, 5, 6, (RED, ORANGE, YELLOW)[(i + v) % 3])
            g.fbox(cx - 3, cx - 2, 9, 12, 5, 6, BARKD)                                             # cerne
            if (i + v) % 2:
                g.fbox(cx + 1, cx + 3, 13, 14, 2, 4, CREAM); g.fbox(cx, cx + 4, 14, 15, 1, 5, ORANGE)  # champignon
    return build


def o_swamp(k, span):    # tronçon de mare : 10 studs de long (20 briques) ; trois par obstacle (k = le tronçon)
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 1, -10, 10, SWAMP)
        for x0 in (-w - 1, w - 1):
            g.fbox(x0, x0 + 2, 0, 2, -10, 10, BARKL); g.fbox(x0, x0 + 2, 1, 2, -10 + k * 5, -7 + k * 5, LEAF)
        for i, cx in enumerate(xs):
            z = (k * 5 + i * 7) % 12 - 9
            # posés sur la vase (y ≥ 1) : la nappe reste d'un seul bloc
            g.fbox(cx - 6, cx - 3, 1, 2, z, z + 3, LEAF); g.fbox(cx + 2, cx + 4, 1, 2, -z - 5, -z + 1, BARKD)
            if (i + k) % 2:
                g.fbox(cx + 4, cx + 6, 1, 2, z, z + 2, PINK)
            else:
                g.fbox(cx - 2, cx - 1, 1, 2, -z - 3, -z - 1, LEAFL)                                  # roseau
    return build


def o_fruit(v):     # fruit géant qui tombe : 7 studs (14 briques)
    def build(g):
        a, b = ((ORANGE, YELLOW), (YELLOW, ORANGE), (PINK, PINKL))[v - 1]
        g.fbox(-4, 4, 0, 2, -4, 4, b); g.fbox(-7, 7, 2, 10, -5, 5, a); g.fbox(-5, 5, 2, 10, -7, 7, a); g.fbox(-5, 5, 10, 11, -5, 5, b)
        g.fbox(-7, 7, 11, 12, -2, 2, LEAF); g.fbox(-2, 2, 11, 12, -7, 7, LEAFL); g.fbox(-1, 1, 12, 14, -1, 1, BARK)
        if v == 3:     # fruit du dragon : écailles vertes
            for x, y, z in ((-8, 5, -1), (7, 7, 0), (-1, 6, -8), (0, 4, 7), (-6, 8, 4), (5, 4, -6)):
                g.fbox(x, x + 1, y, y + 2, z, z + 1, LEAFL)
        else:
            g.fbox(-7, -6, 4, 8, -2, 2, b); g.fbox(-2, 2, 4, 8, 6, 7, b)
    return build


def o_boulder(v):   # boule de pierre du temple, roulante : 7 studs (14 briques)
    def build(g):
        for r, y0, y1 in ((4, 0, 2), (6, 2, 4), (7, 4, 10), (6, 10, 12), (4, 12, 14)):
            c = STONED if y0 in (2, 10) else STONE
            g.fbox(-r, r, y0, y1, -r + 1, r - 1, c); g.fbox(-r + 1, r - 1, y0, y1, -r, r, c)
        g.fbox(-7, 7, 6, 8, -6, 6, PAINT)
        for z0, z1 in ((6, 8), (-8, -6)):
            g.fbox(-5, 5, 3, 11, z0, z1, STONEL); g.fbox(-4, -1, 7, 9, z0, z1, DARK); g.fbox(1, 4, 7, 9, z0, z1, DARK)
            g.fbox(-3, -2, 7, 8, z0, z1, JADE); g.fbox(2, 3, 7, 8, z0, z1, JADE); g.fbox(-3, 3, 4, 6, z0, z1, PAINT)
        g.fbox(*((-5, 0), (0, 5), (-3, 3))[v - 1], 12, 14, -4, 2, LEAF); g.fbox(-8, -6, 5, 8, -3, 1, LEAF); g.fbox(6, 8, 6, 9, -1, 3, LEAFL)
    return build


def o_bud(v):       # plante carnivore tapie, partie toujours visible : elle jaillit
    def build(g):
        g.fbox(-8, 8, 0, 1, -4, 4, LEAFL); g.fbox(-5, 5, 0, 2, -5, 5, RED); g.fbox(-3, 3, 0, 2, -3, 3, DARK)
        g.fbox(-3, 3, 2, 3, -1, 1, (YELLOW, ORANGE, PINK)[v - 1]); g.fbox(-1, 1, 2, 4, -3, -2, LEAFD)
        for x, h in (((-8, 4), (6, 5)), ((-8, 5), (6, 3)), ((-8, 3), (6, 4)))[v - 1]:
            g.fbox(x, x + 2, 0, h, -2, 2, LEAFD); g.fbox(x, x + 2, h, h + 1, -1, 1, YELLOW)
    return build


DECOR_GLOW = None    # aucune lueur dans cette zone


def size(fn, R=3):
    b = _Bounds()
    fn(b)
    ux = next(n for n in range(1, 999) if n * R // 2 >= b.m[0])
    uz = next(n for n in range(1, 999) if n * R // 2 >= b.m[2])
    return (ux, -(-b.m[1] // R), uz)


# nom -> (fonction, taille de grille en unités de 3 briques (x, y, z), couleurs de lueur)
PROPS = {}
for _v in range(1, 7):
    PROPS['AjFar%d' % _v] = far(_v)
for _v in (1, 2, 3):
    for _base, _fn in dict(AjTree=tree, AjPlant=plant, AjBush=bush, AjRuin=ruin, AjArch=arch, AjTemple=temple, AjHeart=heart,
                           IdolHead=o_idol, StranglerFig=o_strangler, PitcherPlant=o_pitcher, FallingFruit=o_fruit, TempleBoulder=o_boulder, SnapPlant=o_bud).items():
        PROPS['%s%d' % (_base, _v)] = _fn(_v)
    for _base, _fn in dict(MudPuddle=o_puddle, ThickRoot=o_root, LeafPit=o_leaves, FallenTrunk=o_trunk, JungleSwamp=o_swamp).items():
        for _s in range(1, 6):
            PROPS['%s%d_%d' % (_base, _v, _s)] = _fn(_v, _s)
PROPS = {name: (fn, size(fn), DECOR_GLOW) for name, fn in PROPS.items()}


# Auto-contrôle appelé par voxel_to_luau.py sur chaque prop (kind : briques pleines, x et z centrés en N // 2).
# Gabarits des ObstacleTypes (en briques, échelle 0,5) : (demi-largeur, hauteur, demi-profondeur).
LIMITS = dict(IdolHead=(9, 18, 6), StranglerFig=(9, 30, 4), PitcherPlant=(9, 24, 5), FallingFruit=(9, 14, 8), TempleBoulder=(9, 14, 8), SnapPlant=(9, 8, 5),
              MudPuddle=(None, 2, 5), ThickRoot=(None, 5, 4), LeafPit=(None, 2, 8), JungleSwamp=(None, 2, 10))


def selfcheck(name, kind):
    xs, ys, zs = np.nonzero(kind)
    xs, zs = xs - kind.shape[0] // 2, zs - kind.shape[2] // 2
    base = name.split('_')[0].rstrip('0123456789')
    if base == 'AjArch':     # couloir de ±31 studs libre, rien sous 34 studs au-dessus (Jetpack à 28)
        assert not np.any((np.abs(xs + .5) < 31) & (ys < 34)), name
    elif base in LIMITS:
        mx, my, mz = LIMITS[base]
        assert ys.max() < my and np.abs(zs + .5).max() < mz and (mx is None or np.abs(xs + .5).max() < mx), (name, xs.min(), xs.max(), ys.max(), zs.min(), zs.max())
    elif base == 'FallenTrunk':   # rien sous 4 studs (8 briques) au-dessus des voies
        w = int(name.split('_')[1]) * 10 - 1
        assert not np.any((np.abs(xs + .5) < w - 3) & (ys < 8)), name


if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    name = next((a for a in argv if a in PROPS), 'AjArch1')
    fn, sz, glow = PROPS[name]
    g = Grid(*sz, R=3)
    fn(g)
    g.export(name, HERE, glow=glow)
