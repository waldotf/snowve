"""Sample Granny transforms to bake the mounted rider and render static previews."""

import bisect
import math
import struct


IDENTITY_Q = (0, 0, 0, 1)
IDENTITY_S = (1, 0, 0, 0, 1, 0, 0, 0, 1)
IDENTITY = (1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def normalize(vector):
    length = math.sqrt(dot(vector, vector))
    return tuple(value / length for value in vector) if length else vector


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def multiply(a, b):
    return tuple(sum(a[row * 4 + k] * b[k * 4 + col] for k in range(4))
                 for row in range(4) for col in range(4))


def transform(p, q, scale):
    x, y, z, w = q
    rotation = ((1 - 2 * (y*y + z*z), 2 * (x*y - z*w), 2 * (x*z + y*w)),
                (2 * (x*y + z*w), 1 - 2 * (x*x + z*z), 2 * (y*z - x*w)),
                (2 * (x*z - y*w), 2 * (y*z + x*w), 1 - 2 * (x*x + y*y)))
    return tuple(value for row in range(3) for value in
                 (*[dot(rotation[row], scale[col * 3:col * 3 + 3]) for col in range(3)], p[row])) + (0, 0, 0, 1)


def apply(matrix, xyz, w=1):
    return tuple(dot(matrix[i:i + 4], (*xyz, w)) for i in (0, 4, 8))


def inverse_bind(granny, bone):
    matrix = granny.value(bone, 'InverseWorldTransform')
    return tuple(matrix[row + col * 4] for row in range(4) for col in range(4))


def controls(granny, curve, field):
    value = granny.value(curve, field)
    if isinstance(value, list):
        return [granny.value(obj, next(iter(granny.fields(obj[1])[0]))) for obj in value]
    return value


def unpack_quaternion(a, b, c, table, shift):
    # D4n stores three quantized components and the index and sign of the omitted one.
    root2 = math.sqrt(2)
    spans = (1, 1/2, 1/4, 1/4, 1/4, 1/8, 1/8, 1/8)
    starts = (-1/2, -1/4, -3/8, -1/8, 1/8, -1/8, -1/16, 0)
    omitted = ((b >> shift) << 1) | (c >> shift)
    limit = (1 << shift) - 1
    output = [0.0] * 4
    for step, value in enumerate((a, b, c), 1):
        axis = (omitted + step) % 4
        code = (table >> (4 * axis)) & 15
        sign = -1 if code >= 8 else 1
        fraction = (value & limit) / limit
        output[axis] = sign * root2 * (starts[code % 8] + spans[code % 8] * fraction)
    output[omitted] = math.copysign(math.sqrt(max(0, 1 - dot(output, output))), 1 - 2 * (a >> shift))
    return tuple(output)


def decode_curve(granny, inline_curve, identity):
    curve = granny.value(inline_curve, 'CurveData')
    header = next(iter(granny.fields(curve[1])[0]))
    data_type = header.removeprefix('CurveDataHeader_')
    degree = granny.value(granny.value(curve, header), 'Degree')
    if data_type == 'DaIdentity':
        return 0, (0,), [identity]
    if 'Constant32f' in data_type:
        return 0, (0,), [tuple(controls(granny, curve, 'Controls'))]
    if data_type == 'DaK32fC32f':
        times = controls(granny, curve, 'Knots')
        values = controls(granny, curve, 'Controls')
        stride = len(values) // len(times)
        return degree, times, [tuple(values[i:i + stride]) for i in range(0, len(values), stride)]
    packed = controls(granny, curve, 'KnotsControls')
    if data_type.startswith('D4n'):
        size = len(packed) // 4
        shift = 15 if data_type == 'D4nK16uC15u' else 7
        inv_time = granny.value(curve, 'OneOverKnotScale')
        table = granny.value(curve, 'ScaleOffsetTableEntries')
        points = [unpack_quaternion(*packed[i:i + 3], table, shift) for i in range(size, len(packed), 3)]
    else:
        assert data_type in ('D3I1K8uC8u', 'D3I1K16uC16u', 'D3K8uC8u', 'D3K16uC16u')
        stride = 1 if data_type.startswith('D3I1') else 3
        size = len(packed) // (stride + 1)
        truncated = granny.value(curve, 'OneOverKnotScaleTrunc')
        inv_time, = struct.unpack('<f', struct.pack('<I', truncated << 16))
        scales = granny.value(curve, 'ControlScales')
        offsets = granny.value(curve, 'ControlOffsets')
        points = [tuple(scales[j] * packed[i + j % stride] + offsets[j] for j in range(3))
                  for i in range(size, len(packed), stride)]
    return degree, [time / inv_time for time in packed[:size]], points


def evaluate(curve, time, quaternion=False):
    degree, times, points = curve
    if len(points) == 1:
        return points[0]
    # The static preview uses a clamped spline over the decoded controls.
    time = min(max(time, times[0]), times[-1])
    degree = min(degree, len(points) - 1)
    middle = times[1 + (degree - 1) // 2:len(times) - 1 - degree // 2] if degree else times[1:]
    knots = [times[0]] * (degree + 1) + list(middle) + [times[-1]] * (degree + 1)
    span = min(len(points) - 1, bisect.bisect_right(knots, time) - 1)
    values = list(points[span - degree:span + 1])
    if quaternion:
        values = [tuple(-x for x in value) if dot(values[0], value) < 0 else value for value in values]
    for order in range(1, degree + 1):
        for j in range(degree, order - 1, -1):
            index = j + span - degree
            left, right = knots[index], knots[index + degree + 1 - order]
            t = (time - left) / (right - left) if right > left else 0.0
            values[j] = tuple((1 - t) * x + t * y for x, y in zip(values[j - 1], values[j]))
    return normalize(values[-1]) if quaternion else values[-1]


def group(granny):
    animation, = granny.value(granny.info, 'Animations')
    track_group, = granny.value(animation, 'TrackGroups')
    return track_group


def world_pose(granny, bones, animation=None, time=0):
    tracks = {} if animation is None else {animation.value(track, 'Name'): track
                                           for track in animation.value(group(animation), 'TransformTracks')}
    world = {}
    for bone in bones:
        name = granny.value(bone, 'Name')
        parent = granny.value(bone, 'ParentIndex')
        flags, *local = granny.value(bone, 'Transform')
        position = local[:3] if flags & 1 else (0, 0, 0)
        orientation = local[3:7] if flags & 2 else IDENTITY_Q
        scale = local[7:] if flags & 4 else IDENTITY_S
        if name in tracks:
            track = tracks[name]
            position = evaluate(decode_curve(animation, animation.value(track, 'PositionCurve'), (0, 0, 0)), time)
            orientation = evaluate(decode_curve(animation, animation.value(track, 'OrientationCurve'), IDENTITY_Q), time, True)
            scale = evaluate(decode_curve(animation, animation.value(track, 'ScaleShearCurve'), IDENTITY_S), time)
        matrix = transform(position, orientation, scale)
        world[name] = matrix if parent < 0 else multiply(world[granny.value(bones[parent], 'Name')], matrix)
    return world


def skin(granny, mesh, matrices):
    bindings = [matrices[granny.value(binding, 'BoneName')] for binding in granny.value(mesh, 'BoneBindings')]
    vertex_data = granny.value(mesh, 'PrimaryVertexData')
    for vertex in granny.value(vertex_data, 'Vertices'):
        position = granny.value(vertex, 'Position')
        normal = granny.value(vertex, 'Normal')
        weights = granny.value(vertex, 'BoneWeights')
        indices = granny.value(vertex, 'BoneIndices')
        points = [(weight, apply(bindings[index], position), apply(bindings[index], normal, 0))
                  for weight, index in zip(weights, indices) if weight]
        def blend(which):
            return tuple(sum(point[0] * point[which][axis] for point in points) / sum(weights) for axis in range(3))
        yield blend(1), normalize(blend(2)), granny.value(vertex, 'TextureCoordinates0')
