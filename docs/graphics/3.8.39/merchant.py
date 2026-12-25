"""Bake tension and body variation into street patterns, in metres.

resident_patterns.gd samples the exact 24x36 T-shirt rings before fitting.
Run this script on the directory of those samples. Pass --compile to the
Godot script to pack their displacement fields after the Blender solve.
"""
from pathlib import Path
import sys
import bpy
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator

sys.path.insert(0, str(Path(__file__).parent))
import gathers as cotton
from gathers import smooth, unit, shell, ROOT
N = cotton.N = 72
WORK = Path(sys.argv[1]) if len(sys.argv)>1 else ROOT/'.build-tools/graphics/locals'
LABELS = ('Straight','Low waist','Regular','Athletic','Full')
# Additional ease in mm at upper hip, waistband, navel, ribs and chest.
WIDTH = [
    [-2,-4,-7,-6,-3], [5,9,3,-3,-3], [1,1,1,1,1],
    [1,1,-2,4,8], [7,11,15,9,3]]
DEPTH = [
    [-4,-7,-8,-5,-2], [7,12,7,0,-1], [0,3,5,1,0],
    [0,-2,-7,0,5], [8,24,41,28,7]]


def tailor(p,cut,fit):
    x,y,z = p.T
    heights=[.855,.914,.967,1.035,1.123,1.228,1.296,1.333]
    def profile(a):
        return PchipInterpolator(heights,[0,*a,0,0])(np.clip(z,heights[0],heights[-1]))*.001
    front = smooth(.014,.096,-y)
    back = smooth(.012,.108,y)
    shift = profile(DEPTH[cut])
    across = profile(WIDTH[cut])
    f = front*shift
    f += fit*.006*front*np.exp(-((z-1.232)/.062)**2)*np.exp(-((abs(x)-.065)/.049)**2)
    f -= fit*.003*front*np.exp(-((z-1.196)/.095)**2)*np.exp(-(x/.024)**2)
    ease = .0028*np.exp(-((z-1.267)/.07)**2)*np.exp(-((abs(x)-.07)/.06)**2)
    q = p.copy()
    q[:,0] += np.tanh(x/.12)*across
    q[:,1] += back*(ease+.21*shift)-f
    q[:,2] += (.17*f+.0016*across*x)*front
    return q


def resample(p):
    # The turn-under at the base contains repeated and descending
    # sections. Clamp it to its own measurement before interpolation.
    rings=p.reshape(24,36,3)[3:18]
    u=np.arange(36)/36.
    y=np.linspace(.886,1.343,44)
    samples=[]
    for curve in rings.transpose(1,0,2):
        samples.append(PchipInterpolator(curve[:,2],curve[:,:2])(y))
    positions=np.stack(samples,axis=1)
    positions=np.concatenate((positions,positions[:,:1]),axis=1)
    interp=CubicSpline([*u,1.],positions,axis=1,bc_type='periodic')
    xy=interp(np.arange(N)/N).reshape(-1,2)
    return np.column_stack([xy,np.repeat(y,N)])


def simulate(idx):
    build,fit=idx%5,idx//5
    label=('Coat ' if fit else 'Shirt ')+LABELS[build]
    source=np.fromfile(WORK/('Form%d.pattern'%idx),'<f4').reshape(-1,3).astype(float)
    p=source[:,[2,0,1]]*[-1.,-1.,1.]
    cut=tailor(p,build,fit)
    high=resample(cut)
    x,y,z = high.T
    radial=unit(high*[1.,1.,0.])
    # Drape a cut with a little surplus length against a collision form.
    inner=np.stack([cotton.blur(c,1.85,1.43) for c in high.T],axis=1)
    inner-=radial*.011
    offset=(idx-4.5)*.63
    form=shell(label+' lining',inner,offset)
    form.modifiers.new('Lining','COLLISION')
    form.collision.thickness_outer=.003
    form.display_type='WIRE'
    form.hide_render=True
    cloth=shell(label,high,offset)
    cloth.shape_key_add(name='Cut')
    key=cloth.shape_key_add(name='Fit to the waist',from_mix=False)
    weight=1.-smooth(.892,.97,z)
    raised=high.copy()
    flank=abs(radial[:,0])
    raised[:,2]+=weight*(.02+.007*np.sin(idx*.91)*radial[:,0]+.007*flank)
    raised[:,1]+=weight*.009*np.cos(idx*1.35)*radial[:,0]
    raised[:,0]+=weight*.006*np.cos(idx*.61)
    key.data.foreach_set('co',raised.astype('<f4').ravel())
    for frame,value in [(1,0.),(11,1.)]:
        key.value=value
        key.keyframe_insert('value',frame=frame)
    pins=np.maximum(weight,smooth(1.185,1.319,z))
    group=cloth.vertex_groups.new(name='Pinned at armholes and waist')
    for i in range(1,41):
        ids=np.where(np.rint(pins*40.)==i)[0].tolist()
        if ids:group.add(ids,i/40.,'REPLACE')
    sim=cloth.modifiers.new('Fabric','CLOTH')
    sim.point_cache.frame_end=bpy.context.scene.frame_end
    s=sim.settings
    s.quality=6
    s.mass=.204
    s.tension_stiffness=30.
    s.shear_stiffness=14.
    s.bending_stiffness=.28
    s.compression_stiffness=23.
    s.air_damping=2.8
    s.vertex_group_mass=group.name
    sim.collision_settings.distance_min=.002
    sim.collision_settings.collision_quality=3
    return cloth,p,cut,high,radial


def finish(idx,graph,cloth,p,cut,high,radial):
    result=np.empty(high.shape,'<f4')
    cloth.evaluated_get(graph).data.vertices.foreach_get('co',result.ravel())
    assert np.isfinite(result).all() and abs(result-high).max()<.172
    drape=((result-high)*radial).sum(axis=-1)
    f=cotton.blur(drape,.98,.68)-cotton.blur(drape,4.4,2.1)
    assert f.std()>.0006 and f.std()<.015
    y=high[::N,2]
    off=np.stack([np.interp(k[:,2],y,f.reshape(-1,N)[:,i*2]) for i,k
                  in enumerate(cut.reshape(-1,36,3).transpose(1,0,2))],axis=1).ravel()
    # Remove only the simulation's rigid drift. Keep gravity folds
    # in the front and back panels and a little extra room under the arm.
    out=cut.copy()
    strength=smooth(.87,.94,p[:,2])*(1.-smooth(1.198,1.289,p[:,2]))
    height=strength*np.tanh(off/.0047)*.0063
    out+=unit(cut*[1.,1.,0.])*height[:,None]
    # Turn-under rings climb back up inside the hem. Anchor them by
    # topology so they do not split as the visible skirt lifts.
    row=np.repeat(np.arange(24),36)
    out=p+(out-p)*(smooth(2.,5.,row)*smooth(18.,15.,row))[:,None]
    shift=out-p
    assert np.max(np.abs(shift[(row<3)|(row>=18)]))<1.e-9
    assert abs(shift).max()<.055 and np.isfinite(shift).all()
    shift=shift[:,[1,2,0]]*[-1.,1.,-1.]
    print('Tailoring',idx,'fold RMS, min..max projection (mm)',np.round(
        np.array([height.std(),shift[:,0].min(),shift[:,0].max()])*1000.,2))
    shift.astype('<f4').tofile(WORK/('Form%d.fit'%idx))
    # Save a low-resolution preview with fitted and relaxed shapes.
    cotton.N=36
    model=shell('Game '+cloth.name,p,cloth.location.x)
    cotton.N=N
    model.location.y=-.67
    model.shape_key_add(name='Original')
    key=model.shape_key_add(name='Fitted',from_mix=False)
    key.data.foreach_set('co',out.astype('<f4').ravel())
    key.value=1.


if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.render.fps=30
    scene.frame_end=19
    scene.render.threads_mode='FIXED'
    scene.render.threads=6
    trials=[simulate(idx) for idx in range(10)]
    for i in range(1,scene.frame_end+1):
        scene.frame_set(i)
        graph=bpy.context.evaluated_depsgraph_get()
        if i%3==0:print('Frame',i,flush=True)
    for idx,trial in enumerate(trials):
        finish(idx,graph,*trial)
    scene.frame_set(1)
    bpy.ops.ptcache.free_bake_all()
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'docs/graphics/sources/StreetPatterns.blend'),compress=True)
