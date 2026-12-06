# Aperçu et contrôle de la place du spawn (IMP-020), hors Roblox.
#   py art/blender/preview_plaza.py check                                  -> contrôle des chevauchements (sans Blender)
#   blender -b --factory-startup --python art/blender/preview_plaza.py -- render  -> renders/plaza_*.png
# Reprend les valeurs de MapConfig.SpawnPlaza (à garder alignées) et les blocs générés dans VoxelProps/*.luau.
# Repère Roblox (x, y haut, -z nord) -> Blender (x, -z, y).
import math, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
PROPS_DIR = os.path.join(HERE, '..', '..', 'src', 'server', 'Map', 'VoxelProps')
FLOOR = 0.4
T = 0.3
CREAM, BORDER = (245, 225, 170), (230, 190, 120)
GOLD, RED, TEAL, PAD = (245, 191, 46), (232, 66, 58), (43, 158, 149), (255, 205, 60)
GRASS, PATH = (100, 200, 45), (235, 210, 150)

PADS = [(-22.5, 24), (22.5, 24), (-22.5, 34), (22.5, 34)]
LANTERNS = (0.75, 46, [-60, 60, -100, 100, -140, 140, 180])
BENCHES = (0.6, 34, [-100, 100, -140, 140])
PLANTERS = (0.7, 34, [-60, 60, 180])
PLOT_PATHS = [40, 80, 120, 160, -40, -80, -120, -160]


def load(name):
    s = open(os.path.join(PROPS_DIR, name + '.luau'), encoding='utf8').read()
    pal = [tuple(map(int, m)) for m in re.findall(r'Color3\.fromRGB\((\d+), (\d+), (\d+)\)', s)]
    glow = [int(x) for x in re.search(r'Glow = \{([^}]*)\}', s).group(1).replace(' ', '').split(',') if x]
    nums = [int(x) for x in re.findall(r'-?\d+', s[s.index('Boxes = {'):])]
    boxes = [nums[i:i + 7] for i in range(0, len(nums) - len(nums) % 7, 7)]
    return pal, set(glow), boxes


def rot(angle):
    a = math.radians(angle)
    return math.sin(a), -math.cos(a)


def boxes_world():
    """liste (centre rbx, taille rbx, yaw radians, couleur, glow) : sol, rosace, dalles, props."""
    out = []
    def add(c, s, col, yaw=0.0, glow=False): out.append((c, s, yaw, col, glow))
    # rosace : anneaux (bandes de 2 studs)
    def ring(ri, ro, top, col):
        rows = int(ro * 2 // 2); start = -rows * 2 / 2
        for i in range(rows):
            z = start + (i + .5) * 2
            ho = math.sqrt(max(0, ro * ro - z * z)); hi = math.sqrt(ri * ri - z * z) if abs(z) < ri else 0
            segs = [(-ho, -hi), (hi, ho)] if hi > 0 else [(-ho, ho)]
            for x0, x1 in segs:
                if x1 - x0 >= .5: add(((x0 + x1) / 2, top - T / 2, z), (x1 - x0, T, 2), col)
    ring(15, 17, .55, GOLD); ring(41, 43, .55, TEAL)
    def arm(angle, fr, to, width, top, col):
        steps = max(1, int((to - fr) // 2))
        for i in range(steps):
            w = max(2, 2 * math.floor(width * (1 - i / steps) / 2 + .5)); r = fr + (i + .5) * 2
            sx, sz = rot(angle)
            add((sx * r, top - T / 2, sz * r), (w, T, 2), col, yaw=-math.radians(angle))
    for a in (0, 90, 180, 270): arm(a, 17, 47 if a == 0 else 41, 10, .6, RED if a == 0 else GOLD)
    for a in (45, 135, 225, 315): arm(a, 17, 32, 6, .58, TEAL)
    for (a, r) in PADS:
        sx, sz = rot(a)
        add((sx * r, .475, sz * r), (7.2, .55, 7.2), TEAL); add((sx * r, .75, sz * r), (6, .4, 6), PAD)
    def prop(name, scale, pos, yaw):
        pal, glow, bx = load(name)
        c, s_ = math.cos(yaw), math.sin(yaw)
        for (x0, y0, z0, sx, sy, sz, pi) in bx:
            lx, ly, lz = (x0 + sx / 2) * scale, (y0 + sy / 2) * scale, (z0 + sz / 2) * scale
            # rotation autour de Y (convention CFrame.Angles(0, yaw, 0))
            wx = c * lx + s_ * lz; wz = -s_ * lx + c * lz
            add((pos[0] + wx, FLOOR + ly, pos[1] + wz), (sx * scale, sy * scale, sz * scale), pal[pi - 1], yaw, pi in glow)
    prop('CompassTotem', 1, (0, 0), 0)
    for scale, r, angles, name in ((*LANTERNS, 'Lantern'), (*BENCHES, 'Bench'), (*PLANTERS, 'Planter')):
        for a in angles:
            sx, sz = rot(a)
            prop(name, scale, (sx * r, sz * r), -math.radians(a) + math.pi)
    return out


def footprints():
    """empreintes au sol (centre x, z, demi-taille) des objets qui ne doivent pas se toucher."""
    fp = [('Totem', 0, 0, 13)]
    for (a, r) in PADS:
        sx, sz = rot(a); fp.append(('Pad', sx * r, sz * r, 3.6))
    for scale, r, angles, name, half in ((*LANTERNS, 'Lantern', 3), (*BENCHES, 'Bench', 7.5), (*PLANTERS, 'Planter', 6)):
        for a in angles:
            sx, sz = rot(a); fp.append((name, sx * r, sz * r, half * scale))
    return fp


def check():
    fp = footprints(); bad = 0
    for i in range(len(fp)):
        for j in range(i + 1, len(fp)):
            n1, x1, z1, h1 = fp[i]; n2, x2, z2, h2 = fp[j]
            d = math.hypot(x1 - x2, z1 - z2)
            if d < h1 + h2: print('CHEVAUCHEMENT', n1, n2, round(d, 1)); bad += 1
    # couloirs : allée nord (|x| < 30, z < -38) et axes des chemins des terrains (demi-largeur 6)
    for n, x, z, h in fp:
        if abs(x) < 30 + h and z - h < -38: print('DANS L\'ALLÉE', n, round(x, 1), round(z, 1)); bad += 1
        for a in PLOT_PATHS:
            if n == 'Pad': continue                                 # dalle plate (+0,55 stud) : on marche dessus
            sx, sz = rot(a)
            along = x * sx + z * sz; lateral = abs(x * sz - z * sx)
            if along > 20 and lateral < 6 + h: print('SUR LE CHEMIN', a, n, round(lateral, 1)); bad += 1
    # dalles : hors des branches de la rosace (branche nord : demi-largeur <= 5)
    for (a, r) in PADS:
        sx, sz = rot(a); lateral_n = abs(sx * r)
        if lateral_n < 5 + 3.6: print('DALLE SUR L\'AIGUILLE', a, r); bad += 1
        for d in (45, -45):
            dx, dz = rot(d); lat = abs(sx * r * dz - sz * r * dx)
            if lat < 3 + 3.6 and r < 32 + 3.6: print('DALLE SUR UNE DIAGONALE', a, r, round(lat, 1)); bad += 1
    print('CHECK_OK' if bad == 0 else 'CHECK_FAIL %d' % bad)
    return bad


def render():
    import bpy, bmesh
    from mathutils import Vector
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    mats = {}
    def mat(col, glow):
        k = (col, glow)
        if k not in mats:
            m = bpy.data.materials.new('m%d' % len(mats)); m.use_nodes = True
            b = m.node_tree.nodes['Principled BSDF']
            lin = [((c / 255 + .055) / 1.055) ** 2.4 for c in col]
            b.inputs['Base Color'].default_value = (*lin, 1); b.inputs['Roughness'].default_value = .8
            if glow:
                b.inputs['Emission Color'].default_value = (*lin, 1); b.inputs['Emission Strength'].default_value = 3
            mats[k] = m
        return mats[k]
    groups = {}
    items = boxes_world()
    # sol de l'île, bordure et sol de la place, allée nord, départs des chemins des terrains
    items += [((0, -2, 0), (400, 4, 400), 0, GRASS, False)]
    items += [((0, .15, 0), (106, .3, 106), 0, BORDER, False), ((0, .2, 0), (100, .4, 100), 0, CREAM, False)]
    items += [((0, .175, -69), (60, .35, 62), 0, CREAM, False)]
    for a in PLOT_PATHS:
        sx, sz = rot(a); items.append(((sx * 70, .15, sz * 70), (12, .3, 40), -math.radians(a), PATH, False))
    for (c, s, yaw, col, glow) in items:
        groups.setdefault((col, glow), []).append((c, s, yaw))
    for (col, glow), lst in groups.items():
        bm = bmesh.new()
        for (c, s, yaw) in lst:
            r = bmesh.ops.create_cube(bm, size=1)['verts']
            for v in r:
                x, y, z = v.co.x * s[0], v.co.y * s[1], v.co.z * s[2]   # x, y(haut), z en repère rbx local
                cy_, sy_ = math.cos(yaw), math.sin(yaw)
                wx = cy_ * x + sy_ * z; wz = -sy_ * x + cy_ * z
                v.co = Vector((c[0] + wx, -(c[2] + wz), c[1] + y))
        me = bpy.data.meshes.new('g'); bm.to_mesh(me); bm.free()
        ob = bpy.data.objects.new('g', me); ob.data.materials.append(mat(col, glow)); sc.collection.objects.link(ob)
    # disques : sol de la place rond plutôt que carré (repose sur le carré pour l'aperçu)
    sun = bpy.data.lights.new('sun', 'SUN'); sun.energy = 3.5; so = bpy.data.objects.new('sun', sun)
    so.rotation_euler = (math.radians(50), 0, math.radians(30)); sc.collection.objects.link(so)
    w = bpy.data.worlds.new('w'); w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (.55, .75, 1, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .9
    sc.world = w
    sc.render.engine = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items.keys() else 'BLENDER_EEVEE_NEXT'
    sc.render.resolution_x, sc.render.resolution_y = 1600, 900
    sc.view_settings.view_transform = 'Standard'
    try: sc.eevee.use_bloom = True
    except Exception: pass
    cam = bpy.data.cameras.new('cam'); co = bpy.data.objects.new('cam', cam); sc.collection.objects.link(co); sc.camera = co
    out = os.path.join(HERE, 'renders'); os.makedirs(out, exist_ok=True)
    def shot(name, pos_rbx, target_rbx, lens=24):
        p = Vector((pos_rbx[0], -pos_rbx[2], pos_rbx[1])); t = Vector((target_rbx[0], -target_rbx[2], target_rbx[1]))
        co.location = p; co.rotation_euler = (t - p).to_track_quat('-Z', 'Y').to_euler(); cam.lens = lens
        sc.render.filepath = os.path.join(out, 'plaza_%s.png' % name); bpy.ops.render.render(write_still=True)
    shot('overview', (70, 75, 85), (0, 5, 0), 22)
    shot('spawn_view', (9.2, 5.5, -16), (0, 3, -90), 20)          # tête d'un joueur sur une dalle, regard vers le nord
    shot('back_view', (0, 8, -75), (0, 12, 0), 24)                # depuis l'allée, vers le totem
    cam.type = 'ORTHO'; cam.ortho_scale = 115
    co.location = (0, 0, 120); co.rotation_euler = (0, 0, 0)
    sc.render.resolution_x = sc.render.resolution_y = 1100
    sc.render.filepath = os.path.join(out, 'plaza_top.png'); bpy.ops.render.render(write_still=True)
    print('RENDER_OK')


if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
    if 'render' in argv: render()
    else: sys.exit(1 if check() else 0)
