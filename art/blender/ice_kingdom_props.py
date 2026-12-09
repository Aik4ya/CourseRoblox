# GREEDRUSH - royaume de glace (zone 8) en voxel : décor, repères et obstacles, 3 versions de chaque modèle.
# Version 2 (embellissement, IMP-143) : même pipeline que snow_mountains_props.py (bld.Grid du skill LihFolk stud-voxel),
# converti par voxel_to_luau.py dans un seul module partagé (src/shared/Run/Biomes/IceKingdomProps.luau).
#   py art/blender/voxel_to_luau.py ice_kingdom_props                -> IceKingdomProps.luau seulement
# Coordonnées en briques : x/z centrés, y depuis le sol, avant = -z. La taille de grille est calculée (size()).
#   * décor et repères à 1 stud par brique ; un repère de bord de piste a son avant (-z) tourné vers la piste ;
#   * obstacles à 0,5 stud par brique (dimensions exactes des ObstacleTypes d'IceKingdom.luau) ; le coureur arrive par +z.
# Royaume intact où le temps s'est arrêté : pierre de glace blanche (dessus clair, côté ombré), toits bleus en escalier,
# or royal pour les ornements, fenêtres encore allumées (cyan). Le violet lumineux est réservé à la magie du temps.
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get('LIHFOLK_VOXEL_SCRIPTS', os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts')))
from bld import Grid, hx

OUT = os.path.join(HERE, '..', '..', 'src', 'shared', 'Run', 'Biomes')
BUNDLE = 'IceKingdomProps'

CY, TI = 2, 3                                                      # lueurs (DECOR_GLOW) : fenêtres et lampes, magie du temps
WHITE, WHITES, WHITED = hx('f4faff'), hx('dce8f6'), hx('c4d6ec')   # pierre de glace : face, côté ombré, socle
ICE, ICEL, ICED = hx('7cc4f0'), hx('bce6fa'), hx('3e8ed2')
BLUE, BLUED, BLUEL = hx('2a5cb4'), hx('1a3a7c'), hx('4a80d4')      # toits, bannières, armures
VIO, VIOL = hx('7446c0'), hx('b48cec')                             # violet mat (étoffes du temps)
GOLD, GOLDD = hx('f2c84a'), hx('c8963a')                           # or royal
DEEP = hx('12285c')


def lit(g, x0, x1, y0, y1, z0, z1, k=CY):
    g.fbox(x0, x1, y0, y1, z0, z1, '000000', k=k)


def icicles(g, pts, top, z0, z1):
    """Glaçons pendus sous `top` : (x, longueur), pointe claire."""
    for x, h in pts:
        g.fbox(x, x + 2, top - h, top, z0, z1, ICE)


def motes(g, pts):
    """Éclats du temps immobiles en l'air : (x, y, z)."""
    for x, y, z in pts:
        lit(g, x, x + 1, y, y + 1, z, z + 1, TI)


def window(g, x, y, z, w=2, h=5):
    """Fenêtre allumée sur la face z (avant -z) : cadre bleu nuit, vitre cyan."""
    g.fbox(x - 1, x + w + 1, y - 1, y + h + 1, z, z + 1, BLUED)
    lit(g, x, x + w, y, y + h, z, z + 1)


def roof(g, cx, cz, y, r, step=4):
    """Flèche en escalier, arête claire côté piste, épi d'or et sa perle allumée."""
    i = 0
    while r > 0:
        g.fbox(cx - r, cx + r, y, y + step, cz - r, cz + r, BLUE if i % 2 == 0 else BLUED)
        g.fbox(cx - r, cx + r, y, y + 1, cz - r, cz - r + 1, BLUEL)
        y += step; r -= 2; i += 1
    g.fbox(cx, cx + 1, y, y + 3, cz, cz + 1, GOLD); lit(g, cx, cx + 1, y + 3, y + 4, cz, cz + 1)


def tower(g, cx, cz, r, h, y=0):
    """Tour de pierre de glace : corniche à créneaux d'angle, fenêtre allumée, flèche."""
    g.fbox(cx - r, cx + r, y, y + h, cz - r, cz + r, WHITE); g.fbox(cx + r - 1, cx + r, y, y + h, cz - r, cz + r, WHITES)
    g.fbox(cx - r - 1, cx + r + 1, y + h - 4, y + h, cz - r - 1, cz + r + 1, ICE); g.fbox(cx - r - 1, cx + r + 1, y + h - 4, y + h - 3, cz - r - 1, cz + r + 1, ICED)
    for sx in (cx - r - 1, cx + r - 1):
        for sz in (cz - r - 1, cz + r - 1):
            g.fbox(sx, sx + 2, y + h, y + h + 2, sz, sz + 2, ICE)
    if h >= 16:
        window(g, cx - 1, y + h - 13, cz - r - 1, 2, 5)
    roof(g, cx, cz, y + h, r - 1)


def banner(g, x, y0, y1, z, w=2):
    """Bannière royale sur la face z : étoffe bleue, emblème d'or, pointe."""
    g.fbox(x - w, x + w, y0, y1, z, z + 1, BLUE); g.fbox(x - w, x + w, y1 - 1, y1, z - 1, z, GOLDD)
    g.fbox(x - 1, x + 1, (y0 + y1) // 2, (y0 + y1) // 2 + 2, z - 1, z, GOLD)
    g.fbox(x - w + 1, x + w - 1, y0 - 2, y0, z, z + 1, BLUED)


def ring(g, r, y0, y1, w, c, cx=0, cz=0, k=None):
    box = (lambda *b: lit(g, *b, k=k)) if k else (lambda *b: g.fbox(*b, c))
    box(cx - r, cx + r, y0, y1, cz - r, cz - r + w); box(cx - r, cx + r, y0, y1, cz + r - w, cz + r)
    box(cx - r, cx - r + w, y0, y1, cz - r + w, cz + r - w); box(cx + r - w, cx + r, y0, y1, cz - r + w, cz + r - w)


def person(g, x, z, c, arm=0, hat=None):
    """Habitant pris par la glace en plein geste : bottes, manteau, ceinture d'or, tête givrée."""
    g.fbox(x - 2, x + 2, 0, 4, z - 1, z + 1, BLUED); g.fbox(x - 2, x + 2, 4, 10, z - 2, z + 1, c); g.fbox(x - 2, x + 2, 6, 7, z - 2, z - 1, GOLD)
    g.fbox(x - 2, x + 2, 10, 14, z - 2, z + 2, ICEL)
    if hat is not None:
        g.fbox(x - 2, x + 2, 14, 15, z - 2, z + 2, hat)
    if arm:
        g.fbox(min(x + 2 * arm, x + 6 * arm), max(x + 2 * arm, x + 6 * arm), 7, 9, z - 1, z + 1, c)


# --- décor (1 stud par brique) ---------------------------------------------------------------------------------------
def house(v):
    """Maisons de la ville, intactes ; fenêtres encore allumées."""
    def build(g):
        w, h, d = ((9, 14, 7), (7, 20, 7), (11, 11, 8))[v - 1]
        g.fbox(-w - 1, w + 1, 0, 2, -d - 1, d + 1, ICED)
        g.fbox(-w, w, 2, h, -d, d, WHITE if v != 2 else WHITES); g.fbox(w - 1, w, 2, h, -d, d, WHITED)
        g.fbox(-w - 1, w + 1, h - 1, h + 1, -d - 1, d + 1, ICE)
        for i in range(3):
            g.fbox(-w + i * 3, w - i * 3, h + 1 + i * 3, h + 4 + i * 3, -d, d, (BLUED, BLUE, BLUEL)[i])
        g.fbox(-w + 6, w - 6, h + 10, h + 11, -d + 1, d - 1, ICEL)
        g.fbox(-3, 3, 2, 9, -d - 1, -d, GOLDD); g.fbox(-2, 2, 2, 8, -d - 1, -d, BLUED); g.fbox(-1, 1, 5, 6, -d - 2, -d - 1, GOLD)
        for x in (-w + 2, w - 4):
            window(g, x, 5, -d - 1, 2, 4)
        icicles(g, ((-w + 1, 2), (w - 3, 3)), h - 1, -d - 1, -d)
        if v == 2:      # balcon à rambarde d'or, porte-fenêtre allumée
            g.fbox(-5, 5, 11, 12, -d - 4, -d, ICE); g.fbox(-5, 5, 12, 13, -d - 4, -d - 3, GOLD)
            window(g, -2, 12, -d - 1, 4, 5)
        elif v == 3:    # fumée de cheminée arrêtée, éclats du temps dedans
            g.fbox(5, 8, 12, 22, -2, 1, WHITED); g.fbox(4, 9, 22, 23, -3, 2, ICE)
            g.fbox(4, 8, 24, 27, -2, 2, ICEL); g.fbox(6, 11, 29, 33, -1, 4, WHITE); g.fbox(9, 12, 35, 37, 1, 4, ICEL)
            motes(g, ((8, 28, -3), (11, 34, 0)))
        else:           # enseigne à la royale
            g.fbox(w, w + 4, 10, 11, -d, -d + 1, GOLDD); g.fbox(w + 1, w + 4, 6, 10, -d, -d + 1, BLUE); g.fbox(w + 2, w + 3, 7, 9, -d - 1, -d, GOLD)
    return build


def turret(v):
    def build(g):
        r, h = ((5, 26), (4, 34), (6, 20))[v - 1]
        g.fbox(-r - 2, r + 2, 0, 4, -r - 2, r + 2, ICED); g.fbox(-r - 2, r + 2, 3, 4, -r - 2, -r - 1, ICEL)
        tower(g, 0, 0, r, h)
        g.fbox(-2, 2, 4, 10, -r - 1, -r, BLUED); g.fbox(-3, 3, 10, 11, -r - 1, -r, GOLDD)
        if v == 1:      # horloge arrêtée au-dessus de la porte
            g.fbox(-2, 2, 13, 17, -r - 1, -r, GOLD); lit(g, -1, 1, 14, 16, -r - 2, -r - 1, TI)
        elif v == 2:    # drapeau figé en plein vent
            g.fbox(r, r + 1, 22, 34, 0, 1, GOLDD); g.fbox(r + 1, r + 9, 26, 32, 0, 1, BLUE)
            g.fbox(r + 4, r + 6, 28, 30, -1, 0, GOLD); g.fbox(r + 9, r + 12, 27, 31, 0, 1, BLUEL)
        else:           # pierres arrachées au mur, restées en l'air
            g.fbox(r + 2, r + 5, 12, 15, -2, 1, WHITE); g.fbox(r + 4, r + 6, 18, 20, 1, 3, ICE)
            motes(g, ((r + 3, 11, -1), (r + 5, 17, 2), (r + 2, 22, 0)))
    return build


def far(v):
    """Lointain, en quelques blocs : 1 à 3 tours du rempart, 4 à 6 palais."""
    def build(g):
        if v <= 3:
            r, h = ((6, 14), (5, 20), (7, 10))[v - 1]
            g.fbox(-r, r, 0, h, -r, r, WHITE); g.fbox(-r - 1, r + 1, h, h + 3, -r - 1, r + 1, ICE)
            g.fbox(-r + 1, r - 1, h + 3, h + 9, -r + 1, r - 1, BLUE); g.fbox(-2, 2, h + 9, h + 15, -2, 2, BLUED); g.fbox(0, 1, h + 15, h + 18, 0, 1, GOLD)
            lit(g, -1, 1, h - 7, h - 3, -r - 1, -r)
        else:
            a, b = ((16, 20), (13, 28), (18, 15))[v - 4]
            g.fbox(-a, a, 0, b, -9, 9, WHITES); g.fbox(-a, a, b, b + 3, -10, 10, ICE)
            for x, h in ((a - 8, b + 9), (-a + 5, b + 22)):
                g.fbox(x, x + 7, b + 3, h, -4, 4, WHITE); g.fbox(x + 1, x + 6, h, h + 12, -3, 3, BLUE); g.fbox(x + 3, x + 4, h + 12, h + 15, 0, 1, GOLD)
            lit(g, -2, 2, 4, b - 4, -10, -9)
    return build


def lamp(v):
    """Mobilier de l'avenue."""
    def build(g):
        if v == 1:     # réverbère : lanterne vitrée, chapeau bleu, épi d'or
            g.fbox(-2, 2, 0, 2, -2, 2, ICED); g.fbox(-1, 1, 2, 12, -1, 1, BLUED); g.fbox(-2, 2, 7, 8, -2, 2, GOLDD)
            g.fbox(-2, 2, 12, 16, -2, 2, BLUED); lit(g, -2, 2, 13, 15, -1, 1); lit(g, -1, 1, 13, 15, -2, 2)
            g.fbox(-3, 3, 16, 17, -3, 3, BLUE); g.fbox(-1, 1, 17, 18, -1, 1, GOLD)
        elif v == 2:   # vasque, flamme arrêtée par la magie du temps
            g.fbox(-2, 2, 0, 5, -2, 2, WHITE); g.fbox(-4, 4, 5, 8, -4, 4, ICE); g.fbox(-4, 4, 7, 8, -4, 4, GOLD)
            g.fbox(-2, 2, 8, 11, -2, 2, VIO); lit(g, -1, 1, 11, 15, -1, 1, TI); lit(g, 1, 2, 13, 14, 0, 1, TI)
        else:          # if taillé, pris par la glace
            g.fbox(-3, 3, 0, 3, -3, 3, WHITED); g.fbox(-3, 3, 3, 8, -3, 3, ICED); g.fbox(-2, 2, 8, 12, -2, 2, ICE); g.fbox(-1, 1, 12, 15, -1, 1, ICEL)
            g.fbox(-3, 3, 3, 4, -4, -3, ICEL); lit(g, 0, 1, 15, 16, 0, 1)
    return build


def life(v):
    """Habitants figés en pleine vie quotidienne."""
    def build(g):
        g.fbox(-9, 9, 0, 1, -5, 5, ICEL)
        if v == 1:     # marché : étal, auvent rayé, fruits restés en l'air
            g.fbox(0, 9, 1, 6, -2, 4, ICED); g.fbox(0, 9, 5, 6, -2, -1, GOLDD)
            g.fbox(-1, 9, 13, 15, -4, 5, BLUE); g.fbox(-1, 9, 13, 14, -4, -3, GOLD); g.fbox(3, 5, 14, 15, -4, 5, WHITE)
            g.fbox(0, 1, 6, 13, 3, 4, WHITE); g.fbox(8, 9, 6, 13, 3, 4, WHITE)
            person(g, -5, 0, VIO, 1, BLUE)
            motes(g, ((0, 10, -2), (2, 8, -2), (4, 10, -2), (6, 9, -1)))
        elif v == 2:   # charrette arrêtée, caisses qui tombent
            g.fbox(-3, 8, 4, 9, -3, 3, ICED); g.fbox(-3, 8, 8, 9, -3, -2, GOLDD); g.fbox(-1, 2, 1, 6, -5, -3, BLUED); g.fbox(4, 7, 1, 6, -5, -3, BLUED)
            g.fbox(1, 5, 9, 13, -2, 2, WHITE); g.fbox(7, 10, 13, 16, -1, 2, ICE); g.fbox(9, 12, 18, 21, -3, 0, ICE)
            person(g, -7, 0, BLUEL, 1); motes(g, ((8, 17, 3), (11, 22, -1)))
        else:          # enfants et ballon suspendu
            person(g, -6, 1, BLUEL, 1, GOLD); person(g, 6, 0, VIO, -1); lit(g, -1, 2, 14, 17, -1, 2, TI); g.fbox(0, 1, 13, 14, 0, 1, GOLD)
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
            if v == 1:     # grande porte du royaume : deux tours, bannières, créneaux, horloge du temps au sommet
                b(34, 52, 0, 5, -10, 10, ICED); b(34, 52, 4, 5, -11, -10, ICEL)
                b(35, 51, 5, 54, -8, 8, WHITE); b(35, 36, 5, 54, -8, 8, WHITES); b(50, 51, 5, 54, -8, 8, WHITED)
                b(34, 52, 26, 30, -9, 9, ICE); b(34, 52, 26, 27, -9, 9, ICED); b(34, 52, 50, 54, -9, 9, ICE); b(34, 52, 50, 51, -9, 9, ICED)
                for x in (34, 40, 46):
                    b(x, x + 3, 54, 56, -9, -7, ICE)
                for i, r in enumerate((7, 5, 3, 1)):
                    b(43 - r, 43 + r, 54 + i * 5, 59 + i * 5, -r, r, BLUED if i % 2 else BLUE); b(43 - r, 43 + r, 54 + i * 5, 55 + i * 5, -r - 1, -r, BLUEL)
                b(43, 44, 74, 77, 0, 1, GOLD); b(43, 44, 77, 78, 0, 1, k=CY)
                b(24, 35, 38, 52, -6, 6, WHITES); b(0, 24, 43, 52, -6, 6, WHITE); b(0, 35, 52, 55, -7, 7, ICE); b(0, 35, 43, 44, -7, -6, GOLDD)
                for x in (3, 13, 23):
                    b(x, x + 6, 55, 59, -7, 7, WHITE); b(x, x + 6, 58, 59, -7, -6, ICEL)
                for z0, z1 in ((8, 9), (-9, -8)):
                    b(40, 46, 10, 24, z0, z1, BLUE); b(42, 44, 12, 22, z0, z1, k=CY); b(40, 46, 23, 24, z0, z1, GOLD)
                    b(41, 45, 34, 46, z0, z1, BLUED); b(42, 44, 35, 45, z0, z1, k=CY)
                b(38, 39, 30, 50, -9, -8, GOLDD)
                for x, h in ((26, 3), (30, 2)):
                    b(x, x + 2, 38 - h, 38, -1, 1, ICE)
            elif v == 2:   # pont royal : le milieu s'est détaché, et reste suspendu
                b(35, 49, 0, 40, -8, 8, WHITE); b(35, 36, 0, 40, -8, 8, WHITES); b(34, 50, 0, 4, -9, 9, ICED); b(34, 50, 36, 40, -9, 9, ICE); b(34, 50, 36, 37, -9, 9, ICED)
                b(24, 49, 40, 45, -7, 7, WHITES); b(24, 49, 45, 48, -7, -5, ICE); b(24, 49, 45, 48, 5, 7, ICE); b(24, 49, 47, 48, -7, -6, GOLD)
                for z0, z1 in ((8, 9), (-9, -8)):
                    b(40, 44, 10, 30, z0, z1, BLUE); b(41, 43, 14, 18, z0, z1, GOLD)
                b(39, 45, 48, 58, -3, 3, WHITE); b(38, 46, 58, 60, -4, 4, ICE); b(40, 44, 60, 62, -2, 2, GOLD); b(41, 43, 62, 65, -1, 1, k=CY)
                b(26, 28, 37, 40, -1, 1, ICE); b(26, 27, 36, 37, -1, 0, ICEL)
            else:          # piliers de l'horloge
                b(34, 46, 0, 5, -8, 8, ICED); b(34, 46, 4, 5, -9, -8, ICEL); b(35, 45, 5, 46, -6, 6, WHITE); b(35, 36, 5, 46, -6, 6, WHITES)
                b(34, 46, 22, 25, -7, 7, ICE); b(26, 45, 46, 51, -5, 5, ICE); b(26, 45, 46, 47, -5, 5, ICED)
                b(37, 43, 51, 62, -3, 3, WHITE); b(37, 43, 51, 52, -4, -3, GOLDD); b(39, 41, 62, 68, -1, 1, BLUE); b(39, 41, 68, 70, -1, 1, GOLD)
                b(37, 43, 10, 20, 6, 7, VIO); b(37, 43, 10, 20, -7, -6, VIO); b(37, 43, 19, 20, -7, -6, GOLD)
                b(39, 41, 12, 17, -8, -7, k=TI)
        if v == 1:      # horloge du temps sur le linteau
            g.fbox(-6, 6, 59, 69, -3, 3, WHITE); g.fbox(-6, 6, 59, 69, -4, -3, GOLD); lit(g, -4, 4, 61, 67, -4, -3, TI); lit(g, -4, 4, 61, 67, 3, 4, TI)
            g.fbox(-1, 1, 62, 66, -5, -4, WHITE); g.fbox(1, 4, 63, 64, -5, -4, WHITE)
            g.fbox(-7, 7, 69, 71, -4, 4, BLUE); g.fbox(-1, 1, 71, 74, -1, 1, GOLD)
            icicles(g, ((-20, 3), (-10, 4), (8, 4), (18, 3)), 43, -6, -5)
        elif v == 2:    # tronçons de tablier arrêtés en pleine chute
            for x0, x1, y, z in ((11, 21, 43, -1), (-4, 8, 47, 1), (-20, -8, 41, 0)):
                g.fbox(x0, x1, y, y + 5, -6 + z, 6 + z, WHITES); g.fbox(x0, x1, y + 5, y + 7, -6 + z, -4 + z, ICE); g.fbox(x0, x1, y + 6, y + 7, -6 + z, -5 + z, GOLD)
                lit(g, x0 + 2, x1 - 2, y - 1, y, -3 + z, 3 + z, TI)
                g.fbox(x0 + 1, x0 + 3, y - 4, y - 1, -6 + z, -5 + z, ICE)
            for x, y, z in ((22, 38, 2), (9, 39, -3), (-6, 50, 3), (-23, 49, -4), (2, 37, 0)):
                g.fbox(x, x + 2, y, y + 2, z, z + 2, ICEL)
            motes(g, ((14, 40, -4), (-12, 38, 3), (0, 44, -2)))
        else:           # cadran de 34 studs, aiguilles arrêtées
            for x0, x1, y0, y1 in ((-9, 9, 36, 39), (-9, 9, 71, 74), (-19, -16, 46, 64), (16, 19, 46, 64)):
                g.fbox(x0, x1, y0, y1, -3, 3, WHITE)
            g.fbox(-9, 9, 36, 37, -4, -3, ICED)
            for s in (-1, 1):
                for y0, y1 in ((39, 46), (64, 71)):
                    g.fbox(*((9, 16) if s > 0 else (-16, -9)), y0, y1, -3, 3, ICE)
            g.fbox(-26, -19, 46, 51, -5, 5, ICE); g.fbox(19, 26, 46, 51, -5, 5, ICE)
            g.fbox(-2, 2, 53, 57, -4, 4, GOLD); lit(g, -1, 1, 57, 69, -2, 2, TI); lit(g, 2, 11, 54, 56, -2, 2, TI)
            for x, y in ((-1, 39), (-1, 69), (-16, 54), (14, 54)):
                g.fbox(x, x + 2, y, y + 2, -4, 4, GOLD)
            g.fbox(-2, 2, 74, 76, -2, 2, BLUE); g.fbox(-1, 1, 76, 79, -1, 1, GOLD)
            motes(g, ((-12, 58, -5), (10, 48, -5), (5, 66, -5)))
    return build


# --- repères de bord de piste (avant -z vers la piste) -----------------------------------------------------------------
def palace(v):
    def build(g):
        g.fbox(-24, 24, 0, 3, -4, 18, ICED); g.fbox(-24, 24, 2, 3, -5, -4, ICEL)
        for i in range(3):
            g.fbox(-9 + i, 9 - i, 0, 2 + i * 2, -10 + i * 2, -2, WHITES)
        g.fbox(-2, 2, 0, 6, -11, -1, BLUE)                                                             # tapis royal
        if v == 1:      # façade à colonnes, trois flèches
            g.fbox(-20, 20, 3, 30, 4, 18, WHITE); g.fbox(-22, 22, 30, 34, -2, 18, ICE); g.fbox(-22, 22, 30, 31, -2, -1, GOLDD)
            for x in (-20, -12, 8, 16):
                g.fbox(x, x + 4, 3, 30, -2, 2, WHITES); g.fbox(x, x + 4, 27, 29, -3, -2, GOLD)
            g.fbox(-5, 5, 3, 20, 3, 4, BLUE); lit(g, -1, 1, 3, 20, 2, 3)
            for x in (-17, 12):
                window(g, x, 14, 3, 3, 8)
            banner(g, -6, 10, 24, 2); banner(g, 6, 10, 24, 2)
            tower(g, 0, 11, 6, 22, 34); tower(g, -15, 11, 4, 12, 34); tower(g, 15, 11, 4, 12, 34)
            icicles(g, ((-20, 3), (-6, 2), (5, 3), (18, 2)), 30, -2, -1)
        elif v == 2:    # donjon et tours d'angle
            g.fbox(-13, 13, 3, 46, 2, 18, WHITE); g.fbox(12, 13, 3, 46, 2, 18, WHITES)
            g.fbox(-14, 14, 24, 27, 1, 18, ICE); g.fbox(-15, 15, 46, 50, 0, 18, ICE); g.fbox(-15, 15, 46, 47, 0, 1, GOLDD)
            for x in (-14, -5, 4):
                g.fbox(x + 1, x + 9, 50, 54, 0, 3, WHITE)
            g.fbox(-5, 5, 3, 18, 1, 2, BLUED); g.fbox(-6, 6, 18, 19, 1, 2, GOLD)
            window(g, -3, 32, 1, 6, 10)
            banner(g, -9, 28, 44, 1); banner(g, 9, 28, 44, 1)
            tower(g, -19, 8, 5, 34, 3); tower(g, 19, 8, 5, 40, 3)
            g.fbox(-1, 1, 54, 60, 8, 10, GOLD); g.fbox(1, 8, 55, 59, 8, 9, BLUE)
        else:           # palais dont la flèche s'est arrêtée en s'envolant, tranche par tranche
            g.fbox(-20, 20, 3, 24, 2, 18, WHITE); g.fbox(-21, 21, 24, 27, 1, 18, ICE); g.fbox(-21, 21, 24, 25, 1, 2, GOLDD)
            g.fbox(-5, 5, 3, 17, 1, 2, BLUE); g.fbox(-6, 6, 17, 18, 1, 2, GOLD)
            for x in (-16, 12):
                window(g, x, 8, 1, 4, 10)
            for y, x, r in ((27, 0, 8), (39, 2, 7), (51, -2, 6), (62, 1, 4)):
                g.fbox(x - r, x + r, y, y + 8, 10 - r, 10 + r, WHITE); g.fbox(x - r, x + r, y + 6, y + 8, 10 - r, 10 + r, ICE)
                g.fbox(x - r, x + r, y + 7, y + 8, 10 - r - 1, 10 - r, GOLD)
                lit(g, x - r + 2, x + r - 2, y + 8, y + 9, 12 - r, 8 + r, TI)
            roof(g, 0, 10, 73, 4)
            icicles(g, ((-18, 3), (-3, 2), (14, 3)), 24, 0, 1)
    return build


def heart(v):
    """Là où la magie du temps a frappé."""
    def build(g):
        g.fbox(-15, 15, 0, 2, -13, 13, WHITES); g.fbox(-16, 16, 0, 1, -14, 14, ICED)
        if v == 1:      # fontaine arrêtée : jets et gouttes en l'air
            ring(g, 12, 2, 5, 2, WHITE); g.fbox(-12, 12, 4, 5, -12, -11, GOLD); g.fbox(-10, 10, 2, 3, -10, 10, ICED)
            g.fbox(-3, 3, 3, 14, -3, 3, WHITE); g.fbox(-6, 6, 14, 16, -6, 6, ICE); g.fbox(-6, 6, 15, 16, -6, -5, GOLD); g.fbox(-2, 2, 16, 24, -2, 2, ICEL)
            for x, z in ((-8, -1), (6, -1), (-1, -8), (-1, 6)):
                g.fbox(x, x + 2, 17, 20, z, z + 2, ICEL); g.fbox(x, x + 2, 11, 15, z, z + 2, ICE); g.fbox(x, x + 2, 6, 8, z, z + 2, ICEL)
            lit(g, -1, 1, 26, 28, -1, 1, TI); lit(g, 3, 5, 23, 25, 2, 4, TI); lit(g, -6, -4, 24, 26, -4, -2, TI)
            motes(g, ((5, 9, -6), (-7, 12, 4), (8, 21, 5)))
        elif v == 2:    # sablier géant, sable suspendu
            for y in (2, 34):
                g.fbox(-10, 10, y, y + 4, -10, 10, BLUE); g.fbox(-8, 8, y + 1, y + 3, -11, 11, GOLD)
            for x in (-9, 7):
                for z in (-9, 7):
                    g.fbox(x, x + 2, 6, 34, z, z + 2, WHITE)
            for y0, y1, r in ((6, 12, 6), (12, 16, 4), (16, 22, 2), (22, 26, 4), (26, 34, 6)):
                g.fbox(-r, r, y0, y1, -r, r, ICEL if r > 2 else ICE)
            lit(g, -7, 7, 27, 31, -7, 7, TI); lit(g, -5, 5, 23, 25, -5, 5, TI); lit(g, -7, 7, 7, 9, -7, 7, TI)
            g.fbox(-1, 1, 38, 42, -1, 1, GOLD)
        else:           # statue du roi, anneaux du temps autour de lui
            g.fbox(-8, 8, 2, 8, -7, 7, ICED); g.fbox(-8, 8, 7, 8, -8, -7, GOLDD); g.fbox(-7, 7, 8, 9, -6, 6, WHITE)
            g.fbox(-5, 5, 9, 22, -3, 3, BLUE); g.fbox(-6, 6, 9, 24, 1, 4, VIO); g.fbox(-4, 4, 12, 22, -4, -3, WHITE); g.fbox(-4, 4, 15, 16, -5, -4, GOLD)
            g.fbox(-3, 3, 24, 30, -3, 3, ICEL); g.fbox(-7, 7, 20, 24, -3, 3, WHITE)
            for x in (-4, -1, 2):
                g.fbox(x, x + 2, 30, 34 if x == -1 else 33, -3, 3, GOLD)
            g.fbox(6, 8, 9, 33, -5, -3, GOLDD); lit(g, 5, 9, 33, 37, -6, -2, TI)
            ring(g, 13, 14, 16, 2, VIOL); ring(g, 11, 26, 27, 1, None, k=TI)
            motes(g, ((-9, 20, -9), (9, 31, -8), (12, 22, 6)))
    return build


# --- obstacles (échelle 0,5 : 2 briques par stud) ; clairs et bien découpés sur le sol bleu profond ---------------------
def lanes(span):
    w = span * 10 - 1                   # demi-largeur en briques : largeur span × 10 - 1 studs
    step = 2 * w // span
    return w, [-w + i * step + step // 2 for i in range(span)]


def o_column(v):    # colonne : 9 studs (18 briques), 6 de profondeur (12), une voie
    def build(g):
        g.fbox(-8, 8, 0, 3, -6, 6, ICE); g.fbox(-8, 8, 2, 3, 5, 6, ICEL)
        g.fbox(-6, 6, 3, 14, -4, 4, WHITE); g.fbox(5, 6, 3, 14, -4, 4, WHITES)
        g.fbox(-8, 8, 14, 18, -6, 6, ICE); g.fbox(-8, 8, 14, 15, -6, 6, GOLD); g.fbox(-8, 8, 17, 18, 5, 6, ICEL)
        for x in (-5, -1, 3):
            g.fbox(x, x + 2, 3, 14, 4, 5, WHITED)
        if v == 2:
            g.fbox(-4, 4, 5, 12, 5, 6, BLUE); lit(g, -1, 1, 7, 10, 5, 6)
        elif v == 3:   # tranchée net, le haut flotte
            g.fcut(-8, 8, 9, 11, -6, 6); lit(g, -4, 4, 9, 11, -2, 2, TI)
    return build


def o_knight(v):    # garde figé : 15 studs (30 briques), 4 de profondeur (8)
    def build(g):
        a, b = ((BLUE, BLUED), (BLUEL, BLUE), (VIO, BLUED))[v - 1]
        g.fbox(-7, 7, 0, 3, -4, 4, WHITE); g.fbox(-7, 7, 2, 3, 3, 4, ICEL)
        g.fbox(-5, -1, 3, 10, -2, 2, b); g.fbox(1, 5, 3, 10, -2, 2, b)
        g.fbox(-6, 6, 10, 20, -3, 3, a); g.fbox(-3, 3, 12, 18, 3, 4, WHITE); g.fbox(-1, 1, 13, 17, 3, 4, GOLD); g.fbox(-6, 6, 10, 11, -3, 4, GOLDD)
        g.fbox(-8, 8, 17, 21, -3, 3, ICE); g.fbox(-8, -6, 10, 17, -2, 2, b)
        g.fbox(-4, 4, 21, 27, -3, 3, ICEL); g.fbox(-3, 3, 23, 25, 3, 4, BLUED)
        if v == 3:
            lit(g, -3, -1, 23, 25, 3, 4, TI); lit(g, 1, 3, 23, 25, 3, 4, TI)
        g.fbox(-1, 1, 27, 30, -3, 3, a); g.fbox(-1, 1, 28, 30, -4, -3, GOLD)
        if v == 1:
            g.fbox(6, 8, 0, 30, 1, 3, WHITE); g.fbox(6, 8, 26, 30, 1, 3, GOLD)                   # lance
        elif v == 2:
            g.fbox(1, 8, 6, 17, 3, 4, WHITE); g.fbox(1, 8, 6, 7, 3, 4, GOLD); lit(g, 3, 6, 9, 14, 3, 4)   # bouclier
        else:
            g.fbox(6, 8, 10, 28, 1, 3, ICE); g.fbox(5, 8, 10, 12, 0, 4, GOLD)
    return build


def o_turret(v):    # tourelle : 12 studs (24 briques), 5 de profondeur (10)
    def build(g):
        g.fbox(-8, 8, 0, 3, -5, 5, ICED); g.fbox(-8, 8, 2, 3, 4, 5, ICE)
        g.fbox(-6, 6, 3, 14, -4, 4, WHITE); g.fbox(5, 6, 3, 14, -4, 4, WHITES)
        g.fbox(-7, 7, 12, 15, -5, 5, ICE); g.fbox(-7, 7, 12, 13, -5, 5, ICED)
        if v == 2:
            g.fbox(-3, 3, 3, 10, 4, 5, BLUED); g.fbox(-2, 2, 3, 9, 4, 5, BLUE)
        else:
            g.fbox(-3, 3, 4, 11, 4, 5, BLUED); lit(g, -2, 2, 5, 10, 4, 5, CY if v == 1 else TI)
        for i, r in enumerate((6, 4, 2)):
            g.fbox(-r, r, 15 + i * 3, 18 + i * 3, -min(r, 4), min(r, 4), ((BLUE, BLUED, BLUE), (BLUEL, BLUE, BLUED), (VIO, BLUED, VIO))[v - 1][i])
            g.fbox(-r, r, 15 + i * 3, 16 + i * 3, min(r, 4) - 1, min(r, 4), BLUEL)
    return build


def o_canal(v, span):    # rigole d'eau vive : 1 stud au plus (2 briques), 5 de profondeur (10)
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 2, -5, -3, WHITE); g.fbox(-w, w, 0, 2, 3, 5, WHITE); g.fbox(-w, w, 1, 2, 4, 5, GOLD if v == 2 else ICEL)
        g.fbox(-w, w, 0, 1, -3, 3, ICED)
        for cx in xs:
            g.fbox(cx - 6, cx - 2 + v, 1, 2, -1, 0, ICEL); lit(g, cx + 1, cx + 6, 1, 2, 1, 2)
            g.fbox(cx - 3, cx, 0, 1, -2, 2, ICE)
    return build


def o_rail(v, span):     # balustrade : 2,5 studs (5 briques), 4 de profondeur (8)
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 1, -4, 4, ICE); g.fbox(-w, w, 4, 5, -4, 4, WHITE); g.fbox(-w, w, 4, 5, 3, 4, (ICEL, GOLD, ICEL)[v - 1])
        for cx in xs:
            for dx in (-7, -3, 1, 5):
                g.fbox(cx + dx, cx + dx + 2, 1, 4, -2, 3, WHITED if dx in (-3, 1) else (ICED, BLUE, VIO)[v - 1])
            if v == 3:
                lit(g, cx - 1, cx + 1, 2, 3, 2, 3, TI)
    return build


def o_tile(v, span):     # dalles du temps, toujours visibles : 8 studs de profondeur (16)
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 1, -8, 8, WHITED)
        for cx in xs:
            g.fbox(cx - 7, cx + 7, 1, 2, -7, -6, VIO); g.fbox(cx - 7, cx + 7, 1, 2, 6, 7, VIO)
            g.fbox(cx - 7, cx - 6, 1, 2, -6, 6, VIOL); g.fbox(cx + 6, cx + 7, 1, 2, -6, 6, VIOL)
            for dx, z in (((-4, -3), (0, 0), (3, 3)), ((3, -3), (0, 0), (-4, 3)), ((-1, -3), (-1, 0), (-1, 3)))[v - 1]:
                g.fbox(cx + dx, cx + dx + 2, 1, 2, z, z + 2, VIOL)
            lit(g, cx - 1, cx + 1, 1, 2, -1, 1, TI)
    return build


def o_gate(v, span):     # herse arrêtée à mi-course : dessous à 4 studs (8 briques ; collision à 3,6)
    def build(g):
        w, xs = lanes(span)
        for x0 in (-w - 1, w - 2):
            g.fbox(x0, x0 + 3, 0, 15, -4, 4, WHITE); g.fbox(x0, x0 + 3, 0, 2, -5, 5, ICED); g.fbox(x0, x0 + 3, 12, 13, -4, 5, GOLD)
        g.fbox(-w - 1, w + 1, 14, 17, -5, 5, ICE); g.fbox(-w - 1, w + 1, 14, 15, -5, 5, ICED); g.fbox(-w + 2, w - 2, 11, 12, -2, 2, BLUED)
        for cx in xs:
            for dx in (-7, -3, 1, 5):
                g.fbox(cx + dx, cx + dx + 2, 9, 14, -1, 1, BLUE); g.fbox(cx + dx, cx + dx + 2, 8, 9, -1, 1, GOLD if v == 3 else ICEL)
            if v == 2:
                lit(g, cx - 1, cx + 1, 15, 16, 5, 6, TI)
            elif v == 3:
                g.fbox(cx - 6, cx + 6, 15, 16, 5, 6, BLUE)
            else:
                g.fbox(cx - 1, cx + 1, 15, 17, 5, 6, GOLD)
    return build


def o_moat(v, span):     # tronçon de douve : 10 studs de long (20 briques) ; trois par obstacle
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 1, -10, 10, DEEP)
        for x0 in (-w - 1, w - 1):
            g.fbox(x0, x0 + 2, 0, 2, -10, 10, WHITE)
        for i, cx in enumerate(xs):
            z = (v * 5 + i * 7) % 12 - 9
            g.fbox(cx - 6, cx - 2, 0, 2, z, z + 4, ICE); g.fbox(cx - 6, cx - 2, 1, 2, z, z + 1, ICEL)
            g.fbox(cx + 2, cx + 3, 1, 2, -z - 5, -z + 1, BLUEL); g.fbox(cx + 4, cx + 6, 1, 2, z + 1, z + 3, ICED)
    return build


def o_lustre(v):    # lustre qui tombe : 7 studs (14 briques)
    def build(g):
        g.fbox(-1, 1, 8, 14, -1, 1, GOLDD); g.fbox(-3, 3, 10, 12, -3, 3, GOLD)
        ring(g, 7, 6, 8, 2, GOLD); g.fbox(-7, 7, 6, 8, -1, 1, GOLDD); g.fbox(-1, 1, 6, 8, -7, 7, GOLDD)
        for x in (-7, 5):
            for z in (-7, 5):
                lit(g, x, x + 2, 8, 11, z, z + 2); g.fbox(x, x + 2, 3, 6, z, z + 2, ICEL)
        g.fbox(-2, 2, (2, 1, 0)[v - 1], 6, -2, 2, ICED)
        if v == 3:
            lit(g, -1, 1, 0, 2, -1, 1, TI)
        elif v == 2:
            lit(g, -1, 1, 0, 2, -1, 1)
        else:
            g.fbox(-1, 1, 0, 2, -1, 1, ICEL)
    return build


def o_orb(v):       # sphère-horloge roulante : 7 studs (14 briques)
    def build(g):
        for r, y0, y1 in ((4, 0, 2), (6, 2, 4), (7, 4, 10), (6, 10, 12), (4, 12, 14)):
            c = ICE if y0 in (2, 10) else WHITE
            g.fbox(-r, r, y0, y1, -r + 1, r - 1, c); g.fbox(-r + 1, r - 1, y0, y1, -r, r, c)
        for z0, z1 in ((6, 8), (-8, -6)):
            g.fbox(-5, 5, 2, 12, z0, z1, GOLD); g.fbox(-4, 4, 3, 11, z0, z1, WHITE)
            lit(g, -1, 1, 6, 11 - v, z0, z1, TI); lit(g, 0, 3, 6, 8, z0, z1, TI)
        g.fbox(-8, -6, 5, 9, -2, 2, BLUE); g.fbox(6, 8, 5, 9, -2, 2, BLUE)
    return build


def o_rift(v):      # faille du temps, partie toujours visible
    def build(g):
        g.fbox(-7, 7, 0, 1, -4, 4, WHITED); g.fbox(-6, 6, 0, 2, -3, 3, VIO); g.fbox(-4, 4, 0, 2, -2, 2, DEEP); lit(g, -2, 2, 0, 2, -1, 1, TI)
        for x, h in (((-8, 4), (6, 3)), ((-8, 6), (6, 5)), ((-8, 3), (6, 6)))[v - 1]:
            g.fbox(x, x + 2, 0, h, -4, -2, ICE); g.fbox(x, x + 2, 0, h - 1, 2, 4, ICEL); lit(g, x, x + 1, h - 1, h, 3, 4, TI)
    return build


DECOR_GLOW = {CY: hx('5adcff'), TI: hx('8a4cf8')}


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
    PROPS['IkFar%d' % _v] = far(_v)
for _v in (1, 2, 3):
    for _base, _fn in dict(IkHouse=house, IkTurret=turret, IkLamp=lamp, IkLife=life, IkArch=arch, IkPalace=palace, IkHeart=heart,
                           IceColumn=o_column, FrozenKnight=o_knight, IceTurret=o_turret, FallingLustre=o_lustre, RollingOrb=o_orb, TimeRift=o_rift).items():
        PROPS['%s%d' % (_base, _v)] = _fn(_v)
    for _base, _fn in dict(RoyalCanal=o_canal, Balustrade=o_rail, TimeTiles=o_tile, Portcullis=o_gate, IceMoat=o_moat).items():
        for _s in range(1, 6):
            PROPS['%s%d_%d' % (_base, _v, _s)] = _fn(_v, _s)
PROPS = {name: (fn, size(fn), DECOR_GLOW) for name, fn in PROPS.items()}


# Auto-contrôle appelé par voxel_to_luau.py sur chaque prop (kind : briques pleines, x et z centrés en N // 2).
# Gabarits des ObstacleTypes (en briques, échelle 0,5) : (demi-largeur, hauteur, demi-profondeur).
LIMITS = dict(IceColumn=(9, 18, 6), FrozenKnight=(9, 30, 4), IceTurret=(9, 24, 5), FallingLustre=(9, 14, 8), RollingOrb=(9, 14, 8), TimeRift=(9, 8, 5),
              RoyalCanal=(None, 2, 5), Balustrade=(None, 5, 4), TimeTiles=(None, 2, 8), IceMoat=(None, 2, 10))


def selfcheck(name, kind):
    import numpy as np
    xs, ys, zs = np.nonzero(kind)
    xs, zs = xs - kind.shape[0] // 2, zs - kind.shape[2] // 2
    base = name.split('_')[0].rstrip('0123456789')
    if base == 'IkArch':     # couloir de ±31 studs libre, rien sous 34 studs au-dessus (Jetpack à 28)
        assert not np.any((np.abs(xs + .5) < 31) & (ys < 34)), name
    elif base in LIMITS:
        mx, my, mz = LIMITS[base]
        assert ys.max() < my and np.abs(zs + .5).max() < mz and (mx is None or np.abs(xs + .5).max() < mx), (name, xs.min(), xs.max(), ys.max(), zs.min(), zs.max())
    elif base == 'Portcullis':   # rien sous 4 studs (8 briques) au-dessus des voies
        w = int(name.split('_')[1]) * 10 - 1
        assert not np.any((np.abs(xs + .5) < w - 3) & (ys < 8)), name


if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    name = next((a for a in argv if a in PROPS), 'IkArch1')
    fn, sz, glow = PROPS[name]
    g = Grid(*sz, R=3)
    fn(g)
    g.export(name, HERE, glow=glow)
