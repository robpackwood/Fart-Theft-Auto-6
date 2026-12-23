"""Two ranges of street lantern for Gas City. +Z projects over the street.

Use the original lens datum and camera bounds in town. The expressway
standard has its own height and tilt with a longer cantilever. Each level
shares a footprint and silhouette with its more detailed counterpart.
"""
from math import cos,sin,tau,pi
import bpy,bmesh
import offices as site
from offices import kit,begin,box,cylinder,post,solid,v3,tint,root

out=site.out=kit.out=root/'.build-tools/overnight/streetlights'
out.mkdir(exist_ok=True,parents=True)
site.label=''
site.floors=0
site.bays=0
site.crown=-1
SHAFT='304148'
FLUTE='28333b'
PLINTH='253237'
SEAL='1e2428'
GASKET='181f23'
NICKEL='9fa69e'
SLATE='647379'
ALLOY='9b9d94'
BRASS='ae8652'
RECESS='584331'
GLASS='f6dfb8'
site.labels.update({SHAFT:0,FLUTE:0,PLINTH:0,SEAL:1,GASKET:1,SLATE:2,
                    ALLOY:2,NICKEL:2,BRASS:3,RECESS:3,GLASS:4})

def revolve(y,z,steps,profile):
    # Each section is height, lateral radius, length, forward offset, then
    # finish. An offset near the crown gives the reflector a rounded nose.
    last=None
    for h,w,d,a,paint in profile:
        ring=[v3((w*cos(j*tau/steps),y+h,z+a+d*sin(j*tau/steps))) for j in range(steps)] if w else [v3((0.,y+h,a+z))]*steps
        if last:
            for i in range(steps):
                corners=list(dict.fromkeys((last[i-1],last[i],ring[i],ring[i-1])))
                kit.mesh.faces.new(corners).material_index=tint(paint)
        last=ring

def tube(path,n,hue):
    # Miter the sections of the bowed outreach about a common tangent.
    points=[]
    faces=[tuple(reversed(range(n)))]
    for i,(y,z,r) in enumerate(path):
        q=path[max(0,i-1)]
        p=path[min(i+1,len(path)-1)]
        dy=p[0]-q[0]
        dz=p[1]-q[1]
        length=(dy*dy+dz*dz)**.5
        for j in range(n):
            a=tau*j/n
            points.append((r*cos(a),y-dz*r*sin(a)/length,z+dy*r*sin(a)/length))
            if i:
                v=i*n+j
                u=i*n+(j+1)%n
                faces.append((v-n,u-n,u,v))
    faces.append(tuple(range(len(points)-n,len(points))))
    solid(points,faces,hue)

def socket(high):
    # The casting sits just through the flagstone. On the highway the
    # bottom is deeper so the four anchor pads also cover the crossfall.
    origin=-.065 if high else .142
    h=.22 if high else .376
    if lod==0:
        cylinder(0,0,0,[(origin,.147,''),(h,.085,PLINTH),(h+.14,.068,SHAFT)],6)
        return
    box((0,(h+origin)*.5-.055,0),(.306,h-origin-.11,.306),PLINTH,.019 if lod==2 else 0.)
    cylinder(0,h,0,[(-.114,0,''),(-.114,.134,PLINTH),(-.088,.131,SHAFT),(-.08,.119,BRASS),
           (-.042,.106,PLINTH),(.127,.089,SHAFT),(.135,.091,FLUTE),(.149,.089,BRASS),
           (.175,.069,PLINTH),(.203,.061,SHAFT)],18 if lod==2 else 8)
    if lod==1:return
    for k in range(14):
        a=k*tau/14
        post((.104*cos(a),h-.04,.104*sin(a)),(.088*cos(a),h+.128,.088*sin(a)),.0059,FLUTE,5)
    for x in (-.112,.112):
        for z in (-.112,.112):
            cylinder(x,h,z,[(-.112,.026,''),(-.104,.026,SEAL),(-.104,.019,NICKEL),
                 (-.083,.019,SLATE),(-.083,.012,NICKEL),(-.078,.012,RECESS),(-.078,0,SLATE)],6)

def pole(high):
    upper=4.89 if high else 3.106
    lower=.327 if high else .49
    paint=SLATE if high else SHAFT
    cylinder(0,0,0,[(lower,.063,''),(upper,.044,paint)],[6,10,20][lod])
    if not lod:return
    collar=upper-.136
    cylinder(0,collar,0,[(-.098,.044,''),(-.06,.065,PLINTH),(-.03,.065,BRASS),
                       (-.023,.056,FLUTE),(.123,.054,paint),(.139,.044,NICKEL)],14 if lod==2 else 8)
    if lod==1:return
    # Inset service cover, two hex keys, steel number tag and a rain lip.
    y=1.17 if high else 1.252
    box((0,y,.056),(.081,.318,.017),GASKET,.007)
    box((0,y,.066),(.075,.31,.012),paint,.005)
    for h in (y-.13,y+.13):
        kit.lathe([(.071,.007,''),(.076,.007,SLATE),(.076,.003,NICKEL),(.074,.003,SEAL),(.074,0,SEAL)],6,(0,h,0),'z')
    box((0,y+.04,.072),(.061,.05,.003),NICKEL,.001)
    for k in range(4):
        box((-.004,y+.023+.009*k,.074),(.046-.006*(k%2),.004,.001),SEAL)
    for k in range(3):
        box((0,y-.089+.014*k,.071),(.05,.007,.006),FLUTE)
        box((0,y-.086+.014*k,.074),(.055,.004,.007),SLATE)
    for x in (-.05,.05):
        post((x,upper-.206,0),(x,upper+.033,.0),.009,PLINTH)

def downtown():
    socket(False)
    pole(False)
    path=[(3.055,0,.044),(3.159,.012,.044),(3.217,.043,.042),
          (3.257,.089,.041),(3.276,.149,.041),(3.279,.257,.038),(3.257,.662,.036)]
    tube(path if lod==2 else [path[j] for j in (0,2,4,6)],[4,8,14][lod],SHAFT)
    if lod==0:
        revolve(3.15,.84,7,[(.022,0,0,0,''),(.022,.194,.277,0,SEAL),(.165,.171,.239,0,SHAFT),(.193,0,0,0,SHAFT)])
        return
    # Restrained Art Deco stepped cap with a polished reveal and cast ribs.
    outline=[(.013,0,0,0,''),(.013,.172,.231,0,GASKET),(.022,.195,.263,0,PLINTH),
             (.039,.195,.263,0,BRASS),(.048,.187,.257,0,PLINTH),(.09,.183,.252,0,SHAFT),
             (.134,.158,.224,-.01,SHAFT),(.148,.154,.223,-.01,FLUTE),(.169,.113,.157,-.012,PLINTH),
             (.175,0,0,-.012,SHAFT)]
    revolve(3.15,.84,32 if lod==2 else 12,outline if lod==2 else [outline[j] for j in (0,2,3,5,8,9)])
    if lod==1:return
    # A curved supporting stay joins underneath the casting.
    tube([(2.925,.034,.014),(3.026,.087,.014),(3.089,.135,.013),
          (3.148,.215,.012),(3.213,.375,.011),(3.237,.476,.012)],8,BRASS)
    for z,y in [(.195,3.277),(.534,3.264),(.578,3.262)]:
        post((0,y,z-.013),(0,y,z+.013),.044,BRASS if z<.57 else SHAFT,14)
    for k in range(11):
        y=.084 if k==5 else .069
        z=.84+.023*(k-5)
        box((0,3.303+y*.26,z),(.147-.0025*(k-5)**2,y*.55,.009),FLUTE)
    for s in [-1,1]:
        box((.184*s,3.204,.853),(.025,.042,.071),SEAL,.006)
        box((.193*s,3.205,.854),(.012,.039,.052),NICKEL,.003)
        post((.2*s,3.205,.854),(.204*s,3.205,.854),.008,FLUTE,6)

def town_glass():
    # Local origin is on the original circuit node at (0, 3.15, .84).
    profile=[(-.027,0,0,0,''),(-.027,.115,.161,0,GLASS),(-.022,.135,.182,0,GLASS),
        (-.011,.15,.209,0,GLASS),(.014,.161,.221,0,GLASS),(.026,.161,.221,0,GLASS),(.026,0,0,0,GLASS)]
    ids=[[0,3,5,6],[0,2,3,4,6],list(range(7))][lod]
    revolve(0,0,[6,12,32][lod],[profile[i] for i in ids])

def highway():
    socket(True)
    pole(True)
    path=[(4.819,0,.047),(4.938,.036,.047),(5.026,.133,.045),(5.118,.342,.043),
          (5.241,.778,.039),(5.309,1.172,.035),(5.335,1.593,.034)]
    if lod<2:path=[path[j] for j in ([0,3,6] if lod==0 else [0,2,3,4,6])]
    tube(path,[4,7,12][lod],SHAFT)
    if lod:
        tube([(4.533,.028,.027),(4.938,.563,.02),(5.279,1.153,.016)],6,SLATE)
    if lod==2:
        for z,y in [(.577,5.185),(1.323,5.32),(1.403,5.325)]:
            post((0,y-.004,z-.022),(0,y+.004,z+.022),.046,SLATE,12)
        for y in [4.477,4.556]:
            cylinder(0,y,0,[(-.014,.047,''),(-.013,.056,SHAFT),(.013,.056,NICKEL),(.014,.046,SHAFT)],14)
    # Cast aluminium cobra head. The dome is offset toward the pole, with
    # the underside of the prismatic glass slightly proud of the door.
    profile=[(-.067,0,0,.082,''),(-.062,.121,.261,.077,GLASS),(-.037,.163,.351,.067,GLASS),
             (.004,.189,.409,.067,GLASS),(.054,.194,.431,.055,GLASS),(.055,.223,.517,0,SEAL),
             (.081,.236,.541,0,SHAFT),(.097,.234,.552,0,SLATE),(.103,.231,.552,0,GASKET),
             (.137,.221,.549,-.006,ALLOY),(.191,.2,.473,-.058,ALLOY),(.242,.137,.318,-.109,SLATE),
             (.253,0,0,-.113,SLATE)]
    ids=[[0,4,6,10,12],[0,2,4,6,8,10,12],list(range(13))][lod]
    revolve(5.183,1.936,[7,14,36][lod],[profile[k] for k in ids])
    if lod<2:return
    box((0,5.347,2.462),(.103,.063,.043),SLATE,.009)
    box((0,5.32,2.481),(.079,.057,.021),SHAFT,.006)
    for s in [-1,1]:
        post((.194*s,5.256,1.808),(.194*s,5.347,1.808),.027,PLINTH,10)
        post((.202*s,5.305,1.861),(.202*s,5.305,1.731),.025,SLATE,10)
        post((.202*s,5.305,1.867),(.202*s,5.305,1.725),.009,NICKEL,8)
    for j in range(14):
        z=1.731+.036*j
        w=.204-.0016*(j-5)**2
        box((0,5.419-.00068*(j-3)**2,z),(w,.093,.016),SLATE)
    cylinder(0,5.421,1.632,[(0,.048,''),(.021,.048,SHAFT),(.023,.036,FLUTE),
             (.052,.036,NICKEL),(.057,.043,FLUTE),(.063,.043,FLUTE),(.063,0,PLINTH)],14)

def dress_castings():
    # Smooth curved sweeps only. The housing reveals, machined flats,
    # bolt heads and ribs must keep split normals at hard corners.
    if not lod:return
    mesh=kit.mesh
    bmesh.ops.recalc_face_normals(mesh,faces=list(mesh.faces))
    mesh.normal_update()
    for face in mesh.faces:
        face.smooth=len(face.verts)<=4
    for edge in mesh.edges:
        faces=edge.link_faces
        edge.smooth=(len(faces)==2 and faces[0].material_index==faces[1].material_index
                     and edge.calc_face_angle(1.1)<.728)

for lod in range(3):
    site.detail=lod
    for name,make,offset in [('Downtown',downtown,(0,0,0)),('Glass',town_glass,(0,-.84,3.15)),
                             ('Highway',highway,(1.91,0,0))]:
        begin()
        make()
        dress_castings()
        model=site.emit(name,offset)
        for key in ['storeys','bays','roof_profile']:del model[key]
        model['street']=name
file=out/'Street Lighting.blend'
bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False)
assert sum(o.type=='MESH' for o in bpy.data.objects)==9
assert all(len(bpy.data.objects[name+'2'].data.polygons)>60 for name in ('Downtown','Glass','Highway'))
print('PASS street lighting')
