"""Fill the two banks of the Finger's part with scalp-fitted strands.

The long crest on one side should turn up and away from the shorter
temple section. Guide roots start just under the *actual* scalp, sampled
in a curved strip from the front of the part to the occipital area.
"""
from pathlib import Path
import numpy as np
from mathutils.bvhtree import BVHTree
from scipy.interpolate import RectBivariateSpline
from scipy.ndimage import gaussian_filter

ROOT=Path(__file__).resolve().parents[3]
WORK=ROOT/'.build-tools'
DEST=WORK/'graphics/sidecomb'
C=np.array([0.,.127,.007])
R=np.array([.079,.106,.105])
MARK=.9375


def unit(p):
    return p/np.maximum(1e-10,np.linalg.norm(p,axis=-1,keepdims=True))


def smooth(a,b,x):
    t=np.clip((x-a)/(b-a),0.,1.)
    return t*t*(3.-2.*t)


def polar(a,u):
    return unit(R*np.stack([-np.sin(a)*np.cos(u),np.cos(a)*np.cos(u),np.sin(u)],axis=-1))


def fit_scalp(v,t):
    skull=t[(v[t,8]==0).all(axis=1)]
    tree=BVHTree.FromPolygons(v[:,:3].tolist(),skull.tolist(),all_triangles=True)
    a=np.linspace(-1.46,1.49,172)
    u=np.linspace(-1.31,1.04,134)
    rays=polar(*np.meshgrid(a,u,indexing='ij'))
    rows=[]
    for row in rays:
        distances=[tree.ray_cast(C+d*.244,-d)[3] for d in row]
        assert None not in distances
        rows.append(.244-np.array(distances))
    # Preserve the broad changes in head shape under the crest, but let
    # each lock bridge the millimetre-scale bumps across the mesh rings.
    return RectBivariateSpline(a,u,gaussian_filter(rows,1.14))


class Layer:
    def __init__(self,name,src):
        self.name=name
        self.base=src
        self.vertices=np.fromfile(src/(name+'.vertices'),'<f4').reshape(-1,10)
        self.faces=np.fromfile(src/(name+'.elements'),'<i4').reshape(-1,3)
        self.points=[self.vertices]
        self.indices=[self.faces]
        self.axes=[]
        self.start=len(self.vertices)

    def lock(self,p,n,t,u,v,kind,dye):
        rows,columns=p.shape[:2]
        a=np.arange(rows*columns).reshape(rows,columns)[:-1,:-1].ravel()+self.start
        self.indices.extend([np.stack([a,a+1,a+columns],axis=-1),
                             np.stack([a+1,a+columns+1,a+columns],axis=-1)])
        uv=np.stack(np.broadcast_arrays(u,v,kind,dye,p[:,:,0])[:4],axis=-1)
        self.points.append(np.concatenate((p,n,uv),axis=-1).reshape(-1,10))
        self.axes.append(np.broadcast_to(t[:,None],p.shape).reshape(-1,3))
        self.start+=p.shape[0]*p.shape[1]

    def write(self):
        label=self.name
        v=np.vstack(self.points).astype('<f4')
        triangles=np.vstack(self.indices).astype('<i4')
        v.tofile(DEST/(label+'.vertices'))
        triangles.tofile(DEST/(label+'.elements'))
        print(label,'side part adds',len(v)-len(self.vertices),'vertices and',len(triangles)-len(self.faces),'triangles')
        assert np.isfinite(v).all() and np.max(triangles)<len(v)
        for slot in range(3 if label.endswith('_groom') else 4):
            key=label+'.channel'+str(slot)
            raw=np.fromfile(self.base/key,'<f4').reshape(-1,4)
            extra=np.zeros((len(v)-len(raw),4),'<f4')
            if slot==0:
                extra[:,:3]=np.vstack(self.axes)
                extra[:,3]=MARK
            np.vstack([raw,extra]).tofile(DEST/key)
        if label=='finger':
            key=label+'.projection'
            extra=np.zeros((len(v)-len(self.vertices),4),'<f4')
            with (DEST/key).open('wb') as f:
                f.write((self.base/key).read_bytes())
                f.write(extra.tobytes())


def free_locks(main,fine,scalp):
    rng=np.random.default_rng(824924)
    rand=rng.uniform
    t=np.linspace(0.,1.,24)
    v=t[:,None]
    side=np.linspace(-1.,1.,5)[None,:]
    hairs=np.array([[-1.,1.]])
    # The part rolls inward behind the crown. Cluster the roots at
    # irregular intervals and feather both banks toward the back.
    for bank in [-1,1,0,2]:
        for i in range(45 if bank in [-1,1] else 15):
            u0=.727-1.335*i/44+rand(-.012,.012)
            pivot=.526+.04*np.sin(5.43*u0)+.024*np.cos(12.*u0)
            extent=smooth(-.72,-.26,u0)*smooth(.805,.61,u0)
            a0=pivot+bank*rand(-.086,.011)
            rise=.146*np.sin(t*np.pi)+.04*np.sin(t*2.1*np.pi+3.*u0)
            length=rand(.63,.97) if bank<0 else rand(.424,.685)
            a=a0+bank*(length*(.41*t+.59*t**1.35)+rise*.14)
            u=u0-t*rand(.302,.522)-.071*np.sin(np.pi*t)+.027*np.sin(6.8*t+7.*u0)
            if bank==0:
                # Short backward arcs under the part run towards the ear,
                # filling the triangular opening below the front fan.
                q=i/14.
                start=.677+.249*q+rand(-.026,.023)
                a=start+(.224+.051*q)*t-.149*np.sin(t*np.pi)
                u=.779-.083*q-t*rand(.643,.88)
                u+=.031*np.sin(6.63*t+i*.63)
                extent=.74-.12*q
            if bank==2:
                # Cross the join where the far tips of the long side
                # disappear into the back of the head.
                q=i/14.
                start=-.224-.662*q+rand(-.039,.031)
                a=start-.246*t-.126*np.sin(np.pi*t)
                u=-.208+.319*q-t*rand(.826,1.012)
                u+=.031*np.sin(8.*t+i*.87)
                extent=.56+.14*q
            ray=polar(a,u)
            normal=unit(ray/R**2)
            arch=np.sin(t*np.pi)**.89
            loft=rand(.0053,.0094) if bank<0 else rand(.0039,.0071)
            if bank==0:loft+=.00105
            crest=loft*(.56+.55*extent)*arch-.00231-.003*smooth(.7,1.,t)
            p=C+scalp.ev(a,u)[:,None]*ray+normal*crest[:,None]
            axis=unit(np.gradient(p,axis=0))
            transverse=unit(np.cross(axis,normal))
            up=unit(np.cross(transverse,axis))
            width=rand(.0037,.0067)*(.41+.66*smooth(.0,.32,v))*(1.-.97*smooth(.49,1.,v))
            roof=.00118*arch[:,None]*(1.-side**2)
            arc=p[:,None]+transverse[:,None]*(width*side)[...,None]+up[:,None]*roof[...,None]
            n=unit(up[:,None]+transverse[:,None]*(side*.33)[...,None])
            shade=rand(.31,.68)
            main.lock(arc,n,axis,rand(-.38,.38)+side*.009,v,3.,shade)
            # Broken outlines and crossing hairs live only in the close
            # groom. Their tapered ends return to the underlying layer.
            for j in range(6):
                offset=rand(-.98,.98)+.19*np.sin(8.*t+rand(0.,6.28))
                high=.00116*(1.-offset**2)+rand(.00016,.00151)
                high+=rand(.0004,.00196) if j==0 else .0
                high+=.00041*np.sin(13.*t+rand(0.,6.28))
                q=p+transverse*(offset*width.ravel())[:,None]+up*(high*arch)[:,None]
                narrow=rand(.00015,.00039)*(.16+.84*arch[:,None])
                curve=q[:,None]+transverse[:,None]*(narrow*hairs)[...,None]
                n=unit(up+transverse*offset[:,None]*.226)
                fine.lock(curve,np.broadcast_to(n[:,None],curve.shape),unit(np.gradient(q,axis=0)),
                          (hairs+1.)*.5,v,9.,np.clip(shade+rand(-.25,.25),.011,.988))


def coverage(main):
    # Trace evenly spaced directions on both sides of the original seam.
    # The close groom vanishes at street distance so only test the shell.
    v=np.vstack(main.points)[:,:3]
    t=np.vstack(main.indices)
    skin=main.faces[(main.vertices[main.faces,8]==0).all(axis=1)]
    shell=main.faces[(main.vertices[main.faces,8]==3).all(axis=1)]
    rays=polar(*np.meshgrid(np.linspace(.23,.781,40),np.linspace(-.56,.442,60)))
    def probe(faces):
        surface=BVHTree.FromPolygons(v.tolist(),faces.tolist(),all_triangles=True)
        hits=[surface.ray_cast(C+r*.25,-r)[3] for r in rays.reshape(-1,3)]
        return np.array([hit if hit is not None else 1. for hit in hits])
    bare=probe(skin)
    old=bare-probe(shell)
    full=bare-probe(np.vstack((shell,t[len(main.faces):])))
    print('Scalp coverage',np.sum(old>0.),'to',np.sum(full>0.),'of',len(old),'max thickness mm',1000*full.max())
    assert np.sum(full>0.)>2300 and full.max()<.014


def generate():
    DEST.mkdir(parents=True,exist_ok=True)
    main=Layer('finger',WORK/'graphics/brows')
    fine=Layer('finger_groom',WORK/'detail/players')
    scalp=fit_scalp(main.vertices,main.faces)
    free_locks(main,fine,scalp)
    coverage(main)
    main.write()
    fine.write()
    return DEST
