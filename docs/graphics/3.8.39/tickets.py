"""Both North Pier ferry windows. Local +Z is the landward face."""
from pathlib import Path
from math import pi,sin,cos
import sys
sys.path.insert(0,str(Path(__file__).parent))
from weather_unit import (X,Y,Z,PAINT,IRON,ZINC,WOOD,LIGHT,INK,OPTIC,ROPE,
        NAVY,BRIGHT,GOLD,DARK,WIRE,SILVER,STEEL,DECK,ORANGE,MODELS,build)
from districts import STONE,BRASS,GLASS
BOARD=21
TINT=22
TILE='adada2'
OFF='dbd4b8'
STAIN='676958'
BLUE='1c3342'
LIGHTER='e2e5d4'
COVE='1f2d33'

def port(w,x,y,z):
    for r,h,c,s in [(.379,.04,BLUE,IRON),(.338,.058,'c48f4c',BRASS),(.277,.069,BLUE,GLASS)]:
        w.lathe('Scuttle',[(0,r),(h,r),(h,.001)],c,s,(x,y,z),(0,0,-1),sides=w.count(10,18,40))
    if w.lod:
        w.bead('Gasket',(x,y,z-.065),.285,.015,DARK,IRON,Z,24,7)
        for a in w.loop(w.count(4,8,10)):
            w.rivet((x+.313*cos(a),y+.313*sin(a),z-.059),.013,(0,0,-1),SILVER,ZINC)
        for d in [-1,1]:
            w.bar('Guard',(x+d*.105,y-.288,z-.079),(x+d*.105,y+.288,z-.079),.012,STEEL,ZINC)

def boarding(w):
    # Power and mill share one mesh, differentiated by the preserved route colours.
    w.panel('Plinth',(0,.124,-1.5),(6.2,.466,3.),STAIN,STONE,.013)
    w.panel('Cladding core',(0,1.639,-1.5),(6.107,2.653,2.885),BLUE,IRON)
    for i in range(w.count(1,8,19)):
        n=w.count(1,8,19)
        dy=2.63/n
        y=.324+(i+.5)*dy
        tint=['efece6','dedad8','faf9f3','e5e9ef','f7f6f4'][i%5]
        for s in (-1,1):
            w.panel('Lap siding',(0,y,-1.5+1.473*s),(6.128,dy-.002,.048),tint,BOARD,0,-s*.066 if w.lod else .0,X)
            w.panel('Return',(s*3.07,y,-1.5),(.041,dy-.002,2.932),tint,BOARD,0,s*.066 if w.lod else .0,Z)
    for s in (-1,1):
        for z in (-2.947,-.044):
            w.panel('Corner trim',(s*3.041,1.635,z),(.133,2.748,.143),OFF,WOOD,.006)
        for y in [.312,2.832]:
            w.panel('Rail',(0,y,-1.5+s*1.487),(6.201,.115,.086),LIGHTER,WOOD,.006)
            w.panel('Skirt',(3.067*s,y,-1.5),(.078,.113,2.92),LIGHTER,WOOD,.006)
        w.panel('Stripe',(0,.586,-1.5+s*1.505),(6.018,.076,.037),GOLD,PAINT)
        w.panel('Side stripe',(s*3.078,.586,-1.5),(.041,.076,2.92),GOLD,PAINT)
    w.panel('Felt roof',(0,3.034,-1.),(6.56,.16,4.522),BLUE,IRON,.024)
    for s in [-1,1]:
        w.panel('Edge flashing',(0,3.06,-1.+s*2.244),(6.59,.25,.072),NAVY,IRON,.01)
        w.panel('Side flashing',(s*3.26,3.06,-1.),(.07,.25,4.46),NAVY,IRON,.01)
        w.panel('Rain gutter',(s*3.274,3.167,-1.),(.052,.073,4.56),STEEL,ZINC,.006)
        w.panel('Eave',(0,3.161,-1.+s*2.266),(6.589,.042,.045),BRIGHT,PAINT)
    if w.lod:
        for j in range(17):
            x=(j-8)*.383
            w.panel('Standing seam',(x,3.132,-1.),(.03,.044,4.426),STEEL,ZINC,.007)
        for j in range(11):
            w.panel('Blocking',((j-5)*.592,2.916,.29),(.073,.119,.578),OFF,WOOD,.006)
    w.panel('Transom',(0,2.697,.865),(6.,.645,.43),'faf5ef',TINT,.016)
    for s in [-1,1]:
        w.panel('Neon',(0,2.696+s*.31,1.08),(6.02,.036,.066),'ffdb9a',LIGHT,.008)
        w.panel('Stay',(s*2.885,2.594,.425),(.107,.782,1.267),OFF,WOOD,.009)
        w.bar('Cantilever',(s*2.879,1.848,.018),(s*2.879,2.773,1.13),.041,BLUE,IRON)
    w.panel('Schedule',(0,2.286,.689),(4.46,.236,.152),BLUE,IRON,.014)
    w.panel('Platform',(0,-.028,.436),(6.49,.142,1.552),TILE,STONE,.013)
    for i in range(12):
        w.panel('Paver',((i-5.5)*.53,.051,.597),(.524,.028,1.193),'9a9d93',STONE,.006)
    w.panel('Warning',(0,.064,1.135),(6.24,.006,.046),GOLD,PAINT)
    # The game mounts its own active frame and hinged leaf in the front recess.
    w.panel('Recess',(0,1.061,.033),(1.644,2.12,.094),COVE,IRON,.009)
    for s in [-1,1]:
        x=s*1.958
        w.panel('Casing',(x,1.397,.021),(1.829,1.256,.103),OFF,WOOD,.01)
        w.panel('Security glass',(x,1.404,.083),(1.696,1.137,.048),'345861',GLASS,.009)
        w.panel('Contract counter',(x,.816,.11),(1.928,.091,.42),DECK,WOOD,.012)
        w.panel('Header',(x,1.792,.132),(1.711,.216,.085),BLUE,IRON,.009)
        w.panel('Transom strip',(x,1.922,.144),(1.69,.022,.085),'ffdc94',LIGHT,.004)
        w.panel('Ticket slot',(x,.952,.126),(.662,.187,.055),DARK,IRON,.007)
        if w.lod:
            w.stencil('TICKETS',(x,1.794,.177),.731,.119,BRIGHT,slot=INK)
            for side in [-1,1]:
                for d in [.471,.598,.731]:
                    w.bar('Security grille',(x+side*d,.857,.145),(x+side*d,1.689,.145),.013,SILVER,ZINC)
                w.bar('Counter brace',(x+side*.802,.393,.026),(x+side*.802,.78,.271),.028,BLUE,IRON)
            for r,t,c in [(.152,.143,SILVER),(.135,.164,WIRE)]:
                w.lathe('Speaker',[(0,r),(.025,r),(.025,.001)],c,ZINC,(x,1.357,t),Z,sides=w.count(8,16,28))
            if w.lod==2:
                for j in range(-3,4):
                    w.panel('Intercom slit',(x,1.357+j*.027,.19),(.157-.0052*j*j,.012,.009),DARK,IRON,.002)
            w.panel('Document tray',(x,.875,.2),(.582,.036,.202),SILVER,ZINC,.009)
        # Shuttered return windows and bulkhead lights at night.
        w.panel('Louvre trim',(s*3.08,1.662,-1.5),(.093,1.319,1.613),OFF,WOOD,.005)
        w.panel('Shadow',(s*3.125,1.662,-1.5),(.028,1.191,1.485),DARK,IRON)
        if w.lod:
            for j in range(12):
                w.panel('Louvre',(s*3.136,1.153+.094*j,-1.5),(.026,.097,1.47),NAVY,IRON,0.,.39*s,Z)
        port(w,s*2.227,1.727,-2.998)
        w.panel('Reflector',(s*2.227,2.564,-3.071),(.559,.109,.237),BLUE,IRON,.019)
        w.panel('Lens',(s*2.227,2.516,-3.137),(.411,.08,.138),'ffcf82',LIGHT,.016)
        if w.lod:
            x=s*2.819
            w.tube('Rain leader',[(x,2.972,-3.189),(x,2.774,-3.189),(x,2.61,-3.094),(x,.386,-3.094),(x,.267,-3.207)],.05,STEEL,ZINC,n=w.count(5,9,14))
            for y in [.541,1.361,2.36]:
                w.bead('Bracket',(x,y,-3.094),.052,.009,BLUE,IRON,Y,14,6)
    w.panel('Port name',(0,1.745,-3.047),(3.096,1.092,.137),OFF,WOOD,.016)
    w.panel('Enamel',(0,1.745,-3.122),(2.993,.991,.046),BLUE,IRON,.015)
    if w.lod:
        w.stencil('NORTH PIER',(0,1.863,-3.154),2.536,.392,BRIGHT,pi,slot=INK)
        w.stencil('FERRY SERVICE',(0,1.49,-3.154),1.854,.174,GOLD,pi,slot=INK)
        for s in (-1,1):
            for y in [1.369,2.104]:
                w.rivet((s*1.409,y,-3.15),.024,(0,0,-1),STEEL,ZINC,True)
    if w.lod==2:
        for j in range(6):
            w.panel('Flashing',(-2.45+.98*j,2.743,-3.023),(.954,.027,.016),SILVER,ZINC)
    for j in [-1,1]:
        w.panel('Vented curb',(1.418*j,3.242,-1.792),(.618,.262,.775),WIRE,IRON,.01)
        w.panel('Cowl',(1.418*j,3.497,-1.792),(.683,.296,.825),STEEL,ZINC,.027)
        w.panel('Intake',(1.418*j,3.49,-2.209),(.554,.172,.018),DARK,IRON)
        if w.lod:
            for i in range(4):w.panel('Vent lip',(1.418*j,3.437+.039*i,-2.227),(.552,.013,.052),SILVER,ZINC,.003)

MODELS['PierOffice']=boarding
if __name__=='__main__':
    build(sys.argv[1:])
