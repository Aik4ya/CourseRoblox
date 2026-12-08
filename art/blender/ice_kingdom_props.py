# GREEDRUSH - royaume de glace (zone 8) en voxel : décor, repères et obstacles, 3 versions de chaque modèle.
#   py art/blender/ice_kingdom_props.py [fichier]   -> src/shared/Run/Biomes/IceKingdomProps.luau
# Outils : voxel_kit.py (numpy seulement). Décor et repères à 1 stud par brique (avant -z vers la piste), obstacles à 0,5 ;
# le coureur arrive par +z. Violet = magie du temps, et rien d'autre.
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voxel_kit import GLOW, Grid, lanes, luau  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'src', 'shared', 'Run', 'Biomes', 'IceKingdomProps.luau')

TIME, CYAN = 0x6A28E0 | GLOW, 0x5ADCFF | GLOW                      # lueurs : magie du temps, fenêtres et lampes
WHITE, WHITED = 0xF4FAFF, 0xCADEF2                                 # pierre de glace blanche
ICE, ICEL, ICED = 0x7CC4F0, 0xBCE6FA, 0x3E8ED2
BLUE, BLUED, BLUEL = 0x2A5CB4, 0x1A3A7C, 0x4A80D4                  # toits, bannières, armures
VIO, VIOL = 0x7446C0, 0xB48CEC
DEEP = 0x12285C


def ring(g, r, y0, y1, w, c, cx=0, cz=0):
    g.box(cx - r, cx + r, y0, y1, cz - r, cz - r + w, c); g.box(cx - r, cx + r, y0, y1, cz + r - w, cz + r, c)
    g.box(cx - r, cx - r + w, y0, y1, cz - r + w, cz + r - w, c); g.box(cx + r - w, cx + r, y0, y1, cz - r + w, cz + r - w, c)


def roof(g, cx, cz, y, r, step=4):
    """Flèche en escalier, pointe claire."""
    while r > 0:
        g.box(cx - r, cx + r, y, y + step, cz - r, cz + r, BLUE if r % 4 else BLUED)
        y += step; r -= 2
    g.box(cx - 1, cx + 1, y, y + 3, cz - 1, cz + 1, WHITE)


def tower(g, cx, cz, r, h, y=0):
    g.box(cx - r, cx + r, y, y + h, cz - r, cz + r, WHITE); g.box(cx - r - 1, cx + r + 1, y + h - 4, y + h, cz - r - 1, cz + r + 1, ICE)
    g.box(cx - 1, cx + 1, y + h - 13, y + h - 8, cz - r - 1, cz - r, CYAN)
    roof(g, cx, cz, y + h, r)


# --- décor ----------------------------------------------------------------------------------------------------------
def house(v):
    """Maisons de la ville, intactes ; fenêtres encore allumées."""
    def build(g):
        w, h, d = ((9, 14, 7), (7, 20, 7), (11, 11, 8))[v - 1]
        g.box(-w, w, 0, h, -d, d, WHITE if v != 2 else WHITED); g.box(-w - 1, w + 1, 0, 2, -d - 1, d + 1, ICED); g.box(-w - 1, w + 1, h - 1, h + 1, -d - 1, d + 1, ICE)
        for i in range(3):
            g.box(-w + i * 3, w - i * 3, h + 1 + i * 3, h + 4 + i * 3, -d, d, (BLUED, BLUE, BLUEL)[i])
        g.box(-2, 2, 0, 7, -d - 1, -d, BLUED)
        for x in (-w + 2, w - 4):
            g.box(x, x + 2, 5, 9, -d - 1, -d, CYAN)
        if v == 2:
            g.box(-5, 5, 11, 12, -d - 4, -d, ICE); g.box(-2, 2, 12, 17, -d - 1, -d, CYAN)
        elif v == 3:   # fumée de cheminée arrêtée
            g.box(5, 8, 12, 22, -2, 1, WHITED); g.box(4, 8, 24, 27, -2, 2, ICEL); g.box(6, 11, 29, 33, -1, 4, WHITE)
    return build


def turret(v):
    def build(g):
        r, h = ((5, 26), (4, 34), (6, 20))[v - 1]
        g.box(-r - 2, r + 2, 0, 4, -r - 2, r + 2, ICED)
        tower(g, 0, 0, r, h)
        if v == 2:
            g.box(r, r + 8, 24, 30, 0, 1, VIO); g.box(r + 8, r + 11, 25, 29, 0, 1, VIOL)   # drapeau figé en plein vent
    return build


def far(v):
    """Lointain, en quelques blocs : 1 à 3 tours du rempart, 4 à 6 palais."""
    def build(g):
        if v <= 3:
            r, h = ((6, 14), (5, 20), (7, 10))[v - 1]
            g.box(-r, r, 0, h, -r, r, WHITE); g.box(-r - 1, r + 1, h, h + 3, -r - 1, r + 1, ICE); g.box(-r + 1, r - 1, h + 3, h + 9, -r + 1, r - 1, BLUE); g.box(-2, 2, h + 9, h + 15, -2, 2, BLUED)
        else:
            a, b = ((16, 20), (13, 28), (18, 15))[v - 4]
            g.box(-a, a, 0, b, -9, 9, WHITED); g.box(-a, a, b, b + 3, -10, 10, ICE)
            for x, h in ((a - 8, b + 9), (-a + 5, b + 22)):
                g.box(x, x + 7, b + 3, h, -4, 4, WHITE); g.box(x + 1, x + 6, h, h + 12, -3, 3, BLUE)
            g.box(-2, 2, 4, b - 4, -10, -9, CYAN)
    return build


def lamp(v):
    """Mobilier de l'avenue."""
    def build(g):
        if v == 1:     # réverbère
            g.box(-2, 2, 0, 2, -2, 2, ICED); g.box(-1, 1, 2, 12, -1, 1, BLUED); g.box(-2, 2, 12, 16, -2, 2, CYAN); g.box(-3, 3, 16, 17, -3, 3, BLUE)
        elif v == 2:   # vasque, flamme arrêtée
            g.box(-2, 2, 0, 5, -2, 2, WHITE); g.box(-4, 4, 5, 8, -4, 4, ICE); g.box(-2, 2, 8, 11, -2, 2, VIO); g.box(-1, 1, 12, 15, -1, 1, TIME)
        else:          # if taillé, pris par la glace
            g.box(-3, 3, 0, 3, -3, 3, WHITED); g.box(-3, 3, 3, 8, -3, 3, ICED); g.box(-2, 2, 8, 12, -2, 2, ICE); g.box(-1, 1, 12, 15, -1, 1, ICEL)
    return build


def person(g, x, z, c, arm=0):
    g.box(x - 2, x + 2, 0, 5, z - 1, z + 1, BLUED); g.box(x - 2, x + 2, 4, 10, z - 2, z + 1, c); g.box(x - 2, x + 2, 10, 14, z - 2, z + 2, ICEL)
    if arm:
        g.box(min(x + 2 * arm, x + 6 * arm), max(x + 2 * arm, x + 6 * arm), 7, 9, z - 1, z + 1, c)


def life(v):
    """Habitants figés en pleine vie quotidienne."""
    def build(g):
        g.box(-9, 9, 0, 1, -5, 5, ICEL)
        if v == 1:     # marché : étal et fruits restés en l'air
            g.box(0, 9, 1, 6, -2, 4, ICED); g.box(-1, 9, 13, 15, -4, 5, BLUE); g.box(0, 1, 6, 13, 3, 4, WHITE); g.box(8, 9, 6, 13, 3, 4, WHITE)
            person(g, -5, 0, VIO, 1)
            for x, y in ((0, 10), (2, 8), (4, 10)):
                g.box(x, x + 1, y, y + 1, -2, -1, TIME)
        elif v == 2:   # charrette arrêtée, caisses qui tombent
            g.box(-3, 8, 4, 9, -3, 3, ICED); g.box(-1, 2, 1, 6, -5, -3, BLUED); g.box(4, 7, 1, 6, -5, -3, BLUED); g.box(1, 5, 9, 13, -2, 2, WHITE)
            g.box(7, 10, 13, 16, -1, 2, ICE); g.box(9, 12, 18, 21, -3, 0, ICE); person(g, -7, 0, BLUEL, 1)
        else:          # enfants et ballon suspendu
            person(g, -6, 1, BLUEL, 1); person(g, 6, 0, VIO, -1); g.box(-1, 2, 14, 17, -1, 2, TIME)
    return build


# --- repères au-dessus de la piste : pieds hors du couloir (|x| >= 34), rien sous 34 studs au-dessus (Jetpack à 28) ------
def arch(v):
    def build(g):
        for s in (-1, 1):
            def b(x0, x1, *r):
                g.box(*((x0, x1) if s > 0 else (-x1, -x0)), *r)
            if v == 1:     # grande porte du royaume
                b(34, 52, 0, 5, -10, 10, ICED); b(35, 51, 5, 54, -8, 8, WHITE); b(34, 52, 26, 30, -9, 9, ICE); b(34, 52, 50, 54, -9, 9, ICE)
                for i, r in enumerate((8, 6, 4, 2)):
                    b(43 - r, 43 + r, 54 + i * 5, 59 + i * 5, -r, r, BLUED if i % 2 else BLUE)
                b(24, 35, 38, 52, -6, 6, WHITED); b(0, 24, 43, 52, -6, 6, WHITE); b(0, 35, 52, 55, -7, 7, ICE)
                for x in (3, 13, 23):
                    b(x, x + 6, 55, 59, -7, 7, WHITE)
                for z0, z1 in ((8, 9), (-9, -8)):
                    b(40, 46, 10, 24, z0, z1, BLUE); b(42, 44, 12, 22, z0, z1, CYAN); b(41, 45, 34, 46, z0, z1, CYAN)
            elif v == 2:   # pont royal : le milieu s'est détaché, et reste suspendu
                b(35, 49, 0, 40, -8, 8, WHITE); b(34, 50, 0, 4, -9, 9, ICED); b(34, 50, 36, 40, -9, 9, ICE)
                b(24, 49, 40, 45, -7, 7, WHITED); b(24, 49, 45, 48, -7, -5, ICE); b(24, 49, 45, 48, 5, 7, ICE)
                b(40, 44, 10, 30, 8, 9, BLUE); b(40, 44, 10, 30, -9, -8, BLUE)
                b(39, 45, 48, 58, -3, 3, WHITE); b(38, 46, 58, 60, -4, 4, ICE); b(40, 44, 60, 65, -2, 2, CYAN)
            else:          # piliers de l'horloge
                b(34, 46, 0, 5, -8, 8, ICED); b(35, 45, 5, 46, -6, 6, WHITE); b(34, 46, 22, 25, -7, 7, ICE); b(26, 45, 46, 51, -5, 5, ICE); b(37, 43, 51, 62, -3, 3, WHITE); b(39, 41, 62, 68, -1, 1, BLUE)
                b(37, 43, 10, 20, 6, 7, VIO); b(37, 43, 10, 20, -7, -6, VIO)
        if v == 1:
            g.box(-6, 6, 59, 69, -3, 3, WHITE); g.box(-4, 4, 61, 67, 3, 4, TIME); g.box(-4, 4, 61, 67, -4, -3, TIME); g.box(-7, 7, 69, 71, -4, 4, BLUE)
        elif v == 2:
            for x0, x1, y, z in ((11, 21, 43, -1), (-4, 8, 47, 1), (-20, -8, 41, 0)):
                g.box(x0, x1, y, y + 5, -6 + z, 6 + z, WHITED); g.box(x0, x1, y + 5, y + 7, -6 + z, -4 + z, ICE); g.box(x0 + 2, x1 - 2, y - 1, y, -3 + z, 3 + z, TIME)
            for x, y, z in ((22, 38, 2), (9, 39, -3), (-6, 50, 3), (-23, 49, -4), (2, 37, 0)):
                g.box(x, x + 2, y, y + 2, z, z + 2, ICEL)
        else:          # cadran de 34 studs, aiguilles arrêtées
            for x0, x1, y0, y1 in ((-9, 9, 36, 39), (-9, 9, 71, 74), (-19, -16, 46, 64), (16, 19, 46, 64)):
                g.box(x0, x1, y0, y1, -3, 3, WHITE)
            for s in (-1, 1):
                for y0, y1 in ((39, 46), (64, 71)):
                    g.box(*((9, 16) if s > 0 else (-16, -9)), y0, y1, -3, 3, ICE)
            g.box(-26, -19, 46, 51, -5, 5, ICE); g.box(19, 26, 46, 51, -5, 5, ICE)
            g.box(-2, 2, 53, 57, -4, 4, BLUED); g.box(-1, 1, 57, 69, -2, 2, TIME); g.box(2, 11, 54, 56, -2, 2, TIME)
            for x, y in ((-1, 39), (-1, 69), (-16, 54), (14, 54)):
                g.box(x, x + 2, y, y + 2, -4, 4, BLUE)
    return build


# --- repères de bord de piste -------------------------------------------------------------------------------------------
def palace(v):
    def build(g):
        g.box(-24, 24, 0, 3, -4, 18, ICED)
        for i in range(3):
            g.box(-9 + i, 9 - i, 0, 2 + i * 2, -10 + i * 2, -2, WHITED)
        if v == 1:      # façade à colonnes, trois flèches
            g.box(-20, 20, 3, 30, 4, 18, WHITE); g.box(-22, 22, 30, 34, -2, 18, ICE)
            for x in (-20, -12, 8, 16):
                g.box(x, x + 4, 3, 30, -2, 2, WHITED)
            g.box(-5, 5, 3, 20, 3, 4, BLUE); g.box(-1, 1, 3, 20, 2, 3, CYAN)
            tower(g, 0, 11, 6, 22, 34); tower(g, -15, 11, 4, 12, 34); tower(g, 15, 11, 4, 12, 34)
        elif v == 2:    # donjon et tours d'angle
            g.box(-13, 13, 3, 46, 2, 18, WHITE); g.box(-14, 14, 24, 27, 1, 18, ICE); g.box(-15, 15, 46, 50, 0, 18, ICE)
            for x in (-14, -5, 4):
                g.box(x + 1, x + 9, 50, 54, 0, 3, WHITE)
            g.box(-5, 5, 3, 18, 1, 2, BLUED); g.box(-3, 3, 32, 42, 1, 2, CYAN)
            tower(g, -19, 8, 5, 34, 3); tower(g, 19, 8, 5, 40, 3)
        else:           # palais dont la flèche s'est arrêtée en s'envolant, tranche par tranche
            g.box(-20, 20, 3, 24, 2, 18, WHITE); g.box(-21, 21, 24, 27, 1, 18, ICE); g.box(-5, 5, 3, 17, 1, 2, BLUE)
            for x in (-16, 12):
                g.box(x, x + 4, 8, 19, 1, 2, CYAN)
            for y, x, r in ((27, 0, 8), (39, 2, 7), (51, -2, 6), (62, 1, 4)):
                g.box(x - r, x + r, y, y + 8, 10 - r, 10 + r, WHITE); g.box(x - r, x + r, y + 6, y + 8, 10 - r, 10 + r, ICE)
                g.box(x - r + 2, x + r - 2, y + 8, y + 9, 12 - r, 8 + r, TIME)
            roof(g, 0, 10, 73, 4)
    return build


def heart(v):
    """Là où la magie du temps a frappé."""
    def build(g):
        g.box(-15, 15, 0, 2, -13, 13, WHITED)
        if v == 1:      # fontaine arrêtée : jets et gouttes en l'air
            ring(g, 12, 2, 5, 2, WHITE); g.box(-10, 10, 2, 3, -10, 10, ICED); g.box(-3, 3, 3, 14, -3, 3, WHITE); g.box(-6, 6, 14, 16, -6, 6, ICE); g.box(-2, 2, 16, 24, -2, 2, ICEL)
            for x, z in ((-8, -1), (6, -1), (-1, -8), (-1, 6)):
                g.box(x, x + 2, 17, 20, z, z + 2, ICEL); g.box(x, x + 2, 11, 15, z, z + 2, ICE); g.box(x, x + 2, 6, 8, z, z + 2, ICEL)
            g.box(-1, 1, 26, 28, -1, 1, TIME); g.box(3, 5, 23, 25, 2, 4, TIME); g.box(-6, -4, 24, 26, -4, -2, TIME)
        elif v == 2:    # sablier géant, sable suspendu
            for y in (2, 34):
                g.box(-10, 10, y, y + 4, -10, 10, BLUE); g.box(-8, 8, y + 1, y + 3, -11, 11, WHITE)
            for x in (-9, 7):
                for z in (-9, 7):
                    g.box(x, x + 2, 6, 34, z, z + 2, WHITE)
            for y0, y1, r in ((6, 12, 6), (12, 16, 4), (16, 22, 2), (22, 26, 4), (26, 34, 6)):
                g.box(-r, r, y0, y1, -r, r, ICEL if r > 2 else ICE)
            g.box(-7, 7, 27, 31, -7, 7, TIME); g.box(-5, 5, 23, 25, -5, 5, TIME); g.box(-7, 7, 7, 9, -7, 7, TIME)
        else:           # statue du roi, anneaux du temps autour de lui
            g.box(-8, 8, 2, 8, -7, 7, ICED); g.box(-7, 7, 8, 9, -6, 6, WHITE)
            g.box(-5, 5, 9, 22, -3, 3, BLUE); g.box(-6, 6, 9, 24, 1, 4, VIO); g.box(-4, 4, 12, 22, -4, -3, WHITE); g.box(-3, 3, 24, 30, -3, 3, ICEL); g.box(-7, 7, 20, 24, -3, 3, WHITE)
            for x in (-4, -1, 2):
                g.box(x, x + 2, 30, 34 if x == -1 else 33, -3, 3, WHITE)
            g.box(6, 8, 9, 33, -5, -3, ICE); g.box(5, 9, 33, 37, -6, -2, TIME)
            ring(g, 13, 14, 16, 2, VIOL); ring(g, 11, 26, 28, 1, TIME)
    return build


# --- obstacles (échelle 0,5) ; clairs et bien découpés sur le sol bleu profond ---------------------------------------------
def o_column(v):    # colonne : 9 studs (18 briques), 6 de profondeur (12), une voie
    def build(g):
        g.box(-8, 8, 0, 3, -6, 6, ICE); g.box(-6, 6, 3, 14, -4, 4, WHITE); g.box(-8, 8, 14, 18, -6, 6, ICE)
        for x in (-5, -1, 3):
            g.box(x, x + 2, 3, 14, 4, 5, WHITED)
        if v == 2:
            g.box(-4, 4, 5, 12, 5, 6, BLUE); g.box(-1, 1, 7, 10, 5, 6, CYAN)
        elif v == 3:   # tranchée net, le haut flotte
            g.cut(-8, 8, 9, 11, -6, 6); g.box(-4, 4, 9, 11, -2, 2, TIME)
    return build


def o_knight(v):    # garde figé : 15 studs (30 briques), 4 de profondeur (8)
    def build(g):
        a, b = ((BLUE, BLUED), (BLUEL, BLUE), (VIO, BLUED))[v - 1]
        g.box(-7, 7, 0, 3, -4, 4, WHITE); g.box(-5, -1, 3, 10, -2, 2, b); g.box(1, 5, 3, 10, -2, 2, b)
        g.box(-6, 6, 10, 20, -3, 3, a); g.box(-3, 3, 12, 18, 3, 4, WHITE); g.box(-8, 8, 17, 21, -3, 3, ICE); g.box(-8, -6, 10, 17, -2, 2, b)
        g.box(-4, 4, 21, 27, -3, 3, ICEL); g.box(-3, 3, 23, 25, 3, 4, TIME if v == 3 else BLUED); g.box(-1, 1, 27, 30, -3, 3, a)
        if v == 1:
            g.box(6, 8, 0, 30, 1, 3, WHITE)                                  # lance
        elif v == 2:
            g.box(1, 8, 6, 17, 3, 4, WHITE); g.box(3, 6, 9, 14, 3, 4, CYAN)  # bouclier
        else:
            g.box(6, 8, 10, 28, 1, 3, ICE); g.box(5, 8, 10, 12, 0, 4, WHITE)
    return build


def o_turret(v):    # tourelle : 12 studs (24 briques), 5 de profondeur (10)
    def build(g):
        g.box(-8, 8, 0, 3, -5, 5, ICED); g.box(-6, 6, 3, 14, -4, 4, WHITE); g.box(-7, 7, 12, 15, -5, 5, ICE)
        g.box(-2, 2, 4, 10, 4, 5, (CYAN, BLUE, CYAN)[v - 1])
        for i, r in enumerate((6, 4, 2)):
            g.box(-r, r, 15 + i * 3, 18 + i * 3, -min(r, 4), min(r, 4), ((BLUE, BLUED, BLUE), (BLUEL, BLUE, BLUED), (VIO, BLUED, VIO))[v - 1][i])
    return build


def o_canal(v, span):    # rigole d'eau vive : 1 stud au plus (2 briques), 5 de profondeur (10)
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 2, -5, -3, WHITE); g.box(-w, w, 0, 2, 3, 5, WHITE); g.box(-w, w, 0, 1, -3, 3, ICE)
        for cx in xs:
            g.box(cx - 6, cx - 2 + v, 1, 2, -1, 0, ICEL); g.box(cx + 1, cx + 6, 1, 2, 1, 2, CYAN)
    return build


def o_rail(v, span):     # balustrade : 2,5 studs (5 briques), 4 de profondeur (8)
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 1, -4, 4, ICE); g.box(-w, w, 4, 5, -4, 4, WHITE)
        for cx in xs:
            for dx in (-7, -3, 1, 5):
                g.box(cx + dx, cx + dx + 2, 1, 4, -2, 3, WHITED if dx in (-3, 1) else (ICED, BLUE, VIO)[v - 1])
    return build


def o_tile(v, span):     # dalles du temps, toujours visibles : 8 studs de profondeur (16)
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 1, -8, 8, WHITED)
        for cx in xs:
            g.box(cx - 7, cx + 7, 1, 2, -7, -6, VIO); g.box(cx - 7, cx + 7, 1, 2, 6, 7, VIO)
            for dx, z in (((-4, -3), (0, 0), (3, 3)), ((3, -3), (0, 0), (-4, 3)), ((-1, -3), (-1, 0), (-1, 3)))[v - 1]:
                g.box(cx + dx, cx + dx + 2, 1, 2, z, z + 2, VIOL)
    return build


def o_gate(v, span):     # herse arrêtée à mi-course : dessous à 4 studs (8 briques ; collision à 3,6)
    def build(g):
        w, xs = lanes(span)
        for x0 in (-w - 1, w - 2):
            g.box(x0, x0 + 3, 0, 15, -4, 4, WHITE)
        g.box(-w - 1, w + 1, 14, 17, -5, 5, ICE); g.box(-w + 2, w - 2, 11, 12, -2, 2, BLUED)
        for cx in xs:
            for dx in (-7, -3, 1, 5):
                g.box(cx + dx, cx + dx + 2, 9, 14, -1, 1, BLUE); g.box(cx + dx, cx + dx + 2, 8, 10, -1, 1, ICEL)
            if v == 2:
                g.box(cx - 1, cx + 1, 15, 16, 5, 6, TIME)
            elif v == 3:
                g.box(cx - 6, cx + 6, 15, 16, 5, 6, BLUE)
    return build


def o_moat(v, span):     # tronçon de douve : 10 studs de long (20 briques) ; trois par obstacle
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 1, -10, 10, DEEP)
        for x0 in (-w - 1, w - 1):
            g.box(x0, x0 + 2, 0, 2, -10, 10, WHITE)
        for i, cx in enumerate(xs):
            z = (v * 5 + i * 7) % 12 - 9
            g.box(cx - 6, cx - 2, 0, 2, z, z + 4, ICE); g.box(cx + 2, cx + 3, 1, 2, -z - 5, -z + 1, BLUEL); g.box(cx + 4, cx + 6, 1, 2, z + 1, z + 3, ICED)
    return build


def o_lustre(v):    # lustre qui tombe : 7 studs (14 briques)
    def build(g):
        g.box(-1, 1, 8, 14, -1, 1, BLUED); g.box(-3, 3, 10, 12, -3, 3, WHITE)
        ring(g, 7, 6, 8, 2, WHITE); g.box(-7, 7, 6, 8, -1, 1, ICE); g.box(-1, 1, 6, 8, -7, 7, ICE)
        for x in (-7, 5):
            for z in (-7, 5):
                g.box(x, x + 2, 8, 11, z, z + 2, CYAN); g.box(x, x + 2, 3, 6, z, z + 2, ICEL)
        g.box(-2, 2, (2, 1, 0)[v - 1], 6, -2, 2, ICED); g.box(-1, 1, 0, 2, -1, 1, (ICEL, CYAN, TIME)[v - 1])
    return build


def o_orb(v):       # sphère-horloge roulante : 7 studs (14 briques)
    def build(g):
        for r, y0, y1 in ((4, 0, 2), (6, 2, 4), (7, 4, 10), (6, 10, 12), (4, 12, 14)):
            c = ICE if y0 in (2, 10) else WHITE
            g.box(-r, r, y0, y1, -r + 1, r - 1, c); g.box(-r + 1, r - 1, y0, y1, -r, r, c)
        for z0, z1 in ((6, 8), (-8, -6)):
            g.box(-5, 5, 2, 12, z0, z1, BLUE); g.box(-4, 4, 3, 11, z0, z1, WHITE); g.box(-1, 1, 6, 11 - v, z0, z1, TIME); g.box(0, 3, 6, 8, z0, z1, TIME)
        g.box(-8, -6, 5, 9, -2, 2, BLUE); g.box(6, 8, 5, 9, -2, 2, BLUE)
    return build


def o_rift(v):      # faille du temps, partie toujours visible
    def build(g):
        g.box(-7, 7, 0, 1, -4, 4, WHITED); g.box(-6, 6, 0, 2, -3, 3, VIO); g.box(-4, 4, 0, 2, -2, 2, DEEP); g.box(-2, 2, 0, 2, -1, 1, TIME)
        for x, h in (((-8, 4), (6, 3)), ((-8, 6), (6, 5)), ((-8, 3), (6, 6)))[v - 1]:
            g.box(x, x + 2, 0, h, -4, -2, ICE); g.box(x, x + 2, 0, h - 1, 2, 4, ICEL)
    return build


# Dimensions à ne pas dépasser (briques) : demi-largeur, hauteur, demi-profondeur.
LIMITS = dict(IceColumn=(9, 18, 6), FrozenKnight=(9, 30, 4), IceTurret=(9, 24, 5), FallingLustre=(9, 14, 8), RollingOrb=(9, 14, 8), TimeRift=(9, 8, 5),
              RoyalCanal=(99, 2, 5), Balustrade=(99, 5, 4), TimeTiles=(99, 2, 8), IceMoat=(99, 2, 10))


def check(name, ops):
    base = name.split('_')[0].rstrip('123456')
    for x0, x1, y0, y1, z0, z1, c in ops:
        if base == 'IkArch':
            assert y0 >= 34 or x0 >= 34 or x1 <= -34, (name, x0, x1, y0)
        elif base in LIMITS:
            mx, my, mz = LIMITS[base]
            assert max(-x0, x1) <= mx and y1 <= my and max(-z0, z1) <= mz, (name, x0, x1, y0, y1, z0, z1)


if __name__ == '__main__':
    lines = ['--!strict', '-- GÉNÉRÉ par art/blender/ice_kingdom_props.py : ne pas modifier à la main.',
             '-- Un prop voxel par entrée (même format que les VoxelProps du hub) : x et z centrés, y depuis le sol, avant = -Z.', 'local Props = {}']
    props = {'IkFar%d' % v: far(v) for v in range(1, 7)}
    for v in (1, 2, 3):
        for base, fn in dict(IkHouse=house, IkTurret=turret, IkLamp=lamp, IkLife=life, IkArch=arch, IkPalace=palace, IkHeart=heart,
                             IceColumn=o_column, FrozenKnight=o_knight, IceTurret=o_turret, FallingLustre=o_lustre, RollingOrb=o_orb, TimeRift=o_rift).items():
            props['%s%d' % (base, v)] = fn(v)
        for base, fn in dict(RoyalCanal=o_canal, Balustrade=o_rail, TimeTiles=o_tile, Portcullis=o_gate, IceMoat=o_moat).items():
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
