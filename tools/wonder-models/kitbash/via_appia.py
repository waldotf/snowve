"""Via Appia kitbashed from Firaxis parts, composed in world units (mesh units * fScale).

blender -b -P via_appia.py -- render <out.png>      draft render with a vanilla wonder for scale
blender -b -P via_appia.py -- export <out_dir>      OBJ (template units) + atlas, see build step

Parts: the Oracle's round temple as a round tomb, honorary columns and the Temple of Zeus'
cypresses, a Mediterranean town house, and a painted road decal on the ground quad of the
Mausoleum of Halicarnassus (the GR2 template, fScale 0.165).
"""
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import blender_preview as bp  # noqa: E402

TOOLS = Path(__file__).resolve().parents[1]
OBJ = TOOLS / '.toolchain/obj'
KIT = TOOLS / '.toolchain/kitbash'
TEMPLATE_SCALE = 0.165

# fScale of each source in its art define (city building models assumed like wonders).
SCALE = {'oracle': 0.05, 'zeus': 0.2, 'medit_palace': 0.2, 'medit_anc_city': 0.05,
         'halicarnassus': 0.165, 'great_library': 0.05}


_ATLAS = {}


def atlas_material():
    """One BuildingShader-like material on the packed atlas (build_atlas.py)."""
    import json
    if 'mat' not in _ATLAS:
        _ATLAS['rects'] = json.loads((KIT / 'via_appia_atlas.json').read_text())
        _ATLAS['mat'] = bp.material({'name': 'atlas', 'shader': 'BuildingShader',
                                     'diffuse': str(KIT / 'via_appia_atlas.png')}, KIT)
    return _ATLAS['mat']


def load(src, objname, atlas=True):
    import json
    obj_dir = OBJ / src / src
    info = {e['obj']: e for e in json.loads((obj_dir / 'materials.json').read_text())}
    mat_info = info[objname]['materials']
    if not atlas:
        o = bp.import_obj(obj_dir / objname, [bp.material(m, bp.VANILLA / src) for m in mat_info])
    else:
        mat = atlas_material()
        o = bp.import_obj(obj_dir / objname, [mat])
        tex = mat_info[0]['diffuse'].replace('\\', '/').split('/')[-1].lower()
        u0, v0, u1, v1 = _ATLAS['rects'][tex]
        for loop_uv in o.data.uv_layers.active.data:
            u, v = loop_uv.uv
            loop_uv.uv = (u0 + u * (u1 - u0), v0 + v * (v1 - v0))
    o['source'] = src
    return o


def crop(o, keep):
    """Delete faces whose centroid (mesh units) fails keep(x, y, z)."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    drop = [f for f in bm.faces if not keep(*f.calc_center_median())]
    bmesh.ops.delete(bm, geom=drop, context='FACES')
    bm.to_mesh(o.data)
    bm.free()
    return o


def keep_islands(o, keep):
    """Keep only connected pieces whose vertex bounds (mesh units) pass keep(lo, hi)."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    seen, drop = set(), []
    for f in bm.faces:
        if f.index in seen:
            continue
        stack, group = [f], []
        while stack:
            g = stack.pop()
            if g.index in seen:
                continue
            seen.add(g.index)
            group.append(g)
            stack.extend(h for e in g.edges for h in e.link_faces if h.index not in seen)
        vs = [v.co for g in group for v in g.verts]
        lo = Vector([min(v[i] for v in vs) for i in range(3)])
        hi = Vector([max(v[i] for v in vs) for i in range(3)])
        if not keep(lo, hi):
            drop.extend(group)
    bmesh.ops.delete(bm, geom=drop, context='FACES')
    bm.to_mesh(o.data)
    bm.free()
    return o


def place(o, loc, rot=0.0, size=1.0, recentre=None):
    """Move part to world loc (world units). recentre: mesh-unit point that goes to loc."""
    s = SCALE[o['source']] * size
    c = Vector(recentre or (0, 0, 0))
    o.matrix_world = (Matrix.Translation(Vector(loc)) @ Matrix.Rotation(math.radians(rot), 4, 'Z')
                      @ Matrix.Scale(s, 4) @ Matrix.Translation(-c))
    return o


def decal(png):
    import json
    o = load('halicarnassus', '03_Ground__Ground.obj', atlas=False)
    m = o.data.materials[0]
    tex = [n for n in m.node_tree.nodes if n.type == 'TEX_IMAGE'][0]
    tex.image = bpy.data.images.load(str(png))
    m.node_tree.links.new(tex.outputs['Alpha'], m.node_tree.nodes['Principled BSDF'].inputs['Alpha'])
    m.blend_method = 'BLEND'
    place(o, (0, 0, 0.02))
    return o


def compose(hb=False):
    parts = []
    parts.append(decal(KIT / ('via_appia_ground_hb.png' if hb else 'via_appia_ground.png')))
    # Everything stands square to the camera, fronts to the south, along a west-east road.
    # Round tomb (Caecilia Metella style): the Oracle's tholos without its platform.
    tomb_src = '00_HBOracle__HBOracle.obj' if hb else '02_Oracle__Oracle.obj'
    tomb = crop(load('oracle', tomb_src), lambda x, y, z: math.hypot(x, y) < 72 and z > -5)
    parts.append(place(tomb, road(-5.0, 6.5), size=1.05))
    # Small temple tombs: the core of the Temple of Zeus, much smaller, without its columns.
    temple_src = '01_Zeus_HB__Zeus_HB.obj' if hb else '04_zeus__zeus.obj'
    for t, s, turn in ((6.5, 5.5, 0), (7.5, -7.0, 180)):
        temple = crop(load('zeus', temple_src), lambda x, y, z: abs(x) < 24 and -40 < y < 42)
        parts.append(place(temple, road(t, s), rot=turn, size=0.42))
    if not hb:
        # Two honorary columns with gilded statues flank the road like a gateway.
        for (cx, cy), t, s in (((-30, 10), -1.0, 3.1), ((31, 0), 2.5, -3.1)):
            col = crop(load('zeus', '04_zeus__zeus.obj'), lambda x, y, z, cx=cx, cy=cy: math.hypot(x - cx, y - cy) < 7)
            parts.append(place(col, road(t, s), recentre=(cx, cy, 0)))
    # Cypresses (palace garden cards): a row behind the tombs, a few at the road's ends.
    rows = [(-11.5, 10.5), (-8.5, 11.0), (0.5, 10.0), (3.0, 10.5), (11.5, 9.5),
            (-11.5, -5.5), (-8.5, -6.0), (12.0, -5.0)]
    for t, s in rows:
        # One folded two-triangle card of the palace front, already facing the camera.
        cyp = crop(load('medit_palace', '01_Medit_Palace__Medit_Palace.obj'),
                   lambda x, y, z: -17.7 < x < -6.6 and -23.4 < y < -17.7 and z > -0.5)
        keep_islands(cyp, lambda lo, hi: hi.z - lo.z > 18)
        parts.append(place(cyp, road(t, s), size=1.7, recentre=(-12.2, -20.5, 0)))
    return parts


ROAD_Y = -2.0   # must match make_road_decal.py


def road(t, s):
    """World position t units east along the road and s units north of its centre line."""
    return (t, ROAD_Y + s, 0)


def scene_for_render():
    scene = bp.reset()
    scene.render.resolution_x, scene.render.resolution_y = 1800, 760
    scene.eevee.use_soft_shadows = True
    ground = bpy.data.meshes.new('terrain')
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=90)
    bm.to_mesh(ground)
    g = bpy.data.objects.new('terrain', ground)
    m = bpy.data.materials.new('terrain')
    m.use_nodes = True
    m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (0.42, 0.37, 0.2, 1)
    m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = 1
    g.data.materials.append(m)
    g.location = (0, 0, 0)
    scene.collection.objects.link(g)
    return scene


def render(out):
    scene = scene_for_render()
    compose()
    for o in compose(hb=True):
        o.matrix_world = Matrix.Translation((-32, 0, 0)) @ o.matrix_world
    # Vanilla Mausoleum at its own scale for comparison.
    ref = load('halicarnassus', '04_Halicarnassus__Halicarnassus.obj', atlas=False)
    place(ref, (32, 0, 0))
    refg = load('halicarnassus', '03_Ground__Ground.obj', atlas=False)
    place(refg, (32, 0, 0.02))
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = 100
    tilt = math.radians(40)
    cam.rotation_euler = (tilt, 0, 0)
    cam.location = Vector((0, 2, 0)) + Vector((0, -200 * math.sin(tilt), 200 * math.cos(tilt)))
    cam.data.clip_end = 1000
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.render.filepath = str(out)
    bpy.ops.render.render(write_still=True)
    print('RENDER', out)


def closeup(out):
    scene = scene_for_render()
    scene.render.resolution_x, scene.render.resolution_y = 1200, 900
    compose()
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = 34
    tilt = math.radians(40)
    cam.rotation_euler = (tilt, 0, 0)
    cam.location = Vector((0, 2, 0)) + Vector((0, -200 * math.sin(tilt), 200 * math.cos(tilt)))
    cam.data.clip_end = 1000
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.render.filepath = str(out)
    bpy.ops.render.render(write_still=True)
    print('RENDER', out)


def main():
    args = sys.argv[sys.argv.index('--') + 1:]
    if args[0] == 'render':
        render(Path(args[1]).resolve())
    elif args[0] == 'closeup':
        closeup(Path(args[1]).resolve())


main()
