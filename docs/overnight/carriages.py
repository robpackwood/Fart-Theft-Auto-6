"""Windward & Crosstown. Metres from the Metro floor, +Z toward the cab.
The two lines share all meshes. Tags 29 and 30 receive their route paint
at draw time, tag 26 changes from headlamp to tail light at the terminus.
"""
from math import sin,cos,tau,pi
import streetkit as s
from streetkit import (box,solid,kit,site,casting,washer,cylinder,post,
                       points_profile as stamp)

out=s.out=site.out=kit.out=casting.out=s.root/'.build-tools/overnight/carriages'
out.mkdir(parents=True,exist_ok=True)
LINE='05938d'
FABRIC='137872'
PRIORITY='44699c'
RUBBER='121822'
DARK='0b1120'
COAL='293038'
PALE='e6e5da'
HULL='bdccd1'
NAVY='19354b'
STEEL='8696a0'
ALLOY='c4cfd2'
IRON='404e5b'
GRILLE='23313e'
BRASS='d19746'
GOLD='f4b637'
LAMP='e2faff'
GLASS='132639'
DOTS='070f19'
LENS='bdeeff'
EMBER='ff9416'
STRIPE='ffce47'
RIB='a6b4c1'
PANEL='94a7ae'
LABEL='fcf2cd'
ROTOR='819399'
ARM='202935'
BLADE='10161e'
site.labels.update({ROTOR:31,ARM:32,BLADE:33,LINE:29,FABRIC:30,PRIORITY:20,RUBBER:0,DARK:0,COAL:0,
    PALE:24,HULL:24,NAVY:24,STEEL:2,ALLOY:2,IRON:14,GRILLE:18,BRASS:2,GOLD:24,
    LAMP:3,GLASS:25,DOTS:28,LENS:26,EMBER:16,STRIPE:17,RIB:27,PANEL:23,LABEL:0})

def trim(at,size,paint,r=.005):
    box(at,size,paint,r if s.lod==2 else 0)

def bezel(x,y,z,w,h,r,paint,inside,depth=.032,axis='z',direction=1):
    # Press around the inset with a rolled rim. Avoid coplanar faces.
    d=direction*depth
    b=min(r*.35,.019)
    stamp((x,y,z),[(0,w,h,r,paint),(.76*d,w,h,r,paint),
        (d,w-b,h-b,r-.5*b,paint),(d,w-2*b,h-2*b,r-b,paint),
        (.72*d,w-3*b,h-3*b,r-1.5*b,inside)],axis)

def headlight(a):
    x=a*1.006
    if not s.lod:
        box((x,.606,.349),(.712,.309,.053),DARK)
        box((x,.606,.38),(.466,.099,.019),LENS)
        return
    bezel(x,.606,.311,.743,.359,.139,ALLOY,RUBBER,.072)
    bezel(x,.606,.365,.677,.295,.111,COAL,DARK,.026)
    for dx in [-.154,.068]:
        # Knurled reflector surround, black inner baffle and convex light.
        p=[(.378,0,''),(.378,.103,RUBBER),(.396,.103,IRON),
           (.41,.089,ALLOY),(.41,.082,ALLOY),(.396,.076,RUBBER),
           (.407,.064,STEEL),(.414,.06,LENS),(.425,.038,LENS),(.427,0,LENS)]
        if s.lod==1:p=[p[i] for i in [0,1,3,7,9]]
        kit.lathe(p,24 if s.lod==2 else 10,(x+a*dx,.58,0),'z')
    trim((x-.04*a,.698,.392),(.473,.018,.018),LENS,.006)
    for j in range(3):
        trim((x+.239*a,.559+.043*j,.393),(.041,.026,.024),EMBER)
    if s.lod==2:
        for side in (-1,1):
            for dy in (-.107,.107):
                washer((x+.284*side,.606+dy,.386),.006,.009,STEEL)
        for dx in (-.332,.332):
            washer((x+dx,.606,.378),.009,.012,ALLOY)

def glazing(a):
    x=.653*a
    if not s.lod:
        stamp((x,1.483,0),[(.221,1.213,1.05,.13,RUBBER),(.3,1.193,1.011,.12,GLASS)])
        return
    stamp((x,1.483,0),[(.219,1.255,1.077,.173,DARK),(.261,1.252,1.074,.17,STEEL),
        (.292,1.239,1.063,.162,IRON),(.3,1.222,1.046,.151,RUBBER),
        (.301,1.18,1.004,.13,RUBBER),(.289,1.16,.984,.12,COAL),(.282,1.143,.967,.112,DARK),
        (.287,1.125,.95,.107,GLASS)])
    hub=(a*.956,.93,.343)
    washer((a*.956,.93,.239),.105,.046,IRON,n=12)
    tip=(a*.5,1.294,.353)
    post(hub,tip,.013,ARM)
    post((a*.177,1.202,.319),(a*.872,1.412,.319),.013,BLADE)
    if s.lod==2:
        washer(hub,.016,.023,ALLOY,n=6)
        post((a*.948,.931,.348),(.455*a,1.282,.347),.007,ARM)
        post((a*.274,1.24,.332),(.693*a,1.365,.332),.011,ARM)
        trim(tip,(.059,.037,.066),ARM,.009)
        for b in (-1,1):
            post(tip,(a*(.501+.192*b),1.301+.055*b,.332),.009,ARM)
        for y in (1.097,1.471,1.871):
            washer((1.315*a,y,.235),.014,.011,IRON)

def coupler():
    box((0,-.374,.32),(.495,.309,.449),RUBBER)
    if not s.lod:return
    bezel(0,-.372,.481,.456,.282,.059,STEEL,IRON,.111)
    bezel(0,-.238,.482,.297,.097,.031,COAL,DARK,.134)
    for a in (-1,1):
        kit.lathe([(.558,0,''),(.558,.093,IRON),(.621,.087,STEEL),
           (.628,.061,ALLOY),(.604,.051,COAL),(.603,0,RUBBER)],12,(a*.102,-.393,0),'z')
        points=[(a*x,y,z) for x,y,z in [(.573,-.17,.286),(.522,-.438,.382),
            (.47,-.564,.428),(.407,-.604,.435),(.323,-.587,.435),(.199,-.452,.42)]]
        for p,q in zip(points,points[1:]):post(p,q,.026,RUBBER)
        if s.lod==2:
            post(points[0],points[1],.028,IRON)
            post(points[-1],(a*.281,-.54,.429),.033,BRASS,8)
            for i in range(4):washer((a*(.026+i*.024),-.238,.59),.018,.007,BRASS)

def cab():
    # Compound rolled corners on the body and a contrasting wrap below
    # the windows. The destination board has to stay clear at z=.318.
    stamp((0,1.142,0),[(-.116,2.95,3.01,.238,PALE),(.045,2.953,3.01,.238,PALE),
          (.154,2.893,2.972,.269,PALE),(.202,2.807,2.886,.297,PALE)])
    stamp((0,1.635,0),[(.109,2.885,1.937,.261,NAVY),(.214,2.806,1.881,.254,NAVY),
          (.237,2.746,1.825,.231,DARK)])
    bezel(0,2.231,.228,2.386,.388,.086,STEEL,DOTS,.074)
    stamp((0,.552,0),[(.043,2.964,.782,.173,LINE),(.211,2.932,.725,.148,LINE),
        (.303,2.861,.702,.145,LINE),(.328,2.803,.666,.135,LINE)])
    stamp((0,.09,0),[(.106,2.936,.471,.128,NAVY),(.293,2.877,.454,.106,NAVY),
        (.356,2.775,.391,.087,NAVY)])
    stamp((0,-.202,0),[(.077,2.851,.36,.114,COAL),(.312,2.718,.291,.077,IRON)])
    trim((0,.324,.342),(2.675,.044,.042),PALE,.011)
    if s.lod:
        bezel(0,.614,.323,.632,.353,.157,ALLOY,NAVY,.028)
        bezel(0,.082,.348,2.519,.311,.065,STEEL,GRILLE,.036)
        for i in range(5):
            trim((0,-.017+.05*i,.385),(2.429,.016,.046),IRON,.006)
        for x in (-.533,0,.533):trim((x,.085,.401),(.027,.258,.028),STEEL)
        for y in (1.078,1.8,2.434):washer((0,y,.232),.021,.016,STEEL)
    for a in (-1,1):
        headlight(a)
        glazing(a)
        if s.lod:
            trim((a*1.025,-.194,.318),(.52,.126,.044),RUBBER,.015)
            box((a*1.025,-.194,.342),(.422,.074,.012),STRIPE)
            for i in range(4):
                x=a*(.769+.113*i)
                trim((x,.083,.407),(.061,.289,.053),IRON,.009)
                if s.lod==2:
                    for y in (-.021,.178):washer((x,y,.431),.012,.014,STEEL,n=6)
            for i in range(3):trim((a*.462,.561+i*.053,.332),(.176,.016,.015),ALLOY)
    coupler()
    # Locked crew door faces inwards. Separate light for the warning.
    trim((0,1.073,-.145),(1.375,2.169,.098),HULL,.024)
    trim((0,2.116,-.231),(1.34,.247,.133),DARK,.032)
    if s.lod:
        bezel(0,1.319,-.164,.947,.851,.131,IRON,NAVY,.074,direction=-1)
        trim((0,.299,-.195),(1.12,.469,.026),PANEL)
        trim((.503,.944,-.249),(.032,.359,.076),ALLOY)
        trim((0,1.938,-.21),(.82,.021,.026),LAMP)

def leaf():
    # Sliding leaf. The transparent insert is a separate moving child.
    box((0,.417,0),(.052,.802,.828),RIB)
    box((0,1.893,0),(.052,.183,.828),HULL)
    for b in (-1,1):
        box((0,1.318,.369*b),(.051,1.08,.095),HULL)
        box((0,1.006,.398*b),(.084,1.976,.035),RUBBER)
    for a in (-1,1):
        box((a*.028,.628,0),(.013,.32,.758),LINE)
        box((a*.03,.773,0),(.014,.025,.758),PALE)
        if not s.lod:continue
        # Fully rounded glazing gasket with a thin stainless reveal.
        stamp((0,1.316,0),[(.015*a,.721,1.107,.125,HULL),(.032*a,.721,1.107,.125,STEEL),
            (.037*a,.687,1.075,.113,ALLOY),(.04*a,.675,1.062,.109,RUBBER),
            (.04*a,.588,.958,.074,RUBBER),(.023*a,.569,.945,.071,COAL),
            (.003*a,.564,.932,.07,DARK),(.003*a,.701,1.09,.115,COAL),
            (.015*a,.721,1.107,.125,HULL)],'x',cap=False)
        bezel(.023*a,1.92,0,.514,.092,.042,IRON,DARK,.019,'x',a)
        for j in range(7):
            trim((.041*a,1.92,(j-3)*.052),(.009,.028,.038),EMBER,.004)
        trim((.029*a,.214,0),(.011,.358,.696),STEEL)
        box((.036*a,.208,0),(.008,.274,.613),RIB)
        box((.041*a,.077,0),(.005,.06,.616),STRIPE)
        for b in (-1,1):
            box((.029*a,1.306,.368*b),(.012,1.027,.019),GOLD)
        if s.lod==2:
            for b in (-1,1):
                for y in (.057,.359,1.932):
                    washer((a*.033,y,.324*b),a*.006,.011,ALLOY,'x',6)
            # Emergency release plate and guarded pushbutton.
            bezel(.033*a,.624,0,.176,.197,.036,ALLOY,NAVY,.009,'x',a)
            for d,r,c in [(.04,.072,COAL),(.045,.052,GOLD),(.049,.034,PALE)]:
                washer((d*a,.621,0),a*.006,r,c,'x',16)

def seat(z,dye):
    if not s.lod:
        box((1.077,.456,z),(.466,.135,.547),dye)
        box((1.228,.695,z),(.102,.376,.548),dye)
        return
    # A single moulded shell, cupped across the width. The seat crown
    # stays at .53 m to match the existing passenger rig's sitting pose.
    section=[(.84,.423),(.824,.463),(.832,.516),(.874,.543),(.924,.547),
        (1.055,.527),(1.117,.519),(1.143,.543),(1.14,.594),(1.136,.685),
        (1.159,.799),(1.173,.874),(1.201,.906),(1.252,.9),(1.276,.879),
        (1.279,.817),(1.252,.598),(1.255,.443),(1.206,.404),(.902,.4)]
    # Side reveal, rolled piping, broad bolster, seat centre.
    rings=[(-.279,.023,.91),(-.272,.011,1),(-.26,0,1),(-.251,0,.97),
           (-.222,.0,.73),(-.157,0,.34),(0,0,0)]
    if s.lod==1:rings=[(-.274,.014,.65),(-.24,0,1),(0,0,0)]
    prev=None
    for dz,inset,swell in rings+[(-d,r,b) for d,r,b in reversed(rings[:-1])]:
        ring=[]
        for i,(x,y) in enumerate(section):
            if s.lod==1 and i in (1,4,5,8,10,13,15,16):continue
            x+=(1.06-x)*inset*3.9-swell*.029*(7<=i<=12)
            y+=(.646-y)*inset*3.4+swell*.022*(2<=i<=7)
            ring.append(s.v3((x,y,z+dz)))
        if prev:
            for j in range(len(ring)):
                face=kit.mesh.faces.new((prev[j-1],prev[j],ring[j],ring[j-1]))
                face.material_index=s.tint(NAVY if abs(dz)>.273 or j==0 else dye)
        else:kit.mesh.faces.new(ring).material_index=s.tint(NAVY)
        prev=ring
    kit.mesh.faces.new(ring).material_index=s.tint(NAVY)
    if s.lod==2:
        # Seat shell rim and end moulding.
        trim((1.056,.393,z),(.45,.064,.56),NAVY,.022)
        trim((.837,.42,z),(.044,.052,.501),HULL,.016)

def grab(z):
    # Closed folded strap with a moulded lower handle. Everything is
    # attached at the chrome rail, below the station diagrams.
    x=.706
    trim((x,2.005,z),(.023,.129,.042),COAL,.004)
    if s.lod==2:
        washer((x-.032,2.061,z),.063,.037,IRON,'x',12)
        washer((x-.027,1.951,z),.054,.023,STEEL,'x',10)
        washer((x-.031,1.951,z),.009,.011,ALLOY,'x')
        trim((x-.013,2.005,z),(.006,.059,.023),STEEL)
    for a in (-1,1):
        post((x,1.953,z),(x,1.833,z+a*.073),.012,GOLD,8)
        if s.lod==2:post((x,1.833,z+a*.073),(x,1.818,z+a*.055),.015,GOLD,8)
    post((x,1.825,z-.073),(x,1.825,z+.073),.015,GOLD,8)
    if s.lod==2:
        post((x,1.825,z-.05),(x,1.825,z+.05),.016,COAL,10)

def bench():
    trim((1.103,.28,0),(.368,.213,3.455),IRON,.021)
    if s.lod:
        trim((.906,.268,0),(.029,.148,3.309),GRILLE)
        for i in range(5):
            box((.884,.211+i*.028,0),(.025,.009,3.313),STEEL)
        for v in (-1.331,-.442,.442,1.331):
            trim((1.056,.114,v),(.317,.204,.103),COAL)
        box((.858,.358,0),(.05,.017,3.385),LINE)
    for i in range(6):
        seat((i-2.5)*.571,PRIORITY if i in (0,5) else FABRIC)
    for a in (-1,1):
        z=a*1.889
        trim((1.047,.54,z),(.509,.674,.058),HULL,.021)
        if not s.lod:continue
        for b in (-1,1):
            bezel(1.038,.536,z+.025*b,.421,.529,.059,ALLOY,PANEL,.019,'z',b)
            if s.lod==2:
                trim((1.038,.675,z+.042*b),(.361,.041,.011),LINE)
                for j in (-1,1):washer((1.038+.153*j,.34,z+.034*b),.009*b,.012,STEEL)
        cylinder(.776,0,z,[(.016,0,''),(.016,.061,STEEL),(.044,.061,ALLOY),
            (.089,.026,IRON),(.173,.026,STEEL),(.183,.026,COAL),
            (.868,.026,GOLD),(.897,.036,ALLOY),(.949,.036,STEEL),
            (.963,.024,COAL),(1.87,.024,GOLD),(1.887,.024,COAL),
            (2.126,.024,ALLOY),(2.14,.057,IRON),(2.179,.057,STEEL),
            (2.179,0,IRON)],12 if s.lod==2 else 6)
        post((.776,.921,z),(1.297,.921,z),.024,ALLOY,10)
        post((.784,2.013,z),(.693,2.063,z),.017,STEEL)
        if s.lod==2:
            for x in (.846,1.227):post((x,.845,z),(x,.92,z),.016,IRON)
            post((.871,.924,z),(1.214,.924,z),.026,GOLD,12)
    if s.lod:
        # The centre strap sits in the gap between the two middle stops.
        for z in (-1.275,-.128,1.275):grab(z)
        for z in (-.861,.861):
            post((.706,2.055,z),(.706,2.159,z),.014,ALLOY)
            if s.lod==2:
                washer((.706,2.121,z),.039,.046,IRON,'y',10)
                washer((.673,2.061,z),.062,.033,STEEL,'x',10)

def ceiling():
    # Work down from the original headliner at 2.1815. The fixtures
    # and hanging straps have dedicated clearances above the aisle.
    box((0,2.175,0),(1.073,.037,10.318),STEEL)
    for a in (-1,1):
        box((.504*a,.022,0),(.032,.009,10.344),LABEL)
        if s.lod:
            box((.534*a,.022,0),(.018,.008,10.345),LINE)
            post((.706*a,2.061,-4.884),(.706*a,2.061,4.884),.021,ALLOY,10)
            trim((.722*a,2.162,0),(.394,.051,10.319),IRON)
            box((1.098*a,2.169,0),(.067,.026,10.307),LINE)
        for j in range(-3,4):
            z=1.464*j
            trim((.715*a,2.14,z),(.252,.05,1.422),ALLOY,.012)
            trim((.715*a,2.119,z),(.179,.026,1.332),LAMP,.008)
            if s.lod:
                box((.941*a,2.146,z),(.165,.031,1.409),GRILLE)
                if s.lod==2:
                    for i in range(4):
                        box(((.889+.032*i)*a,2.129,z),(.014,.018,1.404),ALLOY)
                    box((.716*a,2.104,z),(.185,.008,.019),STEEL)
                    washer((.557*a,2.146,z+.689),-.021,.011,ALLOY,'y')
    if not s.lod:return
    for j in range(-3,4):
        z=j*1.465
        trim((0,2.156,z),(1.034,.036,1.437),PALE,.01)
        if s.lod==2:
            for a in (-1,1):
                for b in (-1,1):washer((.433*a,2.139,z+.627*b),-.008,.014,STEEL,'y')
        if j%2==0:
            cylinder(0,2.139,z,[(.002,0,''),(.002,.132,ALLOY),(-.019,.132,STEEL),
                (-.031,.111,HULL),(-.031,.094,ALLOY),(-.029,0,GRILLE)],20)
            if s.lod==2:
                for i in range(-3,4):box((i*.021,2.107,z),(.008,.007,.17-.012*abs(i)),STEEL)

def bogie():
    # Keep tread centres on the existing +/-726 mm rails. The inner
    # flange sits beside the rail and the running face reaches y=-.955.
    box((0,-.468,0),(1.174,.23,1.972),COAL)
    for a in (-1,1):
        z=.722*a
        post((-1.092,-.64,z),(1.092,-.64,z),.103,IRON,8)
        for b in (-1,1):
            orbit=[(.603,0,''),(.603,.321,IRON),(.624,.331,STEEL),(.647,.329,IRON),
                (.663,.315,ALLOY),(.8,.315,STEEL),(.812,.296,ALLOY),(.812,.247,IRON),
                (.783,.228,COAL),(.77,.157,RUBBER),(.819,.118,IRON),(.828,0,IRON)]
            if s.lod<2:orbit=[orbit[i] for i in [0,4,5,7,9,11]]
            kit.lathe([(x*b,r,c) for x,r,c in orbit],[8,12,24][s.lod],(0,-.64,z))
            if not s.lod:continue
            # Axle box with a turned cap and keeper bolts.
            trim((.978*b,-.611,z),(.221,.291,.295),IRON,.028)
            kit.lathe([(1.069*b,0,''),(1.071*b,.139,IRON),(1.12*b,.129,STEEL),
                (1.127*b,.105,ALLOY),(1.127*b,.08,COAL),(1.143*b,.059,STEEL),
                (1.143*b,0,IRON)],16 if s.lod==2 else 8,(0,-.64,z))
            if s.lod==2:
                for j in range(6):
                    t=tau*j/6
                    washer((1.122*b,-.64+.095*cos(t),z+.095*sin(t)),b*.013,.014,STEEL,'x',6)
                post((1.012*b,-.717,z-.16*a),(1.012*b,-.434,z-.384*a),.032,COAL,8)
                post((1.012*b,-.559,z-.288*a),(1.012*b,-.434,z-.384*a),.037,ALLOY,8)
    for b in (-1,1):
        trim((.993*b,-.435,0),(.205,.15,1.97),IRON,.031)
        if not s.lod:continue
        trim((.966*b,-.624,0),(.225,.269,.558),COAL,.032)
        trim((1.094*b,-.51,0),(.074,.269,.513),STEEL,.018)
        box((1.14*b,-.495,0),(.035,.096,.269),STRIPE)
        for a in (-1,1):
            x=1.111*b
            z=.396*a
            cylinder(x,-.716,z,[(0,0,''),(0,.092,IRON),(.041,.092,STEEL),
                (.044,.062,COAL),(.272,.062,RUBBER),(.274,.099,STEEL),
                (.313,.099,IRON),(.313,0,IRON)],10)
            if s.lod==2:
                for i in range(6):
                    cylinder(x,-.671+i*.036,z,[(0,.059,COAL),(.007,.081,IRON),
                        (.018,.081,STEEL),(.025,.06,IRON)],10)
                for j in (-1,1):
                    washer((1.131*b,-.606,.224*j),b*.013,.016,IRON,'x',6)
    # Centre the secondary suspension beneath the carriage bolster.
    if s.lod:box((0,-.369,0),(2.379,.114,.529),IRON)

def cooler():
    trim((0,2.701,0),(1.506,.177,2.721),IRON,.046)
    trim((0,2.778,0),(1.478,.085,2.68),HULL,.028)
    if not s.lod:return
    for a in (-1,1):
        z=.659*a
        cylinder(0,2.815,z,[(.0,0,''),(.0,.472,IRON),(.031,.472,STEEL),
            (.053,.453,ALLOY),(.053,.421,STEEL),(.019,.414,IRON),
            (.017,0,GRILLE)],28 if s.lod==2 else 14)
        cylinder(0,2.829,z,[(0,0,''),(0,.103,IRON),(.035,.103,STEEL),(.044,.086,ALLOY),(.044,0,STEEL)],12)
        if s.lod:
            for j in range(9):
                # Scimitar blades below a fixed wire guard.
                t=j*tau/9
                shape=[(.067,0),(.237,-.026),(.386,.002),(.403,.12),(.213,.066),(.047,.028)]
                pts=[(u*cos(t)-v*sin(t),y,z+v*cos(t)+u*sin(t)) for y in (2.836,2.846) for u,v in shape]
                solid(pts,[tuple(range(6)),tuple(range(11,5,-1))]+
                    [(i,(i+1)%6,(i+1)%6+6,i+6) for i in range(6)],ROTOR)
        if s.lod==2:
            for j in range(6):
                t=j*pi/3
                post((.083*cos(t),2.876,z+.083*sin(t)),(.451*cos(t),2.876,z+.451*sin(t)),.009,ALLOY)
            for r in (.148,.231,.311,.387):
                cylinder(0,2.859,z,[(0,r,IRON),(.008,r+.006,STEEL),
                    (.013,r,ALLOY),(.008,r-.006,STEEL),(0,r,IRON)],32)
        for b in (-1,1):
            x=b*.589
            trim((x,2.825,z),(.156,.03,1.111),GRILLE)
            for i in range(13 if s.lod==2 else 6):
                box((x,2.845,z-.478+i*(.08 if s.lod==2 else .187)),(.177,.026,.023),STEEL)
            if s.lod==2:
                for i in range(5):
                    washer((b*.705,2.809,z-.504+i*.253),.019,.016,STEEL,'y',6)
    trim((0,2.831,0),(1.333,.051,.103),ALLOY,.019)

def gangway():
    # A flexible pleated connection fills the gap between car ends.
    # The doorway retains the original clear path for players.
    box((0,-.021,0),(1.433,.108,.742),IRON)
    box((0,2.242,0),(2.855,.24,.53),RUBBER)
    for a in (-1,1):
        box((a*1.036,1.081,0),(.817,2.217,.462),COAL)
        if not s.lod:continue
        for b in (-1,1):
            z=b*.264
            trim((a*1.038,1.118,z),(.821,2.307,.116),HULL,.009)
            bezel(a*1.037,1.298,z+b*.051,.679,1.104,.097,STEEL,NAVY,.033,'z',b)
            trim((a*1.04,.419,z+b*.062),(.702,.369,.028),PANEL)
            post((a*.674,.038,z+b*.076),(a*.674,2.172,z+b*.076),.024,GOLD,10)
            if s.lod==2:
                for y in (.213,1.029,1.963):
                    post((a*.674,y,z+b*.076),(a*.787,y,z+b*.036),.019,STEEL)
            trim((a*1.453,1.14,.207*b),(.066,2.356,.038),ALLOY)
        for j in range(-3,4):
            z=j*.055
            box((a*1.449,1.102,z),(.074,2.408,.031),IRON)
            box((a*.636,1.081,z),(.081,2.163,.031),RUBBER)
            if s.lod==2:
                for y in (.059,2.148):box((a*1.481,y,z),(.023,.038,.031),STEEL)
    if s.lod:
        for j in range(-4,5):
            box((0,.033,j*.074),(1.236,.011,.046),STEEL)
            box((0,2.109,j*.06),(1.24,.063,.039),COAL)
        for a in (-1,1):
            trim((0,2.139,a*.296),(1.427,.105,.057),IRON)
            trim((0,2.119,a*.328),(.787,.037,.029),LAMP)

def window_bay():
    # Two windows, inboard seals, outer belt moulding and sliding air
    # vents. The inset is hollow. The existing wet glass lies at x=1.377.
    for a in (-1,1):
        z=a*.946
        profile=[(1.269,1.69,1.04,.147,NAVY),(1.254,1.675,1.027,.14,STEEL),
            (1.24,1.653,1.005,.129,ALLOY),(1.24,1.611,.963,.108,IRON),
            (1.268,1.548,.904,.099,RUBBER),(1.363,1.531,.892,.093,COAL),
            (1.394,1.531,.892,.093,RUBBER),(1.455,1.557,.918,.103,IRON),
            (1.468,1.579,.94,.114,RUBBER),(1.473,1.616,.976,.132,COAL),
            (1.479,1.642,1.003,.134,ALLOY),(1.472,1.668,1.025,.141,STEEL),
            (1.451,1.694,1.047,.146,NAVY),(1.269,1.69,1.04,.147,NAVY)]
        if not s.lod:profile=[profile[i] for i in (0,4,7,12,13)]
        elif s.lod==1:profile=[profile[i] for i in (0,2,4,5,7,8,10,12,13)]
        stamp((0,1.386,z),profile,'x',cap=False)
        if not s.lod:continue
        for x in (1.319,1.411):
            trim((x,1.654,z),(.061,.041,1.55),STEEL)
            trim((x,1.642,z),(.063,.011,1.548),IRON)
            for b in (-1,1):
                trim((x,1.659,z+.636*b),(.071,.053,.108),COAL)
                if s.lod==2:
                    trim((x,1.68,z+.636*b),(.071,.019,.083),ALLOY)
        trim((1.236,.912,z),(.067,.035,1.584),HULL)
        if s.lod==2:
            for b in (-1,1):
                for j in (-1,1):
                    washer((1.472,1.386+b*.488,z+j*.649),.011,.009,IRON,'x')
                    washer((1.243,1.386+b*.487,z+j*.651),-.009,.008,STEEL,'x')
                trim((1.442,1.789,z+.634*b),(.044,.021,.103),GOLD)
                trim((1.446,1.776,z+.634*b),(.033,.011,.048),RUBBER)
    if not s.lod:return
    for z in (-1.838,0,1.838):
        trim((1.455,.211,z),(.037,.443,.037),STEEL)
        trim((1.461,1.389,z),(.028,.984,.047),IRON)
        if s.lod==2:
            for y in (.034,.389,.979,1.815):
                washer((1.47,y,z),.012,.012,ALLOY,'x',6)

if __name__=='__main__':
    s.bake([('Cab',cab),('Leaf',leaf),('Bench',bench),('Ceiling',ceiling),
        ('Bogie',bogie),('Cooler',cooler),('Gangway',gangway),('Bay',window_bay)],'Metro Cars',spacing=3.4)
