"""North Pier Channel 6 ENG rig. The lens points down -Z, the fluid head pans around Y."""
from pathlib import Path
from math import pi,cos,sin
import sys
sys.path.insert(0,str(Path(__file__).parent))
from weather_unit import (X,Y,Z,PAINT,IRON,ZINC,INK,ROPE,OPTIC,TALLY,
        NAVY,NEWS,BRIGHT,GOLD,DARK,WIRE,SILVER,STEEL,GUM,ORANGE,RUBBER,CHROME,MODELS,build)
BLACK='0d1012'
SOFT='202528'
GRAY='495058'
BLUE='102437'
RED='ef3729'
GREEN='6dc6a1'
GLOW='ff391d'
VIOLET='36325c'

def tripod(w):
    n=w.count(6,12,20)
    w.lathe('Bowl',[(1.147,.041),(1.182,.113),(1.222,.116),(1.225,.077),(1.248,.077)],GRAY,IRON,sides=n)
    w.lathe('Clamp',[(1.048,.018),(1.061,.04),(1.14,.021),(1.162,.021)],GUM,RUBBER,sides=n)
    for k in w.loop(3):
        j=len(w.parts)
        # Bottom rubber pads sit flat on the planks.
        w.lathe('Pad',[(0,.057),(.026,.054),(.051,.035)],SOFT,RUBBER,(0,0,-.563),sides=n)
        w.bar('Lower telescopic leg',(0,.039,-.563),(0,.72,-.296),.022,BLACK,IRON)
        for side in [-1,1]:
            w.bar('Upper carbon rail',(side*.024,.562,-.357),(side*.024,1.198,-.104),.016,SOFT,IRON)
            if w.lod:
                w.bar('Brace',(side*.016,.439,-.404),(side*.016,.354,-.08),.008,GRAY,ZINC)
        for y,z in [(.571,-.356),(.698,-.307),(1.194,-.106)]:
            w.panel('Lever clamp',(0,y,z),(.105,.079,.065),GRAY,IRON,.01,.38,X)
            if not w.lod:continue
            w.panel('Latch',(0,y+.006,z-.033),(.077,.024,.026),ORANGE,PAINT,.004,.38,X)
            w.rivet((.054,y,z),.012,X,STEEL,ZINC,True)
        if w.lod:
            w.bar('Tie',(0,.354,-.08),(.069,.354,.04),.015,SOFT,IRON)
            w.panel('Tie buckle',(0,.354,-.08),(.068,.034,.056),DARK,IRON,.006)
        w.move(j,(0,0,0),Y,k)
    w.lathe('Pan lock',[(1.234,.076),(1.261,.103),(1.291,.098)],SOFT,RUBBER,sides=n)
    w.bead('Datum',(0,1.272,0),.099,.004,ORANGE,PAINT,Y,n,6)
    w.panel('Fluid head',(0,1.33,0),(.155,.09,.165),DARK,IRON,.012)
    w.panel('Dovetail',(0,1.387,0),(.149,.026,.272),WIRE,ZINC,.003)
    for s in (-1,1):
        w.lathe('Tilt friction',[(0,.052),(.023,.055),(.031,.044),(.032,.001)],GUM,RUBBER,(s*.072,1.33,0),(s,0,0),sides=n)
        if w.lod:w.bead('Ring',(s*.102,1.33,0),.033,.004,RED,PAINT,X,n,6)
    w.tube('Handle',[(-.105,1.33,0),(-.142,1.297,.046),(-.218,1.201,.36)],.012,GRAY,IRON,n=8)
    w.bar('Grip',(-.218,1.201,.36),(-.264,1.14,.556),.023,GUM,RUBBER)

def lens(w):
    n=w.count(8,20,36)
    w.lathe('Broadcast zoom',[(0,.073),(.046,.071),(.07,.081),(.138,.08),(.158,.094),(.172,.094)],BLACK,IRON,(0,1.507,-.116),(0,0,-1),sides=n)
    for i,z in enumerate([-.163,-.212,-.251]):
        r=.082 if not i else .089
        w.lathe('Focus ring',[(-.016,r),(.016,r)],SOFT,RUBBER,(0,1.507,z),Z,sides=n)
        if w.lod:
            w.bead('Witness marks',(0,1.507,z-.013),r,.002,ORANGE if i==2 else SILVER,PAINT,Z,n,5)
            if w.lod==2:
                for k in w.loop(32):
                    w.bar('Knurl',(r*cos(k),1.507+r*sin(k),z-.01),(r*cos(k),1.507+r*sin(k),z+.014),.0028,GRAY,RUBBER)
    w.lathe('Objective',[(0,.092),(.019,.087),(.02,.074),(.018,.053),(.014,.002)],VIOLET,OPTIC,(0,1.507,-.285),(0,0,-1),sides=n)
    for s in (-1,1):
        w.panel('Lens hood',(0,1.507+s*.092,-.339),(.248,.009,.107),BLACK,RUBBER,.001,.081*s,X)
        w.panel('Matte box',(s*.119,1.507,-.339),(.009,.188,.103),SOFT,RUBBER,.002,-.09*s,Y)
    if w.lod:
        w.panel('Servo',(.099,1.484,-.203),(.065,.078,.166),DARK,RUBBER,.012)
        w.tube('Return line',[(.117,1.459,-.237),(.158,1.409,-.16),(.142,1.412,-.054),(.108,1.44,-.014)],.006,BLACK,ROPE,n=7)
        for x in [-.052,.052]:
            w.bar('Rail',(x,1.398,-.31),(x,1.398,.12),.009,STEEL,ZINC)

def news(w):
    tripod(w)
    lens(w)
    n=w.count(6,12,22)
    w.panel('Imager',(0,1.509,.054),(.212,.212,.395),SOFT,RUBBER,.013)
    w.panel('Shoulder mount',(0,1.411,.205),(.175,.062,.19),BLACK,RUBBER,.017)
    w.panel('Battery',(0,1.535,.283),(.156,.19,.099),DARK,RUBBER,.017)
    w.panel('Handgrip',(0,1.736,-.019),(.055,.036,.294),BLACK,RUBBER,.009)
    for z in [-.116,.083]:
        w.panel('Riser',(0,1.665,z),(.053,.116,.044),GRAY,IRON,.006)
    w.panel('Handle light',(0,1.735,.131),(.049,.025,.009),GLOW,TALLY,.002)
    for s in [-1,1]:
        w.panel('News flag',(s*.108,1.548,.063),(.018,.111,.317),NEWS,PAINT,.005)
        w.panel('Lower stripe',(s*.117,1.496,.063),(.004,.009,.299),GOLD,PAINT,.001)
        if w.lod:
            w.stencil('GC 6',(s*.119,1.552,.063),.212,.068,BRIGHT,turn=s*pi*.5,slot=INK)
            for i,c in enumerate([GRAY,BLACK,SOFT,GRAY,GUM,BLACK]):
                z=-.075+i*.055
                w.lathe('Trim dial',[(0,.015),(.01,.015),(.011,.001)],c,IRON,(s*.108,1.453,z),(s,0,0),sides=n)
                w.rivet((s*.119,1.453,z),.005,(s,0,0),SILVER,ZINC)
            w.panel('Vent',(s*.083,1.553,.286),(.023,.112,.074),BLACK,RUBBER,.004)
            for i in range(7):w.panel('Louvre',(s*.095,1.502+i*.017,.286),(.005,.006,.068),GRAY,IRON)
    # Rear return monitor with physical waveform scale and audio meters.
    w.bar('Stem',(.0,1.638,.083),(-.136,1.659,.123),.016,STEEL,ZINC)
    w.panel('Viewfinder',(-.147,1.688,.164),(.238,.157,.089),SOFT,RUBBER,.008)
    w.panel('Screen',(-.147,1.688,.21),(.206,.126,.006),BLUE,OPTIC,.003)
    w.panel('Tally',(-.147,1.776,.165),(.084,.02,.042),RED,TALLY,.006)
    if w.lod:
        w.stencil('ON AIR',(-.151,1.717,.215),.123,.031,BRIGHT,slot=INK)
        for i in range(3):
            w.panel('Signal well',(-.147,1.679-i*.017,.215),(.157,.011,.002),WIRE,PAINT)
            w.panel('Level',(-.225+.5*(.146-i*.034),1.679-i*.017,.217),(.146-i*.034,.008,.002),GOLD if i==0 else GREEN,INK)
        w.tube('Patch',[(-.261,1.651,.163),(-.309,1.642,.164),(-.312,1.58,.204),(-.27,1.471,.226),(-.155,1.457,.23),(-.106,1.484,.231)],.006,BLACK,RUBBER,n=8)
        w.tube('Power',[(.068,1.513,.334),(.113,1.496,.386),(.137,1.446,.354),(.166,1.452,.241),(.106,1.479,.23)],.006,BLACK,RUBBER,n=8)
        w.panel('Model badge',(0,1.545,.334),(.119,.056,.006),GRAY,IRON,.002)
        w.stencil('GCN',(0,1.545,.34),.089,.032,BRIGHT,slot=INK)
        w.panel('Rear lamp',(0,1.595,.334),(.063,.008,.005),RED,TALLY)
        for i in range(4):w.panel('Cell',(-.036+.024*i,1.489,.335),(.015,.005,.006),GREEN,TALLY)

MODELS['NewsCamera']=news
if __name__=='__main__':
    build(sys.argv[1:])
