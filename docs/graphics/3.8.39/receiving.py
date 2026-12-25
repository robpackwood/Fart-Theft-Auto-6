"""Gas City commercial back lanes, measured in metres. Blender 4.5."""
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from districts import (Panel, X, Y, Z, PAINT, IRON, ZINC, STONE, BRASS,
                       GLASS, LIGHT, BLUE, WEB, RIM, BLACK, RUST, YELLOW,
                       ECRU, OAK, BOLT, MINT, COPPER, MODELS, build)
from math import sin, cos, pi, tau, atan2

BIN=12
RUBBER=13
KRAFT=14
TIMBER=15
GREEN='2e6657'
DARK='153329'
WHEEL='2a2928'
ZINC_GREY='858883'
LID='353632'
CREAM='e0d9bb'
TAPE='ceaa71'


def refuse(w):
    # Standard side pockets on a two-yard front loader. A separate
    # hinge pin carries the two slightly pitched, ribbed polymer lids.
    w.panel('Floor pan',(0,.224,0),(1.664,.086,.905),DARK,BIN,.009)
    w.panel('Enamel body',(0,.647,0),(1.725,.83,.953),GREEN,BIN,.018)
    w.panel('Rolled steel rim',(0,1.036,0),(1.797,.064,1.01),DARK,BIN,.009)
    for i in (-1,1):
        x=i*.443
        w.panel('Split moulded lid',(x,1.104,.0),(.867,.076,1.027),LID,RUBBER,.016,.065,X)
        w.panel('Fork channel top',(i*.929,.761,0),(.219,.037,.91),GREEN,BIN,.006)
        w.panel('Fork channel wall',(i*1.012,.689,0),(.036,.124,.92),DARK,BIN,.004)
        w.panel('Fork channel sole',(i*.929,.618,0),(.208,.029,.926),GREEN,BIN,.006)
        w.panel('Corner trim',(i*.831,.65,.482),(.075,.795,.044),DARK,BIN,.005)
        for j in (-1,1):
            p=(i*.671,.079,j*.312)
            w.bar('Caster tire',(p[0]-.048,p[1],p[2]),(p[0]+.048,p[1],p[2]),.089,WHEEL,RUBBER)
            w.panel('Wheel stem',(p[0],.155,p[2]),(.131,.106,.125),WEB,IRON,.003)
            if w.lod:
                w.panel('Top plate',(p[0],.178,p[2]),(.177,.021,.168),ZINC_GREY,ZINC,.004)
                for side in (-1,1):
                    v=p[0]+side*.059
                    w.panel('Caster fork',(v,.128,p[2]),(.018,.114,.066),ZINC_GREY,ZINC,.004)
                    if w.lod==2:
                        w.rivet((v+side*.009,p[1],p[2]),.021,(side,0,0),RIM,ZINC)
        if not w.lod:continue
        for k in (-2,-1,0,1,2):
            w.panel('Deep rib',(x+.143*k,1.139,-.02),(.076,.073,.891),LID,RUBBER,.03,.065,X)
        w.panel('Reinforcement',(x,.643,.478),(.073,.707,.042),GREEN,BIN,.009)
        w.panel('High visibility patch',(i*.833,.947,.505),(.043,.14,.003),YELLOW,PAINT)
        if w.lod==2:
            w.bar('Hand grip',(x-.116,1.076,.554),(x+.116,1.076,.554),.021,BLACK,RUBBER)
            for j in (-1,1):
                w.panel('Grip boss',(x+j*.128,1.085,.509),(.036,.067,.124),BLACK,RUBBER,.005)
                w.panel('Hinge bracket',(x+j*.329,1.071,-.493),(.078,.169,.093),GREEN,BIN,.008)
                w.panel('Punched brace',(i*.877,.689,j*.427),(.036,.131,.091),GREEN,BIN,.004)
    if not w.lod:return
    w.bar('Lid pivot',(-.895,1.149,-.528),(.895,1.149,-.528),.026,ZINC_GREY,ZINC)
    w.panel('Sanitation badge',(0,.735,.48),(.65,.286,.011),CREAM,PAINT,.002)
    w.panel('City stripe',(0,.808,.49),(.606,.091,.011),DARK,PAINT)
    w.panel('Danger sticker',(-.622,.759,.482),(.204,.263,.008),YELLOW,PAINT)
    w.panel('Caution strip',(-.622,.821,.489),(.185,.068,.008),BLACK,PAINT)
    if w.lod==2:
        w.stencil('GAS CITY',(0,.807,.498),.513,.062,CREAM,slot=PAINT)
        w.stencil('SANITATION',(0,.694,.494),.539,.075,DARK,slot=PAINT)
        w.stencil('KEEP OUT',(-.622,.822,.496),.158,.037,CREAM,slot=PAINT)
        for j in range(5):
            w.panel('Regulations',(-.623,.748-j*.021,.488),(.152 if j<4 else .097,.01,.003),BLACK,PAINT)
        w.panel('Asset tag',(.655,.544,.479),(.173,.079,.004),ECRU,PAINT)
        for j in range(18):
            w.panel('Barcode',(.584+j*.0083,.549,.483),(.001+j%4*.0014,.051,.002),BLACK,PAINT)
        for x in [-.677,-.138,.684]:
            w.panel('Scraped paint',(x,.269,.478),(.159,.007,.003),RUST,IRON,.0,-.04,Z)

def freight(w):
    # An exchange pallet with the forklift tunnels and crossed top
    # slats left open. The gaps matter when it sits in flat street light.
    for i in (-1,0,1):
        x=i*.567
        w.panel('Runner',(x,.006,0),(.131,.033,.947),OAK,TIMBER,.003)
        for j in (-1,0,1):
            w.panel('Pallet block',(x,.068,j*.401),(.128,.091,.142),OAK,TIMBER,.005)
        w.panel('Stringer',(x,.124,0),(.13,.029,.946),'af8054',TIMBER,.003)
    for i in range(7):
        z=(i-3)*.14
        w.panel('Deck board',(0,.153,z),(1.3,.033,.125),'bd9159' if i%2==0 else '9a6e47',TIMBER,.004)
        if w.lod==2 and i in [0,6]:
            for x in (-.567,0,.567):w.rivet((x,.168,z),.012,Y,WEB,ZINC)
    for layer in range(3):
        for i in (-1,0,1):
            if layer==2 and i<1:continue
            for face in (-1,1):
                x=i*.408+layer*.005
                z=face*.215+(.012 if i==1 else -.015)
                y=.333+layer*.322
                shade=['b3885a','ad8457','c19765','926746'][(i+layer+face)%4]
                if layer==1 and face<0:shade='70846f'
                w.panel('Produce carton',(x,y,z),(.399,.319,.421),shade,KRAFT,.008)
                if not w.lod:continue
                w.panel('Face tape',(x+.017,y+.079,z+face*.211),(.063,.157,.003),TAPE,PAINT)
                if layer==2 or (layer==1 and i<1):
                    w.panel('Kraft seal',(x+.017,y+.16,z),(.063,.003,.421),TAPE,PAINT)
                if i==1:
                    w.panel('Punched handle',(x+.2,y+.023,z),(.004,.049,.165),WEB,RUBBER,.002)
                if face==1:
                    w.panel('Label',(x-.114,y-.023,z+.211),(.132,.119,.004),CREAM,PAINT)
                    if w.lod==2:
                        y0=y-.06
                        for k in range(7):
                            w.panel('Consignment code',(x-.167+.017*k,y0,z+.216),(.004*(1+k%3),.036,.003),BLACK,PAINT)
                        w.panel('Ink',(x-.114,y+.016,z+.216),(.101,.014,.003),DARK,PAINT)
                        for p in [.121,.151]:
                            w.panel('This end up',(x+p,y+.069,z+.215),(.008,.061,.003),GLAZE,PAINT)
                            w.panel('Arrow',(x+p,y+.098,z+.215),(.019,.019,.003),GLAZE,PAINT,.0,.785,Z)
    for x in (-.491,.084):
        for z in (-.456,.432):
            w.panel('Packing band',(x,.456,z),(.024,.721,.009),'415540',PAINT)
        w.panel('Packing band',(x,.817,-.012),(.024,.008,.896),'415540',PAINT)
    if w.lod==2:
        for j in range(2):w.stencil('GC-6',(.622,.355+.319*j,.217),.197,.056,DARK,slot=PAINT,turn=pi*.5)


def door(w):
    # Mounted on the shifting alley plinth. The 4.39 metre shutter,
    # service door and alarm fittings stay visible behind the rubber seal.
    center=-.82
    w.panel('Overhang',(center,2.907,.595),(4.984,.085,1.118),WEB,IRON,.014)
    w.panel('Capping',(center,2.941,.597),(5.006,.057,1.141),ZINC_GREY,ZINC,.009)
    for i in (-1,1):
        x=center+2.325*i
        w.panel('Loading guide',(x,1.517,.212),(.228,2.269,.177),BLACK,RUBBER,.025)
        w.panel('Reflective edge',(x-.086*i,1.517,.302),(.031,2.241,.012),YELLOW,PAINT)
        w.panel('Dock bumper',(x,.439,.298),(.228,.762,.329),WHEEL,RUBBER,.022)
        w.panel('Wheel guard',(x,.411,.475),(.129,.533,.026),BLACK,RUBBER,.006)
        if w.lod:
            w.panel('End rib',(x,2.764,.703),(.056,.188,.853),BLUE,IRON,.005)
            w.brace((x,2.221,.223),(x,2.689,1.062),.082,.065,GALV)
            for k in range(6):
                w.panel('Dock rib',(x,k*.114+.141,.493),(.177,.052,.018),LID,RUBBER,.006)
            for k in range(3):
                w.panel('Marker',(x,1.117+.441*k,.31),(.114,.189,.008),CREAM,PAINT)
            if w.lod==2:
                for j in range(7):
                    w.panel('Stitch overlap',(x,1.07+j*.205,.303),(.177,.012,.005),WEB,RUBBER)
                for y in [.157,.68]:
                    for d in (-1,1):
                        w.rivet((x+d*.091,y,.472),.016,Z,GALV,ZINC)
    w.panel('Type plaque',(.561,2.671,.356),(.85,.197,.044),YELLOW,PAINT,.004)
    if not w.lod:return
    w.panel('Black fascia',(center,2.834,1.161),(4.99,.146,.051),WEB,IRON,.009)
    w.panel('Safety strip',(center,2.821,1.19),(4.92,.052,.014),YELLOW,PAINT)
    for j in (-1,1):w.lantern(center+1.069*j,2.816,.762)
    # Metering, manual chain and intercom.
    w.panel('Reader',(1.625,1.163,.37),(.146,.265,.149),RIM,ZINC,.016)
    w.panel('Speaker',(1.625,1.191,.448),(.106,.143,.014),WEB,RUBBER)
    w.conduit('Cable',[(1.624,1.3,.319),(1.78,1.471,.245),(1.824,2.549,.153),
                       (1.511,2.816,.148)],.018,WEB)
    if w.lod==2:
        w.stencil('RECEIVING',(.561,2.671,.384),.734,.125,BLACK,slot=PAINT)
        for k in range(14):
            x=-3.122+k*.354
            w.panel('Chequer',(x,2.82,1.199),(.163,.065,.002),BLACK,IRON,.0,-.333,Z)
        for k in range(5):
            w.panel('Intercom',(1.625,1.139+.024*k,.458),(.086,.009,.005),ZINC_GREY,ZINC)
        w.rivet((1.625,1.079,.452),.02,Z,YELLOW,PAINT)
        for j in (-1,1):
            w.bar('Release chain',(-2.773+j*.04,.92,.127),(-2.773+j*.04,2.689,.129),.006,GALV,ZINC)
        w.bead('Pull handle',(-2.773,.898,.129),.044,.009,YELLOW,PAINT,Z,16,5)


GALV=ZINC_GREY
GLAZE='563120'
MODELS.update({'RefuseSkip':refuse,'ShippingPallet':freight,'DockSeal':door})
if __name__=='__main__':
    build(sys.argv[1:])
