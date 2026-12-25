"""Comb both leads on their fitted foreheads. Keep the existing topology."""
from pathlib import Path
import shutil

import bpy
from mathutils.bvhtree import BVHTree
import numpy as np
from scipy.interpolate import PchipInterpolator

ROOT = Path(__file__).resolve().parents[3]
WORK = ROOT/'.build-tools/graphics'
READ = WORK/'hairshade'
OUT = WORK/'brows'


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1.e-12)


def mesh(name, coords, triangles, shade, shift):
    data = bpy.data.meshes.new(name)
    data.from_pydata(coords.tolist(), [], triangles.tolist())
    data.update()
    ob = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(ob)
    ob.location.x = shift
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*shade, 1.)
    data.materials.append(mat)
    return ob


def brush(actor):
    woman = actor == 'singer'
    seed = np.random.default_rng(39107 + int(woman))
    raw = np.fromfile(READ/(actor+'.vertices'), '<f4').reshape(-1, 10)
    faces = np.fromfile(READ/(actor+'.elements'), '<i4').reshape(-1, 3)
    mask = np.where(raw[:, 8] == 2)[0]
    assert len(mask) == 789*8 and np.all(np.diff(mask) == 1)
    assert np.allclose(raw[mask, 7].reshape(-1,4,2), np.linspace(0,1,4)[None,:,None])
    skin = faces[(raw[faces,8] == 0).all(axis=1), ::-1]
    tree = BVHTree.FromPolygons(raw[:,:3].tolist(), skin.tolist(), all_triangles=True)

    # Control points in millimetres, from nasal head to outer tail.
    # The front of the arch is combed upward and the tail flows outward.
    profiles = [
        ([12, 18, 23, 31, 38, 45, 51, 57],
         [124., 125.1, 125.85, 126.5, 126.38, 124.8, 122.8, 121.7],
         [1.65, 3.25, 3.33, 3.12, 2.42, 1.7, .97, .31]),
        ([11, 15, 20, 27, 36, 42, 48, 55],
         [124.8, 125.7, 127.9, 130.25, 131.32, 130.76, 128.43, 124.3],
         [1.26, 2.3, 2.62, 2.52, 2.16, 1.62, 1.05, .28])]
    knots, heights, half = profiles[int(woman)]
    centre = PchipInterpolator(knots, heights)
    span = PchipInterpolator(knots, half)
    count = len(mask)//8
    side = np.where(np.arange(count)%2 == 0, 1., -1.)[:,None]
    between = lambda a,b: seed.uniform(a,b,(count,1))
    # Stratify along the arch and reduce density near the tail.
    length_fraction = ((np.arange(count)//2)[:,None] + between(0,1)) / ((count+1)//2)
    base = knots[0]+.38+(knots[-1]-knots[0]-6.)*length_fraction**1.17+between(-.68,.72)
    inner = np.clip((24.-base)/10., 0, 1)
    xspan = between(3.56,7.15)*(1.-.67*inner)
    xspan = np.minimum(xspan,knots[-1]-base-between(.0,1.))
    t = np.linspace(0.,1.,4)[None,:]
    x = base+xspan*t*(1.-.32*inner*(1.-t))
    root = between(-1.,1.)-.23*inner
    lean = -.41*root + inner*between(.32,1.08)+between(-.29,.29)
    body = (root+lean*t)*span(x)
    # Individual strands form small fans with a few longer guards.
    y = centre(x)+body+between(-.24,.56)*np.sin(t*np.pi)
    y += side*(.21+.36*np.sin(.13*x)) + .142*np.sin(.91*base)
    if woman:
        y += .59+.39*np.sin(2.18*base)
    else:
        y += between(-.44,.47)*(.5+.84*length_fraction)+between(-.31,.36)*t
    rays = np.column_stack(((x*side).ravel()*.001,y.ravel()*.001,np.full(x.size,.18)))
    hits = [tree.ray_cast(p,(0.,0.,-1.),.142) for p in rays]
    assert all(hit[0] is not None for hit in hits)
    index = skin[[hit[2] for hit in hits]]
    point = np.array([hit[0] for hit in hits])
    # Recover the local expression deltas on the same triangle that
    # receives each hair. Linear interpolation also works on UV seams.
    tri = raw[index,:3]
    u, v = tri[:,1]-tri[:,0], tri[:,2]-tri[:,0]
    d = point-tri[:,0]
    det = u[:,0]*v[:,1]-u[:,1]*v[:,0]
    p = (d[:,0]*v[:,1]-d[:,1]*v[:,0])/det
    q = (u[:,0]*d[:,1]-u[:,1]*d[:,0])/det
    w = np.stack((1.-p-q,p,q),axis=-1)
    assert np.isfinite(w).all() and w.min()>-.012
    def interp(field):
        return np.sum(field[index]*w[:,:,None],axis=1).reshape(count,4,3)
    normals = unit(interp(raw[:,3:6]))
    assert np.all(normals[:,:,2]>.05)
    # Sink the first ring; leave the free ends just above the skin.
    clearance = (between(.245,.53)+.16*inner)*np.sin(.81*np.pi*t)
    clearance += -.079+.29*t+between(.01,.21)*t*t
    if woman:
        clearance += .29*np.minimum(3.*t,1.)
    path = point.reshape(count,4,3) + normals*clearance[:,:,None]*.001
    across = unit(np.cross(np.gradient(path,axis=1),normals))
    width = between(.056,.109)*(1.-.32*length_fraction)*(1.-.9*t**1.46)*.001
    ribbon = path[:,:,None,:]+(width[:,:,None]*across)[:,:,None,:]*np.array([-1.,1.])[None,None,:,None]
    raw[mask,:3] = ribbon.reshape(-1,3)
    raw[mask,3:6] = normals.reshape(-1,3).repeat(2,axis=0)
    raw[mask,9] = between(.01,.99).ravel().repeat(8)
    raw.tofile(OUT/(actor+'.vertices'))
    for suffix in ('.projection','.elements','.channel3'):
        shutil.copyfile(READ/(actor+suffix),OUT/(actor+suffix))
    shift = .091 if woman else -.091
    # Just the fitted orbital region is needed in the editable study.
    strip = (raw[:,1]>.104)&(raw[:,1]<.151)&(raw[:,2]>.068)
    indices, reduced = np.unique(skin[strip[skin].any(axis=1)],return_inverse=True)
    skin_ob = mesh(actor+' • fitted face',raw[indices,:3],reduced.reshape(-1,3),(.52,.239,.137),shift)
    patches = faces[(raw[faces,8]==2).all(axis=1),::-1]-mask[0]
    hairs = mesh(actor+' • swept eyebrows',raw[mask,:3],patches,(.043,.021,.013),shift)
    for ob in (skin_ob,hairs):
        ob.shape_key_add(name='Rest')
    for k, label in enumerate(('Blink','Smile','Surprise')):
        name = actor+'.channel'+str(k)
        poses = np.fromfile(READ/name,'<f4').reshape(-1,4)
        poses[mask,:3] = interp(poses[:,:3]).reshape(-1,3).repeat(2,axis=0)
        poses.tofile(OUT/name)
        for ob,m in ((skin_ob,indices),(hairs,mask)):
            key = ob.shape_key_add(name=label)
            key.data.foreach_set('co',(raw[m,:3]+poses[m,:3]).ravel())
    print(actor,len(mask)//8,'strands',len(patches),'triangles',clearance.max(),'mm lift')


if __name__ == '__main__':
    OUT.mkdir(exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name in ['finger','singer']:
        brush(name)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'docs/graphics/sources/Brows.blend'),compress=True)
