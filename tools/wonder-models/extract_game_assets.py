"""Copy named models (gr2 + fxsxml + their textures) out of a local Civ V install.

The files go to the ignored .toolchain/vanilla/<name>/ folder for kitbashing, each GR2 is
exported to OBJ + materials.json in .toolchain/obj/<name>/ (needs Gr2Convert.exe from
build_converter.ps1). Nothing in the game folder is changed. Usage:
    python extract_game_assets.py "C:/.../Sid Meier's Civilization V" brandenburg_gate halicarnassus
"""
from pathlib import Path
import json
import re
import shutil
import struct
import subprocess
import sys

ROOT = Path(__file__).resolve().parent
OUT = ROOT / '.toolchain/vanilla'
OBJ = ROOT / '.toolchain/obj'
EXE = ROOT / '.toolchain/nexus-buddy/NexusBuddy/bin/Release/Gr2Convert.exe'


def entries(archive):
    with archive.open('rb') as f:
        header = f.read(14)
        if header[:10] != b'\x06\0\0\0FPK_\0\0':
            return
        for _ in range(struct.unpack_from('<I', header, 10)[0]):
            length = struct.unpack('<I', f.read(4))[0]
            name = f.read(length).decode('latin1')
            f.read(struct.unpack('<I', f.read(4))[0])
            _, size, offset = struct.unpack('<III', f.read(12))
            yield name.lower(), size, offset


def index(game):
    found = {}
    for fpk in sorted(game.rglob('*.fpk')):
        try:
            for name, size, offset in entries(fpk):
                found.setdefault(name, (fpk, size, offset))
        except struct.error:
            print(f'skipped unreadable archive: {fpk.name}')
    return found


def read(found, name):
    fpk, size, offset = found[name]
    with fpk.open('rb') as f:
        f.seek(offset)
        return f.read(size)


def main(game, names):
    found = index(Path(game))
    for stem in names:
        stem = stem.lower()
        target = OUT / stem
        target.mkdir(parents=True, exist_ok=True)
        wrapper = read(found, stem + '.fxsxml')
        (target / (stem + '.fxsxml')).write_bytes(wrapper)
        wanted = re.findall(rb'file="([^"]+)"', wrapper)
        for ref in wanted:
            ref = ref.decode().lower()
            if ref in found:
                (target / ref).write_bytes(read(found, ref))
            else:
                print(f'{stem}: not in any FPK (loose or built-in): {ref}')
        gr2s = sorted(target.glob('*.gr2'))
        for gr2 in gr2s:
            out = OBJ / stem / gr2.stem
            if out.exists():
                shutil.rmtree(out)
            subprocess.run([str(EXE), '--export-obj', str(gr2), str(out)], check=True,
                           capture_output=True, timeout=180)
            # Materials can name textures the wrapper does not list.
            for mesh in json.loads((out / 'materials.json').read_text()):
                for mat in mesh['materials']:
                    for key in ('diffuse', 'sref'):
                        ref = mat[key].replace('\\', '/').split('/')[-1].lower()
                        if ref and not (target / ref).exists() and ref in found:
                            (target / ref).write_bytes(read(found, ref))
        print(f'{stem}: {len(list(target.iterdir()))} files -> {target}, OBJ in {OBJ / stem}')


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2:])
