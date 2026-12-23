"""Blender fittings for the estate, Rust Bucket and Last Legs.
All parts are in the local impact coordinate space, except for the removable
headlamps, tail lenses and mirrors, whose origins sit on their mount points.
"""
from pathlib import Path
import sys
from math import pi, tau, cos, sin, copysign
root=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(root/'docs/overnight'))
from coach import kit, bpy, bmesh, loft, beam, mix, INK, GASKET, CHROME, SILK, EDGE
from parts import box,lathe
out=root/'.build-tools/overnight/heritage'
kit.out=out
out.mkdir(parents=True,exist_ok=True)
steel='909b9f'
gun='41464b'
nickel='c4c6c7'
aged='72665c'
block='1f2428'
oxide='733b22'

def finish(name,offset=(0,0,0)):
    m=kit.mesh
    bmesh.ops.recalc_face_normals(m,faces=list(m.faces))
    m.normal_update()
    for f in m.faces:f.smooth=True
    for e in m.edges:
        if e.is_manifold and e.calc_face_angle()>.60:e.smooth=False
    obj=kit.export(name,offset)
    obj['family']='Gas City'
    return obj

def bumper(d,center,width,y,paint,aged_angle=0.):
    # The rolled bumper and rubber extrusion wrap around the return.
    for i,(tint,profile) in enumerate([
        (paint,[(-.060,-.047),(-.048,-.062),(.036,-.062),(.058,-.054),(.067,-.038),
                (.070,.027),(.063,.053),(.044,.063),(-.038,.063),(-.060,.049)]),
        (block,[(.061,-.041),(.078,-.041),(.083,-.035),(.083,.031),(.075,.037),(.061,.037)]),
        (steel,[(.080,.018),(.085,.018),(.085,.024),(.080,.024)])]):
        rows=[]
        spine=[(width-.13,.0,0)]
        spine.extend((width-.13+.13*sin(a),-.13*(1-cos(a)),a) for a in (pi*j/12 for j in range(1,7)))
        spine.append((width,-.249,pi*.5))
        corners=[(-x,k,-a) for x,k,a in reversed(spine)]
        corners.extend((.09*j,0,0) for j in range(-8,9) if abs(.09*j)<width-.13)
        corners+=spine
        for x,k,a in corners:
            rows.append([(x+sin(a)*z,y+dy+aged_angle*x,
                          d*(center+k+cos(a)*z-.014*x*x)) for z,dy in profile])
        loft(rows,tint)
    for s in (-1,1):
        for x in (.397,.802):
            lathe([(d*.069,.011,''),(d*.087,.011,gun),(d*.092,.009,steel),
                   (d*.092,0,gun)],6,(s*x,y+aged_angle*s*x,d*(center-.014*x*x)),'z')

def estate():
    kit.begin()
    bumper(-1,2.105,.948,.448,steel)
    bumper(1,2.105,.948,.45,steel)
    # Grille with a dark core surrounded by a returned stainless frame.
    box((0,.659,-2.094),(.925,.286,.109),gun,.029,segments=3)
    box((0,.659,-2.146),(.896,.253,.021),nickel,.010,segments=2)
    box((0,.655,-2.157),(.865,.232,.017),INK,.008)
    for n in range(-8,9):
        box((n*.049,.658,-2.165),(.006,.22,.012),SILK,.002)
    for k in range(6):
        box((0,.565+k*.036,-2.175),(.847,.010,.017),steel if k%2 else nickel,.003)
    lathe([(.010,.054,''),(-.02,.054,gun),(-.027,.05,nickel),(-.027,.042,CHROME),
           (-.024,.038,gun),(-.023,0,INK)],24,(0,.661,-2.177),'z')
    for s in (-1,1):
        beam((0,.689,-2.208),(s*.027,.65,-2.208),.004,.006,'cba361')
        # Turned rings surround the two independently fluted glass optics.
        for d in (-1,1):
            box((s*.708,.686,d*2.059),(.489,.299,.133),GASKET,.03,segments=3)
            box((s*.708,.69,d*2.113),(.483,.274,.054),steel,.022,segments=3)
            box((s*.708,.689,d*2.139),(.46,.25,.032),INK,.015,segments=2)
            box((s*.954,.674,d*2.004),(.04,.068,.153),GASKET,.015)
            box((s*.974,.674,d*2.004),(.018,.048,.131),'e77523' if d<0 else 'b51e1b',.007)
            box((s*.811,.55,d*2.139),(.24,.067,.057),block,.009)
            # Wrap a coloured sill molding around the corner of the car.
            beam((s*.963,.671,d*2.036),(s*1.011,.669,d*1.814),.008,.029,gun)
        for x in (-.109,.109):
            lathe([(.039,.100,''),(.0,.105,gun),(-.011,.103,steel),(-.014,.098,CHROME),
                   (-.013,.088,steel),(.005,.086,block),(.013,.087,INK)],36,(s*.708+x,.707,-2.15),'z')
        box((s*.708,.693,2.151),(.441,.215,.036),'62161a',.016)
        box((s*.417,.672,2.115),(.157,.135,.089),gun,.024)
        for n in (-1,1):
            box((s*.708+n*.073,.693,2.17),(.009,.186,.008),'691a20',.003)
        # Pair of spring-loaded overriders on the bumpers.
        for d in (-1,1):
            box((s*.559,.455,d*2.175),(.074,.165,.073),GASKET,.021,segments=2)
            box((s*.559,.455,d*2.211),(.044,.135,.018),gun,.007)
    box((0,.312,-2.022),(1.67,.15,.079),GASKET,.026)
    for j in range(-7,8):
        box((j*.097,.32,-2.065),(.072,.041,.019),INK,.009)
    lathe([(-.064,.055,''),(.065,.055,gun),(.075,.05,CHROME),
           (.074,.043,steel),(.038,.042,INK),(.037,0,INK)],20,(.659,.281,2.123),'z')
    finish('estate')
    kit.begin()
    for x in (-.109,.109):
        # Concave reflector, then the convex fluted cover.
        lathe([(.032,0,''),(.026,.089,'2d3438'),(.004,.091,'676c71'),
               (-.004,.088,'b4bec1'),(-.013,.076,'e0e4dd'),(-.022,.054,'e9ece2'),
               (-.026,.031,'f2f6ea'),(-.028,0,'f3eedb')],32,(x,0,0),'z')
    finish('estate_front',(0,2.15,.707))
    kit.begin()
    box((0,0,0),(.429,.189,.044),'951e21',.019,segments=3)
    finish('estate_stop',(0,-2.174,.693))
    kit.begin()
    rows=[]
    for w,h,z in [(.061,.031,-.062),(.093,.048,-.052),(.115,.057,-.026),(.12,.06,.029),
                  (.113,.057,.052),(.098,.049,.054)]:
        rows.append([(w*copysign(abs(cos(a))**.62,cos(a)),h*copysign(abs(sin(a))**.62,sin(a)),z)
                     for a in (tau*i/20 for i in range(20))])
    loft(rows,'cb665b')
    finish('estate_mirror',(1.043,.48,1.105))
    kit.begin()
    box((0,0,0),(.193,.084,.012),'93b0bf',.005,segments=2)
    finish('estate_glass',(1.043,.42,1.105))

def old(idx,low):
    kit.begin()
    rack=1.493 if idx==3 else 1.573
    bend=-.032 if idx==3 else .012
    tint='918775' if idx==3 else '81878a'
    if low:box((0,.345,2.237),(1.863,.106,.114),tint,angle=bend)
    else:bumper(1,2.237,.899,.345,tint,bend)
    for side in (-1,1):
        for z in (-.25,.79):
            box((side*.56,rack-.092,z),(.049,.235,.075),block,0 if low else .009)
            if not low:
                box((side*.56,rack-.125,z),(.11,.097,.134),gun,.023)
                box((side*.567,rack-.021,z),(.079,.094,.095),aged,.011)
            if side>0:box((0,rack,z),(1.40,.04,.051),tint,0 if low else .007)
        box((side*.64,rack+.063,.375),(.044,.134,1.52),block,0 if low else .017)
        box((side*.60,.33+side*bend*.6,2.287),(.086,.186,.128),block,0 if low else .025)
        if low:continue
        for i in range(6):
            bolt=(side*.661,rack+.064,-.283+.254*i)
            lathe([(-side*.005,.011,''),(side*.009,.011,gun),(side*.011,0,tint)],6,bolt)
            if i<5:box((side*.664,rack+.056,-.16+.254*i),(.008,.061,.217),gun,.003)
        for n in (-1,1):
            box((side*.64,rack+.123,.375+n*.762),(.055,.031,.036),tint,.009)
        box((side*.643,rack+.119,.375),(.046,.035,1.516),tint,.011)
        box((side*.641,rack+.085,.375),(.047,.013,1.503),oxide,.005)
        # A sprung lower guard and a tow eye sit below the grille.
        dy=-.068 if idx==4 else 0
        box((side*.601,.302+dy,-2.236),(.083,.139,.081),block,.018)
        box((side*.595,.329+dy,-2.279),(.066,.026,.018),tint,.006)
        if side==-1:
            lathe([(-.013,.038,''),(.016,.038,oxide),(.022,.031,tint),(.021,.023,oxide),
                   (-.014,.023,aged)],16,(side*.601,.285+dy,-2.273),'z')
    if not low:
        dy=-.067 if idx==4 else 0
        # Small enamel marque on a weathered grille instead of the blank plate.
        h=.618+dy
        box((0,h,-2.206),(.20,.081,.061),block,.014)
        box((0,h,-2.241),(.178,.066,.021),tint,.009)
        box((0,h,-2.252),(.156,.05,.008),GASKET,.003)
        for side in (-1,1):
            beam((0,h+.016,-2.26),(side*.036,h-.014,-2.26),.004,.005,'c79a64')
        for j in range(-6,7):
            box((.056*j,h-.218,-2.211),(.011,.087,.019),gun,.004)
        # Weathered trunk runners sit clear of the moving door.
        for side in (-1,1):
            for j in range(4):
                box((side*(.569+.018*j),.341+bend*side*.56,2.348),(.007,.097-.011*j,.01),aged,.002)
    for n in range(-3,4):
        box((.157*n,rack+.033,.375),(.055,.027,1.48),tint,0 if low else .005)
    if idx==4:
        for j in range(3):
            zlen=2.41-j*.33
            shade=['815130','a36a42','905333'][j]
            if low:box((-.11,rack+.097+j*.071,.34),(.703,.067,zlen),shade)
            else:
                for k in range(3):
                    box((-.11+(k-1)*.235,rack+.097+j*.071,.34+.018*(j-k)),(.229,.067,zlen),shade,.006)
                    for d in (-1,1):
                        box((-.11+(k-1)*.235,rack+.097+j*.071,.34+.018*(j-k)+d*zlen*.5),
                            (.208,.052,.003),'b77a52',.001)
        for z in (-.22,.98):
            box((-.11,rack+.18,z),(.749,.234,.041),block,0 if low else .009)
            if not low:
                box((.27,rack+.18,z),(.017,.089,.082),steel,.007)
                box((.281,rack+.18,z),(.009,.054,.049),block,.004)
    obj=finish(f'rack{idx}'+('_mid' if low else ''),(3*(idx-2),0,0))
    obj.hide_render=low
    obj.hide_set(low)

estate()
for index in (3,4):
    for low in (False,True):old(index,low)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Heritage.blend'),compress=True)
