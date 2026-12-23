"""Bake linear world-space relief, stone variation and void fraction from Blender."""
from pathlib import Path
import bpy
import numpy as np
from scipy.ndimage import gaussian_filter as blur
from scipy.ndimage import uniform_filter as average
from emboss import project_mesh,pack

out=Path(__file__).resolve().parents[2]/'.build-tools'/'overnight'/'aggregate'
bpy.ops.wm.open_mainfile(filepath=str(out/'Aggregate.blend'))
tiles=[]
for source in bpy.context.scene.objects:
    if source.type!='MESH' or not source.get('tile_width_m'):continue
    width=source['tile_width_m']
    data=source.data
    data.calc_loop_triangles()
    xyz=np.empty(len(data.vertices)*3,'f')
    tris=np.empty(len(data.loop_triangles)*3,'i')
    mat=np.empty(len(data.loop_triangles),'i')
    data.vertices.foreach_get('co',xyz)
    data.loop_triangles.foreach_get('vertices',tris)
    data.loop_triangles.foreach_get('material_index',mat)
    pigments=np.array([list(m.diffuse_color[:3]) for m in data.materials])**(1/2.2)
    # Read the oriented, evaluated casting. The back cap is under the binder.
    points=xyz.reshape(-1,3)[tris].reshape(-1,3,3)
    visible=(points[:,:,2].max(axis=1)>-.0014)
    raw=np.zeros((int(visible.sum()),3,9),'f')
    raw[:,:,:3]=points[visible][:,:,[0,2,1]]
    raw[:,:,2]*=-1.
    raw[:,:,6:]=pigments[mat[visible],None,:]
    tiles.append(raw)
    print(source.name,len(raw),'exposed faces',flush=True)
side=3072
h,c=project_mesh(np.concatenate(tiles),width,width,side)
rng=np.random.default_rng(1328)
powder=rng.standard_normal(h.shape,dtype='f')
micro=blur(powder,1.17,mode='wrap')*4.16
sand=blur(powder,2.75,mode='wrap')*9.78
var=average(micro,57,mode='wrap')*13.7
mastic=-.00028+micro*.000148+sand*.000149+var*.000092
press=np.clip(.5+1700*(h-mastic),0,1)
level=np.maximum(h,mastic)
# Soft tar meniscus. Compression leaves polished facets at the high points.
level=.62*blur(level,.91,mode='wrap')+.38*blur(level,2.1,mode='wrap')
pits=np.clip(-.57*micro-.33*sand+.26*var-.86,0,1)*(1.-.7*press)
level+=(.000103*micro+.000072*powder)*(1.-.6*press)-pits*.00057
smooth=average(level,31,mode='wrap')
relief=level-smooth
voids=np.clip(np.maximum(pits,(-relief-.00024)*1114),0,1)
base=(.212+.018*var)*(1.-press)+c[:,:,1]*press
fracture=level-average(level,7,mode='wrap')
base+=.016*powder+.021*micro+.018*sand+relief*37+fracture*60
base-=.062*voids
# Normals run in X and -Z, matching upward-facing Godot boxes/planes.
normal=blur(level,.79,mode='wrap')
x,z=((np.roll(normal,1,i)-np.roll(normal,-1,i))*side/(width*2.) for i in (1,0))
k=.5/np.sqrt(1.+x*x+z*z)
field=np.dstack((.5+x*k,.5-z*k,.5+(base-base.mean())*1.42,voids))
assert np.isfinite(field).all()
pack(field,1536,out/'stone.rgba')
sample=np.fromfile(out/'stone.rgba',dtype='u1').reshape(-1,4)/255.
print('mean',sample.mean(0),'sigma',sample.std(0),'press',press.mean(),flush=True)
