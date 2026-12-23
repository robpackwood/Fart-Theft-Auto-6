"""Bake raised details from high-poly Blender meshes onto a flat receiver.

The red and green channels hold signed slopes in the local plane. Blue
holds the actual height, used for parallax, grime masks and distant shading.
"""
import math
import sys
from pathlib import Path

import bpy
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
TILES = ROOT/'.build-tools'/'detail'/'tiles'
TILES.mkdir(exist_ok=True,parents=True)
TAU = math.tau


def setup():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 4
    scene.cycles.seed = 218
    scene.render.threads_mode = 'FIXED'
    scene.render.threads = 8
    scene.render.bake.margin = 0


def mesh(name, points, faces):
    data = bpy.data.meshes.new(name)
    data.from_pydata(points,[],faces)
    data.update()
    obj = bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(obj)
    return obj


def plane(z):
    return mesh('Backing',[(-1.05,-1.05,z),(1.05,-1.05,z),(1.05,1.05,z),(-1.05,1.05,z)],[(0,1,2,3)])


def relief(name, height, size):
    scene = bpy.context.scene
    src = bpy.data.materials.new('World normal XY • height')
    src.use_nodes = True
    tree = src.node_tree
    nodes,link = tree.nodes,tree.links.new
    nodes.clear()
    def node(kind,x,y):
        n=nodes.new('ShaderNode'+kind)
        n.location=(x,y)
        return n
    info = node('NewGeometry',-1040,0)
    direction = node('SeparateXYZ',-786,0)
    position = node('SeparateXYZ',-786,-211)
    link(info.outputs['Normal'],direction.inputs[0])
    link(info.outputs['Position'],position.inputs[0])
    output = node('CombineXYZ',-263,0)
    for axis in range(3):
        scale = node('Math',-525,-231*axis)
        scale.operation='MULTIPLY_ADD'
        if axis==2:
            link(position.outputs[2],scale.inputs[0])
            scale.inputs[1].default_value=1./height
            scale.inputs[2].default_value=0.
        else:
            link(direction.outputs[axis],scale.inputs[0])
            scale.inputs[1].default_value=.5
            scale.inputs[2].default_value=.5
        link(scale.outputs[0],output.inputs[axis])
    emit = node('Emission',0,0)
    link(output.outputs[0],emit.inputs[0])
    link(emit.outputs[0],node('OutputMaterial',250,0).inputs[0])
    for obj in list(scene.objects):
        obj.select_set(True)
        obj.data.materials.clear()
        obj.data.materials.append(src)
    bpy.ops.mesh.primitive_plane_add()
    low = bpy.context.object
    low.name='Receiver'
    target = bpy.data.materials.new(name)
    target.use_nodes = True
    low.data.materials.append(target)
    img = bpy.data.images.new(name,size,size,float_buffer=True,alpha=False,is_data=True)
    tex = target.node_tree.nodes.new('ShaderNodeTexImage')
    tex.image=img
    target.node_tree.nodes.active=tex
    for obj in scene.objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active=low
    bpy.ops.object.bake(type='EMIT',use_selected_to_active=True,cage_extrusion=.18,
                        max_ray_distance=.24,margin=0,use_clear=True)
    values = np.empty((size,size,4),dtype='<f4')
    img.pixels.foreach_get(values.ravel())
    data = values[::-1,:,:3]
    assert np.isfinite(data).all() and (data.std((0,1))>.009).all()
    assert np.mean(np.max(data,axis=2)<.001)<.001, 'missed projection'
    np.rint(np.clip(data,0.,1.)*255).astype('u1').tofile(TILES/(name+'.rgb'))
    print(name,size,'mean',data.mean((0,1)),'std',data.std((0,1)),flush=True)
    img.pack()
    low.hide_render=True
    low.hide_set(True)
    bpy.ops.wm.save_as_mainfile(filepath=str(TILES/(name+'.blend')),compress=True)


def sidewall():
    plane(.001)
    # Moulded letters on a spinning tyre. Place individual glyphs on an
    # arc. Bevel the edges so a moving light travels across each letter.
    for word,offset,spacing,scale in [('GAS CITY',0.,.132,.153),('RADIAL',math.pi,.124,.135),
                                       ('GT',math.pi/2,.121,.136),('GT',-math.pi/2,.121,.136)]:
        for i,glyph in enumerate(word):
            if glyph==' ':continue
            angle = offset+(i-.5*(len(word)-1))*spacing
            curve = bpy.data.curves.new(glyph,'FONT')
            curve.body = glyph
            curve.align_x = 'CENTER'
            curve.align_y = 'CENTER'
            curve.size = scale
            curve.extrude = .0045
            curve.bevel_depth = .0035
            curve.bevel_resolution = 3
            curve.offset = .0017
            obj = bpy.data.objects.new(word+' '+glyph,curve)
            bpy.context.collection.objects.link(obj)
            obj.rotation_euler.z = -angle
            obj.location=(.806*math.sin(angle),.806*math.cos(angle),.0045)
            obj.select_set(True)
            bpy.context.view_layer.objects.active=obj
    bpy.ops.object.convert(target='MESH')
    for r in [.697,.716,.888,.931]:
        bpy.ops.mesh.primitive_torus_add(major_radius=r,minor_radius=.006,
            major_segments=384,minor_segments=10,location=(0.,0.,.001))
    for i in range(120):
        angle = i*TAU/120
        if abs(math.sin(angle))<.532 or abs(math.cos(angle))<.168:continue
        bpy.ops.mesh.primitive_cube_add(size=1.,location=(.803*math.sin(angle),.803*math.cos(angle),.003))
        lug=bpy.context.object
        lug.scale=(.018,.088+.016*(i%2),.008)
        bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
        lug.rotation_euler.z=-angle+.39
        bevel=lug.modifiers.new('Rolled rib','BEVEL')
        bevel.width=.0035
        bevel.segments=3
    relief('sidewall',.014,1024)


def lenticular():
    # A diamond reflector array with bevels on the shoulders and a rounded
    # centre. All four boundary rows repeat perfectly in UV.
    plane(.001)
    pts,faces=[],[]
    for y in range(-1,10):
        for x in range(-1,9):
            cx=-1.+(x+.5*(y%2))*.25
            cy=-1.+y*.25
            for j,(r,z) in enumerate([(.124,.001),(.111,.014),(.075,.028),(.032,.036),(.001,.038)]):
                start=len(pts)
                for k in range(12):
                    a=TAU*k/12
                    pts.append((cx+r*math.cos(a),cy+r*math.sin(a),z))
                    if j:
                        a,b=start+k,start+(k+1)%12
                        faces.append((a-12,b-12,b,a))
                if j==4:faces.append(tuple(range(start,start+12)))
    mesh('Catadioptric lens array',pts,faces)
    relief('lenticular',.039,512)


def vented():
    # Recessed perforations in the centre of each seat insert. Build a
    # square around each hole to project a continuous rolled leather lip.
    pts,faces=[],[]
    for y in range(12):
        for x in range(12):
            cx=-1.+(x+.5)/6
            cy=-1.+(y+.5)/6
            for j,(r,z) in enumerate([(1./12,.023),(.045,.023),(.029,.024),(.022,.021),(.018,.011),(.015,.001)]):
                start=len(pts)
                for k in range(16):
                    a=TAU*k/16
                    u,v=math.cos(a),math.sin(a)
                    size=r/max(abs(u),abs(v)) if j==0 else r
                    pts.append((cx+size*u,cy+size*v,z))
                    if j:
                        a,b=start+k,start+(k+1)%16
                        faces.append((a-16,b-16,b,a))
                if j==5:faces.append(tuple(range(start,start+16)))
    mesh('Turned edges',pts,faces)
    relief('vented',.025,512)


if __name__=='__main__':
    jobs={'sidewall':sidewall,'lenticular':lenticular,'vented':vented}
    for job in sys.argv[1:] or jobs:
        setup()
        jobs[job]()
