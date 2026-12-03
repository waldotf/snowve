"""Top and front views of one exported OBJ with a coordinate grid, to pick crop boxes.

blender -b -P blender_topview.py -- <out.png> <obj_dir> <obj file name>
"""
import json
import math
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import blender_preview as bp  # noqa: E402  (reuses material/import helpers; main() guarded)


def grid(scene, lo, hi, step):
    mat = bpy.data.materials.new('grid')
    mat.use_nodes = True
    mat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (1, 0, 0, 1)
    mat.node_tree.nodes['Principled BSDF'].inputs['Emission'].default_value = (1, 0, 0, 1)
    x = math.floor(lo.x / step) * step
    while x <= hi.x:
        bpy.ops.mesh.primitive_cube_add(size=1, location=(x, (lo.y + hi.y) / 2, hi.z + 1))
        o = bpy.context.object
        o.scale = (step * 0.01, hi.y - lo.y, 0.1)
        o.data.materials.append(mat)
        txt(scene, f'x{x:g}', (x, lo.y - step * 0.6, hi.z + 1), step * 0.35)
        x += step
    y = math.floor(lo.y / step) * step
    while y <= hi.y:
        bpy.ops.mesh.primitive_cube_add(size=1, location=((lo.x + hi.x) / 2, y, hi.z + 1))
        o = bpy.context.object
        o.scale = (hi.x - lo.x, step * 0.01, 0.1)
        o.data.materials.append(mat)
        txt(scene, f'y{y:g}', (lo.x - step * 1.2, y, hi.z + 1), step * 0.35)
        y += step


def txt(scene, body, loc, size):
    cu = bpy.data.curves.new('t', 'FONT')
    cu.body = body
    cu.size = size
    o = bpy.data.objects.new('t', cu)
    o.location = loc
    scene.collection.objects.link(o)


def main():
    out, obj_dir, name = sys.argv[sys.argv.index('--') + 1:][:3]
    obj_dir = Path(obj_dir)
    info = {e['obj']: e for e in json.loads((obj_dir / 'materials.json').read_text())}
    scene = bp.reset()
    scene.render.resolution_x = scene.render.resolution_y = 900
    folder = bp.VANILLA / obj_dir.parent.name
    obj = bp.import_obj(obj_dir / name, [bp.material(m, folder) for m in info[name]['materials']])
    from mathutils import Vector
    corners = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
    lo = Vector([min(c[i] for c in corners) for i in range(3)])
    hi = Vector([max(c[i] for c in corners) for i in range(3)])
    step = 10 ** math.floor(math.log10(max(hi.x - lo.x, hi.y - lo.y) / 2))
    if max(hi.x - lo.x, hi.y - lo.y) / step > 12:
        step *= 2
    grid(scene, lo, hi, step)
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = max(hi.x - lo.x, hi.y - lo.y) * 1.35
    cam.location = ((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, hi.z + 500)
    cam.data.clip_end = 5000
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    print('TOP', name, tuple(round(v, 1) for v in lo), tuple(round(v, 1) for v in hi))


main()
