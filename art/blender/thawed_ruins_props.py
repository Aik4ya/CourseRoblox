# GREEDRUSH - ruines dégelées (zone 9) en voxel : décor, repères et obstacles, 3 versions de chaque modèle.
#   py art/blender/thawed_ruins_props.py [fichier]   -> src/shared/Run/Biomes/ThawedRuinsProps.luau
# Outils : voxel_kit.py (numpy seulement). Décor et repères à 1 stud par brique (avant -z vers la piste), obstacles à 0,5 ;
# le coureur arrive par +z. Cité oubliée : tours qui s'élargissent vers le haut, anneaux de pierre, emblème en carrés
# emboîtés. Aucun bloc lumineux (pas de magie ici), presque plus de glace.
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voxel_kit import Grid, lanes, luau  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'src', 'shared', 'Run', 'Biomes', 'ThawedRuinsProps.luau')

STONE, STONED, STONEL = 0xC8BEA8, 0x9C917E, 0xE4DCC8               # pierre ancienne
GREY, GREYD = 0x8E8C86, 0x66645F
OCHRE, OCHREL, RUST = 0xD0913C, 0xE8B45C, 0x9E5430                 # frises et emblèmes
BROWN, DARK = 0x6E5038, 0x3A2C22
GREEN, GREENL = 0x6E9A3C, 0x94BC54
ICE = 0xBFE0EC                                                     # derniers restes de glace, très rares
WATER = 0x6E9C92


def ring(g, r, y0, y1, w, c, cx=0, cz=0):
    g.box(cx - r, cx + r, y0, y1, cz - r, cz - r + w, c); g.box(cx - r, cx + r, y0, y1, cz + r - w, cz + r, c)
    g.box(cx - r, cx - r + w, y0, y1, cz - r + w, cz + r - w, c); g.box(cx + r - w, cx + r, y0, y1, cz - r + w, cz + r - w, c)


def emblem(g, x, y, z, r=3, z1=None):
    """Emblème de la cité, sur une face tournée vers -z : carrés emboîtés."""
    g.box(x - r, x + r, y - r, y + r, z - 1, z, OCHRE); g.box(x - r + 1, x + r - 1, y - r + 1, y + r - 1, z - 1, z, DARK)
    if r > 2:
        g.box(x - r + 2, x + r - 2, y - r + 2, y + r - 2, z - 1, z, OCHREL)


def flare(g, cx, cz, r, h, y=0, broken=False):
    """Tour qui s'élargit vers le haut, en trois étages ; brisée : le dernier étage est entamé."""
    a = h // 3
    g.box(cx - r, cx + r, y, y + a, cz - r, cz + r, STONED)
    g.box(cx - r - 1, cx + r + 1, y + a, y + 2 * a, cz - r - 1, cz + r + 1, STONE)
    g.box(cx - r - 2, cx + r + 2, y + 2 * a, y + h, cz - r - 2, cz + r + 2, STONEL)
    g.box(cx - r - 2, cx + r + 2, y + 2 * a, y + 2 * a + 2, cz - r - 2, cz + r + 2, OCHRE)
    if broken:
        g.cut(cx, cx + r + 2, y + h - a + 4, y + h, cz - r - 2, cz + r + 2); g.cut(cx - r, cx, y + h - 3, y + h, cz - r - 2, cz)
    else:
        g.box(cx - r - 3, cx + r + 3, y + h, y + h + 2, cz - r - 3, cz + r + 3, GREY)


# --- décor ----------------------------------------------------------------------------------------------------------
def house(v):
    """1 debout, 2 toit tombé, 3 effondrée."""
    def build(g):
        if v == 1:
            g.box(-8, 8, 0, 9, -6, 6, STONE); g.box(-9, 9, 9, 16, -7, 7, STONEL); g.box(-9, 9, 9, 11, -7, 7, OCHRE); g.box(-10, 10, 16, 18, -8, 8, GREY); g.box(-5, 5, 18, 21, -5, 5, RUST)
            g.box(-2, 2, 0, 7, -7, -6, DARK)
            for x in (-7, 4):
                g.box(x, x + 3, 12, 15, -8, -7, DARK)
            g.box(5, 8, 0, 2, -9, -7, GREEN)
        elif v == 2:
            g.box(-9, 9, 0, 9, -7, 7, STONE); g.box(-10, -5, 9, 16, -8, 8, STONEL); g.box(-5, 1, 9, 13, 4, 8, STONEL); g.box(-10, -5, 9, 11, -8, 8, OCHRE)
            g.box(-2, 3, 0, 8, -8, -7, DARK); g.box(5, 9, 8, 10, -6, 2, GREENL); g.box(4, 9, 0, 3, -11, -7, STONED)
        else:
            g.box(-9, 9, 0, 3, -7, 7, STONED); g.box(-9, -6, 3, 12, -7, 7, STONE); g.box(-6, 2, 3, 8, 4, 7, STONE); g.box(5, 9, 3, 6, -2, 7, STONE)
            g.box(-3, 4, 3, 5, -6, 1, GREY); g.box(0, 3, 3, 7, -5, -1, RUST); g.box(-5, -2, 3, 5, 0, 3, GREEN)
    return build


def tower(v):
    def build(g):
        g.box(-8, 8, 0, 2, -8, 8, GREYD)
        flare(g, 0, 0, (4, 5, 4)[v - 1], (33, 24, 27)[v - 1], 2, v != 1)
        emblem(g, 0, (19, 13, 15)[v - 1], (-5, -6, -5)[v - 1])
        if v == 2:
            g.box(5, 10, 0, 4, -9, -4, STONE); g.box(-9, -6, 2, 4, -9, -6, GREEN)
        elif v == 3:
            g.box(-10, -5, 0, 5, -9, -5, STONEL); g.box(3, 5, 13, 22, -7, -6, GREEN)
    return build


def far(v):
    """Lointain, en quelques blocs : 1 à 3 tours, 4 à 6 quartiers en terrasses."""
    def build(g):
        if v <= 3:
            r, h = ((4, 22), (5, 16), (4, 12))[v - 1]
            g.box(-r, r, 0, h // 2, -r, r, STONED); g.box(-r - 2, r + 2, h // 2, h, -r - 2, r + 2, STONE)
            if v != 3:
                g.box(-r - 2, 1, h, h + 6, -r - 2, r + 2, STONEL)
        else:
            a, b = ((16, 12), (12, 16), (18, 9))[v - 4]
            g.box(-a, a, 0, b, -10, 10, STONED); g.box(-a + 4, a - 3, b, 2 * b, -7, 10, STONE); g.box(-a + 8, a - 9, 2 * b, 3 * b, -4, 8, STONEL); g.box(a - 9, a - 4, 2 * b, 2 * b + 5, -4, 6, STONEL)
            g.box(-a + 4, a - 3, 2 * b - 2, 2 * b, -8, -7, OCHRE)
    return build


def bit(v):
    """Petits vestiges du bord de l'avenue."""
    def build(g):
        if v == 1:     # socle et colonne brisée
            g.box(-3, 3, 0, 2, -3, 3, GREY); g.box(-2, 2, 2, 8, -2, 2, STONE); g.box(-2, 0, 8, 11, -2, 2, STONE); g.box(3, 6, 0, 2, -2, 1, STONED)
        elif v == 2:   # urne et touffe d'herbe
            g.box(-2, 2, 0, 2, -2, 2, RUST); g.box(-3, 3, 2, 6, -3, 3, OCHRE); g.box(-2, 2, 6, 8, -2, 2, RUST); g.box(3, 5, 0, 3, 0, 2, GREEN)
        else:          # borne à emblème
            g.box(-3, 3, 0, 3, -2, 2, STONED); g.box(-4, 4, 3, 10, -2, 2, STONE); emblem(g, 0, 7, -2, 2)
    return build


def grass(v):
    """Végétation légère, entre les pierres."""
    def build(g):
        if v == 1:
            g.box(-4, 3, 0, 1, -3, 3, STONED); g.box(-3, -1, 1, 4, -2, 0, GREEN); g.box(1, 2, 1, 3, 0, 2, GREENL)
        elif v == 2:
            g.box(-3, 3, 0, 3, -3, 3, GREEN); g.box(-2, 2, 3, 5, -2, 2, GREENL)
        else:
            g.box(-5, 0, 0, 3, -3, 2, STONE); g.box(0, 4, 0, 2, -1, 3, GREYD); g.box(-1, 1, 0, 4, 2, 4, GREEN)
    return build


# --- repères au-dessus de la piste : pieds hors du couloir (|x| >= 34), rien sous 34 studs au-dessus (Jetpack à 28) ------
def arch(v):
    def build(g):
        for s in (-1, 1):
            def b(x0, x1, *r):
                g.box(*((x0, x1) if s > 0 else (-x1, -x0)), *r)
            if v == 1:     # anneau de pierre géant, brisé à droite
                b(33 + 1, 54, 0, 4, -10, 10, GREYD); b(38, 50, 4, 14, -6, 6, STONED); b(42, 54, 12, 40, -6, 6, STONE); b(34, 48, 38, 54, -6, 6, STONEL); b(18, 38, 50, 64, -6, 6, STONE); b(0, 20, 58, 68, -6, 6, STONEL)
                for z0, z1 in ((6, 7), (-7, -6)):
                    b(46, 50, 16, 36, z0, z1, OCHRE); b(38, 44, 42, 50, z0, z1, RUST); b(22, 34, 55, 59, z0, z1, OCHRE); b(4, 14, 61, 65, z0, z1, RUST)
            elif v == 2:   # aqueduc
                for x in (34, 50):
                    b(x, x + 9, 0, 36, -6, 6, STONE); b(x - (0 if x == 34 else 1), x + 10, 0, 4, -7, 7, GREYD); b(x, x + 9, 20, 22, -7, 7, OCHRE)
                b(34, 60, 36, 42, -7, 7, STONED); b(22, 34, 38, 44, -6, 6, STONE); b(0, 24, 42, 46, -6, 6, STONEL); b(24, 60, 42, 46, -6, 6, STONEL)
            else:          # tours jumelles ; le pont ne tient plus que d'un côté
                b(34, 54, 0, 4, -10, 10, GREYD)
        if v == 1:
            g.cut(14, 30, 48, 70, -8, 8); g.box(30, 33, 50, 54, -5, 3, STONED); g.box(10, 14, 58, 63, -6, 2, STONED)
            g.box(54, 62, 0, 7, -6, 4, STONEL); g.box(56, 60, 0, 4, 4, 9, STONE)
        elif v == 2:
            g.box(-60, -16, 46, 50, 4, 6, STONE); g.box(-60, -30, 46, 50, -6, -4, STONE); g.box(8, 40, 46, 50, 4, 6, STONE); g.box(22, 60, 46, 49, -6, -4, STONE)
            g.box(-12, 4, 46, 47, -3, 3, GREEN); g.box(-5, -2, 37, 42, 6, 7, GREEN); g.box(16, 18, 35, 42, 6, 7, GREENL)
        else:
            for s, h in ((-1, 66), (1, 42)):
                flare(g, s * 44, 0, 7, h, 4, s > 0)
                emblem(g, s * 44, h // 2 + 2, -8, 4); g.box(s * 44 - 3, s * 44 + 3, h // 2, h // 2 + 6, 8, 9, OCHRE)
            g.box(-35, 2, 42, 47, -5, 5, STONED); g.box(2, 7, 44, 47, -5, 2, STONED); g.box(-35, -4, 47, 49, 3, 5, STONE); g.box(-35, -14, 47, 49, -5, -3, STONE)
            g.box(-35, -24, 38, 42, -4, 4, STONE); g.box(30, 35, 38, 43, -4, 4, STONED)
    return build


# --- repères de bord de piste -------------------------------------------------------------------------------------------
def temple(v):
    def build(g):
        g.box(-24, 24, 0, 3, -4, 18, GREYD); g.box(-8, 8, 0, 2, -10, -4, GREY)
        if v == 1:      # grand temple évasé, encore debout
            g.box(-16, 16, 3, 16, 2, 18, STONED); g.box(-19, 19, 16, 30, 0, 18, STONE); g.box(-22, 22, 30, 42, -2, 18, STONEL); g.box(-22, 22, 30, 32, -3, -2, OCHRE); g.box(-23, 23, 42, 45, -3, 18, GREY)
            g.box(-12, 12, 45, 51, 2, 16, RUST); g.box(-6, 6, 51, 56, 5, 13, OCHRE)
            g.box(-4, 4, 3, 14, 1, 2, DARK); emblem(g, 0, 23, 0, 5); emblem(g, -14, 37, -2); emblem(g, 14, 37, -2)
        elif v == 2:    # moitié gauche debout, moitié droite tombée
            g.box(-22, 0, 3, 34, 4, 18, STONE); g.box(0, 8, 3, 22, 8, 18, STONE); g.box(8, 18, 3, 11, 10, 18, STONED); g.box(-23, -4, 34, 40, 2, 18, STONEL); g.box(-23, -4, 34, 36, 1, 2, OCHRE)
            for x, h in ((-21, 34), (-13, 34), (-5, 26), (5, 14), (14, 8)):
                g.box(x, x + 4, 3, h, -2, 2, STONEL)
            g.box(-17, -8, 3, 16, 3, 4, DARK); g.box(6, 13, 3, 7, 2, 8, STONEL); g.box(15, 22, 3, 6, 4, 9, RUST); g.box(8, 14, 11, 13, 11, 17, GREENL)
        else:           # grande tour ouverte, étages visibles
            g.box(-13, 13, 3, 20, 0, 18, STONED); g.box(-15, 15, 20, 38, -2, 18, STONE); g.box(-17, 17, 38, 62, -4, 18, STONEL); g.box(-17, 17, 38, 40, -5, -4, OCHRE)
            g.cut(1, 17, 46, 62, -4, 18); g.cut(-10, 1, 56, 62, -4, 10); g.cut(5, 15, 26, 36, -2, 10); g.box(5, 15, 26, 27, -2, 10, BROWN); g.box(5, 15, 27, 36, 9, 10, DARK)
            g.box(-4, 4, 3, 14, -1, 0, DARK); emblem(g, -7, 30, -2, 4); g.box(15, 23, 3, 8, 2, 10, STONEL); g.box(17, 22, 8, 11, 4, 8, STONE); g.box(3, 12, 46, 48, 2, 12, GREEN)
    return build


def heart(v):
    """Ce qu'il reste de ce peuple."""
    def build(g):
        g.box(-15, 15, 0, 2, -13, 13, STONED)
        if v == 1:      # tête de statue géante, à demi enterrée
            g.box(-9, 9, 2, 20, -6, 8, STONE); g.box(-11, 11, 20, 24, -8, 9, OCHRE); g.box(-8, 5, 24, 28, -5, 6, STONEL); g.box(-9, 9, 13, 16, -8, -6, STONEL)
            for x in (-7, 3):
                g.box(x, x + 4, 9, 13, -7, -6, DARK)
            g.box(-2, 2, 5, 14, -9, -6, STONEL); g.box(-11, -9, 6, 14, -2, 3, STONED); g.box(9, 11, 6, 14, -2, 3, STONED); g.box(6, 13, 2, 5, -11, -7, GREY); g.box(-13, -9, 2, 4, -10, -6, GREEN)
        elif v == 2:    # mécanisme astronomique en pierre, arrêté
            g.box(-8, 8, 2, 6, -8, 8, GREY); g.box(-3, 3, 6, 12, -3, 3, STONED)
            for x0, x1, y0, y1 in ((-14, -10, 12, 36), (10, 14, 12, 36), (-10, 10, 8, 12), (-10, 4, 36, 40)):
                g.box(x0, x1, y0, y1, -2, 2, STONE)
            g.box(-10, 10, 23, 25, -10, -7, OCHRE); g.box(-10, 10, 23, 25, 7, 10, OCHRE); g.box(-10, -7, 23, 25, -7, 7, OCHRE); g.box(7, 10, 23, 25, -7, 7, OCHRE)
            g.box(-1, 1, 12, 20, -1, 1, BROWN); g.box(-4, 4, 20, 28, -4, 4, RUST); g.box(6, 13, 2, 6, 8, 12, STONE)
        else:           # place à gradins, bassin de fonte, dernier reste de glace
            for i in range(4):
                g.box(-14 + i, 14 - i, 2, 11 - i * 2, 11 - i * 3, 13 - i * 3 + 1, STONE if i % 2 else STONEL)
            ring(g, 6, 2, 4, 1, GREY, 0, -5); g.box(-5, 5, 2, 3, -10, 0, WATER); g.box(-13, -10, 2, 14, -11, -8, STONE); g.box(10, 13, 2, 8, -11, -8, STONE)
            g.box(-14, -9, 14, 16, -12, -7, OCHRE); g.box(11, 14, 2, 4, 4, 7, ICE); g.box(-14, -12, 2, 5, 0, 3, GREEN)
    return build


# --- obstacles (échelle 0,5) ; pierre claire sur les pavés bruns ------------------------------------------------------------
def o_column(v):    # colonne brisée : 9 studs (18 briques), 6 de profondeur (12), une voie
    def build(g):
        g.box(-8, 8, 0, 3, -6, 6, GREY); g.box(-6, 6, 3, 13, -5, 5, STONE); g.box(-6, 6, 8, 10, -6, 6, OCHRE)
        g.box(*((-6, 1), (-1, 6), (-4, 4))[v - 1], 13, 18, -5, 5, STONEL); g.box(*((1, 6), (-6, -1), (4, 6))[v - 1], 13, 15, -5, 2, STONEL)
        if v == 2:
            g.box(4, 8, 3, 6, 3, 6, GREEN)
    return build


def o_statue(v):    # statue du peuple oublié : 15 studs (30 briques), 4 de profondeur (8)
    def build(g):
        g.box(-7, 7, 0, 4, -4, 4, GREY); g.box(-4, 4, 4, 12, -2, 2, STONED); g.box(-6, 6, 12, 20, -3, 3, STONE); g.box(-8, 8, 16, 21, -3, 3, STONEL); g.box(-2, 2, 13, 17, 3, 4, OCHRE)
        if v != 2:
            g.box(-5, 5, 21, 27, -4, 3, STONE); g.box(-6, 6, 26, 28, -4, 4, OCHRE); g.box(-4, 4, 28, 30, -3, 3, STONEL)
            for x in (-4, 2):
                g.box(x, x + 2, 23, 25, 3, 4, DARK)
        else:          # tête tombée, il reste la coiffe
            g.box(-4, 3, 21, 24, -3, 3, STONED); g.box(-4, 0, 24, 30, -3, 2, STONE)
        g.box(*((-8, -6, 8, 16), (6, 8, 8, 16), (-8, -6, 10, 16))[v - 1], -2, 2, STONED)
        if v == 3:
            g.box(5, 8, 4, 16, -1, 4, STONED); g.box(5, 7, 4, 6, 2, 4, GREEN)
    return build


def o_stele(v):     # tourelle évasée : 12 studs (24 briques), 5 de profondeur (10)
    def build(g):
        g.box(-5, 5, 0, 8, -3, 3, STONED); g.box(-6, 6, 8, 15, -4, 4, STONE); g.box(-8, 8, 15, 21, -5, 5, STONEL); g.box(-8, 8, 15, 17, -5, 5, (OCHRE, RUST, OCHRE)[v - 1])
        g.box(-2, 2, 9, 13, 4, 5, DARK); g.box(-1, 1, 10, 12, 4, 5, OCHREL)
        for x0, x1 in (((-8, -3), (3, 8)), ((-8, 2),), ((-2, 8),))[v - 1]:
            g.box(x0, x1, 21, 24, -5, 5, STONEL)
        g.box(*((4, 7), (-7, -4), (4, 8))[v - 1], 0, 3, 1, 5, GREY)
    return build


def o_gutter(v, span):   # caniveau d'eau de fonte : 1 stud au plus (2 briques), 5 de profondeur (10)
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 2, -5, -3, STONEL); g.box(-w, w, 0, 2, 3, 5, STONEL); g.box(-w, w, 0, 1, -3, 3, WATER)
        for cx in xs:
            g.box(cx - 5 + v, cx - 1 + v, 1, 2, 3, 5, OCHRE); g.box(cx + 4, cx + 6, 1, 2, -2, 0, GREEN)
    return build


def o_drum(v, span):     # colonne couchée : 2,5 studs (5 briques), 4 de profondeur (8)
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 5, -3, 3, STONE); g.box(-w, w, 1, 4, -4, 4, STONEL)
        for i, cx in enumerate(xs):
            g.box(cx - 8 + v * 2, cx - 6 + v * 2, 0, 5, -4, 4, OCHRE if (i + v) % 2 else RUST); g.box(cx + 4, cx + 5, 0, 5, -4, 4, GREYD)
    return build


def o_paving(v, span):   # pavés fendus, toujours visibles : 8 studs de profondeur (16)
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 1, -8, 8, STONE)
        for cx in xs:
            for z, dx in (((-5, -2), (0, 1), (5, -1)), ((-6, 1), (-1, -2), (4, 2)), ((-4, 0), (2, -3), (6, 1)))[v - 1]:
                g.box(cx - 6 + dx, cx + 6 + dx, 1, 2, z, z + 1, DARK)
    return build


def o_lintel(v, span):   # portique bas : dessous à 4 studs (8 briques ; collision à 3,6)
    def build(g):
        w, xs = lanes(span)
        for x0 in (-w - 1, w - 2):
            g.box(x0, x0 + 3, 0, 8, -4, 4, STONED)
        g.box(-w - 1, w + 1, 8, 13, -4, 4, STONE); g.box(-w - 1, w + 1, 13, 15, -5, 5, OCHRE)
        for i, cx in enumerate(xs):
            g.box(cx - 2, cx + 2, 9, 12, 4, 5, DARK); g.box(cx - 1, cx + 1, 10, 11, 4, 5, OCHREL)
            if (i + v) % 2:
                g.box(cx - 5, cx + 5, 15, 17, -4, 3, STONEL)
            elif v == 3:
                g.box(cx + 3, cx + 6, 15, 17, -2, 2, GREEN)
    return build


def o_pit(v, span):      # tronçon de rue effondrée : 10 studs de long (20 briques) ; trois par obstacle
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 1, -10, 10, DARK)
        for x0 in (-w - 1, w - 1):
            g.box(x0, x0 + 2, 0, 2, -10, 10, STONEL)
        for i, cx in enumerate(xs):
            z = (v * 5 + i * 7) % 12 - 9
            g.box(cx - 6, cx - 2, 0, 2, z, z + 5, GREYD); g.box(cx + 2, cx + 5, 0, 2, -z - 5, -z - 1, BROWN)
    return build


def o_keystone(v):  # chapiteau qui tombe : 7 studs (14 briques)
    def build(g):
        g.box(-4, 4, 0, 4, -4, 4, STONED); g.box(-6, 6, 4, 8, -5, 5, STONE); g.box(-8, 8, 8, 12, -7, 7, STONEL); g.box(-8, 8, 8, 9, -7, 7, (OCHRE, RUST, OCHREL)[v - 1])
        g.box(*((-8, 2), (-3, 8), (-5, 5))[v - 1], 12, 14, -6, 6, GREY)
    return build


def o_sphere(v):    # sphère de pierre gravée, roulante : 7 studs (14 briques)
    def build(g):
        for r, y0, y1 in ((4, 0, 2), (6, 2, 4), (7, 4, 10), (6, 10, 12), (4, 12, 14)):
            c = STONED if y0 in (2, 10) else STONE
            g.box(-r, r, y0, y1, -r + 1, r - 1, c); g.box(-r + 1, r - 1, y0, y1, -r, r, c)
        for z0, z1 in ((6, 8), (-8, -6)):
            g.box(-4, 4, 3, 11, z0, z1, OCHRE); g.box(-3, 3, 4, 10, z0, z1, DARK); g.box(-1, 1, 6, 8, z0, z1, OCHREL)
        g.box(-8, -6, 5, 9, -2, 2, RUST); g.box(6, 8, 5, 9, -2, 2, RUST); g.box(*((-3, 0), (0, 3), (-1, 2))[v - 1], 12, 14, -4, 1, GREYD)
    return build


def o_piston(v):    # dalle à pilier, partie toujours visible : le pilier sort du sol
    def build(g):
        g.box(-8, 8, 0, 1, -5, 5, STONEL); g.box(-6, 6, 0, 2, -4, 4, RUST); g.box(-5, 5, 0, 2, -3, 3, DARK); g.box(-4, 4, 0, 2, -2, 2, OCHRE)
        for x, h in (((-8, 4), (6, 3)), ((-8, 3), (6, 5)), ((-8, 2), (6, 4)))[v - 1]:
            g.box(x, x + 2, 0, h, -5, -2, STONE); g.box(x, x + 2, 0, 2, 2, 5, GREY)
    return build


# Dimensions à ne pas dépasser (briques) : demi-largeur, hauteur, demi-profondeur.
LIMITS = dict(BrokenColumn=(9, 18, 6), ForgottenStatue=(9, 30, 4), FlaredStele=(9, 24, 5), FallingKeystone=(9, 14, 8), RollingSphere=(9, 14, 8), StonePiston=(9, 8, 5),
              MeltGutter=(99, 2, 5), FallenColumn=(99, 5, 4), CrackedPaving=(99, 2, 8), SunkenStreet=(99, 2, 10))


def check(name, ops):
    base = name.split('_')[0].rstrip('123456')
    for x0, x1, y0, y1, z0, z1, c in ops:
        if base == 'RuArch':
            assert y0 >= 34 or x0 >= 34 or x1 <= -34, (name, x0, x1, y0)
        elif base in LIMITS:
            mx, my, mz = LIMITS[base]
            assert max(-x0, x1) <= mx and y1 <= my and max(-z0, z1) <= mz, (name, x0, x1, y0, y1, z0, z1)


if __name__ == '__main__':
    lines = ['--!strict', '-- GÉNÉRÉ par art/blender/thawed_ruins_props.py : ne pas modifier à la main.',
             '-- Un prop voxel par entrée (même format que les VoxelProps du hub) : x et z centrés, y depuis le sol, avant = -Z.', 'local Props = {}']
    props = {'RuFar%d' % v: far(v) for v in range(1, 7)}
    for v in (1, 2, 3):
        for base, fn in dict(RuHouse=house, RuTower=tower, RuBit=bit, RuGrass=grass, RuArch=arch, RuTemple=temple, RuHeart=heart,
                             BrokenColumn=o_column, ForgottenStatue=o_statue, FlaredStele=o_stele, FallingKeystone=o_keystone, RollingSphere=o_sphere, StonePiston=o_piston).items():
            props['%s%d' % (base, v)] = fn(v)
        for base, fn in dict(MeltGutter=o_gutter, FallenColumn=o_drum, CrackedPaving=o_paving, BrokenLintel=o_lintel, SunkenStreet=o_pit).items():
            for span in range(1, 6):
                props['%s%d_%d' % (base, v, span)] = fn(v, span)
    for name, fn in props.items():
        g = Grid()
        fn(g)
        check(name, g.ops)
        rows, n = luau(name, g)
        lines += rows
        if '_' not in name or name.endswith('_5'):
            print(name, n, end=' | ')
    with open(sys.argv[1] if len(sys.argv) > 1 else OUT, 'w', encoding='utf8', newline='\n') as f:
        f.write('\n'.join(lines + ['return Props', '']))
