"""Seated clothing cut around the neck and the two actual wheel poses.

Work in player metres. The seat presses against +Z, the steering wheel
sits at -Z. A separate shoulder belt fits over each garment on either side.
"""
from math import sin,cos,pi,tau,exp,sqrt
from scipy.interpolate import PchipInterpolator
import numpy as np
import bpy
from mathutils.bvhtree import BVHTree
from metalwork import Machine,X,Y,Z

CLOTH,RIB,SEAM,FACING,COTTON,STUD,ZIP,LEFT,RIGHT=range(19,28)
BONE='bdb6a9'
STUDS='988876'
DYED='f4f3f1'
PRESS='c6c7c9'
SLATE='232532'
DARK='171922'
WEB='27292e'

def fade(a,b,value):
    t=min(1.,max(0.,(value-a)/(b-a)))
    return t*t*(3.-2.*t)

def hill(a,s):
    return exp(-(a/s)**2)

def seam(d,size):
    return hill(d,size)-.66*hill(d+size*1.37,1.11*size)

# Width, front, back of the half-pattern. Ease the low back over the
# cushion and shorten the yoke above the shoulder so it doesn't meet the jaw.
form=PchipInterpolator(
    [-.542,-.454,-.411,-.363,-.298,-.224,-.173,-.121,-.096,-.081,-.067,-.055,-.046,-.035,-.023],
    [[.160,-.051,.151],[.183,-.075,.169],[.178,-.083,.172],[.166,-.076,.156],
     [.172,-.096,.157],[.184,-.117,.153],[.192,-.122,.156],[.191,-.114,.153],
     [.187,-.106,.141],[.181,-.098,.131],[.167,-.089,.114],[.141,-.079,.098],
     [.105,-.073,.084],[.074,-.067,.066],[.041,-.042,.033]])

class Cut:
    def __init__(self,id):
        self.id=id
        self.w=Machine(('Henley','Overshirt','FlightJacket','ServiceBlouse')[id],2)
        self.room=(.0,.0032,.009,.002)[id]
        self.fold=(1.,.92,.8,.54)[id]

    def shape(self,y):
        shoulder=fade(-.04,-.147,y)
        w,f,b=form(y)
        return w+self.room*shoulder,f-self.room*shoulder,b

    def fabric(self,x,y,front=True):
        ax=abs(x)
        height=fade(-.054,-.15,y)*fade(-.51,-.43,y)
        q=y+.042*sin(6.8*x+.33)-.185*ax+.004*cos(x*27.)
        waist=seam(q+.367,.011)*.006-seam(q+.402,.013)*.0075
        waist+=seam(y+.337-.238*x+.24*ax,.015)*.0057
        pull=y+ax*.27
        side=fade(.071,.168,ax)
        folds=.0033*seam(pull+.223,.0088)-.0041*seam(pull+.265,.012)
        folds+=.0028*cos(x*62.+y*16.)*hill(y+.119,.107)
        folds+=.0022*sin(y*110.+3.7*sin(x*16.))
        soft=.00124*cos(x*31.+y*51.)+.00135*sin(x*63.-y*19.+.64)
        if self.id in (1,3):
            soft+=.0032*seam(ax-.019-.002*sin(y*39.),.006)
        elif self.id==2:
            soft+=.0041*seam(ax-.018,.008)
        return self.fold*height*(waist+folds*side+soft)* (1. if front else .43)

    def front(self,x,y):
        if hasattr(self,'body'):
            hit=self.body.ray_cast((x,y,-.40),(0,0,1),.45)[0]
            if hit is not None:return hit.z
        w,f,b=self.shape(y)
        return (f+b)*.5+((f-b)*.5-self.fabric(x,y))*sqrt(max(.0,1.-(x/w)**2))

    def torso(self):
        w=self.w
        rings=[]
        for y in [*np.linspace(-.541,-.154,31),*np.linspace(-.143,-.045,12),-.04,-.036,-.027]:
            width,f,b=self.shape(y)
            row=[]
            for j in range(48):
                a=tau*j/48
                x=width*sin(a)
                z=(b+f)*.5-cos(a)*((b-f)*.5+self.fabric(x,y,cos(a)>.0))
                # Start the neckline higher at the back. The upper
                # rings nest inside the rib, never across its front.
                opening=fade(-.076,-.027,y)
                h=y
                if y>-.076:
                    u=(y+.076)/.049
                    h=-.076+(.038-.02*cos(a))*u
                z+=( -.008-.06*cos(a)-z)*opening
                x+=(.055*sin(a)-x)*opening
                row.append((x,h,z))
            rings.append(row)
        vertices=[p for row in rings for p in row]
        quads=[]
        for j in range(len(rings)-1):
            for i in range(48):
                a=j*48+i
                b=j*48+(i+1)%48
                quads.append((a,b,b+48,a+48))
        self.body=BVHTree.FromPolygons(vertices,quads,all_triangles=False)
        w.loft('Side seams and shoulder yoke',rings,DYED,CLOTH)
        # Folded rib has a turned inside edge. The neck is narrower
        # than the collar and the last ring sits underneath the shirt.
        rows=[]
        for r,dy in [(.059,-.015),(.071,-.009),(.076,-.003),(.075,.001),(.069,.003),(.061,.003),(.057,-.001),(.056,-.017)]:
            row=[]
            for i in range(40):
                t=i*tau/40.
                y=-.035-.019*cos(t)+dy
                z=-.01-r*cos(t)*1.108
                row.append((r*sin(t),y,z))
            rows.append(row)
        w.loft('Crew rib',rows,PRESS if self.id==0 else SLATE,RIB if self.id==0 else COTTON)
        for side in (-1.,1.):
            guide=[]
            for y in np.linspace(-.061,-.193,16):
                x=side*(.136+.026*fade(-.063,-.154,y))
                guide.append((x,y,self.front(x,y)-.00096))
            w.tube('Armscye topstitch',guide,.00114,'ddddde',SEAM,n=5)

    def panel(self,name,outline,lift,pigment,tag,thickness=.0023,n=8):
        # Each row holds centre Y, left, right, tip pitch and optional lift.
        frames=[]
        for y,x0,x1,tilt,*height in outline:
            ps=[]
            for i in range(n+1):
                u=i/n
                x=x0+(x1-x0)*u
                h=y+tilt*(u-.5)
                z=self.front(x,h)-lift-(height[0] if height else .0)-.00127*sin(pi*u)
                ps.append((x,h,z))
            frames.append(ps+[(x,y,z+thickness) for x,y,z in reversed(ps)])
        self.w.loft(name,frames,pigment,tag)
        return frames

    def snap(self,x,y,offset,brass=False):
        w=self.w
        z=self.front(x,y)-offset
        w.flange('Threaded button',(x,y,z),.0038,.0064,STUDS if brass else '927e61',STUD,Z,12)
        w.flange('Button face',(x,y,z-.0021),.0011,.00486,'615544' if brass else '70634f',STUD,Z,10)
        if not brass:
            w.plate('Bar tack',(x,y,z-.00297),(.0032,.0012,.001),BONE,COTTON)

    def henley(self):
        for s in (-1,1):
            rows=[]
            for y in np.linspace(-.165,-.053,16):
                x=.0015*sin(y*46.)+.008*s+.004*s*fade(-.113,-.054,y)
                rows.append((y,x-.0085,x+.0085,.0))
            self.panel('Half placket',rows,.0035,DYED,CLOTH,.003,4)
        for y in (-.081,-.116,-.151):self.snap(.0,y,.0074)

    def collar(self,service=False):
        w=self.w
        for s in (-1,1):
            # Stand and roll in a single continuous band from back to
            # front. The wings fall over the top of the placket.
            rows=[]
            for a in np.linspace(.414,pi,19):
                y=-.019-.017*cos(a)
                rows.append([(s*r*sin(a),y+h*(1.-.12*cos(a)),-.003-r*1.102*cos(a)) for r,h in
                   [(.063,-.022),(.062,-.004),(.063,.0),(.068,.0017),(.073,.0),(.079,-.009),
                    (.089,-.028),(.081,-.033),(.075,-.019)]])
            w.loft('Turned collar stand',rows,PRESS,RIB)
            pts=[]
            for d in np.linspace(.0,1.,10):
                x0=s*(.024-.011*d)
                x1=s*(.081+.01*sin(pi*d)-.015*d)
                y0=-.032-.072*d
                y1=-.014-.117*d
                row=[]
                for i in range(9):
                    u=i/8.
                    x=x0+(x1-x0)*u
                    y=y0+(y1-y0)*u+.008*cos(u*pi*1.44)*(1.-d)
                    h=self.front(x,min(-.045,y))
                    z0=-.089+.051*u*u
                    z=min(z0+(h-.014-z0)*fade(.0,.89,d),h-.009)-.005*sin(pi*u)
                    z-=.003*sin(pi*d)
                    row.append((x,y,z))
                pts.append(row+[(x,y,z+.0038) for x,y,z in reversed(row)])
            w.loft('Rolled collar points',pts,DYED,CLOTH)
            w.tube('Reinforced leading edge',[(r[0][0],r[0][1],r[0][2]-.00014) for r in pts],.0014,PRESS,SEAM,n=5)
        top=-.111 if not service else -.087
        ys=np.linspace(-.444,top,30)
        self.panel('Concealed placket',[(y,-.013,.014,.0) for y in ys],.005,DYED,CLOTH,n=5)
        for y in np.arange(top-.015,-.43,-.064):self.snap(.0005,y,.0078,service)
        sides=(-1.,1.) if service else (1.,)
        for s in sides:
            x=s*.091
            y=-.195 if not service else -.189
            rows=[(h,x-.043*scale,x+.043*scale,-s*.007) for h,scale in
                  [(y-.05,.646),(y-.041,1.),(y-.012,1.),(y+.016,1.),(y+.038,1.),(y+.045,1.)]]
            pocket=self.panel('Chest pocket',rows,.006,DYED,CLOTH)
            for j in (0,8):w.tube('Pocket seam',[r[j] for r in pocket],.0013,PRESS,SEAM,n=5)
            flap=self.panel('Button down flap',[(y+.017,x-.033,x+.033,-s*.005),
                (y+.023,x-.044,x+.044,-s*.005),(y+.042,x-.044,x+.044,-s*.005),(y+.047,x-.044,x+.044,-s*.005)],.0098,DYED,CLOTH)
            self.snap(x,y+.026,.0122,service)
            if service:
                w.plate('Shoulder board',(s*.139,-.05,.0),(.074,.009,.046),'1a2330',COTTON,.004,-s*.184,Z)
                w.flange('Insignia stud',(s*.111,-.043,-.006),.005,.005,'ba9c53',STUD,Y,8)

    def bomber(self):
        w=self.w
        for s in (-1,1):
            band=[]
            for a in np.linspace(.12,pi,25):
                h=-.031-.053*max(.0,cos(a))**2
                row=[]
                for i in range(10):
                    t=i*tau/10
                    r=.077+.0125*sin(t)-.0135*cos(t)+.009*fade(.5,.0,a)
                    x=s*r*sin(a)
                    y=h+.026*cos(t)
                    z=-.012-r*1.25*cos(a)
                    if cos(a)>.0:
                        face=self.front(x,min(-.045,y))
                        z=min(z,face-.009-.007*sin(t))
                    row.append((x,y,z))
                band.append(row)
            w.loft('Ribbed knit stand',band,PRESS,RIB)
            rail=[]
            for y in np.linspace(-.421,-.083,42):
                x=.008*s+.002*sin(y*29.)
                rail.append((y,x-.009,x+.009,.0))
            facing=self.panel('Zip guard',rail,.008,PRESS,FACING,n=4)
            w.tube('Covered tape',[row[0 if s>0 else 4] for row in facing],.003,'867764',ZIP,n=6)
            welt=[]
            for y in np.linspace(-.36,-.249,16):
                x=s*(.128+(y+.30)*.376)
                welt.append((y,x-.011,x+.011,-.004*s))
            self.panel('Angled welt',welt,.005,DYED,CLOTH,.004,4)
        z=self.front(.0,-.104)-.012
        w.plate('Zipper slider',(.0,-.104,z),(.011,.016,.006),'bb9f75',STUD,.002)
        w.plate('Leather pull',(.005,-.118,z-.008),(.008,.025,.003),'493328',COTTON,.001,.21,Z)

    def belt(self,side):
        # Forty-six millimetre webbing. Curve the web over the shoulder
        # and widen the stand-off at a pocket flap or metal closure.
        w=self.w
        samples=[(.178,-.046,.115),(.174,-.033,.064),(.159,-.029,.016),(.147,-.038,-.028),
                 (.138,-.058,-.076),(.12,-.102,-.108),(.098,-.139,-.126),(.07,-.176,-.139),
                 (.018,-.243,-.144),(-.05,-.321,-.105),(-.12,-.397,-.086),(-.155,-.453,-.062),
                 (-.162,-.496,-.016)]
        line=PchipInterpolator(range(len(samples)),samples)
        steps=np.linspace(0,len(samples)-1,49)
        cross=[(-.023,-.001),(-.022,-.002),(0.,-.0022),(.022,-.002),(.023,-.001),(.023,.001),
               (.022,.002),(0.,.002),(-.022,.002),(-.023,.001)]
        rows=[]
        for step in steps:
            x,y,z=line(step)
            dx,dy,dz=line.derivative()(step)
            h=sqrt(dy*dy+dz*dz)
            nx=h/sqrt(dx*dx+h*h)
            tv=-nx*dx/h
            row=[]
            for across,depth in cross:
                a=side*(x+across*nx)
                b=y+across*tv*dy/h
                c=z+across*tv*dz/h
                if step>3.:
                    gap=.009
                    if self.id==2:gap+=.016*hill(a,.034)
                    elif self.id!=0:gap+=.01*hill(a,.034)+.011*hill(b+.163,.034)
                    seam=self.front(a,b)-gap
                    c=min(c,seam)
                row.append((a,b,c+depth))
            rows.append(row)
        t=LEFT if side<0 else RIGHT
        w.loft('Shoulder harness',rows,WEB,t)
        for i in (1,3):
            w.tube('Woven edge',[(v[i][0],v[i][1],v[i][2]-.0005) for v in rows],.00103,'4e5057',t,n=4)

    def build(self):
        self.torso()
        if self.id==0:self.henley()
        if self.id in (1,3):self.collar(self.id==3)
        if self.id==2:self.bomber()
        self.belt(-1.)
        self.belt(1.)
        self.w.contact(.046,.621,skip=(LEFT,RIGHT))
        self.w.export()

for cut in range(4):Cut(cut).build()
print('PASS four seated garments and eight fitted seat belts')
