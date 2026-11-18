import bpy, sys, math
from mathutils import Vector
out=sys.argv[-1]
sc=bpy.context.scene
for o in list(bpy.data.objects):
    if o.type in ('CAMERA','LIGHT'): bpy.data.objects.remove(o)
meshes=[o for o in bpy.data.objects if o.type=='MESH']
pts=[o.matrix_world@Vector(c) for o in meshes for c in o.bound_box]
mn=Vector([min(p[i] for p in pts) for i in range(3)]); mx=Vector([max(p[i] for p in pts) for i in range(3)])
ctr=(mn+mx)/2; size=max(mx-mn)
sc.render.engine='BLENDER_WORKBENCH'; sc.display.shading.color_type=('VERTEX' if 'knightview' in bpy.data.filepath else 'TEXTURE'); sc.display.shading.light='STUDIO'
sc.render.resolution_x=900; sc.render.resolution_y=500; sc.render.film_transparent=False
cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; cam.ortho_scale=size*1.1
co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co
views={'front':(Vector((0,-1,0)),), 'side':(Vector((1,0,0)),)}
import os
for name,(d,) in views.items():
    co.location=ctr+d*size*3
    co.rotation_euler=(d*-1).to_track_quat('-Z','Z').to_euler()
    sc.render.filepath=out+'_'+name+'.png'
    bpy.ops.render.render(write_still=True)
