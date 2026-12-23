"""Blender cabin parts in the rider's local frame. The game moves this
frame with the seat track on each chassis and turns the wheel at its hub.
"""
from math import pi, tau, sin, cos
from bean import (cushion, begin, finish, box, beam, lathe, loft, steps,
                  Vector, sides, black, smoke, nickel, rubber, FRONT_BACK)
from motor_body import band, SEAL, INK, STEEL


def bucket(x,z,colours,bolster,back=False):
    base,cloth,piping = colours
    # Lower pan, overstuffed thigh section, a separate lumbar panel and
    # articulated headrest. The two bolster sections are thicker on coupes.
    cushion(x,z,[(.404,.162,.134,-.149),(.445,.202,.198,-.169),
                 (.504,.237,.241,-.188),(.546,.234,.229,-.192),
                 (.564,.211,.217,-.196)],base)
    cushion(x,z,[(.546,.185,.194,-.193),(.566,.174,.204,-.212),
                 (.584,.116,.185,-.224)],cloth)
    cushion(x,z,[(.524,.183,.087,-.013),(.627,.223,.089,-.031),(.824,.215,.079,-.012),
                 (.979,.213,.072,.029),(1.033,.178,.063,.04),(1.049,.145,.05,.043)],base)
    cushion(x,z,[(.603,.132,.029,-.106),(.722,.138,.043,-.09),
                 (.912,.125,.037,-.054),(.991,.092,.03,-.03)],cloth)
    for s in sides:
        cushion(x+s*.17,z,[(.512,.031,.096,-.225),(.571,.052,.151,-.197),
                           (.628,.035,.127,-.173),(.644,.021,.096,-.131)],base)
        cushion(x+s*.166,z,[(.586,.039,.071,-.073),(.661,.057,bolster,-.096),(.81,.048,bolster,-.081),
                            (.935,.054,.077,-.047),(.997,.027,.047,-.013)],base)
        band([(x+.116*s,.608,z-.152),(x+s*.122,.722,z-.146),(x+s*.12,.87,z-.103),
              (x+s*.102,.965,z-.068)],.0024,piping,4)
        box((x+s*.063,1.068,z+.042),(.017,.095,.017),nickel)
    cushion(x,z,[(1.082,.119,.038,.035),(1.094,.142,.056,.034),
                 (1.175,.144,.069,.023),(1.221,.11,.06,.011),(1.229,.087,.035,.006)],base)
    if not back:
        side = -1 if x>0 else 1
        box((x+side*.24,.57,z-.176),(.039,.116,.046),black,.009)
        box((x+side*.24,.628,z-.176),(.027,.012,.033),'b92c37',.004)
        box((x-side*.21,.457,z-.144),(.036,.051,.182),SEAL,.012)
        box((x-side*.237,.457,z-.165),(.015,.024,.072),smoke,.005)


def wheel(name,base,accent,sport=False):
    begin()
    rings = []
    for a in steps(0,tau,64):
        # Keep the grips where the existing animated fingers close.
        y = .138*sin(a)
        if sport:
            y=max(-.114,y)
        thick = .015+.004*abs(cos(a))**6
        rings.append([((.15+thick*cos(b))*cos(a),y+thick*cos(b)*sin(a),thick*sin(b))
                      for b in steps(0,tau,10)[:-1]])
    loft(rings,base,False)
    for s in sides:
        beam((s*.033,-.011,0),(s*.149,.012,0),.025,.032,base)
        beam((s*.04,-.018,.016),(s*.126,-.003,.016),.005,.005,accent)
        beam((s*.027,-.038,-.007),(s*.064,-.12,-.007),.018,.023,STEEL)
        box((s*.084,.006,.017),(.043,.022,.013),SEAL,.004)
        for j in range(3):
            box((s*(.071+.013*j),.006,.024),(.006,.009,.002),accent)
    lathe([(-.043,0,''),(-.026,.058,black),(.011,.063,base),
           (.023,.049,base),(.025,.023,accent),(.027,.019,SEAL),(.027,0,STEEL)],28,axis='z')
    if sport:
        box((0,.137,0),(.014,.036,.032),accent,.005)
    return finish(name+'Steering')


def base_cabin(colours, sport=False, wagon=False, police=False):
    base,cloth,accent=colours
    for s in sides:
        bucket(s*.434,FRONT_BACK,colours,.108 if sport else .082)
        if not sport:
            bucket(s*.434,.827,colours,.074,True)
        # Rear quarter liner is fixed. Front liners are the live door
        # inserts so their switches and grilles travel with the hinges.
        box((s*.754,.652,.633),(.102,.45,.922 if not sport else .531),base,.033,segments=2)
        box((s*.701,.784,.656),(.019,.023,.77 if not sport else .423),accent,.008)
    box((0,.399,.049),(1.55,.061,2.21),SEAL,.017)
    box((0,.565,-.328),(.29,.173,.614),base,.038,segments=2)
    box((0,.673,-.186),(.262,.085,.362),cloth,.035,segments=3)
    box((0,.769,-.973),(1.481,.173,.247),base,.039,segments=3)
    box((0,.794,-.849),(1.373,.016,.019),accent,.006)
    box((-.425,.878,-.856),(.073,.068,.204),black,.021,segments=2)
    if sport:
        box((0,.692,.693),(1.423,.253,.478),base,.056)
        for s in sides:
            box((.438*s,.858,.613),(.533,.108,.248),cloth,.042,segments=2)
    else:
        box((0,.728,.806),(.446,.517,.182),base,.05,segments=2)
        box((0,.813,.713),(.295,.268,.049),cloth,.019)
    if wagon:
        box((0,.588,1.449),(1.523,.137,1.037),cloth,.019)
        for s in sides:
            box((s*.617,.664,1.479),(.041,.027,.779),STEEL,.007)
    if not police:
        box((0,.677,-.573),(.226,.049,.19),accent,.016)
        box((0,.696,-.573),(.211,.024,.182),rubber,.011)
        beam((-.041,.713,-.553),(-.041,.781,-.535),.022,.022,smoke)
        cushion(-.041,-.538,[(.758,.021,.024,0),(.807,.034,.047,0),(.819,.026,.039,0)],base)
