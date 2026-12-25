"""Three removable wedding tiers and the music-box couple. Y up, +Z front."""
import sys
from pathlib import Path
from math import sin, cos, pi, tau
sys.path.insert(0,str(Path(__file__).parent))
from districts import X,Y,Z,BRASS,MODELS,build
from mathutils import Vector
from sculpt import ring

FROST, SATIN, LEAVES, PORCELAIN = 1,2,3,4
BUTTER, SUGAR, PEARL='ebd5aa','fff4dd','fff5e2'
ROSE, PINK, WINE='d65372','faa489','9f2444'
LEAF, MINT='407557','8eaa69'
GOLD, FOIL='d48d37','ffd895'
SUIT, HAIR, SKIN='152334','462526','c58660'

def flower(w,p,scale,axis,petals=ROSE):
    # The piping nozzle tilts away from the centre as the rose opens.
    a=Vector(axis).normalized()
    u=Vector(Y).cross(a)
    if u.length<.001:u=Vector(X)
    u.normalize()
    v=a.cross(u)
    p=Vector(p)
    w.oval('Rosette',p,[scale*.68]*3,petals,FROST,n=[5,7,10][w.lod])
    if not w.lod:return
    steps,loops=[(0,0),(16,1.47),(37,2.72)][w.lod]
    rims=[]
    for j in range(steps+1):
        t=j/steps
        arc=t*tau*loops
        d=cos(arc)*u+sin(arc)*v
        h=.94-.38*t+.091*sin(arc*4.)
        q=p+scale*((.065+.82*t)*d+h*a)
        rims.append([p+scale*(.05+.61*t)*d,q-scale*.064*d,q+scale*.066*d,
                     p+scale*((.16+.54*t)*d-.21*a)])
    w.loft('Rolled sugar petals',rims,PINK if petals==ROSE else 'ffd2aa',FROST)

def layer(w,i):
    r=.69-.15*i
    n=[24,44,80][w.lod]
    if i==0:
        w.lathe('Footed cake board',[(-.085,.672),(-.06,.729),(-.03,.746),(.002,.746),(.008,.721)],SUIT,SATIN,sides=n)
        w.lathe('Gold leaf',[(-.04,.745),(-.034,.749),(-.023,.749),(-.02,.745)],GOLD,BRASS,sides=n)
    w.lathe('Buttercream',[(0,r-.034),(.016,r-.004),(.032,r),(.283,r),(.303,r-.005),
            (.316,r-.019),(.321,r-.046),(.321,.053)],SUGAR,FROST,sides=n)
    w.lathe('Satin sash',[(.029,r),(.032,r+.004),(.091,r+.004),(.096,r)],WINE,SATIN,sides=n)
    def radial(a):return Vector((sin(a),0,cos(a)))
    def at(a,h,offset=.003):return (r+offset)*radial(a)+Vector((0,h,0))
    k=12-2*i
    if w.lod:
        for y in [.035,.091]:
            w.tube('Gilt selvage',[at(a*tau/n,y,.005) for a in range(n)],.0038,FOIL,BRASS,n=4,loop=True,ref=Y)
        for j in range(k):
            path=[at((j+t/12)*tau/k,.251-.086*sin(t*pi/12)) for t in range(13)]
            w.tube('Swag',path,.008, BUTTER,FROST,n=5)
            if w.lod==2:
                w.tube('Filigree',[p-Vector((0,.029,0)) for p in path],.0038,GOLD,BRASS,n=4)
                for p in path[2::2]:
                    w.oval('Pearl',p,(.012,.012,.012),PEARL,PORCELAIN,n=5)
    for j in range(k):
        a=tau*j/k
        flower(w,at(a,.244),.049,radial(a)+Vector((0,.54,0)),PINK if j%2 else ROSE)
        for s in [-1,1]:
            q=at(a,.243)
            b=a+s*.123/r
            p=at(b,.276,.011)
            w.tube('Piped leaf',[q,at((a+b)*.5,.272,.022),p],[.014,.026,.001],LEAF if s>0 else MINT,LEAVES,n=5)
    if w.lod:
        for j in range(4*k):
            a=tau*j/(4*k)
            w.oval('Scallop',at(a,.312,-.044),(.034,.019,.034),SUGAR,FROST,n=[4,5,7][w.lod])
    if i==2:
        for j in range(9):
            a=tau*j/9
            flower(w,at(a,.333,-.129),.058,Vector(Y)+radial(a)*.73)

def dance(w):
    # A glazed waltz in miniature. The two hands and curved arms meet.
    n=[10,16,26][w.lod]
    w.lathe('Music-box plinth',[(0,.19),(.006,.198),(.019,.196),(.028,.183),(.028,.03)],GOLD,BRASS,sides=n*2)
    w.lathe('Marzipan',[(.024,.178),(.031,.176),(.038,.163),(.038,.03)],SUGAR,FROST,sides=n)
    def limb(name,path,r,c):w.tube(name,path,r,c,PORCELAIN,n=[5,7,10][w.lod])
    for s in (-1,1):
        p=(.082+s*.024,.037,s*.049)
        limb('Trouser crease',[p,(.08+s*.02,.141,s*.029),(.082,.238,s*.022)],[.019,.022,.031],SUIT)
        w.oval('Patent leather',(p[0]-.016,.045,p[2]),(.043,.015,.02),'131626',PORCELAIN,n=n//2+2)
    w.lathe('Morning coat',[(.194,.061),(.242,.049),(.311,.066),(.338,.054),(.348,.031)],SUIT,PORCELAIN,(.079,0,0),sides=n)
    w.oval('Shirt front',(.026,.312,0),(.021,.036,.028),SUGAR,PORCELAIN,n=n)
    w.oval('Bow tie',(.015,.337,0),(.008,.01,.024),WINE,PORCELAIN,n=n//2+2)
    for s in [-1,1]:
        w.oval('Cheek',(.064*s,.385,.0),(.045,.053,.048),SKIN,PORCELAIN,n=n)
        w.oval('Glaze',(.075*s,.407,-.004),(.048,.044,.052),HAIR,PORCELAIN,n=n)
        for z in [-.023,.023]:
            w.oval('Painted eyes',(.026*s,.391,z),(.004,.004,.005),SUIT,PORCELAIN,n=6)
    w.oval('Chignon',(-.124,.414,-.007),(.024,.024,.032),HAIR,PORCELAIN,n=n)
    w.oval('Veil',(-.152,.291,-.015),(.034,.121,.069),'f4dfdb',PORCELAIN,n=n)
    rows=[]
    for y,r in [(.037,.113),(.048,.119),(.092,.096),(.155,.073),(.233,.041),(.285,.046),(.309,.057),(.332,.05),(.341,.03)]:
        rows.append([(-.106+.092*y+cos(a*tau/n)*(r+.024*r*sin(8*a*tau/n)),y,r*sin(a*tau/n)) for a in range(n)])
    w.loft('Full skirt',rows,PEARL,PORCELAIN)
    w.lathe('Waist sash',[(.232,.043),(.259,.046)],ROSE,SATIN,(-.083,0,0),sides=n)
    limb('Escort',[(.078,.312,.048),(.052,.258,.087),(-.058,.256,.057)],[.021,.017,.012],SUIT)
    limb('Hand on shoulder',[(-.084,.326,.038),(-.011,.304,.091),(.069,.338,.047)],[.016,.014,.009],SKIN)
    limb('Raised hand',[(-.077,.325,-.035),(-.103,.27,-.096),(-.018,.34,-.121)],[.017,.014,.011],SKIN)
    limb('Sleeve',[(.076,.317,-.044),(.091,.264,-.104),(-.014,.336,-.118)],[.021,.016,.013],SUIT)
    w.oval('Joined hands',(-.02,.338,-.118),(.018,.018,.017),SKIN,PORCELAIN,n=n//2+2)
    flower(w,(-.093,.436,.018),.022,Y)

MODELS.update(FondantBase=lambda w:layer(w,0),FondantMiddle=lambda w:layer(w,1),
              FondantTop=lambda w:layer(w,2),FirstDance=dance)
if __name__=='__main__':build(sys.argv[1:] or ['FondantBase','FondantMiddle','FondantTop','FirstDance'])
