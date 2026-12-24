"""Gas City arterial mast arm in street metres. The local pole is at the
origin. Drivers travelling toward -Z keep right, facing the nearer head.
"""
from math import pi, sin, cos
from metalwork import Machine, X, Y, Z, BARE, DARK, COAT, RUBBER, PAPER, AMBER, WHITE, RED

POST='566469'
GALV='879297'
BRACKET='354047'
BACK='292e30'
COWL='202425'
AMBER_EDGE='bd8d32'
RING='424949'

def visor(w, y):
    # Roll a sheet around the upper 210 degrees. Cut the lower corners
    # back so the light is readable at the near edge of the crosswalk.
    n=16 if w.lod else 5
    pts=[]
    for i in range(n+1):
        f=2*i/n-1
        a=f*1.88
        for r,z in [(.155,.145),(.155,.305-.104*f*f),(.149,.305-.104*f*f),(.149,.145)]:
            pts.append((sin(a)*r,y+cos(a)*r,z))
    faces=[]
    for i in range(n):
        for j in range(4):
            k=i*4+j
            q=i*4+(j+1)%4
            faces.append((k,q,q+4,k+4))
    faces.extend([(0,1,2,3),tuple(4*n+i for i in range(3,-1,-1))])
    w.add("Rolled cutaway sun hood",pts,faces,COWL,DARK,flat=True)

def stack(w, x, facing):
    first=len(w.parts)
    if w.lod:
        w.bevel("Amber conspicuity rim",(0,0,-.039),(.565,1.304,.042),AMBER_EDGE,PAPER,.064,.008,True)
        w.bevel("Matte backplate",(0,0,-.013),(.509,1.252,.021),BACK,DARK,.045,.004,True)
        w.bevel("Rear cover",(0,0,-.083),(.329,1.085,.086),BRACKET,COAT,.046,.009,True)
        for i in range(6):
            w.plate("Cooling rib", (0,.246+i*.042,-.133),(.241,.018,.029),BACK,DARK,.004)
        w.plate("Inspection decal",(.0,-.28,-.129),(.127,.057,.009),'bfbaa5',PAPER)
        for s in [-1,1]:
            for t in [-1,1]:
                w.rivet((s*.211,t*.562,.0),.015,Z,'767572',BARE)
    else:
        w.plate("Backplate",(0,.0,.005),(.557,1.304,.194),BACK,DARK)
    for j,(slot,c) in enumerate([(WHITE,'2be797'),(AMBER,'ffac18'),(RED,'ff3328')]):
        y=(j-1)*.371
        if w.lod:
            w.plate("Cast aluminium module",(0,y,.05),(.361,.368,.129),BACK,COAT,.026)
            w.flange("Glazing gasket",(0,y,.128),.045,.167,RING,RUBBER,Z,20)
            for t in (-1,1):
                w.flange("Left hinge",(-.184,y+.104*t,.075),.072,.018,GALV,BARE,Y,7)
                w.rivet((.153,y+.139*t,.114),.012,Z,GALV,BARE)
        # Front cap gets radial coordinates in pack_span.gd. The cover
        # itself is a single convex face to keep every lit pixel coplanar.
        n=24 if w.lod else 10
        w.lathe("Signal optic",[(.145,.148),(.153,.148)],c,slot,(0,y,0),Z,n,flat=True)
        visor(w,y)
    w.move(first,(x,5.26,0),Y,0 if facing>0 else pi)
    w.plate("Suspension tube",(x,6.032,0),(.088,.48,.088),BRACKET,BARE,.009)
    if w.lod:
        for h in [5.94,6.097,6.234]:
            w.flange("Locking collar",(x,h,0),.056,.089,POST,BARE,Y,12)
        w.flange("Arm saddle",(x,6.13,0),.187,.108,GALV,BARE,X,14)
        w.pipe("Power cable",[(x+.17,6.15,.0),(x+.178,5.981,-.029),(x+.038,5.88,-.025)],.016,COWL,RUBBER,n=6,points=3)

def mast(w):
    w.lathe("Tapered extension",[(3.12,.083),(3.397,.079),(6.27,.073)],POST,BARE,sides=12 if w.lod else 6)
    w.lathe("Cantilever", [(-6.83,.055),(-.185,.089),(-.044,.089)],GALV,BARE,axis=X,p=(0,6.13,0),sides=12 if w.lod else 6)
    if w.lod:
        for h in (3.19,3.49,5.057,6.127,6.269):
            w.flange("Post ferrule",(0,h,0),.089,.098,BRACKET,BARE,Y,12)
        for x in [-.141,-.191]:
            w.plate("Anchor flange",(x,6.136,0),(.044,.333,.288),POST,BARE,.013)
        for y in [-.133,.133]:
            for z in [-.114,.114]:
                w.rivet((-.215,6.13+y,z),.022,(-1,0,0),GALV,BARE,True)
        w.pipe("Lower gusset",[(0,5.06,0),(-.33,5.09,0),(-.61,5.31,0),(-1.11,6.09,0)],.039,POST,BARE,n=9,points=3)
        w.flange("Stay clamp",(-1.111,6.13,0),.142,.107,BRACKET,BARE,X,10)
        w.pipe("Supply loop",[(-.055,5.448,-.052),(-.336,5.598,-.079),(-.39,6.051,-.013)],.021,COWL,RUBBER,n=7)
        w.flange("End plug",(-6.83,6.13,0),.054,.066,BRACKET,RUBBER,X,10)
    stack(w,-3.17,1)
    stack(w,-6.27,-1)

if __name__=="__main__":
    for level in (0,2):
        w=Machine('MastArm',level)
        mast(w)
        w.exports(distance=.22,amount=.63)
