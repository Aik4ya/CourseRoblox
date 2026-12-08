"""Outils communs des animations (IMP-119) : armature Blender, clés, export en données Luau.

Lancer un script, sans ouvrir Blender :
  blender --background --factory-startup --python art/animations/<script>.py
Repère des scripts : Roblox (x droite, y haut, avant = -z). Une rotation (rx, ry, rz) est en degrés, comme
CFrame.Angles sur l'articulation. Positif : rx = membre vers l'avant, buste ou tête vers l'arrière ; ry = vers la gauche.
"""
import math
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
A = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))  # Roblox <-> Blender, sa propre inverse


def vec(p):
    return A @ Vector(p)


def angles(r):
    rx, ry, rz = (math.radians(v) for v in r)
    return Matrix.Rotation(rx, 3, "X") @ Matrix.Rotation(ry, 3, "Y") @ Matrix.Rotation(rz, 3, "Z")


class Rig:
    def __init__(self, bones):
        """bones : (nom, parent, articulation)."""
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.scene = bpy.context.scene
        self.obj = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig"))
        self.scene.collection.objects.link(self.obj)
        bpy.context.view_layer.objects.active = self.obj
        bpy.ops.object.mode_set(mode="EDIT")
        edit = self.obj.data.edit_bones
        for name, parent, pivot in bones:
            b = edit.new(name)
            b.head = vec(pivot)
            b.tail = vec((pivot[0], pivot[1] + 0.5, pivot[2]))
            b.align_roll(vec((0, 0, -1)))
            b.parent = edit[parent] if parent else None
        bpy.ops.object.mode_set(mode="POSE")
        self.names = [b[0] for b in bones]
        self.parents = {b[0]: b[1] for b in bones}
        self.rest = {n: self.obj.data.bones[n].matrix_local.copy() for n in self.names}
        self.last = {}

    def begin(self, name):
        """Nouveau clip : repart de la pose de repos."""
        self.obj.animation_data_clear()
        self.obj.animation_data_create().action = bpy.data.actions.new(name)
        self.last = {}
        for pb in self.obj.pose.bones:
            pb.matrix_basis = Matrix()

    def key(self, bone, frame, rot=(0, 0, 0), pos=None):
        pb = self.obj.pose.bones[bone]
        rest = self.rest[bone].to_3x3()
        pb.rotation_mode = "QUATERNION"
        q = (rest.inverted() @ (A @ angles(rot) @ A) @ rest).to_quaternion()
        if bone in self.last and q.dot(self.last[bone]) < 0:
            q.negate()
        self.last[bone] = q.copy()
        pb.rotation_quaternion = q
        pb.keyframe_insert("rotation_quaternion", frame=frame)
        if pos is not None:
            pb.location = rest.inverted() @ vec(pos)
            pb.keyframe_insert("location", frame=frame)

    def loop(self, bone, length, keys, delay=0):
        """keys : (frame, rot[, pos]). Trois tours de clés : la boucle se referme sans à-coup."""
        for turn in (-1, 0, 1, 2):
            for k in keys:
                self.key(bone, k[0] + delay + turn * length, *k[1:])

    def bake(self, length, names=None, step=1.0):
        """Transform de chaque articulation, image par image : {os: [(rotvec en degrés, position)]}."""
        out = {n: [] for n in (names or self.names)}
        for i in range(round(length / step) + 1):
            t = i * step
            self.scene.frame_set(int(math.floor(t)), subframe=t - math.floor(t))
            posed = {pb.name: pb.matrix.copy() for pb in self.obj.pose.bones}
            for n in out:
                delta = posed[n] @ self.rest[n].inverted()
                parent = self.parents[n]
                local = (posed[parent] @ self.rest[parent].inverted()).inverted() @ delta if parent else delta
                pivot = self.rest[n].translation
                axis, angle = (A @ local.to_3x3() @ A).to_quaternion().to_axis_angle()
                if angle > math.pi:
                    angle -= 2 * math.pi
                out[n].append((axis * math.degrees(angle), A @ (local @ pivot - pivot)))
        return out


def write(name, clips, source):
    """clips : {clip: (baked, durée en s, boucle)}. Les os immobiles sont omis."""
    lines = ["--!strict", f"-- Généré par {source} : ne pas modifier à la main.",
             "-- Par articulation et par image : rotation (vecteur, dixièmes de degré), puis position (centièmes) si Move.", "", "return {"]
    for clip, (baked, seconds, loop) in clips.items():
        lines.append(f"\t{clip} = {{\n\t\tLength = {seconds:g},\n\t\tLoop = {str(loop).lower()},\n\t\tJoints = {{")
        for bone, frames in baked.items():
            move = any(p.length > 0.004 for _, p in frames)
            if not move and all(r.length < 0.05 for r, _ in frames):
                continue
            data = []
            for r, p in frames:
                data += [round(v * 10) for v in r] + ([round(v * 100) for v in p] if move else [])
            lines.append(f"\t\t\t{bone} = {{ Move = {str(move).lower()}, Data = {{ {', '.join(map(str, data))} }} }},")
        lines.append("\t\t},\n\t},")
    lines += ["}", ""]
    path = ROOT / "src/client/Animation/Clips" / f"{name}.luau"
    path.write_text("\n".join(lines), encoding="utf-8", newline="\n")
    print(name, "Ko :", path.stat().st_size // 1024)
