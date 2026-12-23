"""Ten bevelled brass numerals on transparent film for the 219 street mailboxes."""
import bpy
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parents[2]
folder=root/'.build-tools/overnight/porches'
folder.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.cycles.samples=12
scene.cycles.use_denoising=True
scene.render.resolution_x=960
scene.render.resolution_y=384
scene.render.resolution_percentage=100
scene.render.film_transparent=True
scene.render.image_settings.file_format='PNG'
scene.render.image_settings.color_mode='RGBA'
scene.view_settings.view_transform='AgX'
scene.world=bpy.data.worlds.new('Cool daylight')
scene.world.color=(.29,.33,.43)
camera=bpy.data.cameras.new('Dies')
camera.type='ORTHO'
camera.ortho_scale=5.
view=bpy.data.objects.new('Dies',camera)
scene.collection.objects.link(view)
view.location=(0,0,7)
scene.camera=view
metal=bpy.data.materials.new('Polished brass')
metal.use_nodes=True
finish=metal.node_tree.nodes.get('Principled BSDF')
finish.inputs['Base Color'].default_value=(.892,.601,.271,1.)
finish.inputs['Metallic'].default_value=.68
finish.inputs['Roughness'].default_value=.327
font=bpy.data.fonts.load(str(root/'assets/type/Barlow-Bold.ttf'))
font.pack()
for i in range(10):
    data=bpy.data.curves.new(str(i),'FONT')
    data.body=str(i)
    data.font=font
    data.resolution_u=18
    data.extrude=.013
    data.bevel_depth=.017
    data.bevel_resolution=5
    data.size=1.048
    obj=bpy.data.objects.new('No. '+str(i),data)
    scene.collection.objects.link(obj)
    obj.data.materials.append(metal)
    bpy.context.view_layer.update()
    mid=sum((Vector(pt) for pt in obj.bound_box),Vector())/8.
    obj.location=(i%5-2-mid.x,.5-i//5-mid.y,0)
for j,(xyz,energy,size) in enumerate([((-2,4,5),510,4),((2,-4,1),123,2.5),((0,0,6),196,5)]):
    data=bpy.data.lights.new('Softbox '+str(j),'AREA')
    data.energy=energy
    data.size=size
    light=bpy.data.objects.new(data.name,data)
    scene.collection.objects.link(light)
    light.location=xyz
    light.rotation_euler=(-light.location).to_track_quat('-Z','Y').to_euler()
scene.render.filepath=str(folder/'digits.png')
bpy.ops.render.render(write_still=True)
scene.render.filepath='//digits.png'
path=str(folder/'Street Numerals.blend')
bpy.ops.wm.save_as_mainfile(filepath=path,compress=True)
bpy.ops.wm.open_mainfile(filepath=path,load_ui=False)
assert len([o for o in bpy.data.objects if o.type=='FONT' and o.data.font.packed_file])==10
print('PASS Street Numerals')
