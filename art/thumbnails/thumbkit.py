# Boîte à outils des miniatures (IMP-231) : lit les vraies créatures, blocs et gardiens du jeu (fichiers Luau) et les pose
# dans Blender, avec un explorateur articulé. Repère de tout le module : celui de Roblox (Y en haut, avant = -Z).
import math, os, re
import bpy
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
B = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Roblox -> Blender
V = Vector


def cf(x=0, y=0, z=0, rx=0, ry=0, rz=0, s=1):
    """Position, rotation (degrés, ordre de CFrame.Angles) et échelle."""
    r = math.radians
    return (Matrix.Translation((x, y, z)) @ Matrix.Rotation(r(rx), 4, 'X') @ Matrix.Rotation(r(ry), 4, 'Y')
            @ Matrix.Rotation(r(rz), 4, 'Z') @ Matrix.Scale(s, 4))


def look_at(at, to, up=(0, 1, 0)):
    """Comme CFrame.lookAt : -Z regarde `to`."""
    at, to, up = V(at), V(to), V(up)
    back = (at - to).normalized()
    right = up.cross(back)
    right = right.normalized() if right.length > 1e-5 else V((1, 0, 0))
    top = back.cross(right)
    m = Matrix((right, top, back)).transposed().to_4x4()
    m.translation = at
    return m


# ------------------------------------------------------------------ matières
_mats = {}


def mat(rgb, glow=0.0, rough=0.35, metal=0.0):
    key = (tuple(rgb), glow, rough, metal)
    if key not in _mats:
        m = bpy.data.materials.new(str(key)); m.use_nodes = True
        p = m.node_tree.nodes['Principled BSDF']
        col = tuple((c / 255) ** 2.2 for c in rgb) + (1,)
        p.inputs['Base Color'].default_value = col
        p.inputs['Roughness'].default_value = rough
        p.inputs['Metallic'].default_value = metal
        if glow:
            p.inputs['Emission Color'].default_value = col
            p.inputs['Emission Strength'].default_value = glow
        _mats[key] = m
    return _mats[key]


# ------------------------------------------------------------------ maillages
CUBE = [(-.5, -.5, -.5), (.5, -.5, -.5), (.5, .5, -.5), (-.5, .5, -.5), (-.5, -.5, .5), (.5, -.5, .5), (.5, .5, .5), (-.5, .5, .5)]
FACES = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (1, 2, 6, 5), (0, 4, 7, 3)]


def boxes(items, place=Matrix.Identity(4), bevel=0.0, segments=2, group=None):
    """`items` : (matrice locale, taille, matière). Un seul objet."""
    verts, faces, idx, slots = [], [], [], {}
    for m, size, material in items:
        n = len(verts)
        for v in CUBE:
            verts.append(m @ V((v[0] * size[0], v[1] * size[1], v[2] * size[2])))
        slot = slots.setdefault(material.name, (len(slots), material))[0]
        for f in FACES:
            faces.append(tuple(n + i for i in f)); idx.append(slot)
    mesh = bpy.data.meshes.new("boxes"); mesh.from_pydata(verts, [], faces)
    for _, material in sorted(slots.values(), key=lambda s: s[0]):
        mesh.materials.append(material)
    mesh.polygons.foreach_set("material_index", idx)
    o = bpy.data.objects.new("boxes", mesh); bpy.context.scene.collection.objects.link(o)
    o.matrix_world = B @ place
    if bevel:
        b = o.modifiers.new("b", 'BEVEL'); b.width = bevel; b.segments = segments; b.limit_method = 'NONE'
        b.harden_normals = True
        mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    o["group"] = group or ""
    return o


# ------------------------------------------------------------------ modèles du jeu
def _read(path):
    return open(os.path.join(ROOT, path), encoding="utf-8").read()


def voxels(path, name):
    """Boîtes d'un modèle voxel (CreatureProps, BlockProps, VoxelProps)."""
    text = _read(path)
    i = text.index(f'Name = "{name}"')
    text = text[i:]
    end = re.search(r'\n\}', text); text = text[:end.start()]
    pal = [tuple(map(int, c)) for c in re.findall(r"Color3\.fromRGB\((\d+), (\d+), (\d+)\)", text[text.index("Palette"):text.index("Boxes")])]
    glow = {int(v) for v in re.findall(r"\d+", re.search(r"Glow = \{([^}]*)\}", text).group(1))}
    body = re.sub(r"--[^\n]*", "", text[text.index("Boxes = {") + 9:])
    nums = [float(v) for v in re.findall(r"-?\d+\.?\d*", body[:body.index("}")] if "}" in body else body)]
    return pal, glow, [nums[k:k + 7] for k in range(0, len(nums) - 6, 7)]


def rainbow(t):
    import colorsys
    return tuple(int(255 * c) for c in colorsys.hsv_to_rgb(t % 1, .78, 1))


def model(path, name, place, height=None, glow=2.2, paint=None, group=None, bevel=.09, scale=None):
    """Pose un modèle voxel : pieds sur l'origine de `place`, hauteur en studs. `paint(x, y, z, couleur)` change la teinte."""
    pal, lit, raw = voxels(path, name)
    top = max(b[1] + b[4] for b in raw); low = min(b[1] for b in raw)
    k = scale or height / (top - low)
    items = []
    for x, y, z, sx, sy, sz, c in raw:
        c = int(c); rgb = pal[c - 1]
        if paint and c not in lit:
            rgb = paint((x + sx / 2) * k, (y - low + sy / 2) * k, (z + sz / 2) * k, rgb)
        items.append((Matrix.Translation((x + sx / 2, y - low + sy / 2, z + sz / 2)), (sx, sy, sz), mat(rgb, glow if c in lit else 0)))
    return boxes(items, place @ Matrix.Scale(k, 4), bevel, 2, group)


CREATURES = "src/shared/Creatures/CreatureProps.luau"
BLOCKS = "src/shared/Creatures/BlockProps.luau"


def creature(name, place, height, **kw):
    return model(CREATURES, name, place, height, **kw)


def block(zone, place, height, **kw):
    return model(BLOCKS, zone, place, height, **kw)


def guardian(zone, place, body, head, left, right, group="guardian", scale=1.0, glow=5, arms_only=False, fix=None, dim=(1, 1, 1)):
    """Gardien posé comme GuardianView.pose : corps, tête et mains (matrices, studs). `fix` : {os: matrice} imposées ; `dim` : teinte tout sauf la tête."""
    text = _read("src/client/Run/GuardianSkins.luau")
    s = text.index(f"GuardianSkins[{zone}] = {{"); e = text.find("\nGuardianSkins[", s + 5)
    text = re.sub(r"--[^\n]*", "", text[s:e if e > 0 else None])
    pal = [tuple(map(int, c)) for c in re.findall(r"Color3\.fromRGB\((\d+), (\d+), (\d+)\)", text[:text.index("Glow")])]
    lit = {int(v) for v in re.findall(r"\[(\d+)\] = true", text[:text.index("Bones")])}
    num = r"\{((?:\s*-?[\d.]+\s*,?)+)\}"
    rows = lambda t: [[float(v) for v in re.findall(r"-?[\d.]+", r)] for r in re.findall(num, t)]
    parts = {"Eyes": rows(text[text.index("Eyes"):text.index("Bones")])}
    for m in re.finditer(r"\n\t\t(\w+) = \{(.*?)\n\t\t\}", text[text.index("Bones"):], re.S):
        parts[m.group(1)] = rows(m.group(2))
    U = F = 15.0; HZ = 6.0
    view = _read("src/client/Run/GuardianView.luau")
    arm = float(re.search(r"\bARM = (-?[\d.]+)", view).group(1))
    ev = lambda t: [float(eval(v, {"ARM": arm})) for v in t.split(",")]
    vec = lambda n: V([v for v in re.search(rf"\b{n}\b[^=\n]*= [^\n]*?Vector3\.new\(([^)]*)\)", view) and ev(re.search(rf"\b{n}\b[^=\n]*= [^\n]*?Vector3\.new\(([^)]*)\)", view).group(1))])
    shoulder, elbow, neck_from = vec("SHOULDER"), vec("ELBOW"), vec("NECK_FROM")
    tm = re.search(r"\bTORSO\b = CFrame\.new\(([^)]*)\)(?: \* CFrame\.Angles\(([^\n]*)\)\n)?", view)
    torso = Matrix.Translation(ev(tm.group(1)))
    pose = {"Torso": body @ torso, "Head": head}
    a, b = body @ neck_from, head @ V((0, 0, 4))
    for k in range(3):
        t = (k + .5) / 3; at = a.lerp(b, t) + V((0, 10 * t * (1 - t), 0))
        pose[f"Neck{k+1}"] = look_at(at, at + b - a + V((0, 10 - 20 * t, 0)), (0, 0, 1))
    for side, hand in ((-1, left), (1, right)):
        n = "Left" if side < 0 else "Right"
        mir = lambda v: V((v.x * side, v.y, v.z))
        sock = body @ Matrix.Translation(mir(shoulder)); sh = sock.translation; wr = hand @ V((0, 0, HZ / 2))
        reach = wr - sh; L = min(max(reach.length, 1), U + F - .05); al = reach.normalized()
        pole = mir(elbow); pole = (pole - al * pole.dot(al)).normalized()
        q = (U * U - F * F + L * L) / (2 * L); el = sh + al * q + pole * math.sqrt(max(0, U * U - q * q))
        pose[n + "Hand"] = hand; pose[n + "Shoulder"] = sock
        pose[n + "UpperArm"] = look_at((sh + el) / 2, el, pole); pose[n + "Forearm"] = look_at((el + wr) / 2, wr, pole)
    pose.update(fix or {}); items = []

    def dress(bone, lst, mirror=1):
        for r in lst:
            r = r + [0] * (10 - len(r))
            m = pose[bone] @ cf(r[0] * mirror, r[1], r[2], r[7], r[8] * mirror, r[9] * mirror)
            k = (1, 1, 1) if bone == "Head" or int(r[6]) in lit else dim
            items.append((m, r[3:6], mat(tuple(c * f for c, f in zip(pal[int(r[6]) - 1], k)), glow if int(r[6]) in lit else 0)))
    for name, lst in parts.items():
        if arms_only and not re.search("Hand|arm|Arm", name): continue
        if name == "Eyes": dress("Head", lst)
        elif name == "Neck": [dress(f"Neck{k}", lst) for k in (1, 2, 3)]
        elif name in pose: dress(name, lst)
        else: dress("Right" + name, lst); dress("Left" + name, lst, -1)
    return boxes(items, place @ Matrix.Scale(scale, 4), .12, 2, group)


# ------------------------------------------------------------------ personnage : le Roblox classique (référence du propriétaire)
SKIN, JACKET, SHIRT, PANTS, SHOE = (216, 210, 216), (30, 30, 40), (20, 108, 200), (40, 66, 72), (26, 28, 34)


def _textured(name, path, rough=.45, alpha=False):
    img = bpy.data.images.load(os.path.join(os.path.dirname(__file__), "faces", path), check_existing=True)
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; p = nt.nodes['Principled BSDF']; t = nt.nodes.new('ShaderNodeTexImage'); t.image = img
    nt.links.new(t.outputs['Color'], p.inputs['Base Color'])
    if alpha: nt.links.new(t.outputs['Alpha'], p.inputs['Alpha'])
    p.inputs['Roughness'].default_value = rough
    return m


def _mesh(name, verts, faces, uvs, m, place, group, smooth=False):
    mesh = bpy.data.meshes.new(name); mesh.from_pydata(verts, [], faces)
    if uvs:
        uv = mesh.uv_layers.new()
        for loop in mesh.loops: uv.data[loop.index].uv = uvs[loop.vertex_index]
    mesh.materials.append(m); mesh.polygons.foreach_set("use_smooth", [smooth] * len(mesh.polygons))
    o = bpy.data.objects.new(name, mesh); bpy.context.scene.collection.objects.link(o); o.matrix_world = B @ place; o["group"] = group
    return o


def _head_mesh():
    """Tête classique, lue dans l'installation de Roblox (format .mesh 2.00)."""
    import glob, struct
    path = sorted(glob.glob(os.path.expandvars(r"%LOCALAPPDATA%\Roblox\Versions\*\content\avatar\heads\head.mesh")))[-1]
    d = open(path, "rb").read(); k = d.index(b"\n") + 1
    hs, vs, fs, nv, nf = struct.unpack_from("<HBBII", d, k); k += hs
    verts = [struct.unpack_from("<3f", d, k + i * vs) for i in range(nv)]
    return verts, [struct.unpack_from("<3I", d, k + nv * vs + i * fs) for i in range(nf)]


def _hair(hm, group):
    """Grosses mèches plates autour d'une raie. Angles : 0 = devant, positif = gauche de l'écran vu de face."""
    m = _textured("hair", "hair.png", .3)
    verts, faces, uvs = [], [], []

    def lock(a0, a1, end, width, out=.8, high=.9, start=.1, thick=.13):
        n0 = len(verts); pts = []
        N = 9
        for i in range(N + 1):
            t = i / N
            if t < .5:  # de la raie jusqu'au bord du crâne
                u = t / .5; a = a0 + (a1 - a0) * u * .6; r = start + (out - start) * math.sin(u * math.pi / 2); y = high - .24 * u ** 2.4
            else:  # puis la mèche tombe
                u = (t - .5) / .5; a = a0 + (a1 - a0) * (.6 + .4 * u); r = out + .07 * math.sin(u * 2.4); y = high - .24 + (end - high + .24) * u
            a = math.radians(a); pts.append(V((.12 * (1 - t) + math.sin(a) * r, y, -math.cos(a) * r)))
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, N)] - pts[max(i - 1, 0)]).normalized(); o = V((p.x, .25 if i < 4 else 0, p.z)).normalized()
            side = d.cross(o).normalized(); o = side.cross(d).normalized(); w = width * (.62 + .38 * min(1, i / 4)) / 2
            for x, z, u in ((-1, -1, 0), (-1, .35, .08), (-.45, 1, .3), (.45, 1, .7), (1, .35, .92), (1, -1, 1)):
                verts.append(p + side * w * x + o * thick * z); uvs.append((u, i / N))
        for i in range(N):
            for j in range(6):
                a, b = n0 + i * 6 + j, n0 + i * 6 + (j + 1) % 6; faces.append((a, b, b + 6, a + 6))
        faces.append(tuple(n0 + j for j in range(5, -1, -1))); faces.append(tuple(n0 + N * 6 + j for j in range(6)))
    # devant : courte à gauche de l'écran, mèche sur le front à droite
    lock(62, 44, .1, .42); lock(82, 66, -.28, .46, .84); lock(-6, -22, .24, .34, .83, .95); lock(-28, -46, -.02, .46, .86, .97); lock(-58, -72, -.36, .46, .86, .94)
    for a, e, w in ((100, -.42, .48), (126, -.3, .5), (152, -.44, .5), (180, -.34, .52), (208, -.46, .5), (234, -.32, .5), (262, -.44, .46)):
        lock(a - 8, a + 4, e, w, .84, .92 + .02 * math.sin(a))
    for a, e in ((113, -.2), (140, -.16), (166, -.2), (194, -.14), (221, -.2), (248, -.16), (280, -.2)): lock(a, a + 6, e, .5, .77, .86)
    lock(40, 88, .2, .5, .78, 1.0); lock(-60, -110, .1, .5, .8, 1.02); lock(140, 160, .2, .55, .8, 1.0); lock(-130, -150, .16, .55, .8, .99)
    _mesh("hair", verts, faces, uvs, m, hm, group)
    cap, cf_, N, M = [], [], 24, 7  # crâne sous les mèches
    for j in range(M + 1):
        e = math.pi / 2 * j / M
        for i in range(N):
            a = 2 * math.pi * i / N; cap.append((math.sin(a) * .74 * math.cos(e), .42 + .42 * math.sin(e), -math.cos(a) * .74 * math.cos(e)))
    for j in range(M):
        for i in range(N): cf_.append((j * N + i, j * N + (i + 1) % N, (j + 1) * N + (i + 1) % N, (j + 1) * N + i))
    _mesh("cap", cap, cf_, None, mat((112, 48, 10), 0, .5), hm, group, True)


def hero(place, arms, legs, face="grin", lean=0, head=(0, 0, 0), group="hero", size=1.42):
    """`arms`, `legs` : {-1: (direction haut, direction bas), 1: ...}, vecteurs dans le repère du buste / des hanches."""
    up = place @ cf(0, 2, 0, -lean)
    skin, jacket = mat(SKIN), mat(JACKET, 0, .4)
    soft = [(up @ cf(0, 1, 0), (1.9, 2, 1.02), mat(SHIRT))]
    for s in (-1, 1):  # veste ouverte sur le t-shirt bleu
        soft.append((up @ cf(s * .7, 1.02, 0), (.7, 2.04, 1.16), jacket))
        soft.append((up @ cf(s * .7, .12, 0), (.74, .3, 1.22), mat((44, 44, 58), 0, .4)))
    soft.append((up @ cf(0, 1.02, .34), (2, 2.04, .5), jacket)); soft.append((up @ cf(0, .12, .36), (2.06, .3, .52), mat((44, 44, 58), 0, .4)))
    soft.append((up @ cf(0, 1.94, -.1), (.8, .2, 1), mat((226, 60, 66))))
    z = -.525
    _mesh("print", [(-.36, .66, z), (.36, .66, z), (.36, 1.38, z), (-.36, 1.38, z)], [(0, 3, 2, 1)], [(1, 0), (0, 0), (0, 1), (1, 1)], _textured("print", "print.png", .5, True), up, group)

    def limb(base, a, dirs, w, mats, L=1.0):
        d1, d2 = V(dirs[0]).normalized(), V(dirs[1]).normalized()
        p = V(a); q = p + d1 * L; r = q + d2 * L
        pole = (0, 0, 1) if abs(d1.y) > .5 else (0, 1, 0)
        pole2 = (0, 0, 1) if abs(d2.y) > .5 else (0, 1, 0)
        soft.append((base @ look_at((p + q) / 2, q, pole), (w * 1.04, w * 1.04, L + .5), mats[0]))
        soft.append((base @ look_at((q + r) / 2, r, pole2), (w * .94, w * .94, L + .3), mats[1]))
        e = r + d2 * .18
        soft.append((base @ look_at(e, e + d2, pole2), (w * .98, w * .98, .62), mats[2]))
    for s in (-1, 1):
        limb(up, (s * 1.5, 1.6, 0), arms[s], .96, (jacket, skin, skin))
        limb(place @ cf(0, 2, 0), (s * .52, -.05, 0), legs[s], .98, (mat(PANTS, 0, .7), mat(PANTS, 0, .7), mat(SHOE)))
    hm = up @ cf(0, 2.05 + .64 * size, 0, *head, size)
    v, f = _head_mesh(); k = 1.2
    o = _mesh("head", [(x * k, y * k, z * k) for x, y, z in v], f, None, skin, hm, group, True)
    _face(hm, face, group); _hair(hm, group)
    boxes(soft, bevel=.09, segments=3, group=group)
    return None, up


def _face(hm, kind, group):
    m = _textured("face_" + kind, kind + ".png", .5, True)
    # bande courbe posée sur le cylindre de la tête
    verts, faces, uvs = [], [], []
    N = 20; span = math.radians(112); r = .735; hh = .6
    for i in range(N + 1):
        a = -span / 2 + span * i / N
        for y in (-hh, hh):
            verts.append((math.sin(a) * r, y - .04, -math.cos(a) * r)); uvs.append((1 - i / N, (y + hh) / (2 * hh)))
    for i in range(N):
        faces.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
    mesh = bpy.data.meshes.new("face"); mesh.from_pydata(verts, [], faces)
    uv = mesh.uv_layers.new()
    for loop in mesh.loops:
        uv.data[loop.index].uv = uvs[loop.vertex_index]
    mesh.materials.append(m)
    o = bpy.data.objects.new("face", mesh); bpy.context.scene.collection.objects.link(o)
    o.matrix_world = B @ hm; o["group"] = group


# ------------------------------------------------------------------ décor et pièces
def ground(rgb, y=0, size=400, stud=4.0, near=None, radius=90, bounce=True, place=Matrix.Identity(4)):
    """Sol à studs, comme le hub. `near` : centre de la zone où les studs sont dessinés."""
    items = [(cf(0, y - 2, 0), (size, 4, size), mat(rgb, 0, .6))]
    boxes(items, place, group="ground")
    cx, cz = near or (0, 0)
    c2 = tuple(min(255, int(c * 1.06)) for c in rgb)
    bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=stud * .3, depth=.5)
    s = bpy.context.object; s.data.materials.append(mat(c2, 0, .5)); bpy.ops.object.shade_flat()
    n = int(radius / stud)
    for i in range(-n, n + 1):
        for j in range(-n, n + 1):
            if i * i + j * j > n * n: continue
            o = bpy.data.objects.new("stud", s.data); bpy.context.scene.collection.objects.link(o)
            o.matrix_world = B @ place @ cf(cx + i * stud, y, cz + j * stud) @ Matrix.Rotation(math.radians(90), 4, 'X')
            o["group"] = "ground"
    bpy.data.objects.remove(s)
    for o in bpy.context.scene.objects:  # sans rebond : le sol ne teinte pas le personnage
        if o.get("group") == "ground": o.visible_diffuse = bounce


def prop(biome, name, place, scale=.5, **kw):
    """Obstacle ou décor d'un biome, à l'échelle du jeu (0,5 pour les obstacles, 1 pour le décor)."""
    return model(f"src/shared/Run/Biomes/{biome}Props.luau", name, place, scale=scale, bevel=.1 if scale < .8 else .06, **kw)


def track(biome, z0, z1, near=None):
    """Les cinq voies du jeu, séparations, bordures et bas-côtés, aux couleurs du biome."""
    text = _read(f"src/shared/Run/Biomes/{biome}.luau"); text = text[text.index(".Colors = {"):]
    c = lambda n: tuple(map(int, re.search(rf"\b{n} = rgb\((\d+), (\d+), (\d+)\)", text).groups()))
    L, zm = abs(z1 - z0), (z0 + z1) / 2; it = []
    for k in range(-2, 3): it.append((cf(k * 10, -1, zm), (9.3, 2, L), mat(c("Lane" if k % 2 else "LaneCenter"), 0, .7)))
    for k in (-15, -5, 5, 15): it.append((cf(k, -.98, zm), (.7, 2.04, L), mat(c("Divider"), 0, .6)))
    for s in (-1, 1):
        it.append((cf(s * 26, 0, zm), (2, 2.4, L), mat(c("Curb"), 0, .7)))
        it.append((cf(s * 46, -1.2, zm), (40, 2, L), mat(c("GroundNear"), 0, .8))); it.append((cf(s * 126, -1.6, zm), (130, 2, L), mat(c("GroundFar"), 0, .8)))
    boxes(it, group="ground")


def coin(place, r=1.0, group=None):
    for rr, d, c in ((1, .3, (255, 184, 20)), (.74, .38, (255, 222, 70))):
        bpy.ops.mesh.primitive_cylinder_add(vertices=40, radius=r * rr, depth=r * d)
        o = bpy.context.object; o.matrix_world = B @ place; o.data.materials.append(mat(c, .25, .2, .35))
        q = o.modifiers.new("b", 'BEVEL'); q.width = r * .07; q.segments = 3; bpy.ops.object.shade_smooth()
        o["group"] = group or ""


# ------------------------------------------------------------------ scène et rendu
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True); _mats.clear()


def light(kind, at, to, energy, color=(1, 1, 1), size=10):
    d = bpy.data.lights.new(kind, kind); d.energy = energy; d.color = color
    if kind == 'AREA': d.size = size
    if kind == 'SUN': d.angle = math.radians(4)
    o = bpy.data.objects.new(kind, d); bpy.context.scene.collection.objects.link(o)
    o.matrix_world = B @ look_at(at, to)
    return o


def world(rgb, strength):
    w = bpy.data.worlds.new("w"); bpy.context.scene.world = w; w.use_nodes = True
    bg = w.node_tree.nodes['Background']
    bg.inputs['Color'].default_value = tuple((c / 255) ** 2.2 for c in rgb) + (1,); bg.inputs['Strength'].default_value = strength


def camera(eye, to, fov, roll=0):
    c = bpy.data.cameras.new("c"); o = bpy.data.objects.new("c", c); bpy.context.scene.collection.objects.link(o)
    o.matrix_world = B @ look_at(eye, to) @ Matrix.Rotation(math.radians(roll), 4, 'Z')
    c.sensor_fit = 'VERTICAL'; c.angle = math.radians(fov); c.clip_end = 2000
    bpy.context.scene.camera = o


def render(out, size, samples, groups=()):
    """Image complète (ciel transparent), puis un masque par groupe, pour les contours."""
    sc = bpy.context.scene; r = sc.render
    r.engine = 'CYCLES'; sc.cycles.samples = samples; sc.cycles.use_denoising = True
    try:
        pr = bpy.context.preferences.addons['cycles'].preferences; kinds = {d[0] for d in pr.get_device_types(bpy.context)}
        for kind in ('OPTIX', 'CUDA', 'HIP', 'ONEAPI'):  # NVIDIA, AMD ou Intel
            if kind not in kinds: continue
            pr.compute_device_type = kind; pr.get_devices()
            if any(d.type == kind for d in pr.devices): break
        for d in pr.devices: d.use = d.type == pr.compute_device_type
        sc.cycles.device = 'GPU'
    except Exception as e:
        print("GPU indisponible :", e)
    r.film_transparent = True; sc.view_settings.view_transform = 'Standard'
    r.resolution_x, r.resolution_y = size; r.image_settings.file_format = 'PNG'; r.image_settings.color_mode = 'RGBA'
    r.filepath = out + ".png"; bpy.ops.render.render(write_still=True)
    sc.cycles.samples = 12; sc.cycles.use_denoising = False
    for g in groups:
        floor = [o for o in sc.objects if o.get("group") == "ground"]  # découpe ce qui est sous le sol
        hidden = [o for o in sc.objects if o.type == 'MESH' and o.get("group") not in (g, "ground") and not o.hide_render]
        for o in hidden: o.hide_render = True
        for o in floor: o.is_holdout = True
        r.filepath = f"{out}_{g}.png"; bpy.ops.render.render(write_still=True)
        for o in hidden: o.hide_render = False
        for o in floor: o.is_holdout = False
