# GREEDRUSH - bloc scellé (IMP-186), en voxel (voxel_kit) : cube de 18 briques, réduit en jeu à BlockModel.Height.
#   py art/blender/block_props.py            -> src/shared/Creatures/BlockProps.luau
#   blender -b --factory-startup --python art/blender/block_props.py -- render   -> art/blender/renders/SealedBlock.png
# Coordonnées en briques : x/z centrés, y depuis le sol, avant = -z.
# Couleurs réservées, remplacées en jeu (BlockModel) : BODY = matière de la zone, DARK et LIGHT = ses teintes.
# STEEL, GOLD et KEY deviennent des pièces « Chain » : elles s'illuminent à la couleur de la variante à l'ouverture.
# Le bloc ne dit rien de la créature : un seul modèle, la zone ne change que ses couleurs.
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from voxel_kit import Grid, luau  # noqa: E402

OUT = os.path.join(HERE, '..', '..', 'src', 'shared', 'Creatures', 'BlockProps.luau')

BODY, DARK, LIGHT = 0xff00ff, 0x800080, 0xff80ff
STEEL, GOLD, KEY = 0x6c7280, 0xe6af32, 0x3a2a10
N = 9  # demi-côté : cube de 18 briques


def block(g):
    # coeur en retrait d'une brique : chaque face est un panneau encadré
    g.box(-8, 8, 1, 17, -8, 8, BODY)
    # cadre : poteaux d'angle et traverses, une teinte plus sombre
    for x in (-N, N - 3):
        for z in (-N, N - 3):
            g.box(x, x + 3, 0, 18, z, z + 3, DARK)
    for y in (0, 16):
        g.box(-N, N, y, y + 2, -N, -N + 2, DARK); g.box(-N, N, y, y + 2, N - 2, N, DARK)
        g.box(-N, -N + 2, y, y + 2, -N, N, DARK); g.box(N - 2, N, y, y + 2, -N, N, DARK)
    # dessus : plaque claire au centre du panneau
    g.box(-5, 5, 17, 18, -5, 5, LIGHT)
    # chaînes : un tour avant-dessus-arrière, un tour gauche-dessus-droite ; maillons à plat et de chant
    links = ((2, 2), (7, 1), (12, 2))          # (bas du maillon, demi-largeur) : à plat, de chant, à plat
    for s in (-1, 1):
        f = -N - 1 if s < 0 else N             # plan d'une face : avant/arrière en z, gauche/droite en x
        for i, (y0, w) in enumerate(links):
            if not (s < 0 and i == 1):         # le cadenas prend la place du maillon central de l'avant
                g.box(-w, w, y0, y0 + 4, f, f + 1, STEEL)
            g.box(f, f + 1, y0, y0 + 4, -w, w, STEEL)
        # passage par-dessus le bord, puis sur le dessus jusqu'à l'anneau du centre
        g.box(-1, 1, 16, 19, f, f + 1, STEEL); g.box(f, f + 1, 16, 19, -1, 1, STEEL)
        a, b = (-N, -3) if s < 0 else (3, N)
        g.box(-1, 1, 18, 19, a, b, STEEL); g.box(a, b, 18, 19, -1, 1, STEEL)
    # croisement des chaînes au centre du dessus : anneau d'acier
    g.box(-3, 3, 18, 20, -3, 3, STEEL); g.box(-1, 1, 19, 20, -1, 1, DARK)
    # cadenas sur la face avant, à la place du maillon central
    g.box(-3, 3, 5, 10, -N - 2, -N, GOLD)
    g.box(-2, -1, 10, 12, -N - 2, -N - 1, GOLD); g.box(1, 2, 10, 12, -N - 2, -N - 1, GOLD); g.box(-2, 2, 12, 13, -N - 2, -N - 1, GOLD)
    g.box(-1, 1, 6, 8, -N - 2, -N - 1, KEY)          # serrure à fleur


def render(g, path):
    """Aperçu Blender : un cube par bloc fusionné, éclairage simple, vue 3/4 avant."""
    import bpy
    boxes, _ = g.blocks()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in {e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items} else 'BLENDER_EEVEE'
    scene.render.resolution_x = scene.render.resolution_y = 900
    scene.view_settings.view_transform = 'Standard'
    tint = {BODY: 0x7a5230, DARK: 0x4f3520, LIGHT: 0x9c6c44}   # zone 1, écorce
    mats = {}
    for x0, y0, z0, sx, sy, sz, c in boxes:
        c = tint.get(c, c)
        if c not in mats:
            m = bpy.data.materials.new(str(c)); m.use_nodes = True
            m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = ((c >> 16 & 255) / 255) ** 2.2, ((c >> 8 & 255) / 255) ** 2.2, ((c & 255) / 255) ** 2.2, 1
            mats[c] = m
        # Blender : Z en haut, avant -Y (Roblox : Y en haut, avant -Z)
        bpy.ops.mesh.primitive_cube_add(size=1, location=(x0 + sx / 2, z0 + sz / 2, y0 + sy / 2))
        o = bpy.context.object; o.scale = (sx, sz, sy); o.data.materials.append(mats[c])
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); scene.collection.objects.link(cam); scene.camera = cam
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = 34
    cam.location = (-30, -38, 36)
    aim = bpy.data.objects.new('aim', None); scene.collection.objects.link(aim); aim.location = (0, 0, 10)
    track = cam.constraints.new('TRACK_TO'); track.target = aim
    sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); scene.collection.objects.link(sun)
    sun.data.energy = 4; sun.rotation_euler = (0.7, 0.2, -0.5)
    world = bpy.data.worlds.new('w'); scene.world = world; world.use_nodes = True
    world.node_tree.nodes['Background'].inputs['Color'].default_value = (0.55, 0.6, 0.7, 1)
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    g = Grid()
    block(g)
    if 'render' in sys.argv:
        render(g, os.path.join(HERE, 'renders', 'SealedBlock.png'))
    else:
        rows, n = luau('SealedBlock', g)
        head = ['--!strict', '-- GÉNÉRÉ par art/blender/block_props.py : ne pas modifier à la main.',
                '-- Bloc scellé (IMP-186) : 18 briques de côté, x et z centrés, y depuis le sol. Couleurs réservées : voir le script.',
                'local Props = {}']
        with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
            f.write('\n'.join(head + rows + ['', 'return Props', '']))
        print(OUT, n, 'blocs')
