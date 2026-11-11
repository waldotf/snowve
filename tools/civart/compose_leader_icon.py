"""Composes a leader icon in the style of the community civ icons: a cut-out figure on a sunburst disc,
the head allowed to rise above the ring.

Usage (from the repo root):  python3 tools/civart/compose_leader_icon.py tools/civart/tikal/civart.json

Reads the "leader_icon" block of the civ config:
  "leader_icon": {
    "figure": "src/leader_cutout.png",   transparent PNG (or flat #00FF00 background, keyed out)
    "out": "src/leader_icon.png",        full atlas cell, used as a "unit" cell in the atlas
    "width": 0.95,                       figure width relative to the disc (optional)
    "rise": 0.07,                        how far the top of the figure rises above the disc, share of the cell (optional)
    "center": 0.5                        horizontal position of the figure's centre in its own bounding box (optional)
  }
The disc runs from a light tint of colors.icon in the middle to colors.background at the edge, with rays.
Requires Pillow.
"""
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_civ_art import DISC, MASTER, circle_mask, ring  # noqa: E402

REPO_ROOT = Path(__file__).resolve().parents[2]


def load_figure(path):
	image = Image.open(path).convert("RGBA")
	r, g, b, a = image.split()
	if a.getextrema()[0] == 255:
		# No transparency: key out a flat green background and remove the green fringe.
		px = image.load()
		for y in range(image.height):
			for x in range(image.width):
				pr, pg, pb, _ = px[x, y]
				excess = pg - max(pr, pb)
				if excess > 60:
					px[x, y] = (pr, pg, pb, 0)
				elif excess > 0:
					px[x, y] = (pr, max(pr, pb), pb, 255 - min(255, excess * 4))
		image.putalpha(image.split()[3].filter(ImageFilter.MinFilter(3)))
	return image.crop(image.split()[3].point(lambda v: 255 if v > 24 else 0).getbbox())


def mix(a, b, t):
	return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def sunburst(size, diameter, colors):
	light = mix(tuple(round(c * 255) for c in colors["icon"]), (255, 255, 255), 0.45)
	dark = tuple(round(c * 255) for c in colors["background"])
	radial = Image.radial_gradient("L").resize((diameter, diameter), Image.BICUBIC)
	disc = Image.new("RGB", (diameter, diameter), light)
	edge = Image.new("RGB", (diameter, diameter), dark)
	# radial_gradient: 0 in the middle, 255 at the corners; reach the edge colour at the rim.
	disc = Image.composite(edge, disc, radial.point(lambda v: min(255, round((v / 181) ** 1.3 * 255))))
	rays = Image.new("L", (diameter, diameter), 0)
	draw = ImageDraw.Draw(rays)
	c = diameter / 2
	count = 18
	for i in range(count):
		a0 = 2 * math.pi * i / count
		a1 = a0 + math.pi / count
		draw.polygon([(c, c), (c + diameter * math.cos(a0), c + diameter * math.sin(a0)), (c + diameter * math.cos(a1), c + diameter * math.sin(a1))], fill=255)
	rays = rays.filter(ImageFilter.GaussianBlur(diameter / 300))
	bright = Image.blend(disc, Image.new("RGB", disc.size, (255, 255, 255)), 0.16)
	disc = Image.composite(bright, disc, rays.point(lambda v: v * 150 // 255))
	layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
	layer.paste(disc, ((size - diameter) // 2, (size - diameter) // 2))
	layer.putalpha(circle_mask(size, diameter))
	return layer


def compose(config_path):
	config_path = Path(config_path).resolve()
	config = json.loads(config_path.read_text(encoding="utf-8"))
	base = config_path.parent
	opts = config["leader_icon"]
	diameter = round(MASTER * DISC)
	top = (MASTER - diameter) // 2

	figure = load_figure(base / opts["figure"])
	scale = diameter * opts.get("width", 0.95) / figure.width
	rise = round(MASTER * opts.get("rise", 0.07))
	if (figure.height * scale) < diameter + rise:
		scale = (diameter + rise) / figure.height
	figure = figure.resize((round(figure.width * scale), round(figure.height * scale)), Image.LANCZOS)
	x = round(MASTER / 2 - figure.width * opts.get("center", 0.5))
	y = top - rise
	layer = Image.new("RGBA", (MASTER, MASTER), (0, 0, 0, 0))
	layer.paste(figure, (x, y))  # the layer is empty, so a plain paste keeps the figure's alpha

	inside = circle_mask(MASTER, diameter - round(diameter * 0.04))
	above = Image.new("L", (MASTER, MASTER), 0)
	ImageDraw.Draw(above).rectangle((0, 0, MASTER, MASTER // 2), fill=255)
	fig_alpha = layer.split()[3]
	inner = layer.copy()
	inner.putalpha(ImageChops.multiply(fig_alpha, inside))
	outer = layer.copy()
	outer.putalpha(ImageChops.multiply(fig_alpha, ImageChops.multiply(above, ImageChops.invert(inside))))

	cell = sunburst(MASTER, diameter, config["colors"])
	cell.alpha_composite(inner)
	# Dark rim inside the disc, as on the other leader icons.
	vignette = Image.radial_gradient("L").resize((diameter, diameter), Image.BICUBIC).point(lambda v: max(0, v - 150) * 255 // 105 * 90 // 255)
	dark = Image.new("RGBA", (MASTER, MASTER), (0, 0, 0, 0))
	dark_alpha = Image.new("L", (MASTER, MASTER), 0)
	dark_alpha.paste(vignette, (top, top))
	dark.putalpha(ImageChops.multiply(dark_alpha, circle_mask(MASTER, diameter)))
	cell.alpha_composite(dark)
	cell.alpha_composite(ring(MASTER, diameter, round(diameter * 0.02), (25, 25, 25), 220))
	shadow = Image.new("RGBA", (MASTER, MASTER), (0, 0, 0, 0))
	shadow.putalpha(outer.split()[3].filter(ImageFilter.GaussianBlur(MASTER / 150)).point(lambda v: v * 120 // 255))
	cell.alpha_composite(shadow, (0, MASTER // 256))
	cell.alpha_composite(outer)

	out = base / opts["out"]
	cell.save(out)
	print(out.relative_to(REPO_ROOT))


if __name__ == "__main__":
	if len(sys.argv) != 2:
		sys.exit(__doc__)
	compose(sys.argv[1])
