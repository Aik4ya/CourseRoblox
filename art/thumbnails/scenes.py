# Les miniatures de la page du jeu (IMP-231), en paysage et au carré.
#   blender -b --factory-startup --python art/thumbnails/scenes.py -- <scène> <large|carre> [échelle] [échantillons]
# puis : python art/thumbnails/compose.py <scène> <large|carre>   (ciel, contours, textes)
import os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from thumbkit import *
from hero15 import hero15
from themes import THEMES

args = sys.argv[sys.argv.index("--") + 1:]
name, shape = args[0], args[1]
scale = float(args[2]) if len(args) > 2 else 1
samples = int(args[3]) if len(args) > 3 else 160
wide = shape == "large"
SIZE = (int(1920 * scale), int(1080 * scale)) if wide else (int(1080 * scale), int(1080 * scale))
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "renders", f"{name}_{shape}")
rng = random.Random(7)
D, U = (0, -1, 0), (0, 1, 0)

RUN_LEGS = {-1: ((0, -.45, -1), (0, -1, .35)), 1: ((0, -.9, .5), (0, -.05, 1))}


UP = {-1: ((-.22, 1, -.05), (.12, 1, 0)), 1: ((.22, 1, -.05), (-.12, 1, 0))}  # bras levés, pour porter
STAND = {-1: ((-.12, -1, 0), (0, -1, 0)), 1: ((.12, -1, 0), (0, -1, 0))}


def poursuite():
    """Le Colosse incandescent (zone 3) fonce sur le joueur, qui fuit vers nous avec un bloc de lave."""
    world((255, 170, 120), .6)
    light('SUN', (-30, 50, -40), (0, 0, 0), 3.8, (1, .95, .85))
    light('AREA', (25, 30, 45), (0, 12, 0), 42000, (1, .45, .15), 25)
    light('AREA', (-12, 8, -24), (-6, 4, -8), 2600, (1, 1, 1), 8)
    ground((92, 66, 74), near=(0, 10), radius=110)
    lava = mat((255, 110, 20), 5)
    for k in range(34):
        x, z = rng.uniform(-70, 70), rng.uniform(-6, 90)
        boxes([(cf(x, .1, z, 0, rng.choice((0, 90))), (rng.uniform(4, 16), .5, 1.4), lava)], group="")
    hands, up = hero(cf(*((-5.9, .5, -9) if wide else (-4.3, .5, -9)), 0, 14, -5), UP, RUN_LEGS, "scream", 12)
    block("Volcano", up @ cf(0, 4.25, -.1, 4, 20, 3), 4.4 if wide else 3.8, group="hero")
    g = cf(8 if wide else 5.2, 0, 9, 0, -12 if wide else -6)
    guardian(3, g, cf(0, 1, 2, 10), look_at((2, 16.5, 8), (-10, 7, -26)), cf(-15, 15, -4, 35, 15, 14), cf(16, 5, -9, -10, 10, 0), glow=6)
    if wide: camera((-2, 3.6, -25), (1.2, 8.8, 6), 44, -3)
    else: camera((-1.5, 3.4, -28), (.6, 10.4, 6), 44, -3)
    return ("hero", "guardian")


def rarete():
    """Un Quetzastral Rainbow jaillit d'un bloc de la jungle."""
    world((150, 110, 255), .5)
    light('SUN', (-25, 50, -40), (0, 0, 0), 3.2, (1, .97, .95))
    light('AREA', (0, 16, 34), (0, 12, 0), 26000, (1, .3, .9), 22)
    light('AREA', (28, 20, 6), (0, 10, 4), 12000, (.2, .8, 1), 14)
    ground((86, 60, 170), near=(0, 6), radius=100)
    q = cf(5.5, .4, 5, 0, 30) if wide else cf(2.8, 1.4, 6, 0, 24)
    creature("StarQuetzal", q, 17.5, glow=3, group="pet",
             paint=lambda x, y, z, c: c if (min(c) > 200 or (c[0] > 200 and c[2] < 110)) else rainbow(y / 15 + abs(x) * .05 + z * .03))
    # bloc ouvert : panneaux en pétales, cœur lumineux
    b = cf(5.5, 0, 4) if wide else cf(2.8, 0, 4)
    wood, edge, gold = mat((110, 128, 92)), mat((70, 150, 60)), mat((255, 200, 50), 0, .25, .5)
    for k in range(4):
        p = b @ cf(0, .4, 0, 0, 90 * k + 45) @ cf(0, 0, -3, -74) @ Matrix.Translation((0, 2.6, 0))
        boxes([(p, (5.6, 5.2, .7), wood)] + [(p @ cf(x, y, -.1), s, edge) for x, y, s in ((0, 2.4, (5.8, .8, 1)), (0, -2.4, (5.8, .8, 1)), (-2.6, 0, (.8, 5, 1)), (2.6, 0, (.8, 5, 1)))], bevel=.1, group="pet")
    boxes([(b @ cf(0, .5, 0), (5.4, .8, 5.4), mat((255, 250, 190), 14))], bevel=.1)
    for k in range(26):  # maillons et éclats
        a = rng.uniform(0, 6.28); d = rng.uniform(6, 13)
        boxes([(b @ cf(math.cos(a) * d, rng.uniform(2, 17), math.sin(a) * d * .5, *[rng.uniform(0, 180) for _ in range(3)]), (rng.uniform(.4, 1.1),) * 3, rng.choice((gold, edge, mat((150, 155, 175)))))], bevel=.06)
    h = cf(-7.6, 0, -9, 0, -34) if wide else cf(-4.1, 0, -11, 0, -32)
    hero(h, {-1: ((-.7, .75, -.3), (-.1, 1, -.1)), 1: ((.7, .75, -.3), (.1, 1, -.1))}, {-1: ((-.3, -1, 0), (-.1, -1, 0)), 1: ((.3, -1, 0), (.1, -1, 0))}, "wow", -8, (14, 0, 0))
    light('AREA', (-4, 7, -24), (h.translation.x, 5, h.translation.z), 1500, (1, .93, .95), 7)
    if wide: camera((-2, 3, -25), (-.4, 8.2, 4), 43, 2)
    else: camera((-1, 3, -28), (-.2, 10.2, 4), 45, 2)
    return ("hero", "pet")


def niveaux():
    """Niveau 1 : un bloc. Niveau 20 : une tour."""
    world((190, 215, 255), .75)
    light('SUN', (-25, 50, -45), (0, 0, 0), 4, (1, .97, .92))
    light('AREA', (0, 18, 24), (0, 8, 0), 9000, (1, 1, 1), 20)
    light('AREA', (0, 7, -30), (0, 5, 0), 1300, (1, .94, .95), 16)
    ground((84, 180, 72), near=(0, 4), radius=100, bounce=False)
    dx = 7 if wide else 3.9
    h1 = cf(dx, 0, -7 if wide else -9, 0, 12)
    _, up = hero(h1, {-1: ((-.1, -.7, -.5), (.3, .1, -1)), 1: ((.1, -.7, -.5), (-.3, .1, -1))}, STAND, "sad", 4)
    block("Forest", up @ cf(0, -.15, -2, -4), 2.1, group="hero")
    h2 = cf(-dx, 0, -7 if wide else -9, 0, -8)
    _, up = hero(h2, UP, RUN_LEGS, "grin", 4, group="hero")
    zones = ["Ice", "Volcano", "Jungle", "Desert", "Snow", "Forest", "Highlands", "MountainForest", "Ruins", "Ash"]
    y, sway = 4.15, 0
    for k in range(10):
        s = 2.5
        sway = .5 * math.sin(k * 1.1)
        for side in (-1, 1) if k else (0,):
            block(zones[(k * 2 + (side > 0)) % 10], up @ cf(sway + side * s * .52, y, -.1, 0, 8 * math.sin(k * 2 + side), 3 * math.sin(k * 1.7)), s, group="hero")
        y += s * .98
    light('AREA', (-dx - 1, 8, -20), (-dx, 5, -8), 700, (1, .88, .86), 5)
    if wide: camera((0, 3, -27), (0, 7.6, 0), 45)
    else: camera((0, 3, -28), (0, 8, 0), 45)
    return ("hero",)


def trounoir():
    """L'hyperespace : le joueur plane vers la caisse venue de l'espace."""
    world((90, 60, 200), .5)
    light('SUN', (-30, 30, -40), (0, 0, 0), 3, (1, .95, 1))
    light('AREA', (6, 6, 16), (-6, 4, -6), 16000, (.9, .25, 1), 12)
    light('AREA', (-26, 4, -4), (-6, 4, -4), 9000, (.2, .7, 1), 10)
    hx, hy = (6, 7.4) if wide else (1.6, 9.4)
    hole = cf(hx, hy, 12, 10, 14, 0)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=64, ring_count=32, radius=7)
    o = bpy.context.object; o.matrix_world = B @ hole; o.data.materials.append(mat((0, 0, 0), 0, 1)); bpy.ops.object.shade_smooth(); o["group"] = ""
    for k, (R, w, c, g) in enumerate(((7.1, .3, (255, 190, 250), 4), (8, .5, (255, 70, 220), 2.6), (9.4, .45, (150, 50, 255), 2.6), (10.8, .32, (70, 80, 255), 2.6), (12.2, .2, (60, 190, 255), 2.6))):
        bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=w, major_segments=120, minor_segments=16)
        o = bpy.context.object; o.matrix_world = B @ hole @ cf(0, 0, -.7 * k, 5 * math.sin(k * 2), 5 * math.cos(k * 3)); o.data.materials.append(mat(c, g)); bpy.ops.object.shade_smooth(); o["group"] = ""
    for k in range(70):  # débris aspirés
        a = rng.uniform(0, 6.28); d = rng.uniform(9, 24)
        c = rng.choice((((190, 90, 255), 3), ((90, 210, 255), 3), ((86, 66, 140), 0), ((86, 66, 140), 0)))
        boxes([(hole @ cf(math.cos(a) * d, math.sin(a) * d, rng.uniform(-14, 4), *[rng.uniform(0, 180) for _ in range(3)]), (rng.uniform(.3, 1.3),) * 3, mat(*c))], bevel=.05)
    chest = cf(hx + 1.2, hy + .4, 3, 10, 24, 10) if wide else cf(hx + 1.6, hy + 1, 3, 10, 24, 10)
    model("src/shared/Run/PortalProps.luau", "Chest", chest @ cf(0, -2.4, 0), 5, glow=2.4, group="pet")
    h = cf(-5.4, 2, -12, 0, -24, -24) if wide else cf(-3.3, .2, -13, 0, -20, -22)
    hero(h, {-1: ((-1, .5, -.35), (-.5, 1, -.5)), 1: ((1, .35, -.2), (1, .5, -.4))}, {-1: ((-.45, -1, -.35), (-.1, -1, .7)), 1: ((.5, -1, .3), (.3, -.6, 1))}, "wow", 6, (8, 0, 6))
    light('AREA', (-12, 8, -24), (-6, 5, -9), 2600, (1, .95, 1), 8)
    if wide: camera((0, 3.5, -27), (0, 6.2, 4), 44, 4)
    else: camera((0, 3.5, -30), (-.6, 6.6, 4), 43, 4)
    return ("hero", "pet")


def sanctuaire():
    """Le sanctuaire plein : le joueur entouré de ses géants, sous une pluie de pièces."""
    world((170, 215, 255), .8)
    light('SUN', (-28, 50, -42), (0, 0, 0), 4, (1, .96, .88))
    light('AREA', (0, 24, 34), (0, 8, 4), 22000, (1, .95, .8), 26)
    ground((84, 180, 72), near=(0, 10), radius=110, bounce=False)
    light('AREA', (0, 7, -30), (0, 5, 0), 1300, (1, .94, .95), 16)
    if wide:
        pets = [("ForgeDragon", 12, 5, 13, 34), ("StarQuetzal", -11.5, 6, 14, -30), ("ForgottenColossus", 1.2, 17, 16, 6), ("Fragment", 6, -5.5, 3.8, 22), ("HollowGuardian", -5.6, -7, 3.2, -22), ("GeodeFrog", 9.8, -6.5, 3, 30), ("CrystalWolf", -10.4, -3.5, 5, -28)]
    else:
        pets = [("ForgeDragon", 7.6, 8, 12.5, 30), ("StarQuetzal", -7.6, 9, 14, -26), ("ForgottenColossus", .4, 20, 20, 4), ("Fragment", 5, -7, 3.2, 22), ("HollowGuardian", -4.8, -8, 2.9, -22)]
    for n, x, z, h, ry in pets:
        creature(n, cf(x, 0, z, 0, ry), h, group="pet", glow=2)
    hero(cf(0, 0, -8, 0, 4), {-1: ((-.8, .8, -.1), (-.2, 1, 0)), 1: ((.8, .8, -.1), (.2, 1, 0))}, {-1: ((-.35, -1, 0), (-.1, -1, 0)), 1: ((.35, -1, 0), (.1, -1, 0))}, "grin", -4, (6, 0, 0))
    for k in range(60):
        x, y, z = rng.uniform(-19, 19), rng.uniform(1, 21), rng.uniform(-11, 16)
        if abs(x) < 3.2 and z < 0 and y < 8: continue
        coin(cf(x, y, z, *[rng.uniform(0, 180) for _ in range(3)]), rng.uniform(.5, .9))
    for k in range(60):
        coin(cf(rng.uniform(-15, 15), .25, rng.uniform(-12, -3), 90 + rng.uniform(-14, 14), rng.uniform(-14, 14)), .8)
    if wide: camera((0, 5.2, -26), (0, 6.2, 2), 40)
    else: camera((0, 5.2, -28), (0, 7.6, 2), 42)
    return ("hero", "pet")


def hill(x, z, w, h, d, dirt, top):
    boxes([(cf(x, h / 2 - 2, z), (w, h, d), mat(dirt, 0, .8)), (cf(x, h - 1.4, z), (w + 1.6, 2.6, d + 1.6), mat(top, 0, .8))], bevel=.3, group="")


def course():
    """En pleine course dans la forêt, vu de dos : les mains du Gardien des racines se referment sur le joueur."""
    world((170, 215, 255), .75)
    light('SUN', (-34, 50, 20), (0, 0, -12), 4.2, (1, .95, .85)); light('AREA', (4, 12, 22), (0, 4, 0), 5200, (1, .97, .92), 14)
    track("Forest", 40, -420)
    tint = {"Mushrooms": ((230, 60, 60), (70, 140, 240)), "Bush": ((90, 200, 60), (60, 170, 70)), "Flowers": ((255, 230, 80), (255, 120, 170), (255, 255, 255))}
    def F(n, x, z, ry=0, s=.5):  # la couleur magenta des données est remplacée par une vraie teinte
        a = rng.choice(tint.get(n, ((90, 200, 60),)))
        prop("Forest", n, cf(x, 0, z, 0, ry), s, paint=lambda x, y, z, c: a if c[0] > 240 and c[1] < 20 and c[2] > 240 else c)
    _, up = hero(cf(0, .7, 0, 0, 6, 3), UP, RUN_LEGS, "scream", 12, (4, -146, 0))
    block("Forest", up @ cf(0, 4.3, -.1, 4, 162, -3), 3.8, group="hero")
    for z in range(-12, -62, -6): coin(cf(10, 2.4, z, 0, 18 + z * 3), 1.4)
    F("Log1", 20, -36); F("Boulder1", -20, -44, 180); F("Branch1", 10, -74); F("Log1", 0, -62); F("Thorn1", -10, -92); F("Log3", 0, -118); F("Boulder2", 20, -100)
    block("Forest", cf(-10, .4, -22, 0, 198), 6.4, group="pet"); block("Forest", cf(0, .4, -84, 0, 170), 6.4)
    F("RootArch", 0, -150, 0, 1.0)
    trees = ("TreeRoundA", "TreeTall", "TreeRoundB", "TreeMagicPink", "TreeMagicPurple")
    for s in (-1, 1):
        for k in range(16): F(trees[(k * 2 + (s > 0)) % 5], s * (39 + rng.uniform(0, 10)), -16 - k * 19, rng.choice((0, 90, 180)), 1.15)
        for k in range(16): F(rng.choice(("Mushrooms", "Bush", "Flowers", "Rock", "Stump")), s * rng.uniform(30, 35), -4 - k * 11, rng.uniform(0, 360), 1)
        for k in range(9): hill(s * rng.uniform(78, 120), -40 - k * 44, 60, rng.choice((20, 28, 36, 44)), 44, (150, 95, 55), (100, 215, 50))
    g = cf(0, 0, 0)
    guardian(1, g, cf(0, 0, 6), cf(0, 30, 40), cf(-10 if wide else -7, 3.8, 3.5, 20, -24, -18), cf(10 if wide else 7, 3.8, 3.5, 20, 24, 18), glow=5)
    if wide: camera((0, 8.2, 17.5), (0, 5.6, -8), 48, -3)
    else: camera((0, 8.2, 17.5), (0, 5.8, -8), 50, -3)
    return ("hero", "guardian", "pet")


def saut():
    """Montagnes enneigées : le joueur saute un tronc gelé, le Yéti des avalanches sur les talons."""
    world((150, 190, 255), .65)
    light('SUN', (-30, 46, -40), (0, 0, 0), 3.4, (1, .96, .92)); light('AREA', (26, 26, 44), (0, 12, 0), 34000, (.35, .65, 1), 25); light('AREA', (-12, 8, -26), (-5, 6, -9), 2200, (1, .98, .95), 8)
    track("SnowMountains", -60, 260)
    S = lambda n, x, z, ry=0, s=.5, **k: prop("SnowMountains", n, cf(x, 0, z, 0, ry), s, **k)
    hx = -5.6 if wide else -3.2
    _, up = hero(cf(hx, 2.2, -9, 0, 12, -6), UP, {-1: ((-.25, -.15, -1), (-.1, -.75, -.5)), 1: ((.25, -.75, .6), (.1, -.1, 1))}, "scream", 10, (4, 0, 0))
    block("Snow", up @ cf(0, 4.3, -.1, 4, 18, 3), 3.5, group="hero")
    S("SnowLog1_1", hx - .6, -6.5, 0, .4)
    g = cf(8 if wide else 4, 0, 9, 0, -12 if wide else -6)
    guardian(7, g, cf(0, 1, 2, 10), look_at((2, 16.5, 8), (-10, 7, -26)), cf(-15, 16, -4, 35, 15, 14), cf(16, 5, -9, -10, 10, 0), glow=4)
    for s in (-1, 1):
        for k in range(9): S(f"SnPine{k % 3 + 1}", s * (40 + rng.uniform(0, 14)), 14 + k * 17, rng.choice((0, 90, 180)), .9)
        for k in range(5): S(f"SnFar{k + 2}", s * (62 + 14 * k), 90 + k * 22, 0, 1.7)
    snow = mat((244, 250, 255), 0, .8)
    for k in range(150):  # poudreuse soulevée
        a, d = rng.uniform(0, 6.28), rng.uniform(6, 26); q = rng.uniform(.25, 1.1)
        boxes([(cf((8 if wide else 4) + math.cos(a) * d, rng.uniform(.2, 7) * rng.random(), 4 + math.sin(a) * d * .7, *[rng.uniform(0, 180) for _ in range(3)]), (q, q, q), snow)], bevel=.06)
    if wide: camera((-2, 3.4, -25), (1.2, 8.8, 6), 44, -3)
    else: camera((-1.5, 3.2, -28), (.6, 10, 6), 44, -3)
    return ("hero", "guardian")


def lave():
    """Terres volcaniques, vu de dos et d'en bas : grand saut au-dessus de la lave, sous les météores."""
    world((255, 170, 120), .6)
    light('SUN', (-30, 46, 24), (0, 0, -14), 3.6, (1, .9, .78)); light('AREA', (0, 1.2, -9), (0, 12, -2), 9000, (1, .42, .1), 22); light('AREA', (6, 12, 20), (0, 7, 0), 3600, (1, .95, .9), 12)
    track("Volcano", 40, 6); track("Volcano", -26, -420)
    boxes([(cf(0, -1.6, -10), (400, 1, 40), mat((255, 84, 8), 1.7))], group="ground")
    dark = mat((58, 46, 52), 0, .8)
    for k in range(60): boxes([(cf(rng.uniform(-60, 60), -1.1, rng.uniform(-24, 4), 0, rng.uniform(0, 90)), (rng.uniform(.6, 3), .5, rng.uniform(.6, 3)), dark)], bevel=.1)
    for s in (-1, 0, 1): boxes([(cf(s * 20 + rng.uniform(-6, 6), -1, -10 + s * 4), (6, 1.6, 5), dark)], bevel=.3)
    P = lambda n, x, z, ry=0, s=.5, y=0, **k: prop("Volcano", n, cf(x, y, z, 0, ry), s, **k)
    _, up = hero(cf(-.5, 3.4, 2, 0, -8, -7), UP, {-1: ((-.3, -.1, -1), (-.1, -.8, -.4)), 1: ((.3, -.8, .7), (.1, -.05, 1))}, "scream", 8, (2, 152, 0))
    block("Volcano", up @ cf(0, 4.3, -.1, 4, 160, 3), 3.8, group="hero")
    for k in range(9): coin(cf(9, 8.6 - .13 * (k - 1.5) ** 2, -8 - k * 4.5, 0, 20 + k * 12), 1.3)
    block("Volcano", cf(-10, .3, -38, 0, 200), 7, group="pet")
    P("BasaltPillar", 20, -56); P("LavaFlow3", -10, -90); P("Ledge2", 15, -84); P("BasaltPillar", 10, -120); P("LavaArch", 0, -150, 0, 1)
    P("DragonSkull", -50, -70, 0, 1); P("MiniVolcano1", 60, -110, 0, 1.3); P("MiniVolcano2", -86, -190, 0, 2.2); P("MiniVolcano3", 30, -330, 0, 4)
    for s in (-1, 1):
        for k in range(12): P(rng.choice(("CharredTree", "ObsidianSpire", "CharredTree", "BasaltRock")), s * rng.uniform(32, 46), -34 - k * 15, rng.uniform(0, 360), 1.2)
        for k in range(7): hill(s * rng.uniform(95, 130), -70 - k * 48, 64, rng.choice((22, 32, 44)), 48, (98, 46, 38), (72, 60, 66))
    for x, y, z, r in ((-17, 17, -26, .62), (15, 21, -46, .6), (-34, 30, -90, 1), (36, 32, -110, 1)):  # météores et leur traînée
        P("MeteorRock", x, z, 30, r, y, glow=5)
        boxes([(cf(x + .8 * r, y + 5 * r, z - 3, 20, 30, -28), (11 * r,) * 3, mat((255, 120, 20), 4))], bevel=.3)
        for k in range(1, 6): boxes([(cf(x + k * 1.9 * r, y + 4 * r + k * 3.6 * r, z, 0, 0, -28), (4.6 * r * (1 - k * .15),) * 3, mat((255, 150 - k * 14, 30), 4 - k * .5))], bevel=.15)
    hx = 11 if wide else 6.6  # les mains du Colosse jaillissent de la lave
    guardian(3, cf(), cf(0, -26, -42), cf(0, -140, -30), cf(-hx, 4.2, -5, 62, -20, -12), cf(hx, 2.4, -3, 58, 20, 12), glow=6, arms_only=True)
    if wide: camera((0, 4.4, 18.5), (0, 7.4, -10), 50, 4)
    else: camera((0, 4, 18.5), (0, 7.6, -10), 52, 4)
    return ("hero", "guardian", "pet")


def perso():
    """Essai du personnage : face, trois quarts, dos."""
    world((200, 215, 255), .8); light('SUN', (-25, 50, -45), (0, 0, 0), 4, (1, .97, .92)); ground((84, 180, 72), near=(0, 4), radius=40)
    for x, ry, f in ((7.5, 0, "grin"), (2.6, 35, "scream"), (-2.6, -20, "wow"), (-7.5, 180, "sad")): hero(cf(x, 0, 0, 0, ry), STAND, STAND, f)
    camera((0, 4, -17), (0, 3, 0), 28)
    return ()


# Scène « fuite » : poses calculées par moindres carrés sur environ 130 points de miniature.png, puis tête, pied gauche et roulis des bras retouchés.
FUITE = dict(
    hero=(-4.93, -.121, -6.95, -13.04, 7.76, -1.787), lean=-14.09, face=(-8.347, .623, 1.582),
    arms={1: ((.49, .829, -.471), (.024, .223, -.02)), -1: ((-.329, .641, .216), (-.141, .783, -.256))},
    legs={1: ((.133, -.557, .243), (.165, -.45, .191)), -1: ((-.278, -.266, -.858), (.044, -.791, -.427))},
    feet={1: (-6, 16, 6), -1: (44.34, 2.493, .01)},
    rig=dict(sx=1.154, sy=1.988, uw=.82, ul=.952, fw=.74, fl=.589, hw=.748, hl=.553, tw=.929, tl=.846, lw=.92, ll=.952, head=1.045, hy=2.83, ru=(-13, -10), ra=(-13, -10), rl=(-2.438, -.478)),
    block=(-4.204, 5.465, -9.573, -5.514, 37.555, -2.021), head=(8.567, 11.425, 32.731, -6.224, 11.022, 3.92),
    body=(3.71, -3.454, 59.87, 25.855, -.186, 3.225), fore=(25.587, 3.813, 40.821, 8.519, -19.982, 323.91), upper=(18.018, .496, 53.958, 9.897, -14.686, 314.181), shoulder=(-6.994, 3.268, 52.521, 186.028, -101.183, -173.731))


def fuite(zone):
    """Référence de style du propriétaire (Illustrations/miniature.png) : le gardien de la zone derrière, l'explorateur souriant devant."""
    t = THEMES[zone]; rim = t["rim"]; key = t.get("key", 1); F = FUITE
    eye = V((0, 1.3, -30)); tilt = math.radians(8.3)
    world(tuple(int(205 + 50 * c) for c in rim), .5 * key)
    light('SUN', (-10, 48, -42), (0, 0, 0), 2 * key, (1, .95, .92))
    shift, small = (Matrix.Identity(4), Matrix.Identity(4)) if wide else (cf(-2.4), cf(-2.95, -.8, -7, s=.8) @ cf(4.9, .8, 7))  # au carré, les deux sujets se rapprochent
    near = lambda k: Matrix.Translation(eye) @ Matrix.Scale(k, 4) @ Matrix.Translation(-eye)  # change la distance, pas l'image
    floor = cf(0, -.95, -8, .5, 0, .4)  # la pente du sol de la référence
    ground(t["ground"], near=(0, 10), radius=110, place=floor)
    lava = mat(t["strip"], 5)
    for k in range(40):
        x, z = rng.uniform(-70, 70), rng.uniform(-9, 80)
        boxes([(cf(x, .1, z, 0, rng.choice((0, 90))), (rng.uniform(4, 16), .5, 1.1), lava)], floor, group="")
    h = small @ cf(*F["hero"]); hero15(h, F["arms"], F["legs"], F["lean"], F["face"], F["feet"], rig=F["rig"])
    tip = t.get("tip")
    block(t["block"], small @ near(1.04) @ cf(*F["block"]) @ Matrix.Diagonal((1.333, 1, 1.333, 1)), 2.478, group="hero", paint=lambda x, y, z, c: tip if tip and y > 2.25 else (255, 236, 18) if c == (230, 175, 50) else c)
    at = h.translation
    light('AREA', (at.x + 7.2, 3, at.z + 4.6), (at.x, 4, at.z), 480, rim, 4)
    light('AREA', (at.x + 1, 4.5, -20), (at.x, 5, at.z), 880 * (2 - key), (1, .98, .97), 5)
    light('AREA', (25, 30, 80), (0, 12, 35), 9000, rim, 25)
    light('AREA', (2, 14, 5), (8, 12, 33), 880 * key, (1, .95, .95), 9)
    light('AREA', (0, 1, 43), (0, 3, 60), 3000, rim, 8)
    light('AREA', (3, 9, 12), (3, -1, 4), 6500, tuple(.25 + .75 * c for c in rim), 12)
    m = {k: cf(*F[k]) for k in ("head", "body", "fore", "upper", "shoulder")}
    guardian(zone, shift, m["body"] @ cf(0, -8, -33), m["head"] @ Matrix.Diagonal((1.07, .913, 1.182, 1)), cf(-10, -16, 45), m["fore"] @ cf(0, 0, -10), glow=7.5,
             fix={"RightForearm": m["fore"], "RightUpperArm": m["upper"], "LeftShoulder": m["shoulder"] @ cf(0, -.85, 0) @ Matrix.Diagonal((1, 1.3, 1, 1))}, dim=t.get("dim", (.7, .7, .7)))
    camera(eye, eye + V((0, math.sin(tilt), math.cos(tilt))), 25, -4.5)
    return ("hero", "guardian")


reset()
groups = fuite(int(name[5:])) if name.startswith("fuite") else globals()[name]()  # fuite3 = zone 3
render(OUT, SIZE, samples, groups)
