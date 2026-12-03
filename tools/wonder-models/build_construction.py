"""Author static half-built source meshes sharing the completed models' origins.

Run after build_models.py. No game references are changed by this generator.
These are separate construction meshes, not dynamically scaled final models.
"""
import json
import math
import random
from PIL import Image
from build_models import Model, ROOT, OUT, appian_roadbed, preview, tintagel_rock


def beam(m,a,b,r=.035,mat='earth'):
    direction=[b[i]-a[i] for i in range(3)]
    length=math.sqrt(sum(v*v for v in direction))
    axis=[v/length for v in direction]
    helper=(0,0,1) if abs(axis[2])<.9 else (1,0,0)
    u=(axis[1]*helper[2]-axis[2]*helper[1],axis[2]*helper[0]-axis[0]*helper[2],axis[0]*helper[1]-axis[1]*helper[0])
    norm=math.sqrt(sum(v*v for v in u)); u=[v/norm for v in u]
    v=(axis[1]*u[2]-axis[2]*u[1],axis[2]*u[0]-axis[0]*u[2],axis[0]*u[1]-axis[1]*u[0])
    n=6
    vertices=[tuple(p[k]+r*(u[k]*math.cos(i*math.tau/n)+v[k]*math.sin(i*math.tau/n)) for k in range(3))
              for p in (a,b) for i in range(n)]
    faces=[tuple(reversed(range(n))),tuple(range(n,2*n))]
    faces.extend((i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n))
    m.mesh(vertices,faces,mat)


def scaffold(m,x,y,z,w,h):
    for dx in (-w/2,w/2):
        for dy in (-.25,.25):
            beam(m,(x+dx,y+dy,z),(x+dx,y+dy,z+h))
    for level in (.42,.82):
        m.box(x,y,z+h*level,w+.2,.66,.055,'earth')
        beam(m,(x-w/2,y+.25,z),(x+w/2,y+.25,z+h*level),.025)
    beam(m,(x-w/2,y+.25,z+h),(x+w/2,y+.25,z+h),.025)


def supplies(m,x,y,z=0,seed=1):
    rng=random.Random(seed)
    for row in range(2):
        for i in range(3-row):
            m.box(x+i*.24+row*.1,y+row*.16,z+row*.13,.22,.24,.12,'stone')
    for i in range(4):
        m.box(x+.35,y+.65+i*.1,z+.05,.95,.07,.06,'earth')
    for i in range(4):
        m.rock(x+rng.uniform(-.35,.4),y-.4+rng.uniform(-.15,.15),z,.1,.08,.09,seed+i,'stone',n=6)


def nine_hb():
    m=Model('nine_garrisons_hb')
    for row in range(3):
        for col in range(3):
            x,y=(col-1)*3.8+(row%2)*.2,(row-1)*2.5
            h=.2+((row+col)%3)*.16
            for a,b in [((-1.45,-.85),(1.45,-.85)),((-1.45,.85),(1.45,.85)),
                        ((-1.45,-.85),(-1.45,.85)),((1.45,-.85),(1.45,.85))]:
                m.wall((x+a[0],y+a[1]),(x+b[0],y+b[1]),0,h)
            m.box(x,y,0,1.42,1.24,.15,'stone')
            m.box(x,y,.15,1.1,.95,.4 if row==1 else .15,'white')
            if row==1:
                scaffold(m,x,y+.65,0,1.5,1.35)
            for sx in (-1.45,1.45):
                m.box(x+sx,y+.85,0,.48,.48,h+.18)
    supplies(m,4,-3.6,seed=25)
    return m


def althing_hb():
    m=Model('althing_hb')
    # The natural escarpment already exists before the assembly site is prepared.
    for i in range(11):
        m.rock(-2.2+.2*math.sin(i),-3.5+i*.66,-.04,.6,.6,
               1.4+.6*math.sin(i*.65)**2,120+i,'rock')
    m.rock(-.9,0,0,1,.8,.25,18,'rock')
    for i in range(7):
        a=-1.25+i*2.5/8
        m.rock(math.cos(a)*2.3-.9,math.sin(a)*2.3,-.02,.22,.16,.17,900+i,'stone')
    for x,y in [(-2.7,-2.2),(-2.6,2.6),(.9,2.7),(2.2,-2.0),(2.9,1.4)]:
        m.box(x,y,0,1.55,1.05,.14,'stone')
        for dy in (-.45,.45):
            beam(m,(x-.7,y+dy,.12),(x,y+dy,.8))
            beam(m,(x+.7,y+dy,.12),(x,y+dy,.8))
        beam(m,(x,y-.45,.8),(x,y+.45,.8))
    supplies(m,1,.2,seed=13)
    return m


def huey_hb():
    m=Model('huey_teocalli_hb')
    m.box(0,0,-.08,8,7.6,.08,'stone')
    for i in range(3):
        width, depth = 6.8-i*.8, 5.8-i*.7
        m.taper(0,0,i*.6,width,depth,.53,.88,'white')
        m.box(0,0,i*.6+.53,width*.9,depth*.9,.07,'stone')
    m.box(0,0,1.8,3,2,.2,'white')
    for x in (-.85,.85):
        for i in range(15):
            m.box(x,3.65-i*.112,0,.95,.117,(i+1)*3/26,'white')
    for x in (-2.6,2.6):
        scaffold(m,x,0,.6,1.3,1.5)
    # Timber lifting frame and a hanging rope over the unfinished upper tier.
    for x in (-.75,.75):
        beam(m,(x,-.5,1.8),(x,-.5,2.8),.055)
    beam(m,(-.95,-.5,2.8),(.95,-.5,2.8),.055)
    beam(m,(0,-.5,2.8),(0,-.5,2.05),.012,'dark')
    supplies(m,-3,2.8,seed=30)
    return m


def tintagel_hb():
    m=Model('tintagel_castle_hb')
    tintagel_rock(m)
    points=[(-3,-2),(2.5,-2),(3,0),(1.8,2.1),(-2.4,2.1),(-3,-2)]
    for i,(a,b) in enumerate(zip(points,points[1:])):
        if i == 3:
            m.wall(a,(.64,2.1),.2,.25)
            m.wall((-.64,2.1),b,.2,.25)
            continue
        m.wall(a,b,.2,.25 if i%2 else .45)
    for x in (-.525,.525):
        m.box(x,2.1,.2,.294,.444,.14,'stone')
        m.box(x,2.1,.34,.21,.37,.22,'stone')
    for a,b in [((-1.6,-.2),(-1.6,1.2)),((-1.6,1.2),(.6,1.2)),
                ((.6,1.2),(.6,-.2)),((.6,-.2),(-1.6,-.2))]:
        m.wall(a,b,.2,.32)
    scaffold(m,-.5,1.55,.2,2.2,1.1)
    supplies(m,-1,-1,.2,44)
    return m


def appian_hb():
    m=Model('via_appia_hb')
    appian_roadbed(m)
    for row in range(12):
        for col in range(5):
            m.rock((col-2)*.48+(.12 if row%2 else 0),(row-12.5)*.43,
                   .025,.29,.25,.05,row*5+col,'paving',n=6)
    for x in (-1.4,1.4):
        m.box(x,-3,0,.28,5.7,.2,'white')
        m.box(x,1.9,.08,.35,.82,.14,'stone')
        m.box(x,1.9,.22,.25,.68,.68,'white')
    for x,y in [(-2.5,-3.5),(2.5,0),(-2.5,3)]:
        m.box(x,y,0,1.3,1.35,.25,'white')
        m.round(x,y,.25,.58,.4,'stone',n=20)
    scaffold(m,-2.5,3.75,0,1.4,1.2)
    supplies(m,1.8,-1.5,seed=50)
    for y in (1,3,5):
        for x in (-1.4,1.4):
            beam(m,(x,y,0),(x,y,.35),.025)
    return m


if __name__=='__main__':
    models=[nine_hb(),althing_hb(),huey_hb(),tintagel_hb(),appian_hb()]
    manifest=[]
    sheet=Image.new('RGB',(2100,1100),(24,31,39))
    for i,m in enumerate(models):
        folder=OUT/m.name.removesuffix('_hb')
        entry=m.export(folder,write_materials=False)
        entry.update({'state':'UnderConstruction','completed_model':m.name.removesuffix('_hb'),
                      'origin_matches_completed':True,'stage_type':'static_half_built'})
        manifest.append(entry)
        p=preview(m)
        p.save(folder/'construction-preview.png')
        sheet.paste(p,((i%3)*700,(i//3)*550))
    sheet.save(ROOT/'construction-preview.png')
    (ROOT/'construction-manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
    print(json.dumps(manifest,indent=2))
