"""Builds the DDS art of one civilization from PNG/JPG sources.

Usage (from the repo root):  python3 tools/civart/build_civ_art.py tools/civart/atlantis/civart.json

The config lists the sources (paths relative to the config file) and where the DDS files go
(out_dir, relative to the repo root). Everything is written as uncompressed 32-bit BGRA DDS
without mipmaps, the same format as the other civ atlases in Mods/Skirmish Mod.

- atlas:  icon atlas with civ emblem and leader portrait cells (IconTextureAtlases rows with
          IconsPerRow = columns and IconsPerColumn = rows). An "emblem" cell is drawn as a disc in
          the civ colors with the emblem on top; a "portrait" cell is the image cut to a circle.
- alpha:  white emblem silhouette on transparent background (AlphaIconAtlas).
- scene:  static leader screen (FallbackImage of a LeaderScene XML, also written here).
- dawn:   Dawn of Man image.

Emblem sources are a white shape on a transparent background; only their alpha is used.
Requires Pillow.
"""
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
			else:
				cells[cell["index"]] = draw_portrait_cell(base / cell["portrait"])
		for size in atlas["sizes"]:
			sheet = Image.new("RGBA", (size * atlas["columns"], size * atlas["rows"]), (0, 0, 0, 0))
			for index, cell in cells.items():
				sheet.paste(cell.resize((size, size), Image.LANCZOS), ((index % atlas["columns"]) * size, (index // atlas["columns"]) * size))
			path = out_dir / atlas["file"].format(size=size)
			write_dds(sheet, path)
			written.append(path)

	alpha = config.get("alpha")
	if alpha:
		mask = emblem_mask(base / alpha["source"], round(MASTER * DISC))
		master = Image.new("RGBA", (MASTER, MASTER), (255, 255, 255, 0))
		master.putalpha(mask)
		for size in alpha["sizes"]:
			path = out_dir / alpha["file"].format(size=size)
			write_dds(master.resize((size, size), Image.LANCZOS), path)
			written.append(path)

	for key in ("scene", "dawn"):
		entry = config.get(key)
		if entry:
			path = out_dir / entry["file"]
			write_dds(cover(base / entry["source"], entry["width"], entry["height"]), path)
			written.append(path)
			if "xml" in entry:
				xml = out_dir / entry["xml"]
				xml.write_text('<LeaderScene FallbackImage="%s">\n</LeaderScene>\n' % entry["file"], encoding="utf-8")
				written.append(xml)

	for path in written:
		print(path.relative_to(REPO_ROOT))


if __name__ == "__main__":
	if len(sys.argv) != 2:
		sys.exit(__doc__)
	main(sys.argv[1])
