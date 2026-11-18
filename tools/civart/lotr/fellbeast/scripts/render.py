"""Render the reread GR2 geometry with its actual DDS textures using Pillow."""

import math

from PIL import Image

from pose import cross, dot, normalize


def render(meshes, size, view, up, focus=None):
    direction = normalize(view)
    right = normalize(cross(up, direction))
    screen_up = cross(direction, right)
    light = normalize(tuple(x + 1.4 * y - 0.35 * z for x, y, z in zip(direction, screen_up, right)))

    def project(position):
        return dot(position, right), -dot(position, screen_up), dot(position, direction)

    width, height = size
    if focus is None:
        points = [project(p) for vertices, _, _ in meshes for p, _, _ in vertices]
        xs, ys, _ = zip(*points)
        x_mid, y_mid = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
        scale = min((width - 72) / (max(xs) - min(xs)), (height - 72) / (max(ys) - min(ys)))
    else:
        position, span = focus
        x_mid, y_mid, _ = project(position)
        scale = min(size) / span

    image = Image.new('RGB', size)
    image.putdata([background(x / width, y / height) for y in range(height) for x in range(width)])
    pixels = image.load()
    depth = [-math.inf] * (width * height)
    for vertices, indices, filepath in meshes:
        texture = Image.open(filepath).convert('RGBA')
        texels = texture.load()
        projected = []
        for point, normal, uv in vertices:
            x, y, z = project(point)
            shade = 0.67 + 0.60 * abs(dot(normal, light)) + 0.15 * abs(dot(normal, direction))
            projected.append(((x - x_mid) * scale + width / 2, (y - y_mid) * scale + height / 2, z, *uv, shade))
        for ia, ib, ic in zip(indices[::3], indices[1::3], indices[2::3]):
            triangle(pixels, depth, size, texels, texture.size,
                     projected[ia], projected[ib], projected[ic])
    return image


def background(x, y):
    glow = max(0, 1 - 1.5 * ((x - 0.48)**2 + (y - 0.39)**2))
    return int(31 + 82 * glow), int(35 + 82 * glow), int(43 + 82 * glow)


def triangle(pixels, depth, size, texels, tex_size, a, b, c):
    width, height = size
    tw, th = tex_size
    ax, ay, az, au, av, al = a
    bx, by, bz, bu, bv, bl = b
    cx, cy, cz, cu, cv, cl = c
    determinant = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
    if abs(determinant) < 1e-7:
        return
    for y in range(max(0, int(min(ay, by, cy))), min(height, math.ceil(max(ay, by, cy)))):
        dy = y + 0.5 - cy
        for x in range(max(0, int(min(ax, bx, cx))), min(width, math.ceil(max(ax, bx, cx)))):
            dx = x + 0.5 - cx
            wa = ((by - cy) * dx + (cx - bx) * dy) / determinant
            wb = ((cy - ay) * dx + (ax - cx) * dy) / determinant
            wc = 1 - wa - wb
            if min(wa, wb, wc) < 0:
                continue
            z = wa * az + wb * bz + wc * cz
            pixel = y * width + x
            if z <= depth[pixel]:
                continue
            u, v = wa * au + wb * bu + wc * cu, wa * av + wb * bv + wc * cv
            red, green, blue, alpha = texels[int(u * tw) % tw, int(v * th) % th]
            if alpha < 128:
                continue
            shade = wa * al + wb * bl + wc * cl
            depth[pixel] = z
            pixels[x, y] = tuple(min(255, int(channel * shade + 9)) for channel in (red, green, blue))
