# GREEDRUSH - blocs scellés en voxel (voxel_kit), un modèle par zone (IMP-189) : cube de 18 briques, réduit en jeu à BlockModel.Height.
#   py art/blender/block_props.py            -> src/shared/Creatures/BlockProps.luau
#   blender -b --factory-startup --python art/blender/block_props.py -- render   -> art/blender/renders/SealedBlocks.png (les 10)
# Coordonnées en briques : x/z centrés, y depuis le sol, avant = -z.
# Même squelette pour toutes les zones (cadre, panneaux, deux tours de chaîne, cadenas) : seules la matière et la décoration
# changent. Le bloc ne dit rien de la créature : toutes les caisses d'une zone sont identiques.
# Couleurs réservées, reconnues en jeu (BlockModel) : STEEL = chaînes (elles sautent une à une), GOLD et KEY = cadenas.
# Ne jamais les employer pour une décoration ; les décorations évitent la bande |x| <= 2 de chaque face (chaînes).
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from voxel_kit import GLOW, Grid, luau  # noqa: E402

OUT = os.path.join(HERE, '..', '..', 'src', 'shared', 'Creatures', 'BlockProps.luau')

STEEL, GOLD, KEY = 0x6c7280, 0xe6af32, 0x3a2a10
N = 9  # demi-côté : cube de 18 briques


def faces(g, fn):
    """Applique fn(box) sur les 4 faces : fn reçoit une fonction box(u0, u1, y0, y1, d0, d1, c) en coordonnées de face
    (u le long de la face, d vers l'extérieur depuis le plan du panneau, d = 0 : première brique devant le panneau)."""
    def front(u0, u1, y0, y1, d0, d1, c): g.box(u0, u1, y0, y1, -8 - d1, -8 - d0, c)
    def back(u0, u1, y0, y1, d0, d1, c): g.box(-u1, -u0, y0, y1, 8 + d0, 8 + d1, c)
    def left(u0, u1, y0, y1, d0, d1, c): g.box(-8 - d1, -8 - d0, y0, y1, -u1, -u0, c)
    def right(u0, u1, y0, y1, d0, d1, c): g.box(8 + d0, 8 + d1, y0, y1, u0, u1, c)
    for f in (front, back, left, right):
        fn(f)


def corners(g, fn):
    """fn(x, z) pour chaque poteau d'angle (coin bas-gauche du poteau 3 × 3)."""
    for x in (-N, N - 3):
        for z in (-N, N - 3):
            fn(x, z)


def skeleton(g, body, frame, light):
    g.box(-8, 8, 1, 17, -8, 8, body)                       # coeur en retrait : chaque face est un panneau encadré
    g.cut(-7, 7, 2, 16, -7, 7)                             # creux : chaque panneau reste d'un seul tenant (pétales)
    corners(g, lambda x, z: g.box(x, x + 3, 0, 18, z, z + 3, frame))
    for y in (0, 16):
        g.box(-N, N, y, y + 2, -N, -N + 2, frame); g.box(-N, N, y, y + 2, N - 2, N, frame)
        g.box(-N, -N + 2, y, y + 2, -N, N, frame); g.box(N - 2, N, y, y + 2, -N, N, frame)
    g.box(-5, 5, 17, 18, -5, 5, light)                     # plaque du dessus


def chains(g):
    links = ((2, 2), (7, 1), (12, 2))                      # (bas du maillon, demi-largeur) : à plat, de chant, à plat
    for s in (-1, 1):
        f = -N - 1 if s < 0 else N
        for i, (y0, w) in enumerate(links):
            if not (s < 0 and i == 1):                     # le cadenas prend la place du maillon central de l'avant
                g.box(-w, w, y0, y0 + 4, f, f + 1, STEEL)
            g.box(f, f + 1, y0, y0 + 4, -w, w, STEEL)
        g.box(-1, 1, 16, 19, f, f + 1, STEEL); g.box(f, f + 1, 16, 19, -1, 1, STEEL)
        a, b = (-N, -3) if s < 0 else (3, N)
        g.box(-1, 1, 18, 19, a, b, STEEL); g.box(a, b, 18, 19, -1, 1, STEEL)
    g.box(-3, 3, 18, 20, -3, 3, STEEL)                     # anneau au croisement
    g.box(-3, 3, 5, 10, -N - 2, -N, GOLD)                  # cadenas
    g.box(-2, -1, 10, 12, -N - 2, -N - 1, GOLD); g.box(1, 2, 10, 12, -N - 2, -N - 1, GOLD); g.box(-2, 2, 12, 13, -N - 2, -N - 1, GOLD)
    g.box(-1, 1, 6, 8, -N - 2, -N - 1, KEY)


# ---- les zones : (nom, matière, cadre, plaque, décor) ----

def forest(g):  # écorce, racines, mousse
    body, frame, light = 0x7a5230, 0x4f3520, 0x9c6c44
    skeleton(g, body, frame, light)
    faces(g, lambda f: [f(u, u + 1, 2, 16, -1, 0, 0x5c3c22) for u in (-5, 4)])        # rainures des planches
    corners(g, lambda x, z: (g.box(x - (1 if x < 0 else -3), x + (0 if x < 0 else 4), 0, 2, z, z + 3, 0x5a3a1c),
                             g.box(x, x + 3, 0, 2, z - (1 if z < 0 else -3), z + (0 if z < 0 else 4), 0x5a3a1c),
                             g.box(x, x + 3, 18, 19, z, z + 3, 0x5aa83c)))            # racines au pied, mousse en haut
    g.box(-8, -5, 18, 19, 5, 8, 0x5aa83c); g.box(5, 8, 18, 19, -8, -6, 0x78c850)
    chains(g)
    return body


def desert(g):  # grès, bandes de cuivre, turquoises, toit en gradins
    body, frame, light = 0xe2be78, 0xb8683a, 0xf0d498
    skeleton(g, body, frame, light)
    faces(g, lambda f: [f(-6, 6, y, y + 1, -1, 0, 0xc9a462) for y in (6, 11)])         # assises de pierre
    faces(g, lambda f: [f(u, u + 2, 13, 15, 0, 1, 0x38c8c0) for u in (-5, 3)])         # turquoises
    g.box(-3, 3, 18, 19, -3, 3, light)                                                # gradin
    corners(g, lambda x, z: g.box(x + 1, x + 2, 18, 20, z + 1, z + 2, 0xd08048))     # pointes de cuivre
    chains(g)
    return body


def volcano(g):  # basalte, veines de lave, pointes
    body, frame, light = 0x3a2a2a, 0x241a1a, 0x5a3e36
    lava = 0xff7a1e + GLOW
    skeleton(g, body, frame, light)
    def veins(f):
        for u0, u1, y0, y1 in ((-5, -4, 2, 8), (-5, -2, 7, 8), (-3, -2, 8, 13), (4, 5, 2, 6), (3, 6, 5, 6), (5, 6, 6, 14)):
            f(u0, u1, y0, y1, -1, 0, lava)
    faces(g, veins)
    g.box(-5, 5, 17, 18, -5, 5, light); g.box(-4, 4, 17, 18, 4, 5, lava)
    corners(g, lambda x, z: (g.box(x, x + 3, 18, 19, z, z + 3, frame), g.box(x + 1, x + 2, 19, 21, z + 1, z + 2, 0x4a3030)))
    chains(g)
    return body


def ash(g):  # pierre de cendre, braises, bords calcinés
    body, frame, light = 0x5c5656, 0x3a3636, 0x7a7272
    ember = 0xff9a3c + GLOW
    skeleton(g, body, frame, light)
    faces(g, lambda f: [f(u, u + 1, y, y + 1, 0, 1, ember) for u, y in ((-5, 4), (4, 9), (-4, 13), (5, 14))])
    faces(g, lambda f: [f(u, u + 3, 14, 16, -1, 0, 0x2a2626) for u in (-6, 3)])        # suie sous le rebord
    corners(g, lambda x, z: g.cut(x + (0 if x < 0 else 2), x + (1 if x < 0 else 3), 17, 18, z + (0 if z < 0 else 2), z + (1 if z < 0 else 3)))
    chains(g)
    return body


def highlands(g):  # pierre taillée, plaques et rivets de fer
    body, frame, light = 0x968470, 0x4c5058, 0xb0a08a
    skeleton(g, body, frame, light)
    faces(g, lambda f: (f(-6, 6, 9, 10, -1, 0, 0x7c6c5a), f(-1, 0, 2, 9, -1, 0, 0x7c6c5a), f(0, 1, 10, 16, -1, 0, 0x7c6c5a)))
    def rivets(f):
        for u in (-8, -5, 4, 7):
            for y in (0, 16):
                f(u, u + 1, y, y + 1, 1, 2, 0x9aa0a8)
    faces(g, rivets)
    chains(g)
    return body


def mountain_forest(g):  # bois de pin, mousse, champignon
    body, frame, light = 0x5e3c24, 0x3a2414, 0x4c9a48
    skeleton(g, body, frame, light)
    faces(g, lambda f: [f(-6, 6, y, y + 1, -1, 0, 0x4a2e1a) for y in (5, 9, 13)])     # rondins
    faces(g, lambda f: [f(u, u + 2, 15, 16, 0, 1, 0x4c9a48) for u in (-6, 4)])        # mousse qui coule
    g.box(-9, 9, 18, 19, -9, -6, 0x4c9a48); g.box(-9, 9, 18, 19, 6, 9, 0x5aaa50)
    g.box(6, 7, 19, 21, 6, 7, 0xf0e6d0); g.box(5, 8, 21, 22, 5, 8, 0xd8382c); g.box(6, 7, 22, 23, 6, 7, 0xd8382c)
    chains(g)
    return body


def snow(g):  # bois, chapeau de neige, glaçons
    body, frame, light = 0x8a5a34, 0x5c3a20, 0xf4f8ff
    skeleton(g, body, frame, light)
    g.box(-9, 9, 18, 19, -9, 9, 0xf4f8ff)
    faces(g, lambda f: (f(-9, -5, 15, 18, 1, 2, 0xf4f8ff), f(4, 9, 16, 18, 1, 2, 0xf4f8ff)))
    faces(g, lambda f: [f(u, u + 1, y, 16, 1, 2, 0xbfe4ff) for u, y in ((-6, 12), (-4, 13), (3, 13), (5, 11))])
    chains(g)
    return body


def ice(g):  # bloc de glace, métal givré, cristaux
    body, frame, light = 0x9ad4f4, 0x5a9ac8, 0xd8f0ff
    skeleton(g, body, frame, light)
    faces(g, lambda f: [f(u, u + 1, y, y + 1, -1, 0, 0xe8f8ff) for u, y in ((-5, 4), (-4, 5), (4, 11), (5, 12), (-5, 13))])
    corners(g, lambda x, z: (g.box(x, x + 3, 18, 20, z, z + 3, 0xc8ecff), g.box(x + 1, x + 2, 20, 23, z + 1, z + 2, 0xe8f8ff)))
    chains(g)
    return body


def ruins(g):  # pierre usée, rune, mousse, angle cassé
    body, frame, light = 0xbea074, 0x8a7050, 0xd4bc90
    rune = 0x4ad8c8 + GLOW
    skeleton(g, body, frame, light)
    faces(g, lambda f: (f(-6, -3, 12, 13, -1, 0, rune), f(-6, -5, 9, 12, -1, 0, rune), f(3, 6, 4, 5, -1, 0, rune), f(5, 6, 5, 8, -1, 0, rune)))
    faces(g, lambda f: f(3, 6, 0, 3, 1, 2, 0x6a9a48))
    g.cut(N - 3, N, 15, 18, N - 3, N); g.box(N - 3, N, 15, 16, N - 3, N, 0x6a9a48)
    chains(g)
    return body


def jungle(g):  # pierre de temple, lianes, plaque d'or
    body, frame, light = 0x7c8a6a, 0x55603e, 0xd8a838
    skeleton(g, body, frame, light)
    def vines(f):
        for u, y in ((-5, 6), (4, 9)):
            f(u, u + 1, y, 18, 1, 2, 0x3c8a2c)
            f(u - 1, u, y + 3, y + 4, 1, 2, 0x52a838); f(u + 1, u + 2, y + 6, y + 7, 1, 2, 0x52a838)
    faces(g, vines)
    g.box(-9, 9, 18, 19, -9, 9, 0x3c8a2c); g.cut(-5, 5, 18, 19, -5, 5)
    chains(g)
    return body


ZONES = [('Forest', forest), ('Desert', desert), ('Volcano', volcano), ('Ash', ash), ('Highlands', highlands),
         ('MountainForest', mountain_forest), ('Snow', snow), ('Ice', ice), ('Ruins', ruins), ('Jungle', jungle)]


def build(fn):
    g = Grid()
    return g, fn(g)


def render(path):
    """Aperçu Blender : les 10 caisses en deux rangées, vue 3/4 avant."""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in {e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items} else 'BLENDER_EEVEE'
    scene.render.resolution_x, scene.render.resolution_y = 1800, 800
    scene.view_settings.view_transform = 'Standard'
    mats = {}
    for i, (_, fn) in enumerate(ZONES):
        g, _ = build(fn)
        ox, oy = (i % 5 - 2) * 30, (i // 5) * 30
        for x0, y0, z0, sx, sy, sz, c in g.blocks()[0]:
            if c not in mats:
                k = c & 0xffffff
                m = bpy.data.materials.new(str(c)); m.use_nodes = True
                bsdf = m.node_tree.nodes['Principled BSDF']
                col = (((k >> 16 & 255) / 255) ** 2.2, ((k >> 8 & 255) / 255) ** 2.2, ((k & 255) / 255) ** 2.2, 1)
                bsdf.inputs['Base Color'].default_value = col
                if c >= GLOW:
                    bsdf.inputs['Emission Color'].default_value = col; bsdf.inputs['Emission Strength'].default_value = 3
                mats[c] = m
            bpy.ops.mesh.primitive_cube_add(size=1, location=(ox + x0 + sx / 2, oy + z0 + sz / 2, y0 + sy / 2))
            o = bpy.context.object; o.scale = (sx, sz, sy); o.data.materials.append(mats[c])
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); scene.collection.objects.link(cam); scene.camera = cam
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = 150
    aim = bpy.data.objects.new('aim', None); scene.collection.objects.link(aim); aim.location = (0, 15, 10)
    cam.location = (-60, -110, 110)
    track = cam.constraints.new('TRACK_TO'); track.target = aim
    sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); scene.collection.objects.link(sun)
    sun.data.energy = 4; sun.rotation_euler = (0.7, 0.2, -0.5)
    world = bpy.data.worlds.new('w'); scene.world = world; world.use_nodes = True
    world.node_tree.nodes['Background'].inputs['Color'].default_value = (0.55, 0.6, 0.7, 1)
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    if 'render' in sys.argv:
        render(os.path.join(HERE, 'renders', 'SealedBlocks.png'))
    else:
        head = ['--!strict', '-- GÉNÉRÉ par art/blender/block_props.py : ne pas modifier à la main.',
                '-- Blocs scellés (IMP-189), un par zone : 18 briques de côté, x et z centrés, y depuis le sol. Couleurs réservées : voir le script.',
                'local Props = {}', 'Props.Zones = {} :: { any } -- dans l\'ordre des zones']
        body = []
        for i, (name, fn) in enumerate(ZONES):
            g, base = build(fn)
            rows, n = luau(name, g)
            rows.insert(2, '\tBase = Color3.fromRGB(%d, %d, %d), -- matière (poussière, version légère du sac)' % (base >> 16 & 255, base >> 8 & 255, base & 255))
            body += rows + ['Props.Zones[%d] = Props.%s' % (i + 1, name)]
            print(name, n, 'blocs')
        with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
            f.write('\n'.join(head + body + ['', 'return Props', '']))
        print(OUT)
