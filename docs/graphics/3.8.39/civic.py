"""Four-sided copper civic timepiece. All moving pieces share a draw.
The spindle is at local y 2.817. The two hands have separate finish tags.
"""
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from districts import (Panel, X, Y, Z, PAINT, IRON, ZINC, STONE, BRASS,
                       GLASS, LIGHT, BLUE, WEB, RIM, BLACK, RUST, YELLOW,
                       ECRU, OAK, BOLT, MINT, COPPER, MODELS, build)
from math import sin, cos, pi, tau, atan2, hypot

DIAL, HOUR, MINUTE, PATINA, COPING, ENAMEL = range(16,22)
COPPER_BLUE='46877d'
OXIDE='345c5e'
GOLD='d6a45a'
SNOW='ece0c0'
BROWN='774e2e'
BASALT='453831'
MIDNIGHT='161c24'
CENTER=2.817


def numeral(w, angle, text):
    # Blackletter strokes cut in relief. A face-on dial reads XII at
    # north, III at east and a traditional IIII at four o'clock.
    start=len(w.parts)
    widths=[.061 if c=='I' else .161 for c in text]
    x=-.5*sum(widths)
    for c,width in zip(text,widths):
        x+=.5*width
        y=1.258
        if c=='I':
            w.panel('Enamel numeral',(x,y,2.546),(.029,.236,.022),MIDNIGHT,ENAMEL)
        else:
            for i in (-1.,1.):
                w.panel('Roman stroke',(x if c=='X' else x+.031*i,y,2.546),
                        (.028,.26 if c=='X' else .237,.023),MIDNIGHT,ENAMEL,.0,
                        (-.465 if c=='X' else -.247)*i,Z)
        x+=.5*width
    w.move(start,(0,CENTER,0),Z,-angle)


def dial(w):
    # Cast bezel, black enamel chapter ring, milk-glass dial.
    sizes=w.count(16,36,76)
    p=(0,CENTER,0)
    w.lathe('Stone surround',[(2.333,1.984),(2.431,1.984),(2.52,1.878)],
            'd3c09a',COPING,p,Z,sides=sizes)
    w.lathe('Milk glass',[(2.507,1.714),(2.539,1.714)],'fff0c7',DIAL,p,Z,sides=sizes)
    w.lathe('Stepped bronze',[(2.493,1.922),(2.604,1.891),(2.646,1.816),
        (2.648,1.74),(2.619,1.672),(2.515,1.656)],BROWN,BRASS,p,Z,sides=sizes,loop=True)
    if w.lod:
        w.bead('Gold rim',(0,CENTER,2.648),1.824,.029,GOLD,BRASS,Z,sizes,6)
        w.bead('Reeded inner lip',(0,CENTER,2.598),1.67,.022,GOLD,BRASS,Z,sizes,5)
        w.bead('Minute ring',(0,CENTER,2.54),1.461,.014,MIDNIGHT,ENAMEL,Z,sizes,4)
        w.bead('Inner ring',(0,CENTER,2.54),1.055,.009,BROWN,BRASS,Z,sizes,4)
    numbers=['XII','I','II','III','IIII','V','VI','VII','VIII','IX','X','XI']
    for i in range(12):
        angle=i*tau/12
        for j in range(5 if w.lod==2 else 1):
            a=angle+j*tau/60
            r=1.533 if w.lod else 1.391
            w.panel('Index',(sin(a)*r,CENTER+cos(a)*r,2.557),
                    (.027 if j else .065,.088 if j else .205 if w.lod else .344,.021),
                    MIDNIGHT,ENAMEL,.0,-a,Z)
        if w.lod:numeral(w,angle,numbers[i])
        if w.lod==2:
            w.rivet((1.767*sin(angle),CENTER+1.767*cos(angle),2.65),.03,Z,GOLD,BRASS,True)
    for tag,z,length,width in [(HOUR,2.612,.961,.128),(MINUTE,2.681,1.437,.079)]:
        w.panel('Spine',(0,CENTER+length*.35,z),(width*.55,length*1.14,.041),MIDNIGHT,tag,.007)
        # Arrow and counterweight both rotate around the exact spindle.
        for d,ratio in [(1,1.),(-1,.31)]:
            a=length*d*ratio
            points=[(0.,a),(.77*width,.72*a),(0.,.48*a),(-.77*width,.72*a)]
            w.loft('Spear point',[[(x,CENTER+y,z+dz) for x,y in points] for dz in (-.025,.025)],
                   MIDNIGHT,tag,flat=True)
        if w.lod:
            w.bead('Pierced counterweight',(0,CENTER-.29,z),.086,.032,MIDNIGHT,tag,Z,16,4)
            w.panel('Brass inlay',(0,CENTER+.393*length,z+.021),(.013,length*.564,.008),GOLD,tag)
    w.lathe('Spindle',[(2.54,.127),(2.721,.127),(2.763,.099)],MIDNIGHT,ENAMEL,p,Z,sides=w.count(6,12,24))
    w.rivet((0,CENTER,2.764),.081,Z,GOLD,BRASS)


def civic(w):
    w.panel('Limestone drum',(0,2.575,0),(4.704,5.196,4.704),'c0af8e',COPING,.028)
    for y,size,height,c,tag in [(.019,5.43,.31,BASALT,STONE),(.272,5.328,.269,SNOW,COPING),
            (.497,5.475,.181,GOLD,BRASS),(.639,5.187,.154,ECRU,COPING),
            (4.981,5.246,.211,SNOW,COPING),(5.217,5.516,.268,ECRU,COPING),
            (5.432,5.811,.186,OXIDE,PATINA)]:
        w.panel('Stepped cornice',(0,y,0),(size,height,size),c,tag,.015)
    for i in range(4):
        start=len(w.parts)
        dial(w)
        w.panel('Pier',(2.274,2.797,2.274),(.509,4.53,.509),SNOW,COPING,.017)
        for side in (-1,1):
            x=2.219*side
            w.panel('Pilaster',(x,2.74,2.513),(.292,4.521,.163),ECRU,COPING,.022)
            if not w.lod:continue
            for dx in (-.114,0,.114):
                w.panel('Gilded fluting',(x+dx,2.807,2.601),(.038,3.872,.046),
                        GOLD if dx else BROWN,BRASS,.009)
            for h,sgn in [(.921,1),(4.693,-1)]:
                w.panel('Column block',(x,h,2.51),(.462,.341,.316),SNOW,COPING,.017)
                w.panel('Gilded cap',(x,h+.18*sgn,2.531),(.491,.067,.317),GOLD,BRASS,.008)
                w.panel('Opal jewel',(x,h,2.683),(.149,.149,.069),'ffdfa1',LIGHT,.012,pi*.25,Z)
        if w.lod==2:
            for k in range(-8,9):
                w.panel('Dentil',(k*.293,5.114,2.655),(.164,.146,.189),SNOW,COPING,.01)
        w.move(start,axis=Y,angle=i*pi*.5)
    # A concave copper roof with standing seams, a lantern and a spike.
    sections=[(5.489,2.931),(5.739,2.639),(6.785,1.494),(8.08,.789),(8.27,.732)]
    w.loft('Copper hips',[[(r,h,-r),(-r,h,-r),(-r,h,r),(r,h,r)] for h,r in sections],
           COPPER_BLUE,PATINA,flat=True)
    for i in range(4):
        first=len(w.parts)
        for j in range(-3,4) if w.lod else (-3,):
            line=[(r*j/3.,h,r) for h,r in sections]
            for a,b in zip(line,line[1:]):
                w.bar('Rolled seam',a,b,.056 if j==-3 else .02,GOLD if j==-3 else OXIDE,BRASS if j==-3 else PATINA)
        if w.lod:
            w.panel('Lantern mullion',(.452,8.703,.452),(.107,.768,.107),BROWN,BRASS,.009)
            w.panel('Lantern bar',(.0,8.703,.583),(.043,.671,.052),BROWN,BRASS,.007)
        w.move(first,axis=Y,angle=i*pi*.5)
    w.lathe('Lantern sill',[(8.141,.841),(8.35,.961),(8.412,.762)],GOLD,BRASS,sides=12)
    w.lathe('Lamp',[(8.369,.59),(9.012,.59)],'ffce7a',LIGHT,sides=12)
    w.lathe('Lantern cap',[(8.969,.735),(9.068,.852),(9.182,.687),
            (9.378,.376),(9.71,.211),(10.415,.067)],COPPER_BLUE,PATINA,sides=12)
    w.oval('Gilt ball',(0,10.293,0),(.272,.291,.272),GOLD,BRASS,n=w.count(6,12,22))
    w.bar('Lightning finial',(0,10.43,0),(0,10.951,0),.036,GOLD,BRASS)


MODELS['CivicClock']=civic
if __name__=='__main__':
    build(sys.argv[1:])
