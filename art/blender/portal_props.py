# GREEDRUSH - portail trou noir (IMP-195) : la caisse cosmique enchaînée et les débris de l'hyperespace, en voxel (voxel_kit).
#   py art/blender/portal_props.py            -> src/shared/Run/PortalProps.luau
#   blender -b --factory-startup --python art/blender/portal_props.py -- render   -> art/blender/renders/PortalProps.png
# Coordonnées en briques : x/z centrés, y depuis le sol, avant = -z.
# Couleur réservée, reconnue en jeu (Hyperspace) : STEEL = chaînes de la caisse (elles brillent quand le joueur l'attrape).
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from voxel_kit import GLOW, Grid, luau  # noqa: E402

OUT = os.path.join(HERE, '..', '..', 'src', 'shared', 'Run', 'PortalProps.luau')

STEEL = 0x8a90a8
IRON, IRON_DARK, IRON_LIGHT = 0x2c2446, 0x1a1430, 0x463a6a
GOLD, GOLD_DARK = 0xe6af32, 0xb07a1c
ROCK, ROCK_DARK = 0x5b5266, 0x3e3748
NEBULA, PINK, CYAN, STAR = GLOW | 0xb14cff, GLOW | 0xff4fd8, GLOW | 0x5ff2ff, GLOW | 0xfff4d6


def chest(g):
    """Caisse venue de l'espace : fer météorique, coutures de nébuleuse, coins d'or, deux chaînes croisées, serrure-étoile."""
    W, D, H = 8, 6, 9                                      # demi-largeur, demi-profondeur, hauteur du corps
    g.box(-W, W, 1, H, -D, D, IRON)
    g.box(-W, W, 0, 1, -D, D, IRON_DARK)                   # socle
    g.box(-W - 1, W + 1, H, H + 2, -D - 1, D + 1, IRON_LIGHT)   # bord du couvercle
    g.box(-W, W, H + 2, H + 4, -D, D, IRON)                # couvercle bombé
    g.box(-W + 2, W - 2, H + 4, H + 5, -D + 1, D - 1, IRON_LIGHT)
    for x in (-W - 1, W - 1):                              # coins d'or
        for z in (-D - 1, D - 1):
            g.box(x, x + 2, 0, H + 2, z, z + 2, GOLD)
            g.box(x, x + 2, H + 2, H + 3, z, z + 2, GOLD_DARK)
    g.box(-W, W, 4, 5, -D - 1, -D, NEBULA)                 # couture lumineuse tout autour
    g.box(-W, W, 4, 5, D, D + 1, NEBULA)
    g.box(-W - 1, -W, 4, 5, -D, D, NEBULA)
    g.box(W, W + 1, 4, 5, -D, D, NEBULA)
    for x0, y0 in ((-6, 2), (4, 6), (-3, 7), (5, 2)):      # étoiles sur les flancs
        g.box(x0, x0 + 1, y0, y0 + 1, -D - 1, -D, STAR)
        g.box(-x0 - 1, -x0, y0, y0 + 1, D, D + 1, STAR)
    for z0, y0 in ((-4, 2), (2, 7), (-1, 6)):
        g.box(-W - 1, -W, y0, y0 + 1, z0, z0 + 1, STAR)
        g.box(W, W + 1, y0, y0 + 1, -z0 - 1, -z0, STAR)
    # Chaînes : deux tours (avant-arrière et gauche-droite), maillons à plat et de chant.
    for i, y0 in enumerate(range(0, H + 5, 3)):
        w = 1 if i % 2 else 2
        g.box(-w, w, y0, y0 + 2, -D - 2, -D - 1, STEEL); g.box(-w, w, y0, y0 + 2, D + 1, D + 2, STEEL)
        g.box(-W - 2, -W - 1, y0, y0 + 2, -w, w, STEEL); g.box(W + 1, W + 2, y0, y0 + 2, -w, w, STEEL)
    g.box(-1, 1, H + 5, H + 6, -D, D, STEEL); g.box(-W, W, H + 5, H + 6, -1, 1, STEEL)
    g.box(-2, 2, H + 5, H + 7, -2, 2, STEEL)               # anneau au croisement
    # Serrure-étoile sur l'avant, par-dessus la chaîne : or, coeur rose, branches cyan.
    g.box(-3, 3, 3, 9, -D - 3, -D - 1, GOLD)
    g.box(-2, 2, 4, 8, -D - 4, -D - 3, PINK)
    g.box(-1, 1, 2, 10, -D - 4, -D - 3, CYAN); g.box(-4, 4, 5, 7, -D - 4, -D - 3, CYAN)
    g.box(-1, 1, 5, 7, -D - 5, -D - 4, STAR)
    # Croûte de météorite aux pieds et éclats de cristal sur le couvercle.
    for x0, z0 in ((-W - 2, -D - 2), (W - 1, D - 1), (W - 2, -D - 3), (-W - 1, D)):
        g.box(x0, x0 + 3, 0, 2, z0, z0 + 3, ROCK); g.box(x0 + 1, x0 + 2, 2, 3, z0 + 1, z0 + 2, ROCK_DARK)
    for x0, z0, h in ((-5, -2, 3), (4, 1, 4), (-4, 3, 2), (5, -3, 2)):
        g.box(x0, x0 + 1, H + 5, H + 5 + h, z0, z0 + 1, CYAN)
        g.box(x0 - 1, x0 + 2, H + 5, H + 6, z0, z0 + 1, NEBULA)
    return IRON


def rock(seed, r, body, dark, vein):
    """Astéroïde voxel : boule bosselée de rayon r, cratères sombres, veines de cristal lumineux."""
    def build(g):
        rng = random.Random(seed)
        bumps = [(rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(0.6, 1.4)) for _ in range(6)]
        for x in range(-r - 1, r + 1):
            for y in range(-r - 1, r + 1):
                for z in range(-r - 1, r + 1):
                    p = (x + 0.5, y + 0.5, z + 0.5)
                    d = math.sqrt(sum(c * c for c in p))
                    if d == 0:
                        continue
                    lump = sum(b[3] * max(0, (p[0] * b[0] + p[1] * b[1] + p[2] * b[2]) / d) ** 3 for b in bumps)
                    if d <= r * (0.8 + 0.12 * lump):
                        c = dark if (x * 7 + y * 3 + z * 5 + seed) % 9 == 0 else body
                        g.box(x, x + 1, y + r + 1, y + r + 2, z, z + 1, c)
        for _ in range(7):                                 # veines : courts traits lumineux à la surface
            ax, az = rng.uniform(0, math.tau), rng.uniform(-0.6, 0.6)
            for t in range(3):
                x = round(math.cos(ax + t * 0.25) * math.cos(az) * (r - 0.5))
                z = round(math.sin(ax + t * 0.25) * math.cos(az) * (r - 0.5))
                y = round(math.sin(az) * (r - 0.5))
                g.box(x, x + 1, y + r + 1, y + r + 2, z, z + 1, vein)
        return body
    return build


def comet(g):
    """Comète : bloc de glace bleue, coeur lumineux, queue de cristaux vers l'arrière (+z)."""
    g.box(-3, 3, 0, 6, -3, 3, 0x7fc8ff)
    g.box(-2, 2, 6, 7, -2, 2, 0xb8e6ff); g.box(-4, -3, 1, 5, -2, 2, 0xb8e6ff); g.box(3, 4, 1, 5, -2, 2, 0x4f9ee0)
    g.box(-1, 1, 2, 4, -4, -3, CYAN)
    for i, (w, h) in enumerate(((2, 4), (2, 3), (1, 2), (1, 1))):
        z0 = 3 + i * 2
        g.box(-w, w, 3 - h // 2, 3 + (h + 1) // 2, z0, z0 + 2, CYAN if i % 2 == 0 else NEBULA)
    return 0x7fc8ff


MODELS = [('Chest', chest),
          ('Rock1', rock(1, 4, 0x6a5f7c, 0x463c55, PINK)),
          ('Rock2', rock(2, 5, 0x5b5266, 0x3e3748, NEBULA)),
          ('Rock3', rock(3, 3, 0x7a6a5a, 0x50443a, CYAN)),
          ('Comet', comet)]


def build(fn):
    g = Grid()
    return g, fn(g)


def render(path):
    """Aperçu Blender : la caisse et les débris côte à côte, vue 3/4 avant."""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    engines = {e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items}
    scene.render.engine = 'BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in engines else 'BLENDER_EEVEE'
    scene.render.resolution_x, scene.render.resolution_y = 1800, 700
    scene.view_settings.view_transform = 'Standard'
    mats = {}
    for i, (_, fn) in enumerate(MODELS):
        g, _ = build(fn)
        ox = (i - 2) * 26
        for x0, y0, z0, sx, sy, sz, c in g.blocks()[0]:
            if c not in mats:
                k = c & 0xffffff
                m = bpy.data.materials.new(str(c)); m.use_nodes = True
                bsdf = m.node_tree.nodes['Principled BSDF']
                col = (((k >> 16 & 255) / 255) ** 2.2, ((k >> 8 & 255) / 255) ** 2.2, ((k & 255) / 255) ** 2.2, 1)
                bsdf.inputs['Base Color'].default_value = col
                if c >= GLOW:
                    bsdf.inputs['Emission Color'].default_value = col; bsdf.inputs['Emission Strength'].default_value = 4
                mats[c] = m
            bpy.ops.mesh.primitive_cube_add(size=1, location=(ox + x0 + sx / 2, z0 + sz / 2, y0 + sy / 2))
            o = bpy.context.object; o.scale = (sx, sz, sy); o.data.materials.append(mats[c])
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); scene.collection.objects.link(cam); scene.camera = cam
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = 140
    aim = bpy.data.objects.new('aim', None); scene.collection.objects.link(aim); aim.location = (0, 0, 7)
    cam.location = (-50, -110, 80)
    track = cam.constraints.new('TRACK_TO'); track.target = aim
    sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); scene.collection.objects.link(sun)
    sun.data.energy = 3.5; sun.rotation_euler = (0.7, 0.2, -0.5)
    world = bpy.data.worlds.new('w'); scene.world = world; world.use_nodes = True
    world.node_tree.nodes['Background'].inputs['Color'].default_value = (0.05, 0.02, 0.12, 1)
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    if 'render' in sys.argv:
        render(os.path.join(HERE, 'renders', 'PortalProps.png'))
    else:
        head = ['--!strict', '-- GÉNÉRÉ par art/blender/portal_props.py : ne pas modifier à la main.',
                '-- Portail trou noir (IMP-195) : caisse cosmique et débris de l\'hyperespace. x et z centrés, y depuis le sol.',
                '-- Couleur réservée : STEEL (138, 144, 168) = chaînes de la caisse.',
                'local Props = {}']
        body = []
        for name, fn in MODELS:
            g, _ = build(fn)
            rows, n = luau(name, g)
            body += rows
            print(name, n, 'blocs')
        with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
            f.write('\n'.join(head + body + ['', 'return Props', '']))
        print(OUT)
