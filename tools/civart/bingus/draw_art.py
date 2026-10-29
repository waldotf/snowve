"""Builds the Bingus art sources from two frames of the Bingus GIF (see SOURCES.md).

Usage (from the repo root):  python3 tools/civart/bingus/draw_art.py
Reads src/gif_sit.png (Bingus sitting) and src/gif_tpose.png (Bingus standing with spread arms), cuts the cat out of
the white background and writes src/: emblem.png (the standing pose as a white shape on transparent), portrait.png,
worker.png, colosseum.png (1024x1024) and dawn.png (2048x1536). The backgrounds are drawn. Requires Pillow.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SRC = Path(__file__).resolve().parent / "src"


def lerp(a, b, t):
	return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def cutout(name, scale=4):
	"""The cat of a GIF frame on transparent, scaled up and cropped to its shape."""
	image = Image.open(SRC / name).convert("RGB")
	image = image.resize((image.width * scale, image.height * scale), Image.LANCZOS)
	r, g, b = image.split()
	# The background is near white: every pixel whose darkest channel is clearly below white belongs to the cat.
	mask = ImageChops.invert(ImageChops.darker(ImageChops.darker(r, g), b)).point(lambda v: 255 if v > 28 else 0)
	mask = mask.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))
	holes = mask.copy()
	ImageDraw.floodfill(holes, (0, 0), 128)
	mask = holes.point(lambda v: 0 if v == 128 else 255)
	# Shrink the edge a little so no white seam is left, then soften it.
	mask = mask.filter(ImageFilter.MinFilter(9)).filter(ImageFilter.GaussianBlur(2.5)).point(lambda v: max(0, min(255, (v - 100) * 255 // 80)))
	image = image.filter(ImageFilter.SMOOTH_MORE).convert("RGBA")
	image.putalpha(mask)
	return image.crop(mask.getbbox())


def fit(image, height):
	return image.resize((round(image.width * height / image.height), height), Image.LANCZOS)


def place(target, cat, x, y, shadow=True):
	"""Pastes the cat with its top left corner at x, y and a soft shadow below it."""
	if shadow:
		shade = Image.new("RGBA", cat.size, (40, 20, 30, 0))
		shade.putalpha(cat.split()[3].point(lambda v: v * 110 // 255).filter(ImageFilter.GaussianBlur(cat.height / 60)))
		target.alpha_composite(shade, (x + cat.height // 80, y + cat.height // 50))
	target.alpha_composite(cat, (x, y))


def background(size, top, bottom):
	grad = Image.linear_gradient("L").resize(size, Image.BICUBIC)
	return Image.composite(Image.new("RGBA", size, bottom + (255,)), Image.new("RGBA", size, top + (255,)), grad)


def glow(image, x, y, radius, color, alpha):
	mask = Image.new("L", image.size, 0)
	ImageDraw.Draw(mask).ellipse([x - radius, y - radius, x + radius, y + radius], fill=alpha)
	layer = Image.new("RGBA", image.size, color + (0,))
	layer.putalpha(mask.filter(ImageFilter.GaussianBlur(radius / 2)))
	image.alpha_composite(layer)


def emblem_mask(height):
	return fit(cutout("gif_tpose.png"), height).split()[3].point(lambda v: 255 if v > 127 else 0).filter(ImageFilter.GaussianBlur(1))


def emblem():
	mask = emblem_mask(960)
	image = Image.new("RGBA", (1024, 1024), (255, 255, 255, 0))
	white = Image.new("RGBA", mask.size, (255, 255, 255, 0))
	white.putalpha(mask)
	image.alpha_composite(white, ((1024 - mask.width) // 2, (1024 - mask.height) // 2))
	return image


def portrait():
	image = background((1024, 1024), (120, 60, 110), (60, 24, 58))
	glow(image, 470, 420, 420, (255, 200, 170), 150)
	cat = fit(cutout("gif_sit.png"), 860)
	place(image, cat, (1024 - cat.width) // 2 + 30, 90)
	return image


def worker():
	image = background((1024, 1024), (150, 196, 230), (236, 222, 186))
	field = Image.new("L", (1024, 1024), 0)
	ImageDraw.Draw(field).rectangle([0, 640, 1024, 1024], fill=255)
	layer = background((1024, 1024), (150, 112, 70), (104, 74, 46))
	layer.putalpha(field)
	image.alpha_composite(layer)
	draw = ImageDraw.Draw(image)
	for i in range(-6, 14):
		draw.line([(512 + i * 30, 640), (512 + i * 150, 1024)], fill=(90, 62, 38, 255), width=8)
	# A shovel stuck in the field next to Bingus.
	draw.line([(820, 300), (900, 860)], fill=(120, 80, 44, 255), width=26)
	draw.polygon([(855, 800), (950, 780), (975, 940), (905, 975)], fill=(150, 156, 166, 255))
	cat = fit(cutout("gif_tpose.png"), 860)
	place(image, cat, (1024 - cat.width) // 2 - 40, 110)
	return image


def colosseum_shape(image, cx, base, width, height, color, shade, arch, rows=3):
	"""A front view of a round arena: stacked rows of arches."""
	draw = ImageDraw.Draw(image)
	row_h = height / rows
	for r in range(rows):
		y1 = base - r * row_h
		y0 = y1 - row_h
		w = width * (1 - r * 0.06)
		draw.rectangle([cx - w / 2, y0, cx + w / 2, y1], fill=lerp(color, shade, r * 0.15) + (255,))
		draw.line([(cx - w / 2, y0), (cx + w / 2, y0)], fill=shade + (255,), width=max(2, round(row_h / 14)))
		count = 9 - r
		step = w / count
		for i in range(count):
			ax = cx - w / 2 + step * (i + 0.5)
			aw, ah = step * 0.52, row_h * 0.62
			draw.rectangle([ax - aw / 2, y1 - ah, ax + aw / 2, y1 - row_h * 0.06], fill=arch + (255,))
			draw.ellipse([ax - aw / 2, y1 - ah - aw / 2, ax + aw / 2, y1 - ah + aw / 2], fill=arch + (255,))
	top = base - height
	w = width * (1 - rows * 0.06)
	draw.rectangle([cx - w / 2, top - row_h * 0.3, cx + w / 2, top], fill=lerp(color, shade, 0.5) + (255,))


def colosseum():
	image = background((1024, 1024), (255, 190, 150), (200, 120, 150))
	glow(image, 512, 420, 300, (255, 240, 200), 200)
	ground = Image.new("L", (1024, 1024), 0)
	ImageDraw.Draw(ground).rectangle([0, 820, 1024, 1024], fill=255)
	layer = background((1024, 1024), (196, 160, 120), (150, 112, 86))
	layer.putalpha(ground)
	image.alpha_composite(layer)
	colosseum_shape(image, 512, 860, 900, 560, (236, 184, 170), (176, 116, 112), (96, 52, 64))
	# A banner with Bingus over the arena.
	draw = ImageDraw.Draw(image)
	draw.line([(512, 90), (512, 330)], fill=(90, 60, 50, 255), width=10)
	draw.polygon([(512, 100), (740, 120), (730, 300), (512, 290)], fill=(110, 40, 90, 255))
	mask = emblem_mask(170)
	mark = Image.new("RGBA", mask.size, (250, 210, 210, 0))
	mark.putalpha(mask)
	image.alpha_composite(mark, (622 - mask.width // 2, 115))
	return image


def dawn():
	w, h = 2048, 1536
	image = background((w, h), (250, 168, 120), (126, 70, 120))
	glow(image, 560, 760, 380, (255, 236, 170), 255)
	# Distant hills with an arena and pyramids.
	draw = ImageDraw.Draw(image)
	draw.polygon([(0, 900)] + [(x, 880 - 60 * math.sin(x / 260) - 30 * math.sin(x / 90)) for x in range(0, w + 1, 16)] + [(w, 900), (w, h), (0, h)],
		fill=(150, 92, 112, 255))
	for px, pw in ((260, 260), (470, 180)):
		draw.polygon([(px - pw / 2, 880), (px, 880 - pw * 0.7), (px + pw / 2, 880)], fill=(176, 108, 116, 255))
	colosseum_shape(image, 1000, 900, 420, 190, (196, 128, 130), (150, 90, 104), (110, 60, 86))
	# Green banks and the river, winding towards the front.
	draw.rectangle([0, 900, w, h], fill=(122, 150, 84, 255))
	left = [(700 - (y - 900) * 1.4 + 120 * math.sin((y - 900) / 90), y) for y in range(900, h + 1, 10)]
	right = [(780 + (y - 900) * 0.3 + 120 * math.sin((y - 900) / 90), y) for y in range(900, h + 1, 10)]
	river_mask = Image.new("L", (w, h), 0)
	ImageDraw.Draw(river_mask).polygon(left + list(reversed(right)), fill=255)
	water = background((w, h), (150, 196, 220), (60, 110, 170))
	water.putalpha(river_mask.filter(ImageFilter.GaussianBlur(3)))
	image.alpha_composite(water)
	rnd = random.Random(7)
	sparkle = Image.new("L", (w, h), 0)
	sd = ImageDraw.Draw(sparkle)
	for _ in range(160):
		y = rnd.uniform(920, h)
		t = (y - 900) / 90
		x = rnd.uniform(700 - (y - 900) * 1.4 + 120 * math.sin(t), 780 + (y - 900) * 0.3 + 120 * math.sin(t))
		sd.line([(x - 18, y), (x + 18, y)], fill=200, width=3)
	sparkle = ImageChops.multiply(sparkle, river_mask)
	layer = Image.new("RGBA", (w, h), (255, 255, 240, 0))
	layer.putalpha(sparkle.filter(ImageFilter.GaussianBlur(1)))
	image.alpha_composite(layer)
	# Bingus sitting in the grass by the river, with a soft shadow on the ground.
	cat = fit(cutout("gif_sit.png", scale=6), 1000)
	ground = Image.new("L", (w, h), 0)
	ImageDraw.Draw(ground).ellipse([1250, 1360, 1900, 1480], fill=150)
	dark = Image.new("RGBA", (w, h), (40, 50, 20, 0))
	dark.putalpha(ground.filter(ImageFilter.GaussianBlur(30)))
	image.alpha_composite(dark)
	place(image, cat, 1575 - cat.width // 2, 1440 - cat.height)
	return image


def main():
	emblem().save(SRC / "emblem.png")
	portrait().save(SRC / "portrait.png")
	worker().save(SRC / "worker.png")
	colosseum().save(SRC / "colosseum.png")
	dawn().convert("RGB").save(SRC / "dawn.png")


if __name__ == "__main__":
	main()
