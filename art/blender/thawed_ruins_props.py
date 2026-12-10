# GREEDRUSH - ruines dégelées (zone 9) en voxel : décor, repères et obstacles, 3 versions de chaque modèle.
# Version 2 (embellissement) : même pipeline que ice_kingdom_props.py (bld.Grid du skill LihFolk stud-voxel),
# converti par voxel_to_luau.py dans un seul module partagé (src/shared/Run/Biomes/ThawedRuinsProps.luau).
#   py art/blender/voxel_to_luau.py thawed_ruins_props               -> ThawedRuinsProps.luau seulement
# Coordonnées en briques : x/z centrés, y depuis le sol, avant = -z. La taille de grille est calculée (size()).
#   * décor et repères à 1 stud par brique ; un repère de bord de piste a son avant (-z) tourné vers la piste ;
#   * obstacles à 0,5 stud par brique (dimensions exactes des ObstacleTypes de ThawedRuins.luau) ; le coureur arrive par +z.
# Cité oubliée en plein soleil (PROMPT PR-006) : tours qui s'élargissent vers le haut, anneaux de pierre, emblème en
# carrés emboîtés, frises ocre, coupoles de bronze vert-de-gris (civilisation avancée, pas de magie). Une partie tient
# debout, le reste s'est effondré ; mousse et herbes dans les fissures. AUCUN bloc lumineux, presque plus de glace.
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get('LIHFOLK_VOXEL_SCRIPTS', os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts')))
from bld import Grid

OUT = os.path.join(HERE, '..', '..', 'src', 'shared', 'Run', 'Biomes')
BUNDLE = 'ThawedRuinsProps'

STONE, STONES, STONED, STONEL = 'c8bea8', 'b2a892', '9c917e', 'e4dcc8'   # pierre ancienne : face, côté ombré, socle, dessus
GREY, GREYD = '8e8c86', '66645f'
OCHRE, OCHREL, RUST, TERRA = 'd0913c', 'e8b45c', '9e5430', 'b8643a'     # frises, emblèmes, tuiles
BROWN, DARK, DIRT = '6e5038', '3a2c22', 'b49a70'
GREEN, GREENL, MOSS = '6e9a3c', '94bc54', '557a30'
PATINA, PATINAD, BRONZE = '6fae98', '4e8a76', 'a8743a'                   # bronze vert-de-gris des mécanismes
FLOWER = 'f2d25a'
ICE = 'bfe0ec'                                                         # derniers restes de glace, très rares
WATER = '6e9c92'
Q = 3                                                                  # pas des formes arrondies : marches de 3 briques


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


def ring_xy(g, cx, cy, r0, r1, z0, z1, c, step=Q, keep=None):
    """Anneau de pierre debout (plan xy), en marches de `step` briques ; `keep(x, y)` peut en retirer une part."""
    def fn(X, Y, Z):
        qx = (np.floor((X - cx) / step) + .5) * step
        qy = (np.floor((Y - cy) / step) + .5) * step
        d = qx * qx + qy * qy
        m = (d >= r0 * r0) & (d <= r1 * r1) & (Z > z0) & (Z < z1) & (Y >= 0)
        return m & keep(X, Y) if keep else m
    shape(g, (cx - r1 - step, cx + r1 + step, max(0, cy - r1 - step), cy + r1 + step, z0, z1), fn, c)


def ring_zy(g, cz, cy, r0, r1, x0, x1, c, step=2):
    """Anneau dans le plan zy (sphère armillaire)."""
    def fn(X, Y, Z):
        qz = (np.floor((Z - cz) / step) + .5) * step
        qy = (np.floor((Y - cy) / step) + .5) * step
        d = qz * qz + qy * qy
        return (d >= r0 * r0) & (d <= r1 * r1) & (X > x0) & (X < x1) & (Y >= 0)
    shape(g, (x0, x1, max(0, cy - r1 - step), cy + r1 + step, cz - r1 - step, cz + r1 + step), fn, c)


def emblem(g, x, y, z, r=3, back=False):
    """Emblème de la cité, carrés emboîtés, sur une face : avant (-z, plaque en z-1..z) ou arrière (+z, plaque en z..z+1)."""
    z0, z1 = (z, z + 1) if back else (z - 1, z)
    g.fbox(x - r, x + r, y - r, y + r, z0, z1, OCHRE)
    g.fbox(x - r + 1, x + r - 1, y - r + 1, y + r - 1, z0, z1, DARK)
    if r > 2:
        g.fbox(x - r + 2, x + r - 2, y - r + 2, y + r - 2, z0, z1, OCHREL)
    if r > 3:
        g.fbox(x - r + 3, x + r - 3, y - r + 3, y + r - 3, z0, z1, RUST)


def slit(g, x, y0, y1, z, w=2):
    """Fenêtre étroite, sombre, sous un petit linteau ocre (face avant -z)."""
    g.fbox(x, x + w, y0, y1, z - 1, z, DARK); g.fbox(x - 1, x + w + 1, y1, y1 + 1, z - 1, z, OCHRE)


def vine(g, x, y_top, n, z0, z1):
    """Liane qui pend sur une face ; feuilles claires en quinconce."""
    g.fbox(x, x + 1, y_top - n, y_top, z0, z1, GREEN)
    for i in range(1, n, 3):
        g.fbox(x + (1 if i % 2 else -1), x + (2 if i % 2 else 0), y_top - i - 1, y_top - i, z0, z1, GREENL)


def tuft(g, x, z, h=3, flower=False):
    """Touffe d'herbe au sol."""
    g.fbox(x, x + 2, 0, h, z, z + 2, GREEN); g.fbox(x - 1, x, 0, h - 1, z, z + 1, GREENL); g.fbox(x + 2, x + 3, 0, h - 1, z + 1, z + 2, GREENL)
    if flower:
        g.fbox(x, x + 1, h, h + 1, z, z + 1, FLOWER)


def rubble(g, pts):
    """Blocs tombés : (x, z, taille, hauteur, couleur)."""
    for x, z, s, h, c in pts:
        g.fbox(x, x + s, 0, h, z, z + s, c)


def flare(g, cx, cz, r, h, y=0, broken=False, cap=True):
    """Tour qui s'élargit vers le haut en trois étages, frise ocre, fenêtres ; brisée : le dernier étage est entamé."""
    a = h // 3
    g.fbox(cx - r, cx + r, y, y + a, cz - r, cz + r, STONED); g.fbox(cx + r - 1, cx + r, y, y + a, cz - r, cz + r, GREY)
    g.fbox(cx - r - 1, cx + r + 1, y + a, y + 2 * a, cz - r - 1, cz + r + 1, STONE); g.fbox(cx + r, cx + r + 1, y + a, y + 2 * a, cz - r - 1, cz + r + 1, STONES)
    g.fbox(cx - r - 1, cx + r + 1, y + a, y + a + 1, cz - r - 2, cz - r - 1, STONEL)
    g.fbox(cx - r - 2, cx + r + 2, y + 2 * a, y + h, cz - r - 2, cz + r + 2, STONEL); g.fbox(cx + r + 1, cx + r + 2, y + 2 * a, y + h, cz - r - 2, cz + r + 2, STONE)
    g.fbox(cx - r - 2, cx + r + 2, y + 2 * a, y + 2 * a + 2, cz - r - 3, cz + r + 2, OCHRE)
    slit(g, cx - 1, y + a + 3, y + 2 * a - 3, cz - r - 1)
    if broken:
        g.fcut(cx, cx + r + 3, y + h - a + 4, y + h, cz - r - 3, cz + r + 3); g.fcut(cx - r - 3, cx, y + h - 3, y + h, cz - r - 3, cz)
        g.fbox(cx - r - 2, cx, y + h - 4, y + h - 3, cz - r - 2, cz, MOSS)
    elif cap:
        g.fbox(cx - r - 3, cx + r + 3, y + h, y + h + 2, cz - r - 3, cz + r + 3, GREY)
        for sx in (cx - r - 3, cx + r + 1):
            for sz in (cz - r - 3, cz + r + 1):
                g.fbox(sx, sx + 2, y + h + 2, y + h + 4, sz, sz + 2, STONEL)


def dome(g, cx, cz, y, r):
    """Coupole en escalier de bronze vert-de-gris, épi de bronze."""
    i = 0
    while r > 0:
        g.fbox(cx - r, cx + r, y, y + 2, cz - r, cz + r, PATINA if i % 2 == 0 else PATINAD)
        y += 2; r -= 2; i += 1
    g.fbox(cx, cx + 1, y, y + 4, cz, cz + 1, BRONZE)


# --- décor (1 stud par brique) ---------------------------------------------------------------------------------------
def house(v):
    """Maisons à étage évasé : 1 debout, 2 toit tombé, 3 effondrée (on reconnaît encore la porte)."""
    def build(g):
        g.fbox(-10, 10, 0, 2, -8, 8, GREYD); g.fbox(-10, 10, 1, 2, -9, -8, STONED)
        if v == 1:
            g.fbox(-8, 8, 2, 10, -6, 6, STONE); g.fbox(7, 8, 2, 10, -6, 6, STONES)
            g.fbox(-9, 9, 10, 17, -7, 7, STONEL); g.fbox(8, 9, 10, 17, -7, 7, STONE); g.fbox(-9, 9, 10, 12, -8, -7, OCHRE)
            g.fbox(-10, 10, 17, 19, -8, 8, GREY)
            for i, c in enumerate((TERRA, RUST, TERRA)):
                g.fbox(-7 + 2 * i, 7 - 2 * i, 19 + 2 * i, 21 + 2 * i, -6 + 2 * i, 6 - 2 * i, c)
            g.fbox(-1, 1, 25, 28, -1, 1, OCHRE)
            g.fbox(-2, 2, 2, 8, -7, -6, DARK); g.fbox(-3, 3, 8, 9, -7, -6, OCHRE)
            slit(g, -6, 12, 16, -7); slit(g, 4, 12, 16, -7); emblem(g, 0, 14, -7, 2)
            g.fbox(-10, -6, 19, 20, -8, -4, MOSS); vine(g, 8, 17, 6, -9, -8)
        elif v == 2:    # le toit a glissé devant la maison
            g.fbox(-8, 8, 2, 10, -6, 6, STONE); g.fbox(7, 8, 2, 10, -6, 6, STONES)
            g.fbox(-9, 2, 10, 17, -7, 7, STONEL); g.fbox(2, 9, 10, 13, -7, 7, STONEL); g.fbox(-9, 9, 10, 12, -8, -7, OCHRE)
            g.fbox(-10, 2, 17, 19, -8, 8, GREY); g.fbox(-7, -1, 19, 21, -6, 6, TERRA)
            g.fbox(-2, 2, 2, 8, -7, -6, DARK); g.fbox(-3, 3, 8, 9, -7, -6, OCHRE); slit(g, -6, 12, 16, -7)
            g.fbox(1, 3, 13, 18, -4, 4, BROWN); g.fbox(2, 10, 13, 14, -2, 0, BROWN)                     # poutre restée en l'air
            rubble(g, ((4, -14, 4, 2, TERRA), (8, -12, 3, 3, RUST), (2, -11, 3, 1, TERRA), (9, -16, 2, 1, RUST), (-9, -12, 3, 2, STONEL)))
            g.fbox(3, 9, 13, 14, -6, 4, GREENL)
        else:           # effondrée : murs bas, encadrement de porte encore debout, tas de pierres
            g.fbox(-8, 8, 2, 12, 4, 6, STONE); g.fcut(-5, -2, 6, 10, 3, 7); g.fbox(-6, -1, 10, 11, 3, 4, OCHRE)
            g.fbox(-8, -6, 2, 9, -6, 4, STONE); g.fbox(-8, -6, 9, 10, -6, 0, STONED)
            g.fbox(6, 8, 2, 5, -6, 4, STONED)
            g.fbox(-3, -1, 2, 10, -7, -5, STONEL); g.fbox(2, 4, 2, 10, -7, -5, STONEL); g.fbox(-4, 5, 10, 12, -7, -5, OCHRE)
            g.fbox(-3, 1, 2, 5, -3, 3, GREY); g.fbox(0, 5, 2, 4, -2, 3, STONED); g.fbox(-1, 3, 5, 7, -1, 2, STONEL)
            g.fbox(3, 6, 2, 4, -5, -2, TERRA); emblem(g, 5, 4, -5, 2)
            tuft(g, -5, -3, 3, True); g.fbox(-8, 8, 12, 13, 4, 6, MOSS)
    return build


def tower(v):
    def build(g):
        g.fbox(-9, 9, 0, 2, -9, 9, GREYD); g.fbox(-9, 9, 1, 2, -10, -9, STONED)
        if v == 1:      # intacte, coupole de bronze
            flare(g, 0, 0, 4, 33, 2)
            emblem(g, 0, 19, -5, 3); dome(g, 0, 0, 39, 5)
            g.fbox(-2, 2, 2, 8, -5, -4, DARK); g.fbox(-3, 3, 8, 9, -5, -4, OCHRE)
            vine(g, -6, 31, 8, -7, -6)
        elif v == 2:    # tête brisée, blocs au pied, mousse
            flare(g, 0, 0, 5, 27, 2, True)
            emblem(g, 0, 15, -6, 3)
            g.fbox(-2, 2, 2, 8, -6, -5, DARK)
            rubble(g, ((6, -10, 4, 3, STONEL), (10, -6, 3, 2, OCHRE), (-10, -9, 3, 2, STONE), (8, 4, 3, 1, STONEL)))
            vine(g, -4, 25, 10, -8, -7); vine(g, 3, 24, 7, -8, -7)
        else:           # le haut a glissé sur le côté, resté posé de travers
            flare(g, 0, 0, 4, 21, 2, cap=False)
            g.fbox(-4, 8, 23, 31, -5, 7, STONEL); g.fbox(-4, 8, 23, 25, -6, 7, OCHRE); g.fbox(-5, 9, 31, 33, -6, 8, GREY)
            g.fbox(7, 8, 25, 31, -5, 7, STONE); slit(g, 1, 26, 30, -5)
            g.fbox(-6, -2, 23, 24, -6, 6, DARK)                                                     # la cassure
            emblem(g, 0, 13, -5, 2)
            rubble(g, ((-11, -8, 3, 2, STONEL), (-9, -11, 2, 1, OCHRE)))
            g.fbox(-5, 3, 33, 34, -6, 2, MOSS)
    return build


def far(v):
    """Lointain, en quelques blocs : 1 à 3 tours évasées, 4 à 6 quartiers en terrasses (coupole, anneau)."""
    def build(g):
        if v <= 3:
            r, h = ((4, 22), (5, 16), (4, 12))[v - 1]
            g.fbox(-r, r, 0, h // 2, -r, r, STONED); g.fbox(-r - 2, r + 2, h // 2, h, -r - 2, r + 2, STONE)
            g.fbox(-r - 2, r + 2, h // 2, h // 2 + 2, -r - 3, -r - 2, OCHRE)
            if v == 1:
                g.fbox(-3, 3, h, h + 3, -3, 3, PATINA); g.fbox(-1, 1, h + 3, h + 5, -1, 1, PATINAD)
            elif v == 2:
                g.fbox(-r - 2, 1, h, h + 6, -r - 2, r + 2, STONEL)
        else:
            a, b = ((16, 12), (12, 16), (18, 9))[v - 4]
            g.fbox(-a, a, 0, b, -10, 10, STONED); g.fbox(-a + 4, a - 3, b, 2 * b, -7, 10, STONE); g.fbox(-a + 8, a - 9, 2 * b, 3 * b, -4, 8, STONEL)
            g.fbox(-a + 4, a - 3, 2 * b - 2, 2 * b, -8, -7, OCHRE)
            if v == 4:
                g.fbox(-a + 10, a - 11, 3 * b, 3 * b + 3, -2, 6, PATINA)
            elif v == 5:
                g.fbox(a - 9, a - 4, 2 * b, 2 * b + 7, -4, 6, STONEL)
            else:
                g.fbox(-3, 3, 3 * b, 3 * b + 9, 1, 3, STONEL); g.fcut(-1, 1, 3 * b + 2, 3 * b + 7, 0, 4)
    return build


def bit(v):
    """Petits vestiges du bord de l'avenue."""
    def build(g):
        if v == 1:     # colonne brisée sur son socle, tambour tombé à côté
            g.fbox(-3, 3, 0, 2, -3, 3, GREY); g.fbox(-2, 2, 2, 8, -2, 2, STONE); g.fbox(1, 2, 2, 8, -2, 2, STONES)
            g.fbox(-2, 2, 5, 6, -3, -2, OCHRE); g.fbox(-2, 0, 8, 11, -2, 2, STONE); g.fbox(0, 2, 8, 9, -2, 2, MOSS)
            g.fbox(3, 7, 0, 3, -2, 1, STONEL); g.fbox(3, 7, 1, 2, -3, -2, OCHRE)
        elif v == 2:   # jarre fendue et touffe fleurie
            g.fbox(-2, 2, 0, 2, -2, 2, RUST); g.fbox(-3, 3, 2, 6, -3, 3, TERRA); g.fbox(-3, 3, 4, 5, -4, -3, OCHREL)
            g.fbox(-2, 2, 6, 8, -2, 2, RUST); g.fbox(-1, 1, 8, 9, -1, 1, TERRA); g.fbox(-4, -3, 3, 6, -1, 1, RUST); g.fbox(3, 4, 3, 6, -1, 1, RUST)
            g.fbox(1, 2, 2, 5, -4, -3, DARK); tuft(g, 4, 0, 3, True)
        else:          # borne à emblème
            g.fbox(-3, 3, 0, 3, -2, 2, STONED); g.fbox(-4, 4, 3, 10, -2, 2, STONE); g.fbox(-5, 5, 10, 12, -3, 3, STONEL)
            emblem(g, 0, 7, -2, 2); g.fbox(-5, -1, 12, 13, -3, 1, MOSS)
    return build


def grass(v):
    """Végétation légère, entre les pierres."""
    def build(g):
        if v == 1:     # dalles disjointes, herbe dans les joints
            g.fbox(-5, -1, 0, 1, -4, 0, STONEL); g.fbox(0, 4, 0, 1, -3, 1, STONE); g.fbox(-4, 0, 0, 1, 1, 4, STONED)
            tuft(g, -1, -1, 3); tuft(g, 2, 2, 2, True)
        elif v == 2:   # petit buisson fleuri
            g.fbox(-3, 3, 0, 3, -3, 3, GREEN); g.fbox(-2, 2, 3, 5, -2, 2, GREENL); g.fbox(-4, -3, 0, 2, -1, 2, GREEN)
            for x, y, z in ((-2, 5, -1), (1, 4, -3), (2, 3, 1)):
                g.fbox(x, x + 1, y, y + 1, z, z + 1, FLOWER)
        else:          # pierres tombées et fougère
            g.fbox(-5, 0, 0, 3, -3, 2, STONE); g.fbox(-5, 0, 2, 3, -4, -3, OCHRE); g.fbox(0, 4, 0, 2, -1, 3, GREYD)
            g.fbox(-1, 1, 0, 4, 2, 4, GREEN); g.fbox(-3, -1, 3, 4, 2, 4, GREENL); g.fbox(1, 3, 3, 5, 2, 4, GREENL)
    return build


# --- repères au-dessus de la piste : pieds hors du couloir (|x| >= 34), rien sous 34 studs au-dessus (Jetpack à 28) ------
def arch(v):
    def build(g):
        if v == 1:      # anneau de pierre géant, entamé à droite ; ses morceaux sont au pied
            right_break = lambda X, Y: ~((X > 12) & (X < 34) & (Y > 50))
            ring_xy(g, 0, 8, 50, 60, -6, 6, STONE, keep=right_break)
            ring_xy(g, 0, 8, 53, 57, -7, 7, OCHRE, keep=right_break)
            ring_xy(g, 0, 8, 48, 50, -5, 5, STONED, keep=lambda X, Y: (Y > 40) & right_break(X, Y))
            for s in (-1, 1):
                x0, x1 = (44, 66) if s > 0 else (-66, -44)
                g.fbox(x0, x1, 0, 5, -10, 10, GREYD); g.fbox(x0, x1, 4, 5, -11, -10, STONEL)
            g.fbox(-5, 5, 60, 70, -8, 8, STONEL); emblem(g, 0, 65, -8, 4); emblem(g, 0, 65, 8, 4, back=True)
            g.fbox(-14, -2, 68, 69, -5, 5, MOSS); g.fbox(-36, -28, 59, 60, -5, 3, MOSS)
            vine(g, -20, 56, 9, -7, -6); vine(g, 6, 58, 7, -7, -6)
            rubble(g, ((60, -16, 6, 5, STONE), (66, -10, 4, 3, OCHRE), (62, 8, 5, 4, STONEL), (68, 0, 3, 2, STONED), (57, 12, 3, 2, OCHRE)))
            g.fbox(60, 66, 5, 6, -16, -10, MOSS); tuft(g, 64, -20, 3, True)
        elif v == 2:    # aqueduc : l'eau de fonte coule encore et se déverse à droite dans un bassin
            for s in (-1, 1):
                def b(x0, x1, *r):
                    g.fbox(*((x0, x1) if s > 0 else (-x1, -x0)), *r)
                b(34, 46, 0, 4, -8, 8, GREYD); b(52, 64, 0, 4, -8, 8, GREYD)
                for x in (35, 53):
                    b(x, x + 10, 4, 36, -6, 6, STONE); b(x + 9, x + 10, 4, 36, -6, 6, STONES); b(x, x + 10, 20, 22, -7, 7, OCHRE)
                b(45, 53, 26, 36, -6, 6, STONE); b(46, 52, 26, 30, -6, 6, STONED)
                b(34, 38, 30, 36, -6, 6, STONEL)
                vine(g, 40 * s, 34, 12, -7, -6)
            g.fbox(-64, 64, 36, 42, -7, 7, STONED); g.fbox(-64, 64, 41, 42, -8, -7, OCHRE)
            g.fbox(-62, 62, 42, 52, -6, 6, STONE)
            for x in range(-60, 60, 12):
                g.fcut(x + 3, x + 9, 42, 49, -7, 7)
                g.fbox(x + 2, x + 10, 49, 50, -7, -6, OCHREL)
            g.fbox(-64, 64, 52, 55, -6, -3, STONEL); g.fbox(-64, 64, 52, 55, 3, 6, STONEL); g.fbox(-64, 64, 52, 54, -3, 3, WATER)
            g.fbox(-64, -56, 54, 55, -3, 3, MOSS); g.fcut(-66, -58, 52, 56, -7, 7)                      # bout gauche cassé
            g.fbox(64, 68, 52, 55, -6, 6, STONEL); g.fbox(64, 68, 52, 54, -3, 3, WATER); g.fbox(66, 68, 54, 56, -3, 3, STONED)
            g.fbox(66, 70, 50, 52, -2, 2, WATER)                                                        # bec de la chute
            g.fbox(62, 76, 0, 2, -10, 10, STONEL); g.fbox(64, 74, 1, 2, -8, 8, WATER); g.fbox(62, 76, 2, 3, -10, -8, STONED)
            tuft(g, 72, -13, 3, True); tuft(g, 60, 10, 2)
        else:           # tours jumelles évasées ; le pont ne tient plus que du côté gauche
            flare(g, -46, 0, 7, 66, 4); dome(g, -46, 0, 72, 8)
            flare(g, 46, 0, 7, 44, 4, True)
            for s in (-1, 1):
                g.fbox(*((36, 57) if s > 0 else (-57, -36)), 0, 4, -11, 11, GREYD)
                emblem(g, s * 46, 26, -8, 4); emblem(g, s * 46, 26, 8, 4, back=True)
                g.fbox(s * 46 - 2, s * 46 + 2, 4, 12, -8, -7, DARK); g.fbox(s * 46 - 3, s * 46 + 3, 12, 13, -8, -7, OCHRE)
            g.fbox(-37, 6, 44, 49, -5, 5, STONED); g.fbox(-37, 2, 49, 51, -5, -3, STONE); g.fbox(-37, -6, 49, 51, 3, 5, STONE)
            g.fbox(-37, 6, 44, 45, -6, -5, OCHRE); g.fbox(2, 8, 45, 49, -4, 2, STONED); g.fbox(6, 10, 46, 49, -3, 0, STONES)
            vine(g, -12, 44, 6, -6, -5); vine(g, -26, 44, 8, -6, -5)
            g.fbox(-18, -8, 51, 52, -5, -3, MOSS)
            for x, y, z in ((36, 41, -3), (35, 44, 2)):                                                # reste du pont, côté droit
                g.fbox(x, x + 3, y, y + 4, z, z + 4, STONED)
            rubble(g, ((58, -14, 6, 4, STONE), (56, 12, 4, 3, STONEL), (64, -4, 3, 2, OCHRE), (61, 6, 3, 2, STONED)))
            tuft(g, 60, -18, 3, True)
    return build


# --- repères de bord de piste (avant -z vers la piste) -----------------------------------------------------------------
def temple(v):
    def build(g):
        g.fbox(-24, 24, 0, 3, -4, 18, GREYD); g.fbox(-24, 24, 2, 3, -5, -4, STONED)
        for i, c in enumerate((STONEL, STONE, STONEL)):
            g.fbox(-8 + i, 8 - i, 0, 1 + i, -10 + 2 * i, -4, c)
        if v == 1:      # grand temple évasé, encore debout ; porte en anneau, coupole de bronze
            g.fbox(-16, 16, 3, 16, 2, 18, STONED); g.fbox(15, 16, 3, 16, 2, 18, GREY)
            g.fbox(-19, 19, 16, 30, 0, 18, STONE); g.fbox(18, 19, 16, 30, 0, 18, STONES)
            g.fbox(-22, 22, 30, 42, -2, 18, STONEL); g.fbox(-22, 22, 30, 32, -3, -2, OCHRE)
            g.fbox(-23, 23, 42, 45, -3, 18, GREY)
            g.fbox(-12, 12, 45, 49, 2, 16, RUST); g.fbox(-12, 12, 45, 46, 1, 2, TERRA); dome(g, 0, 9, 49, 7)
            for x in (-16, -11, 8, 13):
                g.fbox(x, x + 3, 3, 16, -1, 2, STONEL); g.fbox(x - 1, x + 4, 14, 16, -2, 2, OCHRE)
            ring_xy(g, 0, 9, 4.5, 7.5, 0, 2, STONEL, step=1)
            ring_xy(g, 0, 9, 0, 4.5, 0.5, 2, DARK, step=1)
            for x in (-15, -9, 8, 14):
                slit(g, x, 19, 26, 0)
            emblem(g, 0, 37, -2, 5); emblem(g, -14, 37, -2); emblem(g, 14, 37, -2)
            g.fbox(10, 11, 7, 11, 1, 2, DARK); g.fbox(11, 12, 5, 8, 1, 2, DARK)
            g.fbox(-23, -13, 45, 46, -3, 6, MOSS); vine(g, 19, 42, 10, -4, -3); vine(g, -20, 42, 7, -4, -3)
            tuft(g, -22, -8, 3, True); tuft(g, 18, -7, 2)
        elif v == 2:    # moitié gauche debout, moitié droite tombée ; tambours de colonnes couchés
            g.fbox(-22, 0, 3, 34, 4, 18, STONE); g.fbox(-1, 0, 3, 34, 4, 18, STONES)
            g.fbox(0, 8, 3, 22, 8, 18, STONE); g.fbox(8, 18, 3, 11, 10, 18, STONED)
            g.fbox(-23, -2, 34, 38, 2, 18, STONEL); g.fbox(-23, -2, 34, 36, 1, 2, OCHRE); g.fbox(-24, -4, 38, 40, 1, 18, GREY)
            for x, h in ((-21, 34), (-14, 34), (-7, 28), (4, 14), (12, 7)):
                g.fbox(x, x + 4, 3, h, -2, 2, STONEL); g.fbox(x + 3, x + 4, 3, h, -2, 2, STONE)
                if h == 34:
                    g.fbox(x - 1, x + 5, 32, 34, -3, 2, OCHRE)
            g.fbox(-18, -9, 3, 16, 3, 4, DARK); emblem(g, -13, 26, 4, 4)
            for x0, z0 in ((6, -14), (13, -10)):                                                       # tambours couchés
                g.fbox(x0, x0 + 7, 3, 7, z0, z0 + 3, STONEL); g.fbox(x0, x0 + 7, 4, 6, z0 - 1, z0 + 4, STONE); g.fbox(x0 + 3, x0 + 4, 3, 7, z0 - 1, z0 + 4, OCHRE)
            g.fbox(15, 23, 3, 6, 2, 9, RUST); g.fbox(16, 22, 6, 8, 3, 8, TERRA)
            g.fbox(8, 14, 11, 13, 11, 17, GREENL); g.fbox(-24, -14, 40, 41, 1, 10, MOSS)
            vine(g, -3, 34, 12, 3, 4); tuft(g, 20, -6, 3, True); tuft(g, 2, -3, 2)
        else:           # observatoire : tour évasée ouverte, sphère armillaire de bronze au sommet
            g.fbox(-13, 13, 3, 20, 0, 18, STONED); g.fbox(12, 13, 3, 20, 0, 18, GREY)
            g.fbox(-15, 15, 20, 38, -2, 18, STONE); g.fbox(14, 15, 20, 38, -2, 18, STONES)
            g.fbox(-17, 17, 38, 58, -4, 18, STONEL); g.fbox(-17, 17, 38, 40, -5, -4, OCHRE); g.fbox(-18, 18, 58, 61, -5, 19, GREY)
            g.fcut(3, 17, 44, 58, -5, 10); g.fbox(3, 17, 44, 45, -4, 10, BROWN); g.fbox(3, 17, 45, 58, 9, 10, DARK)
            g.fbox(6, 10, 45, 48, 4, 8, BRONZE); g.fbox(12, 15, 45, 51, 5, 8, STONED)                      # étage visible
            g.fbox(-4, 4, 3, 14, -1, 0, DARK); g.fbox(-5, 5, 14, 15, -1, 0, OCHRE); emblem(g, -7, 30, -2, 4)
            slit(g, 6, 24, 33, -2); slit(g, -12, 44, 54, -4)
            g.fbox(-2, 2, 61, 64, 5, 9, BRONZE)
            ring_xy(g, 0, 72, 7, 9, 6, 8, PATINA, step=2)
            ring_zy(g, 7, 72, 7, 9, -1, 1, PATINAD)
            g.fbox(-1, 1, 64, 82, 6, 8, BRONZE); g.fbox(-3, 3, 70, 74, 5, 9, OCHRE)
            g.fbox(15, 23, 3, 8, 2, 10, STONEL); g.fbox(17, 22, 8, 11, 4, 8, STONE)
            g.fbox(-18, -8, 61, 62, -5, 4, MOSS); vine(g, -16, 58, 11, -5, -4); tuft(g, -20, -7, 3, True)
    return build


def heart(v):
    """Ce qu'il reste de ce peuple."""
    def build(g):
        g.fbox(-15, 15, 0, 2, -13, 13, STONED); g.fbox(-16, 16, 0, 1, -14, 14, GREYD)
        if v == 1:      # tête de statue géante à demi enterrée ; sa main sort du sol
            g.fbox(-12, 12, 2, 5, -8, 10, DIRT); g.fbox(-10, 10, 5, 7, -6, 9, DIRT)
            g.fbox(-9, 9, 2, 20, -6, 8, STONE); g.fbox(8, 9, 2, 20, -6, 8, STONES)
            for i, c in enumerate((OCHRE, STONEL, OCHRE)):                                              # coiffe évasée
                g.fbox(-10 - i, 10 + i, 20 + 2 * i, 22 + 2 * i, -7 - i, 9 + i, c)
            g.fbox(-6, 6, 26, 30, -4, 6, STONEL); emblem(g, 0, 28, -4, 2)
            g.fbox(-9, 9, 13, 15, -7, -6, STONEL)                                                       # front
            for x in (-7, 3):
                g.fbox(x, x + 4, 9, 12, -7, -6, DARK); g.fbox(x + 1, x + 3, 12, 13, -7, -6, STONED)
            g.fbox(-2, 2, 6, 13, -8, -6, STONEL); g.fbox(-4, 4, 4, 5, -7, -6, STONED)
            g.fbox(5, 6, 13, 18, -7, -6, DARK); g.fbox(6, 7, 10, 13, -7, -6, DARK)                       # fissure
            g.fbox(-11, -9, 6, 14, -2, 3, STONED); g.fbox(9, 11, 6, 14, -2, 3, STONED)
            g.fbox(-6, 2, 30, 31, -2, 4, MOSS); g.fbox(-1, 2, 31, 33, 0, 3, BROWN); g.fbox(0, 1, 32, 33, 1, 2, STONEL)   # nid
            for x, h in ((10, 7), (12, 9), (14, 8), (16, 5)):                         # main
                g.fbox(x, x + 2, 2, h, -12, -10, STONE)
            g.fbox(9, 18, 2, 4, -12, -8, STONE); g.fbox(8, 10, 2, 6, -10, -8, STONEL)
            tuft(g, -14, -10, 3, True); tuft(g, -6, -11, 2); tuft(g, 6, 9, 2, True)
        elif v == 2:    # mécanisme astronomique : grand anneau de pierre, anneau de bronze, aiguille arrêtée
            g.fbox(-10, 10, 2, 6, -6, 6, GREY); g.fbox(-8, 8, 6, 8, -4, 4, STONEL); g.fbox(-10, 10, 5, 6, -7, -6, OCHRE)
            ring_xy(g, 0, 20, 10, 13, -2, 2, STONE)
            ring_xy(g, 0, 20, 11.5, 12.5, -3, 3, OCHRE, step=1)
            ring_xy(g, 0, 20, 6, 8, -1, 1, PATINA, step=2)
            g.fbox(-1, 1, 9, 31, -1, 1, BRONZE); g.fbox(1, 10, 20, 22, -2, -1, BRONZE); g.fbox(-3, 3, 18, 24, -2, 2, OCHREL)
            g.fbox(-14, -8, 2, 4, 6, 12, STONE); g.fbox(-13, -9, 4, 8, 7, 11, STONEL); g.fbox(-12, -10, 8, 9, 8, 10, PATINAD)
            g.fbox(7, 13, 2, 5, 7, 11, STONED); g.fbox(8, 12, 5, 7, 8, 10, STONE)                         # morceau d'anneau tombé
            g.fbox(-6, 6, 33, 34, -2, 2, MOSS); tuft(g, 10, -9, 3, True); tuft(g, -13, -9, 2)
        else:           # place à gradins, bassin de fonte et son dernier bloc de glace, statue dont il reste les pieds
            for i in range(4):
                g.fbox(-14 + i, 14 - i, 2, 10 - i * 2, 13 - i * 3 - 3, 13 - i * 3, STONE if i % 2 else STONEL)
            g.fbox(-8, 8, 2, 4, -10, -8, GREY); g.fbox(-8, 8, 2, 4, 0, 2, GREY); g.fbox(-8, -6, 2, 4, -8, 0, GREY); g.fbox(6, 8, 2, 4, -8, 0, GREY)
            g.fbox(-6, 6, 2, 3, -8, 0, WATER); g.fbox(1, 4, 3, 5, -6, -3, ICE)
            g.fbox(-14, -8, 2, 6, -11, -5, STONED); g.fbox(-13, -12, 6, 8, -10, -7, STONEL); g.fbox(-10, -9, 6, 8, -10, -7, STONEL)
            g.fbox(-14, -8, 5, 6, -12, -11, OCHRE)
            g.fbox(10, 14, 2, 14, -11, -7, STONE); g.fbox(9, 15, 14, 16, -12, -6, OCHRE); g.fbox(10, 14, 16, 17, -11, -7, MOSS)
            tuft(g, -4, 3, 2, True); tuft(g, 12, -4, 3); g.fbox(-14, -10, 2, 4, 1, 4, GREEN)
    return build


# --- obstacles (échelle 0,5 : 2 briques par stud) ; pierre claire sur les pavés bruns, détails sur la face +z ----------
def lanes(span):
    w = span * 10 - 1                   # demi-largeur en briques : largeur span × 10 - 1 studs
    step = 2 * w // span
    return w, [-w + i * step + step // 2 for i in range(span)]


def o_column(v):    # colonne brisée : 9 studs (18 briques), 6 de profondeur (12), une voie
    def build(g):
        g.fbox(-8, 8, 0, 3, -6, 6, GREY); g.fbox(-8, 8, 2, 3, 5, 6, STONED)
        g.fbox(-6, 6, 3, 13, -5, 5, STONE); g.fbox(5, 6, 3, 13, -5, 5, STONES)
        for x in (-5, -1, 3):
            g.fbox(x, x + 2, 3, 13, 5, 6, STONEL)
        g.fbox(-7, 7, 8, 10, -6, 6, OCHRE)
        top = ((-6, 1), (-1, 6), (-4, 4))[v - 1]
        g.fbox(top[0], top[1], 13, 18, -5, 5, STONEL); g.fbox(*((1, 6), (-6, -1), (4, 6))[v - 1], 13, 15, -5, 2, STONEL)
        g.fbox(top[0], top[1], 17, 18, -5, 1, MOSS)
        if v == 2:
            g.fbox(3, 8, 3, 6, 3, 6, GREEN); g.fbox(4, 5, 6, 7, 4, 5, FLOWER)
        elif v == 3:
            g.fbox(-2, -1, 4, 8, 5, 6, DARK); g.fbox(-1, 0, 10, 13, 5, 6, DARK)
    return build


def o_statue(v):    # statue du peuple oublié : 15 studs (30 briques), 4 de profondeur (8)
    def build(g):
        g.fbox(-7, 7, 0, 4, -4, 4, GREY); g.fbox(-7, 7, 3, 4, 3, 4, STONED); emblem(g, 0, 2, 3, 2, back=True)
        g.fbox(-4, 4, 4, 12, -2, 2, STONED); g.fbox(-4, 4, 4, 12, 2, 3, STONE)                      # robe
        g.fbox(-6, 6, 12, 20, -3, 3, STONE); g.fbox(5, 6, 12, 20, -3, 3, STONES); g.fbox(-6, 6, 12, 13, -3, 4, OCHRE)
        g.fbox(-8, 8, 16, 21, -3, 3, STONEL); g.fbox(-2, 2, 13, 17, 3, 4, OCHREL)
        if v != 2:
            g.fbox(-4, 4, 21, 26, -3, 3, STONE); g.fbox(-6, 6, 26, 28, -4, 4, OCHRE); g.fbox(-4, 4, 28, 30, -3, 3, STONEL)
            for x in (-3, 1):
                g.fbox(x, x + 2, 23, 25, 3, 4, DARK)
        else:          # la tête est tombée : il reste la coiffe, de travers
            g.fbox(-4, 3, 21, 24, -3, 3, STONED); g.fbox(-6, 2, 24, 26, -4, 3, OCHRE); g.fbox(-4, 0, 26, 30, -3, 2, STONEL)
        g.fbox(*((-8, -6, 8, 16), (6, 8, 8, 16), (-8, -6, 10, 16))[v - 1], -2, 2, STONED)
        if v == 3:     # bras brisé, liane
            g.fbox(5, 8, 4, 16, -1, 3, STONED); g.fbox(6, 7, 4, 14, 3, 4, GREEN); g.fbox(5, 6, 8, 11, 3, 4, GREENL)
        else:
            g.fbox(-7, -3, 20, 21, -3, 3, MOSS)
    return build


def o_stele(v):     # tourelle évasée : 12 studs (24 briques), 5 de profondeur (10)
    def build(g):
        g.fbox(-5, 5, 0, 8, -3, 3, STONED); g.fbox(4, 5, 0, 8, -3, 3, GREY)
        g.fbox(-6, 6, 8, 15, -4, 4, STONE); g.fbox(5, 6, 8, 15, -4, 4, STONES)
        g.fbox(-8, 8, 15, 21, -5, 5, STONEL); g.fbox(-8, 8, 15, 17, -5, 5, (OCHRE, RUST, OCHRE)[v - 1])
        emblem(g, 0, 11, 4, 2, back=True)
        for x0, x1 in (((-8, -3), (3, 8)), ((-8, 2),), ((-2, 8),))[v - 1]:
            g.fbox(x0, x1, 21, 24, -5, 5, STONEL); g.fbox(x0, x1, 23, 24, -5, 1, MOSS)
        g.fbox(*((4, 7), (-7, -4), (4, 8))[v - 1], 0, 3, 1, 5, GREY)
        if v == 2:
            g.fbox(-3, -2, 1, 6, 3, 4, DARK)
        else:
            g.fbox(-5, -3, 0, 2, 3, 5, GREEN)
    return build


def o_gutter(v, span):   # caniveau d'eau de fonte : 1 stud au plus (2 briques), 5 de profondeur (10)
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 2, -5, -3, STONEL); g.fbox(-w, w, 0, 2, 3, 5, STONEL); g.fbox(-w, w, 1, 2, 4, 5, OCHRE if v == 2 else STONE)
        g.fbox(-w, w, 0, 1, -3, 3, WATER)
        for cx in xs:
            g.fbox(cx - 5 + v, cx - 1 + v, 1, 2, 3, 4, OCHRE); g.fbox(cx + 4, cx + 6, 1, 2, -2, 0, GREEN)
            g.fbox(cx - 7, cx - 5, 0, 1, -1, 1, STONED); g.fbox(cx + 1, cx + 2, 0, 1, 1, 2, '8cbcb0')
    return build


def o_drum(v, span):     # colonne couchée : 2,5 studs (5 briques), 4 de profondeur (8)
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 5, -3, 3, STONE); g.fbox(-w, w, 1, 4, -4, 4, STONE); g.fbox(-w, w, 4, 5, -3, 3, STONEL)
        g.fbox(-w, w, 1, 4, 3, 4, STONES)
        for i, cx in enumerate(xs):
            g.fbox(cx - 8 + v * 2, cx - 6 + v * 2, 0, 5, -4, 4, OCHRE if (i + v) % 2 else RUST)
            g.fbox(cx + 4, cx + 5, 0, 5, -4, 4, GREYD)
            for dx in (-3, 1):
                g.fbox(cx + dx, cx + dx + 1, 1, 4, 3, 4, STONED)                                      # cannelures
            if (i + v) % 3 == 0:
                g.fbox(cx - 2, cx + 2, 4, 5, -3, 1, MOSS)
    return build


def o_paving(v, span):   # pavés fendus, toujours visibles : 8 studs de profondeur (16)
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 1, -8, 8, STONE)
        for cx in xs:
            g.fbox(cx - 8, cx + 8, 0, 1, -8, -7, STONEL); g.fbox(cx - 8, cx + 8, 0, 1, 7, 8, STONEL)
            for z, dx in (((-5, -2), (0, 1), (5, -1)), ((-6, 1), (-1, -2), (4, 2)), ((-4, 0), (2, -3), (6, 1)))[v - 1]:
                g.fbox(cx - 6 + dx, cx + 6 + dx, 1, 2, z, z + 1, DARK)
            g.fbox(cx + 6, cx + 7, 1, 2, -2, 0, GREEN); g.fbox(cx - 1, cx + 1, 1, 2, -1 - v % 2, 1 - v % 2, OCHRE)
    return build


def o_lintel(v, span):   # portique bas : dessous à 4 studs (8 briques ; collision à 3,6)
    def build(g):
        w, xs = lanes(span)
        for x0 in (-w - 1, w - 2):
            g.fbox(x0, x0 + 3, 0, 8, -4, 4, STONED); g.fbox(x0, x0 + 3, 0, 2, -5, 5, GREY); g.fbox(x0, x0 + 3, 6, 8, -5, 5, OCHRE)
        g.fbox(-w - 1, w + 1, 8, 13, -4, 4, STONE); g.fbox(-w - 1, w + 1, 8, 9, -4, 5, STONED); g.fbox(-w - 1, w + 1, 13, 15, -5, 5, OCHRE)
        g.fbox(-w - 1, w + 1, 15, 16, -4, 4, STONEL)
        vine(g, w - 1, 8, 6, 4, 5); vine(g, -w, 7, 5, 4, 5)
        for i, cx in enumerate(xs):
            emblem(g, cx, 11, 4, 2, back=True)
            if (i + v) % 2:
                g.fbox(cx - 5, cx + 5, 16, 18, -4, 3, STONEL); g.fbox(cx - 5, cx - 1, 18, 19, -4, 1, MOSS)
            elif v == 3:
                g.fbox(cx + 3, cx + 6, 16, 18, -2, 2, GREEN)
            else:
                g.fbox(cx - 2, cx + 2, 16, 17, -3, 3, STONED)
    return build


def o_pit(v, span):      # tronçon de rue effondrée : 10 studs de long (20 briques) ; trois par obstacle
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 1, -10, 10, DARK)
        for x0 in (-w - 1, w - 1):
            g.fbox(x0, x0 + 2, 0, 2, -10, 10, STONEL)
        for i, cx in enumerate(xs):
            z = (v * 5 + i * 7) % 12 - 9
            g.fbox(cx - 6, cx - 2, 0, 2, z, z + 5, GREYD); g.fbox(cx - 6, cx - 2, 1, 2, z, z + 1, STONED)
            g.fbox(cx + 2, cx + 5, 0, 2, -z - 5, -z - 1, BROWN)
            if (i + v) % 2:
                g.fbox(cx - 1, cx + 3, 0, 1, z + 2, z + 6, WATER)
            else:
                g.fbox(cx + 5, cx + 7, 0, 2, z, z + 2, OCHRE)
    return build


def o_keystone(v):  # chapiteau qui tombe : 7 studs (14 briques)
    def build(g):
        g.fbox(-4, 4, 0, 4, -4, 4, STONED); g.fbox(-6, 6, 4, 8, -5, 5, STONE); g.fbox(-8, 8, 8, 12, -7, 7, STONEL)
        g.fbox(-8, 8, 8, 9, -7, 7, (OCHRE, RUST, OCHREL)[v - 1]); g.fbox(-6, 6, 4, 5, -5, 5, OCHRE)
        emblem(g, 0, 10, 7, 2, back=True); emblem(g, 0, 10, -7, 2)
        g.fbox(*((-8, 2), (-3, 8), (-5, 5))[v - 1], 12, 14, -6, 6, GREY)
        g.fbox(*((-6, -2), (2, 6), (-2, 2))[v - 1], 13, 14, -4, 2, MOSS)
    return build


def o_sphere(v):    # sphère de pierre gravée, roulante : 7 studs (14 briques)
    def build(g):
        for r, y0, y1 in ((4, 0, 2), (6, 2, 4), (7, 4, 10), (6, 10, 12), (4, 12, 14)):
            c = STONED if y0 in (2, 10) else STONE
            g.fbox(-r, r, y0, y1, -r + 1, r - 1, c); g.fbox(-r + 1, r - 1, y0, y1, -r, r, c)
        g.fbox(-7, 7, 6, 8, -6, 6, OCHRE)                                                                 # bandeau
        for z0, z1 in ((6, 8), (-8, -6)):
            g.fbox(-4, 4, 3, 11, z0, z1, OCHRE); g.fbox(-3, 3, 4, 10, z0, z1, DARK); g.fbox(-2, 2, 5, 9, z0, z1, OCHREL); g.fbox(-1, 1, 6, 8, z0, z1, RUST)
        g.fbox(-8, -6, 5, 9, -2, 2, RUST); g.fbox(6, 8, 5, 9, -2, 2, RUST); g.fbox(*((-3, 0), (0, 3), (-1, 2))[v - 1], 12, 14, -4, 1, GREYD)
    return build


def o_piston(v):    # dalle à pilier, partie toujours visible : le pilier sort du sol
    def build(g):
        g.fbox(-8, 8, 0, 1, -5, 5, STONEL); g.fbox(-6, 6, 0, 2, -4, 4, RUST); g.fbox(-5, 5, 0, 2, -3, 3, DARK); g.fbox(-4, 4, 0, 2, -2, 2, OCHRE)
        g.fbox(-2, 2, 1, 2, -1, 1, OCHREL)
        for x, h in (((-8, 4), (6, 3)), ((-8, 3), (6, 5)), ((-8, 2), (6, 4)))[v - 1]:
            g.fbox(x, x + 2, 0, h, -5, -2, STONE); g.fbox(x, x + 2, 0, 2, 2, 5, GREY); g.fbox(x, x + 2, h - 1, h, -5, -4, MOSS)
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
    PROPS['RuFar%d' % _v] = far(_v)
for _v in (1, 2, 3):
    for _base, _fn in dict(RuHouse=house, RuTower=tower, RuBit=bit, RuGrass=grass, RuArch=arch, RuTemple=temple, RuHeart=heart,
                           BrokenColumn=o_column, ForgottenStatue=o_statue, FlaredStele=o_stele, FallingKeystone=o_keystone, RollingSphere=o_sphere, StonePiston=o_piston).items():
        PROPS['%s%d' % (_base, _v)] = _fn(_v)
    for _base, _fn in dict(MeltGutter=o_gutter, FallenColumn=o_drum, CrackedPaving=o_paving, BrokenLintel=o_lintel, SunkenStreet=o_pit).items():
        for _s in range(1, 6):
            PROPS['%s%d_%d' % (_base, _v, _s)] = _fn(_v, _s)
PROPS = {name: (fn, size(fn), DECOR_GLOW) for name, fn in PROPS.items()}


# Auto-contrôle appelé par voxel_to_luau.py sur chaque prop (kind : briques pleines, x et z centrés en N // 2).
# Gabarits des ObstacleTypes (en briques, échelle 0,5) : (demi-largeur, hauteur, demi-profondeur).
LIMITS = dict(BrokenColumn=(9, 18, 6), ForgottenStatue=(9, 30, 4), FlaredStele=(9, 24, 5), FallingKeystone=(9, 14, 8), RollingSphere=(9, 14, 8), StonePiston=(9, 8, 5),
              MeltGutter=(None, 2, 5), FallenColumn=(None, 5, 4), CrackedPaving=(None, 2, 8), SunkenStreet=(None, 2, 10))


def selfcheck(name, kind):
    xs, ys, zs = np.nonzero(kind)
    xs, zs = xs - kind.shape[0] // 2, zs - kind.shape[2] // 2
    base = name.split('_')[0].rstrip('0123456789')
    if base == 'RuArch':     # couloir de ±31 studs libre, rien sous 34 studs au-dessus (Jetpack à 28)
        assert not np.any((np.abs(xs + .5) < 31) & (ys < 34)), name
    elif base in LIMITS:
        mx, my, mz = LIMITS[base]
        assert ys.max() < my and np.abs(zs + .5).max() < mz and (mx is None or np.abs(xs + .5).max() < mx), (name, xs.min(), xs.max(), ys.max(), zs.min(), zs.max())
    elif base == 'BrokenLintel':   # rien sous 4 studs (8 briques) au-dessus des voies
        w = int(name.split('_')[1]) * 10 - 1
        assert not np.any((np.abs(xs + .5) < w - 3) & (ys < 8)), name


if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    name = next((a for a in argv if a in PROPS), 'RuArch1')
    fn, sz, glow = PROPS[name]
    g = Grid(*sz, R=3)
    fn(g)
    g.export(name, HERE, glow=glow)
