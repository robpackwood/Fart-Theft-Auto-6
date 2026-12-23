"""The Gas City quay, slipways and fourteen moored tenders.
Local +X faces open water. -Z points towards the bow. Y=0 is the
waterline for the tender, top of the wall for promenade furniture,
and the original landing datum for the piles and planks.
"""
from math import sin,cos,pi
from riverworks import (s,kit,site,casting,box,post,washer,stamp,plate,solid,
    cylinder,lantern,cap,button,bar,IRON,WEB,SHADE,DARK,EDGE,ENAMEL,
    BRASS,OLD,BRONZE,ALLOY,GILT,STONE,QUARTZ,JOINT,LIME,GLASS,MARK)
out=s.out=kit.out=site.out=casting.out=s.root/'.build-tools/overnight/boatyard'
out.mkdir(parents=True,exist_ok=True)
PAINT='ab412d'
PIN='f6ead2'
CORD='dfc894'
TETHER='dbc593'
TIMBER=['95583d','a06145','84523c','a67047','8c5d40']
TEAK='c1864f'
RAIL='975b33'
OAR='b27b46'
CORK='e2ddcf'
MAT='181f28'
BLACK='0c171c'
MOTOR='dddcd4'
FLAG='b03a23'
GREEN='174f48'
LIGHT='497367'
site.labels.update({PAINT:5,PIN:0,CORD:4,TETHER:9,TEAK:7,RAIL:8,OAR:8,CORK:0,MAT:0,BLACK:0,
                    MOTOR:0,FLAG:0,GREEN:0,LIGHT:0})
for wood in TIMBER:site.labels[wood]=7

def chain(path,r,paint,n=6):
    for a,b in zip(path,path[1:]):
        post(a,b,r,paint,n)

def quay():
    # Fixed two metre bay. The engine shears adjacent bays slightly
    # in plan so the rails stay connected on both banks.
    box((0,.041,0),(.583,.225,2.006),STONE)
    box((0,.141,0),(.604,.067,2.004),QUARTZ)
    if not s.lod:
        box((0,.516,-1.),(.084,.751,.084),WEB)
        box((0,.842,.0),(.088,.088,2.006),ENAMEL)
        return
    plate((0,.843,0),(.071,.064,2.006),GREEN,.008)
    plate((0,.884,0),(.094,.039,2.008),LIGHT,.014)
    post((0,.172,-1.),(0,.849,-1.),.039,WEB,8)
    post((0,.173,.0),(0,.847,.0),.026,GREEN,8)
    for y in (.312,.614,.744):post((0,y,-1.002),(0,y,1.002),.016,GREEN,6)
    if s.lod<2:return
    cylinder(0,0,-1.,[(.164,0,''),(.164,.089,OLD),(.213,.089,BRONZE),
        (.228,.066,BRASS),(.251,.047,IRON),(.251,0,IRON)],8)
    for y in (.292,.743,.81):
        washer((0,y,-1.),.043,.052,BRASS,'y',8)
    for b in (-1,1):
        z=.497*b
        # Arched brass inlay framed by two pickets.
        for j in (-1,1):
            post((0,.179,z+j*.23),(0,.827,z+j*.23),.013,GREEN,6)
        chain([(.0,.335,z-.224),(.0,.521,z-.082),
               (.0,.553,z),(.0,.521,z+.082),(.0,.335,z+.224)],.015,BRASS)
        for a in (-1,1):
            washer((.113*a,.173,-1.+b*.078),.013,.014,OLD,'y',6)

def beacon():
    if not s.lod:
        box((0,.57,0),(.311,1.083,.311),LIME)
        box((0,1.234,0),(.247,.312,.247),GLASS)
        box((0,1.418,0),(.334,.102,.334),IRON)
        return
    cap((0,0,0),[(.119,.383,.383,.038,STONE),(.268,.383,.383,.038,QUARTZ),
        (.297,.335,.335,.031,JOINT),(.327,.3,.3,.024,LIME),(.939,.301,.301,.024,STONE),
        (.977,.331,.331,.031,QUARTZ),(.993,.334,.334,.029,JOINT),
        (1.016,.389,.389,.032,LIME),(1.078,.389,.389,.032,QUARTZ),
        (1.103,.342,.342,.026,OLD)])
    lantern(1.131,.18,GREEN)
    if s.lod==2:
        for a in (-1,1):
            plate((a*.148,.648,0),(.027,.485,.176),JOINT,.009)
            plate((a*.163,.646,0),(.018,.439,.137),LIME,.007)
            for y in (.479,.815):washer((a*.164,y,0),a*.017,.019,BRONZE,'x',8)
        for b in (-1,1):
            for a in (-1,1):
                washer((a*.128,1.084,b*.129),.029,.023,BRASS,'y',6)

def fender():
    # Rub post at water level on the side facing the channel.
    plate((.177,-1.548,0),(.197,2.808,.246),WEB,.014)
    if not s.lod:return
    stamp((.285,-1.511,0),[(-.033,.23,2.551,.098,MAT),
        (.006,.239,2.551,.096,MAT),(.059,.181,2.492,.087,MAT)],'x')
    for y in (-.554,-1.28,-2.137):
        plate((.223,y,0),(.257,.093,.268),BRONZE,.009)
        if s.lod==2:
            for z in (-.096,.096):
                washer((.342,y,z),.022,.023,ALLOY,'x',6)
    if s.lod==2:
        for z in (-.058,0,.058):post((.34,-2.614,z),(.34,-.392,z),.014,DARK)

def steps():
    for a in (-1,1):
        z=.259*a
        post((.226,-2.91,z),(.226,.23,z),.024,OLD,8)
        if s.lod:
            for y in (-2.566,-1.531,-.334):
                post((.048,y,z),(.226,y,z),.027,BRONZE,8)
                washer((.043,y,z),.069,.063,BRASS,'x')
    for j in range(10):
        y=-.187-j*.271
        if s.lod:post((.226,y,-.259),(.226,y,.259),.021,BRASS,8)
        else:box((.226,y,0),(.047,.044,.524),BRASS)
        if s.lod==2:
            for a in (-1,1):washer((.24,y,.258*a),.019,.013,ALLOY,'x',6)

def landing():
    if not s.lod:
        box((0,-.041,0),(1.591,.196,5.922),TIMBER[2])
    else:
        for a in (-1,1):
            plate((a*.547,-.149,0),(.149,.228,5.899),RAIL,.011)
            plate((a*.726,-.079,0),(.064,.107,5.898),TIMBER[2],.007)
        for i in range(27):
            z=(i-13)*.22
            # Shorter outer end clears the two hardwood piles.
            cropped=abs(abs(z)-2.64)<.075
            extra=.247 if cropped else .0
            plate((-extra*.5,.0,z),(1.576-extra,.112,.206),TIMBER[i*7%5],.008)
            if s.lod==2:
                for x in (-.55,.541-extra):
                    for a in (-1,1):
                        washer((x,.054,z+.051*a),.0048,.011,BRONZE,'y',6)
    for a in (-1,1):
        z=2.64*a
        if s.lod:
            cylinder(.664,0,z,[(-1.318,0,''),(-1.318,.128,WEB),(.39,.128,WEB),
                (.399,.137,BRONZE),(.431,.137,BRASS),(.435,.128,DARK),
                (.511,.127,IRON),(.514,.148,PIN),(.569,.142,PIN),(.596,0,CORK)],14)
            for y in (-.273,-.078,.074):
                cylinder(.664,y,z,[(-.021,.126,IRON),(-.018,.14,MAT),(.014,.14,MAT),(.021,.126,MAT)],12)
            # Double horns and the standing end of a line.
            plate((.781,.266,z),(.064,.119,.289),OLD,.012)
            post((.829,.303,z-.187),(.829,.303,z+.187),.028,BRASS,10)
            for t in (-1,1):
                post((.786,.266,z+t*.069),(.83,.305,z+t*.069),.021,BRONZE)
                washer((.83,.303,z+t*.183),t*.035,.033,GILT)
            if s.lod==2:
                chain([(.664+.143*cos(i*pi*.125),.102+i*.00152,z+.143*sin(i*pi*.125))
                       for i in range(45)],.014,CORD,6)
        else:
            post((.664,-1.31,z),(.664,.59,z),.129,IRON,6)
        # Painted rungs back to the street.
        zz=.256*a
        post((-.608,.024,zz),(-.608,2.623,zz),.023,BRASS,8)
        if s.lod:
            for h in (.167,1.471,2.353):
                post((-.953,h,zz),(-.61,h,zz),.023,BRONZE,8)
                washer((-.907,h,zz),.03,.053,OLD,'x')
    for j in range(9):
        y=.165+j*.256
        if not s.lod:box((-.608,y,0),(.036,.033,.517),OLD)
        else:post((-.608,y,-.256),(-.608,y,.256),.019,BRASS,8)
        if s.lod==2:
            for a in (-1,1):
                washer((-.59,y,.256*a),.012,.013,ALLOY,'x',6)
    if s.lod==2:
        # Mooring rope coiled on deck.
        coil=[]
        for i in range(81):
            angle=.392699*i
            r=.094+i*.00149
            coil.append((.137+r*cos(angle),.071,1.918+r*sin(angle)))
        chain(coil,.012,CORD,6)
        chain([coil[-1],(.377,.072,2.031),(.458,.073,2.34),(.559,.102,2.561)],.012,CORD)

# Upper half-beam and sheer at twelve stations. The clinker planks
# flare out from the chine, then fold over the gunwale into the boat.
STATIONS=[(-2.239,.034,.671),(-2.136,.173,.624),(-1.913,.391,.574),
          (-1.61,.572,.54),(-1.284,.714,.509),(-.96,.804,.483),
          (-.481,.873,.467),(.014,.891,.456),(.549,.887,.452),
          (1.128,.849,.454),(1.574,.797,.467),(1.965,.701,.479)]

def hull():
    stations=STATIONS if s.lod==2 else STATIONS[::2]+[STATIONS[-1]]
    previous=None
    for z,w,h in stations:
        # Closed keel, asymmetric lap joint and inner timber lining.
        if not s.lod:
            section=[(.0,-.324,PAINT),(.78,.058,PAINT),(1.,h,PAINT),(.91,h+.012,TEAK),
                     (.87,h-.114,RAIL),(.0,.087,TEAK)]
        else:
            section=[(.0,-.333,PAINT),(.323,-.269,DARK),(.628,-.143,PAINT),(.76,-.022,PAINT),
                (.826,.077,PAINT),(.837,.101,PIN),(.828,.102,DARK),(.877,.191,PAINT),
                (.865,.191,SHADE),(.911,.266,PAINT),(.903,.266,SHADE),(.948,h-.097,PAINT),
                (.964,h-.069,PIN),(.98,h-.039,PAINT),(1.035,h-.031,RAIL),
                (1.035,h+.008,RAIL),(.993,h+.031,TEAK),(.914,h+.031,TEAK),
                (.896,h+.017,RAIL),(.893,h-.044,RAIL),(.843,h-.051,TIMBER[1]),
                (.812,h-.121,PIN),(.671,.171,CORK),(.52,.089,TIMBER[3]),(.0,.083,TIMBER[1])]
            if s.lod==1:section=[section[i] for i in (0,2,4,5,7,11,12,14,16,17,19,21,22,24)]
        # Mirror section across keel and keep the return coatings in order.
        verts=[s.v3((v*w,y,z)) for v,y,c in section]
        dyes=[c for v,y,c in section]
        for j in range(len(section)-2,0,-1):
            v,y,c=section[j]
            verts.append(s.v3((-v*w,y,z)))
            dyes.append(section[j+1][2])
        dyes[0]=section[1][2]
        if previous:
            for j in range(len(verts)):
                f=kit.mesh.faces.new((previous[j-1],previous[j],verts[j],verts[j-1]))
                f.material_index=s.tint(dyes[j])
        else:kit.mesh.faces.new(verts).material_index=s.tint(PAINT)
        previous=verts
    kit.mesh.faces.new(previous).material_index=s.tint(PAINT)
    plate((0,.287,1.96),(1.193,.382,.075),RAIL,.019)
    plate((0,.481,1.957),(1.366,.048,.089),TEAK,.011)
    if not s.lod:return
    # Floor timbers and ribs, stern board, stem cap and rubbing strips.
    for i in range(7):
        x=(i-3)*.121
        length=3.462-.047*(i-3)**2
        plate((x,.134,1.906-length*.5),(.116,.064,length),TIMBER[(i+3)%5],.009)
    for a in (-1,1):
        if s.lod==2:
            for z,w,h in stations[2:-1]:
                chain([(a*w*.412,.134,z),(a*w*.662,.205,z),(a*w*.791,h-.11,z),
                    (a*w*.881,h+.004,z)],.025,RAIL)
                washer((.963*w*a,h+.029,z),.007,.012,BRASS,'y',8)
        post((a*.591,.476,1.932),(a*.41,.169,1.641),.029,RAIL)
    post((0,.073,-2.244),(0,.69,-2.242),.031,BRONZE,8)
    box((0,.561,-1.92),(.289,.047,.252),TEAK,.017)
    post((-.116,.643,-2.005),(.116,.643,-2.005),.018,BRASS)
    post((0,.57,-2.005),(0,.645,-2.005),.024,OLD)

def outboard():
    # The lower unit intersects the water. The cooling slots, steering
    # yoke and tiller sit on the stern board.
    plate((0,.193,2.123),(.207,.803,.199),IRON,.046)
    if not s.lod:
        box((0,.642,2.124),(.434,.39,.486),MOTOR)
        return
    cap((0,.0,2.128),[(.361,.341,.37,.068,BLACK),(.409,.387,.434,.086,MAT),
        (.496,.419,.491,.109,IRON),(.525,.441,.517,.127,BLACK),(.538,.453,.532,.132,MOTOR),
        (.607,.476,.559,.142,MOTOR),(.677,.477,.563,.143,FLAG),
        (.697,.476,.556,.142,MOTOR),(.718,.474,.555,.142,WEB),
        (.819,.442,.536,.144,MOTOR),(.843,.416,.49,.132,MOTOR),
        (.862,.328,.389,.124,MOTOR)])
    plate((0,.845,2.178),(.312,.043,.223),MAT,.021)
    for a in (-1,1):
        plate((a*.14,.358,2.007),(.061,.247,.157),IRON,.012)
        washer((a*.158,.317,2.041),.038*a,.048,ALLOY,'x',8)
        if s.lod==2:
            for i in range(4):
                box((a*(.23-.002*i),.736+i*.017,2.17),(.018,.008,.176),SHADE)
            washer((a*.117,.418,2.081),a*.046,.023,BRONZE,'x',6)
    chain([(-.144,.477,2.14),(-.267,.517,2.09),(-.319,.571,1.899),
        (-.336,.588,1.483)],.024,IRON,8)
    post((-.328,.579,1.658),(-.336,.588,1.469),.032,MAT,10)
    if s.lod==2:
        washer((0,.656,2.401),.015,.046,WEB,n=14)
        washer((0,.656,2.411),.011,.032,ALLOY,n=12)
        for i in range(3):box((0,.869,2.109+.054*i),(.212,.018,.031),IRON)
        hose=[(.19+.16*sin(i*pi/12),.381-.173*sin(i*pi/12)+.057*cos(i*pi/12),
               2.014-.594*i/12) for i in range(13)]
        chain(hose,.015,MAT)
        plate((.197,.224,1.5),(.308,.193,.369),FLAG,.026)
        washer((.196,.321,1.503),.032,.062,MAT,'y',10)

def oar(a):
    # One oar rests on the seats. The other rests on the forward
    # thwart and the first shaft at their crossing.
    def height(z):return .484 if a==1 else .484+.048*(z+1.16)
    def point(z):return (a*(.053+.351*z),height(z),z)
    post(point(-1.139),point(1.044),.024,OAR,10)
    if not s.lod:return
    post(point(-1.178),point(-.983),.018,BRONZE,8)
    post(point(-1.158),point(-1.024),.025,MAT,10)
    post(point(-.571),point(-.351),.031,OLD,10)
    points=[]
    for z,w,h in [(1.008,.021,.019),(1.144,.072,.015),(1.337,.091,.014),
                  (1.667,.088,.011),(1.713,.061,.01)]:
        x=(.409+.343*(z-1.008))*a
        y=height(z)
        points.append([s.v3((x+w*dx,y+h*dy,z)) for dx,dy in
            ((-1,-.5),(-.2,-1.),(1.,-.5),(1,.5),(-.2,1.),(-1,.5))])
    kit.mesh.faces.new(points[0]).material_index=s.tint(RAIL)
    for i,(p,q) in enumerate(zip(points,points[1:])):
        for j in range(6):
            kit.mesh.faces.new((p[j-1],p[j],q[j],q[j-1])).material_index=s.tint([RAIL,PIN,PAINT,PAINT][i])
    kit.mesh.faces.new(points[-1]).material_index=s.tint(PAINT)

def tender():
    hull()
    outboard()
    for n,z in enumerate((-1.162,-.06,1.111)):
        width=(1.305,1.618,1.524)[n]
        plate((0,.373,z),(width,.109,.351),RAIL,.019)
        plate((0,.438,z),(width+.037,.046,.363),TEAK,.012)
        if not s.lod:continue
        for a in (-1,1):
            plate((a*.459,.262,z),(.069,.23,.176),TIMBER[3],.007)
            if s.lod==2:
                for b in (-1,1):washer((a*(width*.5-.119),.46,z+.121*b),.007,.014,BRONZE,'y',6)
    for a in (-1,1):
        oar(a)
        if not s.lod:continue
        # Vinyl fenders with a turned eye and lashing at both ends.
        z=.836*a
        x=.951
        cylinder(x,.103,z,[(-.023,0,''),(-.021,.034,WEB),(.0,.064,WEB),
            (.033,.081,CORK),(.081,.082,CORK),(.283,.082,CORK),(.321,.067,PIN),
            (.354,.054,ENAMEL),(.368,.043,WEB),(.412,.021,WEB),(.412,0,WEB)],14)
        post((x,.497,z),(.795,.537,z),.011,CORD,8)
        washer((.792,.489,z),.047,.034,BRASS,'y',8)
        # Secure the mooring at the gunwale, with a catenary down to
        # the cleat at x=.829 on the pontoon. Tag 9 pins the far end.
        anchor=-.645 if a<0 else -.784
        washer((anchor,.454,a*1.37),.087,.027,BRASS,'y')
        line=[]
        steps=10 if s.lod==2 else 3
        for i in range(steps+1):
            t=i/steps
            line.append((anchor+(-1.121-anchor)*t,.531+.153*t-.352*t*(1-t),a*(1.37+1.27*t)))
        chain(line,.012,TETHER,6)
        if s.lod==2:
            for t in (.143,.373):
                cylinder(x,t,z,[(0,.079,OLD),(.006,.084,ALLOY),(.014,.083,ALLOY),(.016,.079,BRASS)],12)
            post((.736,.532,z),(.859,.532,z),.011,ALLOY,8)
    if s.lod==2:
        for a in (-1,1):post((a*.026,.463,-.139),(-a*.036,.558,-.16),.008,CORD)
        # A fanned coil kept forward of the first thwart.
        chain([(.328+.122*cos(k*pi*.1),.475+.00046*k,-1.167+.117*sin(k*pi*.1))
               for k in range(54)],.009,CORD)

if __name__=='__main__':
    s.bake([('Walk',quay),('Beacon',beacon),('Fender',fender),('Steps',steps),
            ('Landing',landing),('Tender',tender)],'River Moorings',spacing=3.34)
