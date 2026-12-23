"""Pizza Butt. Run with Blender's bpy, then run pack_pizzeria.gd in Godot.
Local metres, street toward +Z, ground Y=0. The game supplies the masonry,
glass, working door and lettering. Keep the entire roof in one draw.
"""
import streetkit as s
from streetkit import box, solid, kit, site, casting, post, points_profile

out = site.out = kit.out = casting.out = s.out = s.root/'.build-tools/overnight/pizza'
out.mkdir(exist_ok=True, parents=True)
RED, RIB, HEM = 'dd3120', 'f65331', 'a21f14'
WINE, OAK, DARK = '771b22', '774328', '321e1c'
IVORY, TRIM, BULB = 'f2d79d', 'ffac35', 'ffe1a8'
CHEESE, CRUST, MEAT = 'ffbf48', 'db762f', 'ba211d'
for coat, hues in [(0,[OAK,IVORY]), (1,[RED,RIB,HEM,WINE,MEAT,CRUST]),
                   (3,[BULB,TRIM]), (4,[CHEESE]), (5,[DARK])]:
    site.labels.update({hue:coat for hue in hues})


def around(w, d, y):
    return [(x*w, y, z*d) for x,z in [(-1,-1),(1,-1),(1,1),(-1,1)]]


def hip(width, depth, low, run, rise):
    # Truncated hips have a real underside, dark drip edge and raised seams.
    w, d = width-run, depth-run
    top = low+rise
    box((0,low-.103,0),(2*width,.205,2*depth),HEM)
    box((0,low-.208,0),(2*width-.13,.042,2*depth-.13),DARK)
    box((0,low-.132,0),(2*width+.016,.044,2*depth+.016),TRIM)
    solid(around(width,depth,low)+around(w,d,top),
          [(0,1,2,3),(7,6,5,4)]+[(i,(i+1)%4,4+(i+1)%4,4+i) for i in range(4)],RED)
    box((0,top,0),(2*w+.055,.079,2*d+.055),RIB)
    for a,b in zip(around(width,depth,low),around(w,d,top)):
        post(a,b,.062,RIB,6)
    if not s.lod: return
    for side in (-1,1):
        for swap, span, length in [(False,width,depth),(True,depth,width)]:
            def point(x,offset):
                z = side*(length-offset)
                y = low+offset*rise/run+.003
                return (z,y,x) if swap else (x,y,z)
            for i in range(-int(span/.39),int(span/.39)+1):
                x = i*.39
                end = min(run,span-abs(x))
                if end>.10:
                    post(point(x,0),point(x,end),.021,RIB,4)


def trim():
    # The second roof sits on a band of clerestory lights, not a solid plinth.
    box((0,4.31,0),(5.22,.65,3.89),DARK)
    box((0,4.31,0),(5.24,.31,3.91),BULB)
    for side in (-1,1):
        if s.lod:
            for i in range(-6,7):
                box((i*.43,4.31,side*1.96),(.074,.38,.07),OAK)
            for i in range(-4,5):
                box((side*2.62,4.31,i*.47),(.07,.38,.074),OAK)
        # Cream lintels and red enamel nameboards over the three side cases.
        for x,z in [(4.6*side,0)]+([(0,-4.6)] if side<0 else []):
            for offset,height,span,thick,color in [(0,.61,4.46,.17,IVORY),(.085,.52,4.35,.052,WINE)]:
                pos=(x*(1+offset/4.6),2.54,z*(1+offset/4.6))
                box(pos,(thick,height,span) if x else (span,height,thick),color)
        if not s.lod: continue
        for corner in (-1,1):
            x,z = side*4.43,corner*4.43
            box((x,1.56,z),(.24,2.84,.24),DARK)
            box((x,.39,z),(.34,.5,.34),IVORY)
            box((x,2.74,z),(.4,.22,.4),OAK)
        # Slender brass mullions and horizontal transoms.
        for x in (-2.95,2.95):
            for k in (-1,1):
                box((x+k*.44,1.21,4.63*side),(.038,1.04,.036),OAK)
                box((4.63*side,1.21,x+k*.44),(.036,1.04,.038),OAK)
            box((x,1.47,4.63*side),(1.92,.048,.04),IVORY)
            box((4.63*side,1.47,x),(.04,.048,1.92),IVORY)
        if s.lod==2:
            for i in range(-6,7):
                box((i*.74,2.918,side*4.88),(.085,.154,.88),OAK)
                box((side*4.88,2.918,i*.74),(.88,.154,.085),OAK)


def marquee():
    # Enamel with a double pinstripe and two pepperoni slice medallions.
    points_profile((0,3.25,5.65),[
        (-.72,5.95,1.13,.23,DARK),(.0,5.95,1.13,.23,WINE),
        (.036,5.89,1.08,.21,IVORY),(.042,5.79,.98,.17,TRIM),
        (.048,5.71,.9,.14,WINE),(.051,5.69,.88,.14,WINE)])
    if not s.lod: return
    for side in (-1,1):
        x = 2.4*side
        pts = [(x+u,y,z) for z in (5.71,5.75)
               for u,y in [(-.324,3.516),(.324,3.516),(0,2.918)]]
        solid(pts,[(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2),(2,5,3,0)],CHEESE)
        box((x,3.536,5.766),(.69,.118,.091),CRUST,.036)
        for u,y in [(-.134,3.389),(.106,3.38),(.0,3.184)]:
            post((x+u,y,5.744),(x+u,y,5.78),.071,MEAT,10)
        if s.lod==2:
            for i in range(-6,7):
                post((i*.396,3.25+side*.503,5.676),
                     (i*.396,3.25+side*.503,5.72),.022,BULB,6)


def bake():
    for level in range(3):
        site.detail = casting.lod = s.lod = level
        s.begin()
        hip(5.46,5.46,3.207,2.55,.89)
        hip(3.31,2.65,4.691,1.49,.85)
        trim()
        marquee()
        casting.finish("PizzaButt",(12*(level-2),0,0))
    casting.save("Pizza Butt",3)


if __name__=='__main__':
    bake()
