"""Resample the MantaFlow simulation and integrate six directions of light."""
from pathlib import Path

import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates

DIR=Path(__file__).resolve().parents[3]/'.build-tools/graphics'
G=64
volume=np.zeros((2,G,4,G,4,G,4),dtype='u1')
smoke=np.load(DIR/'pulse.npy',mmap_mode='r')
assert smoke.shape[0]==70
grid=(np.arange(G,dtype='f')+.5)/G-.5
z,y,x=np.meshgrid(grid,grid,grid,indexing='ij')
# Blender (X,Y,Z) -> game (X,Z,-Y).
uvw=np.stack((y,-z,x))
border=np.clip((.48-np.maximum.reduce(abs(uvw)))*12.,0.,1.)
window=border*border*(3.-2.*border)


def fit(cloud):
    # Anchor the moving envelope to denser pockets of smoke. Gameplay
    # supplies the flight of the centre and the spread in world metres.
    density=np.maximum(.0,cloud)**1.42
    mean=[]
    spread=[]
    dots=np.arange(len(cloud),dtype='f')
    for i in range(3):
        mass=density.sum(axis=tuple(j for j in range(3) if j!=i))
        mass/=mass.sum()
        centre=mass@dots
        mean.append(centre)
        spread.append(np.sqrt(mass@(dots-centre)**2))
    radii=np.clip(spread,np.mean(spread)*.83,np.mean(spread)*1.29)
    return np.array(mean),radii*5.61


def frame_at(t):
    index=int(t)
    right=min(len(smoke)-1,index+1)
    density=smoke[index]*(1.-t+index)+smoke[right]*(t-index)
    centre,span=fit(density)
    field=map_coordinates(density,centre[:,None,None,None]+uvw*span[:,None,None,None],
                          order=3,mode='constant')
    field=np.maximum(field,0.)*window
    field/=max(np.percentile(field,99.92),1.e-6)
    # Preserve thin filaments, but remove floating-point noise beyond
    # the core and avoid pumping exposure when one tiny region clears.
    field=np.clip((field-.049)*1.09,0.,1.)**1.39
    field*=np.clip(1.+1.975*(field-gaussian_filter(field,1.61)),.63,1.54)
    optical=np.percentile(field.sum(axis=2),99.64)/G
    return np.clip(field*(.24/optical)**.69,0.,1.)


def visibility(data,axis):
    # Incoming light from either side. Difference of transmittances is
    # the directional term in a first-order approximation of visibility.
    columns=np.cumsum(data*(7.7/G),axis=axis)
    far=np.take(columns,[-1],axis=axis)
    half=columns-data*(3.85/G)
    incoming=np.exp(half-far)-np.exp(-half)
    return gaussian_filter(incoming,.685)


for frame in range(32):
    time=frame/31.
    field=frame_at(63.*time*(.64+.36*time))
    moments=[visibility(field,k) for k in (2,1,0)]
    data=np.stack([field,*[.5+.5*a for a in moments]],axis=-1)
    plane=np.rint(data*255.).astype('u1')
    plane[plane[...,0]==0]=0
    volume[frame//16,:,(frame//4)%4,:,frame%4,:,:]=plane
    if frame%5==0:
        print('time',frame,'peak integrated opacity',
              *(np.round(np.percentile(field.sum(axis=k),99.65)/G,2) for k in range(3)),
              'active voxels',np.count_nonzero(plane[...,0]),flush=True)
    assert np.all(np.isfinite(data)) and np.count_nonzero(plane[...,0])>10000
    for i in range(3):
        assert not np.take(plane,[0,-1],axis=i).any()
volume.tofile(DIR/'models/pulse.volume')
