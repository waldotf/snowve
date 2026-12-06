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
from materials import ATLAS, KEYS, make_textures, atlas_uv
from export_glb import export_glb

ROOT = Path(__file__).resolve().parent
OUT = ROOT / 'assets'
MATERIALS = (*KEYS,'cloth')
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

    def roof(self,x,y,z,w,d,h,material):
        self.mesh([(x-w/2,y-d/2,z),(x+w/2,y-d/2,z),(x+w/2,y+d/2,z),
                   (x-w/2,y+d/2,z),(x,y-d/2,z+h),(x,y+d/2,z+h)],
                  [(3,2,1,0),(0,1,4),(1,2,5,4),(2,3,5),(3,0,4,5)],material)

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

    def pagoda(self,x,y,z,w,d,h,mat='roof'):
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
        self.mesh(vs,fs,mat)
        self.box(x,y,z+h,w*.09,d*.45,.07,'dark')

    def ruin(self,a,b,z,height,seed):
        rng=random.Random(seed)
        length=math.dist(a,b); n=max(2,int(length/.24))
        dx,dy=(b[0]-a[0])/n,(b[1]-a[1])/n
        for i in range(n):
            h=height*rng.uniform(.45,1)
            self.wall((a[0]+i*dx,a[1]+i*dy),
                      (a[0]+(i+1)*dx,a[1]+(i+1)*dy),z,h)

    def arch(self, x, y, z, radius, spring, thickness, depth, material='white'):
        """Build a masonry opening facing along the Y axis."""
        for side in (-1, 1):
            pier_x = x + side * (radius + thickness / 2)
            self.box(pier_x, y, z, thickness, depth, spring, material)
            self.box(pier_x, y, z, thickness * 1.4, depth * 1.2, .14, 'stone')
        for i in range(9):
            angles = (math.pi * i / 9, math.pi * (i + 1) / 9)
            profile = [(radius, angles[0]), (radius + thickness, angles[0]),
                       (radius + thickness, angles[1]), (radius, angles[1])]
            vertices = [(x + r * math.cos(a), y + dy, z + spring + r * math.sin(a))
                        for dy in (-depth / 2, depth / 2) for r, a in profile]
            self.mesh(vertices, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1),
                                 (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)],
                      'stone' if i == 4 else material)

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

    def export(self, folder=None, write_materials=True):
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
        if write_materials:
            (folder/'materials.mtl').write_text('\n'.join(
                f'newmtl {k}\nKd 1 1 1\nKa 0.2 0.2 0.2\nKs 0.12 0.12 0.12\nNs 12\nmap_Kd diffuse.png\nmap_Bump -bm 0.2 height.png\nmap_Ks specular.png\n'
                for k in MATERIALS))
            for name,texture in TEXTURES.items():
                texture.save(folder/(name+'.png'))
                texture.convert('RGB').save(folder/(name+'.dds'))
        export_glb(self,folder/(self.name+'.glb'),TEXTURES['diffuse'])
        return {'name':self.name,'vertices':len(self.vertices),'triangles':len(self.faces),
                'status':'authoring_source','up_axis':'Z',
                'material_revision':8,'texture_size':list(ATLAS),
                'maps':list(TEXTURES)}


def nine():
    m=Model('nine_garrisons')
    # Nine distinct linked compounds rather than one generic tower.
    for row in range(3):
        for col in range(3):
            x,y=(col-1)*3.8+(row%2)*.2,(row-1)*2.5
            for a,b in [((-1.45,-.85),(1.45,-.85)),((-1.45,.85),(1.45,.85)),
                        ((-1.45,-.85),(-1.45,.85)),((1.45,-.85),(1.45,.85))]:
                m.wall((x+a[0],y+a[1]),(x+b[0],y+b[1]),0,.65,crenels=True)
            height=1.15 if row!=1 or col!=1 else 2.3
            m.box(x,y,0,1.42,1.24,.15,'stone')
            m.box(x,y,0,1.1,.95,height,'white')
            for dx in (-.46,.46):
                m.round(x+dx,y+.49,.12,.075,height-.12,'red',n=8)
            m.box(x,y,height-.14,1.28,1.13,.14,'earth')
            m.box(x,y-.482,.15,.31,.025,.72,'dark')
            m.box(x,y+.48,.15,.36,.025,.65,'dark')
            m.pagoda(x,y,height,1.85,1.55,.65,'roof2' if (row+col)%2 else 'roof')
            if height>1.5:
                m.pagoda(x,y,height-.73,1.96,1.62,.45)
                m.box(x,y,height+.58,.73,.6,.48,'red')
                m.pagoda(x,y,height+1.06,1.13,.91,.47)
                m.taper(x,y,height+1.53,.17,.17,.25,.25,'white')
                for side in (-1,1):
                    pole = x + side * .72
                    m.round(pole,y+.65,0,.045,2.24,'earth',n=8)
                    m.round(pole,y+.65,2.24,.085,.10,'white',top=.045,n=8)
                    m.box(pole,y+.65,1.94,.37,.075,.055,'earth')
                    m.taper(pole,y+.68,1.42,.24,.055,.52,1.38,'red')
                    m.box(pole,y+.72,1.67,.17,.025,.055,'white')
            for sx in (-1.45,1.45):
                m.box(x+sx,y+.85,0,.48,.48,1.1)
                m.box(x+sx,y+.85,.91,.57,.57,.19,'stone')
                m.pagoda(x+sx,y+.85,1.1,.85,.85,.32)
            # Gate opening and a tiled canopy on the viewer-facing wall.
            m.box(x,y+.98,.05,.48,.025,.55,'dark')
            # Red gate frame on every compound, not only the central one.
            for dx in (-.29,.29):
                m.box(x+dx,y+.99,.05,.09,.045,.66,'red')
            m.box(x,y+.99,.64,.68,.045,.1,'red')
            m.pagoda(x,y+.9,.72,.95,.7,.3)
            m.box(x,y+1.23,.005,.54,.42,.045,'stone')
    return m


def althing():
    m=Model('althing')
    for i in range(11):
        m.rock(-2.2+.2*math.sin(i),-3.5+i*.66,-.04,.6,.6,
               1.4+.6*math.sin(i*.65)**2,120+i,'rock')
    m.rock(-.9,0,0,1,.8,.25,18,'rock')
    m.rock(-1.3,.25,.2,.48,.45,.6,19,'rock')
    for row in range(2):
        for i in range(11):
            a=-1.28+i*2.56/10
            r=2.3+row*.85
            x,y=math.cos(a)*r-.9,math.sin(a)*r
            m.rock(x,y,-.02,.22,.16,.17,900+row*12+i,'stone')
    for x,y in [(-2.7,-2.2),(-2.6,2.6),(.9,2.7),(2.2,-2.0),(2.9,1.4)]:
        m.box(x,y,0,1.55,1.05,.14,'stone')
        m.box(x,y,.14,1.4,.9,.28,'grass')
        m.roof(x,y,.42,1.65,1.15,.63,'grass')   # turf roof
        m.box(x,y+.46,.02,.35,.025,.3,'dark')
        for dx in (-.53,.53):
            m.box(x+dx,y+.46,.14,.08,.08,.27,'white')
    for i in range(8):
        x = -.6 + i * .29
        m.rock(x,0,0,.2,.17,.05,611+i,'stone',n=6)
    for i, (x, y, h) in enumerate(((1.55,-1.05,.82),(1.85,.88,.97),(.8,2.25,.72))):
        m.rock(x,y,0,.22,.17,h,321+i,'stone',n=7)
        m.box(x,y+.13,h*.35,.055,.025,h*.28,'earth')
    m.rock(-1.18,-.21,.17,.51,.43,.33,918,'stone',n=8)
    m.rock(-1.41,-.22,.44,.19,.16,.51,919,'white',n=8)
    m.round(.64,0,0,.44,.11,'dark',n=12)
    for i in range(10):
        angle = i * math.tau / 10
        m.rock(.64+.36*math.cos(angle),.36*math.sin(angle),.02,.105,.1,.15,
               840+i,'stone',n=6)
    for x,y,h in ((.53,.03,.35),(.68,-.06,.53),(.76,.11,.29)):
        m.taper(x,y,.10,.18,.17,h,.11,'red')
        m.taper(x,y,.12,.095,.09,h*.55,.16,'white')
    m.box(-.7,.65,.35,.08,.08,2.8,'earth')
    m.box(-.2,.65,2.5,.95,.05,.6,'red')
    return m


def huey():
    m=Model('huey_teocalli')
    m.box(0,0,-.08,8,7.6,.08,'stone')
    for i in range(5):
        width, depth = 6.8-i*.8, 5.8-i*.7
        m.taper(0,0,i*.6,width,depth,.53,.88,'white')
        m.box(0,0,i*.6+.53,width*.9,depth*.9,.07,'stone')
    for x,mat in [(-.85,'red'),(.85,'blue')]:
        m.box(x,.35,3,1.35,1.65,1.3,'white')
        m.box(x,.35,3.23,1.38,1.68,.78,mat)
        m.box(x,1.19,3.1,.55,.04,.81,'dark')
        m.box(x,.35,4.3,1.6,1.85,.22,'white')
        m.box(x,.35,4.52,.3,1.8,.45,mat)
        for dx in (-.53,.53):
            m.round(x+dx,y=1.16,z=3,r=.07,h=1.32,mat='white',n=8)
        # Repeated colored cornice panels break up the broad shrine walls.
        for k in range(6):
            m.box(x-.55+k*.22,1.185,4,.12,.025,.16,'white')
        for dx in (-.55,.55):
            m.box(x+dx,.35,4.52,.23,1.74,.19,mat)
            m.box(x+dx,1.19,3.55,.13,.09,.46,'white')
        m.box(x,.35,4.96,.29,1.52,.13,'white')
    # Staircases face the preview camera and reach the summit continuously.
    for x in (-.85,.85):
        for i in range(26):
            m.box(x,3.65-i*.112,0,.95,.117,(i+1)*3/26,'white')
        for dx in (-.56,.56):
            for i in range(13):
                m.box(x+dx,3.65-i*.224,0,.13,.23,(i+1)*3/13+.12,'stone')
        m.taper(x,3.85,0,.49,.59,.22,.88,'stone')
        m.rock(x,3.85,.22,.22,.29,.29,44+int(x*10),'white',n=8)
        m.taper(x,4.10,.23,.36,.33,.15,.79,'stone')
        m.box(x,4.265,.28,.25,.027,.063,'dark')
        for side in (-1,1):
            m.round(x+side*.135,4.02,.39,.066,.081,'stone',n=8)
            m.round(x+side*.135,4.02,.47,.035,.025,'dark',n=8)
        m.box(x,4.22,.24,.22,.038,.045,'white')
    return m


def tintagel_rock(m):
    m.rock(-.12,-.16,-1.12,4.45,3.46,1.3,82)
    rim = [(-3.29,-2.16),(2.64,-2.18),(3.22,.04),(1.96,2.25),
           (.55,2.26),(.49,1.92),(-.49,1.92),(-.55,2.24),(-2.61,2.25)]
    count = len(rim)
    vertices = [(x,y,z) for z in (-.12,.2) for x,y in rim]
    faces = [(i,(i+1)%count,(i+1)%count+count,i+count) for i in range(count)]
    # Split the top at the gate recess so there is open space below the bridge.
    for face in ((0,1,2,5,6),(2,3,4,5),(0,6,7,8)):
        faces.append(tuple(i+count for i in face))
        faces.append(tuple(reversed(face)))
    m.mesh(vertices,faces,'stone')
    for x,y,z in [(3.3,.8,-.94),(3.1,.7,-.66),(2.9,.6,-.38)]:
        m.rock(x,y,z,.57,.45,.53,int((z+2)*100),'dark',n=9)


def tintagel():
    m=Model('tintagel_castle')
    tintagel_rock(m)
    points=[(-3,-2),(2.5,-2),(3,0),(1.8,2.1),(-2.4,2.1),(-3,-2)]
    for i,(a,b) in enumerate(zip(points,points[1:])):
        if i == 3:
            m.ruin(a,(.64,2.1),.2,.9,103)
            m.ruin((-.64,2.1),b,.2,.95,104)
            continue
        m.ruin(a,b,.2,.7+(i%3)*.25,100+i)
    m.arch(0,2.1,.2,.42,.58,.21,.37,'stone')
    m.box(-2.51,-1.73,.19,.88,.85,2.3,'stone')
    m.box(-2.51,-1.73,2.42,.99,.96,.16,'white')
    for dx,dy in ((-.37,-.35),(.37,-.35),(-.37,.35)):
        m.box(-2.51+dx,-1.73+dy,2.58,.22,.23,.22,'stone')
    m.box(-2.51,-1.29,.87,.10,.045,.36,'dark')
    # A short timber bridge makes the gate read as an entrance over the cliff.
    for i in range(10):
        m.box(0,2.22+i*.14,.215,.73,.132,.065,'earth')
    for x in (-.38,.38):
        m.box(x,2.85,.18,.09,1.47,.10,'dark')
        for y in (2.35,2.87,3.39):
            m.box(x,y,.26,.075,.075,.37,'earth')
        m.box(x,2.87,.59,.078,1.17,.064,'earth')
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


def appian_roadbed(m):
    m.box(0,0,-.04,2.96,11.7,.065,'earth')


def appian():
    m=Model('via_appia')
    appian_roadbed(m)
    rng=random.Random(124)
    for row in range(26):
        for col in range(5):
            m.rock((col-2)*.48+(.12 if row%2 else 0),(row-12.5)*.43,
                   .025,.29,.25,.05,row*5+col,'paving',n=6)
    for x in (-1.4,1.4):
        m.box(x,0,0,.28,11.7,.2,'white')
    m.arch(0,1.9,.08,1.19,1.8,.3,.75)
    m.box(0,1.9,3.29,3.07,.83,.15,'stone')
    m.box(0,1.9,3.44,2.75,.65,.27,'white')
    m.box(0,1.9,3.71,3.0,.76,.10,'white')
    for x in (-1.34,1.34):
        m.round(x,2.25,.21,.15,1.7,'white',n=10)
        m.box(x,2.25,1.88,.32,.31,.14,'stone')
    for i in range(7):
        m.box((i-3)*.36,2.24,3.48,.24,.046,.16,'stone')
    m.round(0,1.9,3.81,.32,.11,'stone',n=12)
    m.taper(0,1.9,3.92,.41,.30,.41,.57,'dark')
    for side in (-1,1):
        m.taper(side*.21,1.9,3.98,.26,.24,.29,.56,'stone')
    for x,y in [(-2.5,-3.5),(2.5,0),(-2.5,3)]:
        m.box(x,y,0,1.3,1.35,.25,'white')
        m.round(x,y,.25,.58,1.7,'stone',n=20)
        m.round(x,y,1.95,.7,.12,'white',n=20)
        m.round(x,y,2.07,.61,.35,'stone',top=.15,n=20)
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


def preview(m,size=(700,550),pixels_per_unit=None):
    im=Image.new('RGB',size,(24,31,39)); draw=ImageDraw.Draw(im)
    def proj(v):
        x,y,z=v
        return ((x-y)*.707,(x+y)*.37-z*.9)
    points=[proj(v) for v in m.vertices]
    minx,maxx=min(v[0] for v in points),max(v[0] for v in points)
    miny,maxy=min(v[1] for v in points),max(v[1] for v in points)
    scale=(pixels_per_unit if pixels_per_unit is not None
           else min((size[0]-70)/(maxx-minx),(size[1]-110)/(maxy-miny)))
    top=65 if pixels_per_unit is None else (size[1]-(maxy-miny)*scale)/2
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
               (points[i][1]-miny)*scale+top) for i in face]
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
                    tx=min(ATLAS[0]-1,max(0,int(tu*ATLAS[0])))
                    ty=min(ATLAS[1]-1,max(0,int((1-tv)*ATLAS[1])))
                    pixels[xx,yy]=tuple(int(c*shade) for c in tp[tx,ty])
    if pixels_per_unit is None:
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
