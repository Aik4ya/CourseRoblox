# Yéti des avalanches, gardien des Montagnes enneigées (zone 7, IMP-146).
# Écrit son apparence (bloc GuardianSkins[7]) et ses os détaillés (bloc de GuardianBones) à partir des mêmes blocs :
# chaque bloc porte le nom de son os, les points des os sont donc toujours les centres exacts des blocs.
# Repères : ceux de GuardianSkins (avant = -Z, studs, centre et taille). Shoulder, UpperArm, Forearm et Hand sont écrits
# pour le bras droit (x positif = dehors) ; Head et Torso ont leurs deux côtés, « m » ajoute le bloc miroir.
# Sortie : snow_yeti_guardian.out.luau (deux blocs à recopier dans GuardianSkins.luau et GuardianBones.luau).
import math, os

PALETTE = [
    ("240, 246, 255", "fourrure"), ("204, 218, 238", "fourrure ombrée"), ("166, 184, 212", "fourrure sombre"),
    ("26, 24, 38", "creux"), ("110, 170, 222", "visage glacier"), ("58, 104, 166", "visage sombre"),
    ("134, 198, 236", "glace"), ("214, 240, 252", "glace claire"), ("70, 226, 255", "lueur givre"),
    ("102, 118, 140", "roche"), ("72, 84, 106", "roche sombre"), ("54, 128, 92", "sapin"), ("34, 92, 70", "sapin sombre"),
    ("112, 78, 52", "écorce"), ("46, 232, 138", "aurore verte"), ("31, 200, 216", "aurore turquoise"),
    ("154, 108, 240", "aurore violette"), ("224, 80, 216", "aurore rose"), ("44, 62, 106", "patin bleu marine"),
    ("192, 138, 80", "bois de luge"), ("154, 166, 188", "tempête"), ("110, 122, 146", "tempête sombre"),
]
C = {n: i + 1 for i, (_, n) in enumerate(PALETTE)}
GLOW = ["lueur givre", "aurore turquoise"]

parts, bones, eyes = {}, [], []
cur = {"part": None, "bone": None}

def part(name): parts.setdefault(name, []); cur["part"], cur["bone"] = name, None
def bone(name, parent, pivot, sway=(0, 0, 0), flare=(0, 0, 0)):
    bones.append(dict(name=name, parent=parent, part=cur["part"], pivot=pivot, sway=sway, flare=flare, points=[])); cur["bone"] = name
def use(name): cur["bone"] = name
def a(x, y, z, sx, sy, sz, c, rot=None, mirror=False):
    parts[cur["part"]].append(([x, y, z, sx, sy, sz, C[c]] + (list(rot) if rot else []), cur["bone"], mirror))
def m(x, y, z, sx, sy, sz, c, rot=None):
    a(x, y, z, sx, sy, sz, c, rot)
    a(-x, y, z, sx, sy, sz, c, (rot[0], -rot[1], -rot[2]) if rot else None, mirror=True)

def tree(put, x, y, z, s, low, top):
    """Sapin enneigé : tronc, trois étages, neige ; `low` porte le bas, `top` les deux étages du haut."""
    use(low); put(x, y + .8 * s, z, 1 * s, 1.6 * s, 1 * s, "écorce"); put(x, y + 2.5 * s, z, 5 * s, 1.8 * s, 5 * s, "sapin sombre")
    put(x, y + 3.6 * s, z, 4 * s, .4 * s, 4 * s, "fourrure")
    use(top); put(x, y + 4.7 * s, z, 3.6 * s, 1.8 * s, 3.6 * s, "sapin"); put(x, y + 5.8 * s, z, 2.6 * s, .4 * s, 2.6 * s, "fourrure")
    put(x, y + 6.9 * s, z, 2.2 * s, 1.8 * s, 2.2 * s, "sapin"); put(x, y + 8.3 * s, z, .9 * s, 1 * s, .9 * s, "fourrure")

# Tête : visage de glacier, yeux de givre, gueule à crocs de glace, bois de glace du Givrélan -------------------------
part("Head")
a(0, 2.4, .6, 13, 8.4, 10.4, "fourrure")                      # crâne
a(0, -1.6, 4.4, 11.6, 5, 3, "fourrure ombrée")               # nuque
a(0, .8, -4.6, 9.4, 6.8, 1.4, "visage glacier")              # visage
a(0, 5.4, -4.9, 10.4, 2, 1.6, "fourrure")                    # frange
m(3, 1.7, -5.45, 3.6, 2.8, .5, "creux")                      # orbites (yeux : Eyes)
eyes += [[3, 1.6, -5.8, 2.8, 2, .4, C["lueur givre"], 0, 0, 12], [-3, 1.6, -5.8, 2.8, 2, .4, C["lueur givre"], 0, 0, -12]]
bone("*Pupil", "Head", (2.5, 1.4, -6.1)); m(2.5, 1.4, -6.1, .9, 1.3, .3, "creux"); m(3.5, 2.2, -6.1, .5, .5, .3, "glace claire")
bone("*Brow", "Head", (1, 3.6, -5.6)); m(3.2, 4, -5.8, 4.4, 1.4, 1.8, "fourrure ombrée", (0, 0, 14))
bone("Snout", "Head", (0, -.4, -5.2), (1, 0, 0), (8, 0, 0))
a(0, -1, -6.4, 6, 3.4, 2.6, "visage glacier"); a(0, 1, -5.9, 3, 1.4, 2, "visage sombre")
m(2.3, -3.4, -7, 1.3, 2.6, 1.3, "glace claire"); m(.8, -3, -7.4, .8, 1.4, .7, "glace")   # crocs du haut
bone("Nose", "Snout", (0, .2, -7.4), (4, 2, 0), (12, 0, 0)); a(0, .2, -7.9, 2.8, 1.4, .8, "creux"); a(.6, .6, -8.35, .8, .4, .2, "glace claire")
use(None)
a(0, -3.2, .6, 10, 4.4, 8.6, "creux")                        # gueule
m(4.5, -2.9, -4.6, 1.1, 2, 1.1, "glace claire")              # crocs du fond
bone("Jaw", "Head", (0, -4.9, 3)); a(0, -5.7, -.6, 9.8, 1.9, 9, "visage sombre"); a(0, -5.6, -6, 6, 2, 3.6, "visage glacier")
m(1.9, -4.2, -7.2, 1, 2, 1, "glace claire")                  # crocs du bas
bone("Tongue", "Jaw", (0, -4.6, -2.2), (4, 3, 0), (8, 0, 0)); a(0, -4.5, -4.4, 3.2, .6, 4.6, "visage sombre")
bone("Beard1", "Jaw", (0, -6.6, -6.2), (6, 0, 5), (-20, 0, 0)); a(0, -7.4, -6.2, 2.8, 1.6, 2.2, "glace claire")   # barbe de glaçons
bone("Beard2", "Beard1", (0, -8.2, -6.2), (8, 0, 6), (-14, 0, 0)); a(0, -8.9, -6.2, 1.6, 1.4, 1.4, "glace")
bone("Beard3", "Beard2", (0, -9.6, -6.2), (10, 0, 8), (-10, 0, 0)); a(0, -10.1, -6.2, .8, 1, .8, "lueur givre")
bone("*Cheek", "Head", (6, 2.4, -1.6), (0, 0, 3), (0, 0, 10)); m(6.6, -.8, -1.6, 2.2, 6.6, 6, "fourrure ombrée", (0, 0, 10))
bone("*Shag", "Head", (6.8, 0, 1.4), (0, 0, 4), (0, 0, 14)); m(7.4, -3.6, 1.4, 2, 5.4, 4.6, "fourrure sombre", (0, 0, 18))
bone("Tuft", "Head", (0, 6.6, 1), (2, 0, 3), (-8, 0, 0)); a(0, 7.3, 1, 10, 1.6, 8, "fourrure ombrée"); a(0, 8.5, .2, 5, 1.2, 4, "fourrure")
bone("*AntlerBase", "Head", (4.6, 5.4, .6), (1, 0, 1), (0, 0, -8)); m(4.6, 7, .6, 1.8, 3.2, 1.8, "glace")
bone("*Palm", "*AntlerBase", (5.2, 9, .6), (0, 0, 1.5), (0, 0, -6)); m(8.4, 9.4, .6, 7, 1.6, 4.4, "glace"); m(8.4, 10.35, .6, 6, .3, 3.6, "glace claire")
for i, (X, Y, H, c) in enumerate(((6.2, 12, 3.6, "glace claire"), (8.6, 12.4, 4.4, "glace"), (11, 11.7, 3, "glace claire"))):
    bone(f"*Tine{i + 1}", "*Palm", (X, 10.2, .6), (2, 0, 2), (0, 0, -5)); m(X, Y, .6, 1.2, H, 1.2, c)
bone("*TineTip", "*Tine2", (8.6, 14.6, .6), (3, 0, 3), (0, 0, -8)); m(8.6, 15.05, .6, .9, .9, .9, "lueur givre")
for i, (X, Y, H) in enumerate(((6.6, 7.6, 2), (8.8, 7.2, 2.8), (10.8, 7.7, 1.8))):   # rideau de glaçons
    bone(f"*Drip{i + 1}", "*Palm", (X, 8.6, -1.2), (5, 0, 5), (16, 0, 0)); m(X, Y, -1.2, .6, H, .6, "glace claire" if i != 1 else "glace")
use("*Drip2"); m(8.8, 5.6, -1.2, .6, .4, .6, "lueur givre")

# Cou (copié sur les trois os) : fourrure hirsute --------------------------------------------------------------------
part("Neck")
a(0, 0, 0, 7, 6.8, 8, "fourrure"); a(0, 1.4, -2.2, 8.2, 5.4, 2.6, "fourrure ombrée"); a(0, 1.8, 1.8, 7.6, 5, 2.4, "fourrure sombre")
a(0, -3.2, 0, 4.4, .8, 7, "glace")

# Torse : fourrure, marque d'aurore, sommet enneigé de l'Aurorynx, sapins du Sapinot, crinière d'aurore ----------------
part("Torso")
a(0, -1, .4, 22, 13.4, 13, "fourrure"); a(0, 0, -6.15, 13, 9, .7, "fourrure ombrée"); a(0, -6.6, -5.9, 10, 2.4, 1, "fourrure sombre")
a(0, 6.2, .4, 18.4, 1.4, 12, "fourrure ombrée")
a(0, 1.8, -6.6, 1.2, 4, .4, "aurore turquoise"); m(2.2, 2.6, -6.6, 1, 2.6, .4, "aurore verte")          # marque d'aurore
bone("*Tuft1", "Torso", (8, -3.4, -5.6), (3, 0, 3), (-8, 0, 12)); m(8.4, -5.2, -6, 4, 4.2, 1.4, "fourrure ombrée", (0, 0, 14))
bone("*Tuft2", "Torso", (4.8, -5.4, -5.6), (3, 0, 3), (-8, 0, 8)); m(4.8, -7, -5.8, 3.4, 3.4, 1.6, "fourrure sombre", (0, 0, 8))
bone("*Tuft3", "Torso", (10, 1, -5.2), (2, 0, 3), (0, 0, 12)); m(10.4, -1.2, -5.4, 2, 5, 2, "fourrure sombre", (0, 0, 10))
bone("Peak1", "Torso", (0, 6, 8), (.4, 0, .4)); a(0, 8, 8, 10, 4, 6, "roche"); m(4.6, 7.4, 6.5, 1.4, 2.4, 3, "roche sombre"); a(0, 10.3, 8, 10.4, .6, 6.4, "fourrure")
bone("Peak2", "Peak1", (0, 10.3, 8.4), (.6, 0, .6)); a(0, 11.9, 8.4, 7, 3.2, 4.6, "roche sombre"); a(0, 13.8, 8.4, 7.4, .6, 5, "fourrure")
bone("Peak3", "Peak2", (0, 14, 8.6), (.8, 0, .8)); a(0, 15.4, 8.6, 4, 2.8, 3.4, "roche"); a(0, 17.2, 8.6, 4.4, 1, 3.8, "fourrure")
bone("Wisp", "Peak3", (0, 17.8, 9), (4, 8, 4), (0, 12, 0)); a(0, 18, 10.2, 1.6, .6, 2.6, "fourrure ombrée")
bone("*Tree", "Torso", (8.6, 5.9, 6.6), (2, 0, 2), (0, 0, -6)); bone("*TreeTop", "*Tree", (8.6, 9.6, 6.6), (4, 0, 4), (0, 0, -8))
tree(m, 8.6, 5.9, 6.6, 1, "*Tree", "*TreeTop")
for i, (X, Z0) in enumerate(((1.8, 2.6), (4.6, .8), (7.2, .4), (9.8, .2))):   # crinière : 4 rubans de chaque côté, 5 segments, du vert au rose
    up = "Torso"
    for k, c in enumerate(("aurore verte", "aurore turquoise", "aurore turquoise", "aurore violette", "aurore rose")):
        x, z = round(X + .5 * math.sin(k * 1.1 + i), 2), round(Z0 + .5 * k, 2)
        name = f"*Ribbon{i + 1}{'ABCDE'[k]}"
        bone(name, up, (x, 5.7 + 2.6 * k, z), (6, 0, 4) if k else (2, 0, 2), (-10, 0, -(8 + 6 * i)) if k == 0 else (-8, 0, -6))
        m(x, 7 + 2.6 * k, z, 1.8, 2.6, .8, c); up = name
bone("Rump", "Torso", (0, -2, 6.8), (.6, 2, 0), (3, 0, 0)); a(0, -3, 9.4, 16, 9, 5, "fourrure")
bone("Tail", "Rump", (0, .4, 11.4), (6, 14, 0), (24, 0, 0)); a(0, .4, 12.6, 3.4, 3.4, 2.6, "fourrure ombrée")

# Épaule : bloc de fourrure, petit sapin, glaçons ---------------------------------------------------------------------
part("Shoulder")
a(0, 0, 0, 7, 7.4, 7.4, "fourrure"); a(0, 4.2, 0, 6.2, 1.2, 6.6, "fourrure ombrée")
bone("*ShoulderTree", "*Shoulder", (.6, 4.8, .6), (2, 0, 2), (0, 0, -6)); bone("*ShoulderTreeTop", "*ShoulderTree", (.6, 7, .6), (4, 0, 4), (0, 0, -8))
tree(a, .6, 4.8, .6, .6, "*ShoulderTree", "*ShoulderTreeTop")
for i, (X, Y, Z, H, c) in enumerate(((2.4, -4.5, -2.4, 1.6, "glace claire"), (3.3, -4.8, 0, 2.2, "glace"), (2.4, -4.4, 2.4, 1.4, "glace claire"))):
    bone(f"*ShoulderIcicle{i + 1}", "*Shoulder", (X, -3.7, Z), (6, 0, 6), (14, 0, 0)); a(X, Y, Z, .7, H, .7, c)

# Bras : fourrure ; tourbillons de tempête du Chouragan autour des avant-bras -----------------------------------------
part("UpperArm")
a(0, 0, 0, 4.8, 4.6, 17, "fourrure"); a(0, -2.5, .6, 4, .8, 14, "fourrure sombre"); a(0, 2.4, 0, 3.6, .5, 12, "fourrure ombrée")
part("Forearm")
a(0, 0, .6, 4.6, 4.4, 15.4, "fourrure"); a(0, -2.4, 1, 4, .8, 12, "fourrure sombre"); a(0, .4, -6.6, 5.2, 5, 2, "fourrure ombrée")
for L, Z in (("A", -2.4), ("B", 3)):
    bone(f"*Swirl{L}", "*Forearm", (0, 0, Z), (0, 0, 25), (0, 0, 90))
    a(0, 2.45, Z, 3.8, .5, 1.4, "tempête"); a(2.55, .3, Z, .5, 3.4, 1.4, "tempête sombre"); a(0, -2.45, Z, 3.8, .5, 1.4, "tempête")
    a(-2.55, -.3, Z, .5, 3.4, 1.4, "tempête sombre"); a(2.55, 1.9, Z - .9, .5, .8, .8, "aurore turquoise")

# Main : patte de fourrure, griffes en patins de luge de la Luglutre (doigts : fingers(), mêmes points que la zone 6) ---
part("Hand")
a(0, .4, 1, 5.6, 3.6, 4.2, "fourrure"); a(0, 2.4, 1, 4.4, .6, 3.4, "fourrure ombrée"); a(0, -1.5, 1, 3.4, .5, 2.8, "visage sombre")
for X in (-1.8, 0, 1.8):
    a(X, .5, -1.2, 1.6, 2.3, 1.8, "fourrure ombrée"); a(X, -.85, -2.1, 1.1, 1.8, 1.7, "patin bleu marine")
a(-3, -.6, .6, 1.4, 1.9, 2.6, "fourrure ombrée")
a(0, -1.55, 2.4, 4.8, .5, 1.6, "bois de luge"); a(0, -1, 3.4, 4.8, .7, .5, "patin bleu marine")   # patin sur le dos de la patte

# Vérifications : limites de GuardianSkins, un point par bloc d'os, aucun os vide ------------------------------------
def box(b): return [(b[i] - b[3 + i] / 2, b[i] + b[3 + i] / 2) for i in range(3)]
for b, _, _ in parts["Torso"]: assert box(b)[2][0] >= -7 - 1e-6, ("Torso devant z = -7", b)
for b, _, _ in parts["Hand"]: assert box(b)[2][0] >= -3 - 1e-6 and box(b)[1][0] >= -1.8 - 1e-6, ("Hand", b)
names = {x["name"] for x in bones}
for x in bones:
    for b, tag, mir in parts[x["part"]]:
        if tag == x["name"] and (not mir or x["name"][0] != "*"):
            assert x["name"][0] != "*" or x["part"] not in ("Head", "Torso") or b[0] > 0, (x["name"], b)
            x["points"].append(b[:3])
    assert x["points"], ("os vide", x["name"])
    p = x["parent"]; assert p in names or p.replace("*", "") in ("Head", "Torso", "Shoulder", "Forearm") or p in ("Head", "Torso"), p

f = lambda v: ("%.2f" % v).rstrip("0").rstrip(".") if abs(v) >= .005 else "0"
def blk(b): return "{ " + ", ".join(f(v) for v in b) + " }"
vec = lambda t: "NONE" if not any(t) else "v(" + ", ".join(f(v) for v in t) + ")"
glow = ", ".join(f"[{C[n]}] = true" for n in GLOW)
out = ["-- Zone 7 : Yéti des avalanches (IMP-146), écrit par art/guardians/snow_yeti_guardian.py : modifier le script, pas ce bloc.",
       "-- D'après les créatures des Montagnes enneigées : bois de glace et rideau de glaçons du Givrélan, sommet enneigé et",
       "-- crinière d'aurore de l'Aurorynx, sapins du Sapinot, tourbillons de tempête du Chouragan, patins de luge de la Luglutre.",
       "GuardianSkins[7] = {", '\tName = "Yéti des avalanches",', "\tPalette = {"]
out += [f"\t\tColor3.fromRGB({rgb}), -- {i + 1} {n}" for i, (rgb, n) in enumerate(PALETTE)]
out += ["\t},", f"\tGlow = {{ {glow} }},", "\tEyes = {"] + [f"\t\t{blk(e)}," for e in eyes] + ["\t},", "\tBones = {"]
for name, blocks in parts.items():
    out.append(f"\t\t{name} = {{")
    out += [f"\t\t\t{blk(b)}," for b, _, _ in blocks]
    out.append("\t\t},")
out += ["\t},", "}", "", "-- --- GuardianBones ---", "do -- Zone 7 : Yéti des avalanches (écrit par art/guardians/snow_yeti_guardian.py)", "\tlocal b, bones = skeleton(7)"]
for x in bones:
    out.append(f'\tb("{x["name"]}", "{x["parent"]}", {vec(x["pivot"])}, {vec(x["sway"])}, {vec(x["flare"])}, ' + ", ".join(vec(p) for p in x["points"]) + ")")
out += ['\tfingers(b, bones, "*", 1.8, v(0, 0.5, -1.2), v(0, -0.85, -2.1), v(-3, -0.6, 0.6))', "end"]
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "snow_yeti_guardian.out.luau"), "w", encoding="utf-8", newline="\n").write("\n".join(out) + "\n")
n = sum(2 if x["name"][0] == "*" else 1 for x in bones) + 2 * 11   # + doigts : 2 × (3 doigts × 3 phalanges + pouce × 2)
print("blocs :", {k: len(v) for k, v in parts.items()}, "yeux :", len(eyes), "| os détaillés :", n, "(+ 13 os communs)")
