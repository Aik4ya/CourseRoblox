# Visages, cheveux et motif du t-shirt du personnage : python art/thumbnails/faces.py
# Visage classique de Roblox (yeux ovales noirs, trait de bouche), poussé selon l'émotion.
import math, os, random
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
