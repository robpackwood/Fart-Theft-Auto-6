"""Gas City civilian interiors, Blender 4.5. Metres in rider space.

Export the static shell at two distances and pivot each steering assembly
at the hand grip. Keep gauge bezels, controls, needles and instrument
lighting on a third indexed surface with the shortest visibility range.
"""
from dataclasses import dataclass
from math import cos, sin, tau, pi, atan2

import bean
from bean import (bpy, kit, begin, finish, box, beam, lathe, loft, cushion, sheet,
                  steps, Vector, sides, black, nickel, rubber, smoke, FRONT_BACK)
from cabins import bucket
from motor_body import band, SEAL, INK, STEEL, SILVER

HUB = (-.4256, .9185, -.755)
TILT = -.362
# Reserved material IDs on the instrument layer.
SPEED, REV, DISPLAY = 'ff0000', '00ff00', '0000ff'
DIODE, WARNING, SCALE = '00ffff', 'ff00ff', 'ffff00'


@dataclass(frozen=True)
class Trim:
    name: str
    shell: str
    foam: str
    accent: str
    metal: str
    light: str
    fabric: str
    style: str
    deck: str
    # Lower surface of the headliner near the mirror mount.
    header: tuple
    width: float

    @property
    def palette(self):
        return self.shell, self.foam, self.accent


# Ordering matches Fleet.design. Each has its own finish, instruments
# and seating. All share the same animated front seat reference.
TRIMS = [
    Trim('Sedan','252d3a','816354','c3996d','acb2bc','6bc2fb','hide','saloon','dual',(-.477,1.354),.809),
    Trim('Jet','171d2a','a72f2c','ed573c','929aaa','ff5032','suede','sport','rally',(-.507,1.352),.77),
    Trim('Vortex','21212c','403c48','ffbf39','9a9fa9','ffc74b','suede','shell','rally',(-.581,1.352),.759),
    Trim('Bucket','704532','bd8657','d4bf91','958776','ffa448','worn','bench','radio',(-.486,1.327),.784),
    Trim('Last','294345','758473','9db69d','a2a891','abdb85','cloth','classic','radio',(-.456,1.353),.794),
    Trim('Whiff','442925','aa603c','e2ae70','d9c5a8','ffb469','hide','club','dual',(-.513,1.332),.822),
    Trim('Wind','303b45','586b77','dd8a2d','999d9f','98d2d0','cloth','delivery','utility',(-.771,1.454),.851),
    Trim('Cirrus','383d49','c4b49c','b28c60','b7bdc3','9aaeff','hide','tour','wide',(-.677,1.389),.853),
    Trim('Rip','233647','435969','59ddc1','afbdcb','4efbdf','cloth','compact','pod',(-.564,1.337),.779),
    Trim('Hauler','35312c','705849','d08842','adb2af','ffa455','work','pickup','utility',(-.752,1.422),.869),
    Trim('Estate','462f2a','9a6c51','f2c788','d6c5ae','6ce4f6','cloth','estate','dual',(-.737,1.315),.774),
]


def rib(x, z, y, w, material):
    band([(x+w*u, y+.012*(1-u*u), z+.013*abs(u)) for u in steps(-1,1,6)],.003,material,5)


def headrest(x,z,y,style):
    for side in sides:
        box((x+side*.065,y,z),(.016,.094,.015),style.metal)
    cushion(x,z,[(y+.013,.119,.048,-.002),(y+.027,.143,.069,-.009),
                (y+.132,.13,.057,-.025),(y+.146,.106,.042,-.027)],style.shell)


def couch(x,z,width,style,back):
    # A softly rolled bench with separate onlays, dress pleats and piping.
    base,pad,tape = style.palette
    y=.022 if back else 0.
    cushion(x,z,[(.446+y,width-.042,.154,-.163),(.488+y,width,.222,-.154),
                 (.544+y,width,.238,-.156),(.58+y,width-.049,.214,-.151)],base)
    cushion(x,z,[(.57+y,width-.04,.203,-.151),(.598+y,width-.081,.171,-.174)],pad)
    cushion(x,z,[(.567+y,width-.021,.089,-.015),(.643+y,width,.086,-.026),
                 (.92+y,width-.008,.08,.044),(1.005+y,width-.06,.052,.041)],base)
    for side in sides:
        c=x+side*width*.563
        cushion(c,z,[(.592+y,.191,.039,-.08),(.795+y,.196,.055,-.062),
                     (.948+y,.163,.046,-.025)],pad)
        for i in range(7):
            t=i/6
            rib(c,z-.121+.047*t,.644+y+t*.264,.158,base)
        if back or style.style!='bench':
            headrest(c,z+.022,1.023+y,style)
        band([(c-.185,.656+y,z-.106),(c-.166,.938+y,z-.066),
              (c,.956+y,z-.065),(c+.166,.938+y,z-.066),(c+.185,.656+y,z-.106)],
             .003,tape,5)


def monocoque(x,z,style):
    shell,pad,tape=style.palette
    cushion(x,z,[(.427,.155,.14,-.154),(.492,.218,.211,-.161),
                 (.551,.247,.236,-.168),(.614,.246,.205,-.183)],shell)
    cushion(x,z,[(.551,.183,.186,-.224),(.611,.163,.183,-.212),
                 (.633,.142,.176,-.205)],pad)
    cushion(x,z,[(.564,.217,.068,-.036),(.792,.214,.068,-.005),
                 (.979,.243,.072,.064),(1.032,.204,.069,.072),
                 (1.129,.138,.068,.069),(1.221,.119,.057,.045),
                 (1.239,.082,.052,.026)],shell)
    cushion(x,z,[(.627,.135,.044,-.091),(.746,.161,.048,-.059),
                 (.955,.139,.042,-.013),(.997,.08,.031,-.017)],pad)
    cushion(x,z,[(1.066,.101,.019,.012),(1.184,.094,.032,-.008),
                 (1.208,.081,.021,-.006)],pad)
    for s in sides:
        cushion(x+s*.192,z,[(.514,.037,.151,-.218),(.581,.048,.168,-.199),
                            (.661,.027,.131,-.191)],shell)
        cushion(x+s*.179,z,[(.59,.055,.1,-.083),(.825,.051,.151,-.074),
                            (.975,.069,.105,-.035),(1.031,.032,.081,.018)],shell)
        band([(x+s*w,y,z+d) for w,y,d in [(.185,.635,-.341),(.189,.66,-.161),
              (.177,.704,-.185),(.176,.887,-.206),(.198,.99,-.142),(.137,1.053,-.033),
              (.133,1.132,.017),(.102,1.213,-.009),(.006,1.241,-.012)]],.004,tape)
        # Shoulder belt apertures and inset harness.
        box((x+s*.108,1.024,z-.012),(.095,.042,.026),style.metal,.01,angle=.15*s)
        box((x+s*.108,1.024,z-.029),(.072,.022,.015),INK,.006,angle=.15*s)
        box((x+s*.108,1.024,z+.142),(.087,.028,.018),INK,.009,angle=.15*s)
        for i in range(4):
            box((x+s*(.1+.007*i),.793+.027*i,z+.079+.006*i),(.144,.009,.009),smoke,.002,angle=-.29*s)
    box((x,1.158,z-.045),(.071,.012,.005),tape,.002)


def front(style,s):
    x=s*.434
    z=FRONT_BACK
    if style.style in ('sport','shell'):
        monocoque(x,z-.017,style)
    else:
        bucket(x,z,style.palette,.098 if style.style=='club' else .082)
        if style.fabric in ('work','cloth'):
            for level in range(6):
                t=level/5.
                rib(x,z-.13+.055*t,.676+.274*t,.123,style.shell)
        # Accordion pocket, bound welt and reinforcing tabs.
        box((x,.762,z+.077),(.305,.201,.042),style.shell,.018,segments=2)
        box((x,.752,z+.107),(.273,.166,.033),style.foam,.012,segments=2)
        box((x,.829,z+.126),(.272,.011,.012),style.accent,.005)
        for k in range(16):
            box((x-.115+.0155*k,.812,z+.125),(.009,.002,.002),style.shell)
        if style.style=='classic':
            for k in range(5):
                # Let the vertical tuck follow the reclined lumbar pad.
                # A straight rib at the lower edge crosses the shirt.
                u=x-.092+.046*k
                band([(u,.695,z-.134),(u,.722,z-.133),(u,.826,z-.111),
                      (u,.903,z-.094)],.003,style.foam,5)
    for offset in (-.126,.126):
        box((x+offset,.431,z-.202),(.041,.056,.51),STEEL,.008)
        box((x+offset,.457,z-.182),(.03,.037,.411),SEAL,.007)
    # Inboard seat belt latch.
    if style.style in ('sport','shell'):
        box((x-s*.254,.567,z-.207),(.037,.118,.052),black,.009)
        box((x-s*.254,.625,z-.207),(.024,.01,.039),'bf3735',.004)


def cargo(style):
    # Geometry behind the driver's seat follows the actual roof length.
    base,pad,accent=style.palette
    if style.style in ('sport','shell'):
        box((0,.667,.635),(1.436,.297,.715),base,.054,segments=2)
        for s in sides:
            box((.406*s,.861,.677),(.519,.103,.493),pad,.039,segments=3)
            beam((s*.684,.651,.399),(s*.314,1.171,.279),.033,.037,STEEL)
            for i in range(6):
                box((.406*s,.912,.616+i*.038),(.336,.008,.018),SEAL,.004)
    elif style.style in ('delivery','pickup'):
        # The window must stay clear in the short pickup. The delivery
        # van gets a separate grille, grab rails and a long work floor.
        van=style.style=='delivery'
        bulkhead=.554 if van else .469
        box((0,.626,bulkhead),(1.626,.462,.106),base,.026)
        for s in sides:
            beam((.716*s,.412,bulkhead),(.693*s,1.313,bulkhead),.041,.049,smoke)
            box((s*.452,.774,bulkhead-.066),(.357,.036,.021),SEAL,.006)
        if van:
            box((0,.434,1.369),(1.608,.108,1.496),STEEL,.018)
            for i in range(-7,8):
                box((i*.098,.491,1.392),(.016,.011,1.322),SEAL,.003)
            for i in range(-10,11):
                beam((i*.063,.845,bulkhead),(i*.063,1.381,bulkhead),.008,.008,STEEL)
            for i in range(6):
                box((0,.875+i*.098,bulkhead),(1.419,.009,.011),SEAL)
            for s in sides:
                box((.752*s,.607,1.399),(.192,.331,.791),base,.054,segments=2)
        else:
            box((0,.876,bulkhead),(1.392,.053,.195),SEAL,.016)
    else:
        z=.592 if style.style=='estate' else .723 if style.style=='compact' else .829
        couch(0,z,.715,style,True)
        if style.style not in ('estate','tour'):
            box((0,.853,z+.295),(1.31,.081,.581),base,.019)
            for s in sides:
                box((s*.483,.894,z+.238),(.298,.014,.141),SEAL,.005)
                for i in range(7):
                    box((s*.483,.902,z+.2+i*.013),(.233,.002,.005),smoke)
        else:
            end=1.427 if style.style=='estate' else 2.04
            box((0,.592,(end+z)*.5),(1.423,.208,end-z),base,.03)
            for s in sides:
                box((s*.601,.705,(end+z)*.5),(.032,.02,end-z-.097),STEEL,.005)
                box((s*.619,.877,z+.408),(.156,.152,.36),pad,.023)
            box((0,.759,1.153),(1.27,.066,.337),rubber,.027)


def footwell(style):
    base,pad,accent=style.palette
    for s in sides:
        c=s*.431
        box((c,.406,-.837),(.504,.024,.535),SEAL,.01)
        for i in range(9):
            box((c+(i-4)*.039,.419,-.826),(.016,.005,.347),rubber,.002)
        if s<0:
            for x in (-.476,-.334):
                beam((x,.441,-1.013),(x,.684,-1.043),.016,.013,STEEL)
                box((x,.486,-.994),(.076,.093,.02),STEEL,.008)
                for i in range(-2,3):
                    box((x,.49+i*.016,-.983),(.065,.006,.003),SEAL)
        # Belt housings stay inboard of the glass and behind the moving liner.
        z=.358 if style.style in ('sport','shell') else .193
        if style.style=='estate':z=.048
        edge=style.width-.054
        top=1.14 if style.style in ('sport','shell') else 1.194
        beam((s*edge,.507,z),(s*(edge-.019),top,z),.034,.044,base)
        box((s*(edge-.037),top,z),(.039,.072,.078),SEAL,.012)
        box((s*(edge-.056),top,z),(.015,.041,.049),STEEL,.006)
        beam((s*(edge-.041),top,z),(s*(edge-.028),.51,z-.029),.006,.046,rubber)
        beam((s*(edge-.026),.768,z-.013),(s*(edge-.044),.711,z-.049),.016,.021,nickel)


def compact_seat(x,z,style,back):
    shell,pad,accent=style.palette
    box((x,.528,z-.174),(.482,.143,.487),shell,.046)
    cushion(x,z,[(.547,.196,.091,-.062),(.674,.237,.092,-.03),
                 (.952,.223,.076,.03),(1.037,.159,.059,.047)],shell)
    box((x,.803,z-.114),(.25,.278,.069),pad,.026)
    if not back and style.style in ('shell','sport'):
        box((x,1.082,z+.038),(.239,.223,.096),shell,.034)
    else:
        box((x,1.128,z+.032),(.269,.172,.117),shell,.041)


def equipment(style):
    base,pad,accent=style.palette
    old=style.deck=='radio'
    if not old:
        box((0,.553,-.345),(.306,.211,.661),base,.039,segments=2)
        box((0,.671,-.207),(.261,.109,.371),pad,.039,segments=3)
        box((0,.611,-.207),(.255,.014,.381),SEAL,.006)
        box((0,.655,-.603),(.249,.062,.379),style.metal,.017,segments=2)
        box((0,.681,-.603),(.231,.027,.348),SEAL,.009)
        if style.deck=='wide':
            # Rotary shifter and machined surround.
            for y,w,finish in [(.706,.078,style.metal),(.723,.069,SEAL),(.74,.058,STEEL)]:
                cushion(0,-.552,[(y-.012,w,w,0.),(y+.009,w,w,0.)],finish)
            box((0,.75,-.6),(.006,.004,.023),accent)
        else:
            beam((-.044,.65,-.556),(-.044,.779,-.521),.028,.025,STEEL)
            cushion(-.044,-.521,[(.751,.024,.032,.0),(.771,.038,.042,.002),
                                  (.812,.036,.04,.0),(.818,.03,.026,.0)],base)
            box((-.044,.815,-.521),(.041,.009,.046),style.metal,.004)
            for i in range(5):
                box((.055,.697,-.637+i*.03),(.021,.005,.012),style.accent if i==1 else smoke)
        beam((.134,.591,-.629),(.134,.624,-.312),.012,.014,SEAL)
    elif style.style=='classic':
        # Short transmission tunnel and leather concertina gaiter.
        box((0,.507,-.721),(.202,.15,.601),base,.033)
        for i in range(5):
            w=.072-.008*i
            box((0,.589+.012*i,-.61+i*.003),(2*w,.015,2*w),SEAL,.006)
        beam((0,.631,-.606),(0,.753,-.561),.012,.014,nickel)
        cushion(0,-.56,[(.731,.022,.026,0.),(.76,.04,.039,0.),(.782,.031,.026,0.)],pad)
    else:
        beam((-.37,.907,-.814),(-.189,1.013,-.776),.009,.011,STEEL)
        box((-.178,1.019,-.765),(.048,.031,.032),base,.012,angle=.3)
        # A cracked vinyl repair on the passenger side.
        box((.382,.619,-.503),(.171,.005,.049),'938e81',.001,angle=.037)
        box((.364,.612,-.567),(.05,.006,.162),'9f9b91',.002,angle=-.023)
    if style.style=='pickup':
        box((.366,.433,.094),(.441,.204,.363),INK,.02)
        box((.366,.557,.094),(.463,.059,.378),accent,.016)
        box((.366,.59,.094),(.168,.024,.041),STEEL,.008)


# Roof-rib stations in rider space, with the seat offsets and rake
# removed. Both vintage cars already have a molded inner roof.
LINERS = {
    'Sedan':(-.48,.59,.629,1.437),
    'Jet':(-.522,.424,.568,1.474),
    'Vortex':(-.655,.456,.554,1.448),
    'Whiff':(-.537,.858,.68,1.473),
    'Wind':(-.846,1.974,.79,1.614),
    'Cirrus':(-.718,1.846,.778,1.531),
    'Rip':(-.586,1.35,.651,1.469),
    'Hauler':(-.804,.67,.795,1.575),
    'Estate':(-.743,.673,.562,1.368),
}


def lining(style,far):
    if style.name not in LINERS:
        return
    a,b,w,h=LINERS[style.name]
    a+=.008
    b-=.008
    cloth='424652' if style.fabric in ('hide','suede') else '736e67'
    estate=style.name=='Estate'
    def point(u,v):
        roof=h-.017
        if not estate:
            roof-=.049*(2*v-1)**2+.042*u*u
        z=a+(b-a)*v
        if not estate:
            z+=.042*(1-u*u)*(2*v-1)
        return u*(w-.006),roof,z
    n=4 if far else 12
    rows=[[point(x,v) for x in steps(-1.,1.,n)] for v in steps(.0,1.,n)]
    sheet(rows,(0,-1,0),cloth)
    for s in sides:
        band([point(.99*s,v) for v in steps(0.,1.,n)],.011,SEAL,5)
    if far:return
    for s in sides:
        x=w*.57*s
        y=point(.75,.0)[1]-.027
        z=a+.091
        box((x,y,z),(w*.65,.027,.155),style.shell,.012,segments=2)
        box((x,y-.013,z),(w*.46,.018,.11),smoke,.008)
        box((x,y-.024,z+.035),(w*.26,.005,.007),style.metal,.002)
        for dx in (-.257,.257):
            box((x+w*dx,y+.014,z-.073),(.036,.039,.037),SEAL,.006)
        # Folding assist strap and spring caps over both door openings.
        p=Vector(point(s*.95,.46))
        band([p+Vector((-.015*s,-.011,-.102)),p+Vector((-.037*s,-.047,-.08)),
              p+Vector((-.037*s,-.047,.08)),p+Vector((-.015*s,-.011,.102))],.009,smoke)
        for d in sides:
            box(p+Vector((-.011*s,-.013,d*.102)),(.037,.039,.041),style.shell,.009)
    x,y,z=point(0,.154)
    box((x,y-.028,z),(.189,.049,.148),style.shell,.019,segments=3)
    for s in sides:
        box((x+s*.047,y-.052,z),(.077,.009,.084),'d6c491',.004)
        box((x+s*.042,y-.054,z-.05),(.029,.011,.014),SEAL,.002)
    # Fasten the post above the mirror in high-roof vehicles.
    mount,high=style.header
    beam((0,high-.012,mount),point(0,.014),.024,.025,SEAL)


def mirror_stalk(post,far):
    # A direct line from the header to the mirror crosses the viewing
    # surface in the shallower windscreens. Hinge above and behind it.
    corner=(0.,1.275,-.728)
    beam(post,corner,.011,.012,INK)
    beam(corner,(0.,1.227,-.732),.009,.009,STEEL)
    if not far:
        box(corner,(.034,.031,.028),SEAL,.007,segments=2)
        box((0.,1.237,-.733),(.033,.024,.017),INK,.005)


def fascia(style,far):
    base,pad,accent=style.palette
    classic=style.deck=='radio'
    sports=style.deck=='rally'
    edge=style.width-.027
    # Continuous raised cowl, soft brow and the fascia below the belt.
    # The instruments are a separate batch 40 mm ahead of the column.
    ribs=[]
    for t in steps(-1,1,8 if far else 24):
        x=edge*t
        y=.879+.027*(1.-t*t)-(.022 if classic else .0)
        z=-.918+.013*t*t
        ribs.append([(x,y-.213,z-.179),(x,y-.045,z-.243),
                     (x,y+.011,z-.154),(x,y+.017,z-.074),
                     (x,y,z-.021),(x,y-.034,z-.002),
                     (x,y-.141,z),(x,y-.185,z-.043)])
    loft(ribs,base)
    if style.style=='estate':
        # Wrap carpet up to the firewall and over the lower floor returns.
        box((0,.553,-1.055),(1.468,.347,.067),SEAL,.019)
        box((0,.404,-.677),(1.506,.05,.875),INK,.015)
        box((0,.839,-1.156),(1.36,.121,.316),base,.031,segments=2)
    for s in sides:
        box((s*.425,.659,-1.025),(.443,.187,.193),base,.034)
        if not far:
            for i in range(4):
                box((s*.5,.909,-1.012-.016*i),(.224,.013,.009),SEAL,.003,angle=-s*.027)
    box((.437,.737,-.904),(.424,.143,.043),SEAL,.013)
    box((.437,.736,-.883),(.415,.139,.029),pad,.012)
    box((.437,.769,-.866),(.121,.025,.021),STEEL,.007)
    if not far:
        box((.437,.769,-.853),(.088,.007,.018),style.metal,.002)
    h=.813 if classic else .842
    for side in sides:
        if side==1:
            box((.436,h,-.905),(.512,.047,.043),pad,.01)
            box((.436,h+.022,-.883),(.516,.006,.011),style.metal,.002)
            box((.436,h-.023,-.883),(.516,.007,.011),accent,.002)
        x=.662*side
        if style.deck in ('rally','pod'):
            lathe([(-.936,0,''),(-.912,.051,STEEL),(-.88,.045,style.metal),
                   (-.875,.041,accent),(-.879,.039,SEAL),(-.881,0,black)],16,(x,.851,0),'z')
        else:
            box((x,.851,-.899),(.105,.079,.066),style.metal,.011)
            box((x,.851,-.864),(.094,.067,.013),SEAL,.005)
        if not far:
            for i in range(-2,3):
                box((x,.852+i*.012,-.855 if not sports else -.871),(.071,.005,.013),smoke,.001)
    # Telescopic column, anchored under the cluster hood.
    beam((HUB[0],.854,-.937),(HUB[0],.914,-.774),.062,.057,SEAL)
    if far:return
    for s in sides:
        x=HUB[0]+s*.16
        beam((HUB[0]+s*.034,.903,-.817),(x,.939,-.801),.011,.014,INK)
        box((x,.939,-.801),(.061,.021,.029),rubber,.008,angle=.13*s)
        box((x,.946,-.785),(.012,.003,.002),nickel)
    # The post sits on the inner windshield, with a hinged mirror,
    # light sensor, flip tab and beveled silvering.
    mount,high=style.header
    post=(0,high-.011,mount)
    box(post,(.083,.032,.094),SEAL,.014)
    anchor=(0,1.209,-.719)
    mirror_stalk(post,False)
    box(anchor,(.28,.081,.031),black,.014,segments=3)
    box((0,1.21,-.702),(.259,.067,.01),'6b899c',.005,segments=2)
    box((.028,1.165,-.717),(.053,.012,.024),rubber,.004)
    box((-.083,1.171,-.696),(.008,.004,.006),'69b79b')


def cabin(style,far):
    begin()
    base,pad,accent=style.palette
    end=.44 if style.style=='pickup' else 1.162
    box((0,.383,(end-1.158)*.5),(2*style.width-.064,.06,end+1.158),SEAL,.022)
    for s in sides:
        rear=.469 if style.style in ('pickup','shell','sport') else 1.15
        x=s*(style.width-.028)
        box((x,.661,(rear+.142)*.5),(.094,.438,rear-.142),base,.034,segments=2)
        box((x-s*.049,.773,(rear+.144)*.5),(.017,.024,rear-.24),accent,.006)
    fascia(style,far)
    lining(style,far)
    if far:
        for s in sides:
            compact_seat(s*.434,FRONT_BACK,style,False)
            if style.style not in ('shell','sport','pickup','delivery'):
                compact_seat(s*.405,.594 if style.style=='estate' else .779,style,True)
        box((0,.642,-.37),(.29,.139,.603),pad,.034)
        box((0,1.209,-.719),(.28,.081,.031),black,.014)
        mirror_stalk((0,style.header[1],style.header[0]),True)
        box((-.418,.91,-.917),(.308,.154,.127),black,.034)
    else:
        if style.style=='bench':
            couch(0,FRONT_BACK,.687,style,False)
        else:
            for s in sides:
                front(style,s)
        footwell(style)
        cargo(style)
        equipment(style)
    return finish(style.name+('Mid' if far else 'Cabin'),far)


def steering(style):
    begin()
    classic=style.deck=='radio'
    sports=style.deck=='rally'
    rings=[]
    for a in steps(.0,tau,60):
        top=.138*sin(a)
        if sports:top=max(-.115,top)
        radius=.014 if classic else .016+.003*abs(cos(a))**4
        rings.append([((.15+radius*cos(t))*cos(a),top+radius*cos(t)*sin(a),radius*sin(t))
                      for t in steps(0,tau,10)[:-1]])
    loft(rings,style.shell,False)
    if classic:
        for s in sides:
            beam((s*.024,.0,0),(s*.143,.024,.0),.015,.014,style.metal)
            beam((s*.031,-.014,.0),(s*.122,-.081,.0),.012,.012,style.metal)
        band([(.103*cos(a),.093*sin(a),.01) for a in steps(0,tau,40)],.004,SILVER)
        lathe([(-.043,0,''),(-.032,.049,black),(.017,.052,style.foam),
               (.023,.045,style.metal),(.031,.029,SEAL),(.033,.023,style.accent),
               (.033,0,style.foam)],32,axis='z')
    else:
        for s in sides:
            beam((s*.036,-.008,0),(s*.147,.008,0),.027,.032,style.shell)
            beam((s*.048,-.022,.014),(s*.127,-.011,.014),.006,.005,style.metal)
            beam((s*.023,-.023,-.004),(s*(.062 if not sports else .046),-.12,-.004),
                 .021,.023,STEEL)
            beam((s*.014,-.029,.01),(s*.035,-.115,.01),.006,.007,style.accent)
            box((s*.091,.003,.018),(.052,.028,.016),SEAL,.006)
            for i in range(3):
                box((s*(.076+.016*i),.006,.027),(.009,.008,.003),smoke,.001)
                box((s*(.076+.016*i),.006,.029),(.005,.003,.001),style.metal)
            if sports:
                box((s*.092,.029,-.023),(.026,.121,.019),style.metal,.008,angle=-s*.14)
                box((s*.097,.066,-.022),(.012,.004,.024),SEAL)
        lathe([(-.042,0,''),(-.032,.061,SEAL),(.021,.064,style.shell),(.028,.053,style.shell),
               (.029,.023,style.metal),(.031,.019,SEAL),(.031,0,STEEL)],32,axis='z')
        if sports:box((0,.138,0),(.017,.034,.035),style.accent,.005)
    for s in sides:
        beam((s*.013,.008,.034),(0,-.011,.034),.003,.004,style.accent)
    return finish(style.name+'Steering')


def lettering(label,x,y,z,height,color):
    # Engraved legends use open strokes, leaving the backlight in the gaps.
    paths={
        'M': [[(0,0),(0,1),(.43,.49),(.86,1),(.86,0)]],
        'P': [[(0,0),(0,1),(.62,1),(.77,.84),(.77,.63),(.61,.47),(0,.47)]],
        'H': [[(0,0),(0,1)],[(.78,0),(.78,1)],[(0,.49),(.78,.49)]],
        'R': [[(0,0),(0,1),(.62,1),(.77,.84),(.77,.63),(.61,.47),(0,.47)],[(.35,.47),(.78,0)]],
        'x': [[(.07,.83),(.68,0)],[(.07,0),(.68,.83)]],
        '1': [[(.11,.78),(.38,1),(.38,0)],[(.12,0),(.63,0)]],
        '0': [[(.0,.2),(.0,.8),(.18,1),(.56,1),(.71,.8),(.71,.18),(.55,0),(.17,0),(.0,.2)]],
        'G': [[(.72,.89),(.61,1),(.18,1),(0,.82),(0,.18),(.18,0),(.6,0),(.76,.16),(.76,.49),(.44,.49)]],
        'C': [[(.72,.88),(.6,1),(.2,1),(.0,.82),(.0,.18),(.2,0),(.6,0),(.72,.12)]],
    }
    for i,ch in enumerate(label):
        ox=x+(1.147*(i-(len(label)-1)*.5)-.39)*height
        for path in paths[ch]:
            for start,end in zip(path,path[1:]):
                u,v=start
                a,b=end
                length=((u-a)**2+(v-b)**2)**.5
                box((ox+height*(u+a)*.5,y+height*((v+b)*.5-.5),z),
                    ((length+.033)*height,.127*height,.00028),color,angle=atan2(b-v,a-u))


def dial(style,x,kind,radius):
    # Marked pin pivots sit at the instrument centres. The runtime uses
    # the same 270-degree arc for both the scale and the movable hands.
    y=.939
    z=-.861
    classic=style.deck=='radio'
    rim=style.metal
    lathe([(-.121,0,''),(-.104,radius,black),(-.048,radius+.009,style.shell),
           (-.004,radius+.007,style.shell),(.001,radius+.004,rim),
           (.0015,radius,STEEL),(-.003,radius-.003,SEAL),
           (-.007,radius-.006,INK),(-.007,0,'ffffff')],40,(x,y,z),'z')
    marks=40 if kind==SPEED else 35
    for n in range(marks+1):
        a=pi*(1.25-1.5*n/marks)
        tick=.003 if n%5 else .009
        t=radius-.011-tick*.5
        lights=WARNING if kind==REV and n>=29 else SCALE if n%5==0 else DIODE
        box((x+t*cos(a),y+t*sin(a),z-.005),(tick,.0024 if n%5==0 else .0014,.001),lights,0.,a)
    if classic:
        band([(x+(radius-.022)*cos(a),y+(radius-.022)*sin(a),z-.004)
              for a in steps(-.25*pi,1.25*pi,34)],.0009,style.metal,4)
    lettering('MPH' if kind==SPEED else 'x1000',x,y-.031,z-.005,.0057,SCALE)
    # At rest the needle runs along positive x. A cutoff prevents the
    # little counterweight from hitting the printed index marks.
    box((x+radius*.314,y,z+.001),(radius*.955,.0032,.002),kind)
    lathe([(-.003,.01,''),(.005,.01,black),(.006,.007,style.metal),
           (.007,.005,SEAL),(.007,0,rubber)],18,(x,y,z),'z')


def media(style):
    base,pad,accent=style.palette
    old=style.deck=='radio'
    commercial=style.deck=='utility'
    wide=style.deck=='wide'
    single=style.deck in ('rally','pod')
    box((0,.736,-.937),(.377,.363,.121),base,.036,segments=3)
    box((0,.698,-.868),(.327,.169,.061),STEEL,.023,segments=2)
    box((0,.69,-.842),(.299,.161,.041),SEAL,.015,segments=3)
    for s in sides:
        # Air vents, including a sliding tab on each shutter.
        x=.074*s
        box((x,.741,-.818),(.134,.041,.016),INK,.006)
        for j in range(4):
            box((x,.728+j*.009,-.804),(.126,.003,.017),smoke,.001)
        box((x+.013,.742,-.794),(.024,.012,.014),style.metal,.003)
        # Serrated outer temperature adjuster and separate clear centre.
        lathe([(-.831,.0,''),(-.825,.031,SEAL),(-.816,.032,style.metal),
               (-.798,.031,smoke),(-.795,.029,DIODE),(-.797,.027,black),
               (-.797,.0,INK)],22,(s*.107,.665,0),'z')
        for i in range(14):
            a=tau*i/14
            box((s*.107+.031*cos(a),.665+.031*sin(a),-.808),(.003,.004,.016),STEEL,angle=a)
        box((s*.107,.685,-.794),(.003,.009,.004),DIODE)
    for k in range(-2,3):
        box((k*.027,.659,-.811),(.024,.038,.023),INK,.003)
        box((k*.027,.664,-.798),(.014,.004,.003),WARNING if not k else DIODE)
    if old:
        # Slotted tape deck and a glass radio scale with a brass pointer.
        box((0,.825,-.868),(.344,.117,.063),style.metal,.009)
        box((0,.825,-.833),(.323,.098,.014),INK,.005)
        box((0,.842,-.822),(.221,.037,.012),black,.004)
        box((0,.836,-.815),(.21,.0018,.001),DIODE)
        for k in range(-15,16):
            box((k*.0065,.846,-.815),(.0013,.009 if k%3 else .018,.001),SCALE)
        box((.028,.84,-.811),(.002,.028,.001),WARNING)
        for s in sides:
            lathe([(-.829,.0,''),(-.828,.023,black),(-.812,.022,STEEL),(-.798,.021,style.metal),
                   (-.797,.018,SEAL),(-.797,.0,rubber)],16,(s*.136,.83,0),'z')
        for k in range(-3,4):
            box((k*.031,.801,-.815),(.027,.021,.021),rubber,.003)
        box((0,.898,-.898),(.243,.031,.061),style.metal,.004)
        box((0,.898,-.863),(.158,.014,.013),SEAL)
    else:
        w=.188 if wide else .147 if single else .164
        z=-.857
        h=.906
        box((0,h,z-.047),(2*w+.038,.217,.07),base,.021,segments=3)
        box((0,h,z-.021),(2*w+.027,.213,.031),style.metal,.013,segments=3)
        box((0,h,z-.011),(2*w+.024,.209,.02),SEAL,.009,segments=3)
        box((0,h,z-.002),(2*w,.179,.007),DISPLAY,.003,segments=2)
        lettering('MPH',-.022,.84,-.854,.0105,DIODE)
        lettering('RPM',-.116,.976,-.854,.0067,SCALE)
        lettering('GC',.119,.84,-.854,.009,SCALE)
        for k in range(-3,4):
            box((k*.039,.789,-.849),(.033,.018,.043),black,.004)
            box((k*.039,.789,-.826),(.011,.004,.005),DIODE)
        if commercial:
            # Grab bar beside the passenger and an open cubby.
            band([(.61,.748,-.881),(.571,.774,-.82),(.344,.774,-.82),(.28,.739,-.881)],.016,rubber,8)
            box((.416,.889,-.961),(.351,.051,.122),INK,.019)
            box((.416,.915,-.961),(.291,.012,.082),black,.004)
        else:
            # Thin fibre-optic light guide across the passenger fascia.
            band([(.189,.823,-.878),(.41,.818,-.877),(.574,.822,-.876),(.61,.838,-.876)],.0024,DIODE,5)


def instruments(style):
    begin()
    if style.deck in ('rally','pod'):
        dial(style,-.4256,SPEED,.096)
        for s in sides:
            box((-.4256+s*.139,.939,-.911),(.075,.132,.099),black,.019,segments=2)
            for j in range(9):
                box((-.4256+s*.139,.895+j*.01,-.857),(.04,.004,.008),DIODE if j<7 else WARNING)
    else:
        dial(style,-.5066,SPEED,.072)
        dial(style,-.3446,REV,.072)
    media(style)
    return finish(style.name+'Instruments')


def build(style,index):
    collection = bpy.data.collections.new(style.name+' trim')
    bpy.context.scene.collection.children.link(collection)
    def mount(piece,offset=(0.,0.,0.)):
        if piece.name in bpy.context.scene.collection.objects:
            bpy.context.scene.collection.objects.unlink(piece)
        collection.objects.link(piece)
        piece.location=((index%4)*2.44+offset[0],-(index//4)*3.99-offset[2],offset[1])
    for far in (False,True):
        mount(cabin(style,far))
    mount(instruments(style))
    wheel=steering(style)
    mount(wheel,HUB)
    wheel.rotation_euler.x=TILT
    return ' '.join([style.name,style.light,style.fabric,style.deck])


if __name__=='__main__':
    bean.out=bean.root/'.build-tools/graphics/traffic_cabins'
    bean.out.mkdir(parents=True,exist_ok=True)
    lines=[build(style,i) for i,style in enumerate(TRIMS)]
    (bean.out/'finishes.txt').write_text('\n'.join(lines)+'\n')
    for key,material in kit.colors.items():
        material.roughness=.63
        if key in (nickel,SILVER,STEEL):
            material.metallic=.81
            material.roughness=.226
        if key in (DISPLAY,SCALE,DIODE,SPEED,REV,WARNING,'ffffff'):
            material.diffuse_color = (.17,.27,.31,1.) if key in (DISPLAY,'ffffff') else (.49,.62,.74,1.)
    bpy.ops.wm.save_as_mainfile(filepath=str(bean.root/'docs/graphics/sources/TrafficCabins.blend'),compress=True)
