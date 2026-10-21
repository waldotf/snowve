"""Draws the Oregon emblem: a covered wagon of the Oregon Trail, white on transparent.

Usage (from the repo root):  python3 tools/civart/oregon/draw_emblem.py
Writes tools/civart/oregon/src/emblem.png (1024x1024). Requires Pillow.
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 1024
SCALE = 2              # drawn at 2x, then scaled down
OUT = Path(__file__).resolve().parent / "src" / "emblem.png"


def s(*values):
	return [v * SCALE for v in values]


def bezier(p0, p1, p2, steps=40):
	"""Points of a quadratic Bezier curve from p0 to p2 with control point p1."""
	points = []
	for i in range(steps + 1):
		t = i / steps
		x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t ** 2 * p2[0]
		y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t ** 2 * p2[1]
		points.append((x * SCALE, y * SCALE))
	return points


def wheel(draw, cx, cy, radius):
	rim = 24
	draw.ellipse(s(cx - radius, cy - radius, cx + radius, cy + radius), fill=255)
	inner = radius - rim
	draw.ellipse(s(cx - inner, cy - inner, cx + inner, cy + inner), fill=0)
	for i in range(4):
		angle = math.pi * i / 4
		dx, dy = math.cos(angle) * inner, math.sin(angle) * inner
		draw.line(s(cx - dx, cy - dy, cx + dx, cy + dy), fill=255, width=18 * SCALE)
	hub = 30
	draw.ellipse(s(cx - hub, cy - hub, cx + hub, cy + hub), fill=255)


def main():
	image = Image.new("L", (SIZE * SCALE, SIZE * SCALE), 0)
	draw = ImageDraw.Draw(image)

	# Canvas bonnet: flared front and back, arched top.
	top = bezier((200, 330), (512, 150), (824, 330))
	bonnet = [(250 * SCALE, 575 * SCALE)] + bezier((250, 575), (240, 430), (200, 330))[1:] + top[1:] \
		+ bezier((824, 330), (784, 430), (774, 575))[1:]
	draw.polygon(bonnet, fill=255)
	# The hoops under the canvas show as thin gaps.
	for x, bend in ((390, -10), (512, 0), (634, 10)):
		draw.line(bezier((x + bend, 262 if x == 512 else 278), (x, 420), (x, 575)), fill=0, width=12 * SCALE)

	# Wagon box below the canvas, with a gap.
	draw.rectangle(s(215, 595, 809, 680), fill=255)
	# Tongue to the front (left).
	draw.line(s(225, 650, 70, 735), fill=255, width=20 * SCALE)

	wheel(draw, 330, 745, 115)
	wheel(draw, 700, 745, 115)

	image = image.resize((SIZE, SIZE), Image.LANCZOS)
	white = Image.new("RGBA", (SIZE, SIZE), (255, 255, 255, 0))
	white.putalpha(image)
	OUT.parent.mkdir(parents=True, exist_ok=True)
	white.save(OUT)


if __name__ == "__main__":
	main()
