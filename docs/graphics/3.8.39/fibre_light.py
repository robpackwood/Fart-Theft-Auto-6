"""Directional light transport through the player's actual comb and scalp.

The 4 coefficients store the first angular moment of light arriving at
each guide knot and its angular mean. No volume or lookup table in game.
"""
from pathlib import Path
import shutil
import sys
import bpy
sys.path.insert(0,str(Path(__file__).parent))
import sidecomb
from mathutils.bvhtree import BVHTree
import numpy as np
from scipy.sparse import csr_matrix

ROOT = Path(__file__).resolve().parents[3]
WORK = ROOT/'.build-tools'
OUT = WORK/'graphics/fibre_light'
BINS = 48


def samples(tree, knots):
    # Trace all around the cylinder. Keep the sign of the incoming light
    # so a turn carries the transmitted highlight across to the other side.
    # Shift along the ray to ignore the ribbon containing this vertex.
    moment = np.zeros((len(knots), 4), np.float64)
    for index in range(BINS):
        t = (index+.5)*2./BINS-1.
        a = index*2.399963229728653
        ray = np.array([np.sin(a)*np.sqrt(1.-t*t), t, np.cos(a)*np.sqrt(1.-t*t)])
        origin = (knots+.00029*ray).tolist()
        direction = ray.tolist()
        trace = tree.ray_cast
        travel = (trace(o, direction, .082)[3] for o in origin)
        path = np.fromiter((.082 if x is None else x for x in travel),float,len(knots))
        # Near-field masking between locks, with broader falloff from
        # the volume behind each group. Some light passes between fibres.
        transmission = .09+.61*(1.-np.exp(-path/.012))+.30*path/.082
        moment += transmission[:,None]*np.r_[ray,1.][None,:]
        if index % 12 == 11:
            print(index+1,'/',BINS,flush=True)
    moment /= BINS
    return moment


def neighbours(points, faces):
    a, b = faces.ravel(), np.roll(faces,-1,axis=1).ravel()
    weight = np.exp(-np.linalg.norm(points[a]-points[b],axis=1)*165.)
    matrix = csr_matrix((weight,(a,b)),shape=(len(points),len(points)))
    matrix = matrix+matrix.T
    return matrix.multiply(1./np.maximum(1.e-8,np.asarray(matrix.sum(axis=1)))).tocsr()


def display(label, points, faces, light, shift):
    mesh = bpy.data.meshes.new(label)
    mesh.from_pydata(points.tolist(),[],faces[:,::-1].tolist())
    mesh.update()
    ob = bpy.data.objects.new(label,mesh)
    bpy.context.scene.collection.objects.link(ob)
    ob.location.x = shift
    attr = mesh.color_attributes.new(name='Visibility and vertical bias',type='FLOAT_COLOR',domain='POINT')
    colors = np.column_stack((light[:,3]**2,np.maximum(.0,.52*light[:,3]+light[:,1]),
                              np.maximum(.0,.46*light[:,3]-light[:,1]), np.ones(len(points))))
    attr.data.foreach_set('color',colors.astype('f4').ravel())
    mat = bpy.data.materials.new(label)
    mat.use_nodes = True
    paint = mat.node_tree.nodes.new('ShaderNodeVertexColor')
    paint.layer_name = attr.name
    mat.node_tree.links.new(paint.outputs[0],mat.node_tree.nodes['Principled BSDF'].inputs[0])
    mesh.materials.append(mat)


def bake(name):
    buffers = []
    geometry, triangles, count = [], [], 0
    fitted = sidecomb.generate() if name=='finger' else None
    for label,source in [(name,fitted or WORK/'graphics/brows'),(name+'_groom',fitted or WORK/'detail/players')]:
        v = np.fromfile(source/(label+'.vertices'), '<f4').reshape(-1,10)
        t = np.fromfile(source/(label+'.elements'), '<i4').reshape(-1,3)
        mask = np.isin(v[:,8],[3,8,9])
        ids, remap = np.unique(t[mask[t].all(axis=1)],return_inverse=True)
        assert np.array_equal(ids,np.flatnonzero(mask))
        f = remap.reshape(-1,3)
        point = v[ids,:3].copy()
        buffers.append((label,source,ids,point,f))
        geometry.append(point)
        triangles.append(f+count)
        count += len(point)
        if label==name:
            skin = t[(v[t,8]==0).all(axis=1)]
            skin_ids,skin_faces = np.unique(skin,return_inverse=True)
    geometry.append(np.fromfile(WORK/('graphics/brows/'+name+'.vertices'),'<f4').reshape(-1,10)[skin_ids,:3])
    triangles.append(skin_faces.reshape(-1,3)+count)
    tree = BVHTree.FromPolygons(np.vstack(geometry).tolist(),np.vstack(triangles).tolist(),all_triangles=True)
    knots, order = np.unique(np.vstack(geometry[:-1]).round(6),axis=0,return_inverse=True)
    print(name,len(knots)*BINS,'visibility rays')
    light = samples(tree,knots)[order.ravel()]
    assert np.isfinite(light).all()
    start = 0
    for label,source,ids,point,f in buffers:
        m = light[start:start+len(ids)]
        ring = neighbours(point,f)
        for _ in range(3):
            m = m*.56+.44*(ring@m)
        if label==name:
            display(name+' • shell exposure',point,f,m,.161 if name=='singer' else -.161)
        print(label,np.percentile(m[:,3],[5,50,95]),len(ids))
        assert m[:,3].max()<=1. and m[:,3].min()>.08
        old = np.fromfile(source/(label+'.channel1'),'<f4').reshape(-1,4)
        assert not old[ids].any()
        # Quantize after filtering to keep the compressed mesh small.
        old[ids] = np.round(m*255.)/255.
        old.tofile(OUT/(label+'.channel1'))
        for suffix in ['vertices','elements','channel0','channel2']+(['channel3','projection'] if label==name else []):
            shutil.copyfile(source/(label+'.'+suffix),OUT/(label+'.'+suffix))
        start += len(ids)


if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    OUT.mkdir(exist_ok=True)
    for actor in ('finger','singer'):
        bake(actor)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'docs/graphics/sources/HairTransfer.blend'),compress=True)
