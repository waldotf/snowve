"""Draws the Paraguay emblem: the Star of May inside a wreath, as on the national coat of arms, white on transparent.

Usage (from the repo root):  python3 tools/civart/paraguay/draw_emblem.py
Writes tools/civart/paraguay/src/emblem.png (1024x1024). Requires Pillow.
"""
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

SIZE = 1024
SCALE = 2              # drawn at 2x, then scaled down
OUT = Path(__file__).resolve().parent / "src" / "emblem.png"


def leaf(length, width):
	"""A pointed leaf along the x axis, base at the left edge."""
	image = Image.new("L", (length, width), 0)
	points = []
	for i in range(41):
		t = i / 40
		points.append((t * length, width / 2 - math.sin(math.pi * t) ** 0.8 * width / 2))
	for i in range(40, -1, -1):
		t = i / 40
		points.append((t * length, width / 2 + math.sin(math.pi * t) ** 0.8 * width / 2))
	ImageDraw.Draw(image).polygon(points, fill=255)
	return image


def paste_rotated(canvas, shape, x, y, degrees):
	"""Pastes shape rotated by degrees (counter-clockwise) with its left middle at (x, y)."""
	pad = Image.new("L", (shape.width * 2, shape.width * 2), 0)
	pad.paste(shape, (shape.width, shape.width - shape.height // 2))
	pad = pad.rotate(degrees, resample=Image.BICUBIC, center=(shape.width, shape.width))
	layer = Image.new("L", canvas.size, 0)
	layer.paste(pad, (round(x) - shape.width, round(y) - shape.width))
	return ImageChops.lighter(canvas, layer)


def branch(canvas, cx, cy, radius, start, end, side):
	"""One branch of the wreath from angle start to end (degrees, counter-clockwise from +x, y up)."""
	draw = ImageDraw.Draw(canvas)
	stem = 9 * SCALE
	steps = 7
	box = [cx - radius, cy - radius, cx + radius, cy + radius]
	# PIL angles run clockwise from +x with y down.
	a0, a1 = sorted((-start, -end))
	draw.arc(box, a0, a1, fill=255, width=stem)
	big = leaf(118 * SCALE, 46 * SCALE)
	for i in range(steps):
		t = (i + 0.5) / steps
		angle = math.radians(start + (end - start) * t)
		x = cx + radius * math.cos(angle)
		y = cy - radius * math.sin(angle)
		# Direction of growth along the arc, towards the tip of the branch.
		tangent = math.degrees(angle) + 90 * side
		scale = 1 - 0.28 * t
		shape = big.resize((max(1, round(big.width * scale)), max(1, round(big.height * scale))), Image.LANCZOS)
		canvas = paste_rotated(canvas, shape, x, y, tangent + 38 * side)
		canvas = paste_rotated(canvas, shape, x, y, tangent - 30 * side)
	# Leaf at the tip.
	angle = math.radians(end)
	x = cx + radius * math.cos(angle)
	y = cy - radius * math.sin(angle)
	shape = big.resize((round(big.width * 0.7), round(big.height * 0.7)), Image.LANCZOS)
	return paste_rotated(canvas, shape, x, y, math.degrees(angle) + 90 * side)


def star(canvas, cx, cy):
	"""The five-pointed Star of May, one point up."""
	outer = 250 * SCALE
	inner = outer * 0.382
	points = []
	for i in range(10):
		radius = outer if i % 2 == 0 else inner
		angle = math.radians(90 + 36 * i)
		points.append((cx + radius * math.cos(angle), cy - radius * math.sin(angle)))
	ImageDraw.Draw(canvas).polygon(points, fill=255)


def main():
	size = SIZE * SCALE
	canvas = Image.new("L", (size, size), 0)
	cx, cy, radius = size / 2, size / 2, 400 * SCALE
	canvas = branch(canvas, cx, cy, radius, 262, 112, -1)    # left branch, growing up
	canvas = branch(canvas, cx, cy, radius, 278, 428, 1)     # right branch, growing up
	star(canvas, cx, cy + 12 * SCALE)

	alpha = canvas.resize((SIZE, SIZE), Image.LANCZOS)
	image = Image.new("RGBA", (SIZE, SIZE), (255, 255, 255, 0))
	image.putalpha(alpha)
	OUT.parent.mkdir(parents=True, exist_ok=True)
	image.save(OUT)
	print(OUT)


if __name__ == "__main__":
	main()
