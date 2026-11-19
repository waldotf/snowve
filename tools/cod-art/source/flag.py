"""Draws source/flag.png, the white 360 No-scoper silhouette for the unit flag: a crossbow inside a
circular arrow, like the unit's icon (run from tools/cod-art: python source/flag.py)."""
import math
from PIL import Image, ImageDraw

W = 512
C = W / 2
im = Image.new("RGBA", (W, W), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
WHITE = (255, 255, 255, 255)
CLEAR = (0, 0, 0, 0)

# Circular arrow: a thick ring with a gap at the upper left, the arrowhead at the clockwise end.
R_OUT, R_IN = 224, 180
START, END = 250, 200 + 360 - 30     # degrees, PIL convention (0 = right, clockwise)
d.pieslice((C - R_OUT, C - R_OUT, C + R_OUT, C + R_OUT), START, END, fill=WHITE)
d.pieslice((C - R_IN, C - R_IN, C + R_IN, C + R_IN), START - 1, END + 1, fill=CLEAR)
a = math.radians(END)
r_mid = (R_OUT + R_IN) / 2
head = [
	(C + (R_OUT + 28) * math.cos(a), C + (R_OUT + 28) * math.sin(a)),
	(C + (R_IN - 28) * math.cos(a), C + (R_IN - 28) * math.sin(a)),
	(C + r_mid * math.cos(a + math.radians(26)), C + r_mid * math.sin(a + math.radians(26))),
]
head = [(min(max(x, 0), W - 1), min(max(y, 0), W - 1)) for x, y in head]
d.polygon(head, fill=WHITE)

# Crossbow in its own frame (x along the stock towards the bolt tip, y across), turned so the tip
# points to the upper right.
ANGLE = math.radians(-45)
SCALE = 0.84
def to_image(points):
	return [(C + SCALE * (x * math.cos(ANGLE) - y * math.sin(ANGLE)), C + SCALE * (x * math.sin(ANGLE) + y * math.cos(ANGLE))) for x, y in points]
def poly(points):
	d.polygon(to_image(points), fill=WHITE)
def thick(points, width):
	pts = to_image(points)
	d.line(pts, fill=WHITE, width=width, joint="curve")
	for x, y in (pts[0], pts[-1]):
		d.ellipse((x - width / 2, y - width / 2, x + width / 2, y + width / 2), fill=WHITE)

poly([(-175, -22), (70, -22), (70, 22), (-175, 22)])                 # stock
poly([(-190, -40), (-130, -26), (-130, 26), (-190, 40)])             # butt
poly([(-60, 20), (-30, 20), (-40, 62), (-62, 62)])                   # trigger grip
poly([(70, -11), (150, -11), (150, 11), (70, 11)])                   # bolt shaft
poly([(140, -30), (192, 0), (140, 30)])                              # bolt tip
ys = [y / 2 for y in range(-260, 261, 4)]                           # prod, arms bent back
poly([(66 - (y * y) / 260, y) for y in ys] + [(40 - (y * y) / 260, y) for y in reversed(ys)])
for y in (-130, 130):
	thick([(53 - (y * y) / 260, y), (53 - (y * y) / 260, y)], 26)
thick([(53 - 130 * 130 / 260, -130), (-30, 0), (53 - 130 * 130 / 260, 130)], 12)  # string

im.save("source/flag.png")
