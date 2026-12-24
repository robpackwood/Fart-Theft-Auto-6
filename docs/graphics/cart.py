"""Gas City sidewalk kitchens. Coordinates are metres, up Y, customer at +Z.
Run with the project's Blender Python, then pack_cart.gd with Godot.
"""
from math import cos, sin, pi, tau
from metalwork import (Machine, X, Y, Z, COAT, BARE, DARK, BRASS, CHROME, RUBBER,
                       PAPER, FABRIC, AMBER, WHITE, GAUGE)

METAL, EDGE, JOINT, INK = '9ba6a6', 'd2d7d4', '474c4b', '1b282b'
TYRE, GILT, CARD, CANVAS = '29292b', 'd3a455', 'fff0cf', 'f4e8c8'
# Red in the source scene. The cart shader changes this pigment by vendor.
PAINT, STRIPE = 'b43b2e', 'c44835'
FOOD = 14


def canopy(w):
    # Tension along twelve radial ribs. Bow the fabric between spars and
    # bind its lower edge with a continuous cord over the scalloped valance.
    cx,cz=-.018,-.083
    w.pipe('Offset umbrella standard',[(-.701,1.066,-.34),(-.701,2.155,-.34),
           (-.67,2.255,-.324),(cx,2.64,cz),(cx,2.943,cz)],.023,EDGE,CHROME,2 if w.lod else 1,n=8 if w.lod else 4)
    if w.lod:
        w.flange('Clamp collar',(-.701,1.157,-.34),.149,.037,JOINT,DARK,Y,10)
        w.flange('Runner',(cx,2.648,cz),.075,.048,METAL,BARE,Y,12)
    w.lathe('Brass finial',[(2.893,.076),(2.931,.064),(2.947,.034),(2.976,.03),(2.987,.01)],
            GILT,BRASS,(cx,0,cz),Y,12 if w.lod else 6)
    for j in range(12):
        a=(j+.22)*tau/12
        def cloth(t,u=0.,drop=0.):
            theta=a+u*tau/12
            swell=sin(pi*u)
            r=.026+1.156*t-.035*swell*t+.012*drop*sin(u*4*pi)
            y=2.93-.117*t-.312*t*t-.039*swell*t-drop*(.111+.051*swell)
            return cx+r*cos(theta),y,cz+r*sin(theta)
        cols=8 if w.lod else 2
        rows=[(0,0),(.26,0),(.48,0),(.72,0),(.89,0),(1,0),(1,.44),(1,1)] if w.lod else [(0,0),(.66,0),(1,0),(1,1)]
        edge=rows.index((1,0))
        # Break normals at the sewn edge, especially on the street LOD.
        for name,section in [('Gore',rows[:edge+1]),('Valance',rows[edge:])]:
            pts=[cloth(t,k/cols,d) for t,d in section for k in range(cols+1)]
            faces=[]
            for l in range(len(section)-1):
                for k in range(cols):
                    i=l*(cols+1)+k
                    faces.append((i,i+1,i+cols+2,i+cols+1))
            w.add('%s %02d'%(name,j),pts,faces,STRIPE if j%2==0 else CANVAS,FABRIC)
        if not w.lod:
            continue
        w.tube('Binding',[cloth(1,k/cols) for k in range(cols+1)],.005,CANVAS,PAPER,n=4)
        w.tube('Welt cord',[cloth(1,k/cols,1) for k in range(cols+1)],.0065,CANVAS,PAPER,n=5)
        w.tube('Folded seam',[cloth(t) for t,d in rows if d==0],.005,CANVAS,PAPER,n=5)
        w.tube('Umbrella rib',[(p[0],p[1]-.011,p[2]) for p in [cloth(t) for t,d in rows if d==0]],
               .0085,EDGE,CHROME,n=5)
        w.pipe('Stretcher',[(cx,2.648,cz),cloth(.53)],.0055,METAL,BARE,1,n=5)


def wheels(w):
    for s in (-1,1):
        axis=(0,0,s)
        at=(-.504,.251,s*.433)
        w.lathe('Pneumatic tyre',[(-.037,.196),(-.039,.227),(-.025,.246),(.0,.251),(.025,.246),(.039,.227),(.037,.196)],
                TYRE,RUBBER,at,axis,24) if w.lod else w.flange('Rubber',at,.082,.25,TYRE,RUBBER,Z,12)
        w.flange('Stamped wheel',(-.504,.251,s*.468),.015,.2,METAL,BARE,axis,20 if w.lod else 10)
        w.flange('Hubcap',(-.504,.251,s*.489),.04,.063,EDGE,CHROME,axis,16 if w.lod else 6)
        if w.lod:
            w.bead('Rolled flange',(-.504,.251,.483*s),.185,.011,EDGE,CHROME,axis,24,6)
            w.bead('Moulding',(-.504,.251,.471*s),.219,.003,'423f3f',RUBBER,axis,32,4)
            for a in w.loop(9):
                x,y=-.504+.14*cos(a),.251+.14*sin(a)
                w.flange('Vent recess',(x,y,s*.476),.006,.028,INK,DARK,axis,8)
                w.rivet((-.504+.081*cos(a),.251+.081*sin(a),s*.476),.014,axis,EDGE,CHROME)
        # The caster forks hang from the cabinet, behind a swivel pin.
        caster=(.548,.108,s*.305)
        w.flange('Caster',caster,.061,.108,TYRE,RUBBER,Z,16 if w.lod else 8)
        w.plate('Swivel bracket',(.516,.214,s*.307),(.066,.243,.046),METAL,BARE,.007,.265,Z)
        if w.lod:
            w.flange('Nylon wheel centre',(.548,.108,s*.34),.013,.067,EDGE,BARE,Z,12)
            w.flange('Swivel seat',(.49,.312,.305*s),.082,.063,JOINT,DARK,Y,12)
            for side in [-.043,.043]:
                w.plate('Caster fork',(.52,.171,s*.305+side),(.049,.184,.009),EDGE,CHROME,.003,.379,Z)
            w.rivet((.548,.108,s*.352),.017,axis,JOINT,BARE)


def cabinet(w):
    w.plate('Frame',(0,.348,0),(1.501,.079,.795),JOINT,DARK,.018)
    w.plate('Baked enamel',(0,.706,0),(1.482,.668,.776),PAINT,COAT,.026,segments=3)
    w.plate('Rolled counter',(0,1.069,0),(1.615,.085,.878),METAL,BARE,.024,segments=3)
    w.plate('Signboard',(0,.708,.406),(1.115,.47,.036),GILT,BRASS,.009)
    w.plate('Chalk enamel',(0,.708,.425),(1.084,.447,.014),INK,DARK,.006)
    w.plate('Marquee frame',(0,1.969,.263),(1.419,.329,.079),GILT,BRASS,.02,segments=2)
    w.plate('Glass sign',(0,1.969,.305),(1.377,.286,.025),INK,GAUGE,.009)
    for s in [-1,1]:
        w.flange('Sign support',(s*.658,1.48,.259),.72,.0145,EDGE,CHROME,Y,8 if w.lod else 4)
        w.pipe('Push bar',[(-.686,.909,s*.31),(-.828,.942,s*.31),(-.967,1.088,s*.31)],
               .021,EDGE,CHROME,2 if w.lod else 1,n=7 if w.lod else 4)
        if not w.lod:
            continue
        w.flange('Post foot',(.658*s,1.128,.259),.044,.033,METAL,BARE,Y,10)
        w.plate('Corner return',(.712*s,.701,0),(.067,.673,.803),EDGE,CHROME,.015,segments=2)
        w.plate('Under lip',(s*.791,1.037,0),(.034,.043,.838),EDGE,CHROME,.008)
        w.plate('Sliding door',(.327*s,.718,-.399),(.639,.559,.024),METAL,BARE,.009)
        w.plate('Latch',(.112*s,.874,-.419),(.109,.036,.039),INK,DARK,.009)
        w.plate('Axle guard',(.741*s,.688,0),(.019,.501,.507),METAL,BARE,.008)
        for j in range(7):
            w.plate('Heat vent',(.755*s,.584+.044*j,0),(.009,.021,.328),INK,DARK,.004)
            w.plate('Louvre',(.762*s,.594+.044*j,0),(.022,.014,.342),EDGE,CHROME,.005,-s*.36,Z)
        for z in (-.207,.207):
            for y in (.479,.893):
                w.rivet((.75*s,y,z),.012,(s,0,0))
        for y in (.41,.977):
            w.rivet((s*.713,y,.402),.011,Z,JOINT,BARE)
            w.plate('Gold rule',(.617*s,y,.39),(.121,.009,.008),GILT,BRASS)
        for y in (.52,.883):
            w.rivet((.499*s,y,.432),.009,Z,GILT,BRASS)
        for y in (1.867,2.071):
            w.rivet((.66*s,y,.318),.01,Z,GILT,BRASS)
        w.flange('Pendant',(s*.471,1.795,.246),.032,.049,JOINT,DARK,Y,10)
        w.flange('Task light',(s*.471,1.775,.246),.019,.04,'ffe0a6',WHITE,Y,12)
    w.flange('Rubber grip',(-.965,1.088,0),.67,.028,TYRE,RUBBER,Z,10 if w.lod else 5)
    if not w.lod:
        return
    w.plate('Printed pinstripe',(0,.95,.391),(1.311,.009,.006),GILT,BRASS)
    w.plate('Edge moulding',(0,1.079,.437),(1.57,.012,.009),EDGE,CHROME,.002)
    w.plate('Menu lamp',(0,1.012,.422),(1.041,.021,.028),'ffd8a0',WHITE,.007)
    for i in range(19):
        w.flange('Warm sign stud',((i-9)*.073,2.109,.31),.014,.009,'ffdf9e',AMBER,Z,6)


def supplies(w):
    w.plate('Napkin dispenser',(.483,1.243,.135),(.243,.262,.183),EDGE,CHROME,.032,segments=3)
    w.plate('Slot',(.483,1.24,.225),(.193,.133,.018),INK,RUBBER,.008)
    w.plate('Folded napkins',(.483,1.24,.237),(.17,.115,.013),CARD,PAPER,.004)
    if w.lod:
        w.plate('Rubber base',(.483,1.122,.135),(.25,.023,.195),TYRE,RUBBER,.009)
        for i in range(5):
            w.plate('Paper fan',(.485,1.278+i*.006,.245),(.16,.046,.003),('ebd9b7','f6ead3')[i%2],
                    PAPER,0,-.21+i*.02,X)
        w.plate('Bottle caddy',(.478,1.137,-.195),(.43,.051,.215),METAL,BARE,.018)
    for i,col in enumerate(('b63118','db9217','e4d2ac')):
        x=.343+i*.134
        profile=[(1.117,.051),(1.142,.058),(1.302,.056),(1.339,.051),(1.359,.031),
                 (1.382,.018),(1.429,.006)] if w.lod else [(1.112,.055),(1.337,.055),(1.405,.01)]
        w.lathe('Squeeze bottle',profile,col,FOOD,(x,0,-.199),Y,12 if w.lod else 6)
        if w.lod:
            w.flange('Ribbed cap',(x,1.357,-.199),.034,.038,CARD,PAPER,Y,10)
            w.flange('Label',(x,1.226,-.199),.061,.0575,CARD,PAPER,Y,12)
            w.flange('Colour band',(x,1.242,-.199),.013,.0582,col,PAPER,Y,12)
    if w.lod:
        w.plate('Towel rail',(.813,.856,0),(.018,.019,.514),METAL,BARE,.006)
        for side in [-.242,.242]:
            w.plate('Rail foot',(.777,.856,side),(.081,.024,.022),METAL,BARE,.004)
        w.plate('Tea towel',(.826,.688,.033),(.017,.37,.198),CANVAS,FABRIC,.006,-.044,X)
        for y in [.535,.55]:
            w.plate('Towel stripe',(.836,y,.039),(.006,.006,.195),STRIPE,FABRIC,.002,-.044,X)


def body():
    for lod in (0,2):
        w=Machine('Pushcart',lod)
        cabinet(w)
        wheels(w)
        canopy(w)
        supplies(w)
        w.exports(.194,.59)


if __name__=="__main__":
    body()
