"""Wall mounted fan, fused disconnect, stand and refrigeration lines."""
from math import pi, tau, cos, sin
import cabinets as c
from cabinets import s, box, kit, site, post, panel, washer, points_profile
from streetkit import solid

IVORY='b7b7a8'
CREAM='c9c9bc'
LIP='92958c'
ZINC='787e7b'
VENT='4e5656'
SHAFT='303130'
STEEL='b2b4aa'
CAGE='656f6a'
BLACK='131819'
COIL='202627'
COPPER='b57a44'
GREEN='7fb888'
STRIPE='23484c'
PRINT='d9d7bf'
RED='a84131'
RUBBER='2b2924'
FAN='414b47'
HUB='858780'
OXIDE='79573f'
for mark,colours in [
    (0,[IVORY,CREAM,LIP]),(1,[ZINC,VENT,STEEL,SHAFT,CAGE]),(2,[COPPER,OXIDE]),
    (3,[BLACK,COIL,RUBBER]),(4,[GREEN]),(5,[STRIPE,PRINT,RED]),(8,[FAN,HUB])]:
    site.labels.update({k:mark for k in colours})

def body():
    if s.lod==0:
        box((0,0,0),(.934,.611,.397),IVORY)
        box((.294,0,.201),(.227,.25,.014),LIP)
        return
    points_profile((0.,0.,0.),[
        (-.186,.913,.597,.033,LIP),(-.168,.931,.602,.038,IVORY),
        (.124,.931,.602,.038,IVORY),(.132,.917,.586,.031,LIP),
        (.139,.917,.586,.031,SHAFT),(.15,.931,.601,.036,CREAM),
        (.181,.931,.601,.036,IVORY),(.189,.917,.588,.031,CREAM)])
    box((.156,0,.19),(.009,.564,.006),VENT)
    for sign in [-1,1]:
        # Cooling slots at the ends and a rolled front lip.
        box((.467*sign,.007,-.031),(.008,.438,.227),COIL)
        for i in range(4 if s.lod==1 else 11):
            y=.007+(.416*(i/(3 if s.lod==1 else 10)-.5))
            box((.473*sign,y,-.031),(.019,.011,.227),ZINC)
        if s.lod==2:
            for i in range(4):
                box((.474*sign,.01,-.126+i*.064),(.013,.421,.008),VENT)
            for y in [.261,-.261]:
                washer((.433*sign,y,.187),.009,.012,ZINC,n=6)
    for j in range(5):
        y=-.225+j*.036
        box((.308,y,.192),(.212,.021,.009),COIL)
        box((.308,y+.006,.198),(.22,.011,.017),LIP)
    panel((.307,.148,.195),(.205,.084),.019,STRIPE,.014)
    if s.lod==2:
        # Embossed wave badge and tiny manufacturer's data plate.
        for i in [-1,0,1]:
            box((.261+i*.025,.149,.206),(.012,.045,.006),PRINT,0.,-.334)
        box((.361,.157,.206),(.078,.009,.006),PRINT)
        box((.349,.138,.206),(.055,.006,.006),PRINT)
        box((.28,.037,.19),(.112,.068,.007),PRINT)
        for i in range(5):
            box((.275,.045-i*.008,.194),(.073+.006*(i%3),.003,.003),VENT)
        box((.28,.062,.195),(.093,.008,.003),RED)
        panel((.389,.042,.194),(.043,.031),.015,RUBBER,.012)
        washer((.389,.042,.201),.005,.008,GREEN)
        for sign in [-1,1]:
            washer((.183,.252*sign,.189),.008,.009,ZINC,n=6)

def disk():
    x=-.131
    n=[10,18,40][s.lod]
    def turn(profile):kit.lathe(profile,n,(x,0.,0.),'z')
    if s.lod==0:
        turn([(.184,0,COIL),(.184,.276,COIL),(.229,.276,ZINC),(.23,.245,IVORY),(.23,.0,COIL)])
        return
    turn([(.183,0,COIL),(.183,.26,COIL),(.196,.26,COIL),(.196,.0,BLACK)])
    turn([(.185,.277,LIP),(.199,.282,LIP),(.218,.279,CREAM),(.234,.261,IVORY),
          (.234,.249,STEEL),(.213,.241,VENT),(.187,.241,COIL)])
    # Five curved, twisted blades, welded to a common spindle. Only these
    # vertices and the domed hub spin. The guard remains fixed.
    turn([(.191,.0,FAN),(.193,.062,FAN),(.229,.061,HUB),(.24,.049,HUB),(.243,.0,FAN)])
    for i in range(5):
        a=i*tau/5
        vertices=[]
        for r,shift,spread,z in [(.041,.0,.34,.21),(.123,.177,.407,.21),(.201,.468,.357,.206),(.223,.55,.28,.207)]:
            for phi,d in [(-spread,0.),(spread,.014),(spread,.02),(-spread,.006)]:
                t=a+shift+phi
                vertices.append((x+r*cos(t),r*sin(t),z+d))
        faces=[(0,1,2,3),(12,15,14,13)]
        for l in range(0,12,4):
            for j in range(4):
                k=l+(j+1)%4
                faces.append((j+l,k,k+4,j+l+4))
        solid(vertices,faces,FAN)
    # The shell lip stops before the outermost wire. Bridge the disc
    # with four reinforcing spokes supporting the concentric rings.
    for j in range(4):
        a=pi*.25*j+.075
        u,v=.263*cos(a),.263*sin(a)
        post((x-u,-v,.246),(x+u,v,.246),.0055,VENT,5)
    for r in ([.122,.205] if s.lod==1 else [.062,.093,.124,.155,.186,.217,.244]):
        kit.lathe([(.248,r-.003,CAGE),(.249,r+.003,CAGE),(.255,r+.003,CAGE),(.255,r-.003,CAGE),
                   (.248,r-.003,CAGE)],26 if s.lod==2 else 12,(x,0,0),'z')
    washer((x,0,.247),.011,.047,CAGE,n=16)
    if s.lod==2:
        washer((x,0,.257),.004,.032,STEEL,n=16)
        for i in range(4):
            a=pi*.5*i+.075
            washer((x+.268*cos(a),.268*sin(a),.224),.016,.011,ZINC,n=6)

def mounting():
    for side in [-1,1]:
        x=side*.325
        box((x,-.331,.003),(.069,.048,.439),VENT)
        box((x,-.455,-.181),(.067,.279,.051),ZINC)
        if s.lod:
            for j in [-1,1]:
                box((x,-.304,.109*j),(.059,.033,.074),RUBBER)
                if s.lod==2:washer((x,-.355,.174*j),.011,.014,ZINC,'y',6)
            post((x,-.563,-.168),(x,-.346,.129),.018,VENT)
            washer((x,-.574,-.157),.018,.019,STEEL,n=6)
        # Two copper lines, returned into the cabinet and clamped to the brick.
        u=side*.081
        if s.lod:
            r=.017 if side==1 else .023
            post((u,-1.302,-.122),(u,-.263,-.122),r,COPPER if side==1 else RUBBER,9)
            for y in [-1.174,-.982,-.405]:
                box((u,y,-.142),(.084,.037,.123),ZINC,.005 if s.lod==2 else 0.)
            for y in [-.913,-.458,-.344]:
                post((u,y,-.122),(u,y+.035,-.122),.026,OXIDE,8)
        else:
            box((u,-.793,-.123),(.045,1.03,.041),ZINC)
    if s.lod==2:
        for y in [-1.169,-.404]:
            for side in [-1,1]:
                washer((side*.083,y,-.082),.006,.009,STEEL,n=6)
    panel((0,-.681,-.097),(.452,.446),.217,VENT,.018)
    if s.lod:
        panel((0,-.678,.024),(.438,.42),.046,LIP,.017)
        panel((0,-.589,.048),(.237,.084),.018,SHAFT,.009)
        box((.02,-.59,.061),(.151,.039,.012),RUBBER)
        box((-.042,-.59,.076),(.048,.064,.031),RED,.006 if s.lod==2 else 0)
        for i in range(4):
            box((0,-.826+i*.032,.046),(.27,.019,.012),SHAFT)
            box((0,-.821+i*.032,.052),(.273,.012,.019),ZINC)
        if s.lod==2:
            for side in [-1,1]:
                for y in [-.511,-.851]:
                    washer((.187*side,y,.047),.006,.009,VENT,n=6)
                for y in [-.572,-.784]:
                    post((.218*side,y-.033,.021),(.218*side,y+.033,.021),.014,ZINC,7)

def assembly():
    body()
    disk()
    mounting()

if __name__=='__main__':s.bake([('Service',assembly)],'Wall Condenser')
