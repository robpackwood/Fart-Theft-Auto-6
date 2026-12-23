"""Blender kit. Model in chassis coordinates, metres. Pack one indexed surface per assembly."""
from pathlib import Path
import math
import bpy
import bmesh
import numpy as np
from mathutils import Vector
from math import sin, cos, tau, pi

out = Path(__file__).resolve().parents[2]/'.build-tools'/'detail'/'parts'
out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
colors={}


def rgb(hexcode):
    return tuple(int(hexcode[i:i+2],16)/255 for i in (0,2,4))


def tint(color):
    if color not in colors:
        mat = bpy.data.materials.new('Finish '+color)
        mat.diffuse_color = tuple(pow(v,2.2) for v in rgb(color))+(1.,)
        mat.roughness = .31
        colors[color]=mat
    return list(colors).index(color)


def begin():
    global mesh
    mesh=bmesh.new()


def v3(at):
    return mesh.verts.new((at[0],-at[2],at[1]))


def solid(vertices,faces,color,radius=0.,segments=1):
    points=[v3(v) for v in vertices]
    for f in faces:
        face=mesh.faces.new([points[i] for i in f])
        face.material_index=tint(color)
    if radius:
        edges={e for v in points for e in v.link_edges}
        # A new bevel face can otherwise inherit slot zero from an unrelated
        # fitting in this batch, including its glow or surface material.
        bmesh.ops.bevel(mesh,geom=list(edges),offset=radius,segments=segments,
                        affect='EDGES',material=tint(color),clamp_overlap=True)


def box(at,size,color,r=0.,angle=0.,segments=1):
    corners=[]
    for x,y,z in [(a*size[0]/2,b*size[1]/2,c*size[2]/2) for c in (-1,1)
                  for a,b in [(-1,-1),(1,-1),(1,1),(-1,1)]]:
        corners.append((at[0]+x*cos(angle)-y*sin(angle),at[1]+x*sin(angle)+y*cos(angle),at[2]+z))
    solid(corners,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],color,r,segments)


def lathe(profile,segments,center=(0.,0.,0.),axis='x'):
    # Parallel circles, in travelling order. Each ring names the finish
    # between it and the previous ring. Skip the caps on hollow parts.
    last=None
    for depth,r,color in profile:
        def point(a):
            xyz = (depth,r*cos(a),r*sin(a)) if axis=='x' else (r*cos(a),r*sin(a),depth)
            return v3(Vector(center)+Vector(xyz))
        ring=[point(tau*i/segments) for i in range(segments)] if r>0 else [point(0)]*segments
        if last:
            for i in range(segments):
                face=mesh.faces.new(list(dict.fromkeys([last[i-1],last[i],ring[i],ring[i-1]])))
                face.material_index=tint(color)
        last=ring


def export(name,offset=(0,0,0),axes=None):
    bmesh.ops.recalc_face_normals(mesh,faces=list(mesh.faces))
    mesh.normal_update()
    # Open pressings need a known outside. Closed fittings continue
    # to use the volume orientation computed by Blender.
    if axes:
        for face,direction in axes.items():
            if face.is_valid and face.normal.dot(direction)<0:
                face.normal_flip()
        mesh.normal_update()
    data=bpy.data.meshes.new(name)
    for mat in colors.values(): data.materials.append(mat)
    mesh.to_mesh(data)
    obj=bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(obj)
    obj.location=offset
    data.update()
    data.calc_loop_triangles()
    palette=list(colors)
    # Preserve split normals at chamfers. Godot front faces run clockwise.
    points=[]
    for tri in data.loop_triangles:
        paint=rgb(palette[tri.material_index])
        for k in reversed(tri.loops[:]):
            x,y,z=data.vertices[data.loops[k].vertex_index].co
            i,j,l=data.corner_normals[k].vector
            points.append((x,z,-y,i,l,-j,*paint))
    raw=np.array(points,dtype='<f4')
    assert len(points) and np.isfinite(raw).all()
    raw.tofile(out/(name+'.tri'))
    print(name,len(points)//3,'triangles')
    mesh.free()
    return obj


def wheel():
    begin()
    dark,shadow,chrome,metal,bright = '192031','0c1119','ccd2d5','545f71','98a1ab'
    # The turned lip wraps over a dark barrel. Leave room behind the
    # Y-spokes for the existing caliper and independently rotating disc.
    lathe([(-.08,.219,''),(.081,.22,dark),(.1,.217,metal),(.106,.213,chrome),
           (.106,.206,bright),(.102,.202,chrome),(.09,.197,dark),(-.08,.196,metal),
           (-.08,.219,dark)],48)
    lathe([(.07,0,''),(.07,.063,dark),(.097,.078,metal),(.106,.069,bright),
           (.112,.041,metal),(.116,.033,chrome),(.117,.028,dark),(.117,0,shadow)],32)
    for i in range(5):
        phi=i*tau/5
        for side in (-1,1):
            # Each spoke twists from the hub into the rim with a recessed
            # dark web and a raised machined face.
            for layer,c in enumerate([dark,bright]):
                vertices=[]
                for rad,sweep,half,deep in [(.058,.045,.013,.102),(.118,.124,.010,.109),(.207,.314,.009,.097)]:
                    a=phi+side*sweep
                    for rise,edge in [(0,-1),(0,1),(1,1),(1,-1)]:
                        d=deep + (.006 if layer else 0) - (.009 if layer else .025)*(1-rise)
                        w=edge*(half-(.004 if layer else 0))
                        vertices.append((d,rad*cos(a)-w*sin(a),rad*sin(a)+w*cos(a)))
                walls=[(i+j,i+(j+1)%4,i+(j+1)%4+4,i+j+4) for i in (0,4) for j in range(4)]
                solid(vertices,[(0,1,2,3),(11,10,9,8)]+walls,c,.00145)
        a=phi+pi/5
        lathe([(.106,0,''),(.106,.012,dark),(.111,.012,shadow),(.111,.008,shadow),
               (.116,.008,metal),(.118,.006,chrome),(.118,0,bright)],6,(0,.051*cos(a),.051*sin(a)))
    lathe([(.117,.022,''),(.119,.022,metal),(.119,.019,bright),(.117,.019,metal)],22)
    # Countersunk fasteners around the flange and a pressure valve.
    for i in range(20):
        a=(i+.5)*tau/20
        p=(0,.21*cos(a),.21*sin(a))
        lathe([(.105,.0038,''),(.107,.0038,dark),(.107,.0026,shadow),
               (.109,.0026,bright),(.109,0,metal)],6,p)
    lathe([(.075,.005,''),(.112,.005,shadow),(.113,.004,chrome),
           (.121,.004,dark),(.122,0,metal)],10,(0,.163,.102))
    export('alloy')


def interior():
    begin()
    ink='151c25'
    steel='839097'
    # Centre stack under the mirror. The surround stands proud of the
    # instrument panel. Driver, passenger, mirror and wheel remain live.
    box((0,.53,-1.013),(1.573,.55,.069),'10141b',.024)
    box((0,.36,-.46),(1.54,.047,1.138),'191922',.016)
    box((0,.697,-.99),(1.51,.185,.15),'252934',.027,segments=2)
    box((0,.763,-.911),(1.486,.011,.008),'8c8684',.003)
    for s in (-1,1):
        box((.742*s,.554,-.825),(.068,.371,.4),ink,.022)
        box((.684*s,.843,-.909),(.126,.072,.026),'050914',.01)
        for i in [-1,0,1]:
            box((.684*s,.843+.015*i,-.893),(.11,.004,.009),steel)
    for x in [-.512,-.346]:
        lathe([(-.94,0,''),(-.94,.081,ink),(-.89,.081,ink),(-.883,.075,steel),
               (-.883,.069,'bbc1c5'),(-.882,0,'0f1829')],28,(x,.849,0),'z')
        for i in range(13):
            a=.8*pi-i*.16*pi
            box((x+.057*cos(a),.849+.057*sin(a),-.879),(.01,.003,.003),
                'c0e5ef' if i<10 else 'df5121',angle=a)
        box((x-.016,.86,-.875),(.06,.004,.004),'ff7644',angle=-.52)
    box((0,.781,-.943),(.374,.285,.112),ink,.023,segments=2)
    box((0,.831,-.881),(.344,.154,.014),steel,.006)
    box((0,.831,-.871),(.339,.149,.014),'0c1017',.005)
    box((0,.831,-.862),(.293,.118,.007),'173447')
    for i in range(7):
        box((-.094+i*.032,.831,-.857),(.002,.109,.003),'355263')
    for i in [-1,0,1]:
        box((0,.83+i*.028,-.857),(.288,.002,.003),'426979')
    box((-.046,.831,-.854),(.17,.005,.004),'36dbd7',angle=.27)
    box((.086,.853,-.854),(.102,.005,.004),'36dbd7')
    box((-.055,.818,-.851),(.012,.012,.005),'ffad46',angle=.785)
    for side in (-1,1):
        box((.079*side,.713,-.881),(.124,.05,.026),'050914',.005)
        for i in [-1,0,1]:
            box((.079*side,.713+.012*i,-.866),(.118,.003,.007),steel)
        lathe([(-.883,0,''),(-.883,.028,ink),(-.858,.028,steel),(-.851,.024,'bdc3c6'),
               (-.851,0,ink)],16,(side*.096,.644,0),'z')
        box((side*.096,.659,-.849),(.004,.01,.004),'db9a59')
        # Front seat backs, seam piping and the headrest supports.
        for j in [-1,1]:
            box((side*.434+j*.075,1.035,-.278),(.015,.116,.015),steel,.003)
        box((side*.434,.781,-.167),(.247,.17,.027),'302224',.013,segments=2)
        box((side*.434,.86,-.148),(.235,.012,.008),'825e43',.003)
    box((0,.713,-.861),(.024,.016,.016),'aa321d',.003)
    # Hooded vents and a continuous return across the passenger side.
    for s in (-1,1):
        box((s*.684,.914,-.947),(.16,.013,.11),ink,.005)
        box((s*.475,.779,-.902),(.543,.012,.017),'98704f',.003)
        box((s*.434,.659,-.895),(.47,.013,.032),'101017')
        # Wrap the front seatback pocket with a bound edge and stitching.
        box((s*.434,.776,-.141),(.247,.159,.023),'362521',.011,segments=2)
        for i in range(22):
            box((s*.434-.106+i*.0101,.844,-.129),(.0054,.0016,.0015),'bd9164')
        box((s*.434,.858,-.137),(.237,.011,.017),'513932',.003)
        for j in (-1,1):
            box((s*.434+j*.075,1.052,-.279),(.042,.017,.039),'181821',.006)
    box((.453,.699,-.903),(.097,.041,.025),ink,.009)
    box((.453,.705,-.885),(.084,.009,.013),steel,.003)
    # Recess the LCD between two banks of switches. The palette carries
    # the backlight masks so all trim can remain one indexed surface.
    for i in range(5):
        for side in (-1,1):
            box((side*.16,.878-i*.023,-.858),(.019,.016,.011),ink,.002)
            box((side*.16,.878-i*.023,-.851),(.009,.002,.002),'9addef')
    for i in range(6):
        box((-.057+i*.023,.637,-.885),(.02,.03,.021),ink,.004)
        box((-.057+i*.023,.64,-.873),(.011,.005,.004),'94bfc7' if i!=4 else 'f4a045')
    for x in [-.512,-.346]:
        for i in range(24):
            a=(.76-i*.08)*pi
            box((x+.063*cos(a),.849+.063*sin(a),-.878),(.004,.0014,.002),'adcdd8',angle=a)
        lathe([(-.88,.011,''),(-.87,.011,ink),(-.866,.009,steel),(-.866,0,ink)],12,(x,.849,0),'z')
    # Street grid, side roads and GPS route turns in the existing display.
    for i in range(6):
        box((.036+i*.016,.807+i*.006,-.854),(.012,.009,.003),'276072')
    box((.099,.841,-.852),(.024,.004,.003),'36dbd7',angle=-1.07)
    box((.127,.827,-.852),(.048,.004,.003),'36dbd7',angle=-.14)
    box((-.119,.797,-.851),(.026,.014,.003),'429987')
    box((-.096,.805,-.851),(.033,.009,.003),'429987',angle=.51)
    export('console',(0,-1.4,0))


if __name__ == '__main__':
    wheel()
    interior()
    bpy.ops.wm.save_as_mainfile(filepath=str(out/'Garage.blend'),compress=True)
