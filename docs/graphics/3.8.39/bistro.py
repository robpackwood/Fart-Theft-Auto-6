"""Outdoor two-seater. +X runs along the window, +Z faces the street."""
from math import pi, cos, sin
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from districts import Panel, PAINT, IRON, ZINC, BRASS, WOOD, STONE, GLASS, X,Y,Z, MODELS, build

GREEN='204041'
PATINA='48645b'
COPPER='c89150'
BLACK='191d22'
BONE='e4d5b9'
OAK=['b27742','94512e','a46432','895732','ad723c']

def chair(w):
    # The sitter looks in the +X direction. Leave room for the back
    # of a heavy coat and for two feet below the forward edge.
    n=w.count(4,7,11)
    for side in [-1,1]:
        for half in [-1,1]:
            toe=(.218*half,.0,.222*side)
            w.tube('Raked leg',[toe,(.166*half,.24,.169*side),(.157*half,.465,.16*side)],
                   [.012,.014,.017],GREEN,PAINT,n=n)
            if w.lod:
                w.lathe('Foot',[(.0,.016),(.009,.016),(.027,.013)],BLACK,PAINT,toe,sides=n)
                w.lathe('Ferrule',[(.026,.014),(.033,.014)],COPPER,BRASS,(toe[0]*.974,0,toe[2]*.973),sides=n)
        if w.lod:
            w.tube('Stretcher',[(-.183,.178,.182*side),(-.08,.203,.184*side),
                  (.08,.203,.184*side),(.183,.178,.182*side)],.009,PATINA,PAINT,n=n)
    w.lathe('Rolled edge',[(.446,.192),(.457,.222),(.467,.224),(.477,.22)],GREEN,PAINT,sides=w.count(10,20,32))
    if w.lod:
        w.bead('Braid',(0,.465,0),.224,.003,COPPER,BRASS,n=32,m=5)
        for i in range(-3,4):
            r=.061*i
            length=2*(.222**2-r*r)**.5
            w.plate('Ash stave',(r,.487,0),(.058,.025,length),OAK[(i+3)%5],WOOD,.005,segments=2)
            if w.lod==2:
                for s in (1,-1):
                    w.oval('Dowel',(r,.499,s*length*.425),(.004,.0015,.004),COPPER,BRASS,n=7)
    else:
        w.lathe('Ash',[(.476,.223),(.5,.22)],OAK[0],WOOD,sides=10)
    # One bent tube runs between both sides of the seat.
    guide=[(-.09,.45,-.186),(-.136,.73,-.231),(-.158,.826,-.232)]
    count=w.count(5,11,18)
    guide+=[(-.166-.066*sin(pi*i/count),.872+.039*sin(pi*i/count),
             -.212*cos(pi*i/count)) for i in range(count+1)]
    guide+=[(x,y,-z) for x,y,z in reversed(guide[:3])]
    w.tube('Bent rail',guide,.016,GREEN,PAINT,n=n)
    for k in range(2):
        rows=[]
        for j in range(count+1):
            t=2*j/count-1
            x=-.223+.092*t*t+.013*k
            top=.875-.034*t*t-.107*k
            rows.append([(x+d,top+h,t*.226) for h,d in [(0,0),(-.086,.019),(-.085,.033),(.0,.014)]])
        w.loft('Curved back',rows,OAK[k*2],WOOD)
        if w.lod:
            for s in [-1,1]:
                w.oval('Escutcheon',(-.13+.016*k,.79-.103*k,.207*s),
                       (.011,.009,.009),COPPER,BRASS,n=n)
    if w.lod==2:
        for s in [-1,1]:
            w.tube('Brace',[(-.14,.65,.214*s),(-.09,.575,.213*s),(.0,.527,.217*s),(.03,.463,.221*s)],
                   .009,GREEN,PAINT,n=7)

def bistro(w):
    for side in [-1,1]:
        base=len(w.parts)
        chair(w)
        w.move(base,(.612*side,0,0),Y,-.133 if side<0 else pi+.133)
    n=w.count(12,23,40)
    w.lathe('Bolted foot',[(0,.129),(.018,.13),(.027,.108),(.04,.081),(.118,.051)],GREEN,IRON,sides=n)
    w.lathe('Spindle',[(.082,.042),(.161,.041),(.283,.031),(.578,.028),(.648,.044),(.69,.05),
                       (.72,.176),(.733,.182)],GREEN,PAINT,sides=n)
    if w.lod:
        for h,r in [(.056,.074),(.115,.05),(.171,.043),(.645,.043),(.691,.051)]:
            w.bead('Brass collar',(0,h,0),r,.006,COPPER,BRASS,n=n,m=5)
        for i in range(4):
            w.lathe('Stud',[(.019,.01),(.027,.009)],'899397',ZINC,
                    (.115*cos(i*pi/2),0,.115*sin(i*pi/2)),sides=6)
    w.lathe('Terrazzo',[(.729,.278),(.733,.288),(.771,.288),(.778,.281)],BONE,STONE,sides=n)
    w.lathe('Edge band',[(.731,.29),(.761,.29),(.764,.289)],GREEN,PAINT,sides=n)
    if w.lod:
        w.bead('Brass trim',(0,.759,0),.289,.0028,COPPER,BRASS,n=n,m=5)
        # Caddy with folded towels and two cut-glass shakers at the window.
        w.plate('Tray',(0,.787,-.2),(.212,.018,.085),GREEN,PAINT,.006)
        w.plate('Napkins',(0,.847,-.2),(.101,.11,.049),'eee3cf',WOOD,.006)
        w.plate('Holder',(0,.831,-.2),(.109,.08,.056),PATINA,PAINT,.004)
        for side in [-1,1]:
            p=(side*.079,.796,-.2)
            w.lathe('Shaker',[(0,.019),(.012,.021),(.067,.015),(.074,.014)],
                    '655041' if side<0 else 'ded8ce',GLASS,p,sides=8)
            w.lathe('Cap',[(.069,.017),(.082,.017),(.086,.014)],'d5c7ad',ZINC,p,sides=n//2)
        if w.lod==2:
            for k in range(6):
                w.plate('Fold',(.001,.9+.003*cos(3.5*k),-.222+.0085*k),(.104,.009,.006),
                        'fcf4d7' if k%2 else BONE,WOOD,.001)
            for z in [-.224,-.176]:
                w.tube('Guard',[(-.104,.791,z),(-.104,.822,z),(.104,.822,z),(.104,.791,z)],
                       .002,COPPER,BRASS,n=6)

MODELS['PavementBistro']=bistro
if __name__=='__main__':
    build(sys.argv[1:] or ['PavementBistro'])
