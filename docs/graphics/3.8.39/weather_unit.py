"""North Pier weather unit in Blender. X right, +Z toward the broadcast camera."""
from pathlib import Path
from math import pi, sin, cos, tau
from random import Random
import sys
sys.path.insert(0,str(Path(__file__).parent))
from districts import X,Y,Z, PAINT, IRON, ZINC, WOOD, LIGHT, BLACK, MODELS, build
from mathutils import Vector
TAPE, RUBBER, FABRIC, ROPE, INK, FOAM, CHROME, FLAG, OPTIC, TALLY=range(11,21)
NAVY='164054'
NEWS='1146ae'
DARK='171f26'
ORANGE='df4b19'
BRIGHT='eee9da'
GOLD='e9ae34'
DECK='99704b'
BRASS='aa7934'
STEEL='9aaca7'
WIRE='48565d'
GUM='222326'
SILVER='c2c9c6'

def timber(w):
    # End joints meet on the same nine steel joists under the deck.
    rng=Random(6117)
    planks=['a07a55','95714c','a77f57','927055','926c4e','a8855f','956d49','b28b66']
    for i in range(26):
        z=-2.425+i*.194
        n=(3,5,4,6,2)[i%5]
        joins=[-5.5,-5.5+n*1.125,3.5] if w.lod else [-5.5,3.5]
        for x1,x2 in zip(joins,joins[1:]):
            w.panel('Shiplap',((x1+x2)*.5,-.043,z),(x2-x1-.005,.086,.189),rng.choice(planks),WOOD,.004)
        if w.lod==2:
            for x in [-5.45,3.45,joins[1]-.049,joins[1]+.049]:
                for dz in [-.054,.054]:
                    w.rivet((x,.0004,z+dz),.007,Y,WIRE,ZINC)
    for side in [-1,1]:
        w.panel('Waler',(-1.,-.229,2.396*side),(9.072,.285,.237),DECK,WOOD,.006)
        w.panel('Rubbing strip',(-1.,-.219,2.519*side),(9.023,.157,.057),WIRE,RUBBER,.008)
        for j in range(5):
            x=-5.28+j*2.139
            w.panel('Pile',(x,-1.585,side*2.095),(.254,3.094,.252),'5e513f',WOOD,.012)
            if w.lod:
                for y in [-.401,-.734]:
                    w.panel('Pile strap',(x,y,side*2.095),(.277,.082,.27),STEEL,ZINC,.004)
                w.panel('Scuff plate',(x,-.216,side*2.55),(.202,.216,.047),STEEL,ZINC,.007)
                for h in [-1,1]:
                    w.rivet((x,-.219+h*.059,side*2.574),.018,(0,0,side),DARK,IRON)
    for j in range(9):
        x=-5.5+j*1.125
        w.panel('Joist',(x,-.183,0),(.071,.208,4.69),NAVY,IRON,.004)
        if w.lod:
            w.panel('Return',(x,-.276,0),(.122,.023,4.69),STEEL,ZINC,.004)

def life(w,x):
    w.bead('Cork ring',(x,.649,-2.077),.292,.071,ORANGE,RUBBER,Z,w.count(16,32,56),w.count(6,9,14))
    if not w.lod:return
    for j in range(4):
        k=len(w.parts)
        for a in [-.119,.119]:
            w.bead('Hitch',(.291*cos(a),.291*sin(a),0),.074,.006,NAVY,ROPE,Y,12,5)
        w.lathe('Reflective tape',[(-.033,.073),(.033,.073)],BRIGHT,TAPE,(.292,0,0),Y,sides=16)
        w.move(k,(x,.649,-2.077),Z,pi*.25+j*.5*pi)
    guide=[(x+(.37+.034*cos(a*4.))*cos(a),.649+(.37+.034*cos(a*4.))*sin(a),-2.069) for a in w.loop(40)]
    w.tube('Rescue line',guide,.009,'b4a98e',ROPE,loop=True,n=6)
    for side in [-1,1]:
        w.panel('Hook',(x+.128*side,.899,-2.178),(.039,.096,.189),NAVY,IRON,.006)

def rail(w):
    for j in range(7):
        x=-5.32+j*1.442
        w.panel('Socket',(x,.032,-2.287),(.237,.063,.192),STEEL,ZINC,.009)
        w.bar('Post',(x,.0,-2.287),(x,1.057,-2.287),.046,NAVY,IRON)
        if w.lod:
            for y in [.098,.368,.704,1.004]:
                w.lathe('Crimp',[(-.026,.051),(.026,.051)],SILVER,ZINC,(x,y,-2.287),sides=w.count(5,9,16))
            w.panel('Sidelight',(x,.916,-2.238),(.041,.089,.011),'ffe4b2',LIGHT,.004)
            if w.lod==2:
                for s in [-1,1]:
                    w.rivet((x+s*.074,.065,-2.236),.018,Y,WIRE,ZINC,True)
    w.bar('Guard',(-5.399,1.066,-2.287),(3.419,1.066,-2.287),.046,NAVY,IRON)
    for y in [.368,.704]:
        w.bar('Lifeline',(-5.36,y,-2.287),(3.371,y,-2.287),.014,STEEL,ZINC)
    life(w,-2.734)
    if not w.lod:return
    for x in [-4.64,2.605]:
        w.panel('Sign plate',(x,.718,-2.25),(1.171,.424,.022),SILVER,ZINC,.009)
        w.panel('Navy enamel',(x,.718,-2.234),(1.143,.392,.014),NAVY,PAINT,.005)
        w.stencil('NORTH PIER',(x,.783,-2.222),.986,.16,BRIGHT,slot=INK)
        if w.lod==2:
            w.stencil('NO DIVING',(x,.605,-2.222),.648,.083,GOLD,slot=INK)
            for side in [-1,1]:
                w.rivet((x+.542*side,.718,-2.223),.013,Z,WIRE,ZINC,True)
    for x in [-5.151,3.148]:
        for z in [-1.485,1.818]:
            w.panel('Cleat plate',(x,.026,z),(.476,.052,.292),WIRE,IRON,.008)
            for dx in [-.079,.079]:
                w.bar('Anchor',(x+dx,.05,z),(x+dx,.147,z),.041,STEEL,ZINC)
            w.bar('Horn',(x-.184,.146,z),(x+.184,.146,z),.033,SILVER,ZINC)
        for j in range(3):
            w.bead('Warp',(x,.021,1.142),.207+j*.041,.021,'b3a17f',ROPE,Y,w.count(9,21,41),6)

def pier(w):
    timber(w)
    rail(w)
    n=w.count(8,16,28)
    # The microphone foot stays planted when the pole tips on air.
    base=(-.114,0,.32)
    w.lathe('Weighted foot',[(0,.15),(.017,.15),(.034,.131),(.042,.064)],DARK,RUBBER,base,sides=n)
    w.lathe('Pivot',[(.034,.041),(.081,.038)],WIRE,IRON,base,sides=n)
    x,z=.69,-.32
    w.panel('Welded base',(x,.022,z),(.234,.046,.234),NAVY,IRON,.006)
    w.lathe('Wind mast',[(.0,.036),(.32,.036),(.339,.023),(2.168,.023)],STEEL,ZINC,(x,0,z),sides=n)
    for y in [.313,1.147,1.771,2.085]:
        w.lathe('Fitting',[(-.038,.034),(.038,.034)],NAVY,IRON,(x,y,z),sides=n)
    for a in [-.671,.671]:
        w.panel('Stand here',(-.52,.003+a*.001,0),(.064,.003,.592),'f8ca28',TAPE,0.,a,Y)
    if w.lod:
        for s in [-1,1]:
            for f in [-1,1]:
                w.rivet((x+s*.076,.047,z+f*.076),.014,Y,STEEL,ZINC,True)
        w.pipe('Microphone cable',[(-.114,.051,.32),(.062,.019,.364),(.264,.011,.469),(.447,.01,.437),
               (.849,.01,.532),(1.232,.01,.422),(1.85,.01,.471),(2.97,.01,.366),(3.529,.01,.422),
               (3.613,-.126,.421),(3.67,-.445,.426)],.009,BLACK,RUBBER,n=6)
        w.panel('Barometer',(x,1.081,z),(.163,.231,.142),BRIGHT,PAINT,.017)
        w.panel('Sensor window',(x,1.128,z+.073),(.119,.063,.011),NAVY,OPTIC,.004)
        for i in range(5):
            w.panel('Intake',(x,1.05-.014*i,z+.072),(.113,.006,.008),WIRE,IRON)

def mic(w):
    n=w.count(8,18,36)
    # Hinge 62 mm above the deck.
    w.lathe('Shaft',[(-.027,.019),(.52,.019),(.56,.014),(1.204,.014)],WIRE,IRON,sides=n)
    for h,r in [(.046,.027),(.582,.032),(1.024,.023)]:
        w.lathe('Elastomer',[(-.048,r),(.048,r)],DARK,RUBBER,(0,h,0),sides=n)
        if w.lod:w.lathe('Ferrule',[(-.004,r+.003),(.004,r+.003)],STEEL,ZINC,(0,h+.03,0),sides=n)
    w.panel('Mic flag',(0,1.147,0),(.173,.117,.154),NEWS,PAINT,.006)
    w.lathe('Clip',[(1.198,.022),(1.237,.031)],DARK,RUBBER,sides=n)
    w.lathe('Windscreen',[(1.223,.028),(1.238,.046),(1.289,.061),(1.328,.059),
            (1.354,.051),(1.373,.029),(1.379,.008)],'24252c',FOAM,sides=n)
    if not w.lod:return
    for s in [-1,1]:
        w.stencil('6',(s*.088,1.155,0),.058,.084,BRIGHT,turn=pi*.5*s,slot=INK)
        w.stencil('GC 6',(0,1.158,s*.079),.133,.071,BRIGHT,turn=pi if s<0 else 0.,slot=INK)
        w.panel('Yellow rule',(0,1.109,s*.078),(.132,.007,.002),GOLD,TAPE)
    w.pipe('Balanced lead',[(.019,1.051,0),(.043,.795,.006),(.018,.687,.013),
            (.022,.552,.021),(.031,.344,.021),(.014,.098,.014),(.036,.009,.009)],.004,BLACK,RUBBER,n=6)
    if w.lod==2:
        for h in [.563,.58,.598]:
            w.bead('Knurl',(0,h,0),.032,.0018,WIRE,IRON,Y,26,5)
        w.stencil('NEWS',(0,1.355,.043),.042,.013,STEEL,slot=INK)

def sock(w):
    # Mesh loops share matching boundary positions, including at seams.
    # Keep the bell and the vent open and sew a narrow hem around both.
    n=w.count(10,23,44)
    def section(t):
        r=.178-.108*t
        return [Vector((cos(a)*(r+.0031*t*sin(6.*a+17.*t)),sin(a)*(r+.0031*t*sin(6.*a+17.*t)),.215+t*.823))
                for a in w.loop(n)]
    for i in range(5):
        m=w.count(2,5,11)
        rings=[section((i+j/m)*.2) for j in range(m+1)]
        # Open taper.
        points=[p for row in rings for p in row]
        faces=[(j*n+k,j*n+(k+1)%n,(j+1)*n+(k+1)%n,(j+1)*n+k) for j in range(m) for k in range(n)]
        w.add('Ripstop',points,faces,ORANGE if not i%2 else BRIGHT,FLAG)
    w.bead('Mouth hoop',(0,0,.215),.178,.0075,BRIGHT,FLAG,Z,n,6)
    w.bead('Hem',(0,0,1.038),.07,.0041,ORANGE,FLAG,Z,n,6)
    for angle in w.loop(4):
        p=(.178*cos(angle),.178*sin(angle),.215)
        w.bar('Bridle',(0,0,0),p,.004,BRIGHT,ROPE)
        if w.lod:w.bead('Eyelet',p,.011,.002,BRASS,ZINC,Z,12,5)
    if w.lod==2:
        for t in [.20,.40,.60,.80]:
            w.tube('Bias tape',section(t),.0017,'d0ad83',FLAG,loop=True,n=5)

def rotor(w):
    n=w.count(8,16,28)
    w.lathe('Bearing',[(-.036,.028),(.028,.031),(.056,.019),(.061,.006)],'edf2f5',PAINT,sides=n)
    for a in w.loop(3):
        j=len(w.parts)
        w.bar('Arm',(0,0,0),(.183,0,0),.006,STEEL,ZINC)
        p=(.201,0,0)
        profile=[(-.04,.008),(-.033,.026),(-.018,.039),(.002,.043),(.009,.04),(.009,.037),(-.015,.035),(-.031,.019),(-.035,.007)]
        w.lathe('Cup',profile,'48372a' if a else ORANGE,PAINT,p,Z,sides=n)
        if w.lod:w.bead('Lip',(.201,0,.008),.041,.003,BRIGHT,TAPE,Z,n,5)
        if w.lod==2:w.rivet((.073,.004,0),.008,Y,DARK,IRON,True)
        w.move(j,(0,0,0),Y,a)

MODELS.update({'WeatherPier':pier,'FieldMic':mic,'SeaBreeze':sock,'Anemometer':rotor})
if __name__=='__main__':
    build(sys.argv[1:])
