"""Gas City street fittings. Local +Y is vertical. Live text is mounted
on the original front datum, +Z. Positions and widths are in metres.
"""
from math import sin,cos,tau,pi
import advertising as casting
from advertising import kit,site,bpy,bmesh,root,begin,box,tint,v3,post,cylinder,solid
from mathutils import Vector,Matrix

out=casting.out=site.out=kit.out=root/'.build-tools/overnight/streetkit'
out.mkdir(exist_ok=True,parents=True)

IRON='263533'
DARK='182623'
BAND='435b57'
EDGE='84928a'
ZINC='949e9e'
CAP='c2c3b7'
NUT='717570'
SHOE='4c5353'
METAL='b8aa83'
BRASS='bea269'
BLACK='141c22'
WHITE='f2e9d1'
GOLD='dcbb75'
STREET='106655'
DISTRICT='3b5661'
WOOD=['ab7951','94603c','a56e46','a5724a','865634']
ARM='a87349'
site.labels.update({IRON:0,DARK:0,BAND:0,EDGE:1,ZINC:1,CAP:1,NUT:1,SHOE:0,
                    METAL:1,BRASS:1,BLACK:7,WHITE:0,GOLD:0,STREET:4,
                    DISTRICT:5,ARM:3})
site.labels.update({c:2 for c in WOOD})

def points_profile(at,sections,axis='z',n=None,cap=True):
    # Rounded, stamped profiles. Each new ring names the finish
    # on the surface between it and its predecessor.
    x,y,z=at
    n=[1,2,4][lod] if n is None else n
    prev=None
    for depth,w,h,r,dye,*shift in sections:
        ring=[]
        for i in range(4):
            a=i*pi/2
            cx=(w*.5-r)*(1 if i in (0,3) else -1)
            cy=(h*.5-r)*(1 if i in (0,1) else -1)
            for k in range(n+1):
                t=a+k*pi/(2*n)
                u=cx+r*cos(t)
                v=cy+r*sin(t)+(shift[0] if shift else 0)
                if axis=='z':p=x+u,y+v,z+depth
                elif axis=='y':p=x+u,y+depth,z+v
                else:p=x+depth,y+v,z+u
                ring.append(v3(p))
        if prev:
            for j in range(len(ring)):
                kit.mesh.faces.new((prev[j-1],prev[j],ring[j],ring[j-1])).material_index=tint(dye)
        elif cap:kit.mesh.faces.new(ring).material_index=tint(dye)
        prev=ring
    if cap:kit.mesh.faces.new(ring).material_index=tint(dye)

def washer(at,depth,r,dye,axis='z',n=8):
    # Short symmetric domed cap or hex head.
    p=[(0.,0.,''),(0.,r,dye),(.61*depth,r,dye),(depth,r*.75,dye),(depth,0.,dye)]
    if axis=='y':cylinder(*at,p,n)
    else:kit.lathe(p,n,at,axis)

def post_base():
    n=[6,10,20][lod]
    if not lod:
        cylinder(0,0,0,[(0.,0.,''),(0.,.087,SHOE),(.273,.079,SHOE),
                (.296,.044,ZINC),(1.917,.039,ZINC)],n)
        return
    # Lower shoe goes through the kerb. The flanged slip base and
    # sacrificial bolts sit above the top surface on both road types.
    cylinder(0,0,0,[(0.,0,''),(0.,.082,SHOE),(.142,.082,SHOE),(.15,.086,NUT),
        (.183,.086,NUT),(.19,.078,ZINC),(.19,.059,SHOE),(.24,.054,SHOE),
        (.249,.057,CAP),(.261,.057,NUT),(.282,.049,ZINC),
        (.284,.044,BLACK),(.614,.044,ZINC),(1.782,.039,ZINC),
        (1.792,.044,NUT),(1.827,.044,NUT),(1.839,.055,CAP),
        (1.867,.059,SHOE),(1.871,.043,SHOE),(2.497,.034,NUT)],n)
    if lod==2:
        for j in range(4):
            t=tau*(j+.5)/4
            washer((.07*sin(t),.187,.07*cos(t)),.014,.011,CAP,'y',6)
        for j in range(8):
            a=tau*j/8
            post((.052*cos(a),.198,.052*sin(a)),(.05*cos(a),.231,.05*sin(a)),.004,NUT,5)
        for h in [.302,1.768]:
            post((0,h,-.052),(0,h,.052),.009,NUT,6)
            washer((0,h,.049),.007,.013,CAP)
        for h in [.39,.435]:
            cylinder(0,h,0,[(0.,.044,''),(.003,.045,EDGE),(.009,.045,EDGE),(.012,.044,EDGE)],n)

def nameplate(y,cross=False,district=False):
    # The two long street blades cross at 90 degrees. The shorter
    # bottom plaque carries the local district tint on both faces.
    first=len(kit.mesh.verts)
    w,h=(1.31,.166) if district else (1.36,.22)
    f=.0525 if district else .052
    face=DISTRICT if district else STREET
    rim=GOLD if district else WHITE
    if lod==0:
        box((0,y,0),(w,h,f*2),face)
    else:
        path=[(.0,.0,EDGE),(.034,.0,NUT),(.046,.008,ZINC),(.048,.013,CAP),
              (f,.018,face),(f,.029,rim),(f,.041,face)]
        if lod==1:path=[(.0,.0,EDGE),(.041,.0,NUT),(f,.015,CAP),(f,.035,face)]
        front=[(d,w-cut,h-cut,.029-cut*.473,c) for d,cut,c in path]
        rear=[(-d,a,b,r,front[min(i+1,len(front)-1)][4]) for i,(d,a,b,r,c) in enumerate(front)]
        points_profile((0,y,0),rear[::-1]+front[1:])
        for s in [-1,1]:
            if lod==2:
                for dx in [-1,1]:
                    x=dx*(w*.5-.035)
                    washer((x,y,s*(f-.001)),s*.0038,.009,SHOE,n=10)
                    washer((x,y,s*(f+.002)),s*.004,.0067,CAP,n=6)
        if lod==2:
            for dx in (-1,1):
                x=dx*(w*.5-.086)
                for z in (-.012,.012):
                    washer((x,y+h*.5-.0008,z),.0045,.0059,NUT,'y',6)
    if cross:
        kit.mesh.verts.ensure_lookup_table()
        rot=Matrix.Rotation(-pi*.5,3,'Z')
        for j in range(first,len(kit.mesh.verts)):
            v=kit.mesh.verts[j]
            v.co=rot@v.co

def street_sign():
    post_base()
    nameplate(1.946,district=True)
    nameplate(2.15)
    nameplate(2.41,cross=True)
    if lod:
        # Visible bosses connect each gap. Low profile to avoid the text.
        for h,r in [(2.035,.042),(2.28,.048),(2.522,.039)]:
            cylinder(0,h,0,[(-.027,.04,''),(-.018,r,CAP),(.016,r,NUT),(.023,.034,ZINC),(.024,0,EDGE)],12)
        washer((0,2.546,0),.013,.027,METAL,'y',8)

def bake(designs,file,spacing=2.2):
    global lod
    for index,(key,build) in enumerate(designs):
        for lod in range(3):
            site.detail=casting.lod=lod
            begin()
            build()
            ob=casting.finish(key,((index-(len(designs)-1)*.5)*spacing,0,0))
            ob['installed']=key
    casting.save(file,3*len(designs))

def casting_strip(x,width,path,dye):
    # Variable-width castings follow a spline in the Y,Z plane.
    strip=[]
    for i,(y,z,r) in enumerate(path):
        a=Vector(path[max(i-1,0)][:2])
        b=Vector(path[min(len(path)-1,i+1)][:2])
        dy,dz=(b-a).normalized()
        strip.append([(y+s*dz*r,z-s*dy*r) for s in (-1,1)])
    side=[q[0] for q in strip]+[q[1] for q in reversed(strip)]
    n=len(side)
    pts=[(x+a*width,y,z) for a in [-.5,.5] for y,z in side]
    faces=[tuple(reversed(range(n))),tuple(range(n,n*2))]
    faces.extend((i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n))
    solid(pts,faces,dye,.0037 if lod==2 else 0.)

def slat(y,z,d,h,paint,angle):
    if not lod:
        box((0,y,z),(1.614,h,d),paint)
        return
    first=len(kit.mesh.verts)
    rings=[(-.81,d-.013,h-.013,.005,paint),(-.802,d,h,.011,paint),
           (.802,d,h,.011,paint),(.81,d-.013,h-.013,.005,paint)]
    if lod==1:rings=rings[1:3]
    points_profile((0,y,z),rings,'x',3 if lod==2 else 1)
    rot=Matrix.Rotation(angle,3,'X')
    center=Vector((0,-z,y))
    kit.mesh.verts.ensure_lookup_table()
    for j in range(first,len(kit.mesh.verts)):
        v=kit.mesh.verts[j]
        v.co=rot@(v.co-center)+center

def supports(x):
    for s in (-1.,1.):
        z=.181*s-.011
        if lod:
            points_profile((x,0,z),[(0,.154,.148,.026,DARK),(.029,.154,.148,.026,IRON),
                        (.04,.135,.129,.019,BAND),(.048,.091,.092,.018,IRON)],'y',2 if lod==2 else 1)
            if lod==2:
                for t in (-1,1):
                    washer((x+t*.055,.035,z),.006,.014,EDGE,'y',9)
                    washer((x+t*.055,.041,z),.012,.0095,ZINC,'y',6)
                for k in [.083,.361]:
                    box((x,k,z-s*.029),(.074,.021,.096),BAND,.006)
        profile=[(.012,z,.043),(.137,z-s*.02,.031),(.239,z-s*.039,.029),
                 (.34,z-s*.031,.034),(.43,z-.01*s,.043)]
        casting_strip(x,.059,profile if lod else profile[::4],IRON)
    # Raked rear support and roll-over armrest.
    casting_strip(x,.062,[(.411,-.215,.042),(.568,-.251,.028),(.88,-.292,.023)],IRON)
    casting_strip(x,.078,[(.424,-.237,.034),(.423,.0,.029),(.443,.241,.031)],IRON)
    arm=[(.467,.132,.024),(.533,.155,.021),(.61,.182,.018),(.652,.194,.023),
         (.68,.178,.021),(.689,.113,.016),(.687,-.126,.021),(.661,-.251,.028)]
    if lod==1:arm=[arm[i] for i in [0,2,4,5,7]]
    if lod:
        casting_strip(x,.047,arm,IRON)
        casting_strip(x,.038,[(.496,-.209,.018),(.584,-.188,.013),(.644,-.143,.013),(.685,-.037,.021)],BAND)
        points_profile((x,.0,-.022),[(.695,.096,.382,.041,WOOD[4]),
             (.706,.106,.404,.044,ARM),(.728,.106,.404,.044,ARM),(.737,.096,.39,.041,ARM)],'y')
    else:
        box((x,.711,-.02),(.097,.047,.429),ARM)
        box((x,.581,.149),(.052,.234,.051),IRON)
    if lod==2:
        # Cast rosette and bent stretcher add relief under each end.
        for s in (-1.,1.):
            washer((x+s*.026,.296,-.012),s*.016,.049,IRON,'x',14)
            washer((x+s*.042,.296,-.012),s*.005,.023,BRASS,'x',12)
            washer((x+s*.048,.296,-.012),s*.003,.013,SHOE,'x',6)
        for s in (-1.,1.):
            casting_strip(x,.034,[(.22,.16*s-.02,.013),(.245,.095*s-.02,.016),
                 (.3,.0,.019),(.35,-.092*s-.014,.015),(.421,-.145*s-.014,.012)],BAND)
        for z in [-.162,.113]:
            washer((x,.734,z),.006,.009,METAL,'y')

def bench():
    for x in (-.68,.68):supports(x)
    for i in range(5):
        z=-.21+i*.104
        y=.486+.028*z+.28*z*z
        slat(y,z,.094,.059,WOOD[i],-.028-.56*z)
        if lod==2:
            for x in [-.68,.68]:
                washer((x,y+.028,z),.004,.012,SHOE,'y',9)
                washer((x,y+.031,z),.003,.0081,METAL,'y')
    for i in range(4):
        y=.595+i*.097
        z=-.238-(y-.792)*.114
        slat(y,z,.052,.084,WOOD[(2*i+3)%5],-.112)
        if lod==2:
            for x in [-.68,.68]:
                washer((x,y,z+.025),.004,.011,NUT)
                washer((x,y,z+.029),.003,.007,METAL)
    if lod:
        post((-.7,.296,-.012),(.7,.296,-.012),.022,DARK,10 if lod==2 else 5)
        # Keep the engraved plaque below its existing label at z=-.198.
        points_profile((0,.792,0),[(-.228,.416,.093,.009,SHOE),(-.209,.416,.093,.009,SHOE),
            (-.204,.411,.089,.008,BRASS),(-.201,.405,.084,.008,METAL),
            (-.201,.394,.075,.005,BRASS)])
        for side in [-1.,1.]:
            washer((side*.184,.792,-.202),.004,.0055,SHOE)
    else:
        box((0,.792,-.212),(.41,.083,.021),BRASS)

if __name__=='__main__':
    bake([('Names',street_sign),('Seat',bench)],'Street Names and Seating')
