# Aperçu Blender d'une créature générée (fichier *.out.luau au format CreatureProps), sous trois angles.
#   blender -b --factory-startup --python art/creatures/render_creature.py -- <fichier.out.luau> <Espèce> <sortie.png>
import math, re, sys
import bpy

src, species, out = sys.argv[sys.argv.index("--") + 1:][:3]
text = open(src, encoding="utf-8").read()
block = text[text.index(f"Props.{species} = {{"):]
block = block[:block.index("\n}\n")]
palette = [tuple(int(v) for v in c) for c in re.findall(r"Color3\.fromRGB\((\d+), (\d+), (\d+)\)", block)]
glow = {int(v) for v in re.search(r"Glow = \{([^}]*)\}", block).group(1).replace(" ", "").split(",") if v}
boxes = [[float(v) for v in line.split("--")[0].strip().rstrip(",").split(",")]
         for line in block[block.index("Boxes = {") + 9:].splitlines() if re.match(r"\s*-?[\d.]+,", line)]

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
engines = {e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items}
scene.render.engine = 'BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in engines else 'BLENDER_EEVEE'
scene.render.resolution_x, scene.render.resolution_y = 1800, 700
scene.view_settings.view_transform = 'Standard'
mats = {}
def material(i):
    if i not in mats:
        r, g, b = palette[i - 1]
        m = bpy.data.materials.new(str(i)); m.use_nodes = True
        bsdf = m.node_tree.nodes['Principled BSDF']
        col = ((r / 255) ** 2.2, (g / 255) ** 2.2, (b / 255) ** 2.2, 1)
        bsdf.inputs['Base Color'].default_value = col
        if i in glow:
            bsdf.inputs['Emission Color'].default_value = col; bsdf.inputs['Emission Strength'].default_value = 4
        mats[i] = m
    return mats[i]
size = max(b[1] + b[4] for b in boxes)
for k, (yaw, ox) in enumerate(((math.radians(200), -size * 1.25), (math.radians(135), 0), (math.radians(270), size * 1.25))):
    for x, y, z, sx, sy, sz, c in boxes:
        cx, cz = x + sx / 2, z + sz / 2
        rx, rz = cx * math.cos(yaw) - cz * math.sin(yaw), cx * math.sin(yaw) + cz * math.cos(yaw)
        bpy.ops.mesh.primitive_cube_add(size=1, location=(ox + rx, rz, y + sy / 2))
        o = bpy.context.object; o.scale = (sx, sz, sy); o.rotation_euler = (0, 0, yaw); o.data.materials.append(material(int(c)))
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); scene.collection.objects.link(cam); scene.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = size * 3.9
cam.location = (0, -size * 3, size * 0.9); cam.rotation_euler = (math.radians(82), 0, 0)
sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); scene.collection.objects.link(sun)
sun.data.energy = 3.5; sun.rotation_euler = (0.8, 0.2, -0.4)
world = bpy.data.worlds.new('w'); scene.world = world; world.use_nodes = True
world.node_tree.nodes['Background'].inputs['Color'].default_value = (0.5, 0.55, 0.65, 1)
scene.render.filepath = out
bpy.ops.render.render(write_still=True)
