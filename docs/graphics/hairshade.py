"""Bake soft occlusion from the fitted hair, separate from the skin rays.

Requires the unmodified output of throats.py. Positions in metres, Y up.
The preview stores a point colour attribute for near and sky visibility.
"""
import shutil
import sys
import bpy
from mathutils.bvhtree import BVHTree
import numpy as np
from scipy.sparse import csr_matrix
import partings
from throats import ROOT, RAW, CAST, OUT as NECK, smooth, unit

OUT = ROOT/'.build-tools/graphics/hairshade'
OUT.mkdir(parents=True,exist_ok=True)


def surface(path, name):
    verts = np.fromfile(path/(name+'.vertices'),'<f4').reshape(-1,10)
    tris = np.fromfile(path/(name+'.elements'),'<i4').reshape(-1,3)
    return verts,tris


def trim(v,t,keep):
    return v[keep,:3],(np.cumsum(keep)-1)[t[keep[t].all(axis=1)]]


def comb(name,v,t):
    """Include the volume and detail layers, excluding lashes and beard."""
    label = name+'_groom'
    paths = [RAW/'sculpt',RAW/'haircuts',RAW]
    if name in ('singer','finger'):
        paths = [RAW.parent/'detail/players']
    folder = next(d for d in paths if (d/(label+'.vertices')).exists())
    fine,detail = surface(folder,label)
    if name in partings.CUTS:
        fine,detail = partings.build(name,v,t,folder,fine,detail,OUT)
    p,f = trim(v,t,v[:,8]==3)
    q,g = trim(fine,detail,np.isin(fine[:,8],[6,8,9]))
    xyz = np.vstack((p,q))
    tri = np.vstack((f,g+len(p)))
    if name=='singer':
        # Root fit and fringe overhang on the dressed silhouette. Weight
        # the loose section much less since it passes over the shoulder.
        x,y,z = xyz.copy().T
        top = smooth(.137,.229,y)
        fringe = smooth(.067,.106,z)*smooth(.098,.159,y)*smooth(.222,.187,y)
        xyz[:,1] -= .010*top
        xyz[:,0] -= .011*fringe*smooth(.070,.028,abs(x))
        xyz[:,2] += .006*fringe
        tri = tri[xyz[tri,1].max(axis=1)>-.070]
    assert len(tri)>600
    return xyz,tri


def occlusion(xyz,tri,p,n,steps):
    tree = BVHTree.FromPolygons(xyz.tolist(),tri.tolist(),all_triangles=True)
    # Sample a cosine hemisphere with a stable azimuth per *welded* vertex.
    # This also avoids drawing concentric arcs under gaps in the part.
    basis = np.tile([1.,0.,0.],(len(n),1))
    basis[np.abs(n[:,0])>.9] = [0.,0.,1.]
    u = unit(np.cross(n,basis))
    v = np.cross(n,u)
    phi = np.random.default_rng(57033).uniform(-np.pi,np.pi,len(p))
    a = u*np.cos(phi[:,None])+v*np.sin(phi[:,None])
    b = np.cross(n,a)
    origins = (p+n*.00021).tolist()
    transfer = np.zeros((len(p),2))
    total = np.zeros(len(p))
    ray = tree.ray_cast
    for k in range(steps):
        r,azimuth = np.sqrt((k+.5)/steps),k*2.399963229728653
        d = n*np.sqrt(1-r*r)+a*(r*np.sin(azimuth))+b*(r*np.cos(azimuth))
        hits = (ray(o,h,.094)[3] for o,h in zip(origins,d.tolist()))
        dist = np.fromiter((.094 if x is None else x for x in hits),float,len(n))
        sky = .36+np.maximum(d[:,1],0.)
        transfer[:,0] += smooth(.026,.0003,dist)/steps
        transfer[:,1] += smooth(.094,.009,dist)*sky
        total += sky
    transfer[:,1] /= total
    return transfer


def preview(name,index,p,f,shade):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(p.tolist(),[],f[:,::-1].tolist())
    mesh.update()
    mesh.polygons.foreach_set('use_smooth',np.ones(len(f),bool))
    attr = mesh.color_attributes.new(name='Hair contact and sky',type='FLOAT_COLOR',domain='POINT')
    attr.data.foreach_set('color',np.ascontiguousarray(np.c_[1.-shade,1.-shade.mean(axis=1),np.ones(len(p))],'<f4').ravel())
    obj = bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = ((index%5)*.23,(index//5)*.30,0.)
    obj.rotation_euler.x = np.pi/2


def bake(name,index):
    v,t = surface(NECK,name)
    all_hair,tri = comb(name,v,t)
    skin = v[:,8]==0
    verts,faces = trim(v,t,skin)
    _,first,split = np.unique(verts.round(7),axis=0,return_index=True,return_inverse=True)
    p = verts[first].astype(float)
    n = unit(v[skin,3:6][first].astype(float))
    f = split[faces]
    i = f.ravel()
    j = np.roll(f,1,axis=1).ravel()
    ring = csr_matrix((np.ones(len(i)),(i,j)),shape=(len(p),len(p)))
    ring = ring+ring.T
    ring = ring.multiply(1./np.maximum(1.,np.asarray(ring.sum(axis=1)))).tocsr()
    x,y,z = p.T
    # Avoid tracing the oral cavity, eyeballs and lower neck.
    long = name in ('singer','reporter','mayor','baker','coach')
    weight = smooth(-.058,.026,y) if long else smooth(.014,.080,y)
    weight *= 1.-smooth(-.03,.065,z)*smooth(.136,.080,y)*smooth(.077,.033,abs(x))
    active = weight>0.
    shade = np.zeros((len(p),2))
    stars = name in ('singer','finger')
    shade[active] = occlusion(all_hair,tri,p[active],n[active],96 if stars else 56)
    # Diffuse partial coverage over neighbouring samples, never through
    # the ear, across a part or between the front and back of a lock.
    for k in range(5 if stars else 3):
        shade = .49*shade+.51*(ring@shade)
    shade *= weight[:,None]
    assert np.isfinite(shade).all() and shade.max()<=1.00001 and shade.min()>=0.
    shade *= (.263,.276) if stars else (.202,.217)
    # The loose hair is translucent. Cap the darkening below the cheek.
    shade *= (.62+.38*smooth(.019,.134,y))[:,None]
    field = np.fromfile(NECK/(name+'.channel0'),'<f4').reshape(-1,4)
    field[skin,3] *= 1.-shade.sum(axis=1)[split]
    assert (field[skin,3]>.0).all() and (field[skin,3]<=1.001).all()
    for suffix in ['vertices','elements','channel1','channel2','channel3']+(['projection'] if stars else []):
        shutil.copyfile(NECK/(name+'.'+suffix),OUT/(name+'.'+suffix))
    field.tofile(OUT/(name+'.channel0'))
    preview(name,index,p,f,shade)
    forehead = (abs(x)<.044)&(z>.04)&(y>.14)&(y<.178)
    contact = shade.sum(axis=1)
    print(name,'rays',int(active.sum())*(96 if stars else 56),'shadow median/max',np.round(np.percentile(contact,[50,100]),4),'forehead',round(float(contact[forehead].mean()),4),'contacts',int((contact>.12).sum()),flush=True)
    assert (contact>.05).sum()>120


if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    for k,label in enumerate(sys.argv[1:] or list(CAST)+['finger']):
        bake(label,k)
    if len(sys.argv)==1:
        for area in bpy.context.screen.areas:
            if area.type=='VIEW_3D':
                area.spaces.active.shading.color_type='VERTEX'
        bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'docs/graphics/sources/HairShade.blend'),compress=True)
