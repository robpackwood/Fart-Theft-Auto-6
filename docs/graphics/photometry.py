"""Project dipped beams in Blender 4.5 and sample their angular distribution.

X is to the driver's right. The screen is 8 m ahead on Y. The linear
EXR is a measurement, not a photograph of an illuminated road.
"""
from math import atan, pi, sqrt
from pathlib import Path

import bpy
from mathutils import Vector
import numpy as np
from scipy.ndimage import gaussian_filter

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'.build-tools/graphics/photometry'
OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
scene=bpy.context.scene
scene.unit_settings.system='METRIC'
scene.render.engine='CYCLES'
scene.render.threads_mode='FIXED'
scene.render.threads=7
scene.cycles.device='CPU'
scene.cycles.samples=48
scene.cycles.max_bounces=1
scene.cycles.use_denoising=False
scene.cycles.use_adaptive_sampling=False
scene.cycles.seed=13
scene.render.image_settings.file_format='OPEN_EXR'
scene.render.image_settings.color_depth='32'
scene.render.resolution_percentage=100
scene.render.resolution_x=768
scene.render.resolution_y=384
scene.view_settings.view_transform='Raw'
scene.world=bpy.data.worlds.new('Dark room')
scene.world.color=(.0,.0,.0)

def connect(item):
    scene.collection.objects.link(item)
    return item


def diffuse(name,color):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    nodes=m.node_tree.nodes
    nodes.clear()
    bsdf=nodes.new('ShaderNodeBsdfDiffuse')
    bsdf.inputs['Color'].default_value=(*color,1.)
    m.node_tree.links.new(bsdf.outputs[0],nodes.new('ShaderNodeOutputMaterial').inputs[0])
    return m


def sheet(group,label,vertices,faces,mat):
    mesh=bpy.data.meshes.new(label)
    mesh.from_pydata(vertices,[],faces)
    mesh.materials.append(mat)
    mesh.update()
    ob=bpy.data.objects.new(label,mesh)
    group.objects.link(ob)
    return ob


board=diffuse('Lambertian white card',(.91,.91,.91))
black=diffuse('Low reflectance shield',(.002,.002,.002))
sheet(scene.collection,'12 m by 6 m test screen',[(-6.1,8,-3.1),(6.1,8,-3.1),
      (6.1,8,3.1),(-6.1,8,3.1)],[(0,1,2,3)],board)
eye=scene.camera=connect(bpy.data.objects.new('Readout',bpy.data.cameras.new('Orthographic')))
eye.data.type='ORTHO'
eye.data.ortho_scale=12.
eye.data.clip_start=.05
eye.location=(0,.4,0)
eye.rotation_euler=(pi/2,0,0)


def module(name,kits,cutoff,step):
    group=bpy.data.collections.new(name)
    scene.collection.children.link(group)
    for index,(p,aim,spread,power,r) in enumerate(kits):
        # The core, shoulder fill and verge emitters illuminate the
        # whole card together. The real flag intercepts the high rays.
        lamp=bpy.data.lights.new(name+' • '+str(index),'SPOT')
        lamp.energy=power
        lamp.shadow_soft_size=r*.001
        lamp.spot_size=2.*atan(spread)
        lamp.spot_blend=.942
        ob=bpy.data.objects.new(['Hot spot','Shoulder fill','Verge','Wide fill'][index],lamp)
        group.objects.link(ob)
        ob.location=(p*.001,0,0)
        ob.rotation_euler=Vector((aim[0],1.,aim[1])).to_track_quat('-Z','Y').to_euler()
    points=[]
    for i in range(101):
        x=-.137+.274*i/100.
        t=np.clip((x-.002)/.012,.0,1.)
        z=.12*(cutoff+step*t*t*(3.-2.*t))-.004*max(.0,abs(x)-.042)
        points.extend([(x,.12,z),(x,.12,.098)])
    sheet(group,'Cut-off shield',points,[(k,k+2,k+3,k+1) for k in range(0,200,2)],black)
    # The lower iris and sides clip extreme near-field spill. No
    # post-render mask is used to create the shoulder or the cutoff.
    points=[]
    for i in range(101):
        x=-.137+.274*i/100.
        z=-.032*sqrt(max(.0,1.-(x/.081)**2))
        points.extend([(x,.12,-.101),(x,.12,z)])
    sheet(group,'Lower shield',points,[(k,k+2,k+3,k+1) for k in range(0,200,2)],black)
    return group


kits=[
    module('Projector',[(0,(.009,-.046),.231,723,1.66),(-2,(-.142,-.109),.358,392,3.),
                        (3,(.226,-.084),.403,455,2.75),(0,(.0,-.23),.601,174,3.)],-.013,.025),
    module('Reflector',[(0,(.018,-.082),.284,481,3.82),(-4,(-.168,-.117),.397,229,5.),
                        (4,(.147,-.093),.418,307,4.),(0,(.0,-.181),.529,132,4.)],-.017,.013),
    module('Wide beam',[(0,(.015,-.068),.251,631,2.12),(-4,(-.226,-.145),.414,367,3.),
                       (5,(.261,-.132),.469,431,3.3),(0,(.0,-.251),.569,291,3.)],-.021,.028)
]

profiles=[]
for current in kits:
    for k in kits:
        k.hide_render=k!=current
        k.hide_viewport=k!=current
    path=OUT/(current.name+'.exr')
    scene.render.filepath=str(path)
    bpy.ops.render.render(write_still=True)
    image=bpy.data.images.load(str(path),check_existing=False)
    pixels=np.empty(768*384*4,dtype=np.float32)
    image.pixels.foreach_get(pixels)
    bpy.data.images.remove(image)
    # Blender pixels start at the bottom of the screen. Store positive
    # elevation first so the game samples y = .5 - rise/reach/.75.
    p=gaussian_filter(pixels.reshape(384,768,4)[::-1,:,0],1.27)
    assert p.max()>.0001 and np.isfinite(p).all()
    p/=p.max()
    print(current.name,'above',p[128:157].mean(),'centre',p[211,384],
          'verge',p[191,517],'oncoming',p[191,251])
    assert p[211,384]>.51 and p[128:157].mean()<.004
    assert p[191,517]>p[191,251]
    profiles.append(p)

data=np.stack(profiles,axis=-1)
# Square-root encoding preserves detail in the dim spill.
np.round(255.*np.sqrt(data)).astype('uint8').tofile(OUT/'lowbeam.rgb')
for k in kits:
    k.hide_render=k!=kits[0]
    k.hide_viewport=k!=kits[0]
scene.render.filepath='//test-screen.exr'
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'docs/graphics/sources/LowBeam.blend'),compress=True)
print('PASS three dipped beams')
