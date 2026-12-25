"""Blender 4.5. Editable Gas City architecture in metres, +Z out of the shop.
One draw per rigid panel with a common material and two lower index buffers.
Run with a Python containing bpy, scipy and numpy. See README.md.
"""
import sys
from math import pi, sin, cos, atan2, hypot
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from metalwork import Machine, X, Y, Z

PAINT, IRON, ZINC, STONE, BRASS, GLASS, LIGHT, WOOD, TERRA, LEAF = range(1, 11)
BLUE = '35434a'
WEB = '262f33'
RIM = '8d9694'
BLACK = '191f23'
RUST = '92543a'
YELLOW = 'd89b35'
ECRU = 'd6c7a8'
OAK = '976547'
BOLT = '696560'
MINT = '63857e'
COPPER = 'b07c57'


class Panel(Machine):
    def panel(self, name, centre, size, paint, slot=PAINT, bevel=.0, angle=0., axis=Z):
        self.plate(name, centre, size, paint, slot, bevel if self.lod == 2 else 0., angle, axis)

    def bar(self,name,p,q,r,c=BLUE,slot=IRON):
        self.tube(name,[p,q],r,c,slot,n=self.count(4,5,8))

    def brace(self, a, b, depth, thickness, shade=BLUE):
        x,y,z=a
        dx,dy,dz=(b[i]-a[i] for i in range(3))
        assert abs(dx*dz)<1e-6
        self.panel('Knee brace',(x+dx/2,y+dy/2,z+dz/2),
                   (depth,hypot(dy,dx+dz),thickness),shade,IRON,.003,
                   atan2(dz,dy) if not dx else -atan2(dx,dy),X if not dx else Z)

    def girder(self,centre,width,height,depth,paint):
        x,y,z=centre
        self.panel('Web',centre,(width,height,depth*.31 if self.lod else depth),paint,IRON)
        if self.lod:
            for s in (-1,1):
                self.panel('Return flange',(x,y+s*(height-.025)*.5,z),(width,.025,depth),paint,IRON,.003)

    def conduit(self,name,path,r,c=RIM):
        self.pipe(name,path,r,c,ZINC,points=self.count(1,2,4),n=self.count(4,6,8))

    def lantern(self,x,y,z):
        self.panel('Enamel hood',(x,y,z),(.49,.104,.207),WEB,IRON,.029)
        self.panel('Opal glass',(x,y-.062,z+.033),(.393,.05,.116),'ffe4b0',LIGHT,.018)
        if self.lod==2:
            for i in (-1,1):
                self.panel('Lamp guard',(x+i*.152,y-.081,z+.035),(.012,.068,.143),BOLT,ZINC)


def foundry(w):
    # Wrap the existing column footprint. Its dark original safety blocks
    # are replaced by cast bases, paired channels and a few worn ochre bands.
    for end in (-1,1):
        x=end*4.177
        w.panel('Cast concrete plinth',(x,.427,.049),(.534,.578,.174),'958878',STONE,.018)
        w.panel('Blue steel upright',(x,2.421,.062),(.401,3.527,.109),BLUE,IRON,.011)
        w.panel('Toe guard',(x,.734,.083),(.484,.163,.204),YELLOW,PAINT,.009)
        w.panel('Cap plate',(x,4.045,.107),(.57,.304,.228),BLUE,IRON,.014)
        if w.lod:
            for side in (-1,1):
                w.panel('Channel lip',(x+side*.18,2.38,.119),(.042,3.262,.097),'586164',IRON,.005)
            w.panel('Splice plate',(x,1.908,.132),(.293,.446,.047),WEB,IRON,.004)
            w.brace((x,3.38,.172),(x-.65*end,4.067,.172),.104,.111)
        if w.lod==2:
            for side in (-1,1):
                for i in range(3):
                    w.rivet((x+side*.091,1.739+i*.158,.156),.022,Z,BOLT)
            for dy in (.882,1.026):
                w.panel('Ochre paint',(x,dy,.118),(.31,.049,.009),'bc8333')
    w.girder((0.,4.125,.167),8.982,.404,.295,BLUE)
    w.panel('Concrete cornice',(0,4.39,.153),(9.003,.135,.378),'a49984',STONE,.012)
    if w.lod:
        for j in range(-6,7):
            w.panel('Web rib',(j*.602,4.125,.229),(.029,.361,.149),RIM,IRON)
        for x in (-2.95,0.,2.95):
            w.panel('Splayed lintel',(x,3.442,.146),(2.02,.179,.228),'a8997d',STONE,.009)
            w.panel('Drip flashing',(x,3.547,.168),(2.09,.044,.285),RIM,ZINC)
        for x in (-1.48,1.48):
            w.panel('Brick pier',(x,3.029,.046),(.294,1.786,.153),'894d33',TERRA,.01)
            w.panel('Pier capital',(x,3.859,.093),(.409,.122,.242),'adb1a5',STONE,.008)
            w.lantern(x,3.574,.227)
    if w.lod==2:
        for j in range(-6,7):
            for dy in (-.106,.106):
                w.rivet((j*.602+.094,4.125+dy,.214),.021,Z,BOLT)
        for x in (-1.48,1.48):
            for i in range(8):
                w.panel('Bullnose brick',(x,2.254+i*.197,.132),(.307,.104,.046),'b47454',TERRA,.004)


def hoist(w):
    # A chain block above the rear service window. The lowered hook clears
    # pedestrians and does not change the threshold or the traffic lanes.
    for x in (-1.49,1.49):
        w.panel('Gusset',(x,3.512,.206),(.241,.916,.12),BLUE,IRON,.011)
        w.brace((x,3.21,.286),(x,3.826,1.104),.124,.103,BLUE)
        w.panel('Cantilever',(x,3.871,.714),(.174,.151,1.121),BLUE,IRON,.009)
    w.girder((0.,3.82,1.101),3.82,.242,.173,'9e6036')
    w.panel('Chain carriage',(.531,3.687,1.101),(.59,.218,.293),YELLOW,PAINT,.036)
    w.flange('Sheave',(.531,3.568,1.101),.253,.167,YELLOW,PAINT,Z,n=w.count(6,10,18))
    for x in (.484,.574):
        w.bar('Lifting chain',(x,3.5,1.108),(x,2.934,1.108),.012,WEB)
    w.flange('Bottom block',(.53,2.934,1.106),.105,.104,BLUE,IRON,Z,n=w.count(5,9,15))
    w.tube('Swivel hook',[(.53,2.92,1.11),(.53,2.784,1.11),(.468,2.723,1.11),
                           (.488,2.638,1.11),(.601,2.641,1.11),(.623,2.72,1.11)],.027,'d59139',PAINT,n=w.count(4,6,9))
    if w.lod:
        for x in (-1.771,1.771):
            w.panel('End stop',(x,3.82,1.105),(.101,.328,.22),RUST,IRON,.009)
        w.conduit('Slack power lead',[(-1.49,3.91,.21),(-1.24,3.685,.754),
            (-1.06,3.481,1.16),(-.58,3.247,1.191),(.16,3.43,1.162),(.32,3.69,1.105)],.016,BLACK)
        for i in (-1,1):
            w.flange('Trolley roller',(.53+i*.189,3.762,1.238),.123,.084,BOLT,IRON,Z,n=w.count(6,10,14))
    if w.lod==2:
        for x in (-1.49,1.49):
            for y in (3.156,3.573,3.902):
                w.rivet((x+.071,y,.274),.024,Z)
        for x in (.484,.574):
            for i in range(8):
                w.bead('Chain links',(x,2.993+i*.061,1.108),.023,.006,WEB,IRON,Z,n=7,m=4)
        w.flange('Axle',(.531,3.568,1.232),.064,.061,WEB,IRON,Z,n=14)
        w.rivet((.531,3.568,1.265),.029,Z)


def service(w):
    # Wall-mounted three-phase board and galvanised standpipe. The board
    # sits in the solid pier between window openings, clear of the sill.
    w.panel('Backboard',(0.,1.189,.168),(.533,1.347,.146),WEB,IRON,.019)
    w.panel('Switch cabinet',(0.,1.237,.286),(.478,.971,.216),'798378',PAINT,.019)
    w.panel('Door',(.0,1.227,.41),(.448,.91,.032),'8b9284',PAINT,.008)
    w.panel('Rain cap',(.0,1.743,.299),(.552,.061,.402),BLUE,IRON,.005)
    w.flange('Meter ring',(-.03,1.448,.443),.136,.15,BLUE,IRON,Z,n=w.count(7,12,22))
    w.flange('Glass dial',(-.03,1.448,.526),.074,.117,'c2cccc',GLASS,Z,n=w.count(7,12,22))
    if w.lod:
        w.panel('Warning plate',(0.,1.091,.434),(.179,.117,.012),YELLOW,PAINT)
        w.panel('Latch',(.181,1.28,.465),(.046,.19,.08),BLACK,IRON)
        for s in (-1,0,1):
            w.conduit('Distribution feed',[(s*.133,.862,.237),(s*.133,.49,.237),(s*.125,.37,.171),(s*.125,.145,.171)],.028)
        for i in range(5):
            w.panel('Vent louvre',(-.014,.834+i*.03,.438),(.27,.016,.035),WEB,IRON,angle=-.32,axis=X)
    if w.lod==2:
        for i in range(3):
            w.rivet((-.192,.862+.381*i,.431),.016,Z,BOLT)
        for i in range(12):
            a=(i/11.-.5)*4.46
            w.panel('Dial marks',(-.03+.087*sin(a),1.448+.087*cos(a),.564),(.005,.019,.004),BLACK,IRON,angle=-a)
        w.panel('Needle',(-.004,1.47,.569),(.082,.009,.007),'a02c19',PAINT,angle=.61)
        for x in (-.126,0,.126):
            w.flange('Pipe clamp',(x,.482,.237),.033,.039,BOLT,ZINC,Y,n=9)


def landing(w):
    # A pair of return landings, a catwalk against the brick and an open
    # stairwell. Leave the slot between the landings clear on every floor.
    w.girder((0.,0.,.314),4.102,.098,.543,BLUE)
    w.panel('Catwalk',(0.,.024,.333),(4.091,.052,.52),WEB,IRON)
    w.girder((0.,0.,1.123),4.101,.122,.065,BLUE)
    for s in (-1,1):
        x=1.608*s
        w.panel('Landing',(x,0.,.86),(.862,.095,.564),BLUE,IRON,.01)
        w.panel('End plate',(s*2.033,.0,.619),(.065,.127,1.064),BLUE,IRON)
        w.brace((1.409*s,-.432,.067),(1.409*s,-.033,.905),.068,.065)
        w.panel('Wall socket',(s*1.409,-.238,.066),(.142,.524,.121),WEB,IRON)
        for h in [.791,.251] if w.lod else [.791]:
            w.panel('End rail',(s*2.,h,.644),(.044,.039,1.023),BLUE,IRON,.005)
        if w.lod:
            for i in range(5):
                w.bar('Side picket',(2.*s,.019,.199+i*.201),(2.*s,.783,.199+i*.201),.015)
            for i in range(3):
                w.panel('Gusset',(s*1.409,-.064-i*.115,.154),(.097,.101,.118),BOLT,IRON)
        if w.lod==2:
            for i in range(14):
                w.panel('Perforated tread',(s*(1.214+i*.059),.054,.845),(.023,.012,.492),BOLT,IRON)
    for height in [.794,.335,.114] if w.lod else [.794,.182]:
        w.panel('Rolled cap rail',(0,height,1.131),(4.098,.053 if height>.7 else .031,.053),BLUE,IRON,.006)
    for i in range(-3,4):
        x=.666*i
        w.panel('Newel',(x,.397,1.13),(.052,.811,.05),WEB,IRON,.004)
        if w.lod:
            w.panel('Foot plate',(x,.109,1.129),(.087,.203,.067),BLUE,IRON,.005)
        if w.lod==2:
            w.rivet((x,.174,1.167),.016,Z,RIM)
            w.rivet((x,.052,1.167),.016,Z,BOLT)
    if w.lod:
        for i in range(-12,13):
            if i%4:w.panel('Baluster',(i*.1665,.454,1.13),(.023,.668,.022),BLUE,IRON)
    if w.lod==2:
        for i in range(6):
            x=(i-2.5)*.666
            w.bead('Rosette',(x,.535,1.128),.129,.012,BOLT,IRON,Z,n=12,m=4)


def stairs(w):
    for z in (.601,1.05):
        w.brace((-1.232,-.027,z),(1.231,1.523,z),.043,.094)
    if not w.lod:
        w.panel('Stair flight',(0,.775,.81),(2.921,.098,.494),WEB,IRON,angle=.562)
    else:
        for i in range(10):
            x=(i-4.5)*.246
            y=i*.155+.09
            w.panel('Grated step',(x,y,.817),(.268,.045,.487),BOLT,IRON,.005)
            if w.lod==2:
                w.panel('Turned nosing',(x-.127,y-.028,.812),(.026,.058,.498),BLUE,IRON,.004)
                for j in range(3):
                    w.panel('Tread channels',(x+.071*(j-1),y+.024,.819),(.019,.012,.481),WEB,IRON)
    w.bar('Hand rail',(-1.241,.65,.563),(1.231,2.209,.563),.031)
    for i in range(-2,3):
        w.bar('Stanchion',(i*.581,.775+.364*i,.563),(i*.581,1.435+.364*i,.563),.022)


def balcony(w):
    w.panel('Stone corbel shelf',(0,.012,.449),(2.242,.103,.816),'c3b392',STONE,.015)
    w.panel('Drip return',(0,-.031,.832),(2.337,.052,.112),ECRU,STONE,.006)
    for x in (-.816,.816):
        w.panel('Bracket',(x,-.15,.27),(.183,.324,.369),'998a75',STONE,.017)
        w.brace((x,-.288,.236),(x,-.055,.732),.131,.123,'b3a58b')
    for i in (-1,1):
        x=1.065*i
        w.bar('Side rail',(x,.824,.145),(x,.824,.792),.03,BLACK)
        w.panel('Corner post',(x,.448,.791),(.081,.822,.081),BLUE,IRON,.01)
        if w.lod:
            for j in range(1,5):
                w.bar('Return',(x,.057,.135*j),(x,.824,.135*j),.018)
            w.oval('Copper finial',(x,.891,.791),(.062,.068,.062),COPPER,BRASS,n=w.count(4,6,9))
            w.panel('Post foot',(x,.144,.788),(.105,.166,.107),WEB,IRON)
    w.panel('Rail cap',(0,.826,.796),(2.183,.061,.081),OAK,WOOD,.016)
    w.panel('Toe kick',(0,.147,.791),(2.11,.041,.042),WEB,IRON)
    for i in range(-4,5):
        x=i*.212
        if w.lod:
            w.conduit('Bowed spindle',[(x,.135,.798),(x,.41,.912),(x,.69,.805),(x,.804,.793)],.015,WEB)
        else:
            w.panel('Picket',(x,.453,.791),(.034,.722,.042),BLUE,IRON)
        if w.lod==2:
            w.bead('Scrolled inlay',(x,.584,.872),.093,.011,BOLT,IRON,Z,n=12,m=4)
    for x in [-.65,.61]:
        w.flange('Planter',(x,.278,.51),.426,.22,'a96144',STONE,Y,n=w.count(6,10,16))
        if w.lod:
            w.flange('Clay rim',(x,.466,.51),.081,.241,'c18460',STONE,Y,n=w.count(6,10,16))
            w.flange('Compost',(x,.511,.51),.009,.201,BLACK,STONE,Y,n=10)
        for i in range(w.count(2,5,11)):
            a=2.39996*i
            p=(x+cos(a)*.171,.581+.109*sin(4.*a),.498+sin(a)*.151)
            w.oval('Rosemary',p,(.113,.179,.117),['435e34','5e763e','436f54'][i%3],LEAF,n=w.count(4,5,7))
            if w.lod==2 and not i%3:
                w.oval('Geranium',(p[0],p[1]+.158,p[2]),(.053,.066,.055),'b83446',LEAF,n=6)


def riviera(w):
    # Sewn strips over bent ribs with a rolled hem. A narrow shadow gap
    # between the wall and the roll leaves room for the casement trim.
    w.panel('Housing',(0,.515,.188),(2.14,.131,.267),ECRU,PAINT,.026)
    steps=w.count(2,4,7)
    count=w.count(1,7,13)
    def rib(i):
        a=(i/steps)*1.252
        return -.108+.644*cos(a),.194+.728*sin(a)
    for j in range(count):
        shade='468688' if j%2==0 else 'e4d5b6'
        points=[]
        faces=[]
        for k in range(steps+1):
            y,z=rib(k)
            for h in [0,1]:
                x=-1.026+(j+h)*2.052/count
                points.extend([(x,y,z),(x,y-.019,z)])
            if k:
                m=4*(k-1)
                for a,b in [(0,2),(1,0),(2,3),(3,1)]:
                    faces.append((m+a,m+b,m+4+b,m+4+a))
        end=4*steps
        faces.extend([(0,1,3,2),(end,end+2,end+3,end+1)])
        w.add('Canvas gores',points,faces,shade,WOOD)
        y,z=rib(steps)
        x=-1.026+(j+.5)*2.052/count
        w.panel('Bound valance',(x,y-.069,z),(2.052/count,.147,.029),shade,WOOD,.009)
        if w.lod==2:
            w.oval('Scallop',(x,y-.135,z),(.081,.067,.016),shade,WOOD,n=8)
    for s in (-1,1):
        w.bar('Canopy support',(s,-.318,.143),(s,.039,.809),.024,RIM,ZINC)
        if w.lod:
            w.tube('Aluminium bow',[(s,*rib(i)) for i in range(steps+1)],.021,ECRU,ZINC,n=6)
            w.panel('Wall shoe',(s,-.3,.148),(.082,.216,.116),BLUE,IRON,.008)


def exchange(w):
    # A three-bay projecting sun baffle. Keep the leading edge at every LOD.
    for index in (-1,0,1):
        x=2.95*index
        w.panel('Extruded header',(x,.643,.314),(2.612,.091,.653),BLUE,IRON,.009)
        w.panel('Outer bead',(x,.659,.655),(2.644,.067,.054),'b49468',BRASS,.007)
        for s in (-1,1):
            x1=x+1.218*s
            w.panel('Blade',(x1,0.,.364),(.097,1.269,.557),BLUE,IRON,.008)
            if w.lod:
                w.panel('Blade fillet',(x1,0.,.641),(.081,1.256,.048),COPPER,BRASS,.008)
                w.brace((x1,-.637,.065),(x1,-.417,.627),.075,.048,BLACK)
        if w.lod:
            for i in range(-3,4):
                w.panel('Louvre',(x+i*.296,.429,.57),(.039,.371,.199),'66757b',ZINC,.005,-.43,Y)
        if w.lod==2:
            w.panel('Downlight',(x,.582,.416),(.713,.019,.089),'ffe3ad',LIGHT)
            for i in (-1,1):
                for j in (-1,1):w.rivet((x+1.21*i,.661,.682),.014,Z,RIM)


MODELS = {'FoundryFrame':foundry, 'FreightHoist':hoist, 'SwitchBoard':service,
          'IronLanding':landing, 'ReturnStair':stairs, 'BelvedereRail':balcony,
          'RivieraShade':riviera, 'ExchangeFins':exchange}


def build(keys):
    for name in keys or MODELS:
        for level in range(3):
            panel=Panel(name,level)
            MODELS[name](panel)
            panel.contact(.128,.55,skip=(LIGHT,GLASS))
            panel.export()
            print(name,level,len(panel.parts),flush=True)


if __name__=='__main__':
    build(sys.argv[1:])
