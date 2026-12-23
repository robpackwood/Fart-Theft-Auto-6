"""Cycles visibility and thin-skin bakes for the two evaluated Blender heads.

Use the skin's original atlas so every sample travels with the expression.
The occluder is the actual final head. Hair, teeth and glasses are excluded
in the base pass. The separate aviator pass measures only her fixed eyewear.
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


def trace(label, distance, inside=False, local=True, up=False, samples=24):
    ao = b.node('AmbientOcclusion',label,0,0)
    ao.samples = samples
    ao.only_local = local
    if up:
        ao.inputs['Normal'].default_value = (.0,.863,.505)
    ao.inside = inside
    ao.inputs['Distance'].default_value = distance
    return ao.outputs['AO']


def eyewear():
    with (DETAIL/'players'/'aviators.bin').open('rb') as stream:
        count=int.from_bytes(stream.read(4),'little')
        frame=np.fromfile(stream,'<f4',3*count).reshape(-1,3)
        idx=np.fromfile(stream,'<i4').reshape(-1,3)
    # The inside and outside of each glass pane have identical triangles.
    _, one=np.unique(np.sort(idx,axis=1),axis=0,return_index=True)
    data=bpy.data.meshes.new('Gold aviators')
    data.from_pydata(frame.tolist(),[],idx[one,::-1].tolist())
    data.update()
    pair=bpy.data.objects.new('Optical assembly',data)
    bpy.context.collection.objects.link(pair)
    pair.select_set(False)
    return pair


def frame_light():
    # Paired visibility fields isolate the fixture. There is no additional
    # darkening from the eye cavity, nose or face itself.
    channels=[]
    for label,radius,up in [('Pad contact',.019,False),('Diffuse sky',.047,False),
                            ('Overhead',.067,True)]:
        bare=trace(label+' bare',radius,local=True,up=up,samples=72)
        worn=trace(label+' worn',radius,local=False,up=up,samples=72)
        delta=b.op('SUBTRACT',bare,worn)
        delta.node.use_clamp=True
        channels.append(delta)
    return channels


def head(name, action):
    # Evaluate only the relevant shape keys. Look direction, lashes and
    # eyelid closure are live effects, independent of jaw articulation.
    label = name+'_'+action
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
    if action not in ('light','frame'):
        # Same key weights, jaw falloff and smile/speech crossover as
        # portrait_pose. Weld before posing so UV islands stay identical.
        grin = (.657 if name=='singer' else .51) if action=='smiling' else .08
        jaw = (.266 if name=='singer' else .254) if action=='smiling' else .54
        lower = np.clip((.09-verts[:,1])/.033,0,1)
        lower *= lower*(3.-2.*lower)
        verts[:,:3] += grin*read('channel1',4)[skin,:3]
        verts[:,:3] += (jaw*lower)[:,None]*read('channel2',4)[skin,:3]
    mesh = bpy.data.meshes.new(label+' • Skin')
    mesh.from_pydata(verts[first,:3].tolist(),[],welded[faces].tolist())
    mesh.polygons.foreach_set('use_smooth',np.ones(len(faces),bool))
    uv = mesh.uv_layers.new(name='Skin')
    chart = verts[faces.ravel(),6:8].copy()
    chart[:,1] = 1.-chart[:,1]
    uv.data.foreach_set('uv',chart.ravel())
    mesh.update()
    if action in ('light','frame'):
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
    if action=='frame':
        fixture=eyewear()
        b.bake(label,frame_light(),1024)
        data=fixture.data
        bpy.data.objects.remove(fixture,do_unlink=True)
        bpy.data.meshes.remove(data)
    else:
        short = trace('Inner creases • 4 mm',.004)
        wide = trace('Diffuse occlusion • 21 mm',.021)
        return_light = trace('Thin surfaces • 7 mm',.007,True)
        b.bake(label,[short,wide,return_light],1536 if action=='light' else 1024)
    obj.select_set(False)
    # Keep each working file isolated when rendering several poses.
    bpy.data.objects.remove(obj,do_unlink=True)
    bpy.data.meshes.remove(mesh)
    bpy.data.materials.remove(mat)
    bpy.data.images.remove(bpy.data.images[label])


if __name__=='__main__':
    for actor in sys.argv[1:] or ['singer','finger']:
        name,_,action = actor.partition('_')
        for pose in [action] if action else ['light','smiling','talking']:
            assert (name in ['singer','finger'] and pose in ['light','smiling','talking']) or (name,pose)==('singer','frame')
            head(name,pose)
