"""Draws the Sim City art sources (src/*.png, src/scene.jpg): simple shapes, plus the leader art from src/cirria.png.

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


def cirria_head():
	# The cat from src/cirria.png, cut out along the outline of the head and ears.
	cat = Image.open(OUT / "cirria.png").convert("RGBA")
	outline = [(172, 150), (205, 122), (250, 145), (305, 195), (400, 190), (475, 190), (560, 125), (625, 95), (650, 120), (625, 195), (590, 270), (600, 400), (585, 500), (540, 570), (470, 620), (380, 625), (290, 590), (215, 520), (165, 430), (150, 340), (175, 280)]
	mask = Image.new("L", cat.size, 0)
	ImageDraw.Draw(mask).polygon(outline, fill=255)
	cat.putalpha(mask.filter(ImageFilter.GaussianBlur(5)))
	return cat


def cirria_portrait():
	# Leader icon: the face fills the round icon.
	Image.open(OUT / "cirria.png").convert("RGB").crop((76, 25, 716, 665)).save(OUT / "leader.png")


def cirria_diplo():
	# Leader screen: the photo in the middle on its own wall (the cat-free top strip), sides fading to dark.
	cat = Image.open(OUT / "cirria.png").convert("RGB")
	wall = cat.crop((0, 0, 716, 90)).resize((1600, 900), Image.BICUBIC).filter(ImageFilter.GaussianBlur(40))
	size = round(cat.width * 900 / cat.height)
	photo = cat.resize((size, 900), Image.LANCZOS)
	feather = Image.new("L", (size, 900), 255)
	d = ImageDraw.Draw(feather)
	for i in range(120):
		d.line([(i, 0), (i, 900)], fill=i * 255 // 120)
		d.line([(size - 1 - i, 0), (size - 1 - i, 900)], fill=i * 255 // 120)
	left = (1600 - size) // 2
	wall.paste(photo, (left, 0), feather)
	shade = Image.new("L", (1600, 900), 0)
	d = ImageDraw.Draw(shade)
	for x in range(left + 140):
		alpha = 235 * (left + 140 - x) // (left + 140)
		d.line([(x, 0), (x, 900)], fill=alpha)
		d.line([(1599 - x, 0), (1599 - x, 900)], fill=alpha)
	wall.paste((8, 8, 12), (0, 0), shade)
	wall.save(OUT / "diplo.png")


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
	# Cirria in a space helmet on the launch blueprint, the rocket rising behind.
	img, d = blueprint(S)
	rocket(d, 790, 40, 560, (240, 240, 245, 255), (210, 50, 50, 255), BLUE + (255,))
	d.polygon([(745, 610), (835, 610), (790, 780)], fill=YELLOW + (255,))
	head = cirria_head().crop((130, 80, 670, 640)).resize((610, 633), Image.LANCZOS)
	img.alpha_composite(head, (120, 300))
	glass = Image.new("RGBA", (S, S), (0, 0, 0, 0))
	g = ImageDraw.Draw(glass)
	g.ellipse([65, 225, 790, 985], fill=(190, 225, 255, 38), outline=WHITE + (255,), width=24)
	g.arc([130, 290, 720, 920], 195, 250, fill=WHITE + (170,), width=20)
	img.alpha_composite(glass)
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
	cirria_portrait()
	cirria_diplo()
	founder()
	rocket_scientists()
	scene()
