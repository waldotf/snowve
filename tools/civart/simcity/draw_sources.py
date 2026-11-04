"""Draws the original Sim City art sources (src/*.png, src/scene.jpg) from simple shapes.

Run from the repository root: python tools/civart/simcity/draw_sources.py
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

S = 1024
OUT = Path(__file__).parent / "src"
BLUE = (30, 90, 168)
DARK = (14, 42, 86)
YELLOW = (242, 194, 48)
WHITE = (255, 255, 255)


def skyline(draw, base, scale, fill, seed=3, x0=0, x1=S):
	rng = random.Random(seed)
	x = x0
	while x < x1:
		w = rng.randint(50, 110) * scale
		h = rng.randint(140, 420) * scale
		draw.rectangle([x, base - h, x + w - 6 * scale, base], fill=fill)
		x += w


def rocket(draw, cx, top, length, body, accent, window):
	w = length * 0.22
	nose = length * 0.28
	draw.polygon([(cx, top), (cx - w / 2, top + nose), (cx + w / 2, top + nose)], fill=accent)
	draw.rectangle([cx - w / 2, top + nose, cx + w / 2, top + length], fill=body)
	fin = length * 0.22
	draw.polygon([(cx - w / 2, top + length - fin), (cx - w * 1.05, top + length + fin * 0.25), (cx - w / 2, top + length)], fill=accent)
	draw.polygon([(cx + w / 2, top + length - fin), (cx + w * 1.05, top + length + fin * 0.25), (cx + w / 2, top + length)], fill=accent)
	r = w * 0.26
	cy = top + nose + length * 0.2
	draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=window)


def emblem():
	# White silhouette on transparency: three towers and a rocket rising between them.
	img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	white = WHITE + (255,)
	base = 860
	for x, w, h in [(170, 150, 380), (340, 120, 250), (560, 120, 300), (700, 160, 450)]:
		d.rectangle([x, base - h, x + w, base], fill=white)
	d.rectangle([150, base, 874, base + 40], fill=white)
	rocket(d, 512, 110, 520, white, white, (0, 0, 0, 0))
	# Exhaust flame.
	d.polygon([(470, 630), (554, 630), (512, 760)], fill=white)
	img.save(OUT / "emblem.png")


def blueprint(size, grid=64):
	img = Image.new("RGBA", (size, size), BLUE + (255,))
	d = ImageDraw.Draw(img)
	for i in range(0, size, grid):
		d.line([(i, 0), (i, size)], fill=(80, 135, 205, 255), width=3)
		d.line([(0, i), (size, i)], fill=(80, 135, 205, 255), width=3)
	return img, d


def mayor():
	img, d = blueprint(S)
	skyline(d, 1024, 1, (22, 66, 128, 255), seed=7)
	skin = (232, 186, 150, 255)
	suit = (40, 44, 58, 255)
	# Shoulders and suit.
	d.ellipse([170, 700, 854, 1300], fill=suit)
	d.polygon([(450, 700), (574, 700), (512, 880)], fill=WHITE + (255,))
	d.polygon([(495, 720), (529, 720), (540, 860), (512, 900), (484, 860)], fill=(190, 30, 40, 255))
	# Sash of office.
	d.polygon([(250, 790), (330, 760), (720, 1024), (620, 1024)], fill=YELLOW + (255,))
	# Neck and head.
	d.rectangle([450, 600, 574, 720], fill=skin)
	d.ellipse([352, 330, 672, 690], fill=skin)
	d.ellipse([430, 480, 470, 520], fill=(40, 40, 40, 255))
	d.ellipse([554, 480, 594, 520], fill=(40, 40, 40, 255))
	d.arc([440, 540, 584, 640], 20, 160, fill=(120, 60, 50, 255), width=10)
	# Hard hat.
	d.chord([330, 250, 694, 560], 180, 360, fill=YELLOW + (255,))
	d.rectangle([300, 395, 724, 435], fill=(220, 168, 30, 255))
	d.rectangle([497, 260, 527, 400], fill=(220, 168, 30, 255))
	# Rolled plan under the arm.
	d.rounded_rectangle([640, 760, 900, 830], radius=35, fill=(225, 235, 250, 255))
	d.ellipse([870, 760, 940, 830], fill=(180, 200, 230, 255))
	img.save(OUT / "mayor.png")


def founder():
	img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	# Ground plot with a zoning grid.
	d.polygon([(110, 760), (512, 600), (914, 760), (512, 920)], fill=(120, 170, 80, 255))
	for t in (0.25, 0.5, 0.75):
		a = (110 + (512 - 110) * t, 760 - 160 * t)
		b = (512 + (914 - 512) * t, 920 - 160 * t)
		d.line([a, b], fill=(250, 250, 250, 255), width=6)
		a = (512 - (512 - 110) * t, 600 + 160 * t)
		b = (914 - (914 - 512) * t, 760 + 160 * t)
		d.line([a, b], fill=(250, 250, 250, 255), width=6)
	# Surveyor stake with flag.
	d.rectangle([490, 180, 534, 780], fill=(150, 100, 55, 255))
	d.polygon([(490, 780), (534, 780), (512, 840)], fill=(150, 100, 55, 255))
	d.polygon([(534, 190), (820, 270), (534, 350)], fill=YELLOW + (255,))
	d.polygon([(534, 230), (720, 270), (534, 310)], fill=BLUE + (255,))
	img.save(OUT / "founder.png")


def rocket_scientists():
	img, d = blueprint(S)
	d.ellipse([212, 212, 812, 812], outline=WHITE + (255,), width=10)
	d.line([(150, 512), (874, 512)], fill=(200, 220, 245, 255), width=4)
	d.line([(512, 150), (512, 874)], fill=(200, 220, 245, 255), width=4)
	rocket(d, 512, 150, 600, (240, 240, 245, 255), (210, 50, 50, 255), BLUE + (255,))
	d.polygon([(460, 750), (564, 750), (512, 900)], fill=YELLOW + (255,))
	img.save(OUT / "rocket.png")


def scene():
	w, h = 1024, 768
	img = Image.new("RGB", (w, h))
	d = ImageDraw.Draw(img)
	for y in range(h):
		t = y / h
		top, bottom = (16, 24, 70), (250, 150, 80)
		d.line([(0, y), (w, y)], fill=tuple(round(a + (b - a) * t) for a, b in zip(top, bottom)))
	rng = random.Random(11)
	for _ in range(120):
		x, y = rng.randrange(w), rng.randrange(h // 2)
		d.point((x, y), fill=(255, 255, 230))
	# Rocket trail rising from behind the skyline.
	trail = Image.new("L", (w, h), 0)
	ImageDraw.Draw(trail).polygon([(700, 560), (740, 560), (735, 180), (705, 180)], fill=200)
	img.paste((255, 235, 200), mask=trail.filter(ImageFilter.GaussianBlur(14)))
	rd = ImageDraw.Draw(img)
	rocket(rd, 720, 70, 120, (240, 240, 245), (210, 50, 50), BLUE)
	skyline(rd, 768, 0.9, (20, 28, 52), seed=5)
	rng = random.Random(2)
	for _ in range(260):
		x, y = rng.randrange(w), rng.randrange(420, 760)
		if img.getpixel((x, y)) == (20, 28, 52):
			rd.rectangle([x, y, x + 6, y + 8], fill=(255, 214, 120))
	img.save(OUT / "scene.jpg", quality=92)


if __name__ == "__main__":
	OUT.mkdir(exist_ok=True)
	emblem()
	mayor()
	founder()
	rocket_scientists()
	scene()
