"""Draws the Pokemon art in a flat anime look: bright colors, black outlines, one shade per part.

Usage (from the repo root):  python3 tools/civart/pokemon/draw_cartoon.py
Then build the DDS files:    python3 tools/civart/build_civ_art.py tools/civart/pokemon/civart.json

Writes into src/cartoon/:
- pokeball.png:  Poke Ball on a sky background (fallback; the civ icon uses src/codex/pokeball.png).
- emblem.png:    Poke Ball silhouette, white on transparent (alpha icon).
- ash.png:       the trainer, head and shoulders (leader icon).
- pikachu.png:   Pikachu, head and shoulders (unit icon of the Pikachu).
- gym.png:       a Pokemon Gym building (fallback; the Gym icon uses src/codex/gym.png).
- flag.png:      Pikachu head silhouette, white on transparent (unit flag).
- dawn.png:      Pikachu and a Poke Ball on a sunny hill (fallback; the Dawn of Man uses src/codex/dawn.png).

Everything is drawn here from ellipses and polygons; no outside artwork. Requires Pillow.
"""
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

BASE = Path(__file__).resolve().parent
OUT = BASE / "src" / "cartoon"
SS = 2                      # drawn at 2x, then scaled down for smooth edges
LINE = (24, 20, 28)

YELLOW = (255, 214, 38)
YELLOW_SHADE = (226, 166, 20)
RED = (226, 36, 36)
RED_SHADE = (170, 22, 30)
WHITE = (250, 250, 250)
WHITE_SHADE = (200, 206, 222)
SKIN = (255, 216, 178)
SKIN_SHADE = (232, 170, 132)
HAIR = (34, 30, 44)
JACKET = (40, 92, 200)
JACKET_SHADE = (26, 60, 150)
GREEN = (46, 170, 80)


class Canvas:
	"""An RGBA image with coordinates in output pixels, drawn internally at SS times the size."""

	def __init__(self, width, height, background=None):
		self.w, self.h = width, height
		self.image = Image.new("RGBA", (width * SS, height * SS), (background or (0, 0, 0)) + ((255,) if background else (0,)))

	def mask(self):
		return Image.new("L", self.image.size, 0)

	def s(self, points):
		return [(x * SS, y * SS) for x, y in points]

	def ellipse(self, box, mask=None):
		mask = mask or self.mask()
		x0, y0, x1, y1 = box
		ImageDraw.Draw(mask).ellipse((x0 * SS, y0 * SS, x1 * SS, y1 * SS), fill=255)
		return mask

	def circle(self, cx, cy, r, mask=None):
		return self.ellipse((cx - r, cy - r, cx + r, cy + r), mask)

	def polygon(self, points, mask=None):
		mask = mask or self.mask()
		ImageDraw.Draw(mask).polygon(self.s(points), fill=255)
		return mask

	def rect(self, box, mask=None, radius=0):
		mask = mask or self.mask()
		x0, y0, x1, y1 = box
		ImageDraw.Draw(mask).rounded_rectangle((x0 * SS, y0 * SS, x1 * SS, y1 * SS), radius=radius * SS, fill=255)
		return mask

	def line(self, points, width, mask=None, curve=True):
		mask = mask or self.mask()
		ImageDraw.Draw(mask).line(self.s(points), fill=255, width=round(width * SS), joint="curve" if curve else None)
		for x, y in (points[0], points[-1]):
			r = width / 2
			ImageDraw.Draw(mask).ellipse(((x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS), fill=255)
		return mask

	def fill(self, mask, color, alpha=255):
		layer = Image.new("RGBA", self.image.size, color + (0,))
		layer.putalpha(mask if alpha == 255 else mask.point(lambda v: v * alpha // 255))
		self.image.alpha_composite(layer)

	def part(self, mask, color, outline=6.0, shade=None, light=(-1, -1)):
		"""Outlined shape; shade adds the color of the side away from the light."""
		if outline:
			self.fill(grow(mask, outline), LINE)
		self.fill(mask, color)
		if shade:
			dx, dy = light
			offset = ImageChops.offset(mask, round(dx * shade[1] * SS), round(dy * shade[1] * SS))
			self.fill(ImageChops.subtract(mask, offset), shade[0])

	def result(self):
		return self.image.resize((self.w, self.h), Image.LANCZOS)


def grow(mask, width):
	"""The mask grown by about width output pixels (blur, then threshold)."""
	radius = width * SS
	blurred = mask.filter(ImageFilter.GaussianBlur(radius / 2))
	return blurred.point(lambda v: 255 if v > 6 else 0)


def inter(a, b):
	return ImageChops.multiply(a, b)


def minus(a, b):
	return ImageChops.subtract(a, b)


def union(*masks):
	out = masks[0]
	for m in masks[1:]:
		out = ImageChops.lighter(out, m)
	return out


def rotated_ellipse(canvas, cx, cy, rx, ry, angle):
	points = []
	for i in range(72):
		t = 2 * math.pi * i / 72
		x, y = rx * math.cos(t), ry * math.sin(t)
		a = math.radians(angle)
		points.append((cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a)))
	return canvas.polygon(points)


def sky(canvas, top=(92, 170, 245), bottom=(196, 232, 255)):
	gradient = Image.linear_gradient("L").resize(canvas.image.size)
	a = Image.new("RGBA", canvas.image.size, top + (255,))
	b = Image.new("RGBA", canvas.image.size, bottom + (255,))
	canvas.image.alpha_composite(Image.composite(b, a, gradient))


def burst(canvas, cx, cy, color, rays=16, alpha=70):
	"""Sun rays behind a subject, as on Pokemon card art."""
	mask = canvas.mask()
	r = max(canvas.w, canvas.h) * 1.5
	for i in range(rays):
		a0 = 2 * math.pi * i / rays
		a1 = a0 + math.pi / rays
		canvas.polygon([(cx, cy), (cx + r * math.cos(a0), cy + r * math.sin(a0)), (cx + r * math.cos(a1), cy + r * math.sin(a1))], mask)
	canvas.fill(mask, color, alpha)


def cloud(canvas, x, y, scale):
	m = canvas.mask()
	for dx, dy, r in ((0, 0, 40), (45, -22, 50), (95, -5, 42), (135, 8, 30), (55, 15, 40)):
		canvas.circle(x + dx * scale, y + dy * scale, r * scale, m)
	canvas.part(m, WHITE, outline=0, shade=(WHITE_SHADE, 8 * scale), light=(0, -1))


# --- Poke Ball -------------------------------------------------------------------------------------

def pokeball(canvas, cx, cy, r, outline=None):
	outline = outline or r * 0.06
	ball = canvas.circle(cx, cy, r)
	canvas.fill(grow(ball, outline), LINE)
	top = inter(ball, canvas.rect((cx - r - 5, cy - r - 5, cx + r + 5, cy)))
	bottom = minus(ball, top)
	canvas.part(top, RED, outline=0, shade=(RED_SHADE, r * 0.16))
	canvas.part(bottom, WHITE, outline=0, shade=(WHITE_SHADE, r * 0.16))
	band = inter(ball, canvas.rect((cx - r - 5, cy - r * 0.09, cx + r + 5, cy + r * 0.09)))
	canvas.fill(band, LINE)
	canvas.fill(canvas.circle(cx, cy, r * 0.34), LINE)
	canvas.part(canvas.circle(cx, cy, r * 0.24), WHITE, outline=0, shade=(WHITE_SHADE, r * 0.05))
	canvas.fill(canvas.circle(cx, cy, r * 0.14), WHITE)
	# Highlight on the red half.
	canvas.fill(rotated_ellipse(canvas, cx - r * 0.45, cy - r * 0.52, r * 0.2, r * 0.1, -40), WHITE, 200)


def draw_pokeball_icon():
	c = Canvas(1024, 1024)
	sky(c)
	burst(c, 512, 512, (255, 255, 255), 20, 60)
	pokeball(c, 512, 512, 330)
	return c.result()


def draw_emblem():
	c = Canvas(1024, 1024)
	r, cx, cy = 480, 512, 512
	ball = c.circle(cx, cy, r)
	band = c.rect((0, cy - r * 0.1, 1024, cy + r * 0.1))
	ring = c.circle(cx, cy, r * 0.38)
	shape = minus(minus(ball, band), ring)
	shape = union(shape, c.circle(cx, cy, r * 0.22))
	out = Image.new("RGBA", c.image.size, (255, 255, 255, 0))
	out.putalpha(shape)
	return out.resize((1024, 1024), Image.LANCZOS)


# --- Pikachu ---------------------------------------------------------------------------------------

def pikachu_head(c, cx, cy, s, mouth=True):
	"""Pikachu's head centred at (cx, cy); s = 1 is a head 520 px wide."""
	def P(x, y):
		return (cx + x * s, cy + y * s)

	ears = []
	for side in (-1, 1):
		ear = rotated_ellipse(c, *P(side * 190, -330), 78 * s, 250 * s, side * 28)
		tip_line = [P(side * 120, -470), P(side * 400, -380), P(side * 420, -700), P(side * 60, -700)]
		tip = inter(ear, c.polygon(tip_line))
		ears.append((ear, tip))
	for ear, tip in ears:
		c.part(ear, YELLOW, outline=7 * s, shade=(YELLOW_SHADE, 22 * s))
		c.fill(tip, LINE)

	head = c.ellipse((*P(-260, -200), *P(260, 210)))
	jowl = c.ellipse((*P(-240, -40), *P(240, 230)))
	head = union(head, jowl)
	c.part(head, YELLOW, outline=7 * s, shade=(YELLOW_SHADE, 30 * s))

	for side in (-1, 1):
		c.part(c.circle(*P(side * 178, 70), 52 * s), (232, 48, 40), outline=0, shade=((196, 30, 30), 10 * s))
		eye = c.ellipse((*P(side * 105 - 42, -70), *P(side * 105 + 42, 18)))
		c.fill(eye, LINE)
		c.fill(c.circle(*P(side * 105 - 12, -42), 17 * s), WHITE)
	c.fill(c.ellipse((*P(-14, 8), *P(14, 24))), LINE)
	if mouth:
		open_mouth = inter(c.ellipse((*P(-62, 20), *P(62, 130))), c.rect((*P(-80, 50), *P(80, 140))))
		c.part(open_mouth, (150, 30, 40), outline=5 * s)
		c.fill(inter(open_mouth, c.ellipse((*P(-38, 82), *P(38, 150)))), (240, 110, 120))
		c.fill(c.line([P(-70, 44), P(-36, 58), P(0, 44), P(36, 58), P(70, 44)], 9 * s), LINE)
	return head


def pikachu_body(c, cx, cy, s, arms=True):
	def P(x, y):
		return (cx + x * s, cy + y * s)

	body = c.ellipse((*P(-200, -80), *P(200, 330)))
	c.part(body, YELLOW, outline=7 * s, shade=(YELLOW_SHADE, 28 * s))
	if arms:
		for side in (-1, 1):
			arm = rotated_ellipse(c, *P(side * 115, 60), 42 * s, 90 * s, -side * 35)
			c.part(arm, YELLOW, outline=6 * s, shade=(YELLOW_SHADE, 12 * s))


def lightning_tail(c, x, y, s):
	def P(px, py):
		return (x + px * s, y + py * s)

	base = c.polygon([P(0, 0), P(60, -10), P(70, -120), P(30, -110)])
	c.part(base, (150, 96, 40), outline=6 * s)
	tail = c.polygon([P(30, -110), P(70, -120), P(160, -190), P(110, -230), P(230, -330), P(330, -470),
	                  P(170, -400), P(210, -330), P(90, -260), P(120, -220)])
	c.part(tail, YELLOW, outline=7 * s, shade=(YELLOW_SHADE, 14 * s))


def draw_pikachu_icon():
	c = Canvas(1024, 1024)
	sky(c, (255, 200, 60), (255, 240, 170))
	burst(c, 512, 560, (255, 255, 255), 18, 80)
	pikachu_body(c, 512, 900, 0.95, arms=False)
	pikachu_head(c, 512, 640, 0.85)
	return c.result()


def draw_flag_symbol():
	c = Canvas(1024, 1024)
	s, cx, cy = 1.0, 512, 640
	shape = union(c.ellipse((cx - 280, cy - 190, cx + 280, cy + 200)), c.ellipse((cx - 250, cy - 20, cx + 250, cy + 240)))
	for side in (-1, 1):
		shape = union(shape, rotated_ellipse(c, cx + side * 250, cy - 290, 72, 230, side * 42))
	out = Image.new("RGBA", c.image.size, (255, 255, 255, 0))
	out.putalpha(shape)
	return out.resize((1024, 1024), Image.LANCZOS)


# --- Trainer ---------------------------------------------------------------------------------------

def draw_ash_icon():
	c = Canvas(1024, 1024)
	sky(c, (110, 190, 250), (210, 238, 255))
	burst(c, 512, 470, (255, 255, 255), 18, 55)

	# Jacket, collar, shirt.
	body = c.polygon([(150, 1024), (210, 830), (340, 760), (684, 760), (814, 830), (874, 1024)])
	c.part(body, JACKET, outline=7, shade=(JACKET_SHADE, 30))
	shirt = c.polygon([(400, 760), (624, 760), (560, 1024), (464, 1024)])
	c.part(shirt, (36, 36, 44), outline=5)
	for side in (-1, 1):
		collar = c.polygon([(512 + side * 120, 750), (512 + side * 210, 790), (512 + side * 150, 900), (512 + side * 70, 800)])
		c.part(collar, WHITE, outline=6, shade=(WHITE_SHADE, 10))
	neck = c.rect((452, 640, 572, 790), radius=30)
	c.part(neck, SKIN, outline=6, shade=(SKIN_SHADE, 40), light=(0, -1))

	# Spiky hair behind the face.
	spikes = [(300, 400), (196, 470), (290, 520), (210, 620), (318, 610), (290, 720), (380, 650), (512, 600),
	          (644, 650), (734, 720), (706, 610), (814, 620), (734, 520), (828, 470), (724, 400)]
	c.part(c.polygon(spikes), HAIR, outline=6)

	for side in (-1, 1):
		ear = c.ellipse((512 + side * 205 - 34, 440, 512 + side * 205 + 34, 560))
		c.part(ear, SKIN, outline=6, shade=(SKIN_SHADE, 10))
	face = union(c.ellipse((312, 300, 712, 680)), c.polygon([(330, 520), (694, 520), (600, 690), (512, 720), (424, 690)]))
	c.part(face, SKIN, outline=7, shade=(SKIN_SHADE, 22))

	# Bangs under the cap.
	bangs = c.polygon([(320, 360), (704, 360), (690, 440), (640, 410), (600, 460), (560, 405), (512, 455),
	                   (470, 405), (420, 460), (390, 410), (334, 450)])
	c.part(bangs, HAIR, outline=5)

	# Eyes, brows, cheek marks, mouth.
	for side in (-1, 1):
		ex = 512 + side * 92
		white = c.ellipse((ex - 46, 470, ex + 46, 560))
		c.part(white, WHITE, outline=6)
		c.fill(inter(white, c.ellipse((ex - 34 - side * 4, 476, ex + 34 - side * 4, 560))), (92, 56, 32))
		c.fill(inter(white, c.ellipse((ex - 18 - side * 4, 496, ex + 18 - side * 4, 548))), LINE)
		c.fill(c.circle(ex - 12, 498, 10), WHITE)
		c.fill(c.line([(ex - side * 52, 452), (ex, 440), (ex + side * 50, 448)], 16), HAIR)
		mx = 512 + side * 150
		c.fill(c.line([(mx - 18, 588), (mx, 600), (mx - 14, 612)], 6, curve=False), (150, 80, 60))
	mouth = inter(c.ellipse((450, 590, 574, 680)), c.rect((440, 620, 584, 690)))
	c.part(mouth, (150, 30, 40), outline=5)
	c.fill(inter(mouth, c.rect((450, 620, 574, 636))), WHITE)

	# Cap: red crown, white front panel with a green mark, red brim.
	crown = inter(c.ellipse((300, 170, 724, 560)), c.rect((290, 160, 734, 380)))
	c.part(crown, RED, outline=7, shade=(RED_SHADE, 22))
	panel = inter(crown, c.ellipse((392, 160, 632, 470)))
	c.part(panel, WHITE, outline=5, shade=(WHITE_SHADE, 12))
	mark = minus(c.circle(512, 296, 52), c.circle(512, 296, 30))
	mark = minus(mark, c.rect((512, 296, 580, 360)))
	c.fill(mark, GREEN)
	brim = inter(c.ellipse((280, 330, 744, 440)), c.rect((270, 370, 754, 450)))
	brim = union(brim, c.rect((296, 360, 728, 392), radius=12))
	c.part(brim, RED, outline=7, shade=(RED_SHADE, 10), light=(0, -1))
	return c.result()


# --- Gym -------------------------------------------------------------------------------------------

def draw_gym_icon():
	c = Canvas(1024, 1024)
	sky(c)
	cloud(c, 120, 220, 1.1)
	cloud(c, 660, 160, 0.9)
	ground = c.ellipse((-300, 760, 1324, 1400))
	c.part(ground, (110, 200, 80), outline=0, shade=((80, 160, 60), 20), light=(0, -1))
	path = c.polygon([(452, 1024), (572, 1024), (556, 800), (468, 800)])
	c.fill(path, (226, 200, 150))

	wall = c.rect((190, 470, 834, 820))
	c.part(wall, (236, 230, 220), outline=7, shade=((196, 190, 186), 26))
	for x in (230, 690):
		c.part(c.rect((x, 560, x + 104, 660), radius=6), (120, 196, 240), outline=5)
		c.fill(c.rect((x + 50, 560, x + 54, 660)), LINE)
	door = c.rect((424, 600, 600, 820), radius=10)
	c.part(door, (90, 160, 220), outline=6, shade=((60, 120, 190), 14))
	c.fill(c.rect((509, 600, 515, 820)), LINE)
	roof = c.polygon([(140, 480), (884, 480), (790, 330), (234, 330)])
	c.part(roof, RED, outline=7, shade=(RED_SHADE, 24), light=(0, -1))
	sign = c.rect((330, 250, 694, 340), radius=18)
	c.part(sign, (40, 80, 170), outline=6, shade=((26, 56, 130), 12))
	pokeball(c, 512, 320, 120, outline=7)
	return c.result()


# --- Dawn of Man -----------------------------------------------------------------------------------

def draw_dawn():
	c = Canvas(1536, 1152)
	sky(c, (70, 150, 240), (200, 236, 255))
	burst(c, 1150, 260, (255, 250, 210), 22, 45)
	c.fill(c.circle(1150, 260, 90), (255, 244, 170))
	cloud(c, 120, 200, 1.4)
	cloud(c, 620, 130, 1.0)
	cloud(c, 1300, 420, 0.9)
	mountains = c.polygon([(-80, 700), (0, 600), (220, 430), (380, 600), (560, 380), (800, 640), (1000, 470), (1240, 650), (1536, 450), (1640, 400), (1640, 900), (-80, 900)])
	c.part(mountains, (126, 150, 210), outline=0, shade=((100, 120, 186), 30))
	far = c.ellipse((-400, 620, 1100, 1250))
	far = union(far, c.ellipse((700, 660, 2100, 1300)))
	c.part(far, (120, 200, 90), outline=6, shade=((90, 170, 70), 30), light=(0, -1))
	near = c.ellipse((-200, 840, 1900, 1700))
	c.part(near, (96, 182, 70), outline=6, shade=((72, 150, 56), 30), light=(0, -1))
	# Grass tufts.
	for x, y in ((180, 980), (420, 1040), (1250, 1000), (1420, 1080), (900, 1100)):
		blades = c.polygon([(x - 30, y), (x - 20, y - 50), (x - 6, y - 8), (x + 4, y - 64), (x + 14, y - 6), (x + 30, y - 44), (x + 34, y)])
		c.part(blades, (70, 160, 60), outline=4)
	# Pikachu on the hill, Poke Ball beside it.
	lightning_tail(c, 845, 860, 1.0)
	pikachu_body(c, 760, 830, 0.62)
	for side in (-1, 1):
		foot = c.ellipse((760 + side * 70 - 50, 1000, 760 + side * 70 + 50, 1040))
		c.part(foot, YELLOW, outline=5, shade=(YELLOW_SHADE, 6))
	pikachu_head(c, 760, 660, 0.62)
	pokeball(c, 1060, 980, 70, outline=6)
	return c.result()


def main():
	OUT.mkdir(parents=True, exist_ok=True)
	draw_pokeball_icon().save(OUT / "pokeball.png")
	draw_emblem().save(OUT / "emblem.png")
	draw_ash_icon().save(OUT / "ash.png")
	draw_pikachu_icon().save(OUT / "pikachu.png")
	draw_gym_icon().save(OUT / "gym.png")
	draw_flag_symbol().save(OUT / "flag.png")
	draw_dawn().save(OUT / "dawn.png")
	for path in sorted(OUT.glob("*.png")):
		print(path.relative_to(BASE))


if __name__ == "__main__":
	main()
