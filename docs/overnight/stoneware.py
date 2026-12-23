"""Blender model and linear height, fired pigment, roughness and glaze bake.
A tile spans .30 x .15 m within the 1.80 m repeat. The last half tile in
the offset course repeats the one at its start. The grout bed is Z zero.
"""
from pathlib import Path
from math import pi,cos,sin
import bpy
import numpy as np
from mathutils.bvhtree import BVHTree
from scipy.ndimage import gaussian_filter

root=Path(__file__).resolve().parents[2]
out=root/'.build-tools/overnight/stoneware'
out.mkdir(exist_ok=True,parents=True)
blend=out/'Fired Stoneware.blend'
rng=np.random.default_rng(857033)
n=1536
vertices=[]
faces=[]
indices=[]

def ceramic(x,y,tint,dx,dy,warp,tilt,skew):
    last=[]
    # Form the sides, rounded shoulders, meniscus and broad crown.
    for inset,h,r in [(.0,-.005,.005),(.0,.0013,.005),(.00066,.00269,.0053),
                      (.0024,.00368,.0055),(.0046,.00406,.0057),
                      (.0081,.00417,.0062),(.027,.00426,.008),(.054,.00442,.011)]:
        ring=[]
        for j in range(4):
            u=(.1478-r-inset)*(1 if j in [0,3] else -1)
            v=(.0728-r-inset)*(1 if j<2 else -1)
            for k in range(6):
                t=pi*.5*(j+k/5)
                a=u+r*cos(t)
                b=v+r*sin(t)
                ring.append(len(vertices))
                vertices.append((x+dx+a-skew*b,y+dy+b+skew*a,h+warp+tilt*a+.00021*sin(18*a+7*b)))
        if last:
            for i in range(len(last)):
                faces.append((last[i-1],last[i],ring[i],ring[i-1]))
                indices.append(tint)
        else:
            faces.append(tuple(reversed(ring)))
            indices.append(tint)
        last=ring
    faces.append(tuple(last))
    indices.append(tint)

def model():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    bpy.context.scene.unit_settings.system='METRIC'
    for j in range(12):
        for i in range(6):
            x=.3*(i+.5-.5*(j%2))
            y=(j+.5)*.15
            args=(int(rng.integers(0,12)),rng.uniform(-.0008,.0008),rng.uniform(-.0008,.0008),
                  rng.uniform(-.00026,.00035),rng.uniform(-.0018,.0018),rng.uniform(-.0038,.0038))
            ceramic(x,y,*args)
            if j%2 and not i:ceramic(x+1.8,y,*args)
    mesh=bpy.data.meshes.new('Pressed clay')
    mesh.from_pydata(vertices,[],faces)
    for i in range(12):
        m=bpy.data.materials.new('Kiln %02d'%i)
        k=.77+.014*i
        m.diffuse_color=(k,.94*k,.846*k,1.)
        m.roughness=.269+.022*(i%4)
        mesh.materials.append(m)
    mesh.polygons.foreach_set("material_index",np.asarray(indices,'i'))
    mesh.update()
    o=bpy.data.objects.new('Running bond',mesh)
    bpy.context.collection.objects.link(o)
    o['repeat']=1.8
    o['unit']='metres'
    bpy.ops.mesh.primitive_cube_add(size=1,location=(.9,.9,-.0125))
    bed=bpy.context.object
    bed.dimensions=(1.8,1.8,.025)
    bed.name='Lime grout'
    m=bpy.data.materials.new('Grout')
    m.diffuse_color=(.21,.19,.158,1.)
    bed.data.materials.append(m)
    bpy.ops.wm.save_as_mainfile(filepath=str(blend),compress=True)
    bpy.ops.wm.open_mainfile(filepath=str(blend),load_ui=False)

def bake():
    clay=bpy.data.objects['Running bond']
    tree=BVHTree.FromObject(clay,bpy.context.evaluated_depsgraph_get())
    index=np.empty(len(clay.data.polygons),'i')
    clay.data.polygons.foreach_get('material_index',index)
    height=np.zeros((n,n),'f')
    kiln=np.zeros_like(height)
    axis=(np.arange(n)+.5)*1.8/n
    for row,y in enumerate(axis):
        for col,x in enumerate(axis):
            p,normal,face,dist=tree.ray_cast((x,y,.012),(0,0,-1),.012)
            if p is not None:
                height[row,col]=p.z
                kiln[row,col]=index[face]
    print('Surface',height.min(),height.max(),np.mean(height>0),flush=True)
    assert .92<np.mean(height>0)<.99 and height.max()<.0059
    def field(s):
        a=gaussian_filter(rng.standard_normal((n,n),dtype='f'),s,mode='wrap')
        return np.clip(a/a.std(),-2.7,2.7)
    fired=field(11)
    peel=field(1.2)
    grit=field(.4)
    pits=np.maximum(.0,peel+grit*.4-2.48)
    edge=np.exp(-((height-.00345)/.00074)**2)
    glaze=np.clip((height-.00018)/.0015,0.,1.)
    grout=1.-glaze
    burn=(kiln-5.5)/11.
    pigment=.52+glaze*(burn*.24+fired*.034+peel*.018+.039*edge)
    pigment+=grout*(.141*grit+.066*fired)-.146*pits
    rough=glaze*(.294+burn*.091+peel*.026+.032*edge)+grout*(.819+.079*grit)+.16*pits
    height+=grout*(.00037+.000159*grit)+glaze*(.000053*fired+.000012*peel-.000439*pits)
    rgba=np.stack([height/.006,pigment,rough,glaze],-1)
    rgba=gaussian_filter(rgba,(.49,.49,0.),mode='wrap')
    np.uint8(np.clip(rgba,0.,1.)*255+.5).tofile(out/'stoneware.rgba')
    print('PASS ceramic relief',rgba.mean(axis=(0,1)))

if __name__=='__main__':
    model()
    bake()
