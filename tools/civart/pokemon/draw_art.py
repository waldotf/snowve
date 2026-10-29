"""Darkens the Pavise Crossbowman of JFD's Genoa for the Pikachu: its icon (src/pikachu.png) and its model texture.

Usage (from the repo root):  python3 tools/civart/pokemon/draw_art.py

The red cross turns a dark blood red; all other colors lose most of their saturation and brightness, light ones
(the white shield and cloth) the most. The texture keeps its file name, the model (PaviseCrossbowman.gr2) refers to it.
"""
import colorsys
import struct
from pathlib import Path

from PIL import Image

BASE = Path(__file__).resolve().parent
REPO_ROOT = BASE.parents[2]
OUT_DIR = REPO_ROOT / "Mods/Skirmish Mod/Civilization Art/Pokemon"


def write_dds(image, path):
	image = image.convert("RGBA")
	width, height = image.size
	r, g, b, a = image.split()
	data = Image.merge("RGBA", (b, g, r, a)).tobytes()
	header = struct.pack(
		"<4s7I44x2I4s5I4I4x",
		b"DDS ", 124, 0x2100F, height, width, width * 4, 0, 1,
		32, 0x41, b"\0\0\0\0", 32, 0xFF0000, 0xFF00, 0xFF, 0xFF000000,
		0x1000, 0, 0, 0)
	path.write_bytes(header + data)


def clamp(value):
	return max(0.0, min(1.0, value))


def darken(image):
	image = image.convert("RGBA")
	pixels = image.load()
	for y in range(image.height):
		for x in range(image.width):
			r, g, b, a = pixels[x, y]
			h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
			# How much the pixel belongs to the red cross (smooth, so edges do not show).
			red = clamp((s - 0.3) / 0.3) * clamp(1 - min(h, 1 - h) / 0.06)
			s = s * 0.2 * (1 - red) + 0.85 * red
			v = (v ** 2) * 0.5 * (1 - red) + v * 0.45 * red
			r, g, b = colorsys.hsv_to_rgb(h, s, v)
			pixels[x, y] = (round(r * 255), round(g * 255), round(b * 255), a)
	return image


def main():
	darken(Image.open(BASE / "src/jfd_pavise_cell.png")).save(BASE / "src/pikachu.png")
	OUT_DIR.mkdir(parents=True, exist_ok=True)
	write_dds(darken(Image.open(BASE / "src/pavise_texture.png")), OUT_DIR / "PaviseCrossbowman.dds")


if __name__ == "__main__":
	main()
