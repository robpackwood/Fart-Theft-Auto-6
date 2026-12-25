"""Compare a cook’s apron against the skinned torso, sleeves and hands."""
from pathlib import Path
import bpy
import numpy as np
from mathutils.bvhtree import BVHTree

def piece(f):
    n,nt=np.fromfile(f,'<i4',2)
    v=np.c_[np.fromfile(f,'<f4',n*3).reshape(-1,3),np.ones(n)]
    j=np.fromfile(f,'<i4',4*n).reshape(-1,4)
    w=np.fromfile(f,'<f4',4*n).reshape(-1,4)
    t=np.fromfile(f,'<i4',nt).reshape(-1,3)
    x,y,z=(v[t,:3]*22).mean(1).T
    trim=t[(y>.765)&(x>-.29)&(y<1.425)&(abs(z)<1.)]
    nodes,lookup=np.unique(trim,return_inverse=True)
    return v[nodes],j[nodes],w[nodes],lookup.reshape(-1,3),trim[:,0]

def pose(part,frame):
    v,j,w,t,raw=part
    pts=np.einsum('nwaq,na,nw->nq',frame[j],v,w)
    return BVHTree.FromPolygons(pts.tolist(),t.tolist(),all_triangles=True)

folder=Path(__file__).resolve().parents[3]/'.build-tools/graphics/locals'
for id in range(12):
    with open(folder/f'cook{id}.raw','rb') as f:
        body=piece(f)
        bib=piece(f)
        frames=np.fromfile(f,'<f4').reshape(24,41,4,3)
    stats=[]
    for k,m in enumerate(frames):
        hits=pose(body,m).overlap(pose(bib,m))
        bad=sorted({b for a,b in hits})
        slots=bib[-1][bad]
        stats.append([(slots<41*43).sum(),len(slots)])
    print(id,np.max(stats,axis=0),np.sum(stats,axis=0),flush=True)
