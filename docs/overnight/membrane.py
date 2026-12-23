"""Bake a four-course, mineral-capped, roll roofing sample in Blender.
R stores relief, G crushed mineral reflectance, B water retention, A exposed seam.
"""
import sys
from pathlib import Path
import bpy
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter, uniform_filter
from math import tau

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'.build-tools/overnight/membrane'
OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
rng=np.random.default_rng(23071)
size=4.32
n=480
bake=1536

def smooth(a):
    u=np.clip(a,0.,1.)
    return u*u*(3.-2.*u)

def field(side,scale):
    noise=rng.standard_normal((scale,scale),dtype=np.float32)
    v=np.arange(side,dtype=np.float32)*scale/side
    return map_coordinates(noise,np.meshgrid(v,v),order=3,mode='grid-wrap')

def wash(a,r):
    return uniform_filter(a,size=r,mode='wrap')

def blur(a,r):
    return gaussian_filter(a,r,mode='wrap')

def sample(a):
    p=(np.arange(bake,dtype=np.float32)+.5)*n/bake
    return map_coordinates(a,np.meshgrid(p,p,indexing='ij'),order=3,mode='grid-wrap')

def periodic(x):
    return (x+size*.5)%size-size*.5

def curve(a,b,d):
    return np.exp(-np.square((a-b)/d))

def deposit(coordinates):
    # Four staggered rolls overlap. One narrow bead of oxidised compound
    # follows the lap, with a wider soft wrinkle on the exposed side.
    x,y=coordinates
    bed=field(n,4)*.00248+field(n,11)*.00119+field(n,47)*.00041
    bend=.0021*field(n,14)+.000864*field(n,79)
    pitch=size/4.
    u=((x+bend)/pitch+.311)
    course=np.floor(u).astype(np.int32)%4
    left=((u+.5)%1-.5)*pitch
    offsets=np.array([.347,2.441,1.114,3.207],dtype='f')
    end=periodic(y-offsets[course]+.414*bend)
    lift=bed.copy()
    vulcan=np.zeros_like(left)
    for edge in (left,end):
        lift+=.00465*smooth((edge+.008)/.014)*smooth((.108-edge)/.081)
        lift-=.00195*curve(edge,-.011,.007)
        lift+=.00097*curve(edge,.083,.016)
        vulcan+=.832*curve(edge,-.009,.011)+.481*curve(edge,.008,.008)
        vulcan+=.204*curve(edge,.059,.042)
    repair=np.zeros_like(left)
    for _ in range(17):
        dx=periodic(x-rng.random()*size)
        dy=periodic(y-rng.random()*size)
        a=rng.random()*tau
        run=dx*np.cos(a)-dy*np.sin(a)
        cross=dx*np.sin(a)+dy*np.cos(a)
        long=curve(run,0.,rng.uniform(.068,.341))
        wrinkle=curve(cross+.014*np.sin(run*9.),0.,rng.uniform(.011,.031))*long
        lift+=wrinkle*rng.uniform(.003,.008)
        repair+=wrinkle
    lap=np.clip(vulcan+.033*repair,0.,1.)
    return lift,lap,course

def build():
    # Use a regular grid so source vertices can be edited and rebaked.
    a=np.arange(n,dtype='f')*size/n
    x,y=np.meshgrid(a,a)
    height,lap,course=deposit((x,y))
    pos=np.dstack([x-size*.5,.5*size-y,height])
    pos=np.pad(pos,((0,1),(0,1),(0,0)),mode='wrap')
    pos[:,-1,0]+=size
    pos[-1,:,1]-=size
    ids=np.arange((n+1)*(n+1),dtype=np.int32).reshape(n+1,n+1)
    quads=np.stack([ids[:-1,:-1],ids[1:,:-1],ids[1:,1:],ids[:-1,1:]],-1)
    mesh=bpy.data.meshes.new('Felt under heat')
    mesh.vertices.add(pos.shape[0]*pos.shape[1])
    mesh.vertices.foreach_set('co',pos.astype('f').ravel())
    mesh.loops.add(4*n*n)
    mesh.loops.foreach_set('vertex_index',quads.ravel())
    mesh.polygons.add(n*n)
    mesh.polygons.foreach_set('loop_start',np.arange(n*n,dtype=np.int32)*4)
    for label,g in zip(['Mineral felt A','Mineral felt B','Mineral felt C','Mineral felt D','Hot bitumen'],[.376,.412,.34,.383,.196]):
        mat=bpy.data.materials.new(label)
        mat.diffuse_color=(g**2.2,(g*.993)**2.2,(g*.981)**2.2,1.)
        mat.roughness=.52 if label=='Hot bitumen' else .818
        mesh.materials.append(mat)
    idx=np.where(lap>.51,4,course).astype('i')
    mesh.polygons.foreach_set('material_index',idx.ravel())
    mesh.update()
    obj=bpy.data.objects.new("Membrane 4.32 m",mesh)
    obj['pitch']=size/4.
    obj['repeat_m']=size
    bpy.context.collection.objects.link(obj)
    for key,values in [('weld',lap),('roll',course)]:
        channel=mesh.attributes.new(key,'FLOAT','POINT')
        channel.data.foreach_set('value',np.pad(values.astype('f'),((0,1),(0,1)),mode='wrap').ravel())
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Roofing.blend'),compress=True)

def output():
    obj=bpy.data.objects["Membrane 4.32 m"]
    data=obj.data
    coords=np.empty((n+1,n+1,3),'f')
    data.vertices.foreach_get('co',coords.ravel())
    def attribute(key):
        v=np.empty((n+1,n+1),'f')
        data.attributes[key].data.foreach_get('value',v.ravel())
        return v[:-1,:-1]
    bed=sample(coords[:-1,:-1,2])
    lap=sample(attribute('weld'))
    roll=sample(np.array([.0,.027,-.047,.016],'f')[np.int32(attribute('roll'))])
    # A light chalk deposit develops along the edge of transient puddles.
    pool=blur(bed,7)
    spread=wash(bed,199)-pool
    depth=np.clip(.53-pool*89+spread*127,0.,1.)
    dry_edge=curve(depth,.792,.081)
    dust=field(bake,21)*.527+field(bake,63)*.386+field(bake,204)*.291
    stone=field(bake,718)
    grains=rng.standard_normal(bed.shape,dtype='f')
    pits=np.clip(blur(grains,.709)*2.94-1.93,0.,1.)
    compound=np.clip(lap*(.964+.184*stone+.261*dust)+.56*pits,0.,1.)
    salt=np.clip(dry_edge*.217*(.59+.246*dust),0.,.247)
    reflected=.486+roll+.083*dust+.071*stone+.092*grains-.282*compound+salt-.056*depth
    relief=bed+.000533*stone+.000331*grains-.00122*pits
    # Twenty-eight millimetres cover the swells and compressed patches.
    rgba=np.dstack([.5+relief/.028,reflected,depth,compound])
    assert np.isfinite(rgba).all()
    packed=(np.clip(rgba,0.,1.)*255+.5).astype('u1')
    packed.tofile(OUT/'membrane.rgba')
    print('DATA mm',round(float(relief.min())*1e3,3),round(float(relief.max())*1e3,3),
          'lap area',round(float((compound>.4).mean()),4),'packed',packed.nbytes)
    print('PASS roofing membrane')

if __name__=='__main__':
    if '--rebake' in sys.argv:bpy.ops.wm.open_mainfile(filepath=str(OUT/'Roofing.blend'))
    else:build()
    rng=np.random.default_rng(23072)
    output()
