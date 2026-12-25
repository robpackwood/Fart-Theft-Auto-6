"""Mechanical penthouses, Blender 4.5. Y is up in the game."""
from math import pi
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
from districts import (Panel, X, Y, Z, PAINT, IRON, ZINC, STONE, BRASS, GLASS, LIGHT,
                       BLUE, WEB, RIM, BLACK, COPPER, MODELS, build)

BANDS, TIER, MAST, SCREEN = (11,12,13,14)
FELT='393f46'
ALLOY='948876'
BRONZE='a37344'
SAND='d2bb97'
SLATE='46545c'
STEEL='788287'
GRATE='242f35'


def channel(w,y,width,depth,offset=.0):
    # Hem of the folded bronze cove, with an open slot for the prismatic lens.
    for s in (-1,1):
        w.panel('Channel return',(offset,y+s*.117,depth),(width,.037,.092),BRONZE,BRASS,.008)
    if w.lod==2:
        for x in (-.391,-.195,0.,.195,.391):
            w.panel('Lens clip',(offset+x*width,y,depth+.015),(.024,.205,.024),ALLOY,ZINC,.004)


def louvers(w,width,y,depth,height,n,offset=.0):
    w.panel('Air screen',(offset,y,depth),(width,height,.093),GRATE,SCREEN,.009)
    if w.lod<2:return
    for k in range(n):
        at=y+(k-.5*(n-1))*height/n
        w.panel('Louvre',(offset,at,depth+.092),(width,.037,.139),
                SLATE,ZINC,.0,.398,X)
    for s in (-1,1):
        w.panel('Side flashing',(offset+s*width*.49,y,depth+.093),
                (.044,height+.063,.174),ALLOY,ZINC,.007)


def plant(w):
    # A five metre unit. The existing slab, equipment and the antenna
    # sit above the housing. Projecting ribs interrupt the aluminium grilles.
    w.panel('Service floor',(0,2.09,0),(4.971,4.198,4.971),FELT,IRON,.023)
    w.panel('Plinth',(0,.211,0),(5.184,.379,5.184),SLATE,STONE,.024)
    w.panel('Coping',(0,4.038,0),(5.112,.097,5.112),ALLOY,ZINC,.015)
    for i in range(4):
        start=len(w.parts)
        w.panel('Pale corner',(2.404,2.197,2.404),(.398,4.37,.398),SAND,STONE,.04)
        w.panel('Marquee',(0,2.112,2.503),(4.474,3.858,.117),BLUE,BANDS,.018)
        for x in (-.92,.92):
            w.panel('Copper blade',(x,2.168,2.617),(.142,3.989,.246),BRONZE,BRASS,.018)
            if w.lod:
                w.panel('Flute',(x,2.184,2.738),(.055,3.796,.037),ALLOY,ZINC,.007)
        if w.lod:
            for k in range(3):
                channel(w,1.+k*1.12,4.478,2.603)
            for y,h in ((.581,.503),(1.56,.792),(2.68,.792),(3.67,.49)):
                for x,b in ((-1.596,1.149),(0.,1.596),(1.596,1.149)):
                    louvers(w,b,y,2.596,h,5 if h>.6 else 3,x)
            w.panel('Pilaster cap',(2.404,4.37,2.404),(.453,.12,.453),ALLOY,ZINC,.009)
        if w.lod==2:
            for k in range(6):
                w.panel('Stone seam',(2.404,.518+k*.65,2.404),(.406,.022,.406),SLATE,IRON)
            for x in (-2.327,2.327):
                w.panel('Corner inlay',(x,2.18,2.604),(.043,3.991,.039),BRONZE,BRASS,.003)
        w.move(start,axis=Y,angle=i*pi/2)


def steps(w):
    # The upper deck and fan pads are still placed by the lot builder.
    for k in range(3):
        half=.5*(.61-.135*k)*10.
        floor=k*1.55
        w.panel('Core',(0,floor+.75,0),(2*half-.158,1.507,2*half-.158),WEB,IRON,.038)
        w.panel('Coping',(0,floor+1.494,0),(2*half+.171,.083,2*half+.171),ALLOY,ZINC,.013)
        if k<2:
            w.panel('Terrace',(0,floor+1.562,0),(2*half+.243,.091,2*half+.243),SAND,STONE,.009)
        for j in range(4):
            start=len(w.parts)
            w.panel('Corner blade',(half-.115,floor+.771,half-.115),(.368,1.459,.368),SAND,STONE,.038)
            w.panel('Register',(0,floor+.707,half-.045),(2*half-.49,1.327,.148),SLATE,TIER if k==2 else SCREEN)
            w.panel('Keystone',(0,floor+.713,half+.097),(.386,1.42,.287),BRONZE,BRASS,.018)
            if w.lod:
                for s in (-1,1):
                    x=s*(half*.5-.033)
                    louvers(w,half-.637,floor+.717,half+.041,.839,6,x)
                    w.panel('Lintel',(x,floor+1.169,half+.112),(half-.396,.091,.21),STEEL,ZINC,.008)
                w.panel('Channel',(0,floor+.253,half+.118),(2*half-.334,.077,.208),RIM,IRON,.005)
                w.panel('Spine',(0,floor+.807,half+.239),(.086,1.217,.066),ALLOY,ZINC,.012)
            if w.lod==2:
                for i in range(-2,3):
                    w.panel('Bronze scallop',(i*.123,floor+1.287,half+.269),(.091,.18-.053*abs(i),.112),BRONZE,BRASS,.008)
                for x in (-half+.16,half-.16):
                    w.panel('Cap',(x,floor+1.387,half+.081),(.419,.082,.236),STEEL,ZINC,.008)
            w.move(start,axis=Y,angle=j*pi/2)


def shaft(w):
    w.panel('Shaft',(0,2.901,0),(1.388,5.807,4.214),SLATE,IRON,.015)
    w.panel('Foot',(0,.153,0),(1.523,.302,4.37),ALLOY,ZINC,.021)
    w.panel('Lift machine',(0,5.623,0),(1.415,.659,4.316),SLATE,MAST,.018)
    w.panel('Wire cap',(0,6.002,0),(1.511,.118,4.398),STEEL,ZINC,.022)
    w.panel('Anchor',(0,6.142,0),(.696,.271,.792),BLACK,IRON,.013)
    w.bar('Signal mast',(0,6.216,0),(0,10.16,0),.076,STEEL,ZINC)
    for i in range(2):
        start=len(w.parts)
        w.panel('Bow',(0,2.784,2.084),(1.103,4.967,.246),GRATE,SCREEN,.011)
        for s in (-1,1):
            w.panel('Fin',(s*.63,2.781,2.151),(.199,5.322,.232),ALLOY,ZINC,.019)
        for z in (-1.427,.0,1.427):
            w.panel('Louvred bay',(.681,2.781,z),(.164,4.951,1.312),GRATE,SCREEN,.015)
        if w.lod:
            for n in range(3):
                y=1.138+1.632*n
                louvers(w,.923,y,2.206,1.438,9)
                w.panel('Sill',(.0,y-.772,2.259),(1.478,.123,.292),STEEL,ZINC,.008)
                w.panel('Stringer',(.769,y-.772,0),(.156,.133,4.368),BRONZE,BRASS,.009)
            for z in (-.72,.72):
                w.panel('Stile',(.759,2.721,z),(.167,5.281,.165),BRONZE,BRASS,.008)
            w.bar('Guy',(.0,8.087,.0),(.0,6.071,1.886),.017,RIM,ZINC)
            w.bar('Mast band',(.0,8.051,.0),(.0,8.149,.0),.119,BRONZE,BRASS)
        if w.lod==2:
            for n in range(12):
                w.panel('Rung',(.823,.403+n*.446,-1.432),(.097,.048,.573),RIM,ZINC,.006)
            for z in (-1.69,-1.173):
                w.bar('Ladder',(.859,.2,z),(.859,5.667,z),.035,ALLOY,ZINC)
            for s in (-1,1):
                w.panel('Aerial',(.183*s,9.664,0),(.033,.914,.038),STEEL,ZINC)
        w.move(start,axis=Y,angle=i*pi)


MODELS.update({'BeaconRoom':plant,'CascadeVent':steps,'RadioShaft':shaft})
if __name__=='__main__':
    build(sys.argv[1:])
