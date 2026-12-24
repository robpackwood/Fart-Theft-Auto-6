"""Measure the face through which spokes sweep, along each wheel axis."""
from pathlib import Path
from math import cos,sin,tau
import bpy
import numpy as np
from mathutils.bvhtree import BVHTree

root=Path(__file__).resolve().parents[2]
files=root/'.build-tools'
names=[files/f'overnight/wheels/wheel{i:02d}.tri' for i in range(11)]
names.append(files/'graphics/bean/Rim0.tri')
names.extend([files/f'graphics/patrol/{name}Rim0.tri' for name in ('Cruiser','Utility','Interceptor')])
rows=[]
for file in names:
    data=np.fromfile(file,dtype='<f4').reshape(-1,9)
    tree=BVHTree.FromPolygons(data[:,:3].tolist(),np.arange(len(data)).reshape(-1,3).tolist(),all_triangles=True)
    face=[]
    for centre in (.065,.131,.185):
        depths=[]
        for r in np.linspace(centre-.021,centre+.021,13):
            for n in range(384):
                a=tau*n/384
                hit=tree.ray_cast((.15,r*cos(a),r*sin(a)),(-1,0,0),.14)[0]
                if hit is not None and hit.x>.057:depths.append(hit.x)
        assert len(depths)>100
        face.append(np.percentile(depths,86))
    print(file.stem,np.round(face,4))
    rows.append('    Vector3(%.5f,%.5f,%.5f),'%tuple(face))
path=root/'scripts/spoke_depths.gd'
path.write_text('extends RefCounted\n\n# Blender measurements in metres. Rebuild with docs/graphics/orbits.py.\nconst DEPTH:=[\n'+'\n'.join(rows).replace('    ','\t')+'\n]\n')
print('PASS',len(rows)*384*13*3,'axial samples')
