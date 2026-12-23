"""A freestanding restaurant sign on the street skyline. Fixed mount,
three levels of detail, no game-time rig. Deck at y = -2.085 metres.
"""
from math import pi, tau, sqrt, sin, cos
import advertising as signs
from advertising import kit, site, begin, finish, box, post, cylinder, tint, v3, Vector
from advertising import INK, STEEL, NICKEL, BLACK, OXIDE

BUN='e48c36'
BASE='e4a04a'
LEAF='7fbc37'
RIB='b4d146'
SHADE='438622'
TOMATO='df4020'
MEAT='6a3120'
CHEDDAR='ffa610'
SESAME='ffe1a4'
LIGHT='ffe1be'
RED='bd2e1c'
site.labels.update({BUN:2,BASE:2,SESAME:3,LEAF:4,RIB:4,SHADE:4,
                    TOMATO:5,RED:5,MEAT:7,CHEDDAR:5,LIGHT:8})

def mount():
    # Cast anchor plate sits flush with the roof membrane.
    n=[8,14,24][lod]
    cylinder(0,0,0,[(-2.114,0,''),(-2.114,.537,BLACK),(-2.031,.537,STEEL),(-2.015,.512,NICKEL),
                    (-2.015,.221,INK),(-1.79,.188,BLACK),(-1.784,.147,STEEL),
                    (-1.262,.147,STEEL),(-1.217,.35,INK),(-1.133,.922,BLACK),
                    (-1.09,.938,NICKEL),(-1.007,.897,INK),(-.966,0,BLACK)],n)
    if not lod:return
    cylinder(0,0,0,[(-1.15,.85,''),(-1.109,.937,LIGHT),(-1.07,.939,LIGHT),
                    (-1.048,.859,BLACK)],n*2)
    for j in range(8):
        x,z=cos(pi*j/4),sin(pi*j/4)
        if lod==2:
            cylinder(x*.431,-2.019,z*.431,[(0.,.051,''),(.016,.051,OXIDE),(.016,.036,NICKEL),
                     (.064,.036,STEEL),(.064,.018,NICKEL),(.077,.018,BLACK),(.077,0,NICKEL)],6)
        if j%2==0:
            post((.37*x,-2.022,.37*z),(.126*x,-1.64,.126*z),.038,BLACK)
            post((.12*x,-1.571,.12*z),(.67*x,-1.112,.67*z),.041,STEEL)
    if lod==2:
        box((.0,-1.61,.174),(.188,.324,.122),BLACK,.017)
        box((.0,-1.61,.236),(.169,.295,.026),STEEL,.007)
        post((.0,-1.761,.193),(.0,-2.026,.25),.021,INK,10)

def skin(points,n,color,bend=None):
    prev=None
    for i,(r,y) in enumerate(points):
        ring=[]
        for k in range(n if r else 1):
            t=tau*k/n
            rho,alt=bend(t,r,y) if bend else (r,y)
            ring.append(v3((rho*cos(t),alt,rho*sin(t))))
        if not r:ring*=n
        if prev:
            for k in range(n):
                face=kit.mesh.faces.new(list(dict.fromkeys([prev[k-1],prev[k],ring[k],ring[k-1]])))
                face.material_index=tint(color if isinstance(color,str) else color[i-1])
        prev=ring

def seed(x,y,z,dx,dz,phi):
    up=Vector((-dx,1,-dz)).normalized()
    a=Vector((cos(phi),cos(phi)*dx+sin(phi)*dz,sin(phi))).normalized()
    b=up.cross(a)
    center=Vector((x,y+.009,z))
    last=None
    n=8 if lod==2 else 4
    profile=[(-.079,0),(-.055,.028),(-.019,.039),(.026,.037),(.071,.019),(.084,0)]
    if lod==1:profile=[profile[i] for i in (0,2,4,5)]
    for h,r in profile:
        ring=[]
        for k in range(n if r else 1):
            pos=center+a*h+b*(cos(k*tau/n)*r)+up*(sin(k*tau/n)*r*.81)
            ring.append(v3(pos))
        if not r:ring*=n
        if last:
            for k in range(n):
                points=list(dict.fromkeys([last[k-1],last[k],ring[k],ring[k-1]]))
                kit.mesh.faces.new(points).material_index=tint(SESAME)
        last=ring

def sandwich():
    # Flatten the shoulder of the crown, roll the lip of both toasted halves.
    n=[14,32,64][lod]
    def height(r):
        return .365+.703*sqrt(max(.0,1.-(r/1.607)**2.4))
    crown=[(0.,.203),(1.287,.203),(1.48,.217),(1.582,.262),(1.607,.365)]
    crown.extend((r,height(r)) for r in [1.592,1.558,1.482,1.391,1.226,1.011,.783,.537,.29,0.])
    floor=[(0.,-1.039),(1.16,-1.039),(1.387,-1.009),(1.498,-.945),
           (1.544,-.84),(1.536,-.699),(1.493,-.658),(1.36,-.632),(0.,-.632)]
    if lod==0:
        crown=[crown[i] for i in (0,3,4,7,9,11,14)]
        floor=[floor[i] for i in (0,2,4,6,8)]
    skin(crown,n,BUN)
    skin(floor,n,BASE)
    if lod:
        for j in range(42):
            a=j*2.399963+.13*sin(j*1.12)
            r=1.481*sqrt((j+.27)/42.)
            slope=(height(r+.001)-height(r-.001))/.002
            seed(r*cos(a),height(r),r*sin(a),slope*cos(a),slope*sin(a),a*7.871)
    def grill(t,r,y):
        if r==0:return r,y
        return (r+.031*cos(13*t-y*8)+.021*sin(7*t)+.015*cos(23*t+y*6),
                y+.014*sin(11*t)+.012*cos(19*t+y*3))
    cut=[(0.,-.684),(1.434,-.68),(1.556,-.628),(1.611,-.517),
         (1.615,-.444),(1.571,-.323),(1.446,-.277),(0.,-.277)]
    if lod==0:cut=[cut[i] for i in (0,2,5,7)]
    skin(cut,n,MEAT,grill)
    # Melted cheese with four dropped corners and a curved return.
    def drape(t,r,y):
        if r==0:return r,y
        s=t+.13
        reach=1.403/(abs(cos(s))**16+abs(sin(s))**16)**(1/16)
        drop=max(0.,(reach-1.46)*r)
        return r*reach-.287*drop, y-1.84*drop*drop+.017*sin(t*5)+.011*cos(7*t)
    skin([(0.,-.297),(.839,-.301),(.993,-.29),(1.,-.268),(.992,-.229),
          (.831,-.202),(0.,-.199)], [16,48,80][lod],CHEDDAR,drape)
    def pickle(t,r,y):
        if not r:return r,y
        return r+.057*cos(5*t+.81),y+.023*sin(5*t-.6)
    skin([(0.,-.209),(1.459,-.218),(1.524,-.178),(1.534,-.063),
          (1.479,-.028),(0.,-.022)],n,[RED,RED,TOMATO,TOMATO,RED],pickle)
    # Corrugated leaves fold back underneath. Offset the two layers.
    for j in range(2 if lod else 1):
        def crinkle(t,r,y):
            u=t+j*1.31
            amt=max(0.,(r-1.21)*2.)
            r+=amt*(.084*sin(u*9)+.049*cos(u*15+.41)+.031*sin(u*21))
            y+=amt*(.069*sin(13*u+1.4)+.047*cos(8*u)+.021*sin(25*u+.41))
            return r-.043*j,y+j*.086
        path=[(0.,-.001),(1.41,-.031),(1.596,-.018),(1.705,.038),(1.702,.072),
              (1.619,.099),(1.361,.153),(0.,.156)]
        skin(path,[24,56,112][lod],[SHADE,SHADE,LEAF,RIB,RIB,LEAF,SHADE],crinkle)

for lod in range(3):
    signs.lod=site.detail=lod
    begin()
    sandwich()
    mount()
    obj=finish('Slider',(0.,0.,2.085))
    obj['deck']=-2.085
signs.save('Diner Slider',3)
