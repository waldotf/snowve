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
RIDER_BONES = (ATTACHMENT, 'spine02')
RIDER_WEIGHTS = (254, 1, 0, 0)
RIDER_INDICES = (0, 1, 0, 0)
PREFIX = 'LotRFellBeast'
CONTACT_TIME = 2.1
RIDER_TEXTURES = {
    'LotRMECNazgulRider.dds': f'{PREFIX}Rider.dds',
    'LotRMECNazgulBlack.dds': f'{PREFIX}RiderSREF.dds',
}
DRAGON_DIFFUSE = f'{PREFIX}Beast.dds'
DRAGON_SREF = 'blacksref_sref.dds'
RIDER_MATERIAL = 'NazgulRiderSkinned'
RIDER_MAPS = {
    DRAGON_DIFFUSE: RIDER_TEXTURES['LotRMECNazgulRider.dds'],
    DRAGON_SREF: RIDER_TEXTURES['LotRMECNazgulBlack.dds'],
}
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


def units_per_meter(granny):
    return granny.value(granny.value(granny.info, 'ArtToolInfo'), 'UnitsPerMeter')


def position_bounds(granny, vertices):
    axes = list(zip(*(granny.value(vertex, 'Position') for vertex in vertices)))
    return tuple((min(axis), max(axis)) for axis in axes)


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
    scale = units_per_meter(dragon) / units_per_meter(rider)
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
    # A single bound bone can enter Civ V's rigid path. Give the neighbouring
    # spine bone the smallest nonzero influence the packed layout can hold.
    new_vertices = b''.join(struct.pack('<3f8B3f2f', *point, *RIDER_WEIGHTS, *RIDER_INDICES, *normal, *uv)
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

    binding_field, _, binding_type, _ = rider.field(mesh, 'BoneBindings')
    stride = rider.fields(binding_type)[1]
    # Use the same empty OBB and triangle-index records as the dragon and Knight.
    binding_data = rider.allocate(bytes(stride * len(RIDER_BONES)))
    for i, name in enumerate(RIDER_BONES):
        binding = (offset(binding_data, stride * i), binding_type)
        set_string(rider, binding, 'BoneName', name)
    rider.set_struct_array(binding_field, len(RIDER_BONES), binding_data)
    set_string(rider, mesh, 'Name', 'Nazgul Rider')
    return mesh


def build_model(dragon, rider, idle, output):
    remap_string(dragon, 'black_dragon.dds', DRAGON_DIFFUSE)
    mesh = prepare_rider(rider, idle, dragon)
    dragon_material, = dragon.value(dragon.info, 'Materials')
    material = (Importer(dragon, dragon, RIDER_MAPS).array(*dragon_material), dragon_material[1])
    set_string(dragon, material, 'Name', RIDER_MATERIAL)

    rider_material_binding, = rider.value(mesh, 'MaterialBindings')
    source_vertex_data = rider.value(mesh, 'PrimaryVertexData')
    dragon_mesh = dragon.value(dragon.info, 'Meshes')[0]
    dragon_vertex_data = dragon.value(dragon_mesh, 'PrimaryVertexData')
    vertex_field = 'Vertices'
    source_type = rider.pointer(rider.field(source_vertex_data, vertex_field)[0])
    dragon_type = dragon.pointer(dragon.field(dragon_vertex_data, vertex_field)[0])
    assert rider.schema_signature(source_type) == dragon.schema_signature(dragon_type)

    importer = Importer(rider, dragon, {})
    importer.copied[source_type] = dragon_type
    importer.copied[rider.value(rider_material_binding, 'Material')[0]] = material[0]
    assert dragon.schema_signature(dragon.field(dragon.info, 'Meshes')[2]) == rider.schema_signature(mesh[1])
    for field, target in (('Meshes', importer.array(*mesh)), ('Materials', material[0])):
        field_addr, kind, _, _ = dragon.field(dragon.info, field)
        assert kind == 4
        targets = [item[0] for item in dragon.value(dragon.info, field)]
        targets.append(target)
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
    for name in (DRAGON_DIFFUSE, *RIDER_TEXTURES.values(), DRAGON_SREF,
                 'unit_irradiance.dds', 'unit_environment_dull.dds', 'unit_environment_sharp.dds'):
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


def shader_parameters(granny, material):
    data = granny.value(material, 'ExtendedData')
    sets = [granny.value(data, f'ParameterSet{i}') for i in range(granny.value(data, 'ParameterSetCount'))]
    return {granny.value(params, 'ParamBlock'): params for params in sets}


def texture_slots(granny, material):
    params = shader_parameters(granny, material)['UnitShaderTextures']
    names = granny.value(params, 'ParamNames')
    stores = granny.value(params, 'ParamStoreIdx')
    values = granny.value(params, 'ParamDataT')
    return {granny.value(name, 'String'): granny.value(values[granny.value(store, 'Int32')], 'String')
            for name, store in zip(names, stores)}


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
    dragon_material, rider_material = model.value(model.info, 'Materials')
    assert model.value(rider_material, 'Name') == RIDER_MATERIAL
    for material in (dragon_material, rider_material):
        assert not model.value(material, 'Maps') and model.value(material, 'Texture') is None
        data = model.value(material, 'ExtendedData')
        assert model.value(data, 'ShaderSet') == 'UnitShader_Skinned'
        assert model.value(data, 'SkinBoneCount') == 32 and model.value(data, 'Invisible') == 0
        params = shader_parameters(model, material)
        assert list(params) == ['UnitShaderSkinnedDynamicData', 'UnitShaderTextures']
        dynamic = params['UnitShaderSkinnedDynamicData']
        assert [model.value(store, 'Int32') for store in model.value(dynamic, 'ParamStoreIdx')] == [-1, 0, -1]
    dragon_maps = texture_slots(model, dragon_material)
    assert dragon_maps['BaseTextureMap'] == DRAGON_DIFFUSE and dragon_maps['SREFMap'] == DRAGON_SREF
    assert texture_slots(model, rider_material) == {key: RIDER_MAPS.get(value, value) for key, value in dragon_maps.items()}

    dragon_vertices = []
    for i, mesh in enumerate(meshes):
        vb = model.value(mesh, 'PrimaryVertexData')
        vertices = model.value(vb, 'Vertices')
        top = model.value(mesh, 'PrimaryTopology')
        faces = indices(model, top)
        bindings = model.value(mesh, 'BoneBindings')
        bound_names = [model.value(binding, 'BoneName') for binding in bindings]
        assert 2 <= len(bindings) <= 32 and set(bound_names) <= set(names)
        assert min(faces) == 0 and max(faces) < len(vertices)
        material_binding, = model.value(mesh, 'MaterialBindings')
        tri_group, = model.value(top, 'Groups')
        assert model.value(tri_group, 'MaterialIndex') == model.value(tri_group, 'TriFirst') == 0
        assert model.value(tri_group, 'TriCount') * 3 == len(faces)
        for vertex in vertices:
            weights = model.value(vertex, 'BoneWeights')
            bone_indices = model.value(vertex, 'BoneIndices')
            assert all(index < len(bindings) for index in bone_indices)
            assert sum(weights) == 255 and all(math.isfinite(v) for v in model.value(vertex, 'Position'))
        if i < len(expected_meshes):
            dragon_vertices.extend(vertices)
            assert model.value(material_binding, 'Material') == dragon_material
            original_mesh = expected_meshes[i]
            original_vertices = original.value(original.value(original_mesh, 'PrimaryVertexData'), 'Vertices')
            assert model.value(mesh, 'Name') == original.value(original_mesh, 'Name')
            assert bound_names == [original.value(binding, 'BoneName') for binding in original.value(original_mesh, 'BoneBindings')]
            assert model.raw(vertices[0][0], len(vertices) * 40) == original.raw(original_vertices[0][0], len(original_vertices) * 40)
            assert faces == indices(original, original.value(original_mesh, 'PrimaryTopology'))
        else:
            assert tuple(bound_names) == RIDER_BONES and model.value(mesh, 'Name') == 'Nazgul Rider'
            assert model.value(material_binding, 'Material') == rider_material
            assert vertices[0][1] == dragon_vertices[0][1]
            assert len(vertices) == 176 and len(faces) == (242 + 24) * 3
            assert all(model.value(v, 'BoneWeights') == RIDER_WEIGHTS and model.value(v, 'BoneIndices') == RIDER_INDICES
                       for v in vertices)
            for binding in bindings:
                assert model.value(binding, 'OBBMin') == model.value(binding, 'OBBMax') == (0, 0, 0)
                assert not model.value(binding, 'TriangleIndices')
            rider_bounds = position_bounds(model, vertices)
            dragon_bounds = position_bounds(model, dragon_vertices)
            assert all(dmin < rmin < rmax < dmax for (rmin, rmax), (dmin, dmax) in zip(rider_bounds, dragon_bounds))
            assert 40 < rider_bounds[2][1] - rider_bounds[2][0] < 50
    fxs = ET.parse(output / f'{PREFIX}.fxsxml').getroot()
    trigger_node, = fxs.findall('TimedTrigger')
    triggers = ET.parse(output / trigger_node.get('file')).getroot().findall('triggers/trigger')
    assert {node.get('type') for node in triggers} == {'FTimedTriggerAction'}
    assert {node.get('ec') for node in triggers} == set(CLIPS['Fight'][2].split(', '))
    assert fxs.find('Mesh').get('file') == model.path.name
    textures = {name for name in strings_in(model, model.info) if name.casefold().endswith('.dds')}
    assert textures == {node.get('file') for node in fxs.findall('Texture')}
    files = {path.name.casefold() for path in output.glob(f'{PREFIX}*')}
    stock = {name for pack in (game / 'Resource').rglob('*.fpk') for name, _, _ in fpk_entries(pack)}
    assert not (files & stock), sorted(files & stock)
    assets = game / 'Assets'
    dlc = assets / 'DLC'
    package_name = 'MPModsPack.Civ5Pkg'
    package_id = ET.parse(mods.parent / package_name).getroot().findtext('GUID')
    installed = {pkg.parent / 'Mods/LotR' for pkg in dlc.glob(f'*/{package_name}')
                 if ET.parse(pkg).getroot().findtext('GUID') == package_id}
    installed_copies = set()
    # The previous build of this modpack can still be installed during staging.
    for f in assets.rglob('*'):
        if f.is_file():
            name = f.name.casefold()
            if name in files:
                assert f.parent in installed, f
                installed_copies.add(f.parent)
            else:
                stock.add(name)
    assert len(installed_copies) <= 1, installed_copies
    for f in mods.rglob('*'):
        if not f.is_file() or not f.name.casefold().startswith(PREFIX.casefold()):
            continue
        assert f.parent == mods / 'LotR' and f.name.casefold() in files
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
    for label, bounds in (('Dragon', dragon_bounds), ('Rider', rider_bounds)):
        print(f'{label} bind bounds (XYZ, model units): ' + ', '.join(f'{lo:.2f} to {hi:.2f}' for lo, hi in bounds))
    return model


def preview(model, output, decoder, destination):
    hover = Granny(output / f'{PREFIX}Hover.gr2', decoder)
    model_obj, = model.value(model.info, 'Models')
    meshes = [model.value(binding, 'Mesh') for binding in model.value(model_obj, 'MeshBindings')]

    def diffuse(mesh):
        binding, = model.value(mesh, 'MaterialBindings')
        return output / texture_slots(model, model.value(binding, 'Material'))['BaseTextureMap']

    textures = [diffuse(mesh) for mesh in meshes]

    def frame(seconds):
        _, matrices = bone_matrices(model, hover, seconds)
        return [(list(skin(model, mesh, matrices)), indices(model, model.value(mesh, 'PrimaryTopology')), texture)
                for mesh, texture in zip(meshes, textures)]

    full = render(frame(0.19), (1000, 660), (-0.85, 0.40, 0.95), (0, 1, 0))
    posed = frame(0.29)
    rider, = [vertices for vertices, _, texture in posed if texture.name == RIDER_MAPS[DRAGON_DIFFUSE]]
    center = tuple((min(axis) + max(axis)) / 2 for axis in zip(*(point for point, _, _ in rider)))
    detail = render(posed, (450, 660), (-1.0, 0.28, 0.45), (0, 1, 0), (center, 38))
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
