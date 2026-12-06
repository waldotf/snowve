"""Draws the Anthropic emblem: a terminal prompt ">_" as a white shape on transparent background.

Usage (from the repo root): python tools/civart/anthropic/draw_emblem.py
Writes tools/civart/anthropic/src/emblem.png (1024 px), the input of build_civ_art.py.
"""
from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 1024
OUT = Path(__file__).resolve().parent / "src" / "emblem.png"

image = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
draw = ImageDraw.Draw(image)
white = (255, 255, 255, 255)

# ">": a thick chevron, left half of the emblem
stroke = 120
left, top, tip_x, bottom = 150, 230, 520, 794
mid_y = (top + bottom) // 2
draw.line([(left, top), (tip_x, mid_y), (left, bottom)], fill=white, width=stroke, joint="curve")
for x, y in ((left, top), (left, bottom), (tip_x, mid_y)):
	draw.ellipse([x - stroke // 2, y - stroke // 2, x + stroke // 2, y + stroke // 2], fill=white)

# "_": the cursor, a block on the base line
draw.rounded_rectangle([600, 694, 900, 814], radius=24, fill=white)

OUT.parent.mkdir(parents=True, exist_ok=True)
image.save(OUT)
print("wrote", OUT)
