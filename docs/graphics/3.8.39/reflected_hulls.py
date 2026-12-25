"""Sample both Blender vessels in their own frames for water reflections."""
from pathlib import Path

import bpy
import numpy as np
from mathutils.bvhtree import BVHTree
from scipy.ndimage import gaussian_filter

ROOT=Path(__file__).resolve().parents[3]
DIR=ROOT/'.build-tools/graphics/models'
W,H,D=192,88,60


def bake(name, step):
    # The evaluated Blender export includes the interior openings, running
    # lights and shipyard equipment at their actual positions.
    tri=np.fromfile(DIR/(name+'2.tri'),'<f4').reshape(-1,3,20)
    slot=tri[:,0,9].astype(int)
    assert set(slot)==set(range(1,19))
    v=tri[:,:,:3].reshape(-1,3)
    assert np.all(np.max(np.abs(v[:,[0,2]]),axis=0)<np.array([96,30])*step)
    tree=BVHTree.FromPolygons(v.tolist(),np.arange(len(v)).reshape(-1,3).tolist(),all_triangles=True)
    neutral=tri[:,:,6:9].mean(axis=1)@np.array([.24,.63,.13])
    coating=np.where(slot==2,neutral,0.)
    light=np.where(np.isin(slot,[8,15,18]),1.,np.where(slot==12,.729,0.))
    neutral=np.where((slot==2)|(slot==12),0.,neutral)
    neutral*=.83+.17*tri[:,:,4].mean(1)
    z,y,x=np.indices((D,H,W))
    xyz=np.stack([x-95.5,y-11.5,z-29.5],axis=-1)*step
    distances=np.empty((D,H,W),'f')
    slots=np.empty((D,H,W),'i')
    dst=distances.ravel()
    ids=slots.ravel()
    closest=tree.find_nearest
    for i,point in enumerate(xyz.reshape(-1,3).tolist()):
        _,_,ids[i],dst[i]=closest(point)
    # Smooth pigments alone so distant surfaces cannot shrink into gaps.
    def channel(f):
        return gaussian_filter(f[slots],.347,mode='nearest')
    samples=np.stack([distances*.5,channel(coating),channel(neutral),channel(light)],axis=-1)
    assert np.isfinite(samples).all()
    for code in [1,2,12]:
        count=np.count_nonzero((slot[slots]==code)&(distances<step*.71))
        print(name,'slot',code,count,flush=True)
        assert count>350
    return np.rint(np.clip(samples,0.,1.)*255).astype('u1')


volume=np.concatenate([bake('CoastLaunch',.08),bake('IslandFerry',.12)],axis=2)
assert volume.shape==(60,88,384,4)
volume.tofile(DIR/'hulls.volume')
