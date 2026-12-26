"""Verify the editable heads from the local 3.7 comparison folder."""
from pathlib import Path
import bpy
import sys
import numpy as np

root = Path(__file__).resolve().parents[2]
folder='Gas City - Expressions' if '--expressions' in sys.argv else 'Gas City - Cast'
source = root / 'dist' / folder
if not (source / 'Leads.blend').is_file():
    source = root / 'Production' / folder
bpy.ops.wm.open_mainfile(filepath=str(source/'Leads.blend'),load_ui=False)
actors=[obj for obj in bpy.data.objects if obj.type=='MESH']
assert len(actors)==4
for obj in actors:
    mesh=obj.data
    n=len(mesh.vertices)
    assert n>90000
    points=np.empty((n,3),np.float32)
    mesh.vertices.foreach_get('co',points.ravel())
    assert np.isfinite(points).all()
    keys=mesh.shape_keys
    if 'groom' not in obj.name.lower():
        assert keys and len(keys.key_blocks)>=4
        for key in keys.key_blocks:
            key.data.foreach_get('co',points.ravel())
            assert np.isfinite(points).all()
    print(obj.name,n,'vertices',len(keys.key_blocks) if keys else 0,'keys')
if '--expressions' in sys.argv:
    for name in ['Bodies','Cotton']:
        bpy.ops.wm.open_mainfile(filepath=str(source/(name+'.blend')),load_ui=False)
        if name=='Bodies':
            for role in ['player_man','player_woman']:
                model=bpy.data.objects[role]
                assert model.parent.type=='ARMATURE' and len(model.parent.data.bones)==41
                assert len(model.vertex_groups)>30
        else:
            for role in ['finger','singer']:
                cloth=bpy.data.objects[role+' • game fit']
                assert len(cloth.data.vertices)==6800
        print(name,'verified')
print('PASS Blender')
