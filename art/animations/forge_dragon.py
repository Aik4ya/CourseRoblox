"""Draconflagre (IMP-119) : repos, marche et rugissement, 30 i/s. Les détails (lave, fumée, bombes) sont calculés en jeu."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from clipkit import Rig, write  # noqa: E402

# Os animés ici et leur parent (CreatureBones.luau). Seules les rotations comptent : les articulations n'ont pas à être placées.
chain = [("Hips", None), ("Spine", "Hips"), ("Chest", "Spine"), ("Neck1", "Chest"), ("Neck2", "Neck1"), ("Head", "Neck2"), ("Jaw", "Head"),
         ("Volcano", "Hips")] + [(f"Tail{i}", f"Tail{i - 1}" if i > 1 else "Hips") for i in range(1, 6)]
for s in ("Left", "Right"):
    chain += [(s + "Brow", "Head"), (s + "Shoulder", "Chest"), (s + "UpperArm", s + "Shoulder"), (s + "Forearm", s + "UpperArm"), (s + "Hand", s + "Forearm"),
              (s + "Thigh", "Hips"), (s + "Foot", s + "Thigh"), (s + "Wing1", "Chest"), (s + "Wing2", s + "Wing1"), (s + "Wing3", s + "Wing2"),
              (s + "Wing4", s + "Wing3"), (s + "Wing5", s + "Wing4")]
rig = Rig([(name, parent, (0, 0, 0)) for name, parent in chain])
SIDES = (("Right", 1), ("Left", -1))
clips = {}


def both(name, frames, delay=0, loop=0):
    """Même mouvement des deux côtés, en miroir."""
    for side, s in SIDES:
        keys = [(f, (r[0], r[1] * s, r[2] * s)) for f, r in frames]
        if loop:
            rig.loop(side + name, loop, keys, delay)
        else:
            for f, r in keys:
                rig.key(side + name, f + (delay if f else 0), r)


# Repos : 4 s, deux respirations ; le regard balaie lentement, la queue suit avec retard.
N = 120
rig.begin("Idle")
breath = lambda a, b: [(0, a), (26, b), (60, a), (86, b)]  # inspire vite, souffle lentement
rig.loop("Spine", N, breath((0, 0, 0), (2.5, 0, 0)))
rig.loop("Chest", N, breath((0, 0, 0), (3, 0, 0)), 3)
both("UpperArm", breath((0, 0, 0), (-5.5, 0, 0)), 2, N)
rig.loop("Neck1", N, [(0, (0, -7, 0)), (40, (-4, 8, 2)), (62, (-3, 9, 2)), (100, (2, -8, -2))])
rig.loop("Neck2", N, [(0, (2, -6, 0)), (40, (3, 9, 2)), (62, (4, 10, 2)), (100, (-2, -8, -2))], 4)
rig.loop("Head", N, [(0, (0, -8, 2)), (40, (2, 12, 6)), (62, (-2, 13, 8)), (100, (3, -12, -6))], 8)
rig.loop("Jaw", N, [(0, (0, 0, 0)), (34, (-7, 0, 0)), (60, (0, 0, 0)), (94, (-5, 0, 0))])
both("Brow", [(0, (0, 0, 0)), (46, (0, 0, 10)), (66, (0, 0, 0))], 0, N)
for i in range(1, 5):
    a = (2.5, 1.5, 2, 2)[i - 1]
    both(f"Wing{i}", breath((0, 0, 0), (0, -2 * a, -a)), 3 * i, N)
rig.loop("Volcano", N, breath((0, 0, 0), (-1.2, 0, 0)), 5)
for i in range(2, 6):
    rig.loop(f"Tail{i}", N, [(0, (0, -3 * i, 0)), (30, (i, 0, 0)), (60, (0, 3 * i, 0)), (90, (i, 0, 0))], 6 * i)
clips["Idle"] = (rig.bake(N, step=2), N / 30, True)

# Marche lourde : diagonales alternées, le poids bascule sur chaque pas.
N = 40
rig.begin("Walk")
rig.loop("Hips", N, [(0, (0, 5, 3), (0, 0, 0)), (10, (1, 0, 0), (0, 0.22, 0)), (20, (0, -5, -3), (0, 0, 0)), (30, (1, 0, 0), (0, 0.22, 0))])
rig.loop("Spine", N, [(0, (-2, -5, -2)), (10, (1, 0, 0)), (20, (-2, 5, 2)), (30, (1, 0, 0))], 1)
rig.loop("Chest", N, [(0, (-2, -5, -2)), (10, (2, 0, 0)), (20, (-2, 5, 2)), (30, (2, 0, 0))], 2)
rig.loop("Neck1", N, [(0, (-4, 4, 0)), (10, (3, 0, 0)), (20, (-4, -4, 0)), (30, (3, 0, 0))], 4)
rig.loop("Neck2", N, [(0, (3, 3, 0)), (10, (-2, 0, 0)), (20, (3, -3, 0)), (30, (-2, 0, 0))], 6)
rig.loop("Head", N, [(0, (5, 0, 2)), (10, (-3, 0, 0)), (20, (5, 0, -2)), (30, (-3, 0, 0))], 8)
for side, s in SIDES:
    arm, leg = (0, 20) if s > 0 else (20, 0)
    # Membre posé pendant 20 images (il recule), puis levé.
    rig.loop(side + "UpperArm", N, [(0, (16, 0, 0)), (20, (-14, 0, 0)), (30, (12, 0, 0)), (36, (24, 0, 0))], arm)
    rig.loop(side + "Forearm", N, [(0, (0, 0, 0)), (20, (0, 0, 0)), (28, (-42, 0, 0)), (36, (-10, 0, 0))], arm)
    rig.loop(side + "Hand", N, [(0, (-14, 0, 0)), (20, (14, 0, 0)), (28, (-22, 0, 0)), (36, (0, 0, 0))], arm)
    rig.loop(side + "Thigh", N, [(0, (20, 0, 0), (0, 0, 0)), (20, (-20, 0, 0), (0, 0, 0)), (30, (4, 0, 0), (0, 0.45, 0))], leg)
    rig.loop(side + "Foot", N, [(0, (-20, 0, 0)), (20, (20, 0, 0)), (30, (-18, 0, 0))], leg)
    for i in range(1, 5):
        rig.loop(f"{side}Wing{i}", N, [(0, (0, 0, 2.5 * s)), (10, (0, 0, -2.5 * s)), (20, (0, 0, 2.5 * s)), (30, (0, 0, -2.5 * s))], 2 + 2 * i)
for i in range(2, 6):
    rig.loop(f"Tail{i}", N, [(0, (0, -2.5 * i, 0)), (20, (0, 2.5 * i, 0))], 4 * i)
clips["Walk"] = (rig.bake(N, step=2), N / 30, True)

# Rugissement : élan (tassé, ailes repliées), ouverture brutale, cri tenu qui vibre, retour souple.
N = 108
rig.begin("Roar")


def once(name, *frames, delay=0):
    for f in frames:
        rig.key(name, f[0] + (delay if 0 < f[0] < N else 0), *f[1:])


O = (0, 0, 0)
once("Hips", (0, O, O), (22, (-3, 0, 0), (0, -0.5, 0.5)), (32, (9, 0, 0), (0, 0.3, -0.2)), (40, (6, 0, 0), O), (74, (6, 0, 0), O), (N, O, O))
once("Spine", (0, O), (22, (-9, 0, 0)), (33, (11, 0, 0)), (74, (8, 0, 0)), (N, O))
once("Chest", (0, O), (23, (-10, 0, 0)), (34, (13, 0, 0)), (74, (9, 0, 0)), (N, O))
once("Neck1", (0, O), (22, (16, 0, 0)), (34, (-8, 0, 0)), (74, (-6, 0, 0)), (N, O), delay=1)
once("Neck2", (0, O), (22, (18, 0, 0)), (34, (-14, 0, 0)), (74, (-10, 0, 0)), (N, O), delay=2)
shake = [(40 + 5 * i, (4 + (i % 2) * 3, (-5, 5)[i % 2], (-3, 3)[i % 2])) for i in range(8)]
once("Head", (0, O), (22, (-22, 0, 0)), (34, (10, 0, 0)), *shake, (N, O), delay=2)
once("Jaw", (0, O), (22, (4, 0, 0)), (34, (-40, 0, 0)), (40, (-34, 0, 0)), (55, (-38, 0, 0)), (74, (-32, 0, 0)), (88, (2, 0, 0)), (N, O))
both("Brow", [(0, O), (22, (0, 0, -14)), (34, (0, 0, 14)), (74, (0, 0, 12)), (N, O)])
both("Shoulder", [(0, O), (22, (0, 0, -4)), (34, (0, 0, 10)), (74, (0, 0, 8)), (N, O)])
both("UpperArm", [(0, O), (22, (20, 0, 0)), (34, (-4, 0, 22)), (74, (-2, 0, 18)), (96, (-4, 0, 0)), (N, O)])
both("Forearm", [(0, O), (22, (-8, 0, 0)), (34, (34, 0, 0)), (74, (28, 0, 0)), (96, (2, 0, 0)), (N, O)])
both("Hand", [(0, O), (22, (6, 0, 0)), (36, (30, 0, 0)), (74, (24, 0, 0)), (N, O)])
for i, (fold, flare) in enumerate(((10, -14), (8, -4), (6, 4), (-10, 30)), 1):
    both(f"Wing{i}", [(0, O), (22, (0, -14, fold)), (34, (0, 8, flare)), (44, (0, 5, flare * 0.75)), (56, (0, 8, flare)), (74, (0, 6, flare * 0.85)), (N, O)], i)
once("Volcano", (0, O), (22, (3, 0, 0)), (34, (-5, 0, 0)), (74, (-3, 0, 0)), (N, O), delay=2)
for i in range(2, 6):
    once(f"Tail{i}", (0, O), (22, (0, -5 * i, 0)), (36, (2 * i, 6 * i, 0)), (56, (i, -3 * i, 0)), (76, (0, 3 * i, 0)), (N, O), delay=i)
clips["Roar"] = (rig.bake(N, step=2), N / 30, False)
write("ForgeDragon", clips, "art/animations/forge_dragon.py")
