"""Draws the Christian Empire emblem: a Latin cross with flared ends as a white shape on transparent background.

Usage (from the repo root): python tools/civart/christian/draw_emblem.py
Writes tools/civart/christian/src/emblem.png (1024 px), the input of build_civ_art.py.
"""
from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 1024
SCALE = 4  # draw large, then shrink for smooth edges
OUT = Path(__file__).resolve().parent / "src" / "emblem.png"

S = SIZE * SCALE
image = Image.new("RGBA", (S, S), (0, 0, 0, 0))
draw = ImageDraw.Draw(image)
white = (255, 255, 255, 255)


def p(x, y):
	return (x * SCALE, y * SCALE)


cx = 512          # vertical beam centre
cy = 380          # cross bar centre
half = 62         # half width of the beams at the crossing
flare = 112       # half width of the beams at their ends
top, bottom = 90, 940
left, right = 250, 774

# Vertical beam: narrow at the crossing, flared at both ends.
draw.polygon([p(cx - flare, top), p(cx + flare, top), p(cx + half, cy), p(cx + half, bottom - 260),
	p(cx + flare + 10, bottom), p(cx - flare - 10, bottom), p(cx - half, bottom - 260), p(cx - half, cy)], fill=white)
# Cross bar: flared at both ends.
draw.polygon([p(left, cy - flare), p(cx, cy - half), p(right, cy - flare), p(right, cy + flare),
	p(cx, cy + half), p(left, cy + flare)], fill=white)
# Solid centre square so the crossing has no notches.
draw.rectangle([p(cx - half, cy - half), p(cx + half, cy + half)], fill=white)

OUT.parent.mkdir(parents=True, exist_ok=True)
image.resize((SIZE, SIZE), Image.LANCZOS).save(OUT)
print(OUT)
