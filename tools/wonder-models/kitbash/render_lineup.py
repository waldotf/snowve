"""Line up exported wonder GR2s at their in-game size on a terrain plane, from Civ V's angle.

blender -b -P render_lineup.py -- <out.png> <spec> [<spec> ...]
spec = <obj_dir>:<fScale>[:<model filter>]  e.g. .toolchain/obj/w4/Skirm_althing:0.25:Halicarnassus,Ground
obj_dir holds the OBJs and materials.json written by Gr2Convert --export-obj; textures are
looked up in .toolchain/vanilla/<parent folder name of obj_dir>/ and the other vanilla folders.
"""
import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import blender_preview as bp  # noqa: E402


def main():
    args = sys.argv[sys.argv.index('--') + 1:]
    out, specs = Path(args[0]).resolve(), args[1:]
    scene = bp.reset()
    scene.render.resolution_x, scene.render.resolution_y = 4200, 760
    ground = bpy.data.meshes.new('terrain')
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=400)
    bm.to_mesh(ground)
    g = bpy.data.objects.new('terrain', ground)
    m = bpy.data.materials.new('terrain')
    m.use_nodes = True
    m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (0.42, 0.37, 0.2, 1)
    m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = 1
    g.data.materials.append(m)
    g.location = (0, 0, -0.05)
    scene.collection.objects.link(g)
    x = 0.0
    spacing = 34.0
    for spec in specs:
        parts = spec.split(':')
        obj_dir, scale = Path(parts[0]), float(parts[1])
        wanted = parts[2].split(',') if len(parts) > 2 else None
        info = json.loads((obj_dir / 'materials.json').read_text())
        folder = bp.VANILLA / obj_dir.parent.name
        for entry in info:
            if wanted and entry['model'] not in wanted:
                continue
            o = bp.import_obj(obj_dir / entry['obj'], [bp.material(mm, folder) for mm in entry['materials']])
            o.matrix_world = Matrix.Translation((x, 0, 0.02 if 'Ground' in entry['model'] else 0)) @ Matrix.Scale(scale, 4)
        x += spacing
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = spacing * len(specs)
    tilt = math.radians(40)
    cam.rotation_euler = (tilt, 0, 0)
    centre = Vector(((len(specs) - 1) * spacing / 2, 4, 0))
    cam.location = centre + Vector((0, -400 * math.sin(tilt), 400 * math.cos(tilt)))
    cam.data.clip_end = 3000
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.render.filepath = str(out)
    bpy.ops.render.render(write_still=True)
    print('RENDER', out)


main()
