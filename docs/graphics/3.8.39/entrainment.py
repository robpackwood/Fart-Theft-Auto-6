"""Pulse a short jet into a quiescent room in Blender 4.5 LTS."""
from pathlib import Path
import gzip
import sys
import tempfile

import bpy
import numpy as np

ROOT=Path(__file__).resolve().parents[3]
DIR=ROOT/'.build-tools/graphics'
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
N=int(args[0]) if args else 144
COUNT=70


def emitter(p,r,v,h,duration):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3,radius=r,location=p)
    obj=bpy.context.object
    obj.name='Nozzle'
    mod=obj.modifiers.new('Pulse','FLUID')
    mod.fluid_type='FLOW'
    bpy.context.view_layer.update()
    flow=mod.flow_settings
    flow.flow_type='SMOKE'
    flow.flow_behavior='INFLOW'
    flow.surface_distance=.5
    flow.volume_density=1.
    flow.temperature=h
    flow.use_initial_velocity=True
    flow.velocity_coord=v
    flow.velocity_normal=.21
    for frame in (duration,duration+1):
        flow.use_inflow=frame==duration
        flow.keyframe_insert('use_inflow',frame=frame)
    obj.hide_render=True


def simulate(cache):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.render.fps=25
    scene.frame_end=COUNT
    emitter((.0,.52,-.54),.21,(.035,-4.27,.28),.99,9)
    emitter((.116,.39,-.386),.109,(.57,-4.16,.72),.77,5)
    emitter((-.145,.421,-.584),.108,(-.84,-3.17,.128),.93,7)
    bpy.ops.mesh.primitive_cube_add(size=4.4)
    room=bpy.context.object
    room.name='Pulse domain'
    room.display_type='WIRE'
    mod=room.modifiers.new('Entrainment','FLUID')
    mod.fluid_type='DOMAIN'
    bpy.context.view_layer.update()
    air=mod.domain_settings
    air.domain_type='GAS'
    air.resolution_max=N
    air.use_adaptive_domain=False
    air.alpha=.058
    air.beta=.299
    air.vorticity=.46
    air.time_scale=.85
    air.cache_frame_start=1
    air.cache_frame_end=COUNT
    air.cache_type='MODULAR'
    air.cache_data_format='UNI'
    if N==144:
        scene.render.fps=25
        air.cache_directory="//cache/pulse"
        bpy.context.preferences.filepaths.save_version=0
        scene.frame_set(1)
        bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'docs/graphics/sources/Pulse.blend'),
                                    relative_remap=False,compress=True)
    air.cache_directory=str(cache)
    scene.frame_set(1)
    print('Fluid domain',air.resolution_max,air.cache_directory,flush=True)
    if 'FINISHED' not in bpy.ops.fluid.bake_data():
        raise RuntimeError('Fluid domain failed')
    frames=sorted((cache/'data').glob('density_*.uni'))
    assert len(frames)==COUNT
    block=np.empty((COUNT,N,N,N),'f')
    for i,file in enumerate(frames):
        raw=gzip.decompress(file.read_bytes())
        assert raw[:4]==b'MNT3'
        block[i]=np.frombuffer(raw[-4*N**3:],'<f').reshape(N,N,N)
        if i%6==2:
            valid=np.argwhere(block[i]>.03)
            print(i+1,block[i].sum(),block[i].max(),valid.min(0),valid.max(0),flush=True)
    np.save(DIR/'pulse.npy',block)


with tempfile.TemporaryDirectory(dir=DIR,prefix='jet-') as work:
    simulate(Path(work))
