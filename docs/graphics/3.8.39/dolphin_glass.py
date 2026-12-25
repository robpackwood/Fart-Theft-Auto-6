"""Distance to the Blender bottlenose and its countershading, 25 mm cells."""
from pathlib import Path

import bpy
import numpy as np
from mathutils.bvhtree import BVHTree

DIR=Path(__file__).resolve().parents[3]/'.build-tools/graphics/models'
tri=np.fromfile(DIR/'Bottlenose2.tri','<f4').reshape(-1,3,20)
v=tri[:,:,:3].reshape(-1,3)
print('Bounds',v.min(0),v.max(0))
centre=np.array([32.,18.,56.])
size=np.array([64,48,128])
step=.025
assert np.all((v/step+centre>1)&(v/step+centre<size-1))
tree=BVHTree.FromPolygons(v.tolist(),np.arange(len(v)).reshape(-1,3).tolist(),all_triangles=True)
rgb=tri[:,:,6:9].mean(axis=1)
colour=rgb*(.806+.194*tri[:,:,4:5].mean(1))
z,y,x=np.indices(tuple(size[::-1]))
xyz=(np.stack([x,y,z],axis=-1)+.5-centre)*step
result=np.empty((*x.shape,4),'f')
closest=tree.find_nearest
for dst,point in zip(result.reshape(-1,4),xyz.reshape(-1,3).tolist()):
    _,_,index,dst[0]=closest(point)
    dst[1:]=colour[index]
assert np.isfinite(result).all()
print('25 mm shell',np.count_nonzero(result[...,0]<step),'cells, average pigment',rgb.mean(0))
print('Belly',result[48,8,32],'back',result[48,28,32])
assert result[48,8,32,2]>result[48,28,32,2]
np.rint(np.clip(result.transpose(2,1,0,3),0.,1.)*255.).astype('u1').tofile(DIR/'pod.volume')
