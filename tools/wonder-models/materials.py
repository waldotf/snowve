"""Deterministic original material atlases; no external images required.

Normal map uses tangent-space +Y convention. The Civ V shader's channel packing
must be checked during conversion; these maps do not assert shader compatibility.
"""
import math
import random
from PIL import Image, ImageDraw, ImageFilter

KEYS=['stone','dark','roof','red','grass','earth','white','water']
BASE=[(151,143,122),(75,81,77),(80,94,98),(151,68,48),
      (100,112,68),(115,98,74),(199,188,158),(58,109,126)]
TILE=256
GUTTER=8


def atlas_uv(material,u,v):
    i=KEYS.index(material)
    return ((i%4*TILE+GUTTER+u*(TILE-2*GUTTER))/1024,
            1-(i//4*TILE+GUTTER+(1-v)*(TILE-2*GUTTER))/512)


def make_textures():
    diffuse=Image.new('RGB',(1024,512))
    heights=Image.new('L',diffuse.size)
    specular=Image.new('RGB',diffuse.size)
    for index,key in enumerate(KEYS):
        rng=random.Random(91+index)
        tile=Image.new('RGB',(TILE,TILE)); height=Image.new('L',tile.size)
        dp,hp=tile.load(),height.load()
        # A broad mottled underlayer avoids uniform flat fills at small scale.
        coarse=Image.new('L',(16,16)); coarse.putdata([rng.randrange(75,175) for _ in range(256)])
        coarse=coarse.resize(tile.size,Image.Resampling.BICUBIC).filter(ImageFilter.GaussianBlur(5))
        cp=coarse.load()
        for y in range(TILE):
            for x in range(TILE):
                grain=rng.gauss(0,3)
                tone=(cp[x,y]-128)*.28+grain
                relief=128+grain
                if key in ('stone','white','red'):
                    course=22 if key!='red' else 15
                    row=y//course
                    joint=y%course<2 or (x+(row%2)*24)%48<2
                    if joint:
                        tone-=30; relief-=36
                    else:
                        tone+=((x+(row%2)*24)//48*7+row*13)%13-6
                    # Subtle lower-edge weathering and lichen.
                    tone-=max(0,y-155)*.06
                elif key=='roof':
                    # Raised overlapping tile ribs and dark overlaps.
                    rib=(x%13)/13
                    tone+=8*math.cos(rib*math.tau)
                    relief+=15*math.cos(rib*math.tau)
                    if y%24<2:
                        tone-=24; relief-=22
                elif key=='dark':
                    vein=math.sin(x*.11+math.sin(y*.04)*2)
                    tone+=vein*5; relief+=vein*7
                elif key=='grass':
                    tone+=(cp[x,y]-128)*.22
                    relief+=rng.randrange(-8,9)
                elif key=='earth':
                    if rng.random()<.04:
                        tone+=18; relief+=12
                else:
                    tone+=math.sin(y*.3+math.sin(x*.06))*6
                dp[x,y]=tuple(max(0,min(255,int(c+tone))) for c in BASE[index])
                hp[x,y]=max(0,min(255,int(relief)))
        if key in ('stone','dark','white'):
            td,hd=ImageDraw.Draw(tile),ImageDraw.Draw(height)
            for _ in range(7):
                x,y=rng.randrange(256),rng.randrange(256)
                pts=[(x,y)]
                for j in range(rng.randrange(3,6)):
                    x+=rng.randrange(-7,8); y+=rng.randrange(5,13); pts.append((x,y))
                td.line(pts,fill=tuple(int(c*.62) for c in BASE[index]),width=1)
                hd.line(pts,fill=90,width=1)
        # Extrude tile edges into the eight-pixel gutter to avoid atlas bleed.
        for tex in (tile,height):
            inner=tex.crop((8,8,248,248))
            tex.paste(inner,(8,8))
            tex.paste(inner.crop((0,0,1,240)).resize((8,240)),(0,8))
            tex.paste(inner.crop((239,0,240,240)).resize((8,240)),(248,8))
            tex.paste(tex.crop((0,8,256,9)).resize((256,8)),(0,0))
            tex.paste(tex.crop((0,247,256,248)).resize((256,8)),(0,248))
        offset=(index%4*TILE,index//4*TILE)
        diffuse.paste(tile,offset); heights.paste(height,offset)
        s=18 if key in ('grass','earth') else 38 if key!='water' else 110
        specular.paste(Image.new('RGB',tile.size,(s,s,s)),offset)
    normal=Image.new('RGB',diffuse.size,(128,128,255)); np=normal.load(); hp=heights.load()
    for y in range(512):
        for x in range(1024):
            xlo=x//256*256; ylo=y//256*256
            dx=(hp[min(xlo+255,x+1),y]-hp[max(xlo,x-1),y])*.012
            dy=(hp[x,min(ylo+255,y+1)]-hp[x,max(ylo,y-1)])*.012
            norm=math.sqrt(1+dx*dx+dy*dy)
            np[x,y]=(int(127.5-127.5*dx/norm),int(127.5+127.5*dy/norm),int(127.5+127.5/norm))
    return {'diffuse':diffuse,'normal':normal,'height':heights,'specular':specular}
