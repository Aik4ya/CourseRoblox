# Basilic des ruines, gardien des Ruines dégelées (zone 9, IMP-158).
# Lézard géant de pierre qui porte un temple en ruine sur son dos. Inspiré des créatures de la zone :
# dos de pavés moussus et fleuris de la Pavortue, tuiles ocre du Tuilangolin, yeux-tourelles et anneau de l'Anneléon,
# avant-bras en colonnes à frise de la Héronnade, couronne de tours, grand anneau et emblème doré du Serpanthéon.
# Même méthode que ice_predator_guardian.py : chaque bloc porte le nom de son os.
# Sortie : ruins_basilisk_guardian.out.luau (deux blocs à recopier dans GuardianSkins.luau et GuardianBones.luau).
import math, os

PALETTE = [
    ("124, 134, 108", "pierre"), ("100, 110, 88", "pierre ombrée"), ("74, 80, 66", "pierre sombre"),
    ("230, 222, 202", "pierre claire"), ("38, 32, 28", "creux"), ("208, 145, 60", "ocre"), ("184, 100, 58", "terre cuite"),
    ("168, 116, 58", "bronze"), ("111, 174, 152", "patine"), ("78, 138, 118", "patine sombre"),
    ("110, 154, 60", "mousse"), ("148, 188, 84", "mousse claire"), ("242, 210, 90", "fleur"), ("255, 210, 74", "lueur or"),
]
C = {n: i + 1 for i, (_, n) in enumerate(PALETTE)}
GLOW = ["lueur or"]

parts, bones, eyes = {}, [], []
cur = {"part": None, "bone": None}

def part(name): parts.setdefault(name, []); cur["part"], cur["bone"] = name, None
def bone(name, parent, pivot, sway=(0, 0, 0), flare=(0, 0, 0)):
    bones.append(dict(name=name, parent=parent, part=cur["part"], pivot=pivot, sway=sway, flare=flare, points=[])); cur["bone"] = name
def use(name): cur["bone"] = name
def a(x, y, z, sx, sy, sz, c, rot=None, mirror=False):
    parts[cur["part"]].append(([round(v, 2) for v in (x, y, z, sx, sy, sz)] + [C[c]] + (list(rot) if rot else []), cur["bone"], mirror))
def m(x, y, z, sx, sy, sz, c, rot=None):
    a(x, y, z, sx, sy, sz, c, rot)
    a(-x, y, z, sx, sy, sz, c, (rot[0], -rot[1], -rot[2]) if rot else None, mirror=True)

# Tête : lézard plat aux yeux-tourelles, emblème doré, couronne de tours, grand anneau ---------------------------------
part("Head")
a(0, 2, 1, 12.6, 6.4, 10.4, "pierre")                        # crâne
a(0, -1.2, 5.2, 11, 5, 2.6, "pierre ombrée")                 # nuque
a(0, 1.6, -4.6, 10.4, 4.6, 1.4, "pierre")                    # face
a(0, 5.35, 1, 10, .3, 8, "pierre sombre")                    # dalle du crâne
m(6.35, 1.2, 1, .3, .8, 8, "ocre")                           # frise des tempes
for X in (4.8,):                                             # tourelles des yeux (Anneléon)
    m(X, 4.2, -1.6, 4.4, 4.4, 4.4, "pierre claire")
    m(X, 4.2, -3.85, 3.4, 2.8, .3, "creux")                  # orbite (yeux : Eyes)
eyes += [[4.8, 4.2, -4.05, 2.8, 2, .3, C["lueur or"]], [-4.8, 4.2, -4.05, 2.8, 2, .3, C["lueur or"]]]
bone("*TurretCap", "Head", (4.8, 6.4, -1.6), (0, 8, 0), (0, 45, 0))   # créneaux qui pivotent
m(4.8, 6.7, -1.6, 4.8, .6, 4.8, "ocre")
for dx, dz in ((1.7, 1.7), (-1.7, 1.7), (1.7, -1.7), (-1.7, -1.7)):
    m(4.8 + dx, 7.6, -1.6 + dz, 1.2, 1.2, 1.2, "pierre")
bone("*Pupil", "Head", (4.5, 4, -4.3)); m(4.5, 4, -4.3, .7, 1.5, .3, "creux"); m(5.6, 4.7, -4.3, .5, .5, .3, "pierre claire")
bone("*Brow", "Head", (3, 5.9, -4)); m(4.6, 6, -4.3, 4.6, 1.1, 1.2, "pierre sombre", (0, 0, 14))
bone("Emblem", "Head", (0, 4.4, -4.2), (0, 0, 2), (0, 0, 45))      # emblème doré du Serpanthéon
a(0, 4.4, -4.35, 3, 3, .4, "bronze"); a(0, 4.4, -4.6, 2, 2, .2, "patine"); a(0, 4.4, -4.75, 1, 1, .2, "lueur or")
bone("Snout", "Head", (0, 0, -5.2), (1, 0, 0), (6, 0, 0))
a(0, .2, -7.4, 9.4, 3.4, 4.6, "pierre"); a(0, 2.1, -7, 4, .8, 3.6, "pierre claire")
m(1.8, .9, -9.75, 1, .6, .3, "creux")                        # narines
a(0, -1, -9.75, 9, .6, .3, "ocre")                           # frise de la lèvre
m(3.6, -2.2, -8.6, 1, 1.8, 1, "pierre claire"); m(1.4, -2, -9.2, .8, 1.4, .8, "pierre claire")   # crocs du haut
use(None)
a(0, -2.6, -1.5, 10, 3.6, 9, "creux")                        # gueule
m(4.2, -2.4, -4.6, .9, 1.6, .9, "pierre claire")             # crocs du fond
bone("Jaw", "Head", (0, -3.8, 3))
a(0, -4.8, -2.2, 10, 1.8, 10, "pierre ombrée"); a(0, -4.6, -7.6, 8.6, 1.8, 3, "pierre")
m(2.6, -3.4, -8.4, .8, 1.4, .8, "pierre claire"); m(4.1, -3.5, -6, .8, 1.2, .8, "pierre claire")   # crocs du bas
m(5.05, -4.8, -3, .3, .6, 6, "ocre")
bone("Tongue", "Jaw", (0, -3.7, -3), (6, 10, 0), (10, 0, 0))       # langue fourchue
a(0, -3.6, -6, 1.4, .5, 5, "terre cuite"); m(.5, -3.6, -9, .5, .4, 1.2, "terre cuite")
bone("Dewlap1", "Jaw", (0, -5.7, -3), (6, 0, 4), (-18, 0, 0)); a(0, -6.4, -3, 4.4, 1.4, 3.4, "ocre")   # fanon de tuiles
bone("Dewlap2", "Dewlap1", (0, -7.1, -2.6), (6, 0, 5), (-14, 0, 0)); a(0, -7.6, -2.6, 3.2, 1.2, 2.8, "terre cuite")
bone("Dewlap3", "Dewlap2", (0, -8.2, -2.2), (8, 0, 6), (-10, 0, 0)); a(0, -8.6, -2.2, 2, 1, 2.2, "ocre")
bone("Crown", "Head", (0, 5.4, 1.2), (.5, 0, .5))
a(0, 5.8, 1.2, 6.4, .8, 5, "pierre sombre"); a(0, 5.8, -1.45, 6.6, .6, .3, "ocre")
for i, (X, Z, H) in enumerate(((0, -.4, 4.2), (2, .2, 3), (-2, .2, 3), (1.4, 2.8, 2.4), (-1.4, 2.8, 2.4))):
    bone(f"CrownTower{i + 1}", "Crown", (X, 6.2, Z), (2, 0, 2), (-6, 0, 0))
    a(X, 6.2 + H / 2, Z, 1.1, H, 1.1, "pierre claire"); a(X, 6.6 + H, Z, 1.8, .8, 1.8, "ocre")
bone("Halo", "Head", (0, 9.6, 6), (0, 0, 2), (0, 0, 45))          # grand anneau à tourelles, ouvert en bas
for k in range(16):
    th = 2 * math.pi * k / 16
    if abs(th - math.pi) < 1.2:
        continue
    X, Y = 5.6 * math.sin(th), 9.6 + 5.6 * math.cos(th)
    if k in (2, 14):
        a(X, Y, 6, 2.2, 2.2, 1.8, "ocre"); a(X, Y, 5.05, 1, 1, .2, "bronze")
    else:
        a(X, Y, 6, 1.8, 1.8, 1.4, ("pierre", "pierre claire")[k % 2])
a(0, 15.6, 6, 2.4, 1.4, 2.2, "pierre claire"); a(0, 16.6, 6, 3, .8, 2.6, "ocre")   # tourelle du sommet

# Cou (copié sur les trois os) : tuiles du Tuilangolin -------------------------------------------------------------
part("Neck")
a(0, 0, 0, 7, 6.4, 8, "pierre"); a(0, -3.3, 0, 7.4, .6, 8.2, "pierre ombrée")
for i, Z in enumerate((-2.6, 0, 2.6)):
    a(0, 3.4, Z, 6, .8, 2.4, ("ocre", "terre cuite")[i % 2])
m(3.6, .4, 0, .3, .8, 8, "ocre")

# Torse : dos de pavés moussus et fleuris, colonnes brisées, médaillon, queue de tuiles ------------------------------
part("Torso")
a(0, -1, .4, 22, 12.4, 13, "pierre"); a(0, -.5, -6.2, 13, 8, .6, "pierre ombrée")
a(0, 2.6, -6.6, 14, 1, .6, "ocre")                           # frise du poitrail
a(0, -1, -6.7, 3.4, 3.4, .4, "bronze"); a(0, -1, -6.9, 2, 2, .2, "patine")
m(11.1, -1, .4, .3, 1, 11, "ocre")                           # frises des flancs
a(0, 5.6, 1.2, 19, 1.6, 12, "pierre sombre")                 # joints des pavés
TONES = ("pierre", "pierre claire", "pierre ombrée")
for i, X in enumerate((-6.6, -2.2, 2.2, 6.6)):
    for j, Z in enumerate((-3, 1.2, 5.4)):
        a(X, 6.7, Z, 4, 1.2, 3.8, TONES[(i + 2 * j) % 3])
for X, Z in ((-4.4, -.9), (4.4, 3.3), (0, -.9), (-6.6, 3.3)):
    a(X, 6.5, Z, 1.6, 1, 1.6, "mousse")                      # mousse dans les joints
for i, (X, Z) in enumerate(((-2.2, -3), (6.6, -3), (-6.6, 5.4))):
    bone(f"Flower{i + 1}", "Torso", (X, 7.3, Z), (6, 0, 6), (-10, 0, 0))
    a(X, 7.8, Z, .4, 1, .4, "mousse claire"); a(X, 8.5, Z, 1.2, .6, 1.2, "fleur")
for i, (X, Z, H, whole, s) in enumerate(((6.6, 1.2, 6.5, False, 1), (-6.6, 1.2, 8, True, -1), (2.2, 5.4, 4, False, -1))):
    bone(f"Column{i + 1}", "Torso", (X, 7.3, Z), (1, 0, 1), (0, 0, 6 * s))   # colonnes du temple, sur le dos
    a(X, 7.7, Z, 3, .8, 3, "pierre ombrée"); a(X, 8.1 + H / 2, Z, 2.2, H, 2.2, "pierre claire")
    a(X, 8.1 + H * .62, Z, 2.4, .5, 2.4, "ocre")
    if whole:
        a(X, 8.55 + H, Z, 3.2, .9, 3.2, "pierre"); a(X, 9.25 + H, Z, 1.6, .5, 1.6, "mousse")
    else:
        a(X + .4, 8.5 + H, Z, 1.2, .8, 1.2, "pierre claire"); a(X - .4, 8.3 + H, Z, .9, .4, .9, "mousse")
bone("Rump", "Torso", (0, -2, 6.8), (.6, 2, 0), (3, 0, 0)); a(0, -2.4, 9.4, 16, 8.6, 5.6, "pierre"); a(0, 2, 9.4, 12, .5, 4.6, "pierre sombre")
up = "Rump"
for i in range(8):                                          # queue de lézard couverte de tuiles
    t = i / 7; y = round(-1 - 1.6 * t, 2); z = round(12.8 + 2.6 * i, 2); w = round(4.6 - 2.6 * t, 2)
    name = f"Tail{i + 1}"; bone(name, up, (0, y, z - 1.3), (0, 14, 0) if i == 0 else (0, 8, 0), (8, 0, 0) if i == 0 else (3, 0, 0))
    a(0, y, z, w, round(w * .8, 2), 2.6, ("pierre", "pierre ombrée")[i % 2]); a(0, round(y + w * .4 + .25, 2), z, round(w * .8, 2), .5, 2.2, ("ocre", "terre cuite")[i % 2])
    up = name
bone("TailTip", up, (0, -2.6, 31.3), (0, 10, 0), (-10, 0, 0)); a(0, -2.6, 32.4, 1.6, 1, 2.2, "ocre"); a(0, -2.6, 33.9, .8, .6, .8, "bronze")

# Épaule : frise et tuiles qui se soulèvent quand il rugit -----------------------------------------------------------
part("Shoulder")
a(0, 0, 0, 7, 7.4, 7.4, "pierre"); a(0, 4.1, 0, 7.4, .8, 7.6, "pierre ombrée"); a(3.6, 1, 0, .3, 1, 7, "ocre")
for i, Z in enumerate((-2.4, 0, 2.4)):
    bone(f"*ShoulderTile{i + 1}", "*Shoulder", (-1, 4.8, Z), (0, 0, 3), (0, 0, -22))
    a(1.2, 5, Z, 5, .7, 2.6, ("ocre", "terre cuite")[i % 2], (0, 0, -14))
a(-2, 4.7, 2.4, 1.6, .8, 1.6, "mousse")

# Bras : tuiles sur le haut ; avant-bras en colonne cannelée de la Héronnade, lierre qui pend --------------------------
part("UpperArm")
a(0, 0, 0, 4.8, 4.6, 17, "pierre"); a(0, 0, 6.6, 5, 4.8, .8, "pierre ombrée"); a(0, 0, -6.6, 5, 4.8, .8, "pierre ombrée")
for i, Z in enumerate((-4, 0, 4)):
    a(0, 2.5, Z, 4, .5, 2.6, ("ocre", "terre cuite")[i % 2])
part("Forearm")
a(0, 0, .6, 4.4, 4.4, 13, "pierre claire")
a(0, 0, -6.2, 5.6, 5.4, 1.6, "pierre"); a(0, 0, 7.4, 5.6, 5.4, 1.6, "pierre")       # chapiteau et base
a(2.25, 0, .6, .2, 1, 10.6, "pierre ombrée"); a(-2.25, 0, .6, .2, 1, 10.6, "pierre ombrée")   # cannelures
a(0, 2.25, .6, 1, .2, 10.6, "pierre ombrée"); a(0, -2.25, .6, 1, .2, 10.6, "pierre ombrée")
a(0, 0, -3.6, 4.8, 4.8, 1, "ocre"); a(2.45, 0, -3.6, .2, 1.4, 1.4, "bronze")           # frise et emblème
for L, Z in (("A", 2.6), ("B", -1)):
    bone(f"*Vine{L}", "*Forearm", (2.5, 2.2, Z), (14, 0, 10), (0, 0, 30))
    a(2.6, .8, Z, .5, 2.8, .5, "mousse"); a(2.6, -1, Z, .9, .9, .9, "mousse claire")

# Main : patte de pierre, phalanges de bronze, griffes de patine (mêmes points que le Prédateur du givre) --------------
part("Hand")
a(0, .4, 1, 5.6, 3.6, 4.2, "pierre"); a(0, 2.4, 1, 4.4, .6, 3.4, "pierre ombrée"); a(0, -1.5, 1, 3.4, .5, 2.8, "patine sombre")
a(0, .4, 3.3, 6, 4, .6, "ocre")
for X in (-1.8, 0, 1.8):
    a(X, .5, -1.2, 1.6, 2.3, 1.8, "bronze"); a(X, -.85, -2.1, 1.1, 1.8, 1.7, "patine")
a(-3, -.6, .6, 1.4, 1.9, 2.6, "bronze")

# Vérifications : limites de GuardianSkins, un point par bloc d'os, aucun os vide ------------------------------------
def box(b): return [(b[i] - b[3 + i] / 2, b[i] + b[3 + i] / 2) for i in range(3)]
for b, _, _ in parts["Torso"]: assert box(b)[2][0] >= -7 - 1e-6, ("Torso devant z = -7", b)
for b, _, _ in parts["Hand"]: assert box(b)[2][0] >= -3 - 1e-6 and box(b)[1][0] >= -1.8 - 1e-6, ("Hand", b)
for name in ("UpperArm", "Forearm"):
    for b, _, _ in parts[name]: assert max(abs(box(b)[0][0]), box(b)[0][1], abs(box(b)[1][0]), box(b)[1][1]) <= 3.2, (name, b)
names = {x["name"] for x in bones}
for x in bones:
    for b, tag, mir in parts[x["part"]]:
        if tag == x["name"] and (not mir or x["name"][0] != "*"):
            assert x["name"][0] != "*" or x["part"] not in ("Head", "Torso") or b[0] > 0, (x["name"], b)
            x["points"].append(b[:3])
    assert x["points"], ("os vide", x["name"])
    p = x["parent"]; assert p in names or p.replace("*", "") in ("Head", "Torso", "Shoulder", "Forearm"), p
seen = {}
for name, blocks in parts.items():                          # deux os ne partagent jamais un centre de bloc
    for b, tag, _ in blocks:
        k = (name, round(b[0], 2), round(b[1], 2), round(b[2], 2))
        assert seen.setdefault(k, tag) == tag, ("centre partagé", k)

f = lambda v: ("%.2f" % v).rstrip("0").rstrip(".") if abs(v) >= .005 else "0"
def blk(b): return "{ " + ", ".join(f(v) for v in b) + " }"
vec = lambda t: "NONE" if not any(t) else "v(" + ", ".join(f(v) for v in t) + ")"
glow = ", ".join(f"[{C[n]}] = true" for n in GLOW)
out = ["-- Zone 9 : Basilic des ruines (IMP-158), écrit par art/guardians/ruins_basilisk_guardian.py : modifier le script, pas ce bloc.",
       "-- D'après les créatures des Ruines dégelées : pavés moussus de la Pavortue, tuiles du Tuilangolin, yeux-tourelles et",
       "-- anneau de l'Anneléon, colonnes de la Héronnade, couronne de tours, anneau et emblème doré du Serpanthéon.",
       "GuardianSkins[9] = {", '\tName = "Basilic des ruines",', "\tPalette = {"]
out += [f"\t\tColor3.fromRGB({rgb}), -- {i + 1} {n}" for i, (rgb, n) in enumerate(PALETTE)]
out += ["\t},", f"\tGlow = {{ {glow} }},", "\tEyes = {"] + [f"\t\t{blk(e)}," for e in eyes] + ["\t},", "\tBones = {"]
for name, blocks in parts.items():
    out.append(f"\t\t{name} = {{")
    out += [f"\t\t\t{blk(b)}," for b, _, _ in blocks]
    out.append("\t\t},")
out += ["\t},", "}", "", "-- --- GuardianBones ---", "do -- Zone 9 : Basilic des ruines (écrit par art/guardians/ruins_basilisk_guardian.py)", "\tlocal b, bones = skeleton(9)"]
for x in bones:
    out.append(f'\tb("{x["name"]}", "{x["parent"]}", {vec(x["pivot"])}, {vec(x["sway"])}, {vec(x["flare"])}, ' + ", ".join(vec(p) for p in x["points"]) + ")")
out += ['\tfingers(b, bones, "*", 1.8, v(0, 0.5, -1.2), v(0, -0.85, -2.1), v(-3, -0.6, 0.6))', "end"]
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "ruins_basilisk_guardian.out.luau"), "w", encoding="utf-8", newline="\n").write("\n".join(out) + "\n")
n = sum(2 if x["name"][0] == "*" else 1 for x in bones) + 2 * 11   # + doigts : 2 × (3 doigts × 3 phalanges + pouce × 2)
print("blocs :", {k: len(v) for k, v in parts.items()}, "yeux :", len(eyes), "| os détaillés :", n, "(+ 13 os communs)")
