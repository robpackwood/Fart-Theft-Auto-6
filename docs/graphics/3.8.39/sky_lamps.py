"""Integrate the lit strips on all 11 Blender housings before raster LOD."""
from pathlib import Path
from struct import pack

import numpy as np

MODELS = Path(__file__).resolve().parents[3]/'.build-tools/graphics/models'
TYPES = ('Summit FoldedGlass Belvedere Stacks Terrace TheDraft SilverCrest CopperLantern SkyTable RelayHouse Orangery').split()
W, H, SS = 256, 384, 3


def elevation(mesh, face):
    # Four local directions. Keep the same horizontal coordinate for both
    # sides of a housing. +X,-X use Z and +Z,-Z use X.
    depth = np.full((H*SS,W*SS),-6.,'f')
    index = np.zeros_like(depth,dtype=np.int16)
    axis = 0 if face < 2 else 2
    sign = 1 if face%2==0 else -1
    pos = mesh[:, :, [2-axis,1,axis]].copy()
    pos[:,:,0] += 4.
    pos[:,:,:2] = pos[:,:,:2]*(SS*W/8.)-.5
    pos[:,:,2] *= sign
    low = np.maximum(0,np.ceil(pos.min(axis=1)[:,:2]).astype(int))
    high = np.minimum((W*SS,H*SS),np.floor(pos.max(axis=1)[:,:2]).astype(int)+1)
    for i in np.nonzero((high>low).all(axis=1))[0]:
        a,b,c = pos[i]
        u,v = b-a,c-a
        den = u[0]*v[1]-u[1]*v[0]
        if abs(den)<.0001:continue
        x0,y0=low[i]
        x1,y1=high[i]
        x=np.arange(x0,x1,dtype='f')[None,:]-a[0]
        y=np.arange(y0,y1,dtype='f')[:,None]-a[1]
        s=(x*v[1]-y*v[0])/den
        t=(y*u[0]-x*u[1])/den
        z=a[2]+s*u[2]+t*v[2]
        back=depth[y0:y1,x0:x1]
        visible=(s>=-.00001)&(t>=-.00001)&(s+t<=1.00001)&(z>back)
        np.copyto(back,z,where=visible)
        index[y0:y1,x0:x1][visible]=int(mesh[i,0,9]+.5)
    # Red and green are the separate colour sources. Premultiplied
    # light depth recovers the setback through mips. Alpha measures the
    # solid angle of the housing separately from its luminous surface.
    light=(index==5).astype('f')+(index==6)*np.float32(.73/1.39)
    white=(index==11).astype('f')
    result=np.stack([light,white,(light+white)*(depth*.125+.5),depth>-5.],axis=-1)
    result=result.reshape(H,SS,W,SS,4).mean((1,3))
    assert result[:,:,0].sum()>0 and (result[:,:,3].mean()>.13)
    return np.rint(result*255.).clip(0,255).astype('uint8')


def main():
    with (MODELS/'sky_lamps.field').open('wb') as out:
        out.write(pack('<III',W,H,4*len(TYPES)))
        for key in TYPES:
            a=np.fromfile(MODELS/(key+'2.tri'),dtype='<f4').reshape(-1,3,20)
            assert np.all(a[:,:,1]>=-.01) and np.all(a[:,:,1]<=12.)
            assert np.max(np.abs(a[:,:,[0,2]]))<=4.001
            lamps=[]
            for face in range(4):
                page=elevation(a,face)
                assert (page[:,:,1].sum()>0)==(key=='TheDraft')
                out.write(page.tobytes())
                lamps.append(round(page[:,:,0].sum()/255.))
            print(key,lamps)


if __name__=='__main__':
    main()
