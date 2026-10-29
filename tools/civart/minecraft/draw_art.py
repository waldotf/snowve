"""Builds the Minecraft art sources from the original Minecraft images (see SOURCES.md).

Usage (from the repo root):  python3 tools/civart/minecraft/draw_art.py
Reads the renders and textures in src/ and writes src/: emblem.png (the Creeper face as a white shape on transparent),
flag_steve.png (the pickaxe as a white shape), portrait.png, steve.png, creeper.png, crafting_table.png, grass.png
(1024x1024) and dawn.png (2048x1536). The block landscapes behind them are built from the block textures. Requires Pillow.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SRC = Path(__file__).resolve().parent / "src"
FOLIAGE = (72, 181, 24)


def lerp(a, b, t):
	return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def load(name):
	return Image.open(SRC / name).convert("RGBA")


def texture(name, size):
	"""A 16x16 block texture scaled up without smoothing."""
	image = load(name)
	if image.size != (16, 16):
		image = image.resize((16, 16), Image.NEAREST)
	return image.resize((size, size), Image.NEAREST)


def leaves(size):
	"""Oak leaves: the grey texture tinted with the foliage color, on dark green."""
	image = texture("oak_leaves.png", size)
	tinted = ImageChops.multiply(image, Image.new("RGBA", image.size, FOLIAGE + (255,)))
	out = Image.new("RGBA", image.size, (28, 70, 12, 255))
	out.alpha_composite(tinted)
	return out


def fit(image, height):
	return image.resize((round(image.width * height / image.height), height), Image.LANCZOS)


def background(size, top, bottom):
	grad = Image.linear_gradient("L").resize(size, Image.BICUBIC)
	return Image.composite(Image.new("RGBA", size, bottom + (255,)), Image.new("RGBA", size, top + (255,)), grad)


def glow(image, x, y, radius, color, alpha):
	mask = Image.new("L", image.size, 0)
	ImageDraw.Draw(mask).ellipse([x - radius, y - radius, x + radius, y + radius], fill=alpha)
	layer = Image.new("RGBA", image.size, color + (0,))
	layer.putalpha(mask.filter(ImageFilter.GaussianBlur(radius / 2)))
	image.alpha_composite(layer)


def sun(image, x, y, size):
	glow(image, x, y, size * 1.6, (255, 250, 210), 150)
	draw = ImageDraw.Draw(image)
	draw.rectangle([x - size / 2, y - size / 2, x + size / 2, y + size / 2], fill=(255, 252, 200, 255))
	inner = size * 0.36
	draw.rectangle([x - inner, y - inner, x + inner, y + inner], fill=(255, 255, 240, 255))


def terrain(image, block, ground, heights, haze=None, trees=(), x0=0):
	"""Columns of blocks standing on the ground line: grass on top, dirt below, stone further down."""
	w, h = image.size
	layer = Image.new("RGBA", image.size, (0, 0, 0, 0))
	grass, dirt, stone, log = (texture(n, block) for n in ("grass_side.png", "dirt.png", "stone.png", "oak_log.png"))
	leaf = leaves(block)
	tops = {}
	for i, height in enumerate(heights):
		x = x0 + i * block
		if x >= w:
			break
		top = ground - height * block
		tops[i] = top
		layer.alpha_composite(grass, (x, top))
		y, depth = top + block, 1
		while y < h:
			layer.alpha_composite(stone if depth > 3 else dirt, (x, y))
			y, depth = y + block, depth + 1
	for column, trunk in trees:
		x, top = x0 + column * block, tops[column]
		for k in range(1, trunk + 1):
			layer.alpha_composite(log, (x, top - k * block))
		crown = top - trunk * block
		for dy, width in ((-1, 2), (0, 2), (1, 1), (2, 1)):
			for dx in range(-width, width + 1):
				if dy == 2 and dx != 0 and (column + dx) % 2:
					continue
				layer.alpha_composite(leaf, (x + dx * block, crown - dy * block - block))
	if haze is not None:
		color, amount = haze
		layer = Image.composite(Image.blend(layer, Image.new("RGBA", image.size, color + (255,)), amount), layer, layer.split()[3])
	image.alpha_composite(layer)


def shadow(image, cx, y, width, height, alpha=140):
	mask = Image.new("L", image.size, 0)
	ImageDraw.Draw(mask).ellipse([cx - width / 2, y - height / 2, cx + width / 2, y + height / 2], fill=alpha)
	dark = Image.new("RGBA", image.size, (20, 30, 10, 0))
	dark.putalpha(mask.filter(ImageFilter.GaussianBlur(height / 3)))
	image.alpha_composite(dark)


def steve():
	return load("steve_render.png").crop(load("steve_render.png").getbbox())


def creeper():
	"""The Creeper render on transparent: its black background is flood filled from the edges."""
	image = load("creeper_render.png")
	dark = image.convert("L").point(lambda v: 255 if v < 14 else 0)
	fill = dark.copy()
	for corner in ((0, 0), (fill.width - 1, 0), (0, fill.height - 1), (fill.width - 1, fill.height - 1)):
		if fill.getpixel(corner) == 255:
			ImageDraw.floodfill(fill, corner, 128)
	mask = fill.point(lambda v: 0 if v == 128 else 255)
	image.putalpha(mask)
	return image.crop(mask.getbbox())


def table():
	image = load("crafting_table_render.png")
	return image.crop(image.getbbox())


def emblem():
	"""The Creeper's face from its texture: the dark pixels of the 8x8 face, as white squares."""
	skin = load("creeper_skin.png")
	image = Image.new("RGBA", (1024, 1024), (255, 255, 255, 0))
	draw = ImageDraw.Draw(image)
	cell = 1024 // 8
	for y in range(8):
		for x in range(8):
			r, g, b, a = skin.getpixel((8 + x, 8 + y))
			if r + g + b < 200:
				draw.rectangle([x * cell, y * cell, (x + 1) * cell - 1, (y + 1) * cell - 1], fill=(255, 255, 255, 255))
	return image


def flag_steve():
	"""The iron pickaxe as a white shape."""
	alpha = load("iron_pickaxe.png").split()[3]
	image = Image.new("RGBA", alpha.size, (255, 255, 255, 0))
	image.putalpha(alpha)
	return image


def day(size, ground, block, heights, trees=(), far=None):
	image = background(size, (110, 160, 255), (196, 220, 255))
	if far is not None:
		terrain(image, block // 2, far[0], far[1], haze=((196, 220, 255), 0.45))
	terrain(image, block, ground, heights, trees=trees)
	return image


def portrait():
	image = day((1024, 1024), 900, 128, [1, 1, 0, 0, 0, 0, 1, 2], trees=((7, 3),), far=(760, [2, 3, 3, 2, 1, 1, 2, 3, 4, 4, 3, 2, 2, 3, 3, 2]))
	sun(image, 230, 200, 90)
	figure = steve()
	bust = figure.crop((0, 0, figure.width, round(figure.height * 0.70)))
	bust = fit(bust, 1000)
	image.alpha_composite(bust, ((1024 - bust.width) // 2 + 10, 110))
	return image


def steve_unit():
	image = day((1024, 1024), 900, 128, [0, 0, 0, 0, 0, 0, 1, 1], trees=((1, 2),), far=(780, [1, 2, 2, 1, 1, 2, 3, 3, 2, 1, 1, 2, 2, 3, 2, 2]))
	figure = fit(steve(), 820)
	x, y = (1024 - figure.width) // 2 - 70, 900 - figure.height + 10
	shadow(image, x + figure.width / 2, 905, figure.width * 1.1, 60)
	image.alpha_composite(figure, (x, y))
	pickaxe = load("iron_pickaxe.png")
	pickaxe = pickaxe.crop(pickaxe.getbbox()).resize((400, 400), Image.NEAREST)
	hand = (x + round(figure.width * 0.80), y + round(figure.height * 0.62))
	image.alpha_composite(pickaxe, (hand[0] - 70, hand[1] - 330))
	return image


def creeper_unit():
	image = background((1024, 1024), (40, 46, 110), (236, 150, 96))
	sun(image, 820, 690, 110)
	terrain(image, 64, 760, [2, 3, 3, 2, 1, 1, 2, 3, 3, 2, 2, 1, 1, 2, 3, 3], haze=((170, 110, 120), 0.5))
	terrain(image, 128, 900, [1, 0, 0, 0, 0, 0, 0, 1], trees=((0, 3),), haze=((60, 40, 70), 0.35))
	figure = fit(creeper(), 860)
	x = (1024 - figure.width) // 2 + 40
	shadow(image, x + figure.width / 2, 905, figure.width * 1.2, 60)
	image.alpha_composite(figure, (x, 905 - figure.height))
	return image


def crafting_table():
	image = day((1024, 1024), 900, 128, [0, 0, 0, 0, 0, 0, 0, 0], trees=((6, 3),), far=(780, [3, 3, 2, 2, 1, 1, 1, 2, 2, 3, 4, 4, 3, 2, 2, 2]))
	block = fit(table(), 700)
	shadow(image, 512, 900, 760, 70)
	image.alpha_composite(block, ((1024 - block.width) // 2, 930 - block.height))
	return image


def grass():
	image = background((1024, 1024), (110, 160, 255), (196, 220, 255))
	glow(image, 512, 512, 380, (255, 255, 230), 120)
	block = load("grass_block_render.png")
	block = fit(block.crop(block.getbbox()), 720)
	image.alpha_composite(block, ((1024 - block.width) // 2, (1024 - block.height) // 2 + 20))
	return image


def dawn():
	w, h = 2048, 1536
	image = background((w, h), (64, 84, 170), (250, 170, 110))
	sun(image, 520, 820, 150)
	rnd = random.Random(5)
	far = [max(1, round(4 + 2 * math.sin(i / 3) + rnd.uniform(-1, 1))) for i in range(34)]
	terrain(image, 64, 1000, far, haze=((230, 160, 140), 0.55))
	mid = [2, 2, 3, 3, 2, 1, 1, 1, 1, 2, 2, 3, 3, 2, 2, 1, 1, 1]
	terrain(image, 128, 1180, mid, trees=((2, 3), (12, 4)), haze=((200, 140, 130), 0.3))
	near = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1]
	terrain(image, 160, 1440, near)
	foe = fit(creeper(), 520)
	shadow(image, 704, 1056, 300, 40)
	image.alpha_composite(foe, (704 - foe.width // 2, 1060 - foe.height))
	hero = fit(steve(), 1150)
	shadow(image, 1620, 1290, 560, 60)
	image.alpha_composite(hero, (1620 - hero.width // 2, 1290 - hero.height))
	return image


def main():
	emblem().save(SRC / "emblem.png")
	flag_steve().save(SRC / "flag_steve.png")
	portrait().save(SRC / "portrait.png")
	steve_unit().save(SRC / "steve.png")
	creeper_unit().save(SRC / "creeper.png")
	crafting_table().save(SRC / "crafting_table.png")
	grass().save(SRC / "grass.png")
	dawn().convert("RGB").save(SRC / "dawn.png")


if __name__ == "__main__":
	main()
