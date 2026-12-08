"""Course du joueur (IMP-119) : R15, 30 studs/s, 24 images à 60 i/s (2 foulées). Pieds posés par IK, sans glisser."""
import math
import sys
from pathlib import Path

from mathutils import Matrix, Quaternion, Vector

sys.path.insert(0, str(Path(__file__).parent))
from clipkit import Rig, write  # noqa: E402

N, FPS, SPEED = 24, 60, 30
HIP, KNEE, ANKLE = -1.0, -1.92, -2.929
bones = [("LowerTorso", None, (0, -1, 0)), ("UpperTorso", "LowerTorso", (0, -0.6, 0)), ("Head", "UpperTorso", (0, 1.098, 0))]
for side, s in (("Left", -1), ("Right", 1)):
    bones += [
        (side + "UpperArm", "UpperTorso", (0.972 * s, 0.847, 0)), (side + "LowerArm", side + "UpperArm", (1.473 * s, 0.073, 0)),
        (side + "Hand", side + "LowerArm", (1.473 * s, -0.734, 0)),
        (side + "UpperLeg", "LowerTorso", (0.5 * s, HIP, 0)), (side + "LowerLeg", side + "UpperLeg", (0.5 * s, KNEE, -0.02)),
        (side + "Foot", side + "LowerLeg", (0.5 * s, ANKLE, 0)), (side + "Goal", None, (0.5 * s, ANKLE, 0)),
    ]
rig = Rig(bones)
rig.begin("Run")

# Corps : deux foulées symétriques. Le bassin descend à l'appui et remonte en vol ; la tête et les bras suivent en retard.
H = N // 2
def mirror(keys):
    return keys + [(k[0] + H, (k[1][0], -k[1][1], -k[1][2])) + tuple(k[2:]) for k in keys]

rig.loop("LowerTorso", N, mirror([
    (0, (-6, 9, 0), (0, -0.30, 0)), (2.5, (-7, 5, 3), (0, -0.42, 0)), (5, (-6, -2, 2), (0, -0.30, 0)), (9, (-5, -9, 0), (0, 0.02, 0))]))
rig.loop("UpperTorso", N, mirror([(0, (-10, -17, 0)), (3, (-14, -11, -4)), (8, (-9, 14, -2))]), 0.5)
rig.loop("Head", N, mirror([(0, (12, 7, 0)), (3, (19, 5, 2)), (8, (11, -6, 1))]), 1)
for side, shift, s in (("Right", 0, 1), ("Left", H, -1)):
    # Pied : posé de 0 à 5 images, il recule alors exactement à la vitesse de course.
    back = SPEED / FPS
    front = -0.95
    foot = [(i, (0, 0, 0) if i < 4 else (-18 * (i - 3), 0, 0), (0, [0, 0, 0, 0, 0.16, 0.48][i], front + back * i)) for i in range(6)]
    foot += [(8, (-80, 0, 0), (0, 0.78, 1.42)), (12, (-66, 0, 0), (0, 0.66, 0.8)), (16, (-20, 0, 0), (0, 0.4, -0.72)),
             (20, (12, 0, 0), (0, 0.42, -1.2)), (22.5, (8, 0, 0), (0, 0.24, -1.08))]
    rig.loop(side + "Goal", N, foot, shift)
    # Bras opposé à la jambe : coude plié, grand balancier de dessin animé.
    rig.loop(side + "UpperArm", N, [(0, (-58, 0, 10 * s)), (6, (-12, 0, 12 * s)), (12, (62, 0, 6 * s)), (18, (14, 0, 12 * s))], shift + 0.5)
    rig.loop(side + "LowerArm", N, [(0, (78, 0, 0)), (6, (66, 0, 0)), (12, (104, 0, 0)), (18, (80, 0, 0))], shift + 1.5)
    rig.loop(side + "Hand", N, [(0, (-12, 0, 0)), (12, (14, 0, 0))], shift + 2.5)

baked = rig.bake(N)


def turn(value):
    return Quaternion(value.normalized(), math.radians(value.length)).to_matrix() if value.length else Matrix.Identity(3)


def rotvec(matrix):
    axis, angle = matrix.to_quaternion().to_axis_angle()
    return axis * math.degrees(angle - 2 * math.pi if angle > math.pi else angle)


# Jambes : solution exacte à deux os, genou toujours vers l'avant. Le solveur IK de Blender retournait des genoux.
THIGH, SHIN = HIP - KNEE, KNEE - ANKLE
worst = 0
for side, s in (("Left", -1), ("Right", 1)):
    goals = baked.pop(side + "Goal")
    for i, (goal, offset) in enumerate(goals):
        pelvis, shift = baked["LowerTorso"][i]
        body = turn(pelvis)
        hip = Vector((0, HIP, 0)) + shift + body @ Vector((0.5 * s, 0, 0))
        t = body.inverted() @ (Vector((0.5 * s, ANKLE, 0)) + offset - hip)
        d = min(t.length, THIGH + SHIN - 0.004)
        worst = max(worst, t.length - d)
        if t.length - d > 0.02:
            print("  jambe trop courte", side, i, round(t.length - d, 3))
        roll = math.atan2(t.x, -t.y)
        swing = math.atan2(-t.z, math.hypot(t.x, t.y)) + math.acos((THIGH**2 + d**2 - SHIN**2) / (2 * THIGH * d))
        knee = math.acos((THIGH**2 + SHIN**2 - d**2) / (2 * THIGH * SHIN)) - math.pi
        thigh = Matrix.Rotation(roll, 3, "Z") @ Matrix.Rotation(swing, 3, "X")
        shin = Matrix.Rotation(knee, 3, "X")
        foot = (body @ thigh @ shin).inverted() @ turn(goal)
        for bone, m in (("UpperLeg", thigh), ("LowerLeg", shin), ("Foot", foot)):
            baked[side + bone][i] = (rotvec(m), Vector())
        if side == "Right":
            print(i, "cuisse", round(math.degrees(swing)), "genou", round(math.degrees(knee)), "cheville", round(rotvec(foot).x))
print("écart pied / cible (studs) :", round(worst, 3))
write("PlayerRun", {"Run": (baked, N / FPS, True)}, "art/animations/player_run.py")
