"""Gas City rooftop lifts. Run in the same Blender / bpy environment as rooftops.py.

Dimensions in metres, +Y up and +X towards the lifting end. The mast runs
through a well in two concrete decks. Keep the truss, rope and obstruction
lights on every mesh. Only the close-up fittings drop out with distance.
"""
import math
from metalwork import Machine, X, Y, Z

PAINT, METAL, CEMENT, CAB, LAMP, RED, RIG, FALL, SCREEN = range(1, 10)
GOLD, GREY, IRON, SKY = 'f5a423', '92999d', '384453', '315365'
STRIPE, FENCE, WHITE, CYLINDER = 'ed5128', 'ce5829', 'e8deca', '192938'


def column(w, a, b, diameter, hue=GOLD, code=PAINT):
    w.tube("Structural member", (a, b), diameter * .5, hue, code,
           n=w.count(4, 5, 8), flat=True)


def sites(w):
    # Concrete floors around the crane well with formwork along two edges.
    for level in range(2):
        y = level * 3.08
        for side in (-1, 1):
            for s in (-1, 0, 1):
                w.plate("Slab column", (side*3.67, y+1.54, s*3.67),
                        (.43, 3.08, .43), 'a6a094', CEMENT, .027)
            w.plate("Core", (0, y+1.54, side*3.67), (.43, 3.08, .43), 'b0a799', CEMENT)
            w.plate("Deck", (side*3.062, y+2.92, 0), (3.126, .32, 9.25), 'ccc4b1', CEMENT)
            w.plate("Deck", (0, y+2.92, side*3.062), (3, .32, 3.126), 'ccc4b1', CEMENT)
            w.plate("Safety screen", (side*4.55, y+3.59, 0), (.096, 1.02, 9.14), FENCE, SCREEN)
            w.plate("Safety screen", (0, y+3.59, side*4.55), (9.14, 1.02, .096), FENCE, SCREEN)
            if w.lod:
                for i in range(-3, 4):
                    for x, z in [(side*4.585, i*1.48), (i*1.48, side*4.585)]:
                        w.plate("Post", (x, y+3.68, z), (.068, 1.24, .068), IRON, METAL)
                w.plate("Kick plate", (side*4.63, y+3.176, 0), (.051, .192, 9.25), GOLD, PAINT)
                w.plate("Kick plate", (0, y+3.176, side*4.63), (9.25, .192, .051), GOLD, PAINT)
            for z in [-3.5, 3.5]:
                w.plate("Corner flood", (side*4.21, y+2.62, z), (.50, .22, .41), WHITE, LAMP)
                if w.lod:
                    column(w, (side*3.67, y+3.08, z), (side*3.67, y+4.55, z), .12, IRON, METAL)
        if w.lod:
            w.plate("Access", (-2.52, y+1.49, 0), (1.56, .25, 4.2), GREY, METAL, .016, .826, X)
    w.plate("Materials", (-2.56, 6.63, -2.63), (2.19, .94, 2.), WHITE, CEMENT)
    for i in range(w.count(1, 4, 8)):
        w.plate("Form boards", (2.86, 6.244+.171*i, .0), (1.29, .164, 4.23), '97653a', METAL)
    w.plate("Tower seat", (0, .19, 0), (3.73, .38, 3.73), IRON, METAL)


PIVOT = 29.6


def mast(w):
    span = 2.8
    high = span * 10
    r = .964
    for i in (-r, r):
        for j in (-r, r):
            w.plate("Mast", (i, high*.5, j), (.219, high, .219), GOLD, PAINT)
    for k in range(10):
        y = k * span
        a = r if k % 2 else -r
        for z in [-r, r]:
            column(w, (-a, y, z), (a, y+span, z), .182)
            column(w, (z, y, a), (z, y+span, -a), .182)
            w.plate("Collar", (0, y, z), (2.12, .174, .19), GOLD, PAINT)
            w.plate("Collar", (z, y, 0), (.19, .174, 2.12), GOLD, PAINT)
        if w.lod:
            w.plate("Rest landing", (.13, y+.044, 0), (1.25, .089, 1.83), GREY, METAL)
            for i in [-.32, .32]:
                column(w, (i, y, -.71), (i, y+span, -.71), .076, IRON, METAL)
            if w.lod == 2:
                for i in range(8):
                    w.plate("Ladder rung", (0, y+.35*i, -.71), (.69, .049, .049), GREY, METAL)
    w.plate("Bearing seat", (0, high, 0), (2.55, .49, 2.55), GOLD, PAINT, .06)
    w.flange("Turntable", (0, high+.47, 0), .53, 1.17, IRON, METAL, Y)
    w.plate("Slewing platform", (0, high+1.04, .31), (3.51, .61, 4.98), GOLD, PAINT, .05)
    w.plate("Operator booth", (1., high+2.32, 1.74), (2.39, 2.12, 1.68), SKY, CAB, .15)
    for y in [high+1.4, high+3.35]:
        w.plate("Cab sill", (1., y, 1.74), (2.62, .248, 1.84), WHITE, METAL, .058)
    if w.lod:
        for x in [-.17, 1.09, 2.17]:
            for z in [.91, 2.53]:
                w.plate("Cab mullion", (x, high+2.43, z), (.10, 2., .124), WHITE, METAL)
        for side in [-1, 1]:
            for i in range(6):
                w.plate("Walkway stanchion", (-9.+1.33*i, PIVOT+.63, side*1.01),
                        (.067, 1.22, .067), GREY, METAL)
            w.plate("Guard rail", (-5.68, PIVOT+1.22, side*1.01), (6.8, .07, .07), GREY, METAL)

def boom(w, raised):
    theta = math.radians(33 if raised else 0)
    length = 30.6
    top = PIVOT + 7.5
    def jib(s, y=0, z=0):
        return (math.cos(theta)*s-math.sin(theta)*y, PIVOT+math.sin(theta)*s+math.cos(theta)*y, z)

    w.plate("Counter jib", (-5.63, PIVOT-.25, 0), (10.86, .58, 2.24), GOLD, PAINT, .061)
    w.plate("Winch house", (-5.5, PIVOT+.76, 0), (4.37, 1.51, 1.76), WHITE, METAL, .08)
    for i in range(4):
        w.plate("Counterweight", (-10.65+i*.72, PIVOT+.12, 0),
                (.685, 2.73, 2.16), '938e80', CEMENT, .04)
    for side in (-1, 1):
        w.plate("Side panel", (-5.53, PIVOT+.79, side*.896), (3.57, .889, .055), STRIPE, METAL)
        if w.lod:
            for i in range(6):
                w.plate("Panel slash", (-6.72+i*.462, PIVOT+.79, side*.942),
                        (.19, .87, .066), WHITE, METAL, .0, -.46, Z)
        for i in [-1., 1.]:
            column(w, (i*1.63, PIVOT-.15, side*.946), (-.69, top, side*.43), .246)
        column(w, (-.69, top, side*.43), (-10., PIVOT+1.41, side*.7), .101, IRON, RIG)
        if raised:
            column(w, (-.69, top, side*.43), jib(length, .67, side*.35), .102, IRON, RIG)
        else:
            for anchor in [14., 27.2]:
                column(w, (-.69, top, side*.43), jib(anchor, .31, side*.57), .092, IRON, RIG)
    w.plate("Stay head", (-.69, top, 0), (.814, .52, 1.36), GOLD, PAINT)
    for p in [(-.69, top+.47, 0), (-10.62, PIVOT+1.7, 0), jib(length, 1.77)]:
        w.flange("Hazard light", p, .48, .244, 'ff4532', RED, Y, n=w.count(5, 7, 10))

    for y, z in [(0,-.68), (0,.68), (1.413,0)]:
        column(w, jib(0,y,z), jib(length,y,z), .212)
    bays = 18
    delta = length/bays
    for i in range(bays+1):
        u = delta*i
        column(w, jib(u, 0, -.68), jib(u, 0, .68), .115)
        if i == bays:
            for side in [-.68, .68]:
                column(w, jib(u,0,side), jib(u,1.413), .139)
            continue
        a,b = (u, u+delta) if i%2 else (u+delta,u)
        for z in [-.68,.68]:
            column(w, jib(a,0,z), jib(b,1.413), .142)
            if w.lod:
                column(w, jib(a,0,z), jib(a,1.413), .093)
        if w.lod:
            column(w, jib(a,0,-.68), jib(b,0,.68), .091)
        if i in (2, 9, 16):
            w.plate("Work light", jib(u,-.115), (.419, .31, .834), WHITE, LAMP)
    # Hook and rope have their pivot at the bottom of the trolley.
    u = length if raised else 17.
    x,y,z = jib(u)
    w.plate("Trolley", (x, y-.2, z), (1.334, .47, 1.72), IRON, METAL, .088)
    low = y-(21. if raised else 9.73)
    for side in (-1,1):
        column(w, (x+.21*side,y-.42,0), (x+.21*side,low,0), .069, CYLINDER, FALL)
    w.plate("Hook block", (x, low, z), (1.09, 1.31, .642), GOLD, FALL, .094)
    for i in [-1,1]:
        w.plate("Black chevron", (x+.185*i, low, z), (.16, 1.22, .672), CYLINDER, FALL, .0, -.38, Z)
    w.pipe("Hook", [(x,low-.49,0),(x-.27,low-1.21,0),(x+.26,low-1.32,0),
                    (x+.38,low-1.04,0)],.123,IRON,FALL,n=w.count(4,6,10))


if __name__ == "__main__":
    for name, raised in [("TowerCrane",False), ("LuffingCrane",True)]:
        for lod in range(3):
            w = Machine(name, lod)
            sites(w)
            mast(w)
            boom(w, raised)
            w.contact(.98,.54,skip=(LAMP,RED,CAB))
            w.export()
