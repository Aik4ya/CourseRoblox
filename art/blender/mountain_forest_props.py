# GREEDRUSH - forêt montagneuse (zone 6) en voxel : décor, repères et obstacles, 3 versions de chaque modèle.
#   py art/blender/mountain_forest_props.py   -> src/shared/Run/Biomes/MountainForestProps.luau
# Même format que les autres zones (VoxelModel), mais autonome : seul numpy est nécessaire (pas de Blender ni de bld.py).
# Coordonnées en briques : x/z centrés, y depuis le sol, avant = -z. Le dernier bloc posé remplace les précédents.
#   * décor et repères à 1 stud par brique ; un repère de bord de piste a son avant (-z) tourné vers la piste ;
#   * obstacles à 0,5 stud par brique (dimensions des ObstacleTypes de MountainForest.luau) ; le coureur arrive par +z.
import os
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'src', 'shared', 'Run', 'Biomes', 'MountainForestProps.luau')

GLOW = 1 << 24                                                     # couleur + GLOW = bloc lumineux (Neon)
CYAN, TURQ = 0x28DCFF | GLOW, 0x14E6B4 | GLOW                      # lueurs : cristal, sève et eau
CRY, CRYL, CRYD = 0x52C8E6, 0xB4F2FC, 0x2E9CC4                     # cristal mat
BARK, BARKD, BARKL = 0x7A5A46, 0x5C4438, 0x9A7658
EM, EMD, EML = 0x22A45C, 0x147A4C, 0x56CC72                        # feuillage émeraude
TQ, TQL = 0x2CBEA0, 0x7CE6CC                                       # feuillage gagné par les cristaux
ROCK, ROCKD, ROCKL = 0x82948E, 0x62746E, 0xA8BAB2
MOSS, MOSSL = 0x4CAE4E, 0x7CD060
WATER, WATERD, FOAM = 0x28B4D2, 0x147896, 0xE4FAFF
PINK = 0xF48CC0


class Grid:
    def __init__(s):
        s.ops = []

    def box(s, x0, x1, y0, y1, z0, z1, c):
        assert x1 > x0 and y1 > y0 and z1 > z0 and y0 >= 0, (x0, x1, y0, y1, z0, z1)
        s.ops.append((x0, x1, y0, y1, z0, z1, c))

    def cut(s, *b):
        s.box(*b, -1)

    def blocks(s):
        """Blocs (x0, y0, z0, sx, sy, sz, couleur) : briques visibles fusionnées, briques cachées en joker."""
        cx = max(max(-o[0], o[1]) for o in s.ops)
        cz = max(max(-o[4], o[5]) for o in s.ops)
        ny = max(o[3] for o in s.ops)
        key = np.full((2 * cx, ny, 2 * cz), -1, np.int64)
        for x0, x1, y0, y1, z0, z1, c in s.ops:
            key[x0 + cx:x1 + cx, y0:y1, z0 + cz:z1 + cz] = c
        solid = key >= 0
        pad = np.pad(solid, 1)
        hidden = solid.copy()
        for ax in range(3):
            for d in (1, -1):
                hidden &= np.roll(pad, d, ax)[1:-1, 1:-1, 1:-1]
        glow = key >= GLOW
        done = hidden.copy()
        out = []

        def ok(a, b, c):
            if a[1] > key.shape[0] or b[1] > ny or c[1] > key.shape[2]:
                return False
            r = (slice(*a), slice(*b), slice(*c))
            same = (key[r] == k) & ~done[r]
            return bool(np.all(same | (hidden[r] & (glow[r] == (k >= GLOW)))))

        for y in range(ny):
            for z in range(key.shape[2]):
                for x in range(key.shape[0]):
                    if done[x, y, z] or not solid[x, y, z]:
                        continue
                    k = key[x, y, z]
                    x1, z1, y1 = x + 1, z + 1, y + 1
                    while ok((x1, x1 + 1), (y, y1), (z, z1)): x1 += 1
                    while ok((x, x1), (y, y1), (z1, z1 + 1)): z1 += 1
                    while ok((x, x1), (y1, y1 + 1), (z, z1)): y1 += 1
                    done[x:x1, y:y1, z:z1] = True
                    out.append((x - cx, y, z - cz, x1 - x, y1 - y, z1 - z, int(k)))
        return out, (2 * cx, ny, 2 * cz)


def crystal(g, x, z, y, h, w=2, lit=CYAN):
    """Cristal : fût mat, arête claire (grands cristaux seulement), pointe lumineuse."""
    g.box(x, x + w, y, y + h, z, z + w, CRY)
    if w > 2:
        g.box(x, x + 1, y, y + h, z, z + 1, CRYL)
    t = max(1, h // 4)
    if w > 2:
        g.box(x + 1, x + w - 1, y + h, y + h + t, z + 1, z + w - 1, lit)
    else:
        g.box(x, x + w, y + h - t, y + h, z, z + w, lit)


def tuft(g, x0, x1, y, z0, z1):
    g.box(x0, x1, y, y + 1, z0, z1, MOSS)
    if x1 - x0 > 4 and z1 - z0 > 4:
        g.box(x0 + 1, x1 - 2, y + 1, y + 2, z0 + 1, z1 - 2, MOSSL)


# --- décor (1 stud par brique) ---------------------------------------------------------------------------------------
def tree(v):
    def build(g):
        if v == 1:    # grand arbre rond, cristaux dans le tronc et le feuillage
            g.box(-2, 2, 0, 11, -2, 2, BARK)
            g.box(-8, 8, 11, 18, -7, 7, EMD); g.box(-6, 6, 18, 23, -6, 6, EM); g.box(-4, 4, 23, 26, -4, 4, EML)
            crystal(g, 2, -1, 3, 5); crystal(g, 8, 0, 13, 6); crystal(g, -8, -9, 14, 6); crystal(g, -1, -1, 26, 5)
        elif v == 2:  # conifère en étages, pointe de cristal
            g.box(-1, 1, 0, 4, -1, 1, BARKD)
            for i, w in enumerate((7, 6, 4, 3)):
                g.box(-w, w, 4 + i * 6, 10 + i * 6, -w, w, (EMD, EM, TQ, EML)[i])
            crystal(g, -1, -1, 28, 6); crystal(g, 5, 4, 10, 4); crystal(g, -7, -6, 10, 5)
        else:         # arbre parasol tordu, lianes lumineuses
            for i in range(3):
                g.box(-2 + i * 2, 2 + i * 2, i * 7, i * 7 + 7, -2, 2, BARKL if i == 1 else BARK)
            g.box(-7, 12, 21, 25, -8, 8, TQ); g.box(-4, 10, 25, 28, -6, 6, EM)
            for x, z, h in ((-7, -8, 7), (11, -5, 8), (8, 7, 6), (-5, 7, 5)):
                g.box(x, x + 1, 21 - h, 21, z, z + 1, TURQ)
            crystal(g, -4, -1, 1, 6)
    return build


def far(v):
    """Petits massifs lointains, en quelques blocs : 1 à 3 arbres, 4 à 6 cristaux."""
    def build(g):
        if v <= 3:
            w, h = ((7, 8), (6, 11), (8, 6))[v - 1]
            g.box(-2, 2, 0, 8, -2, 2, BARK); g.box(-w, w, 8, 8 + h, -w, w, (EMD, EM, TQ)[v - 1]); g.box(-4, 4, 8 + h, 13 + h, -4, 4, (EM, EML, TQL)[v - 1])
            g.box(-1, 1, 13 + h, 17 + h, -1, 1, CYAN)
        else:
            for x, z, h in (((-4, -2, 20), (2, 0, 12)), ((-3, -2, 26), (3, -3, 15)), ((-6, -2, 14), (0, -2, 22)))[v - 4]:
                g.box(x, x + 5, 0, h, z, z + 5, CRY); g.box(x + 1, x + 4, h, h + 5, z + 1, z + 4, CYAN)
    return build


def rock(v):
    def build(g):
        if v == 1:
            g.box(-6, 6, 0, 5, -5, 5, ROCK); g.box(-4, 5, 5, 8, -4, 4, ROCKL); tuft(g, -4, 4, 8, -3, 3)
            crystal(g, 4, 3, 2, 7); crystal(g, -7, -2, 0, 6)
        elif v == 2:
            g.box(-7, 4, 0, 4, -4, 5, ROCKD); g.box(-5, 6, 2, 7, -5, 3, ROCK); tuft(g, -4, 5, 7, -4, 2)
            for x, z, h in ((-2, -6, 6), (1, -7, 9), (3, -6, 5)):
                crystal(g, x, z, 0, h)
        else:
            g.box(-5, 5, 0, 6, -5, 5, ROCKL); g.box(-6, 6, 1, 4, -4, 4, ROCK); tuft(g, -4, 4, 6, -4, 4)
            crystal(g, -1, -1, 7, 7, 3); crystal(g, 2, 2, 7, 4)
    return build


def bush(v):
    def build(g):
        g.box(-4, 4, 0, 4, -3, 3, EMD); g.box(-3, 3, 3, 6, -3, 2, (EM, EML, TQ)[v - 1])
        if v == 1:
            crystal(g, 2, -4, 1, 5); crystal(g, -4, 2, 1, 4)
        elif v == 2:
            for x, z in ((-4, -4), (0, -4), (3, 2), (-2, 2)):
                g.box(x, x + 1, 4, 5, z, z + 1, PINK)
        else:
            for x, z in ((-3, -3), (2, -2), (0, 1)):
                g.box(x, x + 1, 6, 7, z, z + 1, TURQ)
    return build


def plant(v):
    def build(g):
        if v == 1:    # crosse de fougère enroulée, bulbe lumineux
            g.box(-1, 1, 0, 11, -1, 1, EMD); g.box(1, 6, 9, 11, -1, 1, EM); g.box(4, 6, 5, 9, -1, 1, EM); g.box(2, 4, 5, 7, -1, 1, TURQ)
            g.box(-4, -1, 3, 4, -1, 1, EML); g.box(-1, 1, 5, 6, 1, 4, EML)
        elif v == 2:  # fleur de cristal
            g.box(-1, 1, 0, 6, -1, 1, EMD); g.box(-4, -1, 0, 2, -1, 1, EM); g.box(1, 4, 1, 3, -1, 1, EM)
            g.box(-3, 3, 6, 8, -3, 3, CRY)
            for x, z in ((-4, -1), (2, -1), (-1, -4), (-1, 2)):
                g.box(x, x + 2, 7, 10, z, z + 2, CRYL)
            g.box(-1, 1, 8, 10, -1, 1, CYAN)
        else:         # trois champignons translucides
            for x, z, h, w in ((-3, 0, 7, 3), (2, -2, 5, 2), (2, 3, 3, 2)):
                g.box(x - 1, x + 1, 0, h, z - 1, z + 1, ROCKL); g.box(x - w, x + w, h, h + 2, z - w, z + w, TQ)
                g.box(x - w + 1, x + w - 1, h + 2, h + 3, z - w + 1, z + w - 1, TURQ)
    return build


def spire(v):
    """Grande formation cristalline, prise dans la roche et la mousse."""
    def build(g):
        g.box(-9, 9, 0, 3, -8, 8, ROCKD); g.box(-7, 8, 3, 6, -6, 7, ROCK); tuft(g, -7, 7, 6, -6, 6)
        sets = (((-3, -3, 20, 6), (4, 0, 13, 4), (-7, 1, 10, 4), (0, 4, 8, 3)),
                ((-6, -2, 15, 5), (1, -3, 22, 5), (5, 3, 9, 3)),
                ((-2, -2, 16, 4), (-8, -4, 8, 3), (4, -5, 11, 3), (4, 3, 13, 3), (-6, 4, 11, 3)))[v - 1]
        for x, z, h, w in sets:
            crystal(g, x, z, 4, h, w)
        if v == 2:    # racine qui enlace le cristal
            for y, x0, x1 in ((6, -7, 7), (11, -7, 7), (17, 0, 7)):
                g.box(x0, x1, y, y + 2, -4, 3, BARK)
            g.box(1, 6, 8, 11, -3, 2, CRY); g.box(1, 6, 13, 17, -3, 2, CRY)
    return build


# --- repères au-dessus de la piste : pieds hors du couloir (|x| >= 34), rien sous 34 studs au-dessus (Jetpack à 28) ------
def arch(v):
    def build(g):
        for s in (-1, 1):
            def b(x0, x1, *r):
                g.box(*((x0, x1) if s > 0 else (-x1, -x0)), *r)
            if v == 1:    # deux arbres géants dont les branches se rejoignent
                b(34, 48, 0, 5, -8, 8, BARKD); b(36, 46, 0, 42, -5, 5, BARK); b(39, 41, 4, 38, -6, -5, TURQ); b(39, 41, 4, 38, 5, 6, TURQ)
                b(22, 40, 38, 44, -3, 3, BARK); b(10, 24, 42, 46, -3, 3, BARKL)
                b(26, 56, 44, 54, -12, 12, EMD); b(30, 52, 54, 60, -9, 9, EM); b(36, 46, 60, 64, -5, 5, EML)
                b(8, 28, 46, 52, -7, 7, EM)
                for x, z, h in ((14, -5, 5), (21, 4, 8), (28, -8, 7)):
                    b(x, x + 1, 46 - h, 46, z, z + 1, EMD); b(x, x + 1, 45 - h, 47 - h, z, z + 1, TURQ)
            elif v == 2:  # arche de roche moussue, cascade sur chaque pied
                b(34, 48, 0, 44, -7, 7, ROCK); b(33, 50, 0, 4, -9, 9, ROCKD); b(34, 48, 20, 23, -7, 7, ROCKL)
                b(24, 34, 37, 48, -6, 6, ROCKL); b(12, 24, 41, 51, -6, 6, ROCK); b(0, 12, 43, 53, -6, 6, ROCKL)
                b(12, 48, 51, 53, -6, 6, MOSS); b(34, 46, 44, 51, -6, 6, ROCK); b(0, 30, 53, 54, -5, 5, MOSSL)
                for z0, z1 in ((7, 8), (-8, -7)):
                    b(38, 44, 4, 50, z0, z1, WATER); b(40, 41, 4, 50, z0, z1, CYAN)
                b(36, 46, 3, 5, 7, 10, FOAM); b(36, 46, 3, 5, -10, -7, FOAM)
            else:         # racines géantes enlacées autour d'un grand cristal
                b(34, 44, 0, 30, -5, 5, BARKD); b(30, 40, 35, 44, -5, 5, BARK); b(34, 42, 28, 38, -5, 5, BARK)
                b(16, 32, 41, 47, -4, 4, BARKL); b(0, 18, 44, 49, -4, 4, BARK)
                b(44, 50, 0, 16, -4, 4, BARK); b(20, 38, 47, 50, -5, 5, EM); b(34, 46, 44, 49, -7, 7, EMD)
                crystal_x = 46 if s > 0 else -50
                crystal(g, crystal_x, -2, 16, 14, 4)
        if v == 1:
            crystal(g, -3, -3, 46, 10, 6); g.box(-10, 10, 44, 47, -3, 3, BARKL)
        elif v == 2:
            for x, h, w in ((-9, 8, 4), (-3, 15, 6), (5, 10, 4)):
                crystal(g, x, -w // 2, 53, h, w)
        else:
            crystal(g, -4, -4, 40, 22, 8); g.box(-6, 6, 45, 48, -5, 5, BARK)
            for x in (-28, -19, 18, 27):
                g.box(x, x + 1, 36, 42, 0, 1, EMD); g.box(x, x + 1, 36, 38, 0, 1, TURQ)
    return build


# --- repères de bord de piste (avant -z vers la piste) -----------------------------------------------------------------
def waterfall(v):
    """Falaise verte et sa cascade turquoise, qui tombe dans un bassin."""
    def build(g):
        g.box(-18, 18, 0, 16, 0, 18, ROCKD); g.box(-15, 16, 16, 28, 4, 18, ROCK); g.box(-18, 18, 16, 17, 0, 4, MOSS)
        g.box(-10, 12, 28, 36 if v != 2 else 32, 8, 18, ROCKL)
        tuft(g, -15, 16, 28, 4, 9); tuft(g, -10, 12, 36 if v != 2 else 32, 8, 18)
        x0, x1 = ((-4, 4), (-9, -3), (2, 8))[v - 1]
        for a, b in (((x0, x1),) if v != 2 else ((-9, -3), (4, 9))):
            g.box(a, b, 28, 30, 3, 8, WATER); g.box(a, b, 16, 30, 3, 4, WATER); g.box(a, b, 17, 18, 0, 4, WATER)
            g.box(a, b, 2, 18, -1, 0, WATER)
            g.box(a + 1, a + 2, 17, 30, 3, 4, CYAN); g.box(b - 2, b - 1, 2, 18, -1, 0, CYAN)
            g.box(a - 1, b + 1, 1, 4, -3, -1, FOAM)
        g.box(-13, 13, 0, 1, -13, 0, ROCKL); g.box(-11, 11, 0, 1, -11, 0, WATER)
        g.box(-7, -3, 0, 1, -8, -7, CYAN); g.box(3, 8, 0, 1, -6, -5, CYAN)
        for x, z, h in (((-15, -3, 7), (12, -4, 9), (14, 2, 20)), ((-15, -4, 9), (13, -3, 6), (-1, 1, 24)), ((-16, -3, 10), (13, -2, 6), (-12, 5, 33)))[v - 1]:
            crystal(g, x, z, 0, h, 3)
    return build


def heart(v):
    """Cœur de la forêt : un cristal géant que la nature a adopté."""
    def build(g):
        if v == 1:    # arbre-cœur : tronc ouvert sur un cristal
            g.box(-9, 9, 0, 3, -8, 8, BARKD); g.box(-7, 7, 3, 24, -5, 6, BARK); g.cut(-4, 4, 5, 19, -5, 2)
            g.box(-4, 4, 5, 19, 1, 2, BARKD); crystal(g, -2, -3, 5, 10, 4)
            g.box(-16, 16, 24, 32, -12, 13, EMD); g.box(-13, 13, 32, 39, -9, 10, EM); g.box(-7, 8, 39, 43, -5, 6, EML)
            g.box(-19, -12, 26, 31, -6, 5, TQ); g.box(13, 19, 27, 33, -4, 7, TQ)
            for x, z, h in ((-14, -11, 8), (-6, -12, 5), (7, -12, 7), (14, -9, 9)):
                g.box(x, x + 1, 24 - h, 24, z, z + 1, EMD); g.box(x, x + 1, 23 - h, 25 - h, z, z + 1, TURQ)
        elif v == 2:  # lotus de cristal sur un étang
            g.box(-16, 16, 0, 1, -14, 14, ROCKL); g.box(-14, 14, 0, 1, -12, 12, WATER); g.box(-11, -6, 0, 1, -9, -8, CYAN); g.box(5, 11, 0, 1, 8, 9, CYAN)
            g.box(-8, 8, 1, 4, -8, 8, EM); g.box(-6, 6, 4, 7, -6, 6, TQ)
            for x, z in ((-10, -2), (6, -2), (-2, -10), (-2, 6)):
                g.box(x, x + 4, 4, 14, z, z + 4, CRY); g.box(x, x + 1, 4, 14, z, z + 1, CRYL); g.box(x + 1, x + 3, 14, 17, z + 1, z + 3, CRYL)
            for x, z in ((-7, -7), (4, -7), (-7, 4), (4, 4)):
                g.box(x, x + 3, 6, 18, z, z + 3, CRYL)
            crystal(g, -3, -3, 7, 18, 6)
        else:         # cercle de pierres dressées, cristal au centre
            g.box(-15, 15, 0, 2, -14, 14, MOSS); g.box(-12, 12, 2, 3, -11, 11, MOSSL)
            for x, z, h in ((-13, -3, 17), (-8, 8, 20), (4, 8, 18), (9, -3, 16)):
                g.box(x, x + 4, 2, h, z, z + 3, ROCK); g.box(x, x + 4, h, h + 1, z, z + 3, MOSS); g.box(x + 1, x + 3, 7, 12, z - 1, z, TURQ)
            crystal(g, -3, -3, 3, 20, 6); crystal(g, 4, -2, 3, 8, 3); crystal(g, -7, 0, 3, 10, 3)
    return build


# --- obstacles (échelle 0,5 : 2 briques par stud) ------------------------------------------------------------------
def lanes(span):
    w = span * 10 - 1                   # demi-largeur en briques : largeur span × 10 - 1 studs
    step = 2 * w // span
    return w, [-w + i * step + step // 2 for i in range(span)]


def o_rock(v):      # 9 studs (18 briques), 6 de profondeur (12), une voie
    def build(g):
        if v == 1:
            g.box(-8, 8, 0, 10, -6, 6, ROCK); g.box(-6, 6, 10, 14, -5, 5, ROCKL); tuft(g, -5, 5, 14, -4, 4)
            crystal(g, 2, 2, 12, 6, 3); crystal(g, -7, 3, 4, 10, 3)
        elif v == 2:
            g.box(-8, -2, 0, 14, -5, 6, ROCKD); g.box(2, 8, 0, 12, -6, 5, ROCK); g.box(-2, 2, 0, 12, -4, 5, CRY); g.box(-1, 1, 2, 12, 5, 6, CYAN)
            g.box(-8, -2, 14, 16, -5, 6, MOSS); g.box(2, 8, 12, 14, -6, 5, MOSS); g.box(-2, 2, 12, 18, -3, 3, CRYL)
        else:
            g.box(-7, 7, 0, 6, -6, 6, ROCKD); g.box(-8, 8, 4, 12, -5, 5, ROCK); tuft(g, -7, 7, 12, -4, 4)
            for x in (-6, -1, 4):
                crystal(g, x, 3, 11, 7 if x == -1 else 5)
    return build


def o_tree(v):      # 15 studs (30 briques), 4 de profondeur (8)
    def build(g):
        g.box(-6, 6, 0, 3, -4, 4, BARKD); g.box(-4, 4, 3, 30, -3, 3, (BARK, BARKL, BARK)[v - 1])
        if v == 1:
            crystal(g, 3, 0, 8, 7, 3); crystal(g, -6, 0, 15, 7, 3); g.box(-6, 6, 26, 30, -4, 4, EM)
        elif v == 2:
            g.box(-1, 1, 5, 25, 3, 4, TURQ); g.box(1, 4, 12, 13, 3, 4, TURQ); g.box(-4, -1, 18, 19, 3, 4, TURQ); g.box(-6, 6, 25, 30, -4, 4, TQ)
        else:
            g.cut(-2, 2, 9, 18, 0, 3); crystal(g, -1, 1, 9, 8, 2); g.box(-5, 5, 24, 27, -4, 4, EMD); g.box(-6, 6, 27, 30, -4, 4, EML)
    return build


def o_cluster(v):   # 12 studs (24 briques), 5 de profondeur (10)
    def build(g):
        g.box(-8, 8, 0, 3, -5, 5, ROCKD); g.box(-6, 6, 3, 4, -4, 4, MOSS)
        for x, z, h, w in (((-3, -3, 17, 6), (4, 0, 10, 3), (-7, 0, 8, 3)), ((-7, -3, 11, 5), (0, -3, 17, 5), (5, 1, 7, 3)),
                           ((-7, -2, 16, 4), (-2, 0, 10, 4), (3, -3, 14, 4)))[v - 1]:
            crystal(g, x, z, 3, h, w)
    return build


def o_stream(v, span):   # ruisseau : 1 stud au plus (2 briques), 5 de profondeur (10)
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 2, -5, -3, ROCK); g.box(-w, w, 0, 2, 3, 5, ROCKL); g.box(-w, w, 0, 1, -3, 3, WATER)
        for cx in xs:
            g.box(cx - 5, cx + 2, 1, 2, 1, 2, CYAN); g.box(cx + 1, cx + 6, 1, 2, -2, -1, CYAN if v != 2 else FOAM)
            g.box(cx - 8, cx - 5, 1, 2, (3, -5, 3)[v - 1], (5, -3, 5)[v - 1], MOSS)
            if v == 3:
                g.box(cx + 4, cx + 6, 0, 2, 1, 3, CRYL)
    return build


def o_root(v, span):     # racine couchée : 2,5 studs (5 briques), 4 de profondeur (8)
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 4, -3, 3, BARK); g.box(-w, w, 1, 3, -4, 4, BARKD); g.box(-w + 1, w - 1, 4, 5, -2, 2, MOSS if v != 3 else BARKL)
        for i, cx in enumerate(xs):
            if v == 1:
                g.box(cx - 2, cx, 3, 5, 2, 4, CRY); g.box(cx + 2, cx + 3, 3, 5, 2, 4, CYAN)
            elif v == 2:
                g.box(cx - 5, cx + 5, 2, 3, 3, 4, TURQ)
            else:
                g.box(cx - 7, cx - 4, 0, 5, -4, 4, BARKL); g.box(cx + 1, cx + 3, 4, 5, 0, 2, PINK)
    return build


def o_sheet(v, span):    # plaque de cristal fragile, toujours visible : 8 studs de profondeur (16)
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 1, -8, 8, CRYL)
        for cx in xs:
            for z, dx in (((-5, -2), (0, 1), (5, -1)), ((-6, 1), (-1, -2), (4, 2)), ((-4, 0), (2, -3), (6, 1)))[v - 1]:
                g.box(cx - 6 + dx, cx + 6 + dx, 1, 2, z, z + 1, CRYD)
    return build


def o_branch(v, span):   # branche basse : dessous à 4 studs (8 briques ; collision à 3,6)
    def build(g):
        w, xs = lanes(span)
        for x0 in (-w - 1, w - 2):
            g.box(x0, x0 + 3, 0, 8, -4, 4, BARKD)
        g.box(-w - 1, w + 1, 8, 12, -3, 3, BARK); g.box(-w - 1, w + 1, 9, 11, -4, 4, BARKL)
        g.box(-w + 1, w - 1, 12, 15 if v != 3 else 13, -3, 3, (EM, TQ, MOSS)[v - 1])
        for cx in xs:
            if v == 1:
                g.box(cx - 5, cx + 4, 15, 17, -2, 2, EML); g.box(cx - 1, cx + 1, 9, 12, 4, 5, CYAN)
            elif v == 2:
                for dx in (-6, 0, 5):
                    g.box(cx + dx, cx + dx + 1, 8, 12, 4, 5, TURQ)
            else:
                for dx, h in ((-6, 4), (-1, 6), (4, 3)):
                    crystal(g, cx + dx, -1, 13, h)
    return build


def o_river(v, span):    # tronçon de torrent : 10 studs de long (20 briques) ; trois par obstacle
    def build(g):
        w, xs = lanes(span)
        g.box(-w, w, 0, 1, -10, 10, WATERD)
        g.box(-w + 3, w - 3, 0, 1, -10, 10, WATER)
        for x0 in (-w - 1, w - 1):
            g.box(x0, x0 + 2, 0, 2, -10, 10, ROCKL)
        for i, cx in enumerate(xs):
            for dx, z in ((-5, (v * 5) % 14 - 8), (3, (v * 7 + 4) % 14 - 8)):
                g.box(cx + dx, cx + dx + 1, 1, 2, z, z + 6, CYAN); g.box(cx + dx + 2, cx + dx + 3, 1, 2, z - 1, z + 2, FOAM)
            if v == 2:
                g.box(cx - 2, cx + 1, 0, 2, -3, 0, ROCKD)
    return build


def o_shards(v):    # cristaux qui tombent : 7 studs (14 briques), pointes en bas
    def build(g):
        for x, z, y, h, w in (((-3, -3, 2, 12, 6), (3, 0, 5, 8, 3), (-6, -1, 6, 7, 3)), ((-5, -3, 3, 11, 5), (1, -2, 1, 12, 5)),
                              ((-6, -4, 4, 9, 4), (-1, -3, 1, 12, 4), (3, 0, 5, 9, 4)))[v - 1]:
            g.box(x, x + w, y, y + h, z, z + w, CRY); g.box(x, x + 1, y, y + h, z + w - 1, z + w, CRYL)
            g.box(x + 1, x + w - 1, max(0, y - 2), y, z + 1, z + w - 1, CYAN)
    return build


def o_geode(v):     # géode roulante : boule de 7 studs (14 briques)
    def build(g):
        for r, y0, y1 in ((4, 0, 2), (6, 2, 4), (7, 4, 10), (6, 10, 12), (4, 12, 14)):
            g.box(-r, r, y0, y1, -r + 1, r - 1, (ROCK, ROCKD, ROCKL)[v - 1]); g.box(-r + 1, r - 1, y0, y1, -r, r, (ROCK, ROCKD, ROCKL)[v - 1])
        g.box(-2, 2, 0, 14, -5, 5, CRY); g.box(-2, 2, 3, 11, -7, 7, CRY); g.box(-1, 1, 4, 10, -8, 8, CYAN); g.box(-8, 8, 5, 9, -1, 2, CRYL)
        if v == 3:
            g.box(3, 5, 10, 13, -2, 1, MOSS)
    return build


def o_spring(v):    # source qui jaillit, partie toujours visible : margelle et eau
    def build(g):
        g.box(-7, 7, 0, 2, -4, 4, ROCKD); g.box(-5, 5, 0, 2, -3, 3, WATER); g.box(-2, 2, 0, 2, -1, 1, CYAN)
        if v == 1:
            g.box(-8, -5, 0, 4, -4, -1, ROCK); g.box(5, 8, 0, 3, 1, 4, ROCKL)
        elif v == 2:
            crystal(g, -8, -4, 0, 6); crystal(g, 6, -4, 0, 5)
        else:
            g.box(-8, -5, 2, 3, 1, 4, MOSS); g.box(4, 7, 2, 3, -4, -1, MOSSL); g.box(5, 6, 3, 4, -3, -2, PINK)
    return build


def luau(name, g):
    boxes, size = g.blocks()
    keys = sorted({b[6] for b in boxes})
    glow = [str(i + 1) for i, k in enumerate(keys) if k >= GLOW]
    rows = ['Props.%s = {' % name, '\tName = "%s",' % name, '\tSize = Vector3.new(%d, %d, %d),' % size, '\tPalette = {']
    rows += ['\t\tColor3.fromRGB(%d, %d, %d),' % (k >> 16 & 255, k >> 8 & 255, k & 255) for k in keys]
    rows += ['\t},', ('\tGlow = { %s },' % ', '.join(glow) if glow else '\tGlow = {} :: { number },') + ' -- indices de palette en Neon', '\tBoxes = {']
    rows += ['\t\t' + ', '.join(str(int(n)) for n in b[:6]) + ', %d,' % (keys.index(b[6]) + 1) for b in boxes]
    return rows + ['\t},', '}'], len(boxes)


if __name__ == '__main__':
    lines = ['--!strict', '-- GÉNÉRÉ par art/blender/mountain_forest_props.py : ne pas modifier à la main.',
             '-- Un prop voxel par entrée (même format que les VoxelProps du hub) : x et z centrés, y depuis le sol, avant = -Z.', 'local Props = {}']
    props = {}
    for v in range(1, 7):
        props['MfFar%d' % v] = far(v)
    for v in (1, 2, 3):
        for base, fn in dict(MfTree=tree, MfRock=rock, MfBush=bush, MfPlant=plant, MfSpire=spire, MfArch=arch, MfWaterfall=waterfall, MfHeart=heart,
                             CrystalRock=o_rock, CrystalTrunk=o_tree, CrystalCluster=o_cluster, CrystalFall=o_shards, RollingGeode=o_geode, Spring=o_spring).items():
            props['%s%d' % (base, v)] = fn(v)
        for base, fn in dict(Stream=o_stream, RootLog=o_root, CrystalSheet=o_sheet, LowBranch=o_branch, Torrent=o_river).items():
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
