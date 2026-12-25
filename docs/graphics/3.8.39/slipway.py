"""Gas City small craft, in metres. X points at the stem, Y up, Z starboard.
Bake with Blender Python in the project root and pack with graphics/import.gd.
"""
from math import sin, cos, atan2, pi, hypot, tau, sqrt
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).parent))
from districts import Panel, X, Y, Z
from mathutils import Vector
import wheelhouse

# Runtime materials in vessel.gdshader.
COAT, BAND, STEEL, BOOT, ROPE, PANE, DECK, LAMP, CLOTH, PENNANT, WING = range(1, 12)
CREAM, POLAR = 'e6e1d4', 'f7f5e7'
LIVERY = 'ffffff'
NIGHT, TAR = '162632', '21232a'
SEAL, WINDOW, RUBBER = '24292b', '193044', '242931'
SILVER, PEWTER = 'c5c9c9', '687479'
MAHOGANY, TEAK, SLAT = '79462f', 'a57245', 'c3996e'
SUNSET, NAVY = 'df4c1a', '254564'
GOLD, WARM = 'b48b54', 'ffe0a6'


def clamp(x):
    return min(1., max(0., x))


def stations(n):
    return [i / n for i in range(n + 1)]


def perimeter(start, end, w, r, n):
    # A horizontal rounded deck outline.
    return [(x + r*cos(t), z + r*sin(t))
            for i,(x,z) in enumerate(((end-r,w-r),(start+r,w-r),
                                       (start+r,r-w),(end-r,r-w)))
            for t in [(i+u)*pi/2 for u in stations(n)]]


def tie(w, a, b, radius=.018, c=SILVER, slot=STEEL, name='Pushpit'):
    w.tube(name, [a,b], radius, c, slot, n=w.count(4,5,7))


class Boat(Panel):
    def __init__(self, name, level):
        super().__init__(name, level)
        self.big = name == 'IslandFerry'
        self.l = 10.8 if self.big else 6.5
        self.b = 2.88 if self.big else 1.94
        self.base = 1.822 if self.big else 1.28

    def gunwale(self, u):
        # Develop a broad stern, fine bow and rising sheer.
        a = .172 * (1-u)**7 + .071 * abs(2*u-1)**3
        width = self.b * (1-a-.509*u**4.7-.414*u**10.4)
        y = self.base + .115*(1-u)**5 + (.53 if self.big else .47)*u**4
        return Vector(((2*u-1)*self.l, y, width))

    def rim(self, x, side, extra=.0, height=.0):
        p = self.gunwale((1+x/self.l)/2)
        return Vector((p.x, p.y+height, (p.z+extra)*side))

    def station(self, u, h):
        # Normalised distance down from sheer to the boot stripe.
        x, y, z = self.gunwale(u)
        stem = clamp((u-.44)/.56)
        flare = .066+.22*stem*stem
        return Vector((x*(1.-.018*h)-self.l*.075*stem**3*h,
                       y*(1.-h)+.31*h,
                       z*(1.-flare*(.41*h+.59*h*h))))


def shell(w):
    us = stations(w.count(14,36,60))
    sides = [(.0,.188,CREAM,COAT),(.188,.227,LIVERY,BAND),
             (.227,.304,CREAM,COAT),(.304,1.,LIVERY,BAND),
             (1.,1.218,NIGHT,BOOT)]
    if not w.lod:
        sides = [(.0,.304,CREAM,COAT),(.304,1.,LIVERY,BAND),(1.,1.218,NIGHT,BOOT)]
    # The paint changes at the shared edges of adjacent strakes.
    for side in (-1,1):
        def point(u, d, extra=0.):
            p = w.station(u,d)
            return (p.x, p.y, (p.z+extra)*side)
        for a,b,c,slot in sides:
            layers = w.count(1,2,4) if a==.304 else 1
            for j in range(layers):
                top, low = a+(b-a)*j/layers, a+(b-a)*(j+1)/layers
                verts = [point(u,d) for u in us for d in (top,low)]
                quad = [(i,i+1,i+3,i+2)[::side] for i in range(0,len(verts)-2,2)]
                w.add('Welded strake',verts,quad,c,slot)
        # The underwater run narrows through two chines into the keel.
        def bottom(u):
            x,y,z = point(u,1.218)
            return [(x,y,z),(x*.983,y-.34,z*.83),(x*.941,-.831,z*.38),
                    (x*.914,-1.087,side*.024),(x*.916,-.753,side*.024),
                    (x*.98,y+.08,z*.36)]
        w.loft('Antifouling coat',[bottom(u) for u in us],'722821',BOOT)
        for u in (0.,1.):
            for a,b,c,slot in sides:
                x1,y1,z1 = point(u,a)
                x2,y2,z2 = point(u,b)
                w.add('Transom',[(x1,y1,0),(x1,y1,z1),(x2,y2,z2),(x2,y2,0)],
                      [(0,1,2,3)],c,slot,flat=True)
            w.add('Stern plating',bottom(u)[:4] + [(bottom(u)[3][0],-1.087,0),
                  (bottom(u)[0][0],bottom(u)[0][1],0)],[(0,1,2,3,4,5)],'722821',BOOT,flat=True)
        # Continuous rubbing strake plus return rail.
        for d,r,c,slot in [(.1,.063,TAR,BOOT),(.0,.037,SILVER,STEEL)]:
            w.tube('Rubbing rail',[point(u,d,.007) for u in us],r,c,slot,n=w.count(4,5,8))
        if w.lod:
            w.tube('Stainless insert',[point(u,.094,.065) for u in us],.019,SILVER,STEEL,n=5)
            w.tube('Boot pinstripe',[point(u,.965,.007) for u in us],.013,CREAM,COAT,n=5)
        wall = .86 if w.big else .545
        path = us if w.big else [u for u in us if u>=.36]
        def railing(u,t):
            return w.rim((u*2-1)*w.l,side,-.042,t*wall)
        for t in ([1.,.493] if w.lod else [1.]):
            w.tube('Coaming guard',[railing(u,t) for u in path],.025 if t==1. else .013,
                   SILVER,STEEL,n=w.count(4,6,8))
        for u in stations(16 if w.big else 10):
            if (w.big or .4<=u<1.) and (w.lod or int(u*16)%2==0):
                tie(w,railing(u,0),railing(u,1),.023)
        if w.big:
            for t in ([1.,.493] if w.lod else [1.]):
                end = railing(0,t)
                tie(w,end,(end.x,end.y,0),.021)
        if not w.lod:
            continue
        # Inset portholes fitted to the camber of each station.
        for x in ([-6.96,-5.41,-3.86,-2.31,-.76,.79,2.34] if w.big else [-3.28,-1.99,-.70,.59,1.88]):
            u=(1+x/w.l)/2
            a=Vector(point(u,.568 if w.big else .425))
            tangent = Vector(point(u+.002,.5))-Vector(point(u-.002,.5))
            angle = tangent.cross(Vector(point(u,.4))-Vector(point(u,.6))).normalized()*side
            r=.142 if w.big else .111
            w.flange('Scuttle',a+angle*.018,.024,r,WINDOW,PANE,angle,n=w.count(8,10,16))
            if w.lod:
                w.bead('Portlight',a+angle*.027,r,.021,SILVER,STEEL,angle,n=w.count(8,10,16),m=5)
    for t in (0.,.1):
        p=w.station(0,t)
        tie(w,(p.x,p.y,p.z),(p.x,p.y,-p.z),.064 if t else .037,
            TAR if t else SILVER,BOOT if t else STEEL)
    p=w.gunwale(1.)
    tie(w,(p.x,p.y,0.),(p.x-.057,p.y+(.86 if w.big else .545),0),.032)
    def foredeck(u):
        x,y,z=w.gunwale(u)
        return [(x,y,z),(x,y,-z),(x,y-.035,-z),(x,y-.035,z)]
    w.loft('Weather deck',[foredeck(u) for u in us],SLAT,DECK,flat=True)
    w.panel('Keel',(0,-1.024,0),(w.l*1.846,.248,.224),'5b2920',BOOT,.052)


def body(w,name,levels,paint=CREAM,slot=COAT):
    # A deckhouse can have a raked windscreen and flare in plan.
    rings=[[(x,y,z) for x,z in perimeter(a,b,width,r,w.count(1,3,6))]
           for y,a,b,width,r in levels]
    if name in ('Wheelhouse sill','Lower saloon','Hard chine'):
        # Turn the coaming down inside the cabin. Closing the prism at
        # the window sills would slice the seats off at shoulder level.
        y,a,b,width,r=levels[-1]
        deck={'Wheelhouse sill':4.168,'Lower saloon':1.994,'Hard chine':1.416}[name]
        for h in [y,deck]:
            rings.append([(x,h,z) for x,z in perimeter(a+.088,b-.088,width-.088,
                         r-.088,w.count(1,3,6))])
    w.loft(name,rings,paint,slot,flat=True)


def frame(w,center,width,height,border,depth,side=1,vertical=False,
          paint=POLAR,slot=COAT,curvature=.088,open_pane=False):
    # Rectangular glazing set back inside a raised, radiused frame.
    x,y,z=center
    c=min(height*.31,width*.35,curvature)
    def band(d,f):
        a=width/2.-d
        b=height/2.-d
        shape=perimeter(-a,a,b,max(.006,c-d*.6),w.count(1,2,4))
        return [(x+side*f,y+v,z+u) if vertical else (x+u,y+v,z+side*f) for u,v in shape]
    if not w.lod:
        w.add('Glazing',band(.0,.017),[tuple(range(8))],WINDOW,wheelhouse.GLAZED if open_pane else PANE,flat=True)
        return
    if w.lod:
        w.loft('Pressed window surround',[band(0.,0.),band(.005,depth),band(border,depth),
               band(border+.006,.014)],paint,slot,loop=True)
    if open_pane:
        w.add('Tinted glass',band(.0,.017),[tuple(range(4*w.count(2,3,5)))],WINDOW,wheelhouse.GLAZED,flat=True)
    else:
        w.loft('Tinted pane',[band(border,.007),band(border,.017)],WINDOW,PANE,flat=True)


def cabin(w,top,back,nose,beam,depth,rake,windows):
    # Dark mullions separate individual panes across the curved corners.
    y0,y1=top-depth,top
    aft=back+.052
    curve=.49 if w.big else .356
    bottom=perimeter(back,nose,beam,curve,w.count(1,3,6))
    top_edge=perimeter(aft,nose+rake,beam,curve,w.count(1,3,6))
    glass=[(x,y0,z) for x,z in bottom]+[(x,y1,z) for x,z in top_edge]
    n=len(bottom)
    w.add('Bridge glass',glass,[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],
          WINDOW,wheelhouse.GLAZED,flat=True)
    for side in (-1,1):
        for u in stations(windows):
            start=back+curve+u*(nose-back-2*curve)
            end=aft+curve+u*(nose+rake-aft-2*curve)
            tie(w,(start,y0,side*beam),(end,y1,side*beam),.041,NIGHT,COAT,'Pillar')
        for a in ([.32,.71] if w.lod else [.55]):
            for i in [0.,1.]:
                dx=sin(a*pi/2.)*curve
                z=side*(beam-curve+cos(a*pi/2.)*curve)
                start=back+curve-dx if i==0. else nose-curve+dx
                end=aft+curve-dx if i==0. else nose+rake-curve+dx
                tie(w,(start,y0,z),(end,y1,z),.035,NIGHT,COAT,'Wraparound post')
    for i in [-1,1]:
        x0=back if i==-1 else nose
        x1=aft if i==-1 else nose+rake
        for u in stations(3):
            z=(beam-curve)*(2*u-1.)
            tie(w,(x0,y0,z),(x1,y1,z),.039,NIGHT,COAT,'Front frame')
        if w.lod and i==1:
            for s in (-1,0,1):
                z=s*.665*(beam-curve)
                tie(w,(x1+.024,y1,z+.19),(x0+rake*.41+.027,y0+depth*.41,z-.12),.016,TAR,BOOT,'Pantograph')
                tie(w,(x0+rake*.19+.036,y0+depth*.19,z-.12),
                      (x0+rake*.77+.036,y0+depth*.77,z-.12),.024,TAR,BOOT,'Wiper blade')
    body(w,'Seal',[(top-.012,aft-.052,nose+rake+.072,beam+.05,curve),
         (top+.065,aft-.052,nose+rake+.072,beam+.05,curve)],NIGHT,BOOT)
    body(w,'Visor',[(top+.03,aft-.075,nose+rake+.16,beam+.11,curve),
         (top+.11,aft-.21,nose+rake+.29,beam+.153,curve),
         (top+.185,aft-.16,nose+rake+.26,beam+.093,curve),
         (top+.223,aft-.12,nose+rake+.16,beam-.043,curve)],POLAR)


def saloon(w):
    # Main deck side glazing. Keep the bow deck clear of the narrower forebody.
    body(w,'Lower saloon',[(1.761,-9.387,5.42,2.134,.392),
         (2.664,-9.387,5.42,2.134,.392)],POLAR)
    body(w,'Rain gutter',[(3.913,-9.67,5.74,2.32,.42),
         (3.982,-9.784,5.962,2.375,.43)],NIGHT)
    body(w,'Promenade',[(3.98,-9.78,5.954,2.431,.414),
         (4.134,-9.692,5.874,2.344,.439)],CREAM)
    body(w,'Sundeck',[(4.128,-9.585,-.705,2.264,.361),
         (4.156,-9.569,-.716,2.26,.363)],TEAK,DECK)
    for side in (-1,1):
        for i in range(11):
            x=-8.312+1.267*i
            frame(w,(x,3.227,side*2.141),1.19,1.195,.034,.043,side,False,SILVER,STEEL,.132,True)
        for y,paint,slot in [(2.53,LIVERY,BAND),(2.442,NIGHT,COAT)]:
            w.panel('Signwriter stripe',(-1.985,y,side*2.139),(13.952,.067,.021),paint,slot)
        for end in [-1,1]:
            x=5.42 if end==1 else -9.387
            frame(w,(x,3.232,side*1.177),.923,1.142,.037,.053,end,True,PEWTER,STEEL)
        for x in (-8.294,-5.166,-2.038,1.09,4.218):
            if w.lod:
                w.panel('Walkway light',(x,3.89,2.26*side),(.38,.062,.113),WARM,LAMP,.018)
    x=-9.429
    w.panel('Aft door gasket',(x,2.949,0),(.093,2.03,1.21),NIGHT,BOOT,.029)
    w.plate('Hatch',(x-.045,2.94,0),(.078,1.955,1.073),POLAR,COAT,.031)
    frame(w,(x-.085,3.19,0),.707,.958,.05,.043,-1,True,NIGHT)
    frame(w,(5.42,3.215,0),1.09,1.117,.043,.046,1,True,PEWTER,STEEL)
    if w.lod:
        w.panel('Threshold',(x-.091,1.973,0),(.308,.131,1.198),PEWTER,STEEL,.019)
        tie(w,(x-.138,2.641,.44),(x-.138,2.641,.27),.027,GOLD)
        for y in [2.18,2.81,3.663]:
            w.panel('Glass hatch hinge',(x-.109,y,-.539),(.042,.098,.131),SILVER,STEEL)
        w.panel('Exit sign',(x-.094,3.798,0),(.061,.132,.407),'6fb68c',LAMP)
        for i in range(6):
            w.panel('Louvre',(x-.096,2.125+.057*i,0),(.06,.031,.603),PEWTER,STEEL,.007)
    wheelhouse.lower(w)
    # Wheelhouse and pilothouse sign band above.
    body(w,'Wheelhouse sill',[(4.12,-1.41,5.001,1.879,.47),
         (4.852,-1.47,5.182,1.887,.49)])
    cabin(w,5.991,-1.467,5.16,1.825,1.153,.336,5)


def seat(w,x,y,z,length,cloth=NAVY):
    # A pair of moulded seats on a tubular frame, bolted through the deck.
    if not w.lod:
        w.panel('Bench',(x,y+.342,z),(.504,.303,length),cloth,CLOTH)
        w.panel('Back',(x-.235,y+.772,z),(.112,.583,length),cloth,CLOTH)
        return
    w.plate('Seat bun',(x,y+.44,z),(.51,.13,length),cloth,CLOTH,.057)
    w.plate('Back pad',(x-.277,y+.768,z),(.131,.553,length),cloth,CLOTH,.053,.151,Z)
    for s in (-1,1):
        u=z+s*length*.32
        if w.lod:
            w.plate('Vinyl band',(x-.286,y+.818,u),(.143,.042,length*.308),'668c98',CLOTH,.009,.151,Z)
            w.tube('Bent leg',[(x-.317,y+.824,u),(x-.187,y+.33,u),(x+.106,y+.33,u),
                   (x+.117,y+.028,u)],.032,SILVER,STEEL,n=6)
            w.panel('Foot',(x+.117,y+.027,u),(.19,.064,.117),PEWTER,STEEL,.012)
        else:
            w.panel('Support',(x,y+.214,u),(.229,.376,.102),PEWTER,STEEL)
        if w.lod==2:
            t=z+s*(length*.5+.012)
            w.pipe('Arm',[(x-.236,y+.742,t),(x+.155,y+.733,t),
                   (x+.176,y+.68,t),(x+.176,y+.401,t)],.022,SILVER,STEEL,points=2,n=6)
            w.panel('Armrest',(x-.033,y+.756,t),(.314,.043,.066),TEAK,DECK,.014)


def promenade(w):
    for s in (-1,1):
        z=2.211*s
        root=4.161
        for h in ([.411,.705,1.031] if w.lod else [1.031]):
            p=[(-1.179,root+h,z),(-9.126,root+h,z),(-9.455,root+h,s*1.907),
               (-9.458,root+h,.98+s*.428)]
            w.tube('Teak cap' if h>1. else 'Safety cable',p,.043 if h>1. else .016,
                   TEAK if h>1. else SILVER,DECK if h>1. else STEEL,n=w.count(4,6,8))
        for i in range(7):
            x=-1.324-i*1.295
            tie(w,(x,root-.03,z),(x,root+1.026,z),.026)
        tie(w,(-9.458,root,.98+s*.428),(-9.458,root+1.03,.98+s*.428),.027)
        # The gap in the rail lines up with the ladder on the transom.
        for x in [-7.767,-6.37,-4.973]:
            seat(w,x,root,1.236*s,1.261)
        x=-3.227
        w.plate('Engine trunk',(x,4.581,s*1.163),(1.339,.879,.826),CREAM,COAT,.062)
        if w.lod:
            for j in range(8):
                w.panel('Stack intake',(x,4.343+.077*j,s*1.577),(1.053,.041,.044),NIGHT,BOOT,.006)
        # Thermally jacketed, raked exhaust uptakes.
        pos=(x,4.958,s*1.136)
        start=len(w.parts)
        for a,b,r,c,slot in [(-.075,.741,.366,LIVERY,BAND),(.741,.862,.373,POLAR,COAT),
                 (.862,1.178,.377,NIGHT,BOOT),(1.17,1.267,.272,PEWTER,STEEL)]:
            w.flange('Exhaust funnel',(0,(a+b)*.5,0),b-a,r,c,slot,Y,n=w.count(9,16,24))
        w.flange('Exhaust hollow',(0,1.267,0),.012,.236,'131517',BOOT,Y,n=w.count(7,14,20))
        w.move(start,pos,Z,.214)
        if w.lod:
            w.panel('Raft bracket',(-1.894,4.272,1.286*s),(.531,.227,1.318),PEWTER,STEEL)
            w.lathe('Inflatable canister',[(-.668,.108),(-.599,.231),(-.433,.274),(.433,.274),
                    (.596,.235),(.668,.108)],POLAR,COAT,(-1.942,4.597,s*1.266),Z,sides=12)
            for dz in [-.344,.344]:
                w.bead('Seam',(-1.942,4.597,s*1.266+dz),.281,.023,PEWTER,STEEL,Z,n=12,m=5)
    if not w.lod:
        return
    for s in [-1,1]:
        z=.98+.384*s
        w.tube('Ladder stile',[(-10.302,1.927,z),(-10.292,3.923,z),(-9.959,4.853,z),
               (-9.772,5.185,z),(-9.454,5.185,z)],.032,SILVER,STEEL,n=w.count(4,6,9))
    for i in range(8):
        w.panel('Ladder tread',(-10.293,2.151+i*.268,.98),(.163,.043,.783),TEAK,DECK,.009)


def life_ring(w,x,y,z):
    sign=1 if z>0 else -1
    def ring(u,r=.311,off=.0):
        return (x+r*cos(u),y+r*sin(u),z+off*sign)
    w.bead('Lifebuoy',(x,y,z),.311,.076,SUNSET,CLOTH,Z,n=w.count(12,20,28),m=w.count(4,6,8))
    if w.lod:
        for i in range(4):
            w.tube('Retroreflective tape',[ring((i+j*.18)*pi/2) for j in [-.5,0,.5]],
                   .081,POLAR,COAT,n=8)
        w.tube('Grab line',[ring(i*tau/32,.394+.044*abs(sin(i*tau/16)),.014)
               for i in range(32)],.011,CREAM,ROPE,n=4,loop=True)
        for i in [-1,1]:
            tie(w,(x+i*.12,y+.326,z),(x+i*.12,y+.444,z-sign*.128),.019)


def fenders(w):
    if not w.lod:
        return
    for s in [-1,1]:
        if w.big:
            for x in [-7.532,-1.624,3.329]:
                p=w.rim(x,s,.112,.452)
                life_ring(w,*p)
        for x in ([-8.551,-3.79,.264,3.711] if w.big else [-4.967,-2.29,.45]):
            p=w.rim(x,s,.097,-.21)
            f=.93 if w.big else .698
            w.lathe('Inflatable fender',[(h*f,r) for h,r in
              [(-1.,.038),(-.91,.108),(-.82,.138),(-.191,.142),(-.083,.11),(.012,.032)]],
              RUBBER if w.big else CREAM,BOOT,p,Y,sides=w.count(6,9,14))
            stop=tuple(p+Vector((0.,1.062 if w.big else .29,-s*.154)))
            tie(w,p,stop,.018,SLAT,ROPE,'Eye splice')
            if w.lod:
                for dz in [-.799,-.223]:
                    w.bead('Moulding rib',p+Vector((0,dz*f,0)),.139,.012,PEWTER if w.big else NAVY,
                           BOOT,Y,n=9,m=4)


def launch(w):
    body(w,'Hard chine',[(1.226,-4.461,3.476,1.441,.286),
         (1.829,-4.423,3.177,1.414,.339)],POLAR)
    cabin(w,2.863,-4.391,3.184,1.331,1.071,-.79,5)
    body(w,'Sunroof',[(3.073,-3.317,1.131,1.033,.346),
         (3.149,-3.296,1.109,1.007,.362)],NIGHT,COAT)
    # Rear cockpit with a low settee. Leave the port quarter clear.
    seat(w,-5.733,1.348,.091,1.882,'c0a082')
    for s in (-1,1):
        w.panel('Quarter bulwark',(-5.274,1.541,s*1.472),(1.643,.472,.134),POLAR,COAT,.053)
        tie(w,(-4.884,1.728,s*1.487),(-3.526,2.922,s*1.414),.095,LIVERY,BAND,'Arch')
        w.plate('Swimming platform',(-6.576,.396,s*.644),(.884,.121,1.302),TEAK,DECK,.057)
        if w.lod:
            tie(w,(-6.871,.331,s*.718),(-6.186,-.122,s*.718),.038)
            for i in range(4):
                w.panel('Step groove',(-6.84+.156*i,.459,s*.662),(.026,.004,1.185),MAHOGANY,DECK)
            w.plate('Bow pad',(4.214,1.568,s*.394),(1.237,.214,.731),CREAM,CLOTH,.075,.137,Z)


def foredeck(w):
    x=8.371 if w.big else 5.436
    y=w.rim(x,1).y
    # Windlass with two warping heads and bow roller.
    w.panel('Windlass bed',(x,y+.047,0.),(.612,.127,.584),PEWTER,STEEL,.031)
    w.flange('Gear case',(x,y+.22,0.),.372,.191,CREAM,COAT,Z,n=w.count(7,12,18))
    for s in (-1,1):
        w.flange('Gypsy',(x,y+.22,s*.245),.162,.101,SILVER,STEEL,Z,n=w.count(6,12,18))
        if w.lod:
            w.flange('Lip',(x,y+.22,s*.326),.038,.15,PEWTER,STEEL,Z,n=10)
        for u in ([.072,.793] if w.big else [.093,.756]):
            p=w.rim((2*u-1)*w.l,s,-.211,.029)
            w.panel('Backing plate',p,(.446,.047,.231),PEWTER,STEEL,.016)
            for nv in [-1,1]:
                w.flange('Mooring bitt',p+Vector((nv*.092,.104,0)),.187,.049,SILVER,STEEL,Y,n=w.count(5,8,12))
            tie(w,p+Vector((-.171,.187,0)),p+Vector((.171,.187,0)),.041)
            if w.lod:
                for i in range(3):
                    w.bead('Coiled hawser',p+Vector((0.,.046+i*.037,0)),.14,.02,
                           SLAT,ROPE,Y,n=12,m=5)
    if w.lod:
        to=Vector((w.l-.177,w.rim(w.l-.177,1).y+.097,0))
        a=Vector((x+.31,y+.104,0))
        tie(w,a,to,.04,PEWTER,STEEL,'Rode')
        w.panel('Bow roller',to,(.413,.183,.197),PEWTER,STEEL,.053)
        if w.big:
            w.panel('Fore hatch',(6.684,2.126,0.),(.874,.253,.871),CREAM,COAT,.079)
            w.panel('Hatch insert',(6.684,2.252,0.),(.745,.038,.721),NIGHT,COAT,.015)


def equipment(w):
    x,y=(2.64,6.176) if w.big else (-2.71,3.128)
    tip=Vector((x-.285,y+1.79,0))
    tie(w,(x,y,0),tip,.067,CREAM,COAT,'Mast')
    w.flange('Anchor plate',(x,y+.03,0),.121,.158,SILVER,STEEL,Y)
    w.panel('Light bar',(x-.223,y+1.343,0),(.154,.096,2.041),NIGHT,COAT,.027)
    w.flange('Masthead',tip,.19,.118,WARM,LAMP,Y)
    u=tip+Vector((-.035,.706,0))
    tie(w,tip,u,.023)
    tie(w,(x-1.262,y,0.),u,.012,NIGHT,STEEL)
    segments=w.count(3,8,13)
    for j in range(2):
        for i in range(segments):
            def flag(t,v):
                return (u.x-1.28*t,u.y-.25*t-(.54-.39*t)*v*.5,0.)
            w.add('Signal burgee',[flag(a/segments,b) for a in (i,i+1) for b in (j,j+1)],
                  [(0,1,3,2)],POLAR if (i<segments*.307)==(j==1) else 'bf2823',PENNANT,flat=True)
    for s in [-1,1]:
        w.flange('Running light',(x-.227,y+1.462,s*.917),.169,.103,
                 'fc422b' if s<0 else '28e684',LAMP,Y)
        if w.lod:
            tie(w,(x-.298,y+1.353,s*.554),(x-.392,y+2.147,s*.614),.013)
            w.lathe('Horn',[(-.39,.048),(-.24,.054),(.19,.091),(.32,.162)],
                    SILVER,STEEL,(x+1.,y+.211,s*.591),X,sides=w.count(6,10,16))
            w.flange('Bell',(x+1.319,y+.211,s*.591),.018,.139,NIGHT,BOOT,X)
            tie(w,(x+.846,y+.017,s*.591),(x+.846,y+.216,s*.591),.037)
    # Radar blade has one pivot shared by the two sizes of boat.
    w.flange('Turntable',(x+.72,y+.158,0.),.336,.174,CREAM,COAT,Y)
    w.panel('Rotating scanner',(x+.72,y+.422,0.),(.218,.188,1.521),POLAR,WING,.043)
    w.panel('Scanner insert',(x+.836,y+.422,0.),(.026,.061,1.203),NIGHT,WING,.006)


def propellers(w):
    if not w.lod:
        return
    x=-w.l*.949
    for s in [-1,1]:
        z=w.b*.521*s
        tie(w,(x+1.687,-.582,z),(x,-.754,z),.049)
        w.flange('Propeller hub',(x,-.743,z),.31,.109,GOLD,STEEL,X,n=9)
        for i in range(4):
            start=len(w.parts)
            w.oval('Blade',(0,.226,0.),(.047,.179,.092),GOLD,STEEL,n=8)
            w.move(start,(x,-.743,z),X,i*pi/2)
        w.panel('Rudder',(x-.32,-.612,z),(.35,.89,.054),NIGHT,BOOT,.02)


for name in sys.argv[1:] or ['IslandFerry','CoastLaunch']:
    for level in range(3):
        w=Boat(name,level)
        shell(w)
        if w.big:
            saloon(w)
            promenade(w)
        else:
            launch(w)
        fenders(w)
        if w.lod:
            foredeck(w)
        equipment(w)
        propellers(w)
        wheelhouse.helm(w)
        w.contact(.296,.67,skip=(PANE,LAMP,PENNANT,WING,wheelhouse.GLAZED,wheelhouse.BULB,wheelhouse.DIAL))
        w.export()
        print(name,level,len(w.parts),'parts',flush=True)
