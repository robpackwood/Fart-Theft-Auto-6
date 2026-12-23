"""Cycles pack shots of Gas City products, with editable studio lighting."""
from displays import (kit, w, scene, ROOT, bpy, block, bead, cord, rail, curve, ring,
    poly, grid, set_finish, area, METAL, PORCELAIN, CLOTH, WOOD)
from mathutils import Vector, Matrix
from math import cos, sin, pi, tau, sqrt
import random
import sys

out=ROOT/'.build-tools/overnight/billboards'
out.mkdir(parents=True,exist_ok=True)
JET='14141a'
EBONY='342638'
AQUA='14a8ac'
BLUSH='f98886'
RED='cc232a'
GOLD='efa52f'
SILVER='ccdade'
IVORY='fff7dc'
TEAL='045367'
BLUE='163855'
TAN='da7c39'
BROWN='652717'
DARK='391c19'
rng=random.Random(3107)
w.plane=0

def xyz(x,y,z):return Vector((x,-z,y))
def round_part(name,x,y,z,profile,dye,tag=2,axis='y',n=64):
    if name in ('Performance tyre','Machined wheel','Raised lettering band','Perforated baffle'):
        coord=[(r*sin(j*tau/n),h,r*cos(j*tau/n)) for h,r in profile for j in range(n)]
        faces=[(k*n+j,k*n+(j+1)%n,m*n+(j+1)%n,m*n+j) for k in range(len(profile))
               for m in [(k+1)%len(profile)] for j in range(n)]
        obj=kit.piece(name,coord,faces,dye,tag,rounded=True)
    else:
        obj=kit.turned(name,(0,0,0),profile,n,dye,tag,rounded=True)
    obj.location=xyz(x,y,z)
    if axis=='z':obj.rotation_euler.x=pi*.5
    if axis=='x':obj.rotation_euler.y=pi*.5
    return obj

def disc(name,x,y,z,r,depth,dye,tag=2,axis='z'):
    d=depth*.5
    t=min(.007,d*.47,r*.13)
    profile=[(-d,r*.77),(-d,r-t),(-d+t,r),(d-t,r),(d,r-t),(d,r*.71),(d,.002)]
    return round_part(name,x,y,z,profile,dye,tag,axis,48)

def shift(first,origin,axis,angle):
    p=xyz(*origin)
    move=Matrix.Translation(p)@Matrix.Rotation(angle,4,axis)@Matrix.Translation(-p)
    bpy.context.view_layer.update()
    for obj in list(kit.group.objects)[first:]:obj.matrix_world=move@obj.matrix_world

def coffee():
    round_part('Saucer',0,0,0,[(.007,.213),(.002,.246),(.004,.267),(.018,.279),(.061,.469),
        (.082,.495),(.091,.491),(.09,.473),(.049,.31),(.039,.21),(.039,.002)],IVORY,PORCELAIN)
    ring(0,.084,0,.458,.004,GOLD)
    round_part('Espresso cup',0,.037,0,[(0,.139),(.003,.161),(.018,.167),(.037,.165),
        (.08,.221),(.162,.276),(.256,.298),(.348,.308),(.372,.303),(.375,.294),
        (.361,.282),(.299,.26),(.03,.003)],RED,PORCELAIN,n=96)
    curve('Glazed loop',[(.262+.183*cos(a),.258+.116*sin(a)+.039*cos(a),0)
        for a in [-1.69+i*3.29/45 for i in range(46)]],.032,RED,PORCELAIN)
    ring(0,.406,0,.297,.008,GOLD)
    disc('Dark roast',0,.377,0,.288,.022,'7d3914',2,'y')
    disc('Crema',0,.389,0,.271,.006,'bc6631',0,'y')
    for i in range(3):
        def leaf(u,v):
            a=u*tau
            return (.012+(1-v)*(.159-i*.046)*sin(a)**3,.393+i*.0015,
                    .017+i*.046-(1-v)*.0082*(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a)))
        grid('Milk heart',leaf,64,5,IVORY if i!=1 else TAN,0,.0008)
    for i in range(90):
        a=rng.random()*tau
        r=rng.uniform(.23,.279)
        size=rng.uniform(.002,.007)
        bead('Microfoam',r*cos(a),.393,r*sin(a),(size,size*.41,size),TAN if i%2 else BROWN)
    for x,z in [(.054,.34),(.169,.332),(-.05,.377)]:
        bead('Roast',x,.096,z,(.062,.037,.042),DARK,17)
        curve('Crease',[(x+.053*t,.131-.019*t*t,z+.006*sin(t*3)) for t in [j/12 for j in range(-12,13)]],.003,TAN)

def broadcast():
    # Ribs surround a perforated capsule on a brass shock mount.
    disc('Weighted foot',0,.056,0,.269,.075,JET,2,'y')
    ring(0,.069,0,.265,.008,GOLD)
    round_part('Swivel',0,.088,0,[(0,.137),(.035,.113),(.056,.046),(.207,.043),(.219,.082),(.258,.08)],SILVER,METAL)
    for y in [.166,.171,.278,.301]:ring(0,y,0,.045,.006,GOLD)
    curve('Yoke',[(-.301,.714,0),(-.301,.398,0),(-.274,.351,0),(-.218,.324,0),(.218,.324,0),
        (.274,.351,0),(.301,.398,0),(.301,.714,0)],.026,GOLD,METAL)
    block('Silk screen',0,.693,0,.452,.634,.343,TEAL,17,.142)
    for i in range(36):
        x=(i-17.5)*.011
        z=.174-max(0.,abs(x)-.095)**2*4.55
        block('Grille thread',x,.702,z,.0021,.425,.003,JET)
    for i in range(10):
        y=.459+i*.052
        span=.477-max(0.,abs(y-.693)-.147)**2*6.6
        block('Die cast fin',0,y,0,span,.024,.376,SILVER,METAL,.011)
    block('Dome',0,.989,0,.404,.106,.311,SILVER,METAL,.051)
    block('Heel',0,.421,0,.394,.081,.315,SILVER,METAL,.039)
    block('Spine',0,.689,.19,.048,.582,.031,GOLD,METAL,.012)
    for s in [-1,1]:
        disc('Knurl',s*.287,.694,0,.079,.137,SILVER,METAL,'x')
        disc('Yoke screw',s*.356,.694,0,.058,.012,GOLD,METAL,'x')
    disc('Badge',0,.697,.212,.077,.018,GOLD,METAL)
    disc('Badge inset',0,.697,.223,.064,.012,RED)
    for i in range(5):block('Meter',(i-2)*.016,.698,.23,.008,.076-.021*abs(i-2),.006,IVORY)

def muffler():
    round_part('Silencer shell',0,0,-.45,[(0,.209),(.018,.241),(.042,.256),
        (.621,.256),(.66,.238),(.672,.207)],SILVER,METAL,'z').scale.x=1.34
    for z in (-.404,-.337,.097,.159):
        round_part('Welded strap',0,0,z,[(0,.257),(.005,.264),(.023,.264),(.027,.256)],
            GOLD if z>0 else BLUE,METAL,'z').scale.x=1.34
    for s in (-1,1):
        x=s*.162
        round_part('Turned outlet',x,0,.179,[(0,.104),(.178,.105),(.226,.139),(.242,.143),
            (.433,.143),(.439,.138),(.437,.122),(.42,.119),(.376,.119)],SILVER,METAL,'z')
        disc('Bore',x,0,.56,.12,.01,JET,0)
        for r in (.091,.068,.044):
            round_part('Perforated baffle',x,0,.562,[(0,r),(.012,r),(.015,r-.005),(.01,r-.008),(0,r-.008)],'47404b',METAL,'z')
        for t in range(18):
            a=t*tau/18
            bead('Rolled lip',x+.129*cos(a),.129*sin(a),.617,(.007,.007,.003),BLUE,METAL)
    round_part('Intake',0,0,-.717,[(0,.102),(.22,.102),(.268,.14)],SILVER,METAL,'z')

def club():
    for x in (-.288,.288):
        for z in (-.213,.266):
            round_part('Walnut feet',x,0,z,[(.0,.031),(.012,.041),(.101,.052),(.114,.063)],DARK,WOOD)
            ring(x,.024,z,.044,.007,GOLD)
    block('Plinth',0,.172,0,.741,.174,.675,'79132b',CLOTH,.074)
    block('Wing back',0,.529,-.266,.735,.784,.257,'a01429',CLOTH,.124,-.116)
    block('Seat cushion',0,.298,.099,.589,.197,.573,RED,CLOTH,.095)
    for s in (-1,1):
        x=.341*s
        block('Side bolster',x,.365,.015,.159,.414,.666,'a9142d',CLOTH,.075)
        block('Rolled arm',x,.541,.027,.192,.181,.701,RED,CLOTH,.09)
        for i in range(15):
            a=tau*i/15.
            bead('Tack',x+.058*cos(a),.531+.058*sin(a),.368,(.01,.01,.009),GOLD,METAL)
    for row in range(3):
        for k in range(4-row%2):
            x=(k-1.5+.5*(row%2))*.131
            y=.512+row*.128
            bead('Covered button',x,y,-.132-.117*(y-.53),(.018,.017,.014),GOLD,METAL)
    for k in range(15):bead('Nailhead trim',.042*(k-7),.167,.34,(.009,.009,.009),GOLD,METAL)

def wheel():
    round_part('Performance tyre',0,0,0,[(-.182,.302),(-.212,.371),(-.19,.47),(-.162,.494),
        (-.11,.501),(.10,.501),(.167,.486),(.20,.45),(.208,.391),(.188,.342),(.168,.32),(-.18,.306)],JET,17,'z',100)
    for k in range(66):
        a=tau*k/66
        for s in [-1,1]:
            curve('Tread block',[(.502*cos(a+d),.502*sin(a+d),s*z) for d,z in [(0,.004),(.012,.1),(.05,.159)]],.01,'272830')
    for r in [.363,.395,.404,.469]:
        round_part('Raised lettering band',0,0,.194 if r<.44 else .17,[(0,r),(.009,r+.002),(.016,r-.005),(0,r-.008)],'313036',0,'z')
    round_part('Machined wheel',0,0,0,[(-.16,.329),(.199,.348),(.21,.334),(.211,.314),(.19,.304),(-.16,.303)],SILVER,METAL,'z')
    disc('Rotor',0,0,.104,.282,.048,'78818c',METAL)
    block('Caliper',.214,0,.149,.107,.253,.063,RED,2,.03)
    for k in range(10):
        a=tau*k/10
        for r in [.22,.248]:
            for j in range(3):
                b=a+.171*j+.05*r
                disc('Drilled rotor',r*cos(b),r*sin(b),.129,.009,.004,JET,0)
        first=len(kit.group.objects)
        poly('Split spoke',[(x,y,.159+y*.147) for x,y in [(-.042,.081),(.023,.058),(.064,.326),(.021,.327)]],SILVER,METAL,.039)
        shift(first,(0,0,0),'Y',a)
        if k%2==0:disc('Lug',.092*cos(a),.092*sin(a),.221,.016,.031,GOLD,METAL)
    disc('Hub',0,0,.156,.129,.096,SILVER,METAL)
    disc('Center cap',0,0,.21,.071,.035,BLUE)
    disc('Stamp',0,0,.23,.045,.016,GOLD,METAL)

def coach(cab):
    # Front faces +Z. Wrap the stripe and the paired fender lights onto
    # both sides, so alternate camera angles still show a complete car.
    body=GOLD if cab else AQUA
    base=.466 if cab else .791
    block('Floor pan',0,.182,0,.571,.147,1.19,JET,0,.058)
    block('Enamel shell',0,.313,0,.631,.247 if cab else .387,1.3,body,2,.084)
    block('Top deck',0,base,-.051 if cab else 0,.548 if cab else .625,.237 if cab else .729,
        .723 if cab else 1.289,body if cab else IVORY,2,.094)
    block('Windscreen',0,.497 if cab else .793,.295 if cab else .642,.482 if cab else .519,
        .149 if cab else .319,.047,BLUE,2,.023,-.451 if cab else -.045)
    block('Driver pillar',0,.503 if cab else .789,.322 if cab else .671,.013,
        .178 if cab else .335,.015,SILVER,METAL,.004,-.451 if cab else -.045)
    block('Chrome bumper',0,.199,.645,.628,.064,.088,SILVER,METAL,.031)
    block('Radiator',0,.314,.651,.282,.11,.018,JET,2,.008)
    for k in range(5):
        block('Grille',0,.273+.021*k,.662,.253,.006,.013,SILVER,METAL)
    block('Licence',0,.181,.694,.102,.052,.008,IVORY)
    if cab:
        block('Taxi box',0,.621,.041,.265,.088,.113,IVORY,2,.02)
        for x in range(9):block('Check',(x-4)*.025,.619,.099,.023,.022,.003,JET if x%2 else GOLD)
    else:
        block('Line number',0,1.041,.632,.413,.091,.025,TEAL,2,.011)
        block('Route stripe',0,1.041,.653,.277,.024,.012,GOLD)
        block('Apron band',0,.548,.648,.577,.105,.013,TEAL)
        disc('Transit badge',0,.543,.662,.065,.012,GOLD,METAL)
        disc('Badge inset',0,.543,.678,.045,.021,IVORY)
    for side in (-1,1):
        for x in [.197,.259]:
            disc('Eyebrow',x*side,.323,.647,.042,.036,SILVER,METAL)
            disc('Headlight',x*side,.323,.667,.031,.015,IVORY)
        for z in (-.414,.413):
            disc('Tyre',.299*side,.157,z,.153,.092,JET,17,'x')
            disc('Whitewall',.347*side,.157,z,.112,.007,IVORY,0,'x')
            disc('Hub',.355*side,.157,z,.09,.016,SILVER,METAL,'x')
            disc('Cap',.368*side,.157,z,.044,.023,body,METAL,'x')
        if cab:
            for i in range(29):
                for j in range(2):
                    block('Checkers',.315*side,.344+j*.035,.035*(i-14),.009,.034,.034,JET if (i+j)%2 else IVORY,2,.001)
            for z in (-.186,.102):
                block('Door glass',.276*side,.499,z,.027,.124,.254,BLUE,2,.013)
                block('Door pull',.32*side,.308,z-.091,.019,.02,.083,SILVER,METAL)
        else:
            for i in range(5):
                z=.231*(i-2)
                block('Bus window',.314*side,.794,z,.038,.315,.209,BLUE,2,.018)
                block('Opening sash',.333*side,.865,z,.009,.016,.21,SILVER,METAL)
            block('Strake',.314*side,.542,0,.026,.104,1.196,TEAL)
            for k in range(3):disc('Roof marker',(.128+k*.047)*side,1.097,.612,.017,.037,RED)

def taxi():coach(True)
def bus():
    coach(False)
    # Longer wheelbase and lower roof on the transit coach.
    bpy.context.view_layer.update()
    for obj in list(kit.group.objects):
        obj.matrix_world=Matrix.Diagonal((1.,1.24,.87,1.))@obj.matrix_world

def beans():
    round_part('Market can',0,0,0,[(.017,.299),(.026,.312),(.694,.311),(.718,.294)],'227d51')
    for y in [.019,.726]:
        ring(0,y,0,.308,.019,SILVER)
    for y in [.068,.623]:
        round_part('Letterpress stripe',0,y,0,[(0,.315),(.045,.315)],GOLD)
    disc('Cameo',0,.362,.289,.193,.056,IVORY)
    for x,y,r in [(-.065,.39,.071),(.061,.331,.08)]:
        o=bead('Bean seal',x,y,.326,(r*.704,r*1.33,.032),RED)
        o.rotation_euler.y=.56
    disc('Contents',0,.701,0,.297,.023,DARK,0,'y')
    for layer in range(3):
        for index in range(12-layer*4):
            a=index*tau/(12-layer*4)+layer*.45
            r=.226-layer*.075
            x,z=r*cos(a),r*sin(a)
            o=bead('Kidney bean',x,.747+layer*.053+rng.random()*.074,z,(.086,.063,.061),
                rng.choice([RED,BROWN,'a43721','8d2017','bf5935']))
            o.rotation_euler=(rng.uniform(-.5,.5),rng.uniform(-.5,.5),a+.16)
    first=len(kit.group.objects)
    disc('Lid',0,.741,-.281,.303,.019,SILVER,METAL,'y')
    for r in [.187,.21,.253,.291]:ring(0,.755,-.281,r,.004,SILVER)
    shift(first,(0,.741,-.281),'X',-1.921)

def cupcake():
    def wrapper(u,v):
        a=u*tau
        r=.253+.091*v+.012*sin(32*a)
        return (r*cos(a),.337*v,r*sin(a))
    grid('Pleated liner',wrapper,192,5,'fcaf39',0,.009)
    round_part('Sponge',0,.013,0,[(0,.244),(.319,.321),(.344,.361),(.389,.356),(.45,.327),(.511,.177),(.534,.017)],TAN,17)
    track=[]
    radii=[]
    for j in range(241):
        t=j/240
        a=t*tau*3.47
        r=.261*(1-t**1.35)
        track.append((r*cos(a),.449+t*.318+t**4*.084,r*sin(a)))
        radii.append((1-t**7)*.114+.003)
    kit.tube('Strawberry buttercream',track,radii,32,'ffacbd',12)
    for j in range(85):
        k=rng.randrange(175)
        x,y,z=track[k]
        a=k*tau*3.47/240
        b=rng.uniform(-.4,1.08)
        r=radii[k]*1.017
        p=(x+r*cos(b)*cos(a),y+r*sin(b),z+r*cos(b)*sin(a))
        o=bead('Sugar strand',*p,(.019,.006,.006),rng.choice([IVORY,RED,'e02053','2dabc9',GOLD]))
        o.rotation_euler=(0.,rng.random()*pi,-a+.83)
    bead('Cherry',-.041,.864,.011,(.118,.114,.119),'ce1537')
    curve('Cherry stem',[(-.042,.949,.017),(-.059,1.049,0),(-.107,1.115,-.031),(-.173,1.164,-.042)],.009,'604126')

def piggy():
    bead('Glazed piggy bank',0,.383,0,(.417,.338,.467),BLUSH,PORCELAIN)
    for s in (-1,1):
        for z in (-.209,.21):
            round_part('Trotter',s*.208,0,z,[(0,.083),(.01,.091),(.111,.096),(.211,.077)],BLUSH,PORCELAIN)
            ring(s*.208,.016,z,.089,.006,GOLD)
        bead('Ear',s*.235,.647,.146,(.104,.153,.067),BLUSH,PORCELAIN).rotation_euler.y=s*.522
        bead('Ear inset',s*.235,.646,.194,(.068,.112,.024),'aa3442').rotation_euler.y=s*.522
        bead('Glass eye',s*.183,.477,.398,(.042,.044,.038),JET)
        bead('Glint',s*.176,.494,.433,(.01,.01,.008),IVORY)
    bead('Snout',0,.343,.446,(.19,.127,.091),'ea6563')
    for s in (-1,1):bead('Nostril',s*.067,.349,.532,(.029,.044,.019),DARK)
    block('Coin slot',0,.722,-.013,.355,.012,.077,JET,2,.006)
    disc('Savings',0,.831,-.013,.187,.039,GOLD,METAL)
    disc('Stamped face',0,.831,.011,.157,.012,'b05914',METAL)
    disc('Head',0,.831,.018,.142,.016,GOLD,METAL)
    for k in range(32):
        a=tau*k/32
        bead('Mint mark',.17*cos(a),.831+.17*sin(a),.007,(.007,.007,.01),IVORY,METAL)

def bell():
    round_part('Desk bell base',0,0,0,[(0,.424),(.018,.455),(.053,.461),(.076,.426),(.106,.39),(.122,.379)],DARK,WOOD)
    for y,r in [(.041,.462),(.093,.402),(.126,.371)]:ring(0,y,0,r,.009,GOLD)
    round_part('Plunger',0,.114,0,[(0,.048),(.471,.031),(.506,.032),(.527,.106),(.556,.097),(.576,.045)],SILVER,METAL)
    round_part('Bell dome',0,.147,0,[(0,.327),(.01,.378),(.039,.372)]+[
        (.041+.355*sin(t),.369*cos(t)) for t in (i*pi/74 for i in range(34))]+[(.408,.068),(.431,.061)],GOLD,METAL, n=112)
    ring(0,.199,0,.369,.009,SILVER)
    ring(0,.543,0,.103,.007,SILVER)
    block('Desk plaque',0,.061,.454,.317,.089,.019,GOLD,METAL,.009)
    for x in (-.133,.133):disc('Plaque pin',x,.061,.466,.011,.012,DARK,METAL)

def duster():
    round_part('Fuselage',0,.006,-.673,[(0,.039),(.058,.052),(.471,.117),(.82,.154),
        (1.03,.136),(1.16,.121)],GOLD,2,'z')
    round_part('Tail band',0,0,-.491,[(0,.077),(.045,.084)],RED,2,'z')
    bead('Rudder',0,.083,-.597,(.019,.18,.116),RED)
    bead('Elevator',0,.01,-.548,(.293,.017,.107),GOLD)
    bead('Cockpit',0,.126,-.093,(.089,.047,.153),DARK)
    bead('Windshield',0,.149,.035,(.086,.054,.046),TEAL)
    for side in [-1,1]:
        for y,z in [(.233,.246),(-.067,.081)]:
            block('Wing',side*.411,y,z,.827,.054,.278,GOLD,2,.026)
            bead('Wing tip',side*.804,y,z,(.072,.026,.139),RED)
            block('Aileron',side*.598,y+.009,z-.112,.361,.045,.036,RED)
        for x in [.222,.648]:
            for z in [-.016,.181]:
                rail((x*side,-.071,z),(x*side,.235,z+.143),.012,BLUE)
                rail((x*side,-.071,z),((.881-x)*side,.232,z+.143),.003,DARK)
        rail((.059*side,-.047,.231),(.186*side,-.236,.251),.02,RED)
        disc('Tyre',.186*side,-.236,.251,.116,.066,JET,0,'x')
        disc('Axle',.222*side,-.236,.251,.065,.018,SILVER,METAL,'x')
        bead('Propeller',.106*side,.14*side,.572,(.048,.167,.012),BROWN,WOOD).rotation_euler.y=.632
    disc('Radial',0,0,.461,.161,.113,RED)
    disc('Cooling fins',0,0,.529,.131,.021,JET)
    for i in range(8):
        a=tau*i/8
        disc('Plug',.093*cos(a),.093*sin(a),.549,.031,.021,SILVER,METAL)
    bead('Spinner',0,0,.606,(.072,.072,.062),GOLD,METAL)

def jet():
    # Same aircraft as the travel agency's model. Remove its display stand.
    from travel import jet as airliner
    airliner(0,0,0)
    for obj in list(kit.group.objects)[-2:]:
        assert obj.name.startswith(('Polished tubing','Stand'))
        bpy.data.objects.remove(obj,do_unlink=True)
