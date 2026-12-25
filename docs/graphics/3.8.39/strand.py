"""Lifeguard parasols with sliding heads, stretcher bars and bound scallops."""
import sys
from math import sin,cos,pi,tau
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from districts import X,Y,Z, PAINT,IRON,ZINC,WOOD,BRASS,MODELS,build
WHITE,STRIPE,PIPING,TERRY,BAND=range(11,16)
CREAM='fff0d2'
CANVAS='faf6ef'
EDGE='d2b98c'
RIM='ababa3'
TIN='807872'
PEWTER='41484a'
WALE='996538'
BAMBOO='c08545'
HORN='705337'
CLASP='ac7839'
N=12

def surface(w,name,profile,rings,columns,colour,slot):
    points=[profile(i/rings,j/columns) for i in range(rings+1) for j in range(columns+1)]
    quads=[]
    for i in range(rings):
        for j in range(columns):
            k=i*(columns+1)+j
            quads.append((k,k+1,k+columns+2,k+columns+1))
    w.add(name,points,quads,colour,slot)
    # Blender's volume-based winding pass can invert isolated open sheets.
    # Point the finished pile and the top of each gore away from the ground.
    mesh=w.parts[-1][0].data
    if name in ('Terry','Gore') and sum(f.normal.z for f in mesh.polygons)<0:
        mesh.flip_normals()
        mesh.update()
    if name=='Valance' and sum(f.normal.x*f.center.x+f.normal.y*f.center.y for f in mesh.polygons)<0:
        mesh.flip_normals()
        mesh.update()

def sail(t,s,h,k):
    theta=(k+s)*tau/N
    # The gores pull taut at the ribs. Catenary dips and fluting grow toward the hem.
    belly=sin(pi*s)**2
    reach=1.45-.052*belly+.013*sin(4*pi*s)*belly
    radius=.044+t*(reach-.044)-h*(.016-.017*cos(6*pi*s))
    y=2.437-.465*t**1.79-.042*t**1.53*belly-h*(.067+.085*belly)
    return radius*cos(theta),y,radius*sin(theta)

def parasol(w):
    n=w.count(8,14,24)
    w.lathe('Teak shaft',[(0,.038),(.772,.038),(.812,.034),(2.405,.034)],WALE,WOOD,sides=n)
    for y,r in [(.811,.044),(1.723,.054),(2.37,.062)]:
        w.lathe('Runner',[(-.071,r),(-.054,r+.005),(.024,r+.005),(.027,r+.015),(.064,r+.015)],HORN,WOOD,(0,y,0),sides=n)
        if w.lod:
            w.bead('Bushing',(0,y-.041,0),r+.005,.006,CLASP,BRASS,Y,n,6)
            w.bead('Bezel',(0,y+.021,0),r+.005,.004,RIM,ZINC,Y,n,6)
    w.lathe('Finial',[(2.404,.08),(2.443,.083),(2.467,.051),(2.479,.023),(2.479,.001)],BAMBOO,WOOD,sides=n)
    if w.lod:
        w.lathe('Pin',[(-.069,.008),(.084,.008)],RIM,ZINC,(0,1.631,0),X,sides=8)
        w.bead('Ring',(.08,1.601,0),.032,.0032,RIM,ZINC,Z,15,6)
        w.tube('Pull cord',[(.077,1.575,.0),(.052,1.507,.012),(.04,1.387,.018),(.048,1.318,.008)],.004,EDGE,PIPING,n=6)
    m=w.count(2,5,10)
    n=w.count(2,6,12)
    for k in range(N):
        c,slot=(CANVAS,STRIPE) if k%2 else (CREAM,WHITE)
        surface(w,'Gore',lambda t,s:sail(t,s,0,k),m,n,c,slot)
        surface(w,'Valance',lambda h,s:sail(1,s,h,k),w.count(1,1,3),n,c,slot)
        if not w.lod:continue
        theta=tau*k/N
        def spar(t):
            x,y,z=sail(t,0,0,k)
            return x,y-.021,z
        w.tube('Bent cane',[spar(i/m) for i in range(m+1)],.012,BAMBOO,WOOD,n=w.count(3,5,8))
        w.bar('Stretcher',(.049*cos(theta),1.761,.049*sin(theta)),spar(.388),.0096,WALE,WOOD)
        w.tube('Roll hem',[sail(1,j/n,1,k) for j in range(n+1)],.0054,CREAM,PIPING,n=w.count(3,4,6))
        if w.lod<2:continue
        w.tube('Top stitch',[sail(i/m,0,0,k) for i in range(m+1)],.0041,EDGE,PIPING,n=5)
        w.tube('Welt',[sail(1,j/n,0,k) for j in range(n+1)],.0045,CREAM,PIPING,n=5)
        x,y,z=spar(.388)
        w.lathe('Clip',[(-.024,.018),(.024,.018)],CLASP,BRASS,(x,y,z),(-sin(theta),0,cos(theta)),sides=8)
        w.lathe('End cap',[(-.014,.015),(.013,.015),(.017,.003)],TIN,ZINC,spar(.983),(cos(theta),-.483,sin(theta)),sides=8)
        w.bar('Corner',sail(1,0,0,k),sail(1,0,1,k),.004,CREAM,PIPING)

def towel(w):
    def terry(t,s):
        x=.363+1.629*t+.007*sin(s*9+t*8)
        z=-.39+.78*s+.012*sin(7*t+1)*(.3+.7*s)
        fold=.017*(cos(37*t-2.8*s)+1)**2*.25*(sin(11*t+6*s)+1)*.5
        dent=.005*(1+cos(t*19+s*8))
        lip=.014*(abs(2*s-1)**10+abs(2*t-1)**8)
        return x,.006+lip+dent+fold,z
    m=w.count(1,3,6)
    n=w.count(2,6,14)
    # Thin twin stripes at each selvage, wide stripes across the field.
    bands=[0.,.019,.043,.053,.079,.213,.306,.448,.552,.694,.787,.921,.947,.957,.981,1.]
    for i,(a,b) in enumerate(zip(bands,bands[1:])):
        surface(w,'Terry',lambda t,s:terry(a+t*(b-a),s),m if b-a>.065 else 1,n,CREAM if i%2==0 else CANVAS,TERRY if i%2==0 else BAND)
    if w.lod:
        for end in [0.,1.]:
            w.tube('Binding',[terry(i/42,end) for i in range(43)],.003,EDGE,TERRY,n=4)
            w.tube('Fringe binding',[terry(end,i/n) for i in range(n+1)],.004,CREAM,TERRY,n=5)
            if w.lod==2:
                for j in range(42):
                    x,y,z=terry(end,(.5+j)/42)
                    dx=(2*end-1)*(.031+.006*sin(21.*j))
                    w.tube('Fringe',[(x,y,z),(x+.51*dx,.012,z+.005*sin(j)),(x+dx,.004,z+.005*cos(j))],.0042,CREAM,TERRY,n=4)

MODELS.update({'Parasol':parasol,'BeachTowel':towel})
if __name__=='__main__':
    build(sys.argv[1:])
