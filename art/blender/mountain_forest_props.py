# GREEDRUSH - forêt montagneuse (zone 6) en voxel : décor, repères et obstacles, 3 versions de chaque modèle.
# Même pipeline que highlands_props.py (bld.Grid du skill LihFolk stud-voxel), converti par voxel_to_luau.py dans un seul
# module partagé (src/shared/Run/Biomes/MountainForestProps.luau), construit par le client.
#   py art/blender/voxel_to_luau.py                                   -> tous les modules, dont MountainForestProps.luau
#   blender -b --factory-startup --python art/blender/mountain_forest_props.py -- render MfTree1   -> aperçu Blender
# Coordonnées en briques : x/z centrés, y depuis le sol, avant = -z. La taille de grille est calculée (size()).
#   * décor et repères à 1 stud par brique ; un repère de bord de piste a son avant (-z) tourné vers la piste ;
#   * obstacles à 0,5 stud par brique (dimensions exactes des ObstacleTypes de MountainForest.luau) ; le coureur arrive par +z.
# Forêt verte en plein jour gagnée par une énergie cristalline : écorce brune, feuillage émeraude en trois tons (dessous
# sombre, dessus clair), roche gris-vert moussue, eau turquoise ; deux lueurs : cristal cyan et sève turquoise.
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get('LIHFOLK_VOXEL_SCRIPTS', os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts')))
from bld import Grid, hx

OUT = os.path.join(HERE, '..', '..', 'src', 'shared', 'Run', 'Biomes')
BUNDLE = 'MountainForestProps'

CY, TQ = 2, 3                                                      # lueurs (DECOR_GLOW) : cristal cyan, sève turquoise
CRY, CRYL, CRYD = hx('52c8e6'), hx('b4f2fc'), hx('2e9cc4')        # cristal mat
BARK, BARKD, BARKL = hx('7a5a46'), hx('5c4438'), hx('9a7658')
EM, EMD, EML = hx('22a45c'), hx('147a4c'), hx('56cc72')            # feuillage émeraude
TQF, TQFL, TQFD = hx('2cbea0'), hx('7ce6cc'), hx('1c8a78')         # feuillage gagné par les cristaux
ROCK, ROCKD, ROCKL = hx('82948e'), hx('62746e'), hx('a8bab2')
MOSS, MOSSL = hx('4cae4e'), hx('7cd060')
WATER, WATERD, WATERL, FOAM = hx('28b4d2'), hx('147896'), hx('64d2e6'), hx('e4faff')
PINK, YEL, WHT = hx('f48cc0'), hx('f8d850'), hx('f4f8f0')
MUSH = hx('d8e4dc')
LEAVES = (EMD, EM, EML)
TEAL = (TQFD, TQF, TQFL)


def lit(g, x0, x1, y0, y1, z0, z1, k=CY):
    g.fbox(x0, x1, y0, y1, z0, z1, '000000', k=k)


def crystal(g, x, z, y, h, w=2, k=CY, lean=0):
    """Cristal facetté : fût mat (face d'ombre, arête claire), pointe lumineuse en escalier ; lean décale le haut en x."""
    q = max(1, h // 3)
    parts = ((y, y + q), (y + q, y + 2 * q), (y + 2 * q, y + h)) if lean else ((y, y + h),)   # droit : un seul fût
    for i, (y0, y1) in enumerate(parts):
        dx = lean * i
        g.fbox(x + dx, x + w + dx, y0, y1, z, z + w, CRY)
        if w >= 3:
            g.fbox(x + w - 1 + dx, x + w + dx, y0, y1, z, z + w, CRYD)
            g.fbox(x + dx, x + 1 + dx, y0, y1, z, z + 1, CRYL)
    dx = lean * 2
    t = max(1, h // 4)
    if w >= 3:
        lit(g, x + 1 + dx, x + w - 1 + dx, y + h, y + h + t, z + 1, z + w - 1, k)
        if w >= 5:
            lit(g, x + 2 + dx, x + w - 2 + dx, y + h + t, y + h + t + max(1, t // 2), z + 2, z + w - 2, k)
    else:
        lit(g, x + dx, x + w + dx, y + h - t, y + h, z, z + w, k)


def tuft(g, x0, x1, y, z0, z1):
    g.fbox(x0, x1, y, y + 1, z0, z1, MOSS)
    if x1 - x0 > 4 and z1 - z0 > 4:
        g.fbox(x0 + 1, x1 - 2, y + 1, y + 2, z0 + 1, z1 - 2, MOSSL)


def canopy(g, cx, cz, y, r, h, tones=LEAVES, lumps=0):
    """Touffe de feuillage cubique : dessous sombre, coins coupés, dessus clair, et `lumps` bosses sur les côtés."""
    d, m, l = tones
    g.fbox(cx - r + 1, cx + r - 1, y, y + 2, cz - r + 1, cz + r - 1, d)
    g.fbox(cx - r, cx + r, y + 2, y + h - 2, cz - r + 1, cz + r - 1, m)
    g.fbox(cx - r + 1, cx + r - 1, y + 2, y + h - 2, cz - r, cz + r, m)
    g.fbox(cx - r + 2, cx + r - 2, y + h - 2, y + h, cz - r + 2, cz + r - 2, l)
    for i, (sx, sz) in enumerate(((1, 0), (-1, 0), (0, 1), (0, -1))[:lumps]):
        yy = y + 2 + (i % 2) * 2
        bx, bz = cx + sx * r, cz + sz * r
        g.fbox(bx - 2 + sx, bx + 2 + sx, yy, yy + 3, bz - 2 + sz, bz + 2 + sz, m)
        g.fbox(bx - 2 + sx, bx + 2 + sx, yy - 1, yy, bz - 2 + sz, bz + 2 + sz, d)


def trunk(g, x, z, y0, y1, w=2, c=BARK, roots=False):
    """Tronc carré : arête claire, pied évasé, et quatre racines (repères seulement : coût en pièces)."""
    g.fbox(x - w, x + w, y0, y1, z - w, z + w, c)
    g.fbox(x - w, x - w + 1, y0 + 2, y1, z - w, z - w + 1, BARKL)
    g.fbox(x - w - 1, x + w + 1, y0, y0 + 2, z - w - 1, z + w + 1, BARKD)
    if roots:
        for sx, sz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            g.fbox(x + sx * (w + 1) - 1, x + sx * (w + 1) + 1 + sx, y0, y0 + 1, z + sz * (w + 1) - 1, z + sz * (w + 1) + 1 + sz, BARKD)


def vine(g, x, z, y, h, k=TQ):
    """Liane qui pend sous le feuillage, bout lumineux."""
    g.fbox(x, x + 1, y - h, y, z, z + 1, EMD)
    lit(g, x, x + 1, y - h - 1, y - h + 1, z, z + 1, k)


def flowers(g, pts, c=PINK):
    for x, z in pts:
        g.fbox(x, x + 1, 0, 2, z, z + 1, EMD)
        g.fbox(x - 1, x + 2, 2, 3, z, z + 1, c); g.fbox(x, x + 1, 2, 3, z - 1, z + 2, c)
        g.fbox(x, x + 1, 3, 4, z, z + 1, YEL)


# --- décor (1 stud par brique) ---------------------------------------------------------------------------------------
def far(v):
    """Petits massifs lointains, en quelques blocs : 1 à 3 arbres, 4 à 6 cristaux."""
    def build(g):
        if v <= 3:
            w, h = ((7, 8), (6, 11), (8, 6))[v - 1]
            tones = (LEAVES, (EM, EML, EML), TEAL)[v - 1]
            g.fbox(-2, 2, 0, 8, -2, 2, BARK)
            g.fbox(-w + 1, w - 1, 8, 10, -w + 1, w - 1, tones[0]); g.fbox(-w, w, 10, 8 + h, -w, w, tones[1])
            g.fbox(-4, 4, 8 + h, 13 + h, -4, 4, tones[2])
            lit(g, -1, 1, 13 + h, 17 + h, -1, 1)
        else:
            for x, z, h in (((-4, -2, 20), (2, 0, 12)), ((-3, -2, 26), (3, -3, 15)), ((-6, -2, 14), (0, -2, 22)))[v - 4]:
                g.fbox(x, x + 5, 0, h, z, z + 5, CRY); g.fbox(x + 4, x + 5, 0, h, z, z + 5, CRYD)
                lit(g, x + 1, x + 4, h, h + 5, z + 1, z + 4)
    return build


def tree(v):
    def build(g):
        if v == 1:    # grand feuillu rond, deux branches, cristaux dans le tronc et le feuillage, lianes lumineuses
            trunk(g, 0, 0, 0, 13, 2)
            g.fbox(2, 7, 10, 12, -1, 1, BARK); g.fbox(-7, -2, 12, 14, -1, 1, BARKL)
            canopy(g, 0, 0, 12, 8, 9, lumps=2)
            canopy(g, 3, -1, 19, 5, 6)
            crystal(g, 2, -1, 3, 5, 2); crystal(g, -1, -1, 25, 6, 3)
            for x, z, h in ((-7, -8, 4), (6, -8, 6)):
                vine(g, x, z, 12, h)
        elif v == 2:  # conifère en étages crantés, pointe de cristal
            trunk(g, 0, 0, 0, 6, 1)
            for i, w in enumerate((8, 7, 5, 4, 2)):
                y = 4 + i * 5
                g.fbox(-w, w, y, y + 2, -w, w, EMD)
                g.fbox(-w + 1, w - 1, y + 2, y + 5, -w + 1, w - 1, EM if i < 3 else TQF)
                if w > 2:
                    g.fbox(-w + 2, w - 2, y + 4, y + 5, -w + 2, w - 2, EML)
            crystal(g, -1, -1, 29, 7, 3)
            crystal(g, 6, 4, 9, 4); crystal(g, -8, -6, 9, 5)
        else:         # arbre parasol tordu, feuillage turquoise, lianes lumineuses
            for i in range(4):
                g.fbox(-2 + i * 2, 2 + i * 2, i * 6, i * 6 + 6, -2, 2, BARKL if i % 2 else BARK)
            g.fbox(-3, 3, 0, 2, -3, 3, BARKD)
            canopy(g, 3, 0, 22, 10, 5, TEAL, lumps=2); canopy(g, 3, 0, 26, 6, 5, LEAVES)
            for x, z, h in ((-6, -8, 6), (12, -5, 7), (2, -10, 8)):
                vine(g, x, z, 22, h)
            crystal(g, -5, -1, 1, 6, 3); flowers(g, ((5, 4), (-6, -5)))
    return build


def rock(v):
    def build(g):
        if v == 1:    # bloc à deux étages, strate claire, coussin de mousse, deux cristaux
            g.fbox(-6, 6, 0, 5, -5, 5, ROCK); g.fbox(-6, 6, 3, 4, -5, 5, ROCKL)
            g.fbox(-4, 5, 5, 8, -4, 4, ROCKL); tuft(g, -4, 4, 8, -3, 3)
            crystal(g, 4, 3, 2, 7, 3); crystal(g, -7, -2, 0, 6)
            g.fbox(6, 8, 0, 2, -3, -1, ROCKD)
        elif v == 2:  # dalles inclinées en escalier, gerbe de cristaux devant
            for i in range(4):
                g.fbox(-6 + i * 2, 6, i * 2, i * 2 + 3, -4 + i, 5 - i // 2, ROCKD if i % 2 == 0 else ROCK)
            tuft(g, 1, 6, 9, -1, 3)
            for x, z, h, l in ((-3, -7, 6, -1), (0, -8, 9, 0), (3, -7, 5, 1)):
                crystal(g, x, z, 0, h, 2, lean=l)
        else:         # bloc arrondi moussu, cristal en couronne, fleurs
            g.fbox(-5, 5, 0, 6, -4, 4, ROCKL); g.fbox(-6, 6, 1, 4, -3, 3, ROCK); g.fbox(-4, 4, 6, 7, -3, 3, ROCK)
            tuft(g, -4, 4, 7, -3, 3)
            crystal(g, -1, -1, 8, 7, 3); crystal(g, 2, 1, 8, 4)
            flowers(g, ((-7, -4), (6, 3)))
    return build


def bush(v):
    def build(g):
        g.fbox(-4, 4, 0, 2, -3, 3, EMD); g.fbox(-5, 5, 2, 4, -3, 3, EM); g.fbox(-4, 4, 2, 4, -4, 4, EM)
        g.fbox(-3, 3, 4, 6, -2, 2, (EML, TQF, EM)[v - 1])
        if v == 1:    # buisson à cristaux
            crystal(g, 2, -4, 1, 5); crystal(g, -4, 2, 1, 4)
        elif v == 2:  # baies roses
            for x, z in ((-4, -4), (0, -5), (3, 2), (-2, 3), (4, -2)):
                g.fbox(x, x + 1, 3, 4, z, z + 1, PINK)
        else:         # bourgeons de sève lumineux
            for x, z in ((-3, -3), (2, -2), (0, 1)):
                lit(g, x, x + 1, 6, 7, z, z + 1, TQ)
            g.fbox(-1, 1, 6, 7, -1, 1, EML)
    return build


def plant(v):
    def build(g):
        if v == 1:    # crosses de fougère enroulées, bulbe lumineux
            g.fbox(-1, 1, 0, 11, -1, 1, EMD); g.fbox(-6, -4, 0, 8, 1, 3, EMD)
            g.fbox(1, 6, 9, 11, -1, 1, EM); g.fbox(4, 6, 5, 9, -1, 1, EM); lit(g, 2, 4, 5, 7, -1, 1, TQ)
            g.fbox(-6, -4, 6, 8, 1, 3, EM); lit(g, -6, -5, 5, 6, 1, 3, TQ)
            g.fbox(-4, -1, 3, 4, -1, 1, EML); g.fbox(-1, 1, 5, 6, 1, 4, EML); g.fbox(1, 4, 2, 3, -3, -1, EML)
        elif v == 2:  # fleur de cristal à quatre pétales
            g.fbox(-1, 1, 0, 6, -1, 1, EMD); g.fbox(-4, -1, 0, 2, -1, 1, EM); g.fbox(1, 4, 1, 3, -1, 1, EM)
            g.fbox(-3, 3, 6, 8, -3, 3, CRY)
            for x, z in ((-4, -1), (2, -1), (-1, -4), (-1, 2)):
                g.fbox(x, x + 2, 7, 10, z, z + 2, CRYL)
            lit(g, -1, 1, 8, 11, -1, 1)
        else:         # trois champignons translucides
            for x, z, h, w in ((-3, 0, 7, 3), (2, -2, 5, 2), (2, 3, 3, 2)):
                g.fbox(x - 1, x + 1, 0, h, z - 1, z + 1, MUSH); g.fbox(x - w, x + w, h, h + 2, z - w, z + w, TQF)
                lit(g, x - w + 1, x + w - 1, h + 2, h + 3, z - w + 1, z + w - 1, TQ)
                g.fbox(x - w, x + w, h, h + 1, z - w, z - w + 1, TQFD)
    return build


def spire(v):
    """Grande formation cristalline, prise dans la roche et la mousse."""
    def build(g):
        g.fbox(-9, 9, 0, 3, -8, 8, ROCKD); g.fbox(-7, 8, 3, 6, -6, 7, ROCK); tuft(g, -7, 7, 6, -6, 6)
        sets = (((-3, -3, 20, 6, 0), (4, 0, 13, 4, 1), (-7, 1, 10, 4, -1), (0, 4, 8, 3, 0)),
                ((-6, -2, 15, 5, -1), (1, -3, 22, 5, 0), (5, 3, 9, 3, 1)),
                ((-2, -2, 16, 4, 0), (-8, -4, 8, 3, -1), (4, -5, 11, 3, 1), (4, 3, 13, 3, 1), (-6, 4, 11, 3, -1)))[v - 1]
        for x, z, h, w, l in sets:
            crystal(g, x, z, 4, h, w, lean=l)
        if v == 2:    # racine qui enlace le cristal
            for y, x0, x1 in ((6, -7, 7), (11, -7, 7), (17, 0, 7)):
                g.fbox(x0, x1, y, y + 2, -4, 3, BARK)
        elif v == 3:  # fleurs au pied
            flowers(g, ((-9, -9), (8, -9)), YEL)
    return build


# --- repères au-dessus de la piste : pieds hors du couloir (|x| >= 34), rien sous 34 studs au-dessus (Jetpack à 28) ------
def arch(v):
    def build(g):
        for s in (-1, 1):
            def b(x0, x1, *r, k=None):
                xs = (x0, x1) if s > 0 else (-x1, -x0)
                lit(g, *xs, *r[:4], k) if k else g.fbox(*xs, *r)
            if v == 1:    # deux arbres géants dont les branches se rejoignent
                b(33, 49, 0, 3, -9, 9, BARKD); b(35, 47, 0, 42, -5, 5, BARK); b(35, 36, 3, 42, -5, -4, BARKL)
                b(39, 41, 4, 38, -6, -5, k=TQ); b(39, 41, 4, 38, 5, 6, k=TQ)
                b(22, 40, 38, 44, -3, 3, BARK); b(10, 24, 42, 46, -3, 3, BARKL)
                b(27, 55, 44, 46, -11, 11, EMD); b(26, 56, 46, 54, -12, 12, EM); b(30, 52, 54, 60, -9, 9, EM)
                b(36, 46, 60, 64, -5, 5, EML); b(52, 58, 48, 54, -4, 4, EM)
                b(8, 28, 46, 48, -7, 7, EMD); b(8, 28, 48, 52, -7, 7, EM); b(12, 24, 52, 54, -5, 5, EML)
                for x, z, h in ((14, -5, 5), (21, 4, 7), (28, -8, 6)):
                    b(x, x + 1, 46 - h, 46, z, z + 1, EMD); b(x, x + 1, 45 - h, 47 - h, z, z + 1, k=TQ)
            elif v == 2:  # arche de roche moussue, cascade sur chaque pied
                b(34, 48, 0, 44, -7, 7, ROCK); b(33, 50, 0, 4, -9, 9, ROCKD); b(34, 48, 20, 23, -7, 7, ROCKL)
                b(46, 48, 4, 44, -7, 7, ROCKD)
                b(24, 34, 37, 48, -6, 6, ROCKL); b(12, 24, 41, 51, -6, 6, ROCK); b(0, 12, 43, 53, -6, 6, ROCKL)
                b(12, 48, 51, 53, -6, 6, MOSS); b(34, 46, 44, 51, -6, 6, ROCK); b(0, 30, 53, 54, -5, 5, MOSSL)
                b(20, 32, 39, 41, 6, 7, ROCKD); b(20, 32, 39, 41, -7, -6, ROCKD)
                for z0, z1 in ((7, 8), (-8, -7)):
                    b(38, 44, 4, 50, z0, z1, WATER); b(42, 44, 4, 50, z0, z1, WATERL); b(40, 41, 4, 50, z0, z1, k=CY)
                b(36, 46, 3, 5, 7, 10, FOAM); b(36, 46, 3, 5, -10, -7, FOAM)
            else:         # racines géantes enlacées autour d'un grand cristal
                b(34, 44, 0, 30, -5, 5, BARKD); b(34, 35, 2, 30, -5, -4, BARKL)
                b(30, 40, 35, 44, -5, 5, BARK); b(34, 42, 28, 38, -5, 5, BARK)
                b(16, 32, 41, 47, -4, 4, BARKL); b(0, 18, 44, 49, -4, 4, BARK)
                b(44, 50, 0, 16, -4, 4, BARK); b(48, 54, 0, 3, -5, 5, BARKD)
                b(20, 38, 47, 50, -5, 5, EM); b(34, 46, 44, 49, -7, 7, EMD); b(36, 44, 49, 52, -5, 5, EML)
                crystal(g, 46 if s > 0 else -50, -2, 16, 14, 4)
        if v == 1:
            crystal(g, -3, -3, 46, 10, 6); g.fbox(-10, 10, 44, 47, -3, 3, BARKL)
        elif v == 2:
            for x, h, w in ((-9, 8, 4), (-3, 15, 6), (5, 10, 4)):
                crystal(g, x, -w // 2, 53, h, w)
        else:
            crystal(g, -4, -4, 40, 22, 8); g.fbox(-6, 6, 45, 48, -5, 5, BARK)
            for x in (-28, -19, 18, 27):
                g.fbox(x, x + 1, 38, 42, 0, 1, EMD); lit(g, x, x + 1, 36, 38, 0, 1, TQ)
    return build


# --- repères de bord de piste (avant -z vers la piste) -----------------------------------------------------------------
def waterfall(v):
    """Falaise verte en terrasses, cascade en trois tons (bord d'écume en haut), bassin en escalier."""
    def build(g):
        g.fbox(-18, 18, 0, 16, 0, 18, ROCKD); g.fbox(-18, 18, 8, 10, 0, 18, ROCK)
        g.fbox(-15, 16, 16, 28, 4, 18, ROCK); g.fbox(-15, 16, 22, 23, 4, 18, ROCKL)
        g.fbox(-18, 18, 16, 17, 0, 4, MOSS)
        top = 36 if v != 2 else 32
        g.fbox(-10, 12, 28, top, 8, 18, ROCKL)
        tuft(g, -15, 16, 28, 4, 9); tuft(g, -10, 12, top, 8, 18)
        for a, b in (((-4, 4),), ((-9, -3), (4, 9)), ((2, 8),))[v - 1]:
            g.fbox(a, b, 28, 30, 3, 8, WATER); g.fbox(a - 1, b + 1, 29, 30, 2, 3, FOAM)
            g.fbox(a, b, 16, 30, 3, 4, WATER); g.fbox(a, b, 17, 18, 0, 4, WATER)
            g.fbox(a, b, 2, 18, -1, 0, WATER); g.fbox(a, a + 1, 2, 18, -1, 0, WATERL); g.fbox(b - 1, b, 2, 18, -1, 0, WATERD)
            lit(g, a + 1, a + 2, 17, 30, 3, 4); lit(g, b - 2, b - 1, 2, 18, -1, 0)
            g.fbox(a - 1, b + 1, 1, 4, -3, -1, FOAM); g.fbox(a - 2, b + 2, 1, 2, -4, -3, FOAM)
        g.fbox(-14, 14, 0, 2, -14, 0, ROCKL); g.fbox(-13, 13, 0, 1, -15, -13, ROCK)
        g.fbox(-12, 12, 1, 2, -12, -1, WATER); g.fbox(-9, 9, 1, 2, -10, -3, WATERD)
        lit(g, -7, -3, 1, 2, -8, -7); lit(g, 3, 8, 1, 2, -6, -5)
        for x, z, h in (((-15, -3, 7), (12, -4, 9), (14, 2, 20)), ((-15, -4, 9), (13, -3, 6), (-1, 1, 24)), ((-16, -3, 10), (13, -2, 6), (-12, 5, 33)))[v - 1]:
            crystal(g, x, z, 0, h, 3)
        flowers(g, ((-16, -10), (15, -11)))
    return build


def heart(v):
    """Cœur de la forêt : un cristal géant que la nature a adopté."""
    def build(g):
        if v == 1:    # arbre-cœur : tronc ouvert sur un cristal
            g.fbox(-9, 9, 0, 3, -8, 8, BARKD); g.fbox(-7, 7, 3, 24, -5, 6, BARK); g.fbox(-7, -6, 3, 24, -5, -4, BARKL)
            g.fcut(-4, 4, 5, 19, -5, 2); g.fbox(-4, 4, 5, 19, 1, 2, BARKD); crystal(g, -2, -3, 5, 10, 4)
            canopy(g, 0, 0, 24, 16, 9, lumps=4); canopy(g, 0, 0, 32, 11, 7); canopy(g, 0, 0, 38, 6, 5)
            g.fbox(-19, -12, 26, 31, -6, 5, TQF); g.fbox(13, 19, 27, 33, -4, 7, TQF)
            for x, z, h in ((-14, -11, 8), (-6, -12, 5), (7, -12, 7), (14, -9, 9)):
                vine(g, x, z, 24, h)
        elif v == 2:  # lotus de cristal sur un étang
            g.fbox(-16, 16, 0, 1, -14, 14, ROCKL); g.fbox(-14, 14, 0, 1, -12, 12, WATER); g.fbox(-11, 11, 0, 1, -9, 9, WATERD)
            lit(g, -11, -6, 0, 1, -9, -8); lit(g, 5, 11, 0, 1, 8, 9)
            g.fbox(-8, 8, 1, 4, -8, 8, EM); g.fbox(-9, 9, 1, 2, -3, 3, EMD); g.fbox(-6, 6, 4, 7, -6, 6, TQF)
            for x, z in ((-10, -2), (6, -2), (-2, -10), (-2, 6)):
                g.fbox(x, x + 4, 4, 14, z, z + 4, CRY); g.fbox(x, x + 1, 4, 14, z, z + 1, CRYL); g.fbox(x + 1, x + 3, 14, 17, z + 1, z + 3, CRYL)
            for x, z in ((-7, -7), (4, -7), (-7, 4), (4, 4)):
                g.fbox(x, x + 3, 6, 18, z, z + 3, CRYL)
            crystal(g, -3, -3, 7, 18, 6)
            for x, z in ((-14, -13), (12, 11), (13, -12)):
                g.fbox(x, x + 3, 0, 1, z, z + 3, EM); g.fbox(x + 1, x + 2, 1, 2, z + 1, z + 2, PINK)
        else:         # cercle de pierres dressées, cristal au centre
            g.fbox(-15, 15, 0, 2, -14, 14, MOSS); g.fbox(-12, 12, 2, 3, -11, 11, MOSSL)
            for x, z, h in ((-13, -3, 17), (-8, 8, 20), (4, 8, 18), (9, -3, 16), (-2, -13, 14)):
                g.fbox(x, x + 4, 2, h, z, z + 3, ROCK); g.fbox(x + 3, x + 4, 2, h, z, z + 3, ROCKD)
                g.fbox(x, x + 4, h, h + 1, z, z + 3, MOSS); lit(g, x + 1, x + 3, 7, 12, z - 1, z, TQ)
            crystal(g, -3, -3, 3, 20, 6); crystal(g, 4, -2, 3, 8, 3, lean=1); crystal(g, -7, 0, 3, 10, 3, lean=-1)
    return build


# --- obstacles (échelle 0,5 : 2 briques par stud) ------------------------------------------------------------------
def lanes(span):
    w = span * 10 - 1                   # demi-largeur en briques : largeur span × 10 - 1 studs
    step = 2 * w // span
    return w, [-w + i * step + step // 2 for i in range(span)]


def o_rock(v):      # 9 studs (18 briques), 6 de profondeur (12), une voie
    def build(g):
        if v == 1:
            g.fbox(-8, 8, 0, 10, -6, 6, ROCK); g.fbox(-8, 8, 6, 7, -6, 6, ROCKL); g.fbox(-6, 6, 10, 14, -5, 5, ROCKL)
            tuft(g, -5, 5, 14, -4, 4); g.fbox(-8, -6, 0, 10, -6, 6, ROCKD)
            crystal(g, 2, 2, 12, 5, 3); crystal(g, -7, 3, 4, 10, 3)
        elif v == 2:
            g.fbox(-8, -2, 0, 14, -5, 6, ROCKD); g.fbox(2, 8, 0, 12, -6, 5, ROCK); g.fbox(-2, 2, 0, 12, -4, 5, CRY)
            lit(g, -1, 1, 2, 12, 5, 6)
            g.fbox(-8, -2, 14, 16, -5, 6, MOSS); g.fbox(2, 8, 12, 14, -6, 5, MOSS); g.fbox(-2, 2, 12, 18, -3, 3, CRYL)
            g.fbox(3, 7, 14, 15, -4, 3, MOSSL)
        else:
            g.fbox(-7, 7, 0, 6, -6, 6, ROCKD); g.fbox(-8, 8, 4, 12, -5, 5, ROCK); g.fbox(-8, 8, 8, 9, -5, 5, ROCKL)
            tuft(g, -7, 7, 12, -4, 4)
            for x, l in ((-6, -1), (-1, 0), (4, 1)):
                crystal(g, x, 3, 11, 7 if x == -1 else 5, lean=l if x != -1 else 0)
    return build


def o_tree(v):      # 15 studs (30 briques), 4 de profondeur (8)
    def build(g):
        g.fbox(-6, 6, 0, 3, -4, 4, BARKD); g.fbox(-4, 4, 3, 30, -3, 3, (BARK, BARKL, BARK)[v - 1])
        g.fbox(-4, -3, 3, 26, -3, -2, BARKL if v != 2 else BARK)
        if v == 1:
            crystal(g, 3, 0, 8, 7, 3); crystal(g, -6, 0, 15, 7, 3)
            g.fbox(-6, 6, 24, 26, -4, 4, EMD); g.fbox(-6, 6, 26, 30, -4, 4, EM); g.fbox(-4, 4, 29, 30, -3, 3, EML)
        elif v == 2:
            lit(g, -1, 1, 5, 25, 3, 4, TQ); lit(g, 1, 4, 12, 13, 3, 4, TQ); lit(g, -4, -1, 18, 19, 3, 4, TQ)
            g.fbox(-6, 6, 23, 25, -4, 4, TQFD); g.fbox(-6, 6, 25, 30, -4, 4, TQF)
        else:
            g.fcut(-2, 2, 9, 18, 0, 3); crystal(g, -1, 1, 9, 8, 2)
            g.fbox(-5, 5, 24, 27, -4, 4, EMD); g.fbox(-6, 6, 27, 30, -4, 4, EML)
            g.fbox(4, 6, 5, 7, -2, 2, MUSH); lit(g, 4, 6, 7, 8, -2, 2, TQ)
    return build


def o_cluster(v):   # 12 studs (24 briques), 5 de profondeur (10)
    def build(g):
        g.fbox(-8, 8, 0, 3, -5, 5, ROCKD); g.fbox(-6, 6, 3, 4, -4, 4, MOSS)
        for x, z, h, w, l in (((-3, -3, 15, 6, 0), (4, 0, 10, 3, 1), (-7, 0, 8, 3, -1)), ((-7, -3, 11, 5, 0), (0, -3, 15, 5, 0), (5, 1, 7, 3, 0)),
                              ((-7, -2, 16, 4, 0), (-2, 0, 10, 4, 0), (3, -3, 14, 4, 1)))[v - 1]:
            crystal(g, x, z, 3, h, w, lean=l)
    return build


def o_stream(v, span):   # ruisseau : 1 stud au plus (2 briques), 5 de profondeur (10)
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 2, -5, -3, ROCK); g.fbox(-w, w, 0, 2, 3, 5, ROCKL); g.fbox(-w, w, 0, 1, -3, 3, WATER)
        g.fbox(-w, w, 0, 1, -1, 1, WATERD)
        for cx in xs:
            lit(g, cx - 5, cx + 2, 1, 2, 1, 2); g.fbox(cx + 1, cx + 6, 1, 2, -2, -1, FOAM if v == 2 else WATERL)
            g.fbox(cx - 8, cx - 5, 1, 2, (3, -5, 3)[v - 1], (5, -3, 5)[v - 1], MOSS)
            if v == 3:
                g.fbox(cx + 4, cx + 6, 0, 2, 1, 3, CRYL)
            elif v == 1:
                g.fbox(cx + 6, cx + 7, 1, 2, 3, 4, PINK)
    return build


def o_root(v, span):     # racine couchée : 2,5 studs (5 briques), 4 de profondeur (8)
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 4, -3, 3, BARK); g.fbox(-w, w, 1, 3, -4, 4, BARKD); g.fbox(-w, w, 3, 4, -3, -2, BARKL)
        g.fbox(-w + 1, w - 1, 4, 5, -2, 2, MOSS if v != 3 else BARKL)
        for cx in xs:
            if v == 1:
                g.fbox(cx - 2, cx, 3, 5, 2, 4, CRY); lit(g, cx + 2, cx + 3, 3, 5, 2, 4)
            elif v == 2:
                lit(g, cx - 5, cx + 5, 2, 3, 3, 4, TQ); g.fbox(cx - 1, cx + 1, 4, 5, -1, 1, MOSSL)
            else:
                g.fbox(cx - 7, cx - 4, 0, 5, -4, 4, BARKL); g.fbox(cx + 1, cx + 3, 4, 5, 0, 2, PINK)
    return build


def o_sheet(v, span):    # plaque de cristal fragile, toujours visible : 8 studs de profondeur (16)
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 1, -8, 8, CRYL)
        g.fbox(-w, w, 0, 1, -8, -7, CRY); g.fbox(-w, w, 0, 1, 7, 8, CRY)
        for cx in xs:
            for z, dx in (((-5, -2), (0, 1), (5, -1)), ((-6, 1), (-1, -2), (4, 2)), ((-4, 0), (2, -3), (6, 1)))[v - 1]:
                g.fbox(cx - 6 + dx, cx + 6 + dx, 1, 2, z, z + 1, CRYD)
            g.fbox(cx - 1 + v, cx + v, 1, 2, -6, 6, CRYD)
    return build


def o_branch(v, span):   # branche basse : dessous à 4 studs (8 briques ; collision à 3,6)
    def build(g):
        w, xs = lanes(span)
        for x0 in (-w - 1, w - 2):
            g.fbox(x0, x0 + 3, 0, 8, -4, 4, BARKD); g.fbox(x0 - 1, x0 + 4, 0, 1, -5, 5, BARKD)
        g.fbox(-w - 1, w + 1, 8, 12, -3, 3, BARK); g.fbox(-w - 1, w + 1, 9, 11, -4, 4, BARKL)
        g.fbox(-w + 1, w - 1, 12, 15 if v != 3 else 13, -3, 3, (EM, TQF, MOSS)[v - 1])
        for cx in xs:
            if v == 1:
                g.fbox(cx - 5, cx + 4, 15, 17, -2, 2, EML); lit(g, cx - 1, cx + 1, 9, 12, 4, 5)
                g.fbox(cx + 3, cx + 7, 12, 14, -4, -3, EMD)
            elif v == 2:
                for dx in (-6, 0, 5):
                    lit(g, cx + dx, cx + dx + 1, 8, 12, 4, 5, TQ)
                g.fbox(cx - 4, cx + 3, 15, 16, -2, 2, TQFL)
            else:
                for dx, h in ((-6, 4), (-1, 6), (4, 3)):
                    crystal(g, cx + dx, -1, 13, h)
    return build


def o_river(v, span):    # tronçon de torrent : 10 studs de long (20 briques) ; trois par obstacle
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 1, -10, 10, WATERD)
        g.fbox(-w + 3, w - 3, 0, 1, -10, 10, WATER)
        for x0 in (-w - 1, w - 1):
            g.fbox(x0, x0 + 2, 0, 2, -10, 10, ROCKL)
            g.fbox(x0, x0 + 2, 2, 3, (v * 3) % 12 - 8, (v * 3) % 12 - 5, MOSS)
        for cx in xs:
            for dx, z in ((-5, (v * 5) % 14 - 8), (3, (v * 7 + 4) % 14 - 8)):
                lit(g, cx + dx, cx + dx + 1, 1, 2, z, z + 6); g.fbox(cx + dx + 2, cx + dx + 3, 1, 2, z - 1, z + 2, FOAM)
            if v == 2:
                g.fbox(cx - 2, cx + 1, 0, 2, -3, 0, ROCKD); g.fbox(cx - 3, cx + 2, 1, 2, 0, 1, FOAM)
    return build


def o_shards(v):    # cristaux qui tombent : 7 studs (14 briques), pointes en bas
    def build(g):
        for x, z, y, h, w in (((-3, -3, 2, 12, 6), (3, 0, 5, 8, 3), (-6, -1, 6, 7, 3)), ((-5, -3, 3, 11, 5), (1, -2, 1, 12, 5)),
                              ((-6, -4, 4, 9, 4), (-1, -3, 1, 12, 4), (3, 0, 5, 9, 4)))[v - 1]:
            g.fbox(x, x + w, y, y + h, z, z + w, CRY); g.fbox(x, x + 1, y, y + h, z + w - 1, z + w, CRYL)
            g.fbox(x + w - 1, x + w, y, y + h, z, z + w - 1, CRYD)
            lit(g, x + 1, x + w - 1, max(0, y - 2), y, z + 1, z + w - 1)
    return build


def o_geode(v):     # géode roulante : boule de 7 studs (14 briques), coque de roche fendue sur le cristal
    def build(g):
        body = (ROCK, ROCKD, ROCKL)[v - 1]
        for r, y0, y1 in ((4, 0, 2), (6, 2, 4), (7, 4, 10), (6, 10, 12), (4, 12, 14)):
            g.fbox(-r, r, y0, y1, -r + 1, r - 1, body); g.fbox(-r + 1, r - 1, y0, y1, -r, r, body)
        g.fbox(-7, 7, 6, 7, -6, 6, ROCKD if v != 2 else ROCK)
        g.fbox(-2, 2, 0, 14, -5, 5, CRY); g.fbox(-2, 2, 3, 11, -7, 7, CRY); lit(g, -1, 1, 4, 10, -8, 8); g.fbox(-8, 8, 5, 9, -1, 2, CRYL)
        if v == 3:
            g.fbox(3, 5, 10, 13, -2, 1, MOSS); g.fbox(-5, -3, 2, 4, 1, 4, MOSS)
    return build


def o_spring(v):    # source qui jaillit, partie toujours visible : margelle et eau
    def build(g):
        g.fbox(-7, 7, 0, 2, -4, 4, ROCKD); g.fbox(-5, 5, 0, 2, -3, 3, WATER); g.fbox(-3, 3, 1, 2, -2, 2, WATERD)
        lit(g, -2, 2, 1, 2, -1, 1)
        if v == 1:
            g.fbox(-8, -5, 0, 4, -4, -1, ROCK); g.fbox(5, 8, 0, 3, 1, 4, ROCKL); g.fbox(-8, -5, 4, 5, -4, -1, MOSS)
        elif v == 2:
            crystal(g, -8, -4, 0, 6); crystal(g, 6, -4, 0, 5)
        else:
            g.fbox(-8, -5, 2, 3, 1, 4, MOSS); g.fbox(4, 7, 2, 3, -4, -1, MOSSL); g.fbox(5, 6, 3, 4, -3, -2, PINK)
    return build


DECOR_GLOW = {CY: hx('28dcff'), TQ: hx('14e6b4')}


class _Bounds:
    """Faux Grid qui relève l'étendue des boîtes (en briques) : la taille de grille en découle."""
    def __init__(s):
        s.m = [0, 0, 0]

    def fbox(s, x0, x1, y0, y1, z0, z1, *_a, **_k):
        assert x1 > x0 and y1 > y0 and z1 > z0 and y0 >= 0, (x0, x1, y0, y1, z0, z1)
        s.m = [max(s.m[0], -x0, x1), max(s.m[1], y1), max(s.m[2], -z0, z1)]

    fcut = fbox


def size(fn, R=3):
    b = _Bounds()
    fn(b)
    ux = next(n for n in range(1, 999) if n * R // 2 >= b.m[0])
    uz = next(n for n in range(1, 999) if n * R // 2 >= b.m[2])
    return (ux, -(-b.m[1] // R), uz)


# nom -> (fonction, taille de grille en unités de 3 briques (x, y, z), couleurs de lueur)
PROPS = {}
for _v in range(1, 7):
    PROPS['MfFar%d' % _v] = far(_v)
for _v in (1, 2, 3):
    for _base, _fn in dict(MfTree=tree, MfRock=rock, MfBush=bush, MfPlant=plant, MfSpire=spire, MfArch=arch, MfWaterfall=waterfall,
                           MfHeart=heart, CrystalRock=o_rock, CrystalTrunk=o_tree, CrystalCluster=o_cluster, CrystalFall=o_shards,
                           RollingGeode=o_geode, Spring=o_spring).items():
        PROPS['%s%d' % (_base, _v)] = _fn(_v)
    for _base, _fn in dict(Stream=o_stream, RootLog=o_root, CrystalSheet=o_sheet, LowBranch=o_branch, Torrent=o_river).items():
        for _s in range(1, 6):
            PROPS['%s%d_%d' % (_base, _v, _s)] = _fn(_v, _s)
PROPS = {name: (fn, size(fn), DECOR_GLOW) for name, fn in PROPS.items()}


# Auto-contrôle appelé par voxel_to_luau.py sur chaque prop (kind : briques pleines, x et z centrés en N // 2).
LIMITS = dict(CrystalRock=(9, 18, 6), CrystalTrunk=(9, 30, 4), CrystalCluster=(9, 24, 5), CrystalFall=(9, 14, 7), RollingGeode=(9, 14, 9),
              Stream=(None, 2, 5), RootLog=(None, 5, 5), CrystalSheet=(None, 2, 8), Torrent=(None, 3, 10))


def selfcheck(name, kind):
    import numpy as np
    xs, ys, zs = np.nonzero(kind)
    xs, zs = xs - kind.shape[0] // 2, zs - kind.shape[2] // 2
    base = name.rstrip('0123456789_')
    if base == "MfArch":     # couloir de ±31 studs libre, rien sous 34 studs au-dessus (Jetpack à 28)
        assert not np.any((np.abs(xs + .5) < 31) & (ys < 34)), name
    elif base in LIMITS:
        mx, my, mz = LIMITS[base]
        assert ys.max() < my and np.abs(zs + .5).max() < mz and (mx is None or np.abs(xs + .5).max() < mx), (name, xs.min(), xs.max(), ys.max(), zs.min(), zs.max())
    elif base == 'LowBranch':   # rien sous 4 studs (8 briques) au-dessus des voies
        w = int(name.split('_')[1]) * 10 - 1
        assert not np.any((np.abs(xs + .5) < w - 3) & (ys < 8)), name

if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    name = next((a for a in argv if a in PROPS), 'MfArch1')
    fn, sz, glow = PROPS[name]
    g = Grid(*sz, R=3)
    fn(g)
    g.export(name, HERE, glow=glow)
