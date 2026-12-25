"""Small-batch dishes at five local restaurants. Metres, with the plate at y=0."""
from math import pi, cos, sin, tau
from pathlib import Path
from random import Random
import sys
sys.path.insert(0,str(Path(__file__).parent))
from districts import Panel, Y
from sculpt import game, bl, linear
PAPER,INK,CERAMIC,STEEL,GLASS,LCD,CANVAS,SKIN,FOOD=range(1,10)
IVORY='efe3c6'
BROWN='bd5923'
GREEN='5d8736'
CHEESE='ffb62f'
LEAF='8bb43d'

def crockery(w,accent,r=.103):
    n=w.count(12,24,48)
    # Give the food a real receiver for the short-range BVH pass.
    receiving=[(.008,.067*(1.-i/w.count(3,9,24))) for i in range(1,w.count(3,9,24))]
    w.lathe('Stoneware',[(0,.53*r),(.003,.553*r),(.004,.731*r),(.015,.99*r),
        (.018,r),(.019,.975*r),(.015,.865*r),(.008,.68*r)]+receiving,IVORY,CERAMIC,sides=n)
    if w.lod:
        w.bead('Transfer',(0,.0186,0),r*.956,.001,accent,CERAMIC,n=n,m=5)
        w.bead('Line',(0,.0172,0),r*.92,.00054,accent,CERAMIC,n=n,m=4)

def pastry(w):
    crockery(w,'245343')
    n=w.count(8,14,26)
    # The croissant bends in plan. Every lamination has a lighter rolled edge.
    for j in range(-4,5):
        u=j/4.
        x=.017*j
        z=.049*u*u-.022
        r=.033-.022*abs(u)**1.44
        start=len(w.parts)
        w.oval('Laminated roll',(0,0,0),(.018 if j else .022,r*.81,r),
               ['bb581a','ce6122','dd7825'][j%3],FOOD,n=n)
        if w.lod:
            for i in range(w.count(0,1,4)):
                path=[]
                for a in range(n+1):
                    t=a*pi/n
                    q=(i-1.6)*.0027
                    k=r*(1.-(q/.024)**2)
                    path.append((q+.0015*sin(t*3+j),.81*k*sin(t),k*cos(t)))
                w.tube('Glaze',path,.00067,'efb162' if i==1 else 'cc7026',FOOD,n=4)
        w.move(start,(x,.009+r*.81,z),Y,-u*.85)
    for j in range(w.count(2,4,6)):
        p=(.029*cos(1.11*j),.017+.002*(j%2),.053+.012*sin(1.11*j))
        w.oval('Blueberry',p,(.008,.008,.008),'373452' if j%2 else '343b6d',FOOD,n=w.count(6,8,12))
        if w.lod==2:w.bead('Calyx',(p[0],p[1]+.0075,p[2]),.0027,.0008,'1e213f',FOOD,n=6,m=4)

def sliders(w):
    crockery(w,'1259a4')
    n=w.count(9,18,28)
    w.lathe('Brioche heel',[(.008,.041),(.011,.048),(.023,.051),(.026,.049)],'d79036',FOOD,sides=n)
    for j in range(2):
        y=.025+j*.021
        w.lathe('Seared edge',[(y,.046),(y+.004,.054),(y+.014,.052),(y+.018,.044)],
                '67311c' if j else '542419',FOOD,sides=n)
        w.plate('Cheddar',(.002,y+.018,0),(.089,.004,.095),CHEESE,FOOD,.002,.195-j*.36)
        if w.lod:
            for i in range(n):
                a=tau*i/n
                w.oval('Sear',(.051*cos(a),y+.009+.002*sin(i*7.4),.051*sin(a)),(.004,.005,.005),
                       '794026' if i%2 else '54271d',FOOD,n=6)
    w.lathe('Tomato',[(.065,.045),(.073,.049)],'cf3a21',FOOD,sides=n)
    w.lathe('Crown',[(.076,.049),(.082,.054),(.092,.049),(.103,.035),(.107,.013)],'c46a28',FOOD,sides=n)
    for i in range(w.count(5,12,17)):
        a=tau*i/w.count(5,12,17)
        p=(.049*cos(a),.075+.003*cos(3*a),.049*sin(a))
        rows=[]
        for j in range(w.count(2,5,11)):
            u=j/(w.count(2,5,11)-1)
            t=a+.52*u
            z=.075+.005*sin(5*t)+.0025*cos(30*t)
            r=.054+.003*sin(9*t)
            rows.append([(d*cos(t),z+h,d*sin(t)) for h,d in [(0,.035),(.003,r),(.001,r+.005),(-.002,r),(-.001,.035)]])
        w.loft('Lettuce',rows,GREEN if i%2 else LEAF,FOOD)
    rng=Random(340)
    for i in range(w.count(0,10,52)):
        a=rng.random()*tau
        r=.039*rng.random()**.5
        w.oval('Sesame',(r*cos(a),.1079-.006*(r/.036)**2,r*sin(a)),(.002,.00084,.00082),IVORY,FOOD,n=6)

def taco(w):
    crockery(w,'693e79')
    n=w.count(8,18,32)
    rows=[]
    for i in range(n+1):
        t=(i/n-.5)*pi
        x=.082*sin(t)
        h=.024+.066*cos(t)
        r=.026+.012*cos(t)
        rows.append([(x,y,z) for y,z in [(h,-r),(.019,-.018),(.008,-.009),
            (.008,.009),(.019,.018),(h,r),(h,r-.0025),(.02,.015),(.011,.007),(.011,-.007),(.02,-.015),(h,-r+.0025)]])
    w.loft('Corn shell',rows,'eaa23a',FOOD)
    w.oval('Filling',(0,.046,0),(.068,.03,.017),'88412a',FOOD,n=n)
    rng=Random(51)
    for i in range(w.count(6,22,62)):
        u=rng.uniform(-.956,.956)
        y=.044+.04*(1.-u*u)+rng.uniform(-.005,.005)
        z=rng.uniform(-.017,.017)
        paint=[LEAF,GREEN,'b02c1c','ebdcb6','b93426','78a54c','b77237'][i%7]
        if i%7 in (0,1,5):
            w.plate('Lettuce',(.072*u,y,z),(.033,.003,.012),paint,FOOD,.001,i*1.04)
        else:
            w.plate('Salsa',(.072*u,y,z),(.014,.013,.014),paint,FOOD,.002,i*1.92)
    if w.lod==2:
        for i in range(66):
            u=rng.uniform(-1.,1.)
            h=.069*(1-u*u)
            y=.022+h*rng.random()
            z=.019+(y-.022)*.273
            w.oval('Toast',(.075*u,y,z),(.0032,.002,.0014),'c98430' if i%3 else 'bc6830',FOOD,n=6)

def pizza(w):
    crockery(w,'a3281e')
    for y,c in [(.012,'d79d49'),(.019,'b42d13'),(.022,'fdbc4c')]:
        rows=[]
        for i in range(6):
            x=.084-i*.031
            z=.004+i*.014
            rows.append([(x,y+u,z*v) for u,v in [(.004,1),(.004,-1),(-.005,-1),(-.005,1)]])
        w.loft('Crust and cheese',rows,c,FOOD,flat=True)
    n=w.count(6,11,22)
    edge=[(-.075+.014*(i/n*2-1)**2,.023+.0016*sin(4.57*i),.148*(i/n-.5)) for i in range(n+1)]
    w.tube('Crust',edge,.014,'c76b24',FOOD,n=w.count(5,8,12))
    for x,z in [(-.036,-.039),(-.021,.027),(.028,-.003),(-.052,.005)]:
        w.lathe('Pepperoni',[(.025,.015),(.028,.016),(.028,.0145),(.027,.012)],'ac281a',FOOD,(x,0,z),sides=w.count(7,12,17))
    if w.lod:
        rng=Random(44)
        for j in range(w.count(0,18,93)):
            x=rng.uniform(-.057,.051)
            z=rng.uniform(-.41,.41)*(.084-x)
            fill=rng.choice(['ee9124','ffe9a1','e46e16','d36b18','ffdf71'])
            w.oval('Blister',(x,.026,z),(.004,.0016,.004),fill,FOOD,n=6)
        for j in range(7):
            x,z=rng.uniform(-.058,.017),rng.uniform(-.026,.024)
            w.bead('Olive',(x,.029,z),.005,.002,'402125',FOOD,n=8,m=4)
        for x,y,z in edge[1::2]:
            w.oval('Char',(x,y+.013,z),(.005,.002,.003),'a04416',FOOD,n=6)

def chili(w):
    crockery(w,'a33223')
    n=w.count(9,18,32)
    w.lathe('Earthenware',[(.008,.052),(.018,.058),(.022,.054),(.045,.076),(.063,.081),
            (.081,.079),(.082,.074),(.078,.072),(.063,.072)],'902c1c',CERAMIC,sides=n)
    w.lathe('Chili',[(.063,.073),(.07,.072)],'a33f21',FOOD,sides=n)
    if w.lod:w.bead('Lip',(0,.08,0),.077,.0025,IVORY,CERAMIC,n=n,m=5)
    rng=Random(391)
    for j in range(w.count(5,32,96)):
        a=tau*rng.random()
        r=.065*rng.random()**.42
        w.oval('Simmer',(r*cos(a),.070+rng.uniform(-.004,.001),r*sin(a)),(.007,.005,.006),
               rng.choice(['913524','cc6324','8e2c17','5c2013','a03212']),FOOD,n=6)
    for j in range(w.count(1,4,6)):
        w.oval('Cream',(rng.uniform(-.014,.01),.071+j*.001,rng.uniform(-.01,.01)),(.014,.011,.017),IVORY,FOOD,n=9)
    if w.lod:
        for j in range(19):
            p=(rng.uniform(-.04,.04),.077+rng.random()*.01,rng.uniform(-.035,.035))
            w.plate('Chives',p,(.009,.002,.003),GREEN,FOOD,.0007,j*3.35)
        w.oval('Spoon',(0,.069,.058),(.017,.005,.022),'99948c',STEEL,n=n)
        w.tube('Handle',[(0,.076,.07),(.003,.088,.084),(.009,.127,.109)],[.003,.003,.005],'e6e2d1',STEEL,n=8)

def variation(w):
    # Correlated surface distortion keeps adjoining slices in register.
    # Smooth changes to the pastry colour give way to smaller toasted spots.
    for obj,paint,slot in w.parts:
        if slot!=FOOD:continue
        m=obj.data
        data=m.color_attributes['Pigment'].data
        for i,v in enumerate(m.vertices):
            x,y,z=game(v.co)
            a=sin(142*x+119*y+59*z)*cos(155*z-47*x+59*y)
            b=sin(37*x+22*y+49*z)*cos(41*z-44*x)
            c=sin(612*x+584*y-79*z)*sin(861*z+37*y)
            d=.00082*a+.0024*b+.00032*c
            v.co=bl((x+.52*d,y+d*min(1,max(0,(y-.009)*85)),z-.39*d))
            pigment=.99+.09*a+.065*b+.08*c
            if obj.name.startswith(('Crown','Crust','Corn shell','Laminated')):
                pigment*=1.-.32*max(0.,b+.5*a)**2
            paint[i]=tuple(max(.0,min(1.,value*pigment)) for value in paint[i])
            data[i].color=(*linear(paint[i]),1.)
        m.update()

MENU={'DanishPlate':pastry,'DoubleSlider':sliders,'StreetTaco':taco,'CornerSlice':pizza,'ChiliBowl':chili}
if __name__=='__main__':
    for name in sys.argv[1:] or MENU:
        for level in range(3):
            w=Panel(name,level)
            MENU[name](w)
            variation(w)
            w.contact(.059,.679)
            w.export()
