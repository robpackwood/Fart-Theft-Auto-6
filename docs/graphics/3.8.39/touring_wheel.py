"""Close steering wheel. Local +Z faces the driver. Preserve both grip radii."""
from pathlib import Path
from math import cos, sin, pi, tau, copysign
import sys
sys.path.insert(0, str(Path(__file__).parent))
from districts import Panel, MODELS, Z, X, build

HIDE, PAD, ALLOY, PIANO, BADGE, LEGEND, STITCH = range(1, 8)
MATT = '242832'
SPOKE = '171a23'
BEZEL = '8d969f'
BLUE = '306bb1'


def wrap(a, b, lift=0):
    r = .015 + lift
    return ((.150 + r*cos(b))*cos(a), (.138 + r*cos(b))*sin(a), (r+.001)*sin(b))


def rounded(v):
    return copysign(abs(v)**.65, v)


def wheel(w):
    n, m = w.count(40,64,116), w.count(6,10,16)
    w.loft('Nappa rim', [[wrap(a,b) for b in w.loop(m)] for a in w.loop(n)], MATT, HIDE, True)
    w.loft('Straight ahead insert', [[wrap(pi/2+t,b,.00052) for b in w.loop(m)]
             for t in (-.024,.024)], BLUE, BADGE)
    if w.lod:
        for a in (-.64,.73,pi-.73,pi+.64):
            w.tube('Leather join',[wrap(a,b,.00013) for b in w.loop(m)],.00064,
                   '12141c',PIANO,True,n=4,ref=(0,1,0))
    if w.lod==2:
        # Cross-stitch locks over the inner fold of the leather.
        for i in range(176):
            a=tau*i/176
            if min(abs(sin(a)+.44),abs(sin(a)+.95))<.08:
                continue
            w.tube('Saddle stitch',[wrap(a-.011,2.28,.00009),wrap(a,2.43,.00027),
                   wrap(a+.011,2.58,.00009)],.00045,'7397ba',STITCH,n=4)
    # Negative rake on the spokes keeps both instrument centres visible.
    for s in (-1,1):
        def rail(label, points, radii, color, slot):
            rings=[]
            for (x,y,z),(h,d) in zip(points,radii):
                rings.append([(s*x,y+h*rounded(cos(t)),z+d*rounded(sin(t)))
                              for t in w.loop(w.count(6,8,16))])
            w.loft(label,rings,color,slot)
        rail('Lower swept spoke',[(.024,-.027,-.006),(.051,-.041,0),(.089,-.059,.002),
              (.118,-.065,.0),(.136,-.06,-.002)],[(.028,.019),(.026,.018),(.023,.015),
              (.019,.013),(.017,.012)],MATT,PAD)
        if w.lod:
            rail('Chamfered lower lip',[(.032,-.053,.01),(.057,-.061,.012),
                  (.087,-.077,.011),(.113,-.079,.009),(.134,-.071,.008)],
                  [(.003,.002),(.0035,.003),(.003,.0027),(.0025,.002),(.002,.002)],BEZEL,ALLOY)
        rail('Fork',[(.012,-.054,.0),(.026,-.078,.0),(.045,-.116,0),(.045,-.133,0)],
             [(.009,.011),(.009,.009),(.007,.007),(.006,.006)],SPOKE,PAD)
        if w.lod:
            w.pipe('Polished fork edge',[(s*.013,-.053,.01),(s*.027,-.08,.009),
                  (s*.045,-.116,.006),(s*.045,-.129,.006)],.0021,BEZEL,ALLOY,n=5)
            start=len(w.parts)
            w.plate('Button surround',(s*.087,-.052,.0157),(.057,.031,.006),
                    '141820',PIANO,.0028,segments=2)
            if w.lod==2:
                for i in (-1,0,1):
                    x=s*(.087+.017*i)
                    w.panel('Switch',(x,-.052,.0191),(.0155,.025,.004),'303543',PAD,.0015)
                    if i==0:
                        w.flange('Scroll cap',(x,-.052,.021),.005,.006,'6e7682',ALLOY,Z,14)
                        w.flange('Rubber inset',(x,-.052,.0237),.001,.005,'111926',PIANO,Z,12)
                    else:
                        w.panel('Minus',(x,-.052,.0215),(.0075,.0012,.00065),'dce7f3',LEGEND)
                        if i==1:
                            w.panel('Plus',(x,-.052,.0215),(.0012,.0076,.00066),'dce7f3',LEGEND)
            w.move(start,axis=Z,angle=-s*.295,pivot=(s*.087,-.052,.016))
    w.lathe('Column boss',[(-.041,.028),(-.029,.036),(.0,.035)],SPOKE,PIANO,axis=Z,sides=w.count(10,20,26))
    # Sculpted horn pad with a slightly recessed badge.
    rows=[]
    for z,rx,ry in [(-.022,.037,.028),(-.005,.058,.043),(.017,.056,.043),
                    (.021,.053,.041),(.025,.048,.037),(.028,.023,.019),(.0285,.013,.012)]:
        rows.append([(rx*rounded(cos(a))*(1.+.134*sin(a)),ry*rounded(sin(a))-.017,z)
                     for a in w.loop(w.count(12,20,40))])
    w.loft('Horn cover',rows,'292d36',PAD)
    w.flange('Emblem backing',(0,-.013,.029),.0019,.016,BEZEL,ALLOY,Z)
    w.flange('Blue enamel',(0,-.013,.030),.0018,.0145,'164272',BADGE,Z)
    if w.lod:
        w.bead('Badge rim',(0,-.013,.0304),.0153,.00098,'b3c3d3',ALLOY,Z)
        pts=[(.007*cos(a),-.013+.007*sin(a),.0314) for a in [(.21+1.58*i/20)*pi for i in range(21)]]
        pts.extend([(.008,-.013,.0314),(.001,-.013,.0314)])
        w.tube('Gas City monogram',pts,.00131,'c3ced1',ALLOY,n=6)
        for s in [-1,1]:
            for i in range(3):
                w.panel('Wing',(s*.024,-.010-i*.003,.028),(.013-.003*i,.0014,.0013),BEZEL,ALLOY)
        w.pipe('Horn seam',[(x,-.043+.122*abs(x),.025) for x in [-.038,-.026,0,.026,.038]],
               .00076,'11141c',PIANO,n=4)


MODELS['TouringWheel']=wheel
if __name__=='__main__':
    build(sys.argv[1:])
