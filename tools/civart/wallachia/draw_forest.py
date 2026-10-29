"""Draws the Forest of the Impaled icon: sharpened stakes against a red evening sky with a crescent moon.

Usage (from the repo root):  python3 tools/civart/wallachia/draw_forest.py
Writes tools/civart/wallachia/src/impaled_forest.png (1024x1024), the source of the atlas cell (a "portrait" cell
in civart.json, cut to a circle by build_civ_art.py). Requires Pillow.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024
SCALE = 2              # drawn at 2x, then scaled down
OUT = Path(__file__).resolve().parent / "src" / "impaled_forest.png"

SKY = [(0.0, (22, 26, 58)), (0.45, (70, 34, 60)), (0.72, (190, 70, 38)), (0.86, (238, 140, 60)), (1.0, (250, 190, 100))]
STAKE = (28, 16, 12)
GROUND = (20, 12, 10)

# x of the stake's centre, its top (y), its width; drawn back to front.
STAKES = [
	(150, 330, 48), (270, 250, 56), (390, 300, 50), (512, 170, 64), (634, 230, 58),
	(754, 290, 52), (874, 210, 56),
]


def lerp(a, b, t):
	return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def sky_color(t):
	for (t0, c0), (t1, c1) in zip(SKY, SKY[1:]):
		if t <= t1:
			return lerp(c0, c1, (t - t0) / (t1 - t0))
	return SKY[-1][1]


def main():
	size = SIZE * SCALE
	image = Image.new("RGB", (size, size))
	draw = ImageDraw.Draw(image)
	horizon = 0.78 * size
	for y in range(size):
		draw.line([(0, y), (size, y)], fill=sky_color(min(1.0, y / horizon)))

	# Glow on the horizon behind the stakes.
	glow = Image.new("L", (size, size), 0)
	ImageDraw.Draw(glow).ellipse([0.15 * size, 0.55 * size, 0.85 * size, 1.05 * size], fill=120)
	glow = glow.filter(ImageFilter.GaussianBlur(120 * SCALE))
	image.paste(Image.new("RGB", (size, size), (255, 170, 80)), (0, 0), glow)

	# Crescent moon.
	moon = Image.new("L", (size, size), 0)
	md = ImageDraw.Draw(moon)
	cx, cy, r = 0.26 * size, 0.2 * size, 0.075 * size
	md.ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
	md.ellipse([cx - r + 0.4 * r, cy - r - 0.15 * r, cx + r + 0.4 * r, cy + r - 0.15 * r], fill=0)
	image.paste(Image.new("RGB", (size, size), (245, 225, 180)), (0, 0), moon)

	draw = ImageDraw.Draw(image)
	# Ground: a low dark hill across the bottom.
	draw.polygon([(0, 0.8 * size), (0.3 * size, 0.76 * size), (0.65 * size, 0.79 * size), (size, 0.75 * size),
		(size, size), (0, size)], fill=GROUND)

	for x, top, width in STAKES:
		x, top, width = x * SCALE, top * SCALE, width * SCALE
		point = width * 1.6
		base = 0.9 * size
		draw.polygon([(x - width / 2, base), (x - width / 2, top + point), (x, top), (x + width / 2, top + point),
			(x + width / 2, base)], fill=STAKE)
		# A thin lit edge on the right, from the evening light.
		draw.line([(x + width / 2 - 2 * SCALE, top + point), (x + width / 2 - 2 * SCALE, base)], fill=(90, 40, 22),
			width=3 * SCALE)

	OUT.parent.mkdir(parents=True, exist_ok=True)
	image.resize((SIZE, SIZE), Image.LANCZOS).save(OUT)


if __name__ == "__main__":
	main()
