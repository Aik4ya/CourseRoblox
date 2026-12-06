# GREEDRUSH - props voxel à studs des boutiques et des panneaux de classement du hub (IMP-024).
# Même pipeline que spawn_props.py : converti en blocs Roblox par voxel_to_luau.py (pas de mesh importé).
#   blender -b --factory-startup --python shop_props.py -- render <Prop>     (rendu facultatif)
# Coordonnées en briques : x/z centrés, y depuis le sol, avant = -z. ACCENT (magenta) = couleur choisie en jeu.
# Les enseignes et le tableau des classements restent des pièces Roblox (texte en SurfaceGui), posées par les builders.
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get('LIHFOLK_VOXEL_SCRIPTS', os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts')))
from bld import Grid, hx

STONE, STONEM, STONED = hx('f2e6c8'), hx('dccba4'), hx('b8a37c')
GOLD, GOLDD, GOLDL = hx('f5bf2e'), hx('c98f17'), hx('ffd966')
WOOD, WOODD, WOODL = hx('b87a42'), hx('7a4a28'), hx('d29a5c')
WHITE, BLACK, CREAM = hx('f4f4f0'), hx('26262b'), hx('f5e1be')
RED = hx('f04646')                                     # = MapConfig.Shops.Shop1.StripeA
YELLOW = hx('ffcd3c')                                  # = Shop1.Accent / Shop2.RoofB
PURPLE, PURPLED = hx('8c50dc'), hx('6a38ad')           # = Shop2.RoofA
TEAL = hx('3cbee6')                                    # = Shop2.Accent
GOODS = (hx('5ac8fa'), hx('78d25a'), hx('ff8cbe'), hx('f5bf2e'), hx('b48cff'))
ACCENT = hx('ff00ff')


def counter(g, band):
    # Socle et comptoir communs (repère : 22 x 14 studs, comptoir à l'avant). Le dessus reste libre :
    # les emplacements « Display » (pièces invisibles de ShopBuilder) y sont posés.
    g.fbox(-12, 12, 0, 1, -8, 8, STONED)
    g.fbox(-11, 11, 0, 1, -7, 7, STONEM)
    g.fbox(-9, 9, 1, 4, -7, -4, WOOD)
    g.fbox(-9, 9, 2, 3, -8, -7, band)                  # bandeau
    g.fbox(-10, 10, 4, 5, -8, -3, CREAM)               # plateau


def hanging_lantern(g, x, z, top):
    # Lanterne suspendue : chapeau or, verre lumineux, fond or (x..x+3, z..z+3, de top-4 à top).
    g.fbox(x, x + 3, top - 1, top, z, z + 3, GOLD)
    g.fbox(x, x + 3, top - 3, top - 1, z, z + 3, '000000', k=2)
    g.fbox(x + 1, x + 2, top - 4, top - 3, z + 1, z + 2, GOLDD)


def shop_stall(g):
    # BOUTIQUE : échoppe à auvent rayé rouge et blanc, étagères de potions au fond, poteaux sucre d'orge.
    counter(g, YELLOW)
    for y in range(1, 12):                             # mur du fond en planches
        g.fbox(-11, 11, y, y + 1, 6, 8, WOOD if y % 2 else WOODL)
    for x0 in (-12, 10):
        g.fbox(x0, x0 + 2, 1, 12, 6, 8, WOODD)         # poteaux arrière
        for y in range(1, 10):                         # poteaux avant sucre d'orge
            g.fbox(x0, x0 + 2, y, y + 1, -8, -6, RED if y % 2 else WHITE)
    for row, y in enumerate((4, 7)):                   # étagères et potions
        g.fbox(-10, 10, y, y + 1, 3, 6, WOODD)
        for i, x in enumerate(range(-9, 9, 4)):
            g.fbox(x, x + 3, y + 1, y + 3, 4, 6, GOODS[(i + row) % len(GOODS)])
            if row:                                    # bouchon (rangée basse : l'étagère du dessus le remplace)
                g.fbox(x + 1, x + 2, y + 3, y + 4, 4, 5, WOODL)
    for i in range(8):                                 # auvent rayé en escalier, plus bas vers l'allée
        x, c = -12 + 3 * i, RED if i % 2 == 0 else WHITE
        for (z0, z1, y) in ((2, 8, 12), (-4, 2, 11), (-9, -4, 10)):
            g.fbox(x, x + 3, y, y + 1, z0, z1, c)
        g.fbox(x, x + 3, 9, 10, -9, -8, c)             # lambrequin festonné
        g.fbox(x + 1, x + 2, 8, 9, -9, -8, c)
    for x in (-10, 7):
        hanging_lantern(g, x, -7, 10)


def market_kiosk(g):
    # MARCHÉ : kiosque à toit pyramidal en tuiles violettes et dorées, gradins de gemmes, poteaux dorés, lanternes.
    counter(g, TEAL)
    for i, top in enumerate((3, 5, 7)):                # gradins de présentation au fond
        z0 = 1 + 2 * i
        g.fbox(-9, 9, 1, top, z0, 7, TEAL if i % 2 else PURPLE)
        for j, x in enumerate(range(-7, 8, 4)):        # gemmes posées sur chaque marche
            g.fbox(x, x + 2, top, top + 2, z0, z0 + 2, GOODS[(i + j) % len(GOODS)])
    for x0 in (-12, 10):                               # poteaux dorés à bagues
        for z0 in (-8, 6):
            g.fbox(x0, x0 + 2, 1, 10, z0, z0 + 2, YELLOW)
            for y in (3, 7):
                g.fbox(x0, x0 + 2, y, y + 1, z0, z0 + 2, GOLDD)
    for t in range(5):                                 # toit pyramidal : tuiles en damier d'un niveau à l'autre
        hx_, hz, y = 13 - 2 * t, 10 - 2 * t, 10 + t
        for x in range(-hx_, hx_, 2):
            g.fbox(x, x + 2, y, y + 1, -hz, hz, PURPLE if ((x + 13) // 2 + t) % 2 else YELLOW)
        g.fbox(-hx_, hx_, y, y + 1, -hz, -hz + 1, PURPLED)   # bord avant plus sombre
        g.fbox(-hx_, hx_, y, y + 1, hz - 1, hz, PURPLED)
    g.fbox(-1, 1, 15, 17, -1, 1, YELLOW)               # épi de faîtage et étoile
    g.fbox(-2, 2, 17, 18, -1, 1, GOLDL)
    g.fbox(-1, 1, 18, 19, -1, 1, GOLDL)
    g.fbox(-1, 1, 16, 19, -1, 1, GOLDL)
    for i in range(13):                                # lambrequin sous l'avant-toit
        x, c = -13 + 2 * i, TEAL if i % 2 == 0 else WHITE
        g.fbox(x, x + 2, 9, 10, -10, -9, c)
        g.fbox(x, x + 1, 8, 9, -10, -9, c)
    for x in (-12, 9):
        hanging_lantern(g, x, -11, 9)


def board_frame(g):
    # Cadre des classements autour du tableau (pièce Roblox 14 x 22, de y = 2 à 24, épaisse de 1 en z = 0).
    g.fbox(-11, 11, 0, 1, -3, 3, STONED)
    g.fbox(-11, 11, 1, 2, -3, 3, STONEM)
    g.fbox(-7, 7, 2, 24, 0, 2, WOODD)                  # dos du tableau
    for x0 in (-10, 7):                                # piliers à la couleur du classement, bagues or
        for y in range(2, 24):
            g.fbox(x0, x0 + 3, y, y + 1, -2, 2, GOLD if (y - 2) % 5 == 4 else ACCENT)
        for y in range(4, 23, 3):                      # ampoules de fête foraine côté avant
            g.fbox(x0 + 1, x0 + 2, y, y + 1, -3, -2, '000000', k=2)
    g.fbox(-11, 11, 24, 25, -3, 3, GOLDD)              # chapiteau
    g.fbox(-10, 10, 25, 26, -2, 2, GOLD)
    for x0 in (-10, 8):
        g.fbox(x0, x0 + 2, 26, 27, -2, 2, GOLDL)       # créneaux
    g.fbox(-3, 3, 26, 27, -2, 2, STONE)                # socle de l'icône


def flag_icon(g):
    # Drapeau d'arrivée à damier qui ondule, pour BEST DISTANCE.
    g.fbox(-5, -4, 0, 13, 0, 1, WHITE)                 # mât
    g.fbox(-6, -3, 13, 15, -1, 2, GOLD)                # pommeau
    for i in range(5):
        dy = (0, 1, 1, 0, -1)[i]                       # ondulation
        for j in range(3):
            x, y = -4 + 2 * i, 6 + dy + 2 * j
            g.fbox(x, x + 2, y, y + 2, 0, 1, BLACK if (i + j) % 2 == 0 else WHITE)


def coin_icon(g):
    # Grosse pièce dressée, étoile en relief des deux côtés, pour TOP EARNERS.
    g.fshape(lambda X, Y, Z: (X ** 2 + (Y - 6) ** 2 < 5.6 ** 2) & (np.abs(Z) < 1),
             lambda X, Y, Z: np.where(((X ** 2 + (Y - 6) ** 2) > 4.2 ** 2)[:, None], GOLDD, GOLD))
    for (z0, z1) in ((-2, -1), (1, 2)):
        g.fbox(-1, 1, 3, 9, z0, z1, GOLDL)
        g.fbox(-3, 3, 5, 7, z0, z1, GOLDL)


# nom -> (fonction, taille de grille en unités de 3 briques (x, y, z), couleurs de lueur)
PROPS = {
    'ShopStall': (shop_stall, (8, 5, 6), {2: hx('ffcf6a')}),
    'MarketKiosk': (market_kiosk, (10, 7, 8), {2: hx('ffcf6a')}),
    'BoardFrame': (board_frame, (8, 9, 2), {2: hx('fff1b8')}),
    'FlagIcon': (flag_icon, (4, 5, 2), None),
    'CoinIcon': (coin_icon, (4, 4, 2), None),
}

if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    name = next((a for a in argv if a in PROPS), 'MarketKiosk')
    fn, size, glow = PROPS[name]
    g = Grid(*size, R=3)
    fn(g)
    g.export(name, HERE, glow=glow)
