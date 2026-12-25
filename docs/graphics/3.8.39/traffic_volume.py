"""World-space reflections of the game's fifteen actual vehicles.

Extract the Horizon meshes with traffic_moulds.gd first. Blender's
nearest-surface queries preserve narrow mirrors, roof packs, panel rakes,
wheel wells and the different lens positions on the imported body kits.
"""
from pathlib import Path
import struct
import sys

import bpy
from mathutils.bvhtree import BVHTree
import numpy as np
from scipy.ndimage import gaussian_filter

ROOT=Path(__file__).resolve().parents[3]
DATA=Path(sys.argv[1]) if len(sys.argv)>1 else ROOT/'.build-tools/graphics/traffic'
W,H,D=48,36,96
VOXEL=.06
Z,Y,X=np.indices((D,H,W),dtype=float)
XYZ=np.stack([X+.5-W*.5,Y-.5,Z+.5-D*.5],axis=-1)*VOXEL


def bake(design):
    with (DATA/('Car%d.bin'%design)).open('rb') as f:
        n=struct.unpack('<I',f.read(4))[0]
        v=np.fromfile(f,'<f4',n*10).reshape(n,10)
        t=np.fromfile(f,'<i4').reshape(-1,3)
    # Tags and colours are constant over a face on the indexed surface.
    role=v[t[:,0],6].astype(int)
    assert np.all(role[:,None]==v[t,6]) and len(np.unique(role))==6
    assert np.max(np.abs(v[:,0]))<1.33 and np.max(np.abs(v[:,2]))<2.8
    assert v[:,1].min()>-.04 and v[:,1].max()<2.03
    normal=v[t,3:6].mean(1)
    trim=v[t,7:10].mean(1)@np.array([.21,.72,.07])
    geo=BVHTree.FromPolygons(v[:,:3].tolist(),t.tolist(),all_triangles=True)
    # Nearest distance, paint contribution, neutral tint and optics. The
    # live shader supplies paint, sun strength, brake state and broken lamps.
    index=np.empty((D,H,W),'i')
    sdf=np.empty((D,H,W),'f')
    ids=index.ravel()
    dst=sdf.ravel()
    closest=geo.find_nearest
    for i,p in enumerate(XYZ.reshape(-1,3).tolist()):
        _,_,ids[i],dst[i]=closest(p)
    assert np.isfinite(sdf).all() and sdf.min()>=0.
    material=role[index]
    ceiling=.5+.5*np.clip(normal[index,1],-1.,1.)
    tint=.62+.38*ceiling
    paint=np.where(material==0,tint,0.)
    luma=np.choose(material,[.05,.12+.19*ceiling,trim[index]*.85,.59,.24,.05])
    # Supply the wheels with hubs and rubber rather than a solid black disc.
    if (role==5).any():
        hubs=v[t[role==5].ravel(),:3]
        for side in [-1,1]:
            wheel=hubs[hubs[:,2]*side>0]
            center=(wheel.max(0)+wheel.min(0))*.5
            radius=np.hypot(XYZ[...,2]-center[2],XYZ[...,1]-center[1])
            luma+=.41*((material==5)&(radius<center[1]*.71)&(XYZ[...,2]*side>0))
    luma*=tint
    optics=np.where(material==3,1.,np.where(material==4,0.,.5))
    for role_id in (3,4):
        assert np.count_nonzero((material==role_id)&(sdf<.058))>15
    # Filter pigment, leaving the distance field untouched.
    def pigment(x):
        return gaussian_filter(x,.38,mode='nearest')
    volume=np.stack([np.minimum(1.,sdf),pigment(paint),pigment(luma),pigment(optics)],axis=-1)
    assert np.isfinite(volume).all()
    print('Model',design,len(t),'triangles,',np.count_nonzero(sdf<.054),'surface samples',flush=True)
    return np.round(np.clip(volume,0.,1.)*255.).astype('u1')


if __name__=='__main__':
    atlas=np.zeros((D,H*5,W*3,4),dtype='u1')
    for i in range(15):
        y,x=divmod(i,3)
        atlas[:,y*H:(y+1)*H,x*W:(x+1)*W]=bake(i)
    atlas.tofile(DATA/'traffic.volume')
