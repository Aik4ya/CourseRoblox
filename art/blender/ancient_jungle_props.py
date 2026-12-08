# GREEDRUSH - jungle antique (zone 10) en voxel : décor, repères et obstacles, 3 versions de chaque modèle.
#   py art/blender/ancient_jungle_props.py [fichier]   -> src/shared/Run/Biomes/AncientJungleProps.luau
# Outils : voxel_kit.py (numpy seulement). Décor et repères à 1 stud par brique (avant -z vers la piste), obstacles à 0,5 ;
# le coureur arrive par +z. Temples à degrés et masques de pierre engloutis par la jungle. Aucun bloc lumineux.
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voxel_kit import Grid, lanes, luau  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'src', 'shared', 'Run', 'Biomes', 'AncientJungleProps.luau')

LEAF, LEAFD, LEAFL = 0x2E9E3E, 0x1A6E34, 0x7ED04A                  # feuillage : vert intense, profond, clair
BARK, BARKD, BARKL = 0x7A5234, 0x573A26, 0xA0724A
STONE, STONED, STONEL = 0x948A78, 0x6C6456, 0xB8AE98
PAINT, DARK = 0xB0523A, 0x2A2A20                                   # restes de peinture rouge des temples
RED, ORANGE, YELLOW, PINK, PURPLE = 0xE23A34, 0xF58A24, 0xFCD038, 0xF2649C, 0x8A4CB8
WATER, MUD = 0x3E7A5C, 0x5E4630


def vines(g, xs, top, z0, z1):
    """Lianes : (x, longueur)."""
    for x, h in xs:
        g.box(x, x + 1, top - h, top, z0, z1, LEAF if h % 2 else LEAFL)


def mask(g, x, y, z, s=1):
    """Masque de pierre, face tournée vers -z : yeux carrés, dents."""
    g.box(x - 6 * s, x + 6 * s, y, y + 11 * s, z - 2 * s, z, STONEL); g.box(x - 7 * s, x + 7 * s, y + 9 * s, y + 12 * s, z - 3 * s, z, PAINT)
    for k in (-4, 2):
        g.box(x + k * s, x + (k + 2) * s, y + 6 * s, y + 8 * s, z - 2 * s - 1, z - 2 * s, DARK)
    g.box(x - 4 * s, x + 4 * s, y + s, y + 3 * s, z - 2 * s - 1, z - 2 * s, DARK)
    g.box(x - 1 * s, x + 1 * s, y + 4 * s, y + 7 * s, z - 3 * s, z - 2 * s, STONE)


def steps(g, levels, cz=0, c=(STONED, STONE)):
    """Pyramide à degrés : (demi-largeur, demi-profondeur, hauteur)."""
    y = 0
    for i, (w, d, h) in enumerate(levels):
        g.box(-w, w, y, y + h, cz - d, cz + d, c[i % 2]); g.box(-w, w, y + h - 1, y + h, cz - d, cz + d, STONEL if i % 2 else LEAF)
        y += h
    return y


# --- décor ----------------------------------------------------------------------------------------------------------
def tree(v):
    def build(g):
        if v == 1:     # géant à contreforts, couronne étagée
            g.box(-6, 6, 0, 4, -1, 1, BARKD); g.box(-1, 1, 0, 4, -6, 6, BARKD); g.box(-2, 2, 0, 22, -2, 2, BARK)
            g.box(-10, 10, 22, 27, -9, 9, LEAFD); g.box(-8, 7, 27, 31, -7, 7, LEAF); g.box(-4, 5, 31, 34, -4, 4, LEAFL); vines(g, ((-9, 9), (8, 12)), 22, -8, -7)
        elif v == 2:   # palmier penché
            for i in range(3):
                g.box(-2 + i * 2, 1 + i * 2, i * 8, i * 8 + 8, -1, 2, BARKL if i % 2 else BARK)
            g.box(0, 7, 24, 25, -2, 3, LEAFD); g.box(-9, 16, 25, 27, 0, 2, LEAF); g.box(3, 5, 25, 27, -11, 12, LEAF); g.box(-11, -8, 22, 25, 0, 2, LEAFL); g.box(15, 18, 22, 25, 0, 2, LEAFL)
            g.box(1, 4, 21, 24, -3, -1, ORANGE)
        else:          # silhouette étrange : tronc double, trois boules de feuillage
            g.box(-5, -2, 0, 16, -1, 2, BARKL); g.box(2, 5, 0, 22, -2, 1, BARKL); g.box(-2, 2, 7, 9, -1, 1, BARK)
            g.box(-10, -1, 16, 23, -5, 5, LEAFL); g.box(-1, 10, 22, 30, -6, 5, LEAF); g.box(3, 7, 30, 33, -2, 2, PINK); g.box(-7, -3, 23, 25, -2, 2, PINK)
    return build


def far(v):
    """Lointain, en quelques blocs : 1 à 3 cimes, 4 à 6 pyramides au-dessus de la jungle."""
    def build(g):
        if v <= 3:
            w, h = ((11, 9), (9, 13), (13, 7))[v - 1]
            g.box(-w, w, 0, h, -w + 1, w - 1, LEAFD); g.box(-w + 3, w - 2, h, h + 5, -w + 3, w - 3, LEAF); g.box(-w + 6, w - 5, h + 5, h + 8, -3, 3, LEAFL)
        else:
            a, n = ((19, 4), (23, 5), (22, 3))[v - 4]
            for i in range(n):
                w = a - i * 4
                g.box(-w, w, i * 8, i * 8 + 8, -w + 3, w - 3, STONE if i % 2 else STONED); g.box(-3, 3, i * 8, i * 8 + 8, -w + 1, -w + 3, STONEL)
            g.box(-4, 4, n * 8, n * 8 + 7, -3, 4, PAINT); g.box(-a, -4, 8, 11, -a + 3, -a + 7, LEAF); g.box(4, a - 5, 16, 18, -a + 7, -a + 11, LEAFD)
    return build


def plant(v):
    """Grandes plantes tropicales."""
    def build(g):
        if v == 1:     # bananier
            g.box(-1, 1, 0, 7, -1, 1, LEAFL); g.box(-7, -1, 6, 8, -1, 2, LEAF); g.box(1, 7, 8, 10, -2, 1, LEAF); g.box(-2, 1, 9, 11, -7, 0, LEAFL); g.box(-1, 2, 5, 7, 1, 6, LEAFD)
        elif v == 2:   # fleur à étages
            g.box(-1, 1, 0, 9, -1, 1, LEAFD); g.box(-4, 4, 1, 2, -2, 2, LEAF); g.box(-4, 4, 9, 11, -4, 4, RED); g.box(-2, 2, 11, 14, -2, 2, ORANGE); g.box(-1, 1, 14, 16, -1, 1, YELLOW)
        else:          # crosse étrange, fruits violets
            g.box(-1, 1, 0, 12, -1, 1, LEAF); g.box(1, 6, 10, 12, -1, 1, LEAF); g.box(4, 7, 6, 10, -2, 1, PURPLE); g.box(-5, -1, 5, 6, -2, 2, LEAFL); g.box(-6, -3, 2, 5, -2, 1, PURPLE)
    return build


def bush(v):
    def build(g):
        if v == 1:
            g.box(-4, 4, 0, 4, -3, 3, LEAFD); g.box(-3, 2, 4, 6, -2, 2, LEAF); g.box(1, 3, 4, 5, -3, -1, RED)
        elif v == 2:
            g.box(-3, 4, 0, 5, -3, 3, LEAF); g.box(-5, -1, 0, 3, -4, 1, LEAFL); g.box(0, 2, 5, 6, -1, 1, YELLOW)
        else:          # racines et fougère
            g.box(-6, 5, 0, 2, 0, 2, BARKD); g.box(-1, 1, 0, 3, -4, 4, BARK); g.box(1, 4, 0, 5, -3, 0, LEAFL)
    return build


def ruin(v):
    """Petits vestiges pris par la végétation."""
    def build(g):
        if v == 1:     # pilier et lianes
            g.box(-4, 4, 0, 3, -4, 4, STONED); g.box(-3, 3, 3, 15, -3, 3, STONE); g.box(-4, 4, 15, 18, -4, 4, STONEL); g.box(-4, 2, 18, 20, -3, 4, LEAF); vines(g, ((-3, 9), (1, 6)), 15, -4, -3)
        elif v == 2:   # masque tombé
            g.box(-8, 8, 0, 2, -4, 4, LEAFD); mask(g, 0, 1, 3); g.box(4, 7, 10, 14, 0, 3, LEAFL)
        else:          # morceau d'escalier
            for i in range(4):
                g.box(-6, 6, i * 3, i * 3 + 3, -5 + i * 3, 7, STONEL if i % 2 else STONE)
            g.box(-7, -5, 0, 14, 0, 2, BARK); g.box(-7, 3, 12, 14, 0, 3, BARK); g.box(3, 6, 3, 5, -4, 0, LEAF)
    return build


# --- repères au-dessus de la piste : pieds hors du couloir (|x| >= 34), rien sous 34 studs au-dessus (Jetpack à 28) ------
def arch(v):
    def build(g):
        for s in (-1, 1):
            def b(x0, x1, *r):
                g.box(*((x0, x1) if s > 0 else (-x1, -x0)), *r)
            if v == 1:     # deux arbres géants, voûte de feuillage et lianes
                b(40, 48, 0, 44, -4, 4, BARK); b(35, 56, 0, 5, -2, 2, BARKD); b(42, 46, 0, 6, -10, 10, BARKD); b(37, 41, 5, 12, -2, 2, BARKD); b(44, 45, 6, 40, 4, 5, BARKL)
                b(34, 60, 38, 46, -12, 12, LEAFD); b(22, 56, 46, 54, -11, 11, LEAF); b(12, 34, 48, 56, -9, 9, LEAFD); b(0, 16, 50, 57, -8, 8, LEAF); b(26, 48, 54, 59, -7, 7, LEAFL)
                b(24, 36, 42, 46, -2, 2, BARK); b(30, 33, 54, 57, 8, 11, RED); b(14, 17, 56, 58, 3, 6, ORANGE)
            elif v == 2:   # porte du temple, engloutie
                b(34, 54, 0, 6, -10, 10, STONED); b(35, 53, 6, 22, -8, 8, STONE); b(36, 51, 22, 40, -7, 7, STONEL); b(35, 53, 20, 22, -9, 9, LEAF); b(26, 52, 40, 47, -7, 7, STONE); b(0, 28, 43, 49, -6, 6, STONED)
                b(38, 48, 47, 54, -5, 5, STONE); b(40, 46, 54, 60, -3, 3, PAINT); b(49, 52, 0, 44, 6, 9, BARK); b(30, 52, 47, 49, 2, 8, BARK); b(10, 34, 49, 52, -4, 5, LEAF)
                for z0, z1 in ((8, 9), (-9, -8)):
                    b(40, 47, 8, 18, z0, z1, PAINT); b(42, 45, 11, 15, z0, z1, DARK)
            else:          # pont entre deux pyramides
                b(34, 62, 0, 12, -16, 16, STONED); b(38, 62, 12, 24, -13, 13, STONE); b(42, 62, 24, 36, -10, 10, STONED); b(34, 62, 11, 12, -16, 16, LEAF); b(38, 62, 23, 24, -13, 13, STONEL)
                b(30, 62, 36, 42, -6, 6, STONE); b(0, 32, 38, 42, -5, 5, STONEL); b(46, 58, 42, 52, -5, 5, STONE); b(45, 59, 52, 55, -6, 6, PAINT); b(48, 56, 55, 59, -4, 4, LEAF)
                b(6, 24, 42, 44, 3, 5, STONE); b(20, 30, 42, 44, -5, -3, STONE)
        if v == 1:
            vines(g, ((-24, 7), (-13, 9), (-4, 12), (7, 8), (19, 11), (28, 6)), 49, 2, 3)
        elif v == 2:
            g.box(-10, 10, 49, 52, -6, 6, STONE); mask(g, 0, 52, -3, 1); g.box(-6, 6, 52, 63, -3, 3, STONE); g.box(-7, 7, 61, 64, 3, 5, PAINT)
            for x in (-4, 2):
                g.box(x, x + 2, 58, 60, 3, 4, DARK)
            g.box(-4, 4, 53, 55, 3, 4, DARK); vines(g, ((-22, 8), (-15, 5), (12, 9), (24, 6)), 43, 5, 6)
        else:
            g.box(-14, 2, 42, 44, -4, 3, LEAF); g.box(33 + 1, 38, 12, 40, 8, 11, BARK); g.box(34, 60, 24, 27, 10, 13, BARK); vines(g, ((-18, 4), (-8, 3), (5, 4), (14, 3)), 38, 4, 5)
    return build


# --- repères de bord de piste -------------------------------------------------------------------------------------------
def temple(v):
    def build(g):
        if v == 1:      # grande pyramide et son escalier
            y = steps(g, ((24, 14, 10), (20, 12, 10), (16, 10, 10), (12, 8, 10)), 6)
            for i in range(10):
                g.box(-5, 5, 0, 4 + i * 4, -13 + i, -8 + i, STONEL if i % 2 else STONE)
            g.box(-7, 7, y, y + 10, 2, 12, STONE); g.box(-3, 3, y, y + 7, 1, 2, DARK); g.box(-9, 9, y + 10, y + 14, 0, 13, PAINT); g.box(-5, 5, y + 14, y + 18, 3, 10, STONEL)
            g.box(-22, -9, 20, 24, -2, 8, LEAF); g.box(12, 20, 20, 25, -3, 6, LEAFD); g.box(-24, -19, 10, 13, -8, 0, LEAFL); vines(g, ((-17, 9), (-13, 6), (14, 8), (18, 5)), 20, -7, -6)
        elif v == 2:    # temple au masque : on entre par la bouche
            g.box(-22, 22, 0, 4, -10, 18, STONED); g.box(-18, 18, 4, 40, 0, 18, STONE); g.box(-20, 20, 24, 27, -1, 18, LEAF)
            g.box(-14, 14, 4, 36, -4, 0, STONEL); g.box(-16, 16, 34, 40, -6, 0, PAINT)
            for x in (-10, 4):
                g.box(x, x + 6, 22, 28, -5, -4, DARK); g.box(x + 2, x + 4, 24, 26, -6, -5, YELLOW)
            g.box(-3, 3, 16, 26, -7, -4, STONE); g.box(-8, 8, 4, 14, -5, -4, DARK)
            for x in (-8, -2, 4):
                g.box(x, x + 4, 11, 14, -6, -5, STONEL)
            g.box(-12, 12, 40, 46, 2, 16, STONED); g.box(-13, 6, 46, 50, 1, 15, LEAF); g.box(14, 18, 0, 38, -5, -1, BARK); g.box(-19, -15, 10, 44, -4, 0, BARK); g.box(-19, 2, 41, 44, -3, 1, BARK); vines(g, ((9, 12), (12, 8)), 34, -7, -6)
        else:           # pyramide étranglée par un arbre géant
            y = steps(g, ((22, 14, 10), (17, 11, 10), (12, 8, 9)), 6)
            g.box(-4, 4, y, y + 20, 2, 10, BARK); g.box(-14, 14, y + 18, y + 26, -6, 18, LEAFD); g.box(-10, 11, y + 26, y + 32, -3, 15, LEAF); g.box(-5, 6, y + 32, y + 36, 1, 11, LEAFL)
            for x, w in ((-15, 4), (-6, 3), (5, 4), (14, 3)):
                g.box(x, x + w, 0, 12, -11, -8, BARKD); g.box(x, x + w, 10, 22, -8, -5, BARK)
            g.box(-13, 13, y - 1, y + 3, -2, 1, BARKD); g.box(-6, 5, 20, y, -5, -2, BARK); g.box(-2, 3, 0, 8, -9, -8, DARK); vines(g, ((-13, 14), (-9, 9), (8, 12), (12, 7)), y + 18, -6, -5)
    return build


def heart(v):
    """Curiosités de la jungle."""
    def build(g):
        g.box(-15, 15, 0, 2, -13, 13, LEAFD)
        if v == 1:      # statue monumentale assise
            g.box(-10, 10, 2, 8, -8, 9, STONED); g.box(-8, -3, 8, 12, -8, 2, STONE); g.box(3, 8, 8, 12, -8, 2, STONE); g.box(-7, 7, 8, 24, -2, 7, STONE); g.box(-10, -7, 11, 22, -5, 3, STONED); g.box(7, 10, 11, 22, -5, 3, STONED)
            g.box(-6, 6, 24, 36, -4, 6, STONEL); g.box(-8, 8, 34, 38, -5, 7, PAINT); g.box(-5, -2, 29, 31, -5, -4, DARK); g.box(2, 5, 29, 31, -5, -4, DARK); g.box(-3, 3, 25, 27, -5, -4, DARK)
            g.box(-7, 8, 38, 41, -3, 5, LEAF); g.box(-11, -8, 20, 24, -3, 5, LEAFL); g.box(6, 8, 2, 30, -4, -2, BARK); vines(g, ((-7, 8),), 34, -6, -5)
        elif v == 2:    # fleur géante
            g.box(-2, 2, 2, 20, -2, 2, LEAF); g.box(-11, -2, 4, 6, -3, 3, LEAFL); g.box(2, 12, 7, 9, -3, 3, LEAFL); g.box(-3, 3, 9, 11, -11, -2, LEAF)
            g.box(-5, 5, 18, 22, -5, 5, ORANGE)
            for x0, x1, z0, z1 in ((-14, -5, -4, 4), (5, 14, -4, 4), (-4, 4, -13, -5), (-4, 4, 5, 13)):
                g.box(x0, x1, 20, 23, z0, z1, RED)
            for x0, x1, z0, z1 in ((-14, -12, -4, 4), (12, 14, -4, 4), (-4, 4, -13, -11), (-4, 4, 11, 13)):
                g.box(x0, x1, 23, 26, z0, z1, PINK)
            g.box(-4, 4, 22, 26, -4, 4, YELLOW); g.box(-2, 2, 26, 29, -2, 2, ORANGE)
        else:           # bassin sacré : colonnes, nénuphars, racines
            g.box(-12, 12, 2, 3, -10, 10, STONE); g.box(-10, 10, 2, 3, -8, 8, WATER)
            for x, z, h in ((-13, -11, 22), (9, -11, 14), (-13, 7, 18), (9, 7, 24)):
                g.box(x, x + 4, 2, h, z, z + 4, STONE); g.box(x - 1, x + 5, h, h + 2, z - 1, z + 5, STONEL)
            g.box(8, 14, 26, 29, 6, 12, LEAF); g.box(-15, -9, 24, 26, -12, -6, LEAFL); g.box(-7, -3, 3, 4, -5, -1, LEAFL); g.box(1, 6, 3, 4, 0, 5, LEAFL); g.box(3, 5, 4, 6, 1, 3, PINK); g.box(-14, 2, 2, 5, 10, 12, BARK)
    return build


# --- obstacles (échelle 0,5) ; pierre, bois et fleurs vives sur la piste moussue ---------------------------------------------
def o_idol(v):      # tête d'idole : 9 studs (18 briques), 6 de profondeur (12), une voie ; face au coureur (+z)
    def build(g):
        g.box(-8, 8, 0, 3, -6, 6, STONED); g.box(-7, 7, 3, 14, -5, 5, STONEL); g.box(-8, 8, 13, 16, -6, 6, PAINT); g.box(*((-8, 2), (-2, 8), (-5, 5))[v - 1], 16, 18, -5, 5, LEAF)
        for x in (-5, 2):
            g.box(x, x + 3, 9, 12, 5, 6, DARK)
        g.box(-4, 4, 4, 7, 5, 6, DARK); g.box(-3, -1, 5, 7, 5, 6, STONEL); g.box(1, 3, 5, 7, 5, 6, STONEL)
        if v == 2:
            g.box(5, 8, 3, 10, 3, 6, LEAFL)
    return build


def o_strangler(v):  # pilier étranglé par un figuier : 15 studs (30 briques), 4 de profondeur (8)
    def build(g):
        g.box(-7, 7, 0, 3, -4, 4, STONED); g.box(-4, 4, 3, 20, -3, 3, STONE); g.box(-4, 4, 9, 11, -4, 4, PAINT)
        g.box(*((-6, -3), (3, 6), (-6, -3))[v - 1], 0, 21, 0, 4, BARK); g.box(*((2, 5), (-5, -2), (1, 3))[v - 1], 3, 15, 2, 4, BARKL)
        g.box(-8, 8, 19, 25, -4, 4, LEAFD); g.box(-7, 6, 25, 28, -4, 4, LEAF); g.box(-4, 4, 28, 30, -3, 3, LEAFL); g.box(*((2, 5), (-6, -3), (-1, 2))[v - 1], 21, 24, 3, 4, (RED, ORANGE, YELLOW)[v - 1])
    return build


def o_pitcher(v):   # plante-urne géante : 12 studs (24 briques), 5 de profondeur (10)
    def build(g):
        a, b = ((RED, ORANGE), (ORANGE, YELLOW), (PURPLE, PINK))[v - 1]
        g.box(-8, 8, 0, 2, -4, 4, LEAFD); g.box(-3, 3, 2, 5, -2, 2, LEAFL); g.box(-6, 6, 5, 16, -4, 4, a); g.box(-7, 7, 16, 18, -5, 5, b); g.box(-5, 5, 17, 18, -3, 3, DARK)
        g.box(-6, 6, 22, 24, -5, 4, LEAF); g.box(-2, 2, 18, 22, -5, -3, LEAF); g.box(-3, 3, 7, 13, 4, 5, b); g.box(-8, -6, 2, 8, -2, 2, LEAFL); g.box(6, 8, 2, 8, -2, 2, LEAFL)
    return build


def o_puddle(v, span):   # flaque de boue : 1 stud au plus (2 briques), 5 de profondeur (10)
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 2, -5, -3, BARKL); g.box(-w, w, 0, 2, 3, 5, BARKL); g.box(-w, w, 0, 1, -3, 3, MUD)
        for cx in xs:
            g.box(cx - 5 + v, cx - 1 + v, 1, 2, -2, 0, WATER); g.box(cx + 4, cx + 7, 1, 2, 2, 5, YELLOW if v == 2 else ORANGE)
    return build


def o_root(v, span):     # grosse racine : 2,5 studs (5 briques), 4 de profondeur (8)
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 4, -3, 3, BARK); g.box(-w, w, 1, 3, -4, 4, BARKD)
        for i, cx in enumerate(xs):
            g.box(cx - 8 + v, cx - 2 + v, 4, 5, -3, 3, BARKL); g.box(cx + 2, cx + 5, 2, 5, 1, 4, (RED, YELLOW, PINK)[(i + v) % 3])
    return build


def o_leaves(v, span):   # tapis de feuilles sur une fosse, toujours visible : 8 studs de profondeur (16)
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 1, -8, 8, BARKL)
        for cx in xs:
            for z, dx, c in (((-7, -1, LEAFL), (-1, 1, YELLOW), (4, -2, LEAFL)), ((-6, 1, YELLOW), (-1, -2, LEAFL), (4, 1, LEAFL)), ((-7, 0, LEAFL), (-2, -1, LEAFL), (4, 1, YELLOW)))[v - 1]:
                g.box(cx - 5 + dx, cx + 5 + dx, 1, 2, z, z + 3, c)
    return build


def o_trunk(v, span):    # tronc tombé en travers, lianes : dessous à 4 studs (8 briques ; collision à 3,6)
    def build(g):
        w, xs = lanes(span)
        for x0 in (-w - 1, w - 2):
            g.box(x0, x0 + 3, 0, 8, -4, 4, STONED)
        g.box(-w - 1, w + 1, 8, 13, -4, 4, BARK); g.box(-w - 1, w + 1, 9, 12, -5, 5, BARKL)
        for i, cx in enumerate(xs):
            g.box(cx - 6 + v, cx + 1 + v, 13, 15, -4, 4, LEAF); g.box(cx + 4, cx + 6, 9, 13, 4, 6, (RED, ORANGE, YELLOW)[(i + v) % 3]); g.box(cx - 5, cx - 4, 8, 12, 5, 6, LEAFL)
    return build


def o_swamp(v, span):    # tronçon de mare : 10 studs de long (20 briques) ; trois par obstacle
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 1, -10, 10, 0x1E4A3E)
        for x0 in (-w - 1, w - 1):
            g.box(x0, x0 + 2, 0, 2, -10, 10, BARKL)
        for i, cx in enumerate(xs):
            z = (v * 5 + i * 7) % 12 - 9
            g.box(cx - 6, cx - 3, 0, 2, z, z + 3, LEAF); g.box(cx + 2, cx + 4, 0, 2, -z - 5, -z + 1, BARKD)
            if (i + v) % 2:
                g.box(cx + 4, cx + 6, 1, 2, z, z + 2, PINK)
    return build


def o_fruit(v):     # fruit géant qui tombe : 7 studs (14 briques)
    def build(g):
        a, b = ((ORANGE, YELLOW), (YELLOW, ORANGE), (RED, ORANGE))[v - 1]
        g.box(-4, 4, 0, 2, -4, 4, b); g.box(-7, 7, 2, 10, -5, 5, a); g.box(-5, 5, 2, 10, -7, 7, a); g.box(-5, 5, 10, 11, -5, 5, b); g.box(-7, 7, 11, 12, -2, 2, LEAF); g.box(-2, 2, 11, 12, -7, 7, LEAFL); g.box(-1, 1, 12, 14, -1, 1, BARK)
    return build


def o_boulder(v):   # boule de pierre du temple, roulante : 7 studs (14 briques)
    def build(g):
        for r, y0, y1 in ((4, 0, 2), (6, 2, 4), (7, 4, 10), (6, 10, 12), (4, 12, 14)):
            c = STONED if y0 in (2, 10) else STONE
            g.box(-r, r, y0, y1, -r + 1, r - 1, c); g.box(-r + 1, r - 1, y0, y1, -r, r, c)
        for z0, z1 in ((6, 8), (-8, -6)):
            g.box(-5, 5, 3, 11, z0, z1, STONEL); g.box(-4, -1, 7, 9, z0, z1, DARK); g.box(1, 4, 7, 9, z0, z1, DARK); g.box(-3, 3, 4, 6, z0, z1, PAINT)
        g.box(*((-5, 0), (0, 5), (-3, 3))[v - 1], 11, 14, -4, 2, LEAF); g.box(-8, -6, 5, 8, -3, 1, LEAF); g.box(6, 8, 6, 9, -1, 3, LEAFL)
    return build


def o_bud(v):       # plante carnivore tapie, partie toujours visible : elle jaillit
    def build(g):
        g.box(-8, 8, 0, 1, -4, 4, LEAFL); g.box(-5, 5, 0, 2, -5, 5, RED); g.box(-3, 3, 0, 2, -3, 3, DARK)
        for x, h in (((-8, 4), (6, 5)), ((-8, 5), (6, 3)), ((-8, 3), (6, 4)))[v - 1]:
            g.box(x, x + 2, 0, h, -2, 2, LEAFD); g.box(x, x + 2, h, h + 1, -1, 1, YELLOW)
    return build


# Dimensions à ne pas dépasser (briques) : demi-largeur, hauteur, demi-profondeur.
LIMITS = dict(IdolHead=(9, 18, 6), StranglerFig=(9, 30, 4), PitcherPlant=(9, 24, 5), FallingFruit=(9, 14, 8), TempleBoulder=(9, 14, 8), SnapPlant=(9, 8, 5),
              MudPuddle=(99, 2, 5), ThickRoot=(99, 5, 4), LeafPit=(99, 2, 8), JungleSwamp=(99, 2, 10))


def check(name, ops):
    base = name.split('_')[0].rstrip('123456')
    for x0, x1, y0, y1, z0, z1, c in ops:
        if base == 'AjArch':
            assert y0 >= 34 or x0 >= 34 or x1 <= -34, (name, x0, x1, y0)
        elif base in LIMITS:
            mx, my, mz = LIMITS[base]
            assert max(-x0, x1) <= mx and y1 <= my and max(-z0, z1) <= mz, (name, x0, x1, y0, y1, z0, z1)


if __name__ == '__main__':
    lines = ['--!strict', '-- GÉNÉRÉ par art/blender/ancient_jungle_props.py : ne pas modifier à la main.',
             '-- Un prop voxel par entrée (même format que les VoxelProps du hub) : x et z centrés, y depuis le sol, avant = -Z.', 'local Props = {}']
    props = {'AjFar%d' % v: far(v) for v in range(1, 7)}
    for v in (1, 2, 3):
        for base, fn in dict(AjTree=tree, AjPlant=plant, AjBush=bush, AjRuin=ruin, AjArch=arch, AjTemple=temple, AjHeart=heart,
                             IdolHead=o_idol, StranglerFig=o_strangler, PitcherPlant=o_pitcher, FallingFruit=o_fruit, TempleBoulder=o_boulder, SnapPlant=o_bud).items():
            props['%s%d' % (base, v)] = fn(v)
        for base, fn in dict(MudPuddle=o_puddle, ThickRoot=o_root, LeafPit=o_leaves, FallenTrunk=o_trunk, JungleSwamp=o_swamp).items():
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
