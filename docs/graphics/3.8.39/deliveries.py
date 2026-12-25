"""Insulated delivery body and packaged cargo. Metres in chassis space."""
from pathlib import Path
from math import pi
import sys
sys.path.insert(0,str(Path(__file__).parent))
from districts import Y, Z, IRON, ZINC, PAINT, BLACK, MODELS, build

WEBBING, KRAFT, STICKER, TARP, RUBBER=range(11,16)
IVORY='ece3c9'
STEEL='949a9b'
DARK='313636'
YELLOW='d69b31'
BLUE='14516a'
RED='ad3927'
GREY='575958'
BED=1.386  # rib tops on the Haul Ass
BASE=BED+.052

def rack(w):
    for side in [-1,1]:
        w.panel('Clamp rail',(side*.759,BED,1.781),(.099,.051,1.531),DARK,IRON,.006)
        for z in [1.147,2.406]:
            w.panel('Foot flange',(side*.793,BED-.007,z),(.173,.033,.124),GREY,ZINC,.004)
            w.panel('Clamp shoe',(side*.87,1.363,z),(.024,.074,.126),DARK,IRON,.006)
            if w.lod:
                w.rivet((side*.844,BED+.011,z),.019,(0,1,0),STEEL,ZINC,True)
    w.panel('Sliding platform',(0,BED+.036,1.781),(1.625,.032,1.531),DARK,IRON,.008)
    for side in [-1,1]:
        w.panel('Lipped rail',(side*.804,BASE+.023,1.781),(.024,.061,1.541),STEEL,ZINC,.005)
        if not w.lod:continue
        for z in [1.11,1.58,1.96,2.45]:
            w.rivet((.817*side,BASE+.021,z),.013,(side,0,0),GREY,ZINC,True)
        w.panel('Edge reflector',(.634*side,BASE-.011,2.552),(.274,.024,.01),RED,STICKER,.002)

def cold(w):
    rack(w)
    # Side-mounted eutectic plates keep the food cool without a roof unit.
    w.panel('Insulated pod',(0,BASE+.183,1.755),(1.563,.364,1.436),IVORY,PAINT,.021)
    w.panel('Seal',(0,BASE+.365,1.755),(1.566,.013,1.439),DARK,RUBBER,.004)
    w.panel('Anti slip lid',(0,BASE+.393,1.755),(1.583,.05,1.451),BLUE,PAINT,.012)
    for s in [-1,1]:
        w.panel('Ocean belt',(s*.782,BASE+.199,1.755),(.006,.199,1.327),BLUE,PAINT)
        w.panel('Edge strip',(s*.698,BASE+.18,2.478),(.067,.307,.016),STEEL,ZINC,.004)
        if not w.lod:continue
        for x in [.24,.406,.572]:
            w.panel('Lid rib',(x*s,BASE+.42,1.754),(.084,.012,1.281),'256381',PAINT,.004)
        for z in [1.178,2.334]:
            w.panel('Corner clamp',(s*.789,BASE+.278,z),(.036,.238,.086),DARK,IRON,.009)
            w.panel('Toggle',(s*.812,BASE+.289,z),(.021,.152,.048),STEEL,ZINC,.003)
            if w.lod==2:w.rivet((.824*s,BASE+.229,z),.012,(s,0,0),BLACK)
        for j in range(3):
            w.panel('Door hinge',(s*.558,BASE+.087+j*.112,2.484),(.109,.036,.024),STEEL,ZINC,.006)
        w.panel('Warning',(s*.761,BASE+.21,2.478),(.042,.243,.007),YELLOW,STICKER)
        w.stencil('SLIDER PALACE',(s*.787,BASE+.202,1.755),.895,.094,IVORY,turn=s*pi*.5,slot=STICKER)
    w.panel('Service hatch',(0,BASE+.185,2.479),(1.006,.319,.027),DARK,RUBBER,.008)
    w.panel('Cold store',(0,BASE+.185,2.495),(.978,.297,.022),BLUE,PAINT,.006)
    if not w.lod:return
    w.panel('Pull recess',(0,BASE+.288,2.51),(.226,.056,.019),BLACK,RUBBER,.006)
    w.panel('Chrome lever',(0,BASE+.303,2.524),(.21,.019,.018),STEEL,ZINC,.004)
    w.stencil('SLIDER PALACE',(0,BASE+.18,2.511),.859,.093,IVORY,slot=STICKER)
    if w.lod==2:
        w.stencil('KEEP FROZEN',(0,BASE+.081,2.511),.424,.037,'f7bf55',slot=STICKER)
        for s in [-1,1]:
            for i in range(4):
                w.rivet((s*.696,BASE+.068+i*.077,2.489),.01,Z,DARK,ZINC,True)
            w.panel('Red stripe',(s*.783,BASE+.084,1.755),(.007,.016,1.325),RED,STICKER)

def box(w,x,y,z,a,b,c,i,side):
    kraft=['b08659','a98154','c99f69','94704d','be9869'][i%5]
    w.panel('Carton',(x,y+b*.5,z),(a,b,c),kraft,KRAFT,.009)
    if not w.lod:return
    seal='c1985b' if i%2 else 'd4b079'
    w.panel('Seal',(x,y+b,z),(.067,.004,c),seal,STICKER)
    w.panel('Seal',(x,y+b*.769,z+c*.5),(.067,.46*b,.005),seal,STICKER)
    p=x+a*.304
    h=y+b*.513
    face=z+c*.5+.003
    w.panel('Label',(p,h,face),(.119,.094,.003),IVORY,STICKER)
    if side:
        w.panel('Hand hold',(x+side*a*.5,h+.028,z),(.004,.044,.155),DARK,KRAFT,.001)
    if w.lod<2:return
    w.panel('Cut line',(x,y+b+.003,z),(.003,.001,c*.968),GREY,STICKER)
    w.panel('Fold',(x,y+.011,face-.002),(.93*a,.005,.002),'92643b',KRAFT)
    for k in range(12):
        w.panel('Barcode',(p-.046+k*.008,h-.018,face+.002),(.002+.001*(k*i%4),.032,.002),BLACK,STICKER)
    w.panel('Waybill',(p,h+.019,face+.002),(.091,.012,.002),BLUE,STICKER)
    w.stencil('GC',(x-a*.33,h+.041,face),.086,.054,RED,slot=STICKER)
    w.stencil('POST',(x-a*.33,h-.016,face),.101,.033,DARK,slot=STICKER)

def parcels(w):
    rack(w)
    for j in range(3):
        z=1.299+.482*j
        for i in range(3):
            box(w,(i-1)*.509,BASE,z,.504,.366,.469,i+j,i-1)
        # The ends descend around the outside of each row to the bed rail.
        w.panel('Tie down',(0,BASE+.37,z),(1.546,.008,.055),YELLOW,WEBBING,.003)
        for s in [-1,1]:
            w.panel('Webbing',(s*.771,BASE+.185,z),(.01,.372,.055),YELLOW,WEBBING,.002)
            if not w.lod:continue
            w.panel('Tensioner',(s*.776,BASE+.133,z),(.025,.109,.068),DARK,IRON,.005)
            w.panel('Catch',(s*.789,BASE+.14,z),(.017,.074,.036),STEEL,ZINC,.005)
            if w.lod==2:w.rivet((s*.799,BASE+.113,z),.01,(s,0,0),BLACK)

def van(w):
    # Fit between the two wheel wells behind the safety grille. The
    # last tier is staggered so you can see the shelving through the glass.
    for s in [-1,1]:
        w.panel('Stacker runner',(s*.439,.53,1.3),(.103,.063,1.291),DARK,IRON,.005)
    w.panel('Delivery skid',(0,.583,1.3),(1.211,.05,1.302),GREY,IRON,.004)
    for s in [-1,1]:
        for j in range(2):
            z=.987+.629*j
            for layer in range(3 if j or s==1 else 2):
                x=.301*s
                if layer<2:
                    w.panel('Reusable tote',(x,.785+.355*layer,z),(.598,.351,.609),BLUE if layer else RED,TARP,.019)
                    if w.lod:
                        w.panel('Rim',(x,.921+.355*layer,z),(.603,.06,.615),DARK,TARP,.011)
                    continue
                box(w,x,.608+.355*layer,z,.573,.335,.552,j+2,s)
        # Frame an enamel sign inside the rearmost window.
        w.panel('Window insert',(s*.717,1.505,1.542),(.017,.291,.603),IVORY,PAINT,.008)
        if not w.lod:continue
        for j in [-1,1]:
            w.panel('Mount',(s*.705,1.405,1.542+.234*j),(.018,.704,.044),DARK,IRON,.003)
            w.panel('Band',(s*.727,1.505+.118*j,1.542),(.004,.018,.584),RED,STICKER)
        w.stencil('PIZZA BUTT',(s*.73,1.538,1.542),.513,.092,RED,turn=s*pi*.5,slot=STICKER)
        if w.lod==2:
            w.stencil('CATERING',(s*.73,1.441,1.542),.329,.042,DARK,turn=s*pi*.5,slot=STICKER)
            for j in range(4):
                w.panel('Reflector',(s*(.058+j*.149),1.274,1.928),(.112,.034,.011),IVORY,STICKER)
    if w.lod:
        w.panel('Tie down',(0,1.66,1.634),(1.201,.007,.061),YELLOW,WEBBING,.002)
        for s in [-1,1]:
            w.panel('Webbing',(s*.599,1.118,1.634),(.009,1.084,.061),YELLOW,WEBBING,.003)

MODELS.update({'ColdChain':cold,'RushParcels':parcels,'StoreRun':van})
if __name__=='__main__':
    build(sys.argv[1:])
