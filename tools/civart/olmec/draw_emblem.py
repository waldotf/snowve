"""Draws the Olmec emblem: a jaguar paw inside a sun with twelve rays ("Jaguar Sun"), white on transparent.

Usage (from the repo root):  python3 tools/civart/olmec/draw_emblem.py
Writes tools/civart/olmec/src/emblem.png (1024x1024). Requires Pillow.
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 1024
SCALE = 2              # drawn at 2x, then scaled down
OUT = Path(__file__).resolve().parent / "src" / "emblem.png"


def ellipse(draw, cx, cy, rx, ry, fill, angle=0):
	"""An ellipse centered at (cx, cy), rotated by angle degrees, as a polygon."""
	points = []
	a = math.radians(angle)
	for i in range(120):
		t = 2 * math.pi * i / 120
		x, y = rx * math.cos(t), ry * math.sin(t)
		points.append((cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a)))
	draw.polygon(points, fill=fill)


def main():
	size = SIZE * SCALE
	c = size / 2
	image = Image.new("L", (size, size), 0)
	draw = ImageDraw.Draw(image)

	# Twelve rays.
	r_in, r_out, half = 0.33 * size, 0.49 * size, math.radians(9)
	for i in range(12):
		a = math.radians(i * 30 + 15)
		draw.polygon([
			(c + r_in * math.cos(a - half), c + r_in * math.sin(a - half)),
			(c + r_out * math.cos(a), c + r_out * math.sin(a)),
			(c + r_in * math.cos(a + half), c + r_in * math.sin(a + half))], fill=255)

	# Sun disc with a ring cut out, then the paw cut out of the inner disc.
	ellipse(draw, c, c, 0.36 * size, 0.36 * size, 255)
	ellipse(draw, c, c, 0.315 * size, 0.315 * size, 0)
	ellipse(draw, c, c, 0.285 * size, 0.285 * size, 255)

	# Paw: a main pad and four toes, slightly fanned.
	pad_y = c + 0.07 * size
	ellipse(draw, c, pad_y, 0.13 * size, 0.105 * size, 0)
	ellipse(draw, c - 0.07 * size, pad_y + 0.07 * size, 0.06 * size, 0.05 * size, 0)
	ellipse(draw, c + 0.07 * size, pad_y + 0.07 * size, 0.06 * size, 0.05 * size, 0)
	for dx, dy, angle in ((-0.165, -0.06, -30), (-0.06, -0.135, -10), (0.06, -0.135, 10), (0.165, -0.06, 30)):
		ellipse(draw, c + dx * size, c + dy * size, 0.047 * size, 0.064 * size, 0, angle)

	alpha = image.resize((SIZE, SIZE), Image.LANCZOS)
	out = Image.new("RGBA", (SIZE, SIZE), (255, 255, 255, 0))
	out.putalpha(alpha)
	OUT.parent.mkdir(parents=True, exist_ok=True)
	out.save(OUT)
	print(OUT)


if __name__ == "__main__":
	main()
