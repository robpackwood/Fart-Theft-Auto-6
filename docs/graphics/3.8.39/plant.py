"""Rooftop equipment for three Gas City districts. Units are metres."""
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from districts import (Panel, X, Y, Z, PAINT, IRON, ZINC, STONE, BRASS,
                       GLASS, LIGHT, BLUE, WEB, RIM, BLACK, RUST, YELLOW,
                       ECRU, OAK, BOLT, MINT, COPPER, MODELS, build)
from math import sin, cos, pi, tau

CAP='a9afaa'
GALV='768183'
ZINC_WHITE='d6d8cb'
GLAZE='664432'
FAN=11


def mast(w):
    # A ballasted tripod with a parabolic microwave link. Assemble the
    # dish and its focal point on a single pivot before pitching it.
    for i in range(3):
        start=len(w.parts)
        w.panel('Anti-slip roof mat',(.447,.026,.0),(.374,.062,.40),BLACK,IRON,.007)
        w.panel('Ballast',(.452,.121,.0),(.328,.133,.355),'97958d',STONE,.012)
        w.bar('Raking stay',(.007,1.02,0),(.44,.15,0),.031,GALV,ZINC)
        if w.lod:
            w.panel('Foot shoe',(.454,.193,.0),(.158,.027,.211),BLUE,IRON,.004)
            w.bar('Cross member',(.454,.207,.0),(-.242,.207,.374),.019,GALV,ZINC)
            if w.lod==2:
                for j in (-.082,.082):w.rivet((.48,.211,j),.014,Y,RIM,ZINC,True)
        w.move(start,axis=Y,angle=i*tau/3)
    w.bar('Mast',(.0,.0,.0),(.0,1.956,.0),.055,GALV,ZINC)
    w.panel('Receiver case',(0,1.14,-.151),(.289,.41,.19),WEB,IRON,.012)
    w.bar('FM antenna',(0,1.828,0),(.0,2.07,.0),.024,CAP,ZINC)
    w.bar('Obstruction lamp',(0,2.034,0),(.0,2.124,.0),.067,'ff361f',LIGHT)
    start=len(w.parts)
    rings=w.count(3,6,15)
    shape=[(.334*r*r, .782*r) for r in [i/rings for i in range(rings+1)]]
    rear=[(p-.028,r) for p,r in reversed(shape)]
    w.lathe('Pressed reflector',shape+rear,ZINC_WHITE,PAINT,axis=Z,sides=w.count(10,16,44))
    w.bar('LNB',(.0,.0,.431),(.0,.0,.641),.086,BLUE,IRON)
    for k in range(3):
        t=tau*k/3-pi*.5
        w.bar('Horn support',(.742*cos(t),.742*sin(t),.296),
              (.053*cos(t),.053*sin(t),.551),.016,WEB,IRON)
    if w.lod:
        w.bead('Rolled rim',(.0,.0,.326),.783,.017,CAP,ZINC,Z,w.count(8,20,52),5)
        w.bar('Waveguide',(.0,.0,.396),(.0,.0,.475),.101,ECRU,PAINT)
        w.bar('Back hub',(0,0,-.146),(0,0,-.018),.156,BLUE,IRON)
        if w.lod==2:
            for t in w.loop(10):
                path=[(.782*r*cos(t),.782*r*sin(t),.334*r*r-.032) for r in (.18,.36,.54,.76,.992)]
                w.pipe('Pressed rib',path,.014,GALV,ZINC,points=2,n=5)
    w.move(start,(0,1.323,.249),X,-.376)
    if not w.lod:return
    for i in (-1,1):
        w.panel('Pitch trunnion',(i*.109,1.31,.049),(.044,.214,.317),GALV,ZINC,.009)
    w.bar('Clevis pin',(-.16,1.32,.114),(.16,1.32,.114),.043,WEB,IRON)
    w.conduit('Feeder',[(.0,1.16,-.232),(-.109,.77,-.249),(.019,.19,-.074),
                        (.486,.056,-.468),(.723,.057,-.431)],.021,BLACK)
    w.panel('Cable seal',(.748,.049,-.418),(.182,.12,.166),BLUE,IRON,.006)


def stacks(w):
    # The north lights slope 0.28 metres per metre to the east. A shoe
    # sits on one raised seam, sharing a steel truss with two flues.
    for i in (-1,1):
        x=i*.462
        w.panel('Standing seam foot',(x,.408+x*.28,.0),(.13,.062,2.326),WEB,IRON,.009,.273,Z)
        for j in (-1,1):
            w.panel('Support',(x,.587+x*.14,.87*j),(.097,.357-x*.28,.069),GALV,ZINC)
        w.panel('Longeron',(x,.782,0),(.113,.13,2.221),BLUE,IRON,.01)
    w.panel('Safety grating',(.0,.848,0),(1.041,.046,2.249),WEB,IRON,.005)
    for j,z in enumerate([.572,-.572]):
        tall=2.36-.52*j
        axis=(0,.0,z)
        w.lathe('Insulated jacket',[(.39,.241),(.919,.241),(.997,.187),(tall,.187),
                 (tall+.023,.161),(tall-.257,.161)],CAP if j else GALV,ZINC,axis,sides=w.count(8,14,28))
        w.bar('Inside flue',(0,tall-.224,z),(0,tall-.137,z),.159,BLACK,IRON)
        w.lathe('Storm collar',[(.857,.324),(.927,.324),(1.078,.191)],BLUE,IRON,axis,sides=w.count(8,14,26))
        w.lathe('Rain hat',[(tall+.131,.272),(tall+.17,.272),
                (tall+.282,.049),(tall+.285,.0)],WEB if j else GLAZE,IRON,axis,sides=w.count(8,16,28))
        for s in (-1,1):
            w.bar('Hat clip',(s*.183,tall-.066,z),(s*.183,tall+.174,z),.018,GALV,ZINC)
        if not w.lod:continue
        for h in [1.132,tall-.116]:
            w.lathe('Band clamp',[(h,.19),(h+.011,.205),(h+.048,.205),
                (h+.058,.187)],CAP,IRON,axis,sides=w.count(8,12,24))
            if w.lod==2:
                w.panel('Clasp',(.205,h+.029,z),(.022,.055,.063),BLACK,IRON,.003)
                w.rivet((.221,h+.029,z),.014,X,RIM)
        if w.lod==2:
            for i in range(14):
                w.panel('Grip edge',(.0,.874,z+(i-6.5)*.078),(.956,.009,.018),GALV,ZINC)
    if w.lod:
        for i in (-1,1):
            w.bar('Rail post',(-.458,.873,i*.973),(-.458,1.491,i*.973),.023,YELLOW,PAINT)
        w.bar('Handrail',(-.458,1.494,-1.),(-.458,1.494,1.),.029,YELLOW,PAINT)
        w.bar('Knee rail',(-.458,1.176,-.994),(-.458,1.176,.994),.018,YELLOW,PAINT)


def cowl(w):
    # Belt-driven kitchen discharge. The spinning aluminium vanes have
    # their own material ID in the same draw as the static housing.
    w.panel('Roof flashing',(0,.036,0),(1.21,.077,1.175),BLACK,IRON,.009)
    w.panel('Grease curb',(0,.224,0),(1.079,.342,1.054),GALV,ZINC,.009)
    w.panel('Service lip',(0,.396,0),(1.148,.061,1.117),CAP,ZINC,.009)
    w.lathe('Fan housing',[(.39,.462),(.485,.481),(.542,.501),(.573,.482),
            (.573,.444),(.451,.444)],CAP,ZINC,sides=w.count(10,22,48))
    w.bar('Cavity',(.0,.398,.0),(.0,.462,.0),.443,BLACK,IRON)
    w.bar('Hub',(.0,.449,.0),(.0,.651,.0),.114,WEB,IRON)
    for k in range(8):
        start=len(w.parts)
        w.panel('Impeller',(.273,.537,0),(.31,.019,.103),RIM,FAN,.006,.41,X)
        w.move(start,axis=Y,angle=tau*k/8.)
    if not w.lod:return
    for t in w.loop(5):
        x,z=cos(t)*.471,sin(t)*.471
        w.bar('Guard spoke',(.0,.664,.0),(x,.58,z),.011,WEB,IRON)
    for r in [.128,.236,.337,.437]:
        w.bead('Finger guard',(0,.672-.181*r,0),r,.008,WEB,IRON,Y,w.count(8,14,32),4)
    w.panel('Switch',(.294,.239,.563),(.189,.211,.116),YELLOW,PAINT,.014)
    w.panel('Isolator',(.295,.24,.628),(.108,.103,.04),RUST,IRON,.009)
    w.panel('Wet location pad',(.946,.024,-.468),(.305,.052,.292),BLACK,IRON,.006)
    w.panel('Conduit box',(.946,.084,-.468),(.222,.105,.209),GALV,ZINC,.008)
    w.panel('Weather cover',(.946,.142,-.468),(.249,.022,.233),CAP,ZINC,.006)
    if w.lod==2:
        w.bar('Cable gland',(.935,.074,-.394),(.935,.074,-.328),.037,WEB,IRON)
        for i in (-1,1):
            for j in (-1,1):
                w.rivet((i*.51,.424,j*.51),.018,Y,WEB,IRON,True)
                w.rivet((.946+i*.091,.154,-.468+j*.083),.01,Y,WEB,IRON,True)
        for i in range(3):
            z=.414-.308*i
            cx=.862-.034*i if i==0 else .883+.035*(i-1)
            w.panel('Conduit shoe',(cx,.017,z),(.174,.041,.086),WEB,IRON,.004)
            w.conduit('Cable saddle',[(cx-.064,.038,z),(cx-.032,.079,z),(cx+.03,.079,z),
                                       (cx+.056,.038,z)],.011,CAP)
        for i in range(4):
            w.panel('Louvre',(-.157,.156+i*.047,.531),(.568,.019,.033),WEB,IRON,.003,.31,X)
        w.conduit('Power cable',[(.296,.193,.627),(.299,.062,.716),(.782,.049,.628),
                                 (.877,.054,.122),(.935,.071,-.366)],.021,BLACK)


MODELS.update({'MicroLink':mast,'TwinFlue':stacks,'ExtractorFan':cowl})
if __name__=='__main__':
    build(sys.argv[1:])
