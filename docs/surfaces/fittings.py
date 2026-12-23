"""Create the editable Blender set and export evaluated, ambient-occluded props."""
from math import sin, cos, pi, tau, exp, sqrt
from pathlib import Path
from struct import pack
import bpy
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[2]
WORK = ROOT / '.build-tools' / 'surfaces'
WORK.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
materials = {}
groups = {}


def start(name):
    global group
    group = bpy.data.collections.new(name)
    scene.collection.children.link(group)
    groups[name] = group


def piece(name, coords, faces, col, tag, role=0, thickness=0., bevel=0., bevel_steps=3, rounded=False):
    # Model in the same Y-up frame as the runtime, convert to Blender Z-up.
    geo = bpy.data.meshes.new(name)
    geo.from_pydata([(x,-z,y) for x,y,z in coords], [], faces)
    geo.update()
    if not thickness:
        bm = bmesh.new()
        bm.from_mesh(geo)
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
        bm.to_mesh(geo)
        bm.free()
    for face in geo.polygons:
        face.use_smooth = rounded
    key = (col,tag,role)
    if key not in materials:
        mat = bpy.data.materials.new(('Fabric ' if role else 'Finish ')+col)
        mat.diffuse_color = tuple((v/255.)**2.2 for v in bytes.fromhex(col))+(1.,)
        mat.roughness = .26 if tag in (2,11,12) else .62
        mat.metallic = .77 if tag in (2,11) else 0.
        materials[key] = mat
    geo.materials.append(materials[key])
    obj = bpy.data.objects.new(name,geo)
    group.objects.link(obj)
    obj['colour'], obj['finish'], obj['role'] = col,tag,role
    if thickness:
        mod = obj.modifiers.new('Cloth thickness','SOLIDIFY')
        mod.thickness = thickness
        mod.offset = 0.
        mod.use_even_offset = True
    if bevel:
        mod = obj.modifiers.new('Soft edge','BEVEL')
        mod.width = bevel
        mod.segments = bevel_steps
        mod.limit_method = 'ANGLE'
        mod.angle_limit = 1.13 if thickness else .70
        mod.harden_normals = True
    if not rounded and bevel:
        obj.modifiers.new('Broad flat highlights','WEIGHTED_NORMAL')
    return obj


def grid(name,func,nu,nv,*look,**settings):
    coords=[func(i/nu,j/nv) for j in range(nv+1) for i in range(nu+1)]
    faces=[(n,n+nu+1,n+nu+2,n+1) for j in range(nv) for i in range(nu) for n in [j*(nu+1)+i]]
    return piece(name,coords,faces,*look,**settings)


def box(name,p,size,*look,tilt=0.,**settings):
    coords=[]
    for k in (-.5,.5):
        for i,j in ((-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)):
            x,y,z=i*size[0],j*size[1],k*size[2]
            coords.append((x+p[0],y*cos(tilt)-z*sin(tilt)+p[1],z*cos(tilt)+y*sin(tilt)+p[2]))
    faces=[(0,3,2,1),(4,5,6,7)]+[(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)]
    return piece(name,coords,faces,*look,**settings)


def turned(name,p,profile,n,*look,**settings):
    coords=[(p[0]+r*sin(tau*i/n),p[1]+h,p[2]+r*cos(tau*i/n)) for h,r in profile for i in range(n)]
    faces=[(a+i,a+(i+1)%n,a+(i+1)%n+n,a+n+i) for a in range(0,len(coords)-n,n) for i in range(n)]
    faces.extend([tuple(reversed(range(n))),tuple(range(len(coords)-n,len(coords)))])
    return piece(name,coords,faces,*look,**settings)


def tube(name,points,radii,n,*look):
    path = [Vector(p) for p in points]
    pts=[]
    a=Vector((0,0,1))
    for j,p in enumerate(path):
        t=(path[min(j+1,len(path)-1)]-path[max(j-1,0)]).normalized()
        if abs(a.dot(t))>.96:
            a=t.orthogonal().normalized()
        b=t.cross(a).normalized()
        a=b.cross(t).normalized()
        for i in range(n):
            pts.append(p+radii[j]*(cos(tau*i/n)*a+sin(tau*i/n)*b))
    faces=[(a+i,a+(i+1)%n,a+(i+1)%n+n,a+n+i) for a in range(0,len(pts)-n,n) for i in range(n)]
    faces.extend([tuple(reversed(range(n))),tuple(range(len(pts)-n,len(pts)))])
    piece(name,pts,faces,*look,rounded=True)


def quilt():
    start('quilt')
    # Vertical channels sink at the stitch lines. Folds get deeper where
    # the fabric leaves the mattress and hangs from a curved edge.
    def drape(u,v):
        a=2*u-1.
        x=a*.93
        z=(v-.5)*1.91
        sx=max(0.,abs(x)-.647)
        sz=max(0.,z-.686)
        x-= (1 if a>0 else -1)*sx**2/(sx+.126)
        z-=sz**2/(sz+.114)
        waves=sin(29.*a+6.*v)*.011+cos(41.*v+5.*a)*.008
        tuck=abs(sin(pi*(5*u+.073*sin(v*7.+a))))
        roll=abs(sin(pi*(6*v+.096*cos(a*5.))))
        y=.043*sqrt(tuck*roll)+.006*waves*100.
        y+=.047*exp(-((v-.101)/.052)**2)
        y-=sqrt(sx**2.96+sz**3.1)*1.58
        y+=.012*sin(14.*a+v*11.)+.008*sin(23.*v+4.*a)
        return x+waves*sx*.28,y,z+waves*sz*4.
    grid('Channel quilt',drape,68,56,'fdfcfb',16,1,thickness=.058,rounded=True)
    def fold(u,v):
        x,y,z=drape(u,.105*v+.008)
        return x,y+.038+.027*sin(pi*v),z
    grid('Turned down cuff',fold,52,7,'fff3da',16,2,thickness=.024,bevel=.008,bevel_steps=2,rounded=True)
    def runner(u,v):
        x,y,z=drape(u,.694+v*.182+.009*sin(u*7.))
        return x*1.035,y+.062+.009*sin(v*10.+u*3.),z
    grid('Wool runner',runner,42,12,'f9e5c3',16,2,thickness=.026,bevel=.008,bevel_steps=2,rounded=True)
    for h in (1/12,2/12,10/12,11/12):
        points=[runner(i/42,h) for i in range(43)]
        tube('Braided stripe',[(x,y+.017,z) for x,y,z in points],[.005]*43,7,'8d5e3e',16)


def cushion():
    start('pillow')
    def ticking(u,v):
        a,b=2*u-1,2*v-1
        rad=max(0.,(1-a*a)*(1-b*b))
        crease=sin(23*a-3*b)*cos(12*a+4*b)*abs(b)**3+.81*cos(18*b+5*a)*abs(a)**4
        y=.124*rad**.41+.021*crease-.018*a*b
        return a*(.29+.043*abs(b)**3), y, b*(.2+.04*abs(a)**3)
    grid('Down pillow',ticking,28,18,'fffefe',16,1,thickness=.066,bevel=.014,bevel_steps=2,rounded=True)
    for j in (0.,1.):
        points=[ticking(i/24,j) for i in range(25)]
        tube('Piping',points,[.004]*25,6,'fae5cb',16)


def bentwood():
    start('chair')
    # Laminated plywood wraps around the upper back and follows the seat.
    for i in [-1.,1.]:
        for j in [-1.,1.]:
            leg=[(.196*i,-.465,.187*j),(.19*i,-.42,.185*j),(.152*i,-.053,.128*j),(.148*i,-.014,.125*j)]
            tube('Tapered oak',leg,[.014,.015,.023,.023],9,'784328',4)
            tube('Brass sabot',leg[:2],[.015,.017],10,'ca9856',11)
        tube('Bent back post',[(.153*i,-.042,.117),(.155*i,.109,.185),(.18*i,.294,.232),(.193*i,.506,.228)],[.023,.023,.019,.016],10,'955737',4)
    for y,r,hue,tag,role in [(-.068,.234,'80462a',4,0),(-.032,.238,'fffefd',5,1)]:
        turned('Welted seat',(0,y,0),[(0,r-.02),(.007,r-.005),(.019,r),(.032,r-.001),(.037,r-.011),(.039,r-.047),(.043,r-.11)],28,hue,tag,role,rounded=True)
    def back(u,v):
        angle=(u-.5)*1.943
        return .29*sin(angle),.285+.211*v+.017*sin(pi*u),.26-.27*(1.-cos(angle))+.033*(v-.5)
    grid('Ply shell',back,18,4,'94552b',4,thickness=.034,bevel=.012,rounded=True)
    def insert(u,v):
        x,y,z=back(.039+u*.922,.061+.87*v)
        return x,y,z-.018-.019*sin(pi*u)*sin(pi*v)
    grid('Upholstered backrest',insert,16,6,'fffaf9',5,1,thickness=.046,bevel=.017,rounded=True)


def palm():
    start('palm')
    turned('Foot',(0,0,0),[(.0,.181),(.029,.192),(.045,.186),(.072,.186)],28,'b4935a',11,rounded=True)
    turned('Glazed ceramic',(0,.043,0),[(0,.186),(.039,.226),(.189,.284),(.358,.279),(.425,.258),(.44,.266),(.459,.262),(.46,.244),(.401,.238)],32,'fffcf6',0,1,rounded=True)
    turned('Soil',(0,.455,0),[(0,.244),(.012,.2),(.018,.113)],22,'3b281e',0,rounded=True)
    for i in range(18):
        f=i*2.39996
        d=Vector((sin(f),0,cos(f)))
        across=Vector((cos(f),0,-sin(f)))
        up=Vector((0,1,0))
        reach=.52-.016*i+.035*sin(i)
        height=.385+i*.039+.135*cos(2.18*i)
        def center(t):
            return up*(.43+height*(1.13*sin(t*1.553)-.25*t**5))+d*(.035+reach*t**1.66)
        tube('Petiole',[center(t/10) for t in range(11)],[.009-.00074*t for t in range(11)],5,'577339',0)
        def leaf(u,v):
            t=.42+v*.576
            a=u*2.-1.
            width=(.079+.029*sin(i*1.771))*sin(pi*(.037+.957*v))**.74
            flutter=sin(v*18.+f)*.021*a
            return center(t)+across*(a*width)+up*(abs(a)*width*.36+flutter+.003)-d*(a*a*width*.24)
        grid('Waxed leaf',leaf,4,10,['3d733f','649044','2e6735','3e8043','608647'][i%5],0,thickness=.0013,rounded=True)


def bake_group(group,out):
    deps=bpy.context.evaluated_depsgraph_get()
    vertices,faces=[],[]
    for obj in group.objects:
        result=obj.evaluated_get(deps)
        mesh=result.to_mesh()
        mesh.calc_loop_triangles()
        color=tuple(x/255. for x in bytes.fromhex(obj['colour']))
        indices={}
        for tri in mesh.loop_triangles:
            triangle=[]
            for i in tri.loops:
                loop=mesh.loops[i]
                vertex=mesh.vertices[loop.vertex_index]
                normal=mesh.corner_normals[i].vector.copy()
                if normal.length < .9:
                    normal=tri.normal.copy()
                key=(vertex.index,*(round(x,4) for x in normal))
                if key not in indices:
                    indices[key]=len(vertices)
                    vertices.append((vertex.co.copy(),normal,color,obj['finish'],obj['role']))
                triangle.append(indices[key])
            faces.append(tuple(triangle))
        result.to_mesh_clear()
    # Short cosine-weighted rays darken only the tiny recesses. Room
    # contact and large-scale illumination belong to the runtime.
    tree=BVHTree.FromPolygons([v[0] for v in vertices],faces,all_triangles=True)
    label=group.name.encode('ascii')
    out.write(pack('<16sII',label,len(vertices),len(faces)))
    for p,n,col,finish,role in vertices:
        tangent=n.orthogonal().normalized()
        bitangent=n.cross(tangent)
        shade=0.
        samples=24
        for i in range(samples):
            phi=i*2.39996323
            radius=sqrt((i+.5)/samples)
            ray=n*sqrt(1.-radius*radius)+radius*(tangent*cos(phi)+bitangent*sin(phi))
            hit=tree.ray_cast(p+n*.00031,ray,.275)[3]
            if hit is not None:
                shade+=exp(-hit*14.)/samples
        tint=1.-.58*shade
        out.write(pack('<6f3B2B',p.x,p.z,-p.y,n.x,n.z,-n.y,*(round(255.*x*tint) for x in col),finish,role))
    for a,b,c in faces:
        out.write(pack('<III',a,c,b))
    print(group.name,len(vertices),'vertices',len(faces),'faces')


if __name__=='__main__':
    quilt()
    cushion()
    bentwood()
    palm()
    bpy.context.view_layer.update()
    with (WORK/'fittings.mesh').open('wb') as out:
        out.write(pack('<I',len(groups)))
        for group in groups.values():
            bake_group(group,out)
    for i,collection in enumerate(groups.values()):
        for obj in collection.objects:
            obj.location.x=i*2.2
    bpy.ops.wm.save_as_mainfile(filepath=str(WORK/'fittings.blend'),compress=True)
