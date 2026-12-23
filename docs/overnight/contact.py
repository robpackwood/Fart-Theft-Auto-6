"""Compute ground contact data for a breakaway object, offline.

The moving object's origin is at the original registration height above
the root. Keep convex vertices for arbitrary impact poses. Only faces
with the pivot above their polygon can support the settled object.
"""
from pathlib import Path
import numpy as np
from scipy.spatial import ConvexHull

work=Path(__file__).resolve().parents[2]/'.build-tools/overnight/streetkit'
heights={'Names':1.25,'Seat':.48,'Litter':.5,'EveningDraft':.565}

def contacts(name,pivot):
    data=np.fromfile(work/(name+'2.office'),dtype='<f4').reshape((-1,13))
    points=np.unique(data[:,:3],axis=0).astype(np.float64)-[0.,pivot,0.]
    hull=ConvexHull(points)
    verts=points[hull.vertices]
    planes=[]
    for ids,(x,y,z,d) in zip(hull.simplices,hull.equations):
        # The sign's bolt and finial are not resting faces.
        if name=='Names' and abs(y)>.8:continue
        normal=np.array([x,y,z])
        p0,p1,p2=points[ids]
        tri=np.column_stack((p1-p0,p2-p0))
        if np.linalg.norm(np.cross(*tri.T))<.00002:continue
        v,w=np.linalg.lstsq(tri,-d*normal-p0,rcond=None)[0]
        if min(v,w,1.-v-w)<-1e-6:continue
        if all(np.dot(-normal,axis)<.99995 for axis in planes):planes.append(-normal)
    assert 4<=len(planes)<=40
    assert len(verts)<500
    print(name,len(verts),'contact vertices,',len(planes),'stable normals')
    print(np.array(planes).round(3))
    for suffix,values in [('points',verts),('planes',planes)]:
        np.asarray(values,dtype='<f4').tofile(work/(name+'.'+suffix))

if __name__=='__main__':
    for key,h in heights.items():contacts(key,h)
