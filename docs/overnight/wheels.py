"""Model one handed wheel casting per Gas City chassis. Blender 4.5, metres.
The two mesh levels use the same bolt circle, lips, offset and spoke paths.
"""
from pathlib import Path
from math import cos, sin, tau, pi
import sys

root = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(root/'docs'/'detail'))
sys.path.insert(0, str(root/'docs'/'graphics'))
import wheel_finish
import parts as kit
from parts import bpy, bmesh, solid, lathe

kit.out = root/'.build-tools'/'overnight'/'wheels'
kit.out.mkdir(exist_ok=True, parents=True)

# Display name, spoke count, face finish, recess, edge polish, motif
MODELS = [
    ('City sedan',5,'a6b0c2','2b3445','e5e8ed','fork'),
    ('Grand tourer',5,'50586d','1a1d28','ced6df','split'),
    ('Vortex',10,'ba8450','614127','f6cc85','turbine'),
    ('Rust Bucket',12,'756154','40312b','a08062','steel'),
    ('Last Legs',8,'79867d','263132','a6aa9b','steel'),
    ('Whiff',5,'adb9c6','343b46','dce6eb','branch'),
    ('Wind Breaker',6,'5c636b','161c23','b7bfc7','trail'),
    ('Cirrus',7,'8d939b','333d49','e2e6e7','vane'),
    ('Lil Rip',4,'c5ccda','29303e','e3ebef','petal'),
    ('Haul Ass',8,'767777','24272a','d2d3cd','trail'),
    ('Grocery Getaway',14,'afbcc2','3b4452','e5e8e8','touring'),
]
black='11151d'
iron='414754'

def pt(d,r,tan,a):
    return d,r*cos(a)-tan*sin(a),r*sin(a)+tan*cos(a)

def blade(rows,angle,face,depth,bevel):
    # Four corners on each cross-section. Front faces have a small crown.
    verts=[]
    for rad,offset,w,x in rows:
        for side,top in ((-1,0),(1,0),(1,1),(-1,1)):
            verts.append(pt(x-depth*(1-top),rad,side*w,angle+offset))
    quads=[(0,1,2,3),(-1,-2,-3,-4)]
    quads.extend((i+j,i+(j+1)%4,i+(j+1)%4+4,i+j+4)
                 for i in range(0,len(verts)-4,4) for j in range(4))
    solid(verts,quads,face,bevel)

def brake_disk(index,low):
    # Seat the disc just inside the web to give the caliper clearance.
    # The brake track, fasteners and hat roll together with the wheel.
    sport=index in (1,2,5)
    outer=.169 if sport else .161
    if low:
        lathe([(.021,0,''),(.029,outer,iron),(.033,outer,'222632'),
               (.036,.092,'58606b'),(.039,0,'282b31')],20)
        return
    lathe([(.009,0,''),(.009,outer,iron),(.016,outer,'535965'),
           (.016,outer-.005,'1b1a20'),(.026,outer-.005,'19171b'),(.026,outer,iron),
           (.034,outer,'545561'),(.034,outer-.004,'646775'),
           (.035,outer-.005,'404553'),(.035,outer-.022,'70757e'),
           (.035,outer-.027,'646975'),(.035,.107,'717783'),(.035,.099,'4c525f'),
           (.034,.095,'555960'),(.034,.089,'292a34'),(.04,.087,'3b414e'),
           (.043,.079,'656571'),(.043,.062,'333744'),(.047,0,'242633')],48)
    for j in range(10 if sport else 8):
        a=tau*j/(10 if sport else 8)
        for k in range(4 if sport else 2):
            r=outer-.013-k*(.013 if sport else .03)
            angle=a-k*.062
            lathe([(.034,.004,''),(.036,.0036,'373843'),(.036,0,'111420')],
                  6,pt(0,r,0,angle))
        if sport:
            blade([(.104,.29,.00165,.036),(.134,.176,.0018,.036),
                   (.162,.067,.0016,.036)],a,'262b37',.002,0)
        lathe([(.042,.006,''),(.045,.005,black),(.046,0,'868c91')],
              6,pt(0,.072,0,a))

def caliper():
    kit.begin()
    # The clamp is outboard of the disc. Leave it on the steering knuckle.
    kit.box((.034,0,.162),(.058,.094,.015),'62291f',.004)
    for y in (-.036,.036):
        kit.box((.055,y,.135),(.02,.046,.061),'a51b18',.006,segments=2)
        lathe([(.058,.016,''),(.064,.017,'a51712'),(.071,.014,'db2518'),
               (.071,.005,'ce2018'),(.073,0,'82251e')],14,(0,y,.134))
        lathe([(.060,.006,''),(.066,.006,black),(.068,.005,iron),
               (.068,0,'89929d')],6,(0,y*1.27,.152))
    kit.box((.058,0,.135),(.021,.103,.048),'d72a16',.007,segments=2)
    kit.box((.070,0,.138),(.004,.04,.021),'901b19',.001)
    for y in range(-2,3):
        kit.box((.073,y*.006,.138),(.002,.0027,.014),'f9d4b3',.00055)
    kit.box((.070,0,.121),(.004,.091,.003),'451b17',.001)
    return kit.export('caliper',(0,1.65,1.10))

def casting(index,low):
    name,n,face,shadow,edge,pattern=MODELS[index]
    steel=pattern=='steel'
    deep=pattern in ('trail','steel','touring')
    rim=.178 if deep else .198
    hub=.084 if deep else .069
    bevel=0. if low else .00155
    bolts=6 if pattern=='trail' else 4 if index in (4,8) else 5
    kit.begin()
    if low:
        lathe([(-.072,.215,''),(.10,.22,iron),(.107,.212,edge),(.102,rim,face),
               (-.072,rim,shadow),(-.072,.215,shadow)],28)
    else:
        lathe([(-.076,.214,''),(-.069,.221,iron),(.087,.222,shadow),(.100,.220,face),
               (.107,.216,edge),(.108,.212,edge),(.105,.209,face),(.102,.205,shadow),
               (.103,rim+.005,edge if not deep else face),(.099,rim,face),
               (.084,rim-.002,shadow),(.071,rim+.003,shadow),(-.076,rim+.003,iron),(-.076,.214,shadow)],64)
    if index!=10:brake_disk(index,low)
    if index==10:
        # Deep dished wheel with a dark backing behind the cooling slots.
        lathe([(.036,.0,''),(.042,.174,black),(.057,.18,shadow)],32)
    if steel:
        lathe([(.061,.0,''),(.069,.125,shadow),(.079,.140,face),
               (.077,.145,edge),(.071,.149,shadow),(.060,.149,shadow),(.06,.0,iron)],36 if low else 60)
        for j in range(n):
            a=tau*j/n
            tint=shadow if index==3 and j%5==0 else face
            blade([(.137,0,.026,.073),(.153,0,.020,.069),(.17,0,.023,.08),
                   (.191,0,.036,.096)],a,tint,.008,bevel)
        if not low:
            lathe([(.080,.08,''),(.084,.088,edge),(.079,.094,shadow),
                   (.071,.105,face),(.074,.113,face)],48)
    else:
        for j in range(n):
            angle=tau*j/n
            if pattern in ('fork','split','branch','petal'):
                side=.36 if pattern=='petal' else .322 if pattern=='branch' else .232
                thick=.025 if pattern=='petal' else .017
                root_width=.044 if pattern=='petal' else .032
                split=.125 if pattern=='branch' else .108 if pattern=='fork' else .079
                blade([(.053,0,root_width,.100),(split,0,thick+.009,.112),
                       (split+.017,0,.013,.106)],angle,shadow,.019,bevel)
                for sign in (-1,1):
                    web=[(.058,sign*.145,thick-.002,.102),
                         (split,sign*.094,thick,.112),
                         (.158,sign*side*.86,thick*.77,.108),
                         (rim+.01,sign*side,thick*.94,.100)]
                    blade(web,angle,face if low else shadow,.016,bevel)
                    if not low:
                        web=[(r,o+sign*.02,w*.71,d+.003) for r,o,w,d in web]
                        blade(web,angle,edge if pattern=='petal' else face,.005,.0008)
            elif pattern=='trail':
                w=.036 if index==6 else .027
                blade([(.058,0,w,.092),(.115,0,w*.86,.104),
                       (.152,.034,w,.108),(.189,.038,w*1.32,.093)],angle,face,.016,bevel)
                if not low:
                    blade([(.093,0,w*.34,.105),(.135,.016,w*.51,.110),
                           (.169,.04,w*.58,.106)],angle,shadow,.008,.001)
                    for sign in [-1,1]:
                        blade([(.089,sign*.219,.003,.104),(.15,.026+sign*w*.79/.15,.004662,.111),
                               (.176,.036+sign*w*.79/.15,.004,.102)],angle,edge,.009,.00081)
            else:
                turn=.175 if pattern=='turbine' else .245 if pattern=='vane' else .035
                w=.032 if pattern=='vane' else .017 if pattern=='turbine' else .012
                web=[(.056,.0,w*.76,.10),(.097,turn*.56,w,.113),
                     (.15,turn*.92,w*.86,.112),(rim+.011,turn,w*.98,.099)]
                blade(web,angle,face,.018,bevel)
                if not low:
                    blade([(r,t-wt*.55/r,wt*.274,x+.003) for r,t,wt,x in web],
                          angle,edge,.005,.00092)
        if deep:
            lathe([(.093,rim-.006,''),(.099,rim-.006,shadow),(.108,rim,edge),
                   (.110,rim+.014,face),(.105,rim+.026,shadow)],28 if low else 56)
    if low:
        lathe([(.072,0,''),(.08,hub,shadow),(.108,hub-.012,face),(.112,.035,edge),(.113,0,shadow)],20)
    else:
        lathe([(.06,0,''),(.064,hub,shadow),(.094,hub,face),(.105,hub-.006,edge),
               (.108,hub-.011,face),(.111,.038,shadow),(.116,.033,face),
               (.117,.029,edge),(.115,.026,black),(.116,0,shadow)],44)
        # A mirrored pair of raised chevrons stamped into the cap.
        for a in [-1.,1.]:
            blade([(.001,0,.013,.117),(.013,.49*a,.006,.12)],pi*a*.5,edge,.004,0.)
        for j in range(bolts):
            a=(j+.5)*tau/bolts
            pt0=pt(0,.058 if deep else .049,0,a)
            lathe([(.107,0,''),(.111,.013,black),(.112,.011,shadow),
                   (.111,.008,black),(.119,.008,iron),(.121,.006,edge),(.121,0,face)],6,pt0)
        if pattern in ('trail','turbine','fork'):
            for j in range(n*3):
                a=tau*j/(n*3)
                lathe([(.104,.004,''),(.111,.004,black),(.112,.003,edge),
                       (.112,0,iron)],6,pt(0,.192 if deep else .21,0,a))
        lathe([(.079,.005,''),(.113,.005,black),(.115,.004,edge),
               (.123,.004,shadow),(.123,0,black)],8,pt(0,rim-.004,0,pi*.09))
    # Split normals on the machined creases, smooth around the barrel.
    m=kit.mesh
    m.normal_update()
    for f in m.faces:f.smooth=True
    for e in m.edges:
        if e.is_manifold and e.calc_face_angle()>.521:e.smooth=False
    label=f'wheel{index:02d}'+('_mid' if low else '')
    obj=kit.export(label,(0,(index%4)*.55,(index//4)*.55))
    obj.name=f'{index:02d}  {name}  '+('Street' if low else 'Close')
    obj['model']=index
    obj['construction']=pattern
    obj.hide_render=low
    obj.hide_set(low)
    return obj

for index in range(len(MODELS)):
    for low in (False,True):casting(index,low)
caliper().name="Brake saddle"
for i in range(len(MODELS)):
    for level in ('','_mid'):
        wheel_finish.bake(kit.out/f'wheel{i:02d}{level}.tri')
wheel_finish.bake(kit.out/'caliper.tri')
for m in kit.colors.values():
    m.metallic=.8
    m.roughness=.265 if max(m.diffuse_color[:3])>.5 else .41
bpy.ops.wm.save_as_mainfile(filepath=str(kit.out/'Wheels.blend'),compress=True)
