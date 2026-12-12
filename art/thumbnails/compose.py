# Montage des miniatures : ciel, rayons, contours blancs, halos, flèches et textes.
#   python art/thumbnails/compose.py <scène|tout> [large|carre]
import colorsys, glob, math, os, random, sys
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont, ImageOps
from themes import THEMES

HERE = os.path.dirname(os.path.abspath(__file__)); R = os.path.join(HERE, "renders")
# Polices libres (Luckiest Guy), prises dans l'installation de Roblox.
FONT = sorted(glob.glob(os.path.expandvars(r"%LOCALAPPDATA%\Roblox\Versions\*\content\fonts\LuckiestGuy-Regular.ttf")))[-1]


def grad(size, stops):
    h = size[1]; ys = np.linspace(0, 1, h); c = np.array([s[1] for s in stops], float); p = [s[0] for s in stops]
    col = np.stack([np.interp(ys, p, c[:, i]) for i in range(3)], 1)
    return Image.fromarray(np.repeat(col[:, None], size[0], 1).astype('uint8'))


def rays(im, center, color, alpha, n=26, seed=1, inner=.3):
    """Traits de vitesse, du bord vers le centre."""
    W, H = im.size; rng = random.Random(seed); lay = Image.new("L", (W, H), 0); d = ImageDraw.Draw(lay)
    cx, cy = center[0] * W, center[1] * H; far = W + H
    for k in range(n):
        a = 2 * math.pi * (k + rng.random() * .7) / n; w = rng.uniform(.006, .022); s = H * (inner + rng.random() * .35)
        d.polygon([(cx + math.cos(a) * s, cy + math.sin(a) * s), (cx + math.cos(a - w) * far, cy + math.sin(a - w) * far), (cx + math.cos(a + w) * far, cy + math.sin(a + w) * far)], fill=int(255 * alpha))
    im.paste(Image.new("RGB", im.size, color), (0, 0), lay.filter(ImageFilter.GaussianBlur(H / 700)))


def glow(im, center, radius, color, alpha):
    W, H = im.size; y, x = np.ogrid[:H, :W]
    d = np.hypot(x - center[0] * W, y - center[1] * H) / (radius * H)
    m = Image.fromarray((np.clip(1 - d, 0, 1) ** 1.6 * 255 * alpha).astype('uint8'))
    im.paste(Image.new("RGB", im.size, color), (0, 0), m)


def clouds(im, seed, y0, y1, n=6, color=(255, 255, 255), alpha=.9):
    W, H = im.size; rng = random.Random(seed); u = H / 40
    for k in range(n):
        cx, cy = W * (k + rng.random()) / n, H * rng.uniform(y0, y1); lay = Image.new("L", im.size, 0); d = ImageDraw.Draw(lay)
        for _ in range(7):
            w, h = rng.uniform(3, 8) * u, rng.uniform(1.4, 3.2) * u; x, y = cx + rng.uniform(-6, 6) * u, cy - rng.uniform(0, 1.6) * u
            d.rounded_rectangle((x - w / 2, y - h, x + w / 2, y), u * .35, fill=int(255 * alpha))
        im.paste(Image.new("RGB", im.size, color), (0, 0), lay)


def spread(mask, r):
    """Masque élargi de r pixels, bords ronds."""
    for _ in range(max(1, round(r / 3))): mask = mask.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(1.2)).point(lambda v: 255 if v > 110 else int(v * 2))
    return mask.filter(ImageFilter.GaussianBlur(.8))


def outline(im, mask, r, color=(255, 255, 255), halo=None, over=None):
    """Contour autour d'un groupe ; `over` : masque de ce qui passe devant."""
    m = spread(mask, r)
    if halo:
        h = m.filter(ImageFilter.GaussianBlur(r * 3.2)).point(lambda v: min(255, int(v * 1.25)))
        im.paste(Image.new("RGB", im.size, halo), (0, 0), ImageChops.subtract(ImageChops.subtract(h, mask), over) if over else ImageChops.subtract(h, mask))
    ring = ImageChops.subtract(m, mask)
    if over: ring = ImageChops.subtract(ring, over)
    im.paste(Image.new("RGB", im.size, color), (0, 0), ring)


def text(im, s, at, size, fill, angle=0, stroke=.1, anchor="mm", ink=(0, 0, 0), edge=None):
    """Texte épais : `fill` = couleur, liste de couleurs (dégradé vertical) ou « rainbow »."""
    W, H = im.size; px = int(size * H); f = ImageFont.truetype(FONT, px); sw = int(px * stroke)
    x0, y0, x1, y1 = f.getbbox(s, stroke_width=sw); w, h = x1 - x0 + 8 * sw, y1 - y0 + 8 * sw
    pos = (4 * sw - x0, 4 * sw - y0); box = (w, h)
    core = Image.new("L", box, 0); ImageDraw.Draw(core).text(pos, s, 255, f)
    out = Image.new("L", box, 0); ImageDraw.Draw(out).text(pos, s, 255, f, stroke_width=sw)
    if fill == "rainbow":
        c = np.array([[int(255 * v) for v in colorsys.hsv_to_rgb(.97 * x / w, .85, 1)] for x in range(w)], 'uint8'); col = Image.fromarray(np.repeat(c[None], h, 0))
    elif isinstance(fill, list): col = grad(box, [((4 * sw + (y1 - y0) * i / (len(fill) - 1)) / h, c) for i, c in enumerate(fill)])
    else: col = Image.new("RGB", box, fill)
    shine = Image.new("L", box, 0); ImageDraw.Draw(shine).rectangle((0, 0, w, int(h * .47)), fill=70)
    col.paste((255, 255, 255), (0, 0), ImageChops.multiply(shine, core))
    lab = Image.new("RGBA", box, (0, 0, 0, 0))
    if edge:
        o2 = Image.new("L", box, 0); ImageDraw.Draw(o2).text(pos, s, 255, f, stroke_width=int(sw * 1.7)); lab.paste(edge + (255,), (0, 0), o2)
    lab.paste(ink + (255,), (0, int(sw * .55)), out); lab.paste(ink + (255,), (0, 0), out); lab.paste(col, (0, 0), core)
    lab = lab.rotate(angle, Image.BICUBIC, True)
    im.paste(lab, (int(at[0] * W - lab.width / 2), int(at[1] * H - lab.height / 2)), lab)


def arrow(im, a, b, bend, w=.032, color=(255, 34, 34)):
    """Flèche courbe épaisse de a vers b (fractions de l'image)."""
    W, H = im.size; S = 2; A, Bp = np.array(a) * (W, H) * S, np.array(b) * (W, H) * S; n = np.array((-(Bp - A)[1], (Bp - A)[0])); C = (A + Bp) / 2 + n * bend
    pts = [(1 - t) ** 2 * A + 2 * t * (1 - t) * C + t * t * Bp for t in np.linspace(0, 1, 40)]
    u = w * H * S; tail = pts[:31]; L, Rr = [], []
    for i, p in enumerate(tail):
        d = pts[i + 1] - pts[i]; d = d / np.hypot(*d); q = np.array((-d[1], d[0])); k = u * (.28 + .3 * i / 30); L.append(p + q * k); Rr.append(p - q * k)
    d = pts[-1] - tail[-1]; d = d / np.hypot(*d); q = np.array((-d[1], d[0]))
    poly = [tuple(p) for p in L + [tail[-1] + q * u * 1.35, tail[-1] + d * u * 2.1, tail[-1] - q * u * 1.35] + Rr[::-1]]
    m = Image.new("L", (W * S, H * S), 0); ImageDraw.Draw(m).polygon(poly, fill=255); m = m.resize((W, H), Image.LANCZOS)
    k = spread(m, H * .009); im.paste((255, 255, 255), (0, 0), spread(k, H * .006)); im.paste((0, 0, 0), (0, 0), k)
    im.paste(grad((W, H), [(min(a[1], b[1]) - .05, (255, 96, 80)), (max(a[1], b[1]) + .05, color)]), (0, 0), m)


def open_(n, f, g=""):
    return Image.open(os.path.join(R, f"{n}_{f}{g}.png")).convert("RGBA")


def ring(mask, r):
    """Masque élargi d'un rayon r exact, au bord lisse."""
    pad = math.ceil(r) + 1; mask = out = ImageOps.expand(mask, pad)  # marge : `offset` replie les bords
    for q in (r, r * .6):
        for k in range(48): a = math.pi * k / 24; out = ImageChops.lighter(out, ImageChops.offset(mask, round(q * math.cos(a)), round(q * math.sin(a))))
    return out.filter(ImageFilter.GaussianBlur(r * .16)).point(lambda v: max(0, min(255, (v - 88) * 3))).crop((pad, pad, out.width - pad, out.height - pad))


def fuite(n, f):
    """Montage de la référence, aux couleurs de la zone (fuite3 = zone 3) : ciel flou, traits de vitesse effilés, bloom, gardien au halo jaune, héros au contour blanc."""
    t = THEMES[int(n[5:])]; full = open_(n, f); W, H = full.size; e = H * .0135; rng = random.Random(6)
    im = grad((W, H), [(0, t["top"]), (.3, t["mid"]), (.75, t["low"])])
    glow(im, (.6, .5), 1.0, t["low"], .8); glow(im, (.04, .62), .5, t["low"], .7)
    for c, k in ((1, .85), (0, .45)): glow(im, (c, 0), .7, t["corner"], k)
    puff = Image.new("L", (W, H), 0); d = ImageDraw.Draw(puff)  # nappes de fumée lumineuse
    for _ in range(26):
        x, y, r = rng.random() * W, rng.uniform(.0, .8) * H, rng.uniform(.06, .17) * H; d.ellipse((x - 2 * r, y - r, x + 2 * r, y + r), fill=rng.randint(40, 130))
    im.paste(t["low"], (0, 0), puff.filter(ImageFilter.GaussianBlur(H * .03)))
    lay = Image.new("L", (W, H), 0); d = ImageDraw.Draw(lay); cx, cy = .55 * W, .5 * H  # traits : pointe vers le centre, large au bord
    for k in range(30):
        a = 2 * math.pi * (k + rng.random() * .5) / 30; w = rng.uniform(.009, .022); c, s = abs(math.cos(a)) + 1e-6, abs(math.sin(a)) + 1e-6
        far = min(W * .5 / c, H * .5 / s); r0 = far * rng.uniform(.6, .85); r1 = far * 1.3
        d.polygon([(cx + math.cos(a) * r0, cy + math.sin(a) * r0)] + [(cx + math.cos(a + q) * r1, cy + math.sin(a + q) * r1) for q in (-w, w)], fill=rng.randint(150, 235))
    im.paste(t["ray"], (0, 0), lay.filter(ImageFilter.GaussianBlur(H / 620)))
    hero = open_(n, f, "_hero").getchannel("A"); beast = open_(n, f, "_guardian").getchannel("A")
    back = ImageChops.subtract(beast, hero)
    # sol et fond : légèrement flous ; le gardien et le héros restent nets
    floor = ImageChops.subtract(ImageChops.subtract(full.getchannel("A"), beast), hero)
    soft = full.filter(ImageFilter.GaussianBlur(H * .0014)); im.paste(soft, (0, 0), floor.filter(ImageFilter.GaussianBlur(1)))
    im.paste(t["ring"], (0, 0), ImageChops.subtract(ring(back, e * .85), hero)); im.paste(full, (0, 0), back)
    # bloom : les zones claires et saturées débordent
    a = np.asarray(im, float); lum = a.max(2) * .5 + a.mean(2) * .5; hot = a * np.clip((lum - 196) / 50, 0, 1)[..., None]
    hot[np.asarray(back) < 128] *= .12
    for r, k in ((.008, .18), (.03, .25)): a = 255 - (255 - a) * (1 - k * np.asarray(Image.fromarray(hot.astype("uint8")).filter(ImageFilter.GaussianBlur(H * r)), float) / 255)
    im = Image.fromarray(a.clip(0, 255).astype("uint8"))
    im.paste(full, (0, 0), hero); im = ImageEnhance.Contrast(ImageEnhance.Color(im).enhance(1.22)).enhance(1.12)
    im.paste((255, 255, 255), (0, 0), ImageChops.subtract(ring(hero, e), hero))
    out = os.path.join(R, f"{n}_{f}_final.png"); im.save(out); return out


SKY = {
    "poursuite": [(0, (255, 92, 30)), (.45, (255, 170, 50)), (.75, (255, 226, 120))],
    "rarete": [(0, (40, 12, 110)), (.5, (130, 40, 210)), (.8, (250, 110, 230))],
    "niveaux": [(0, (40, 140, 255)), (.7, (170, 226, 255))],
    "trounoir": [(0, (14, 6, 52)), (.5, (52, 20, 130)), (1, (110, 40, 190))],
    "course": [(0, (28, 130, 255)), (.5, (170, 228, 255))],
    "saut": [(0, (36, 78, 190)), (.5, (150, 205, 255))],
    "lave": [(0, (190, 34, 24)), (.4, (255, 132, 40)), (.7, (255, 214, 110))],
    "selfie": [(0, (40, 150, 255)), (.5, (255, 240, 180))],
    "gueule": [(0, (60, 160, 255)), (.5, (255, 232, 170))],
    "dedans": [(0, (40, 140, 255)), (1, (120, 205, 255))],
    "corde": [(0, (255, 120, 40)), (.6, (255, 222, 120))],
    "planete": [(0, (22, 10, 74)), (.6, (96, 40, 190)), (1, (210, 80, 220))],
    "cachette": [(0, (6, 8, 34)), (.6, (24, 44, 120))],
    "sanctuaire": [(0, (30, 136, 255)), (.65, (165, 226, 255))],
}


def compose(n, f):
    if n.startswith("fuite"): return fuite(n, f)
    full = open_(n, f); W, H = full.size; wide = f == "large"; e = H * .0085
    im = grad((W, H), SKY[n])
    if n == "poursuite":
        glow(im, (.34, .35), .8, (255, 246, 190), .85); rays(im, (.36, .4), (255, 250, 214), .6); clouds(im, 4, .1, .5, 5, (255, 196, 110), .75)
    elif n == "rarete":
        c = (.35, .4) if wide else (.4, .42); glow(im, c, .95, (255, 190, 255), .95); rays(im, c, (255, 240, 255), .7, 34)
    elif n == "niveaux":
        clouds(im, 2, .2, .6, 6); rays(im, (.75, .5), (255, 255, 255), .4, 30)
    elif n == "trounoir":
        rng = random.Random(5); d = ImageDraw.Draw(im)
        for _ in range(320):
            x, y, r = rng.random() * W, rng.random() * H, rng.uniform(.5, 2.6) * H / 1080; d.ellipse((x - r, y - r, x + r, y + r), fill=rng.choice(((255, 255, 255), (190, 220, 255), (255, 200, 255))))
        c = (.36, .42) if wide else (.42, .4); glow(im, c, 1.0, (220, 70, 255), .85); rays(im, c, (230, 190, 255), .45, 40, 3, .42)
    elif n == "course": glow(im, (.5, .4), .8, (255, 255, 240), .8); clouds(im, 8, .06, .3, 6); rays(im, (.5, .42), (255, 255, 255), .5, 30)
    elif n == "saut": glow(im, (.36, .35), .8, (235, 250, 255), .9); clouds(im, 4, .1, .4, 5, (225, 240, 255), .7); rays(im, (.36, .4), (255, 255, 255), .6)
    elif n in ("selfie", "corde"): glow(im, (.4, .35), .9, (255, 255, 220), .85); clouds(im, 6, .08, .4, 5, (255, 255, 255), .7); rays(im, (.4, .4), (255, 255, 255), .6, 30)
    elif n == "gueule": glow(im, (.5, .45), .7, (255, 255, 240), .9); clouds(im, 3, .25, .45, 6)
    elif n == "dedans": glow(im, (.5, .5), .7, (255, 255, 255), .6); clouds(im, 3, .25, .75, 5); rays(im, (.5, .5), (255, 255, 255), .6, 30, 2, .1)
    elif n == "planete":
        rng = random.Random(5); d = ImageDraw.Draw(im)
        for _ in range(320):
            x, y, r = rng.random() * W, rng.random() * H, rng.uniform(.5, 2.8) * H / 1080; d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 255, 255))
        glow(im, (.5, .6), .95, (255, 120, 230), .8); rays(im, (.5, .6), (230, 200, 255), .35, 34, 3, .4)
    elif n == "cachette": glow(im, (.42, .25), .9, (60, 130, 255), .75)
    elif n == "lave": glow(im, (.5, .45), .8, (255, 246, 180), .85); clouds(im, 5, .06, .35, 6, (150, 36, 30), .55); rays(im, (.5, .5), (255, 240, 190), .5, 30)
    else:
        glow(im, (.5, .45), .9, (255, 255, 255), .7); clouds(im, 8, .18, .5, 6); rays(im, (.5, .5), (255, 255, 255), .5, 30)
    im.paste(full, (0, 0), full)
    if n == "niveaux":  # côté gauche terni
        dull = ImageEnhance.Brightness(ImageEnhance.Color(im).enhance(.45)).enhance(.82); k = H * .03; left = Image.new("L", im.size, 0)
        ImageDraw.Draw(left).polygon([(0, 0), (W / 2 + k, 0), (W / 2 - k, H), (0, H)], fill=255)
        im = ImageEnhance.Color(im).enhance(1.2); im.paste(dull, (0, 0), left)
    im = ImageEnhance.Contrast(ImageEnhance.Color(im).enhance(1.14)).enhance(1.06)
    hero = open_(n, f, "_hero").getchannel("A")
    if n == "cachette":  # les yeux percent le noir, le personnage reste net
        base = im.copy(); ex = ((.38, .236), (.488, .25)) if wide else ((.397, .31), (.54, .325))
        dark = Image.new("RGB", im.size, (8, 12, 44)); y, x = np.ogrid[:H, :W]; cx, cy = sum(p[0] for p in ex) / 2, sum(p[1] for p in ex) / 2
        v = np.clip((np.hypot(x / H - cx * W / H, y / H - cy) - .18) / .75, 0, 1) * 150; im.paste(dark, (0, 0), Image.fromarray(v.astype('uint8')))
        for p in ex: glow(im, p, .3, (110, 235, 255), .5); glow(im, p, .09, (235, 255, 255), .75)
        im.paste(ImageEnhance.Brightness(base).enhance(1.12), (0, 0), hero)
    if n == "poursuite": outline(im, open_(n, f, "_guardian").getchannel("A"), e * .7, (255, 240, 150), (255, 120, 0), hero)
    if n in ("selfie", "corde", "cachette", "planete"):
        if n == "planete": outline(im, open_(n, f, "_planet").getchannel("A"), e * .5, (255, 255, 255), (255, 130, 240), ImageChops.lighter(hero, Image.new("L", im.size, 0)))
        rim, halo = {"selfie": ((255, 246, 170), (255, 170, 30)), "corde": ((255, 246, 190), None), "cachette": ((120, 220, 255), (30, 110, 255)), "planete": ((255, 240, 150), (255, 120, 0))}[n]
        pet = [open_(n, f, "_pet").getchannel("A")] if n == "corde" else [open_(n, f, "_planet").getchannel("A")] if n == "planete" else []
        outline(im, open_(n, f, "_guardian").getchannel("A"), e * .7, rim, halo, ImageChops.lighter(hero, pet[0]) if pet else hero)
        if n == "corde": outline(im, pet[0], e * .8, (255, 255, 255), None, hero)
    if n == "dedans": outline(im, open_(n, f, "_pet").getchannel("A"), e * .6, (255, 255, 255))
    if n == "saut": outline(im, open_(n, f, "_guardian").getchannel("A"), e * .7, (235, 252, 255), (40, 130, 255), hero)
    if n in ("course", "lave"):
        rays(im, (.5, .5), (255, 255, 255), .34, 30, 9, .5)
        hands = open_(n, f, "_guardian").getchannel("A")
        outline(im, open_(n, f, "_pet").getchannel("A"), e * .6, (255, 255, 255), (255, 214, 60), ImageChops.lighter(hero, hands))
        outline(im, hands, e * .7, (214, 255, 190) if n == "course" else (255, 236, 150), None, hero)
    if n in ("rarete", "trounoir"): outline(im, open_(n, f, "_pet").getchannel("A"), e * .7, (255, 255, 255), (255, 90, 240), hero)
    if n == "sanctuaire": outline(im, open_(n, f, "_pet").getchannel("A"), e * .5, (255, 255, 255), None, hero)
    outline(im, hero, e, (255, 255, 255), None, open_(n, f, "_pet").getchannel("A") if n == "dedans" else None)
    RED, WHITE, GREEN, GOLDS = [(255, 110, 90), (235, 10, 20)], [(255, 255, 255), (214, 228, 255)], [(190, 255, 90), (40, 200, 40)], [(255, 244, 130), (255, 160, 0)]
    LV = ([(230, 230, 230), (150, 155, 165)], "rainbow")
    if n == "niveaux":
        d = ImageDraw.Draw(im); w = H * .012; k = H * .03
        d.polygon([(W / 2 - w + k, 0), (W / 2 + w + k, 0), (W / 2 + w - k, H), (W / 2 - w - k, H)], fill=(255, 255, 255))
        arrow(im, (.36, .36), (.6, .36), -.28, .05) if wide else arrow(im, (.32, .3), (.6, .3), -.3, .042)
    # Au carré : pas de mots (demande du propriétaire), au plus un signe.
    if wide:
        if n == "poursuite": text(im, "RUN!", (.14, .16), .18, GOLDS, 8)
        elif n == "rarete": text(im, "1 IN 150M", (.735, .16), .19, "rainbow", 3); arrow(im, (.66, .3), (.5, .4), .3)
        elif n == "niveaux": text(im, "LVL 1", (.24, .9), .13, LV[0]); text(im, "LVL 20", (.76, .9), .13, LV[1])
        elif n == "trounoir": text(im, "???", (.82, .16), .2, "rainbow", -6)
        elif n == "sanctuaire": text(im, "+$1M/MIN", (.5, .12), .15, GREEN)
        elif n == "cachette": text(im, "SHHH...", (.17, .14), .15, WHITE, 8)
        elif n == "saut": text(im, "!!", (.565, .2), .17, RED, -12)
    elif n in ("poursuite", "saut"): text(im, "!!", (.91, .13) if n == "poursuite" else (.09, .13), .15, RED, -12)
    elif n == "trounoir": text(im, "?", (.84, .16), .24, "rainbow", -8)
    out = os.path.join(R, f"{n}_{f}_final.png"); im.save(out); return out


if __name__ == "__main__":
    names = list(SKY) + [f"fuite{z}" for z in THEMES] if sys.argv[1] == "tout" else [sys.argv[1]]
    for n in names:
        for f in (sys.argv[2:] or ("large", "carre")): print(compose(n, f))
