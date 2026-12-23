"""Add real in-game sockets, clothing and animation to the editable rig scene."""
from pathlib import Path
import json
import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

ROOT = Path(__file__).resolve().parents[2]
WORK = ROOT / '.build-tools' / 'performers'
RIG = json.loads((WORK / 'rig.json').read_text())
PALETTE = {
    'Indigo': (.033, .059, .107), 'Cotton': (.032, .034, .053),
    'Skin': (.57, .31, .208), 'Hair': (.066, .031, .014),
    'Leather': (.059, .036, .029), 'Trim': (.22, .136, .066),
    'Ivory': (.73, .70, .62), 'Ink': (.014, .019, .023), 'Jersey': (.77, .219, .052)
}


def geometry(rig, label, points, triangles, ids, joints, weights=None):
    mesh = bpy.data.meshes.new(label)
    mesh.from_pydata(points.tolist(), [], triangles.tolist())
    mesh.update()
    obj = bpy.data.objects.new(label, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent = rig
    for name in PALETTE:
        mesh.materials.append(bpy.data.materials['Preview ' + name])
    if isinstance(ids, str):
        ids = np.full(len(points), list(PALETTE).index(ids))
    mesh.polygons.foreach_set('material_index', ids[triangles[:, 0]].astype('i'))
    mesh.polygons.foreach_set('use_smooth', np.ones(len(triangles), dtype=bool))
    if isinstance(joints, str):
        obj.vertex_groups.new(name=joints).add(list(range(len(points))), 1., 'REPLACE')
    else:
        for i, (name, *_) in enumerate(RIG):
            group = obj.vertex_groups.new(name=name)
            for v, k in zip(*np.where((joints == i) & (weights > 0.))):
                group.add([int(v)], float(weights[v, k]), 'REPLACE')
    obj.modifiers.new('Deform', 'ARMATURE').object = rig


def animate(rig, label, moves, conversion):
    # Pose relative to the rest axes and the posed parent. In particular,
    # avoid a second application of Blender's bone roll at the elbows.
    rig.animation_data_create()
    for clip, poses in reversed(list(moves.items())):
        rig.animation_data.action = None
        previous = {}
        for fr, pose in enumerate(poses, start=1):
            absolute = {}
            for (name, parent, *_), values in zip(RIG, pose):
                t = conversion @ Matrix(np.array(values + [0,0,0,1]).reshape(4,4))
                absolute[name] = t
                if parent:
                    t = rig.data.bones[parent].matrix_local @ absolute[parent].inverted() @ t
                delta = rig.data.bones[name].matrix_local.inverted() @ t
                q = delta.to_quaternion()
                if name in previous and q.dot(previous[name]) < 0.:
                    q.negate()
                previous[name] = q
                bone = rig.pose.bones[name]
                bone.location = delta.translation
                bone.rotation_quaternion = q
                bone.keyframe_insert('location', frame=fr, group=name)
                bone.keyframe_insert('rotation_quaternion', frame=fr, group=name)
        action = rig.animation_data.action
        action.name = label + ' ' + clip
        action.use_fake_user = True
        for curve in action.fcurves:
            for key in curve.keyframe_points:
                key.interpolation = 'LINEAR'


def dress(label, index):
    player = label.startswith('player')
    path = WORK / label
    rig = bpy.data.objects[label + ' Rig']
    rig.show_in_front = False
    rig.location = Vector(((index - 1.5)*1.16, 0., 0.))
    rig.rotation_euler.z = np.pi
    conversion = Matrix(((1,0,0),(0,0,-1),(0,1,0))) if player else Matrix(((0,0,1),(1,0,0),(0,1,0)))
    data = json.loads(path.with_suffix('.take').read_text())
    def array(suffix, width=3, code='f'):
        return np.fromfile(path.with_suffix('.'+suffix), code).reshape(-1,width)
    for key, name, mat, flip in data['parts']:
        points = array(key+'.verts') @ np.array(conversion).T
        triangles = array(key+'.faces',3,'i')
        if flip:
            triangles = triangles[:,::-1]
        if name == 'Head':
            detail = np.rint(array(key+'.detail',2)[:,0]).astype('i')
            mat = np.select([np.isin(detail,[0,7]),detail==1,detail==5,detail==2],[2,6,7,7],3)
        if isinstance(mat, str) and mat == 'Sleeve':
            sleeve = np.rint(array(key+'.panels',2)[:,0])==1
            mat = np.where(sleeve,1,5)
            groups = [bone[0] for bone in RIG]
            joints = np.where(sleeve, groups.index(name),groups.index(name.replace('Arm','ForeArm')))
            geometry(rig,label+' '+name+' sleeve and trim',points,triangles,mat,joints[:,None],np.ones((len(points),1)))
        elif name=='Spine2':
            # Blend between belt and chest like the runtime waist joint.
            t = np.clip((points[:,2]-RIG[0][2][1]-.026)/.254,0,1)
            t = t*t*(3.-2.*t)
            joints = np.tile([0,3],(len(points),1))
            geometry(rig,label+' Shirt',points,triangles,mat,joints,np.column_stack([1.-t,t]))
        else:
            geometry(rig, label+' '+key+' '+name, points, triangles, mat, name)
    if not player:
        # Keep the original working mesh under the assembled outfit.
        source = bpy.data.objects[label]
        source.hide_set(True)
        source.hide_render = True
        points = array('coat') @ np.array(conversion).T
        detail = array('panels',1,'i').ravel()
        mat = np.select([np.isin(detail,[4,7,8,9,10,19,21]),np.isin(detail,[1,5,22,23,24,25]),
                         np.isin(detail,[0,20,26,27])],[2,4,0],8 if index==2 else 1)
        geometry(rig, label+' Wardrobe', points, array('threads',3,'i')[:,::-1],mat,
                 array('binds',4,'i'),array('blendweights',4))
    animate(rig, label, data['actions'], conversion.to_4x4())


bpy.ops.wm.open_mainfile(filepath=str(WORK/'Gas City - Body Rigs.blend'))
for key, rgb in PALETTE.items():
    m = bpy.data.materials.new('Preview '+key)
    m.diffuse_color = (*rgb,1.)
for n, key in enumerate(['player_man','player_woman','resident_man','resident_woman']):
    dress(key, n)
scene = bpy.context.scene
scene.frame_start, scene.frame_end, scene.render.fps = 1, 32, 30
scene.frame_set(6)
bpy.ops.object.select_all(action='DESELECT')
for area in bpy.context.screen.areas:
    if area.type != 'VIEW_3D':
        continue
    space = area.spaces.active
    space.region_3d.view_perspective = 'ORTHO'
    space.region_3d.view_rotation = Quaternion((1.,0.,0.),np.pi*.47)
    space.region_3d.view_distance = 4.25
    space.region_3d.view_location = (0.,0.,.87)
    space.overlay.show_overlays = False
    space.shading.color_type = 'MATERIAL'
    space.shading.show_cavity = True
bpy.context.preferences.filepaths.save_version = 0
credit = bpy.data.texts.new('Motion credits')
credit.write((ROOT/'assets'/'ART-CREDITS.txt').read_text().split('HD 5 • Motion capture')[-1].strip())
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'dist'/'Gas City - HD5 Motion.blend'),compress=True)
