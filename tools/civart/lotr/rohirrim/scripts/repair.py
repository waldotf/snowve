"""Bind the Rohirrim material, validate the GR2 against the Knight, and render it."""

import argparse
import math
import sys
import xml.etree.ElementTree as ET
from pathlib import Path, PureWindowsPath


HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / 'fellbeast/scripts'))

from gr2 import Granny, offset, string_database


ATLAS_NAMES = {
    'Knight_Mounted_DIFF.dds': 'Rohirrim_DIFF.dds',
    'Knight_Mounted_SREF.dds': 'Rohirrim_SREF.dds',
}


def model_meshes(granny):
    model, = granny.value(granny.info, 'Models')
    return [granny.value(binding, 'Mesh') for binding in granny.value(model, 'MeshBindings')]


def texture_slots(granny, material):
    value = granny.value
    block = value(value(material, 'ExtendedData'), 'ParameterSet1')
    names = [value(entry, 'String') for entry in value(block, 'ParamNames')]
    slots = dict(zip(names, (value(entry, 'Int32') for entry in value(block, 'ParamStoreIdx'))))
    shader_textures = value(block, 'ParamDataT')
    for entry in value(material, 'Maps'):
        usage = value(entry, 'Usage')
        texture_map = value(entry, 'Map')
        yield usage, ((value(texture_map, 'Texture'), 'FromFileName'),
                      (value(texture_map, 'ExtendedData'), 'File Name'),
                      (shader_textures[slots[usage]], 'String'))


def repair(granny):
    material, = granny.value(granny.info, 'Materials')
    for mesh in model_meshes(granny):
        bindings, kind, schema, _ = granny.field(mesh, 'MaterialBindings')
        assert kind == 3 and not granny.value(mesh, 'MaterialBindings')
        record = granny.allocate(bytes(granny.fields(schema)[1]))
        granny.link(granny.field((record, schema), 'Material')[0], material[0])
        granny.set_struct_array(bindings, 1, record)

    for _, slots in texture_slots(granny, material):
        original, = {granny.value(obj, field) for obj, field in slots}
        basename = PureWindowsPath(original).name
        name = granny.add_string(ATLAS_NAMES.get(basename, basename))
        for obj, field in slots:
            granny.link(granny.field(obj, field)[0], name)


def skeleton(granny):
    model, = granny.value(granny.info, 'Models')
    return granny.value(model, 'Skeleton')


def skeleton_signature(granny):
    value = granny.value
    rig = skeleton(granny)
    fields = ('Name', 'ParentIndex', 'Transform', 'InverseWorldTransform', 'LODError')
    bones = []
    for bone in value(rig, 'Bones'):
        extra = value(bone, 'ExtendedData')
        # These variants contain a null track-mask reference in both files.
        assert extra is not None and value(extra, 'GrannyTrackMasks') is None
        bones.append(tuple(value(bone, field) for field in fields))
    return value(rig, 'Name'), value(rig, 'LODType'), value(rig, 'ExtendedData'), bones


def vertices(granny, mesh):
    return granny.value(granny.value(mesh, 'PrimaryVertexData'), 'Vertices')


def indices(granny, topology):
    return ([granny.unpack(addr, 'I')[0] for addr, _ in granny.value(topology, 'Indices')]
            or [granny.unpack(addr, 'H')[0] for addr, _ in granny.value(topology, 'Indices16')])


def bone_names(granny, mesh):
    return [granny.value(binding, 'BoneName') for binding in granny.value(mesh, 'BoneBindings')]


def vertex_bytes(granny, mesh):
    verts = vertices(granny, mesh)
    start, schema = verts[0]
    return granny.raw(start, len(verts) * granny.fields(schema)[1])


def validate(source, result, knight, wrapper):
    value = result.value
    assert skeleton_signature(result) == skeleton_signature(source) == skeleton_signature(knight)
    rig_bones = {value(bone, 'Name') for bone in value(skeleton(result), 'Bones')}
    meshes = model_meshes(result)
    assert len(meshes) == 2 and meshes == value(result.info, 'Meshes')
    material, = value(result.info, 'Materials')
    fx_textures = {node.attrib['file'] for node in wrapper.findall('Texture')}
    material_textures = set()
    for _, slots in texture_slots(result, material):
        texture, = {value(obj, field) for obj, field in slots}
        material_textures.add(texture)
    assert material_textures == fx_textures
    assert set(ATLAS_NAMES.values()) <= material_textures
    ext = value(material, 'ExtendedData')
    assert value(ext, 'ShaderSet') == 'UnitShader_Skinned' and not value(ext, 'Invisible')
    bone_limit = value(ext, 'SkinBoneCount')

    for original, mesh in zip(model_meshes(source), meshes):
        binding, = value(mesh, 'MaterialBindings')
        assert value(binding, 'Material') == material
        assert vertex_bytes(result, mesh) == vertex_bytes(source, original)
        verts = vertices(result, mesh)
        assert result.schema_signature(verts[0][1]) == source.schema_signature(vertices(source, original)[0][1])
        topology = value(mesh, 'PrimaryTopology')
        triangles = indices(result, topology)
        assert triangles == indices(source, source.value(original, 'PrimaryTopology'))
        assert triangles and max(triangles) < len(verts)
        group, = value(topology, 'Groups')
        assert value(group, 'MaterialIndex') == 0 and value(group, 'TriFirst') == 0
        assert value(group, 'TriCount') * 3 == len(triangles)
        palette = bone_names(result, mesh)
        assert palette == bone_names(source, original) and set(palette) <= rig_bones
        assert 1 < len(palette) <= bone_limit
        for vert in verts:
            assert all(i < len(palette) for i in value(vert, 'BoneIndices'))
            assert sum(value(vert, 'BoneWeights')) == 255
            assert math.isclose(math.hypot(*value(vert, 'Normal')), 1, abs_tol=1e-4)

        print(f"{value(mesh, 'Name')}: {len(verts)} vertices, {len(triangles) // 3} triangles, "
              f'{len(palette)} bones, material slot 0 bound')


def preview(granny, idle, textures, output):
    from pose import group, inverse_bind, multiply, skin, world_pose
    from render import render

    value = granny.value
    rig = skeleton(granny)
    bones = value(rig, 'Bones')
    assert idle.value(group(idle), 'Name') == value(rig, 'Name')
    world = world_pose(granny, bones, idle)
    matrices = {name: multiply(world[name], inverse_bind(granny, bone))
                for bone in bones for name in [value(bone, 'Name')]}
    draws = []
    for mesh in model_meshes(granny):
        topology = value(mesh, 'PrimaryTopology')
        triangle_group, = value(topology, 'Groups')
        binding = value(mesh, 'MaterialBindings')[value(triangle_group, 'MaterialIndex')]
        material = value(binding, 'Material')
        tex_object, tex_field = dict(texture_slots(granny, material))['BaseTextureMap'][-1]
        diffuse = textures / value(tex_object, tex_field)
        draws.append((list(skin(granny, mesh, matrices)), indices(granny, topology), diffuse))
    render(draws, (1000, 760), (1, -0.40, 0.20), (0, 0, 1)).save(output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source', type=Path, default=HERE.parent / 'model/Rohirrim.gr2')
    parser.add_argument('--knight-dir', type=Path, required=True, help='extracted Knight and string database')
    parser.add_argument('--decoder', type=Path, required=True, help='Oodle1 decode.exe from Fell Beast tooling')
    parser.add_argument('--output', type=Path, required=True, help='destination GR2 file')
    parser.add_argument('--preview', type=Path, help='optional PNG in the Knight idle pose (requires Pillow)')
    args = parser.parse_args()
    if args.output.resolve() == args.source.resolve():
        parser.error('choose a destination separate from the source model')

    decoder = args.decoder.resolve()
    strings = string_database(Granny(args.knight_dir / 'unitmodels_stringdatabase.gsd', decoder))
    knight = Granny(args.knight_dir / 'knight.gr2', decoder, strings)
    source = Granny(args.source, decoder)
    patched = Granny(args.source, decoder)
    repair(patched)
    patched.save(args.output)

    result = Granny(args.output)
    wrapper = ET.parse(args.source.with_suffix('.fxsxml')).getroot()
    validate(source, result, knight, wrapper)
    if args.preview:
        idle = Granny(args.knight_dir / 'knight_idlea.gr2', decoder, strings)
        preview(result, idle, args.source.parent, args.preview)


if __name__ == '__main__':
    main()
