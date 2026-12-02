"""Dependency-free glTF 2.0 binary export for convenient source inspection."""
import io
import json
import math
import struct


def export_glb(model,path,diffuse):
    positions=[]; normals=[]; uvs=[]
    for fi,(face,_) in enumerate(model.faces):
        # Convert authoring Z-up into glTF Y-up with a right-handed rotation.
        points=[(model.vertices[i][0],model.vertices[i][2],-model.vertices[i][1]) for i in face]
        a,b,c=points
        u=[b[k]-a[k] for k in range(3)]; v=[c[k]-a[k] for k in range(3)]
        n=(u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0])
        length=math.sqrt(sum(x*x for x in n))
        if length<1e-12:
            raise ValueError(f'Degenerate triangle in {model.name}')
        for j,p in enumerate(points):
            positions.extend(p); normals.extend(x/length for x in n)
            uv=model.uvs[fi][j]
            uvs.extend((uv[0],1-uv[1]))
    buffer=bytearray(); views=[]; accessors=[]
    def append(data,target=None):
        while len(buffer)%4:
            buffer.append(0)
        view={'buffer':0,'byteOffset':len(buffer),'byteLength':len(data)}
        if target:
            view['target']=target
        views.append(view); buffer.extend(data)
        return len(views)-1
    for values,width,kind in [(positions,3,'VEC3'),(normals,3,'VEC3'),(uvs,2,'VEC2')]:
        index=append(struct.pack('<'+'f'*len(values),*values),34962)
        acc={'bufferView':index,'componentType':5126,'count':len(values)//width,'type':kind}
        if values is positions:
            acc['min']=[min(values[k::3]) for k in range(3)]
            acc['max']=[max(values[k::3]) for k in range(3)]
        accessors.append(acc)
    png=io.BytesIO(); diffuse.save(png,format='PNG')
    image_view=append(png.getvalue())
    doc={'asset':{'version':'2.0','generator':'Original wonder source pipeline'},
         'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'mesh':0,'name':model.name}],
         'meshes':[{'primitives':[{'attributes':{'POSITION':0,'NORMAL':1,'TEXCOORD_0':2},'material':0}]}],
         'materials':[{'name':'Wonder atlas','pbrMetallicRoughness':{
             'baseColorTexture':{'index':0},'metallicFactor':0,'roughnessFactor':.9}}],
         'textures':[{'source':0,'sampler':0}],
         'samplers':[{'magFilter':9729,'minFilter':9987,'wrapS':33071,'wrapT':33071}],
         'images':[{'bufferView':image_view,'mimeType':'image/png'}],
         'buffers':[{'byteLength':len(buffer)}],'bufferViews':views,'accessors':accessors,
         'extras':{'status':'Source only. Not a Civ V GR2 model. Normal/specular maps supplied separately.'}}
    js=json.dumps(doc,separators=(',',':')).encode()
    js+=b' '*((-len(js))%4)
    buffer+=b'\0'*((-len(buffer))%4)
    total=12+8+len(js)+8+len(buffer)
    path.write_bytes(struct.pack('<III',0x46546c67,2,total)+
                     struct.pack('<II',len(js),0x4e4f534a)+js+
                     struct.pack('<II',len(buffer),0x004e4942)+buffer)
