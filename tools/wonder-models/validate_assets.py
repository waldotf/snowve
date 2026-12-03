"""Validate the actual exported sources, atlas bounds and GLB binary data."""
from pathlib import Path
import json
import math
import struct
from PIL import Image
from materials import ATLAS, tile_index

ROOT=Path(__file__).resolve().parent


def validate(folder,stem=None):
    stem=folder.name if stem is None else stem
    vertices=[]; uvs=[]; triangles=[]; material=None
    for line in (folder/(stem+'.obj')).read_text().splitlines():
        fields=line.split()
        if not fields:
            continue
        if fields[0]=='v':
            vertices.append(tuple(map(float,fields[1:])))
        elif fields[0]=='vt':
            uvs.append(tuple(map(float,fields[1:])))
        elif fields[0]=='usemtl':
            material=fields[1]
        elif fields[0]=='f':
            assert len(fields)==4
            vi=[]
            tile=tile_index(material)
            for ref in fields[1:]:
                a,b=map(int,ref.split('/'))
                assert 1<=a<=len(vertices) and 1<=b<=len(uvs)
                vi.append(a-1)
                u,v=uvs[b-1]
                assert tile%4/4<u<(tile%4+1)/4,(folder.name,material,u)
                rows=ATLAS[1]/256
                assert tile//4/rows<1-v<(tile//4+1)/rows,(folder.name,material,v)
            a,b,c=[vertices[i] for i in vi]
            p=[b[i]-a[i] for i in range(3)]; q=[c[i]-a[i] for i in range(3)]
            cross=[p[1]*q[2]-p[2]*q[1],p[2]*q[0]-p[0]*q[2],p[0]*q[1]-p[1]*q[0]]
            assert sum(n*n for n in cross)>1e-12
            triangles.append(vi)
    assert len(uvs)==len(triangles)*3
    assert all(math.isfinite(x) for v in vertices for x in v)
    for name in ('diffuse','normal','height','specular'):
        for ext in ('png','dds'):
            with Image.open(folder/(name+'.'+ext)) as im:
                assert im.size==ATLAS
                im.load()
    raw=(folder/(stem+'.glb')).read_bytes()
    magic,version,size=struct.unpack_from('<III',raw)
    assert magic==0x46546c67 and version==2 and size==len(raw)
    js_size,js_type=struct.unpack_from('<II',raw,12)
    assert js_type==0x4e4f534a and js_size%4==0
    doc=json.loads(raw[20:20+js_size])
    offset=20+js_size
    bin_size,bin_type=struct.unpack_from('<II',raw,offset)
    assert bin_type==0x004e4942 and offset+8+bin_size==len(raw)
    binary=raw[offset+8:]
    for view in doc['bufferViews']:
        assert view['byteOffset']%4==0
        assert view['byteOffset']+view['byteLength']<=len(binary)
    for acc in doc['accessors']:
        assert acc['count']==len(triangles)*3
    view=doc['bufferViews'][doc['accessors'][1]['bufferView']]
    normals=struct.unpack_from('<'+'f'*(view['byteLength']//4),binary,view['byteOffset'])
    assert all(abs(sum(c*c for c in normals[i:i+3])-1)<1e-5 for i in range(0,len(normals),3))
    print(f'{stem}: {len(triangles):,} triangles; OBJ, UV bounds, four map pairs and GLB valid')


if __name__=='__main__':
    for folder in sorted((ROOT/'assets').iterdir()):
        if folder.is_dir():
            validate(folder)
            if (folder/(folder.name+'_hb.obj')).exists():
                validate(folder,folder.name+'_hb')
    manifest=ROOT/'construction-manifest.json'
    if manifest.exists():
        entries=json.loads(manifest.read_text())
        expected={'nine_garrisons','althing','huey_teocalli','tintagel_castle','via_appia'}
        assert {e['completed_model'] for e in entries}==expected and len(entries)==5
        for entry in entries:
            name=entry['completed_model']; folder=ROOT/'assets'/name
            assert entry['name']==name+'_hb' and entry['state']=='UnderConstruction'
            assert (folder/'construction-preview.png').exists()
            shared_vertices={'huey_teocalli':8,'tintagel_castle':142,'via_appia':8}
            if name in shared_vertices:
                def foundation_vertices(stem):
                    lines=(folder/(stem+'.obj')).read_text().splitlines()
                    vertices=[line for line in lines if line.startswith('v ')]
                    return vertices[:shared_vertices[name]]
                assert foundation_vertices(name)==foundation_vertices(name+'_hb'),name+' foundation mismatch'
        print('All five construction states present; shared foundations match completed sources')
