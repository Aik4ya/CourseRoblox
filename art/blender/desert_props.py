# GREEDRUSH - désert de la course en voxel (IMP-042) : décor, repères et obstacles.
# Même pipeline que forest_props.py (bld.Grid du skill LihFolk stud-voxel), converti par voxel_to_luau.py dans un seul
# module partagé (src/shared/Run/Biomes/DesertProps.luau), construit par le client.
# Coordonnées en briques : x/z centrés, y depuis le sol, avant = -z.
#   * décor et repères à 1 stud par brique ; un repère de bord de piste a son avant (-z) tourné vers la piste ;
#   * obstacles à 0,5 stud par brique (dimensions exactes des ObstacleTypes de Desert.luau) ; le coureur arrive par +z.
# Budget : la courbure du monde déplace chaque bloc à chaque image ; formes en gradins à peu de blocs.
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get('LIHFOLK_VOXEL_SCRIPTS', os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts')))
from bld import Grid, hx

OUT = os.path.join(HERE, '..', '..', 'src', 'shared', 'Run', 'Biomes')
BUNDLE = 'DesertProps'

GLOW, GLOW2 = '000000', '000001'   # lueurs : glyphe turquoise, cristal violet (DECOR_GLOW)
SAND, SANDD, SANDL = hx('f2d087'), hx('e0b870'), hx('f8de9e')
SST, SSTD, SSTL = hx('d78c50'), hx('a55f37'), hx('e6a466')     # grès
RUIN, RUIND = hx('ecdebc'), hx('c6b694')
CAC, CACD, CACL = hx('50aa46'), hx('3e9442'), hx('74c456')
ROCK, ROCKD, ROCKL = hx('cd986c'), hx('a57652'), hx('e0b48a')
BONE, BONED = hx('f5f0e1'), hx('d6ccb2')
PALM, PALMD = hx('96693c'), hx('76502c')
LEAF, LEAFD, LEAFL = hx('5ab946'), hx('44a03c'), hx('82d25a')
WATER, WATERL = hx('50c3eb'), hx('9ae2f8')
GRASS, GRASSD = hx('78d246'), hx('5fbc3c')
DRY, DRYD = hx('b49458'), hx('8e7044')
CLAY, CLAYD = hx('d0703e'), hx('a4502e')
QS, QSD, QSL = hx('c49858'), hx('8c6232'), hx('e1b978')        # sables mouvants
GEYSER = hx('dea052')
PINK, YELLOW, WHITE = hx('ff78aa'), hx('ffdc50'), hx('ffffff')
ACCENT = hx('ff00ff')                                            # couleur choisie en jeu (Desert.Colors)


# --- décor ---------------------------------------------------------------------------------------------------------
def saguaro(left_arm):
    """Saguaro : tronc côtelé, deux bras coudés à des hauteurs différentes, fleur ACCENT au sommet."""
    def build(g):
        g.fbox(-3, 3, 0, 1, -3, 3, SANDD)                                     # petit monticule
        g.fbox(-1, 2, 0, 12, -1, 2, CAC)
        g.fbox(0, 1, 1, 12, -2, -1, CACD); g.fbox(0, 1, 1, 12, 2, 3, CACD)    # côtes avant et arrière
        g.fbox(-1, 2, 12, 13, -1, 2, CACL)
        g.fbox(0, 1, 13, 14, 0, 1, ACCENT)
        g.fbox(2, 5, 5, 7, 0, 2, CAC); g.fbox(4, 6, 5, 10, 0, 2, CAC); g.fbox(4, 6, 10, 11, 0, 2, CACL)
        if left_arm:
            g.fbox(-4, -1, 7, 9, -1, 1, CAC); g.fbox(-5, -3, 7, 11, -1, 1, CAC); g.fbox(-5, -3, 11, 12, -1, 1, CACL)
            g.fbox(-5, -4, 12, 13, -1, 0, ACCENT)
    return build


def barrel_cactus(g):
    """Grappe de cactus tonneaux, fleurs ACCENT."""
    g.fbox(-2, 2, 0, 4, -2, 2, CAC); g.fbox(-1, 1, 0, 4, -3, 3, CACD); g.fbox(-1, 1, 4, 5, -1, 1, CACL)
    g.fbox(-1, 1, 5, 6, -1, 0, ACCENT)
    g.fbox(2, 4, 0, 2, 1, 3, CAC); g.fbox(2, 4, 2, 3, 1, 2, ACCENT)
    g.fbox(-4, -2, 0, 2, -2, 0, CACL)


def dry_bush(g):
    """Touffe sèche : deux étages et deux brindilles (peu de blocs, elle est fréquente)."""
    g.fbox(-2, 2, 0, 2, -2, 2, DRY)
    g.fbox(-1, 1, 2, 4, -1, 1, DRY)
    g.fbox(2, 3, 1, 4, -1, 0, DRYD); g.fbox(-3, -2, 1, 3, 0, 1, DRYD)


def desert_rock(g):
    g.fbox(-4, 4, 0, 2, -3, 3, ROCKD)
    g.fbox(-3, 3, 2, 4, -3, 2, ROCK)
    g.fbox(-2, 1, 4, 5, -2, 1, ROCKL)
    g.fbox(-4, 4, 1, 2, -4, -3, SSTD)                                         # strate en façade
    g.fbox(4, 6, 0, 2, 1, 3, ROCK); g.fbox(-6, -5, 0, 1, -1, 0, ROCKL)       # cailloux


def desert_crystal(g):
    g.fbox(-2, 3, 0, 1, -2, 3, ROCKD)
    g.fbox(0, 2, 1, 6, 0, 2, GLOW, k=2)
    g.fbox(2, 3, 1, 4, 1, 2, GLOW2, k=3); g.fbox(-1, 0, 1, 3, 0, 1, GLOW2, k=3)


def formation_tower(g):
    """Cheminée de fée : grès en couches décalées, chapeau plus large saupoudré de sable."""
    g.fbox(-4, 4, 0, 5, -4, 4, SST)
    g.fbox(-4, 4, 4, 5, -4, 4, SSTD)
    g.fbox(-3, 3, 5, 10, -3, 3, SSTL)
    g.fbox(-2, 2, 10, 15, -2, 2, SST)
    g.fbox(-4, 4, 15, 17, -4, 3, SSTL)
    g.fbox(-3, 2, 17, 18, -2, 2, SAND)


def formation_mesa(g):
    """Petite mesa percée d'une arche naturelle."""
    g.fbox(-6, 6, 0, 6, -4, 4, SST)
    g.fbox(-6, 6, 5, 6, -4, 4, SSTD)
    g.fbox(-5, 4, 6, 11, -3, 4, SSTL)
    g.fbox(-4, 2, 11, 13, -3, 3, SST)
    g.fbox(-3, 1, 13, 14, -2, 2, SAND)
    g.fcut(-2, 2, 0, 3, -4, 4)


def desert_ruins(g):
    """Deux colonnes et un linteau à glyphe, une colonne brisée, un bloc tombé."""
    g.fbox(-10, 10, 0, 1, -4, 4, RUIND)
    for (x, h) in ((-7, 13), (5, 13), (-1, 6)):
        g.fbox(x - 1, x + 3, 1, 2, -2, 2, RUIND)
        g.fbox(x, x + 2, 2, h, -1, 1, RUIN)
    g.fbox(-9, 9, 13, 15, -2, 2, RUIN); g.fbox(-9, 9, 15, 16, -1, 1, RUIND)
    g.fbox(-1, 1, 13, 15, -3, -2, GLOW, k=2)                                 # glyphe en façade (vers la piste)
    g.fbox(-2, 2, 6, 7, -1, 1, RUIND)                                         # colonne brisée
    g.fbox(2, 6, 1, 3, 4, 7, RUIN); g.fbox(-9, -6, 1, 2, -7, -5, RUIND)       # bloc tombé, gravats
    g.fbox(-6, -2, 1, 2, 2, 5, SANDL)                                         # sable accumulé


def palm_at(g, ox, oz):
    """Palmier penché : tronc à trois tronçons, couronne en croix aux pointes tombantes, noix de coco."""
    g.fbox(ox - 3, ox - 1, 0, 4, oz, oz + 2, PALM)
    g.fbox(ox - 2, ox, 4, 8, oz, oz + 2, PALMD)
    g.fbox(ox - 1, ox + 1, 8, 12, oz, oz + 2, PALM)
    g.fbox(ox - 6, ox + 6, 12, 13, oz, oz + 2, LEAF)
    g.fbox(ox - 1, ox + 1, 12, 13, oz - 5, oz + 7, LEAF)
    for (x0, x1, z0, z1) in ((-7, -6, 0, 2), (6, 7, 0, 2), (-1, 1, -6, -5), (-1, 1, 7, 8)):
        g.fbox(ox + x0, ox + x1, 10, 12, oz + z0, oz + z1, LEAFD)
    g.fbox(ox - 1, ox + 1, 13, 14, oz, oz + 2, LEAFL)
    g.fbox(ox + 1, ox + 2, 11, 12, oz, oz + 1, PALMD); g.fbox(ox - 2, ox - 1, 11, 12, oz + 1, oz + 2, PALMD)


def palm(g):
    palm_at(g, 0, -1)


def bones(g):
    """Petit crâne et os blanchis (détail au sol)."""
    g.fbox(-1, 2, 0, 2, -1, 1, BONE); g.fbox(-1, 0, 1, 2, -2, -1, SSTD); g.fbox(1, 2, 1, 2, -2, -1, SSTD)
    g.fbox(2, 6, 0, 1, 0, 1, BONED); g.fbox(-5, -2, 0, 1, 1, 2, BONE)
    g.fbox(5, 6, 0, 1, -1, 2, BONE)


def pots(g):
    """Jarres d'argile, l'une renversée et brisée."""
    g.fbox(-1, 2, 0, 3, -1, 2, CLAY); g.fbox(-1, 2, 1, 2, -2, 3, CLAYD); g.fbox(0, 1, 3, 4, 0, 1, CLAYD)
    g.fbox(2, 5, 0, 2, -3, -1, CLAY); g.fbox(5, 6, 0, 1, -3, -2, CLAYD)
    g.fbox(-3, -2, 0, 1, 2, 3, CLAY)


# --- repères -------------------------------------------------------------------------------------------------------
def sand_arch(g):
    # Arche de grès au-dessus de la piste : piliers hors du couloir du gardien (|x| >= 33), comme l'arche de racines.
    # Rien sous 28 studs au-dessus des voies : vue dégagée en Jetpack (IMP-037).
    for s in (-1, 1):
        x0 = 33 if s > 0 else -40
        g.fbox(x0 - 1, x0 + 8, 0, 4, -4, 4, SSTD)
        g.fbox(x0, x0 + 7, 4, 36, -3, 3, SST)
        for y in (12, 22, 30):
            g.fbox(x0 - 1, x0 + 8, y, y + 1, -4, 4, SSTL)                   # strates
        for z0 in (-4, 3):
            g.fbox(x0 + 2, x0 + 5, 15, 20, z0, z0 + 1, GLOW, k=2)           # glyphes avant et arrière
        g.fbox(x0 - 3, x0 + 10, 0, 2, -6, 6, SAND)                            # sable au pied
    g.fbox(-38, 38, 36, 41, -3, 3, SST)
    g.fbox(-31, 31, 34, 36, -3, 3, SSTD)
    g.fbox(-36, 36, 41, 42, -3, 3, SSTL)
    g.fbox(-12, 10, 42, 44, -2, 2, SAND)
    for x in (-24, -12, 12, 24):
        for z0 in (-4, 3):
            g.fbox(x - 1, x + 2, 37, 40, z0, z0 + 1, GLOW, k=2)
    g.fbox(-3, 3, 30, 34, -1, 1, SSTD)                                        # médaillon suspendu
    g.fbox(-2, 2, 31, 33, -2, 2, GLOW, k=2)
    g.fbox(-1, 1, 44, 48, -1, 1, GLOW2, k=3)                                  # cristal violet au sommet


def obelisk(g):
    # Obélisque à glyphes ; un cristal violet flotte au-dessus, entouré de deux pierres en lévitation.
    g.fbox(-6, 6, 0, 2, -6, 6, SSTD)
    g.fbox(-5, 5, 2, 4, -5, 5, SST)
    g.fbox(-3, 3, 4, 26, -3, 3, RUIN)
    g.fbox(-2, 2, 26, 30, -2, 2, RUIN)
    g.fbox(-1, 1, 30, 32, -1, 1, SSTL)
    for y in (8, 13, 18, 23):
        g.fbox(-1, 1, y, y + 3, -4, -3, GLOW, k=2)                            # glyphes face à la piste
    g.fbox(3, 4, 10, 12, -1, 1, GLOW, k=2); g.fbox(-4, -3, 16, 18, -1, 1, GLOW, k=2)
    g.fbox(-2, 2, 35, 39, -2, 2, GLOW2, k=3); g.fbox(-1, 1, 34, 40, -1, 1, GLOW2, k=3)
    g.fbox(-6, -4, 36, 37, 1, 3, ROCKL); g.fbox(4, 6, 38, 39, -3, -1, ROCKL)
    g.fbox(6, 9, 0, 2, 2, 5, RUIND); g.fbox(-9, -6, 0, 1, -4, -2, RUIND)      # éclats au pied
    g.fbox(-8, 8, 0, 1, -8, 8, SANDL)


def fossil(g):
    # Squelette géant à demi enfoui, couché le long de la piste (x = sens de la piste), crâne à droite.
    g.fbox(-26, 20, 0, 2, -4, 8, SAND)
    g.fbox(-18, 14, 2, 4, 1, 3, BONE)                                         # colonne vertébrale
    for (x, h) in ((-12, 8), (-7, 10), (-2, 11), (3, 10), (8, 8)):
        g.fbox(x, x + 2, 2, h, -3, -1, BONE)                                  # côtes côté piste
        g.fbox(x, x + 2, 2, h - 1, 5, 7, BONED)
        g.fbox(x, x + 2, h, h + 2, -1, 5, BONE)
    g.fbox(14, 22, 1, 8, -2, 6, BONE)                                         # crâne
    g.fbox(22, 27, 1, 5, -1, 5, BONED)
    g.fbox(17, 19, 5, 7, -3, -2, GLOW, k=2)                                   # œil qui luit
    g.fbox(15, 17, 8, 12, 1, 3, BONED); g.fbox(16, 18, 12, 14, 1, 3, BONE)    # corne
    for x in (23, 25):
        g.fbox(x, x + 1, 0, 1, -2, -1, WHITE)                                 # dents
    g.fbox(-22, -18, 2, 3, 1, 3, BONED); g.fbox(-26, -22, 1, 2, 1, 3, BONED)  # queue
    g.fbox(9, 11, 0, 4, -6, -3, BONE); g.fbox(-15, -13, 0, 3, -6, -4, BONED)  # pattes
    g.fbox(-4, -2, 2, 6, 1, 3, GLOW2, k=3)                                    # cristal poussé entre les côtes
    g.fbox(-8, 4, 2, 4, 6, 9, SANDL)                                          # sable soufflé sur les côtes


def oasis(g):
    # Oasis magique : herbe, berge de sable, mare aux reflets turquoise, deux palmiers, roseaux, fleurs.
    g.fbox(-14, 14, 0, 1, -11, 11, GRASS)
    g.fbox(-9, 9, 0, 1, -7, 7, SANDL)
    g.fbox(-7, 7, 0, 1, -5, 5, WATER)
    g.fbox(-5, 5, 0, 1, -3, 3, WATERL)
    for (x, z) in ((-3, -1), (2, 1), (4, -3), (-5, 3)):
        g.fbox(x, x + 1, 0, 1, z, z + 1, GLOW, k=2)                           # reflets
    palm_at(g, -9, 6)
    palm_at(g, 10, -7)
    for (x, z, h) in ((7, -6, 3), (8, -4, 2), (-8, 3, 3), (-7, 5, 2)):
        g.fbox(x, x + 1, 1, 1 + h, z, z + 1, GRASSD)                          # roseaux
    for (x, z, c) in ((11, 6, PINK), (-12, -6, YELLOW), (12, -2, WHITE), (-11, 8, PINK)):
        g.fbox(x, x + 1, 1, 2, z, z + 1, GRASSD); g.fbox(x - 1, x + 2, 2, 3, z - 1, z + 2, c)
    for (x, y, z) in ((-4, 4, 0), (3, 6, -2), (0, 5, 3)):
        g.fbox(x, x + 1, y, y + 1, z, z + 1, GLOW, k=2)                       # lucioles turquoise


# --- obstacles (échelle 0,5 : 2 briques par stud) ------------------------------------------------------------------
def half_w(span):
    return span * 10 - 1                # demi-largeur en briques : largeur span × 10 - 1 studs, comme avant


def cactus_obstacle(mirror):
    def build(g):
        s = -1 if mirror else 1
        g.fbox(-6, 6, 0, 2, -5, 5, SANDD)                                     # monticule
        g.fbox(-2, 3, 0, 18, -2, 3, CAC)
        g.fbox(0, 1, 1, 18, 3, 4, CACD); g.fbox(0, 1, 1, 18, -3, -2, CACD)
        g.fbox(-1, 2, 18, 19, -1, 2, CACL)
        g.fbox(-1, 2, 19, 20, -1, 2, PINK)                                    # 10 studs au sommet de la fleur
        def bx(x0, x1, y0, y1, c):
            a, b = (x0, x1) if s > 0 else (1 - x1, 1 - x0)
            g.fbox(a, b, y0, y1, -1, 2, c)
        bx(-6, -2, 6, 9, CAC); bx(-8, -5, 6, 14, CAC); bx(-8, -5, 14, 15, CACL)
        bx(3, 7, 9, 12, CAC); bx(6, 9, 9, 16, CAC); bx(6, 9, 16, 17, CACL)
        for (x, y) in ((-2, 5), (2, 11), (-1, 15), (2, 3)):
            g.fbox(x, x + 1, y, y + 1, 3, 4, WHITE)                           # épines côté coureur
    return build


def rock_obstacle(variant):
    def build(g):
        if variant == 0:
            g.fbox(-9, 9, 0, 6, -5, 5, ROCKD)
            g.fbox(-8, 8, 6, 11, -4, 5, ROCK)
            g.fbox(-6, 6, 11, 15, -3, 4, ROCKL)
            g.fbox(-3, 3, 15, 16, -1, 3, ROCKL)
            g.fbox(-9, 9, 5, 6, 5, 6, SSTD); g.fbox(-8, 8, 10, 11, 5, 6, SSTD)  # strates côté coureur
        else:
            g.fbox(-9, 2, 0, 8, -5, 5, ROCKD); g.fbox(-8, 1, 8, 16, -4, 4, ROCK)
            g.fbox(1, 9, 0, 11, -4, 5, ROCK); g.fbox(2, 8, 11, 13, -3, 4, ROCKL)
            g.fbox(-7, 0, 16, 17, -3, 3, SAND); g.fbox(3, 7, 13, 14, -2, 2, SAND)
            g.fbox(1, 9, 6, 7, 5, 6, SSTD)
    return build


def column(span):
    def build(g):
        w = half_w(span)
        g.fbox(-w, w, 1, 5, -3, 3, RUIN); g.fbox(-w, w, 0, 6, -2, 2, RUIN)  # fût octogonal, 3 studs
        rings = max(2, span * 2)
        for i in range(1, rings + 1):
            x = -w + i * 2 * w // (rings + 1)
            g.fbox(x, x + 1, 1, 5, -3, 3, RUIND); g.fbox(x, x + 1, 0, 6, -2, 2, RUIND)
        g.fbox(w - 3, w, 0, 7, -4, 4, RUIND)                                  # chapiteau brisé
        g.fbox(-w, -w + 1, 1, 5, -2, 2, SSTD)                                 # cassure
        gx = (span * 7) % (2 * w - 6) - w + 3
        g.fbox(gx, gx + 2, 2, 4, 3, 4, GLOW, k=2)                             # glyphe côté coureur
    return build


def quicksand(span):
    def build(g):
        w = half_w(span)
        for z0 in (-8, 6):
            g.fbox(-w, w, 0, 2, z0, z0 + 2, QSL)
        g.fbox(-w, -w + 2, 0, 2, -8, 8, QSL); g.fbox(w - 2, w, 0, 2, -8, 8, QSL)
        g.fbox(-w + 2, w - 2, 0, 1, -6, 6, QSD)
        step = 2 * w // span
        for i in range(span):
            cx = -w + i * step + step // 2
            g.fbox(cx - 5, cx + 5, 0, 1, -3, 3, QS)                           # tourbillon
            g.fbox(cx - 2, cx + 2, 0, 1, -1, 1, QSD)
            sx = cx + (3 if i % 2 else -4)
            g.fbox(sx, sx + 1, 0, 5, -7, -6, PALM)                            # piquet au fond, crâne dessus
            g.fbox(sx - 1, sx + 2, 5, 6, -8, -5, BONE)
            bx = cx + (-6 if i % 2 else 3)
            g.fbox(bx, bx + 3, 1, 2, 2, 3, BONE)
    return build


def sand_arch_obstacle(span):
    def build(g):
        w = half_w(span)
        g.fbox(-w, w, 8, 13, -3, 3, SST)                                      # bas à 4 studs
        g.fbox(-w, w, 8, 9, -3, 3, SSTD)
        g.fbox(-w + 2, w - 2, 13, 16, -2, 2, SSTL)
        for x0 in (-w - 1, w - 1):
            g.fbox(x0, x0 + 2, 0, 8, -2, 2, SSTD)                             # piliers
        step = 2 * w // span
        for i in range(span):
            x = -w + i * step + step // 2
            g.fbox(x - 1, x + 1, 9, 12, 3, 4, GLOW, k=2)                      # un glyphe par voie, côté coureur
    return build


def geyser_vent(g):
    # Évent du geyser (le jet reste en pièces lisses dans Desert.luau : il apparaît à l'éruption).
    g.fbox(-6, 6, 0, 1, -4, 4, QSD)
    g.fbox(-8, 8, 0, 3, -6, -4, SSTD); g.fbox(-8, 8, 0, 3, 4, 6, SSTD)
    g.fbox(-8, -6, 0, 3, -4, 4, SSTD); g.fbox(6, 8, 0, 3, -4, 4, SSTD)
    g.fbox(-7, 7, 3, 4, 4, 5, SST)
    for (x, z, c) in ((-4, -2, GEYSER), (3, 1, QSL), (-2, 2, QSL), (4, -3, GEYSER), (0, -1, GEYSER)):
        g.fbox(x, x + 2, 1, 2, z, z + 2, c)                                   # bulles
    g.fbox(-1, 2, 0, 8, -1, 2, SSTD)                                          # pilier central
    g.fbox(-2, 3, 8, 10, -2, 3, GLOW, k=2)


def boulder_ball(g):
    # Rocher roulant : boule en gradins (14 briques = 7 studs), bande sombre ; tourne autour de x en roulant.
    def ball(x0, x1, c):
        g.fbox(x0, x1, 0, 14, -4, 4, c); g.fbox(x0, x1, 2, 12, -6, 6, c); g.fbox(x0, x1, 4, 10, -7, 7, c)
        g.fbox(x0, x1, 1, 13, -5, 5, c)
    ball(-6, 6, ROCK)
    g.fbox(-7, 7, 4, 10, -3, 3, ROCK)
    ball(-1, 1, ROCKD)
    g.fbox(2, 5, 13, 14, -2, 2, ROCKL); g.fbox(-5, -2, 0, 1, -2, 2, ROCKL)
    g.fbox(2, 5, 6, 9, 6, 7, ROCKL); g.fbox(-5, -2, 5, 8, -7, -6, ROCKL)


DECOR_GLOW = {2: hx('50e6e6'), 3: hx('be78ff')}

# nom -> (fonction, taille de grille en unités de 3 briques (x, y, z), couleurs de lueur)
PROPS = {
    'SaguaroA': (saguaro(True), (4, 5, 2), None),
    'SaguaroB': (saguaro(False), (4, 5, 2), None),
    'Barrel': (barrel_cactus, (3, 2, 3), None),
    'DryBush': (dry_bush, (3, 2, 3), None),
    'DesertRock': (desert_rock, (5, 2, 3), None),
    'DesertCrystal': (desert_crystal, (2, 2, 2), DECOR_GLOW),
    'FormationTower': (formation_tower, (3, 6, 3), None),
    'FormationMesa': (formation_mesa, (4, 5, 3), None),
    'DesertRuins': (desert_ruins, (7, 6, 5), DECOR_GLOW),
    'Palm': (palm, (5, 5, 6), None),
    'Bones': (bones, (4, 1, 2), None),
    'Pots': (pots, (4, 2, 3), None),
    'SandArch': (sand_arch, (30, 16, 4), DECOR_GLOW),
    'Obelisk': (obelisk, (6, 14, 6), DECOR_GLOW),
    'Fossil': (fossil, (19, 5, 7), DECOR_GLOW),
    'Oasis': (oasis, (12, 5, 10), DECOR_GLOW),
    'Cactus1': (cactus_obstacle(False), (6, 7, 4), None),
    'Cactus2': (cactus_obstacle(True), (6, 7, 4), None),
    'DesertBoulder1': (rock_obstacle(0), (6, 6, 4), None),
    'DesertBoulder2': (rock_obstacle(1), (6, 6, 4), None),
    'GeyserVent': (geyser_vent, (6, 4, 4), DECOR_GLOW),
    'RollingBoulder': (boulder_ball, (5, 5, 5), None),
}
for _s in range(1, 6):
    _wu = (2 * half_w(_s)) // 3 + 2
    PROPS['Column%d' % _s] = (column(_s), (_wu, 3, 3), DECOR_GLOW)
    PROPS['Quicksand%d' % _s] = (quicksand(_s), (_wu, 2, 6), None)
    PROPS['SandArch%d' % _s] = (sand_arch_obstacle(_s), (_wu, 6, 3), DECOR_GLOW)

if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    name = next((a for a in argv if a in PROPS), 'SandArch')
    fn, size, glow = PROPS[name]
    g = Grid(*size, R=3)
    fn(g)
    g.export(name, HERE, glow=glow)
