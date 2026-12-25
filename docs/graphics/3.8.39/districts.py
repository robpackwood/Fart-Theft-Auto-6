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


MODELS = {'FoundryFrame':foundry, 'FreightHoist':hoist, 'SwitchBoard':service}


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
