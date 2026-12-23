"""Silent But Deli. The bottom of the folded waxed paper is the tray datum."""
from containers import *
import random

def skin(w,name,n,m,fn,c,slot,h,**kw):
    grid=[fn(2*i/n-1,2*j/m-1) for i in range(n+1) for j in range(m+1)]
    stride=len(grid)
    points=grid+[(x,y-h,z) for x,y,z in grid]
    faces=[]
    def edge(a,b):faces.append((a,b,b+stride,a+stride))
    for i in range(n):
        for j in range(m):
            k=i*(m+1)+j
            q=(k,k+1,k+m+2,k+m+1)
            faces.extend([q,tuple(t+stride for t in reversed(q))])
            if i==0:edge(q[0],q[1])
            if j==m-1:edge(q[1],q[2])
            if i==n-1:edge(q[2],q[3])
            if j==0:edge(q[3],q[0])
    w.add(name,points,faces,c,slot,**kw)

def special(lod):
    w=Prop('Hoagie',lod)
    rng=random.Random(604)
    n=[6,14,27][lod]
    def paper(u,v):
        x,z=u*.265+.006*v*v,v*.142+.005*sin(4*u)*v
        lift=.011*u**8+.007*v**8+.004*abs(v)**5*sin(24*u+v)+.014*(u*v)**6
        return x,.0015+lift+.002*(1+sin(u*21+v*9))*abs(u)**7,z
    skin(w,'Red checked deli paper',n*2,n,paper,'fff5cf',11,.0015)
    def top(u,t):
        edge=sqrt(max(.0001,1-abs(u)**5))
        z=.093*edge*cos(t)
        y=.144+edge*(.072 if sin(t)>0 else .018)*sin(t)
        # Scoring follows a diagonal across each crown.
        ridge=sin(4*pi*(u+.94*z))
        d=smooth(.52,.98,ridge)*smooth(.91,.71,abs(u))*max(sin(t),0)
        y+=.0022*sin(8*u+32*z)+.0015*cos(91*z+3*u)-.011*d
        return .232*u,y,z+.003*cos(7*u)
    def crust(p):
        x,y,z=p
        score=smooth(.47,.97,sin(4*pi*(x/.232+.94*z)))*smooth(.211,.169,abs(x))
        a=mix(rgb('ffe59a'),rgb('b7511b'),smooth(.14,.216,y))
        return mix(a,rgb('f6bb67'),score*smooth(.16,.189,y))
    steps=[13,32,66][lod]
    angles=[10,18,30][lod]
    w.loft('Scored golden crown',[[top(u,tau*i/angles) for i in range(angles)]
        for u in np.linspace(-.999,.999,steps)],'d88333',9,shade=crust)
    rings=[]
    for u in np.linspace(-.999,.999,steps//2+2):
        r=sqrt(1-abs(u)**6)
        rings.append([(.233*u,.041+r*(max(-.038,.047*sin(t)) if sin(t)<0 else .024*sin(t)),.094*r*cos(t))
                      for t in np.linspace(0,tau,angles,endpoint=False)])
    w.loft('Heel and crumb',rings,'d48038',9,shade=lambda p:mix(rgb('ba581e'),rgb('ffe3a6'),smooth(.016,.063,p[1])))
    # Ruffled outer leaves, alternating ribbons of salami and bent cheese.
    for j in range(6):
        x=(j-2.5)*.067+.005*sin(7.45*j)
        def green(u,v):
            edge=abs(v)**3
            r=sin(12*u+4*j+2*v)
            return (x+u*.056+v*.009,.074+.004*u+edge*(.008*r+.005*cos(19*u+j)+.003*sin(11*v)),v*(.108+.009*r)+.005*sin(j))
        skin(w,'Leaf lettuce',n,[3,6,10][lod],green,'66922a',10,.0028,
             shade=lambda p:mix(rgb('487322'),rgb('b1d33e'),smooth(.102,.117,abs(p[2]))))
        for side in [-1,1]:
            c='d83219' if side==1 else '779727'
            center=(x+.011*sin(j*9.33),.085+.002*cos(4*j),side*(.059+.008*sin(j*3.76)))
            w.lathe('Roma' if side==1 else 'Dill chip',[(-.006,.046),(0,.051),(.006,.048)],c,10,
                    center,(-.15,.98,.06*side),angles)
            if lod:
                w.lathe('Seed chamber',[(.005,.043),(.0067,.042)],'fa6c29' if side==1 else 'adc553',
                        10,center,(-.15,.98,.06*side),angles)
        def cheese(u,v):
            return x+.043*u+.016*v*cos(5*j),.099+.007*u-.022*abs(v)**6+.002*cos(j+v*5),v*.099+.011*u*sin(6.76*j)
        skin(w,'Sharp cheddar',3,8 if lod else 4,cheese,'ffc345',10,.004)
        def meat(u,v):
            z=.106*v*sqrt(1-.48*u*u)
            return (x+.046*u+.013*v*cos(7.6*j),.12+.016*sin(3*u+v+1.71*j)+.007*v*cos(8*u+j)+.004*sin(j),z+.003*sin(j*7))
        skin(w,'Folded pastrami',[3,7,14][lod],[4,8,13][lod],meat,'b63131',10,.006,
             shade=lambda p:mix(rgb('932631'),rgb('ff9c78'),smooth(.06,.101,abs(p[2]))))
        if lod:
            for edge in [-1,1]:
                w.tube('Fat cap',[meat(u,edge) for u in np.linspace(-1,1,14)],.0026,'ffb4a1',10,n=5)
    if lod:
        for k in range([0,27,93][lod]):
            p=top(rng.uniform(-.9,.91),rng.uniform(.36,2.8))
            w.oval('Sesame',p,(.0044,.0022,.0024),'ffe7a5',9,n=6)
    w.tube('Pick',[(0,.153,0),(.009,.288,.004)],.0021,'cf9743',9,n=8)
    def flag(u,v):return .008+.038*(u+1),.271+.015*v,.004+.006*sin(2.91*u+.53*v)
    skin(w,'House pennant',7,1,flag,'d21929',12,.001)
    w.export()

def brine(lod):
    w=Prop('Gherkins',lod)
    def layer(name,profile,col,slot):
        w.lathe(name,profile,col,slot,sides=[14,28,48][lod])
    layer('Cucumber brine',[(.002,.074),(.007,.086),(.014,.09),(.198,.09),(.215,.083),
          (.223,.072),(.247,.071)],'536620',13)
    for i in range(10):
        a=tau*i/10
        d=.011*(i%3)
        path=[(.076*cos(a+t*.31),.032+d+t*(.157-d),.076*sin(a+t*.31)) for t in np.linspace(0,1,5+lod*4)]
        w.tube('Whole dill',path,[.004+.016*(sin(pi*j/(len(path)-1)))**.28 for j in range(len(path))],
               ('769328','a39e30','63951f')[i%3],13,n=[6,10,14][lod])
    for y in [.014,.198]:
        w.bead('Thick glass', (0,y,0),.089,.004,'ccdf9c',13)
    layer('Cream paper band',[(.066,.094),(.069,.096),(.153,.096),(.156,.094)],'f9dda3',6)
    for y in [.07,.15]:layer('Border',[(y-.003,.0965),(y+.003,.0965)],'ae1f18',6)
    for side in [-1,1]:
        w.stamp('DILLS',(0,.112,.0975),.177,.044,.002,'134825',side,.097,slot=6,bold=.019)
    layer('Rolled lid',[(.229,.073),(.23,.083),(.235,.084),(.251,.084),(.254,.08),(.255,.073)],'d9972b',3)
    if lod:
        for i in range(36):
            a=tau*i/36
            w.tube('Grip',[(.084*cos(a),y,.084*sin(a)) for y in [.234,.25]],.0016,'ffe06c',3,n=5)
        w.bead('Stiffener',(0,.255,0),.067,.002,'f7bb61',3)
    w.export()

if __name__=='__main__':
    for level in range(3):
        special(level)
        brine(level)
