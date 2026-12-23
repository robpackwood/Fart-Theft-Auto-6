"""Relax the folded neck strips on a welded copy of every game head.

Run after docs/portraits/sculpt.py and docs/detail/players.py. The live
skin keeps its original UV splits, index order, face projection and rig.
"""
from pathlib import Path
import sys
import bpy
import numpy as np
from scipy.sparse import csr_matrix

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'docs'/'portraits'))
from sculpt import CAST, RAW, smooth, unit, pose_normals, transport

OUT = ROOT/'.build-tools/graphics/throats'
OUT.mkdir(exist_ok=True, parents=True)


def inverted(p, tris):
    """A small convex section just beneath each ear has to face out."""
    a, b, c = p[tris].transpose(1, 0, 2)
    x, y, z = ((a+b+c)*1000./3.).T
    mask = (abs(x) > 31.) & (abs(z) < 37.) & (y > -43.) & (y < 12.)
    area = np.cross(c-a, b-a)[:, 0]*np.sign(x)
    return (mask & (area < -1.e-8)).sum()


def fit(p, tris, actions, player, woman):
    # Slide samples along the local surface to open the two folds. Keep
    # normal movement very small to preserve each performer's neck width.
    i, j = tris.ravel(), np.roll(tris, 1, axis=1).ravel()
    ring = csr_matrix((np.ones(len(i)), (i, j)), shape=(len(p),len(p)))
    ring = ring+ring.T
    ring = ring.multiply(1./np.maximum(1., np.asarray(ring.sum(axis=1)))).tocsr()
    x, y, z = p.T*1000.
    wall = smooth(-66, -42, y)*smooth(36, 13, y)*smooth(58, 36, z)
    wall *= smooth(-68, -40, z)*smooth(11, 30, abs(x))
    radial = unit(np.stack((x, y*0., z+20.), axis=1))
    def relax(coords):
        out = coords.copy()
        for _ in range(27 if player else 16):
            move = ring@out-out
            move -= .84*radial*(move*radial).sum(axis=1,keepdims=True)
            out += .49*wall[:,None]*move
        return out
    base = relax(p)
    keys = [relax(p+a)-base for a in actions]
    # Model a pair of tapered neck muscles running forward from just
    # behind the ear. Let a shallow hollow separate them from the jaw.
    x, y, z = base.T*1000.
    angle = np.arctan(abs(x),z+20.)
    along = smooth(-82,-45,y)*smooth(49,15,y)
    along *= smooth(57.,24.,z)
    ridge = angle - (1.39+.014*y-.000038*y*y+.019*np.tanh(x*.1))
    scm = np.exp(-(ridge/.239)**2)
    groove = np.exp(-((ridge-.32)/.31)**2)
    under = np.exp(-((y-5.)/16.)**2-((angle-1.08)/.42)**2)
    front = np.exp(-((y+27.)/12.)**2-(angle/.23)**2)
    rear = np.exp(-((angle-2.73)/.245)**2-((y+23.)/52.)**2)
    lift = (1.93*scm-.92*groove-1.21*under+1.54*front+.94*rear)
    if woman:lift *= .63
    radial = unit(np.stack((x,y*0.,z+20.),axis=1))
    base += radial*(.001*lift*along)[:,None]
    mask = np.maximum(wall,along)
    a, b, c = base[tris].transpose(1,0,2)
    cross = np.cross(c-a,b-a)
    n = np.zeros_like(base)
    for corner in tris.T:
        np.add.at(n,corner,cross)
    n = unit(n)
    for _ in range(3):
        n = unit(.53*n+.47*(ring@n))
    return base, n, keys, mask, ring


def check(name, write=False):
    player = name in ('finger', 'singer')
    folder = RAW.parent/'detail'/'players' if player else RAW/'sculpt'
    def load(tag, size=4, dtype='<f4'):
        return np.fromfile(folder/(name+'.'+tag),dtype).reshape(-1,size)
    v = load('vertices',10)
    skin = v[:,8]==0
    faces = load('elements',3,'<i4')
    fields = [load('channel'+str(k)) for k in range(4)]
    _, first, idx = np.unique(v[skin,:3].round(7), axis=0, return_index=True, return_inverse=True)
    ids = np.flatnonzero(skin)[first]
    p = v[ids,:3].astype(float)
    welded = np.full(len(v),-1)
    welded[skin] = idx
    tris = welded[faces[skin[faces].all(axis=1)]]
    keys = [field[ids,:3].astype(float) for field in fields[:3]]
    female = CAST['lead' if name=='finger' else name]['skin'].endswith('_female')
    base, n, actions, mask, ring = fit(p,tris,keys,player,female)
    folded = [inverted(base+a,tris) for a in [0.]+actions]
    print(name, inverted(p,tris), 'inverted ->', folded, 'max mm',
          round(1000*abs(base-p).max(),3), flush=True)
    if not write:return
    assert not any(folded), (name,folded)
    # Regenerate the channels affected by the new surface, including
    # the angular response to every expression. Keep lighting and packed
    # expression data outside the repair completely unchanged.
    influence = np.minimum(1.,mask*1.74)[:,None]
    normals = unit(n*influence+v[ids,3:6]*(1.-influence))
    active = mask > 0.
    light = np.column_stack((fields[1][ids,3],fields[2][ids,3])).astype(float)
    light[active] = transport(base,normals,tris,active)
    for _ in range(2):
        light[active] = .48*light[active]+.52*(ring@light)[active]
    sel = np.flatnonzero(skin)[active[idx]]
    local = idx[active[idx]]
    change = pose_normals(base,tris,actions)
    v[sel,:3] = base[local]
    v[sel,3:6] = normals[local]
    fields[3][sel] = change[local]
    for slot, key in enumerate(actions):
        fields[slot][sel,:3] = key[local]
    for k in range(2):
        fields[k+1][sel,3] = light[local,k]
    assert np.isfinite(fields).all() and np.isfinite(v).all()
    assert np.allclose(np.linalg.norm(v[sel,3:6],axis=1),1.,atol=.00001)
    v.tofile(OUT/(name+'.vertices'))
    faces.tofile(OUT/(name+'.elements'))
    for k, field in enumerate(fields):
        field.tofile(OUT/(name+'.channel'+str(k)))
    if player:
        load('projection').tofile(OUT/(name+'.projection'))
    # Editable comparison of the two states and the moving mandible.
    # Trim the reference to the operative region to keep the file small.
    patch = tris[active[tris].any(axis=1)]
    indices, remap = np.unique(patch.ravel(),return_inverse=True)
    tile = bpy.data.meshes.new(name)
    tile.from_pydata(p[indices].tolist(),[],remap.reshape(-1,3)[:,::-1].tolist())
    tile.update()
    obj = bpy.data.objects.new(name,tile)
    bpy.context.collection.objects.link(obj)
    k = len(bpy.data.objects)-1
    obj.location = ((k%5)*.22,(k//5)*.28,0.)
    obj.rotation_euler.x = np.pi/2.
    obj.shape_key_add(name='Original')
    def add(label,points):
        key = obj.shape_key_add(name=label,from_mix=False)
        key.data.foreach_set('co',np.ascontiguousarray(points[indices],'<f4').ravel())
        return key
    corrected = add('Neck and jaw',base)
    corrected.value = 1.
    add('Speech',base+actions[2]).relative_key = corrected
    tile.polygons.foreach_set('use_smooth',np.ones(len(patch),bool))
    bpy.context.view_layer.update()
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
    sampled = np.zeros_like(base[indices],dtype='<f4')
    evaluated.vertices.foreach_get('co',sampled.ravel())
    assert np.allclose(sampled,base[indices],atol=1.e-7)


if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    for name in list(CAST)+['finger']:
        check(name,True)
    target = ROOT/'docs/graphics/sources/Necks.blend'
    bpy.ops.wm.save_as_mainfile(filepath=str(target),compress=True)
