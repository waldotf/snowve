"""Draws the Pokemon art from the game-icons.net shapes: the emblem, the Pikachu icon and the Pikachu model texture.

Usage (from the repo root):  python3 tools/civart/pokemon/draw_art.py

- src/emblem.png:  the lightning bolt (src/icons/electric.svg), white on transparent.
- src/pikachu.png: a yellow mouse (src/icons/mouse.svg) with a yellow bolt over its back, both outlined, on a
                   blue disc in the civ colors; the unit cell of the Pikachu.
- PaviseCrossbowman.dds: the Pavise Crossbowman texture of JFD's Genoa in the civ colors: the red cross turns blue,
                   all other colors turn yellow with their brightness kept. The model (PaviseCrossbowman.gr2) refers
                   to this file name.

The old dark art is kept in tools/civart/pokemon/legacy. Requires Pillow and resvg-py.
"""
import colorsys
import io
import struct
from pathlib import Path

import resvg_py
from PIL import Image, ImageChops, ImageDraw, ImageFilter

BASE = Path(__file__).resolve().parent
REPO_ROOT = BASE.parents[2]
OUT_DIR = REPO_ROOT / "Mods/Skirmish Mod/Civilization Art/Pokemon"
SIZE = 1024
YELLOW = (255, 213, 46)    # COLOR_PLAYER_POKEMON_ICON
BLUE = (33, 81, 161)       # COLOR_PLAYER_POKEMON_BACKGROUND
OUTLINE = (40, 30, 10)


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


def svg_alpha(name, size):
	png = bytes(resvg_py.svg_to_bytes(svg_path=str(BASE / "src/icons" / name), width=size, height=size))
	return Image.open(io.BytesIO(png)).convert("RGBA").getchannel("A")


def filled(alpha, color):
	image = Image.new("RGBA", alpha.size, color + (255,))
	image.putalpha(alpha)
	return image


def draw_pikachu():
	image = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
	disc = Image.new("L", (SIZE, SIZE), 0)
	ImageDraw.Draw(disc).ellipse((SIZE * 0.04, SIZE * 0.04, SIZE * 0.96, SIZE * 0.96), fill=255)
	image.alpha_composite(filled(disc.filter(ImageFilter.MaxFilter(25)), OUTLINE))
	image.alpha_composite(filled(disc, BLUE))
	# Mouse in the middle, a bolt over its back.
	mouse_layer = Image.new("L", (SIZE, SIZE), 0)
	mouse_layer.paste(svg_alpha("mouse.svg", SIZE * 7 // 10), (SIZE * 12 // 100, SIZE * 18 // 100))
	bolt_layer = Image.new("L", (SIZE, SIZE), 0)
	bolt_layer.paste(svg_alpha("electric.svg", SIZE * 4 // 10), (SIZE * 52 // 100, SIZE * 6 // 100))
	for layer in (mouse_layer, bolt_layer):
		image.alpha_composite(filled(layer.filter(ImageFilter.MaxFilter(25)), OUTLINE))
		image.alpha_composite(filled(layer, YELLOW))
	image.putalpha(ImageChops.multiply(image.getchannel("A"), disc.filter(ImageFilter.MaxFilter(25))))
	# Same size as the portrait discs of the other cells.
	small = SIZE * 72 // 100
	cell = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
	cell.alpha_composite(image.resize((small, small), Image.LANCZOS), ((SIZE - small) // 2, (SIZE - small) // 2))
	return cell


def recolor(image):
	image = image.convert("RGBA")
	pixels = image.load()
	yh, ys, _ = colorsys.rgb_to_hsv(*(c / 255 for c in YELLOW))
	bh, bs, _ = colorsys.rgb_to_hsv(*(c / 255 for c in BLUE))
	for y in range(image.height):
		for x in range(image.width):
			r, g, b, a = pixels[x, y]
			h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
			# How much the pixel belongs to the red cross (smooth, so edges do not show).
			red = clamp((s - 0.3) / 0.3) * clamp(1 - min(h, 1 - h) / 0.06)
			nh = yh * (1 - red) + bh * red
			ns = ys * 0.85 * (1 - red) + bs * red
			nv = v * (1 - red) + v * 0.8 * red
			r, g, b = colorsys.hsv_to_rgb(nh, ns, nv)
			pixels[x, y] = (round(r * 255), round(g * 255), round(b * 255), a)
	return image


def main():
	emblem = filled(svg_alpha("electric.svg", SIZE), (255, 255, 255))
	emblem.save(BASE / "src/emblem.png")
	draw_pikachu().save(BASE / "src/pikachu.png")
	OUT_DIR.mkdir(parents=True, exist_ok=True)
	write_dds(recolor(Image.open(BASE / "src/pavise_texture.png")), OUT_DIR / "PaviseCrossbowman.dds")


if __name__ == "__main__":
	main()
