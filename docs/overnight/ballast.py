"""Blender ballast for the elevated lines. Twenty repeats per 23 m span.
Coordinates in metres. The bake stores surface height, diffuse response and
the local tangent components of the facet normal in linear RGBA.
"""
from pathlib import Path
import bpy
from mathutils.bvhtree import BVHTree
import numpy as np
from scipy.ndimage import gaussian_filter, maximum_filter
from scipy.spatial import ConvexHull
from scipy.spatial.transform import Rotation

out=Path(__file__).resolve().parents[2]/'.build-tools/overnight/viaduct'
out.mkdir(parents=True,exist_ok=True)
tile=1.15
size=1024
rng=np.random.default_rng(221266)
stone=np.array([.241,.288,.337,.37,.405,.433,.47,.504,.56,.673])
palette=[]

def fill(count,radius,level,label):
    # Fractured material in successively coarser beds. Convex facets
    # are intentionally flat. Narrow and broad faces catch different light.
    vertices=[]
    indices=[]
    colors=[]
    for j in range(count):
        shape=rng.normal(size=(rng.integers(9,18),3))
        shape/=np.linalg.norm(shape,axis=-1)[:,None]
        shape*=rng.uniform(.78,1.15,(len(shape),1))
        scale=rng.uniform(*radius)
        shape*=np.array([1.21,.84,rng.uniform(.63,1.08)])*scale
        shape=Rotation.random(random_state=rng).apply(shape)
        hull=ConvexHull(shape)
        faces=hull.simplices.copy()
        v=shape[faces]
        orientation=np.cross(v[:,1]-v[:,0],v[:,2]-v[:,0])
        reverse=(orientation*hull.equations[:,:3]).sum(axis=1)<0
        faces[reverse]=faces[reverse,::-1]
        shape+=np.r_[rng.uniform(-tile*.5,tile*.5,2),rng.uniform(*level)]
        tint=int(np.clip(np.rint(rng.normal(4.,2.06)),0,len(stone)-1))
        copies=[shape]
        for axis in (0,1):
            offset=np.eye(3)[axis]*tile
            if shape[:,axis].max()>tile*.5:copies.extend([v-offset for v in copies])
            if shape[:,axis].min()<-tile*.5:copies.extend([v+offset for v in copies])
        for chip in copies:
            indices.extend((faces+len(vertices)).tolist())
            vertices.extend(chip.tolist())
            colors.extend([tint]*len(faces))
    mesh=bpy.data.meshes.new(label)
    mesh.from_pydata(vertices,[],indices)
    for mat in palette:mesh.materials.append(mat)
    mesh.polygons.foreach_set('material_index',np.array(colors,'i'))
    mesh.update()
    obj=bpy.data.objects.new(label,mesh)
    obj['stones']=count
    obj['repeat']=tile
    bpy.context.collection.objects.link(obj)

def scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    bpy.context.scene.unit_settings.system='METRIC'
    for i,k in enumerate(stone):
        mat=bpy.data.materials.new('Granite %02d'%i)
        mat.diffuse_color=(k**2.2,(k*.946)**2.2,(k*.906)**2.2,1)
        mat.roughness=.812
        palette.append(mat)
    fill(5310,(.009,.016),(-.006,.002),'Screenings')
    fill(1680,(.017,.029),(-.001,.014),'Broken rock')
    fill(603,(.021,.037),(.003,.019),'Track stone')
    target=out/'Track Ballast.blend'
    bpy.ops.wm.save_as_mainfile(filepath=str(target),compress=True)
    bpy.ops.wm.open_mainfile(filepath=str(target),load_ui=False)

def bake():
    vertices=[]
    faces=[]
    paint=[]
    for item in bpy.data.objects:
        if item.type!='MESH':continue
        mesh=item.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
        offset=len(vertices)
        vertices.extend([tuple(vert.co) for vert in mesh.vertices])
        for p in mesh.polygons:
            faces.append([v+offset for v in p.vertices])
            paint.append(stone[p.material_index])
    tree=BVHTree.FromPolygons(vertices,faces,all_triangles=True)
    h=np.zeros((size,size),'f')
    rgb=np.full_like(h,.244)
    normal=np.zeros((size,size,2),'f')
    axis=((np.arange(size)+.5)/size-.5)*tile
    for row,y in enumerate(axis):
        for col,x in enumerate(axis):
            p,n,i,d=tree.ray_cast((x,y,.1),(0,0,-1),.111)
            if p is not None:
                h[row,col]=p.z+.01
                rgb[row,col]=paint[i]
                normal[row,col]=[n.x,-n.y]
    # Ambient shading between rocks. Use a wrapped neighbourhood so
    # both relief and colour are continuous across the tile boundary.
    shadow=np.zeros_like(h)
    for width,weight in [(5,.19),(13,.26),(31,.24)]:
        occluded=maximum_filter(h,width,mode='wrap')-h
        shadow+=weight*np.clip(occluded/(width*tile/size),0.,1.)
    fleck=rng.normal(0,.047,h.shape)
    grade=rgb*(1.-shadow)+fleck
    data=np.dstack((h/.078,grade,normal*.5+.5))
    data=gaussian_filter(data,(.54,.54,0),mode='wrap')
    print('DATA cover',np.mean(h>0),h.min(),h.max(),data.mean(axis=(0,1)))
    assert np.isfinite(data).all() and .91<np.mean(h>0) and h.max()<.078
    np.uint8(np.clip(data,0,1)*255+.5).tofile(out/'ballast.rgba')
    print('PASS ballast')

if __name__=='__main__':
    scene()
    bake()
