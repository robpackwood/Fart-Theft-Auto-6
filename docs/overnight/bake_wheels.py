"""Render distant wheel faces from the same castings using Cycles on the CPU."""
from pathlib import Path
import bpy
from mathutils import Vector

out=Path(__file__).resolve().parents[2]/'.build-tools'/'overnight'/'wheels'
bpy.ops.wm.open_mainfile(filepath=str(out/'Wheels.blend'))
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.cycles.device='CPU'
scene.render.threads_mode='FIXED'
scene.render.threads=6
scene.cycles.samples=12
scene.cycles.max_bounces=3
scene.cycles.use_denoising=False
scene.view_settings.view_transform='Standard'
scene.view_settings.exposure=-.45
scene.render.resolution_percentage=100
scene.render.resolution_x=1280
scene.render.resolution_y=960
scene.render.image_settings.file_format='PNG'
scene.render.image_settings.color_mode='RGBA'
scene.render.film_transparent=True

# Orthographic rig projects the right face. Turn around the spindle on
# runtime instances, so the reflection is kept broad and neutral.
eye=bpy.data.cameras.new('Lathe axis')
eye.type='ORTHO'
eye.ortho_scale=2.20
rig=bpy.data.objects.new('Capture',eye)
bpy.context.collection.objects.link(rig)
rig.location=(3,.825,.55)
rig.rotation_euler=Vector((-1,0,0)).to_track_quat('-Z','Y').to_euler()
scene.camera=rig
world=bpy.data.worlds.new('Silk')
world.use_nodes=True
world.node_tree.nodes.get('Background').inputs[0].default_value=(.65,.71,.83,1)
scene.world=world
for m in bpy.data.materials:
    m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=m.diffuse_color
    p.inputs['Metallic'].default_value=.48
    p.inputs['Roughness'].default_value=.40
    if m.diffuse_color[0]>m.diffuse_color[2]*2:
        p.inputs['Metallic'].default_value=.18

caliper=bpy.data.objects['Brake saddle']
caliper.hide_render=True
for o in list(scene.objects):
    if o.get('model',10)>=10 or o.hide_render:continue
    jaw=caliper.copy()
    jaw.location=o.location
    jaw.hide_render=False
    bpy.context.collection.objects.link(jaw)
for a,pos in enumerate([(2.7,1.,3.2),(2.4,-2.2,-.75)]):
    light=bpy.data.lights.new(f'Diffuser {a}',type='AREA')
    light.energy=92 if a else 138
    light.shape='RECTANGLE'
    light.size=3
    light.size_y=.91
    obj=bpy.data.objects.new(light.name,light)
    bpy.context.collection.objects.link(obj)
    obj.location=pos
    obj.rotation_euler=(Vector((0,.825,.55))-obj.location).to_track_quat('-Z','Y').to_euler()
scene.render.filepath=str(out/'faces.png')
bpy.ops.render.render(write_still=True)
