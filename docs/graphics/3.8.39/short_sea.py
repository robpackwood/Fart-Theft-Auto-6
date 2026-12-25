"""Bake the short wind sea from Blender Ocean into a looping slope field.
The game still owns all long-wave displacement and vessel motion.
"""
from pathlib import Path
import struct

import bpy
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT/'.build-tools/graphics/models'
RES = 12
N = RES**2
SPAN = 9
STEP = SPAN/N
COUNT = 128
OVERLAP = 32
HZ = 16
Y, X = np.mgrid[:N,:N]
REST = np.stack((X*STEP-SPAN*.5,Y*STEP-SPAN*.5))


def ocean():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.mesh.primitive_plane_add()
    obj = bpy.context.object
    obj.name = 'Nine metre wind sea'
    mod = obj.modifiers.new('Short Phillips spectrum','OCEAN')
    mod.viewport_resolution = mod.resolution = RES
    mod.spatial_size = SPAN
    mod.depth = 28.
    mod.wind_velocity = 4.78
    mod.spectrum = 'PHILLIPS'
    mod.wave_scale = .214
    mod.wave_scale_min = .043
    mod.wave_alignment = .167
    mod.wave_direction = .557
    mod.choppiness = 1.59
    mod.damping = .72
    mod.random_seed = 391
    mod.use_normals = True
    mod.use_foam = True
    mod.time = 12.
    mod.keyframe_insert(data_path='time', frame=1)
    mod.time += (COUNT+OVERLAP)/HZ
    mod.keyframe_insert(data_path='time', frame=1+COUNT+OVERLAP)
    for curve in obj.animation_data.action.fcurves:
        for key in curve.keyframe_points:
            key.interpolation = 'LINEAR'
    sc = bpy.context.scene
    sc.frame_end = COUNT+OVERLAP
    sc.render.fps = HZ
    sc.frame_set(1)
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'docs/graphics/sources/Wind Sea.blend'),compress=True)
    return obj


def sample(obj, number):
    bpy.context.scene.frame_set(number+1)
    mesh = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
    p = np.zeros(((N+1)**2,3),dtype=np.float32)
    mesh.vertices.foreach_get('co',p.ravel())
    grid = p.reshape((N+1,N+1,3))
    assert np.max(abs(grid[:,-1]-grid[:,0]-(SPAN,0,0))) < .0001
    assert np.max(abs(grid[-1]-grid[0]-(0,SPAN,0))) < .0001
    field = np.moveaxis(grid[:-1,:-1],2,0).astype('f8')
    field[:2] -= REST
    # High pass leaves the long ocean swell, wakes, boats and shore
    # elevations on their existing shared analytic wave solution.
    field -= gaussian_filter(field,(0,9.,9.),mode='wrap')
    return field


def ripples(displaced):
    # Invert Blender's horizontal orbit on the regular surface. Measure
    # loss of horizontal area on the displaced grid before resampling.
    q, r = X.copy(), Y.copy()
    for _ in range(4):
        at = (r,q)
        q = X-map_coordinates(displaced[0],at,order=1,mode='grid-wrap')/STEP
        r = Y-map_coordinates(displaced[1],at,order=1,mode='grid-wrap')/STEP

    def deriv(a,axis):
        return (np.roll(a,-1,axis)-np.roll(a,1,axis))*(.5/STEP)

    u,v,h = displaced
    jacobian = (1+deriv(u,1))*(1+deriv(v,0))-deriv(u,0)*deriv(v,1)
    head = map_coordinates(h,(r,q),order=3,mode='grid-wrap')
    crest = map_coordinates(1.-jacobian,(r,q),order=1,mode='grid-wrap')
    return np.stack((deriv(head,1),-deriv(head,0),head,crest),axis=-1)[::-1]


def bake():
    obj = ocean()
    frames = []
    for n in range(COUNT):
        frame = sample(obj,n)
        if n < OVERLAP:
            # Equal power overlap in the signed displacement, before
            # computing normals. Ease into the next period at both ends.
            t = n/OVERLAP
            w = t*t*(3.-2.*t)*np.pi*.5
            frame = np.sin(w)*frame+np.cos(w)*sample(obj,n+COUNT)
        frames.append(ripples(frame))
    a = np.array(frames)
    print('RMS',a.std(axis=(0,1,2)))
    print('Range',np.percentile(a,[.1,50,99.9],axis=(0,1,2)))
    delta = np.diff(a[...,:2],axis=0,prepend=a[-1:,...,:2]).std(axis=(1,2,3))
    print('Slope delta',delta.min(),delta.mean(),delta.max(),'wrap',delta[0])
    assert delta.min() > delta.mean()*.61 and delta.max() < delta.mean()*1.47
    scale = np.array([.48,.48,.135,.79])
    encoded = (.5/scale)*a+.5
    assert np.isfinite(encoded).all()
    print('Clipped percent',100*np.mean((encoded<0)|(encoded>1),axis=(0,1,2)))
    OUT.mkdir(exist_ok=True,parents=True)
    with (OUT/'wind_sea.field').open('wb') as f:
        f.write(struct.pack('<III',N,N,COUNT))
        f.write(np.round(np.clip(encoded,0.,1.)*255).astype('u1').tobytes())


if __name__=='__main__':
    bake()
