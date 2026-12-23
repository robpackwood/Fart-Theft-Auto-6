"""Three detail levels of shop display cases, in metres from the wall.
The shop pane, lettering and directional arrows are separate city elements.
"""
from math import pi, cos, sin, tau
import streetkit as s
from streetkit import kit, site, box, cylinder, points_profile, washer, post

out=s.out=s.casting.out=site.out=kit.out=s.root/'.build-tools/overnight/cabinets'
out.mkdir(exist_ok=True,parents=True)
STONE='bdb3a1'
PALE='d4c6af'
GRANITE='797a72'
DARK='252936'
GASKET='17191a'
COPPER='ad8052'
GILT='d6af69'
BRONZE='7d633f'
BRUSHED='969d9c'
CHROME='c6c3b7'
STEEL='555e61'
OAK='7c4c30'
CHERRY='5b3326'
TEAK='96643d'
OLIVE='34524c'
MINT='3d797b'
SEA='154957'
MILL='514843'
IRON='353b3e'
ROSE='834a33'
CITY='393735'
NAVY='183957'
PURPLE='493458'
ENAMEL='264a70'
WISTERIA='745280'
MILK='ffd391'
OPAL='ffe9b9'
AMBER='ffc876'
EGGSHELL='dbd4c1'
CELADON='698c86'
INK='2c4555'
PLUM='624965'

for mark,palette in [
        (0,[STONE,PALE,GRANITE]),(1,[OLIVE,MINT,SEA,MILL,IRON,ROSE,CITY,NAVY,PURPLE,ENAMEL,WISTERIA]),
        (2,[BRUSHED,CHROME,STEEL]),(3,[COPPER,GILT,BRONZE]),(4,[OAK,CHERRY,TEAK]),
        (5,[GASKET,DARK]),(7,[MILK,OPAL,AMBER]),(8,[EGGSHELL,CELADON,INK,PLUM])]:
    site.labels.update({k:mark for k in palette})

# Structure, moulding, pinstripe, enamel face, diffuser
designs={
    'Arcade':(OAK,CHERRY,GILT,'352925',MILK),
    'Paris':(OLIVE,OAK,GILT,'19352d',OPAL),
    'Coast':(MINT,SEA,CHROME,'142e39',OPAL),
    'Foundry':(IRON,MILL,BRUSHED,'302b29',AMBER),
    'Exchange':(CITY,BRONZE,GILT,'20201f',OPAL),
    'Sliders':(NAVY,ENAMEL,CHROME,'122548',OPAL),
    'Burritos':(PURPLE,WISTERIA,CHROME,'331d3d',MILK),
}
site.labels.update({detail[3]:1 for detail in designs.values()})

def panel(center,wh,depth,dye,r=.01):
    x,y,z=center
    w,h=wh
    if not s.lod:
        box(center,(w,h,depth),dye)
        return
    back=z-depth*.5
    front=z+depth*.5
    lip=min(.006,h*.12,w*.12,depth*.26)
    points_profile((x,y,0),[(back,w,h,r,dye),(front-lip,w,h,r,dye),
            (front,w-lip*2,h-lip*2,max(r-lip,.0005),dye)],n=1 if s.lod==1 else 3)

def base(kind,colour,trim,accent):
    # The plinth goes just beneath the walking surface. The recess beneath
    # the projecting sign has no exposed wall or leftover door components.
    stone=GRANITE if kind in ('Foundry','Exchange') else STONE
    box((0,.339,.118),(1.493,.432,.246),trim)
    box((0,.187,.146),(1.552,.126,.319),stone,.008 if s.lod==2 else 0)
    if not s.lod:return
    box((0,.245,.166),(1.534,.026,.285),accent)
    if kind in ('Sliders','Burritos','Coast'):
        tile={'Sliders':INK,'Burritos':PLUM,'Coast':CELADON}[kind]
        box((0,.38,.238),(1.46,.253,.013),GRANITE)
        for i in range(11):
            x=(i-5)*.131
            for j in range(2):
                hue=EGGSHELL if (i+j)%2 and kind!='Coast' else tile
                box((x,.322+.122*j,.255),(.127,.117,.029),hue,.004 if s.lod==2 else 0)
    elif kind=='Foundry':
        box((0,.381,.245),(1.394,.199,.016),GASKET)
        for j in range(4):
            box((0,.31+.046*j,.269),(1.392,.022,.044),STEEL)
        for i in [-1,0,1]:
            box((.648*i,.374,.281),(.034,.221,.029),IRON)
    else:
        for a in [-1,0,1]:
            x=.472*a
            box((x,.376,.253),(.443,.194,.027),accent)
            box((x,.376,.269),(.431,.182,.022),DARK)
            box((x,.376,.283),(.39,.144,.042),colour,.009 if s.lod==2 else 0)
            if s.lod==2:
                if kind=='Exchange':
                    for k in range(-5,6):
                        box((x+.031*k,.376,.308),(.009,.115,.011),BRONZE)
                else:
                    box((x,.376,.307),(.066,.066,.014),accent,.002,pi*.25)
                    washer((x,.376,.314),.009,.018,BRONZE)
    box((0,.488,.144),(1.526,.029,.316),trim)

def directed(plaque,accent,trim):
    # Text spans up to 1.25 m. Chevrons go as far as 0.674 m on either side.
    # Front of inlay at .295. Labels sit at .302 and arrows at .307.
    if s.lod==0:
        box((0,.68,.143),(1.533,.36,.299),plaque)
        return
    points_profile((0,.68,0),[
        (-.009,1.493,.336,.023,trim),(.263,1.554,.36,.041,trim),
        (.281,1.554,.36,.041,accent),(.293,1.528,.337,.031,accent),
        (.292,1.496,.304,.025,GASKET),(.295,1.472,.281,.021,plaque)])
    if s.lod==2:
        for side in [-1,1]:
            for y in [.574,.786]:
                washer((side*.71,y,.294),.005,.009,accent,n=8)
                box((side*.71,y,.299),(.012,.0019,.0016),GASKET,0.,side*.73)

def column(x,kind,colour,trim,accent):
    if kind in ('Arcade','Paris'):
        # Turned wooden pilaster, with a collar and stepped shoe.
        profile=[(.935,0,trim),(.935,.098,accent),(.963,.098,accent),(.978,.081,trim),
                 (1.021,.081,colour),(1.032,.092,trim),(1.046,.091,trim),(1.054,.074,accent),
                 (1.696,.06,colour),(1.708,.084,trim),(1.726,.084,accent),(1.74,.073,trim),
                 (1.77,.091,colour),(1.801,.096,colour),(1.801,.0,trim)]
        if s.lod==1:profile=[profile[i] for i in [0,1,2,7,8,12,13,14]]
        cylinder(x,0,.258,profile,14 if s.lod==2 else 8)
        if s.lod==2:
            for j in range(-2,3):
                a=j*.47
                post((x+sin(a)*.071,1.08,.258+cos(a)*.071),
                     (x+sin(a)*.06,1.669,.258+cos(a)*.06),.005,TEAK if kind=='Arcade' else BRONZE)
    elif kind=='Foundry':
        box((x,1.36,.288),(.14,.85,.086),colour,.006)
        for sign in [-1,1]:
            box((x+.054*sign,1.36,.334),(.016,.842,.027),ROSE)
        if s.lod==2:
            for y in [1.,1.164,1.33,1.738]:
                washer((x,y,.331),.014,.019,BRUSHED,n=6)
    elif kind=='Exchange':
        box((x,1.365,.291),(.142,.858,.093),STONE,.007)
        for j in range(-2,3):
            box((x+j*.023,1.367,.341),(.011,.837,.013),accent)
    else:
        panel((x,1.36,.308),(.142,.872),.086,trim,.04)
        for i in [-1,1]:
            box((x+.045*i,1.361,.354),(.014,.887,.021),accent)
        if kind=='Coast':
            box((x,1.36,.356),(.048,.868,.017),PALE)
        else:
            for k in range(3):
                box((x,1.025+.042*k,.365),(.139,.021,.026),accent)

def light(x,kind,trim,accent,frost):
    # Ribbed glass chimney on a projecting socket, held in a steel cage
    # in the freight district, frosted vertical bars in the financial one.
    if not s.lod:
        box((x,1.461,.319),(.085,.225,.085),frost)
        return
    if kind=='Exchange':
        for j in [-1,0,1]:
            at=1.476-.057*abs(j)
            h=.472-.11*abs(j)
            panel((x+.037*j,at,.381),(.035,h),.057,trim)
            panel((x+.037*j,at,.41),(.027,h-.044),.043,frost)
        return
    if kind in ('Sliders','Burritos'):
        panel((x,1.484,.361),(.128,.32),.068,accent,.056)
        panel((x,1.484,.393),(.108,.3),.036,trim,.047)
        panel((x,1.484,.412),(.087,.279),.024,frost,.04)
        for j in [-1,1]:
            box((x,1.484+j*.067,.426),(.095,.011,.019),accent)
        return
    y=1.505
    z=.396
    box((x,y,.341),(.087,.181,.106),trim,.008)
    end=STEEL if kind=='Foundry' else accent
    tube=[(-.167,0.,end),(-.15,.032,end),(-.144,.032,end),(-.122,.062,trim),(-.111,.062,end),
          (-.105,.047,end),(-.089,.052,frost),(.089,.052,frost),(.105,.047,frost),(.109,.064,end),
          (.125,.064,end),(.147,.032,trim),(.155,.029,end),(.16,0.,end)]
    if s.lod==1:tube=[tube[i] for i in (0,3,4,7,9,10,13)]
    cylinder(x,y,z,tube,12 if s.lod==2 else 6)
    if s.lod==2:
        if kind=='Foundry':
            for i in range(-2,3):
                a=i*pi/4
                post((x+.058*sin(a),y-.114,z+.058*cos(a)),(x+.058*sin(a),y+.114,z+.058*cos(a)),.004,STEEL,5)
            for j in [-1,0,1]:
                cylinder(x,y+j*.062,z,[(-.004,.052,IRON),(-.004,.062,IRON),(.004,.062,IRON),
                                       (.004,.052,IRON),(-.004,.052,IRON)],12)
        else:
            for i in [-1,1]:
                post((x+i*.054,y-.115,z),(x+i*.054,y+.116,z),.004,trim,6)
            washer((x,y+.155,z),.017,.017,accent,'y',8)

def build(kind):
    colour,trim,accent,plaque,frost=designs[kind]
    base(kind,colour,trim,accent)
    directed(plaque,accent,trim)
    # Window edges in metres at x ±.575 and y .956 to 1.764. A separate
    # pane on the city glass material ends at z .366 above this backing.
    box((0,1.362,.151),(1.502,.877,.316),trim)
    box((0,1.361,.304),(1.25,.876,.044),GASKET)
    for x in [-.689,.689]:
        box((x,1.359,.247),(.191,.864,.094),colour)
        if s.lod:column(x,kind,colour,trim,accent)
        light(x,kind,trim,accent,frost)
    shelf=STONE if kind in ('Arcade','Exchange','Paris') else BRUSHED if kind=='Foundry' else PALE
    if not s.lod:
        box((0,.901,.212),(1.574,.106,.431),shelf)
        box((0,1.833,.192),(1.567,.153,.389),colour)
        return
    box((0,.909,.203),(1.576,.104,.438),shelf,.007)
    box((0,.865,.277),(1.532,.036,.183),trim)
    box((0,.89,.42),(1.521,.009,.026),accent)
    for x in [-.591,.591]:
        box((x,1.356,.346),(.073,.849,.087),trim,.004)
        box((x,1.356,.391),(.018,.844,.014),accent)
    box((0,.956,.363),(1.162,.039,.043),colour,.002)
    box((0,1.759,.361),(1.17,.039,.05),colour)
    box((0,1.615,.367),(1.18,.026,.041),trim)
    count={'Arcade':5,'Paris':4,'Foundry':8,'Exchange':6}.get(kind,3)
    for i in range(1,count):
        x=(i/count-.5)*1.135
        box((x,1.676,.373),(.014,.125,.027),accent)
    if s.lod==2 and kind in ('Arcade','Paris'):
        for i in range(count):
            x=((i+.5)/count-.5)*1.135
            box((x,1.68,.383),(.043,.043,.017),accent,0.,pi*.25)
            box((x,1.68,.391),(.028,.028,.009),trim,0.,pi*.25)
    cap=accent if kind=='Foundry' else colour
    panel((0,1.846,.171),(1.567,.109),.398,cap,.019)
    box((0,1.789,.193),(1.515,.04,.405),trim,.005)
    box((0,1.817,.371),(1.524,.017,.026),accent)
    if kind in ('Coast','Sliders','Burritos'):
        for j in range(3):
            panel((0,1.853+.027*j,.372),(1.237-.18*j,.014),.027,accent,.005)
    elif kind=='Foundry':
        for i in range(-5,6):box((i*.119,1.864,.369),(.092,.021,.011),IRON)
    elif kind=='Exchange':
        for i in range(-12,13):box((i*.058,1.864,.373),(.024,.049,.013),accent)
    else:
        box((0,1.896,.196),(1.61,.038,.446),PALE,.008)
        for i in range(-11,12):
            box((i*.066,1.86,.382),(.042,.049,.043),trim,.003 if s.lod==2 else 0)

if __name__=='__main__':
    s.bake([(name,lambda name=name:build(name)) for name in designs],'Shop Displays')
