"""Separate the decorative inserts of the original Blender bridge rail.

Preserve the existing structural bars, kerb, posts, shoe and handrail.
Only the infill switches to a filtered elevation at small projected sizes.
"""
from pathlib import Path
from struct import pack
import numpy as np
from scipy.sparse import csr_matrix, csgraph

ROOT=Path(__file__).resolve().parents[3]
DATA=ROOT/'.build-tools/overnight/crossings'
OUT=DATA.parent/'inserts'
OUT.mkdir(exist_ok=True)
W,H,SS=1024,320,3


def select(tri):
    # Follow welded positions through the bevels on each casting. Flat
    # normals and pigment split these corners in the final game mesh.
    _, ids=np.unique(np.round(tri[:,:,:3].reshape(-1,3),4),axis=0,return_inverse=True)
    ids=ids.reshape(-1,3)
    g=csr_matrix((np.ones(ids.size),(ids.flatten(),np.roll(ids,1,axis=1).flatten())),
                 shape=(ids.max()+1,)*2)
    count,labels=csgraph.connected_components(g,directed=False)
    result=np.zeros(len(tri),bool)
    for k in range(count):
        piece=labels[ids[:,0]]==k
        coords=tri[piece,:,:3].reshape(-1,3)
        low,high=coords.min(0),coords.max(0)
        # The end posts start at or below 154 mm and the cap above 950 mm.
        if low[1]>.19 and high[1]<.948:
            result[piece]=True
    return result


def elevation(tri):
    # Project one complete 2.7 m bay from the water. Both faces carry
    # the same pattern. The texture repeats seamlessly at the posts.
    depth=np.full((SS*H,SS*W),-.5,'f')
    channels=np.zeros((SS*H,SS*W,4),'f')
    points=tri[:,:,:3].copy()
    points[:,:,:2]=(points[:,:,:2]+[1.35,-.15])*[SS*W/2.7,SS*H/.84]-.5
    for i,(a,b,c) in enumerate(points):
        u,v=b-a,c-a
        den=u[0]*v[1]-u[1]*v[0]
        if abs(den)<1e-5:continue
        x0,y0=np.maximum(0,np.ceil(points[i,:,:2].min(0)).astype(int))
        x1,y1=np.minimum((W*SS,H*SS),np.floor(points[i,:,:2].max(0)).astype(int)+1)
        if x0>=x1 or y0>=y1:continue
        x=np.arange(x0,x1,dtype='f')[None,:]-a[0]
        y=np.arange(y0,y1,dtype='f')[:,None]-a[1]
        s=(x*v[1]-y*v[0])/den
        t=(y*u[0]-x*u[1])/den
        z=a[2]+s*u[2]+t*v[2]
        old=depth[y0:y1,x0:x1]
        visible=(s>=-.00001)&(t>=-.00001)&(s+t<=1.00001)&(z>old)
        np.copyto(old,z,where=visible)
        paint=tri[i,0,6:9]
        slot=int(tri[i,0,9])
        shade=tri[i,:,10].mean()
        pigment={0:(paint[1]/.33,0,0),1:(0,paint[0]/.97,0),3:(0,0,1.),5:(.91,0,0),7:(1.,0,0)}[slot]
        channels[y0:y1,x0:x1][visible]=np.r_[np.array(pigment)*(.72+.28*shade),1.]
    avg=channels.reshape(H,SS,W,SS,4).mean((1,3))
    assert .20<avg[:,:,3].mean()<.53 and avg[:,:,2].sum()>430
    print('Coverage and lenses',avg[:,:,3].mean(),avg[:,:,2].sum())
    return np.rint(avg*255.).clip(0,255).astype('uint8')


def main():
    for k in (0,1,2):
        mesh=np.fromfile(DATA/('Rail%d.office'%k),dtype='<f4').reshape(-1,3,13)
        assert not np.any(mesh[:,:,11:])
        insert=select(mesh)
        print(k,len(mesh),insert.sum())
        assert insert.sum()>0 and np.all(insert[mesh[:,0,9]==3])
        mesh[insert,:,11]=1.
        mesh.tofile(OUT/('Rail%d.office'%k))
    with (ROOT/'.build-tools/graphics/models/fanlight.field').open('wb') as f:
        f.write(pack('<III',W,H,1))
        f.write(elevation(mesh[insert]).tobytes())


if __name__=='__main__':
    main()
