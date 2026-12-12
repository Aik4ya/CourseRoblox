# Visages, cheveux et motif du t-shirt du personnage : python art/thumbnails/faces.py
# Visage classique de Roblox (yeux ovales noirs, trait de bouche), poussé selon l'émotion.
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "faces"); os.makedirs(OUT, exist_ok=True)
S = 4; INK = (18, 18, 24, 255); W = (255, 255, 255, 255); RED = (226, 66, 78, 255); DARK = (74, 14, 24, 255)


def face(name, eyes, brows, mouth):
    im = Image.new("RGBA", (512 * S, 512 * S), (40, 40, 48, 0)); d = ImageDraw.Draw(im)
    e = lambda box, **k: d.ellipse([v * S for v in box], **k)
    w, h, y = eyes
    for s in (-1, 1):
        x = 256 + s * 74
        e((x - w, y - h, x + w, y + h), fill=INK); e((x - w * .5, y - h * .68, x + w * .28, y - h * .12), fill=W)
        if brows:
            (ix, iy), (ox, oy) = brows; a, b = ((256 + s * ix) * S, iy * S), ((256 + s * ox) * S, oy * S)
            d.line([a, b], fill=INK, width=15 * S)
            for q in (a, b): d.ellipse((q[0] - 7.5 * S, q[1] - 7.5 * S, q[0] + 7.5 * S, q[1] + 7.5 * S), fill=INK)
    mouth(d, e); im.resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))


def stroke(d, pts, w):
    for x, y in pts: d.ellipse(((x - w / 2) * S, (y - w / 2) * S, (x + w / 2) * S, (y + w / 2) * S), fill=INK)


def grin(d, e):
    d.chord([v * S for v in (148, 190, 364, 420)], 12, 168, fill=INK)
    d.chord([v * S for v in (164, 204, 348, 406)], 14, 166, fill=DARK); d.chord([v * S for v in (164, 204, 348, 406)], 14, 50, fill=DARK)
    d.polygon([v * S for v in (172, 331, 340, 331, 326, 356, 186, 356)], fill=W); e((206, 368, 306, 402), fill=RED)


def scream(d, e):
    d.rounded_rectangle([v * S for v in (178, 268, 334, 444)], 70 * S, fill=INK); d.rounded_rectangle([v * S for v in (190, 280, 322, 432)], 60 * S, fill=DARK)
    d.rounded_rectangle([v * S for v in (206, 284, 306, 312)], 12 * S, fill=W); e((204, 366, 308, 430), fill=RED)


def wow(d, e):
    e((196, 284, 316, 432), fill=INK); e((208, 296, 304, 420), fill=DARK); e((216, 362, 296, 418), fill=RED)


def sad(d, e):
    stroke(d, [(256 + 66 * math.cos(a), 400 + 48 * math.sin(a)) for a in [math.pi * (1.08 + .84 * k / 160) for k in range(161)]], 15)


face("grin", (24, 42, 210), ((46, 142), (106, 132)), grin)
face("scream", (30, 52, 206), ((36, 110), (112, 138)), scream)
face("wow", (32, 54, 206), ((40, 120), (112, 120)), wow)
face("sad", (22, 38, 226), ((44, 148), (110, 176)), sad)

# cheveux : bandes orangées dans la longueur, reflet doré au milieu de la mèche
im = Image.new("RGB", (256, 512)); px = im.load(); rng = random.Random(4)
stops = [(0, (96, 34, 4)), (.14, (176, 78, 12)), (.26, (120, 46, 6)), (.4, (226, 126, 26)), (.5, (255, 182, 62)), (.58, (214, 112, 20)), (.7, (130, 50, 6)), (.84, (206, 98, 16)), (1, (92, 32, 4))]
for y in range(512):
    t = y / 511; shine = .72 + .5 * math.exp(-((t - .52) / .2) ** 2) + .16 * math.exp(-((t - .9) / .1) ** 2)
    for x in range(256):
        u = min(1, max(0, x / 255 + .02 * math.sin(t * 9)))
        for (a, c), (b, c2) in zip(stops, stops[1:]):
            if a <= u <= b: k = (u - a) / (b - a); break
        px[x, 511 - y] = tuple(min(255, int((p + (q - p) * k) * shine)) for p, q in zip(c, c2))
im.save(os.path.join(OUT, "hair.png"))

# motif : silhouette de moto
im = Image.new("RGBA", (1024, 1024), (10, 24, 48, 0)); d = ImageDraw.Draw(im); K = (10, 20, 40, 255)
for x in (250, 780):
    d.ellipse((x - 175, 480, x + 175, 830), outline=K, width=46); d.ellipse((x - 40, 615, x + 40, 695), fill=K)
d.polygon([(250, 655), (360, 440), (660, 420), (720, 560), (560, 720), (380, 720)], fill=K)
d.polygon([(120, 420), (330, 380), (440, 440), (380, 500), (150, 470)], fill=K); d.ellipse((440, 330, 690, 520), fill=K)
d.line([(780, 655), (650, 300)], fill=K, width=44); d.line([(650, 300), (540, 270)], fill=K, width=36); d.ellipse((650, 320, 760, 430), fill=K)
im.resize((256, 256), Image.LANCZOS).save(os.path.join(OUT, "print.png"))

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
cloud = sum(np.asarray(Image.fromarray(g.random((n, n)).astype("float32")).resize((600, 600), Image.BICUBIC)) * k for n, k in ((7, 1), (16, .7), (48, .45)))
yy, xx = np.mgrid[-1:1:600j, -1:1:600j]; blot = cloud - cloud.mean() > .95 * (xx ** 2 + (1.5 * yy) ** 2) - .8
im.paste((14, 16, 26), (755, 580), Image.fromarray((blot * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(2)))
for a, b in ((700, 1), (1400, -1)):  # revers et surpiqûres
    d.line((a, 0, a, H2), fill=(18, 17, 20), width=14); d.line([(a - b * 70, 0), (a - b * 84, 700), (a - b * 62, 1500), (a - b * 80, H2)], fill=(20, 19, 22), width=9)
im.resize((1050, 1010), Image.LANCZOS).save(os.path.join(OUT, "torso.png"))

# mèches : brun cuivré, longues stries douces
g = np.random.default_rng(3); u = np.linspace(0, 1, 256); t = np.linspace(1, 0, 512)[:, None]
s = sum(a * np.sin(2 * np.pi * (f * u + p + .12 * np.sin(3 * t + p * 6))) for a, f, p in ((.5, 1.5, .1), (.3, 3.2, .55), (.2, 6.1, .3)))
k = np.clip(.42 + .34 * s + .22 * np.exp(-((t - .55) / .2) ** 2), 0, 1)[..., None]
Image.fromarray((np.array((62, 20, 4)) * (1 - k) + np.array((232, 126, 28)) * k).astype("uint8")).save(os.path.join(OUT, "hair15.png"))
