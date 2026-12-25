"""Gutter flow around the streets' actual Blender foundry pattern.

Run docs/overnight/foundry.py first, then this with Blender Python, NumPy
and SciPy. All dimensions are metres. The receiving strip extends from
the upstream corner to the next pedestrian ramp, parallel to world Z.
"""
from pathlib import Path
import struct

import bpy
from mathutils.bvhtree import BVHTree
import numpy as np
from scipy.ndimage import (gaussian_filter, distance_transform_edt,
                           label, maximum_filter)
from scipy.sparse import coo_matrix
from scipy.sparse.linalg import spsolve

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT/'.build-tools/graphics/models'
WIDTH, HEIGHT = 192, 1920
STEP = 1.2/WIDTH
X, Z = np.meshgrid((np.arange(WIDTH)+.5)*STEP-.75, (np.arange(HEIGHT)+.5)*STEP-2.4)
rng = np.random.default_rng(227440)


def noise(sigma):
    a = gaussian_filter(rng.normal(size=X.shape), sigma, mode='wrap')
    return a/a.std()


def casting():
    bpy.ops.wm.open_mainfile(filepath=str(ROOT/'.build-tools/overnight/foundry/Foundry.blend'))
    mesh = bpy.data.objects['inlet_master'].data
    tree = BVHTree.FromPolygons([v.co for v in mesh.vertices], [f.vertices[:] for f in mesh.polygons])
    top = np.zeros_like(X)
    for j, i in zip(*np.where((abs(X)<.27) & (abs(Z)<.355))):
        p = tree.ray_cast((X[j, i],-Z[j, i],1), (0,0,-1))[0]
        if p is not None:
            top[j,i] = p.z
    holes = (abs(X)<.214) & (abs(Z)<.291) & (top<.006)
    _, count = label(holes)
    # Eight bars, two sides of the centre rib and two end gaps.
    print('Casting mm', top.max()*1000., 'components', count, 'open area', holes.sum()*STEP**2)
    assert count == 18 and .085 < holes.sum()*STEP**2 < .13
    return top, holes


def solve(sink, permeability):
    # Steady distributed inflow with closed sides and an open outlet.
    # Each pair of adjacent wet cells shares exactly one signed flux.
    # Two cells per sample, then interpolate the potential back to the
    # casting resolution. Keep the inlet edge as a Dirichlet boundary.
    def mean(v):
        return v.reshape(HEIGHT//2,2,WIDTH//2,2).mean(axis=(1,3))
    k = mean(permeability)
    drain = (mean(sink)>.45)
    n = k.size
    idx = np.arange(n).reshape(k.shape)
    a = np.r_[idx[:,:-1].ravel(),idx[:-1,:].ravel()]
    b = np.r_[idx[:,1:].ravel(),idx[1:,:].ravel()]
    h = k.ravel()
    f = 2*h[a]*h[b]/(h[a]+h[b])
    mat = coo_matrix((np.r_[f,f,-f,-f], (np.r_[a,b,a,b],np.r_[a,b,b,a])),shape=(n,n)).tocsr()
    source = mean(np.exp(-((X+.49)/.237)**2)+.09)
    source[drain] = 0.
    mask = ~drain.ravel()
    head = np.zeros(n)
    head[mask] = spsolve(mat[mask][:,mask], source.ravel()[mask])
    flux = (mat@head).reshape(k.shape)
    print('Flux in',source.sum(),'out',-flux[drain].sum())
    assert abs(1+flux[drain].sum()/source.sum()) < .0001
    head = head.reshape(k.shape).repeat(2,0).repeat(2,1)
    gz,gx = np.gradient(gaussian_filter(head,1.9))
    # Compress high speeds near the throat for the tracer animation.
    speed = np.hypot(gx,gz)*permeability
    scale = .19+.81*speed/(speed+76.)
    length = np.hypot(gx,gz)+.01
    ux,uz = -gx/length*scale,-gz/length*scale
    assert uz[800:1500,120:160].mean()<-.38 and uz[135:230,120:160].mean()>.19
    print('Flow upstream',uz[900,137],'downstream',uz[193,137])
    return ux,uz


def bake():
    top,holes = casting()
    near = np.exp(-((X/.46)**2+(Z/.64)**2))
    grade = .65*noise(6.)+.42*noise(2.)+.23*noise(.62)
    trough = np.exp(-((X-.222-.032*noise(24.))/.251)**2)
    k = (.11+trough + .21*near)*np.exp(.26*grade)
    k = np.where(top>.012,k*.29,k)
    ux,uz = solve(holes,k)
    # Equivalent head loss (mm) across the cambered road. Rain first
    # reaches the low joint. Then it rises past the iron lip and spills.
    bed = (np.maximum(0.,.24-X)*27. + 1.62*grade + .87*noise(15.))*(1.-.80*near)
    bed += np.maximum(0.,abs(Z-3.6)-4.78)**2*19.
    distance = distance_transform_edt(~holes)*STEP
    plunge = np.exp(-distance/.0086)
    depth = np.clip(bed+.37,0.,32.)
    shape = np.stack((.5+.5*ux,.5+.5*uz,depth/32.,plunge),axis=-1)
    # Two scales of capillary slopes and sparse bubbles for advection.
    z,x = np.gradient(.72*noise(3.8)+.23*noise(1.5)+.049*noise(.64))
    # Sparse aerated patches. Vary both the individual bubbles and
    # the length of foam trails as they merge along the current.
    a = noise(.47)
    lines = noise((4.9,1.24))
    area = np.clip(.45*noise((8.,3.))+.4*lines+.15,0.,1.)
    seeds = (maximum_filter(a,3)==a) & (a>2.36-area*1.43)
    d, locations = distance_transform_edt(~seeds, return_indices=True)
    width = .31+1.12*rng.random(size=X.shape)[tuple(locations)]**4
    rings = np.exp(-((d-width)/.51)**2)
    flecks = np.clip(gaussian_filter(seeds.astype(float),(.82,.41))*2.84,0.,1.)
    bead = np.clip((.59*rings+.77*flecks)*(.22+.78*area),0.,1.)
    flakes = np.stack((.5+1.26*x,.5+1.26*z,.5+.21*lines,bead),axis=-1)
    OUT.mkdir(exist_ok=True, parents=True)
    with (OUT/'gutter.field').open('wb') as out:
        out.write(struct.pack('<III',WIDTH,HEIGHT,2))
        for field in [shape,flakes]:
            assert np.isfinite(field).all()
            out.write(np.round(255*np.clip(field,0.,1.)).astype('u1').tobytes())


if __name__=='__main__':
    bake()
