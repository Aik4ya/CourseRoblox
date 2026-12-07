# GREEDRUSH - hautes terres rocheuses (zone 5) en voxel : décor, repères et obstacles, 3 versions de chaque modèle.
# Même pipeline que ash_props.py (bld.Grid du skill LihFolk stud-voxel), converti par voxel_to_luau.py dans un seul
# module partagé (src/shared/Run/Biomes/HighlandsProps.luau), construit par le client.
# Coordonnées en briques : x/z centrés, y depuis le sol, avant = -z.
#   * décor et repères à 1 stud par brique ; un repère de bord de piste a son avant (-z) tourné vers la piste ;
#   * obstacles à 0,5 stud par brique (dimensions exactes des ObstacleTypes de Highlands.luau) ; le coureur arrive par +z.
# Palette : pierre grise et brune, strates ocre, mousse et herbe d'altitude, drapeaux de prière colorés, et deux
# lueurs propres à la zone : le cristal du vent (cyan pâle) et le cristal de roche (violet).
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get('LIHFOLK_VOXEL_SCRIPTS', os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts')))
from bld import Grid, hx

OUT = os.path.join(HERE, '..', '..', 'src', 'shared', 'Run', 'Biomes')
BUNDLE = 'HighlandsProps'

WIND, CRYS, SUN = '000000', '000001', '000002'                    # lueurs (DECOR_GLOW)
GR, GRD, GRL, GRW = hx('7c7570'), hx('6a6460'), hx('908880'), hx('a8a09a')   # roche grise
BR, BRD, BRL = hx('987c62'), hx('866c56'), hx('aa8c6e')          # pierre brune
BEI, BEID, LIGHT = hx('c6b498'), hx('b6a48a'), hx('ccc7c0')
OCH, OCHD = hx('c47c48'), hx('a8643a')                            # strates ocre
WOOD, WOODL = hx('604e40'), hx('7a6450')
MOSS, MOSSD, GRASS = hx('808852'), hx('6e7848'), hx('8aa05a')
SNOW = hx('eef2f6')
RED, YEL, BLU, GRN, WHT = hx('d8503c'), hx('f2c64c'), hx('4a8ad8'), hx('5cb860'), hx('f2eee4')
ROPE = hx('b89a6a')
VOID, VOIDW = hx('1a1616'), hx('463a32')
ACCENT = hx('ff00ff')                                              # couleur choisie en jeu (fleurs)
FLAGS = (RED, YEL, BLU, GRN, WHT)


def flag_line(g, x0, x1, y, sag, z, k0=0):
    """Corde de drapeaux de prière tendue en x, qui pend au milieu ; un drapeau toutes les 3 briques."""
    n = x1 - x0
    for i in range(n):
        t = (2 * i / max(1, n - 1)) - 1
        yy = y - round(sag * (1 - t * t))
        g.fbox(x0 + i, x0 + i + 1, yy, yy + 1, z, z + 1, ROPE)
        if i % 3 == 1:
            g.fbox(x0 + i, x0 + i + 2, yy - 3, yy, z, z + 1, FLAGS[(i // 3 + k0) % 5])


def moss_cap(g, x0, x1, y, z0, z1):
    g.fbox(x0, x1, y, y + 1, z0, z1, MOSS)
    if x1 - x0 > 4 and z1 - z0 > 4:
        g.fbox(x0 + 1, x1 - 2, y + 1, y + 2, z0 + 1, z1 - 2, GRASS)


# --- décor (1 stud par brique) ---------------------------------------------------------------------------------------
def hl_rock(v):
    def build(g):
        if v == 1:   # bloc gris à deux étages, strate ocre, caillou brun
            g.fbox(-6, 6, 0, 5, -5, 5, GR); g.fbox(-6, 6, 3, 4, -5, 5, OCH)
            g.fbox(-4, 5, 5, 8, -4, 4, GRL); g.fbox(-2, 3, 8, 9, -2, 2, LIGHT)
            g.fbox(6, 8, 0, 2, -2, 1, BR)
        elif v == 2:  # dalles brunes inclinées en escalier
            for i in range(4):
                g.fbox(-6 + i * 2, 6, i * 2, i * 2 + 3, -4 + i, 4 - i // 2, BR if i % 2 == 0 else BRL)
            g.fbox(-7, -4, 0, 2, 2, 5, GRD)
        else:         # bloc arrondi moussu, edelweiss
            g.fbox(-5, 5, 0, 6, -4, 4, GRD); g.fbox(-6, 6, 1, 5, -3, 3, GRD); g.fbox(-4, 4, 6, 8, -3, 3, GR)
            moss_cap(g, -4, 4, 8, -3, 3)
            g.fbox(-6, -5, 0, 2, -5, -4, WHT); g.fbox(5, 6, 0, 2, 3, 4, WHT)
    return build


def hoodoo(v):
    def build(g):
        y = 0
        if v == 1:   # cheminée de fée : fût strié qui s'amincit, chapeau gris large
            for i, (w, h, c) in enumerate(((5, 5, BR), (4, 6, BEI), (4, 5, BR), (3, 4, OCH))):
                g.fbox(-w, w, y, y + h, -w, w, c); y += h
            g.fbox(-6, 6, y, y + 3, -5, 5, GRD); moss_cap(g, -5, 5, y + 3, -4, 4)
        elif v == 2:  # pile de blocs décalés en équilibre
            for i, (dx, w, h, c) in enumerate(((0, 5, 4, BRD), (1, 4, 5, BR), (-1, 4, 4, BEI), (1, 3, 5, BRL), (0, 4, 3, GR))):
                g.fbox(dx - w, dx + w, y, y + h, -w + 1, w - 1, c); y += h
            g.fbox(-1, 2, y, y + 2, -1, 1, GRL)
        else:         # aiguille double reliée par un pont de pierre
            g.fbox(-6, -1, 0, 20, -3, 3, BR); g.fbox(1, 6, 0, 14, -3, 3, BRL)
            g.fbox(-6, -1, 8, 10, -3, 3, OCH); g.fbox(1, 6, 6, 8, -3, 3, OCH)
            g.fbox(-1, 1, 11, 13, -2, 2, BEI)
            g.fbox(-7, 0, 20, 22, -4, 4, GRD); g.fbox(0, 7, 14, 16, -4, 4, GRD)
            moss_cap(g, -6, -1, 22, -3, 3)
    return build


def mesa(v):
    def build(g):
        if v == 1:   # plateau à flancs striés, herbe sur le dessus
            g.fbox(-10, 10, 0, 14, -9, 9, BR)
            g.fbox(-10, 10, 5, 6, -9, 9, OCH); g.fbox(-10, 10, 10, 11, -9, 9, BEI)
            g.fbox(-11, 11, 14, 16, -10, 10, GR); moss_cap(g, -9, 9, 16, -8, 8)
        elif v == 2:  # deux étages, petit arbre mort au sommet
            g.fbox(-11, 11, 0, 8, -9, 9, BRD); g.fbox(-11, 11, 4, 5, -9, 9, OCHD)
            g.fbox(-7, 8, 8, 16, -6, 7, BR); g.fbox(-7, 8, 12, 13, -6, 7, BEI)
            g.fbox(-8, 9, 16, 17, -7, 8, GR)
            g.fbox(0, 1, 17, 22, 0, 1, WOOD); g.fbox(1, 4, 20, 21, 0, 1, WOOD); g.fbox(-3, 0, 19, 20, 0, 1, WOODL)
        else:         # plateau fendu, éboulis au pied, cristal violet dans la faille
            g.fbox(-11, -1, 0, 15, -9, 9, BR); g.fbox(1, 11, 0, 12, -9, 9, BRL)
            g.fbox(-11, -1, 7, 8, -9, 9, OCH); g.fbox(1, 11, 5, 6, -9, 9, OCH)
            g.fbox(-1, 1, 0, 5, -2, 2, CRYS, k=3); g.fbox(-1, 1, 5, 7, -1, 1, CRYS, k=3)
            g.fbox(-12, -1, 15, 16, -10, 10, GR); g.fbox(1, 12, 12, 13, -10, 10, GRL)
            for x, z in ((-11, -11), (4, -11), (10, 9)):
                g.fbox(x, x + 2, 0, 2, z, z + 2, GRD)
    return build


def side_arch(v):
    def build(g):
        if v == 1:   # arche naturelle épaisse, strate ocre
            for z0 in (-14, 8):
                g.fbox(-3, 3, 0, 16, z0, z0 + 6, BR)
            g.fbox(-4, 4, 16, 20, -15, 15, BRL); g.fbox(-4, 4, 16, 17, -15, 15, OCH)
            moss_cap(g, -3, 3, 20, -12, 12)
        elif v == 2:  # arche fine, pilier penché, bloc tombé dessous
            for i in range(4):
                g.fbox(-3, 3, i * 4, i * 4 + 4, -14 + i, -9 + i, BRD)
            g.fbox(-3, 3, 0, 18, 9, 14, BR)
            g.fbox(-3, 3, 16, 19, -10, 14, BEI); g.fbox(-3, 3, 19, 21, -6, 11, GR)
            g.fbox(-2, 3, 0, 3, -2, 3, GRD)
        else:         # double arche en escalier
            for z0 in (-15, -2, 10):
                g.fbox(-3, 3, 0, 13, z0, z0 + 5, BR if z0 != -2 else BRL)
            g.fbox(-4, 4, 13, 17, -15, 15, GR); g.fbox(-4, 4, 13, 14, -15, 15, OCH)
            g.fbox(-3, 3, 17, 19, -6, 6, GRL)
    return build


def snag(v):
    def build(g):
        g.fbox(-2, 2, 0, 1, -2, 2, GRD)
        if v == 1:   # tronc mort droit, deux branches coudées
            g.fbox(-1, 1, 0, 10, -1, 1, WOOD)
            g.fbox(1, 4, 6, 7, -1, 0, WOOD); g.fbox(3, 4, 7, 10, -1, 0, WOODL)
            g.fbox(-4, -1, 8, 9, 0, 1, WOOD); g.fbox(-4, -3, 9, 11, 0, 1, WOODL)
        elif v == 2:  # pin tordu par le vent, aiguilles d'un seul côté
            for i in range(5):
                g.fbox(-1 + i // 2, 1 + i // 2, i * 2, i * 2 + 2, -1, 1, WOOD)
            g.fbox(1, 7, 7, 9, -2, 2, MOSSD); g.fbox(2, 6, 9, 11, -2, 2, MOSS); g.fbox(2, 5, 11, 12, -1, 1, GRASS)
        else:         # souche fendue à drapeau de prière noué
            g.fbox(-2, 2, 0, 4, -2, 2, WOOD); g.fbox(-2, 0, 4, 6, -2, 2, WOODL)
            g.fbox(0, 1, 4, 9, 0, 1, WOOD); g.fbox(1, 3, 6, 8, 0, 1, RED)
    return build


def shrub(v):
    def build(g):
        if v == 1:
            g.fbox(-3, 3, 0, 2, -2, 2, MOSSD); g.fbox(-2, 2, 2, 3, -1, 1, MOSS)
        elif v == 2:
            g.fbox(-3, 2, 0, 2, -2, 3, MOSS); g.fbox(-1, 3, 0, 3, -3, 1, GRASS)
        else:         # touffe et edelweiss (couleur choisie en jeu)
            g.fbox(-2, 2, 0, 1, -2, 2, MOSSD)
            for x, z in ((-2, -2), (1, 1), (-1, 2)):
                g.fbox(x, x + 1, 1, 2, z, z + 1, GRASS); g.fbox(x, x + 1, 2, 3, z, z + 1, ACCENT)
    return build


def scree(v):
    def build(g):
        pts = ((-5, -3, 3, GR), (1, -5, 2, GRD), (3, 1, 3, GRL), (-3, 3, 2, BR), (-1, -1, 1, GRW), (4, 4, 1, GRD))
        for i, (x, z, s, c) in enumerate(pts):
            if (i + v) % 4 == 0:
                continue
            g.fbox(x, x + s + 1, 0, s, z, z + s, c)
        if v == 3:
            g.fbox(-1, 0, 0, 2, 4, 5, CRYS, k=3)
    return build


def cairn(v):
    def build(g):
        g.fbox(-3, 3, 0, 1, -3, 3, GRD)
        y = 1
        for i, (w, h, c) in enumerate(((3, 2, GR), (2, 2, BR), (2, 1, GRL), (1, 2, BEI))):
            dx = (0, 1, -1, 0)[(i + v) % 4]
            g.fbox(dx - w, dx + w, y, y + h, -w, w, c); y += h
        if v == 2:   # petit mât à drapeaux
            g.fbox(2, 3, 1, 10, 2, 3, WOOD)
            g.fbox(3, 5, 8, 10, 2, 3, YEL); g.fbox(3, 5, 6, 8, 2, 3, BLU)
        elif v == 3:  # cristal du vent posé au sommet
            g.fbox(-1, 1, y, y + 3, -1, 1, WIND, k=2)
    return build


# --- repère au-dessus de la piste : pont naturel ---------------------------------------------------------------------
# Pieds hors du couloir du gardien (|x| >= 34) ; rien sous 34 studs au-dessus du couloir (Jetpack à 28, IMP-037).
def stone_bridge(v):
    def build(g):
        def leg(s, x_in, x_out, top, c):
            x0, x1 = (x_in, x_out) if s > 0 else (-x_out, -x_in)
            g.fbox(x0, x1, 0, top, -7, 7, c)
            g.fbox(x0 - 1, x1 + 1, 0, 4, -8, 8, GRD)                                    # pied élargi
            g.fbox(x0, x1, top // 3, top // 3 + 2, -7, 7, OCH)

        if v == 1:   # arche massive en gradins, mousse qui pend, herbe au sommet
            steps = ((34, 46, 0, 44), (24, 34, 36, 48), (12, 24, 40, 52), (0, 12, 42, 54))
            for s in (-1, 1):
                leg(s, 34, 46, 44, BR)
                for i, (a, b, y0, y1) in enumerate(steps[1:]):
                    x0, x1 = (a, b) if s > 0 else (-b, -a)
                    g.fbox(x0, x1, y0, y1, -6, 6, BR if i % 2 else BRL)
                    g.fbox(x0, x1, y0 + 2, y0 + 3, -6, 6, OCH)
                for x in (14, 22, 28):                                                 # mousse qui pend (bas >= 36)
                    xx = x if s > 0 else -x - 2
                    g.fbox(xx, xx + 2, 37 if x > 20 else 39, 41, -7, -6, MOSS)
            g.fbox(-47, 47, 54, 56, -6, 6, GR); moss_cap(g, -44, 44, 56, -5, 5)
            g.fbox(-3, 3, 58, 64, -1, 1, WOOD); g.fbox(-1, 1, 64, 66, -1, 1, WOOD)    # cairn de sommet
            g.fbox(-6, 6, 58, 60, -3, 3, GRL); g.fbox(-4, 4, 60, 62, -2, 2, GR)
            g.fbox(-1, 1, 62, 66, -1, 1, WIND, k=2)
        elif v == 2:  # deux aiguilles reliées par une passerelle de cordes et des drapeaux de prière
            for s in (-1, 1):
                x0, x1 = (34, 46) if s > 0 else (-46, -34)
                g.fbox(x0, x1, 0, 58, -6, 6, BR)
                g.fbox(x0 - 2, x1 + 2, 0, 6, -8, 8, GRD)
                g.fbox(x0, x1, 18, 20, -6, 6, OCH); g.fbox(x0, x1, 38, 40, -6, 6, BEI)
                g.fbox(x0 - 1, x1 + 1, 58, 61, -7, 7, GR); moss_cap(g, x0, x1, 61, -6, 6)
                g.fbox(x0 + 4, x1 - 4, 62, 66, -1, 1, WOOD)                            # mât
            for x in range(-34, 34):                                                   # passerelle qui pend (bas 44)
                t = x / 34
                y = 48 - round(4 * (1 - t * t))
                g.fbox(x, x + 1, y, y + 1, -3, 3, WOOD if x % 3 else WOODL)
                g.fbox(x, x + 1, y + 1, y + 3, -4, -3, ROPE); g.fbox(x, x + 1, y + 1, y + 3, 3, 4, ROPE)
            flag_line(g, -36, 36, 65, 8, -1)
            flag_line(g, -36, 36, 60, 5, 4, 2)
        else:         # arche brisée, un géode de cristal coincé à la clé de voûte
            steps = ((34, 46, 0, 42), (24, 34, 36, 46), (10, 24, 40, 50))
            for s in (-1, 1):
                leg(s, 34, 46, 42, GR)
                for i, (a, b, y0, y1) in enumerate(steps[1:]):
                    x0, x1 = (a, b) if s > 0 else (-b, -a)
                    g.fbox(x0, x1, y0 + (2 if s > 0 else 0), y1 + (2 if s > 0 else 0), -6, 6, GRL if i % 2 else GR)
            g.fbox(-10, 10, 42, 54, -6, 6, GRD)                                        # géode
            g.fcut(-7, 7, 44, 52, -7, -3)
            for x, h in ((-6, 5), (-3, 7), (0, 8), (3, 6), (5, 4)):
                g.fbox(x, x + 2, 44, 44 + h, -5, -3, CRYS, k=3)
            g.fbox(-11, 11, 54, 56, -7, 7, GRL); moss_cap(g, -9, 9, 56, -5, 5)
            g.fbox(-1, 1, 57, 62, -1, 1, CRYS, k=3)
    return build


# --- repères de bord de piste (avant -z vers la piste) -----------------------------------------------------------------
def wind_shrine(v):
    def build(g):
        g.fbox(-16, 16, 0, 2, -16, 16, GRD); g.fbox(-14, 14, 2, 3, -14, 14, GR)
        if v == 1:   # grand cairn, cristal du vent qui flotte dans un anneau de pierre, drapeaux jusqu'aux mâts
            y = 3
            for i, (w, h, dx) in enumerate(((9, 6, 0), (7, 6, 1), (6, 5, -1), (5, 5, 1), (4, 4, 0), (3, 4, -1))):
                g.fbox(dx - w, dx + w, y, y + h, -w, w, (BR, GR, BRL, GRL, BEI, GR)[i]); y += h
            g.fbox(-6, 6, y + 1, y + 2, -1, 1, GRL); g.fbox(-6, -5, y + 2, y + 12, -1, 1, GRL)
            g.fbox(5, 6, y + 2, y + 12, -1, 1, GRL); g.fbox(-6, 6, y + 12, y + 13, -1, 1, GRL)   # anneau
            g.fbox(-2, 2, y + 4, y + 10, -2, 2, WIND, k=2); g.fbox(-1, 1, y + 3, y + 11, -1, 1, WIND, k=2)
            for x in (-15, 14):
                g.fbox(x, x + 1, 3, 22, -15, -14, WOOD)
            flag_line(g, -15, 15, 30, 9, -12)
        elif v == 2:  # petit monastère : socle, murs blancs, toit rouge en gradins, flèche dorée, marches vers la piste
            g.fbox(-11, 11, 3, 6, -9, 11, BRD)
            for i in range(3):
                g.fbox(-5, 5, 3 - i, 4 - i, -12 + i, -9 + i, GRL)                          # marches
            g.fbox(-9, 9, 6, 18, -7, 9, WHT); g.fbox(-9, 9, 6, 8, -7, 9, BR)
            g.fcut(-2, 2, 8, 14, -8, -6); g.fbox(-2, 2, 8, 14, -7, -6, WOOD)                # porte
            for x in (-7, 4):
                g.fcut(x, x + 3, 11, 14, -8, -6); g.fbox(x, x + 3, 11, 14, -7, -6, SUN, k=4)   # fenêtres éclairées
            for i, w in enumerate((11, 9, 7, 5)):
                g.fbox(-w, w, 18 + i * 3, 21 + i * 3, 1 - w, 1 + w, RED if i % 2 == 0 else OCHD)
            g.fbox(-1, 1, 30, 36, 0, 2, SUN, k=4)
            for x in (-14, 13):
                g.fbox(x, x + 1, 3, 20, -12, -11, WOOD)
            flag_line(g, -14, 14, 27, 6, -12, 1)
        else:         # moulin à vent de pierre : tour ronde, ailes de toile, moyeu du vent
            g.fbox(-7, 7, 3, 28, -5, 5, BR); g.fbox(-5, 5, 3, 28, -7, 7, BR)
            for y in (10, 20):
                g.fbox(-8, 8, y, y + 1, -6, 6, OCH); g.fbox(-6, 6, y, y + 1, -8, 8, OCH)
            g.fbox(-8, 8, 28, 31, -8, 8, RED); g.fbox(-6, 6, 31, 34, -6, 6, OCHD); g.fbox(-3, 3, 34, 36, -3, 3, RED)
            g.fcut(-2, 2, 4, 10, -8, -6); g.fbox(-2, 2, 4, 10, -7, -6, WOOD)
            hub = 24
            g.fbox(-2, 2, hub - 2, hub + 2, -10, -8, WIND, k=2)
            for (dx, dy) in ((1, 0), (-1, 0), (0, 1), (0, -1)):                         # quatre ailes en croix
                for i in range(2, 13):
                    x, y = dx * i, hub + dy * i
                    w = 1 if i < 4 else 3
                    if dx:
                        g.fbox(min(x, x + dx), max(x, x + dx) + (0 if dx > 0 else 1), y - (1 if i < 4 else w), y + 1, -10, -9, WOOD if i < 4 else (WHT if i % 3 else RED))
                    else:
                        g.fbox(-(1 if i < 4 else w), (1 if i < 4 else w) + 1, y, y + 1, -10, -9, WOOD if i < 4 else (WHT if i % 3 else RED))
    return build


def ram_rock(v):
    # Bélier des cimes : créature gardienne sculptée dans la roche, cornes enroulées, yeux de cristal violet.
    def horn(g, s, cx, cy, cz, c1, c2):
        # corne enroulée sur le côté de la tête (spirale en marches dans le plan y-z)
        path = ((0, 0), (0, 2), (-1, 4), (-3, 5), (-5, 5), (-7, 4), (-8, 2), (-8, 0), (-7, -2), (-5, -3), (-3, -3), (-2, -1))
        for i, (dz, dy) in enumerate(path):
            x0 = cx if s > 0 else -cx - 3
            g.fbox(x0, x0 + 3, cy + dy, cy + dy + 3, cz - dz, cz - dz + 3, c1 if i % 2 == 0 else c2)

    def head(g, cx, cy, cz):
        g.fbox(cx - 6, cx + 6, cy, cy + 12, cz - 4, cz + 8, GRL)                       # crâne
        g.fbox(cx - 4, cx + 4, cy - 2, cy + 6, cz - 9, cz - 4, GRL)                    # museau
        g.fbox(cx - 3, cx + 3, cy - 3, cy + 1, cz - 8, cz - 3, GRW)
        g.fbox(cx - 2, cx + 2, cy - 7, cy - 2, cz - 6, cz - 3, BEI)                    # barbe
        g.fbox(cx - 5, cx - 2, cy + 6, cy + 8, cz - 5, cz - 4, CRYS, k=3)
        g.fbox(cx + 2, cx + 5, cy + 6, cy + 8, cz - 5, cz - 4, CRYS, k=3)
        for s in (-1, 1):
            horn(g, s, cx + 6, cy + 6, cz + 2, OCH, BEI)

    def build(g):
        if v == 1:   # buste qui sort d'une falaise, poitrail strié
            g.fbox(-20, 20, 0, 28, 6, 18, BR); g.fbox(-20, 20, 10, 12, 6, 18, OCH); g.fbox(-20, 20, 22, 23, 6, 18, BEI)
            moss_cap(g, -19, 19, 28, 7, 17)
            g.fbox(-10, 10, 0, 22, -4, 8, GR)                                          # poitrail
            for y in (6, 12, 18):
                g.fbox(-9, 9, y, y + 2, -5, -4, GRL)
            head(g, 0, 26, 0)
            g.fbox(-14, 14, 0, 2, -16, -4, GRD)
        elif v == 2:  # bélier debout sur un piton, tourné vers la piste
            g.fbox(-12, 12, 0, 14, -10, 12, BRD); g.fbox(-12, 12, 6, 7, -10, 12, OCH); moss_cap(g, -11, 11, 14, -9, 11)
            for x in (-7, 4):
                for z in (-5, 6):
                    g.fbox(x, x + 3, 15, 22, z, z + 3, GR)                             # pattes
            g.fbox(-8, 8, 22, 31, -6, 12, GRL); g.fbox(-9, 9, 24, 30, -5, 11, WHT)    # corps et toison
            g.fbox(-2, 2, 27, 31, 12, 16, GRL)                                          # queue
            head(g, 0, 31, -6)
        else:         # bélier couché sur une mesa, cristal solaire au front
            g.fbox(-20, 20, 0, 10, -16, 16, BR); g.fbox(-20, 20, 4, 5, -16, 16, OCH); moss_cap(g, -19, 19, 10, -15, 15)
            g.fbox(-12, 12, 11, 20, -4, 14, GRL); g.fbox(-13, 13, 13, 19, -3, 13, WHT)
            g.fbox(-12, -8, 11, 14, -9, -4, GR); g.fbox(8, 12, 11, 14, -9, -4, GR)      # pattes repliées
            head(g, 0, 20, -6)
            g.fbox(-1, 1, 33, 36, -10, -8, SUN, k=4)
            g.fbox(-2, 2, 31, 33, -10, -8, SUN, k=4)
    return build


# --- obstacles (échelle 0,5 : 2 briques par stud) ------------------------------------------------------------------
def half_w(span):
    return span * 10 - 1                # demi-largeur en briques : largeur span × 10 - 1 studs


def lanes(span):
    w = half_w(span)
    step = 2 * w // span
    return w, [-w + i * step + step // 2 for i in range(span)]


def boulder(v):
    # Bloc géant : 9 studs (18 briques), 6 de profondeur (12), une voie (largeur 8 studs).
    def build(g):
        if v == 1:
            g.fbox(-8, 8, 0, 11, -6, 6, GR); g.fbox(-8, 8, 7, 8, -6, 6, OCH)
            g.fbox(-6, 6, 11, 17, -5, 5, GRL); g.fbox(-3, 3, 17, 18, -3, 3, LIGHT)
            g.fbox(-6, -3, 0, 2, 6, 7, MOSS); g.fbox(3, 5, 0, 1, 6, 7, GRASS)
        elif v == 2:  # bloc fendu, cristal violet dans la fente côté coureur
            g.fbox(-8, -1, 0, 16, -5, 6, BR); g.fbox(1, 8, 0, 13, -6, 5, BRD)
            g.fbox(-8, -1, 16, 18, -4, 5, BEI); g.fbox(1, 8, 13, 15, -5, 4, GRL)
            g.fbox(-1, 1, 0, 12, -3, 6, CRYS, k=3)
        else:
            g.fbox(-7, 7, 0, 6, -6, 6, GRD); g.fbox(-8, 8, 6, 12, -5, 5, GR)
            g.fbox(-6, 6, 12, 16, -4, 4, GRL); moss_cap(g, -4, 4, 16, -3, 3)
    return build


def stone_column(v):
    # Colonne : 15 studs (30 briques), 4 de profondeur (8).
    def build(g):
        if v == 1:   # cheminée de fée, chapeau gris
            g.fbox(-6, 6, 0, 3, -4, 4, BRD); g.fbox(-4, 4, 3, 24, -3, 3, BR)
            g.fbox(-5, 5, 12, 14, -4, 4, BEI)
            g.fbox(-6, 6, 24, 30, -4, 4, GRD)
        elif v == 2:  # tambours empilés alternés
            y = 0
            for i, (w, h) in enumerate(((5, 4), (4, 5), (5, 3), (3, 5), (4, 4), (3, 4), (4, 3))):
                g.fbox(-w, w, y, y + h, -min(w, 4), min(w, 4), (BR, BEI, BRD, OCH, BRL, BR, GR)[i]); y += h
            g.fbox(-1, 1, y, y + 2, -1, 1, GRL)
        else:         # totem du vent : visage sculpté côté coureur, yeux du vent
            g.fbox(-5, 5, 0, 26, -4, 4, GR); g.fbox(-5, 5, 8, 9, -4, 4, OCH)
            g.fbox(-6, 6, 26, 30, -4, 4, GRL)
            g.fbox(-4, -1, 19, 21, 4, 5, WIND, k=2); g.fbox(1, 4, 19, 21, 4, 5, WIND, k=2)
            g.fbox(-1, 1, 15, 18, 4, 5, GRW); g.fbox(-3, 3, 12, 13, 4, 5, GRD)
    return build


def tilted_pillar(v):
    # Pilier incliné : 12 studs (24 briques), 5 de profondeur (10), sans déborder de sa voie.
    def build(g):
        g.fbox(-6, 6, 0, 3, -5, 5, GRD)
        for i in range(6):
            y, h = i * 4, 4
            if v == 1:     # penche vers l'arrière
                g.fbox(-3, 3, y, y + h, -1 - i, 4 - i, BRL if i != 3 else OCH)
            elif v == 2:   # penche sur le côté
                g.fbox(-4 + i, 2 + i, y, y + h, -3, 3, BR if i != 3 else OCH)
            else:          # pilier cassé, gros bloc au sommet
                g.fbox(-3 + (i > 3), 3 + (i > 3), y, y + h, -2 - i // 2, 3 - i // 2, GR if i < 4 else GRL)
        if v == 3:
            g.fbox(-4, 5, 22, 24, -5, 1, GRD)
    return build


def crevasse(v, span):
    # Crevasse : 1 stud de haut au plus (2 briques), 5 de profondeur (10) ; lèvres, fond noir.
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 2, -5, -3, GR); g.fbox(-w, w, 0, 2, 3, 5, GRL)
        g.fbox(-w, w, 0, 1, -3, 3, VOID); g.fbox(-w, w, 0, 1, 2, 3, VOIDW)
        for cx in xs:
            if v == 1:
                g.fbox(cx - 4, cx - 2, 2, 3, 3, 4, GRASS); g.fbox(cx + 3, cx + 5, 2, 3, -5, -4, MOSS)
            elif v == 2:
                g.fbox(cx - 6, cx - 4, 2, 3, 4, 5, GRW); g.fbox(cx + 2, cx + 5, 2, 3, -4, -2, GRD)
            else:
                g.fbox(cx - 2, cx + 2, 0, 1, -1, 1, CRYS, k=3)
    return build


def rubble(v, span):
    # Amas de pierres : 2,4 studs (5 briques au plus), 4 de profondeur (8).
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w + 1, w - 1, 0, 2, -4, 4, GRD)
        for j, cx in enumerate(xs):
            pts = ((-6, -3, 3, GR), (-1, -1, 3, BR), (4, -4, 2, GRL), (-4, 1, 2, BRL), (2, 1, 3, GRW))
            for i, (dx, dz, s, c) in enumerate(pts):
                if (i + j + v) % 5 == 0:
                    continue
                g.fbox(cx + dx, cx + dx + s, 2, 2 + min(s, 3), dz, dz + s, c)
            if v == 2:
                g.fbox(cx - 1, cx + 1, 2, 3, 3, 4, GRASS)
            elif v == 3:
                g.fbox(cx + 6, cx + 7, 2, 4, -1, 0, CRYS, k=3)
    return build


def slab_crack(v, span):
    # Dalle qui s'effondre, partie toujours visible : dalle claire fendue (8 studs = 16 briques).
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 1, -8, 8, BEI)
        for cx in xs:
            lines = (((-5, -2), (0, 1), (5, -1)), ((-6, 1), (-1, -2), (4, 2)), ((-4, 0), (2, -3), (6, 1)))[v - 1]
            for z, dx in lines:
                g.fbox(cx - 6 + dx, cx + 6 + dx, 0, 1, z, z + 1, GRD)
            g.fbox(cx - 1 + v, cx + v, 0, 1, -7, 7, BRD)
    return build


def low_arch(v, span):
    # Arche basse : dessous à 4 studs (8 briques ; la collision est à 3,6), piliers aux bords.
    def build(g):
        w, xs = lanes(span)
        for x0 in (-w - 1, w - 2):
            g.fbox(x0, x0 + 3, 0, 8, -4, 4, BRD)
        g.fbox(-w - 1, w + 1, 8, 13, -4, 4, BR)
        g.fbox(-w - 1, w + 1, 9, 10, -4, 4, OCH)
        if v == 1:
            moss_cap(g, -w + 1, w - 1, 13, -3, 3)
        elif v == 2:   # drapeaux de prière sur la face côté coureur (au-dessus du dessous de l'arche)
            g.fbox(-w + 2, w - 2, 13, 15, -3, 3, GR)
            for i, cx in enumerate(xs):
                for k in range(3):
                    g.fbox(cx - 5 + k * 4, cx - 3 + k * 4, 10, 13, 4, 5, FLAGS[(i * 3 + k) % 5])
        else:          # pointes de roche sur le dessus, cristal du vent sur chaque voie
            g.fbox(-w + 2, w - 2, 13, 14, -3, 3, GRL)
            for cx in xs:
                g.fbox(cx - 1, cx + 1, 14, 17, -1, 1, WIND, k=2)
                g.fbox(cx - 6, cx - 4, 13, 16, -2, 0, GR); g.fbox(cx + 4, cx + 6, 13, 15, 0, 2, GR)
    return build


def chasm_piece(v, span):
    # Tronçon de vide du pont rocheux : 10 studs de long (20 briques, légers recouvrements) ; trois tronçons par obstacle (versions 1, 2, 3
    # à la suite). Fond très sombre, marche plus claire, bords de pierre claire aux limites des voies.
    def build(g):
        w, xs = lanes(span)
        g.fbox(-w, w, 0, 1, -10, 10, VOID)
        g.fbox(-w + 3, w - 3, 0, 1, -7, 7, VOIDW)
        for x0 in (-w - 1, w - 1):
            g.fbox(x0, x0 + 2, 0, 2, -10, 10, LIGHT)
        if v == 2:
            for x0 in (-w - 1, w - 1):
                g.fbox(x0, x0 + 2, 2, 3, -6, -3, GRASS); g.fbox(x0, x0 + 2, 2, 3, 3, 5, MOSS)
        elif v == 3:
            for cx in xs:
                g.fbox(cx - 1, cx + 1, 0, 1, -1, 1, CRYS, k=3)
    return build


def slide_stones(v):
    # Pierres de l'éboulement : amas de 7 studs (14 briques).
    def build(g):
        if v == 1:
            g.fbox(-6, 5, 0, 9, -5, 5, GR); g.fbox(-4, 7, 4, 13, -4, 4, GRL); g.fbox(-6, -2, 8, 12, -3, 2, BR)
        elif v == 2:
            g.fbox(-7, 7, 0, 7, -6, 6, BRD); g.fbox(-5, 5, 7, 12, -5, 4, BR); g.fbox(-2, 4, 12, 14, -2, 3, OCH)
        else:
            g.fbox(-6, 6, 0, 10, -6, 6, GRD); g.fbox(-3, 7, 10, 14, -3, 5, GR); g.fbox(-7, -3, 3, 7, -2, 3, GRL)
    return build


def rolling_boulder(v):
    # Rocher roulant : boule à facettes de 7 studs (14 briques), centre à 3,5 studs.
    def build(g):
        body, band = ((GR, OCH), (BR, MOSS), (GRD, GRL))[v - 1]
        for (r, y0, y1) in ((4, 0, 2), (6, 2, 4), (7, 4, 10), (6, 10, 12), (4, 12, 14)):
            g.fbox(-r, r, y0, y1, -r + 1, r - 1, body); g.fbox(-r + 1, r - 1, y0, y1, -r, r, body)
        g.fbox(-1, 1, 0, 14, -7, 7, band); g.fbox(-1, 1, 3, 11, -8, 8, band)
        if v == 3:
            g.fbox(4, 6, 9, 13, -2, 1, CRYS, k=3); g.fbox(-6, -4, 2, 5, 2, 5, CRYS, k=3)
    return build


def wind_sock(v):
    # Rafale de vent, partie toujours visible : mât (6 studs) et manche à air (couloir de vent en pièces lisses).
    def build(g):
        if v == 1:
            g.fbox(5, 6, 0, 12, -1, 0, WOOD)
            for i, x in enumerate(range(0, 5)):
                g.fbox(x, x + 1, 10, 12, -1, 1, RED if i % 2 == 0 else WHT)
            g.fbox(3, 7, 0, 1, -2, 2, GRD)
        elif v == 2:
            g.fbox(2, 7, 0, 3, -2, 2, GR); g.fbox(3, 6, 3, 4, -1, 1, GRL)
            g.fbox(4, 5, 4, 13, -1, 0, WOOD)
            for i, x in enumerate(range(-1, 4)):
                g.fbox(x, x + 1, 10, 12, -1, 1, YEL if i % 2 == 0 else OCHD)
        else:
            g.fbox(5, 6, 0, 14, -1, 0, WOOD); g.fbox(4, 7, 0, 1, -2, 1, GRD)
            for i, y in enumerate((12, 9, 6)):
                g.fbox(1, 5, y, y + 2, -1, 0, FLAGS[i])
            g.fbox(5, 6, 14, 15, -1, 0, WIND, k=2); g.fbox(4, 7, 13, 14, -1, 0, ROPE)
    return build


DECOR_GLOW = {2: hx('9fe8ff'), 3: hx('b48cff'), 4: hx('ffd040')}

# nom -> (fonction, taille de grille en unités de 3 briques (x, y, z), couleurs de lueur)
PROPS = {}
for _v in (1, 2, 3):
    PROPS['HlRock%d' % _v] = (hl_rock(_v), (6, 4, 4), DECOR_GLOW)
    PROPS['Hoodoo%d' % _v] = (hoodoo(_v), (5, 9, 4), DECOR_GLOW)
    PROPS['Mesa%d' % _v] = (mesa(_v), (8, 8, 8), DECOR_GLOW)
    PROPS['SideArch%d' % _v] = (side_arch(_v), (3, 8, 11), DECOR_GLOW)
    PROPS['Snag%d' % _v] = (snag(_v), (5, 4, 2), DECOR_GLOW)
    PROPS['Shrub%d' % _v] = (shrub(_v), (3, 1, 3), DECOR_GLOW)
    PROPS['Scree%d' % _v] = (scree(_v), (5, 1, 4), DECOR_GLOW)
    PROPS['Cairn%d' % _v] = (cairn(_v), (3, 4, 2), DECOR_GLOW)
    PROPS['StoneBridge%d' % _v] = (stone_bridge(_v), (33, 23, 6), DECOR_GLOW)
    PROPS['WindShrine%d' % _v] = (wind_shrine(_v), (11, 16, 11), DECOR_GLOW)
    PROPS['RamRock%d' % _v] = (ram_rock(_v), (14, 16, 12), DECOR_GLOW)
    PROPS['HlBoulder%d' % _v] = (boulder(_v), (6, 6, 5), DECOR_GLOW)
    PROPS['StoneColumn%d' % _v] = (stone_column(_v), (4, 10, 3), DECOR_GLOW)
    PROPS['TiltedPillar%d' % _v] = (tilted_pillar(_v), (5, 8, 4), DECOR_GLOW)
    PROPS['SlideStones%d' % _v] = (slide_stones(_v), (5, 5, 5), DECOR_GLOW)
    PROPS['RollingRock%d' % _v] = (rolling_boulder(_v), (5, 5, 6), DECOR_GLOW)
    PROPS['WindSock%d' % _v] = (wind_sock(_v), (5, 5, 2), DECOR_GLOW)
    for _s in range(1, 6):
        _wu = (2 * half_w(_s)) // 3 + 2
        PROPS['HlCrevasse%d_%d' % (_v, _s)] = (crevasse(_v, _s), (_wu, 1, 4), DECOR_GLOW)
        PROPS['Rubble%d_%d' % (_v, _s)] = (rubble(_v, _s), (_wu, 2, 3), DECOR_GLOW)
        PROPS['SlabCrack%d_%d' % (_v, _s)] = (slab_crack(_v, _s), (_wu, 1, 6), DECOR_GLOW)
        PROPS['LowArch%d_%d' % (_v, _s)] = (low_arch(_v, _s), (_wu, 6, 3), DECOR_GLOW)
        PROPS['ChasmPiece%d_%d' % (_v, _s)] = (chasm_piece(_v, _s), (_wu, 1, 7), DECOR_GLOW)

if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    name = next((a for a in argv if a in PROPS), 'StoneBridge1')
    fn, size, glow = PROPS[name]
    g = Grid(*size, R=3)
    fn(g)
    g.export(name, HERE, glow=glow)
