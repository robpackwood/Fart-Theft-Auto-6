"""Slatted packing cases and rebated shop windows, in pavement metres."""
import streetkit as s
from streetkit import (kit,casting,site,box,begin,washer,post,points_profile as stamp,
                       CAP,ZINC,NUT,BRASS,BLACK,IRON)
from math import sin,cos,tau,pi

out=s.out=kit.out=site.out=casting.out=s.root/'.build-tools/overnight/loading'
out.mkdir(parents=True,exist_ok=True)

PLANK=['a26943','9a6542','b18156','a4764d','956141','a4734c','ad7345']
BEAD='bf9162'
LATH='c09563'
PINE='be894d'
SLAT='92683e'
INK='2a2118'
STEEL='565b59'
IRON='263443'
LABEL='efdeb4'
NAVY='223349'
DYE='213546'
GOLD='cf9b48'
LAMP='ffe4ad'
GLASS='476574'
CHROME='979d9b'
PAPER='fce6c4'
WALL='372e2a'
for tag,colors in [(0,[BLACK,NAVY,IRON]),(1,[ZINC,BRASS,CAP,NUT,STEEL,CHROME,GOLD]),
        (2,PLANK+[BEAD,SLAT]),(3,[LATH,PINE]),(4,[INK,LABEL,LAMP]),(5,[GLASS]),(7,[DYE]),(8,[WALL,PAPER])]:
    site.labels.update({tint:tag for tint in colors})

def cut(p,size,shade,r=.0,angle=.0):
    box(p,size,shade,r if s.lod==2 else .0,angle)

def case():
    # Z runs from 5.04 to 5.54 in the lot. The old boxes were deeper
    # than the accessible pavement and intersected the window displays.
    if not s.lod:
        box((0,.355,0),(1.18,.569,.461),PLANK[0])
        for x in [-.518,.518]:
            box((x,.343,0),(.102,.638,.493),PINE)
        box((0,.382,.231),(.383,.146,.009),LABEL)
        return
    for index,x in enumerate([-.512,0,.512]):
        cut((x,.044,0),(.122,.091,.452),SLAT,.006)
        cut((x,.089,0),(.132,.027,.452),PINE,.004)
    box((0,.373,0),(1.117,.557,.392),WALL)
    for side in [-1,1]:
        for j in range(6):
            y=.144+j*.094
            cut((0,y,.203*side),(1.154,.091,.023),PLANK[(j*3+int(side))%7],.003)
            cut((.565*side,y,0),(.032,.091,.397),PLANK[(j*2-1)%7],.003)
        for x in [-.515,.515]:
            cut((x,.381,.228*side),(.104,.579,.036),LATH,.005)
            if s.lod==2:
                for y in [.146,.337,.526,.618]:
                    for off in [-.029,.029]:washer((x+off,y,.245*side),side*.0027,.006,NUT,'z',7)
        for z in [-.166,.166]:
            cut((side*.59,.381,z),(.027,.573,.081),PINE,.004)
            if s.lod==2:
                for y in [.143,.333,.611]:washer((side*.603,y,z),.002*side,.007,NUT,'x',7)
        for y in [.132,.623]:
            cut((0,y,.226*side),(.934,.077,.023),BEAD,.004)
    for i in range(5):
        cut((.0,.666,(i-2)*.092),(1.173,.031,.089),PLANK[(i+1)%7],.003)
    # Tempered steel strapping, with crimped seals and wear plates.
    for x in [-.348,.348]:
        cut((x,.684,0),(.026,.007,.484),STEEL,.002)
        for side in [-1.,1.]:
            z=side*.24
            cut((x,.394,z),(.026,.578,.006),STEEL,.001)
            cut((x,.442,z+side*.004),(.032,.074,.009),ZINC,.002)
            if s.lod==2:
                for y in [.419,.431,.455,.466]:
                    cut((x,y,z+side*.009),(.026,.004,.003),NUT)
                for y in [.133,.623]:
                    cut((x,y,z+side*.004),(.047,.051,.009),NUT,.002)
                    washer((x,y,z+side*.008),.004*side,.008,CAP)
        for d in [-1.,1.]:
            cut((x,.686,.211*d),(.047,.009,.071),ZINC,.002)
    if s.lod<2:return
    for x in [-.515,.515]:
        for z in [-.161,.0,.16]:
            washer((x,.681,z),.003,.006,NUT,'y',6)
    # Unprinted paper and embossed stencil marks are distinct surfaces.
    cut((-.079,.398,.216),(.294,.151,.005),LABEL,.001)
    cut((.211,.359,.216),(.136,.008,.006),INK)
    for x in [.174,.239]:
        cut((x,.418,.216),(.014,.097,.005),INK)
        for side in [-1.,1.]:
            cut((x+.012*side,.453,.216),(.037,.012,.005),INK,0.,-side*.93)

def shutter():
    # A recessed rain stop behind the street door at distant addresses.
    box((0,1.108,.026),(1.594,2.082,.05),IRON)
    if not s.lod:return
    for j in range(13):
        y=.211+j*.147
        cut((0,y,.068),(1.48,.145,.038),STEEL,.008)
        if s.lod==2:
            cut((0,y-.036,.089),(1.455,.015,.01),ZINC,.003)
    for x in [-.779,.779]:
        cut((x,1.081,.064),(.063,1.963,.092),NAVY,.008)

def window():
    # Flank the central door. A single casting spans both shop windows.
    # X ±1.40 ... 4.06, glass at Z .172 and the original awning above.
    for side in [-1.,1.]:
        x=2.733*side
        box((x,1.263,.081),(2.676,1.542,.115),BLACK)
        box((x,1.245,.155),(2.578,1.448,.034),GLASS)
        for dx in [-1.,1.]:
            cut((x+1.31*dx,1.254,.189),(.07,1.525,.134),DYE,.009)
        for y in [.528,1.971]:
            cut((x,y,.194),(2.65,.055,.11),DYE,.006)
        cut((x,1.684,.201),(2.62,.047,.075),NAVY,.006)
        cut((x,.538,.257),(2.653,.036,.241),CHROME,.005)
        if not s.lod:continue
        for dx in [-1.,1.]:
            cut((x+1.271*dx,1.257,.19),(.014,1.46,.034),BRASS,.002)
            cut((x+1.304*dx,1.255,.259),(.012,1.436,.009),GOLD,.002)
        for j in range(-2,3):
            cut((x+j*.427,1.831,.198),(.028,.268,.059),NAVY,.003)
        cut((x,1.684,.239),(2.582,.014,.007),GOLD,.002)
        cut((x,1.939,.22),(2.531,.017,.051),LAMP,.003)
        cut((x,1.696,.241),(2.626,.01,.014),DYE,.003)
        for dx in [-.962,.962]:
            cut((x+dx,1.107,.196),(.033,1.129,.052),NAVY,.003)
        if s.lod!=2:continue
        for j in range(16):
            cut((x+(j-7.5)*.161,1.936,.246),(.012,.021,.013),BRASS,.002)
        for y in [.553,1.649,1.719]:
            cut((x,y,.18),(2.567,.013,.012),BLACK,.001)
        for dx in [-1.,1.]:
            for y in [.672,1.58,1.8]:
                washer((x+1.327*dx,y,.256),.006,.008,CAP,'z',7)
        for dx in [-.962,.962]:
            cut((x+dx,1.107,.223),(.011,1.129,.006),CHROME,.002)
        for z in [.317,.341]:cut((x,.557,z),(2.647,.006,.009),NUT,.001)
        for j in range(6):
            p=x+(j-2.5)*.427
            for a in [-1.,1.]:
                for b in [-1.,1.]:
                    cut((p+.062*a,1.827+.051*b,.189),(.164,.012,.012),BRASS,.0,-a*b*.69)

def build(name,fn,at):
    for i in range(3):
        s.lod=casting.lod=site.detail=i
        begin()
        fn()
        obj=casting.finish(name,at)
        obj['distance_level']=i

if __name__=='__main__':
    build('Shipment',case,(-1.69,0,0))
    build('RainStop',shutter,(1.053,0,0))
    build('Arcade',window,(0,5,0))
    casting.save('Warehouse Joinery',9)
