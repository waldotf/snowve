"""Paint each wonder's ground decal from its footprint, like the soft ground under DLC wonders.

The template's ground quads (Mausoleum of Halicarnassus) keep their geometry; only their
LandmarkShader texture changes. For each wonder and state this rasterises the model's
triangles into the quad's UV space, grows and softens the outline and colours it.
Writes assets/<name>/ground.png and ground_hb.png (RGBA, alpha fades into the terrain).

python make_ground_decals.py
"""
from pathlib import Path
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter

from export_br2 import BR2_SCALE

ROOT = Path(__file__).resolve().parent
# Template ground quad in mesh units at UV (0,0), (1,0) and (0,1) (V up, as in the OBJ export).
P00 = (-79.09343, -55.38182)
P10 = (55.38182, -79.09343)
P01 = (-55.38182, 79.09343)
N = 512
PX_PER_UNIT = BR2_SCALE * N / 158.19     # texture pixels per source unit

STYLE = {
    # inner: under the buildings; outer: the frayed rim; margin in source units.
    'althing': ((118, 100, 72), (98, 122, 66), 1.3),
    'nine_garrisons': ((152, 126, 92), (132, 114, 84), 1.0),
    'huey_teocalli': ((200, 188, 160), (164, 142, 104), 1.0),
    'tintagel_castle': ((102, 104, 96), (112, 122, 86), 1.4),
    'via_appia': ((170, 152, 112), (146, 136, 96), 1.1),
}
SITE = (122, 96, 68)                     # bare earth of a building site (half-built state)


def to_pixel(x, y):
    """Source units -> texture pixel (row 0 at the top)."""
    mx, my = x * BR2_SCALE, y * BR2_SCALE
    ex = (P10[0] - P00[0], P10[1] - P00[1])
    ey = (P01[0] - P00[0], P01[1] - P00[1])
    dx, dy = mx - P00[0], my - P00[1]
    u = (dx * ex[0] + dy * ex[1]) / (ex[0] ** 2 + ex[1] ** 2)
    v = (dx * ey[0] + dy * ey[1]) / (ey[0] ** 2 + ey[1] ** 2)
    return u * N, (1 - v) * N


def footprint(obj):
    verts, mask = [], Image.new('L', (N, N), 0)
    draw = ImageDraw.Draw(mask)
    for line in obj.read_text().splitlines():
        s = line.split()
        if not s:
            continue
        if s[0] == 'v':
            verts.append(tuple(map(float, s[1:4])))
        elif s[0] == 'f':
            tri = [verts[int(p.split('/')[0]) - 1] for p in s[1:]]
            if max(v[2] for v in tri) < -0.5:      # parts below ground (cliff roots) do not count
                continue
            draw.polygon([to_pixel(v[0], v[1]) for v in tri], fill=255)
    return mask


def noise(seed, blur):
    rng = random.Random(seed)
    img = Image.new('L', (N // 8, N // 8))
    img.putdata([rng.randrange(256) for _ in range(img.width * img.height)])
    return img.resize((N, N), Image.BICUBIC).filter(ImageFilter.GaussianBlur(blur))


def border_fade():
    """Alpha 0 at the quad border, so the decal never shows a hard square edge."""
    fade = Image.new('L', (N, N), 0)
    inset = int(N * 0.05)
    ImageDraw.Draw(fade).rectangle((inset, inset, N - inset, N - inset), fill=255)
    return fade.filter(ImageFilter.GaussianBlur(inset / 2))


def paint(mask, inner, outer, margin, seed):
    grow = int(margin * PX_PER_UNIT) | 1
    grown = mask.filter(ImageFilter.MaxFilter(min(grow, 61)))
    if grow > 61:
        grown = grown.filter(ImageFilter.MaxFilter(grow - 60 | 1))
    soft = grown.filter(ImageFilter.GaussianBlur(grow * 0.8))
    # Fray the rim with low-frequency noise; the interior stays near opaque.
    fray = noise(seed, 10).point(lambda p: p * 70 // 255)
    alpha = ImageChops.subtract(soft, fray).point(lambda a: min(230, int(a * 1.25)))
    alpha = ImageChops.multiply(alpha, border_fade())
    # Colour: inner tone under the buildings, outer tone towards the rim, gently mottled.
    weight = mask.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(grow * 0.6))
    rgb = Image.composite(Image.new('RGB', (N, N), inner), Image.new('RGB', (N, N), outer), weight)
    mottle = noise(seed + 1, 3).point(lambda p: 222 + p * 33 // 255)
    rgb = ImageChops.multiply(rgb, Image.merge('RGB', [mottle] * 3))
    rgb = rgb.point(lambda c: min(255, c * 255 // 238))
    rgb.putalpha(alpha)
    return rgb


def main():
    for i, (name, (inner, outer, margin)) in enumerate(STYLE.items()):
        folder = ROOT / 'assets' / name
        done = footprint(folder / f'{name}.obj')
        site = ImageChops.lighter(done, footprint(folder / f'{name}_hb.obj'))
        paint(done, inner, outer, margin, 40 + i).save(folder / 'ground.png')
        paint(site, SITE, outer, margin, 60 + i).save(folder / 'ground_hb.png')
        cover = done.getbbox()
        print(f'{name}: footprint {cover} px of {N}; ground.png, ground_hb.png')


if __name__ == '__main__':
    main()
