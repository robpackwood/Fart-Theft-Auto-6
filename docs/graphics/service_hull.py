"""Gas City municipal fleet No. 01. Belly, chassis, equipment lockers and fascia."""
import sys
from math import cos, pi, sin
from metalwork import (
    Machine, X, Y, Z, COAT, DARK, BARE, RUBBER, BRASS, CHROME, PAPER, AMBER, RED, WHITE,
    SEA, AQUA, SHADE, DEEP, STRIPE, OCHRE, CREAM, IRON, STEEL, RIM, GILT,
    SOOT, BLACK, TIRE
)


def chassis(w):
    # End tapers and a rolled belly leave daylight around the bogies.
    profiles = [(-2.38,.737,1.18,1.37),(-2.26,.864,.852,1.529),
                (-1.823,.924,.461,1.49),(-1.644,.927,.409,1.474),
                (1.57,.927,.409,1.553),(1.91,.928,.464,1.55),
                (2.209,.906,.84,1.55),(2.248,.894,1.374,1.532)]
    rows=[]
    for z,x,lo,hi in profiles:
        rows.append([(-x+.12,lo,z),(x-.12,lo,z),(x,lo+.097,z),(x,hi,z),(-x,hi,z),(-x,lo+.097,z)])
    w.loft('Pressed lower hull',rows,DEEP,COAT,flat=True)
    w.plate('Keel rail',(0,.383,0),(1.41,.142,3.45),IRON,DARK,.061)
    for i in range(3):
        z = (i-1)*1.102
        w.plate('Belly inspection hatch',(0,.315,z),(1.354,.062,1.034),SHADE,COAT,.026)
        if w.lod:
            for x in (-.516,-.275,.275,.516):
                w.plate('Belly stiffener',(x,.278,z),(.036,.064,.88),IRON,BARE,.012)
                if w.lod==2:
                    for sign in (-1,1):
                        w.rivet((x,.284,z+sign*.47),.025,(0,-1,0),STEEL)
        w.flange('Drain access',(0,.271,z),.032,.155,STEEL,BARE,Y)
        w.rivet((0,.252,z),.086,(0,-1,0),IRON,cap=True)
    for side in (-1,1):
        ax = (side,0,0)
        for j in range(4):
            z = (j-1.5)*.68
            w.plate('Hull rib',(side*.955,.829,z-.16),(.076,.882,.135),SHADE,COAT,.017)
            w.flange('Swing arm boss',(side*.965,.87,z-.149),.154,.165,IRON,DARK,X)
            line = [(side*1.03,.876,z-.143),(side*1.061,.44,z)]
            w.tube('Trailing arm',line,.087,STEEL,DARK,n=w.count(6,10,16))
            w.flange('Stub axle',(side*1.137,.43,z),.339,.121,IRON,DARK,X)
            if w.lod:
                w.tube('Spring damper',[(side*1.024,1.16,z+.159),(side*1.024,.583,z+.109)],
                       .038,RIM,CHROME,n=8)
                w.tube('Hydraulic sleeve',[(side*1.024,1.16,z+.159),(side*1.024,.807,z+.129)],
                       .073,GILT,COAT,n=9)
                w.plate('Damper mounting block',(side*.977,1.156,z+.163),(.155,.187,.177),DEEP,COAT,.021)
                w.flange('Damper pivot',(side*1.056,1.135,z+.165),.112,.082,IRON,DARK,X,n=14)
                w.rivet((side*1.115,1.135,z+.165),.045,ax,RIM,cap=True)
                w.flange('Damper foot',(side*1.066,.61,z+.106),.14,.071,IRON,DARK,X,n=12)
                for y in (.841,1.03):
                    w.flange('Seal',(side*1.024,y,z+.143),.034,.087,TIRE,DARK,Y,n=14)
                if w.lod==2:
                    w.tube('Return spring',[(side*1.024+.086*sin(a*.81),.851+.00488*a,
                           z+.141+.086*cos(a*.81)) for a in range(34)],.011,STRIPE,COAT,n=5,ref=Y)
        w.plate('Upper return guide',(side*.963,1.229,.032),(.1,.149,3.164),IRON,DARK,.021)
        if w.lod:
            for j in range(-3,4):
                w.rivet((side*1.012,1.222,j*.406),.025,ax,RIM)
                w.plate('Belly reinforcement',(side*.961,.499,j*.407),(.105,.121,.329),DEEP,COAT,.017)
        for z in (-1.85925,1.85925):
            w.flange('Final drive casing',(side*.961,.686,z),.561,.374,IRON,DARK,X)
            w.flange('Planetary carrier',(side*1.136,.686,z),.17,.303,STEEL,BARE,X)
        if w.lod:
            for z in (-.68,.68):
                w.flange('Return axle',(side*1.034,1.081,z),.441,.082,IRON,DARK,X)
        for end in (-1,1):
            x = side*.671
            w.plate('Towing eye mount',(x,.967,end*2.211),(.241,.262,.192),SHADE,COAT,.037)
            if w.lod:
                w.flange('Shackle pin',(x,1.033,end*2.344),.28,.036,GILT,BRASS,X)
                w.pipe('Recovery shackle',[(x+dx,y,end*z) for dx,y,z in
                       [(-.106,1.031,2.343),(-.121,.946,2.411),(-.084,.816,2.43),
                        (0,.794,2.427),(.084,.816,2.43),(.121,.946,2.411),(.106,1.031,2.343)]],
                       .029,'da621b',COAT,n=w.count(6,8,11))
                for sign in (-1,1):
                    w.rivet((x+sign*.142,1.033,end*2.344),.038,(sign,0,0))
    w.plate('Front towing bar',(0,1.206,-2.329),(1.977,.128,.178),STEEL,BARE,.033)
    w.plate('Lower intake',(0,.984,-2.251),(1.044,.284,.109),SOOT,DARK,.036)
    for j in range(-6,7):
        w.plate('Intake fin',(j*.074,.985,-2.313),(.026,.207,.027),IRON,BARE)
    w.plate('Rear inset',(0,1.096,2.266),(1.093,.377,.147),SOOT,DARK,.052)
    w.plate('Rear number frame',(0,1.095,2.342),(1.038,.316,.036),RIM,BARE,.017)
    w.plate('Registration',(0,1.095,2.366),(.992,.283,.021),'172836',COAT,.008)
    if w.lod:
        w.stencil('TOOT  •  01',(0,1.095,2.38),.831,.155)
        for side in (-1,1):
            for y in (.993,1.19):
                w.rivet((side*.456,y,2.377),.015,Z)


def fascia(w):
    # The sloping nose meets the bolster just below the horn.
    nose = []
    for z,y,width in [(-2.485,1.384,.818),(-2.442,1.468,.87),(-1.654,1.805,.955),
                      (-1.473,1.834,.962),(-.273,1.768,1.046),(1.215,1.741,1.023),
                      (2.254,1.694,.962),(2.368,1.584,.853)]:
        nose.append([(-width+.076,1.322,z),(width-.076,1.322,z),(width,y-.065,z),
                     (width-.084,y,z),(-width+.084,y,z),(-width,y-.065,z)])
    w.loft('Sloped engine cover',nose,SEA,COAT,flat=True)
    # Push the leading edge down. A narrow painted reveal catches hard sun.
    start=len(w.parts)
    w.plate('Access lid',(0,0,0),(1.399,.064,.744),SHADE,COAT,.028)
    w.plate('Access insert',(0,.034,0),(1.293,.044,.643),SEA,COAT,.021)
    for side in (-1,1):
        w.plate('Signal stripe',(side*.553,.063,0),(.076,.009,.616),STRIPE,PAPER,.002)
        for z in (-.224,.224):
            w.rivet((side*.432,.056,z),.024,Y,STEEL)
    if w.lod:
        w.stencil('01',(0,.061,0),.406,.321,CREAM,pi,face='up')
        w.stencil('GAS CITY',(0,.062,.231),.372,.073,CREAM,pi,face='up')
    w.move(start,(0,1.629,-2.043),X,-.402)
    for s in (-1,1):
        x=s*1.354
        w.plate('Track guard',(x,1.48,.0),(.914,.166,4.946),SHADE,COAT,.059,segments=2)
        w.plate('Safety lip',(x,1.548,.0),(.932,.063,4.73),STRIPE,COAT,.024)
        w.plate('Side sponson',(x,1.624,-.038),(.886,.159,4.656),SEA,COAT,.039,segments=2)
        w.plate('Skirt trim',(s*1.78,1.455,-.04),(.049,.091,4.621),IRON,BARE,.018)
        for end in (-1,1):
            w.plate('Bumper seam',(x,1.419,end*2.376),(.832,.152,.293),TIRE,RUBBER,.034)
        if w.lod:
            for j in range(9):
                w.rivet((s*1.803,1.472,(j-4)*.536),.019,(s,0,0),STEEL)
            w.pipe('Front grab rail',[(x+dx,y,-1.93) for dx,y in
                   [(-.247,1.682),(-.227,1.805),(-.167,1.825),(.169,1.825),(.221,1.805),(.247,1.682)]],
                   .022,STEEL,BARE,n=8)


def lighting(w):
    for s in (-1,1):
        x=s*1.351
        # Two separate recessed headlamps behind a stone guard.
        w.plate('Lamp housing',(x,1.596,-2.402),(.826,.427,.232),SEA,COAT,.073,segments=2)
        w.plate('Lamp pocket',(x,1.598,-2.516),(.72,.329,.054),SOOT,RUBBER,.025)
        for j in (-1,1):
            at=(x+j*.153,1.602,-2.557)
            w.flange('Headlamp trim',at,.073,.138,RIM,CHROME,Z)
            w.flange('Recess',(at[0],at[1],-2.596),.023,.116,BLACK,DARK,Z)
            w.flange('Fresnel lamp',(at[0],at[1],-2.613),.027,.098,'ffdda6',WHITE,Z)
            if w.lod:
                for dy in (-.047,.0,.047):
                    w.plate('Stone guard bar',(at[0],at[1]+dy,-2.644),(.213,.011,.014),IRON,DARK)
        w.flange('Front marker',(s*1.771,1.596,-2.331),.047,.071,'ff8b0c',AMBER,X,n=14)
        w.plate('Rear light surround',(x,1.577,2.364),(.826,.352,.268),DEEP,COAT,.051,segments=2)
        w.plate('Rear light gasket',(x,1.57,2.49),(.764,.251,.069),SOOT,RUBBER,.029)
        for j,(color,slot) in enumerate([('b62e16',RED),('e1361b',RED),('fb921a',AMBER)]):
            px=x+(j-1)*s*.225
            w.flange('Lamp frame',(px,1.57,2.542),.041,.101,STEEL,BARE,Z,n=w.count(8,16,24))
            w.flange('Prismatic tail lens',(px,1.57,2.569),.026,.084,color,slot,Z,n=w.count(8,16,24))
            if w.lod==2:
                w.bead('Tail rim',(px,1.57,2.583),.065,.006,color,slot,Z,n=18,m=4)
        if w.lod:
            w.plate('Rubber spray flap',(x,.796,2.559),(.792,1.088,.038),TIRE,RUBBER,.012,-.074,X)
            w.plate('Flap clip',(x,1.292,2.567),(.816,.103,.045),IRON,BARE,.011)
            for j in (-1,0,1):
                w.rivet((x+.314*j,1.295,2.59),.024,Z)
                w.plate('Reflective slash',(x+.217*j,.504,2.607),(.112,.174,.012),STRIPE,PAPER,
                        .004,-s*.541,Z)
            w.plate('Rear seam',(x,1.377,2.436),(.793,.044,.311),DEEP,DARK,.018)


def lockers(w):
    for s in (-1,1):
        x=s*1.387
        for j,(z,length) in enumerate([(-1.215,.868),(-.038,1.344),(1.038,.741)]):
            # Separate powder-coated lids, seams, hinges, lock levers and rivets.
            height=.366 if j==1 else .337
            y=1.687+height*.5
            w.plate('Stowage locker',(x,y,z),(.729,height,length),SEA if j==1 else SHADE,COAT,.041,segments=2)
            w.plate('Locker seal',(x,y+height*.5-.022,z),(.747,.053,length+.015),SOOT,RUBBER,.014)
            w.plate('Locker lid',(x,y+height*.5+.014,z),(.763,.057,length+.04),AQUA,COAT,.025,segments=2)
            w.plate('Locker stripe',(s*1.756,y-.028,z),(.014,.094,length-.029),STRIPE,PAPER)
            if j==1:
                w.plate('Department plate',(s*1.771,y-.031,z),(.025,.286,.739),DEEP,DARK,.012)
                if w.lod:
                    w.stencil('NORTH PIER',(s*1.788,y+.005,z),.564,.093,CREAM,s*pi/2)
                    w.stencil('SANITATION',(s*1.788,y-.089,z),.429,.053,STRIPE,s*pi/2)
            if w.lod:
                for end in (-1,1):
                    at=z+length*.357*end
                    w.plate('Overcentre clasp',(s*1.778,y+.077,at),(.071,.194,.068),IRON,DARK,.011)
                    w.plate('Clasp tongue',(s*1.82,y+.081,at),(.013,.117,.047),RIM,CHROME,.005)
                    w.rivet((s*1.827,y+.142,at),.014,(s,0,0),SOOT)
                    if w.lod==2:
                        w.flange('Hinge',(s*1.032,y+height*.5,at),.143,.018,STEEL,BARE,Z,n=8)
                        for sign in (-1,1):
                            w.rivet((x+.315*sign,y+height*.5+.041,at),.016,Y,RIM)


def rain_cap(w,x):
    """Clamped over the exhaust pipe. The moving leaf rotates around the pin."""
    y,z=2.363,1.688
    n=w.count(10,18,32)
    # Fixed ring, clevis and through pin.
    w.flange('Band',(x,2.258,1.919),.051,.18,'764833',DARK,Y,n=n)
    for sign in (-1,1):
        a=x+.089*sign
        w.plate('Pivot cheek',(a,2.302,1.734),(.04,.164,.16),STEEL,BARE,.012,-.411,X)
        if w.lod:
            w.flange('Hinge bush',(a,y,z),.057,.052,GILT,BRASS,X,n=10)
            w.rivet((x+sign*.122,y,z),.033,(sign,0,0),IRON,BARE,True)
    w.flange('Pin',(x,y,z),.247,.028,STEEL,BARE,X,n=w.count(6,10,14))
    # Keep the cap and counterweight rigid by giving them a shared offset
    # from the normal material codes. Motor_pool uses the same hinge axis.
    w.flange('Knuckle',(x,y,z),.11,.046,IRON,20+BARE,X,n=w.count(6,10,14))
    w.plate('Counterweight arm',(x,y+.012,z-.009),(.094,.04,.253),STEEL,20+BARE,.009)
    w.plate('Heel weight',(x,y+.01,z-.101),(.155,.084,.096),GILT,20+BRASS,.017)
    profile=[(-.014,.192),(.011,.194),(.034,.121),(.037,.034)] if w.lod else [(-.014,.192),(.031,.14)]
    w.lathe('Rain hat',profile,IRON,20+BARE,(x,y,1.919),Y,sides=n,flat=True)
    if w.lod:
        w.flange('Heat shield',(x,y-.016,1.919),.005,.146,SOOT,20+DARK,Y,n=n)
        w.bead('Folded lip',(x,y+.002,1.919),.193,.011,'ca9b4a',20+BRASS,Y,n=n,m=w.count(3,4,6))
        w.rivet((x,y+.038,1.919),.027,Y,STEEL,20+BARE)
        for side in (-1,1):
            w.plate('Stamped rib',(x+side*.063,y+.034,1.901),(.019,.022,.173),STEEL,20+BARE,.008)
        if w.lod==2:
            w.plate('Heat warning',(x,2.018,2.136),(.148,.104,.013),STRIPE,COAT,.006)
            w.stencil('HOT',(x,2.018,2.145),.115,.062,SOOT,slot=PAPER)


def cooler(w,x):
    """Guard slats leave a view of the pump-driven fan underneath."""
    z=1.681
    w.plate('Plenum',(x,1.797,z),(.785,.057,1.068),BLACK,DARK,.013)
    w.plate('Radiator well',(x,1.829,z),(.731,.013,1.009),SOOT,RUBBER)
    if w.lod:
        w.flange('Boss',(x,1.853,z),.027,.087,STEEL,40+BARE,Y,n=w.count(8,14,24))
        for angle in w.loop(6):
            first=len(w.parts)
            w.plate('Fan blade',(x,1.848,z+.196),(.103,.012,.251),STEEL,40+BARE,.005,-.101,Z)
            w.move(first,axis=Y,angle=angle,pivot=(x,1.848,z))
        w.bead('Fan shroud',(x,1.845,z),.343,.022,IRON,BARE,Y,n=w.count(10,21,36),m=w.count(3,4,5))
        for side in (-1,1):
            w.plate('Grille foot',(x+side*.347,1.854,z),(.041,.069,1.063),IRON,DARK,.012)
    for j in range(w.count(6,9,9)):
        at=1.205+.948*j/(w.count(6,9,9)-1)
        w.plate('Radiator fin',(x,1.898,at),(.722,.035,.061),IRON,BARE,.006,-.411,X)
    if w.lod:
        for dx in (-.267,.267):
            w.plate('Grille clamp',(x+dx,1.931,z),(.024,.031,1.109),STEEL,BARE,.006)
            for dz in (-.531,.531):
                w.rivet((x+dx,1.946,z+dz),.021,Y,IRON)


def deck(w):
    # Open louvres and the heat shields are most visible from the chase camera.
    w.plate('Engine hatch',(0,1.756,1.646),(1.894,.122,1.297),SHADE,COAT,.048,segments=2)
    for s in (-1,1):
        cooler(w,s*.437)
        rain_cap(w,s*1.348)
        x=s*1.348
        p=(x,1.681,1.919)
        w.lathe('Insulated exhaust',[(.0,.247),(.069,.274),(.136,.222),(.151,.19),
                (.483,.185),(.538,.169),(.651,.169),(.653,.137),(.31,.137)],
                IRON,BARE,p,sides=w.count(14,29,50))
        w.flange('Soot',(x,2.232,1.919),.013,.142,BLACK,RUBBER,Y,n=w.count(12,18,32))
        w.bead('Singed lip',(x,2.328,1.919),.155,.018,STEEL,BARE,Y,n=w.count(14,26,38))
        for y in (1.865,2.184):
            w.flange('Heat shield collar',(x,y,1.919),.059,.224,STEEL,BARE,Y,n=w.count(14,22,40))
        for a in w.loop(w.count(6,11,16)):
            w.plate('Heat shield slot',(x+.209*sin(a),2.02,1.919+.209*cos(a)),
                    (.053,.289,.021),RIM,BARE,.004,a,Y)
        w.plate('Exhaust bracket',(x,1.742,2.245),(.511,.094,.082),RIM,BARE,.012)
        if w.lod:
            for dx in (-.212,.212):
                w.rivet((x+dx,1.789,2.245),.025,Y,IRON)
    w.plate('Grille',(0,1.522,2.331),(1.776,.22,.107),BLACK,DARK,.03)
    for j in range(-10,11):
        w.plate('Slot',(j*.079,1.519,2.391),(.027,.186,.031),STEEL,BARE)
    # Portable air receiver with brass shutoff, steel binding straps and hose.
    for s in (-1,1):
        x=s*1.364
        z=-1.547
        if s==1:
            w.flange('Beacon pedestal',(x,2.111,z+.224),.102,.162,SOOT,DARK,Y)
            w.lathe('Amber lamp',[(0,.131),(.18,.137),(.217,.112),(.224,.084)],'ff8011',AMBER,
                    (x,2.163,z+.224),sides=w.count(10,18,28))
            if w.lod:
                w.bead('Lamp guard',(x,2.398,z+.224),.145,.013,IRON,DARK,Y,n=18,m=5)
                for a in w.loop(4):
                    w.flange('Lamp guard bar',(x+.147*sin(a),2.272,z+.224+.147*cos(a)),.257,.012,IRON,DARK,Y,n=6)
        else:
            z+=.337
            w.lathe('Air receiver',[(-.309,.088),(-.27,.148),(-.216,.166),(.229,.166),(.271,.147),(.319,.069)],
                    'b63722',COAT,(x,2.226,z),Z,sides=w.count(10,18,30))
            w.flange('Valve fitting',(x,2.226,z+.344),.081,.067,GILT,BRASS,Z)
            for side in (-1,1):
                w.flange('Steel band',(x,2.226,z+side*.151),.045,.174,STEEL,BARE,Z,n=w.count(12,18,32))
            if w.lod:
                w.pipe('Recirculation hose',[(x,2.226,z+.387),(x,2.251,z+.513),(x+.267,2.197,z+.55),
                       (x+.438,2.077,z+.418),(x+.596,1.79,z+.481)],.024,TIRE,RUBBER,n=8,ref=(0,1,0))
                w.stencil('AIR',(x-.17,2.226,z),.19,.092,CREAM,-pi/2,.171)


if __name__ == '__main__':
    for key in sys.argv[1:] or ['NorthPier']:
        assert key=='NorthPier'
        for lod in range(3):
            w=Machine(key,lod)
            chassis(w)
            fascia(w)
            lighting(w)
            lockers(w)
            deck(w)
            w.exports(.257,.52)
