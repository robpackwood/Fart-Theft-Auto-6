"""One span of rolled rail, plated sleepers, laced steel and cable trough.
Train axle centres are .726 m from track centre, .640 m below the car
datum. The .315 m rolling radius puts the polished tread at -.955 m.
"""
import viaduct as v
from viaduct import (s,plate,button,box,post,washer,solid,WEB,DARK,RIB,EDGE,BLUE,
    JOINT,SEAT,GASKET,IRON,STEEL,ZINC,SLATE,STONE,SEAL,AMBER,WORN,TRACK,SHINY,GRIT,WOOD,RUST)
from math import hypot
import random

def profile(x,section):
    # Open extrusion over the span. Adjacent sections meet at +/-11.5 m.
    ends=[[s.v3((x+u,y,z)) for u,y,dye in section] for z in (-11.5,11.5)]
    a,b=ends
    for i,(_,_,dye) in enumerate(section):
        v.kit.mesh.faces.new((a[i-1],a[i],b[i],b[i-1])).material_index=s.tint(dye)

def rail(x):
    if not s.lod:
        box((x,-1.071,0),(.055,.144,23.),TRACK)
        box((x,-.98,0),(.088,.05,23.),SHINY)
        return
    # The first material describes the running face.
    half=[(.029,-.955,SHINY),(.041,-.965,ZINC),(.041,-.997,IRON),(.025,-1.006,TRACK),
          (.012,-1.021,TRACK),(.012,-1.077,TRACK),(.033,-1.092,TRACK),
          (.078,-1.103,RUST),(.078,-1.118,TRACK)]
    other=[(-x,y,half[min(i+1,len(half)-1)][2]) for i,(x,y,c) in enumerate(half)]
    profile(x,half+other[::-1])

def splice(side,z):
    x=1.277*side
    # Stiffener plate outside the web, with toe angles above and below.
    plate((x+.077*side,-1.961,z),(.048,.504,.473),RIB,.006)
    if s.lod==2:
        for y in (-2.173,-1.76):
            plate((x+.116*side,y,z),(.049,.044,.518),EDGE,.004)
        for dz in [-.161,.161]:
            for i in range(3):
                button((x+.099*side,-1.96+i*.132-.132,z+dz),side,SLATE,.032,'x')
        plate((x,-2.354,z),(.521,.025,.475),BLUE,.004)
        for sign in [-1,1]:
            for f in [-1,1]:
                post((x+.196*sign,-2.359,z+f*.161),(x+.196*sign,-2.389,z+f*.161),.023,EDGE,6)

def light(side,z):
    x=1.943*side
    if not s.lod:
        box((x,-1.232,z),(.103,.137,.46),AMBER)
        return
    plate((x,-1.232,z),(.083,.223,.529),SEAT,.013)
    plate((x+.032*side,-1.227,z),(.075,.174,.442),RIB,.011)
    plate((x+.069*side,-1.223,z),(.044,.132,.406),GASKET,.009)
    plate((x+.097*side,-1.223,z),(.048,.103,.381),AMBER,.016)
    if s.lod==2:
        plate((x+.046*side,-1.109,z),(.177,.021,.489),BLUE,.004)
        for dz in (-.238,.238):washer((x+side*.04,-1.233,z+dz),side*.011,.016,ZINC,'x',6)

def crossing(x1,z1,x2,z2,y,d,depth,paint):
    length=hypot(x2-x1,z2-z1)
    u=(z2-z1)*depth*.5/length
    w=(x1-x2)*depth*.5/length
    pos=[(x+k*u,y+h*d*.5,z+k*w) for h in (-1,1) for x,z,k in
         [(x1,z1,-1),(x2,z2,-1),(x2,z2,1),(x1,z1,1)]]
    solid(pos,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],paint)

def lacing():
    if not s.lod:return
    for i in range(8):
        z=-11.5+2.875*i
        box((0,-1.951,z+.056),(2.501,.386,.1),BLUE)
        box((0,-2.134,z+.056),(2.526,.067,.232),RIB)
        crossing(-1.204,z+.015,1.204,z+2.854,-2.107,.103,.142,BLUE)
        if s.lod<2:continue
        crossing(-1.221,z+.009,1.221,z+2.866,-2.169,.038,.204,EDGE)
        crossing(1.22,z+.015,-1.22,z+2.857,-2.224,.08,.152,BLUE)
        crossing(1.22,z+.015,-1.22,z+2.857,-2.271,.029,.183,EDGE)
        # A tie plate and central pin join the diagonal braces.
        plate((0,-2.292,z+1.435),(.351,.049,.362),RIB,.006)
        post((0,-2.301,z+1.435),(0,-2.348,z+1.435),.055,SLATE,8)
        for side in [-1,1]:
            x=side*1.167
            plate((x,-2.275,z+.256),(.474,.087,.513),BLUE,.004)
            for f in (.103,.382):
                post((x-side*.161,-2.315,z+f),(x-side*.161,-2.351,z+f),.025,EDGE,6)

def deck():
    # Continuous slab with a bed of crushed rock and two drainage channels.
    box((0,-1.508,0),(3.731,.389,22.999),STONE)
    box((0,-1.263,0),(2.828,.111,23.),GRIT)
    for side in (-1,1):
        rail(side*.726)
        x=1.277*side
        box((x,-1.964,0),(.134,.592,23.),WEB)
        box((x,-2.289,0),(.535,.121,23.),RIB)
        box((x,-1.709,0),(.476,.098,23.),BLUE)
        box((1.825*side,-1.301,0),(.194,.55,23.),SEAL)
        box((1.913*side,-1.465,0),(.121,.089,23.),WORN)
        box((1.684*side,-1.117,0),(.115,.403,23.),DARK)
        for z in (-5.75,5.75):light(side,z)
        if not s.lod:continue
        box((1.831*side,-1.024,0),(.216,.091,23.),EDGE)
        box((1.43*side,-1.186,0),(.123,.273,23.),BLUE)
        box((1.616*side,-1.304,0),(.301,.056,23.),SEAT)
        for end in [-1,1]:
            box((x+.104*end,-2.212,0),(.105,.054,23.),BLUE)
            box((1.594*side,-1.172+.128*end,0),(.19,.044,23.),RIB)
        for j in range(4):splice(side,(j-1.5)*5.75)
        for j in range(8):
            z=(j-3.5)*2.875
            plate((x+.103*side,-1.98,z),(.178,.468,.064),RIB,.004)
        if s.lod==2:
            # Cable run below the drainage lip follows each span.
            for h in [-1.592,-1.69]:
                post((side*1.873,h,-11.5),(side*1.873,h,11.5),.043,IRON,10)
            for j in range(8):
                z=(j-3.5)*2.875
                plate((1.893*side,-1.635,z),(.089,.247,.089),RIB,.008)
                button((1.934*side,-1.637,z),side,SLATE,.023,'x')
                plate((1.916*side,-1.247,z),(.037,.346,.11),DARK,.004)
                for h in [-1.135,-1.353]:
                    button((side*1.932,h,z),side,IRON,.018,'x')
    lacing()

def clamp(seat,sign,z):
    # A folded spring plate bridges the inside of the rail foot. Its
    # outer heel rests on the chair. A stepped hex screw pins the arch.
    leaf=[(.042,-1.093),(.058,-1.101),(.117,-1.088),(.157,-1.118),
          (.181,-1.118),(.181,-1.094),(.146,-1.064),(.093,-1.064),(.04,-1.081)]
    v.panel([(seat+sign*x,y) for x,y in leaf],z,.108,RUST)
    x=seat+sign*.132
    s.cylinder(x,-1.074,z,[(.0,0,''),(.0,.045,IRON),(.018,.045,IRON),
                   (.018,.036,STEEL),(.042,.036,SLATE),(.05,.028,STEEL),(.05,0,IRON)],6)

def ties():
    rng=random.Random(829)
    for i in range(36):
        z=(i-17.5)*23./36.
        tint=WOOD[rng.randrange(len(WOOD))]
        x=rng.uniform(-.031,.031)
        w=rng.uniform(2.314,2.38)
        d=rng.uniform(.223,.248)
        plate((x,-1.194,z),(w,.111,d),tint,.009)
        if not s.lod:continue
        for side in (-1,1):
            seat=side*.726
            box((seat,-1.129,z),(.398,.024,.207),TRACK)
            if s.lod==2:
                for sign in [-1,1]:clamp(seat,sign,z)

if __name__=='__main__':
    v.bake([('Deck',deck,(),(0,0,0)),('Ties',ties,(),(0,0,0))],'Elevated Track')
