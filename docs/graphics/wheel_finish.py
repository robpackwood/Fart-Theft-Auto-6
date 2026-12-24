"""Bake wheel recesses in Blender. Input is in the wheel's local frame.

A casting and its rotor spin together. The saddle stays on the knuckle,
so it is sampled separately. Keep the left and right mesh indices paired.
"""
import bpy
from pathlib import Path
from math import cos, sin, sqrt
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

SAMPLES = 48
HEMISPHERE = [(sqrt(t)*cos(i*2.39996323),sqrt(t)*sin(i*2.39996323),sqrt(1.-t))
              for i in range(SAMPLES) for t in [(i+.5)/SAMPLES]]
AXES = (Vector((0,1,0)),Vector((0,0,1)))


def bake(path):
    tri = np.fromfile(path,dtype='<f4').reshape(-1,9)
    points,faces = np.unique(tri[:,:3],axis=0,return_inverse=True)
    tree = BVHTree.FromPolygons(points.tolist(),faces.reshape(-1,3).tolist(),all_triangles=True)
    corners,order = np.unique(tri[:,:6],axis=0,return_inverse=True)
    reach = .072 if path.stem=='caliper' else .185
    openness = np.ones(len(corners))
    for k,v in enumerate(corners):
        p,n = Vector(v[:3]),Vector(v[3:6])
        if n.length_squared<.98:
            continue
        right = n.cross(AXES[int(abs(n.y)>.88)]).normalized()
        above = n.cross(right)
        origin = p+n*.00042
        weight = 0.
        for x,y,z in HEMISPHERE:
            hit = tree.ray_cast(origin,right*x+above*y+n*z,reach)[3]
            if hit is not None:
                weight += (1.-hit/reach)**1.28
        openness[k] = 1.-.91*weight/SAMPLES
    assert np.isfinite(openness).all() and np.ptp(openness)>.12
    np.round(openness[order]*255).astype('u1').tofile(str(path)+'.ao')
    print(f'{path.stem} {len(corners)*SAMPLES} rays, mean exposure {openness.mean():.4f}, '
          f'{np.mean(openness<.8):.3f} recessed',flush=True)


if __name__=='__main__':
    # Re-bake from the existing Blender exports without changing the bodies.
    deck = Path(__file__).resolve().parents[2]/'.build-tools'
    files = sorted((deck/'overnight/wheels').glob('wheel??*.tri'))
    files += [deck/'overnight/wheels/caliper.tri']
    for directory in ['bean','patrol']:
        files += sorted((deck/'graphics'/directory).glob('*Rim?.tri'))
    assert len(files)==31
    for file in files:
        bake(file)
