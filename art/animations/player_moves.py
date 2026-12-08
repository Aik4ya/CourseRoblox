"""Autres mouvements du joueur (IMP-120) : marche, saut, atterrissage, glissade, choc, vol, capture (IMP-123). R15, 30 i/s."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from clipkit import Rig, write  # noqa: E402

# Seules les rotations (et la position du bassin) comptent : les articulations n'ont pas à être placées.
chain = [("LowerTorso", None), ("UpperTorso", "LowerTorso"), ("Head", "UpperTorso")]
for s in ("Left", "Right"):
    chain += [(s + "UpperArm", "UpperTorso"), (s + "LowerArm", s + "UpperArm"), (s + "Hand", s + "LowerArm"),
              (s + "UpperLeg", "LowerTorso"), (s + "LowerLeg", s + "UpperLeg"), (s + "Foot", s + "LowerLeg")]
rig = Rig([(n, p, (0, 0, 0)) for n, p in chain])
clips = {}


def pose(drop=0, hips=(0, 0, 0), chest=(0, 0, 0), head=(0, 0, 0), ra=(0, 0, 0), la=(0, 0, 0), rl=(0, 0, 0), ll=(0, 0, 0)):
    """Bras : (avant, écart, coude). Jambes : (cuisse, genou, pied)."""
    out = {"LowerTorso": (hips, (0, drop, 0)), "UpperTorso": (chest,), "Head": (head,)}
    for side, s, arm, leg in (("Right", 1, ra, rl), ("Left", -1, la, ll)):
        out[side + "UpperArm"] = ((arm[0], 0, arm[1] * s),)
        out[side + "LowerArm"] = ((arm[2], 0, 0),)
        out[side + "UpperLeg"] = ((leg[0], 0, 2 * s),)
        out[side + "LowerLeg"] = ((leg[1], 0, 0),)
        out[side + "Foot"] = ((leg[2], 0, 0),)
    return out


def clip(name, length, frames, loop=False):
    """frames : (image, pose). Tête et avant-bras en léger retard sur le corps."""
    rig.begin(name)
    late = {"Head": 1, "RightLowerArm": 1, "LeftLowerArm": 1}
    for bone in frames[0][1]:
        keys = [(f, *p[bone]) for f, p in frames]
        if loop:
            rig.loop(bone, length, keys, late.get(bone, 0))
        else:
            for k in keys:
                rig.key(bone, k[0] + (late.get(bone, 0) if 0 < k[0] < length else 0), *k[1:])
    clips[name] = (rig.bake(length), length / 30, loop)


# Marche à 6 studs/s (checkpoint) : deux pas en 0,8 s, l'arrière du pied quitte le sol en dernier.
def step(a, up):
    front, back = (34, -8, -14), (-28, -14, 22)
    planted, lifted = (4, -6, 4), (26, -62, 6)
    right, left = ((planted, lifted) if a > 0 else (lifted, planted)) if up else ((front, back) if a > 0 else (back, front))
    swing = 0 if up else 34 * a
    return pose(drop=-0.04 if up else -0.3, hips=(-2, 0 if up else 8 * a, 2 * a if up else 0), chest=(-5, 0 if up else -14 * a, 0), head=(5, 0 if up else 6 * a, 0),
                ra=(-swing, 8, 34 - swing / 3), la=(swing, 8, 34 + swing / 3), rl=right, ll=left)
clip("Walk", 24, [(0, step(1, False)), (6, step(1, True)), (12, step(-1, False)), (18, step(-1, True))], True)
# Saut : lu selon la vitesse verticale (0 = impulsion, 0,4 s = sommet, 0,8 s = sol), pas selon l'horloge.
clip("Jump", 24, [
    (0, pose(hips=(-4, 6, 0), chest=(-4, -10, 0), head=(8, 4, 0), ra=(-30, 14, 50), la=(120, 12, 35), rl=(80, -92, 5), ll=(-30, -12, -35))),
    (6, pose(hips=(-2, 4, 0), chest=(4, -6, 0), head=(6, 2, 0), ra=(20, 60, 30), la=(95, 50, 25), rl=(92, -104, 0), ll=(-8, -48, -35))),
    (12, pose(hips=(-4, 0, 0), chest=(-10, 0, 0), head=(6, 0, 0), ra=(30, 78, 25), la=(45, 78, 25), rl=(88, -100, -5), ll=(48, -100, -20))),
    (19, pose(hips=(-3, -3, 0), chest=(-6, 5, 0), head=(-4, -2, 0), ra=(10, 112, 20), la=(10, 112, 20), rl=(50, -42, 0), ll=(12, -50, -10))),
    (24, pose(hips=(-4, -5, 0), chest=(-10, 8, 0), head=(0, -4, 0), ra=(10, 84, 30), la=(-5, 84, 30), rl=(46, -50, 4), ll=(6, -58, 0))),
])
# Atterrissage : pose écrasée, mélangée brièvement à la course.
squash = pose(drop=-0.72, hips=(-8, 0, 0), chest=(-26, 0, 0), head=(28, 0, 0), ra=(-40, 34, 40), la=(-40, 34, 40), rl=(72, -98, 26), ll=(40, -104, 30))
clip("Land", 2, [(0, squash), (2, squash)])
# Glissade : le corps est déjà couché en arrière (70°) ; une jambe tendue devant, un bras qui traîne.
def slide(a):
    return pose(hips=(0, 4, 0), chest=(-7, 8 + a, a), head=(-30, -8 - a, 0), ra=(14 + 3 * a, 14, 22), la=(-6, 58 + 3 * a, 14), rl=(6 + a, -6, -8), ll=(40 - a, -84, 10))
clip("Slide", 8, [(0, slide(-1.5)), (4, slide(1.5))], True)
# Entrée (0,27 s) : flexion, la jambe avant part, le buste bascule. Le corps se couche en même temps (RunnerController).
clip("SlideIn", 8, [
    (0, pose(drop=-0.2, hips=(-4, 4, 0), chest=(-16, -6, 0), head=(10, 4, 0), ra=(44, 16, 50), la=(-20, 24, 50), rl=(44, -52, 6), ll=(10, -60, -10))),
    (4, pose(drop=-0.1, hips=(0, 10, 0), chest=(-24, 14, 0), head=(0, -8, 0), ra=(64, 22, 20), la=(-44, 46, 24), rl=(30, -14, -6), ll=(58, -104, 12))),
    (8, slide(-1.5)),
])
# Sortie (0,27 s) : la main pousse au sol, un pied se plante sous le corps, le buste se relance vers l'avant.
clip("SlideOut", 8, [
    (0, slide(0)),
    (3, pose(hips=(0, 10, 0), chest=(-34, 14, 0), head=(-4, -10, 0), ra=(70, 14, 40), la=(-52, 30, 8), rl=(34, -40, 0), ll=(62, -118, 10))),
    (6, pose(drop=-0.35, hips=(-6, 4, 0), chest=(-26, 4, 0), head=(16, -4, 0), ra=(20, 14, 70), la=(10, 20, 60), rl=(52, -76, 10), ll=(8, -70, 6))),
    (8, pose(drop=-0.2, hips=(-6, -6, 0), chest=(-16, 10, 0), head=(14, -5, 0), ra=(-30, 12, 76), la=(40, 10, 88), rl=(44, -50, 4), ll=(-12, -50, -16))),
])
# Choc : plié en deux par l'impact, bras et jambes projetés, moulinet, réception fléchie puis relance.
clip("Hit", 22, [
    (0, pose(drop=-0.1, chest=(-8, 0, 0), ra=(40, 10, 40), la=(40, 10, 40), rl=(30, -40, 0), ll=(-10, -40, 0))),
    (3, pose(drop=0.15, hips=(10, 0, 0), chest=(-34, 8, 0), head=(-18, 0, 0), ra=(104, 10, 8), la=(92, 16, 8), rl=(62, -12, -10), ll=(40, -20, -10))),
    (8, pose(drop=0, hips=(4, -6, 0), chest=(12, -8, 6), head=(22, 10, 8), ra=(150, 34, 24), la=(60, 84, 10), rl=(28, -50, 0), ll=(56, -34, 0))),
    (13, pose(drop=-0.5, hips=(-4, 4, 0), chest=(-18, 6, -4), head=(14, -8, -6), ra=(50, 80, 20), la=(120, 50, 30), rl=(60, -86, 20), ll=(24, -78, 24))),
    (22, pose(drop=-0.25, hips=(-6, 6, 0), chest=(-16, -10, 0), head=(14, 5, 0), ra=(-40, 12, 76), la=(44, 10, 90), rl=(44, -48, 4), ll=(-14, -50, -20))),
])
# Vol : corps tendu, jambes qui battent, bras en ailerons.
def fly(a):
    return pose(drop=0.05 * a, chest=(-8 + a, 2 * a, 0), head=(20 - a, -2 * a, 0), ra=(-28 + 3 * a, 34 + 4 * a, 16), la=(-28 - 3 * a, 34 + 4 * a, 16),
                rl=(-16 + 11 * a, -24 - 8 * a, -30), ll=(-16 - 11 * a, -24 + 8 * a, -30))
clip("Fly", 16, [(0, fly(-1)), (8, fly(1))], True)
# Capturé : bras en l'air qui s'agitent, jambes qui pédalent, tête affolée.
def caught(a):
    return pose(drop=0.06 * a, hips=(4, 9 * a, 5 * a), chest=(8, -12 * a, -6 * a), head=(12, 24 * a, 0), ra=(168 + 10 * a, 30 + 22 * a, 22), la=(168 - 10 * a, 30 - 22 * a, 22),
                rl=(28 + 42 * a, -50 + 22 * a, -10), ll=(28 - 42 * a, -50 - 22 * a, -10))
clip("Caught", 10, [(0, caught(-1)), (5, caught(1))], True)
write("PlayerMoves", clips, "art/animations/player_moves.py")
