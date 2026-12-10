# Crapaud-idole, gardien de la Jungle antique (zone 10, IMP-174).
# Grenouille géante aux couleurs de poison (dos rouge tacheté de noir, membres bleus, ventre jaune) qui porte un masque de
# temple. Inspiré des créatures de la zone : grenouille jaune et broméliades du Capybrome, taches de jade du Toucanjade,
# masque de pierre gravé du Masquapir, coiffe de plumes en éventail du Jaguaroi, bracelets d'or et lianes fleuries du
# Gorillamide. Même méthode que ruins_basilisk_guardian.py : chaque bloc porte le nom de son os.
# Sortie : idol_toad_guardian.out.luau (deux blocs à recopier dans GuardianSkins.luau et GuardianBones.luau).
import math, os

PALETTE = [
    ("222, 56, 44", "rouge"), ("164, 36, 34", "rouge sombre"), ("34, 30, 36", "noir"), ("44, 104, 206", "bleu"),
    ("28, 70, 150", "bleu sombre"), ("246, 204, 64", "jaune"), ("252, 232, 150", "jaune clair"), ("184, 176, 148", "pierre"),
    ("124, 118, 98", "pierre sombre"), ("62, 174, 124", "jade"), ("36, 122, 88", "jade sombre"), ("226, 170, 52", "or"),
    ("80, 172, 66", "feuille"), ("46, 118, 50", "feuille sombre"), ("250, 140, 40", "orange"), ("236, 96, 150", "rose"),
    ("66, 150, 236", "plume bleue"), ("236, 112, 140", "langue"), ("30, 22, 26", "creux"), ("242, 236, 222", "blanc"),
    ("255, 210, 74", "lueur or"),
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

# Tête : large crâne de grenouille, gros yeux sur le dessus, masque de temple, coiffe de plumes -----------------------
part("Head")
a(0, 1, 1.5, 14, 5.6, 11, "rouge")                           # crâne large et plat
a(0, -1.6, 6, 12, 4.4, 2.6, "rouge sombre")                  # nuque
a(0, .6, -4.8, 12, 4, 1.8, "rouge")                          # museau, sous le masque
for X, Z, s in ((-3, 4.2, 1.6), (2.8, 5.6, 1.2), (0, 6.4, 1.4), (-5.4, 1.4, 1)):
    a(X, 3.95, Z, s, .3, s, "noir")                          # taches du crâne
m(7.15, 1.4, 1.5, .3, .6, 10, "jaune")                       # liseré jaune des tempes (la grenouille du Capybrome)
m(7.15, -.4, 2.4, .3, 1.4, 1.4, "noir")
m(4.6, 5, -1.4, 4.4, 4, 4.4, "rouge")                        # gros yeux sur le dessus
m(4.6, 5, -3.75, 3.6, 3.2, .3, "noir")                       # cerne noir : l'œil se lit, même rouge en NO MERCY
eyes += [[4.6, 5, -3.95, 2.8, 2.4, .3, C["lueur or"]], [-4.6, 5, -3.95, 2.8, 2.4, .3, C["lueur or"]]]
bone("*Pupil", "Head", (4.4, 4.8, -4.25)); m(4.4, 4.8, -4.25, 2, .7, .3, "creux"); m(5.6, 5.6, -4.25, .5, .5, .3, "blanc")
bone("*Brow", "Head", (3, 7.2, -2.6)); m(4.6, 7.4, -2.8, 4.8, 1, 1.6, "pierre", (0, 0, 12)); m(4.6, 8.05, -2.8, 4.2, .3, 1.2, "or", (0, 0, 12))
bone("Mask", "Head", (0, 1.5, -5.2), (.5, 0, 0), (-6, 0, 0))   # masque de temple (Masquapir)
a(0, 1.4, -5.8, 12.4, 5.2, 1.2, "pierre")
a(0, 4.3, -5.9, 12.8, .8, 1.4, "or"); a(0, -1.4, -5.9, 12.8, .6, 1.4, "pierre sombre")
a(0, 2.6, -6.55, 2.6, 2.6, .3, "jade"); a(0, 2.6, -6.8, 1.4, 1.4, .2, "or")
m(4, 1.2, -6.5, 2.2, 2.2, .2, "jade sombre"); m(4, 1.2, -6.65, 1, 1, .15, "jade")   # glyphes des joues (taches du Toucanjade)
m(2.2, .1, -6.5, .4, 2.6, .2, "pierre sombre"); a(0, .4, -6.5, 1.6, .4, .2, "pierre sombre")
m(1.2, -.6, -6.55, .8, .6, .2, "creux")                      # narines gravées
m(3.4, -2.1, -6, .8, 1.2, .8, "blanc"); m(1.4, -2, -6.1, .7, 1, .7, "blanc")   # crocs sculptés
m(6.6, 1.4, -5, 1, 2.4, 2.4, "or"); m(7.2, 1.4, -5, .2, 1.2, 1.2, "jade")       # disques d'oreilles
use(None)
a(0, -2.4, -1.2, 12, 2.4, 8, "creux")                        # gueule
bone("Jaw", "Head", (0, -3.6, 3.5))
a(0, -4.4, -1, 13, 1.8, 10.4, "jaune"); a(0, -3.5, -5.6, 12, .6, 1.2, "rouge sombre")
m(6.65, -4.4, -1, .3, .8, 8, "rouge")
bone("Tongue", "Jaw", (0, -3.3, 0), (4, 8, 0), (12, 0, 0))   # langue collante
a(0, -3.2, -2.6, 3, .6, 6, "langue"); a(0, -3.1, -5.4, 3.6, .8, 1.6, "langue")
bone("ThroatSac", "Jaw", (0, -5.4, 0), (3, 0, 0), (-16, 0, 0))   # sac vocal qui se gonfle
a(0, -6.4, -1.4, 8, 1.6, 6, "jaune clair")
bone("ThroatSac2", "ThroatSac", (0, -7.2, -1.2), (4, 0, 0), (-12, 0, 0)); a(0, -7.7, -1.2, 5.6, 1.2, 4.4, "jaune")
bone("Crown", "Head", (0, 4.2, 3.6), (.5, 0, .5))
a(0, 4.5, 3.6, 10, .8, 4, "or")
for X in (-3, 0, 3):
    a(X, 4.5, 1.55, 1.2, .5, .2, "jade")
PLUMES = ((-8, 5, "feuille"), (-6, 7, "rouge"), (-4, 9, "plume bleue"), (-2, 10.5, "feuille"), (0, 11.5, "orange"),
          (2, 10.5, "feuille"), (4, 9, "plume bleue"), (6, 7, "rouge"), (8, 5, "feuille"))
for i, (X, H, c) in enumerate(PLUMES):                       # coiffe de plumes en éventail (Jaguaroi)
    bone(f"Plume{i + 1}", "Crown", (X * .35, 4.9, 4.2), (2, 0, 2), (0, 0, -X * 2.5))
    for s in range(3):
        a(X * (.35 + .25 * s), 4.9 + H * (s + .5) / 3, 4.2, 1.4, H / 3 + .2, 1, c)
    a(X * 1.15, 5.5 + H, 4.2, 1.6, 1.2, 1.2, "jaune" if c != "feuille" else "orange")

# Cou (copié sur les trois os) ----------------------------------------------------------------------------------------
part("Neck")
a(0, 0, 0, 8, 6, 8, "rouge"); a(0, -3.2, 0, 8.4, .6, 8.2, "jaune"); a(0, 3.15, 0, 6, .3, 4, "rouge sombre")
m(4.15, .6, 0, .3, .6, 7, "jaune")

# Torse : dos tacheté, selle de pierre gravée, broméliades, lianes fleuries, pattes arrière repliées --------------------
part("Torso")
a(0, -1, .4, 22, 11.6, 13.4, "rouge"); a(0, -2.4, -6.4, 15, 7, .4, "jaune"); a(0, -6.3, 0, 18, 1, 11, "jaune")
m(11.15, 1.6, .4, .3, .8, 12, "jaune"); m(11.15, -3, .4, .3, 3, 11, "bleu")
m(11.3, -.6, -3, .3, 1.6, 1.6, "noir"); m(11.3, .2, 3.6, .3, 1.2, 1.2, "noir")
for X, Z, s in ((-7, -3, 2), (-2, -4.4, 1.4), (5.6, -3.6, 1.8), (8.4, 1.4, 1.4), (-5, 3, 1.6), (2, 5.4, 2), (-8.8, 5.8, 1.2)):
    a(X, 5.05, Z, s, .3, s, "noir")                          # taches du dos
a(0, 5.3, .6, 9, .8, 7, "pierre"); a(0, 5.85, .6, 7, .3, 5, "pierre sombre"); a(0, 6.1, .6, 2, .4, 2, "or")   # selle de temple
m(3.6, 5.9, -2.6, 1, .4, 1, "jade"); m(3.6, 5.9, 3.8, 1, .4, 1, "jade")
for i, (X, Z) in enumerate(((-7.2, -.8), (7.4, 4.6), (-6, 6.2))):   # broméliades du Capybrome
    bone(f"Bromeliad{i + 1}", "Torso", (X, 5.2, Z), (4, 0, 4), (-8, 0, 0))
    a(X + 1.4, 5.9, Z, 2.8, .6, 1, "feuille", (0, 0, -25)); a(X - 1.4, 5.9, Z, 2.8, .6, 1, "feuille", (0, 0, 25))
    a(X, 5.9, Z + 1.4, 1, .6, 2.8, "feuille sombre", (25, 0, 0)); a(X, 5.9, Z - 1.4, 1, .6, 2.8, "feuille sombre", (-25, 0, 0))
    a(X, 6.2, Z, 1.6, 1.2, 1.6, "feuille")
    bone(f"Bract{i + 1}", f"Bromeliad{i + 1}", (X, 6.8, Z), (6, 0, 6), (-12, 0, 0))
    a(X, 7.6, Z, 1.2, 1.6, 1.2, "orange"); a(X + .7, 7.2, Z, .6, 1, .6, "rose"); a(X, 8.7, Z, .8, .6, .8, "jaune")
for k, Z in enumerate((-2.4, 2.6)):                          # lianes fleuries qui pendent (Gorillamide)
    bone(f"*FlankVine{k + 1}", "Torso", (11.4, 4.6, Z), (6, 0, 10), (0, 0, 20))
    m(11.5, 3.2, Z, .6, 2.6, .6, "feuille sombre"); m(11.5, 1.4, Z + .3, .6, 1.2, .6, "feuille sombre")
    m(11.6, .3, Z + .3, 1.2, 1.2, 1.2, "rose" if k else "orange"); m(11.75, 3.6, Z + .7, .4, .6, 1.2, "feuille")
bone("Rump", "Torso", (0, -2, 6.8), (.6, 2, 0), (3, 0, 0))
a(0, -2.2, 9.2, 17, 8.4, 4.4, "rouge"); a(0, 2, 9.2, 12, .4, 3.6, "rouge sombre")
a(-3, 2.25, 9.6, 1.6, .3, 1.6, "noir"); a(4, 2.25, 8.6, 1.2, .3, 1.2, "noir")
bone("*Thigh", "Rump", (8.4, -2, 8), (1, 0, 1), (0, 0, -6))  # pattes arrière repliées
m(9.6, -2.6, 8.6, 5, 6, 8, "bleu"); m(9.6, .45, 7.4, 1.6, .3, 1.6, "noir"); m(12.15, -2.2, 9.4, .3, 1.4, 1.4, "noir")
bone("*Shin", "*Thigh", (9, -5, 5)); m(10.4, -5.4, 4.4, 3.6, 2.4, 6, "bleu sombre")
bone("*Foot", "*Shin", (10.6, -6.4, 1.6), (0, 4, 0), (0, 10, 0)); m(10.8, -6.6, .6, 4.4, .8, 3, "bleu")
for k, X in enumerate((9.2, 10.8, 12.4)):
    bone(f"*Toe{k + 1}", "*Foot", (X, -6.6, -.9), (4, 0, 0), (-10, 0, 0))
    m(X, -6.6, -1.6, 1, .8, 1.6, "bleu"); m(X, -6.6, -2.85, 1.3, .9, .9, "jaune clair")

# Épaule : peau tachetée, disque d'or, feuilles qui se dressent quand il rugit ------------------------------------------
part("Shoulder")
a(0, 0, 0, 7, 7.2, 7.4, "rouge"); a(0, 3.8, 0, 7.4, .6, 7.6, "rouge sombre"); a(3.65, 1, 0, .3, 1, 6.6, "jaune")
a(-1.6, 4.25, 1.6, 1.6, .3, 1.6, "noir")
a(3.75, -.8, -1, .5, 2.6, 2.6, "or"); a(4.05, -.8, -1, .2, 1.2, 1.2, "jade")
for i, Z in enumerate((-2.4, 0, 2.4)):
    bone(f"*ShoulderLeaf{i + 1}", "*Shoulder", (-1, 4.4, Z), (0, 0, 3), (0, 0, -20))
    a(1, 4.7, Z, 5, .5, 2.2, ("feuille", "feuille sombre")[i % 2], (0, 0, -14))

# Bras bleus tachetés, bracelets d'or du Gorillamide, lianes fleuries ---------------------------------------------------
part("UpperArm")
a(0, 0, 0, 4.8, 4.6, 17, "bleu"); a(0, 0, 6.6, 5, 4.8, .8, "bleu sombre"); a(0, 0, -6.6, 5, 4.8, .8, "bleu sombre")
a(0, 2.35, -3, 1.6, .3, 1.6, "noir"); a(-.8, 2.35, 3, 1.2, .3, 1.2, "noir"); a(2.45, .4, 0, .3, 1.4, 1.4, "noir")
part("Forearm")
a(0, 0, .6, 4.4, 4.4, 13, "bleu"); a(0, -2.25, .6, 3.4, .2, 10, "jaune clair")
a(0, 0, -5, 5, 5, 1.2, "or"); a(0, 0, 5.4, 5, 5, 1.2, "or")
a(2.55, 0, -5, .2, 1, 1, "jade"); a(0, 2.55, -5, 1, .2, 1, "jade"); a(-2.55, 0, -5, .2, 1, 1, "jade"); a(2.55, 0, 5.4, .2, 1, 1, "jade")
a(0, 2.25, 1.6, 1.4, .3, 1.4, "noir"); a(-2.25, .6, -1.6, .3, 1.2, 1.2, "noir")
for L, Z in (("A", 2.6), ("B", -1.6)):
    bone(f"*Vine{L}", "*Forearm", (2.5, 2.2, Z), (14, 0, 10), (0, 0, 30))
    a(2.6, .8, Z, .5, 2.8, .5, "feuille sombre"); a(2.6, -1, Z, .9, .9, .9, "rose" if L == "A" else "orange")

# Main : large patte de grenouille, doigts aux ventouses rondes (mêmes points que le Basilic) ---------------------------
part("Hand")
a(0, .2, 1, 6, 3, 4.4, "bleu"); a(0, 1.85, 1, 4.6, .3, 3.6, "bleu sombre"); a(0, -1.45, 1, 4, .3, 3, "jaune clair")
a(0, .3, 3.3, 6.2, 3.2, .6, "or")
for X in (-1.8, 0, 1.8):
    a(X, .5, -1.2, 1.5, 2, 1.8, "bleu"); a(X, -.85, -2.1, 1.7, 1.6, 1.7, "jaune clair")
a(-3, -.6, .6, 1.4, 1.9, 2.6, "bleu")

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
out = ["-- Zone 10 : Crapaud-idole (IMP-174), écrit par art/guardians/idol_toad_guardian.py : modifier le script, pas ce bloc.",
       "-- D'après les créatures de la Jungle antique : grenouille et broméliades du Capybrome, jade du Toucanjade, masque du",
       "-- Masquapir, coiffe de plumes du Jaguaroi, bracelets d'or et lianes fleuries du Gorillamide.",
       "GuardianSkins[10] = {", '\tName = "Crapaud-idole",', "\tPalette = {"]
out += [f"\t\tColor3.fromRGB({rgb}), -- {i + 1} {n}" for i, (rgb, n) in enumerate(PALETTE)]
out += ["\t},", f"\tGlow = {{ {glow} }},", "\tEyes = {"] + [f"\t\t{blk(e)}," for e in eyes] + ["\t},", "\tBones = {"]
for name, blocks in parts.items():
    out.append(f"\t\t{name} = {{")
    out += [f"\t\t\t{blk(b)}," for b, _, _ in blocks]
    out.append("\t\t},")
out += ["\t},", "}", "", "-- --- GuardianBones ---", "do -- Zone 10 : Crapaud-idole (écrit par art/guardians/idol_toad_guardian.py)", "\tlocal b, bones = skeleton(10)"]
for x in bones:
    out.append(f'\tb("{x["name"]}", "{x["parent"]}", {vec(x["pivot"])}, {vec(x["sway"])}, {vec(x["flare"])}, ' + ", ".join(vec(p) for p in x["points"]) + ")")
out += ['\tfingers(b, bones, "*", 1.8, v(0, 0.5, -1.2), v(0, -0.85, -2.1), v(-3, -0.6, 0.6))', "end"]
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "idol_toad_guardian.out.luau"), "w", encoding="utf-8", newline="\n").write("\n".join(out) + "\n")
n = sum(2 if x["name"][0] == "*" else 1 for x in bones) + 2 * 11   # + doigts : 2 × (3 doigts × 3 phalanges + pouce × 2)
print("blocs :", {k: len(v) for k, v in parts.items()}, "yeux :", len(eyes), "| os détaillés :", n, "(+ 13 os communs)")
