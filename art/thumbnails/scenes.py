# Les miniatures de la page du jeu (IMP-231), en paysage et au carré.
#   blender -b --factory-startup --python art/thumbnails/scenes.py -- <scène> <large|carre> [échelle] [échantillons]
# puis : python art/thumbnails/compose.py <scène> <large|carre>   (ciel, contours, textes)
import os, re, sys, random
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
    block("Volcano", up @ cf(0, 4.25, -.1, 4, 20, 3), 3.9 if wide else 3.5, group="hero")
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
    block("Forest", up @ cf(0, -.55, -2, -4), 2.1, group="hero")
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
        prop("Forest", n, cf(x, 0, z, 0, ry), s, paint=lambda x, y, z, c: a if c == (255, 110, 160) else c)
    _, up = hero(cf(0, .7, 0, 0, 6, 3), UP, RUN_LEGS, "scream", 12, (4, -146, 0))
    block("Forest", up @ cf(0, 4.3, -.1, 4, 162, -3), 3.5, group="hero")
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
    _, up = hero(cf(hx, 1.1, -9, 0, 12, -6), UP, {-1: ((-.25, -.15, -1), (-.1, -.75, -.5)), 1: ((.25, -.75, .6), (.1, -.1, 1))}, "scream", 10, (4, 0, 0))
    block("Snow", up @ cf(0, 4.3, -.1, 4, 18, 3), 2.9, group="hero")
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
    _, up = hero(cf(-.5, 2.6, 2, 0, -8, -7), UP, {-1: ((-.3, -.1, -1), (-.1, -.8, -.4)), 1: ((.3, -.8, .7), (.1, -.05, 1))}, "scream", 8, (2, 152, 0))
    block("Volcano", up @ cf(0, 4.3, -.1, 4, 160, 3), 3.5, group="hero")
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


def sphere(place, r, m, group="", seg=48):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=seg // 2, radius=r)
    o = bpy.context.object; o.matrix_world = B @ place; o.data.materials.append(m); bpy.ops.object.shade_smooth(); o["group"] = group
    return o


def selfie():
    """Selfie en pleine poursuite : grand sourire, le Crapaud-idole ouvre la gueule juste derrière."""
    world((170, 225, 200), .7)
    light('SUN', (-24, 46, -44), (0, 0, 0), 3.6, (1, .95, .85)); light('AREA', (-4, 8, -24), (-3, 5, -12), 900, (1, .96, .94), 6); light('AREA', (24, 26, 44), (0, 12, 0), 26000, (1, .8, .35), 24)
    track("AncientJungle", -60, 260)
    J = lambda n, x, z, ry=0, s=.5, **k: prop("AncientJungle", n, cf(x, 0, z, 0, ry), s, **k)
    for s in (-1, 1):
        for k in range(9): J(f"AjTree{k % 3 + 1}", s * (42 + rng.uniform(0, 12)), 16 + k * 18, rng.choice((0, 90, 180)), 1.1)
        for k in range(10): J(rng.choice(("AjPlant1", "AjBush1", "AjBush2", "AjPlant3")), s * rng.uniform(29, 36), k * 10, rng.uniform(0, 360), 1)
    J("AjTemple1", 0, 150, 0, 1.6)
    # le bras tendu vers l'objectif tient le téléphone, hors champ
    x = -3.4 if wide else -1.7
    hero(cf(x, .9, -13.5, 0, 10 if wide else 6, -9), {-1: ((.0, .1, -1), (.12, .5, -1)), 1: ((.9, .25, -.3), (.35, 1, -.2))}, RUN_LEGS, "grin", 4, (5, 4, 7))
    g = cf(6.5 if wide else 3.2, 0, 8, 0, -10 if wide else -5)
    guardian(10, g, cf(0, 1, 2, 8), look_at((1, 15, 6), (-6, 8, -26)), cf(-16, 13, 8, 40, 15, 14), cf(16, 11, 7, 40, -12, -14), glow=5)
    if wide: camera((-1.4, 7.6, -21.5), (.6, 7.4, 0), 62, -9)
    else: camera((-.6, 7.6, -22), (.4, 7.9, 0), 64, -9)
    return ("hero", "guardian")


def gueule():
    """Vu du fond de la gueule du gardien : le joueur détale vers la lumière, entre les crocs."""
    world((150, 200, 255), .55)
    light('SUN', (-20, 46, 14), (0, 0, -20), 4, (1, .95, .85)); light('AREA', (0, 6, 14), (0, 4, -4), 2300, (1, .94, .9), 8); light('POINT', (0, 8, 11), (0, 0, 0), 700, (1, .6, .55))
    track("Desert", -2, -420)
    D_ = lambda n, x, z, ry=0, s=1, **k: prop("Desert", n, cf(x, 0, z, 0, ry), s, **k)
    flesh, deep, gum, tooth = mat((196, 46, 62), 0, .3), mat((120, 20, 38), 0, .4), mat((232, 92, 104), 0, .3), mat((255, 246, 222), 0, .25)
    w = 11 if wide else 7.2; top = 12.4 if wide else 14
    it = []
    for k in range(6):  # anneaux du palais, de plus en plus près de nous
        z = 2 + k * 3.2; q = w + .5 + k * .35; m = flesh if k % 2 else deep
        it += [(cf(0, top + 1.8 + k * .25, z), (2 * q + 6, 3.4, 3.3), m), (cf(-q - 2, top / 2, z), (4, top + 6, 3.3), m), (cf(q + 2, top / 2, z), (4, top + 6, 3.3), m), (cf(0, -2 - k * .12, z), (2 * q + 6, 3.4, 3.3), m)]
        for s in (-1, 1): it.append((cf(s * q, top - .4, z, 0, 0, 45), (4.4, 4.4, 3.2), m))
    boxes(it, bevel=.5, segments=4, group="guardian")
    tongue = []
    for k in range(8): tongue.append((cf(.5 * math.sin(k * .8), .3 + .5 * math.sin(k * .55), -1.5 + k * 2.6, 6 * math.cos(k * .55)), ((5.4 if wide else 4.2) + .2 * k, 1.4, 2.9), mat((240, 112, 136), 0, .22)))
    boxes(tongue, bevel=.55, segments=5, group="guardian")
    teeth = []
    n = 7 if wide else 5
    for k in range(n):
        x = -w + (k + .5) * 2 * w / n; edge = abs(x) / w; long = 4.6 if k in (1, n - 2) else 2.6 + .6 * edge
        teeth.append((cf(x, top - long / 2 + .4, .4, 0, 0, 4 * math.sin(k * 3)), (2 * w / n * .84, long, 1.9), tooth))
        long = 3.8 if k in (0, n - 1) else 2.1 + 1.1 * edge
        teeth.append((cf(x, long / 2 - .5, .6, 0, 0, 5 * math.sin(k * 2 + 1)), (2 * w / n * .8, long, 1.8), tooth))
    boxes(teeth, bevel=.4, segments=5, group="guardian")
    boxes([(cf(0, top + .9, 1), (2 * w + 3, 1.7, 2.8), gum), (cf(0, -.7, 1.2), (2 * w + 3, 1.5, 2.8), gum)], bevel=.5, segments=4, group="guardian")
    _, up = hero(cf(.2, 1.1, -3.6, 0, 4, 5), UP, RUN_LEGS, "scream", 12, (4, 152, 0))
    block("Desert", up @ cf(0, 4.2, -.1, 4, 166, 4), 3, group="hero")
    for z in range(-14, -70, -6): coin(cf(10, 2.3, z, 0, 18 + z * 3), 1.3)
    names = ("Cactus", "PalmTree", "SandRock")
    text = open(os.path.join(ROOT, "src/shared/Run/Biomes/DesertProps.luau"), encoding="utf8").read(); have = re.findall(r'Name = "(\w+)"', text)
    pool = [h for h in have if re.match("Cact|Palm|Dune|SandRock|Saguaro", h)] or have[:6]
    for s in (-1, 1):
        for k in range(10): D_(rng.choice(pool), s * rng.uniform(31, 46), -20 - k * 16, rng.choice((0, 90, 180)), 1)
        for k in range(8): hill(s * rng.uniform(80, 116), -60 - k * 46, 62, rng.choice((18, 28, 38)), 46, (224, 150, 84), (246, 196, 118))
    if wide: camera((0, 5.8, 15.5), (0, 6.3, -8), 47, 3)
    else: camera((0, 6.4, 16), (0, 7, -8), 50, 3)
    return ("hero",)


def dedans():
    """Vu depuis l'intérieur d'un bloc scellé : le couvercle vient de sauter, le joueur se penche, éclairé par la créature."""
    world((170, 215, 255), .8)
    # repère : on est au fond du bloc, on regarde vers le ciel (+Y)
    W = 8.4 if wide else 5; D2 = 4.7 if wide else 5; H = 9
    wood, dark, trim, metal = mat((128, 84, 46), 0, .55), mat((84, 54, 32), 0, .6), mat((92, 190, 70), 0, .5), mat((150, 156, 176), 0, .3, .5)
    it = []
    for s in (-1, 1):
        n = 6
        for k in range(n):
            x = -W + (k + .5) * 2 * W / n; it.append((cf(x, H / 2, s * (D2 + .5)), (2 * W / n - .12, H, 1), wood if k % 2 else dark))
            z = -D2 + (k + .5) * 2 * D2 / n; it.append((cf(s * (W + .5), H / 2, z), (1, H, 2 * D2 / n - .12), dark if k % 2 else wood))
        it += [(cf(0, H, s * (D2 + .7)), (2 * W + 3.4, 1.5, 1.8), trim), (cf(s * (W + .7), H, 0), (1.8, 1.5, 2 * D2 + 3), trim)]
        it += [(cf(0, H * .55, s * (D2 - .1)), (2 * W, .8, .5), metal), (cf(s * (W - .1), H * .55, 0), (.5, .8, 2 * D2), metal)]
    boxes(it, bevel=.14, group="ground")
    # le joueur se penche au bord du haut de l'image, tête vers nous
    hy = H + 3.2
    h = Matrix.Translation((0, hy, 1.1 if wide else 1.6)) @ Matrix.Rotation(math.radians(-84), 4, 'X') @ Matrix.Rotation(math.radians(-8), 4, 'Z') @ cf(0, -4.65 * 2.65, 0, s=2.02)
    hero(h, {-1: ((-1, .1, -.35), (-.55, 1, -.5)), 1: ((1, .1, -.35), (.55, 1, -.5))}, STAND, "wow", 0, (-4, 0, 0))
    for k in range(4): light('AREA', (((-1, 1, -1, 1)[k]) * W * .9, H - 2, (-1, -1, 1, 1)[k] * D2 * .8), (0, hy, 0), 160, ((1, .4, .8), (1, .85, .3), (.4, 1, .6), (.4, .6, 1))[k], 4)
    light('AREA', (0, 1, 3), (0, hy, 0), 1250, (1, .93, .86), 4); light('SUN', (-12, 50, -14), (0, 0, 0), 2.6)
    # nos petites pattes, qui se tendent vers lui
    fur, pad = mat((255, 176, 84), 0, .5), mat((255, 138, 160), 0, .4)
    for s in (-1, 1):
        a = look_at((s * 3.5, 4.4, 3.1), (s * 2.6, 12, 1.4), (0, 0, 1)) @ Matrix.Scale(.62, 4)
        boxes([(a, (1.5, 1.5, 4.4), fur), (a @ cf(0, 0, -2.5), (2, 1.8, 1.5), mat((255, 236, 205), 0, .5))] + [(a @ cf(x, 0, -3.5), (.52, 1.1, .7), mat((255, 236, 205), 0, .5)) for x in (-.66, 0, .66)]
              + [(a @ cf(0, -.95, -2.5), (1, .2, .9), pad)], bevel=.18, segments=4, group="pet")
    for k in range(40):  # éclats de l'ouverture
        a, d = rng.uniform(0, 6.28), rng.uniform(4.3, 7); c = rainbow(k / 40)
        boxes([(cf(math.cos(a) * d * (1.3 if wide else 1), rng.uniform(5, 15), math.sin(a) * d, *[rng.uniform(0, 180) for _ in range(3)]), (rng.uniform(.15, .5),) * 3, mat(c, 2))], bevel=.04)
    camera((0, -2.2 if wide else -1.8, 0), (0, 20, .01), 60 if wide else 62, 5)
    return ("hero", "pet")


def corde():
    """Duel : le joueur s'accroche à son bloc, la langue du Crapaud-idole tire de l'autre côté."""
    world((255, 220, 150), .7)
    light('SUN', (-24, 46, -44), (0, 0, 0), 3.8, (1, .95, .85)); light('AREA', (24, 26, 40), (0, 10, 0), 24000, (1, .6, .3), 22); light('AREA', (-12, 8, -22), (-7, 4, -6), 1500, (1, .95, .92), 7)
    ground((214, 160, 84), near=(0, 6), radius=100, bounce=False)
    g = cf(12.5 if wide else 7.4, 0, 8, 0, 40)
    tip = V((-.6, 4.4, -6)) if wide else V((1.6, 4.2, -8))
    hx = -6.4 if wide else -3.9  # les deux mains serrent l'arête avant du bloc
    guardian(10, cf(13 if wide else 8, 0, 14, 0, 16), cf(0, 1, 2, 8), look_at((0, 14, 4), (-13, 5, -16)), cf(-13, 3.2, -9, 0, 14, 8), cf(13, 3.2, -9, 0, -10, -8), glow=5)
    mouth = cf(13 if wide else 8, 0, 14, 0, 16) @ V((-1.6, 10.6, 0))
    pink = mat((255, 120, 160), 0, .2); tongue = []
    N = 16
    P = [mouth.lerp(tip, k / N) + V((0, -1.1 * math.sin(math.pi * k / N), 0)) for k in range(N + 1)]
    for k in range(N): tongue.append((look_at((P[k] + P[k + 1]) / 2, P[k + 1]), (2.6 - .05 * k, 1.1, (P[k + 1] - P[k]).length + .5), pink))
    boxes(tongue, bevel=.4, segments=5, group="guardian")
    c = cf(tip.x - 2.2, tip.y, tip.z, 4, 24, 8)
    block("Jungle", c @ cf(0, -2, 0), 4.2, group="pet")
    boxes([(c @ cf(2.3, 0, 0), (.9, 3.4, 3.4), pink), (c @ cf(.6, 0, -2.4), (3.6, 1.4, .7), pink), (c @ cf(.6, 0, 2.4), (3.6, 1.4, .7), pink)], bevel=.3, segments=5, group="pet")
    h = look_at((hx, .2, tip.z - 1.2), (tip.x, .2, tip.z + .4))
    hero(h, {-1: ((-.05, -.12, -1), (.2, -.12, -1)), 1: ((.05, -.12, -1), (-.2, -.12, -1))}, {-1: ((-.2, -.75, -1), (0, -1, -.3)), 1: ((.2, -.75, -1), (0, -1, -.3))}, "rage", -26, (8, 62, 0))
    for k in range(26):
        boxes([(cf(hx + rng.uniform(-.5, 4), rng.uniform(.2, 2.4), tip.z + rng.uniform(-3, 2), *[rng.uniform(0, 180) for _ in range(3)]), (rng.uniform(.25, .8),) * 3, mat((240, 206, 140), 0, .8))], bevel=.06)
    if wide: camera((-1, 3.4, -25), (0, 7.4, 4), 42, 4)
    else: camera((-.4, 3.4, -28), (.6, 8.4, 4), 43, 4)
    return ("hero", "guardian", "pet")


def planete():
    """Une planète miniature : toutes les zones en rond, le joueur court dessus, le Colosse surgit de derrière."""
    world((170, 160, 255), .6)
    light('SUN', (-30, 40, -44), (0, 0, 0), 3.8, (1, .96, .9)); light('AREA', (34, 10, 26), (0, 0, 0), 30000, (.8, .35, 1), 20)
    R_ = 8.2; C = V((-2.5, -2.7, 4)) if wide else V((-1, -1.6, 4))
    zones = [("Forest", (116, 208, 70)), ("Desert", (244, 200, 120)), ("Volcano", (84, 66, 70)), ("Snow", (236, 246, 255)), ("Ice", (130, 206, 245)), ("Jungle", (46, 150, 80))]
    # sphère en cubes, colorée par secteur
    cubes = []; s = .96; n = int(R_ / s) + 1
    for i in range(-n, n + 1):
        for j in range(-n, n + 1):
            for k in range(-n, n + 1):
                p = V((i, j, k)) * s; d = p.length
                if R_ - 1.5 < d <= R_:
                    a = (math.atan2(p.x, p.y) / (2 * math.pi) + .5 + 1 / 12) % 1; z = int(a * 6) % 6; col = zones[(z + 3) % 6][1]
                    if abs(p.z) < 1.3: col = (236, 210, 158)
                    cubes.append((Matrix.Translation(p), (s, s, s), mat(col if (i + j + k) % 2 else tuple(int(c * .93) for c in col), 0, .7)))
    boxes(cubes, Matrix.Translation(C), bevel=.07, group="planet")

    def on(angle, z, h=0):  # 0 = sommet, positif vers la gauche de l'écran ; pieds sur la planète
        a = math.radians(angle); u = V((math.sin(a), math.cos(a), 0)); r = math.sqrt(max(1, R_ ** 2 - z ** 2)) + h
        m = look_at((0, 0, 0), (0, 0, -1), u); m.translation = C + u * r + V((0, 0, z)); return m
    P = lambda b, n, a, z, h, ry=0: model(f"src/shared/Run/Biomes/{b}Props.luau", n, on(a, z, -.4) @ cf(0, 0, 0, 0, ry), h, bevel=.05, group="planet")
    for n_, a, z, h in (("TreeRoundA", 8, 2, 3.8), ("TreeMagicPink", 24, -3, 3.6), ("TreeTall", 30, 3, 4.6), ("Mushrooms", 8, -5, 1.6), ("Flowers", -8, -5.4, 1)): P("Forest", n_, a, z, h)
    for n_, a, z, h in (("MiniVolcano1", 128, -3, 4.4), ("ObsidianSpire", 102, -4, 2.8), ("CharredTree", 146, -4.4, 2.2)): P("Volcano", n_, a, z, h)
    for n_, a, z, h in (("SnPine1", 180, -3.6, 4), ("SnPine2", 204, -2.6, 4.6), ("SnPine3", 162, -2, 3.6)): P("SnowMountains", n_, a, z, h)
    for n_, a, z, h in (("AjTree1", -62, -4, 4), ("AjTemple1", -78, -2.6, 4.4), ("AjTree2", -92, -4, 3.6)): P("AncientJungle", n_, a, z, h)
    d = re.findall(r'Name = "(\w+)"', open(os.path.join(ROOT, "src/shared/Run/Biomes/DesertProps.luau"), encoding="utf8").read())
    for k, n_ in enumerate([v for v in d if re.match("Cact|Palm|Pyram|Saguaro", v)][:4]): P("Desert", n_, 52 + k * 15, -4 + (k % 2) * 2, 3.6)
    for k in range(5): boxes([(on(-118 - k * 8, -4 + (k % 3) * 1.6, 1) @ cf(0, 0, 0, 0, 30 * k, 8 - k * 5), (1, 3 + k % 3, 1), mat((170, 230, 255), .5, .1))], bevel=.1, group="planet")
    h = on(-14, -1.2) @ cf(0, .1, 0, 0, -40, 0)
    _, up = hero(h @ Matrix.Scale(1.08, 4), UP, RUN_LEGS, "scream", 14, (2, 18, 0))
    block("Volcano", up @ cf(0, 4.2, -.1, 4, 30, 3), 2.8, group="hero")
    light('AREA', h.translation + V((2, 5, -14)), h.translation + V((0, 4, 0)), 1500, (1, .94, .9), 6)
    for k in range(5): coin(on(-40 - k * 10, -1.2, 1.8) @ cf(0, 0, 0, 0, 60), .75, group="")
    # le gardien se hisse derrière la planète
    g = cf(8.5, -1, 9, 0, -16, 0, .72) if wide else cf(5, 2, 10, 0, -12, 0, .66)
    guardian(3, g, cf(0, -4, 2, 8), look_at((0, 17, 4), (-12, 11, -26)), cf(-13, 1.5, 8, 10, 24, 10), cf(17, 15, 10, 40, -10, -14), glow=6)
    for k in range(60):
        a, d_ = rng.uniform(0, 6.28), rng.uniform(13, 30); c = rng.choice(((190, 120, 255), (120, 200, 255), (110, 90, 160)))
        boxes([(cf(math.cos(a) * d_, 2 + math.sin(a) * d_ * .7, rng.uniform(4, 22), *[rng.uniform(0, 180) for _ in range(3)]), (rng.uniform(.2, .9),) * 3, mat(c, 1.4))], bevel=.05)
    if wide: camera((0, 5, -30), (0, 5.4, 4), 42, -3)
    else: camera((0, 5, -32), (0, 5.8, 4), 44, -3)
    return ("hero", "guardian", "planet")


def cachette():
    """Nuit : le joueur se cache derrière son bloc, deux yeux énormes fouillent le noir."""
    world((40, 60, 140), .28)
    light('SUN', (26, 40, 30), (0, 0, 0), 1.1, (.45, .6, 1))
    ground((46, 58, 110), near=(0, 6), radius=100, bounce=False)
    hx = -6.2 if wide else -3.4
    guardian(8, cf(6 if wide else 2.6, 0, 12, 0, -14 if wide else -6), cf(0, 2, 3, 10), look_at((1, 16, 5), (-9, 5, -24)), cf(-14, 3.4, -8, 0, 18, 6), cf(13, 3.4, -6, 0, -12, -6), glow=9)
    light('AREA', (4, 15, -2), (hx + 8, 0, -12), 3000, (.4, .85, 1), 4)
    b = cf(hx + (3.4 if wide else 3), 0, -9.5, 0, 24)
    block("Ice", b, 4.6, group="hero", glow=4)
    # assis, genoux serrés, dos au bloc
    hero(cf(hx - .5, -1.1, -10.5, 0, 22, 0), {-1: ((-.1, -.75, -.6), (.55, .3, -.9)), 1: ((.1, -.75, -.6), (-.55, .3, -.9))}, {-1: ((-.12, .28, -1), (0, -1, -.1)), 1: ((.12, .28, -1), (0, -1, -.1))}, "shh", 0, (4, -34, 0))
    light('AREA', (hx - 4, 6, -20), (hx, 3, -10), 620, (1, .78, .5), 3)
    for s in (-1, 1):
        for k in range(7): prop("SnowMountains", f"SnPine{k % 3 + 1}", cf(s * (24 + rng.uniform(0, 12)), 0, 8 + k * 14, 0, rng.choice((0, 90))), .9)
    if wide: camera((-1.6, 3, -25), (.4, 7.4, 4), 43, 3)
    else: camera((-.6, 3, -28), (.2, 8.6, 4), 45, 3)
    return ("hero", "guardian")


def tete():
    """Contrôle des cheveux : face, deux trois quarts, côté, dos."""
    global SIZE
    SIZE = (1500, 300); world((200, 215, 255), .9); light('SUN', (-14, 40, -45), (0, 0, 0), 3.4, (1, .98, .95))
    for x, ry in ((5.2, 0), (2.6, 43), (0, -43), (-2.6, 90), (-5.2, 180)): hero(cf(x, 0, 0, 0, ry), {-1: (D, D), 1: (D, D)}, {-1: (D, D), 1: (D, D)}, "calm", size=1)
    camera((0, 4.9, -60), (0, 4.7, 0), 2.5)
    return ()


def perso():
    """Contrôle du personnage, mêmes angles que les captures de référence."""
    world((200, 215, 255), .8); light('SUN', (-25, 50, -45), (0, 0, 0), 3.6, (1, .97, .92)); ground((84, 180, 72), near=(0, 4), radius=40, bounce=False)
    rest = {-1: ((-.34, -.58, 0), (-.2, -.75, -.2)), 1: ((.34, -.58, 0), (.2, -.75, -.2))}; down = {-1: (D, D), 1: (D, D)}
    for x, ry, f in ((8.4, 0, "calm"), (4.2, 35, "calm"), (0, -35, "scream"), (-4.2, 180, "calm")): hero(cf(x, 0, 0, 0, ry), rest, down, f)
    hero(cf(-8.4, 0, 0, 0, 10), UP, RUN_LEGS, "scream", 10)
    camera((0, 5, -26), (0, 3, 0), 22 if wide else 40)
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
