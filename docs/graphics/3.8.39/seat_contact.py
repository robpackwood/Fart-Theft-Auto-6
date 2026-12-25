import numpy as np
from pathlib import Path
folder=Path(__file__).resolve().parents[3]/'.build-tools/graphics/models'
def load(n):
 with open(folder/f'seat{n}.skin','rb') as f:
  count,idx=np.fromfile(f,'<i4',2)
  v=np.c_[np.fromfile(f,'<f4',3*count).reshape(-1,3),np.ones(count)]
  j=np.fromfile(f,'<i4',4*count).reshape(-1,4)
  w=np.fromfile(f,'<f4',4*count).reshape(-1,4)
  t=np.fromfile(f,'<i4',idx).reshape(-1,3)
  m=np.fromfile(f,'<f4').reshape(-1,41,4,3)
  return np.array([np.einsum('vwab,va,vw->vb',x[j],v,w) for x in m]),t

import bpy
from mathutils.bvhtree import BVHTree

with open(folder/'seat.table','rb') as stream:
 count,idx=np.fromfile(stream,'<i4',2)
 vertices=np.fromfile(stream,'<f4',count*3).reshape(-1,3)
 triangles=np.fromfile(stream,'<i4',idx).reshape(-1,3)
table=BVHTree.FromPolygons(vertices.tolist(),triangles.tolist(),all_triangles=True)
for i in range(10):
 frames,faces=load(i)
 counts=[]
 for v in frames:
  mesh=BVHTree.FromPolygons(v.tolist(),faces.tolist(),all_triangles=True)
  tri=[m for m,_ in table.overlap(mesh)]
  x,y,z=np.absolute(vertices[triangles[tri]].mean(axis=1)).T
  # Crossings at the seat, chair back, legs and table.
  counts.append([(x<.31).sum(),(y<.44).sum(),((x>.31)&(y>=.44)&(y<.527)).sum(),((x>.31)&(y>=.527)).sum()])
 print(i,np.max(counts,axis=0),flush=True)
