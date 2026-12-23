"""Inspect shared vertices on bevels without writing to any of the .blend files.

A solid made by parts.solid has one finish. On old exports a bevel
could pick up the first slot. Multi-finish lathe profiles also have
seams, so this is a shortlist to check against the part builder.
"""
from pathlib import Path
import bpy
import numpy as np

folder=Path(__file__).resolve().parents[2]/'.build-tools/overnight'

def review(mesh):
    faces=mesh.polygons
    if not len(faces) or len(mesh.materials)<2:return
    if mesh.materials[0] is None or not mesh.materials[0].name.startswith('Finish '):return
    def field(collection,name,dtype=np.int32):
        buf=np.empty(len(collection),dtype=dtype)
        collection.foreach_get(name,buf)
        return buf
    slots=field(faces,"material_index")
    if not (slots==0).any():return
    n=field(faces,"loop_total")
    idx=field(mesh.loops,"vertex_index")
    at=np.repeat(slots,n)
    used=np.zeros(len(mesh.vertices),dtype=bool)
    used[idx[at!=0]]=True
    touches=np.logical_or.reduceat(used[idx],field(faces,"loop_start"))
    candidate=touches & (slots==0)
    if not candidate.any():return
    area=field(faces,"area",np.float32)
    return (area[candidate].sum(),area.sum(),candidate.sum(),len(faces),mesh.name,mesh.materials[0].name)

if __name__=='__main__':
    for path in sorted(folder.glob('*/*.blend')):
        with bpy.data.libraries.load(str(path),link=False) as (src,dst):
            dst.meshes=src.meshes
        stats=[r for mesh in dst.meshes if mesh and (r:=review(mesh))]
        if stats:
            worst=max(stats)
            a,total,n,all_faces=np.sum([r[:4] for r in stats],axis=0)
            print(f'{path.stem:32} {n:6.0f} / {all_faces:6.0f}   {100*a/total:5.2f}%  {worst[4]} {worst[5]}',flush=True)
        bpy.data.batch_remove(ids=[m for m in dst.meshes if m])
    print('PASS finish inventory')
