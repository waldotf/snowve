"""Shrinks the art of the fantasy civs (Warhammer Empire/Ogres, LotR Rohan/Gondor/Mordor/Isengard).

Usage (from the repo root, Pillow needed):  python3 tools/civart/slim_fantasy_art.py

1. LotR: the Middle Earth Civilizations icon and alpha sheets are 8x8 grids for all MEC civs, of which
   the mod uses eight cells. They are repacked from the MEC originals in tools/civart/lotr/mec/Art into
   LOTR_ICON_ATLAS (4x2: 0 Rohan, 1 Gondor, 2 Mordor, 3 Isengard emblems, 4 Rohirrim, 5 Mearas
   Stables; cells 6-7 empty) and LOTR_ALPHA_ATLAS (2x2: the four emblems in the same order), written to
   Mods/LotR as uncompressed BGRA like build_civ_art.py.
2. Warhammer: the Workshop atlases are 8x8 (or 4x4) grids of which only cell 0 is used. Every
   WHEMPIRE_*/WHOGRE_* atlas file is cut down to that one cell (in place).
3. The large single images (LotR leader screens and Dawn of Man) are re-encoded as DXT1.

The XML rows are changed separately (IconsPerRow/IconsPerColumn, atlas names, PortraitIndex).
"""
import re
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_civ_art import write_dds  # noqa: E402

REPO = Path(__file__).resolve().parents[2]
MEC = REPO / "tools/civart/lotr/mec/Art"
LOTR = REPO / "Mods/LotR"

ICON_CELLS = [0, 48, 24, 8, 2, 3]   # MEC cell of each new cell index
ALPHA_CELLS = [0, 48, 24, 8]
ICON_SIZES = [256, 214, 128, 80, 64, 45, 32]
ALPHA_SIZES = [256, 214, 128, 80, 64, 48, 45, 32, 24, 16]


def cells_from(sheet_path, cells, src=256, grid=8):
	sheet = Image.open(sheet_path).convert("RGBA")
	assert sheet.size == (src * grid, src * grid), (sheet_path, sheet.size)
	return [sheet.crop(((c % grid) * src, (c // grid) * src, (c % grid + 1) * src, (c // grid + 1) * src)) for c in cells]


def pack(cells, columns, rows, sizes, pattern):
	for size in sizes:
		out = Image.new("RGBA", (size * columns, size * rows), (0, 0, 0, 0))
		for i, cell in enumerate(cells):
			out.paste(cell.resize((size, size), Image.LANCZOS), ((i % columns) * size, (i // columns) * size))
		write_dds(out, LOTR / pattern.format(size=size))
		print(LOTR / pattern.format(size=size))


def lotr():
	pack(cells_from(MEC / "MECIconAtlas256.dds", ICON_CELLS), 4, 2, ICON_SIZES, "LotRIconAtlas_{size}.dds")
	pack(cells_from(MEC / "MECIconAtlasAlpha256.dds", ALPHA_CELLS), 2, 2, ALPHA_SIZES, "LotRAlphaAtlas_{size}.dds")


def warhammer():
	xml = (REPO / "Override/CIV5Units.xml").read_text(encoding="utf-8")
	rows = re.findall(r"<Row><Atlas>(WH(?:EMPIRE|OGRE)_[A-Z_]+)</Atlas><IconSize>(\d+)</IconSize><Filename>([^<]+)</Filename>"
	                  r"<IconsPerRow>(\d+)</IconsPerRow><IconsPerColumn>(\d+)</IconsPerColumn></Row>", xml)
	for atlas, size, filename, columns, rows_ in rows:
		size, columns, rows_ = int(size), int(columns), int(rows_)
		path = next(REPO.glob("Mods/**/" + filename))
		image = Image.open(path)
		if image.size == (size, size):
			continue
		assert image.size == (size * columns, size * rows_), (path, image.size)
		write_dds(image.convert("RGBA").crop((0, 0, size, size)), path)
		print(path, "->", size)


def compress():
	targets = list(LOTR.glob("LotR*_DoM.dds")) + list((REPO / "Mods/Lek Mod/Civilization Art").glob("LotR*/LotR*_Diplo.dds"))
	for path in targets:
		if path.read_bytes()[84:88] == b"DXT1":
			continue  # already compressed; re-encoding would only lose quality
		image = Image.open(path).convert("RGB")
		image.save(path, pixel_format="DXT1")
		print(path, "DXT1")


if __name__ == "__main__":
	lotr()
	warhammer()
	compress()
