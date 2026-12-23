"""The horn is a brass instrument. Origin at the turret's slewing ring."""
from math import sin, cos, pi, tau
import sys
from metalwork import (
    Machine, X, Y, Z, COAT, DARK, BARE, RUBBER, BRASS, CHROME, PAPER, AMBER,
    FABRIC, LENS, GAUGE, SEA, AQUA, SHADE, DEEP, STRIPE, OCHRE, CREAM, IRON,
    STEEL, RIM, GILT, GOLD, SOOT, BLACK, TIRE
)
from sculpt import mix, rgb, smooth


def housing(w):
    sides=w.count(16,36,64)
    w.lathe('Rotary mount',[(-.091,1.031),(.025,1.114),(.076,1.114),(.12,1.058),
            (.129,.986)],IRON,DARK,sides=sides)
    w.lathe('Gear cover',[(.058,1.108),(.082,1.122),(.136,1.109),(.142,1.077)],
            OCHRE,BRASS,sides=sides)
    w.lathe('Sand cast turret',[(.137,1.009),(.205,1.067),(.307,1.057),(.662,.931),
            (.731,.861),(.781,.739),(.801,.551)],SEA,COAT,sides=sides)
    w.bead('Shoulder weld',(0,.224,0),1.054,.018,AQUA,COAT,n=sides,m=w.count(4,6,9))
    if w.lod:
        for a in w.loop(26):
            w.rivet((1.069*sin(a),.139,1.069*cos(a)),.028,Y,STEEL)
    w.lathe('Riser',[(.762,.628),(.827,.649),(.889,.577),(.898,.473)],DEEP,DARK,sides=sides)
    w.flange('Upper hatch',(0,.954,0),.131,.57,SHADE,COAT,Y,n=sides)
    w.flange('Safety band',(0,1.021,0),.072,.608,STRIPE,COAT,Y,n=sides)
    w.flange('Hatch seal',(0,1.069,0),.054,.604,TIRE,DARK,Y,n=sides)
    w.lathe('Roof',[(1.094,.586),(1.144,.601),(1.19,.473),(1.202,.363)],SEA,COAT,sides=sides)
    if w.lod:
        for a in w.loop(14):
            w.rivet((.407*sin(a),1.201,.407*cos(a)),.02,Y,STEEL)
        w.pipe('Hatch handle',[(x,y,.11) for x,y in [(-.156,1.18),(-.156,1.282),
               (-.108,1.297),(.113,1.297),(.156,1.282),(.156,1.18)]],.022,RIM,CHROME,n=10)
        for s in (-1,1):
            w.plate('Periscope',(s*.213,1.19,-.323),(.213,.154,.164),SHADE,COAT,.029)
            w.plate('Periscope glass',(s*.213,1.213,-.408),(.153,.079,.022),'335555',LENS,.004)
            w.flange('Hatch hinge',(s*.22,1.11,.53),.292,.051,STEEL,BARE,X,n=14)
            w.plate('Hinge plate',(s*.22,1.142,.474),(.216,.056,.129),SHADE,COAT,.014)
    # Ring number on each shoulder. Face the chase camera with the pressure dial.
    for s in (-1,1):
        w.flange('Roundel rim',(s*.975,.58,.042),.111,.195,GILT,BRASS,X,n=sides)
        w.flange('Number plate',(s*1.042,.58,.042),.036,.169,DEEP,COAT,X,n=sides)
        if w.lod:
            w.stencil('01',(s*1.064,.58,.042),.187,.183,CREAM,s*pi/2)
            for i in range(3):
                w.plate('Winglet',(s*.895,.497+i*.062,.362+i*.028),(.117,.041,.294+i*.062),
                        STRIPE,COAT,.014,-s*.319,Y)
    w.flange('Manometer body',(0,.485,1.004),.255,.339,IRON,DARK,Z,n=sides)
    w.flange('Manometer rim',(0,.485,1.124),.061,.319,GILT,BRASS,Z,n=sides)
    w.flange('Manometer gasket',(0,.485,1.159),.018,.286,SOOT,RUBBER,Z,n=sides)
    w.flange('Manometer face',(0,.485,1.176),.015,.26,CREAM,PAPER,Z,n=sides)
    for i in range(11):
        a=-1.89+i*.378
        w.plate('Pressure scale',(.212*sin(a),.485+.212*cos(a),1.187),(.015,.049 if i%2==0 else .033,.006),
                ('25434a' if i<8 else 'cd2919'),PAPER,0,-a,Z)
    w.plate('Indicator',(0,.577,1.2),(.021,.226,.017),'bc1511',GAUGE)
    w.flange('Dial pivot',(0,.485,1.226),.044,.047,IRON,DARK,Z,n=14)
    if w.lod:
        w.stencil('PSI',(0,.381,1.191),.124,.048,DEEP)


def horn(w):
    axis=(0,0,-1)
    p=(0,.638,-.678)
    sides=w.count(24,48,88)
    w.lathe('Horn socket',[(0,.329),(.172,.39),(.36,.39),(.457,.358),(.48,.336)],
            SHADE,COAT,p,axis,sides=sides)
    w.lathe('Shock boot',[(.468+.052*i,.282+(.038 if i%2==0 else -.017)) for i in range(8)],
            TIRE,RUBBER,p,axis,sides=sides)
    for t in (.461,.837):
        w.flange('Ferrule',(0,.638,-.678-t),.065,.337,RIM,CHROME,Z,n=sides)
    if w.lod:
        for a in w.loop(12):
            w.rivet((.326*cos(a),.638+.326*sin(a),-1.063),.032,axis)
    # Separate seamless inner and outer profiles. Darken the throat by depth.
    sections = [(.77,.225),(.821,.269),(.944,.266),(.961,.247),(1.027,.212),(1.454,.196),
                (1.663,.191),(1.771,.197),(1.877,.213),(1.984,.237),(2.031,.255),(2.12,.301),
                (2.193,.369),(2.263,.452),(2.318,.542),(2.362,.657),(2.378,.729),
                (2.409,.711),(2.391,.625),(2.336,.498),(2.274,.395),(2.195,.304),
                (2.098,.237),(2.014,.193),(1.917,.161),(1.821,.147),(1.435,.132),(.798,.112)]
    def spun(at):
        x,y,z=at
        dist=(x*x+(y-.638)**2)**.5
        depth=-z-.678
        amount=smooth(.13,.25,dist)*.35+.65*smooth(1.4,2.05,depth)
        if depth<1.83 and dist>.169:
            amount=.96
        return mix(rgb('41230e'),rgb('ffbf55'),amount)
    w.lathe('Flared bell',sections,GOLD,BRASS,p,axis,sides=sides,shade=spun)
    for a,rad,thick in [(1.031,.221,.017),(1.653,.201,.023),(1.89,.229,.018),(2.372,.71,.034)]:
        w.bead('Rolled brass',(0,.638,-.678-a),rad,thick,GOLD,BRASS,axis,n=sides,m=w.count(5,8,12))
    w.flange('Horn throat',(0,.638,-2.23),.031,.145,'291908',RUBBER,Z,n=sides)
    w.flange('Horn base',(0,.636,-1.76),.092,.237,GILT,BRASS,Z,n=sides)
    # Three valve spools move independently on a short stroke when honking.
    for i in range(3):
        z=-1.751-i*.231
        x=.239
        w.flange('Valve tube',(x,.67,z),.583,.084,GOLD,BRASS,Y,n=w.count(8,14,22))
        w.flange('Piston',(x,1.,z),.145,.04,RIM,CHROME,Y,n=w.count(6,12,18))
        w.flange('Ivory key',(x,1.089,z),.062,.086,CREAM,14+i,Y,n=w.count(8,15,22))
        for y in (.392,.939):
            w.flange('Valve collar',(x,y,z),.05,.099,GILT,BRASS,Y,n=w.count(8,15,22))
    for j in (0,1):
        x=-.285-.124*j
        guide=[(-.086,.697,-1.626-j*.169),(x,.694,-1.625-j*.17),(x-.064,.595,-1.77-j*.161),
               (x-.062,.572,-2.102-j*.132),(x,.563,-2.274-j*.126),(-.095,.549,-2.29-j*.122)]
        w.pipe('Tuning slide',guide,.049,GOLD,BRASS,n=w.count(6,10,16),ref=Y)
        for z in (-1.9,-2.087):
            w.flange('Slide ferrule',(x-.062,.58,z),.038,.061,RIM,CHROME,Z,n=w.count(6,10,16))
    w.pipe('Valve return',[(.244,.49,-1.727),(.416,.465,-1.777),(.466,.451,-1.884),
           (.461,.451,-2.151),(.396,.502,-2.244),(.231,.508,-2.227)],.046,GILT,BRASS,n=w.count(6,10,16),ref=Y)


def pennant(w):
    # A single attachment point on the engine deck. Both faces share the same
    # rest X so the wind bend keeps the embroidery attached to the fabric.
    w.flange('Mast foot',(0,.08,0),.192,.072,STEEL,BARE,Y,n=14)
    w.lathe('Whip aerial',[(.111,.03),(.254,.027),(1.61,.014)],SOOT,DARK,sides=w.count(6,10,14))
    for k in range(w.count(2,5,8)):
        w.bead('Spring',(0,.164+.021*k,0),.035,.008,RIM,BARE,Y,n=10,m=4)
    w.oval('Finial',(0,1.631,0),(.033,.041,.033),GOLD,BRASS,n=w.count(6,10,14))
    width=.695
    rows=[]
    for i in range(w.count(6,14,34)+1):
        t=i/w.count(6,14,34)
        inset=.012*t+.082*t**7
        y0,y1=1.127+inset,1.578-.022*t
        x=-width*t
        rows.append([(x,y0,-.008),(x,y0,.008),(x,y1,.008),(x,y1,-.008)])
    w.loft('Lime signal pennant',rows,'ddec34',FABRIC,flat=True)
    if w.lod:
        for s in (-1,1):
            w.stencil('97.3',(-.312,1.365,s*.019),.396,.161,DEEP,0 if s==1 else pi,slot=FABRIC)
            for y in (1.193,1.497):
                w.bead('Eyelet',(-.045,y,s*.011),.016,.005,IRON,FABRIC,Z,n=10,m=4)


TOOT={'Sousaphone':(housing,horn),'PierFlag':(pennant,)}
if __name__=='__main__':
    for key in sys.argv[1:] or TOOT:
        for lod in range(3):
            w=Machine(key,lod)
            for job in TOOT[key]:
                job(w)
            w.exports(.137,.48)
