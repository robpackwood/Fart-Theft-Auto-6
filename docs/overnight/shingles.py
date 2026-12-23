"""Build and sample repeating slates and pantiles in Blender.

One panel is eight tiles by eight courses, plus the surrounding lap.
The panel extends along X. Water runs toward +Y. Bounds are in metres.
R stores top height, G stone tone, B reflected cavity light and A wear.
"""
from pathlib import Path
import sys
import math
from random import Random
import bpy
from mathutils.bvhtree import BVHTree
import numpy as np
from scipy.ndimage import gaussian_filter, uniform_filter, map_coordinates

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'.build-tools/overnight/tiling'
OUT.mkdir(parents=True,exist_ok=True)
FILENAME=str(OUT/'Slates and Pantiles.blend')
SAMPLES=1024
SIZE={'Slate':(.275,.197,.024),'Pantile':(.27398,.324,.096)}

def tiles(name):
    pitch,rise,height=SIZE[name]
    clay=name=='Pantile'
    verts=[]
    faces=[]
    colors=[]
    def face(ids,c):
        faces.append(ids)
        colors.append(c)
    for j in range(-1,9):
        for i in range(-1,10):
            seed=Random((i%8)+8*(j%8)+(279 if clay else 910))
            colour=seed.randrange(10)
            x0=pitch*(i+(.5 if not clay and j%2 else 0.))
            y0=rise*(j+seed.uniform(-.006,.006))
            tilt=seed.uniform(-.002,.002)
            shift=seed.uniform(.0001,.0026)
            warp=seed.uniform(.0,.002)
            n=32 if clay else 19
            base=len(verts)
            for row,v in enumerate([0.,.037,.303,.605,.811,.992,1.,1.]):
                for k in range(n+1):
                    u=k/n
                    # The chipped lower edge varies from piece to piece.
                    x=x0+pitch*u+(.5-u)*(.0034 if clay else .0026)
                    y=y0+rise*v*1.114
                    z=shift+tilt*u
                    if clay:
                        # Asymmetric interlocking rolls channel the water into a trough.
                        r=math.cos(math.tau*(u-.493))
                        z+=.062*(.5+.5*r)**1.74+.018*v
                        z+=.002*math.sin(u*math.tau)*v
                        if k in (0,n):z-=.0022
                        if row==6:z-=.0025
                    else:
                        y+=v*v*seed.uniform(-.0024,.0024)
                        z+=.0118*v+warp*math.cos(u*4.51)+seed.uniform(-.00073,.00073)
                        if row>=5 and seed.random()<.2:
                            y-=.003
                            z-=.0018
                        if k in (0,n):z-=.0021
                        if row==6:z-=.0015
                    if row==7:z-=.011 if clay else .009
                    verts.append((x,y,z))
                    if k and row:
                        b=len(verts)-1
                        face((b-n-2,b-n-1,b,b-1),colour)
            for k in (0,n):
                first=base+k
                edge=[first+row*(n+1) for row in range(8)]
                lo=len(verts)
                for idx in edge:
                    x,y,_=verts[idx]
                    verts.append((x,y,-.008))
                for row in range(7):
                    group=[edge[row],edge[row+1],lo+row+1,lo+row]
                    face(group if k else group[::-1],colour)
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    obj.location.x=2.75 if clay else -.41
    obj['tile_width_m']=pitch
    obj['course_run_m']=rise
    obj['height_range_m']=height
    for number in range(10):
        shade=bpy.data.materials.new(name+' '+str(number))
        shade.roughness=.68
        dye=(.504,.125,.049) if clay else (.079,.096,.138)
        shade.diffuse_color=tuple(val*(.823+.04*number) for val in dye)+(1.,)
        mesh.materials.append(shade)
    mesh.polygons.foreach_set('material_index',np.array(colors,dtype='i'))
    return obj

def sample_grid(obj):
    pitch,rise,scale=SIZE[obj.name]
    dep=bpy.context.evaluated_depsgraph_get()
    tree=BVHTree.FromObject(obj,dep)
    count=SAMPLES
    bed=np.empty((count,count),'f')
    tone=np.empty_like(bed)
    materials=[p.material_index for p in obj.data.polygons]
    for j in range(count):
        y=(j+.5)*rise*8/count
        for i in range(count):
            x=(i+.5)*pitch*8/count
            p,n,k,d=tree.ray_cast((x,y,.175),(0.,0.,-1.),.22)
            bed[j,i]=p.z if p else -.004
            tone[j,i]=materials[k]/9. if p else .0
    # Recover sheltered crevices, edge abrasion and chip sizes in metres.
    rng=np.random.default_rng(3491)
    def blur(value,r):
        return gaussian_filter(value,r,mode='wrap')
    def field(k):
        coords=(np.arange(count,dtype='f')+.5)*k/count
        return map_coordinates(rng.standard_normal((k,k),dtype='f'),np.meshgrid(coords,coords),mode='grid-wrap')
    cloud=field(9)*.52+field(29)*.41+field(92)*.28
    sand=rng.standard_normal(bed.shape,dtype='f')
    roughness=blur(sand,.61)
    shift=blur(bed,1.3)-bed
    wide=uniform_filter(bed,23,mode='wrap')-bed
    exposure=np.clip(1.-67.*np.maximum(.0,shift)-38.*np.maximum(.0,wide),.15,1.)
    abrasion=np.clip(-121.*shift+.154*sand+.042*cloud,.0,1.)
    value=.27+tone*.453+.046*cloud+.032*roughness
    profile=blur(bed,.54)+.00032*roughness+.00056*cloud
    rgba=np.dstack([.1875+profile/(scale*1.2),value,exposure,abrasion])
    assert np.isfinite(rgba).all() and np.std(bed)>.003
    print('DATA',obj.name,'mm',bed.min()*1000,bed.max()*1000,'gap',(bed<-.003).mean())
    packed=(np.clip(rgba,0.,1.)*255+.5).astype('u1')
    packed.tofile(OUT/(obj.name+'.rgba'))

if __name__=='__main__':
    if '--rebake' not in sys.argv:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.preferences.filepaths.save_version=0
        bpy.context.scene.unit_settings.system='METRIC'
        for name in SIZE:tiles(name)
        bpy.ops.wm.save_as_mainfile(filepath=FILENAME,compress=True)
    bpy.ops.wm.open_mainfile(filepath=FILENAME,load_ui=False)
    for name in SIZE:sample_grid(bpy.data.objects[name])
    print('PASS overlapping roofing courses')
