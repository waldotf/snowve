"""Draws the Assassin's Creed art sources from game-icons.net shapes (src/icons, CC BY 3.0).

Usage (from the repo root):  python3 tools/civart/assassin/draw_art.py
                     then:   python3 tools/civart/build_civ_art.py tools/civart/assassin/civart.json

- src/emblem.png:   the eagle (eagle-emblem.svg), white on transparent; civ emblem and alpha icon.
- src/hood.png:     the hood (hood.svg), white on transparent; the Assassin's map flag.
- src/leader.png:   a hooded figure (cowled.svg) on a disc in the civ colors; leader cell.
- src/assassin.png: a stiletto (stiletto.svg) on the disc; Assassin cell.
- src/temple.png:   a temple (greek-temple.svg) on the disc; Stonemason's Temple cell.
- src/dawn.png:     Dawn of Man: an eagle over a town of towers and a church at dusk, with a hooded figure
                    on the nearest rooftop.

Requires Pillow and resvg-py.
"""
import io
from pathlib import Path

import resvg_py
from PIL import Image, ImageDraw, ImageFilter

BASE = Path(__file__).resolve().parent
SIZE = 1024
WHITE = (235, 235, 235)    # COLOR_PLAYER_ASSASSIN_ICON
RED = (140, 15, 20)        # COLOR_PLAYER_ASSASSIN_BACKGROUND
OUTLINE = (25, 10, 10)


def svg_alpha(name, size):
	png = bytes(resvg_py.svg_to_bytes(svg_path=str(BASE / "src/icons" / name), width=size, height=size))
	return Image.open(io.BytesIO(png)).convert("RGBA").getchannel("A")


def filled(alpha, color):
	image = Image.new("RGBA", alpha.size, color + (255,))
	image.putalpha(alpha)
	return image


def disc_cell(icon, scale=0.62):
	"""The icon in the civ's light color on a red disc with a dark rim, at the size of the other portrait discs."""
	image = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
	disc = Image.new("L", (SIZE, SIZE), 0)
	ImageDraw.Draw(disc).ellipse((SIZE * 0.04, SIZE * 0.04, SIZE * 0.96, SIZE * 0.96), fill=255)
	image.alpha_composite(filled(disc.filter(ImageFilter.MaxFilter(25)), OUTLINE))
	image.alpha_composite(filled(disc, RED))
	size = int(SIZE * scale)
	layer = Image.new("L", (SIZE, SIZE), 0)
	layer.paste(svg_alpha(icon, size), ((SIZE - size) // 2, (SIZE - size) // 2))
	image.alpha_composite(filled(layer.filter(ImageFilter.MaxFilter(15)), OUTLINE))
	image.alpha_composite(filled(layer, WHITE))
	small = SIZE * 72 // 100
	cell = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
	cell.alpha_composite(image.resize((small, small), Image.LANCZOS), ((SIZE - small) // 2, (SIZE - small) // 2))
	return cell


def silhouette(name, size, color, box):
	"""Pastes an icon silhouette of the given size so it fits the box (left, bottom)."""
	alpha = svg_alpha(name, size)
	layer = Image.new("L", (1024, 768), 0)
	layer.paste(alpha, (box[0], box[1] - size))
	return filled(layer, color)


def draw_dawn():
	width, height = 1024, 768
	sky = Image.new("RGBA", (width, height))
	draw = ImageDraw.Draw(sky)
	top, bottom = (35, 18, 30), (190, 70, 40)
	for y in range(height):
		t = y / (height - 1)
		draw.line([(0, y), (width, y)], fill=tuple(round(a + (b - a) * t) for a, b in zip(top, bottom)) + (255,))
	# Low sun behind the town.
	glow = Image.new("L", (width, height), 0)
	ImageDraw.Draw(glow).ellipse((380, 420, 640, 680), fill=200)
	sky.alpha_composite(filled(glow.filter(ImageFilter.GaussianBlur(60)), (255, 170, 80)))
	# Eagle high in the sky, faint.
	eagle = silhouette("eagle-emblem.svg", 230, (60, 25, 30), (600, 300))
	eagle.putalpha(eagle.getchannel("A").point(lambda a: a * 3 // 5))
	sky.alpha_composite(eagle)
	# Far town, then near rooftops.
	far = (70, 30, 35)
	for name, size, x in (("stone-tower.svg", 260, 40), ("church.svg", 330, 250), ("stone-tower.svg", 300, 540), ("stone-tower.svg", 220, 820)):
		sky.alpha_composite(silhouette(name, size, far, (x, 640)))
	near = (25, 10, 14)
	roofs = ImageDraw.Draw(sky)
	roofs.polygon([(0, 768), (0, 640), (180, 600), (360, 650), (520, 610), (700, 660), (860, 615), (1024, 650), (1024, 768)], fill=near + (255,))
	# Hooded figure crouching on the nearest roof.
	sky.alpha_composite(silhouette("cowled.svg", 200, near, (720, 650)))
	return sky.convert("RGB")


def main():
	filled(svg_alpha("eagle-emblem.svg", SIZE), (255, 255, 255)).save(BASE / "src/emblem.png")
	filled(svg_alpha("hood.svg", SIZE), (255, 255, 255)).save(BASE / "src/hood.png")
	disc_cell("cowled.svg").save(BASE / "src/leader.png")
	disc_cell("stiletto.svg").save(BASE / "src/assassin.png")
	disc_cell("greek-temple.svg").save(BASE / "src/temple.png")
	draw_dawn().save(BASE / "src/dawn.png")


if __name__ == "__main__":
	main()
