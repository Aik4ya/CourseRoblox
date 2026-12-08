# GREEDRUSH - outils voxel des zones 7 et suivantes : grille de briques et conversion en Luau (numpy seulement).
# Coordonnées en briques : x/z centrés, y depuis le sol, avant = -z. Le dernier bloc posé remplace les précédents.
import numpy as np

GLOW = 1 << 24                                                     # couleur + GLOW = bloc lumineux (Neon)


class Grid:
    def __init__(s):
        s.ops = []

    def box(s, x0, x1, y0, y1, z0, z1, c):
        assert x1 > x0 and y1 > y0 and z1 > z0 and y0 >= 0, (x0, x1, y0, y1, z0, z1)
        s.ops.append((x0, x1, y0, y1, z0, z1, c))

    def cut(s, *b):
        s.box(*b, -1)

    def blocks(s):
        """Blocs (x0, y0, z0, sx, sy, sz, couleur) : briques visibles fusionnées, briques cachées en joker."""
        cx = max(max(-o[0], o[1]) for o in s.ops)
        cz = max(max(-o[4], o[5]) for o in s.ops)
        ny = max(o[3] for o in s.ops)
        key = np.full((2 * cx, ny, 2 * cz), -1, np.int64)
        for x0, x1, y0, y1, z0, z1, c in s.ops:
            key[x0 + cx:x1 + cx, y0:y1, z0 + cz:z1 + cz] = c
        solid = key >= 0
        pad = np.pad(solid, 1)
        hidden = solid.copy()
        for ax in range(3):
            for d in (1, -1):
                hidden &= np.roll(pad, d, ax)[1:-1, 1:-1, 1:-1]
        glow = key >= GLOW
        done = hidden.copy()
        out = []

        def ok(a, b, c):
            if a[1] > key.shape[0] or b[1] > ny or c[1] > key.shape[2]:
                return False
            r = (slice(*a), slice(*b), slice(*c))
            same = (key[r] == k) & ~done[r]
            return bool(np.all(same | (hidden[r] & (glow[r] == (k >= GLOW)))))

        for y in range(ny):
            for z in range(key.shape[2]):
                for x in range(key.shape[0]):
                    if done[x, y, z] or not solid[x, y, z]:
                        continue
                    k = key[x, y, z]
                    x1, z1, y1 = x + 1, z + 1, y + 1
                    while ok((x1, x1 + 1), (y, y1), (z, z1)): x1 += 1
                    while ok((x, x1), (y, y1), (z1, z1 + 1)): z1 += 1
                    while ok((x, x1), (y1, y1 + 1), (z, z1)): y1 += 1
                    done[x:x1, y:y1, z:z1] = True
                    out.append((x - cx, y, z - cz, x1 - x, y1 - y, z1 - z, int(k)))
        return out, (2 * cx, ny, 2 * cz)


def luau(name, g):
    boxes, size = g.blocks()
    keys = sorted({b[6] for b in boxes})
    glow = [str(i + 1) for i, k in enumerate(keys) if k >= GLOW]
    rows = ['Props.%s = {' % name, '\tName = "%s",' % name, '\tSize = Vector3.new(%d, %d, %d),' % size, '\tPalette = {']
    rows += ['\t\tColor3.fromRGB(%d, %d, %d),' % (k >> 16 & 255, k >> 8 & 255, k & 255) for k in keys]
    rows += ['\t},', ('\tGlow = { %s },' % ', '.join(glow) if glow else '\tGlow = {} :: { number },') + ' -- indices de palette en Neon', '\tBoxes = {']
    rows += ['\t\t' + ', '.join(str(int(n)) for n in b[:6]) + ', %d,' % (keys.index(b[6]) + 1) for b in boxes]
    return rows + ['\t},', '}'], len(boxes)


def lanes(span):
    w = span * 10 - 1                   # demi-largeur en briques : largeur span × 10 - 1 studs
    step = 2 * w // span
    return w, [-w + i * step + step // 2 for i in range(span)]
