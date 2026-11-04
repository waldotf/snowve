"""Builds the DDS art of one civilization from PNG/JPG sources.

Usage (from the repo root):  python3 tools/civart/build_civ_art.py tools/civart/atlantis/civart.json

The config lists the sources (paths relative to the config file) and where the DDS files go
(out_dir, relative to the repo root). Everything is written as uncompressed 32-bit BGRA DDS
without mipmaps, the same format as the other civ atlases in Mods/Skirmish Mod.

- atlas:  icon atlas with civ emblem, leader portrait and unit cells (IconTextureAtlases rows with
          IconsPerRow = columns and IconsPerColumn = rows). An "emblem" cell is drawn as a disc in
          the civ colors with the emblem on top; a "portrait" cell is the image cut to a circle. A
          "unit" cell is a unit portrait of the game, changed so it can be told apart from the
          original: "swap" paints out the symbol whose pixels match its hue ranges inside its box
          (only the largest connected patch with "largest") and draws the civ symbol there in the
          background color; "badge" adds a small emblem disc at the lower right.
- flags:  unit flag atlas (UnitFlagAtlas, 32 px cells): white silhouettes, either the civ symbol
          ("symbol", any white or black shape; wide ones are fitted to the cell width) or a ship
          with the symbol on its sail ("ship").
- alpha:  white emblem silhouette on transparent background (AlphaIconAtlas, or a unit flag
          atlas). Optional "fill": share of the cell the shape fills (default 0.67, like the disc).
- dawn:   Dawn of Man image.
- diplo:  optional static leader screen image, with its own out_dir (Mods/Lek Mod, see below).

Without diplo there is no leader screen: the game does not load LeaderScene XMLs from this package ("Could
not load font XML file"), so leaders use a scene of the base game (Leaders.ArtDefineTag).

Emblem sources are a white shape on a transparent background; only their alpha is used.
Requires Pillow.
"""
import colorsys
import json
import struct
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

REPO_ROOT = Path(__file__).resolve().parents[2]
MASTER = 1024          # cells are drawn at this size, then scaled down
DISC = 0.67            # disc / symbol size relative to the cell, as in the existing civ atlases


def write_dds(image, path):
	image = image.convert("RGBA")
	width, height = image.size
	r, g, b, a = image.split()
	data = Image.merge("RGBA", (b, g, r, a)).tobytes()
	header = struct.pack(
		"<4s7I44x2I4s5I4I4x",
		b"DDS ", 124, 0x2100F, height, width, width * 4, 0, 1,
		32, 0x41, b"\0\0\0\0", 32, 0xFF0000, 0xFF00, 0xFF, 0xFF000000,
		0x1000, 0, 0, 0)
	path.write_bytes(header + data)


def to_rgb(color):
	return tuple(round(c * 255) for c in color)


def mix(color, other, t):
	return tuple(round(c + (o - c) * t) for c, o in zip(color, other))


def circle_mask(size, diameter):
	scale = 4
	mask = Image.new("L", (size * scale, size * scale), 0)
	offset = (size - diameter) / 2 * scale
	ImageDraw.Draw(mask).ellipse([offset, offset, offset + diameter * scale, offset + diameter * scale], fill=255)
	return mask.resize((size, size), Image.LANCZOS)


def ring(size, diameter, width, color, alpha):
	outer = circle_mask(size, diameter)
	inner = circle_mask(size, diameter - 2 * width)
	layer = Image.new("RGBA", (size, size), color + (0,))
	layer.putalpha(ImageChops.subtract(outer, inner).point(lambda v: v * alpha // 255))
	return layer


def emblem_mask(source, box):
	"""Alpha of the emblem, cropped to its shape and fitted centered into a box x box square."""
	alpha = Image.open(source).convert("RGBA").split()[3]
	alpha = alpha.crop(alpha.getbbox())
	scale = box / max(alpha.size)
	alpha = alpha.resize((max(1, round(alpha.width * scale)), max(1, round(alpha.height * scale))), Image.LANCZOS)
	mask = Image.new("L", (MASTER, MASTER), 0)
	mask.paste(alpha, ((MASTER - alpha.width) // 2, (MASTER - alpha.height) // 2))
	return mask


def draw_emblem_cell(source, colors):
	icon = to_rgb(colors["icon"])
	background = to_rgb(colors["background"])
	diameter = round(MASTER * DISC)
	disc = circle_mask(MASTER, diameter)

	# Disc: lighter in the middle, darker towards the rim.
	gradient = Image.radial_gradient("L").resize((diameter, diameter), Image.BICUBIC)
	shade = Image.new("L", (MASTER, MASTER), 255)
	shade.paste(gradient, ((MASTER - diameter) // 2, (MASTER - diameter) // 2))
	cell = Image.composite(Image.new("RGBA", (MASTER, MASTER), mix(background, (0, 0, 0), 0.35) + (255,)),
		Image.new("RGBA", (MASTER, MASTER), mix(background, (255, 255, 255), 0.25) + (255,)), shade)

	# Emblem with a soft shadow.
	symbol = emblem_mask(source, round(diameter * 0.66))
	shadow = Image.new("RGBA", (MASTER, MASTER), (0, 0, 0, 0))
	shadow.putalpha(ImageChops.offset(symbol, 0, MASTER // 90).filter(ImageFilter.GaussianBlur(MASTER / 120)).point(lambda v: v * 120 // 255))
	cell.alpha_composite(shadow)
	fill = Image.new("RGBA", (MASTER, MASTER), icon + (255,))
	fill.putalpha(symbol)
	cell.alpha_composite(fill)

	# Gloss on the upper half and a beveled rim.
	gloss = Image.new("L", (MASTER, MASTER), 0)
	top = (MASTER - diameter) / 2
	ImageDraw.Draw(gloss).ellipse([MASTER * 0.27, top + diameter * 0.03, MASTER * 0.73, top + diameter * 0.45], fill=60)
	gloss = ImageChops.multiply(gloss.filter(ImageFilter.GaussianBlur(MASTER / 60)), disc)
	white = Image.new("RGBA", (MASTER, MASTER), (255, 255, 255, 0))
	white.putalpha(gloss)
	cell.alpha_composite(white)
	cell.alpha_composite(ring(MASTER, diameter, round(diameter * 0.035), mix(background, (0, 0, 0), 0.55), 255))
	cell.alpha_composite(ring(MASTER, diameter - 2 * round(diameter * 0.035), round(diameter * 0.008), (255, 255, 255), 90))

	cell.putalpha(disc)
	return cell


def draw_portrait_cell(source):
	diameter = round(MASTER * DISC)
	image = Image.open(source).convert("RGBA")
	side = min(image.size)
	image = image.crop(((image.width - side) // 2, (image.height - side) // 2, (image.width + side) // 2, (image.height + side) // 2))
	image = image.resize((diameter, diameter), Image.LANCZOS)
	cell = Image.new("RGBA", (MASTER, MASTER), (0, 0, 0, 0))
	cell.paste(image, ((MASTER - diameter) // 2, (MASTER - diameter) // 2))

	# Darken towards the edge so the portrait reads as a round icon.
	vignette = Image.radial_gradient("L").resize((diameter, diameter), Image.BICUBIC).point(lambda v: max(0, v - 150) * 255 // 105 * 110 // 255)
	dark = Image.new("RGBA", (MASTER, MASTER), (0, 0, 0, 0))
	dark_alpha = Image.new("L", (MASTER, MASTER), 0)
	dark_alpha.paste(vignette, ((MASTER - diameter) // 2, (MASTER - diameter) // 2))
	dark.putalpha(dark_alpha)
	cell.alpha_composite(dark)
	cell.alpha_composite(ring(MASTER, diameter, round(diameter * 0.02), (25, 25, 25), 220))
	cell.putalpha(circle_mask(MASTER, diameter))
	return cell


def symbol_alpha(source, height, bold=0):
	"""Alpha of the emblem, cropped to its shape and scaled to the given height."""
	alpha = Image.open(source).convert("RGBA").split()[3]
	alpha = alpha.crop(alpha.getbbox())
	alpha = alpha.resize((max(1, round(alpha.width * height / alpha.height)), height), Image.LANCZOS)
	if bold:
		alpha = alpha.filter(ImageFilter.MaxFilter(bold))
	return alpha


def hue_mask(image, box, hues, min_saturation, min_value):
	mask = Image.new("L", image.size, 0)
	pixels, out = image.load(), mask.load()
	for y in range(box[1], box[3]):
		for x in range(box[0], box[2]):
			r, g, b, a = pixels[x, y]
			h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
			if a and s > min_saturation and v > min_value and any(lo <= h <= hi for lo, hi in hues):
				out[x, y] = 255
	return mask


def largest_patch(mask):
	pixels = mask.load()
	seen, best = set(), []
	for y in range(mask.height):
		for x in range(mask.width):
			if not pixels[x, y] or (x, y) in seen:
				continue
			patch, stack = [], [(x, y)]
			seen.add((x, y))
			while stack:
				px, py = stack.pop()
				patch.append((px, py))
				for qx in (px - 1, px, px + 1):
					for qy in (py - 1, py, py + 1):
						if 0 <= qx < mask.width and 0 <= qy < mask.height and pixels[qx, qy] and (qx, qy) not in seen:
							seen.add((qx, qy))
							stack.append((qx, qy))
			if len(patch) > len(best):
				best = patch
	out = Image.new("L", mask.size, 0)
	for p in best:
		out.putpixel(p, 255)
	return out


def inpaint(image, mask):
	"""Fills the masked pixels from their unmasked neighbours, from the edge inwards."""
	image = image.copy()
	pixels = image.load()
	todo = {(x, y) for y in range(mask.height) for x in range(mask.width) if mask.getpixel((x, y))}
	while todo:
		filled = []
		for x, y in todo:
			total, count = [0, 0, 0, 0], 0
			for qx in (x - 1, x, x + 1):
				for qy in (y - 1, y, y + 1):
					if 0 <= qx < image.width and 0 <= qy < image.height and (qx, qy) not in todo:
						total = [t + c for t, c in zip(total, pixels[qx, qy])]
						count += 1
			if count >= 3:
				filled.append(((x, y), tuple(t // count for t in total)))
		if not filled:
			break
		for p, color in filled:
			pixels[p] = color
			todo.discard(p)
	return image


def emblem_disc(source, colors, size):
	"""The emblem cell's disc alone, scaled to size x size."""
	diameter = round(MASTER * DISC)
	offset = (MASTER - diameter) // 2
	cell = draw_emblem_cell(source, colors).crop((offset, offset, offset + diameter, offset + diameter))
	return cell.resize((size, size), Image.LANCZOS)


def draw_unit_cell(cell, base, colors):
	image = Image.open(base / cell["unit"]).convert("RGBA")
	symbol = base / cell["symbol"]
	swap = cell.get("swap")
	if swap:
		mask = hue_mask(image, swap["box"], swap["hues"], swap["min_saturation"], swap["min_value"])
		if swap.get("largest"):
			mask = largest_patch(mask)
		box = mask.getbbox()
		image = inpaint(image, mask.filter(ImageFilter.MaxFilter(5)))
		alpha = symbol_alpha(symbol, swap["height"])
		fill = Image.new("RGBA", alpha.size, to_rgb(colors["background"]) + (255,))
		fill.putalpha(alpha)
		image.alpha_composite(fill, ((box[0] + box[2] - alpha.width) // 2, (box[1] + box[3] - alpha.height) // 2))
	if cell.get("badge"):
		size = round(image.width * 0.36)
		disc = emblem_disc(symbol, colors, size)
		shadow = Image.new("RGBA", disc.size, (0, 0, 0, 0))
		shadow.putalpha(disc.split()[3].point(lambda v: v * 140 // 255))
		shadow = shadow.filter(ImageFilter.GaussianBlur(image.width / 85))
		x = y = round(image.width * 0.62)
		image.alpha_composite(shadow, (x + image.width // 128, y + image.width // 64))
		image.alpha_composite(disc, (x, y))
	return image


FLAG = 32
FLAG_SCALE = 16    # flags are drawn at 16x and scaled down


def draw_flag_cell(cell, base):
	size = FLAG * FLAG_SCALE
	shape = Image.new("L", (size, size), 0)
	mark = Image.new("L", (size, size), 0)
	symbol = base / cell["symbol"]
	if cell["shape"] == "ship":
		draw = ImageDraw.Draw(shape)
		scaled = lambda points: [(x * FLAG_SCALE, y * FLAG_SCALE) for x, y in points]
		draw.polygon(scaled([(3, 21), (29, 21), (26.5, 26.5), (6, 26.5)]), fill=255)          # hull
		draw.polygon(scaled([(26, 21), (30, 16.5), (30.5, 17.5), (28.5, 21)]), fill=255)       # stern
		draw.rectangle(scaled([(15.2, 3.5), (16.8, 21)]), fill=255)                            # mast
		draw.polygon(scaled([(7, 6), (25, 6), (24, 18.5), (8, 18.5)]), fill=255)               # sail
		alpha = symbol_alpha(symbol, round(11.5 * FLAG_SCALE), bold=9)
		mark.paste(alpha, ((size - alpha.width) // 2, round(6.5 * FLAG_SCALE)))
	else:
		alpha = symbol_alpha(symbol, 27 * FLAG_SCALE, bold=9)
		if alpha.width > 30 * FLAG_SCALE:
			# Wide shapes (an animal in profile) are fitted to the width instead.
			alpha = symbol_alpha(symbol, round(27 * FLAG_SCALE * 30 * FLAG_SCALE / alpha.width), bold=9)
		shape.paste(alpha, ((size - alpha.width) // 2, (size - alpha.height) // 2))
	# The mark is dark grey, so the player color only tints the white parts around it.
	flag = Image.new("RGBA", (size, size), (255, 255, 255, 0))
	flag.putalpha(shape)
	dark = Image.new("RGBA", (size, size), (70, 70, 70, 0))
	dark.putalpha(ImageChops.multiply(mark, shape))
	flag.alpha_composite(dark)
	return flag.resize((FLAG, FLAG), Image.LANCZOS)


def cover(source, width, height):
	image = Image.open(source).convert("RGBA")
	scale = max(width / image.width, height / image.height)
	image = image.resize((round(image.width * scale), round(image.height * scale)), Image.LANCZOS)
	left = (image.width - width) // 2
	top = (image.height - height) // 2
	return image.crop((left, top, left + width, top + height))


def main(config_path):
	config_path = Path(config_path).resolve()
	base = config_path.parent
	config = json.loads(config_path.read_text(encoding="utf-8"))
	out_dir = REPO_ROOT / config["out_dir"]
	out_dir.mkdir(parents=True, exist_ok=True)
	written = []

	atlas = config.get("atlas")
	if atlas:
		cells = {}
		for cell in atlas["cells"]:
			if "emblem" in cell:
				cells[cell["index"]] = draw_emblem_cell(base / cell["emblem"], config["colors"])
			elif "unit" in cell:
				cells[cell["index"]] = draw_unit_cell(cell, base, config["colors"])
			else:
				cells[cell["index"]] = draw_portrait_cell(base / cell["portrait"])
		for size in atlas["sizes"]:
			sheet = Image.new("RGBA", (size * atlas["columns"], size * atlas["rows"]), (0, 0, 0, 0))
			for index, cell in cells.items():
				sheet.paste(cell.resize((size, size), Image.LANCZOS), ((index % atlas["columns"]) * size, (index // atlas["columns"]) * size))
			path = out_dir / atlas["file"].format(size=size)
			write_dds(sheet, path)
			written.append(path)

	flags = config.get("flags")
	if flags:
		sheet = Image.new("RGBA", (FLAG * flags["columns"], FLAG * flags["rows"]), (0, 0, 0, 0))
		for cell in flags["cells"]:
			sheet.paste(draw_flag_cell(cell, base), ((cell["index"] % flags["columns"]) * FLAG, (cell["index"] // flags["columns"]) * FLAG))
		path = out_dir / flags["file"]
		write_dds(sheet, path)
		written.append(path)

	alpha = config.get("alpha")
	if alpha:
		mask = emblem_mask(base / alpha["source"], round(MASTER * alpha.get("fill", DISC)))
		master = Image.new("RGBA", (MASTER, MASTER), (255, 255, 255, 0))
		master.putalpha(mask)
		for size in alpha["sizes"]:
			path = out_dir / alpha["file"].format(size=size)
			write_dds(master.resize((size, size), Image.LANCZOS), path)
			written.append(path)

	dawn = config.get("dawn")
	if dawn:
		path = out_dir / dawn["file"]
		write_dds(cover(base / dawn["source"], dawn["width"], dawn["height"]), path)
		written.append(path)

	diplo = config.get("diplo")
	if diplo:
		path = REPO_ROOT / diplo["out_dir"] / diplo["file"]
		path.parent.mkdir(parents=True, exist_ok=True)
		write_dds(cover(base / diplo["source"], diplo["width"], diplo["height"]), path)
		written.append(path)

	for path in written:
		print(path.relative_to(REPO_ROOT))


if __name__ == "__main__":
	if len(sys.argv) != 2:
		sys.exit(__doc__)
	main(sys.argv[1])
