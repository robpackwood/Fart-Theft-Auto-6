"""A working shop door and its matching street surround. Hinge axis at X=Z=0.
The street is +Z. Keep the grip, panic bar and sill in the original walk cycle.
"""
from math import pi, sin, cos, tau
import streetkit as s
from streetkit import kit,site,casting,box,begin,washer,post,points_profile as stamp
from offices import cylinder
out=s.out=site.out=kit.out=casting.out=s.root/'.build-tools/overnight/entrances'
out.mkdir(parents=True,exist_ok=True)
RUBBER='11191e'
CORD='242c34'
IVORY='f1e6c7'
NAVY='172c41'
INDIGO='273b52'
TREAD='475466'
NICKEL='b3b4a8'
ALLOY='939ea2'
SILL='66747c'
STEEL='454f59'
PATINA='745030'
BRASS='da9f48'
LIP='f7d381'
GOLD='b47d36'
LIGHT='ffe1a1'
GRIP='c79045'
GLASS='3a5969'
DYE='356058'
ACCENT='dfbd7b'
for i,group in enumerate([[RUBBER,CORD],[INDIGO,NAVY,IVORY,TREAD],
        [NICKEL,ALLOY,SILL,STEEL,PATINA,BRASS,LIP,GOLD],[LIGHT],[GRIP],
        [GLASS],[],[DYE],[ACCENT]]):
    site.labels.update({color:i for color in group})

def cut(p,whd,dye,bevel=0.,angle=0.):
    box(p,whd,dye,bevel if s.lod==2 else 0.,angle)

def slot(x,y,z,side,r=.008,angle=.41):
    washer((x,y,z),side*.0038,r,NICKEL,'z',8)
    box((x,y,z+side*.004),(r*1.22,r*.25,.001),STEEL,0.,angle)

def rose(y):
    # A turned brass base, black isolator, pressed bezel and stem. The
    # rubber disk sits flush with the glass. The stem meets the handle.
    kit.lathe([(.059,0,''),(.059,.055,RUBBER),(.064,.057,RUBBER),(.068,.057,GOLD),
        (.071,.054,LIP),(.073,.051,BRASS),(.074,.038,BRASS),(.073,.035,PATINA),
        (.075,.033,LIP),(.084,.028,GOLD),(.091,.021,BRASS),(.156,.021,BRASS),
        (.16,0,BRASS)],20,(1.34,y,0),'z')
    for k in [-1,1]:
        slot(1.34+.044*k,y,.073,1.,.0054,k*.8)

def pull():
    if not s.lod:
        box((1.34,1.02,.122),(.051,.574,.137),BRASS)
        return
    if s.lod==1:
        post((1.34,.723,.164),(1.34,1.317,.164),.029,BRASS,9)
        for y in [.795,1.29]:
            washer((1.34,y,.06),.018,.054,GOLD)
            post((1.34,y,.076),(1.34,y,.161),.021,BRASS)
        washer((1.34,.614,.038),.047,.042,BRASS)
        return
    for y in [.795,1.29]:rose(y)
    profile=[(.718,0,''),(.718,.018,BRASS),(.72,.024,GOLD),(.725,.029,LIP),
        (.785,.029,BRASS),(.789,.03,LIP),(.794,.03,STEEL),(.8,.03,STEEL),
        (.804,.029,LIP),(.814,.026,BRASS),(.832,.026,BRASS),(.841,.03,GOLD),
        (.844,.031,NICKEL),(.851,.031,NICKEL),(.853,.029,RUBBER),
        (1.187,.029,GRIP),(1.189,.031,RUBBER),(1.196,.031,NICKEL),
        (1.199,.03,NICKEL),(1.208,.026,GOLD),(1.232,.026,BRASS),(1.276,.029,BRASS),
        (1.28,.03,LIP),(1.291,.03,STEEL),(1.295,.029,LIP),(1.315,.029,BRASS),
        (1.32,.024,LIP),(1.322,.018,GOLD),(1.322,0,BRASS)]
    cylinder(1.34,0,.164,profile,22)
    # Four mounting screws and a two-stage cylinder with a warded keyway.
    stamp((1.34,.617,0),[(.037,.143,.123,.026,STEEL),(.046,.143,.123,.026,PATINA),
        (.05,.136,.116,.024,BRASS),(.052,.129,.109,.02,LIP),(.053,.123,.105,.018,GOLD)])
    for side in [-1.,1.]:
        for y in [.58,.654]:slot(1.34+side*.049,y,.053,1.,.006,side*1.12)
    kit.lathe([(.051,0,''),(.051,.044,STEEL),(.057,.045,PATINA),
        (.067,.042,LIP),(.069,.039,BRASS),(.073,.037,GOLD),(.074,.031,LIP),
        (.075,.028,RUBBER),(.074,.025,RUBBER),(.078,.024,BRASS),
        (.081,.022,LIP),(.081,.0,BRASS)],24,(1.34,.616,0),'z')
    for x,y,w,h in [(1.34,.623,.007,.014),(1.343,.614,.009,.006),(1.341,.607,.005,.009)]:
        cut((x,y,.0814),(w,h,.0012),RUBBER)
    for y in [.607,.615,.623]:cut((1.328,y,.0814),(.004,.002,.0011),PATINA)

def release():
    if not s.lod:
        box((.81,1.04,-.108),(1.32,.102,.15),ALLOY)
        return
    for x in [.163,1.457]:
        cut((x,1.04,-.076),(.143,.18,.091),STEEL,.015)
        cut((x,1.04,-.098),(.136,.165,.107),SILL,.014)
        if s.lod==2:
            for dy in [-.06,.06]:slot(x,1.04+dy,-.153,-1,.009)
            cut((x,1.04,-.148),(.092,.099,.04),INDIGO,.007)
    stamp((.81,1.04,0),[(-.112,1.373,.101,.016,STEEL),
        (-.143,1.387,.111,.018,SILL),(-.16,1.382,.103,.016,ALLOY),
        (-.169,1.347,.091,.014,NICKEL),(-.171,1.298,.086,.013,SILL)],n=2)
    cut((.81,1.04,-.171),(1.109,.058,.012),RUBBER,.006)
    if s.lod<2:return
    # The ribbed rubber pad has a contrasting thumb strike at each end.
    for k in range(-2,3):
        box((.81,1.04+.009*k,-.178),(1.046,.004,.004),CORD)
    for side in [-1,1]:
        x=.81+.566*side
        cut((x,1.04,-.175),(.015,.073,.007),BRASS,.002)
        for dy in [-.028,.028]:
            slot(.81+.625*side,1.04+dy,-.169,-1,.006,side*.74)
        cut((.81+.579*side,1.025,-.102),(.076,.146,.054),STEEL,.009)

def hang():
    # The barrel centre lies on the rotation axis at all three hinges.
    for y in [.206,.969,1.749]:
        cut((.037,y,.039),(.068,.14,.012),STEEL,.003)
        for j in [-1,1]:slot(.051,y+j*.042,.045,1,.009,.7*j)
        cylinder(0,y,0,[(-.086,0,''),(-.086,.013,NICKEL),(-.08,.018,ALLOY),
            (-.034,.018,STEEL),(-.031,.017,NICKEL),(-.028,.017,RUBBER),
            (-.026,.018,ALLOY),(.026,.018,SILL),(.028,.017,NICKEL),
            (.031,.017,RUBBER),(.034,.018,NICKEL),(.08,.018,STEEL),
            (.086,.013,NICKEL),(.086,.0,ALLOY)],10)
        cut((.019,y,.018),(.02,.064,.056),SILL,.003)
    # Opposite face of the latch visible as the leaf moves past the jamb.
    cut((1.613,.616,0),(.005,.194,.048),NICKEL,.001)
    cut((1.618,.622,0),(.009,.041,.028),GOLD,.003)
    for y in [.543,.689]:washer((1.616,y,0),.002,.006,STEEL,'x',8)

def kick():
    if not s.lod:
        box((.81,.311,.046),(1.452,.452,.031),SILL)
        return
    for sign in [-1.,1.]:
        stamp((.81,.314,0),[(.034*sign,1.477,.458,.014,RUBBER),
            (.048*sign,1.477,.458,.014,RUBBER),(.055*sign,1.461,.444,.014,ALLOY),
            (.06*sign,1.432,.415,.011,NICKEL),(.06*sign,1.413,.395,.01,STEEL),
            (.054*sign,1.386,.369,.009,SILL),(.055*sign,1.369,.351,.008,INDIGO)],n=2)
        for y in [.161,.467]:
            cut((.81,y,.056*sign),(1.283,.009,.006),BRASS,.002)
        if s.lod<2:continue
        for i in range(-3,4):
            y=.314+i*.026
            cut((.81,y,.058*sign),(1.239,.014,.009),STEEL,.003)
        for side in [-1,1]:
            for y in [.14,.485]:slot(.81+side*.69,y,.058*sign,sign,.01,side*.6)
    cut((.81,.039,.033),(1.557,.04,.031),SILL,.005)
    if s.lod==2:
        for y in [.028,.044]:box((.81,y,.049),(1.513,.005,.004),NICKEL)
        box((.81,.013,0),(1.591,.021,.066),RUBBER)

def door():
    # The central core sits just behind four separately shaded surfaces.
    cut((.81,.99,0),(1.602,1.966,.071),NAVY,.007)
    for side in [-1.,1.]:
        x=.81+side*.355
        box((x,1.31,0),(.686,1.177,.119),GLASS)
        if not s.lod:
            box((.81+side*.746,1.004,.043),(.049,1.917,.023),ALLOY)
            box((.81,1.31+side*.61,.047),(1.507,.052,.032),ALLOY)
            continue
        for face in [-1.,1.]:
            cut((.81+side*.747,1.004,.043*face),(.049,1.917,.023),SILL,.003)
            cut((.81,1.31+side*.61,.047*face),(1.507,.052,.032),ALLOY,.005)
            if side<0:cut((.81,1.31,.049*face),(.026,1.172,.035),INDIGO,.004)
            for dy in [-.573,.573]:
                cut((x,1.31+dy,face*.063),(.69,.025,.021),RUBBER,.003)
            for dx in [-.334,.334]:
                cut((x+dx,1.31,face*.064),(.019,1.143,.022),RUBBER,.003)
            if s.lod!=2:continue
            for dy in [-.579,.579]:
                cut((x,1.31+dy,face*.074),(.667,.008,.008),BRASS,.002)
            for dx in [-.339,.339]:
                cut((x+dx,1.31,face*.075),(.007,1.142,.006),GOLD,.001)
            cut((.81+side*.746,1.064,.057*face),(.012,1.749,.007),NICKEL,.002)
            cut((.81,1.31+side*.61,.065*face),(1.414,.008,.004),STEEL,.001)
            for y in [.157,.651,1.934]:slot(.81+side*.743,y,.055*face,face,.007,side*y)
        if s.lod==2:
            cut((.81+side*.79,.995,.039),(.012,1.95,.014),RUBBER,.002)
    if s.lod:
        for face in [-1.,1.]:
            cut((.81,.621,.038*face),(1.431,.101,.011),INDIGO,.004)
            cut((.81,.621,.045*face),(.926,.022,.012),STEEL,.003)
        if s.lod==2:hang()
    kick()
    pull()
    release()

def surround():
    # Keep the top of the anti-slip nosing at .135, level with the hinge.
    # Stop the side trims clear of the rotating stile at X +/- .752.
    cut((0,.058,.292),(1.738,.131,.565),TREAD,.009)
    cut((0,.124,.302),(1.532,.015,.541),SILL,.004)
    cut((0,2.144,.168),(1.836,.11,.362),DYE,.007)
    for side in [-1.,1.]:
        x=.828*side
        cut((x,1.057,.171),(.139,2.127,.294),DYE,.005)
        cut((x,.18,.172),(.168,.365,.302),STEEL,.006)
        cut((x-.033*side,1.237,.326),(.021,1.744,.033),ACCENT,.004)
        if not s.lod:continue
        cut((x-.058*side,1.211,.269),(.026,1.749,.091),RUBBER,.003)
        cut((x+.044*side,1.214,.32),(.043,1.752,.049),DYE,.007)
        cut((x-.003*side,1.213,.321),(.015,1.742,.019),INDIGO,.002)
        cut((x,.36,.183),(.175,.056,.345),SILL,.006)
        cut((x,.211,.326),(.131,.207,.02),ALLOY,.004)
        cut((x,2.108,.34),(.162,.159,.058),DYE,.009)
        cut((x,2.114,.368),(.122,.078,.013),ACCENT,.003)
        if s.lod<2:continue
        for j in [-1,1]:
            for y in [.14,.279]:slot(x+j*.043,y,.337,1,.009,side-.55*y)
            cut((x+j*.046*side,1.214,.344),(.008,1.702,.009),NICKEL,.002)
        for y in [.18,.211,.242]:
            cut((x,y,.337),(.081,.009,.006),STEEL,.001)
        washer((x,2.112,.372),.013,.029,GOLD,'z',16)
        slot(x,2.112,.385,1,.013,side*1.07)
        for y in [.554,1.77]:slot(x+.048*side,y,.343,1,.007)
        if side>0:continue
        for y in [.335,1.088,1.852]:
            cut((-.777,y,.309),(.038,.122,.031),SILL,.003)
            for k in [-1,1]:slot(-.778,y+k*.039,.325,1,.006)
    cut((.0,2.089,.342),(1.494,.02,.064),LIGHT,.002)
    if not s.lod:return
    cut((.0,2.118,.338),(1.487,.027,.067),INDIGO,.004)
    cut((.0,2.184,.349),(1.854,.038,.088),SILL,.007)
    cut((.0,2.153,.351),(1.496,.013,.026),ACCENT,.002)
    cut((.0,.098,.567),(1.679,.051,.036),ALLOY,.004)
    for j in range(5):cut((.0,.131,.38+j*.037),(1.476,.008,.018),CORD,.002)
    if s.lod<2:return
    for j in range(7):cut((.0,.026+j*.006,.576),(1.684,.002,.004),SILL)
    for x in [-.683,-.438,.438,.683]:
        washer((x,.132,.556),.002,.009,NICKEL,'y',9)
        box((x,.134,.556),(.009,.001,.002),STEEL)
    for x in [-.712,.712]:
        cut((x,2.09,.347),(.027,.055,.072),NICKEL,.005)
    for j in range(14):
        cut(((j-6.5)*.102,2.091,.375),(.006,.021,.004),GOLD)
    for i in range(6):
        cut((0.,.09+i*.005,.585),(1.642,.003,.004),SILL)

# Residential doors use the same hinge and clearance as shops. Keep the
# glazing set into the timber instead of over the brass latch plate.
def panel(x,y,width,height,face,dye):
    w,h=width,height
    rows=[(.035,w,h,.013,CORD),(.044,w,h,.013,dye),(.056,w-.022,h-.022,.01,dye),
          (.058,w-.031,h-.031,.01,ACCENT),(.058,w-.05,h-.05,.009,dye),
          (.044,w-.071,h-.071,.007,CORD),(.044,w-.097,h-.097,.008,STEEL),
          (.063,w-.139,h-.139,.012,dye),(.065,w-.148,h-.148,.012,dye)]
    if s.lod<2:rows=[rows[i] for i in [0,2,5,8]]
    stamp((x,y,0),[(face*z,a,b,r,c) for z,a,b,r,c in rows],n=1)

def lever(face):
    x,y=1.428,.981
    if s.lod==1:
        box((x,y,.054*face),(.108,.362,.028),GOLD)
        post((x,y,.065*face),(x,y,.147*face),.027,GOLD,7)
        post((x,y,.147*face),(x-.211,y,.147*face),.023,BRASS,7)
        return
    stamp((x,y,0),[(face*z,w,h,r,dye) for z,w,h,r,dye in [
        (.034,.137,.389,.048,PATINA),(.045,.137,.389,.048,PATINA),
        (.051,.124,.377,.042,LIP),(.052,.114,.367,.039,BRASS),
        (.054,.094,.343,.034,PATINA),(.056,.09,.339,.033,GOLD)]],n=3)
    for off in [-.148,.148]:slot(x,y+off,face*.056,face,.007)
    kit.lathe([(z*face,r,hue) for z,r,hue in [(.055,0,''),(.055,.049,STEEL),
        (.065,.049,GOLD),(.069,.045,LIP),(.071,.033,BRASS),(.078,.031,PATINA),
        (.08,.036,LIP),(.093,.03,GOLD),(.139,.025,BRASS),(.155,0,GOLD)]],15,(x,y,0),'z')
    kit.lathe([(-.224,0,''),(-.224,.014,GOLD),(-.218,.021,LIP),(-.198,.022,BRASS),
        (-.195,.024,LIP),(-.191,.024,PATINA),(-.184,.022,LIP),(-.085,.021,BRASS),
        (-.044,.017,GOLD),(-.028,.024,LIP),(-.012,.03,GOLD),(.011,.027,BRASS),
        (.023,.017,LIP),(.024,0,GOLD)],12,(x,y,.151*face),'x')
    washer((x,y-.095,face*.056),face*.006,.023,PATINA,'z',12)
    washer((x,y-.091,face*.062),face*.002,.009,RUBBER,'z',10)
    cut((x,y-.103,.063*face),(.011,.018,.003),RUBBER)

def fanlight(flat):
    # Two lights with the glass 7 mm behind the face of the beading.
    for side in [-1.,1.]:
        x=.81+.27*side
        box((x,1.484,0),(.49,.706,.124),GLASS)
        if not s.lod:continue
        for face in [-1.,1.]:
            for end in [-1.,1.]:
                cut((x+.25*end,1.484,face*.05),(.039,.743,.052),DYE,.004)
                cut((x,1.484+.358*end,face*.05),(.463,.034,.053),DYE,.004)
                if s.lod==2:
                    cut((x+.232*end,1.484,face*.067),(.012,.686,.015),ACCENT,.002)
                    cut((x,1.484+.34*end,face*.068),(.454,.012,.014),ACCENT,.002)
        if flat:
            for a in [-1.,1.]:cut((x+.142*a,1.484,-.064),(.018,.674,.016),BRASS,.002)
            for a in [-1.,1.]:
                cut((x+.142*a,1.484,.064),(.018,.674,.016),BRASS,.002)
            for k in range(3):
                y=1.484+(k-1)*.051
                cut((x,y,.066),(.185+.089*(k+1),.017,.021),BRASS,.002)
            if s.lod==2:
                for upper in [-1.,1.]:
                    for a in [-1.,1.]:
                        cut((x+.067*a,1.484+.138*upper,.067),(.208,.015,.017),GOLD,.002,-.89*a*upper)
        else:
            for face in [-1.,1.]:
                cut((x,1.484,.063*face),(.038,.685,.032),DYE,.003)
                cut((x,1.549,.065*face),(.469,.038,.032),DYE,.003)
            if s.lod==2:
                for a in [-1.,1.]:
                    for b in [-1.,1.]:
                        cut((x+a*.055,1.549+b*.061,.082),(.169,.013,.014),GOLD,.002,-a*b*.84)
                cut((x,1.549,.086),(.064,.064,.021),BRASS,.005,pi*.25)

def letterbox():
    stamp((.81,.925,0),[(.034,.51,.143,.019,PATINA),(.048,.51,.143,.019,GOLD),
          (.057,.498,.131,.016,LIP),(.059,.481,.114,.013,BRASS)],n=2)
    cut((.81,.926,.061),(.413,.093,.009),RUBBER,.004)
    cut((.81,.93,.068),(.399,.072,.007),GOLD,.002)
    if s.lod==2:
        post((.601,.964,.073),(1.019,.964,.073),.009,BRASS,8)
        for side in [-1,1]:
            slot(.81+side*.225,.927,.059,1,.008,-side*.42)
            washer((.81+side*.157,.924,.071),.004,.008,LIP)
        for y in [.911,.943]:
            cut((.81,y,.072),(.263,.005,.005),BRASS,.001)

def residence(flat):
    cut((.81,.99,0),(1.602,1.966,.071),DYE,.006)
    fanlight(flat)
    if not s.lod:
        box((1.415,.985,.069),(.113,.361,.074),BRASS)
        box((.81,.925,.053),(.463,.126,.036),BRASS)
        return
    for face in [-1,1]:
        lever(face)
        for side in [-1,1]:
            panel(.81+.329*side,.44,.589,.614,face,DYE)
            if flat and s.lod==2:
                for i in range(-1,2):
                    cut((.81+side*.329+i*.083,.439,.068*face),(.014,.352-.094*abs(i),.009),GOLD,.001)
            if s.lod==2:
                cut((.81+side*.684,1.522,.047*face),(.098,.598,.022),DYE,.006)
        cut((.81,.062,.042*face),(1.539,.062,.028),GOLD,.004)
        cut((.81,1.919,.039*face),(1.371,.029,.019),DYE,.004)
    letterbox()
    if s.lod==2:
        hang()
        cut((.81,.013,0),(1.591,.021,.066),RUBBER)
        if not flat:
            for side in [-1,1]:
                cut((.81+.676*side,1.502,.059),(.019,.522,.012),ACCENT,.002)
        cut((.81,.922,-.049),(.473,.121,.033),DYE,.004)
        cut((.81,.916,-.067),(.425,.078,.017),BRASS,.003)
        cut((.81,.911,-.076),(.363,.049,.007),PATINA,.002)
        post((.624,.941,-.078),(.996,.941,-.078),.007,GOLD,8)
        for x in [.614,1.006]:slot(x,.914,-.074,-1.,.006)

def veranda():
    # A cornice, sunk pilasters and sill sized for the detached houses.
    # The apartments have a shorter casing below the ground-floor glazing.
    cut((0,.061,.282),(1.767,.141,.564),TREAD,.009)
    cut((0,.119,.418),(1.55,.032,.325),BRASS,.005)
    cut((0,2.218,.147),(1.844,.264,.337),DYE,.005)
    cut((0,2.355,.179),(1.938,.069,.414),ACCENT,.006)
    for side in [-1.,1.]:
        x=.833*side
        cut((x,1.063,.17),(.15,2.128,.293),DYE,.006)
        cut((x,.161,.175),(.183,.322,.331),DYE,.004)
        if s.lod:
            for y in [.318,2.05]:
                cut((x,y,.179),(.19,.049,.374),ACCENT,.004)
                cut((x,y+.046,.168),(.176,.048,.359),DYE,.005)
            cut((x,1.194,.317),(.113,1.626,.028),DYE,.004)
            if s.lod==2:
                for j in range(-1,2):
                    cut((x+j*.034,1.198,.332),(.014,1.558,.014),ACCENT,.004)
                cut((x,2.216,.327),(.155,.162,.031),DYE,.006)
                washer((x,2.216,.34),.025,.045,GOLD,'z',16)
    if not s.lod:return
    cut((0,2.298,.319),(1.911,.044,.083),DYE,.006)
    cut((0,2.139,.316),(1.497,.067,.031),ACCENT,.005)
    cut((0,2.092,.319),(1.42,.027,.064),LIGHT,.004)
    if s.lod==2:
        for j in range(-11,12):cut((j*.062,2.249,.326),(.038,.053,.045),DYE,.003)
        for j in range(5):box((0,.134,.372+j*.04),(1.463,.002,.015),SILL)

def build():
    for i in range(3):
        s.lod=site.detail=casting.lod=i
        for name,make,offset in [('Leaf',door,(-.752,-.312,.135)),('Jamb',surround,(0,0,0)),
                ('Flat',lambda:residence(True),(1.55,-.312,.135)),
                ('Porch',lambda:residence(False),(-3.04,-.312,.135)),('Veranda',veranda,(-2.288,0,0))]:
            begin()
            make()
            obj=casting.finish(name,offset)
            obj['distance_level']=i
            if name in ('Leaf','Flat','Porch'):
                obj.scale=(.93,1.,.985)
                obj['pivot']='Hinge at the origin. Rotate about local Z to open.'
    casting.save('Shop Entrances',15)

if __name__=='__main__':build()
