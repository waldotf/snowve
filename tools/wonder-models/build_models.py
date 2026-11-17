"""Build original low-poly wonder sources and an orthographic contact sheet.

Run: python tools/wonder-models/build_models.py
Requires Pillow. OBJ coordinates are Z-up; dimensions are authoring units.
These are source assets, not converted Civ V GR2 files.
"""
from pathlib import Path
import json
import math
import random
from PIL import Image, ImageDraw, ImageFont
from materials import make_textures, atlas_uv
from export_glb import export_glb

ROOT = Path(__file__).resolve().parent
OUT = ROOT / 'assets'
COLORS = {'stone': (146, 135, 112), 'dark': (71, 75, 76),
          'roof': (79, 101, 113), 'red': (153, 57, 44),
          'grass': (102, 120, 73), 'earth': (109, 88, 63),
          'white': (206, 197, 164), 'water': (52, 115, 140)}
TEXTURES = make_textures()


class Model:
    def __init__(self, name):
        self.name, self.vertices, self.faces, self.uvs = name, [], [], []

    def mesh(self, vertices, faces, material):
        offset = len(self.vertices)
        self.vertices.extend(vertices)
        for face in faces:
            a,b,c=[vertices[k] for k in face[:3]]
            u=[b[k]-a[k] for k in range(3)]; v=[c[k]-a[k] for k in range(3)]
            normal=(u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0])
            axis=max(range(3),key=lambda k:abs(normal[k]))
            axes=[k for k in range(3) if k!=axis]
            if axis!=2:
                axes=[axes[0],2]
            coords=[(vertices[k][axes[0]],vertices[k][axes[1]]) for k in face]
            lo=[min(p[k] for p in coords) for k in range(2)]
            span=[max(2.5,max(p[k] for p in coords)-lo[k]) for k in range(2)]
            uv=[atlas_uv(material,(p[0]-lo[0])/span[0],(p[1]-lo[1])/span[1]) for p in coords]
            for i in range(1, len(face)-1):
                self.faces.append(([offset+face[j] for j in (0, i, i+1)], material))
                self.uvs.append([uv[j] for j in (0,i,i+1)])

    def box(self, x, y, z, w, d, h, mat='stone'):
        self.mesh([(x+a*w/2, y+b*d/2, z+c*h) for c in (0, 1)
                   for a, b in ((-1,-1),(1,-1),(1,1),(-1,1))],
                  [(3,2,1,0),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)], mat)

    def taper(self, x, y, z, w, d, h, top, mat='stone'):
        self.mesh([(x+a*w*s/2,y+b*d*s/2,z+c*h) for c,s in ((0,1),(1,top))
                   for a,b in ((-1,-1),(1,-1),(1,1),(-1,1))],
                  [(3,2,1,0),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)],mat)

    def roof(self,x,y,z,w,d,h):
        self.mesh([(x-w/2,y-d/2,z),(x+w/2,y-d/2,z),(x+w/2,y+d/2,z),
                   (x-w/2,y+d/2,z),(x,y-d/2,z+h),(x,y+d/2,z+h)],
                  [(3,2,1,0),(0,1,4),(1,2,5,4),(2,3,5),(3,0,4,5)],'roof')

    def round(self,x,y,z,r,h,mat='stone',top=None,n=16):
        top=r if top is None else top
        vs=[(x+radius*math.cos(i*math.tau/n),y+radius*math.sin(i*math.tau/n),z+dz)
            for dz,radius in ((0,r),(h,top)) for i in range(n)]
        fs=[tuple(reversed(range(n))),tuple(range(n,2*n))]
        fs += [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
        self.mesh(vs,fs,mat)

    def rock(self,x,y,z,rx,ry,h,seed,mat='dark',n=13):
        rng=random.Random(seed)
        radii=[rng.uniform(.82,1.13) for _ in range(n)]
        vs=[]
        for level,scale in ((0,1),(.7,.94),(1,.69)):
            for i in range(n):
                a=i*math.tau/n
                vs.append((x+rx*radii[i]*scale*math.cos(a),
                           y+ry*radii[i]*scale*math.sin(a),
                           z+h*level+(rng.uniform(-.08,.08)*h if level else 0)))
        vs.append((x,y,z+h))
        fs=[tuple(reversed(range(n)))]
        fs += [(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i)
               for j in range(2) for i in range(n)]
        fs += [(2*n+i,2*n+(i+1)%n,3*n) for i in range(n)]
        self.mesh(vs,fs,mat)

    def pagoda(self,x,y,z,w,d,h):
        # Hipped roof rings: low projecting eaves, curved slope, narrow ridge.
        vs=[]
        rings=[(1,0),(.83,.06),(.59,.32),(.28,.78),(.06,1)]
        for s,dz in rings:
            for a,b in ((-1,-1),(1,-1),(1,1),(-1,1)):
                vs.append((x+a*w*s/2,y+b*d*(.35+.65*s)/2,z+dz*h))
        fs=[(3,2,1,0)]
        fs += [(j*4+i,j*4+(i+1)%4,(j+1)*4+(i+1)%4,(j+1)*4+i)
               for j in range(4) for i in range(4)]
        fs.append((16,17,18,19))
        self.mesh(vs,fs,'roof')
        self.box(x,y,z+h,w*.09,d*.45,.07,'dark')

    def ruin(self,a,b,z,height,seed):
        rng=random.Random(seed)
        length=math.dist(a,b); n=max(2,int(length/.24))
        dx,dy=(b[0]-a[0])/n,(b[1]-a[1])/n
        for i in range(n):
            h=height*rng.uniform(.45,1)
            self.wall((a[0]+i*dx,a[1]+i*dy),
                      (a[0]+(i+1)*dx,a[1]+(i+1)*dy),z,h)

    def wall(self,a,b,z,height,mat='stone',crenels=False):
        dx,dy=b[0]-a[0],b[1]-a[1]
        length=math.hypot(dx,dy)
        start=len(self.vertices)
        self.box(0,0,z,length,.24,height,mat)
        if crenels:
            n=max(2,int(length/.45))
            for i in range(n):
                self.box(-length/2+(i+.5)*length/n,0,z+height,.22,.3,.22,mat)
        angle=math.atan2(dy,dx)
        for i in range(start,len(self.vertices)):
            x,y,vz=self.vertices[i]
            self.vertices[i]=((a[0]+b[0])/2+x*math.cos(angle)-y*math.sin(angle),
                              (a[1]+b[1])/2+x*math.sin(angle)+y*math.cos(angle),vz)

    def export(self, folder=None):
        folder=OUT/self.name if folder is None else folder
        folder.mkdir(parents=True,exist_ok=True)
        lines=['# Original procedural wonder source. Z up.','mtllib materials.mtl']
        lines += ['v %.6f %.6f %.6f'%v for v in self.vertices]
        # Planar projection per polygon preserves continuity across its triangles.
        for uv in self.uvs:
            lines += [f'vt {u:.7f} {v:.7f}' for u,v in uv]
        for i,(face,mat) in enumerate(self.faces):
            lines += [f'usemtl {mat}','f '+' '.join(f'{v+1}/{i*3+j+1}' for j,v in enumerate(face))]
        (folder/(self.name+'.obj')).write_text('\n'.join(lines)+'\n')
        (folder/'materials.mtl').write_text('\n'.join(
            f'newmtl {k}\nKd 1 1 1\nKa 0.2 0.2 0.2\nKs 0.12 0.12 0.12\nNs 12\nmap_Kd diffuse.png\nmap_Bump -bm 0.2 height.png\nmap_Ks specular.png\n'
            for k in COLORS))
        for name,texture in TEXTURES.items():
            texture.save(folder/(name+'.png'))
            texture.convert('RGB').save(folder/(name+'.dds'))
        export_glb(self,folder/(self.name+'.glb'),TEXTURES['diffuse'])
        return {'name':self.name,'vertices':len(self.vertices),'triangles':len(self.faces),
                'status':'source_only_gr2_conversion_pending','up_axis':'Z',
                'material_revision':3,'texture_size':[1024,512],
                'maps':list(TEXTURES)}


def nine():
    m=Model('nine_garrisons')
    m.rock(0,0,-.18,7.4,4.8,.18,29,'earth')
    # Nine distinct linked compounds rather than one generic tower.
    for row in range(3):
        for col in range(3):
            x,y=(col-1)*3.8+(row%2)*.2,(row-1)*2.5
            for a,b in [((-1.45,-.85),(1.45,-.85)),((-1.45,.85),(1.45,.85)),
                        ((-1.45,-.85),(-1.45,.85)),((1.45,-.85),(1.45,.85))]:
                m.wall((x+a[0],y+a[1]),(x+b[0],y+b[1]),0,.65,crenels=True)
            height=1.15 if row!=1 or col!=1 else 1.65
            m.box(x,y,0,1.1,.95,height,'white')
            for dx in (-.45,.45):
                m.round(x+dx,y-.48,0,.045,height,'red',n=8)
            m.box(x,y-.482,.15,.31,.025,.72,'dark')
            m.pagoda(x,y,height,1.85,1.55,.65)
            if height>1.5:
                m.pagoda(x,y,height-.65,1.7,1.45,.45)
            for sx in (-1.45,1.45):
                m.box(x+sx,y+.85,0,.48,.48,1.1)
                m.pagoda(x+sx,y+.85,1.1,.85,.85,.32)
            # Gate opening and a tiled canopy on the viewer-facing wall.
            m.box(x,y+.98,.05,.48,.025,.55,'dark')
            m.pagoda(x,y+.9,.72,.95,.7,.3)
    return m


def althing():
    m=Model('althing')
    m.rock(0,0,-.22,6,4.8,.22,41,'grass')
    for i in range(11):
        m.rock(-2.2+.2*math.sin(i),-3.5+i*.66,-.04,.6,.6,
               1.05+.45*math.sin(i*.65)**2,120+i)
    m.rock(-.9,0,0,1,.8,.25,18)
    m.rock(-1.3,.25,.2,.48,.45,.6,19)
    for row in range(2):
        for i in range(12):
            a=-1.25+i*2.5/8
            r=2.3+row*.85
            x,y=math.cos(a)*r-.9,math.sin(a)*r
            m.rock(x,y,-.02,.22,.16,.17,900+row*12+i,'stone')
    for x,y in [(-3,-2.5),(-2.8,3),(1,3.1)]:
        m.box(x,y,0,1.4,.9,.32,'earth')
        m.roof(x,y,.32,1.65,1.15,.48)
        m.box(x,y+.46,.02,.35,.025,.3,'dark')
    m.box(-.7,.65,.35,.07,.07,1.9,'earth')
    m.box(-.4,.65,1.7,.6,.04,.38,'red')
    return m


def huey():
    m=Model('huey_teocalli')
    m.box(0,0,-.08,8,7.6,.08,'stone')
    for i in range(5):
        m.taper(0,0,i*.6,6.8-i*.8,5.8-i*.7,.6,.88,'white')
    for x,mat in [(-.85,'red'),(.85,'roof')]:
        m.box(x,.35,3,1.35,1.65,1.3,mat)
        m.box(x,-.49,3.1,.55,.04,.9,'dark')
        m.box(x,.35,4.3,1.6,1.85,.22,'white')
        m.box(x,.35,4.52,.3,1.8,.45,mat)
        for dx in (-.53,.53):
            m.round(x+dx,y=1.16,z=3,r=.07,h=1.32,mat='white',n=8)
        # Repeated colored cornice panels break up the broad shrine walls.
        for k in range(6):
            m.box(x-.55+k*.22,1.185,4,.12,.025,.16,'white')
    # Staircases face the preview camera and reach the summit continuously.
    for x in (-.85,.85):
        for i in range(26):
            m.box(x,3.65-i*.112,0,.95,.117,(i+1)*3/26,'white')
        for dx in (-.56,.56):
            for i in range(13):
                m.box(x+dx,3.65-i*.224,0,.13,.23,(i+1)*3/13+.12,'stone')
        m.rock(x,3.85,0,.22,.35,.28,44+int(x*10),'stone')
    return m


def tintagel():
    m=Model('tintagel_castle')
    m.rock(0,0,-1.7,5.2,4.3,1.85,82)
    m.rock(0,0,.05,4,3.1,.13,82,'grass')
    for i in range(8):
        a=i*math.tau/8
        m.rock(4*math.cos(a),3.2*math.sin(a),-1.5,.8,.6,.7,500+i)
    points=[(-3,-2),(2.5,-2),(3,0),(1.8,2.1),(-2.4,2.1),(-3,-2)]
    for i,(a,b) in enumerate(zip(points,points[1:])):
        m.ruin(a,b,.2,.7+(i%3)*.25,100+i)
    for x,y,h in [(-2.6,-1.8,1.3),(2.4,-1.7,.65),(-2,1.9,.8)]:
        m.ruin((x-.4,y-.4),(x-.4,y+.4),.2,h,700)
        m.ruin((x-.4,y+.4),(x+.4,y+.4),.2,h,701)
    for a,b in [((-1.6,-.2),(-1.6,1.2)),((-1.6,1.2),(.6,1.2)),
                ((.6,1.2),(.6,-.2)),((.6,-.2),(-1.6,-.2))]:
        m.ruin(a,b,.2,.85,88)
    for i in range(22):
        rng=random.Random(i)
        m.rock(rng.uniform(-2.4,2.3),rng.uniform(-1.5,1.7),.16,.14,.1,.12,i,'stone')
    return m


def appian():
    m=Model('via_appia')
    m.rock(0,0,-.14,4.2,7.5,.14,99,'grass')
    rng=random.Random(124)
    for row in range(26):
        for col in range(5):
            m.rock((col-2)*.48+(.12 if row%2 else 0),(row-12.5)*.43,
                   0,.29,.25,.05,row*5+col,'dark',n=6)
    for x in (-1.4,1.4):
        m.box(x,0,0,.16,11.7,.16,'white')
    for x,y in [(-2.5,-3.5),(2.5,0),(-2.5,3)]:
        m.box(x,y,0,1.3,1.35,.25,'white')
        m.round(x,y,.25,.58,1.1,'stone',n=20)
        m.round(x,y,1.35,.7,.12,'white',n=20)
        m.round(x,y,1.47,.61,.35,'stone',top=.15,n=20)
        m.box(x,y+.58,.6,.36,.025,.48,'dark')
        for dx in (-.27,.27):
            m.round(x+dx,y+.57,.3,.055,.9,'white',n=8)
    for y in (-4.7,4.7):
        m.round(1.8,y,0,.14,.9,'white',n=12)
    for i in range(6):
        x,y=(-1 if i%2 else 1)*3.1,rng.uniform(-5,5)
        m.round(x,y,0,.045,.7,'earth',n=8)
        for j in range(3):
            m.round(x,y,.35+j*.26,.33-j*.065,.55,'grass',top=.025,n=10)
    return m


def preview(m,size=(700,550)):
    im=Image.new('RGB',size,(24,31,39)); draw=ImageDraw.Draw(im)
    def proj(v):
        x,y,z=v
        return ((x-y)*.707,(x+y)*.37-z*.9)
    points=[proj(v) for v in m.vertices]
    minx,maxx=min(v[0] for v in points),max(v[0] for v in points)
    miny,maxy=min(v[1] for v in points),max(v[1] for v in points)
    scale=min((size[0]-70)/(maxx-minx),(size[1]-110)/(maxy-miny))
    pixels=im.load()
    depth=[[-float('inf')]*size[0] for _ in range(size[1])]
    texture=TEXTURES['diffuse']; tp=texture.load()
    for fi,(face,mat) in enumerate(m.faces):
        a,b,c=[m.vertices[i] for i in face]
        u=[b[i]-a[i] for i in range(3)]; v=[c[i]-a[i] for i in range(3)]
        n=(u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0])
        norm=math.sqrt(sum(x*x for x in n)) or 1
        shade=.48+.52*max(0,(n[0]*.3+n[1]*.5+n[2]*.8)/norm)
        uv=m.uvs[fi]
        poly=[((points[i][0]-(minx+maxx)/2)*scale+size[0]/2,
               (points[i][1]-miny)*scale+65) for i in face]
        x0=max(0,int(min(p[0] for p in poly))); x1=min(size[0]-1,int(max(p[0] for p in poly))+1)
        y0=max(0,int(min(p[1] for p in poly))); y1=min(size[1]-1,int(max(p[1] for p in poly))+1)
        ax,ay=poly[0]; bx,by=poly[1]; cx,cy=poly[2]
        denom=(by-cy)*(ax-cx)+(cx-bx)*(ay-cy)
        if abs(denom)<1e-8:
            continue
        ds=[sum(m.vertices[i][:2])*.9+m.vertices[i][2]*.74 for i in face]
        for yy in range(y0,y1+1):
            for xx in range(x0,x1+1):
                wa=((by-cy)*(xx+.5-cx)+(cx-bx)*(yy+.5-cy))/denom
                wb=((cy-ay)*(xx+.5-cx)+(ax-cx)*(yy+.5-cy))/denom
                wc=1-wa-wb
                if min(wa,wb,wc)<-1e-8:
                    continue
                z=wa*ds[0]+wb*ds[1]+wc*ds[2]
                if z>depth[yy][xx]:
                    depth[yy][xx]=z
                    tu=wa*uv[0][0]+wb*uv[1][0]+wc*uv[2][0]
                    tv=wa*uv[0][1]+wb*uv[1][1]+wc*uv[2][1]
                    tx=min(1023,max(0,int(tu*1024)))
                    ty=min(511,max(0,int((1-tv)*512)))
                    pixels[xx,yy]=tuple(int(c*shade) for c in tp[tx,ty])
    draw=ImageDraw.Draw(im)
    draw.text((24,20),m.name.replace('_',' ').title(),fill=(235,231,213),font=ImageFont.truetype('C:/Windows/Fonts/arial.ttf',23))
    draw.text((24,size[1]-26),f'{len(m.faces):,} triangles | textured source | not an in-game render',fill=(157,171,179))
    return im


if __name__=='__main__':
    models=[nine(),althing(),huey(),tintagel(),appian()]
    manifest=[]
    sheet=Image.new('RGB',(2100,1100),(24,31,39))
    for i,m in enumerate(models):
        manifest.append(m.export())
        p=preview(m)
        p.save(OUT/m.name/'preview.png')
        sheet.paste(p,((i%3)*700,(i//3)*550))
    sheet.save(ROOT/'preview-materials.png')
    # Controlled downsample: a readability check, not a claim about Civ V scale.
    small=Image.new('RGB',(1100,290),(24,31,39))
    sd=ImageDraw.Draw(small)
    sd.text((18,12),'Readability check: 200 px thumbnails (not calibrated to the Civ V camera)',fill=(220,220,210))
    for i,m in enumerate(models):
        p=Image.open(OUT/m.name/'preview.png')
        p.crop((0,60,700,510)).resize((200,129),Image.Resampling.LANCZOS).save(OUT/m.name/'thumbnail.png')
        thumb=Image.open(OUT/m.name/'thumbnail.png')
        small.paste(thumb,(i*220,65))
        sd.text((i*220+12,215),m.name.replace('_',' ').title(),fill=(220,220,210))
    small.save(ROOT/'map-scale-preview.png')
    (ROOT/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
    print(json.dumps(manifest,indent=2))
