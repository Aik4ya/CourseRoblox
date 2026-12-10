# Prédateur du givre, gardien du Royaume de glace (zone 8, IMP-151).
# Tigre à dents de sabre en armure de glace royale, figé par la magie du temps. Inspiré des créatures de la zone :
# crocs en stalactites et gantelets crénelés du Tourmorse, sablier du Sablingouin, queue-horloge de l'Herminute,
# couronne de flèches et pendeloques du Cygnelustre, cadran flottant et gouttes figées de la Chronocorne.
# Même méthode que snow_yeti_guardian.py : chaque bloc porte le nom de son os.
# Sortie : ice_predator_guardian.out.luau (deux blocs à recopier dans GuardianSkins.luau et GuardianBones.luau).
import math, os

PALETTE = [
    ("244, 247, 252", "marbre"), ("217, 226, 240", "marbre ombré"), ("176, 190, 214", "marbre sombre"),
    ("24, 26, 44", "creux"), ("143, 208, 240", "glace"), ("214, 242, 255", "glace claire"), ("63, 134, 200", "glace sombre"),
    ("95, 230, 244", "lueur givre"), ("30, 58, 122", "bleu profond"), ("47, 90, 168", "bleu royal"),
    ("154, 92, 240", "magie du temps"), ("201, 166, 255", "sable du temps"),
]
C = {n: i + 1 for i, (_, n) in enumerate(PALETTE)}
GLOW = ["lueur givre", "magie du temps"]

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

# Tête : tigre blanc à rayures bleu profond, crocs-sabres, couronne de flèches, cadran flottant -----------------------
part("Head")
a(0, 2.2, .8, 12.4, 8, 10.6, "marbre")                       # crâne
a(0, -1.4, 4.8, 11, 5, 3, "marbre ombré")                    # nuque
a(0, .6, -4.8, 9.6, 6.4, 1.4, "marbre")                      # face
a(0, 5.1, -4.75, 1.2, 2.6, 1.6, "bleu profond")              # rayures du front
m(2.8, 5, -4.7, 1, 2, 1.4, "bleu profond", (0, 0, -18))
m(5.4, 3.2, -3.6, 1.6, .8, 3, "bleu profond")                # rayures des tempes
m(3, 1.9, -5.6, 3.6, 2.6, .5, "creux")                       # orbites (yeux : Eyes)
eyes += [[3, 1.8, -5.95, 2.8, 1.8, .4, C["lueur givre"], 0, 0, 12], [-3, 1.8, -5.95, 2.8, 1.8, .4, C["lueur givre"], 0, 0, -12]]
bone("*Pupil", "Head", (2.6, 1.6, -6.25)); m(2.6, 1.6, -6.25, .7, 1.5, .3, "creux"); m(3.6, 2.3, -6.25, .5, .5, .3, "glace claire")
bone("*Brow", "Head", (1, 3.6, -5.7)); m(3.2, 3.9, -5.9, 4.4, 1.3, 1.8, "marbre sombre", (0, 0, 14))
bone("Snout", "Head", (0, -.4, -5.4), (1, 0, 0), (8, 0, 0))
a(0, -.6, -6.8, 6.4, 3.6, 2.8, "marbre"); a(0, 1.4, -6.2, 3, 1.2, 2, "marbre ombré")
m(2.4, -1, -8.05, 1.4, .3, .3, "bleu profond"); m(2.6, -.4, -8.05, 1.2, .3, .3, "bleu profond")   # moustaches
bone("Nose", "Snout", (0, .4, -8.2), (4, 2, 0), (12, 0, 0)); a(0, .5, -8.6, 2.6, 1.4, .8, "bleu profond"); a(.6, .9, -9.05, .8, .4, .2, "glace claire")
for s, side in ((1, "Right"), (-1, "Left")):                 # crocs-sabres du Tourmorse, chacun son os
    bone(f"{side}Saber", "Snout", (2.2 * s, -2, -7), (2, 0, 0), (-6, 0, 0))
    a(2.2 * s, -2.3, -7, 1.9, .6, 1.9, "bleu royal"); a(2.2 * s, -4.6, -7, 1.4, 4.6, 1.4, "glace claire"); a(2.2 * s, -7.4, -7, 1, 1, 1, "glace")
use(None)
a(0, -3.2, .4, 9.6, 4.4, 8.6, "creux")                       # gueule
m(4.3, -2.9, -4.4, 1, 1.8, 1, "glace claire")                # crocs du fond
bone("Jaw", "Head", (0, -4.9, 3)); a(0, -5.7, -.6, 9.4, 1.9, 9, "marbre ombré"); a(0, -5.6, -6, 6, 2, 3.6, "marbre")
m(1.2, -4.3, -7.3, .9, 1.6, .9, "glace claire")              # crocs du bas
bone("Tongue", "Jaw", (0, -4.6, -2.2), (4, 3, 0), (8, 0, 0)); a(0, -4.5, -4.4, 3.2, .6, 4.6, "bleu royal")
bone("Chin1", "Jaw", (0, -6.6, -6.2), (6, 0, 5), (-20, 0, 0)); a(0, -7.3, -6.2, 1.2, 1.4, 1.2, "glace claire")   # pendeloques du menton
bone("Chin2", "Chin1", (0, -8, -6.2), (8, 0, 6), (-14, 0, 0)); a(0, -8.5, -6.2, .5, 1, .5, "glace")
bone("Chin3", "Chin2", (0, -9, -6.2), (10, 0, 8), (-10, 0, 0)); a(0, -9.5, -6.2, 1, 1, 1, "lueur givre")
bone("*Cheek", "Head", (6, 2.4, -1.6), (0, 0, 3), (0, 0, 10)); m(6.6, -.6, -1.6, 2.2, 6, 6, "marbre ombré", (0, 0, 10)); m(7.7, -.2, -1.6, .3, 1, 4, "bleu profond", (0, 0, 10))
for i, (Z, L) in enumerate(((-3.2, 1.6), (0, 2.4))):        # pendeloques des joues
    bone(f"*Pendant{i + 1}", "*Cheek", (6.8, -3.6, Z), (6, 0, 6), (14, 0, 0)); m(6.8, -3.6 - L / 2, Z, .5, L, .5, "glace claire"); m(6.8, -4.1 - L, Z, .9, .9, .9, "lueur givre" if i else "glace")
bone("*Ear", "Head", (4.6, 6, 2), (2, 0, 3), (0, 0, -10)); m(4.9, 7.2, 2, 2.6, 2.6, 1.8, "marbre"); m(4.9, 7.2, 1.05, 1.6, 1.6, .3, "bleu royal")
bone("Crown", "Head", (0, 6.2, .4), (.5, 0, .5)); a(0, 6.6, .4, 8, .8, 6.4, "glace claire"); a(0, 6.6, -2.95, 8.4, .6, .3, "bleu profond")
for i, (X, Z, H) in enumerate(((0, -2.2, 4.4), (2.6, -1.8, 3.2), (-2.6, -1.8, 3.2), (1.6, 2.4, 2.4), (-1.6, 2.4, 2.4))):
    bone(f"CrownSpire{i + 1}", "Crown", (X, 7, Z), (2, 0, 2), (-4, 0, 0)); a(X, 7 + H / 2, Z, 1, H, 1, "glace"); a(X, 7.4 + H, Z, .7, .8, .7, "lueur givre")
bone("Dial", "Head", (0, 9.6, 5.4), (0, 0, 2), (0, 0, 20))  # cadran de la Chronocorne, derrière la tête
for k in range(12):
    th = 2 * math.pi * k / 12
    a(round(3.6 * math.sin(th), 2), round(9.6 + 3.6 * math.cos(th), 2), 5.4, .9, .9, .5, "magie du temps" if k % 3 == 0 else ("glace sombre", "glace")[k % 2])
a(0, 9.6, 5.2, .9, .9, .9, "marbre")
bone("HandLong", "Dial", (0, 9.6, 5), (0, 0, 30), (0, 0, 160)); a(0, 11.1, 5.05, .4, 3, .3, "magie du temps")
bone("HandShort", "Dial", (0, 9.6, 4.95), (0, 0, 14), (0, 0, -90)); a(1, 9.6, 5, 2, .4, .3, "sable du temps")

# Cou (copié sur les trois os) : fourrure rayée, collier royal ------------------------------------------------------
part("Neck")
a(0, 0, 0, 7, 6.6, 8, "marbre"); a(0, 1.4, -2.2, 8, 5.2, 2.6, "marbre ombré"); a(0, 3.4, 1.6, 7.4, .6, 1.2, "bleu profond")
a(0, -3.1, 0, 7.6, .8, 8.4, "bleu profond"); a(0, -3.2, -4.25, 1.2, 1.2, .5, "lueur givre")

# Torse : sablier du Sablingouin au poitrail, rayures, caparaçon, créneaux du dos, queue-horloge ---------------------
part("Torso")
a(0, -1, .4, 22, 13.4, 13, "marbre"); a(0, 0, -6.15, 13, 9, .7, "marbre ombré"); a(0, 6.2, .4, 18.4, 1.4, 12, "marbre ombré")
m(11.1, 0, -2, .4, 8, 1.4, "bleu profond"); m(11.1, -.6, 2.6, .4, 7, 1.4, "bleu profond")
a(0, 6.95, -2.4, 14, .3, 1.4, "bleu profond"); a(0, 6.95, 2.6, 12, .3, 1.4, "bleu profond")
for X in (-7.2, -2.4, 2.4, 7.2):                             # créneaux de la tourelle, sur le dos
    a(X, 7.7, 5.2, 2, 1.6, 2, "marbre ombré")
bone("Hourglass", "Torso", (0, 0, -6.6), (0, 0, 2), (0, 0, 180))   # se retourne quand il rugit
a(0, 3.6, -6.6, 5.2, .8, .8, "glace sombre"); a(0, -3.6, -6.6, 5.2, .8, .8, "glace sombre")
a(0, 1.9, -6.5, 4, 2.6, .7, "glace claire"); a(0, -1.9, -6.5, 4, 2.6, .7, "glace claire"); a(0, 0, -6.5, 1, 1.2, .7, "glace claire")
a(0, 2.4, -6.82, 3.2, 1.4, .3, "sable du temps"); a(0, -2.6, -6.82, 3.2, 1.2, .3, "sable du temps"); a(0, 0, -6.82, .4, 2.2, .3, "magie du temps")
for i, Z in enumerate((-3, 2.6)):                            # caparaçon de la Chronocorne
    bone(f"*Drape{i + 1}", "Torso", (11.4, 1, Z), (2, 0, 2), (0, 0, 8))
    m(11.4, -2.4, Z, .6, 7, 4.4, "bleu profond"); m(11.45, -6.2, Z, .7, .6, 4.4, "lueur givre"); m(11.8, -2, Z, .2, 2, 1.6, "marbre")
bone("Rump", "Torso", (0, -2, 6.8), (.6, 2, 0), (3, 0, 0)); a(0, -3, 9.4, 16, 9, 5, "marbre"); a(0, 1.6, 9.4, 12, .3, 1.4, "bleu profond")
up = "Rump"
for i in range(6):                                          # queue-horloge de l'Herminute
    t = i / 5; y = round(.6 + 7 * t * t, 2); z = round(12.4 + 2.6 * i - .6 * i * t, 2); w = round(3.2 - .9 * t, 2)
    name = f"Tail{i + 1}"; bone(name, up, (0, y, z - 1.2), (4, 8, 0) if i else (6, 12, 0), (16, 0, 0) if i == 0 else (6, 0, 0))
    a(0, y, z, w, w, 2.4, ("glace sombre", "glace claire")[i % 2]); a(round(w / 2 + .1, 2), y, z, .2, .5, .5, "marbre"); a(-round(w / 2 + .1, 2), y, z, .2, .5, .5, "marbre")
    up = name
bone("TailHand", up, (0, 7.6, 23.6), (6, 6, 0), (-20, 0, 0)); a(0, 7.6, 25.4, .5, .5, 3, "magie du temps"); a(0, 7.6, 27.3, 1.6, .8, 1, "magie du temps")

# Épaule : spalière crénelée, pendeloques -----------------------------------------------------------------------------
part("Shoulder")
a(0, 0, 0, 7, 7.4, 7.4, "marbre"); a(0, 4.2, 0, 7.4, 1.2, 7.6, "glace sombre")
for X, Z in ((-2.6, -2.6), (2.6, -2.6), (-2.6, 2.6), (2.6, 2.6), (0, -2.6), (0, 2.6)):
    a(X, 5.5, Z, 1.6, 1.4, 1.6, "glace")
a(3.55, 1, 0, .3, 2.2, 2.2, "bleu profond")
for i, (X, Z, L, c) in enumerate(((2.4, -2.4, 1.6, "glace"), (3.3, 0, 2.4, "lueur givre"), (2.4, 2.4, 1.4, "glace"))):
    bone(f"*ShoulderPendant{i + 1}", "*Shoulder", (X, -3.7, Z), (6, 0, 6), (14, 0, 0)); a(X, -3.7 - L / 2, Z, .5, L, .5, "glace claire"); a(X, -4.2 - L, Z, .9, .9, .9, c)

# Bras : rayures ; gantelet crénelé du Tourmorse et gouttes figées autour de l'avant-bras ----------------------------
part("UpperArm")
a(0, 0, 0, 4.8, 4.6, 17, "marbre"); a(0, 0, -4, 5, 4.8, 1, "bleu profond"); a(0, 0, 3, 5, 4.8, 1, "bleu profond")
part("Forearm")
a(0, 0, .6, 4.6, 4.4, 15.4, "marbre"); a(0, 0, -3.6, 5.2, 5, 5.6, "glace sombre"); a(0, 0, -.5, 5.2, 5, .6, "bleu profond")
for X, Z in ((-1.6, -5.6), (1.6, -5.6), (-1.6, -1.6), (1.6, -1.6)):
    a(X, 2.9, Z, 1.2, .8, 1.2, "glace")
a(2.65, 0, -3.6, .2, 1.4, 1.4, "lueur givre")
for L, Z in (("A", 2.4), ("B", 5.4)):
    bone(f"*Drop{L}", "*Forearm", (0, 0, Z), (0, 0, 25), (0, 0, 90))
    a(2.9, 1.2, Z, .8, 1.2, .8, "magie du temps"); a(-2.9, -1, Z, .8, 1.2, .8, "magie du temps"); a(2.9, 2.1, Z, .5, .5, .5, "sable du temps")

# Main : patte rayée, griffes de cristal (doigts : fingers(), mêmes points que le Yéti) ------------------------------
part("Hand")
a(0, .4, 1, 5.6, 3.6, 4.2, "marbre"); a(0, 2.4, 1, 4.4, .6, 3.4, "marbre ombré"); a(0, -1.5, 1, 3.4, .5, 2.8, "bleu royal")
for X in (-1.8, 0, 1.8):
    a(X, .5, -1.2, 1.6, 2.3, 1.8, "marbre ombré"); a(X, -.85, -2.1, 1.1, 1.8, 1.7, "glace claire")
a(-3, -.6, .6, 1.4, 1.9, 2.6, "marbre ombré")
a(-1.2, 2.8, 1, .6, .2, 3, "bleu profond"); a(1.2, 2.8, 1, .6, .2, 3, "bleu profond")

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
out = ["-- Zone 8 : Prédateur du givre (IMP-151), écrit par art/guardians/ice_predator_guardian.py : modifier le script, pas ce bloc.",
       "-- D'après les créatures du Royaume de glace : crocs-sabres et gantelets crénelés du Tourmorse, sablier du Sablingouin,",
       "-- queue-horloge de l'Herminute, couronne et pendeloques du Cygnelustre, cadran et gouttes figées de la Chronocorne.",
       "GuardianSkins[8] = {", '\tName = "Prédateur du givre",', "\tPalette = {"]
out += [f"\t\tColor3.fromRGB({rgb}), -- {i + 1} {n}" for i, (rgb, n) in enumerate(PALETTE)]
out += ["\t},", f"\tGlow = {{ {glow} }},", "\tEyes = {"] + [f"\t\t{blk(e)}," for e in eyes] + ["\t},", "\tBones = {"]
for name, blocks in parts.items():
    out.append(f"\t\t{name} = {{")
    out += [f"\t\t\t{blk(b)}," for b, _, _ in blocks]
    out.append("\t\t},")
out += ["\t},", "}", "", "-- --- GuardianBones ---", "do -- Zone 8 : Prédateur du givre (écrit par art/guardians/ice_predator_guardian.py)", "\tlocal b, bones = skeleton(8)"]
for x in bones:
    out.append(f'\tb("{x["name"]}", "{x["parent"]}", {vec(x["pivot"])}, {vec(x["sway"])}, {vec(x["flare"])}, ' + ", ".join(vec(p) for p in x["points"]) + ")")
out += ['\tfingers(b, bones, "*", 1.8, v(0, 0.5, -1.2), v(0, -0.85, -2.1), v(-3, -0.6, 0.6))', "end"]
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "ice_predator_guardian.out.luau"), "w", encoding="utf-8", newline="\n").write("\n".join(out) + "\n")
n = sum(2 if x["name"][0] == "*" else 1 for x in bones) + 2 * 11   # + doigts : 2 × (3 doigts × 3 phalanges + pouce × 2)
print("blocs :", {k: len(v) for k, v in parts.items()}, "yeux :", len(eyes), "| os détaillés :", n, "(+ 13 os communs)")
