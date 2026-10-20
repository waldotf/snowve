"""Builds the main menu logo (UI/Main Menu/SkirmLogo.dds).

Usage (from the repo root):  python3 tools/logo/build_logo.py [preview.png]

The game's own logo (CivilzationV_Logo.dds) has "Brave New World" baked into the image, so the mod
draws its own: the title in gold capitals and the subtitle between two thin lines, on a transparent
background. The font is Cinzel (SIL Open Font License, see OFL.txt), which is close to the Trajan
lettering of the original logo. The DDS is written in the same format as the other menu textures.
With a path argument, a PNG preview is written as well.
Requires Pillow.
"""
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "tools" / "civart"))
from build_civ_art import write_dds  # noqa: E402

FONT = Path(__file__).resolve().parent / "Cinzel.ttf"
OUT = REPO_ROOT / "UI" / "Main Menu" / "SkirmLogo.dds"

TITLE = "CIVILIZATION V"
SUBTITLE = "DEFIANCE SKIRMISH"

WIDTH, HEIGHT = 630, 200    # Size of the Civ5Logo images in MainMenu.xml and OtherMenu.xml; the bottom stays empty
SCALE = 4                   # drawn at this multiple, then scaled down for smooth edges

GOLD_TOP = (255, 244, 200)
GOLD_MIDDLE = (232, 192, 112)
GOLD_BOTTOM = (150, 100, 40)
OUTLINE = (38, 24, 8)


def font(size, weight):
	result = ImageFont.truetype(str(FONT), size * SCALE)
	result.set_variation_by_axes([weight])
	return result


def text_mask(text, face, tracking):
	"""Alpha mask of the text with extra letter spacing (in final pixels), cropped to the letters."""
	spacing = tracking * SCALE
	width = round(sum(face.getlength(ch) for ch in text) + spacing * (len(text) - 1))
	ascent, descent = face.getmetrics()
	mask = Image.new("L", (width + 4 * SCALE, ascent + descent), 0)
	draw = ImageDraw.Draw(mask)
	x = 2 * SCALE
	for ch in text:
		draw.text((x, 0), ch, font=face, fill=255)
		x += face.getlength(ch) + spacing
	return mask.crop(mask.getbbox())


def gold(mask):
	"""Gold fill with a vertical gradient over the height of the mask."""
	height = mask.height
	gradient = Image.new("RGB", (1, height))
	for y in range(height):
		t = y / max(1, height - 1)
		if t < 0.5:
			a, b, u = GOLD_TOP, GOLD_MIDDLE, t / 0.5
		else:
			a, b, u = GOLD_MIDDLE, GOLD_BOTTOM, (t - 0.5) / 0.5
		gradient.putpixel((0, y), tuple(round(c + (d - c) * u) for c, d in zip(a, b)))
	fill = gradient.resize(mask.size).convert("RGBA")
	fill.putalpha(mask)
	return fill


def place(canvas, mask, center_x, top):
	"""Draws the mask in gold with outline and drop shadow onto the canvas."""
	pad = 8 * SCALE
	big = Image.new("L", (mask.width + 2 * pad, mask.height + 2 * pad), 0)
	big.paste(mask, (pad, pad))
	left = round(center_x - big.width / 2)
	top = top - pad

	shadow = ImageChops.offset(big, 0, 2 * SCALE).filter(ImageFilter.MaxFilter(2 * SCALE + 1)).filter(ImageFilter.GaussianBlur(3 * SCALE))
	layer = Image.new("RGBA", big.size, (0, 0, 0, 0))
	layer.putalpha(shadow.point(lambda v: v * 200 // 255))
	canvas.alpha_composite(layer, (left, top))

	outline = big.filter(ImageFilter.MaxFilter(2 * SCALE - 1))
	layer = Image.new("RGBA", big.size, OUTLINE + (0,))
	layer.putalpha(outline)
	canvas.alpha_composite(layer, (left, top))

	canvas.alpha_composite(gold(mask), (left + pad, top + pad))

	# Light top edge of the letters, as on an engraved metal surface.
	edge = ImageChops.subtract(big, ImageChops.offset(big, 0, SCALE)).point(lambda v: v * 150 // 255)
	layer = Image.new("RGBA", big.size, (255, 255, 240, 0))
	layer.putalpha(edge)
	canvas.alpha_composite(layer, (left, top))


def rule(canvas, x0, x1, y, fade_left):
	"""Thin gold line that fades out towards the outer end."""
	width = x1 - x0
	alpha = Image.new("L", (width, 1))
	for x in range(width):
		t = x / max(1, width - 1)
		alpha.putpixel((x, 0), round(255 * (t if fade_left else 1 - t)))
	alpha = alpha.resize((width, SCALE))
	line = Image.new("RGBA", (width, SCALE), GOLD_MIDDLE + (0,))
	line.putalpha(alpha)
	shadow = Image.new("RGBA", (width, SCALE), (0, 0, 0, 0))
	shadow.putalpha(alpha.point(lambda v: v * 180 // 255))
	canvas.alpha_composite(shadow, (x0, y + SCALE))
	canvas.alpha_composite(line, (x0, y))


def build():
	canvas = Image.new("RGBA", (WIDTH * SCALE, HEIGHT * SCALE), (0, 0, 0, 0))
	center = canvas.width / 2

	title = text_mask(TITLE, font(62, 700), 3)
	title = title.resize((min(title.width, round(canvas.width * 0.92)), title.height), Image.LANCZOS)
	place(canvas, title, center, 30 * SCALE)

	subtitle = text_mask(SUBTITLE, font(24, 700), 6)
	subtitle_top = 30 * SCALE + title.height + 18 * SCALE
	place(canvas, subtitle, center, subtitle_top)

	y = subtitle_top + subtitle.height // 2
	gap = 16 * SCALE
	length = 110 * SCALE
	rule(canvas, round(center - subtitle.width / 2 - gap - length), round(center - subtitle.width / 2 - gap), y, True)
	rule(canvas, round(center + subtitle.width / 2 + gap), round(center + subtitle.width / 2 + gap + length), y, False)

	return canvas.resize((WIDTH, HEIGHT), Image.LANCZOS)


def main():
	logo = build()
	write_dds(logo, OUT)
	print(OUT.relative_to(REPO_ROOT))
	if len(sys.argv) > 1:
		logo.save(sys.argv[1])
		print(sys.argv[1])


if __name__ == "__main__":
	main()
