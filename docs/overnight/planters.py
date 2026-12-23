"""Four-sided precast tree surround. Brick-bed soil and foliage stay live."""
import streetkit as s
from streetkit import kit,site,points_profile,box,washer,post,Matrix
from math import pi,tau,cos,sin
from random import Random

BASE='645d50'
LOW='827b6e'
FACE='948a78'
LIP='b8aa92'
TOP='a99b85'
SEAM='5d574c'
BORDER='9a937f'
VERDIGRIS='356964'
PATINA='36605a'
OLD='9b774f'
COPPER='bd9460'
LINER='38392e'
CHIPS=['785438','514739','866245','6c4936','644e38']
site.labels.update({BASE:0,LOW:0,FACE:0,LIP:0,TOP:0,SEAM:0,BORDER:0,
                    VERDIGRIS:1,PATINA:1,OLD:1,COPPER:1,LINER:3})
site.labels.update({d:2 for d in CHIPS})

def course():
    if s.lod==0:
        points_profile((0,0,0),[(-.15,1.224,1.234,.048,LOW),(.069,1.295,1.305,.054,FACE),
                     (.101,1.369,1.379,.061,LIP),(.164,1.369,1.379,.061,TOP),
                     (.175,.98,.991,.06,LIP),(.072,.98,.991,.06,BASE)],'y')
        return
    # Water-shedding coping, relief joint and chamfered plinth.
    section=[(-.15,1.198,.048,BASE),(-.107,1.198,.048,BASE),(-.092,1.243,.063,LOW),
             (-.033,1.252,.072,FACE),(.04,1.267,.076,FACE),(.052,1.296,.078,BORDER),
             (.066,1.296,.078,BORDER),(.067,1.272,.073,SEAM),(.079,1.272,.073,SEAM),
             (.087,1.336,.076,LOW),(.097,1.367,.086,TOP),(.151,1.367,.086,TOP),
             (.17,1.344,.078,LIP),(.177,1.297,.067,TOP),(.176,1.039,.052,TOP),
             (.158,.983,.048,LIP),(.132,.982,.048,LOW),(.127,.972,.044,LINER),
             (.085,.972,.044,BASE)]
    if s.lod==1:section=[section[k] for k in [0,2,4,8,10,11,13,14,15,18]]
    points_profile((0,0,0),[(y,w,w+.01,r,c) for y,w,r,c in section],'y')

def panel(depth):
    z=depth
    y=-.021
    # Patinated access cover with cast sunrise relief, a pair of drain
    # ports and short reveals along the bottom stone.
    points_profile((0,y,z),[(-.016,.241,.112,.018,SEAM),(.009,.224,.102,.014,OLD),
            (.013,.213,.093,.013,VERDIGRIS),(.012,.196,.081,.012,PATINA)])
    for side in (-1,1):
        x=side*.401
        box((x,-.055,z-.001),(.138,.034,.014),SEAM)
        for k in range(3):
            box((side*(.215+k*.153),-.009,z-.002),(.005,.092,.013),LOW)
        if s.lod==2:
            for j in range(6):
                box((x+(j-2.5)*.021,-.055,z+.006),(.008,.034,.009),OLD)
            washer((side*.088,y,z+.011),.006,.006,COPPER,n=6)
    if s.lod==2:
        for j in range(11):
            a=.18+(pi-.36)*j/10
            b=.047+.019*abs(cos(a))
            def pt(r):
                return (r*cos(a),y-.026+r*sin(a),z+.014)
            post(pt(.026),pt(b),.0035,COPPER,5)
        washer((0,y-.024,z+.012),.006,.016,COPPER)
        box((0,y-.029,z+.016),(.148,.007,.006),OLD)
        for side in (-1,1):
            # Paired brass ties lie in the coping seam.
            x=side*.316
            box((x,.176,.586+depth-.629),(.004,.002,.153),SEAM)
            box((x,.125,depth+.054),(.004,.051,.003),BORDER)
            box((x,.177,.61+depth-.629),(.087,.006,.027),OLD,.002)
            for dx in [-.032,.032]:
                washer((x+dx,.18,.61+depth-.629),.002,.005,COPPER,n=6)

def mulch():
    # Small irregular pieces of bark stay clear of the central trunk.
    random=Random(316)
    for i in range(82):
        x=random.uniform(-.439,.439)
        z=random.uniform(-.448,.448)
        if x*x+z*z<.034:continue
        length=random.uniform(.031,.079)
        angle=random.random()*tau
        c=cos(angle)
        a=sin(angle)
        verts=[]
        for u,v,h in [(-.51,-.23,0),(-.33,.21,0),(.39,.19,0),(.5,-.12,0),(-.34,0,.21),(.31,0,.16)]:
            verts.append((x+length*(u*c-v*a),.107+length*h,z+length*(v*c+u*a)))
        s.solid(verts,[(0,1,4),(1,2,5,4),(2,3,5),(3,0,4,5),(3,2,1,0)],random.choice(CHIPS))

def treebox():
    course()
    if not s.lod:return
    for j in range(4):
        start=len(kit.mesh.verts)
        panel(.629 if j%2 else .634)
        if j:
            rot=Matrix.Rotation(j*pi*.5,3,'Z')
            kit.mesh.verts.ensure_lookup_table()
            for k in range(start,len(kit.mesh.verts)):
                v=kit.mesh.verts[k]
                v.co=rot@v.co
    if s.lod==2:mulch()

if __name__=='__main__':s.bake([('TreeBox',treebox)],'Corner Planter')
