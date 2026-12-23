"""Hot Drop and Pizza Butt. All dimensions in metres, bases rest at Y=0."""
from math import cos, sin, pi, tau, sqrt
from random import Random
import sys
from fixtures import Fitting
from sculpt import rgb, mix, smooth

PAPER, INK, STEEL, BREAD, FRESH, OIL, GLAZE, PRINT = range(1, 9)
KRAFT, TOAST, MILK, TOMATO, GARNET = 'db9d63', 'be6928', 'fff2cf', 'd82c27', '801922'


def wave(x, z):
    return .45*sin(x*92+cos(z*53))+.33*cos(z*201+sin(82*x))+.22*sin(x*434-z*173)


def pizza(w, garden=False):
    # Loft individual cut wedges with slightly different expansion at the rim.
    # The bubbling top follows the same set of stations right up to the cornicione.
    sides = w.count(3, 7, 13)
    rng = Random(90 if garden else 403)
    def crispy(p):
        x, y, z = p
        t = wave(x, z)
        heat = .37+.26*t+.24*cos(42*x-71*z)
        return mix(rgb('f0b25e'), rgb('813410'), max(0, heat)*smooth(.006, .035, y))
    def cheese(p):
        x, y, z = p
        t = .44*wave(x, z)+.31*sin(97*z-43*x)+.29*cos(x*148+72*z)
        puddle = smooth(.24, 1., t)*.83+smooth(.129, .168, sqrt(x*x+z*z))*.55
        return mix(mix(rgb('ffbc4c'), rgb('ffe09a'), smooth(-1., .32, t)),
                   rgb('bc4916'), min(1., puddle))
    for j in range(8):
        phase = tau*j/8+.096
        puff = rng.uniform(.962, 1.035)
        for cake, stations in [
                ('Crumb', [(.005, .0), (.168, .0), (.185, .005), (.192, .017), (.192, .027),
                           (.186, .036), (.177, .040), (.169, .037), (.161, .028), (.140, .022), (.005, .021)]),
                ('Marinara', [(.006, .020), (.151, .020), (.168, .026), (.164, .028), (.006, .023)]),
                ('Mozzarella', [(.006, .020), (.149, .020), (.161, .029)] +
                 [(.158*(1-i/w.count(2, 7, 15)), .030) for i in range(w.count(2, 7, 15))]+[(.006, .030)])]:
            if w.lod == 0 and cake == 'Marinara':
                continue
            rings = []
            for i in range(sides+1):
                row = []
                for rad, y in stations:
                    a = phase+(i/sides-.5)*(tau/8-.00105/max(rad,.009))
                    r = rad*(1.+(puff-1.)*.52+.011*sin(11*a)+.008*cos(25*a+.7)+.005*sin(47*a))
                    x, z = r*cos(a), r*sin(a)
                    noise = wave(x, z)
                    y += (noise*.0042+cos(15*a)*.0012)*smooth(.011, .03, y)
                    if cake == 'Crumb':
                        y += smooth(.16, .19, r)*sin(23*a)*.0031
                    elif cake == 'Mozzarella':
                        y += .0028*max(.0, noise)
                    row.append((x, y, z))
                rings.append(row)
            w.loft(cake, rings,
                   {'Crumb': TOAST, 'Marinara': 'af2718', 'Mozzarella': 'ffd175'}[cake],
                   BREAD if cake == 'Crumb' else OIL,
                   shade=crispy if cake == 'Crumb' else cheese if cake == 'Mozzarella' else None)
    # Centred on a wedge so no toppings bridge the slice cuts.
    for i in range(16):
        a = i*tau/8+.096+rng.uniform(-.045, .045)
        r = rng.uniform(.115, .139) if i < 8 else rng.uniform(.064, .080)
        x, z = r*cos(a), r*sin(a)
        h = .031+wave(x, z)*.0024
        if not garden:
            radius = rng.uniform(.0198, .0247)
            curl = rng.uniform(.004, .008)
            profiles = [(.82, -.004), (1., -.0005), (.975, .0022), (.77, .0031), (.23, .0025)]
            rings = [[(x+q*radius*cos(b), h+dy+q**4*curl*(.75+sin(3*b+i)*.31), z+q*radius*sin(b))
                     for b in w.loop(w.count(7, 13, 22))] for q, dy in profiles]
            def char(p):
                t = ((p[0]-x)**2+(p[2]-z)**2)/radius**2
                return mix(rgb('d94220'), rgb('781613'), smooth(.41, 1., t)*.86)
            w.loft('Cupped pepperoni', rings, 'b52c1e', OIL, shade=char)
            if w.lod == 2:
                for k in range(4):
                    b = rng.random()*tau
                    d = radius*rng.uniform(.26, .65)
                    w.oval('Fennel', (x+cos(b)*d, h+.0033, z+sin(b)*d),
                           (.0017, .00055, .0011), 'ed8d50', FRESH, n=5)
        else:
            if i%3 == 0:
                w.lathe('Olive round', [(-.002, .012), (.003, .016), (.011, .015),
                        (.012, .009), (.008, .007), (-.002, .007)], '352623', OIL, (x,h,z),
                        sides=w.count(7, 11, 17))
            elif i%3 == 1:
                w.oval('Tomato', (x, h, z), (.023, .008, .017), 'd53e27', OIL, n=w.count(6, 9, 14))
                if w.lod:
                    for q in range(4):
                        w.oval('Tomato seed', (x+.01*cos(q*1.57), h+.006, z+.009*sin(q*1.57)),
                               (.0025, .0016, .0018), 'ffd185', FRESH, n=5)
            else:
                for side in [-1, 1]:
                    w.tube('Cut pepper', [(x+side*.0158*cos(b), h+.004+.003*sin(3*b),
                           z+.019*sin(b)) for b in [pi*(k/w.count(4,7,10)-.5) for k in range(w.count(4,7,10)+1)]],
                           .005, '479234', FRESH, n=w.count(4, 6, 8))
    for i in range(w.count(0, 18, 49)):
        a, r = i*2.399, .145*sqrt(rng.random())
        x, z = cos(a)*r, sin(a)*r
        w.oval('Blister', (x, .031+wave(x,z)*.0038, z), (rng.uniform(.003, .012), .0028, .005),
               rng.choice(('ec882b', 'ffe299', 'f4b43a', 'ba4e18')), OIL, n=w.count(4, 5, 7))
        if i%2 == 0:
            w.oval('Basil', (x+.008, .032, z+.006), (.0045, .0018, .0024), '497634', FRESH, n=5)


def pan(w):
    w.lathe('Black steel', [(0.,.178),(.001,.191),(.003,.196),(.019,.204),(.034,.208),(.035,.205),
            (.029,.202),(.009,.194),(.006,.187),(.006,.163)], '4a4241', STEEL, sides=w.count(20,42,84))
    w.tube('Rolled lip',[(.207*cos(a),.034,.207*sin(a)) for a in w.loop(w.count(20,42,84))],
           .003, '89817b', STEEL, loop=True, n=w.count(4,6,8),ref=(0,1,0))
    if w.lod:
        for a in w.loop(12):
            w.lathe('Rivet',[(0,.003),(.0015,.0031),(.002,.002)], 'ac9e90', STEEL,
                    (.202*cos(a),.019,.202*sin(a)), (cos(a),0,sin(a)), sides=7)


def carton(w):
    # Two separate trays. The second seat and the moving lid have their own
    # inner returns. The rolled board, not the pizza, carries the lid.
    for tier in range(2):
        y = tier*.094
        w.bevel('Corrugated base',(0,y+.004,0),(.642,.008,.642),KRAFT,PAPER,.037,.001)
        for side in (-1,1):
            w.bevel('Dust flap',(side*.313,y+.048,0),(.014,.084,.581),KRAFT,PAPER,.004,.001)
            w.bevel('Locking flap',(0,y+.048,side*.313),(.582,.084,.014),KRAFT,PAPER,.005,.001)
            for axis in (-1,1):
                outline=[(side*.283,axis*.320),(side*.321,axis*.282),(side*.311,axis*.272),(side*.273,axis*.310)]
                w.loft('Mitre',[[(x,dy+y,z) for x,z in outline] for dy in (.007,.09)],KRAFT,PAPER,flat=True)
                if w.lod and axis == 1:
                    for z in (.138,-.138):
                        w.lathe('Vented steam port',[(.319,.010),(.3207,.0096)],'663417',INK,
                                (0,y+.048,z), (side,0,0), sides=10)
        w.bevel('Front print',(0,y+.048,.3206),(.578,.069,.002),TOMATO,INK,.006,.0005,True)
        if w.lod:
            w.print_type('PIZZA BUTT', (0,y+.048,.3225), .262, .037, MILK,PRINT)
            for s in (-1,1):
                for i in range(6):
                    x = s*(.191+i*.015)
                    w.bevel('Checks',(x,y+.048+.0075*(-1)**i,.3224),(.015,.015,.0007),
                            MILK,INK,.0003,0.,True)
        if not tier:
            w.bevel('Lower lid',(0,.090,0),(.65,.008,.65),TOMATO,PAPER,.036,.001)
    w.bevel('Wax paper',(0,.104,0),(.576,.002,.58),'f8dba8',PAPER,.022,.0004)


def lid(w):
    # Origin is the back score. -90 degrees opens towards the customer.
    w.bevel('Die-cut lid',(0,.0,.321),(.654,.009,.654),TOMATO,PAPER,.043,.001)
    w.bevel('Reverse liner',(0,-.005,.321),(.637,.002,.632),'fadcab',PAPER,.039,.0004)
    w.bevel('Locking tongue',(0,-.014,.644),(.185,.027,.005),'ac2721',PAPER,.002,.0006)
    for s in (-1,1):
        w.bevel('Fold',(s*.324,-.016,.316),(.006,.033,.552),'b1201c',PAPER,.002,.0005)
        z = .073 if s==1 else .569
        w.bevel('Border',(0,-.0069,z),(.521,.0014,.025),TOMATO,INK,.008,0.)
        if w.lod:
            for i in range(15):
                w.bevel('Check',((i-7)*.033,-.008,z+.006*(-1)**i),(.017,.001,.012),MILK,INK,.0005,0.)
    for sign in (-1,1):
        face = 'up' if sign==1 else 'down'
        c = MILK if sign==1 else TOMATO
        # Plate, racing stripes and original lettering on both faces.
        w.lathe('Plate',[(0,.195),(.001,.199)], c, INK,(0,sign*.007,.321),(0,sign,0),sides=w.count(20,44,72))
        w.lathe('House red',[(0,.180),(.001,.18)],GARNET,INK,(0,sign*.0084,.321),(0,sign,0),sides=w.count(20,44,72))
        if w.lod:
            w.print_type('PIZZA',(0,sign*.0105,.321-sign*.058),.258,.096,MILK,PRINT,face)
            w.print_type('BUTT',(0,sign*.0105,.321+sign*.054),.241,.1,'ffbe4d',PRINT,face)
            for s in (-1,1):
                for i in range(3):
                    w.bevel('Speed stripe',(s*.234,sign*.009,.321+(i-1)*.041),
                            (.053 if i!=1 else .094,.002,.015),c,INK,.006,0.)
        if w.lod==2:
            w.print_type('GAS CITY',(0,sign*.0105,.321+sign*.134),.125,.019,MILK,PRINT,face)


RECIPES = {'Pepperoni':pizza, 'Garden':lambda w:pizza(w,True), 'BlackPan':pan, 'HotDrop':carton, 'Fold':lid}

def bake(recipes):
    for key in sys.argv[1:] or recipes:
        for lod in range(3):
            w = Fitting(key, lod)
            recipes[key](w)
            w.contact(.032,.48,skip=(PRINT, INK))
            w.export()


if __name__ == '__main__':
    bake(RECIPES)
