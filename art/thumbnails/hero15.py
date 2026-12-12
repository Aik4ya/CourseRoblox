# L'explorateur des miniatures, version « miniature.png » : corps R15 sculpté, mèches rondes, pantalon en tissu, baskets blanches.
# Tout est modelé ici par script : aucun fichier de Roblox n'est lu ni copié.
from thumbkit import *
from thumbkit import _mesh, _textured

SKIN15, JACKET15, SHOE15 = (238, 230, 232), (40, 38, 42), (232, 226, 226)


def loft(rings, n=64):
    """Volume fermé : `rings` = (y, demi-largeur x, demi-profondeur z, exposant [, décalage z]). Exposant 2 = ellipse, 8 = boîte arrondie."""
    verts, faces = [], []
    for y, hx, hz, e, *dz in rings:
        for i in range(n):
            a = 2 * math.pi * i / n; c, s = math.cos(a), math.sin(a)
            verts.append([math.copysign(abs(c) ** (2 / e), c) * hx, y, math.copysign(abs(s) ** (2 / e), s) * hz + (dz[0] if dz else 0)])
    for j in range(len(rings) - 1):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n; faces.append((a, a + n, b + n, b))
    faces.append(tuple(range(n))); faces.append(tuple(reversed(range((len(rings) - 1) * n, len(rings) * n))))
    return verts, faces


def rounded(y0, y1, hx, hz, e, r, k=6):
    """Anneaux d'une boîte aux arêtes hautes et basses arrondies de r."""
    q = [(r * (1 - math.sin(math.pi / 2 * i / k)), r * (1 - math.cos(math.pi / 2 * i / k))) for i in range(k + 1)]
    low = [(y0 + a, hx - b, hz - b, e) for b, a in [(q[k - i][1], q[k - i][0]) for i in range(k + 1)]]
    return low + [(y1 - (y - y0), x, z, n) for y, x, z, n in reversed(low)]


def _smooth(a, b, v):
    t = min(1, max(0, (v - a) / (b - a))); return t * t * (3 - 2 * t)


def fabric(k=1):
    """Pantalon : tissu vert sombre marbré, avec relief. `k` : clarté (le bas est plus sombre)."""
    m = bpy.data.materials.new("fabric"); m.use_nodes = True; nt = m.node_tree; p = nt.nodes['Principled BSDF']; p.inputs['Roughness'].default_value = .6
    co = nt.nodes.new('ShaderNodeTexCoord'); big = nt.nodes.new('ShaderNodeTexNoise'); fine = nt.nodes.new('ShaderNodeTexNoise')
    big.inputs['Scale'].default_value = 2.6; big.inputs['Detail'].default_value = 5
    fine.inputs['Scale'].default_value = 13; fine.inputs['Detail'].default_value = 4; fine.inputs['Distortion'].default_value = .7
    add = nt.nodes.new('ShaderNodeMath'); add.operation = 'MULTIPLY_ADD'; add.inputs[1].default_value = .55
    ramp = nt.nodes.new('ShaderNodeValToRGB'); e = ramp.color_ramp.elements
    e[0].position, e[1].position = .62, .95; e[0].color, e[1].color = (.012, .017, .015, 1), (.085 * k, .115 * k, .085 * k, 1)
    bump = nt.nodes.new('ShaderNodeBump'); bump.inputs['Strength'].default_value = .35; bump.inputs['Distance'].default_value = .05
    L = nt.links.new
    for t in (big, fine): L(co.outputs['Object'], t.inputs['Vector'])
    L(big.outputs[0], add.inputs[0]); L(fine.outputs[0], add.inputs[2]); L(add.outputs[0], ramp.inputs[0]); L(ramp.outputs[0], p.inputs['Base Color'])
    L(fine.outputs[0], bump.inputs['Height']); L(bump.outputs[0], p.inputs['Normal'])
    return m


def _torso(up, group):
    """Veste ouverte : pectoraux, taille et bourrelet du bas. La peinture (visage avant) vient de torso.png."""
    rings = [(y, .96 + .09 * _smooth(.75, 1.35, y) - .05 * _smooth(1.5, 1.9, y), .5 + .05 * _smooth(.5, 1.5, y), 8) for y in [.3 + 1.56 * i / 60 for i in range(61)]]
    rings += [(1.86 + .14 * math.sin(t), 1 - .2 * (1 - math.cos(t)), .55 - .16 * (1 - math.cos(t)), 8) for t in [math.pi / 2 * i / 8 for i in range(1, 9)]]
    v, f = loft(rings, 160)
    for p in v:
        x, y, z = p
        if z < -.2:
            side = abs(x)
            pec = _smooth(.92, 1.12, y) * (1 - _smooth(1.45, 1.95, y)) * _smooth(.02, .3, side) * (1 - _smooth(.82, 1.04, side))
            p[2] -= .19 * pec
    m, plain = _textured("torso", "torso.png", .42), mat(JACKET15, 0, .42)
    for name, (v, f) in (("torso", (v, f)), ("belt", loft(rounded(0, .34, 1.03, .57, 9, .05), 160))):
        o = _mesh(name, v, f, [(.5 - x / 2.1, y / 2.02) for x, y, z in v], m, up, group, True)
        o.data.materials.append(plain)  # côtés et dos : veste unie
        for p in o.data.polygons: p.material_index = int(p.center.y > -1 and p.center.z > -.3)


def _lock(pts, w, hm, m, group, thick=.17):
    """Mèche ronde au bout franc. `pts` : (angle °, rayon, hauteur) ; angle 0 = devant, positif = gauche de l'écran."""
    P = [V((math.sin(math.radians(a)) * r, y, -math.cos(math.radians(a)) * r)) for a, r, y in pts]
    P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; path = []
    for i in range(1, len(P) - 2):
        for k in range(8):
            t = k / 8; a, b, c, d = P[i - 1:i + 3]
            path.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    path.append(P[-2]); N = len(path) - 1; n = 20; verts, faces, uvs = [], [], []
    tip = [(0, 1), (.03, .96), (.05, .86), (.05, .01)]  # arrondi serré du bout
    rows = [(path[i], (path[min(i + 1, N)] - path[max(i - 1, 0)]).normalized(), .55 + .45 * _smooth(0, .4, i / N), i / N) for i in range(N + 1)]
    end, d = rows[-1][0], rows[-1][1]; rows = rows[:-1] + [(end + d * a, d, b, 1) for a, b in tip]
    for p, d, k, t in rows:
        o = V((p.x, .35 * max(0, p.y - .3), p.z)).normalized(); s = d.cross(o).normalized(); o = s.cross(d).normalized()
        for i in range(n):
            a = 2 * math.pi * i / n; c, q = math.cos(a), math.sin(a)
            verts.append(p + s * math.copysign(abs(c) ** .7, c) * w / 2 * k + o * math.copysign(abs(q) ** .8, q) * thick * k); uvs.append(((c + 1) / 2, t))
    for j in range(len(rows) - 1):
        for i in range(n): a, b = j * n + i, j * n + (i + 1) % n; faces.append((a, b, b + n, a + n))
    faces.append(tuple(range((len(rows) - 1) * n, len(rows) * n)))
    _mesh("lock", verts, faces, uvs, m, hm, group, True)


def _hair(hm, group):
    m = _textured("hair15", "hair15.png", .27)
    L = lambda w, *p, **k: _lock(p, w, hm, m, group, **k)
    # devant, à gauche de la raie (bouts relevés sur la référence)
    L(.38, (22, .42, 1.0), (40, .8, .95), (51, .98, .6), (46, 1.0, .14))
    L(.39, (40, .3, 1.04), (66, .85, .88), (71, 1.02, .42), (67, 1.02, 0))
    L(.39, (66, .25, 1.0), (84, .82, .8), (90, .97, .3), (84, .95, -.24))
    # devant, à droite : deux grandes mèches balayées, et le creux de la frange dessous
    L(.8, (14, .3, .98), (4, .58, .88), (0, .68, .7), (0, .7, .58))
    L(.4, (16, .45, 1.02), (-2, .82, .98), (-20, 1.0, .68), (-26, 1.03, .25))
    L(.39, (6, .28, 1.07), (-34, .8, 1.02), (-51, 1.02, .64), (-54, 1.05, -.03))
    L(.39, (-30, .2, 1.04), (-74, .82, .88), (-82, .97, .4), (-76, .95, -.28))
    for k, a in enumerate(range(100, 262, 23)):  # côtés et arrière
        L(.5, (a, .15, 1.04), (a, .76, .84), (a + 4, .93, .3), (a + 2, .88, -.42 + .12 * (k % 2)))
        L(.5, (a + 11, .15, .98), (a + 11, .7, .78), (a + 11, .84, .2), (a + 11, .8, -.5 + .1 * (k % 2)))
    v, f = loft([(.32 + .62 * math.sin(t), .74 * max(.02, math.cos(t)), .74 * max(.02, math.cos(t)), 3) for t in [math.pi / 2 * i / 10 for i in range(11)]])
    _mesh("cap", [(x, y, z + .06) for x, y, z in v], f, None, mat((92, 34, 10), 0, .5), hm, group, True)


# Proportions (studs) : largeurs et longueurs des segments, place des épaules, taille et hauteur de la tête ; ru, ra, rl : roulis
# du haut des bras, des avant-bras et des jambes (degrés), pour les côtés -1 et 1.
RIG = dict(sx=1.34, sy=1.5, uw=.92, ul=.78, fw=.86, fl=.68, hw=.88, hl=.56, tw=.98, tl=.92, lw=.9, ll=.6, head=1.08, hy=2.71, shoe=1, ru=(0, 0), ra=(0, 0), rl=(0, 0))


def skeleton(place, arms, legs, lean=0, head=(0, 0, 0), feet=None, rig=RIG):
    """Repères de toutes les pièces : {nom: (matrice, taille)} ; la longueur d'un segment est son axe Y, début en +Y."""
    g = {**RIG, **rig}; up = place @ cf(0, 2, 0, -lean); hips = place @ cf(0, 2, 0); feet = feet or {-1: (0, 0, 0), 1: (0, 0, 0)}
    out = {"up": (up, None), "head": (up @ cf(0, g["hy"], 0, *head, g["head"]), None)}

    def seg(name, base, a, b, w, roll):
        d = b - a; pole = (0, 0, 1) if abs(d.normalized().y) > .4 else (0, 1, 0)
        out[name] = (base @ look_at((a + b) / 2, b, pole) @ cf(0, 0, 0, 90) @ cf(0, 0, 0, 0, roll), (w, d.length, w))
    for s in (-1, 1):
        ra, rl = g["ra"][s > 0], g["rl"][s > 0]
        d1, d2 = (V(d).normalized() for d in arms[s]); p = V((s * g["sx"], g["sy"], 0)); q = p + d1 * g["ul"]; r = q + d2 * (g["fl"] + .1)
        seg(f"upper{s}", up, p - d1 * .3, q + d1 * .24, g["uw"], g["ru"][s > 0]); seg(f"fore{s}", up, q + d2 * .05, r, g["fw"], ra); seg(f"hand{s}", up, r + d2 * .02, r + d2 * (.02 + g["hl"]), g["hw"], ra)
        d1, d2 = (V(d).normalized() for d in legs[s]); p = V((s * .5, -.02, 0)); q = p + d1 * g["tl"]; r = q + d2 * g["ll"]
        seg(f"thigh{s}", hips, p - d1 * .18, q + d1 * .3, g["tw"], rl); seg(f"shin{s}", hips, q + d2 * .08, r, g["lw"], rl); seg(f"hem{s}", hips, r - d2 * .3, r + d2 * .01, g["lw"] * 1.02, rl)
        out[f"shoe{s}"] = (hips @ cf(*(r + d2 * .24), *feet[s], g["shoe"]) @ cf(0, -.02, -.14), None)
    return out


def hero15(place, arms, legs, lean=0, head=(0, 0, 0), feet=None, face="smile", group="hero", rig=RIG):
    """Même usage que `hero`. `feet` : {-1: rotations (x, y, z), 1: ...} des chaussures, en degrés dans le repère des hanches.
    Renvoie le repère du buste, pour poser ce qui est porté."""
    parts = skeleton(place, arms, legs, lean, head, feet, rig); up = parts["up"][0]
    hem = fabric(.15); skin, jacket, cloth, white = mat(SKIN15, 0, .32), mat(JACKET15, 0, .42), fabric(), mat(SHOE15, 0, .3)

    def box(m, size, material, r=.09, e=12):
        v, f = loft(rounded(-size[1] / 2, size[1] / 2, size[0] / 2, size[2] / 2, e, r), 96); _mesh("part", v, f, None, material, m, group, True)
    for s in (-1, 1):
        for name, material, r in (("upper", jacket, .09), ("fore", skin, .1), ("hand", skin, .13), ("thigh", cloth, .12), ("shin", cloth, .08), ("hem", hem, .06)): box(*parts[f"{name}{s}"], material, r)
        shoe = [(-.2, .56, .6, 3), (-.17, .59, .64, 3), (-.02, .59, .64, 3)] + [(-.02 + .34 * math.sin(t), .59 * (.35 + .65 * math.cos(t)), .64 * (.35 + .65 * math.cos(t)), 3 - .6 * t / 1.57, .1 * math.sin(t)) for t in [math.pi / 2 * i / 12 for i in range(1, 13)]]
        v, f = loft(shoe, 72); _mesh("shoe", v, f, None, white, parts[f"shoe{s}"][0], group, True)
    _torso(up, group)
    box(up @ cf(0, 2.06, 0), (.8, .32, .7), skin, .04, 3)
    hm = parts["head"][0]
    v, f = loft(rounded(-.66, .66, .72, .68, 4, .24, 10), 128)
    _mesh("head", v, f, None, skin, hm, group, True)
    n, h = 40, .5; v, uv, f = [], [], []  # visage plaqué sur la tête
    for i in range(n + 1):
        x = -.5 + i / n; z = -.68 * (1 - (abs(x) / .72) ** 4) ** .25 - .006
        for y in (-h, h): v.append((x, y - .04, z)); uv.append((.5 - x, .5 + y))
    for i in range(n): f.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
    _mesh("face", v, f, uv, _textured("face_" + face, face + ".png", .8, True), hm, group, True)
    _hair(hm, group)
    return up
