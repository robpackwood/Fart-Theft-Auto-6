"""Dual-face junction lantern, pedestrian display and curved light arm.

All moving light functions are on the always-visible instanced surface.
The close overlays share two small local meshes, one per pole orientation.
"""
from math import cos,sin,tau,pi,sqrt
import bpy,bmesh
from mathutils import Vector,Matrix
from mathutils.bvhtree import BVHTree
import numpy as np
from offices import root,kit,cylinder,post,box,begin,solid

work=kit.out=root/'.build-tools/overnight/signals'
work.mkdir(exist_ok=True,parents=True)
PAINT='455054'
RIM='848689'
EDGE='bbbaad'
IRON='343739'
COAT='24292e'
TRIM='c59038'
HOOD='181e22'
SEAL='13181c'
BRONZE='907749'
LAMP='ffdc95'
FOOT='a0acb5'
BOARD='12171b'
LED=['38ef93','ffae2d','ff3028']
TAGS={**{d:k+1 for k,d in enumerate(LED)},FOOT:4,LAMP:5,BOARD:6,
      RIM:7,EDGE:7,BRONZE:7,TRIM:8,SEAL:9}

def turn(yaw,fn,*args):
    first=len(kit.mesh.verts)
    fn(*args)
    kit.mesh.verts.ensure_lookup_table()
    bmesh.ops.rotate(kit.mesh,cent=(0.,0.,0.),matrix=Matrix.Rotation(yaw,3,'Z'),
                     verts=list(kit.mesh.verts)[first:])

def panel(x,y,z,w,h,d,r,hue):
    # Chamfered cast plate facing +Z.
    a=w*.5
    b=h*.5
    outline=[(-a+r,-b),(a-r,-b),(a,-b+r),(a,b-r),
             (a-r,b),(-a+r,b),(-a,b-r),(-a,-b+r)]
    points=[(x+u,y+v,z+s*d*.5) for s in (-1,1) for u,v in outline]
    solid(points,[tuple(reversed(range(8))),tuple(range(8,16))]+
          [(j,(j+1)%8,(j+1)%8+8,j+8) for j in range(8)],hue)

def horizontal(x,y,z,w,h,d,r,hue):
    a=w*.5
    b=d*.5
    outline=[(-a+r,-b),(a-r,-b),(a,-b+r),(a,b-r),
             (a-r,b),(-a+r,b),(-a,b-r),(-a,-b+r)]
    points=[(x+u,y+s*h*.5,z+v) for s in (-1,1) for u,v in outline]
    solid(points,[tuple(reversed(range(8))),tuple(range(8,16))]+
          [(j,(j+1)%8,(j+1)%8+8,j+8) for j in range(8)],hue)

def footing(axis):
    sign=1 if axis==0 else -1
    if not close:
        horizontal(0,.169,0,.307,.038,.307,.047,IRON)
        cylinder(0,0,0,[(.182,0,''),(.182,.118,COAT),(.218,.116,IRON),(.265,.096,PAINT),
                 (.396,.079,PAINT),(.419,.058,RIM),(2.426,.047,PAINT)],12)
        horizontal(.252*sign,.17,0,.225,.033,.227,.021,IRON)
        box((.252*sign,.187,0),(.184,.006,.189),FOOT)
        return
    for x in (-.101,.101):
        for z in (-.101,.101):
            cylinder(x,0,z,[(.188,.022,''),(.192,.022,RIM),(.192,.016,IRON),
                (.211,.016,EDGE),(.211,.01,RIM),(.217,.01,IRON),(.217,0,RIM)],6)
    for y,r,hue in [(.208,.118,PAINT),(.222,.115,RIM),(.401,.081,IRON),(.421,.066,RIM),
                     (1.761,.064,IRON),(2.263,.057,IRON),(2.355,.063,RIM)]:
        cylinder(0,y,0,[(-.008,r-.01,''),(-.006,r,hue),(.009,r,hue),(.012,r-.01,hue)],16)
    for j in range(12):
        a=j*tau/12
        post((.098*cos(a),.253,.098*sin(a)),(.079*cos(a),.391,.079*sin(a)),.005,RIM,5)
    for x in (-1,1):
        for z in (-1,1):
            cylinder(.252*sign+.097*x,.187,.094*z,[(0,.006,''),(.002,.006,EDGE),(.002,0,EDGE)],6)
    # Rain guard and access plate on the service side of the tapered pole.
    panel(0,.799,-.054,.081,.272,.014,.017,COAT)
    panel(0,.799,-.064,.074,.261,.009,.012,PAINT)
    for y in (.691,.906):
        kit.lathe([(-.071,0,''),(-.071,.006,RIM),(-.068,.006,RIM)],6,(0,y,0),'z')

def lantern():
    if not close:
        panel(0,2.77,.096,.316,.791,.032,.035,TRIM)
        panel(0,2.77,.113,.285,.759,.014,.031,COAT)
    else:
        for y in (2.648,2.892):
            box((0,y,.121),(.278,.005,.004),IRON)
        for y in (2.418,2.656,2.891,3.127):
            for x in (-.125,.125):
                kit.lathe([(.118,.006,''),(.126,.006,EDGE),(.126,0,RIM)],6,(x,y,0),'z')
        for y in (2.5,2.76,3.022):
            cylinder(-.146,y,.103,[(-.035,0,''),(-.035,.011,IRON),
                     (.035,.011,RIM),(.035,0,IRON)],8)
            panel(.148,y,.104,.022,.049,.027,.004,IRON)
    for j in range(3):
        y=2.53+j*.24
        if not close:
            # The flat face has a radial UV chart. Reserve live channels
            # 1–3 for these faces alone, on both sides of each casting.
            box((0,y,.123),(.204,.204,.004),LED[j])
            hood(y,10,False)
        else:
            kit.lathe([(.12,.103,''),(.135,.103,HOOD),(.14,.099,RIM),
                       (.141,.094,IRON),(.139,.092,EDGE),(.123,.092,SEAL),
                       (.123,.103,SEAL)],24,(0,y,0),'z')
            hood(y,20,True)

def hood(y,steps,lip):
    # Pressed semicircular visor with a sloping cut and rolled edge.
    coords=[]
    for k in range(steps+1):
        angle=pi*(-.145+1.29*k/steps)
        x,h=cos(angle),sin(angle)
        reach=.071+.05*h
        profile=[(.104,.121),(.104,.125+reach),(.109,.125+reach),(.109,.121)]
        if lip:profile=[(.102,.118+reach),(.102,.128+reach),(.108,.131+reach),(.112,.126+reach),(.111,.119+reach)]
        coords.extend((x*r,y+h*r,z) for r,z in profile)
    n=len(profile)
    faces=[tuple(reversed(range(n))),tuple(range(n*steps,n*steps+n))]
    for i in range(steps):
        for j in range(n):
            next_j=(j+1)%n
            faces.append((i*n+j,i*n+next_j,(i+1)*n+next_j,(i+1)*n+j))
    solid(coords,faces,IRON if lip else HOOD)

def display():
    if not close:
        panel(0,2.02,.008,.576,.411,.221,.023,TRIM)
        panel(0,2.02,.116,.55,.383,.027,.019,COAT)
        panel(0,2.02,.131,.505,.337,.013,.008,BOARD)
        box((0,2.215,.165),(.559,.012,.143),IRON)
        return
    # The label planes stand just forward of the glass at z=.150.
    panel(0,2.02,-.107,.511,.349,.027,.032,COAT)
    panel(0,2.02,-.124,.496,.327,.018,.029,PAINT)
    for s in [-1,1]:
        box((s*.259,2.02,.134),(.013,.349,.013),SEAL,.002)
        box((0,2.02+s*.175,.134),(.522,.012,.012),SEAL,.002)
        box((s*.276,2.15,.167),(.007,.123,.119),IRON,.002)
        for y in [1.869,2.01,2.171]:
            kit.lathe([(.129,.007,''),(.134,.007,RIM),(.134,0,EDGE)],6,(s*.267,y,0),'z')
        for y in [1.887,2.153]:
            kit.lathe([(-.138,0,''),(-.138,.009,RIM),(-.126,.009,IRON)],6,(s*.214,y,0),'z')
        for j in range(7):
            y=1.965+.019*j
            panel(.116*s,y,-.133,.126,.011,.008,.003,COAT)
            box((.116*s,y+.004,-.139),(.122,.005,.008),RIM)
    # Offset metal speaker grille for the existing audible crossing signal.
    panel(0,1.222,.074,.137,.259,.096,.017,COAT)
    panel(0,1.222,.127,.131,.247,.014,.015,TRIM)
    panel(0,1.244,.137,.112,.163,.01,.011,IRON)
    panel(0,1.151,.142,.093,.009,.005,.001,EDGE)
    for y in [1.12,1.307]:
        kit.lathe([(.132,.005,''),(.144,.005,RIM),(.144,0,EDGE)],6,(0,y,0),'z')
    for j in range(6):
        y=1.185+j*.019
        panel(0,y,.144,.091,.011,.005,.005,SEAL)
        box((0,y+.005,.147),(.086,.003,.007),RIM)
    # Two pole straps and the short section of armoured cable.
    for y in [1.141,1.305]:
        cylinder(0,y,0,[(-.02,.054,''),(-.018,.061,IRON),(.017,.061,RIM),(.017,.054,IRON)],12)
    post((.03,1.312,.087),(.046,1.424,.051),.009,IRON)
    post((.046,1.424,.051),(.046,1.844,.026),.009,IRON)

def top():
    if not close:
        # Rounded outreach with an oval luminaire and a recessed lens.
        points=[(0,3.147,0),(0,3.272,0),(-.025,3.332,0),(-.087,3.359,0),(-.754,3.359,0)]
        for a,b in zip(points,points[1:]):post(a,b,.035,PAINT,8)
        horizontal(-.884,3.343,0,.389,.077,.213,.065,IRON)
        horizontal(-.904,3.299,0,.313,.027,.174,.057,LAMP)
        return
    cylinder(0,3.157,0,[(0,.079,''),(.017,.071,RIM),(.034,.046,IRON),(.097,.046,PAINT),
             (.105,.036,EDGE)],16)
    for x in [-.139,-.647]:
        post((x,3.359,0),(x-.031,3.359,0),.044,RIM,12)
    horizontal(-.881,3.369,0,.388,.033,.223,.061,RIM)
    horizontal(-.894,3.387,0,.344,.028,.215,.067,PAINT)
    horizontal(-.92,3.404,0,.243,.018,.162,.056,COAT)
    for j in range(11):
        box((-.997+j*.017,3.416,0),(.009,.019,.136),PAINT,.003)
    horizontal(-.901,3.305,0,.345,.016,.201,.06,SEAL)
    for s in (-1,1):
        box((-.902,3.285,.082*s),(.21,.015,.008),RIM)
        for x in [-.978,-.829]:
            cylinder(x,3.287,.093*s,[(0,0,''),(0,.008,RIM),(.02,.008,IRON)],6)
    # Small, shielded photocell above the heat sink.
    cylinder(-.755,3.39,0,[(0,.03,''),(.012,.03,IRON),(.012,.022,COAT),(.033,.022,EDGE),
             (.036,.027,COAT),(.041,.027,IRON),(.041,0,PAINT)],12)

def head():
    if not close:
        panel(0,2.77,0,.311,.783,.181,.034,PAINT)
    else:
        for y in (2.645,2.892):
            box((0,y,0),(.315,.01,.171),IRON)
        for x in [-1,1]:
            box((.154*x,2.77,0),(.012,.722,.121),IRON,.004)
            for y in (2.519,2.765,3.012):
                box((.16*x,y,0),(.009,.184,.103),PAINT,.004)
                for sign in [-1,1]:
                    post((.161*x,y+.076*sign,0),(.169*x,y+.076*sign,0),.007,EDGE)
        for j in range(5):
            box((.166,2.511+.018*j,0),(.003,.007,.068),COAT)

def make(axis):
    begin()
    footing(axis)
    if not axis:top()
    elif not close:cylinder(0,3.144,0,[(0,.059,''),(.02,.059,PAINT),(.028,.036,COAT),(.028,0,RIM)],10)
    turn(-pi*.25+axis*pi,display)
    turn(pi*.5,head)
    for sign in [-1,1]:turn(sign*pi*.5,lantern)
    return ('Crossing' if not axis else 'Avenue')+('Trim' if close else 'Post')

def bake(axis):
    name=make(axis)
    bmesh.ops.recalc_face_normals(kit.mesh,faces=list(kit.mesh.faces))
    kit.mesh.normal_update()
    tree=BVHTree.FromBMesh(kit.mesh)
    obj=kit.export(name,(axis*1.62,0,0))
    palette=list(kit.colors)
    shape=obj.data
    cache={}
    # Short-range ambient shadow on the stamped lips, seams and bolts.
    def occlusion(p,n):
        a=n.orthogonal().normalized()
        b=n.cross(a)
        shadow=0.
        for j in range(9):
            z=(j+.5)/9.
            w=sqrt(1.-z)
            direction=sqrt(z)*n+w*cos(j*2.39996)*a+w*sin(j*2.39996)*b
            hit=tree.ray_cast(p+.00054*n,direction,.093)
            if hit[0] is not None:shadow+=1.-hit[3]/.093
        return 1.-.064*shadow
    stream=[]
    sensors=set()
    for tri in shape.loop_triangles:
        color=palette[tri.material_index]
        channel=TAGS.get(color,0)
        x,y,z=tri.center
        if 1<=channel<=3:
            if abs(x)<.1249:
                channel=0
                color=COAT
            else:sensors.add((channel,x>0))
        for idx in reversed(tri.loops[:]):
            vid=shape.loops[idx].vertex_index
            p=shape.vertices[vid].co
            n=shape.corner_normals[idx].vector
            key=(vid,tuple(n))
            if key not in cache:cache[key]=occlusion(p,n)
            # The two opposing disc UVs follow the original 24 cm pitch.
            u,v=.0,.0
            if 1<=channel<=3:
                u=.5+p.y*(1 if x>0 else -1)/.204
                v=.5+(p.z-2.53-.24*(channel-1))/.204
            stream.append((p.x,p.z,-p.y,n.x,n.z,-n.y,*kit.rgb(color),u,v,channel,cache[key]))
    assert len(sensors)==(0 if close else 6)
    data=np.array(stream,dtype='<f4')
    assert np.isfinite(data).all()
    data.tofile(work/(name+'.fixture'))
    obj['proximity_only']=close
    obj['side']='North–South' if axis else 'East–West'
    print(name,'extents',data[:,:3].min(axis=0),data[:,:3].max(axis=0))

for axis in [0,1]:
    for close in [False,True]:bake(axis)
file=work/'Crossing Signals.blend'
bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False)
assert {obj.name for obj in bpy.data.objects}=={'AvenuePost','AvenueTrim','CrossingPost','CrossingTrim'}
print('PASS editable signals')
