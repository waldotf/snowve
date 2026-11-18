"""Draws the Sim City art sources (src/*.png, src/scene.jpg): simple shapes, plus the leader art from src/rowboat.png.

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


def rowboat_figure():
	# The white rowing pictogram from src/rowboat.png on transparency: the near-white, unsaturated
	# pixels (the nebula behind it is blue or cyan), cropped to the figure.
	art = Image.open(OUT / "rowboat.png").convert("RGB")
	px = art.load()
	mask = Image.new("L", art.size, 0)
	mp = mask.load()
	for y in range(art.height):
		for x in range(art.width):
			r, g, b = px[x, y]
			if min(r, g, b) > 200 and max(r, g, b) - min(r, g, b) < 40:
				mp[x, y] = 255
	# Opening drops the bright stars of the nebula (a few pixels); the figure's strokes are wider.
	mask = mask.filter(ImageFilter.MinFilter(7)).filter(ImageFilter.MaxFilter(7))
	mask = mask.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(1.5))
	fig = Image.new("RGBA", art.size, WHITE + (0,))
	fig.putalpha(mask)
	return fig.crop(mask.point(lambda v: 255 if v > 40 else 0).getbbox())


def rowboat_portrait():
	Image.open(OUT / "rowboat.png").convert("RGB").save(OUT / "leader.png")


def rowboat_diplo():
	art = Image.open(OUT / "rowboat.png").convert("RGB")
	art.thumbnail((900, 900), Image.LANCZOS)
	canvas = Image.new("RGB", (1600, 900), (0, 0, 8))
	canvas.paste(art, ((1600 - art.width) // 2, (900 - art.height) // 2))
	canvas.save(OUT / "diplo.png")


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
	# Rowboat in a space helmet on the launch blueprint, the rocket rising behind.
	img, d = blueprint(S)
	rocket(d, 790, 40, 560, (240, 240, 245, 255), (210, 50, 50, 255), BLUE + (255,))
	d.polygon([(745, 610), (835, 610), (790, 780)], fill=YELLOW + (255,))
	fig = rowboat_figure()
	scale = 560 / fig.width
	fig = fig.resize((560, round(fig.height * scale)), Image.LANCZOS)
	# Centred in the helmet glass (ellipse 65..790 x 225..985).
	img.alpha_composite(fig, ((65 + 790 - fig.width) // 2, (225 + 985 - fig.height) // 2 + 20))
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
	rowboat_portrait()
	rowboat_diplo()
	founder()
	rocket_scientists()
	scene()
