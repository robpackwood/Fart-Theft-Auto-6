"""Cycles visibility and thin-skin bakes for the two evaluated Blender heads.

Use the skin's original atlas so every sample travels with the expression.
The occluder is the actual final head. Hair, teeth and glasses are excluded
because they move independently and would leave a fixed shadow on the face.
"""
from pathlib import Path
import sys
import bpy
import numpy as np
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'surfaces'))
import bake as b

DETAIL = b.ROOT/'.build-tools'/'detail'
b.WORK = DETAIL/'tiles'
b.WORK.mkdir(exist_ok=True, parents=True)
b.scene.cycles.samples = 2
b.scene.cycles.seed = 394
b.scene.render.bake.margin = 16
b.scene.render.bake.margin_type = 'EXTEND'
bpy.data.objects.remove(b.plane, do_unlink=True)


def trace(label, distance, inside=False):
    ao = b.node('AmbientOcclusion',label,0,0)
    ao.samples = 24
    ao.only_local = True
    ao.inside = inside
    ao.inputs['Distance'].default_value = distance
    return ao.outputs['AO']


def head(name):
    def read(ext, count, dtype='<f4'):
        return np.fromfile(DETAIL/'players'/(name+'.'+ext),dtype).reshape(-1,count)
    src = read('vertices',10)
    index = read('elements',3,'<i4')
    skin = src[:,8]==0
    remap = np.cumsum(skin)-1
    faces = remap[index[skin[index].all(axis=1),::-1]]
    # Weld across atlas splits, retaining the per-corner UVs below.
    verts = src[skin]
    _, first, welded = np.unique(verts[:,:3].round(7),axis=0,
                                 return_index=True,return_inverse=True)
    mesh = bpy.data.meshes.new(name+' • Skin')
    mesh.from_pydata(verts[first,:3].tolist(),[],welded[faces].tolist())
    mesh.polygons.foreach_set('use_smooth',np.ones(len(faces),bool))
    uv = mesh.uv_layers.new(name='Skin')
    chart = verts[faces.ravel(),6:8].copy()
    chart[:,1] = 1.-chart[:,1]
    uv.data.foreach_set('uv',chart.ravel())
    mesh.update()
    mesh.normals_split_custom_set_from_vertices(verts[first,3:6].tolist())
    obj = bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    mat = bpy.data.materials.new(name+' • Local light transport')
    mat.use_nodes = True
    mesh.materials.append(mat)
    b.graph = mat.node_tree
    b.nodes = b.graph.nodes
    b.nodes.clear()
    short = trace('Inner creases • 4 mm',.004)
    wide = trace('Diffuse occlusion • 21 mm',.021)
    return_light = trace('Thin surfaces • 7 mm',.007,True)
    b.bake(name+'_light',[short,wide,return_light],1536)
    obj.select_set(False)
    obj.location.x = .31


if __name__=='__main__':
    for actor in sys.argv[1:] or ['singer','finger']:
        head(actor)
