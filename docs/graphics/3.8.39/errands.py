"""Original props fitted to the street rig. Metres, +Y up, +Z display."""
from pathlib import Path
from math import cos, sin, tau, pi, sqrt
import sys
sys.path.insert(0,str(Path(__file__).parent))
from districts import Panel, X,Y,Z

PAPER,INK,POLY,STEEL,GLASS,DISPLAY,CANVAS,SKIN,FOOD,GLOW=range(1,11)
IVORY='eee3ca'
DARK='202029'
RED='a02e34'
GOLD='d8a051'
GREEN='21594e'

def espresso(w):
    n=w.count(10,19,36)
    w.lathe('Double wall',[(-.064,.026),(-.061,.029),(.054,.038)],IVORY,PAPER,sides=n)
    w.lathe('Corrugated sleeve',[(-.032,.032),(-.03,.0327),(.021,.0368),(.022,.0365)],GREEN,PAPER,sides=n)
    w.lathe('Lid',[(.053,.04),(.059,.04),(.061,.037),(.064,.036),(.065,.027),(.061,.024)],
            '352e29',POLY,sides=n)
    if not w.lod:return
    w.bead('Heel',(0,-.062,0),.028,.0014,'d4c59e',PAPER,m=4)
    w.bead('Snap lip',(0,.055,0),.0397,.0016,DARK,POLY,m=4)
    for y,r in [(-.028,.03288),(.019,.03696)]:
        w.bead('Sleeve seam',(0,y,0),r,.00075,GOLD,INK,m=4)
    w.oval('Slot',(0,.065,.031),(.006,.0006,.0021),'100f0d',POLY,n=10)
    for k in range(3):
        a=k*tau/3
        start=len(w.parts)
        w.oval('Cafe seal',(0,-.002,.034),(.015,.016,.0034),IVORY,INK,n=12)
        w.oval('Roast',(0,-.002,.0366),(.0066,.011,.0016),'774329',INK,n=10)
        if w.lod==2:
            w.tube('Crease',[(.0015*sin(j*.81),-.0115+j*.0018,.03827-.00052*((j-5)/5)**2)
                             for j in range(11)],.00078,IVORY,INK,n=5)
        w.move(start,axis=Y,angle=a)
    if w.lod==2:
        for k in range(24):
            a=tau*k/24
            w.tube('Lid grip',[(r*cos(a),y,r*sin(a)) for y,r in [(.057,.0399),(.059,.03994),(.061,.037)]],
                   .00045,'433933',POLY,n=4)
        w.lathe('Air hole',[(.061,.0011),(.0614,.0011)],DARK,POLY,(0,0,-.019),sides=8)

def phone(w):
    w.plate('Bumper',(0,0,0),(.073,.151,.011),DARK,POLY,.0052,segments=4)
    w.plate('Stainless band',(0,0,.0004),(.0733,.1513,.0074),'717982',STEEL,.003,segments=4)
    w.plate('Black glass',(0,0,.0053),(.071,.149,.0015),'110f12',GLASS,.00062)
    w.panel('Display',(0,0,.00625),(.0654,.14,.00025),'142932',DISPLAY)
    w.plate('Camera bump',(.0158,.052,-.006),(.034,.038,.004),'535766',STEEL,.0017,segments=3)
    for x,y in [(.0086,.061),(.0086,.044),(.024,.052)]:
        w.lathe('Lens',[(.007,.0072),(.01,.0072)],'13171d',POLY,(x,y,0),(0,0,-1),sides=w.count(6,10,20))
        if w.lod:
            w.bead('Aluminium bezel',(x,y,-.0101),.00665,.00054,'848c97',STEEL,Z,n=w.count(6,13,22),m=4)
            w.oval('Sapphire',(x,y,-.0104),(.0048,.0048,.0013),'1e2742',GLASS,n=10)
    if not w.lod:return
    for i in range(5):
        x=.007 if i%2 else -.0065
        y=.045-.021*i
        w.plate('Messages',(x,y,.00652),(.043,.014,.00022),'62c998' if x>0 else '506480',DISPLAY,.000062)
        if w.lod==2:
            for k in range(2):
                width=.027+.005*cos(i*3.11+k*1.66)
                w.panel('Text',(x-.016+width/2,y+.002-k*.004,.0068),(width,.0011,.00025),'dfede5',GLOW)
    w.panel('Home',(0,-.067,.0066),(.021,.0016,.00034),'f4f3ea',GLOW)
    w.plate('Camera island',(0,.066,.00675),(.018,.0035,.00066),'100e0d',GLASS,.00026)
    w.oval('Flash',(.024,.065,-.0084),(.00265,.00265,.001),IVORY,GLASS,n=8)
    for x,y in [(-.0367,.036),(-.0367,.018),(.0367,.026)]:
        w.plate('Switch',(x,y,.0),(.002,.015,.003),'a1a8b3',STEEL,.00076)

def groceries(w):
    # The pinched handles meet at the origin. Soft, squared panels widen
    # with the groceries. Open top and inner lip below the produce.
    n=w.count(12,28,56)
    profile=[(-.415,.138,.065),(-.39,.157,.079),(-.327,.162,.087),
             (-.239,.152,.081),(-.177,.155,.073),(-.147,.158,.072),
             (-.143,.156,.071),(-.147,.153,.068),(-.204,.15,.064)]
    if w.lod==0:profile=[profile[i] for i in (0,2,5,8)]
    def rounded(x):
        return (1 if x>0 else -1)*abs(x)**.395
    def point(t,y,width,thick):
        r=.0037*sin(t*8-y*22)+.0027*sin(t*17+y*11)
        return rounded(cos(t))*(width+r),y+.008*sin(3*t+.47)*(.44+y)*3,rounded(sin(t))*(thick+r)
    w.loft('Canvas',[[point(t,*row) for t in w.loop(n)] for row in profile],'cdb48b',CANVAS)
    if w.lod:
        w.loft('Oilcloth base',[[point(t,y,u+.0015,r+.0015) for t in w.loop(n)] for y,u,r in profile[:3]],
               GREEN,CANVAS)
        w.tube('Piping',[point(t,-.146,.158,.072) for t in w.loop(n)],.0033,GREEN,CANVAS,True,n=w.count(4,5,8))
    for s in (-1,1):
        path=[(-.089,-.191,s*.075),(-.093,-.096,s*.041),(-.079,-.047,s*.018),
              (-.045,-.005,s*.006),(.015,.0,s*.006),(.048,-.008,s*.006),
              (.079,-.041,s*.018),(.091,-.093,s*.04),(.086,-.192,s*.076)]
        if not w.lod:path=path[::2]
        w.pipe('Double welt',path,.0076,'86623f',SKIN,points=w.count(7,16,34),n=w.count(5,7,10))
        if w.lod:
            for x in (-.089,.086):
                w.plate('Leather tab',(x,-.18,s*.077),(.024,.048,.006),'93653c',SKIN,.002)
                w.rivet((x,-.19,s*.082),.004,(0,0,s),'aa834a')
            w.panel('Woven patch',(0,-.254,s*.089),(.144,.087,.002),GREEN,CANVAS,.001)
            if w.lod==2:
                w.stencil('GAS CITY',(0,-.239,s*.0905),.113,.037,IVORY,pi if s<0 else 0,slot=INK)
                w.stencil('MARKET',(0,-.273,s*.0905),.098,.017,GOLD,pi if s<0 else 0,slot=INK)
    # Two citrus fruits, a loaf above the seam and celery stalks.
    for x in (-.029,.031):
        w.oval('Citrus',(x,-.162,.01),(.038,.039,.036),'cd7320',FOOD,n=w.count(6,9,16))
    first=len(w.parts)
    w.oval('Sourdough',(.124,-.131,-.005),(.038,.119,.04),'b66a31',FOOD,n=w.count(8,12,22))
    if w.lod:
        for j in range(4):
            path=[]
            for k in range(13):
                t=(k-6)/6
                u=t*.026
                v=.075-.024*j+.009*t
                z=.04*sqrt(max(.0,1.-(u/.038)**2-(v/.119)**2))
                path.append((.124+u,-.131+v,-.005+z-.0019))
            w.tube('Scoring',path,[.0006+.0037*sin(k*pi/12) for k in range(13)],'d99a50',FOOD,n=6)
    w.move(first,axis=Z,angle=-.226,pivot=(.124,-.131,-.005))
    for j in range(w.count(3,5,7)):
        start=(-.096,-.184,.005+.021*cos(j*4.1))
        tip=(-.12-.014*sin(j*1.26),-.034+.022*sin(j*7.61),.049*cos(j*5.21))
        w.tube('Celery',[start,tip],[.009,.004],'9caf5c',FOOD,n=w.count(4,5,8))
        for k in range(w.count(1,2,4)):
            a=2.4*k+j*1.42
            rows=[]
            for u in [.0,.41,.64,.84,1.]:
                r=.001+.014*sin(u*pi)**.79
                x,y,z=tip
                reach=.036*u
                rows.append([(x+reach*cos(a)+side*r*sin(a),y+.027*u+.011*sin(pi*u)+depth*r*.25,
                              z+reach*sin(a)-side*r*cos(a)) for side,depth in [(1,0),(0,-1),(-1,0),(0,.71)]])
            w.loft('Leaves',rows,'668243' if k%2 else '557239',FOOD)

for name,model in [('SidewalkCoffee',espresso),('TextMessage',phone),('Groceries',groceries)]:
    for level in range(3):
        w=Panel(name,level)
        model(w)
        w.contact(.037,.46,skip=(DISPLAY,GLOW))
        w.export()
        print(name,level,len(w.parts))
