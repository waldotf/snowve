"""Build and validate the Fell Beast files in a staging directory."""

import argparse
import math
import mmap
import shutil
import struct
import xml.etree.ElementTree as ET
from pathlib import Path

from PIL import Image

from gr2 import Granny, Importer, offset, string_database
from pose import apply, cross, dot, group, inverse_bind, multiply, normalize, skin, world_pose
from render import render


ATTACHMENT = 'spine03'
PREFIX = 'LotRFellBeast'
CONTACT_TIME = 2.1
RIDER_TEXTURES = {
    'LotRMECNazgulRider.dds': f'{PREFIX}Rider.dds',
    'LotRMECNazgulBlack.dds': f'{PREFIX}RiderSREF.dds',
}
DRAGON_DIFFUSE = f'{PREFIX}Beast.dds'
# Directory names are relative to the two extracted Workshop archives.
CLIPS = {
    'Hover': ('got', 'Art/Dragons/dragon_hover_head_up.gr2', '1000, 1020, 1040, 1450, 1580, 1640, 1800, 2000, 2020, 2040, 1285, 1290'),
    'Fly': ('got', 'Art/Dragons/dragon_fly_anim.gr2', '1120, 1400, 1460, 1480'),
    'StopToHover': ('got', 'Art/Dragons/dragon_stop_to_hover.gr2', '1440, 2440'),
    'Fortify': ('dark_elves', 'Art/dragon_landing_anim.gr2', '1500, 1600'),
    'FortifyIdle': ('dark_elves', 'Art/dragon_idle_anim.gr2', '1520, 1560, 1620'),
    'FortifyFidget': ('dark_elves', 'Art/dragon_fidget_anim.gr2', '1540'),
    'Fight': ('dark_elves', 'Art/dragon_fight_anim.gr2', '1100, 1140, 1160, 1180, 2100'),
    'Hurt': ('dark_elves', 'Art/dragon_hurt_anim.gr2', '1280'),
    'Die': ('got', 'Art/Dragons/dragon_die_anim.gr2', '1200, 2200'),
    'Dead': ('got', 'Art/Dragons/dragon_dead_anim.gr2', '1220, 2220'),
}


def fpk_entries(path):
    with path.open('rb') as stream, mmap.mmap(stream.fileno(), 0, access=mmap.ACCESS_READ) as data:
        count, = struct.unpack_from('<I', data, 10)
        pos = 14
        for _ in range(count):
            length, = struct.unpack_from('<I', data, pos)
            pos += 4
            name = data[pos:pos + length].decode('latin1')
            pos += length + (-length % 4) + 8
            size, start = struct.unpack_from('<2I', data, pos)
            pos += 8
            yield name.casefold(), start, size


def extract_rider_pose(game, output, decoder):
    pack = game / 'Resource/Common/SpanishModels.fpk'
    animation_name = 'u_spanish_conquistador_idlea.gr2'
    database_name = 'spanishmodels_stringdatabase.gsd'
    extracted = {}
    for name, start, size in fpk_entries(pack):
        if name in (animation_name, database_name):
            path = output / name
            with pack.open('rb') as stream:
                stream.seek(start)
                path.write_bytes(stream.read(size))
            extracted[name] = path
    lookup = string_database(Granny(extracted[database_name], decoder))
    return Granny(extracted[animation_name], decoder, lookup)


def bones(granny):
    model, = granny.value(granny.info, 'Models')
    return granny.value(granny.value(model, 'Skeleton'), 'Bones')


def bone_matrices(granny, animation, seconds):
    skeleton = bones(granny)
    world = world_pose(granny, skeleton, animation, seconds)
    composite = {name: multiply(world[name], inverse_bind(granny, bone))
                 for bone in skeleton for name in [granny.value(bone, 'Name')]}
    return world, composite


def indices(granny, topology):
    return [granny.unpack(obj[0], 'I')[0] for obj in granny.value(topology, 'Indices')]


def set_string(granny, obj, field, value):
    granny.link(granny.field(obj, field)[0], granny.add_string(value))


def remap_string(granny, old, new):
    matches = [(sec, pos) for sec, targets in enumerate(granny.relocations)
               for pos, dest in targets.items()
               if granny.raw(dest, min(len(old) + 1, len(granny.sections[dest[0]]) - dest[1])) == old.encode('ascii') + b'\0']
    assert matches, old
    address = granny.add_string(new)
    for match in matches:
        granny.link(match, address)


def prepare_rider(rider, idle, dragon):
    mesh, = [obj for obj in rider.value(rider.info, 'Meshes') if rider.value(obj, 'Name') == 'Rider']
    vertex_data = rider.value(mesh, 'PrimaryVertexData')
    verts = rider.value(vertex_data, 'Vertices')
    top = rider.value(mesh, 'PrimaryTopology')
    bindings = rider.value(mesh, 'BoneBindings')
    names = [rider.value(item, 'BoneName') for item in bindings]
    primary = [names[rider.value(vert, 'BoneIndices')[0]] for vert in verts]
    world, matrices = bone_matrices(rider, idle, 0)
    points = list(skin(rider, mesh, matrices))

    # The Conquistador clip seats the rider and puts the hands at the reins.
    # Remove the lance and move the original sword from the hip into the right palm.
    grip = apply(world['Base HumanRPalm'], (-2, 0, 0))
    blade = normalize((-0.32, -0.38, 0.87))
    sword_z = tuple(-component for component in blade)
    sword_x = normalize(cross((0, 1, 0), sword_z))
    sword_y = cross(sword_z, sword_x)
    sword_origin = (62.8, 31.0, 57.0)
    seat = apply(world['Base HumanPelvis'], (0, 0, 0))
    anchor = (79.0, 0.0, 202.0)
    scale = 0.90
    kept = [j for j, name in enumerate(primary) if not name.startswith('Lance')]
    placed_vertices = []
    for j in kept:
        point, normal, uv = points[j]
        if primary[j] == 'Sword':
            point = tuple(a - b for a, b in zip(rider.value(verts[j], 'Position'), sword_origin))
            axes = tuple(zip(sword_x, sword_y, sword_z))
            point = tuple(a + dot(axis, point) for a, axis in zip(grip, axes))
            normal = tuple(dot(axis, rider.value(verts[j], 'Normal')) for axis in axes)
        # Rider faces -Y in the Conquistador clip. The beast faces +X in bind space.
        x, y, z = (a - b for a, b in zip(point, seat))
        location = (anchor[0] - y * scale, anchor[1] + x * scale, anchor[2] + z * scale)
        nx, ny, nz = normalize(normal)
        placed_vertices.append((location, (-ny, nx, nz), uv))

    # Rebuild the rider's vertex and topology arrays without the lance triangles.
    new_vertices = b''.join(struct.pack('<3f8B3f2f', *point, 255, 0, 0, 0, 0, 0, 0, 0, *normal, *uv)
                            for point, normal, uv in placed_vertices)
    rider.set_struct_array(offset(rider.field(vertex_data, 'Vertices')[0], 4), len(kept), rider.allocate(new_vertices))
    remap = {old: new for new, old in enumerate(kept)}
    new_indices = []
    original = indices(rider, top)
    for face in zip(original[::3], original[1::3], original[2::3]):
        retained = [j in remap for j in face]
        assert all(retained) or not any(retained), face
        if all(retained):
            new_indices.extend(remap[j] for j in face)
    new_index_data = struct.pack(f'<{len(new_indices)}I', *new_indices)
    rider.set_struct_array(rider.field(top, 'Indices')[0], len(new_indices), rider.allocate(new_index_data))
    tri_group, = rider.value(top, 'Groups')
    rider.pack(rider.field(tri_group, 'TriCount')[0], 'I', len(new_indices) // 3)

    bone, = [obj for obj in bones(dragon) if dragon.value(obj, 'Name') == ATTACHMENT]
    local = [apply(inverse_bind(dragon, bone), point) for point, _, _ in placed_vertices]
    bounds = (*map(min, zip(*local)), *map(max, zip(*local)))
    binding = rider.allocate(struct.pack('<I6f2I', 0, *bounds, 0, 0))
    rider.link(binding, rider.add_string(ATTACHMENT))
    rider.set_struct_array(rider.field(mesh, 'BoneBindings')[0], 1, binding)
    set_string(rider, mesh, 'Name', 'Nazgul Rider')
    return mesh


def build_model(dragon, rider, idle, output):
    remap_string(dragon, 'black_dragon.dds', DRAGON_DIFFUSE)
    mesh = prepare_rider(rider, idle, dragon)
    importer = Importer(rider, dragon, RIDER_TEXTURES)
    rider_material_binding, = rider.value(mesh, 'MaterialBindings')
    rider_material = rider.value(rider_material_binding, 'Material')
    for field, obj in (('Meshes', mesh), ('Materials', rider_material)):
        field_addr, kind, schema, _ = dragon.field(dragon.info, field)
        assert kind == 4 and dragon.schema_signature(schema) == rider.schema_signature(obj[1])
        targets = [item[0] for item in dragon.value(dragon.info, field)]
        targets.append(importer.array(*obj))
        dragon.set_reference_array(field_addr, targets)

    model, = dragon.value(dragon.info, 'Models')
    bindings = [dragon.value(binding, 'Mesh')[0] for binding in dragon.value(model, 'MeshBindings')]
    bindings.append(importer.copied[mesh[0]])
    dragon.set_reference_array(dragon.field(model, 'MeshBindings')[0], bindings)
    dragon.save(output / f'{PREFIX}.gr2')


def rgb565(value):
    red, green, blue = (value >> 11) / 31, ((value >> 5) & 63) / 63, (value & 31) / 31
    luma = 0.213 * red + 0.715 * green + 0.072 * blue
    tone = 0.80 - 0.23 * luma
    r, g, b = (round(limit * tone * (0.16 * channel + 0.84 * luma))
               for limit, channel in zip((31, 63, 31), (red, green, blue)))
    return (r << 11) | (g << 5) | b


def darken_dds(source, destination):
    # Adjust DXT1 endpoint colors directly, preserving all original mip levels.
    data = bytearray(source.read_bytes())
    assert data[:4] == b'DDS ' and data[84:88] == b'DXT1' and (len(data) - 128) % 8 == 0
    for pos in range(128, len(data), 8):
        a, b, mask = struct.unpack_from('<HHI', data, pos)
        c, d = rgb565(a), rgb565(b)
        if a > b and c == d:
            mask = 0
        elif (a > b) != (c > d):
            c, d = d, c
            mask ^= 0x55555555 if a > b else ((~(mask >> 1)) & 0x55555555)
        struct.pack_into('<HHI', data, pos, c, d, mask)
    destination.write_bytes(data)


def write_assets(args, source, output):
    fxs = ET.parse(source.with_suffix('.fxsxml')).getroot()
    fxs.find('Mesh').set('file', f'{PREFIX}.gr2')
    for tag in ('Animation', 'TimedTrigger', 'BoneUsage'):
        for node in fxs.findall(tag):
            fxs.remove(node)
    for index, (name, (archive, path, codes)) in enumerate(CLIPS.items(), 1):
        filename = f'{PREFIX}{name}.gr2'
        shutil.copyfile(getattr(args, archive) / path, output / filename)
        fxs.insert(index, ET.Element('Animation', {'file': filename, 'ec': codes}))
    for name in (DRAGON_DIFFUSE, *RIDER_TEXTURES.values(), 'blacksref_sref.dds',
                 'Unit_Irradiance.dds', 'Unit_Environment_Dull.dds', 'Unit_Environment_Sharp.dds',
                 'U_Spanish_Conquistador_DIFF.dds', 'U_Spanish_Conquistador_SREF.dds'):
        ET.SubElement(fxs, 'Texture', {'file': name})
    trigger_file = f'{PREFIX}Melee.ftsxml'
    ET.SubElement(fxs, 'TimedTrigger', {'file': trigger_file})
    write_xml(fxs, output / f'{PREFIX}.fxsxml')

    trigger_xml = ET.Element('trigger_system', {'type': 'FGrannyTimedTriggerSystem'})
    tracks = ET.SubElement(trigger_xml, 'event_tracks')
    triggers = ET.SubElement(trigger_xml, 'triggers')
    for index, code in enumerate(CLIPS['Fight'][2].split(', '), 1):
        track = ET.SubElement(tracks, 'event_track', {'ec': code})
        ET.SubElement(track, 'track', {'id': '4', 'name': 'Action'})
        ET.SubElement(triggers, 'trigger', {'type': 'FTimedTriggerAction', 'id': str(index),
                      'time': str(CONTACT_TIME), 'duration': '0', 'repeat': '0', 'ec': code,
                      'track': '4', 'tier': '0', 'action': '1'})
    write_xml(trigger_xml, output / trigger_file)

    darken_dds(source.with_suffix('.dds'), output / DRAGON_DIFFUSE)
    for old, new in RIDER_TEXTURES.items():
        shutil.copyfile(args.rider.with_name(old), output / new)


def write_xml(fxs, destination):
    ET.indent(fxs, space='\t')
    destination.write_bytes(ET.tostring(fxs, encoding='utf-8') + b'\n')


def strings_in(granny, obj, visited=None):
    if visited is None:
        visited = set()
    if obj in visited:
        return
    visited.add(obj)
    for name, (_, kind, _, _) in granny.fields(obj[1])[0].items():
        if kind in (1, 2, 5):
            child = granny.value(obj, name)
            if child is not None:
                yield from strings_in(granny, child, visited)
        elif kind in (3, 4, 7):
            for child in granny.value(obj, name):
                yield from strings_in(granny, child, visited)
        elif kind == 8:
            string = granny.value(obj, name)
            if string:
                yield string


def verify(output, original, decoder, game, mods):
    model = Granny(output / f'{PREFIX}.gr2')
    source_bones, result_bones = bones(original), bones(model)
    names = [model.value(bone, 'Name') for bone in result_bones]
    original_names = [original.value(bone, 'Name') for bone in source_bones]
    assert len(names) == 111 and names == original_names
    for actual, expected in zip(result_bones, source_bones):
        for field in ('ParentIndex', 'Transform', 'InverseWorldTransform', 'LODError'):
            assert model.value(actual, field) == original.value(expected, field)
    meshes = model.value(model.info, 'Meshes')
    expected_meshes = original.value(original.info, 'Meshes')
    assert len(meshes) == len(expected_meshes) + 1 == 7
    model_obj, = model.value(model.info, 'Models')
    assert [model.value(binding, 'Mesh') for binding in model.value(model_obj, 'MeshBindings')] == meshes
    assert len(model.value(model.info, 'Materials')) == 2

    for i, mesh in enumerate(meshes):
        vb = model.value(mesh, 'PrimaryVertexData')
        vertices = model.value(vb, 'Vertices')
        top = model.value(mesh, 'PrimaryTopology')
        faces = indices(model, top)
        bindings = model.value(mesh, 'BoneBindings')
        bound_names = [model.value(binding, 'BoneName') for binding in bindings]
        assert set(bound_names) <= set(names) and min(faces) == 0 and max(faces) < len(vertices)
        tri_group, = model.value(top, 'Groups')
        assert model.value(tri_group, 'TriCount') * 3 == len(faces)
        for vertex in vertices:
            weights = model.value(vertex, 'BoneWeights')
            bone_indices = model.value(vertex, 'BoneIndices')
            assert all(index < len(bindings) for index in bone_indices)
            assert sum(weights) == 255 and all(math.isfinite(v) for v in model.value(vertex, 'Position'))
        if i < len(expected_meshes):
            original_mesh = expected_meshes[i]
            original_vertices = original.value(original.value(original_mesh, 'PrimaryVertexData'), 'Vertices')
            assert model.value(mesh, 'Name') == original.value(original_mesh, 'Name')
            assert bound_names == [original.value(binding, 'BoneName') for binding in original.value(original_mesh, 'BoneBindings')]
            assert model.raw(vertices[0][0], len(vertices) * 40) == original.raw(original_vertices[0][0], len(original_vertices) * 40)
            assert faces == indices(original, original.value(original_mesh, 'PrimaryTopology'))
        else:
            assert bound_names == [ATTACHMENT] and model.value(mesh, 'Name') == 'Nazgul Rider'
            assert len(vertices) == 176 and len(faces) == (242 + 24) * 3
            assert all(model.value(v, 'BoneWeights') == (255, 0, 0, 0) for v in vertices)
    fxs = ET.parse(output / f'{PREFIX}.fxsxml').getroot()
    trigger_node, = fxs.findall('TimedTrigger')
    triggers = ET.parse(output / trigger_node.get('file')).getroot().findall('triggers/trigger')
    assert {node.get('type') for node in triggers} == {'FTimedTriggerAction'}
    assert {node.get('ec') for node in triggers} == set(CLIPS['Fight'][2].split(', '))
    assert fxs.find('Mesh').get('file') == model.path.name
    textures = {name.lower() for name in strings_in(model, model.info) if name.lower().endswith('.dds')}
    assert textures == {node.get('file').lower() for node in fxs.findall('Texture')}
    files = {path.name.casefold() for path in output.glob(f'{PREFIX}*')}
    stock = {name for pack in (game / 'Resource').rglob('*.fpk') for name, _, _ in fpk_entries(pack)}
    stock |= {f.name.casefold() for f in (game / 'Assets').rglob('*') if f.is_file()}
    assert not (files & stock), sorted(files & stock)
    for f in mods.rglob('*'):
        if not f.is_file() or not f.name.casefold().startswith(PREFIX.casefold()):
            continue
        assert f.parent == mods / 'LotR' and f.name.casefold() in files
        assert f.read_bytes() == (output / f.name).read_bytes(), f
    for node in fxs:
        assert node.get('file').lower() in files | stock, node.attrib
    seen_codes = set()
    for node in fxs.findall('Animation'):
        file = output / node.get('file')
        assert file.is_file()
        clip = Granny(file, decoder)
        track_group = group(clip)
        tracks = {clip.value(t, 'Name') for t in clip.value(track_group, 'TransformTracks')}
        assert clip.value(track_group, 'Name') == model.value(model_obj, 'Name')
        assert ATTACHMENT in tracks and tracks - set(names) <= {'breath_bone_direction', 'breath_bone_position'}
        animation, = clip.value(clip.info, 'Animations')
        duration = clip.value(animation, 'Duration')
        if file.stem == f'{PREFIX}Fight':
            assert duration > CONTACT_TIME
        for time in (0, duration / 2, duration):
            world, _ = bone_matrices(model, clip, time)
            assert all(math.isfinite(x) for matrix in world.values() for x in matrix)
        codes = set(map(int, node.get('ec').split(',')))
        assert not seen_codes & codes
        seen_codes |= codes
    for path in output.glob('*.dds'):
        with Image.open(path) as texture:
            texture.load()
    print(f'{len(names)} bones, {len(meshes)} meshes, {len(textures)} textures, {len(CLIPS)} animations, {len(seen_codes)} action codes')
    return model


def preview(model, output, decoder, destination):
    hover = Granny(output / f'{PREFIX}Hover.gr2', decoder)
    def frame(seconds):
        world, matrices = bone_matrices(model, hover, seconds)
        meshes = []
        for mesh in model.value(model.info, 'Meshes'):
            texture = RIDER_TEXTURES['LotRMECNazgulRider.dds'] if model.value(mesh, 'Name') == 'Nazgul Rider' else DRAGON_DIFFUSE
            meshes.append((list(skin(model, mesh, matrices)), indices(model, model.value(mesh, 'PrimaryTopology')), output / texture))
        return meshes, apply(world[ATTACHMENT], (0, 0, 0))

    meshes, _ = frame(0.19)
    full = render(meshes, (1000, 660), (-0.85, 0.40, 0.95), (0, 1, 0))
    meshes, neck = frame(0.29)
    center = (neck[0], neck[1] + 10, neck[2] + 14)
    detail = render(meshes, (450, 660), (-1.0, 0.28, 0.45), (0, 1, 0), (center, 64))
    composition = Image.new('RGB', (1452, 660), (25, 28, 34))
    composition.paste(full, (0, 0))
    composition.paste(detail, (1002, 0))
    composition.save(destination)


def main():
    repo = Path(__file__).resolve().parents[5]
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('got', 'dark-elves', 'game', 'decoder', 'output', 'preview'):
        parser.add_argument('--' + name, type=Path, required=True)
    parser.add_argument('--rider', type=Path, default=repo / 'Mods/LotR/LotRMECNazgul.gr2')
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    source = args.got / 'Art/Dragons/black_dragon.gr2'
    idle = extract_rider_pose(args.game, output.parent, args.decoder)
    dragon = Granny(source, args.decoder)
    rider = Granny(args.rider, args.decoder)
    build_model(dragon, rider, idle, output)
    write_assets(args, source, output)
    result = verify(output, Granny(source, args.decoder), args.decoder, args.game, repo / 'Mods')
    preview(result, output, args.decoder, args.preview)


if __name__ == '__main__':
    main()
