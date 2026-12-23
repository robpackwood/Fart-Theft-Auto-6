"""Crush angular basalt, feldspar and limestone into a seamless binder sample."""
from pathlib import Path
import bpy
import numpy as np
from math import tau
root=Path(__file__).resolve().parents[2]
out=root/'.build-tools/overnight'/'aggregate'
out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
rng=np.random.default_rng(5981272)
width=1.16
scale=np.array([.136,.192,.232,.273,.308,.353,.411,.487,.586],'f')
mix=[.033,.094,.232,.228,.178,.132,.062,.032,.009]
all_materials=[]
for grey in scale:
    mat=bpy.data.materials.new('Rock • %03d'%round(255*grey))
    mat.diffuse_color=(grey**2.2,grey**2.2,(grey*1.035)**2.2,1.)
    mat.roughness=.76
    all_materials.append(mat)

def course(count,lo,hi,level,tag):
    # Each piece has an irregular hexagonal foot, six battered facets,
    # a compressed shoulder and a fractured, slightly tipped upper face.
    n=count
    size=rng.uniform(lo,hi,(n,1))
    azimuth=rng.random((n,1))*tau
    phi=(np.arange(6)+rng.uniform(-.29,.29,(n,6)))*tau/6
    length=size*rng.uniform(.77,1.23,(n,6))
    x=length*np.cos(phi)
    z=length*np.sin(phi)*rng.uniform(.42,.94,(n,1))
    dx=x*np.cos(azimuth)-z*np.sin(azimuth)
    dz=x*np.sin(azimuth)+z*np.cos(azimuth)
    c=rng.uniform(-width/2,width/2,(n,1,2))
    y=np.minimum(.00168,level+size*rng.uniform(-.041,.179,(n,1)))
    tilt=rng.normal(0.,.043,(n,2))
    face=y+tilt[:,0,None]*dx+tilt[:,1,None]*dz+size*rng.normal(0.,.019,dx.shape)
    bottom=np.stack((dx,dz,np.full_like(dx,-.0033)),axis=2)
    ratio=rng.uniform(.44,.94,dx.shape)
    upper=np.stack((dx*ratio,dz*ratio,face),axis=2)
    top=np.hstack((rng.normal(0,.077,(n,2))*size,y+rng.random((n,1))*size*.059))
    verts=np.concatenate((bottom,upper,top[:,None,:]),axis=1)
    verts[:,:,:2]+=c
    # Duplicate only the chips which cross a tile border.
    material=rng.choice(len(scale),n,p=mix)
    vv=[verts]
    colors=[material]
    for u in (-width,0.,width):
        for v in (-width,0.,width):
            if not (u or v):continue
            chosen=np.all(np.abs(c[:,0,:]+[u,v])<width/2+hi*1.25,axis=1)
            vv.append(verts[chosen]+[u,v,0])
            colors.append(material[chosen])
    vertices=np.concatenate(vv).reshape(-1,3).astype('f')
    material=np.concatenate(colors)
    template=[]
    for i in range(6):
        j=(i+1)%6
        template.extend([(i,j,i+6),(j,j+6,i+6),(6+i,6+j,12)])
    for i in range(1,5):template.append((0,i+1,i))
    faces=(np.array(template)[None,:,:]+np.arange(len(material))[:,None,None]*13).reshape(-1,3)
    data=bpy.data.meshes.new(tag)
    data.from_pydata(vertices.tolist(),[],faces.tolist())
    for m in all_materials:data.materials.append(m)
    data.polygons.foreach_set('material_index',np.repeat(material,len(template)).astype('i'))
    data.update()
    obj=bpy.data.objects.new(tag,data)
    bpy.context.collection.objects.link(obj)
    obj['tile_width_m']=width
    obj['chip_count']=n
    print(tag,len(material),len(faces),'triangles',flush=True)

course(16140,.0014,.0046,-.00037,'Small stone')
course(4930,.0048,.0093,.00012,'Coarse chips')
# The raw binder is dressed with smaller fines at bake time.
bpy.ops.mesh.primitive_cube_add(size=1,location=(0,0,-.0043))
mixing=bpy.context.object
mixing.name='Bitumen'
mixing.scale=(width,width,.008)
mixing.data.materials.append(all_materials[1])
bpy.context.scene.unit_settings.system='METRIC'
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Aggregate.blend'),compress=True)
