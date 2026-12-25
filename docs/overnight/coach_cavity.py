"""Bake soft contact under fittings into each vertex's spare alpha channel.

Use Blender's BVH in the exported chassis frame. Ray endpoints are limited
to 155 mm so marks stay with the handle or seam that casts them. Leave out
tyres, glass and the dynamic parts inside the passenger compartment.
"""
from pathlib import Path
from math import cos, sin, sqrt
import numpy as np
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

DATA=Path(__file__).resolve().parents[2]/'.build-tools/overnight/coach'
SAMPLES=36


def directions():
    for i in range(SAMPLES):
        h=(i+.5)/SAMPLES
        yield (sqrt(h)*cos(i*2.39996323),sqrt(h)*sin(i*2.39996323),sqrt(1.-h))


def bake(car):
    geometry={}
    points=[]
    for slot in (0,2,3,4):
        for fmt in ('tri','body'):
            part=DATA/f'{car:02d}_{slot}.{fmt}'
            g=np.fromfile(part,dtype='<f4').reshape(-1,9)
            if len(g):
                points.append(g[:,:3])
                if slot in (0,2):geometry[part]=g[:,:6]
    cast(f'{car:02d}', points, geometry)


def workshop(folder, model):
    """Use the same contact radius on the touring car and patrols.

    Cut doors copy this channel from the complete car, so both halves
    keep the same shading along the uncut edge.
    """
    for lod in (0, 1):
        geometry = {}
        points = []
        for layer in ('Enamel', 'Fittings', 'Projectors', 'Stop'):
            path = folder / f'{model}{layer}{lod}.tri'
            g = np.fromfile(path, dtype='<f4').reshape(-1, 9)
            points.append(g[:, :3])
            if layer in ('Enamel', 'Fittings'):
                geometry[path] = g[:, :6]
        cast(f'{model or "BEAN-01"} LOD{lod}', points, geometry, packed=True)


def cast(label, points, geometry, packed=False):
    vertices,indices=np.unique(np.concatenate(points),axis=0,return_inverse=True)
    tree=BVHTree.FromPolygons(vertices.tolist(),indices.reshape(-1,3).tolist(),all_triangles=True)
    unique,order=np.unique(np.concatenate(list(geometry.values())),axis=0,return_inverse=True)
    axes=(Vector((0,1,0)),Vector((0,0,1)))
    samples=list(directions())
    maximum=.155
    alpha=np.ones(len(unique),dtype='<f4')
    for i,v in enumerate(unique):
        p,n=Vector(v[:3]),Vector(v[3:])
        if n.length_squared<.98:continue
        tangent=n.cross(axes[int(abs(n.y)>.86)]).normalized()
        up=n.cross(tangent)
        origin=p+n*.001
        covered=0.
        for x,y,z in samples:
            test=tree.ray_cast(origin,tangent*x+up*y+n*z,maximum)[3]
            if test is not None:
                covered+=(1.-test/maximum)**2
        alpha[i]=1.-.89*covered/SAMPLES
    print(f'{label} samples {len(unique)} mean {np.mean(alpha):.3f} deep {np.mean(alpha<.77):.3f}',flush=True)
    assert np.isfinite(alpha).all() and np.mean(alpha<.77)>.025
    if packed:
        alpha=np.rint(255*alpha).astype('u1')
    start=0
    for part,g in geometry.items():
        alpha[order[start:start+len(g)]].tofile(str(part)+'.ao')
        start+=len(g)
    assert start==len(order)


if __name__=='__main__':
    for vehicle in (0,1,2,5,6,7,8,9):
        bake(vehicle)
