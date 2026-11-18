"""Draws src/flag.png, the white Terracotta Warrior silhouette for the unit flag (run from this folder: python src/flag.py)."""
from PIL import Image, ImageDraw
W = 512
im = Image.new("RGBA", (W, W), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
w = (255, 255, 255, 255)
# halberd (ji): pole, spear tip, side blade
d.rectangle((352, 40, 370, 492), fill=w)
d.polygon([(361, 0), (346, 52), (376, 52)], fill=w)
d.polygon([(370, 78), (430, 58), (438, 74), (370, 104)], fill=w)
# head and side topknot
d.ellipse((190, 66, 268, 150), fill=w)
d.ellipse((240, 34, 282, 76), fill=w)
d.polygon([(236, 72), (256, 58), (262, 84)], fill=w)
# neck and body: armour vest over a knee-length tunic that flares out
d.rectangle((214, 140, 246, 172), fill=w)
d.polygon([(168, 168), (292, 168), (304, 260), (330, 382), (130, 382), (156, 260)], fill=w)
# legs and shoes
d.rectangle((168, 380, 210, 470), fill=w)
d.rectangle((250, 380, 292, 470), fill=w)
d.polygon([(160, 462), (214, 462), (214, 492), (150, 492)], fill=w)
d.polygon([(246, 462), (300, 462), (314, 492), (246, 492)], fill=w)
# back arm hanging, front arm reaching to the pole
d.polygon([(170, 176), (138, 300), (162, 308), (196, 196)], fill=w)
d.ellipse((134, 292, 170, 328), fill=w)
d.polygon([(262, 176), (352, 214), (348, 248), (254, 214)], fill=w)
d.ellipse((340, 206, 380, 252), fill=w)
im.save("src/flag.png")
