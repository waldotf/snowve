"""Pack the Firaxis textures a kitbashed wonder uses into one diffuse and one SREF atlas.

python build_atlas.py via_appia
Reads .toolchain/vanilla/*, writes .toolchain/kitbash/<name>_atlas.png, <name>_atlas_sref.png
and <name>_atlas.json (UV rectangles per source texture, V up as in the exported OBJs).
Each texture gets a 16 px border of repeated edge pixels so mip maps do not bleed.
"""
import json
import sys
from pathlib import Path

from PIL import Image

TOOLS = Path(__file__).resolve().parents[1]
VANILLA = TOOLS / '.toolchain/vanilla'
OUT = TOOLS / '.toolchain/kitbash'
SIZE = 1024
PAD = 16

# name -> list of (diffuse, sref, pixel rect (x, y, w, h) incl. padding, mask)
LAYOUTS = {
    'via_appia': [
        ('oracle/oracle_diff.dds', 'oracle/oracle_sref.dds', (0, 0, 512, 512), None),
        ('zeus/zeus_diff.dds', 'zeus/zeus_sref.dds', (512, 0, 512, 512), None),
        # Palace texture only for its cypress cards: everything not green is cut out.
        ('medit_palace/medit_palace_diff.dds', 'medit_palace/medit_palace_sref.dds', (0, 512, 512, 512), 'green'),
        ('zeus/zeus_hb_diff.dds', 'zeus/zeus_hb_sref.dds', (512, 512, 512, 256), None),
        ('oracle/hboracle_diff.dds', 'oracle/hboracle_sref.dds', (512, 768, 512, 256), None),
    ],
}


def padded(im, w, h):
    inner = im.resize((w - 2 * PAD, h - 2 * PAD), Image.LANCZOS)
    out = Image.new(im.mode, (w, h))
    out.paste(inner, (PAD, PAD))
    # extend edges into the border
    out.paste(inner.crop((0, 0, inner.width, 1)).resize((inner.width, PAD)), (PAD, 0))
    out.paste(inner.crop((0, inner.height - 1, inner.width, inner.height)).resize((inner.width, PAD)), (PAD, h - PAD))
    left = out.crop((PAD, 0, PAD + 1, h)).resize((PAD, h))
    right = out.crop((w - PAD - 1, 0, w - PAD, h)).resize((PAD, h))
    out.paste(left, (0, 0))
    out.paste(right, (w - PAD, 0))
    return out


def green_mask(im):
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if not (g > r + 8 and g > b + 8):
                px[x, y] = (r, g, b, 0)
    return im


def build(name):
    OUT.mkdir(parents=True, exist_ok=True)
    diffuse = Image.new('RGBA', (SIZE, SIZE), (0, 0, 0, 0))
    sref = Image.new('RGBA', (SIZE, SIZE), (16, 16, 16, 255))
    rects = {}
    for diff_name, sref_name, (x, y, w, h), mask in LAYOUTS[name]:
        d = Image.open(VANILLA / diff_name).convert('RGBA')
        if mask == 'green':
            d = green_mask(d)
        diffuse.paste(padded(d, w, h), (x, y))
        s = Image.open(VANILLA / sref_name).convert('RGBA')
        sref.paste(padded(s, w, h), (x, y))
        u0 = (x + PAD) / SIZE
        u1 = (x + w - PAD) / SIZE
        v1 = 1 - (y + PAD) / SIZE          # image top -> V up
        v0 = 1 - (y + h - PAD) / SIZE
        rects[Path(diff_name).name.lower()] = [u0, v0, u1, v1]
    diffuse.save(OUT / f'{name}_atlas.png')
    sref.save(OUT / f'{name}_atlas_sref.png')
    (OUT / f'{name}_atlas.json').write_text(json.dumps(rects, indent=2) + '\n')
    print('ATLAS', OUT / f'{name}_atlas.png', len(rects), 'textures')


if __name__ == '__main__':
    build(sys.argv[1])
