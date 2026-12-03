"""Read only the required template files from a locally installed Civ V FPK.

The original files stay in the ignored local toolchain, never in the mod package.
"""
from pathlib import Path
import argparse
import struct

ROOT=Path(__file__).resolve().parent
# archive -> files needed from it. Halicarnassus is the template (ground decal quads);
# Hagia Sophia and the wonder string database are kept for the older tools.
WANTED={'WonderModels.fpk':{'hagia_sophia.gr2','wondermodels_stringdatabase.gsd'},
        'AncientWondersModels.fpk':{'halicarnassus.gr2'}}


def extract(game):
    for archive_name,wanted in WANTED.items():
        extract_from(game/'Resource/Common'/archive_name,wanted)


def extract_from(archive,wanted):
    target=ROOT/'.toolchain/vanilla';target.mkdir(parents=True,exist_ok=True)
    found=set();total=archive.stat().st_size
    with archive.open('rb') as f:
        header=f.read(14)
        if header[:10]!=b'\x06\0\0\0FPK_\0\0': raise ValueError('Unsupported FPK header')
        count=struct.unpack_from('<I',header,10)[0]
        if count>100000: raise ValueError('Invalid FPK file count')
        for _ in range(count):
            length=struct.unpack('<I',f.read(4))[0]
            if not 0<length<2048: raise ValueError('Invalid FPK filename length')
            name=f.read(length).decode('ascii')
            padding=struct.unpack('<I',f.read(4))[0]
            if padding>3: raise ValueError('Invalid FPK string padding')
            f.read(padding)
            _,size,offset=struct.unpack('<III',f.read(12))
            if offset+size>total: raise ValueError('FPK entry exceeds archive')
            if name in wanted:
                back=f.tell();f.seek(offset);data=f.read(size);f.seek(back)
                if len(data)!=size: raise ValueError('Truncated FPK entry')
                (target/name).write_bytes(data);found.add(name)
                print('Extracted local template:',name)
    if found!=wanted: raise ValueError('Missing template entries: '+str(wanted-found))


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('game',type=Path)
    extract(parser.parse_args().game)
