"""Ceramic corner columns, plated signs and roof details for Gas City.
The center of the side light box (wall at Z=0) is 2.54 metres above grade.
"""
import streetkit as s
from streetkit import box, cylinder, points_profile, washer, post, kit, site, casting
from math import pi, cos, sin, tau

out=site.out=kit.out=casting.out=s.out=s.root/'.build-tools/overnight/diners'
out.mkdir(exist_ok=True,parents=True)
PALE='e2dbc7'
HONEY='c1a285'
IVORY='d4cbb5'
STONE='afa995'
SILL='9b978b'
NAVY='1a3966'
BLUE='254d89'
TEAL='1c535d'
BLACK='191f29'
GAP='19232b'
FOAM='b69d7d'
GRAPE='483154'
VIOLET='593677'
FUCHSIA='be5283'
STEEL='b4b6ac'
NICKEL='dad8c7'
GILT='be975f'
BRONZE='866749'
TIN='717878'
SEA='5ee6e4'
ICE='83cefc'
PINK='ff7fa6'
GOLD='ffde98'
WHITE='fff2cb'
BRIGHT='fff4d8'
WARM='ffbd67'
LIME='dbd4bd'
ADOBE='bc9576'
WASH='efead6'
for mark,values in [(0,[PALE,HONEY,IVORY,FOAM,STONE,SILL]),
                     (1,[NAVY,BLUE,TEAL,GRAPE,VIOLET,FUCHSIA,BLACK]),
                     (2,[STEEL,NICKEL,TIN,BRONZE,GILT]),
                     (3,[SEA,ICE,PINK,GOLD]), (4,[WHITE,BRIGHT,WARM]),
                     (5,[GAP]),(7,[LIME,ADOBE]),(8,[WASH])]:
    site.labels.update({k:mark for k in values})

def slab(p,dimensions,dye,edge=.0,tilt=.0):
    box(p,dimensions,dye,edge if s.lod==2 else 0.,tilt)

def pier(bell):
    # The top roll hides the roof's outer corners at radius .736 m.
    stone,paint,trim,metal,tube=(ADOBE,GRAPE,VIOLET,GILT,PINK) if bell else (LIME,NAVY,TEAL,NICKEL,SEA)
    n=[12,24,40][s.lod]
    if not s.lod:
        cylinder(0,0,0,[(.124,0,''),(.124,.586,paint),(.413,.586,paint),(.431,.519,tube),
            (2.035,.519,stone),(2.076,.601,metal),(2.18,.601,paint),(2.212,.521,tube),(2.824,.521,stone),
            (2.86,.775,trim),(3.22,.775,stone),(3.289,.724,tube),(3.307,0,metal)],n)
        return
    profile=[(.125,0,''),(.125,.57,SILL),(.178,.57,SILL),(.194,.56,IVORY),
             (.201,.568,paint),(.209,.591,metal),(.231,.591,metal),(.246,.588,trim),
             (.328,.588,paint),(.336,.579,metal),(.356,.563,paint),(.388,.563,tube),
             (.396,.547,metal),(.399,.518,GAP),(1.919,.518,stone),(1.938,.544,metal),
             (1.961,.547,metal),(1.972,.571,paint),(2.052,.571,trim),(2.066,.598,metal),
             (2.116,.598,paint),(2.137,.571,metal),(2.165,.571,tube),(2.173,.514,paint),
             (2.527,.514,stone),(2.55,.538,metal),(2.583,.577,paint),(2.649,.577,trim),
             (2.674,.56,metal),(2.712,.56,tube),(2.721,.53,paint),(2.851,.53,stone),
             (2.874,.755,paint),(2.905,.765,metal),(2.99,.765,trim),(3.008,.785,paint),
             (3.032,.785,metal),(3.046,.764,metal),(3.202,.764,IVORY),(3.227,.781,metal),
             (3.267,.781,tube),(3.282,.772,metal),(3.311,.745,IVORY),(3.325,.676,PALE),
             (3.325,.0,STONE)]
    if s.lod==1:
        profile=[profile[i] for i in [0,1,3,6,8,10,11,13,14,17,20,22,23,24,27,29,31,32,35,38,40,43,44]]
    cylinder(0,0,0,profile,n)
    if s.lod==2:
        for i in range(7):
            a=(i-1)*pi/8.
            x,z=cos(a)*.568,sin(a)*.568
            for y in [.298,2.095,2.616]:
                post((x*.996,y,z*.996),(x*1.055,y,z*1.055),.011,metal,6)
        for level in [1.942,2.565,3.174]:
            r=.551 if level<2.8 else .767
            cylinder(0,level,0,[(-.006,r-.01,metal),(-.006,r,metal),(.006,r,metal),(.006,r-.01,TIN),(-.006,r-.01,metal)],n)

def castle_crest(x,y,z,a):
    # Three raised merlons with a glazed door and two rows of battlements.
    slab((x,y-.018*a,z),(.28*a,.174*a,.018),WHITE,.004)
    for side in [-1,0,1]:
        slab((x+.107*a*side,y+.088*a,z),(.067*a,.068*a,.017),WHITE,.003)
        if s.lod==2:
            box((x+.107*a*side,y+.031*a,z+.01),(.019*a,.026*a,.004),NAVY)
    if s.lod:
        slab((x,y-.071*a,z+.012),(.059*a,.067*a,.009),NAVY,.003)
        washer((x,y-.046*a,z+.006),.009,.029*a,NAVY,n=10)
        slab((x,y+.066*a,z+.009),(.297*a,.012*a,.004),GILT,.001)

def hut(x,y,z,size=1.):
    # A little takeaway with a pitched roof, serving hatch and striped awning.
    def enamel(u,v,d,w,h,deep,hue,angle=0.):
        slab((x+size*u,y+size*v,z+size*d),(size*w,size*h,size*deep),hue,.002*size,angle)
    enamel(0.,-.039,.012,.173,.126,.028,WHITE)
    enamel(0.,-.101,.031,.218,.017,.019,GOLD)
    for sign in (-1.,1.):
        enamel(.058*sign,.067,.03,.162,.031,.034,WARM,-sign*.625)
    enamel(0.,-.043,.03,.117,.062,.013,GRAPE)
    if not s.lod:return
    for k in range(-3,4):
        enamel(.022*k,.0,.044,.022,.033,.024,PINK if k%2 else BRIGHT)
    enamel(0.,-.073,.043,.144,.012,.023,GILT)
    if s.lod==2:
        enamel(-.041,-.041,.042,.012,.036,.011,GOLD)
        enamel(.03,-.054,.041,.039,.015,.011,WARM)

def fascia(bell):
    paint,trim,metal,light=(GRAPE,VIOLET,GILT,PINK) if bell else (NAVY,BLUE,NICKEL,SEA)
    if not s.lod:
        box((0,2.54,.069),(3.815,.539,.161),paint)
    else:
        points_profile((0,2.54,0),[
            (-.014,3.797,.507,.043,BLACK),(.055,3.819,.553,.043,BLACK),
            (.088,3.842,.561,.047,metal),(.117,3.842,.561,.047,metal),(.136,3.823,.545,.034,trim),
            (.151,3.799,.533,.029,metal),(.151,3.761,.501,.023,metal),
            (.145,3.735,.484,.019,GAP),(.148,3.721,.467,.018,paint)])
        for i in [-1.,1.]:
            x=1.849*i
            if s.lod==2:
                for y in [2.335,2.745]:
                    washer((x,y,.148),.005,.008,metal,n=6)
        box((-1.308,2.538,.151),(.009,.283,.004),metal)
    if bell:hut(-1.55,2.54,.162)
    else:castle_crest(-1.552,2.54,.158,1.08)
    for side in [-1.,1.]:
        # A plated recess with a continuous glass strip in its reveal.
        slab((side*2.903,2.493,.045),(1.954,.198,.116),trim,.013)
        slab((side*2.91,2.493,.119),(1.92,.046,.055),light,.009)
        if s.lod:
            for j in [-1,1]:
                box((side*2.91,2.493+.081*j,.106),(1.92,.023,.039),metal)
            if s.lod==2:
                for i in range(7):
                    x=(1.982+.29*i)*side
                    box((x,2.493,.123),(.017,.065,.062),metal,.003)
    # Roof edge and water-shedding ledge. The projecting strip at y=2.11
    # remains inside the original canopy extent.
    slab((0,2.108,.272),(8.509,.153,.728),paint,.018)
    slab((0,2.134,.632),(8.475,.032,.026),metal,.005)
    slab((0,2.065,.634),(8.353,.038,.027),light,.004)
    slab((0,2.877,.145),(8.087,.064,.36),metal,.006)
    # Line the edge of the existing 9.6 m roof without cutting through
    # the corner caps. Stop well inside their tangency at either end.
    slab((0,2.989,.313),(7.352,.117,.058),paint,.006)
    slab((0,2.983,.344),(7.335,.062,.018),light,.003)
    slab((0,3.158,.308),(7.46,.092,.055),trim,.009)
    slab((0,3.192,.334),(7.503,.022,.037),metal,.003)
    for side in [-1,1]:
        # Low glazed panels share the palette of the entrance case.
        x=2.915*side
        slab((x,.353,.036),(2.026,.445,.102),paint,.006)
        if s.lod:
            slab((x,.177,.059),(2.038,.063,.108),SILL,.007)
            slab((x,.259,.091),(1.992,.024,.046),metal,.004)
            box((x,.406,.097),(1.909,.203,.038),trim)
            box((x,.405,.118),(1.848,.151,.027),paint)
            for i in [-1,0,1]:
                slab((x+.62*i,.407,.136),(.078,.078,.012),metal,.003,pi*.25)
                box((x+.62*i,.407,.142),(.045,.045,.009),PALE,0.,pi*.25)
    if s.lod==0:return
    box((0,2.024,.314),(8.207,.023,.582),TIN)
    slab((0,2.163,.634),(8.495,.021,.044),trim,.004)
    for j in range(-3,4):
        x=1.145*j
        box((x,2.013,.312),(.013,.018,.539),GAP)
        if s.lod==2 and j%2:
            cylinder(x,2.001,.326,[(0.,0,WHITE),(0.,.062,BRIGHT),(.005,.078,metal),
                                    (.018,.087,metal),(.019,0,BLACK)],14)
    for y in [.468,1.954]:
        box((0,y,.022),(8.292,.057,.051),trim)
        for a in [-1,1]:box((0,y+.032*a,.024),(8.293,.011,.067),metal)

def merlon(x,y,z,w,h,d):
    if not s.lod:
        box((x,y+h*.5,z),(w,h,d),PALE)
        return
    points_profile((x,y,z),[
        (0.,w,d,.021,STONE),(.047,w,d,.021,SILL),(.068,w-.021,d-.022,.017,IVORY),
        (h-.07,w-.021,d-.022,.017,PALE),(h-.052,w+.022,d+.018,.017,STONE),
        (h-.022,w+.022,d+.018,.017,IVORY),(h,w-.031,d-.034,.016,WASH)],'y',1)
    if s.lod==2:
        slab((x,y+h*.45,z+d*.5-.005),(w*.453,h*.601,.021),IVORY,.004)
        slab((x,y+h*.44,z+d*.5+.004),(w*.395,h*.483,.01),PALE,.004)
        box((x,y+h*.48,z+d*.5+.014),(.031,h*.307,.013),BRONZE)

def parapet():
    box((0,3.231,-.042),(7.853,.099,.656),STONE)
    if s.lod:
        slab((0,3.274,-.043),(7.871,.045,.692),IVORY,.009)
        box((0,3.227,.286),(7.84,.012,.025),GILT)
    for j in range(-3,4):
        merlon(1.035*j,3.262,-.074,.57,.423,.687)

def gate(bell):
    if bell:
        # The raised bell sign rides clear of the blue storefront joinery.
        x=-3.28
        slab((x,2.781,.113),(1.614,2.657,.598),GRAPE,.035)
        kit.lathe([(-.161,0,GRAPE),(-.161,.851,GRAPE),(.384,.851,VIOLET),
                   (.399,.821,GILT),(.411,.791,GILT),(.42,.779,GRAPE),(.42,0,GRAPE)],32 if s.lod else 14,(x,3.726,0),'z')
        washer((x,3.527,.417),.068,.748,PINK,n=[14,22,40][s.lod])
        washer((x,3.527,.456),.061,.705,VIOLET,n=[14,22,40][s.lod])
        if s.lod:
            for side in [-1.,1.]:
                slab((x+.725*side,2.158,.423),(.043,1.359,.035),GILT,.008)
                slab((x+.656*side,2.246,.428),(.028,1.173,.036),PINK,.006)
            for y in [1.567,1.646,2.654]:
                slab((x,y,.427),(1.531,.051,.036),GILT,.009)
        hut(x,3.551,.533,3.74)
    else:
        for side in [-1.,1.]:
            x=side*3.74
            slab((x,2.798,.149),(1.337,1.486,.554),PALE,.019)
            for i in [-1,0,1]:merlon(x+.476*i,3.518,.136,.322,.376,.554)
            slab((x,3.086,.457),(1.393,.098,.128),NAVY,.015)
            if s.lod:
                slab((x,3.092,.517),(1.395,.031,.016),ICE,.004)
                slab((x,3.49,.133),(1.392,.071,.625),IVORY,.014)
                for j in range(3):
                    z=.438
                    a=x+.322*(j-1)
                    box((a,3.292,z),(.095,.193,.034),STONE)
                    box((a,3.287,z+.016),(.065,.148,.009),NAVY)
                for j in range(3):
                    length=.876-j*.16
                    slab((x,2.681-.11*j,.436),(length,.06,.033),NAVY,.013)
                    box((x,2.681-.11*j,.453),(length-.043,.024,.009),ICE)
        castle_crest(-1.972,2.621,.58,1.976)

def bake():
    jobs=[('CornerCastle',pier,False),('CornerBell',pier,True),
          ('SideCastle',fascia,False),('SideBell',fascia,True),
          ('FrontCastle',gate,False),('FrontBell',gate,True),('RoofCastle',parapet,None)]
    for k,(key,build,bell) in enumerate(jobs):
        for level in range(3):
            site.detail=casting.lod=s.lod=level
            s.begin()
            if bell is None:build()
            else:build(bell)
            # Editable inventory. Wall elevations face local +Z in the game.
            offset=(4.91*(2*(k%2)-1),0.,(k//2)*4.8)
            obj=casting.finish(key,offset)
            obj['installed']=key
    casting.save('Diner Exteriors',len(jobs)*3)

if __name__=='__main__':bake()
