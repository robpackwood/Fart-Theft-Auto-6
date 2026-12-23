"""Gas City bridge workshop. The road runs along local X, the river along
local Z. Y=0 is the driving surface. All fittings clear the 5.56 m lane
envelope. The quay breach stays separate from the structural steelwork.
"""
from math import pi,tau,sin,cos,atan2,hypot
import streetkit as s
from streetkit import (box,post,washer,cylinder,solid,kit,site,casting,
                       points_profile as stamp)
from viaduct import plate,panel,button

out=s.out=kit.out=site.out=casting.out=s.root/'.build-tools/overnight/crossings'
out.mkdir(parents=True,exist_ok=True)
RED='be4934'
EARTH='763328'
RIDGE='ea7650'
CREAM='efdfc3'
SAND='ae9b82'
SNOW='fff1d1'
ENAMEL='326173'
EDGE='507788'
DARK='182f3f'
IRON='2e4658'
WEB='233a4b'
SHADE='13232e'
ALLOY='a2a59e'
BRASS='c49a53'
OLD='85623d'
GILT='e9b96a'
BRONZE='766044'
STONE='a79784'
QUARTZ='d5c6a9'
JOINT='786f62'
LIME='c2b699'
GLASS='ffdda1'
MARK='ff9638'
ROPE='485664'
LINE='426771'
LIP='62909d'
for code,tints in [
    (0,[RED,EARTH,RIDGE,CREAM,SAND,SNOW,ENAMEL,EDGE,IRON,WEB,DARK,SHADE]),
    (1,[ALLOY,BRASS,OLD,GILT,BRONZE]),(2,[STONE,QUARTZ,JOINT,LIME]),
    (3,[GLASS,MARK]),(4,[ROPE]),(5,[LINE]),(7,[LIP])]:
    site.labels.update({paint:code for paint in tints})

def bar(p,q,z,d,h,dye,r=.0):
    x,y=p
    u,v=q
    plate(((x+u)*.5,(y+v)*.5,z),(hypot(u-x,v-y),h,d),dye,r,atan2(v-y,u-x))

def cap(at,rings):
    stamp(at,rings,'y')

def pier():
    # Cutwater, tide band, sandstone courses, pier cap and bolted shoe.
    # The top bearing sits inside the girder and stays off the pavement.
    if not s.lod:
        box((0,-1.959,0),(1.41,2.56,1.314),STONE)
        box((0,-.998,0),(1.572,.349,1.57),QUARTZ)
    else:
        cap((0,0,0),[(-3.18,1.736,2.091,.661,JOINT),(-2.431,1.693,2.081,.651,STONE),
            (-2.391,1.673,2.037,.639,JOINT),(-2.311,1.555,1.993,.634,LIME),
            (-2.197,1.555,1.993,.634,LIME),(-2.126,1.421,1.853,.614,QUARTZ)])
        for j in range(3):
            h=-2.131+j*.331
            cap((0,h,0),[(0,1.335,1.76,.598,JOINT),(.024,1.375,1.801,.62,STONE),
                (.316,1.37,1.788,.612,STONE if j!=1 else LIME),
                (.332,1.334,1.749,.597,JOINT)])
        cap((0,0,0),[(-1.141,1.41,1.812,.59,JOINT),(-1.119,1.539,1.865,.564,STONE),
            (-1.058,1.623,1.943,.552,QUARTZ),(-.934,1.623,1.943,.552,LIME),
            (-.897,1.563,1.878,.525,QUARTZ)])
        plate((0,-.843,0),(1.202,.121,.938),DARK,.019)
        plate((0,-.767,0),(.951,.049,.962),OLD,.011)
        for a in (-1,1):
            for b in (-1,1):
                x=a*.469
                z=b*.366
                washer((x,-.807,z),.081,.067,ALLOY,'y',8)
                if s.lod==2:washer((x,-.748,z),.054,.046,BRONZE,'y',6)
            z=.892*a
            plate((0,-1.618,z),(.236,.851,.071),WEB,.007)
            for j in range(9):
                y=-1.967+j*.089
                box((-.041 if j%2 else -.011,y,1.035*z),(.081 if j%2 else .141,.031,.014),QUARTZ)
    # Chamfered stone pedestal with a drip line and mounting plate.
    if not s.lod:
        box((0,.519,0),(.934,1.156,.929),LIME)
        box((0,1.039,0),(1.056,.156,1.056),QUARTZ)
        return
    cap((0,0,0),[(-.147,1.076,1.072,.092,STONE),(.225,1.076,1.072,.092,LIME),
        (.26,1.011,1.017,.074,QUARTZ),(.277,.956,.946,.059,JOINT),
        (.343,.902,.896,.059,STONE),(.842,.902,.896,.059,LIME),
        (.874,.923,.921,.063,QUARTZ),(.886,.986,.973,.072,JOINT),
        (.921,1.06,1.043,.079,LIME),(.946,1.057,1.041,.08,JOINT),
        (1.016,1.1,1.087,.083,LIME),(1.104,1.1,1.087,.083,QUARTZ),
        (1.143,1.019,.997,.077,QUARTZ)])
    for a in (-1,1):
        z=.449*a
        plate((0,.607,z),(.404,.328,.022),OLD,.01)
        plate((0,.607,z*1.027),(.376,.294,.02),BRASS,.006)
        plate((0,.607,z*1.047),(.335,.261,.012),DARK,.006)
        if s.lod==2:
            # Cast fan motif with a rising sun over the channel.
            for j in range(-3,4):
                t=j*.408
                bar((0,.554),(.14*sin(t),.554+.13*cos(t)),a*.482,.013,.012,GILT)
            washer((0,.535,a*.473),a*.014,.052,BRASS,n=14)
            for y in (.482,.503):box((0,y,a*.49),(.282,.008,.007),GILT)
            for b in (-1,1):
                for y in (.511,.703):washer((.139*b,y,a*.474),a*.009,.012,GILT,n=6)

def lantern(y,r,design=IRON):
    # Fluted glass in a four-sided gallery, louvred two-step hat.
    n=(6,12,20)[s.lod]
    if not s.lod:
        box((0,y+.584*r,0),(1.56*r,1.168*r,1.56*r),GLASS)
        box((0,y+1.325*r,0),(1.932*r,.313*r,1.932*r),IRON)
        return
    profile=[(-.32,0,''),(-.32,.71,OLD),(-.24,.847,GILT),(-.14,1.,design),
             (-.05,1.02,IRON),(.0,.917,BRASS),(.078,.787,OLD),(.128,.763,GILT),
             (.17,.721,GLASS),(1.158,.721,GLASS),(1.216,.799,GLASS),(1.253,.835,BRASS),
             (1.298,1.,IRON),(1.425,1.04,design),(1.448,.957,GILT),(1.721,.533,design),
             (1.751,.433,IRON),(1.89,.431,design),(1.933,.306,ALLOY),(1.934,0,OLD)]
    cylinder(0,y,0,[(h*r,w*r,c) for h,w,c in profile],n)
    for i in range(8 if s.lod==2 else 4):
        a=i*(pi*.25 if s.lod==2 else pi*.5)
        x=.774*r*sin(a)
        z=.774*r*cos(a)
        post((x,y+.042*r,z),(x,y+1.265*r,z),.044*r if i%2 else .074*r,design,6)
    if s.lod==2:
        for offset in (.304,.99):
            cylinder(0,y+offset*r,0,[(-.034*r,.708*r,OLD),(0,.777*r,GILT),
                (.038*r,.77*r,BRASS),(.041*r,.708*r,OLD)],20)
        washer((0,y+1.93*r,0),.281*r,.176*r,BRASS,'y',12)

def lighthouse():
    # Quayside light with a stepped bronze base and painted fluted post.
    if not s.lod:
        box((0,2.482,0),(.185,2.776,.185),LINE)
    else:
        cylinder(0,0,0,[(1.11,0,''),(1.11,.304,OLD),(1.169,.304,IRON),
            (1.268,.242,LINE),(1.314,.212,BRASS),(1.553,.192,LINE),(1.586,.197,LIP),
            (1.634,.203,BRASS),(1.716,.141,LINE),(1.789,.123,LIP),(1.822,.139,OLD),
            (1.878,.139,BRASS),(1.896,.093,DARK),(3.407,.087,LINE),
            (3.433,.114,GILT),(3.508,.114,OLD),(3.574,.101,LINE),
            (3.743,.173,LIP),(3.817,.218,BRASS),(3.832,0,OLD)],16)
        for a in (-1,1):
            for b in (-1,1):
                washer((a*.186,1.16,b*.186),.044,.032,BRONZE,'y',6)
        if s.lod==2:
            for i in range(8):
                a=i*pi/4
                x,z=.087*sin(a),.087*cos(a)
                post((x,1.872,z),(x,3.412,z),.012,LIP,6)
    lantern(3.85,.313)

def tower():
    # Portal columns support the red suspension spans. Riveted ribs,
    # double batten plates and anchor shoes face the moving traffic.
    if not s.lod:
        box((0,5.979,0),(.826,9.786,.814),RED)
        box((0,10.628,0),(1.036,.39,1.017),EARTH)
        lantern(10.821,.5)
        return
    cap((0,0,0),[(1.116,1.014,.997,.051,DARK),(1.199,1.014,.997,.051,IRON),
        (1.245,.939,.903,.05,OLD),(1.355,.912,.913,.056,RED),
        (1.393,.831,.823,.058,EARTH),(1.433,.821,.816,.064,RIDGE),
        (10.5,.717,.694,.061,RED),(10.56,.897,.89,.063,EARTH),
        (10.668,1.035,1.033,.083,RIDGE),(10.773,1.032,1.032,.087,EARTH),
        (10.823,.986,.973,.094,BRASS)])
    for a in (-1,1):
        for b in (-1,1):
            x=.369*a
            z=.369*b
            plate((x,5.99,z),(.137,9.09,.138),RIDGE,.009)
            plate((.276*a,5.991,.396*b),(.046,9.089,.066),EARTH)
            if s.lod==2:
                for i in range(27):
                    y=1.553+.341*i
                    button((x,y,b*.436),b,EARTH,.022)
                    button((a*.436,y,z),a,EARTH,.022,'x')
            washer((a*.455,1.198,b*.287),.038,.038,ALLOY,'y',6)
        for j in range(4):
            cy=2.493+2.259*j
            plate((0,cy,.392*a),(.489,1.873,.049),EARTH,.016)
            plate((0,cy,.412*a),(.424,1.803,.026),RED,.011)
            plate((.392*a,cy,0),(.05,1.873,.486),EARTH,.016)
            plate((.416*a,cy,0),(.019,1.796,.407),RED,.009)
            if s.lod==2:
                for b in (-1,1):
                    plate((.151*b,cy,.424*a),(.017,1.703,.015),RIDGE)
                    plate((.427*a,cy,.151*b),(.014,1.703,.019),RIDGE)
                    for h in (-.753,.0,.753):
                        button((.149*b,cy+h,a*.435),a,OLD,.017)
    for y in (1.436,3.608,5.87,8.131,10.396):
        cap((0,y,0),[(-.122,.917,.917,.032,EARTH),(-.087,.953,.953,.043,RED),
            (-.061,.953,.953,.043,BRASS),(.046,.93,.93,.039,RED),
            (.064,.951,.951,.044,RIDGE),(.109,.917,.917,.032,EARTH)])
        if s.lod==2:
            for a in (-1,1):
                for j in range(5):
                    button((.147*(j-2),y,a*.46),a,EARTH,.022)
                    button((a*.46,y,.147*(j-2)),a,EARTH,.022,'x')
    lantern(10.846,.491,EARTH)

def portal():
    # Model along X and orient across the carriageway at installation.
    if not s.lod:
        box((0,10.289,0),(12.181,.817,.621),RED)
        box((0,10.71,0),(11.57,.036,.389),GLASS)
    else:
        for y in (9.957,10.617):
            plate((0,y,0),(12.154,.14,.723),RED,.022)
            for a in (-1,1):
                box((0,y+.054,a*.354),(11.805,.026,.032),RIDGE)
        for j in range(16):
            x=(j-7.5)*.71
            bar((x-.364,9.975),(x+.364,10.617),0,.217,.128,RED,.014)
            bar((x-.364,10.617),(x+.364,9.975),0,.257,.121,EARTH,.009)
            if s.lod==2:
                for a in (-1,1):
                    plate((x,10.296,a*.136),(.162,.173,.029),RIDGE,.009)
                    button((x,10.297,a*.147),a,OLD,.037)
        for j in range(17):
            x=(j-8)*.71
            plate((x,10.318,0),(.096,.581,.481),RED,.008)
            for a in (-1,1):plate((x,10.311,.251*a),(.134,.571,.033),RIDGE)
        plate((0,10.712,0),(11.591,.04,.363),GLASS,.007)
    for a in (-1,1):
        bar((5.98*a,7.592),(3.697*a,10.211),0,.438,.413,RED,.016)
        if not s.lod:continue
        for b in (-1,1):
            bar((6.*a,7.641),(3.716*a,10.27),.221*b,.038,.391,EARTH)
            bar((6.*a,7.641),(3.716*a,10.27),.249*b,.021,.268,RIDGE)
            panel([(3.137*a,9.98),(4.371*a,9.98),(4.45*a,9.366),(4.278*a,9.315)],
                b*.268,.047,RED)
            if s.lod==2:
                for j in range(9):
                    button((a*(5.586-j*.194),8.172+j*.22,.263*b),b,EARTH,.024)

def railing():
    # 2.7 m bays curve independently on the two coastal crossings.
    # A bracket at the left end holds the neighbouring section as well.
    if not s.lod:
        box((0,-.373,0),(2.701,.838,.38),IRON)
        box((0,.064,0),(2.701,.187,.464),LIME)
        box((0,1.034,0),(2.702,.088,.114),LINE)
        box((0,.509,0),(2.701,.062,.072),DARK)
        for x in (-1.35,0):box((x,.572,0),(.071,.936,.091),IRON)
        return
    plate((0,-.394,0),(2.701,.779,.283),WEB)
    for y in (-.777,-.058):
        plate((0,y,0),(2.701,.073,.47),LINE,.008)
    for x in (-1.35,0):
        for a in (-1,1):
            z=.185*a
            plate((x,-.429,z),(.052,.638,.089),IRON)
            plate((x,-.421,.232*a),(.147,.633,.023),LINE)
            if s.lod==2:
                for j in range(5):button((x,-.661+.121*j,.24*a),a,ALLOY,.016)
                for d in (-1,1):
                    for y in (-.775,-.063):
                        button((x+d*.14,y,.229*a),a,IRON,.022)
            bar((x+.057,-.708),(x+1.287,-.091),.174*a,.048,.075,LINE)
    plate((0,.06,0),(2.703,.171,.464),STONE,.012)
    plate((0,.145,0),(2.701,.045,.472),QUARTZ,.009)
    for x in (-1.35,0):
        if s.lod==2:
            cylinder(x,0,0,[(.154,0,''),(.154,.121,WEB),(.196,.121,IRON),
                (.228,.081,OLD),(.277,.075,BRASS),(.29,.055,LINE),
                (.811,.055,IRON),(.825,.066,OLD),(.849,.066,GILT),(.869,.052,IRON),
                (.944,.052,IRON),(.973,.078,LIP),(1.037,.078,LIP),(1.037,0,IRON)],10)
        else:
            box((x,.561,0),(.093,.838,.09),IRON)
        # Elliptical cartouche, mirrored scrolls and fan-shaped pickets.
        mid=x+.675
        for a in (-1,1):
            bar((mid+a*.108,.584),(mid+a*.563,.924),0,.027,.034,BRASS)
            bar((mid+a*.108,.538),(mid+a*.563,.233),0,.027,.034,IRON)
            if s.lod==2:
                for j in range(3):
                    dx=.196+j*.142
                    box((mid+a*dx,.579,0),(.02,.704,.024),DARK)
                button((mid,.569,.044*a),a,GILT,.042)
        if s.lod==2:
            kit.lathe([(-.032,0,''),(-.032,.117,LINE),(-.024,.133,BRASS),
                (.023,.133,BRASS),(.034,.117,OLD),(.034,.092,LIP),
                (.046,.073,LINE),(.046,0,LINE)],12,(mid,.569,0),'z')
        else:
            post((mid,.569,-.031),(mid,.569,.032),.113,OLD,8)
        for a in (-1,1):
            box((x+.675,.568,a*.019),(1.355,.026,.022),IRON)
            # Inset amber reflectors sit in the brass bosses.
            back=a*(.067 if s.lod==2 else .029)
            post((mid,.569,back),(mid,.569,back+a*.014),.031,MARK,6)
    for y in (.229,.914):
        plate((0,y,0),(2.706,.038,.059),WEB,.006)
    plate((0,.989,0),(2.701,.074,.113),LINE,.009)
    plate((0,1.043,0),(2.706,.051,.137),LIP,.017)
    if s.lod==2:
        for a in (-1,1):
            box((0,.984,a*.058),(2.701,.014,.009),BRASS)

def band(points,z,h,d,paint):
    # Continuous rolled girder following the curve, including end caps.
    rows=[]
    for x,y in points:
        rows.append([s.v3((x,y+h*v,z+d*e)) for v,e in
            [(-.5,-.5),(-.5,.5),(.5,.5),(.5,-.5)]])
    for a,b in zip(rows,rows[1:]):
        for i in range(4):
            kit.mesh.faces.new((a[i-1],a[i],b[i],b[i-1])).material_index=s.tint(paint)
    for row in (rows[0],rows[-1]):kit.mesh.faces.new(row).material_index=s.tint(paint)

def course(radius,n,cable):
    points=[]
    for i in range(n+1):
        k=2*i/n-1
        rise=4.15+6.22*k*k if cable else .28+4.54*(1.-k*k)
        points.append((k*radius,rise))
    return points

def hangers(cable):
    for i,(x,y) in enumerate(course(10.8 if cable else 14.35,16,cable)):
        if i in (0,16):continue
        if not cable and abs(abs(x)-10.8)<.18:continue
        width=.11 if cable else .216
        if not s.lod:
            box((x,(y+1.)*.5,0),(.049 if cable else .073,y-1.,.051),IRON)
            continue
        for a in (-1,1):
            z=a*width*.5
            post((x,1.012,z),(x,y,z),.023 if cable else .028,ROPE,8 if s.lod==2 else 5)
            if s.lod==2:
                for dy in (1.176,y-.336):
                    post((x,dy-.107,z),(x,dy+.074,z),.037,BRASS,8)
        plate((x,1.08,0),(.156,.154,width+.091),OLD,.012)
        plate((x,1.164,0),(.122,.023,width+.064),GILT)
        if s.lod==2:
            for a in (-1,1):
                button((x,1.076,a*(width+.085)*.5),a,BRASS,.035)

def bow():
    # White tied arches with flanged edges, ribs, plate splices and
    # adjustable suspenders. Two roadside lamp standards anchor the toes.
    path=course(14.35,[16,32,64][s.lod],False)
    hangers(False)
    if not s.lod:
        band(path,0,.444,.402,CREAM)
        for x,y in path[1:-1]:
            box((x,y+.296,0),(.158,.154,.147),GLASS)
        return
    # Riveted collars seat each lamp standard in the arched web.
    for a in (-1,1):
        x=10.8*a
        h=.28+4.54*(1.-(x/14.35)**2)
        cylinder(x,h,0,[(-.369,0,''),(-.369,.157,SAND),(-.326,.187,OLD),
            (-.281,.187,BRASS),(.257,.156,CREAM),(.291,.188,SAND),
            (.354,.184,BRASS),(.374,.135,OLD),(.374,0,CREAM)],12)
        for b in (-1,1):
            plate((x,h,.199*b),(.343,.454,.067),CREAM,.012,-.441*a)
            if s.lod==2:
                for j in (-1,1):button((x+.042*a*j,h+.101*j,b*.229),b,BRONZE,.039)
    band(path,0,.464,.139,SAND)
    for a in (-1,1):
        band([(x,y+.217*a) for x,y in path],0,.061,.441,CREAM)
        band(path,.073*a,.326,.016,CREAM)
        band([(x,y+.253) for x,y in path],a*.191,.043,.031,GILT)
        band([(x,y-.177) for x,y in path],a*.203,.029,.038,SNOW)
    for i,(x,y) in enumerate(course(14.35,16,False)):
        if i in (0,16):
            plate((x,.264,0),(.811,.261,.508),DARK,.024)
            plate((x,.417,0),(.727,.049,.526),BRASS,.009)
            continue
        plate((x,y,0),(.051,.409,.329),SAND,.006)
        slope=atan2(-9.08*x/14.35,14.35)
        if i%2==0:
            for a in (-1,1):
                plate((x,y,.178*a),(.346,.409,.035),CREAM,.008,slope)
                if s.lod==2:
                    for j in (-1,1):
                        for b in (-1,1):
                            px=x+cos(slope)*.109*j-sin(slope)*.132*b
                            py=y+sin(slope)*.109*j+cos(slope)*.132*b
                            button((px,py,.193*a),a,OLD,.024)
        if s.lod==2:
            for a in (-1,1):plate((x,y,.175*a),(.051,.42,.068),SNOW)
        # Amber guide lights on the upper flange.
        sides=10 if s.lod==2 else 6
        washer((x,y+.234,0),.064,.103,BRONZE,'y',sides)
        washer((x,y+.283,0),.113,.092,GLASS,'y',sides)

def main_cable():
    # Main cable is round in section. The two backstays land on
    # anchors at the ends of the bridge outside the passing lanes.
    path=course(10.8,[16,32,64][s.lod],True)
    hangers(True)
    if not s.lod:
        band(path,0,.184,.176,RED)
        for x,y in path[1:-1]:
            box((x,y+.16,0),(.158,.148,.135),MARK)
    else:
        n=8 if s.lod==1 else 14
        for i,((x,y),(u,v)) in enumerate(zip(path,path[1:])):
            dx=.012
            dy=dx*(v-y)/(u-x)
            post((x-dx,y-dy,0),(u+dx,v+dy,0),.109,RED,n)
        for i,(x,y) in enumerate(course(10.8,16,True)):
            if i in (0,16):continue
            dy=12.44*x/(10.8*10.8)
            post((x-.082,y-.082*dy,0),(x+.082,y+.082*dy,0),.143,OLD,n)
            if s.lod==2:
                for a in (-1,1):
                    post((x+.057*a,y+.057*dy*a,0),(x+.078*a,y+.078*dy*a,0),.156,BRASS,n)
                    button((x,y,.133*a),a,BRONZE,.034)
            washer((x,y+.109,0),.061,.079,IRON,'y',8)
            washer((x,y+.147,0),.115,.084,MARK,'y',10)
    for a in (-1,1):
        start=(10.8*a,10.379,0)
        end=(16.021*a,.377,0)
        post(start,end,.103,ROPE,12 if s.lod else 5)
        if not s.lod:continue
        plate((15.967*a,.318,0),(.511,.411,.464),RED,.026)
        post(end,(15.61*a,1.164,0),.154,EARTH,10)
        for t in (.096,.497,.89):
            x=(10.8+5.221*t)*a
            y=10.379-10.002*t
            post((x-.048*a,y+.092,0),(x+.048*a,y-.092,0),.133,BRASS,10)
            if s.lod==2:
                post((x-.016*a,y+.032,0),(x+.016*a,y-.032,0),.136,OLD,10)

def beams():
    # Cross-girders under the slab. The road surface above is still
    # supplied by the terrain shader for tyre wear and lane markings.
    for x in [-.94,.94]:
        box((x,-.741,0),(.129,.246,5.871),WEB)
        if not s.lod:continue
        for y in [-.864,-.632]:
            plate((x,y,0),(.261,.047,5.873),IRON,.005)
        if s.lod==2:
            for j in range(4):
                z=(j-1.5)*1.427
                plate((x,-.744,z),(.221,.197,.066),EDGE)
                for a in (-1,1):
                    washer((x+.086*a,-.883,z),-.024,.023,ALLOY,'y',6)
    if s.lod:
        for k in (-1,1):
            z=1.479*k
            box((0,-.726,z),(5.405,.191,.087),IRON)
            box((0,-.819,z),(5.41,.034,.176),WEB)
            if s.lod==2:
                post((-2.71,-.805,z+.193),(2.71,-.805,z+.193),.074,OLD,10)
                for x in (-1.47,1.47):
                    post((x,-.634,z+.192),(x,-.824,z+.192),.029,BRONZE)
                    post((x-.036,-.805,z+.193),(x+.036,-.805,z+.193),.091,IRON,10)
    else:box((0,-.683,0),(5.405,.11,.069),IRON)

if __name__=='__main__':
    s.bake([('Rail',railing),('Cutwater',pier),('Lantern',lighthouse),('Tower',tower),
            ('Lintel',portal),('Suspension',main_cable),('Arch',bow),('Soffit',beams)],
           'River Crossings',spacing=26.)
