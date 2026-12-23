"""Fittings for four Gas City neighbourhoods. Local +Z points to the street.
All dimensions are metres. The two sides of each porch share a draw call.
"""
from math import pi, cos, sin, tau
import streetkit as s
from streetkit import kit,site,casting,box,begin,washer,post,points_profile as stamp,cylinder,solid
out=s.out=site.out=kit.out=casting.out=s.root/'.build-tools/overnight/porches'
out.mkdir(parents=True,exist_ok=True)
INK='202832'
BACK='101721'
TEAL='2b4d54'
POST='924b2a'
COPPER='ad602c'
CEDAR='965b39'
COLORS=['254853','7e3027','2a3b4a','324835']
FLAX='f4ecdb'
CREAM='daceb4'
SHADOW='b9b3a4'
FLAG='ba3225'
PALE='b7babc'
GOLD='c28c48'
EDGE='e9bc78'
BRASS='815228'
SLATE='697677'
BRONZE='5b4131'
WHITE='fff3d2'
HONEY='ffd896'
BEESWAX='ffcc76'
WOOD='855336'
TAN='b77a4d'
BARK='603a2a'
COVER='384450'
VERDIGRIS='336459'
MOSS='284839'
PINE='396069'
RAIL='f5f1da'
PLATE='1c2832'
for i,group in enumerate([
        ['de5436',BACK,INK,TEAL,CREAM,SHADOW,FLAG,COVER,FLAX,RAIL,*COLORS],
        [GOLD,EDGE,BRASS,PALE,BRONZE,SLATE,COPPER],
        [WOOD,TAN,BARK,CEDAR,POST],
        [WHITE,HONEY,BEESWAX],[PLATE],[],[],
        [MOSS,PINE,VERDIGRIS]]):
    site.labels.update({color:i for color in group})
SIDES=(-1,1)
def trim(at,size,paint,r=.004,roll=0.):
    box(at,size,paint,r if s.lod==2 else 0.,roll)

def barrel(at,profile,paint,m=10):
    cylinder(*at,[(h,r,paint) for h,r in profile],m)

def mailcase(x,y,z,w,d,h,col,count):
    # Folded, half-round lid and flat base. Keep a shoulder on each side.
    outline=[(-w,y),(-w,y+h*.5)]
    outline.extend((-w*cos(k*pi/count),y+h*.5+h*.5*sin(k*pi/count)) for k in range(1,count+1))
    outline.append((w,y))
    n=len(outline)
    verts=[(x+a,b,depth) for depth in [z-d,z] for a,b in outline]
    solid(verts,[tuple(range(n)),tuple(reversed(range(n,n*2)))]+
          [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],col)

def mailbox(j):
    x=-2.154
    y=.946
    z=5.988
    mail=COLORS[j]
    trim((x,.488,z),(.141,.964,.144),WOOD,.008)
    if not s.lod:
        mailcase(x,y,6.224,.299,.525,.43,mail,4)
        box((x+.311,1.277,z+.016),(.034,.339,.056),FLAG)
        return
    detail=s.lod==2
    n=20 if detail else 8
    # Seat, apron, stone shoe and two triangular braces.
    trim((x,y-.034,z),(.53,.071,.461),TAN,.008)
    trim((x,.127,z),(.181,.187,.182),SHADOW,.012)
    trim((x,.222,z),(.197,.036,.197),CREAM,.007)
    for a in SIDES:
        trim((x+a*.127,.793,z),(.304,.061,.109),WOOD,.004,a*.864)
        if detail:
            washer((x+a*.195,.879,z+.055),.006,.013,BRASS)
            washer((x+a*.042,.688,z+.073),.008,.014,GOLD)
    # Rolled edges around a separate door and the rubber seal.
    mailcase(x,y,6.178,.295,.486,.422,mail,n)
    mailcase(x,y-.004,6.194,.306,.026,.438,SLATE,n)
    mailcase(x,y,6.203,.299,.013,.424,BACK,n)
    mailcase(x,y+.006,6.214,.291,.011,.41,GOLD,n)
    mailcase(x,y+.016,6.22,.28,.007,.39,mail,n)
    trim((x,1.162,6.224),(.445,.146,.012),BRASS,.005)
    trim((x,1.162,6.232),(.428,.133,.008),PLATE,.003)
    # Leave room for the address sign at z=6.242, y=1.163.
    if detail:
        for a in SIDES:
            for b in SIDES:
                washer((x+.198*a,1.162+.048*b,6.237),.003,.008,EDGE)
        trim((x,1.306,6.224),(.186,.025,.021),GOLD)
        trim((x,1.306,6.251),(.147,.017,.04),BRASS)
        trim((x,1.307,6.274),(.181,.027,.012),EDGE)
        for z1 in [5.714,5.767]:
            mailcase(x,y-.002,z1,.301,.024,.43,SLATE,n)
        for a in SIDES:
            trim((x+a*.152,y+.026,6.223),(.115,.042,.018),SLATE)
            post((x+a*.152-.071,y+.011,6.236),(x+a*.152+.071,y+.011,6.236),.012,PALE,10)
            washer((x+a*.152,y+.036,6.232),.007,.006,BRASS)
            for i in range(3):
                trim((x+a*.298,1.061+i*.037,5.935),(.009,.016,.181),BACK,.002)
            for y1 in [y+.022,y+.181]:
                washer((x+a*.296,y1,5.813),a*.009,.013,PALE,'x')
    # Hinged flag with a pressed rim and pin.
    trim((x+.321,1.243,z+.013),(.021,.356,.038),FLAG)
    trim((x+.321,1.376,z+.092),(.022,.106,.156),FLAG)
    if detail:
        trim((x+.335,1.376,z+.092),(.008,.081,.121),'de5436',.003)
        trim((x+.327,1.38,z+.171),(.031,.114,.014),BRASS)
        for d,r,c in [(0,.047,BACK),(.028,.032,PALE),(.039,.021,GOLD)]:
            washer((x+.297+d,1.091,z+.013),.015,r,c,'x',10)

def light(j,a):
    x=(1.128 if j==2 else 1.244)*a
    y=2.181
    z=4.188
    bronze=[INK,BRONZE,COVER,TEAL][j]
    shade=[HONEY,BEESWAX,WHITE,HONEY][j]
    detail=s.lod==2
    if not s.lod:
        box((x,y,4.134),(.212,.335,.254),bronze)
        box((x,y,4.264),(.166,.236,.008),shade)
        return
    stamp((x,y,4.),[(0,.188,.331,.031,BACK),(.026,.188,.331,.031,bronze),
        (.032,.151,.3,.038,BRASS)],n=3 if detail else 1)
    trim((x,y,4.077),(.088,.157,.111),bronze)
    if detail:
        for sign in SIDES:
            washer((x,y+sign*.132,4.034),.009,.009,EDGE)
    if j in (0,3):
        # Pitched pagoda roof, pressed brass rails and corner bars.
        n=3 if detail else 1
        stamp((x,y,z),[(-.157,.073,.079,.012,BACK),(-.138,.196,.199,.012,bronze),
              (-.119,.212,.216,.01,bronze),(-.114,.21,.209,.011,GOLD),
              (-.102,.179,.184,.01,bronze),(.121,.191,.195,.01,shade),
              (.143,.226,.229,.011,bronze),(.154,.245,.245,.012,GOLD),
              (.166,.25,.25,.012,bronze),(.189,.137,.14,.01,bronze),
              (.224,.078,.08,.01,bronze),(.23,.074,.076,.01,BRASS)],'y',n)
        for b in SIDES:
            for c in SIDES:
                trim((x+b*.089,y+.011,z+c*.091),(.019,.251,.018),bronze,.002)
            if detail:
                if j==0:
                    trim((x+b*.041,y+.01,z+.099),(.012,.235,.014),bronze,.002,b*.346)
                else:
                    trim((x,y+.012+b*.062,z+.1),(.168,.01,.009),GOLD,.001)
                    trim((x+b*.047,y+.012,z+.099),(.011,.224,.011),bronze,.001)
    elif j==1:
        # Hexagonal lantern with flared copper cap.
        cylinder(x,y,z,[(-.159,0.,''),(-.158,.043,BRASS),(-.111,.107,bronze),
             (-.094,.104,GOLD),(.133,.113,shade),(.142,.135,bronze),
             (.161,.138,COPPER),(.229,.036,BRONZE),(.232,0.,GOLD)],6)
        for k in range(6):
            dx=cos(k*pi/3)*.108
            dz=sin(k*pi/3)*.108
            post((x+dx,y-.116,z+dz),(x+dx,y+.139,z+dz),.009,bronze,6)
    else:
        # Opal cylindrical sconce, bronze heat shields and recessed trim.
        cylinder(x,y,z,[(-.156,0.,''),(-.156,.084,bronze),(-.147,.092,bronze),
             (-.058,.092,bronze),(-.051,.092,GOLD),(-.047,.082,BACK),
             (.136,.082,shade),(.141,.092,bronze),(.226,.092,bronze),(.23,0.,GOLD)],
             20 if detail else 8)
        return
    if detail:
        cylinder(x,y,z,[(.229,0.,''),(.229,.035,BRASS),(.236,.036,GOLD),(.245,.021,GOLD),
             (.26,.024,BRASS),(.277,.02,EDGE),(.287,.012,GOLD),(.291,0.,GOLD)],12)

def section(x,y,z,path,dye):
    # Extrude a stepped trim profile on the vertical axis.
    stamp((x,y,z),[(dy,w,w,r,dye) for dy,w,r in path],axis='y',n=1)

def columns(j,a):
    x=a*(1.962,1.798,2.244,4.963)[j]
    top=(2.643,2.627,3.023,6.001)[j]
    z=5.292
    paint=[FLAX,CREAM,INK,RAIL][j]
    if s.lod==0:
        box((x,top-.116,z),(.346,.215,.346),paint)
        return
    section(x,.634,z,[(0,.29,.012),(.065,.29,.012),(.128,.233,.009),(.151,.221,.006)],paint)
    section(x,top,z,[(-.312,.218,.006),(-.284,.246,.011),(-.208,.246,.011),
                    (-.123,.347,.008),(-.069,.367,.013),(-.061,.418,.012),(0,.418,.012)],paint)
    if s.lod==2:
        for y in (.651,top-.221,top-.076):
            w=.301 if y<1 else .265 if y<top-.1 else .384
            trim((x,y,z),(w,.026,w),SHADOW if j!=2 else COPPER)
        if j!=2:
            for k in range(3):
                trim((x+(k-1)*.047,1.521,z+.106),(.018,1.418,.012),SHADOW)
        if j==0:
            # Sawn cedar gusset under the collar beam.
            trim((x-a*.252,2.533,z),(.646,.112,.173),FLAX)
            for offset in (-.15,.06):
                washer((x+a*offset,2.532,z+.088),.015,.021,BRASS)
            trim((x-a*.169,2.363,z),(.283,.061,.133),CREAM)
        if j==1:
            for k in range(3):
                trim((x,.817+.067*k,z),(.24,.032,.24),POST)
        if j==3:
            for pos in (2.913,3.239):
                trim((x,pos,z),(.33,.158,.33),RAIL,.01)
                trim((x,pos+.052,z),(.394,.039,.394),CREAM)
    if j==2:
        for height in (1.068,1.697,2.31):
            trim((x,height,z+.112),(.194,.039,.026),BRONZE)
            if s.lod==2:
                for i in SIDES:washer((x+i*.066,height,z+.126),.005,.011,GOLD)

def shutters(j,a):
    if j==2:
        # End grain on the cantilevered louvres and contrasting face strips.
        for floor in range(2):
            h=1.53+3.023*floor
            trim((4.831*a,h,4.054),(.32,1.898,.073),INK)
            if s.lod:
                for i in range(7):
                    trim((4.831*a,h-.844+i*.282,4.251),(.451,.09,.038),TAN)
        return
    for floor in range(2 if j==3 else 1):
        h=1.53+3.023*floor
        for off in SIDES:
            x=a*3.188+off*(1.348 if j==0 else 1.096)
            color=[TEAL,POST,INK,CEDAR][j]
            dark=INK if j==0 else BARK
            light=PINE if j==0 else TAN
            box((x,h,4.047),(.416,1.676,.083),color)
            if not s.lod:continue
            box((x,h,4.093),(.36,1.527,.021),dark)
            for side in SIDES:
                trim((x+side*.181,h,4.125),(.056,1.674,.074),color)
            for level in (-.797,.0,.797):
                trim((x,h+level,4.125),(.335,.078,.074),color)
            if s.lod==1:
                for k in range(10):
                    box((x,h-.685+k*.151,4.128),(.312,.088,.061),color)
                continue
            for k in range(18):
                center=h+(.082+(k%9)*.079)*(1 if k<9 else -1)
                # Closed prism with a bright folded lip and a dark return.
                verts=[(xx,b,c) for xx in (x-.156,x+.156) for b,c in
                    ((center+.046,4.098),(center+.049,4.111),(center-.037,4.156),(center-.045,4.14))]
                solid(verts,[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],light if j==0 else color)
            for side in SIDES:
                end=h+side*.777
                trim((x+.081*off,end,4.171),(.235,.047,.015),BACK)
                post((x+.21*off,end-.059,4.169),(x+.21*off,end+.059,4.169),.018,INK,8)
                for dx in (-.027,.158):
                    washer((x+dx*off,end,4.18),.006,.009,BRASS)
            if j==1:
                trim((x,h,4.176),(.049,.049,.022),GOLD,.002,pi*.25)

def railing(a):
    x=2.115*a
    trim((x,3.06,5.292),(.172,5.996,.186),RAIL)
    for story in (0,1):
        y=.219+story*3.052
        for offset in (0.,.701):
            trim((3.45*a,y+offset,5.292),(2.902,.079,.135),RAIL,.008)
        if s.lod==0:
            for k in range(6):
                box(((2.312+k*.483)*a,y+.366,5.292),(.059,.696,.057),RAIL)
            continue
        trim((3.45*a,y+.759,5.292),(3.08,.052,.187),CREAM,.011)
        for height in (.082,.74,2.597):
            trim((x,y+height,5.292),(.236,.137,.237),CREAM,.009)
            if s.lod==2:trim((x,y+height-.022,5.292),(.26,.041,.264),FLAX)
        for i in range(14):
            px=(2.323+i*.185)*a
            if s.lod==1:
                box((px,y+.353,5.292),(.057,.649,.056),RAIL)
            else:
                # Painted turned balusters with square ends let the garden
                # and the window dressing show through from street level.
                barrel((px,y,5.292),[(.029,.043),(.117,.043),(.13,.047),(.158,.047),
                    (.207,.022),(.38,.036),(.43,.044),(.512,.027),(.571,.043),
                    (.666,.043)],RAIL,7)

def rainwork(j,a):
    # Corners are pushed clear of the siding and window casings. Under
    # the porch roof, keep open space around the house number and lanterns.
    x=a*5.168
    y=[3.19,3.154,6.411,6.21][j]
    z=4.118
    coat=INK if j==2 else CREAM
    if not s.lod:
        box((x,y*.5,z),(.091,y,.097),coat)
        return
    m=10 if s.lod==2 else 5
    end=[5.626,5.698,5.49,5.637][j]*a
    post((x,.274,z),(x,y-.524,z),.064,coat,m)
    post((x,y-.524,z),(end,y-.162,z),.066,coat,m)
    post((end,y-.183,z),(end,y,z),.074,coat,m)
    post((x,.283,z),(x,.168,z+.235),.062,coat,m)
    trim((end,y-.094,.0),(.183,.151,8.841),coat,.021)
    trim((end+.077*a,y-.014,.0),(.061,.049,8.858),FLAX if j!=2 else SLATE)
    if s.lod==2:
        for h in [.296,1.349,y-.547]+([3.813] if j>1 else []):
            barrel((x,h,z),[(-.028,.064),(-.025,.071),(.015,.073),(.022,.065)],SLATE)
            trim((x,h,z-.069),(.18,.031,.087),SLATE)
        for k in range(9):
            trim((end,y-.09,-4.211+k*1.05),(.198,.166,.048),SHADOW if j!=2 else SLATE)
        post((x,.166,z+.236),(x,.164,z+.242),.047,INK,10)

def cornice(j):
    if j==1:
        # Barrel tiles over the courtyard and matching rolls on the
        # hipped roof. A shadowed inner ring closes each rain channel.
        for n,dy,z,r in [(16,2.755,5.492,.12),(41,3.296,4.531,.133)]:
            if not s.lod:continue
            for i in range(n):
                x=(i-(n-1)*.5)*r*2.06
                m=8 if s.lod==2 else 4
                profile=[(-.273,r*.948,POST),(.053,r,POST),(.068,r*.915,TAN),
                         (.062,r*.823,POST),(.008,r*.716,BARK),(.0,.0,BACK)]
                if s.lod==1:profile=[(-.204,r,TAN),(.05,r,POST),(.05,0,BARK)]
                # A half cylinder sits on the eave, open toward the road.
                last=None
                for d,w,mat in profile:
                    section=[s.v3((x+w*cos(pi*k/m),dy+w*sin(pi*k/m),z+d)) for k in range(m+1)] if w else [s.v3((x,dy,z+d))]*(m+1)
                    if last:
                        for k in range(m):
                            corners=(last[k],last[k+1],section[k+1],section[k])
                            kit.mesh.faces.new(list(dict.fromkeys(corners))).material_index=s.tint(mat)
                    last=section
    elif j in (0,3):
        y=3.213 if j==0 else 6.257
        if s.lod:
            for side in SIDES:
                trim((side*.594,y+1.22,4.112 if j==0 else 4.044),(.091,.76,.127),CREAM)
                trim((.0,y+1.22+.34*side,4.112 if j==0 else 4.044),(1.313,.087,.147),FLAX)
        if j==0:
            # Queen-post bracket cut to the gable pitch of the cottage.
            for a in SIDES:
                trim((a*.76,2.685,5.892),(1.668,.114,.101),FLAX)
                if s.lod:trim((a*.358,2.948,5.889),(.776,.079,.086),CREAM,.006,-a*.611)
            trim((.0,3.,5.894),(.149,.818,.118),FLAX,.014)
    elif j==2:
        for h,z,width,mid in [(3.134,5.56,9.862,-.637),(6.398,4.486,11.52,0)]:
            trim((mid,h,z),(width,.151,.042),CEDAR)
            if s.lod:
                for a in SIDES:trim((mid,h+.073*a,z+.009),(width,.021,.041),BRONZE)
                for i in range(10):
                    trim((mid+(i-4.5)*width*.1,h,z+.025),(.014,.152,.013),BARK)

def make(j):
    mailbox(j)
    cornice(j)
    for a in SIDES:
        light(j,a)
        columns(j,a)
        shutters(j,a)
        rainwork(j,a)
        if j==3:railing(a)

if __name__=='__main__':
    names=['Gables','BarrelTiles','SunBreaks','Balconies']
    for j,key in enumerate(names):
        for level in range(3):
            s.lod=site.detail=casting.lod=level
            begin()
            make(j)
            ob=casting.finish(key,((j-1.5)*13.,0,0))
            ob['house']=key
    casting.save('Porch Details',12)
