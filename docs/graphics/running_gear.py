"""TOOT 01 running gear. Link pitch 201 mm. Wheels face right (+X)."""
import sys
from math import sin, cos, pi, tau
from metalwork import (
    Machine, X, Y, COAT, DARK, BARE, RUBBER, BRASS, AQUA, DEEP, SEA,
    SHADE, OCHRE, IRON, STEEL, RIM, GILT, SOOT, TIRE, TREAD
)


def shoe(w):
    # The local top of each pad faces inwards around the entire belt.
    # The outside running face lies 78 mm below the pin centre.
    w.plate('Drop forging',(0,.002,0),(.718,.069,.181),IRON,DARK,.008)
    for s in (-1,1):
        w.plate('Isolator pad',(s*.146,-.049,0),(.258,.055,.151),TREAD,RUBBER,.008)
        w.plate('Cleat',(s*.147,-.07,.0),(.261,.016,.035),STEEL,BARE,0,s*.143,Y)
        w.plate('Connector bar',(s*.373,0.,0),(.064,.088,.168),STEEL,BARE,.009)
        if w.lod:
            w.flange('Hinge pin',(s*.394,.0,-.058),.047,.034,IRON,DARK,X,n=w.count(5,6,8))
        if w.lod==2:
            w.rivet((s*.418,.0,-.058),.024,(s,0,0),RIM)
            w.plate('Wear insert',(s*.324,-.054,.01),(.059,.037,.089),STEEL,BARE)
    w.loft('Inner guide',[[(-r,y,-d),(r,y,-d),(r,y,d),(-r,y,d)] for y,r,d in
            [(.031,.037,.064),(.095,.018,.031)]],IRON,BARE,flat=True)


def tyre(w, radius, end=False):
    n = w.count(14,28,52)
    for s in (-1,1):
        w.lathe('Solid twin tyre',[(s*t,q*radius) for t,q in [
            (.058,.866),(.058,.953),(.077,1),(.238,1),(.266,.955),(.271,.88),(.255,.84)]],
            TIRE,RUBBER,axis=X,sides=n)
        if w.lod:
            w.bead('Cast bead',(.269*s,0,0),radius*.916,.0068,TREAD,RUBBER,X,n=n,m=4)
        if w.lod==2 and end:
            w.bead('Sidewall key',(.268*s,0,0),radius*.893,.004,'858077',RUBBER,X,n=n,m=4)
    w.lathe('Fluted centre',[(-.254,.825*radius),(-.235,.886*radius),(-.061,.867*radius),
            (-.048,.697*radius),(.048,.697*radius),(.061,.867*radius),(.235,.871*radius),
            (.274,.836*radius),(.274,.778*radius),(.249,.694*radius),(.21,.66*radius),
            (.209,.38*radius),(.25,.34*radius)],SHADE,COAT,axis=X,sides=n)


def face(w, r, count=8):
    n = w.count(14,30,52)
    w.lathe('Painted face',[(.201,.71*r),(.226,.73*r),(.266,.694*r),(.258,.6*r),
            (.243,.542*r),(.246,.394*r),(.297,.321*r),(.298,.246*r)],SEA,COAT,axis=X,sides=n)
    w.bead('Turned edge',(.272,0,0),.792*r,r*.024,'718480',BARE,X,n=n,m=w.count(3,5,7))
    w.flange('Axle flange',(.31,0,0),.055,.301*r,DEEP,DARK,X,n=n)
    w.flange('Grease cap',(.342,0,0),.034,.224*r,GILT,BRASS,X,n=n)
    w.rivet((.359,0,0),.131*r,X,STEEL,cap=True)
    if w.lod:
        for a in w.loop(count):
            def p(x,d,angle=a):
                return (x,r*d*sin(angle),r*d*cos(angle))
            w.flange('Hub relief',p(.252,.539),.011,r*.111,SOOT,DARK,X,n=w.count(5,7,12))
            b = a+pi/count
            w.rivet(p(.264,.634,b),.054*r,X,STEEL)
            if w.lod==2:
                w.rivet(p(.337,.26),.032*r,X,RIM)
                w.bead('Dish pressing',p(.259,.539),r*.106,.005,AQUA,COAT,X,n=10,m=4)


def road(w):
    tyre(w,.314)
    face(w,.314,7)


def roller(w):
    w.flange('Upper roller',(0,0,0),.45,.144,IRON,DARK,n=w.count(10,16,25))
    for s in (-1,1):
        w.flange('Rubber return',(s*.153,0,0),.179,.178,TIRE,RUBBER,n=w.count(10,16,25))
    w.flange('Sealed bearing',(.256,0,0),.044,.114,SHADE,COAT,n=w.count(9,13,17))
    w.rivet((.278,0,0),.057,X,RIM,cap=True)


def idler(w):
    tyre(w,.568,True)
    face(w,.568,11)
    if w.lod:
        w.bead('Identification ring',(.268,0,0),.385,.009,OCHRE,COAT,X,n=w.count(12,32,56),m=5)


def sprocket(w):
    n = w.count(19,38,57)
    for s in (-1,1):
        w.flange('Sprocket ring',(s*.209,0,0),.093,.506,IRON,BARE,X,n=n)
        # Nineteen teeth. With 56 shoes there are 37 pitches on the straights.
        outline = []
        for i in range(19):
            for frac,r in [(-.5,.481),(-.28,.486),(-.145,.58),(.145,.58),(.28,.486)]:
                a = (i+frac)*tau/19
                outline.append((r*cos(a),r*sin(a)))
        w.loft('Drive teeth',[[(x*s,y,z) for y,z in outline] for x in [.225,.285]],
               '85857c',BARE,flat=True)
    w.flange('Final drive',(0,0,0),.486,.423,DEEP,DARK,X,n=n)
    w.lathe('Final drive cover',[(.28,.474),(.291,.471),(.306,.421),(.292,.397),(.294,.28),
            (.278,.211),(.272,.116)],SEA,COAT,axis=X,sides=n)
    w.bead('Gear rim',(.302,.0,.0),.439,.014,GILT,BRASS,X,n=n,m=w.count(4,5,7))
    w.flange('Hub',(.302,.0,.0),.063,.223,IRON,DARK,X,n=n)
    w.flange('Hub face',(.339,.0,.0),.031,.196,SHADE,COAT,X,n=n)
    w.flange('Access plug',(.365,.0,.0),.041,.104,GILT,BRASS,X,n=12)
    w.rivet((.38,0,0),.051,X,RIM,cap=True)
    if w.lod:
        for a in w.loop(11):
            x,y = sin(a),cos(a)
            w.flange('Bolt pocket',(.296,.341*x,.341*y),.009,.058,SOOT,DARK,X,n=w.count(5,8,12))
            w.rivet((.298,.341*x,.341*y),.027,X,STEEL)
            w.rivet((.353,.159*x,.159*y),.0215,X,RIM)
            if w.lod==2:
                b = a+pi/11
                w.rivet((.302,.46*sin(b),.46*cos(b)),.015,X,RIM)


GEAR = {'TrackShoe':shoe,'RoadWheel':road,'ReturnWheel':roller,'Idler':idler,'Sprocket':sprocket}

if __name__ == '__main__':
    for key in sys.argv[1:] or GEAR:
        for lod in range(3):
            workshop = Machine(key,lod)
            GEAR[key](workshop)
            workshop.exports(.071,.43)
