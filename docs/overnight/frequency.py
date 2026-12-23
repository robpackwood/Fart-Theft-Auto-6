"""Typeset and bake the two-sided call sign directly in Blender."""
from pathlib import Path
import bpy

root=Path(__file__).resolve().parents[2]
out=root/'.build-tools/overnight/airship'
out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
stage=bpy.context.scene
stage.render.engine='CYCLES'
stage.cycles.device='CPU'
stage.render.threads_mode='FIXED'
stage.render.threads=8
stage.cycles.samples=5
stage.cycles.max_bounces=0
stage.cycles.use_denoising=False
stage.render.resolution_percentage=100
stage.render.resolution_x=2048
stage.render.resolution_y=1024
stage.render.image_settings.file_format='PNG'
stage.render.image_settings.color_mode='RGBA'
stage.render.film_transparent=True
stage.view_settings.view_transform='Standard'
eye=bpy.data.cameras.new('Print bed')
eye.type='ORTHO'
eye.ortho_scale=8.
camera=bpy.data.objects.new('Carrier',eye)
bpy.context.collection.objects.link(camera)
camera.location=(0,0,10.)
stage.camera=camera
white=bpy.data.materials.new('Reflective ink')
white.use_nodes=True
nodes=white.node_tree.nodes
output=nodes.get('Material Output')
ink=nodes.new('ShaderNodeEmission')
white.node_tree.links.new(ink.outputs[0],output.inputs['Surface'])

def type_line(text,filename,width,height,y,space):
    curve=bpy.data.curves.new(text,'FONT')
    curve.body=text
    curve.align_x='CENTER'
    curve.align_y='CENTER'
    curve.space_character=space
    curve.font=bpy.data.fonts.load(str(root/'assets/type'/filename))
    curve.font.pack()
    curve.resolution_u=26
    curve.materials.append(white)
    obj=bpy.data.objects.new(text,curve)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.update()
    obj.scale=(width/obj.dimensions.x,height/obj.dimensions.y,1.)
    bounds=obj.bound_box
    obj.location=(0.,y,0.)
    for j in range(2):
        obj.location[j]-=obj.scale[j]*(max(v[j] for v in bounds)+min(v[j] for v in bounds))*.5
    return obj

type_line('97.3','BarlowCondensed-BlackItalic.ttf',6.24,2.13,.42,1.06)
type_line('THE DRAFT','BarlowCondensed-ExtraBold.ttf',3.84,.55,-1.186,1.257)
for s in (-1,1):
    for i in range(3):
        bpy.ops.mesh.primitive_cube_add(location=(s*2.448,-1.186+(i-1)*.155,0))
        obj=bpy.context.object
        obj.scale=(.43-abs(i-1)*.122,.034,.009)
        obj.data.materials.append(white)
stage.render.filepath=str(out/'frequency.png')
bpy.ops.render.render(write_still=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'The Draft.blend'),compress=True)
print('PASS radio lettering')
