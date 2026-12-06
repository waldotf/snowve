"""Build the main menu backgrounds from the painted sources in src/.

Each source is scaled to cover 1920x1200 and cropped. Most are cropped in the
center; ANCHOR moves the crop for pictures whose subject would otherwise sit
under the logo. Output: uncompressed BGRA DDS in UI/Main Menu/, with the same
header layout as the existing civilzationvatlas_StarrySky.dds.

Run: python tools/menu-bg/build_backgrounds.py
"""
import struct
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = Path(__file__).resolve().parent / "src"
OUT = ROOT / "UI" / "Main Menu"
W, H = 1920, 1200

# source png stem -> (dds name, vertical anchor 0.0 = keep top ... 1.0 = keep bottom)
BACKGROUNDS = {
    "rowboat": ("civilzationvatlas_Rowboat.dds", 0.5),
    "draft": ("civilzationvatlas_Draft.dds", 0.5),
    # keep the top so the figures sit lower, away from the logo
    "christian": ("civilzationvatlas_ChristianEmpire.dds", 0.0),
    "vegas": ("civilzationvatlas_Vegas.dds", 0.5),
    "frontline": ("civilzationvatlas_Frontline.dds", 0.5),
}


def dds_header(width, height):
    pitch = width * 4
    head = struct.pack(
        "<4s7I", b"DDS ", 124, 0x2100F, height, width, pitch, 1, 1
    )
    head += b"\0" * 44  # reserved
    # pixel format: RGB + alpha, 32 bit, BGRA masks
    head += struct.pack(
        "<8I", 32, 0x41, 0, 32, 0x00FF0000, 0x0000FF00, 0x000000FF, 0xFF000000
    )
    head += struct.pack("<5I", 0x1000, 0, 0, 0, 0)
    assert len(head) == 128
    return head


def build(stem, dds_name, anchor):
    im = Image.open(SRC / f"{stem}.png").convert("RGBA")
    scale = max(W / im.width, H / im.height)
    im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
    left = (im.width - W) // 2
    top = round((im.height - H) * anchor)
    im = im.crop((left, top, left + W, top + H))
    r, g, b, a = im.split()
    data = Image.merge("RGBA", (b, g, r, a)).tobytes()
    (OUT / dds_name).write_bytes(dds_header(W, H) + data)
    print(f"{dds_name}: from {stem}.png, crop top {top}")


def main():
    for stem, (dds_name, anchor) in BACKGROUNDS.items():
        build(stem, dds_name, anchor)
    return 0


if __name__ == "__main__":
    sys.exit(main())
