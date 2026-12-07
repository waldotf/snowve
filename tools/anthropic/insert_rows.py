"""Inserts the rows of a delta XML (GameData > Table > Row) at the end of the same tables in a target file.

Usage (from the repo root):
  python tools/anthropic/insert_rows.py tools/anthropic/gameplay-rows.xml Override/CIV5Units.xml
  python tools/anthropic/insert_rows.py tools/anthropic/text-rows.xml Override/CIV5Units_Mongol.xml

Each row is written on one line with two spaces of indentation, like the other new-civ rows. The target's
line endings are kept. A row that is already in the target (same text) is skipped, so running it twice
changes nothing. Fails if a table is missing from the target or appears more than once at the top level.
"""
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path


def row_text(row):
	text = ET.tostring(row, encoding="unicode").strip()
	return re.sub(r">\s+<", "><", text)


def main(delta_path, target_path):
	delta = ET.parse(delta_path).getroot()
	target = Path(target_path)
	data = target.read_bytes().decode("utf-8")
	newline = "\r\n" if "\r\n" in data else "\n"
	added = skipped = 0
	for table in delta:
		closes = [m.start() for m in re.finditer(r"(?m)^[ \t]*</%s>[ \t]*\r?$" % re.escape(table.tag), data)]
		if len(closes) != 1:
			raise SystemExit("table %s: %d closing tags in %s" % (table.tag, len(closes), target_path))
		lines = []
		for row in table:
			text = row_text(row)
			if text in data:
				skipped += 1
				continue
			lines.append("  " + text + newline)
			added += 1
		data = data[:closes[0]] + "".join(lines) + data[closes[0]:]
	target.write_bytes(data.encode("utf-8"))
	print("%s: %d rows added, %d already there" % (target_path, added, skipped))


if __name__ == "__main__":
	main(sys.argv[1], sys.argv[2])
