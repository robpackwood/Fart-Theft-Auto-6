"""Three measured wrinkle fields for cuffs, knees and jacket hems.

Compress a lapped tube against its form and sample in material space.
Two axes of slope survive mip filtering directly. No screen-space
finite differences of the fabric height are required in the game.
"""
from pathlib import Path
import sys
import struct
import bpy
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
sys.path.insert(0,str(Path(__file__).parent))
import gathers as cotton
from gathers import shell, smooth, ROOT

W=96
H=87
cotton.N=W
EDGE=384
PANELS=[
    ('Jersey sleeve',.19,.058,.075, .112),
    ('Denim knee',.32,.048,.104,-.134),
    ('Wool waistband',.61,.035,.092, .167)
]
SPAN=.492
LENGTH=.421


def panel(idx):
    label,bend,lift,twist,phase=PANELS[idx]
    angle=2.*np.pi*np.arange(W)/W
    h=np.linspace(0.,LENGTH,H)
    a,z=np.meshgrid(angle,h)
    # Seed a little unevenness in the seam to break rotational symmetry.
    r=SPAN/(2*np.pi)+.0017*np.cos(3.*a+idx+z*18.)+.00093*np.sin(7.*a+z*5.)
    r+=.00055*np.cos(13.*a-7.*z+idx)
    p=np.column_stack([(r*np.cos(a)).ravel(),(r*np.sin(a)).ravel(),z.ravel()])
    offset=.36*(idx-1)
    lining=p.copy()
    lining[:,:2]*=.83
    form=shell(label+' block',lining,offset)
    form.display_type='WIRE'
    form.hide_render=True
    form.modifiers.new('Support cloth','COLLISION')
    form.collision.thickness_outer=.003
    obj=shell(label,p,offset)
    obj.shape_key_add(name='Unloaded')
    key=obj.shape_key_add(name='Pinned load',from_mix=False)
    q=p.copy()
    base=1.-smooth(.01,.058,z)
    turn=a+twist*base-1.3*twist*(1.-base)
    q[:,0]=(r*np.cos(turn)).ravel()
    q[:,1]=(r*np.sin(turn)).ravel()
    q[:,2]+=(base*lift*(1.+.28*np.sin(a+idx)+phase*np.sin(3.*a+idx))).ravel()
    key.data.foreach_set('co',q.astype('<f4').ravel())
    for frame,value in [(1,.0),(15,1.)]:
        key.value=value
        key.keyframe_insert('value',frame=frame)
    pins=obj.vertex_groups.new(name='Both bindings')
    pins.add([*range(W*2),*range((H-2)*W,H*W)],1.,'REPLACE')
    sim=obj.modifiers.new('Weft and warp','CLOTH')
    sim.point_cache.frame_end=bpy.context.scene.frame_end
    s=sim.settings
    s.quality=7
    s.air_damping=3.4
    s.tension_stiffness=41.
    s.compression_stiffness=37.
    s.shear_stiffness=13.
    s.mass=.173
    s.bending_stiffness=bend
    s.vertex_group_mass=pins.name
    s.pin_stiffness=1.
    sim.collision_settings.distance_min=.0022
    sim.collision_settings.collision_quality=3
    return obj,p


def sample(graph,obj,p):
    q=np.empty(p.shape,'<f4')
    obj.evaluated_get(graph).data.vertices.foreach_get('co',q.ravel())
    r=np.linalg.norm(q[:,:2],axis=1).reshape(H,W)
    assert np.isfinite(r).all() and r.max()<.166
    # Use material coordinates so more tightly gathered areas keep
    # their folds when the actor moves. Blend the pinned ends together.
    field=r-gaussian_filter(r,(5.,6.),mode=('nearest','wrap'))
    field*=smooth(0.,.124,np.minimum(np.arange(H),np.arange(H)[::-1])/(H-1))[:,None]
    yy,xx=np.mgrid[0:EDGE,0:EDGE]/EDGE
    data=map_coordinates(field,[yy*H,xx*W],order=3,mode='grid-wrap')
    # Suppress diagonal simulation grid noise across the width while
    # retaining the short ridges along the direction of compression.
    data=gaussian_filter(data,(1.75,4.13),mode='wrap')
    rms=data.std()
    assert .0003<rms<.017
    data=.0038*np.tanh(data/(rms*2.1))
    # Matched albedo in the crease, without darkening the whole panel.
    dx=(np.roll(data,-1,axis=1)-np.roll(data,1,axis=1))*(EDGE*.5/SPAN)
    dy=(np.roll(data,-1,axis=0)-np.roll(data,1,axis=0))*(EDGE*.5/LENGTH)
    scale=np.hypot(dx,dy)
    factor=.47/np.sqrt(.47**2+scale**2)
    dx*=factor
    dy*=factor
    # Two independent directions of the yarn with occasional worn ink.
    fibres=.54*np.sin(xx*np.pi*128.+.45*np.sin(yy*12.*np.pi))
    fibres+=.29*np.sin((xx*26.-yy*107.)*np.pi*2.)
    fibres+=.17*np.sin((xx*38.+yy*89.)*np.pi*2.)
    worn=smooth(.425,.819,fibres+.39*data/.0038)
    print(obj.name,'raw RMS mm',round(rms*1000.,3),'mean slope',round(np.hypot(dx,dy).mean(),4))
    assert .036<np.hypot(dx,dy).mean()<.27
    layer=np.stack([.5+dx,.5+dy,.5+data/.0076,worn],axis=2)
    return np.round(np.clip(layer,0.,1.)*255.).astype('u1')


if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.render.fps=30
    scene.render.threads_mode='FIXED'
    scene.render.threads=6
    scene.frame_end=23
    trials=[panel(i) for i in range(len(PANELS))]
    for frame in range(1,scene.frame_end+1):
        scene.frame_set(frame)
        graph=bpy.context.evaluated_depsgraph_get()
    layers=[sample(graph,*t) for t in trials]
    path=ROOT/'.build-tools/graphics/models/pressure.field'
    path.parent.mkdir(exist_ok=True,parents=True)
    with path.open('wb') as stream:
        stream.write(struct.pack('<III',EDGE,EDGE,len(layers)))
        for layer in layers:stream.write(layer.tobytes())
    scene.frame_set(1)
    bpy.ops.ptcache.free_bake_all()
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'docs/graphics/sources/Compression.blend'),compress=True)
