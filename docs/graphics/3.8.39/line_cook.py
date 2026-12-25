"""Fit five sizes of kitchen linen to both clothed Blender torsos."""
from pathlib import Path
import sys
from math import pi
import bpy
import numpy as np
from scipy.ndimage import map_coordinates as sample

ROOT=Path(__file__).resolve().parents[3]
WORK=Path(sys.argv[1]) if len(sys.argv)>1 else ROOT/'.build-tools/graphics/locals'
bpy.ops.wm.read_factory_settings(use_empty=True)

def smooth(a,b,u):
    v=np.clip((u-a)/(b-a),0,1)
    return v*v*(3.-2.*v)

def fit(cut):
    # The street tailor exports 36 points around each of 24 closed rings
    # after applying its baked shirt deformation. Work in metres throughout.
    shirt=np.fromfile(WORK/f'Form{cut}.drape','<f4').reshape(24,36,3)
    fabric=bpy.data.collections.new(f'Line cook {cut}')
    bpy.context.scene.collection.children.link(fabric)
    nodes=[]
    ids=[]
    def mesh(label,p,slot=0,body=False):
        m,n=p.shape[:2]
        points=p.reshape(-1,3)
        xyz=np.c_[-points[:,2],-points[:,0],points[:,1]]
        quads=[(a,a+n,a+n+1,a+1) for a in range((m-1)*n) if (a+1)%n]
        data=bpy.data.meshes.new(label)
        data.from_pydata(xyz.tolist(),[],quads)
        data.polygons.foreach_set('use_smooth',np.ones(len(quads),bool))
        data.update()
        obj=bpy.data.objects.new(label,data)
        obj.location=((cut%5-2)*.714,(cut//5)*.68,0)
        fabric.objects.link(obj)
        mat=bpy.data.materials.new(label)
        mat.diffuse_color=[(.056,.135,.119,1),(.036,.054,.064,1),(.394,.191,.024,1),
                           (.081,.15,.127,1),(.21,.197,.173,1)][slot]
        data.materials.append(mat)
        if body:
            obj.hide_render=True
            obj.display_type='WIRE'
            return
        v,u=np.mgrid[0:1:complex(m),0:1:complex(n)]
        uv=np.c_[u.ravel(),v.ravel()]
        layer=data.uv_layers.new(name='Weave')
        for loop in data.loops:layer.data[loop.index].uv=uv[loop.vertex_index]
        normal=np.array([v.normal[:] for v in data.vertices])
        normal=np.c_[-normal[:,1],normal[:,2],-normal[:,0]]
        offset=sum(len(v) for v in nodes)
        nodes.append(np.c_[points,normal,uv,np.full(len(uv),slot)])
        for a,b,c,d in quads:ids.extend([offset+a,offset+c,offset+b,offset+a,offset+d,offset+c])
        mod=obj.modifiers.new('Rolled edge','SOLIDIFY')
        mod.thickness=.0019
        mod.offset=-1
    mesh('Tailor reference',np.concatenate((shirt,shirt[:,:1]),axis=1),4,True)
    expanded=np.pad(shirt,((0,0),(4,4),(0,0)),mode='wrap')
    def take(row,theta):
        loc=np.broadcast_arrays(row,np.mod(-theta*18/pi,36.)+4)
        return np.stack([sample(expanded[:,:,j],loc,order=3,mode='nearest') for j in range(3)],axis=-1)
    def project(angle,height,clear):
        lo=np.full_like(angle,2.)
        hi=np.full_like(angle,16.)
        for i in range(13):
            row=.5*(lo+hi)
            low=take(row,angle)[:,:,1]<height
            lo=np.where(low,row,lo)
            hi=np.where(low,hi,row)
        p=take(row,angle)
        p[:,:,1]=height
        p[:,:,0]+=np.cos(angle)*clear
        p[:,:,2]+=np.sin(angle)*clear
        return p
    def bib(u,v,lip=0):
        height=.777+v*.493+.004*np.sin(3*u+.34*cut)*(1.-v)
        h=height-.964
        spread=.715+.754*(1.-smooth(-.063,.249,h))
        angle=u*spread
        fade=smooth(1.23,.967,height)
        gather=np.sin(19*u+4*v+cut*.45)*.0034+np.sin(27*u+6*v)*.0019
        ease=.011+.003*np.cos(12*v+4*u)+gather*(.31+.69*fade)+.028*smooth(.897,.766,height)
        return project(angle,height,ease+lip)
    v,u=np.mgrid[0:1:41j,-1:1:43j]
    mesh('Twill bib',bib(u,v))
    v,u=np.mgrid[0:1:13j,-1:1:23j]
    mesh('Double pocket',bib(.475*u,.111+.193*v,.004+.008*v*(1-u*u)*np.sin(u*pi)**2),3)
    v,u=np.mgrid[0:1:6j,-1:1:75j]
    mesh('Waist tape',project(pi*u,.935+.039*v+.004*np.sin(5*u),
         .011+.017*(1.-smooth(.827,1.61,abs(pi*u)))+.001*np.sin(v*pi)),1)
    for side in [-1,1]:
        # Follow the neck slope up over the shoulder, cross the blade
        # and draw each tie into the opposite side of the belt.
        y,u=np.mgrid[0:1:38j,-1:1:6j]
        theta=.554-.137*smooth(.0,.33,y)+.19*smooth(.33,.48,y)
        theta+=1.87*smooth(.37,.544,y)+1.59*smooth(.535,1.,y)
        angle=(theta+u*.089)*side
        h=1.237+.185*smooth(.0,.494,y)-.474*smooth(.502,1.,y)
        reach=.005+.005*smooth(.0,.3,y)+(.007 if side==1 else .0)*smooth(.56,.681,y)
        p=project(angle,h,reach)
        over=smooth(1.316,1.413,h)
        # Tangent across the top, in front of the collar binding.
        p[:,:,0]=p[:,:,0]*(1.-over)+over*(.094*np.cos(theta)-.018)
        p[:,:,2]=p[:,:,2]*(1.-over)+over*((.106+.013*u)*side)
        p[:,:,1]-=.004*np.sin(u*1.3)*over
        mesh('Suspender',p if side>0 else p[:,::-1],1)
        a,t=np.mgrid[-1:1:9j,0:2*pi:21j]
        z=np.cos(t)*(.009+.0022*np.cos(pi*a))
        q=1.251+np.sin(t)*(.009+.0022*np.cos(pi*a))
        mesh('Eyelet',project(side*.554+z/.15,q,.017+.002*np.sin(pi*a)),2)
    v=np.vstack(nodes)
    assert np.isfinite(v).all()
    assert np.min(np.linalg.norm(v[:,3:6],axis=1))>.999
    v.astype('<f4').tofile(WORK/f'Form{cut}.bib')
    np.array(ids,dtype='<i4').tofile(WORK/f'Form{cut}.seams')
    print(cut,len(v),len(ids)//3,flush=True)

for i in range(10):fit(i)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'docs/graphics/sources/Line Cooks.blend'),compress=True)
