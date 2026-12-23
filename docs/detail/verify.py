"""Reopen each editable Blender file and check the source data survived packing."""
from pathlib import Path
import sys
import bpy
folder = Path(sys.argv[1])
for name in ("Leads", "Cotton", "Garage", "Boulevard", "Materials"):
    bpy.ops.wm.open_mainfile(filepath=str(folder/(name+".blend")), load_ui=False)
    mesh = [o for o in bpy.data.objects if o.type=='MESH']
    keys = [k for o in mesh if o.data.shape_keys for k in o.data.shape_keys.key_blocks]
    baked = [x.name for x in bpy.data.images if x.packed_file]
    print(name, [o.name for o in mesh], len(keys), "keys", baked)
    if name=="Leads":
        assert len(keys)>=4 and len(mesh)>=4
    elif name=="Cotton":
        assert len(mesh)>=6 and sum(m.type=='CLOTH' for o in mesh for m in o.modifiers)==2
    elif name=="Materials":
        assert len(baked)==6 and sum(m.use_nodes for m in bpy.data.materials)>=6
    elif name=="Garage":
        assert {o.name for o in mesh}=={"alloy","console"}
    else:
        expected = {"surround","crown","clover"}
        if "--iron" in sys.argv: expected.add("railing")
        assert {o.name for o in mesh} in (expected,expected|{"railing"})
    assert all(len(o.data.vertices)>10 for o in mesh if name!="Materials")
print("PASS Blender sources")
