# GREEDRUSH - montagnes enneigées (zone 7) en voxel : décor, repères et obstacles, 3 versions de chaque modèle.
# Version 2 (embellissement) : même pipeline que mountain_forest_props.py (bld.Grid du skill LihFolk stud-voxel), converti
# par voxel_to_luau.py dans un seul module partagé (src/shared/Run/Biomes/SnowMountainsProps.luau), construit par le client.
#   py art/blender/voxel_to_luau.py                                   -> tous les modules, dont SnowMountainsProps.luau
# Coordonnées en briques : x/z centrés, y depuis le sol, avant = -z. La taille de grille est calculée (size()).
#   * décor et repères à 1 stud par brique ; un repère de bord de piste a son avant (-z) tourné vers la piste ;
#   * obstacles à 0,5 stud par brique (dimensions exactes des ObstacleTypes de SnowMountains.luau) ; le coureur arrive par +z.
# Vallée de sapins sous la tempête : neige en deux tons (dessus blanc, lèvres d'ombre bleutées), glaçons sous chaque
# corniche, roche bleu ardoise, glace en trois tons ; deux lueurs : givre vivant (cyan) et cristaux d'aurore (violet).
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get('LIHFOLK_VOXEL_SCRIPTS', os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts')))
from bld import Grid, hx

OUT = os.path.join(HERE, '..', '..', 'src', 'shared', 'Run', 'Biomes')
BUNDLE = 'SnowMountainsProps'

FR, AU = 2, 3                                                      # lueurs (DECOR_GLOW) : givre cyan, aurore violette
SNOW, SNOWS, SNOWD = hx('f2f8ff'), hx('d8e6f6'), hx('c4d8ee')     # neige : dessus, lèvre d'ombre, congère
ICE, ICEL, ICED = hx('86c6ec'), hx('cdebfa'), hx('4a90c8')
PINE, PINED, PINEL = hx('1f7058'), hx('14504a'), hx('318c68')
BARK, BARKD, BARKL = hx('66504a'), hx('493a3c'), hx('8a7064')
PALE, PALED = hx('c9c6d6'), hx('9d9cb6')                           # écorce blanchie des arbres étranges
ROCK, ROCKD, ROCKL = hx('66768c'), hx('46546c'), hx('8e9eb2')
WATER, DEEP = hx('2a6ca8'), hx('1c4678')
BERRY, BERRYD = hx('e0485c'), hx('a8304a')
AMB = hx('b48cf0')                                                 # améthyste mate (pied des cristaux d'aurore)
WOOL, BEAK = hx('fafcff'), hx('f0a040')                            # chouette des neiges


def lit(g, x0, x1, y0, y1, z0, z1, k=FR):
    g.fbox(x0, x1, y0, y1, z0, z1, '000000', k=k)


def cap(g, x0, x1, y, z0, z1, t=2, drip=True):
    """Chape de neige : dessus blanc qui déborde d'une brique, lèvre d'ombre dessous, coulures sur les côtés."""
    g.fbox(x0 - 1, x1 + 1, y, y + 1, z0 - 1, z1 + 1, SNOWS)
    g.fbox(x0, x1, y, y + t, z0, z1, SNOW)
    g.fbox(x0 - 1, x1 + 1, y + 1, y + t, z0, z1, SNOW); g.fbox(x0, x1, y + 1, y + t, z0 - 1, z1 + 1, SNOW)
    if drip and x1 - x0 >= 6:
        g.fbox(x0 - 1, x0 + 1, y - 2, y, z0 + 1, z0 + 3, SNOWS)
        g.fbox(x1 - 2, x1, y - 1, y, z1, z1 + 1, SNOWS)


def icicles(g, pts, top, z0, z1):
    """Glaçons pendus sous `top` : (x, longueur), pointe claire."""
    for x, h in pts:
        g.fbox(x, x + 2, top - h, top, z0, z1, ICE)
        g.fbox(x, x + 1, top - h - 2, top - h, z0, z0 + 1, ICEL)


def tier(g, cx, cz, y, r, h, c, snow=True):
    """Étage de sapin : bloc de feuillage et chape de neige (le moins de blocs possible : le sapin est partout)."""
    g.fbox(cx - r, cx + r, y, y + h, cz - r, cz + r, c)
    if snow:
        g.fbox(cx - r, cx + r, y + h, y + h + 1, cz - r, cz + r, SNOW)          # chape pleine : un seul bloc
        g.fbox(cx - r + 1, cx + r - 1, y + h + 1, y + h + 2, cz - r + 1, cz + r - 1, SNOW)


def crystal(g, x, z, y, h, w=2, k=FR, base=ICE):
    """Cristal de givre (ou d'aurore) : fût mat, arête claire, pointe lumineuse en escalier."""
    g.fbox(x, x + w, y, y + h, z, z + w, base)
    if w >= 3:
        g.fbox(x + w - 1, x + w, y, y + h, z, z + w, ICED if k == FR else AMB)
        g.fbox(x, x + 1, y, y + h, z, z + 1, ICEL)
    t = max(1, h // 4)
    lit(g, x + (1 if w >= 3 else 0), x + w - (1 if w >= 3 else 0), y + h, y + h + t, z + (1 if w >= 3 else 0), z + w - (1 if w >= 3 else 0), k)
    if w < 3:
        lit(g, x, x + w, y + h - t, y + h, z, z + w, k)


def berries(g, pts, z):
    for x, y in pts:
        g.fbox(x, x + 1, y, y + 1, z, z + 1, BERRY)


def owl(g, x, y, z):
    """Chouette des neiges perchée (petit secret de la zone) : 3 × 4 briques, yeux de givre, bec ambré."""
    g.fbox(x, x + 3, y, y + 4, z, z + 3, WOOL); g.fbox(x, x + 3, y + 1, y + 2, z + 1, z + 3, SNOWS)
    lit(g, x, x + 1, y + 3, y + 4, z - 1, z, FR); lit(g, x + 2, x + 3, y + 3, y + 4, z - 1, z, FR)
    g.fbox(x + 1, x + 2, y + 2, y + 3, z - 1, z, BEAK)


# --- décor (1 stud par brique) ---------------------------------------------------------------------------------------
def pine(v):
    def build(g):
        if v == 1:    # grand sapin, neige sur chaque étage
            g.fbox(-1, 1, 0, 5, -1, 1, BARKD); g.fbox(-2, 2, 0, 1, -2, 2, BARKD)
            for i, w in enumerate((9, 7, 5, 3)):
                tier(g, 0, 0, 4 + i * 6, w, 5, (PINED, PINE, PINE, PINEL)[i])
            g.fbox(-1, 1, 28, 33, -1, 1, SNOW); lit(g, 0, 1, 33, 35, 0, 1)
        elif v == 2:  # sapin chargé, penché par le vent
            g.fbox(-1, 2, 0, 6, -1, 1, BARK); g.fbox(-1, 0, 1, 6, -1, 0, BARKL)
            for i, w in enumerate((8, 6, 4)):
                tier(g, i * 2, 0, 5 + i * 7, w, 6, (PINED, PINE, PINEL)[i])
            g.fbox(5, 9, 26, 30, -1, 2, SNOW); g.fbox(8, 11, 24, 27, -1, 1, SNOWS)
            g.fbox(-6, 6, 0, 2, -5, 6, SNOWD); g.fbox(-4, 4, 2, 3, -3, 4, SNOW)
        else:         # sapin étrange : tronc pâle, cime enroulée sur une perle de givre
            g.fbox(-2, 2, 0, 10, -2, 2, PALE); g.fbox(-3, 3, 0, 2, -3, 3, PALED); g.fbox(-2, -1, 2, 10, -2, -1, PALED)
            tier(g, 0, 0, 10, 7, 4, PINED)
            tier(g, 1, 0, 16, 5, 5, PINE)
            g.fbox(0, 3, 23, 31, -1, 2, PINEL); g.fbox(3, 9, 28, 31, -1, 2, PINEL); g.fbox(7, 9, 24, 28, -1, 2, PINEL)
            lit(g, 5, 7, 24, 26, -1, 1); lit(g, 4, 8, 23, 24, 0, 1, AU)
            g.fbox(0, 9, 31, 32, -1, 2, SNOW)
            owl(g, -6, 16, -4)
    return build


def far(v):
    """Lointain, en quelques blocs : 1 à 3 sapins, 4 à 6 sommets enneigés."""
    def build(g):
        if v <= 3:
            w, h = ((7, 8), (6, 10), (8, 7))[v - 1]
            g.fbox(-1, 1, 0, 4, -1, 1, BARKD); g.fbox(-w, w, 4, 4 + h, -w, w, PINED); g.fbox(-w + 2, w - 2, 4 + h, 4 + 2 * h, -w + 2, w - 2, PINE)
            g.fbox(-2, 2, 4 + 2 * h, 10 + 2 * h, -2, 2, SNOW); g.fbox(-w + 2, w - 2, 4 + h, 5 + h, -w + 2, w - 2, SNOW)
        else:
            a, b = ((15, 13), (13, 18), (17, 10))[v - 4]
            g.fbox(-a, a, 0, b, -a, a, ROCK); g.fbox(-a + 5, a - 4, b, 2 * b, -a + 4, a - 5, SNOWD); g.fbox(-a + 9, a - 8, 2 * b, 3 * b, -a + 8, a - 9, SNOW)
    return build


def rock(v):
    def build(g):
        if v == 1:
            g.fbox(-6, 6, 0, 5, -5, 5, ROCK); g.fbox(-6, -5, 0, 5, -5, 5, ROCKD); g.fbox(-4, 5, 5, 8, -4, 4, ROCKL)
            cap(g, -4, 5, 8, -4, 4); g.fbox(-7, -2, 0, 2, -6, 2, SNOW); g.fbox(2, 4, 3, 4, -6, -5, ROCKD)
            icicles(g, ((-3, 2), (2, 3)), 8, -5, -4)
        elif v == 2:
            g.fbox(-7, 4, 0, 5, -4, 5, ROCKD); g.fbox(-5, 6, 2, 9, -5, 3, ROCK); g.fbox(5, 6, 2, 9, -5, 3, ROCKD)
            cap(g, -5, 6, 9, -5, 3); g.fbox(6, 7, 4, 9, -3, 0, ICE); lit(g, 6, 7, 6, 7, -2, -1)
            g.fbox(-8, -4, 0, 2, 1, 6, SNOWD)
        else:
            g.fbox(-5, 5, 0, 4, -5, 5, ROCKD); g.fbox(-3, 4, 4, 11, -3, 3, ROCK); g.fbox(3, 4, 4, 11, -3, 3, ROCKD)
            cap(g, -3, 4, 11, -3, 3); g.fbox(-5, 5, 4, 5, -5, 5, SNOW); g.fbox(-6, 6, 4, 5, -4, 4, SNOWS)
            crystal(g, -5, -4, 0, 5, 2)
    return build


def bush(v):
    def build(g):
        if v == 1:    # congère et sa crête soufflée
            g.fbox(-5, 5, 0, 2, -4, 4, SNOWD); g.fbox(-4, 3, 2, 4, -3, 3, SNOW); g.fbox(-2, 5, 4, 5, -1, 2, SNOW); g.fbox(4, 6, 3, 4, -1, 2, SNOWS)
            g.fbox(-6, -4, 0, 1, -2, 2, SNOWS)
        elif v == 2:  # houx sous la neige
            g.fbox(-4, 4, 0, 4, -3, 3, PINED); g.fbox(-4, -3, 1, 4, -3, 3, PINE); cap(g, -3, 3, 4, -3, 2, 2, False)
            berries(g, ((-3, 2), (0, 1), (2, 3), (-1, 3)), -4)
            g.fbox(1, 3, 3, 4, -4, -3, BERRYD)
        else:         # petit buisson gelé
            g.fbox(-3, 3, 0, 3, -3, 3, PINE); g.fbox(-3, -2, 0, 3, -3, 3, PINED); cap(g, -3, 2, 3, -2, 3, 2, False)
            g.fbox(2, 4, 0, 6, -1, 1, ICEL); lit(g, 2, 3, 6, 7, -1, 0)
    return build


def plant(v):
    """Plantes d'hiver étranges : le givre y luit, l'aurore aussi."""
    def build(g):
        if v == 1:    # clochette de givre
            g.fbox(-1, 1, 0, 10, -1, 1, PINE); g.fbox(1, 5, 8, 10, -1, 1, PINE); g.fbox(3, 7, 4, 8, -2, 2, ICEL); g.fbox(6, 7, 4, 8, -2, 2, ICE)
            lit(g, 4, 6, 3, 4, -1, 1); g.fbox(-4, -1, 2, 3, -1, 1, PINEL); g.fbox(-5, -3, 3, 5, -1, 1, ICEL)
            g.fbox(-3, 3, 0, 1, -3, 3, SNOW)
        elif v == 2:  # chardon de glace
            g.fbox(-1, 1, 0, 5, -1, 1, PINED); g.fbox(-2, 2, 5, 9, -2, 2, ICE); g.fbox(1, 2, 5, 9, -2, 2, ICED)
            for x, z in ((-4, -1), (2, -1), (-1, -4), (-1, 2)):
                g.fbox(x, x + 2, 6, 8, z, z + 2, ICEL)
            lit(g, -1, 1, 9, 12, -1, 1); lit(g, 0, 1, 12, 13, 0, 1, AU); g.fbox(-3, 3, 0, 1, -3, 3, SNOW)
        else:         # crosses pâles couchées par le vent, bourgeons d'aurore
            for x, z, h in ((-4, 0, 8), (0, -2, 11), (3, 2, 6)):
                g.fbox(x, x + 1, 0, h, z, z + 1, PALE); g.fbox(x, x + 4, h, h + 1, z, z + 1, PALE); lit(g, x + 3, x + 4, h - 2, h, z, z + 1, AU)
            g.fbox(-5, 5, 0, 1, -3, 4, SNOW)
    return build


def glacier(v):
    """Langue de glacier prise entre la roche et la neige, crevasse bleue et cristal de givre."""
    def build(g):
        g.fbox(-10, 10, 0, 4, -8, 8, ROCKD); g.fbox(-10, 10, 4, 5, -8, 8, SNOW); g.fbox(-11, 11, 3, 4, -9, 9, SNOWS)
        for x, z, h, w in (((-7, -5, 15, 8), (2, -3, 10, 6)), ((-4, -6, 18, 7), (-9, 0, 9, 5), (4, 0, 12, 5)), ((-8, -4, 11, 6), (-1, -6, 14, 6), (5, -2, 8, 4)))[v - 1]:
            g.fbox(x, x + w, 4, h, z, z + w, ICE); g.fbox(x + w - 1, x + w, 4, h, z, z + w, ICED); g.fbox(x, x + 1, 4, h, z, z + 1, ICEL)
            g.fbox(x, x + w, h // 2, h // 2 + 2, z, z + w, ICED); cap(g, x, x + w, h, z, z + w, 2, False)
        crystal(g, *((5, 3), (-1, 4), (0, 3))[v - 1], 5, 6, 3, AU if v == 2 else FR, AMB if v == 2 else ICE)
    return build


# --- repères au-dessus de la piste : pieds hors du couloir (|x| >= 34), rien sous 34 studs au-dessus (Jetpack à 28) ------
def arch(v):
    def build(g):
        for s in (-1, 1):
            def b(x0, x1, *r, k=None):
                xs = (x0, x1) if s > 0 else (-x1, -x0)
                if k:
                    lit(g, *xs, *r, k=k)
                else:
                    g.fbox(*xs, *r)
            if v == 1:    # deux sapins géants courbés par la neige, cimes jointes, lanternes de givre
                b(40, 46, 0, 12, -3, 3, BARKD); b(36, 52, 0, 2, -8, 8, SNOW)
                for x0, x1, y, w in ((34, 58, 10, 12), (34, 54, 20, 10), (34, 50, 30, 8)):
                    b(x0, x1, y, y + 7, -w, w, PINED if y == 10 else PINE)
                    b(x0, x1 - 2, y + 7, y + 10, -w + 1, w - 1, SNOW); b(x1 - 3, x1, y + 5, y + 8, -3, 3, SNOW)
                b(22, 44, 40, 46, -6, 6, PINE); b(22, 42, 46, 49, -5, 5, SNOW)
                b(10, 28, 44, 49, -5, 5, PINEL); b(10, 26, 49, 52, -4, 4, SNOW); b(2, 12, 46, 50, -3, 3, PINEL); b(0, 12, 50, 52, -3, 3, SNOW)
                b(30, 31, 37, 39, -1, 0, BARKD); b(29, 32, 34, 37, -2, 1, ICEL); b(30, 31, 35, 36, -2, -1, k=FR)
                b(55, 59, 0, 3, -12, -8, SNOWD)
            elif v == 2:  # arche de roche enneigée, cascade figée sur chaque pied, cristaux d'aurore au sommet
                b(34, 48, 0, 44, -7, 7, ROCK); b(34, 35, 0, 44, -7, 7, ROCKD); b(47, 48, 0, 44, -7, 7, ROCKL)
                b(33, 50, 0, 4, -9, 9, SNOW); b(34, 48, 18, 22, -7, 7, ROCKD)
                b(34, 48, 30, 32, -8, 8, SNOW)
                b(24, 34, 38, 48, -6, 6, ROCKD); b(12, 24, 42, 51, -6, 6, ROCK); b(0, 12, 44, 53, -6, 6, ROCKL); b(34, 46, 44, 51, -6, 6, ROCK)
                b(12, 47, 51, 54, -6, 6, SNOW); b(0, 14, 53, 56, -6, 6, SNOW)
                for z0, z1 in ((7, 9), (-9, -7)):
                    b(37, 45, 4, 48, z0, z1, ICE); b(39, 41, 4, 48, z0, z1, ICEL); b(43, 45, 4, 48, z0, z1, ICED); b(36, 46, 4, 8, z0, z1, ICEL)
                    b(40, 41, 20, 22, z0, z1, k=FR); b(38, 39, 34, 36, z0, z1, k=FR)
                for x, h in ((15, 5), (19, 7), (27, 3), (31, 2)):
                    b(x, x + 2, 42 - h, 43, 2, 4, ICE); b(x, x + 1, 41 - h, 42 - h, 2, 3, ICEL)
                b(14, 16, 54, 60, -1, 1, AMB); b(14, 16, 60, 62, -1, 1, k=AU); b(18, 19, 54, 58, 1, 2, AMB); b(18, 19, 58, 59, 1, 2, k=AU)
            else:         # deux vagues de neige figées par le vent, glace bleue dans le creux
                b(38, 54, 0, 16, -9, 9, SNOWD); b(36, 50, 14, 30, -8, 8, SNOW); b(32, 46, 34, 42, -7, 7, SNOW); b(36, 48, 28, 36, -7, 7, SNOWD)
                b(37, 55, 0, 1, -10, 10, SNOWS); b(35, 51, 14, 15, -9, 9, SNOWS); b(31, 47, 33, 34, -8, 8, SNOWS)
                b(20, 40, 41, 48, -6, 6, SNOW); b(20, 40, 40, 41, -5, 5, SNOWS); b(10, 24, 44, 49, -5, 5, SNOWD); b(6, 14, 38, 45, -4, 4, SNOW)
                b(36, 37, 8, 28, -5, 5, ICE); b(35, 36, 12, 24, -3, 3, ICEL); b(26, 34, 40, 41, -5, 5, ICE); b(14, 20, 43, 44, -4, 4, ICE)
                b(35, 36, 16, 18, -1, 1, k=FR); b(4, 8, 37, 38, -2, 2, ICEL)
                for x, h in ((22, 3), (28, 4), (33, 2)):
                    b(x, x + 2, 40 - h, 40, -1, 1, ICE)
        if v == 1:
            icicles(g, ((-20, 4), (-12, 3), (9, 4), (17, 3)), 44, -1, 1)
            lit(g, -2, 2, 42, 46, -2, 2); lit(g, -1, 1, 46, 48, -1, 1, AU)
            owl(g, -7, 52, -2)
        elif v == 2:
            g.fbox(-8, 8, 56, 60, -5, 5, SNOWD); g.fbox(-4, 4, 60, 66, -3, 3, ROCKL); g.fbox(-4, -3, 60, 66, -3, 3, ROCK); cap(g, -4, 4, 66, -3, 3)
            crystal(g, -1, -1, 68, 6, 3, AU, AMB)
        else:
            lit(g, -1, 1, 47, 49, -1, 1, AU)
    return build


# --- repères de bord de piste (avant -z vers la piste) -----------------------------------------------------------------
def icefall(v):
    """Falaise enneigée et sa cascade figée, au-dessus d'un bassin gelé."""
    def build(g):
        g.fbox(-18, 18, 0, 16, 0, 18, ROCKD); g.fbox(-15, 16, 16, 28, 4, 18, ROCK); g.fbox(-18, 18, 16, 18, 0, 4, SNOW); g.fbox(-19, 19, 15, 16, -1, 4, SNOWS)
        for x, y in ((-16, 6), (11, 9), (-9, 22)):
            g.fbox(x, x + 5, y, y + 1, -1 if y < 16 else 3, 0 if y < 16 else 4, ROCKL)
        top = 36 if v != 2 else 32
        g.fbox(-10, 12, 28, top, 8, 18, ROCKL); g.fbox(-15, 16, 28, 30, 4, 8, SNOW); cap(g, -11, 13, top, 7, 18, 3)
        for a, b in (((-5, 5),), ((-11, -4), (3, 10)), ((1, 9),))[v - 1]:
            g.fbox(a, b, 16, 30, 2, 5, ICE); g.fbox(a - 1, b + 1, 2, 18, -2, 0, ICE); g.fbox(b, b + 1, 2, 18, -2, 0, ICED)
            for i, x in enumerate(range(a, b - 1, 3)):
                g.fbox(x, x + 1, 18, 29, 1, 2, ICEL); g.fbox(x, x + 2, 4 + i * 2, 17, -3, -2, ICEL if i % 2 else ICED)
            lit(g, (a + b) // 2, (a + b) // 2 + 1, 6, 12, -3, -2)
            g.fbox(a - 2, b + 2, 1, 3, -4, 0, SNOW)
        g.fbox(-14, 14, 0, 2, -13, 0, SNOW); g.fcut(-11, 11, 1, 2, -11, -2); g.fbox(-11, 11, 0, 1, -11, -2, ICE)
        g.fbox(-7, 2, 0, 1, -8, -7, ICEL); g.fbox(1, 8, 0, 1, -6, -5, ICEL); g.fbox(-4, -1, 0, 1, -10, -9, ICEL)
        crystal(g, -15, -8, 2, 6, 3, AU, AMB); crystal(g, 12, -10, 2, 4, 2)
        if v == 3:    # une partie coule encore
            g.fbox(-9, -6, 2, 17, -1, 0, WATER); g.fbox(-10, -5, 0, 1, -7, -2, DEEP)
        if v == 1:
            for x in (-14, 15):
                g.fbox(x - 1, x + 1, 28, 30, 11, 13, BARKD)
                tier(g, x, 12, 30, 3, 3, PINE); g.fbox(x - 2, x + 2, 35, 38, 10, 14, PINEL); g.fbox(x - 1, x + 1, 38, 40, 11, 13, SNOW)
        if v == 2:
            owl(g, 13, 28, 3)
    return build


def heart(v):
    """Phénomènes du froid : ce que la tempête a façonné."""
    def build(g):
        g.fbox(-15, 15, 0, 2, -13, 13, SNOW); g.fbox(-16, 16, 0, 1, -14, 14, SNOWS)
        if v == 1:    # arbre des tempêtes : toutes les branches couchées par le vent, fruits de givre
            g.fbox(-5, 5, 0, 4, -4, 4, PALED)
            for i in range(4):
                g.fbox(-3 + i, 3 + i, 4 + i * 7, 11 + i * 7, -3, 3, PALE if i % 2 else PALED)
                g.fbox(-3 + i, -2 + i, 4 + i * 7, 11 + i * 7, -3, 3, PALED)
            for y, x1, z in ((13, 16, -3), (20, 20, 0), (27, 18, -2), (31, 13, 1)):
                g.fbox(2, x1, y, y + 3, z, z + 3, PALE); g.fbox(4, x1 + 1, y + 3, y + 5, z - 1, z + 4, SNOW); g.fbox(4, x1 + 1, y + 2, y + 3, z - 1, z, SNOWS)
                lit(g, x1, x1 + 2, y - 1, y + 2, z, z + 2); icicles(g, ((x1 - 4, 2),), y, z, z + 1)
            for x, z in ((-10, -8), (9, 7), (-8, 9)):
                g.fbox(x, x + 3, 2, 3, z, z + 3, SNOWD)
            crystal(g, -12, -2, 2, 5, 2, AU, AMB)
        elif v == 2:  # lac gelé, gerbe d'eau figée en plein élan, cœur d'aurore
            g.fcut(-13, 13, 1, 2, -11, 11); g.fbox(-13, 13, 0, 1, -11, 11, ICE); g.fbox(-9, 4, 0, 1, -7, -6, ICEL); g.fbox(-3, 10, 0, 1, 6, 7, ICEL)
            g.fbox(-7, -2, 0, 1, 2, 6, ICED); g.fbox(5, 9, 0, 1, -4, 0, ICED)
            g.fbox(-5, 5, 1, 5, -5, 5, ICED); g.fbox(-3, 3, 5, 14, -3, 3, ICE); g.fbox(2, 3, 5, 14, -3, 3, ICED)
            for x, z, y, h in ((-8, -2, 4, 9), (5, -2, 5, 10), (-2, -8, 4, 8), (-2, 5, 5, 11), (-6, 4, 8, 8), (4, -6, 9, 8)):
                g.fbox(x, x + 3, y, y + h, z, z + 3, ICE); g.fbox(x, x + 1, y, y + h, z, z + 1, ICEL); g.fbox(x, x + 3, y + h, y + h + 2, z, z + 3, ICEL)
                lit(g, x + 1, x + 2, y + h + 2, y + h + 3, z + 1, z + 2)
            g.fbox(-4, 4, 14, 18, -4, 4, ICEL); lit(g, -2, 2, 18, 22, -2, 2, AU); lit(g, -1, 1, 22, 24, -1, 1)
        else:         # aiguille de roche, anneaux de neige tenus par le vent
            g.fbox(-7, 7, 2, 10, -6, 6, ROCKD); g.fbox(-5, 5, 10, 24, -4, 4, ROCK); g.fbox(-5, -4, 10, 24, -4, 4, ROCKD)
            g.fbox(-3, 4, 24, 36, -3, 3, ROCKL); g.fbox(3, 4, 24, 36, -3, 3, ROCK); cap(g, -3, 4, 36, -3, 3, 3)
            g.fbox(-7, 7, 10, 11, -6, 6, SNOW); g.fbox(-8, 8, 9, 10, -7, 7, SNOWS)
            for y, r in ((15, 11), (28, 9)):
                g.fbox(-r, r, y, y + 2, -r, -r + 2, SNOW); g.fbox(-r, r, y, y + 2, r - 2, r, SNOW); g.fbox(-r, -r + 2, y, y + 2, -r, r, SNOW); g.fbox(r - 2, r, y, y + 2, -r, r, SNOW)
                lit(g, -2, 2, y, y + 2, -r, -r + 2); lit(g, -1, 1, y, y + 2, r - 2, r, AU)
            crystal(g, 0, 0, 39, 5, 2, AU, AMB)
            for x, z in ((-12, -10), (10, 9)):
                crystal(g, x, z, 2, 4, 2)
    return build


# --- obstacles (échelle 0,5 : 2 briques par stud) ; sombres ou colorés sous la neige, pour se détacher de la piste --------
def lanes(span):
    w = span * 10 - 1                   # demi-largeur en briques : largeur span × 10 - 1 studs
    step = 2 * w // span
    return w, [-w + i * step + step // 2 for i in range(span)]


def o_rock(v):      # 9 studs (18 briques), 6 de profondeur (12), une voie
    def build(g):
        if v == 1:
            g.fbox(-8, 8, 0, 10, -6, 6, ROCKD); g.fbox(-6, 6, 10, 15, -5, 5, ROCK); g.fbox(-6, -5, 10, 15, -5, 5, ROCKD)
            g.fbox(-7, 7, 15, 17, -5, 5, SNOW); g.fbox(-8, 8, 14, 15, -6, 6, SNOWS); g.fbox(-8, -5, 10, 12, -6, 6, SNOW)
            g.fbox(-4, 3, 4, 5, 5, 6, ROCK); icicles(g, ((-6, 2), (3, 3)), 14, 5, 6)
        elif v == 2:
            g.fbox(-8, 0, 0, 15, -5, 5, ROCKD); g.fbox(0, 8, 0, 11, -6, 5, ROCK); g.fbox(7, 8, 0, 11, -6, 5, ROCKD)
            g.fbox(-8, 0, 15, 17, -5, 5, SNOW); g.fbox(-8, 1, 14, 15, -6, 5, SNOWS); g.fbox(0, 8, 11, 13, -6, 5, SNOW)
            g.fbox(-1, 1, 2, 11, 4, 5, ICE); lit(g, -1, 1, 5, 7, 4, 5)
        else:
            g.fbox(-7, 7, 0, 6, -6, 6, ROCKD); g.fbox(-8, 8, 5, 14, -5, 5, ROCK); g.fbox(-8, -7, 5, 14, -5, 5, ROCKD)
            g.fbox(-8, 8, 14, 16, -5, 5, SNOW); g.fbox(-8, 8, 13, 14, 5, 6, SNOWS)
            for x, h in ((-7, 5), (-2, 7), (4, 4)):
                g.fbox(x, x + 2, 14 - h, 14, 5, 6, ICEL)
            lit(g, -1, 0, 7, 8, 5, 6)
    return build


def o_pine(v):      # 15 studs (30 briques), 4 de profondeur (8)
    def build(g):
        g.fbox(-2, 2, 0, 5, -2, 2, BARKD); g.fbox(-5, 5, 0, 1, -4, 4, SNOWD)
        for i, w in enumerate(((8, 7, 5), (8, 6, 6), (7, 7, 4))[v - 1]):
            y = 4 + i * 8
            g.fbox(-w, w, y, y + 6, -4, 4, (PINED, PINE, PINEL)[i])
            g.fbox(-w + 1, w - 1, y + 6, y + 8, -3, 3, SNOW); g.fbox(-w, -w + 2, y + 4, y + 7, -4, -1, SNOW)
        g.fbox(-1, 1, 28, 29, -1, 1, SNOW)
        if v == 3:
            lit(g, -1, 1, 26, 28, 3, 4)
        elif v == 2:
            berries(g, ((-5, 7), (3, 14), (-2, 22)), 3)
        else:
            icicles(g, ((-6, 2), (4, 2)), 12, 3, 4)
    return build


def o_spire(v):     # 12 studs (24 briques), 5 de profondeur (10) : dent de roche et de glace
    def build(g):
        g.fbox(-8, 8, 0, 3, -5, 5, SNOWD); g.fbox(-8, 8, 0, 1, -5, -4, SNOWS)
        for x, z, h, w, c in (((-4, -3, 20, 7, ROCKD), (4, -1, 13, 4, ICED), (-8, 0, 10, 4, ROCK)), ((-8, -3, 14, 6, ICED), (-1, -4, 20, 6, ROCK), (5, 0, 9, 3, ROCKD)),
                              ((-7, -3, 19, 5, ROCK), (-2, 0, 12, 4, ICED), (2, -3, 20, 5, ROCKD)))[v - 1]:
            g.fbox(x, x + w, 0, h, z, z + w, c)
            g.fbox(x, x + 1, 0, h, z, z + 1, ICEL if c is ICED else ROCKL)
            g.fbox(x, x + w, h, h + (3 if c is not ICED else 1), z, z + w, SNOW)
            if c is ICED:
                lit(g, x + 1, x + w - 1, h + 1, h + 2, z + 1, z + w - 1)
    return build


def o_stream(v, span):   # ruisseau à demi gelé : 1 stud au plus (2 briques), 5 de profondeur (10)
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 2, -5, -3, SNOW); g.fbox(-w, w, 0, 2, 3, 5, SNOW); g.fbox(-w, w, 0, 1, -3, 3, DEEP)
        g.fbox(-w, w, 1, 2, -3, -2, SNOWS); g.fbox(-w, w, 1, 2, 2, 3, SNOWS)
        for cx in xs:
            g.fbox(cx - 7, cx - 1 - v, 0, 2, 0, 3, ICE); g.fbox(cx + v, cx + 7, 0, 2, -3, -1, ICEL)
            g.fbox(cx - 6, cx - 2 - v, 1, 2, 0, 1, ICEL); g.fbox(cx - 1, cx + 1, 0, 1, -1, 0, WATER)
    return build


def o_log(v, span):      # tronc couché : 2,5 studs (5 briques), 4 de profondeur (8)
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 4, -3, 3, BARK); g.fbox(-w, w, 1, 3, -4, 4, BARKD); g.fbox(-w + 1, w - 1, 4, 5, -3, 2, SNOW)
        g.fbox(-w, w, 3, 4, 3, 4, SNOWS); g.fbox(-w - 1, -w + 1, 0, 4, -3, 3, BARKL); g.fbox(w - 1, w + 1, 0, 4, -3, 3, BARKL)
        for cx in xs:
            if v == 1:
                g.fbox(cx - 5, cx - 3, 2, 4, 3, 4, BARKL); g.fbox(cx + 2, cx + 6, 3, 4, 3, 4, SNOW)
            elif v == 2:
                g.fbox(cx - 4, cx + 1, 0, 2, 3, 4, SNOW); g.fbox(cx + 4, cx + 5, 1, 4, 3, 4, ICEL); lit(g, cx + 4, cx + 5, 1, 2, 3, 4)
            else:
                g.fbox(cx - 2, cx + 3, 1, 4, 3, 4, PINE); g.fbox(cx - 6, cx - 5, 2, 3, 3, 4, BERRY); g.fbox(cx - 4, cx - 3, 1, 2, 3, 4, BERRY)
    return build


def o_ice(v, span):      # glace mince, toujours visible : 8 studs de profondeur (16)
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 1, -8, 8, ICEL); g.fbox(-w, w, 0, 1, -8, -7, SNOW); g.fbox(-w, w, 0, 1, 7, 8, SNOW)
        for cx in xs:
            for z, dx in (((-5, -2), (0, 1), (5, -1)), ((-6, 1), (-1, -2), (4, 2)), ((-4, 0), (2, -3), (6, 1)))[v - 1]:
                g.fbox(cx - 6 + dx, cx + 6 + dx, 1, 2, z, z + 1, ICED)
            g.fbox(cx - 2, cx + 2, 0, 1, -3, 3, ICE); lit(g, cx, cx + 1, 1, 2, -1, 1)
    return build


def o_branch(v, span):   # branche basse enneigée : dessous à 4 studs (8 briques ; collision à 3,6)
    def build(g):
        w, xs = lanes(span)
        for x0 in (-w - 1, w - 2):
            g.fbox(x0, x0 + 3, 0, 8, -4, 4, (BARKD, ROCKD, PALED)[v - 1]); g.fbox(x0 - 1, x0 + 4, 0, 1, -5, 5, SNOWD)
        g.fbox(-w - 1, w + 1, 8, 12, -4, 4, (BARK, ROCK, PALE)[v - 1]); g.fbox(-w - 1, w + 1, 8, 9, 3, 4, (BARKD, ROCKD, PALED)[v - 1])
        g.fbox(-w, w, 12, 15, -4, 4, SNOW); g.fbox(-w - 1, w + 1, 12, 13, -5, 5, SNOWS)
        for cx in xs:
            if v == 1:
                g.fbox(cx - 6, cx + 5, 9, 14, 3, 5, PINE); g.fbox(cx - 6, cx + 5, 9, 10, 3, 5, PINED); g.fbox(cx - 4, cx + 3, 15, 17, -3, 3, SNOWD)
            elif v == 2:
                for dx, h in ((-6, 3), (-1, 4), (4, 2)):
                    g.fbox(cx + dx, cx + dx + 2, 12 - h, 12, 4, 5, ICEL)
                lit(g, cx - 1, cx + 1, 12 - 4, 12 - 3, 4, 5)
            else:
                lit(g, cx - 1, cx + 1, 9, 11, 4, 5); lit(g, cx + 4, cx + 5, 13, 15, 4, 5, AU); g.fbox(cx - 5, cx + 5, 15, 16, -2, 2, SNOWD)
    return build


def o_river(v, span):    # tronçon de rivière aux glaces brisées : 10 studs de long (20 briques) ; trois par obstacle
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 1, -10, 10, DEEP)
        for x0 in (-w - 1, w - 1):
            g.fbox(x0, x0 + 2, 0, 2, -10, 10, SNOW)
        for i, cx in enumerate(xs):
            g.fbox(cx - 1, cx + 1, 0, 1, -10, 10, WATER)
            for dx, z, a in ((-7, (v * 5 + i * 3) % 12 - 9, 6), (1, (v * 7 + i * 5 + 4) % 12 - 9, 5)):
                g.fbox(cx + dx, cx + dx + a, 0, 2, z, z + 6, ICE); g.fbox(cx + dx + 1, cx + dx + a - 1, 1, 2, z + 1, z + 5, ICEL)
                g.fbox(cx + dx, cx + dx + a, 1, 2, z, z + 1, SNOW)
    return build


def o_icicle(v):    # glaçons qui tombent : 7 studs (14 briques), pointes en bas
    def build(g):
        for x, z, y, h, w in (((-3, -3, 3, 11, 6), (3, 0, 6, 8, 3), (-6, -1, 7, 7, 3)), ((-5, -3, 4, 10, 5), (1, -2, 2, 12, 5)), ((-6, -4, 5, 9, 4), (-1, -3, 2, 12, 4), (3, 0, 6, 8, 4)))[v - 1]:
            g.fbox(x, x + w, y, y + h, z, z + w, ICED); g.fbox(x, x + 1, y, y + h, z + w - 1, z + w, ICEL); g.fbox(x + 1, x + w - 1, max(0, y - 3), y, z + 1, z + w - 1, ICEL)
            g.fbox(x, x + w, y + h - 2, y + h, z, z + w, SNOW)
            lit(g, x + 1, x + 2, y + 1, y + 3, z + w - 1, z + w)
    return build


def o_ball(v):      # boule de neige roulante : 7 studs (14 briques), branches et cailloux pris dedans
    def build(g):
        for r, y0, y1 in ((4, 0, 2), (6, 2, 4), (7, 4, 10), (6, 10, 12), (4, 12, 14)):
            c = SNOWD if y0 in (2, 10) else SNOW
            g.fbox(-r, r, y0, y1, -r + 1, r - 1, c); g.fbox(-r + 1, r - 1, y0, y1, -r, r, c)
        g.fbox(-5, 0, 8, 9, 6, 8, BARKD); g.fbox(2, 5, 4, 7, 5, 8, ROCKD); g.fbox(-8, -6, 4, 7, -2, 1, ROCK); g.fbox(6, 8, 7, 8, -4, 2, BARK); g.fbox(-1, 3, 5, 8, -8, -6, ROCKD)
        g.fbox(*((-2, 2), (1, 4), (-4, -1))[v - 1], 12, 14, -3, 2, PINE)
        g.fbox(-4, -2, 9, 10, -8, -7, PINED); g.fbox(4, 5, 2, 4, -6, -5, BERRY)
    return build


def o_burst(v):     # bouche de blizzard, partie toujours visible : trou dans la neige bordé de glace
    def build(g):
        g.fbox(-7, 7, 0, 2, -4, 4, SNOW); g.fbox(-5, 5, 0, 2, -3, 3, ICED); g.fbox(-3, 3, 0, 2, -2, 2, DEEP); lit(g, -1, 1, 0, 2, -1, 1)
        g.fbox(-7, 7, 1, 2, 3, 4, SNOWS)
        if v == 1:
            g.fbox(-8, -5, 0, 4, -4, -1, ROCKD); g.fbox(5, 8, 0, 3, 1, 4, ROCK); g.fbox(-8, -5, 4, 5, -4, -1, SNOW)
        elif v == 2:
            g.fbox(-8, -6, 0, 6, -4, -2, ICE); g.fbox(6, 8, 0, 5, -4, -2, ICE); lit(g, -7, -6, 6, 7, -3, -2); lit(g, 6, 7, 5, 6, -3, -2)
        else:
            g.fbox(-8, -5, 2, 4, 1, 4, SNOWD); g.fbox(5, 8, 0, 4, -4, -1, ROCKD); g.fbox(5, 8, 4, 5, -4, -1, SNOW)
    return build


DECOR_GLOW = {FR: hx('8ce4ff'), AU: hx('c88cff')}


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
    PROPS['SnFar%d' % _v] = far(_v)
for _v in (1, 2, 3):
    for _base, _fn in dict(SnPine=pine, SnRock=rock, SnBush=bush, SnPlant=plant, SnGlacier=glacier, SnArch=arch, SnIcefall=icefall, SnHeart=heart,
                           SnowRock=o_rock, SnowPine=o_pine, SnowSpire=o_spire, IcicleFall=o_icicle, RollingSnowball=o_ball, SnowBurst=o_burst).items():
        PROPS['%s%d' % (_base, _v)] = _fn(_v)
    for _base, _fn in dict(FrozenStream=o_stream, SnowLog=o_log, ThinIce=o_ice, SnowBranch=o_branch, IceRiver=o_river).items():
        for _s in range(1, 6):
            PROPS['%s%d_%d' % (_base, _v, _s)] = _fn(_v, _s)
PROPS = {name: (fn, size(fn), DECOR_GLOW) for name, fn in PROPS.items()}


# Auto-contrôle appelé par voxel_to_luau.py sur chaque prop (kind : briques pleines, x et z centrés en N // 2).
# Gabarits des ObstacleTypes (en briques, échelle 0,5) : (demi-largeur, hauteur, demi-profondeur).
LIMITS = dict(SnowRock=(9, 18, 6), SnowPine=(9, 30, 4), SnowSpire=(9, 24, 5), IcicleFall=(9, 14, 7), RollingSnowball=(9, 14, 9),
              FrozenStream=(None, 2, 5), SnowLog=(None, 5, 5), ThinIce=(None, 2, 8), IceRiver=(None, 3, 10))


def selfcheck(name, kind):
    import numpy as np
    xs, ys, zs = np.nonzero(kind)
    xs, zs = xs - kind.shape[0] // 2, zs - kind.shape[2] // 2
    base = name.rstrip('0123456789_')
    if base == "SnArch":     # couloir de ±31 studs libre, rien sous 34 studs au-dessus (Jetpack à 28)
        assert not np.any((np.abs(xs + .5) < 31) & (ys < 34)), name
    elif base in LIMITS:
        mx, my, mz = LIMITS[base]
        assert ys.max() < my and np.abs(zs + .5).max() < mz and (mx is None or np.abs(xs + .5).max() < mx), (name, xs.min(), xs.max(), ys.max(), zs.min(), zs.max())
    elif base == 'SnowBranch':   # rien sous 4 studs (8 briques) au-dessus des voies
        w = int(name.split('_')[1]) * 10 - 1
        assert not np.any((np.abs(xs + .5) < w - 3) & (ys < 8)), name


if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    name = next((a for a in argv if a in PROPS), 'SnArch1')
    fn, sz, glow = PROPS[name]
    g = Grid(*sz, R=3)
    fn(g)
    g.export(name, HERE, glow=glow)
