"""Water leaving the footprint of a 205 mm tyre. Positive X out, Z aft.
The game uses the launch field. The blend stores a slow-motion reference
flight, with quadratic drag approximated by a decay for each drop size.
"""
from pathlib import Path
import bpy
from math import pi, exp, sin, cos, sqrt
import random
import numpy as np

here=Path(__file__).resolve().parent
out=here.parents[1]/'.build-tools/graphics/sidespray'
out.mkdir(exist_ok=True,parents=True)
r=random.Random(566279)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.fps=120
scene.frame_start=1
scene.frame_end=61
scene.unit_settings.system='METRIC'
vertices=[]
faces=[]
# A shallow wave pushed sideways from the shoulder, and another thrown
# behind by the grooves. Leave the leading tyre's wake out at runtime.
def launch(u,v,side):
    q=sin(pi*u)
    if side:
        a=(u-.162)*1.546
        speed=(.19+.81*v)*(.872+.175*q)*6.58
        vertical=(.135+.865*v)*(1.62+.936*q)
    else:
        a=(.961+.973*u)
        speed=(.23+.77*v)*(.941+.128*q)*4.74
        vertical=(.167+.833*v)*(1.17+1.215*q)
    return [speed*cos(a),vertical,speed*sin(a)]

def add(v,uv,group,size):
    vertices.append([*v,*uv,group,size])

def sheet(side):
    base=len(vertices)
    nu,nv=(12,6) if side else (8,4)
    for j in range(nv+1):
        for i in range(nu+1):
            u,v=i/nu,j/nv
            # Undulations in the rim and two fingers that run ahead.
            wave=cos(14.57*u+1.1)+sin(u*33.-v)*.52
            tip=v*(1.+.097*v*wave)
            flow=launch(u,tip,side)
            flow[1]*=.919+.071*wave+.087*sin(3.2*v+6.*u)
            add(flow,(u,v),0 if side else 1,.5+.28*wave)
            k=base+j*(nu+1)+i
            if j and i:faces.append([k-nu-2,k-nu-1,k,k-1])
sheet(True)
sheet(False)
for i in range(91):
    side=i%4!=0
    v=launch(r.random(),r.uniform(.486,1.26),side)
    v[1]*=r.uniform(.712,1.374)
    v[2]+=r.uniform(-1.78,1.64)
    # Radial spray, filaments, then nine small mist clouds.
    size=r.uniform(.16,1.)
    group=(4 if side else 5) if i>=82 else (2 if side else 3)
    k=len(vertices)
    for uv in [(0,0),(1,0),(1,1),(0,1)]:add(v,uv,group,size)
    faces.append([k,k+1,k+2,k+3])
def flight(row,t):
    vx,vy,vz,u,v,group,size=row
    rate=2.035 if group<2 else (8.76 if group>3 else 6.43-3.54*size)
    dt=(1.-exp(-rate*t))/rate
    x0=.103 if group%2==0 else 0.
    z0=.012 if group%2==0 else .114
    if group<2:
        if group==0:z0+=(u-.5)*.562
        else:x0=(.5-u)*.207
    x=x0+vx*dt
    y=.021+vy*dt-9.81*(t-dt)/rate
    z=z0+vz*dt
    if group>=2:
        d=.0031*size if group<4 else .021+t*.146
        x+=d*(u*2.-1.)
        y+=d*(v*2.-1.)*2.
    return (x,-z,max(0.,y))

points=lambda t:[flight(p,t) for p in vertices]
mesh=bpy.data.meshes.new('Footprint release')
mesh.from_pydata(points(0.),[],faces)
mesh.update()
assert not mesh.validate()
release=bpy.data.objects.new('Rear right, 23 m per second',mesh)
scene.collection.objects.link(release)
for name,lo,hi,color in [('Fan',0,2,(.042,.192,.282,1)),('Ligaments',2,4,(.392,.773,.892,1)),('Mist',4,6,(.683,.845,.914,1))]:
    material=bpy.data.materials.new(name)
    material.diffuse_color=color
    mesh.materials.append(material)
    for poly in mesh.polygons:
        if lo<=vertices[poly.vertices[0]][5]<hi:poly.material_index=len(mesh.materials)-1
for key,c in [('velocity_out',0),('velocity_up',1),('velocity_aft',2),('class',5),('size',6)]:
    attribute=mesh.attributes.new(key,'FLOAT','POINT')
    for datum,row in zip(attribute.data,vertices):datum.value=row[c]
release.shape_key_add(name='Footprint')
for frame in range(3,62,2):
    motion=release.shape_key_add(name='Flight %02d'%frame)
    motion.data.foreach_set("co",np.array(points((frame-1)/120.),dtype=np.float32).ravel())
    for step in (-2,0,2):
        motion.value=1. if step==0 else 0.
        motion.keyframe_insert('value',frame=frame+step)
scene.frame_set(16)
bpy.context.view_layer.objects.active=release
release.select_set(True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(here/'sources/SideSpray.blend'),compress=True)
mesh.calc_loop_triangles()
np.array(vertices,dtype='<f4').tofile(out/'jet.f32')
np.array([tri.vertices[:] for tri in mesh.loop_triangles],dtype='<i4').tofile(out/'jet.i32')
print('PASS',len(vertices),'launch vertices,',len(mesh.loop_triangles),'triangles')
