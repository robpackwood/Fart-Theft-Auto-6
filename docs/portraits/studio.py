"""Register Blender Studio's realistic adult sculpts to the Gas City face rigs.

Each fit uses the level 3 multires surface. Retain the loops, UVs and
expression correspondence of the game cage. All fitting units are mm.
"""
from functools import lru_cache
import bpy
import numpy as np
from mathutils.bvhtree import BVHTree
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree


def ramp(low, high, x):
    t = np.clip((x-low)/(high-low), 0, 1)
    return t*t*(3-2*t)


@lru_cache(maxsize=2)
def studio_head(bundle, female):
    name = 'GEO-body_' + ('female' if female else 'male') + '_realistic'
    with bpy.data.libraries.load(str(bundle), link=False) as (_, assets):
        assets.objects = [name]
    obj = assets.objects[0]
    bpy.context.scene.collection.objects.link(obj)
    obj.modifiers['Multires'].levels = 3
    graph = bpy.context.evaluated_depsgraph_get()
    mesh = obj.evaluated_get(graph).data
    points = np.empty((len(mesh.vertices), 3), 'f')
    mesh.vertices.foreach_get('co', points.ravel())
    mesh.calc_loop_triangles()
    triangles = np.empty((len(mesh.loop_triangles), 3), 'i')
    mesh.loop_triangles.foreach_get('vertices', triangles.ravel())
    bpy.data.objects.remove(obj, do_unlink=True)
    # Blender Z up, looking down -Y. Set the origin at eye height.
    p = points[:, [0, 2, 1]] * np.array([1000, 1000, -1000])
    p[:, 1] -= 1534.44 if female else 1573.70
    keep = (p[:, 1] > -136) & (p[:, 2] > 39)
    faces = triangles[keep[triangles].all(axis=1)]
    return p[keep], keep.cumsum()[faces]-1


def fit_source(bundle, name, female, cage):
    source, triangles = studio_head(bundle, female)
    x, y, z = source.T
    # Estimate the pitch and depth of this particular rig from the brow,
    # lip and chin. Map the landmarks independently of the actor's width.
    u, v, w = cage.T
    def depth(a, b):
        return w[(abs(abs(u)-a) < 2.8) & (abs(v-b) < 2.6)].max()
    mouth = 49 if female else 41
    tip = cage[w.argmax(), 1]
    jaw = v[(abs(u) < 8) & (w > 66)].min()
    height = np.interp(y, [-136, -115 if female else -120, -69 if female else -73,
                           -31 if female else -34, 0, 111],
                       [jaw-21, jaw, mouth, tip, 112, 223])
    brow_shift = depth(30,130) - (137 if female else 140)
    lip_shift = depth(0,mouth+6) - (157 if female else 155)
    chin_shift = depth(0,20) - 145
    pitch = np.interp(height, [16, mouth, 112], [chin_shift, lip_shift, brow_shift])
    # Preserve the form of the Studio cheekbone on the way to the ear.
    wide = name == 'finger'
    width = .952 + (.069 if wide else .0)*ramp(120, 40, height)
    if female:
        width -= .038*ramp(98, 23, height)
    registered = np.column_stack((x*width, height, z+pitch))
    return BVHTree.FromPolygons(registered.tolist(), triangles.tolist(), all_triangles=True)


def vertex_normals(p, faces):
    a, b, c = p[faces].transpose(1, 0, 2)
    n = np.zeros_like(p)
    for corner in faces.T:
        np.add.at(n, corner, np.cross(c-a, b-a))
    return n/np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1.e-10)


def register(raw, name, female, p, faces, uv):
    """Relax the displacement on the welded cage, never the animated mesh."""
    mm = p * 1000
    target = fit_source(raw/'human_base_meshes_bundle.blend', name, female, mm)
    x, y, z = mm.T
    u = abs(x)
    # Keep eyelid margins, lip seal, nostrils, brow roots and scalp fixed.
    # Leave the nose bridge, alar cheeks, zygoma and mandible free to fit.
    orbit = np.hypot((u-(29.7 if female else 31.2))/20, (y-112)/11)
    lip = np.hypot(x/26, (y-(48 if female else 41))/13)
    wing = np.hypot(x/14, (y-(73 if female else 64))/6)
    w = ramp(24,73,z)*ramp(-13,22,y)*ramp(160,133,y)*ramp(76,58,u)
    w *= ramp(.91,1.53,orbit)*ramp(.76,1.52,lip)*(.26+.74*ramp(.8,1.5,wing))
    w *= 1.-ramp(109,124,y)*ramp(143,130,y)*ramp(0,18,u)*ramp(61,42,u)
    n = vertex_normals(mm, faces)
    outside = (uv[:,1] < .845) & (n[:,2] > -.25)
    active = (w > 0) & outside
    hits = np.array([target.find_nearest(point)[0][:] for point in mm[active].tolist()])
    delta = np.zeros_like(mm)
    delta[active] = hits - mm[active]
    # A robust step bound avoids snapping lips to the inner mouth, or
    # folding the cage where the nose and the cheek approach one another.
    length = np.linalg.norm(delta, axis=1)
    delta *= (8./np.sqrt(64.+length*length))[:, None]
    delta *= (w * (.91 if name in ('finger','singer') else .79))[:,None]
    # Nearby layers must move together where the mouth lining lies a
    # fraction of a millimetre beneath the cheek. Smooth the displacement
    # in volume, using only the outer face to steer the fit. A tiny prior
    # of zero fades the shift out inside the skull and in empty space.
    grid = ((mm + [90,26,-10])/2.).T
    shape = (91, 105, 76)
    cells = np.rint(grid).astype(int)
    support = outside & (cells >= 0).all(axis=0) & (cells < np.array(shape)[:,None]).all(axis=0)
    indices = tuple(cells[:,support])
    def blur(field):
        volume = np.zeros(shape)
        np.add.at(volume, indices, field)
        return gaussian_filter(volume, 1.8)
    support_weight = blur(1.) + .01
    for column in delta.T:
        field = blur(column[support])/support_weight
        column[:] = map_coordinates(field, grid, order=3)
    moved = mm + delta
    def area_vectors(points):
        a, b, c = points[faces].transpose(1,0,2)
        return np.cross(a-c,b-c)
    assert (np.sum(area_vectors(mm)*area_vectors(moved), axis=1) >= 0).all(), name
    normal_change = vertex_normals(moved, faces) - n
    print(name, 'Studio', 'female' if female else 'male', len(hits),
          'correspondences, peak fit %.2f mm' % np.max(np.linalg.norm(delta, axis=1)))
    assert (np.linalg.norm(delta, axis=1) > .35).sum() > 1000
    return delta*.001, normal_change


def fit_whiskers(raw, out, name, bind, posed):
    """Bind each entire beard strand to the same patch on the new cheek."""
    label = name + '_groom'
    source = raw/'haircuts' if (raw/'haircuts'/(label+'.vertices')).exists() else raw
    hair = np.fromfile(source/(label+'.vertices'), '<f4').reshape(-1,10)
    beard = hair[:,8] == 7
    if not beard.any():
        return
    # Each strand is a triangle or quad and shares a random follicle ID.
    ids, first, inv = np.unique(hair[beard,9], return_index=True, return_inverse=True)
    dist, near = cKDTree(bind).query(hair[beard,:3][first], k=6)
    weights = 1./(.0000007 + dist*dist)
    weights /= weights.sum(axis=1, keepdims=True)
    shift = ((posed-bind)[near] * weights[:,:,None]).sum(axis=1)
    hair[beard,:3] += shift[inv]
    hair.tofile(out/(label+'.vertices'))
    for slot in ['channel0','channel1','channel2','elements']:
        path = label+'.'+slot
        (out/path).write_bytes((source/path).read_bytes())
