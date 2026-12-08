# GREEDRUSH - montagnes enneigées (zone 7) en voxel : décor, repères et obstacles, 3 versions de chaque modèle.
#   py art/blender/snow_mountains_props.py   -> src/shared/Run/Biomes/SnowMountainsProps.luau
# Outils : voxel_kit.py (numpy seulement). Décor à 1 stud par brique, obstacles à 0,5 ; le coureur arrive par +z.
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voxel_kit import GLOW, Grid, lanes, luau  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'src', 'shared', 'Run', 'Biomes', 'SnowMountainsProps.luau')

FROST = 0x8CE4FF | GLOW                                            # seule lueur de la zone : givre vivant
SNOW, SNOWD = 0xF2F8FF, 0xC4D8EE
ICE, ICEL, ICED = 0x86C6EC, 0xCDEBFA, 0x4A90C8
PINE, PINED, PINEL = 0x1F7058, 0x14504A, 0x318C68
BARK, BARKD, BARKL = 0x66504A, 0x493A3C, 0x8A7064
PALE, PALED = 0xC9C6D6, 0x9D9CB6                                   # écorce blanchie des arbres étranges
ROCK, ROCKD, ROCKL = 0x66768C, 0x46546C, 0x8E9EB2
WATER, DEEP = 0x2A6CA8, 0x1C4678
BERRY = 0xE0485C


def icicles(g, xs, top, z0, z1):
    """Glaçons pendus sous `top` : (x, longueur)."""
    for x, h in xs:
        g.box(x, x + 2, top - h, top, z0, z1, ICE)
        g.box(x, x + 1, top - h - 2, top - h, z0, z0 + 1, ICEL)


# --- décor (1 stud par brique) ---------------------------------------------------------------------------------------
def pine(v):
    def build(g):
        if v == 1:    # grand sapin, neige sur chaque étage
            g.box(-1, 1, 0, 4, -1, 1, BARKD)
            for i, w in enumerate((8, 6, 5, 3)):
                y = 4 + i * 6
                g.box(-w, w, y, y + 4, -w, w, (PINED, PINE, PINE, PINEL)[i]); g.box(-w + 1, w - 1, y + 4, y + 6, -w + 1, w - 1, SNOW)
            g.box(-1, 1, 28, 33, -1, 1, SNOW)
        elif v == 2:  # sapin chargé, penché par le vent
            g.box(-1, 2, 0, 5, -1, 1, BARK)
            for i, w in enumerate((7, 6, 4)):
                x, y = i * 2, 5 + i * 7
                g.box(x - w, x + w, y, y + 5, -w, w, (PINED, PINE, PINEL)[i]); g.box(x - w, x + w - 2, y + 5, y + 7, -w + 1, w - 1, SNOW)
            g.box(5, 8, 26, 30, -1, 2, SNOW)
        else:         # sapin étrange : tronc pâle, cime enroulée sur une perle de givre
            g.box(-2, 2, 0, 10, -2, 2, PALE); g.box(-3, 3, 0, 2, -3, 3, PALED)
            g.box(-7, 7, 10, 14, -6, 6, PINED); g.box(-6, 6, 14, 16, -5, 5, SNOW)
            g.box(-4, 5, 16, 21, -4, 4, PINE); g.box(-3, 4, 21, 23, -3, 3, SNOW)
            g.box(0, 3, 23, 31, -1, 2, PINEL); g.box(3, 9, 28, 31, -1, 2, PINEL); g.box(7, 9, 24, 28, -1, 2, PINEL); g.box(5, 7, 24, 26, -1, 1, FROST)
            g.box(0, 9, 31, 32, -1, 2, SNOW)
    return build


def far(v):
    """Lointain, en quelques blocs : 1 à 3 sapins, 4 à 6 sommets enneigés."""
    def build(g):
        if v <= 3:
            w, h = ((7, 8), (6, 10), (8, 7))[v - 1]
            g.box(-1, 1, 0, 4, -1, 1, BARKD); g.box(-w, w, 4, 4 + h, -w, w, PINED); g.box(-w + 2, w - 2, 4 + h, 4 + 2 * h, -w + 2, w - 2, PINE)
            g.box(-2, 2, 4 + 2 * h, 10 + 2 * h, -2, 2, SNOW)
        else:
            a, b = ((15, 13), (13, 18), (17, 10))[v - 4]
            g.box(-a, a, 0, b, -a, a, ROCK); g.box(-a + 5, a - 4, b, 2 * b, -a + 4, a - 5, SNOWD); g.box(-a + 9, a - 8, 2 * b, 3 * b, -a + 8, a - 9, SNOW)
    return build


def rock(v):
    def build(g):
        if v == 1:
            g.box(-6, 6, 0, 5, -5, 5, ROCK); g.box(-4, 5, 5, 8, -4, 4, ROCKL); g.box(-5, 5, 8, 10, -4, 4, SNOW); g.box(-7, -2, 0, 2, -6, 2, SNOW)
        elif v == 2:
            g.box(-7, 4, 0, 5, -4, 5, ROCKD); g.box(-5, 6, 2, 9, -5, 3, ROCK); g.box(-5, 6, 9, 11, -5, 3, SNOW); g.box(6, 7, 5, 9, -3, 0, ICE)
        else:
            g.box(-5, 5, 0, 4, -5, 5, ROCKD); g.box(-3, 4, 4, 11, -3, 3, ROCK); g.box(-3, 4, 11, 13, -3, 3, SNOW); g.box(-5, 5, 4, 5, -5, 5, SNOW)
    return build


def bush(v):
    def build(g):
        if v == 1:    # congère
            g.box(-5, 5, 0, 2, -4, 4, SNOWD); g.box(-4, 3, 2, 4, -3, 3, SNOW)
        elif v == 2:  # houx sous la neige
            g.box(-4, 4, 0, 4, -3, 3, PINED); g.box(-3, 3, 4, 6, -3, 2, SNOW)
            for x, y in ((-3, 2), (0, 1), (2, 3)):
                g.box(x, x + 1, y, y + 1, -4, -3, BERRY)
        else:         # petit buisson gelé
            g.box(-3, 3, 0, 3, -3, 3, PINE); g.box(-4, 2, 3, 5, -2, 3, SNOW); g.box(2, 4, 0, 6, -1, 1, ICEL)
    return build


def plant(v):
    """Plantes d'hiver étranges : le givre y luit."""
    def build(g):
        if v == 1:    # clochette de givre
            g.box(-1, 1, 0, 10, -1, 1, PINE); g.box(1, 5, 8, 10, -1, 1, PINE); g.box(3, 7, 4, 8, -2, 2, ICEL); g.box(4, 6, 3, 4, -1, 1, FROST)
            g.box(-4, -1, 2, 3, -1, 1, PINEL); g.box(-3, 3, 0, 1, -3, 3, SNOW)
        elif v == 2:  # chardon de glace
            g.box(-1, 1, 0, 5, -1, 1, PINED); g.box(-2, 2, 5, 9, -2, 2, ICE)
            for x, z in ((-4, -1), (2, -1), (-1, -4), (-1, 2)):
                g.box(x, x + 2, 6, 8, z, z + 2, ICEL)
            g.box(-1, 1, 9, 12, -1, 1, FROST); g.box(-3, 3, 0, 1, -3, 3, SNOW)
        else:         # crosses pâles couchées par le vent
            for x, z, h in ((-4, 0, 8), (0, -2, 11), (3, 2, 6)):
                g.box(x, x + 1, 0, h, z, z + 1, PALE); g.box(x, x + 4, h, h + 1, z, z + 1, PALE); g.box(x + 3, x + 4, h - 2, h, z, z + 1, FROST)
            g.box(-5, 5, 0, 1, -3, 4, SNOW)
    return build


def glacier(v):
    """Langue de glacier prise entre la roche et la neige."""
    def build(g):
        g.box(-10, 10, 0, 4, -8, 8, ROCKD); g.box(-10, 10, 4, 5, -8, 8, SNOW)
        for x, z, h, w in (((-7, -5, 15, 8), (2, -3, 10, 6)), ((-4, -6, 18, 7), (-9, 0, 9, 5), (4, 0, 12, 5)), ((-8, -4, 11, 6), (-1, -6, 14, 6), (5, -2, 8, 4)))[v - 1]:
            g.box(x, x + w, 4, h, z, z + w, ICE); g.box(x, x + w, h // 2, h // 2 + 2, z, z + w, ICED); g.box(x, x + w, h, h + 2, z, z + w, SNOW)
    return build


# --- repères au-dessus de la piste : pieds hors du couloir (|x| >= 34), rien sous 34 studs au-dessus (Jetpack à 28) ------
def arch(v):
    def build(g):
        for s in (-1, 1):
            def b(x0, x1, *r):
                g.box(*((x0, x1) if s > 0 else (-x1, -x0)), *r)
            if v == 1:    # deux sapins géants courbés par la neige, cimes jointes
                b(40, 46, 0, 12, -3, 3, BARKD); b(36, 52, 0, 2, -8, 8, SNOW)
                for x0, x1, y, w in ((34, 58, 10, 12), (34, 54, 20, 10), (34, 50, 30, 8)):
                    b(x0, x1, y, y + 7, -w, w, PINED if y == 10 else PINE); b(x0, x1 - 2, y + 7, y + 10, -w + 1, w - 1, SNOW)
                b(22, 44, 40, 46, -6, 6, PINE); b(22, 42, 46, 49, -5, 5, SNOW)
                b(10, 28, 44, 49, -5, 5, PINEL); b(10, 26, 49, 52, -4, 4, SNOW); b(2, 12, 46, 50, -3, 3, PINEL); b(0, 12, 50, 52, -3, 3, SNOW)
            elif v == 2:  # arche de roche enneigée, cascade figée sur chaque pied
                b(34, 48, 0, 44, -7, 7, ROCK); b(33, 50, 0, 4, -9, 9, SNOW); b(34, 48, 18, 22, -7, 7, ROCKD)
                b(24, 34, 38, 48, -6, 6, ROCKD); b(12, 24, 42, 51, -6, 6, ROCK); b(0, 12, 44, 53, -6, 6, ROCKL); b(34, 46, 44, 51, -6, 6, ROCK)
                b(12, 47, 51, 54, -6, 6, SNOW); b(0, 14, 53, 56, -6, 6, SNOW)
                for z0, z1 in ((7, 9), (-9, -7)):
                    b(37, 45, 4, 48, z0, z1, ICE); b(39, 41, 4, 48, z0, z1, ICEL); b(36, 46, 4, 8, z0, z1, ICEL)
                for x, h in ((15, 5), (19, 7), (27, 3), (31, 2)):
                    b(x, x + 2, 42 - h, 43, 2, 4, ICE)
            else:         # deux vagues de neige figées par le vent
                b(38, 54, 0, 16, -9, 9, SNOWD); b(36, 50, 14, 30, -8, 8, SNOW); b(32, 46, 34, 42, -7, 7, SNOW); b(36, 48, 28, 36, -7, 7, SNOWD)
                b(20, 40, 41, 48, -6, 6, SNOW); b(10, 24, 44, 49, -5, 5, SNOWD); b(6, 14, 38, 45, -4, 4, SNOW)
                b(36, 37, 8, 28, -5, 5, ICE); b(26, 34, 40, 41, -5, 5, ICE); b(14, 20, 43, 44, -4, 4, ICE)
        if v == 1:
            icicles(g, ((-20, 4), (-12, 3), (9, 4), (17, 3)), 44, -1, 1)
            g.box(-2, 2, 42, 46, -2, 2, FROST)
        elif v == 2:
            g.box(-8, 8, 56, 60, -5, 5, SNOWD); g.box(-4, 4, 60, 66, -3, 3, ROCKL); g.box(-4, 4, 66, 68, -3, 3, SNOW)
    return build


# --- repères de bord de piste (avant -z vers la piste) -----------------------------------------------------------------
def icefall(v):
    """Falaise enneigée et sa cascade figée, au-dessus d'un bassin gelé."""
    def build(g):
        g.box(-18, 18, 0, 16, 0, 18, ROCKD); g.box(-15, 16, 16, 28, 4, 18, ROCK); g.box(-18, 18, 16, 18, 0, 4, SNOW)
        top = 36 if v != 2 else 32
        g.box(-10, 12, 28, top, 8, 18, ROCKL); g.box(-15, 16, 28, 30, 4, 8, SNOW); g.box(-11, 13, top, top + 3, 7, 18, SNOW)
        for a, b in (((-5, 5),), ((-11, -4), (3, 10)), ((1, 9),))[v - 1]:
            g.box(a, b, 16, 30, 2, 5, ICE); g.box(a - 1, b + 1, 2, 18, -2, 0, ICE)
            for i, x in enumerate(range(a, b - 1, 3)):
                g.box(x, x + 1, 18, 29, 1, 2, ICEL); g.box(x, x + 2, 4 + i * 2, 17, -3, -2, ICEL if i % 2 else ICED)
            g.box(a - 2, b + 2, 1, 3, -4, 0, SNOW)
        g.box(-14, 14, 0, 2, -13, 0, SNOW); g.cut(-11, 11, 1, 2, -11, -2); g.box(-11, 11, 0, 1, -11, -2, ICE)
        g.box(-7, 2, 0, 1, -8, -7, ICEL); g.box(1, 8, 0, 1, -6, -5, ICEL)
        if v == 3:    # une partie coule encore
            g.box(-9, -6, 2, 17, -1, 0, WATER); g.box(-10, -5, 0, 1, -7, -2, DEEP)
    return build


def heart(v):
    """Phénomènes du froid : ce que la tempête a façonné."""
    def build(g):
        g.box(-15, 15, 0, 2, -13, 13, SNOW)
        if v == 1:    # arbre des tempêtes : toutes les branches couchées par le vent
            g.box(-5, 5, 0, 4, -4, 4, PALED)
            for i in range(4):
                g.box(-3 + i, 3 + i, 4 + i * 7, 11 + i * 7, -3, 3, PALE if i % 2 else PALED)
            for y, x1, z in ((13, 16, -3), (20, 20, 0), (27, 18, -2), (31, 13, 1)):
                g.box(2, x1, y, y + 3, z, z + 3, PALE); g.box(4, x1 + 1, y + 3, y + 5, z - 1, z + 4, SNOW); g.box(x1, x1 + 2, y - 1, y + 2, z, z + 2, FROST)
        elif v == 2:  # lac gelé, gerbe d'eau figée en plein élan
            g.cut(-13, 13, 1, 2, -11, 11); g.box(-13, 13, 0, 1, -11, 11, ICE); g.box(-9, 4, 0, 1, -7, -6, ICEL); g.box(-3, 10, 0, 1, 6, 7, ICEL)
            g.box(-5, 5, 1, 5, -5, 5, ICED); g.box(-3, 3, 5, 14, -3, 3, ICE)
            for x, z, y, h in ((-8, -2, 4, 9), (5, -2, 5, 10), (-2, -8, 4, 8), (-2, 5, 5, 11), (-6, 4, 8, 8), (4, -6, 9, 8)):
                g.box(x, x + 3, y, y + h, z, z + 3, ICE); g.box(x, x + 3, y + h, y + h + 2, z, z + 3, ICEL)
            g.box(-4, 4, 14, 18, -4, 4, ICEL); g.box(-1, 1, 18, 22, -1, 1, FROST)
        else:         # aiguille de roche, anneaux de neige tenus par le vent
            g.box(-7, 7, 2, 10, -6, 6, ROCKD); g.box(-5, 5, 10, 24, -4, 4, ROCK); g.box(-3, 4, 24, 36, -3, 3, ROCKL); g.box(-3, 4, 36, 39, -3, 3, SNOW); g.box(-7, 7, 10, 11, -6, 6, SNOW)
            for y, r in ((15, 11), (28, 9)):
                g.box(-r, r, y, y + 2, -r, -r + 2, SNOW); g.box(-r, r, y, y + 2, r - 2, r, SNOW); g.box(-r, -r + 2, y, y + 2, -r, r, SNOW); g.box(r - 2, r, y, y + 2, -r, r, SNOW)
                g.box(-2, 2, y, y + 2, -r, -r + 2, FROST)
    return build


# --- obstacles (échelle 0,5 : 2 briques par stud) ; sombres ou colorés sous la neige, pour se détacher de la piste --------
def o_rock(v):      # 9 studs (18 briques), 6 de profondeur (12), une voie
    def build(g):
        if v == 1:
            g.box(-8, 8, 0, 10, -6, 6, ROCKD); g.box(-6, 6, 10, 15, -5, 5, ROCK); g.box(-7, 7, 15, 18, -5, 5, SNOW); g.box(-8, -5, 10, 12, -6, 6, SNOW)
        elif v == 2:
            g.box(-8, 0, 0, 15, -5, 6, ROCKD); g.box(0, 8, 0, 11, -6, 5, ROCK); g.box(-8, 0, 15, 18, -5, 6, SNOW); g.box(0, 8, 11, 13, -6, 5, SNOW); g.box(-1, 1, 2, 11, 5, 6, ICE)
        else:
            g.box(-7, 7, 0, 6, -6, 6, ROCKD); g.box(-8, 8, 5, 14, -5, 5, ROCK); g.box(-8, 8, 14, 17, -5, 5, SNOW)
            for x, h in ((-7, 5), (-2, 7), (4, 4)):
                g.box(x, x + 2, 14 - h, 14, 5, 6, ICEL)
    return build


def o_pine(v):      # 15 studs (30 briques), 4 de profondeur (8)
    def build(g):
        g.box(-2, 2, 0, 5, -2, 2, BARKD); g.box(-5, 5, 0, 1, -4, 4, SNOWD)
        for i, w in enumerate(((8, 7, 5), (8, 6, 6), (7, 7, 4))[v - 1]):
            y, z = 4 + i * 8, 4 if i < 2 else 3
            g.box(-w, w, y, y + 5, -z, z, (PINED, PINE, PINEL)[i]); g.box(-w + 1, w - 1, y + 5, y + 8, -z + 1, z - 1, SNOW)
        g.box(-1, 1, 28, 30, -1, 1, FROST if v == 3 else SNOW)
    return build


def o_spire(v):     # 12 studs (24 briques), 5 de profondeur (10) : dent de roche et de glace
    def build(g):
        g.box(-8, 8, 0, 3, -5, 5, SNOWD)
        for x, z, h, w, c in (((-4, -3, 21, 7, ROCKD), (4, -1, 13, 4, ICED), (-8, 0, 10, 4, ROCK)), ((-8, -3, 14, 6, ICED), (-1, -4, 21, 6, ROCK), (5, 0, 9, 3, ROCKD)),
                              ((-7, -3, 19, 5, ROCK), (-2, 0, 12, 4, ICED), (2, -3, 21, 5, ROCKD)))[v - 1]:
            g.box(x, x + w, 0, h, z, z + w, c); g.box(x, x + w, h, h + (3 if c != ICED else 1), z, z + w, SNOW)
    return build


def o_stream(v, span):   # ruisseau à demi gelé : 1 stud au plus (2 briques), 5 de profondeur (10)
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 2, -5, -3, SNOW); g.box(-w, w, 0, 2, 3, 5, SNOW); g.box(-w, w, 0, 1, -3, 3, DEEP)
        for cx in xs:
            g.box(cx - 7, cx - 1 - v, 0, 2, 0, 3, ICE); g.box(cx + v, cx + 7, 0, 2, -3, -1, ICEL)
    return build


def o_log(v, span):      # tronc couché : 2,5 studs (5 briques), 4 de profondeur (8)
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 4, -3, 3, BARK); g.box(-w, w, 1, 3, -4, 4, BARKD); g.box(-w + 1, w - 1, 4, 5, -3, 2, SNOW)
        for cx in xs:
            if v == 1:
                g.box(cx - 5, cx - 3, 2, 4, 3, 4, BARKL); g.box(cx + 2, cx + 6, 3, 4, 3, 4, SNOW)
            elif v == 2:
                g.box(cx - 4, cx + 1, 0, 2, 3, 4, SNOW); g.box(cx + 4, cx + 5, 1, 4, 3, 4, ICEL)
            else:
                g.box(cx - 2, cx + 3, 1, 4, 3, 4, PINE); g.box(cx - 6, cx - 5, 2, 3, 3, 4, BERRY)
    return build


def o_ice(v, span):      # glace mince, toujours visible : 8 studs de profondeur (16)
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 1, -8, 8, ICEL)
        for cx in xs:
            for z, dx in (((-5, -2), (0, 1), (5, -1)), ((-6, 1), (-1, -2), (4, 2)), ((-4, 0), (2, -3), (6, 1)))[v - 1]:
                g.box(cx - 6 + dx, cx + 6 + dx, 1, 2, z, z + 1, ICED)
    return build


def o_branch(v, span):   # branche basse enneigée : dessous à 4 studs (8 briques ; collision à 3,6)
    def build(g):
        w, xs = lanes(span)
        for x0 in (-w - 1, w - 2):
            g.box(x0, x0 + 3, 0, 8, -4, 4, (BARKD, ROCKD, PALED)[v - 1])
        g.box(-w - 1, w + 1, 8, 12, -4, 4, (BARK, ROCK, PALE)[v - 1]); g.box(-w, w, 12, 15, -4, 4, SNOW)
        for cx in xs:
            if v == 1:
                g.box(cx - 6, cx + 5, 9, 14, 3, 5, PINE); g.box(cx - 4, cx + 3, 15, 17, -3, 3, SNOWD)
            elif v == 2:
                for dx, h in ((-6, 3), (-1, 4), (4, 2)):
                    g.box(cx + dx, cx + dx + 2, 12 - h, 12, 4, 5, ICEL)
            else:
                g.box(cx - 1, cx + 1, 9, 11, 4, 5, FROST); g.box(cx - 5, cx + 5, 15, 16, -2, 2, SNOWD)
    return build


def o_river(v, span):    # tronçon de rivière aux glaces brisées : 10 studs de long (20 briques) ; trois par obstacle
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 1, -10, 10, DEEP)
        for x0 in (-w - 1, w - 1):
            g.box(x0, x0 + 2, 0, 2, -10, 10, SNOW)
        for i, cx in enumerate(xs):
            for dx, z, a in ((-7, (v * 5 + i * 3) % 12 - 9, 6), (1, (v * 7 + i * 5 + 4) % 12 - 9, 5)):
                g.box(cx + dx, cx + dx + a, 0, 2, z, z + 6, ICE); g.box(cx + dx + 1, cx + dx + a - 1, 1, 2, z + 1, z + 5, ICEL)
    return build


def o_icicle(v):    # glaçons qui tombent : 7 studs (14 briques), pointes en bas
    def build(g):
        for x, z, y, h, w in (((-3, -3, 3, 11, 6), (3, 0, 6, 8, 3), (-6, -1, 7, 7, 3)), ((-5, -3, 4, 10, 5), (1, -2, 2, 12, 5)), ((-6, -4, 5, 9, 4), (-1, -3, 2, 12, 4), (3, 0, 6, 8, 4)))[v - 1]:
            g.box(x, x + w, y, y + h, z, z + w, ICED); g.box(x, x + 1, y, y + h, z + w - 1, z + w, ICEL); g.box(x + 1, x + w - 1, max(0, y - 3), y, z + 1, z + w - 1, ICEL)
            g.box(x, x + w, y + h - 2, y + h, z, z + w, SNOW)
    return build


def o_ball(v):      # boule de neige roulante : 7 studs (14 briques), branches et cailloux pris dedans
    def build(g):
        for r, y0, y1 in ((4, 0, 2), (6, 2, 4), (7, 4, 10), (6, 10, 12), (4, 12, 14)):
            c = SNOWD if y0 in (2, 10) else SNOW
            g.box(-r, r, y0, y1, -r + 1, r - 1, c); g.box(-r + 1, r - 1, y0, y1, -r, r, c)
        g.box(-5, 0, 8, 9, 6, 8, BARKD); g.box(2, 5, 4, 7, 5, 8, ROCKD); g.box(-8, -6, 4, 7, -2, 1, ROCK); g.box(6, 8, 7, 8, -4, 2, BARK); g.box(-1, 3, 5, 8, -8, -6, ROCKD)
        g.box(*((-2, 2), (1, 4), (-4, -1))[v - 1], 12, 14, -3, 2, PINE)
    return build


def o_burst(v):     # bouche de blizzard, partie toujours visible : trou dans la neige bordé de glace
    def build(g):
        g.box(-7, 7, 0, 2, -4, 4, SNOW); g.box(-5, 5, 0, 2, -3, 3, ICED); g.box(-3, 3, 0, 2, -2, 2, DEEP); g.box(-1, 1, 0, 2, -1, 1, FROST)
        if v == 1:
            g.box(-8, -5, 0, 4, -4, -1, ROCKD); g.box(5, 8, 0, 3, 1, 4, ROCK)
        elif v == 2:
            g.box(-8, -6, 0, 6, -4, -2, ICE); g.box(6, 8, 0, 5, -4, -2, ICE)
        else:
            g.box(-8, -5, 2, 4, 1, 4, SNOWD); g.box(5, 8, 0, 4, -4, -1, ROCKD)
    return build


if __name__ == '__main__':
    lines = ['--!strict', '-- GÉNÉRÉ par art/blender/snow_mountains_props.py : ne pas modifier à la main.',
             '-- Un prop voxel par entrée (même format que les VoxelProps du hub) : x et z centrés, y depuis le sol, avant = -Z.', 'local Props = {}']
    props = {'SnFar%d' % v: far(v) for v in range(1, 7)}
    for v in (1, 2, 3):
        for base, fn in dict(SnPine=pine, SnRock=rock, SnBush=bush, SnPlant=plant, SnGlacier=glacier, SnArch=arch, SnIcefall=icefall, SnHeart=heart,
                             SnowRock=o_rock, SnowPine=o_pine, SnowSpire=o_spire, IcicleFall=o_icicle, RollingSnowball=o_ball, SnowBurst=o_burst).items():
            props['%s%d' % (base, v)] = fn(v)
        for base, fn in dict(FrozenStream=o_stream, SnowLog=o_log, ThinIce=o_ice, SnowBranch=o_branch, IceRiver=o_river).items():
            for span in range(1, 6):
                props['%s%d_%d' % (base, v, span)] = fn(v, span)
    for name, fn in props.items():
        g = Grid()
        fn(g)
        rows, n = luau(name, g)
        lines += rows
        if '_' not in name or name.endswith('_5'):
            print(name, n, end=' | ')
    with open(OUT, 'w', encoding='utf8', newline='\n') as f:
        f.write('\n'.join(lines + ['return Props', '']))
