"""Gas City kerb works. +X along the kerb, +Z toward traffic, Y up."""
from pathlib import Path
from math import pi, sin, cos, tau
from random import Random
import sys
sys.path.insert(0,str(Path(__file__).parent))
from districts import X,Y,Z, PAINT, IRON, ZINC, STONE, BRASS, LIGHT, BLACK, MODELS, build

TAPE, PVC, TYRE, DEBRIS, SCREEN, FLASH = range(11,17)
ORANGE='ed5013'
WHITE='e7e2ca'
ZINC_GREY='a7aaa4'
DARK='363934'
GOLD='e4a628'
BLUE='20506a'
TEAL='227a79'

def cone(w,p,rot):
    j=len(w.parts)
    w.panel('Recycled base',(0,.022,0),(.364,.045,.364),'211f21',TYRE,.017)
    n=w.count(6,10,20)
    for i,(y1,y2) in enumerate(zip([.043,.192,.251,.339,.432],[.192,.251,.339,.432,.563])):
        w.lathe('Sleeve' if i%2 else 'Moulding',[(y1,.16-.223*y1),(y2,.16-.223*y2)],
                WHITE if i%2 else ORANGE,TAPE if i%2 else PVC,sides=n)
    if w.lod:
        w.lathe('Square foot ring',[(.042,.163),(.054,.163),(.068,.146)],ORANGE,PVC,sides=n)
        w.lathe('Mouth',[(.547,.041),(.567,.039),(.571,.029),(.527,.027)],ORANGE,PVC,sides=n)
        w.lathe('Bore',[(.518,.026),(.529,.027)],DARK,TYRE,sides=n)
    if w.lod==2:
        for i in [-1,1]:
            for k in [-1,1]:
                w.rivet((.143*i,.045,.143*k),.011,Y,DARK,TYRE)
    w.move(j,p,Y,rot)

def trestle(w):
    # Hinged aluminium A frame. Both faces are visible from the street.
    for z in [-.319,.319]:
        for s in [-1,1]:
            w.panel('Angled foot',(.123*s,.427,z),(.042,.873,.051),ZINC_GREY,ZINC,.006,.283*s,Z)
            w.panel('Galosh',(.237*s,.041,z),(.062,.089,.061),BLACK,TYRE,.007,.283*s,Z)
            if w.lod:
                w.panel('Pressed strut',(.071*s,.179,z),(.147,.027,.022),ZINC_GREY,ZINC,.002)
        w.bar('Hinge',(-.074,.834,z),(.074,.834,z),.032,DARK,IRON)
        if w.lod==2:w.rivet((.072,.834,z),.016,X,ZINC_GREY,ZINC,True)
    for s in [-1,1]:
        # Reflective bands are applied in the shader in the sign's local frame.
        w.panel('Striped slat',(.104*s,.626,0),(.042,.183,.914),WHITE,SCREEN,.009,.283*s,Z)
        w.panel('Striped slat',(.182*s,.356,0),(.042,.103,.914),WHITE,SCREEN,.007,.283*s,Z)
        if w.lod==2:
            for z in [-.319,.319]:
                w.rivet((.129*s,.627,z),.013,(s,0,0),DARK,ZINC)
                w.rivet((.209*s,.356,z),.013,(s,0,0),DARK,ZINC)
    w.panel('Marker socket',(0,.879,.27),(.14,.107,.146),GOLD,PVC,.016)
    w.lathe('Battery lamp',[(.932,.062),(.967,.062),(1.033,.054),(1.062,.024)],'ff9314',FLASH,(0,0,.27),sides=w.count(6,11,20))
    if w.lod==2:
        for j in range(4):
            w.bead('Fresnel lens',(0,.943+.015*j,.27),.062-.0019*j,.003,ORANGE,PVC,Y,19,4)

def compressor(w):
    # Two-wheeled power pack. Valve, manifold, fan, protective rail.
    x=.744
    for s in [-1,1]:
        p=(x+.157,.119,s*.243)
        w.lathe('Wheel',[(-.037,.092),(-.026,.119),(.026,.119),(.037,.092)],'28292a',TYRE,p,Z,sides=w.count(7,12,20))
        if w.lod:
            w.lathe('Hub',[(-.043,.062),(.043,.062)],GOLD,PAINT,p,Z,sides=12)
            w.rivet((p[0],.119,.288*s),.023,(0,0,s),ZINC_GREY,ZINC,True)
        w.panel('Prop',(x-.218,.073,.16*s),(.033,.148,.032),DARK,IRON,.004)
        w.panel('Foot',(x-.218,.012,.16*s),(.074,.025,.052),BLACK,TYRE,.005)
    w.panel('Drip tray',(x,.16,0),(.646,.076,.463),DARK,IRON,.009)
    w.panel('Power module',(x,.324,0),(.573,.324,.431),GOLD,PAINT,.029)
    w.panel('Vent grille',(x+.117,.328,.221),(.216,.21,.016),DARK,IRON,.006)
    w.panel('Inspection',(x-.116,.331,.219),(.193,.164,.009),BLUE,PAINT,.003)
    w.bar('Tow grip',(x-.212,.568,0),(x+.043,.568,0),.023,BLACK,TYRE)
    for a in [-.19,.026]:
        w.bar('Grip post',(x+a,.463,0),(x+a,.565,0),.018,DARK,IRON)
    if not w.lod:return
    for s in [-1,1]:
        w.pipe('Bumper',[(x-.275,.17,.237*s),(x-.321,.244,.237*s),(x-.321,.474,.237*s),
               (x-.229,.52,.237*s),(x+.219,.52,.237*s),(x+.32,.474,.237*s),(x+.32,.172,.237*s)],
               .014,DARK,IRON,n=w.count(4,5,8))
    w.lathe('Dial',[(.221,.052),(.242,.052),(.246,.044)],DARK,IRON,(x-.122,.352,0),Z,sides=14)
    w.lathe('Gauge',[(.246,.042),(.249,.042)],WHITE,PVC,(x-.122,.352,0),Z,sides=16)
    for j in range(8):
        w.panel('Exhaust louvre',(x+.117,.245+.024*j,.234),(.193,.009,.02),ZINC_GREY,ZINC,.003,-.41,X)
    w.panel('Rating plate',(x,.489,-.078),(.178,.005,.093),BLUE,PAINT)
    w.lathe('Fuel stop',[(.472,.044),(.496,.044),(.506,.037)],'8a231a',PVC,(x+.197,0,.084),sides=14)
    if w.lod==2:
        w.panel('Pointer',(x-.116,.362,.251),(.004,.041,.004),'ac2522',PAINT,0,-.61,Z)
        for j in range(13):
            a=(j-6)*.362
            w.panel('Dial mark',(x-.122+.035*sin(a),.352+.035*cos(a),.251),(.003,.009,.001),BLACK,PAINT,0,-a,Z)
        w.stencil('GAS CITY',(x+.118,.457,.218),.185,.034,BLACK,slot=PAINT)
        for j in [-1,1]:
            w.rivet((x-.119+.061*j,.281,.225),.013,Z,ORANGE if j<0 else TEAL,PVC)

def patch(w):
    r=Random(4122)
    # Chip the cut edge and let the tool bite into the dark joint.
    w.panel('Keyed saw cut',(.064,.002,.0),(.546,.015,.708),'4c4942',STONE,.006)
    for j in [1,-1]:
        w.panel('Saw line',(.064,.01,j*.342),(.531,.004,.018),BLACK,TYRE)
        w.panel('Chalk',(.073,.008,j*.381),(.637,.008,.009),GOLD,TAPE)
    if not w.lod:return
    for i in range(w.count(0,22,69)):
        a=r.random()*tau
        extent=r.uniform(.04,.348)
        x=.047+cos(a)*extent*.74
        z=sin(a)*extent
        edge=r.uniform(.015,.078)
        tint=r.choice(['7c715f','a39279','6f685f','534f49','9a9a97'])
        w.panel('Crushed aggregate',(x,.011,z),(edge,.61*edge,.82*edge),tint,DEBRIS,.005,a,(1,.44,-.51))
    for s in [-1,1]:
        for i in range(4):
            w.panel('Cut slab',(.283*s+.072,.019,-.258+.175*i),(.053,.031,.156),
                    '958c7e',STONE,.005,.028*(-1)**i,Y)

def works(w):
    trestle(w)
    w.move(0,(-1.224,0,.0))
    cone(w,(1.246,0,.326),.18)
    cone(w,(1.288,0,-.293),-.21)
    patch(w)
    compressor(w)

def breaker(w):
    n=w.count(7,12,22)
    def cylinder(name,y,h,r,color,slot):
        w.lathe(name,[(y,r),(y+h,r)],color,slot,sides=n)
    # Chisel, quick-release collar, intake and twin sprung handles.
    w.lathe('Chisel',[(.001,.003),(.064,.016),(.241,.016)],'989994',ZINC,sides=6,flat=True)
    cylinder('Shank',.192,.164,.039,DARK,IRON)
    cylinder('Heel',.249,.071,.052,BLACK,TYRE)
    cylinder('Receiver',.346,.303,.057,GOLD,PAINT)
    cylinder('Collar',.617,.084,.078,DARK,IRON)
    w.panel('Valve block',(0,.775,0),(.149,.187,.164),GOLD,PAINT,.018)
    w.panel('Shoulder',(0,.871,0),(.127,.079,.362),GOLD,PAINT,.012)
    w.bar('Steel bar',(0,.926,-.312),(0,.926,.312),.015,ZINC_GREY,ZINC)
    for s in [-1,1]:
        w.lathe('Handle',[(-.076,.0175),(.076,.0175)],BLACK,TYRE,(0,.926,s*.229),Z,sides=n)
        w.bar('Handle pin',(0,.876,.143*s),(0,.935,.143*s),.027,DARK,IRON)
        if not w.lod:continue
        w.bar('Tie rod',(0,.34,.06*s),(0,.706,.06*s),.0074,ZINC_GREY,ZINC)
        w.rivet((0,.926,.311*s),.022,(0,0,s),DARK,IRON,True)
        for k in [-1,1]:
            w.rivet((k*.052,.769,s*.083),.012,(0,0,s),DARK,IRON,True)
    # Couple the pneumatic hose to the valve on the back of the pump.
    w.pipe('Hose',[(.048,.717,-.024),(.182,.708,-.047),(.226,.282,-.201),
        (.282,.048,-.378),(.531,.032,-.453),(.847,.032,-.371),(.899,.149,-.289),(.873,.304,-.21)],.016,
        BLACK,TYRE,n=w.count(5,6,10))
    if not w.lod:return
    w.bar('Coupling',(.047,.717,-.024),(.128,.714,-.038),.023,'b58940',BRASS)
    cylinder('Release',.231,.017,.049,ZINC_GREY,ZINC)
    w.panel('Rating plate',(0,.808,.083),(.122,.039,.004),BLUE,PAINT)
    for j in range(6):
        cylinder('Vent',.492+.019*j,.009,.06,DARK,IRON)
    if w.lod==2:
        for j in [-1,1]:
            w.stencil('GC',(0,.808,.087*j),.072,.026,WHITE,turn=pi if j<0 else 0.,slot=PAINT)
            for i in [-1,1]:
                w.bead('Grip ring',(0,.926,.229*j+.066*i),.0175,.002,DARK,TYRE,Z,18,5)
        w.panel('Throttle',(.016,.904,.194),(.012,.014,.081),ORANGE,PVC,.003)

MODELS.update({'WaterMain':works,'PavementBreaker':breaker})
if __name__=='__main__':
    build(sys.argv[1:])
