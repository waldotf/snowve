"""Cuts source/icons.png (3 x 2 square cells) into the inputs of build_civ_art.py.

Usage (from the repo root):  python3 tools/cod-art/split_icons.py

Writes source/cells/cell0.png .. cell5.png (left to right, top to bottom) and
source/emblem.png, the white winged skull of cell 0 on a transparent background
(alpha from brightness, as the AlphaIconAtlas needs). Requires Pillow.
"""
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent


def main():
	sheet = Image.open(HERE / "source" / "icons.png").convert("RGB")
	side = sheet.width / 3
	if abs(side - sheet.height / 2) > 2:
		raise SystemExit("Expected a 3 by 2 square-cell sheet")
	out = HERE / "source" / "cells"
	out.mkdir(exist_ok=True)
	cells = []
	for i in range(6):
		left, top = (i % 3) * side, (i // 3) * side
		cell = sheet.crop((round(left), round(top), round(left + side), round(top + side)))
		cell.save(out / f"cell{i}.png")
		cells.append(cell)
	# Same brightness ramp as the previous build.ps1: dark olive -> transparent, ivory -> opaque.
	alpha = cells[0].convert("L").point(lambda v: max(0, min(255, (v - 100) * 255 // 120)))
	emblem = Image.new("RGBA", cells[0].size, (255, 255, 255, 0))
	emblem.putalpha(alpha)
	emblem.save(HERE / "source" / "emblem.png")


if __name__ == "__main__":
	main()
