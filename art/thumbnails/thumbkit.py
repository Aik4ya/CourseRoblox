# Boîte à outils des miniatures (IMP-231) : lit les vraies créatures, blocs et gardiens du jeu (fichiers Luau) et les pose
# dans Blender, avec un explorateur articulé. Repère de tout le module : celui de Roblox (Y en haut, avant = -Z).
import math, os, random, re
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
        if rgb[0] > 240 and rgb[1] < 20 and rgb[2] > 240: rgb = (255, 110, 160)  # couleur provisoire des données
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


# ------------------------------------------------------------------ personnage : le Roblox de base (corps « Homme », cheveux « bacon »)
# Corps : vraies pièces, écrites par body_export.luau dans roblox/body.txt. Cheveux : sculptés ici d'après des captures de Studio.
SKIN, JACKET = (243, 243, 247), (11, 11, 14)
_body = {}


def _textured(name, path, rough=.45, alpha=False):
    key = ("tex", path, rough, alpha)
    if key in _mats: return _mats[key]
    img = bpy.data.images.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), "faces", path), check_existing=True)
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; p = nt.nodes['Principled BSDF']; t = nt.nodes.new('ShaderNodeTexImage'); t.image = img
    nt.links.new(t.outputs['Color'], p.inputs['Base Color'])
    if alpha: nt.links.new(t.outputs['Alpha'], p.inputs['Alpha'])
    p.inputs['Roughness'].default_value = rough
    _mats[key] = m; return m


def _mesh(name, verts, faces, uvs, mats, place, group, smooth=False, slots=None, loops=False, sharp=False):
    """`uvs` : une coordonnée par sommet, ou par coin de face si `loops`."""
    mesh = bpy.data.meshes.new(name); mesh.from_pydata(verts, [], faces)
    if uvs:
        uv = mesh.uv_layers.new()
        for loop in mesh.loops: uv.data[loop.index].uv = uvs[loop.index if loops else loop.vertex_index]
    for m in (mats if isinstance(mats, list) else [mats]): mesh.materials.append(m)
    if slots: mesh.polygons.foreach_set("material_index", slots)
    mesh.polygons.foreach_set("use_smooth", [smooth] * len(mesh.polygons))
    o = bpy.data.objects.new(name, mesh); bpy.context.scene.collection.objects.link(o); o.matrix_world = B @ place; o["group"] = group
    if sharp:  # arêtes vives au-delà de 35°
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
        bpy.ops.object.shade_auto_smooth(angle=math.radians(35))
    return o


def _head_mesh():
    """Tête classique, lue dans l'installation de Roblox (format .mesh 2.00)."""
    import glob, struct
    path = sorted(glob.glob(os.path.expandvars(r"%LOCALAPPDATA%\Roblox\Versions\*\content\avatar\heads\head.mesh")))[-1]
    d = open(path, "rb").read(); k = d.index(b"\n") + 1
    hs, vs, fs, nv, nf = struct.unpack_from("<HBBII", d, k); k += hs
    verts = [struct.unpack_from("<3f", d, k + i * vs) for i in range(nv)]
    return verts, [struct.unpack_from("<3I", d, k + nv * vs + i * fs) for i in range(nf)]


def _parts():
    """{pièce : (position, {articulation : position}, sommets, faces)}, dans le repère du personnage (bassin à y = -1)."""
    if not _body:
        path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "roblox", "body.txt")
        for l in open(path, encoding="utf-8"):
            w = l.split()
            if l.startswith("PART"): cur = _body[w[1]] = [V(map(float, w[2:5])), {}, None, None]
            elif l.startswith("AT"): cur[1][w[1].replace("RigAttachment", "")] = cur[0] + V(map(float, w[2:5]))
            elif l.startswith("V "): cur[2] = [cur[0] + V(map(float, p.split())) for p in l[2:].split(",")]
            elif l.startswith("F "): cur[3] = [tuple(map(int, f.split())) for f in l[2:].split(",")]
    return _body


def _piece(name, place, group, side=1):
    """Pièce du corps, habillée. `side` = -1 : copie en miroir."""
    _, _, vs, fs = _parts()[name]
    vs = [V((v.x * side, v.y, v.z)) for v in vs]
    if side < 0: fs = [f[::-1] for f in fs]
    leg = "Leg" in name or "Foot" in name
    if "Torso" in name: mats = [mat(JACKET, 0, .5), _textured("torse", "front.png", .55)]
    elif name == "RightUpperArm": mats = [mat(JACKET, 0, .5)]
    elif leg: mats = [mat(SKIN, 0, .4), _textured("jambe", "leg.png", .8), _textured("pied", "shoe.png", .5)]
    else: mats = [mat(SKIN, 0, .4)]
    slots, uvs = [], []
    for f in fs:
        a, b, c = (vs[i] for i in f); n = (b - a).cross(c - a); n = n.normalized() if n.length > 1e-9 else V((0, 1, 0)); z = (a.z + b.z + c.z) / 3
        s = 0
        if "Torso" in name: s = 1 if n.z < -.35 else 0; uv = lambda p: ((1 - p.x) / 2, (p.y + 1) / 2)
        elif leg:
            flat = abs(n.x) > abs(n.z); uv = lambda p, flat=flat: ((p.z if flat else p.x * side) * .5 + .5, (p.y + 3) / 2)
            s = 1
            if name == "RightFoot":
                s = 2; uv = lambda p, flat=flat: ((p.z + .85) / 1.5 if flat else .97 - .05 * (p.x * side - .4), (p.y + 3) / .9)
                if n.y < -.6 or (z < -.42 and n.y > .2): s = 0  # semelle, bout blanc
                elif z < -.39: uv = lambda p: ((p.x * side) * .8, (p.y + 3) / .9)
        else: uv = lambda p: (0, 0)
        slots.append(s); uvs += [uv(vs[i]) for i in f]
    return _mesh(name, vs, fs, uvs, mats, place, group, True, slots, True, sharp=True)


def _hair(hm, group):
    """Mèches plates qui partent de la raie centrale et retombent. Repère de la tête : centre en 0, avant = -Z, studs."""
    m = _textured("cheveux", "hair.png", .85)
    verts, faces, uvs = [], [], []; rng = random.Random(11)

    def lock(pts, w0, w1=None, thick=.055, across=(0, 0, 1)):
        """Ruban épais le long de `pts` (courbe lissée), large de w0 au départ et w1 au bout."""
        w1 = w1 or w0; P = [V(p) for p in pts]; P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]; path = []
        for i in range(1, len(P) - 2):
            for k in range(3):
                t = k / 3; a, b, c, d = P[i - 1:i + 3]
                path.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
        skew = rng.uniform(.05, .1) * rng.choice((-1, 1)); off = rng.choice((0, .17, .33, .5))
        path.append(P[-2]); n0, N = len(verts), len(path) - 1; ax = V(across)
        for i, p in enumerate(path):
            t = (path[min(i + 1, N)] - path[max(i - 1, 0)]).normalized(); side = (ax - t * ax.dot(t)).normalized(); o = t.cross(side)
            if o.dot(p + V((0, .25, 0))) < 0: o = -o
            w = (w0 + (w1 - w0) * i / N) * .58; cut = skew * max(0, i / N - .55) / .45  # pointe coupée en biais
            for x, z, u in ((-1, -1, 0), (-1, .45, .05), (-.6, 1, .24), (.6, 1, .76), (1, .45, .95), (1, -1, 1)): verts.append(p + side * w * x + o * thick * z + t * cut * x); uvs.append((off + u * .5, i / N))
        for i in range(N):
            for j in range(6):
                a, b = n0 + i * 6 + j, n0 + i * 6 + (j + 1) % 6; faces.append((a, b, b + 6, a + 6))
        faces.append(tuple(n0 + j for j in range(5, -1, -1))); faces.append(tuple(n0 + N * 6 + j for j in range(6)))

    def drape(s, z0, z1, end, w, out=.78, top=.72, w1=None):
        lock([(s * .02, top - .05, z0), (s * .3, top, z0 * .9 + z1 * .1), (s * .62, top - .2, (z0 + z1) / 2), (s * out, top - .5, z1), (s * (out + .02), end, z1 + .02 * s)], w, w1 or w * 1.05)
    # côté droit du personnage (à gauche de l'écran vu de face) : larges mèches inégales
    drape(1, -.34, -.45, .14, .22, .74, .74); drape(1, -.12, -.24, -.02, .3, .8, .78, .34); drape(1, .12, .1, -.08, .42, .82, .78, .38); drape(1, .36, .42, .0, .3, .76, .7)
    drape(1, -.08, -.14, -.23, .26, .66, .64); drape(1, .3, .5, -.23, .24, .62, .6)
    # côté gauche
    drape(-1, -.16, -.2, -.14, .34, .78, .74, .3); drape(-1, .12, .2, -.24, .44, .82, .76, .4); drape(-1, .38, .46, -.14, .28, .74, .7); drape(-1, -.02, -.04, -.25, .34, .66, .62); drape(-1, .4, .5, -.22, .24, .6, .6)
    # devant : boucle dressée à gauche de l'écran, grosse mèche sur l'œil, grande mèche qui balaie la tempe
    lock([(.06, .56, -.36), (.2, .74, -.6), (.42, .72, -.8), (.58, .5, -.84), (.56, .16, -.8)], .26, .24, .07, across=(.62, 0, .78))
    lock([(.06, .6, -.3), (-.04, .84, -.56), (-.14, .76, -.84), (-.23, .48, -.94), (-.25, .16, -.88)], .33, .3, .07, across=(1, 0, -.2))
    lock([(-.06, .62, -.3), (-.26, .82, -.54), (-.5, .62, -.74), (-.66, .24, -.74), (-.64, -.08, -.62)], .4, .36, .07, across=(.6, 0, -.8))
    lock([(.04, .56, -.24), (.36, .62, -.44), (.62, .4, -.54), (.7, .1, -.5)], .28, .24, across=(.4, 0, .9))
    lock([(-.02, .6, -.2), (-.4, .64, -.36), (-.7, .36, -.42), (-.74, -.04, -.36)], .3, .28, across=(.3, 0, -.95))
    # arrière : deux rangées
    for x0, x1, e, w in ((.02, .04, -.02, .42), (.2, .42, .06, .34), (-.2, -.38, .0, .36), (-.4, -.66, .03, .3), (.4, .66, -.04, .28)):
        lock([(x0 * .3, .64, .14), (x0, .7, .42), (x1 * .95, .46, .74 - abs(x1) * .34), (x1 * 1.05, .2, .84 - abs(x1) * .42), (x1 * 1.1, e, .84 - abs(x1) * .44)], w, w * .98, .06, across=(1, 0, 0 if abs(x1) < .2 else -.8 * x1))
    for x, e, w in ((-.44, -.2, .34), (-.1, -.3, .4), (.2, -.17, .32), (.46, -.24, .3)):
        lock([(x * .6, .5, .5), (x, .24, .68 - abs(x) * .3), (x * 1.05, e, .64 - abs(x) * .34)], w, w * .95, across=(1, 0, -.8 * x))
    # épis du sommet
    lock([(-.06, .66, .1), (.1, .9, .1), (.34, .92, .16)], .24, .22); lock([(.05, .68, -.08), (-.14, .88, -.1), (-.36, .8, -.08)], .22, .2); lock([(-.04, .64, .34), (.2, .84, .4), (.42, .78, .48)], .2, .18)
    _mesh("cheveux", verts, faces, uvs, m, hm, group)
    cap, cf_, N, M = [], [], 24, 7  # fond sombre sous les mèches
    for j in range(M + 1):
        e = math.pi / 2 * j / M
        for i in range(N):
            a = 2 * math.pi * i / N; front = math.cos(a) > .55
            cap.append((math.sin(a) * .64 * math.cos(e), (.4 if front else .0) + (.26 if front else .66) * math.sin(e), -math.cos(a) * .64 * math.cos(e)))
    for j in range(M):
        for i in range(N): cf_.append((j * N + i, j * N + (i + 1) % N, (j + 1) * N + (i + 1) % N, (j + 1) * N + i))
    _mesh("fond", cap, cf_, None, mat((70, 28, 8), 0, .6), hm, group)


def hero(place, arms, legs, face="grin", lean=0, head=(0, 0, 0), group="hero", size=1.3):
    """`arms`, `legs` : {-1: (direction haut, direction bas), 1: ...}, vecteurs dans le repère du buste / des hanches."""
    P = _parts(); place = place @ Matrix.Scale(size, 4); up = place @ cf(0, 2, 0, -lean)
    body = Matrix.Translation((0, 1, 0))  # bassin du corps en 0
    for n in ("UpperTorso", "LowerTorso"): _piece(n, up @ body, group)
    J = {k: v for p in P.values() for k, v in p[1].items()}

    def limb(base, side, dirs, names, a, b, c):
        """Chaque pièce tourne d'un bloc autour de son articulation, comme dans Roblox."""
        mir = lambda v: V((v.x * side, v.y, v.z)); a, b, c = mir(J[a]), mir(J[b]), mir(J[c])
        q1 = (b - a).rotation_difference(V(dirs[0])); q2 = (c - b).rotation_difference(V(dirs[1]))
        m1 = base @ body @ Matrix.Translation(a) @ q1.to_matrix().to_4x4() @ Matrix.Translation(-a)
        m2 = base @ body @ Matrix.Translation(a + q1 @ (b - a)) @ q2.to_matrix().to_4x4() @ Matrix.Translation(-b)
        for n, m in zip(names, (m1, m2, m2)): _piece(n, m, group, side)
    for s in (-1, 1):
        limb(up, s, arms[s], ("RightUpperArm", "RightLowerArm", "RightHand"), "RightShoulder", "RightElbow", "RightWrist")
        limb(place @ cf(0, 2, 0), s, legs[s], ("RightUpperLeg", "RightLowerLeg", "RightFoot"), "RightHip", "RightKnee", "RightAnkle")
    hm = up @ cf(0, 2.0, 0, *head) @ cf(0, .586, 0)
    v, f = _head_mesh(); _mesh("head", v, f, None, mat(SKIN, 0, .4), hm, group, True, sharp=True)
    _face(hm, face, group); _hair(hm, group)
    return None, up @ Matrix.Scale(1 / size, 4) @ Matrix.Translation((0, 3.7 * (size - 1.16), 0))  # un bloc porté se pose à 4,2


def _face(hm, kind, group):
    """Visage posé sur l'avant arrondi de la tête."""
    verts, faces, uvs = [], [], []; N = 24; span = math.radians(112)
    for i in range(N + 1):
        a = -span / 2 + span * i / N
        for y in (-.5, .5): verts.append((math.sin(a) * .612, y, -math.cos(a) * .612)); uvs.append((1 - i / N, y + .5))
    for i in range(N): faces.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
    _mesh("face", verts, faces, uvs, _textured("face_" + kind, kind + ".png", .5, True), hm, group)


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
