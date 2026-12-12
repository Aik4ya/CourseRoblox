# Visages, cheveux et vêtements du personnage : python art/thumbnails/faces.py
# Visage classique de Roblox : deux yeux ovales noirs, une bouche au trait. Seule l'émotion change.
import math, os, random
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "faces"); os.makedirs(OUT, exist_ok=True)
S = 4; INK = (12, 12, 16, 255); W = (255, 255, 255, 255); RED = (214, 60, 70, 255); DARK = (66, 12, 20, 255)


def face(name, eye, mouth, brow=None):
    im = Image.new("RGBA", (512 * S, 512 * S), (30, 30, 36, 0)); d = ImageDraw.Draw(im)
    w, h, y = eye
    for s in (-1, 1):
        x = 256 + s * 54; d.ellipse([v * S for v in (x - w, y - h, x + w, y + h)], fill=INK)
        if brow: stroke(d, [(256 + s * (brow[0][0] + (brow[1][0] - brow[0][0]) * t / 40), brow[0][1] + (brow[1][1] - brow[0][1]) * t / 40) for t in range(41)], 12)
    mouth(d); im.resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))


def stroke(d, pts, w):
    for x, y in pts: d.ellipse([v * S for v in (x - w / 2, y - w / 2, x + w / 2, y + w / 2)], fill=INK)


def arc(d, cx, y0, w, h, n=200):  # sourire (h > 0) ou moue (h < 0)
    stroke(d, [(cx + w * math.cos(math.pi * k / n), y0 + h * math.sin(math.pi * k / n)) for k in range(n + 1)], 17)


def smile(d): arc(d, 256, 330, 92, 74)
def sad(d): arc(d, 256, 396, 70, -46)


def grin(d):  # sourire classique, ouvert
    d.chord([v * S for v in (158, 226, 354, 434)], 0, 180, fill=INK); d.chord([v * S for v in (171, 238, 341, 421)], 3, 177, fill=DARK)
    d.rounded_rectangle([v * S for v in (176, 338, 336, 358)], 8 * S, fill=W); d.ellipse([v * S for v in (214, 384, 298, 416)], fill=RED)


def scream(d):
    d.rounded_rectangle([v * S for v in (178, 284, 334, 456)], 70 * S, fill=INK); d.rounded_rectangle([v * S for v in (190, 296, 322, 444)], 60 * S, fill=DARK)
    d.rounded_rectangle([v * S for v in (208, 300, 304, 328)], 11 * S, fill=W); d.ellipse([v * S for v in (206, 384, 306, 442)], fill=RED)


def wow(d):
    d.ellipse([v * S for v in (200, 306, 312, 446)], fill=INK); d.ellipse([v * S for v in (212, 318, 300, 434)], fill=DARK); d.ellipse([v * S for v in (220, 380, 292, 430)], fill=RED)


def rage(d):
    d.rounded_rectangle([v * S for v in (184, 330, 328, 408)], 26 * S, fill=INK); d.rounded_rectangle([v * S for v in (195, 341, 317, 397)], 16 * S, fill=W)
    for x in (226, 256, 286): d.line([(x * S, 341 * S), (x * S, 397 * S)], fill=INK, width=6 * S)
    d.line([(195 * S, 369 * S), (317 * S, 369 * S)], fill=INK, width=6 * S)


def shh(d): stroke(d, [(200 + k * .7, 376 + 10 * math.sin(k / 160 * math.pi * 5)) for k in range(161)], 14)


EYE = (20, 50, 140)
face("calm", EYE, smile); face("grin", EYE, grin); face("sad", EYE, sad, ((40, 62), (92, 84)))
face("scream", (27, 64, 138), scream, ((34, 48), (94, 70))); face("wow", (28, 66, 140), wow); face("rage", (21, 44, 150), rage, ((30, 108), (94, 76))); face("shh", (26, 62, 140), shh, ((36, 50), (94, 72)))

# cheveux : châtain cuivré, reflets dorés en long, plus clairs par endroits
im = Image.new("RGB", (256, 512)); px = im.load(); rng = random.Random(4)
stops = [(0, (74, 22, 2)), (.06, (176, 70, 6)), (.11, (110, 36, 3)), (.19, (214, 104, 10)), (.25, (250, 170, 40)), (.3, (190, 82, 8)), (.37, (104, 34, 3)), (.44, (206, 96, 10)), (.52, (128, 44, 4)), (.6, (226, 120, 14)),
         (.66, (255, 186, 50)), (.71, (176, 72, 7)), (.78, (98, 30, 3)), (.86, (212, 104, 12)), (.93, (140, 50, 5)), (1, (70, 20, 2))]
for y in range(512):
    t = y / 511
    for x in range(256):
        v = x / 255; u = min(1, max(0, v + .016 * math.sin(t * 8 + v * 5) + .007 * math.sin(t * 25)))
        shine = .72 + .42 * math.exp(-((t - .38 - .06 * math.sin(v * 11)) / .12) ** 2) + .4 * math.exp(-((t - .78 + .05 * math.sin(v * 9)) / .09) ** 2)
        for (a, c), (b, c2) in zip(stops, stops[1:]):
            if a <= u <= b: k = (u - a) / (b - a); break
        px[x, 511 - y] = tuple(min(255, int((p + (q - p) * k) * shine * g)) for p, q, g in zip(c, c2, (.97, 1.12, 1)))
im.save(os.path.join(OUT, "hair.png"))

# torse vu de face : 1024 px = 2 studs. Veste noire ouverte, t-shirt bleu, moto.
N = 2048; X = lambda v: N / 2 + v * N / 2; Y = lambda v: N / 2 - v * N / 2
im = Image.new("RGB", (N, N), (11, 11, 14)); d = ImageDraw.Draw(im)
d.polygon([(X(-.4), Y(1)), (X(.4), Y(1)), (X(.31), Y(.55)), (X(.31), Y(-1)), (X(-.31), Y(-1)), (X(-.31), Y(.55))], fill=(22, 112, 206))
for k in range(60): d.line([(X(-.4), Y(-1 + k * .02)), (X(.4), Y(-1 + k * .02))], fill=(14 + k // 8, 92 + k // 3, 178 + k // 2), width=N // 90)
moto = Image.new("L", (1200, 1200), 0); q = ImageDraw.Draw(moto); K = 255
for x, y, r, w in ((300, 760, 190, 44), (900, 800, 215, 36)):
    q.ellipse((x - r, y - r, x + r, y + r), outline=K, width=w); q.ellipse((x - 46, y - 46, x + 46, y + 46), fill=K)
    for a in range(0, 360, 30): q.line((x, y, x + r * math.cos(math.radians(a)), y + r * math.sin(math.radians(a))), fill=K, width=9)
q.polygon([(150, 470), (420, 430), (560, 480), (560, 560), (330, 600), (170, 560)], fill=K); q.ellipse((470, 370, 800, 580), fill=K)  # selle, réservoir
q.polygon([(360, 560), (740, 540), (760, 760), (640, 880), (420, 880), (340, 740)], fill=K); q.line((300, 840, 620, 900), fill=K, width=50)  # moteur, échappement
q.line((900, 800, 790, 380), fill=K, width=46); q.line((930, 800, 830, 400), fill=K, width=20); q.line((800, 400, 680, 300), fill=K, width=30); q.line((800, 400, 950, 290), fill=K, width=30); q.ellipse((800, 400, 930, 520), fill=K); q.line((740, 250, 690, 310), fill=K, width=44)
for a, b in (((470, 620), (560, 700)), ((600, 600), (690, 660)), ((480, 760), (600, 820))): q.line((*a, *b), fill=0, width=14)
moto = moto.rotate(-9, Image.BICUBIC).resize((int(N * .37), int(N * .41)), Image.LANCZOS)
im.paste((8, 14, 26), (int(X(-.35)), int(Y(.56))), moto)
d.polygon([(X(-.31), Y(1)), (X(-1), Y(1)), (X(-1), Y(-1)), (X(-.31), Y(-1)), (X(-.31), Y(.55)), (X(-.4), Y(1))], fill=(11, 11, 14)); d.polygon([(X(.4), Y(1)), (X(1), Y(1)), (X(1), Y(-1)), (X(.31), Y(-1)), (X(.31), Y(.55))], fill=(11, 11, 14))
for s in (-1, 1):  # revers et plis
    d.line([(X(s * .4), Y(1)), (X(s * .315), Y(.55)), (X(s * .315), Y(-1))], fill=(52, 52, 58), width=N // 110)
    d.line([(X(s * .56), Y(1)), (X(s * .47), Y(.5)), (X(s * .47), Y(-1))], fill=(40, 40, 46), width=N // 60); d.line([(X(s * .5), Y(1)), (X(s * .42), Y(.5)), (X(s * .42), Y(-1))], fill=(8, 8, 10), width=N // 120)
d.ellipse((X(-.3), Y(1.16), X(.3), Y(.8)), fill=(46, 136, 226)); d.ellipse((X(-.25), Y(1.18), X(.25), Y(.84)), fill=(22, 62, 50))  # col
d.line([(X(-1), Y(-.68)), (X(1), Y(-.68))], fill=(6, 6, 8), width=N // 120); d.line([(X(-1), Y(-.7)), (X(-.32), Y(-.7))], fill=(44, 44, 50), width=N // 260); d.line([(X(.32), Y(-.7)), (X(1), Y(-.7))], fill=(44, 44, 50), width=N // 260)
im.filter(ImageFilter.GaussianBlur(1.5)).resize((1024, 1024), Image.LANCZOS).save(os.path.join(OUT, "front.png"))

# jean : toile chinée, couture, bas noir (2 studs de haut)
im = Image.new("RGB", (1024, 1024)); px = im.load(); rng = random.Random(8)
noise = Image.effect_noise((1024, 1024), 120); twill = Image.new("L", (1024, 1024)); d = ImageDraw.Draw(twill)
for k in range(-1024, 2048, 11): d.line([(k, 1024), (k + 620, 0)], fill=150, width=5)
streak = ImageChops.multiply(noise.resize((1024, 340)).resize((1024, 1024)), twill.filter(ImageFilter.GaussianBlur(1)))
sp = streak.load()
for y in range(1024):
    for x in range(1024):
        v = min(1, max(0, (sp[x, y] / 255 - .12) * 2.6)); px[x, y] = (int(6 + 66 * v), int(14 + 104 * v), int(16 + 92 * v))
d = ImageDraw.Draw(im); hem = 1024 - int((3 - 2.33) / 2 * 1024)
d.rectangle((0, hem, 1024, 1024), fill=(10, 10, 12)); d.line([(0, hem - 26), (1024, hem - 26)], fill=(6, 12, 13), width=10)
for x in range(0, 1024, 26): d.line([(x, hem - 14), (x + 15, hem - 14)], fill=(120, 150, 140), width=5)
im.save(os.path.join(OUT, "leg.png"))

# basket vue de côté : tige noire au bord dentelé, dessus et semelle blancs, rainures
im = Image.new("RGB", (1024, 640), (244, 244, 248)); d = ImageDraw.Draw(im); y = lambda v: 640 - v / .9 * 640; x = lambda z: (z + .85) / 1.5 * 1024
edge = [(-.24, .9), (-.3, .62), (-.2, .56), (-.25, .47), (-.12, .43), (-.14, .34), (-.02, .31), (.1, .27), (.7, .25)]
d.polygon([(x(a), y(b)) for a, b in edge] + [(1024, 0), (x(-.24), 0)], fill=(10, 10, 12))
d.rectangle((0, y(.21), 1024, y(.185)), fill=(206, 206, 214))
for k in range(0, 1024, 22): d.rectangle((k, y(.17), k + 9, y(.03)), fill=(188, 188, 200))
d.rectangle((0, y(.03), 1024, 640), fill=(40, 40, 46)); im.save(os.path.join(OUT, "shoe.png"))

# ---------------------------------------------------------------- explorateur R15 (hero15.py)
# sourire classique, relevé point par point sur miniature.png : côtés presque droits, fond creusé, bouts amincis
im = Image.new("RGBA", (512 * S, 512 * S), (0, 0, 0, 0)); d = ImageDraw.Draw(im); BLACK = (0, 0, 0, 255)
for x in (182, 330): d.ellipse([v * S for v in (x - 25, 103, x + 25, 199)], fill=BLACK)
half = [(0, 94), (13, 93), (26, 90), (39, 84.5), (52, 76.5), (65, 64.5), (78, 48), (91, 24), (101, 1)]
for x in np.linspace(-101, 101, 1200):
    y = np.interp(abs(x), *zip(*half)); w = 1.24 * np.interp(abs(x), (0, 60, 101), (21, 20, 14.5)) / 2; cx, cy = 256 + 1.24 * x, 353 + 1.24 * y
    d.ellipse([v * S for v in (cx - w, cy - w, cx + w, cy + w)], fill=BLACK)
im.resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, "smile.png"))

# veste ouverte, t-shirt bleu, encolure et motif : 2,1 studs de large sur 2,02 de haut
W2, H2 = 2100, 2020; im = Image.new("RGB", (W2, H2), (40, 38, 42)); d = ImageDraw.Draw(im)
d.rectangle((700, 0, 1400, H2), fill=(28, 138, 242)); d.ellipse((730, -330, 1370, 190), fill=(18, 112, 214)); d.ellipse((770, -340, 1330, 140), fill=(246, 232, 230))
g = np.random.default_rng(21)  # éclaboussure : bruit seuillé dans une ellipse, dessin original
cloud = sum(np.asarray(Image.fromarray(g.random((n, n)).astype("float32")).resize((820, 820), Image.BICUBIC)) * k for n, k in ((7, 1), (16, .7), (48, .45)))
yy, xx = np.mgrid[-1:1:820j, -1:1:820j]; blot = cloud - cloud.mean() > .95 * (xx ** 2 + (1.3 * yy) ** 2) - .8
im.paste((14, 16, 26), (640, 440), Image.fromarray((blot * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(2)))
for a, b in ((700, 1), (1400, -1)):  # revers et surpiqûres
    d.line((a, 0, a, H2), fill=(18, 17, 20), width=14); d.line([(a - b * 70, 0), (a - b * 84, 700), (a - b * 62, 1500), (a - b * 80, H2)], fill=(20, 19, 22), width=9)
im.resize((1050, 1010), Image.LANCZOS).save(os.path.join(OUT, "torso.png"))

# mèches : brun cuivré, longues stries douces
g = np.random.default_rng(3); u = np.linspace(0, 1, 256); t = np.linspace(1, 0, 512)[:, None]
s = sum(a * np.sin(2 * np.pi * (f * u + p + .12 * np.sin(3 * t + p * 6))) for a, f, p in ((.5, 1.5, .1), (.3, 3.2, .55), (.2, 6.1, .3)))
k = np.clip(.42 + .34 * s + .22 * np.exp(-((t - .55) / .2) ** 2), 0, 1)[..., None]
Image.fromarray((np.array((60, 20, 4)) * (1 - k) + np.array((238, 130, 27)) * k).astype("uint8")).save(os.path.join(OUT, "hair15.png"))
