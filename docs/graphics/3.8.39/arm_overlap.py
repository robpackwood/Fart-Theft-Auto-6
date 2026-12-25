"""Count intersecting non-neighbouring arm faces in arm_survey.gd."""
from pathlib import Path
import bpy
import numpy as np
from mathutils.bvhtree import BVHTree

root=Path(__file__).resolve().parents[3]/'.build-tools/performers'
summary=np.zeros(4,dtype=int)
for path in sorted(root.glob('arm*_tri')):
    tri=np.fromfile(path,'<i4').reshape(-1,3)
    positions=np.fromfile(path.with_name(path.name[:-3]+'points'),'<f4').reshape(37,-1,3)
    labels=positions[0,tri,2].mean(1)
    counts=[]
    for p in positions:
        b=BVHTree.FromPolygons(p.tolist(),tri.tolist(),all_triangles=True)
        bad=sorted({i for i,j in b.overlap(b) if i!=j and not set(tri[i]).intersection(tri[j])})
        v=labels[bad]
        counts.append([len(bad),(v<.394).sum(),((v>=.394)&(v<.602)).sum(),(v>=.602).sum()])
    counts=np.array(counts)
    print(path.name,counts.sum(0),'peak',counts.max(0),'stand',counts[1:13,0].max(),flush=True)
    summary+=counts.sum(0)
print('ARM',summary)
