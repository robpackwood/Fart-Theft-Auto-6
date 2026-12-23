"""Shared painted steel, safety gear and low-poly silhouettes at water level."""
from containers import *

IRON='454852'
CANARY='f9bc12'
OCEAN='236c79'
BLUE='278191'
SALT='eeeae1'

def gear(level):
    w=Prop('Fogger',level)
    w.lathe('Bottle',[(.018,.142),(.025,.153),(.067,.16),(.383,.16),(.42,.154),(.454,.134),(.476,.082),(.5,.075)],CANARY,4)
    w.lathe('Anti-slip foot',[(0,.146),(.005,.16),(.049,.165),(.058,.161)],GRAPHITE,5)
    w.lathe('Screen print',[(.112,.161),(.319,.161)],OCEAN,6)
    w.stamp('PEST',(0,.253,.163),.277,.078,.004,CREAM,curve=.161,slot=6)
    w.stamp('CONTROL',(0,.168,.163),.299,.041,.004,CREAM,curve=.161,slot=6)
    w.lathe('Pump housing',[(.46,.103),(.492,.109),(.53,.09),(.537,.041),(.562,.035)],GRAPHITE,5)
    w.lathe('Plunger',[(.516,.018),(.626,.018)],SILVER,3)
    w.tube('Handle',[(-.109,.62,0),(.109,.62,0)],.024,GRAPHITE,5)
    w.tube('Hose',samples([(-.072,.486,0),(-.237,.448,.033),(-.289,.256,.06),
             (-.25,.084,.04),(-.022,.069,-.173),(.263,.126,-.137),(.2,.335,.02)],3+level*2),.012,GRAPHITE,5)
    w.tube('Clips',[(.126,.3,0),(.215,.3,.02)],.026,IRON,5)
    w.tube('Wand',[(.203,.207,.02),(.203,.634,.02),(.252,.696,.02)],.009,SILVER,3,n=8)
    w.tube('Valve',[(.203,.211,.02),(.203,.366,.02)],.025,GRAPHITE,5)
    w.tube('Trigger',[(.206,.352,.027),(.249,.333,.03),(.253,.233,.03)],.011,RED,4)
    w.tube('Nozzle',[(.241,.681,.02),(.27,.706,.02)],[.014,.026],GOLD,3)
    w.lathe('Gauge bezel',[(0,.05),(.05,.05),(.056,.044)],SILVER,3,(0,.442,.122),(0,0,1),24)
    w.lathe('Dial',[(.055,.044),(.057,.044)],SALT,6,(0,.442,.122),(0,0,1),24)
    for a in np.linspace(-.51,3.74,9+level*7):
        w.tube('Graduation',[(r*cos(a),.442+r*sin(a),.18) for r in (.032,.04)],.0017,INK,6,n=4)
    w.tube('Needle',[(.005,.443,.181),(-.034,.442,.181)],.003,RED,6,n=5)
    w.export()

def marker(level,port):
    w=Prop('Port' if port else 'Starboard',level)
    c='dc3a1e' if port else '058461'
    light='ff4724' if port else '44ffb7'
    n=[14,28,56][level]
    def turn(name,shape,col,slot=4):
        w.lathe(name,shape,col,slot,sides=n)
    turn('Float',[(-1.04,.441),(-.46,.88),(-.407,.928),(.24,.928),(.356,.881),(.446,.798),(.46,.681)],c)
    turn('Boot stripe',[(-.231,.93),(-.076,.93)],'3a5149',5)
    turn('Rubber rubbing strake',[(.155,.921),(.179,.958),(.261,.959),(.28,.91)],GRAPHITE,5)
    turn('Ballast',[(-1.22,.183),(-1.13,.217),(-1.12,.446),(-1.04,.465)],IRON,3)
    turn('Flange',[(.445,.539),(.542,.539),(.553,.512)],ALLOY,3)
    w.tube('Mooring pennant',samples([(0,-1.21,0),(.13,-2.382,.041),(.614,-4.54,.343),(2.133,-9.372,1.92)],2+level*2),
           .034,IRON,3,n=6)
    for a in np.arange(4)*pi*.5+pi*.25:
        def at(r,y,b=a):return (cos(b)*r,y,sin(b)*r)
        w.tube('Cage',[at(.444,.516),at(.238,2.141)],.055,c,4)
        w.tube('Brace',[at(.428,.592),at(.24,1.988,a+pi/2)],.026,SILVER,3)
        if level:
            w.tube('Lifting eye',[at(.68,.43,a-.132),at(.68,.593,a-.097),at(.68,.593,a+.097),at(.68,.43,a+.132)],.028,ALLOY,3)
            for t in np.linspace(0,pi*.5,6,endpoint=False):
                w.lathe('Deck bolt',[(0,.027),(.026,.027)],SILVER,3,at(.477,.55,a+t),sides=6)
    turn('Daymark',[(1.916,.211),(2.01,.408),(2.371,.408),(2.422,.364)],c)
    turn('Reflector',[(2.107,.409),(2.277,.409)],CREAM,7)
    turn('Lens',[(2.396,.176),(2.43,.197),(2.761,.192),(2.792,.154)],light,8)
    turn('Hood',[(2.745,.223),(2.804,.217),(2.833,.105)],INK,5)
    if level:
        for y in np.linspace(2.445,2.718,6):
            w.bead('Fresnel', (0,y,0),.194,.012,light,8)
        for y in [-.388,.133,.284,2.088,2.303]:
            w.bead('Seam',(0,y,0),.927 if y<1 else .41,.015,IRON,3)
        for side in [-1,1]:
            w.stamp('GC 06' if port else 'GC 05',(0,.035,.932),.664,.116,.006,CREAM,side,.928,slot=6)
    w.tube('Whip',[(0,2.799,0),(0,3.349,0)],.018,ALLOY,3,n=7)
    w.oval('Tip',(0,3.349,0),(.047,.046,.047),light,8,n=8)
    w.export()

def climb(level):
    w=Prop('Ladder',level)
    n=[6,10,14][level]
    for s in [-1,1]:
        x=.408*s
        w.tube('Safety rail',[(x,-8.76,0),(x,.91,0)],.061,CANARY,4,n=n)
        path=samples([(x,.862,0),(x,1.025,-.041),(x,1.144,-.167),(x,1.19,-.732),(x,1.164,-1.083),
                      (x,1.091,-1.234),(x,.78,-1.314),(x,0,-1.314)],2+level)
        w.tube('Handhold',path,.061,CANARY,4,n=n)
        w.lathe('Socket',[(0,.13),(.043,.13),(.066,.084),(.12,.072)],IRON,3,(x,0,-1.314),sides=n)
        for k in range(5):
            y=-k*1.507-.461
            w.tube('Standoff',[(x,y,-1.35),(x,y,.011)],.049,IRON,3,n=n)
            w.slab('Clamp',[(-.061,.161,.153,.029),(.069,.161,.153,.029),(.077,.14,.135,.025)],ALLOY,3,x=x,y=y)
            w.lathe('Bolt',[(.077,.035),(.103,.035)],IRON,3,(x,y,0),(0,0,1),6)
            w.tube('Reflective tape',[(x,y+.371,0),(x,y+.158,0)],.063,CREAM,7,n=n)
        if level:
            for a in np.linspace(0,2*pi,4,endpoint=False):
                w.lathe('Anchor',[(0,.016),(.021,.016)],SILVER,3,(x+.105*cos(a),.043,-1.314+.105*sin(a)),sides=6)
    for i in range(29):
        y=-i*.307
        w.tube('Rung',[(-.41,y,0),(.41,y,0)],.041,CANARY,4,n=n)
        for s in [-1,1]:
            x=s*.21
            w.tube('Non-slip sleeve',[(x-.136,y,0),(x+.136,y,0)],.045,'494d4c',5,n=n)
            if level:
                for off in np.linspace(-.114,.114,7 if level==2 else 3):
                    w.tube('Tread',[(x+off-.0035,y,0),(x+off+.0035,y,0)],.048,ALLOY,3,n=8)
            if level==2:
                w.lathe('Weld',[(.325,.04),(.335,.05),(.355,.058),(.371,.052)],GOLD,3,
                        (0,y,0),(s,0,0),n)
    w.export()

if __name__=='__main__':
    for level in range(3):
        gear(level)
        marker(level,True)
        marker(level,False)
        climb(level)
