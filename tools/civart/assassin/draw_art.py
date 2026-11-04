"""Draws the Assassin's Creed art sources. Everything is painted here from shapes and noise, except the map flag's
hood (src/icons/hood.svg by Lorc, game-icons.net, CC BY 3.0); no art of the game series is used.

Usage (from the repo root):  python tools/civart/assassin/draw_art.py
                     then:   python tools/civart/build_civ_art.py tools/civart/assassin/civart.json

- src/emblem.png:   a dagger, point down, in a broken ring; civ emblem and alpha icon.
- src/hood.png:     the hood, white on transparent; the Assassin's map flag.
- src/leader.png:   head and shoulders of the hooded figure; leader cell.
- src/assassin.png: the hooded figure with a drawn blade; Assassin cell.
- src/temple.png:   a stone temple at dusk with mason's scaffolding; Stonemason's Temple cell.
- src/dawn.png:     Dawn of Man: the figure from behind on a rooftop, over a domed city at dusk.
- src/diplo.png:    leader screen: the figure facing the viewer under a stone arch, the city behind.

Requires Pillow and resvg-py.
"""
import io
import math
import random
from pathlib import Path

import resvg_py
from PIL import Image, ImageChops, ImageDraw, ImageFilter

BASE = Path(__file__).resolve().parent
SS = 2    # supersampling of the scenes


def noise(width, height, cell, seed):
	"""Smooth greyscale noise with features of about cell pixels."""
	w, h = max(2, width // cell + 2), max(2, height // cell + 2)
	return Image.frombytes("L", (w, h), random.Random(seed).randbytes(w * h)).resize((width, height), Image.BICUBIC)


def clouds(width, height, seed):
	"""Long soft streaks of cloud."""
	result = Image.new("L", (width, height), 128)
	for i, (cx, cy) in enumerate(((width // 3, height // 6), (width // 7, height // 14), (width // 14, height // 30))):
		w, h = max(2, width // cx + 2), max(2, height // cy + 2)
		layer = Image.frombytes("L", (w, h), random.Random(seed + i).randbytes(w * h)).resize((width, height), Image.BICUBIC)
		result = Image.blend(result, layer, (0.6, 0.35, 0.2)[i])
	return result.point(lambda v: max(0, min(255, (v - 128) * 2 + 128))).filter(ImageFilter.GaussianBlur(width / 400))


def gradient(width, height, stops):
	image = Image.new("RGB", (width, height))
	draw = ImageDraw.Draw(image)
	for y in range(height):
		t = y / max(1, height - 1)
		for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
			if t <= t1:
				u = (t - t0) / (t1 - t0)
				draw.line([(0, y), (width, y)], fill=tuple(round(a + (b - a) * u) for a, b in zip(c0, c1)))
				break
	return image


def smooth(points, closed=True, steps=14):
	"""Catmull-Rom curve through the points."""
	out, n = [], len(points)
	for i in range(n if closed else n - 1):
		p0 = points[(i - 1) % n] if closed or i else points[0]
		p1, p2 = points[i], points[(i + 1) % n]
		p3 = points[(i + 2) % n] if closed or i + 2 < n else points[-1]
		for s in range(steps):
			t = s / steps
			out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3)
				for a, b, c, d in zip(p0, p1, p2, p3)))
	if not closed:
		out.append(points[-1])
	return out


class Painter:
	"""Paints shapes in figure coordinates (x from the center, y from the top, in figure heights) on an RGBA layer."""

	def __init__(self, size, cx, top, height):
		self.layer = Image.new("RGBA", size, (0, 0, 0, 0))
		self.cx, self.top, self.height = cx, top, height

	def xy(self, points):
		return [(self.cx + x * self.height, self.top + y * self.height) for x, y in points]

	def paint(self, m, color, clip, alpha):
		if clip is not None:
			m = ImageChops.multiply(m, clip)
		if alpha != 255:
			m = m.point(lambda v: v * alpha // 255)
		self.layer.alpha_composite(Image.merge("RGBA", (*Image.new("RGB", m.size, color).split(), m)))
		return m

	def fill(self, points, color, curve=True, blur=0, clip=None, alpha=255):
		m = Image.new("L", self.layer.size, 0)
		ImageDraw.Draw(m).polygon(self.xy(smooth(points) if curve else points), fill=255)
		if blur:
			m = m.filter(ImageFilter.GaussianBlur(blur * self.height))
		return self.paint(m, color, clip, alpha)

	def stroke(self, points, color, width, blur=0.002, clip=None, alpha=255):
		m = Image.new("L", self.layer.size, 0)
		ImageDraw.Draw(m).line(self.xy(smooth(points, closed=False)), fill=255, width=max(1, round(width * self.height)), joint="curve")
		if blur:
			m = m.filter(ImageFilter.GaussianBlur(blur * self.height))
		return self.paint(m, color, clip, alpha)


CLOTH, CLOTH_SHADE, CLOTH_DEEP = (206, 200, 188), (128, 120, 118), (58, 50, 56)
RED, RED_DARK, LEATHER, STEEL = (150, 22, 26), (84, 12, 18), (70, 44, 30), (205, 212, 220)
SKIN, SKIN_DARK = (176, 124, 92), (92, 58, 46)


def shade_folds(p, clip, folds, rim_side=-1):
	"""Soft dark folds, a dark far side and a warm rim light on the lit side (-1 left, 1 right)."""
	for points, width in folds:
		p.stroke(points, CLOTH_DEEP, width, blur=0.006, clip=clip, alpha=170)
	w, h = p.layer.size
	side = Image.linear_gradient("L").rotate(90 * rim_side, expand=True).resize((w, h))
	p.paint(side.point(lambda v: max(0, v - 90)), (34, 26, 44), clip, 255)
	shift = round(-rim_side * 0.008 * p.height)
	rim = ImageChops.subtract(clip, ImageChops.offset(clip, shift, 0)).filter(ImageFilter.GaussianBlur(0.002 * p.height))
	p.paint(rim, (255, 190, 120), None, 255)


def figure_front(size, cx, top, height, blade=False):
	"""Hooded figure facing the viewer, the face in the hood's shadow. Reaches y = 1."""
	p = Painter(size, cx, top, height)
	# Cape behind the body.
	p.fill([(-0.17, 0.27), (-0.27, 0.6), (-0.3, 1.05), (0.3, 1.05), (0.27, 0.6), (0.17, 0.27)], CLOTH_DEEP)
	# Robe and shoulders.
	body = p.fill([(-0.075, 0.2), (-0.2, 0.26), (-0.235, 0.42), (-0.2, 0.7), (-0.215, 1.05), (0.215, 1.05), (0.2, 0.7), (0.235, 0.42), (0.2, 0.26), (0.075, 0.2)], CLOTH)
	shade_folds(p, body, [
		([(-0.15, 0.3), (-0.13, 0.55), (-0.16, 0.8), (-0.14, 1.05)], 0.018),
		([(0.14, 0.3), (0.12, 0.55), (0.16, 0.8), (0.13, 1.05)], 0.02),
		([(-0.06, 0.66), (-0.08, 0.85), (-0.05, 1.05)], 0.012),
		([(0.05, 0.66), (0.09, 0.85), (0.06, 1.05)], 0.012),
		([(-0.2, 0.27), (-0.1, 0.33), (-0.02, 0.32)], 0.012),
		([(0.2, 0.27), (0.1, 0.33), (0.02, 0.32)], 0.012)])
	# Open front with the tunic, a red sash and a belt.
	p.fill([(-0.05, 0.24), (-0.07, 0.56), (0.07, 0.56), (0.05, 0.24)], CLOTH_SHADE, curve=False, clip=body)
	p.fill([(-0.2, 0.545), (-0.205, 0.625), (0.205, 0.625), (0.2, 0.545)], RED, curve=False, clip=body)
	p.fill([(-0.2, 0.6), (-0.205, 0.625), (0.205, 0.625), (0.2, 0.6)], RED_DARK, curve=False, clip=body)
	p.fill([(0.04, 0.6), (0.11, 0.6), (0.135, 0.92), (0.07, 0.9)], RED, curve=False, clip=body)
	p.fill([(0.09, 0.6), (0.11, 0.6), (0.135, 0.92), (0.11, 0.91)], RED_DARK, curve=False, clip=body)
	p.fill([(-0.205, 0.525), (-0.205, 0.555), (0.205, 0.555), (0.205, 0.525)], LEATHER, curve=False, clip=body)
	p.fill([(-0.035, 0.515), (-0.035, 0.565), (0.035, 0.565), (0.035, 0.515)], (178, 150, 96), curve=False)
	p.fill([(-0.018, 0.53), (-0.018, 0.55), (0.018, 0.55), (0.018, 0.53)], LEATHER, curve=False)
	# Arm with a bracer, and the blade.
	if blade:
		p.fill([(0.15, 0.25), (0.25, 0.3), (0.3, 0.42), (0.34, 0.5), (0.28, 0.55), (0.19, 0.46)], CLOTH_SHADE)
		p.fill([(0.27, 0.5), (0.335, 0.49), (0.375, 0.6), (0.315, 0.62)], LEATHER, curve=False)
		p.fill([(0.315, 0.615), (0.375, 0.6), (0.385, 0.645), (0.33, 0.665)], SKIN_DARK)
		p.fill([(0.345, 0.65), (0.362, 0.645), (0.42, 0.95), (0.375, 0.73)], STEEL, curve=False)
		p.stroke([(0.356, 0.65), (0.42, 0.95)], (255, 255, 255), 0.003, blur=0.001)
	# Hood.
	hood = p.fill([(0, 0.0), (-0.07, 0.035), (-0.115, 0.12), (-0.125, 0.21), (-0.09, 0.285), (0, 0.32), (0.09, 0.285), (0.125, 0.21), (0.115, 0.12), (0.07, 0.035)], CLOTH)
	shade_folds(p, hood, [
		([(0, 0.01), (-0.045, 0.1), (-0.09, 0.23)], 0.01),
		([(0, 0.01), (0.045, 0.1), (0.09, 0.23)], 0.01),
		([(-0.09, 0.27), (0, 0.285), (0.09, 0.27)], 0.012)])
	# Face in the opening: dark, only nose, jaw and mouth catch light.
	opening = [(0, 0.055), (-0.058, 0.1), (-0.072, 0.17), (-0.05, 0.245), (0, 0.268), (0.05, 0.245), (0.072, 0.17), (0.058, 0.1)]
	inside = p.fill(opening, (14, 11, 16))
	p.fill([(-0.04, 0.175), (-0.045, 0.21), (-0.022, 0.25), (0, 0.262), (0.022, 0.25), (0.045, 0.21), (0.04, 0.175), (0, 0.158)], SKIN_DARK, clip=inside, blur=0.002)
	p.fill([(-0.008, 0.16), (-0.011, 0.2), (0, 0.208), (0.011, 0.2), (0.008, 0.16)], SKIN, clip=inside, blur=0.004, alpha=150)
	p.fill([(-0.026, 0.223), (0, 0.218), (0.026, 0.223), (0, 0.23)], (42, 22, 22), clip=inside, blur=0.001)
	p.stroke(opening + [opening[0]], CLOTH_SHADE, 0.006, clip=hood)
	return p.layer


def figure_back(size, cx, top, height):
	"""Hooded figure from behind on a roof: legs apart, shoulders, a short cape moving in the wind. Reaches y = 1."""
	p = Painter(size, cx, top, height)
	# Legs and boots.
	p.fill([(-0.085, 0.6), (-0.13, 0.86), (-0.145, 0.98), (-0.07, 0.99), (-0.04, 0.86), (0, 0.66), (0.04, 0.86), (0.07, 0.99), (0.145, 0.98), (0.13, 0.86), (0.085, 0.6)], (62, 50, 54), curve=False)
	p.fill([(-0.135, 0.9), (-0.15, 1.0), (-0.06, 1.0), (-0.055, 0.9)], LEATHER, curve=False)
	p.fill([(0.135, 0.9), (0.15, 1.0), (0.06, 1.0), (0.055, 0.9)], LEATHER, curve=False)
	# Arm hanging on the right, with bracer and blade.
	p.fill([(0.12, 0.24), (0.185, 0.3), (0.195, 0.47), (0.15, 0.49), (0.115, 0.34)], CLOTH_SHADE)
	p.fill([(0.15, 0.47), (0.197, 0.46), (0.2, 0.56), (0.165, 0.565)], LEATHER, curve=False)
	p.fill([(0.178, 0.56), (0.19, 0.56), (0.205, 0.74)], STEEL, curve=False)
	# Torso.
	torso = p.fill([(-0.06, 0.2), (-0.14, 0.25), (-0.15, 0.42), (-0.1, 0.68), (0.1, 0.68), (0.15, 0.42), (0.14, 0.25), (0.06, 0.2)], CLOTH)
	shade_folds(p, torso, [([(-0.09, 0.3), (-0.08, 0.6)], 0.012), ([(0.08, 0.3), (0.08, 0.6)], 0.012)], rim_side=1)
	p.fill([(-0.13, 0.52), (-0.115, 0.585), (0.115, 0.585), (0.13, 0.52)], RED, curve=False, clip=torso)
	# Cape, blown to the left past the legs.
	cape = p.fill([(-0.075, 0.22), (-0.135, 0.34), (-0.19, 0.56), (-0.33, 0.74), (-0.2, 0.8), (-0.03, 0.76), (0.07, 0.55), (0.08, 0.3), (0.075, 0.22)], CLOTH)
	shade_folds(p, cape, [
		([(-0.04, 0.28), (-0.09, 0.5), (-0.2, 0.74)], 0.016),
		([(0.02, 0.3), (0.01, 0.5), (-0.07, 0.74)], 0.014)], rim_side=1)
	# Hood.
	hood = p.fill([(0.01, 0.0), (-0.05, 0.035), (-0.08, 0.11), (-0.085, 0.19), (-0.06, 0.25), (0, 0.27), (0.06, 0.25), (0.085, 0.19), (0.08, 0.11), (0.05, 0.035)], CLOTH)
	shade_folds(p, hood, [([(0.01, 0.01), (0.0, 0.12), (-0.005, 0.25)], 0.009), ([(-0.06, 0.22), (0, 0.24), (0.06, 0.22)], 0.009)], rim_side=1)
	return p.layer


def dome(draw, x, base, radius, color):
	"""A cathedral dome on a drum, with a lantern."""
	draw.rectangle((x - radius * 1.05, base - radius * 0.55, x + radius * 1.05, base + radius), fill=color)
	draw.polygon([(x + radius * math.cos(a), base - radius * 0.55 - radius * 1.25 * math.sin(a) ** 0.8) for a in [math.pi * i / 40 for i in range(41)]], fill=color)
	top = base - radius * 1.8
	draw.rectangle((x - radius * 0.1, top - radius * 0.32, x + radius * 0.1, top + 2), fill=color)
	draw.polygon([(x - radius * 0.07, top - radius * 0.32), (x, top - radius * 0.62), (x + radius * 0.07, top - radius * 0.32)], fill=color)


def town(width, height, horizon, seed, color, lights=None, scale=1.0):
	"""A row of houses and towers down to the bottom; lit windows if lights is a color."""
	rng = random.Random(seed)
	layer = Image.new("RGBA", (width, height), (0, 0, 0, 0))
	draw = ImageDraw.Draw(layer)
	x = -20
	while x < width:
		w = rng.randint(50, 120) * scale
		h = rng.randint(20, 70) * scale
		if rng.random() < 0.12:
			tw = 26 * scale
			draw.rectangle((x, horizon - h - 110 * scale, x + tw, height), fill=color)
			draw.polygon([(x - 4, horizon - h - 110 * scale), (x + tw / 2, horizon - h - 140 * scale), (x + tw + 4, horizon - h - 110 * scale)], fill=color)
		draw.rectangle((x, horizon - h, x + w, height), fill=color)
		draw.polygon([(x - 6, horizon - h), (x + w / 2, horizon - h - w * 0.2), (x + w + 6, horizon - h)], fill=color)
		if lights:
			for wy in range(int(horizon - h + 14 * scale), height, int(26 * scale)):
				for wx in range(int(x + 10 * scale), int(x + w - 8 * scale), int(22 * scale)):
					if rng.random() < 0.13:
						draw.rectangle((wx, wy, wx + 5 * scale, wy + 9 * scale), fill=lights)
		x += w
	return layer


def city(width, height, horizon, dome_x, seed=1):
	"""Dusk sky over hills, a domed cathedral with a bell tower, and rows of houses."""
	sky = gradient(width, height, [(0, (38, 26, 62)), (0.35, (112, 48, 74)), (0.62, (226, 112, 58)), (0.8, (250, 182, 96)), (1, (250, 182, 96))]).convert("RGBA")
	cloud = clouds(width, height, seed).point(lambda v: max(0, v - 135) * 2)
	fade = gradient(width, height, [(0, (255, 255, 255)), (0.7, (120, 120, 120)), (1, (0, 0, 0))]).convert("L")
	cloud = ImageChops.multiply(cloud, fade).point(lambda v: v // 2)
	sky.alpha_composite(Image.merge("RGBA", (*Image.new("RGB", (width, height), (255, 150, 110)).split(), cloud)))
	glow = Image.new("L", (width, height), 0)
	gx, gy, r = dome_x + width * 0.14, horizon - height * 0.05, width * 0.16
	ImageDraw.Draw(glow).ellipse((gx - r, gy - r, gx + r, gy + r), fill=255)
	sky.alpha_composite(Image.merge("RGBA", (*Image.new("RGB", (width, height), (255, 226, 160)).split(), glow.filter(ImageFilter.GaussianBlur(width * 0.07)))))
	hills = Image.new("RGBA", (width, height), (0, 0, 0, 0))
	points = [(0, height)] + [(x, horizon - height * 0.06 - height * 0.05 * math.sin(x / width * 7 + 1) - height * 0.02 * math.sin(x / width * 23)) for x in range(0, width + 8, 8)] + [(width, height)]
	ImageDraw.Draw(hills).polygon(points, fill=(150, 76, 86, 255))
	sky.alpha_composite(hills.filter(ImageFilter.GaussianBlur(width * 0.002)))
	u = width / 1024
	sky.alpha_composite(town(width, height, horizon, seed + 1, (116, 54, 72, 255), scale=0.7 * u))
	cathedral = Image.new("RGBA", (width, height), (0, 0, 0, 0))
	draw = ImageDraw.Draw(cathedral)
	mid = (84, 38, 58, 255)
	dome(draw, dome_x, horizon - 70 * u, 74 * u, mid)
	draw.rectangle((dome_x - 170 * u, horizon - 80 * u, dome_x + 170 * u, height), fill=mid)
	draw.polygon([(dome_x - 178 * u, horizon - 80 * u), (dome_x, horizon - 125 * u), (dome_x + 178 * u, horizon - 80 * u)], fill=mid)
	tx = dome_x - 230 * u
	draw.rectangle((tx - 18 * u, horizon - 240 * u, tx + 18 * u, height), fill=mid)
	draw.rectangle((tx - 23 * u, horizon - 250 * u, tx + 23 * u, horizon - 240 * u), fill=mid)
	draw.polygon([(tx - 18 * u, horizon - 250 * u), (tx, horizon - 288 * u), (tx + 18 * u, horizon - 250 * u)], fill=mid)
	sky.alpha_composite(cathedral)
	# Sunlit right edges.
	alpha = cathedral.getchannel("A")
	edge = ImageChops.subtract(alpha, ImageChops.offset(alpha, -round(3 * u), 0)).point(lambda v: v * 2 // 3)
	sky.alpha_composite(Image.merge("RGBA", (*Image.new("RGB", (width, height), (246, 150, 92)).split(), edge)))
	sky.alpha_composite(town(width, height, horizon + 34 * u, seed + 2, (66, 32, 48, 255), lights=(250, 190, 100, 255), scale=0.9 * u))
	sky.alpha_composite(town(width, height, horizon + 86 * u, seed + 3, (42, 22, 36, 255), lights=(238, 164, 80, 255), scale=1.25 * u))
	return sky


def roof(image, points, seed):
	"""A near roof of dark terracotta tiles along the polyline."""
	width, height = image.size
	mask = Image.new("L", (width, height), 0)
	ImageDraw.Draw(mask).polygon(points + [(width, height), (0, height)], fill=255)
	tiles = Image.new("RGB", (width, height), (54, 26, 28))
	draw = ImageDraw.Draw(tiles)
	rng = random.Random(seed)
	step = width // 56
	for y in range(0, height, step):
		for x in range(-step, width, step):
			c = rng.randint(58, 92)
			o = (y // step) % 2 * step // 2
			draw.ellipse((x + o, y, x + o + step, y + step * 2), fill=(c, c // 2 - 4, c // 2 - 10), outline=(26, 12, 16))
	image.paste(tiles, (0, 0), mask)
	ridge = Image.new("L", (width, height), 0)
	ImageDraw.Draw(ridge).line(points, fill=255, width=width // 170)
	image.paste((226, 130, 76), (0, 0), ridge.filter(ImageFilter.GaussianBlur(width / 900)))


def finish(image, size, seed, vignette=0.55):
	"""Scales down, then adds canvas grain and a dark vignette."""
	image = image.convert("RGB").resize(size, Image.LANCZOS)
	width, height = size
	v = Image.new("L", size, 0)
	ImageDraw.Draw(v).ellipse((-width * 0.2, -height * 0.25, width * 1.2, height * 1.25), fill=255)
	v = v.filter(ImageFilter.GaussianBlur(width * 0.12)).point(lambda a: round(255 - (255 - a) * vignette))
	image = ImageChops.multiply(image, Image.merge("RGB", (v, v, v)))
	grain = Image.merge("RGB", [noise(width, height, 2, seed)] * 3)
	return Image.blend(image, ImageChops.overlay(image, grain), 0.14)


def stone_arch(image):
	"""A stone window frame around the picture, lit from the opening."""
	width, height = image.size
	opening = Image.new("L", (width, height), 0)
	draw = ImageDraw.Draw(opening)
	left, right, spring = width * 0.13, width * 0.87, height * 0.42
	r = (right - left) / 2
	draw.rectangle((left, spring, right, height), fill=255)
	draw.pieslice((left, spring - r * 0.85, right, spring + r * 0.85), 180, 360, fill=255)
	stone = gradient(width, height, [(0, (34, 26, 30)), (0.6, (58, 42, 40)), (1, (30, 22, 26))])
	stone = ImageChops.multiply(stone, Image.merge("RGB", [clouds(width, height, 7).point(lambda v: 170 + v // 3)] * 3))
	lit = ImageChops.subtract(opening.filter(ImageFilter.MaxFilter(21)), opening).filter(ImageFilter.GaussianBlur(width / 300))
	image.paste(stone.convert("RGBA"), (0, 0), ImageChops.invert(opening))
	image.paste((214, 128, 74, 255), (0, 0), lit.point(lambda v: v // 2))


def draw_dawn():
	width, height = 1024 * SS, 768 * SS
	image = city(width, height, int(height * 0.68), int(width * 0.64))
	roof(image, [(0, height * 0.8), (width * 0.26, height * 0.735), (width * 0.62, height * 0.86), (width, height * 0.93)], 3)
	image.alpha_composite(figure_back((width, height), width * 0.26, height * 0.24, height * 0.5))
	return finish(image, (1024, 768), 11)


def draw_diplo():
	width, height = 1600 * SS, 900 * SS
	image = city(width, height, int(height * 0.82), int(width * 0.7), seed=21)
	image = image.filter(ImageFilter.GaussianBlur(width / 900))
	stone_arch(image)
	image.alpha_composite(figure_front((width, height), width * 0.44, height * 0.1, height * 1.05, blade=True))
	return finish(image, (1600, 900), 12, vignette=0.7)


def crop_portrait(image, center, size):
	x, y = center
	return image.crop((x - size // 2, y - size // 2, x + size // 2, y + size // 2)).resize((1024, 1024), Image.LANCZOS).convert("RGB")


def draw_temple():
	width, height = 1024, 1024
	image = city(width, height, 960, 4000, seed=31).convert("RGBA")
	draw = ImageDraw.Draw(image)
	light, shade, dark = (214, 186, 150), (140, 104, 92), (56, 36, 44)
	draw.polygon([(150, 395), (512, 225), (874, 395)], fill=light)
	draw.polygon([(245, 375), (512, 262), (779, 375)], fill=shade)
	draw.rectangle((150, 395, 874, 450), fill=light)
	draw.rectangle((150, 438, 874, 450), fill=shade)
	draw.rectangle((205, 450, 819, 790), fill=dark)
	for x in range(205, 780, 118):
		draw.rectangle((x, 450, x + 62, 790), fill=light)
		draw.rectangle((x + 40, 450, x + 62, 790), fill=shade)
	draw.rectangle((150, 790, 874, 830), fill=light)
	draw.rectangle((110, 830, 914, 880), fill=shade)
	draw.polygon([(40, 880), (984, 880), (1024, 1024), (0, 1024)], fill=dark)
	# Mason's scaffolding on the right side: the temple is being built.
	wood = (70, 42, 30)
	for x in (780, 900):
		draw.line([(x, 880), (x, 500)], fill=wood, width=14)
	for y in (560, 700):
		draw.line([(750, y), (930, y)], fill=wood, width=18)
	draw.line([(780, 700), (900, 560)], fill=wood, width=10)
	draw.rectangle((810, 650, 870, 692), fill=(170, 140, 116))
	return finish(image, (1024, 1024), 13, vignette=0.4)


def draw_emblem():
	"""White on transparent: a dagger, point down, in a broken ring."""
	big = 2048
	m = Image.new("L", (big, big), 0)
	draw = ImageDraw.Draw(m)
	c = big / 2
	draw.ellipse((170, 170, big - 170, big - 170), fill=255)
	draw.ellipse((300, 300, big - 300, big - 300), fill=0)
	# Gaps in the ring at the sides, and where the dagger crosses it.
	draw.rectangle((100, c - 110, 340, c + 110), fill=0)
	draw.rectangle((big - 340, c - 110, big - 100, c + 110), fill=0)
	draw.rectangle((c - 180, 90, c + 180, 340), fill=0)
	draw.rectangle((c - 180, big - 340, c + 180, big - 90), fill=0)
	draw.polygon([(c - 110, 720), (c, big - 150), (c + 110, 720)], fill=255)
	draw.rectangle((c - 330, 610, c + 330, 710), fill=255)
	draw.rectangle((c - 62, 300, c + 62, 610), fill=255)
	draw.ellipse((c - 105, 150, c + 105, 360), fill=255)
	draw.line([(c, 760), (c, big - 300)], fill=0, width=26)
	image = Image.new("RGBA", (1024, 1024), (255, 255, 255, 255))
	image.putalpha(m.filter(ImageFilter.GaussianBlur(3)).resize((1024, 1024), Image.LANCZOS))
	return image


def main():
	src = BASE / "src"
	draw_emblem().save(src / "emblem.png")
	png = bytes(resvg_py.svg_to_bytes(svg_path=str(src / "icons/hood.svg"), width=1024, height=1024))
	hood = Image.new("RGBA", (1024, 1024), (255, 255, 255, 255))
	hood.putalpha(Image.open(io.BytesIO(png)).convert("RGBA").getchannel("A"))
	hood.save(src / "hood.png")
	diplo = draw_diplo()
	diplo.save(src / "diplo.png")
	draw_dawn().save(src / "dawn.png")
	crop_portrait(diplo, (704, 245), 420).save(src / "leader.png")
	crop_portrait(diplo, (800, 470), 820).save(src / "assassin.png")
	draw_temple().save(src / "temple.png")


if __name__ == "__main__":
	main()
