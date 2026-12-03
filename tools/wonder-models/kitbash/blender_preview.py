"""Render OBJ parts exported by extract_game_assets.py with their Firaxis textures.

Run headless:  blender -b -P blender_preview.py -- <out_dir> <obj_dir> [<obj_dir> ...]
Each OBJ in each obj_dir (one GR2) becomes one PNG, seen from Civ V's usual camera angle
(from the south, about 50 degrees down), orthographic, framed to the part.
"""
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

TOOLS = Path(__file__).resolve().parents[1]
VANILLA = TOOLS / '.toolchain/vanilla'


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'BLENDER_EEVEE'
    scene.render.resolution_x = scene.render.resolution_y = 512
    scene.render.film_transparent = False
    world = bpy.data.worlds.new('w')
    world.use_nodes = True
    world.node_tree.nodes['Background'].inputs[0].default_value = (0.55, 0.58, 0.62, 1)
    world.node_tree.nodes['Background'].inputs[1].default_value = 0.9
    scene.world = world
    sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN'))
    sun.data.energy = 3.5
    sun.rotation_euler = (math.radians(45), math.radians(15), math.radians(-35))
    scene.collection.objects.link(sun)
    return scene


def texture_path(name, folder):
    ref = (name or '').replace('\\', '/').split('/')[-1].lower()
    for candidate in [folder / ref] + list(VANILLA.glob('*/' + ref)):
        if ref and candidate.exists():
            return candidate
    return None


def material(mat_info, folder):
    mat = bpy.data.materials.new(mat_info['name'] or 'mat')
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes['Principled BSDF']
    bsdf.inputs['Roughness'].default_value = 0.8
    bsdf.inputs['Specular'].default_value = 0.2
    path = texture_path(mat_info['diffuse'], folder)
    if path:
        tex = mat.node_tree.nodes.new('ShaderNodeTexImage')
        tex.image = bpy.data.images.load(str(path))
        mat.node_tree.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
        if mat_info['shader'].startswith('LandmarkShader'):
            # Ground decals fade out through their alpha.
            mat.node_tree.links.new(tex.outputs['Alpha'], bsdf.inputs['Alpha'])
            mat.blend_method = 'BLEND'
        else:
            # Building textures cut out foliage cards etc. with an alpha test.
            mat.node_tree.links.new(tex.outputs['Alpha'], bsdf.inputs['Alpha'])
            mat.blend_method = 'CLIP'
            mat.alpha_threshold = 0.5
            mat.shadow_method = 'CLIP'
    else:
        bsdf.inputs['Base Color'].default_value = (1, 0, 1, 1)
    return mat


def import_obj(path, mats):
    bpy.ops.wm.obj_import(filepath=str(path), forward_axis='Y', up_axis='Z')
    obj = bpy.context.selected_objects[0]
    obj.data.materials.clear()
    for m in mats:
        obj.data.materials.append(m)
    # usemtl m<i> -> material slot i
    for poly in obj.data.polygons:
        poly.material_index = min(poly.material_index, len(mats) - 1)
    return obj


def frame(scene, objs):
    corners = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    lo = Vector([min(c[i] for c in corners) for i in range(3)])
    hi = Vector([max(c[i] for c in corners) for i in range(3)])
    center = (lo + hi) / 2
    size = max(hi.x - lo.x, hi.y - lo.y, (hi.z - lo.z) * 1.4)
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = size * 1.25
    tilt = math.radians(40)  # 50 degrees down from horizontal
    cam.rotation_euler = (tilt, 0, 0)
    dist = size * 4
    cam.location = center + Vector((0, -dist * math.sin(tilt), dist * math.cos(tilt)))
    cam.data.clip_end = dist * 10
    scene.collection.objects.link(cam)
    scene.camera = cam
    return lo, hi


def render_dir(obj_dir, out_dir):
    info = json.loads((obj_dir / 'materials.json').read_text())
    folder = VANILLA / obj_dir.parent.name
    for entry in info:
        if any(k in entry['obj'].lower() for k in ('tree_cut', 'treecut', 'tree_cutter')):
            continue
        scene = reset()
        mats = [material(m, folder) for m in entry['materials']]
        obj = import_obj(obj_dir / entry['obj'], mats)
        lo, hi = frame(scene, [obj])
        name = f"{obj_dir.parent.name}__{Path(entry['obj']).stem}"
        scene.render.filepath = str(out_dir / (name + '.png'))
        bpy.ops.render.render(write_still=True)
        print(f'RENDERED {name} size={tuple(round(v, 2) for v in hi - lo)} min={tuple(round(v, 2) for v in lo)}')


def main():
    args = sys.argv[sys.argv.index('--') + 1:]
    out_dir = Path(args[0])
    out_dir.mkdir(parents=True, exist_ok=True)
    for d in args[1:]:
        render_dir(Path(d), out_dir)


if __name__ == '__main__':
    main()
