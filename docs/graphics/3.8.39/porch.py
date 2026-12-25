"""2875 Breezy Pines. View from above the garden, front entrance open to the hallway."""
import sys
from pathlib import Path
from math import sin,cos,pi
sys.path.insert(0,str(Path(__file__).parent))
from districts import X,Y,Z,PAINT,IRON,WOOD,STONE,LIGHT,BRASS,GLASS,ZINC,MODELS,build
from weather_unit import INK,ROPE,DARK
CREAM='ecd3ad'
TRIM='e7d6ba'
JADE='45867a'
LEAF='385b54'
DYE='206954'
PATINA='8a6743'
COPPER='b27c49'
IVORY='ffeac8'
OAK='8b543a'
LINEN='f2c88c'
TEA='735234'
SLATE='162329'
RED='984134'
GLAZE='28414d'
BRONZE='523422'
FIRE='ffb44e'
LETTER='ffdc8b'

def lantern(w,x):
    n=w.count(6,10,18)
    w.panel('Socket plate',(x,1.827,.123),(.214,.51,.076),BRONZE,BRASS,.024)
    w.bar('Arm',(x,2.016,.133),(x,2.016,.435),.027,COPPER,BRASS)
    w.lathe('Pagoda',[(-.148,.21),(-.121,.213),(-.039,.111),(.001,.057),(.089,.027)],PATINA,BRASS,(x,2.022,.424),sides=8,flat=True)
    w.lathe('Seeded glass',[(0,.099),(.343,.163)],FIRE,LIGHT,(x,1.53,.424),sides=8,flat=True)
    w.lathe('Heel',[(0,.011),(.069,.137),(.108,.138)],BRONZE,BRASS,(x,1.438,.424),sides=8,flat=True)
    if w.lod:
        for k in w.loop(8):
            w.bar('Came',(x+.112*sin(k),1.544,.424+.112*cos(k)),(x+.174*sin(k),1.883,.424+.174*cos(k)),.009,BRONZE,BRASS)
        w.bead('Ring',(x,1.433,.424),.038,.008,COPPER,BRASS,Z,n,6)
        w.bead('Band',(x,1.785,.424),.159,.008,PATINA,BRASS,Y,n,6)
        for h in [1.618,2.039]:
            w.rivet((x,h,.167),.016,Z,COPPER,BRASS)

def sash(w,x):
    w.panel('Frame',(x,1.762,.136),(2.36,2.154,.14),TRIM,WOOD,.009)
    w.panel('Blind',(x,1.748,.203),(2.145,1.978,.055),GLAZE,GLASS)
    for s in [-1,1]:
        w.panel('Shutter',(x+s*1.501,1.76,.142),(.52,2.144,.112),LEAF,WOOD,.011)
        if w.lod:
            for i in range(15):
                w.panel('Slat',(x+s*1.501,.83+.132*i,.21),(.428,.13,.047),DYE,WOOD,0.,-.31,X)
        for j in [-1,1]:
            for k in [-1,1]:
                p=(x+.521*s+.26*j,1.751+.465*k,.23)
                tint=LINEN if j==s else '90523f'
                w.panel('Curtain',p,(.508,.904,.021),tint,GLASS)
        for j in range(0 if s==1 else 1,2):
            w.panel('Muntin',(x+.521*s*j,1.752,.253),(.039,1.964,.049),CREAM,WOOD,.004)
    w.panel('Rail',(x,1.752,.254),(2.156,.068,.059),CREAM,WOOD,.006)
    w.panel('Pediment',(x,2.886,.178),(2.582,.101,.218),CREAM,WOOD,.008)
    w.panel('Stool',(x,.644,.193),(2.578,.121,.328),TRIM,WOOD,.012)

def door(w):
    j=len(w.parts)
    w.panel('Opened inward',(.832,1.244,0),(1.676,2.433,.087),RED,WOOD,.011)
    for s in [-1,1]:
        w.panel('Rail',(.83,1.932,s*.055),(1.425,.952,.067),BRONZE,WOOD,.01)
        for k in range(5):
            w.panel('Pane',(.303+.264*k,1.929,s*.087),(.236,.79,.036),LINEN,GLASS,.009)
        for k in range(3):
            x=.384+k*.448
            w.panel('Raised moulding',(x,.813,s*.061),(.407,1.109,.041),TEA,WOOD,.006)
            w.panel('Chamfer',(x,.813,s*.085),(.358,1.041,.057),'a94229',WOOD,.023)
        w.panel('Kick plate',(.787,.154,s*.061),(1.464,.202,.042),PATINA,BRASS,.007)
        w.panel('Latch',(1.557,1.071,s*.072),(.121,.327,.054),COPPER,BRASS,.017)
        w.lathe('Knob',[(0,.044),(.049,.018),(.07,.061),(.088,.062),(.113,.042),(.12,.003)],COPPER,BRASS,(1.549,1.103,s*.075),(0,0,s),sides=w.count(6,10,24))
    w.move(j,(-.852,.0,.008),Y,1.796)

def front(w):
    # Clear width aligns to the brass saddle in Breezy Pines. The side
    # walls terminate at the exact cut faces used by the overhead view.
    for s in [-1,1]:
        w.panel('Stud wall',(4.486*s,2.231,.0),(7.157,4.49,.137),LEAF,WOOD)
        w.panel('Brick base',(4.487*s,.369,.107),(7.16,.742,.172),TEA,STONE)
        w.panel('Water table',(4.484*s,.722,.109),(7.19,.067,.232),CREAM,WOOD,.005)
        if w.lod:
            for k in range(4):
                for i in range(16):
                    u=.934+.444*i
                    w.panel('Brick',((u+.218)*s,.088+k*.175,.187),(.434,.165,.048),['865541','ba714e','986348','a6614e'][(i+3*k)%4],STONE,.003)
            for k in range(18):
                w.panel('Lap board',(s*4.485,.873+k*.208,.082),(7.148,.217,.043),JADE if k%2 else '488879',WOOD,0.,-.103,X)
        w.panel('Casing',(s*.916,1.298,.118),(.143,2.59,.214),TRIM,WOOD,.011)
        w.panel('Stop',(s*.859,1.281,.211),(.058,2.554,.079),IVORY,WOOD,.006)
        w.panel('Plinth',(s*.946,.237,.123),(.245,.474,.249),CREAM,WOOD,.012)
        for y in [.48,.527,2.351,2.402]:
            w.panel('Bead',(s*.94,y,.154),(.254,.046,.224),IVORY,WOOD,.007)
        lantern(w,1.295*s)
        sash(w,s*3.79)
    door(w)
    w.panel('Frieze',(0,3.519,.0),(1.974,2.016,.147),JADE,WOOD)
    w.panel('Lintel',(0,2.548,.113),(2.25,.186,.31),CREAM,WOOD,.016)
    w.panel('Crown',(0,2.695,.126),(2.366,.117,.389),IVORY,WOOD,.011)
    w.panel('Number tile',(0,2.578,.283),(.584,.188,.073),SLATE,IRON,.013)
    w.stencil('2875',(0,2.577,.324),.443,.121,LETTER,slot=INK)
    # A real head liner through the open door prevents a view of the
    # background above the cutaway walls from pavement height.
    w.panel('Ceiling',(0,3.064,-5.218),(6.247,.169,10.504),CREAM,WOOD)
    for s in [-1,1]:
        w.panel('Vault',(2.528*s,1.998,-5.248),(.129,2.107,10.5),LEAF,WOOD)
    w.panel('Porch soffit',(0,3.203,.462),(16.619,.176,1.132),TRIM,WOOD)
    w.panel('Fascia',(0,3.157,1.027),(16.653,.266,.138),CREAM,WOOD,.012)
    w.panel('Awning',(0,3.462,.49),(16.638,.177,1.386),LEAF,IRON,.009,.233,X)
    if w.lod:
        for i in range(-13,14):
            w.panel('Lookout',(i*.607,3.074,.544),(.081,.104,.93),OAK,WOOD,.007)
            w.panel('Flashing',(i*.607,3.551,.493),(.033,.052,1.377),PATINA,BRASS,.006,.233,X)

MODELS['BreezyPorch']=front
if __name__=='__main__':
    build(sys.argv[1:])
