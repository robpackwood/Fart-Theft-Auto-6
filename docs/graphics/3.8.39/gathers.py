"""Simulate asymmetric loads on both fitted T-shirts. 80 samples per ring."""
from pathlib import Path

import bpy
import numpy as np
from scipy.ndimage import gaussian_filter

ROOT = Path(__file__).resolve().parents[3]
WORK = ROOT/'.build-tools/detail/pattern'
OUT = ROOT/'.build-tools/graphics/gathers'
N = 80
MODES = ['Standing','Left draw','Right draw']


def smooth(a,b,x):
    x = np.clip((x-a)/(b-a),0.,1.)
    return x*x*(3.-2.*x)


def blur(p, along, around):
    return gaussian_filter(p.reshape(-1,N), (along,around), mode=('nearest','wrap')).ravel()


def unit(v):
    return v / np.maximum(1.e-10,np.linalg.norm(v,axis=-1,keepdims=True))


def shell(label,p,shift):
    data = bpy.data.meshes.new(label)
    quads = [(i,j,j+N,i+N) for i in range(len(p)-N)
             for j in (i+1 if i%N<N-1 else i+1-N,)]
    data.from_pydata(p.tolist(),[],quads)
    data.polygons.foreach_set('use_smooth',np.ones(len(quads),bool))
    data.update()
    ob = bpy.data.objects.new(label,data)
    bpy.context.scene.collection.objects.link(ob)
    ob.location.x = shift
    return ob


def trial(actor,turn,shift):
    garment = np.fromfile(WORK/(actor+'.drape'),'<f4').reshape(-1,3).astype(float)
    p = garment[:,[0,2,1]]*[1.,-1.,1.]
    x,y,z = p.T
    radial = unit(p*[1.,1.,0.])
    tank = np.array([blur(c,1.42,.86) for c in p.T]).T
    tank -= radial*(.008+.003*smooth(.109,.27,z))[:,None]
    label = actor+' '+MODES[{0:0,-1:1,1:2}[turn]]
    form = shell(label+' form',tank[:-N*4],shift)
    form.modifiers.new('Keep clear of the rib cage','COLLISION')
    form.collision.thickness_outer = .0033
    form.display_type = 'WIRE'
    form.hide_render = True

    jersey = shell(label,p,shift)
    jersey.shape_key_add(name='Pattern')
    key = jersey.shape_key_add(name='Gather and reach',from_mix=False)
    # Pin the yoke, lift the binding against the high hip and shear the
    # armhole forwards. The opposite side remains free to fall into pleats.
    hem = 1.-smooth(.047,.139,z)
    side = np.abs(radial[:,0])
    at_arm = smooth(.224,.406,z)*smooth(.512,.46,z)
    across = smooth(-.14,.14,x)
    reach = turn*radial[:,0]
    offset = p.copy()
    offset[:,2] += hem*(.011+.017*side**2+.006*across-.008*reach)
    offset[:,1] += at_arm*reach*.046
    offset[:,2] += at_arm*side*(.004+.022*reach)
    offset[:,0] += .012*turn*at_arm
    offset[:,0] -= .012*turn*hem
    offset[:,1] += .006*hem*turn*radial[:,0]
    key.data.foreach_set('co',offset.astype('<f4').ravel())
    for frame,value in [(1,.0),(13,1.)]:
        key.value=value
        key.keyframe_insert('value',frame=frame)

    weights = np.maximum(1.-smooth(.05,.078,z),smooth(.33,.43,z))
    weights = np.maximum(weights,.63*side*at_arm)
    weights = np.maximum(weights,.26*smooth(.086,.157,y)*smooth(.16,.29,z))
    pinned = jersey.vertex_groups.new(name='Shoulders, binding and ink')
    for i in range(1,51):
        ids = np.where(np.rint(weights*50.)==i)[0].tolist()
        if ids:
            pinned.add(ids,i/50.,'REPLACE')
    cloth = jersey.modifiers.new('Cotton jersey under tension','CLOTH')
    cloth.point_cache.frame_end=bpy.context.scene.frame_end
    s = cloth.settings
    s.quality=6
    s.mass=.172
    s.air_damping=2.7
    s.tension_stiffness=32.
    s.compression_stiffness=25.
    s.shear_stiffness=13.
    s.bending_stiffness=.172
    s.vertex_group_mass=pinned.name
    s.pin_stiffness=1.
    cloth.collision_settings.distance_min=.002
    cloth.collision_settings.collision_quality=3
    cloth.collision_settings.use_self_collision=False
    return jersey,p,radial


def normals(p):
    grid = p.reshape(-1,N,3)
    horizontal = np.roll(grid,-1,axis=1)-np.roll(grid,1,axis=1)
    vertical = np.gradient(grid,axis=0)
    return unit(np.cross(horizontal,vertical).reshape(-1,3))


def finish(actor,samples,graph):
    # The runtime rig already moves the belt, print and armholes. Remove
    # the bulk motion from each sample, retaining local folds and normals.
    _,p,radial = samples[0]
    x,y,z = p.T
    reach = smooth(.046,.089,z)*smooth(.433,.322,z)
    reach *= 1.-.81*smooth(.06,.149,y)*smooth(.097,.234,z)
    reach *= 1.-.46*smooth(.087,.154,-y)*smooth(.109,.27,z)
    rest = normals(p)
    final = shell(actor+' game panels',p,.34 if actor=='singer' else -.34)
    final.location.y = -.6
    final.shape_key_add(name='Cut')
    for k,(cloth,_,_) in enumerate(samples):
        raw = np.empty(p.shape,dtype='<f4')
        cloth.evaluated_get(graph).data.vertices.foreach_get('co',raw.ravel())
        assert np.isfinite(raw).all() and abs(raw-p).max()<.21
        work = np.sum((raw-p)*radial,axis=1)
        wrinkle = blur(work,.85,.55) - blur(work,4.8,1.34)
        rms = np.sqrt((wrinkle[reach>.62]**2).mean())
        assert .00019<rms<.018
        high = np.tanh(wrinkle/max(.00135,rms*2.03))
        height = reach*(.0014+.00472*blur(high,.72,.38))
        # Tight curves in the fitted side seam can be only 1 mm apart.
        # Limit the bend there rather than allowing a folded-back normal.
        for _ in range(5):
            posed = p + radial*height[:,None]
            bend = np.linalg.norm(normals(posed)-rest,axis=1)
            if bend.max()<.61:
                break
            height *= 1.-np.clip(2.8*blur(smooth(.36,.716,bend),1.1,.65),0.,.53)
        pos = p + radial*height[:,None]
        change = normals(pos)-rest
        data = np.column_stack([height,change[:,0],change[:,2],-change[:,1]])
        data.astype('<f4').tofile(OUT/(actor+str(k)+'.fold'))
        key = final.shape_key_add(name=MODES[k],from_mix=False)
        key.data.foreach_set('co',pos.astype('<f4').ravel())
        print(actor,MODES[k],'rms, min / max mm',np.round([rms*1000,height.min()*1000,height.max()*1000],3),
              'normal change',np.linalg.norm(change,axis=1).max(),flush=True)


if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    OUT.mkdir(exist_ok=True,parents=True)
    scene=bpy.context.scene
    scene.render.fps=30
    scene.frame_end=21
    scene.render.threads_mode='FIXED'
    scene.render.threads=6
    trials = {}
    for row,actor in enumerate(['finger','singer']):
        trials[actor]=[trial(actor,side,(row*3+i-2.5)*.64) for i,side in enumerate([0,-1,1])]
    for frame in range(1,scene.frame_end+1):
        scene.frame_set(frame)
        graph=bpy.context.evaluated_depsgraph_get()
        if frame%3==0:print('Cotton frame',frame,flush=True)
    for actor,samples in trials.items():
        finish(actor,samples,graph)
    scene.frame_set(1)
    bpy.ops.ptcache.free_bake_all()
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'docs/graphics/sources/Gathers.blend'),compress=True)
