"""Export the OBJ sources to Nexus Buddy's documented BR2 importer layout.

Static scene geometry, one rigid root, per-face normals and UV-derived tangent
frames. Fixed decimal notation is required by the legacy importer's parser.
"""
from pathlib import Path
import math

ROOT=Path(__file__).resolve().parent


def cross(a,b):
    return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])


def unit(v):
    length=math.sqrt(sum(x*x for x in v))
    if length<1e-12:
        raise ValueError('Degenerate tangent frame')
    return tuple(x/length for x in v)


def export(source,target,bone,scale=24,height=1.0):
    vertices=[];uvs=[];faces=[]
    for line in source.read_text().splitlines():
        s=line.split()
        if not s: continue
        if s[0]=='v':
            x,y,z=(float(v) for v in s[1:4])
            vertices.append((x*scale,y*scale,z*scale*height))
        elif s[0]=='vt': uvs.append(tuple(map(float,s[1:])))
        elif s[0]=='f': faces.append([tuple(int(i)-1 for i in x.split('/')) for x in s[1:]])
    identity=[1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1]
    lines=['// Original wonder source for Nexus Buddy 2','skeleton',
           '0 "'+bone+'" '+' '.join(str(x) for x in [-1,0,0,0,0,0,0,1]+identity),
           'meshes:1','mesh:"'+source.stem+'"','vertices']
    for face in faces:
        p=[vertices[i] for i,_ in face]
        # OBJ V is up; BR2/Granny texture coordinates use V down.
        uv=[(uvs[j][0],1-uvs[j][1]) for _,j in face]
        e1=[p[1][k]-p[0][k] for k in range(3)];e2=[p[2][k]-p[0][k] for k in range(3)]
        n=unit(cross(e1,e2))
        d1=[uv[1][k]-uv[0][k] for k in range(2)];d2=[uv[2][k]-uv[0][k] for k in range(2)]
        determinant=d1[0]*d2[1]-d2[0]*d1[1]
        if abs(determinant)<1e-12: raise ValueError('Degenerate UV triangle')
        tangent=unit([(d2[1]*e1[k]-d1[1]*e2[k])/determinant for k in range(3)])
        binormal=unit([(d1[0]*e2[k]-d2[0]*e1[k])/determinant for k in range(3)])
        for i in range(3):
            values=list(p[i])+list(n)+list(uv[i])+[0,0,0,0,255,0,0,0]+list(tangent)+list(binormal)
            lines.append(' '.join(str(int(x)) if 8<=k<16 else format(x,'.8f') for k,x in enumerate(values)))
    lines.append('triangles')
    lines.extend(f'{i*3} {i*3+1} {i*3+2}' for i in range(len(faces)))
    lines.append('end')
    target.parent.mkdir(parents=True,exist_ok=True)
    target.write_text('\n'.join(lines)+'\n')
    return len(faces)


# Template: the Mausoleum of Halicarnassus GR2 (a DLC wonder with ground decal quads).
# One source unit is WORLD_PER_UNIT units in game: 1.2 until W1, 1.44 in W3, now 1.6x the
# original. ART_SCALE is the fScale in the art defines; it also sizes the template's ground
# quad (158 mesh units, about 40 world units at 0.25), which must cover every footprint.
WORLD_PER_UNIT=1.92
ART_SCALE=0.25
BR2_SCALE=WORLD_PER_UNIT/ART_SCALE
# Vertical stretch of the buildings only (footprints and ground decals keep their size):
# vanilla wonders are about as tall as they are wide, the low-poly sources much flatter.
HEIGHT_SCALE=1.5
STATES=(('','Halicarnassus'),('_hb','HB_Halicarnassus'))


if __name__=='__main__':
    for name in ('nine_garrisons','althing','huey_teocalli','tintagel_castle','via_appia'):
        for suffix,bone in STATES:
            stem=name+suffix
            count=export(ROOT/'assets'/name/(stem+'.obj'),ROOT/'.toolchain/br2'/(stem+'.br2'),bone,BR2_SCALE,HEIGHT_SCALE)
            print(stem,count,'triangles')
