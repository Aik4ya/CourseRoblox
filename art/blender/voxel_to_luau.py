# Convertit les props voxel de spawn_props.py en données Luau (blocs Roblox), sans passer par un import de mesh.
#   py art/blender/voxel_to_luau.py            -> src/server/Map/VoxelProps/<Prop>.luau (spawn_props, plot_props, avenue_props, shop_props, nature_props, biome_props, sky_props) ; forest_props, desert_props, volcano_props, ash_props, highlands_props, mountain_forest_props, snow_mountains_props -> src/shared/Run/Biomes/ForestProps.luau, DesertProps.luau, VolcanoProps.luau, AshProps.luau, HighlandsProps.luau, MountainForestProps.luau, SnowMountainsProps.luau (un module chacun)
#   py art/blender/voxel_to_luau.py snow_mountains_props   -> seulement les modules nommés
# Même grille que le rendu Blender (bld.Grid, R=3). Les briques visibles de même couleur sont fusionnées en
# grands blocs ; les briques cachées (6 voisins pleins) servent de joker pour agrandir les blocs et ne sont
# jamais générées seules. Un auto-contrôle vérifie que le résultat reproduit exactement la surface visible.
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import spawn_props, plot_props, avenue_props, shop_props, nature_props, biome_props, sky_props, forest_props, desert_props, volcano_props, ash_props, highlands_props, mountain_forest_props, snow_mountains_props, ice_kingdom_props, thawed_ruins_props, ancient_jungle_props
from bld import Grid, _c

OUT = os.path.join(HERE, '..', '..', 'src', 'server', 'Map', 'VoxelProps')


def voxels(fn, size, glow):
    """kind (0 vide, 1 plein, >=2 lueur) et couleurs RGB 0-255, comme Grid.export sans l'éclairage pré-calculé."""
    g = Grid(*size, R=3)
    fn(g)
    R = g.R
    kind = g.kind.repeat(R, 0).repeat(R, 1).repeat(R, 2)
    col = g.col.repeat(R, 0).repeat(R, 1).repeat(R, 2)
    N = kind.shape
    fx, fy, fz = np.meshgrid(np.arange(N[0]), np.arange(N[1]), np.arange(N[2]), indexing='ij')
    cxs, czs = N[0] // 2, N[2] // 2
    for op, s, c, k in g.fine:
        if op == 'cut': kind[s] = 0
        elif op == 'box': kind[s] = k; col[s] = c
        else:
            m = s(fx - cxs + .5, fy + .5, fz - czs + .5)
            kind[m] = k
            col[m] = c(fx[m] - cxs + .5, fy[m] + .5, fz[m] - czs + .5) if callable(c) else _c(c)
    for k, c in (glow or {}).items():
        col[kind == k] = c
    rgb = np.round(np.clip(col, 0, 1) * 255).astype(int)
    return kind, rgb


def mesh(kind, rgb):
    solid = kind > 0
    pad = np.pad(solid, 1)
    hidden = solid.copy()
    for ax in range(3):
        for d in (1, -1):
            hidden &= np.roll(pad, d, ax)[1:-1, 1:-1, 1:-1]
    visible = solid & ~hidden
    key = np.where(solid, (kind.astype(np.int64) << 24) | (rgb[..., 0] << 16) | (rgb[..., 1] << 8) | rgb[..., 2], -1)
    done = np.zeros(solid.shape, bool)
    nx, ny, nz = solid.shape

    def ok(x0, x1, y0, y1, z0, z1, k):
        # bloc acceptable : chaque brique est cachée (joker) ou visible, de la même clé et pas encore couverte.
        # Le joker reste dans sa famille (lueur / pierre) : le cristal tourne en jeu, il ne doit rien emporter du socle.
        if x1 > nx or y1 > ny or z1 > nz: return False
        sub_h = hidden[x0:x1, y0:y1, z0:z1] & ((kind[x0:x1, y0:y1, z0:z1] >= 2) == ((k >> 24) >= 2))
        sub_v = visible[x0:x1, y0:y1, z0:z1]
        return bool(np.all(sub_h | (sub_v & (key[x0:x1, y0:y1, z0:z1] == k) & ~done[x0:x1, y0:y1, z0:z1])))

    boxes = []
    for y in range(ny):
        for z in range(nz):
            for x in range(nx):
                if not visible[x, y, z] or done[x, y, z]: continue
                k = key[x, y, z]
                x1 = x + 1
                while ok(x1, x1 + 1, y, y + 1, z, z + 1, k): x1 += 1
                z1 = z + 1
                while ok(x, x1, y, y + 1, z1, z1 + 1, k): z1 += 1
                y1 = y + 1
                while ok(x, x1, y1, y1 + 1, z, z1, k): y1 += 1
                done[x:x1, y:y1, z:z1] |= visible[x:x1, y:y1, z:z1]
                boxes.append((x, y, z, x1 - x, y1 - y, z1 - z, int(k)))
    return boxes, visible, key


def check(boxes, visible, key, solid):
    """auto-contrôle : surface visible reproduite à l'identique, aucun bloc dans le vide."""
    cover = np.full(visible.shape, -1, np.int64)
    for (x, y, z, sx, sy, sz, k) in boxes:
        s = (slice(x, x + sx), slice(y, y + sy), slice(z, z + sz))
        assert solid[s].all(), 'bloc dans le vide'
        vis = visible[s]
        assert (key[s][vis] == k).all(), 'couleur visible écrasée'
        assert (cover[s][vis] == -1).all(), 'brique visible couverte deux fois'
        cover[s][vis] = k
    assert (cover[visible] == key[visible]).all(), 'brique visible manquante'


def to_luau(name, boxes, shape, source):
    keys = sorted({b[6] for b in boxes})
    idx = {k: i + 1 for i, k in enumerate(keys)}
    nx, ny, nz = shape
    lines = ['--!strict',
             '-- GÉNÉRÉ par art/blender/voxel_to_luau.py depuis art/blender/%s.py : ne pas modifier à la main.' % source,
             '-- Unité : la brique. x et z centrés sur le modèle, y depuis le sol. Avant du modèle = -Z.',
             '-- Boxes : 7 nombres par bloc (x0, y0, z0, sx, sy, sz, indice de palette).',
             'return {',
             '\tName = "%s",' % name,
             '\tSize = Vector3.new(%d, %d, %d),' % (nx, ny, nz),
             '\tPalette = {']
    for k in keys:
        lines.append('\t\tColor3.fromRGB(%d, %d, %d),' % ((k >> 16) & 255, (k >> 8) & 255, k & 255))
    lines.append('\t},')
    glow = [str(idx[k]) for k in keys if (k >> 24) >= 2]
    # liste vide annotée : sinon le typage strict déduit {} au lieu de { number }
    lines.append(('\tGlow = { %s },' % ', '.join(glow) if glow else '\tGlow = {} :: { number },') + ' -- indices de palette en Neon')
    lines.append('\tBoxes = {')
    cx, cz = nx // 2, nz // 2
    for (x, y, z, sx, sy, sz, k) in boxes:
        lines.append('\t\t%d, %d, %d, %d, %d, %d, %d,' % (x - cx, y, z - cz, sx, sy, sz, idx[k]))
    lines += ['\t},', '}', '']
    return '\n'.join(lines)


def write_bundle(path, parts, source):
    """Un module qui renvoie { [nom] = données } : le corps de chaque prop (to_luau) devient une entrée."""
    lines = ['--!strict',
             '-- GÉNÉRÉ par art/blender/voxel_to_luau.py depuis art/blender/%s.py : ne pas modifier à la main.' % source,
             '-- Un prop voxel par entrée (même format que les VoxelProps du hub) : x et z centrés, y depuis le sol, avant = -Z.',
             'local Props = {}']
    for name, text in parts:
        body = text[text.index('return {') + len('return '):].rstrip()
        lines.append('Props.%s = %s' % (name, body))
    lines += ['return Props', '']
    with open(path, 'w', encoding='utf8', newline='\n') as f:
        f.write('\n'.join(lines))


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    modules = (spawn_props, plot_props, avenue_props, shop_props, nature_props, biome_props, sky_props, forest_props, desert_props, volcano_props, ash_props, highlands_props, mountain_forest_props, snow_mountains_props, ice_kingdom_props, thawed_ruins_props, ancient_jungle_props)
    for module in [m for m in modules if len(sys.argv) < 2 or m.__name__ in sys.argv[1:]]:
        # BUNDLE : tous les props du module dans un seul fichier (props de la course, construits par le client).
        out, bundle, parts = getattr(module, 'OUT', OUT), getattr(module, 'BUNDLE', None), []
        for name, (fn, size, glow) in module.PROPS.items():
            kind, rgb = voxels(fn, size, glow)
            boxes, visible, key = mesh(kind, rgb)
            check(boxes, visible, key, kind > 0)
            if hasattr(module, 'selfcheck'):
                module.selfcheck(name, kind > 0)
            text = to_luau(name, boxes, kind.shape, module.__name__)
            if bundle:
                parts.append((name, text))
            else:
                with open(os.path.join(out, name + '.luau'), 'w', encoding='utf8', newline='\n') as f:
                    f.write(text)
            print('LUAU_OK', name, 'briques', int((kind > 0).sum()), 'visibles', int(visible.sum()), 'blocs', len(boxes),
                  'glow', sum(1 for b in boxes if (b[6] >> 24) >= 2))
        if bundle:
            write_bundle(os.path.join(out, bundle + '.luau'), parts, module.__name__)
