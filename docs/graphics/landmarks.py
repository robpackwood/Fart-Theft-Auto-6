"""Two skyline markers. Retain open profiles and lamps at every distance."""
import sys
from math import sin, cos, pi
from rooftops import (Cap, X, Y, Z, CLAD, INSET, EDGE, GLASS, GLOW, TRACER,
                      BEACON, GRILLE, SPIRE, WASH, DARK, SLATE, CREAM, STEEL, GOLD,
                      LIGHT, TEAL)

SIGN, CONTROL, SALON, SAIL = range(11,15)
RED, PAINT = 'ce3836', 'e4e6db'


def station_ident(w):
    if w.lod:
        w.stencil('97.3',(0,4.712,3.49),4.784,1.306,CREAM,slot=SIGN)
        return
    # A planar seven-segment numeral has no rear, sides or hidden detail.
    # A 30 cm stroke is still readable from across the bay.
    def segment(x,y,width,height):
        w.add('Distant display',[(x+i*width/2,4.71+y+j*height/2,3.49)
                                 for i,j in ((-1,-1),(1,-1),(1,1),(-1,1))],
              [(0,1,2,3)],CREAM,SIGN,flat=True)
        # A single open quad has no volume. Blender's automatic outside
        # direction can flip from one segment to the next. Front is -Y.
        mesh=w.parts[-1][0].data
        if mesh.polygons[0].normal.y>0:
            mesh.flip_normals()
            mesh.update()
    for x,n in ((-1.78,9),(-.394,7),(1.779,3)):
        segment(x,.539,1.203,.242)
        segment(x+.458,0.,.287,.836)
        if n==7:
            segment(x+.458,-.539,.287,.242)
        else:
            segment(x,-.539,1.203,.242)
            segment(x-.145,0.,.628,.231)
            if n==9:
                segment(x-.458,.149,.285,.538)
    segment(.653,-.505,.347,.319)


def broadcast(w):
    """The Draft. Four broadcast faces beneath a tapered lattice antenna."""
    w.parapet()
    w.add_band(.805,7.698,1.05,7.698,SLATE,GRILLE,'Transmitter cooling')
    w.add_band(1.348,7.821,.156,7.821,STEEL,EDGE,'Maintenance balcony',.041)
    w.add_band(2.516,6.912,2.207,6.912,TEAL,CONTROL,'Control rooms')
    w.add_band(3.652,7.827,.184,7.827,STEEL,EDGE,'Studio eaves',.027)
    w.add_band(3.788,7.772,.112,7.772,LIGHT,TRACER,'Neon')
    w.add_band(4.723,6.842,1.792,6.842,'131f24',INSET,'Station ident',.06)
    w.add_band(5.633,7.129,.154,7.129,GOLD,EDGE,'Upper deck')
    w.add_band(5.768,7.224,.127,7.224,LIGHT,GLOW,'Perimeter')
    w.add_band(6.114,4.123,.682,4.123,DARK,GRILLE,'Service bay')
    y0,y1=6.268,10.178
    foot,tip=1.548,.543
    steps=3
    for i in range(4):
        start=len(w.parts)
        station_ident(w)
        if w.lod:
            for s in (-1,1):
                w.plate('Edge return',(s*3.35,4.719,3.397),(.157,1.838,.192),GOLD,EDGE,.025)
                for j in range(3):
                    w.plate('Equaliser',(s*(2.586+j*.228),4.71,3.465),(.119,.38+j*.276,.079),LIGHT,GLOW)
                for j in range(3):
                    w.plate('Studio mullion',(s*(.6+1.15*j),2.504,3.522),(.134,2.221,.25),STEEL,EDGE)
            w.plate('Studio rail',(0,1.991,3.476),(6.96,.061,.169),DARK,INSET)
            w.plate('Flashing',(0,5.889,3.47),(7.09,.136,.186),STEEL,EDGE)
        if w.lod==2:
            for k in range(7):
                w.plate('Guardrail post',((k-3)*1.15,1.78,3.799),(.055,.692,.052),SLATE,EDGE)
            w.plate('Guardrail',(0,2.139,3.799),(7.635,.073,.06),STEEL,EDGE)
        w.tube('Red leg',[(foot,y0,foot),(tip,y1,tip)],.126,RED,WASH,n=w.count(4,6,10))
        for j in range(steps):
            a,b=j/steps,(j+1)/steps
            lo,hi=foot+(tip-foot)*a,foot+(tip-foot)*b
            low,high=y0+a*(y1-y0),y0+b*(y1-y0)
            s=(-1)**j
            w.tube('Diagonal',[(s*lo,low,lo),(-s*hi,high,hi)],.087,PAINT,WASH,n=w.count(4,5,8))
            if w.lod:
                w.tube('Cross brace',[(-s*lo,low,lo),(s*hi,high,hi)],.061,PAINT,EDGE,n=w.count(4,5,6))
                w.plate('Tie',(0,high,hi),(hi*2,.116,.116),RED,WASH)
                if w.lod==2:
                    w.rivet((hi,high,hi+.119),.118,Z,STEEL,EDGE,True)
        if w.lod==2:
            w.plate('Array mount',(0,8.687,1.092),(.197,.151,1.123),STEEL,EDGE)
            w.plate('Folded dipole',(0,8.697,1.559),(.376,1.46,.213),PAINT,CLAD,.073)
        w.move(start,angle=i*pi/2)
    w.add_band(10.185,1.674,.164,1.674,PAINT,WASH,'Antenna head')
    w.add_band(10.343,1.509,.162,1.509,'ff3831',BEACON,'Top hazard bar')
    w.radio(10.401,11.851)
    if w.lod:
        w.lathe('Broadcast whip',[(10.392,.143),(11.674,.102)],PAINT,WASH,sides=w.count(4,6,8))

def crest(w):
    """A stepped stainless crown with four concave glass sails and a lantern."""
    w.parapet()
    w.add_band(.891,7.666,1.095,7.666,SLATE,GRILLE,'Mechanical floor')
    w.add_band(1.479,7.856,.207,7.856,STEEL,EDGE,'Cornice',.043)
    w.add_band(1.646,7.781,.131,7.781,LIGHT,GLOW,'Light trough')
    w.add_band(2.657,6.942,2.028,6.942,TEAL,SALON,'Gallery')
    w.add_band(3.788,7.345,.303,7.345,STEEL,EDGE,'Gallery canopy',.048)
    w.add_band(3.989,7.197,.116,7.197,LIGHT,TRACER,'Second trough')
    w.lathe('Spindle',[(3.96,2.17),(5.03,1.86),(7.087,.72),(8.79,.29),(10.01,.182)],
            SLATE,INSET,sides=w.count(6,12,24),flat=True)
    w.lathe('Lantern',[(9.753,.529),(10.633,.322)],LIGHT,GLOW,sides=w.count(6,12,16))
    w.radio(10.706,11.875)

    def sail(t):
        return (3.912+5.925*t, .455+2.895*(1.-t)**1.86, .345+2.691*(1.-t)**1.37)

    for a in w.loop(4):
        start=len(w.parts)
        steps=w.count(3,6,12)
        curves=[sail(i/steps) for i in range(steps+1)]
        w.loft('Swept curtain wall',[[(-r,y,z-.571),(r,y,z-.571),(r,y,z),(-r,y,z)]
                                     for y,z,r in curves],TEAL,SAIL,flat=True)
        w.tube('Luminous keel',[(0,y,z+.118) for y,z,r in curves],.139,LIGHT,GLOW,
               n=w.count(3,5,8))
        for sign in (-1,1):
            w.tube('Folded edges',[(sign*r,y,z) for y,z,r in curves],.168,STEEL,WASH,
                   n=w.count(3,6,9))
            if w.lod:
                w.tube('Ribbon',[(sign*r,y,z+.132) for y,z,r in curves],.064,LIGHT,TRACER,n=5)
                w.tube('Vertical seam',[(sign*r*.5,y,z+.03) for y,z,r in curves],.073,STEEL,EDGE,n=5)
                w.plate('Gallery pier',(sign*3.347,2.824,3.419),(.321,2.364,.422),SLATE,CLAD,.063)
                w.plate('Pier light',(sign*3.348,2.836,3.656),(.123,2.252,.052),LIGHT,TRACER)
                for j in range(3):
                    w.plate('Gallery rail',(sign*(.493+.944*j),2.705,3.491),(.099,2.074,.128),STEEL,EDGE)
            if w.lod==2:
                for j in range(2):
                    w.tube('Glass joint',[(sign*r*(.25+.5*j),y,z+.014) for y,z,r in curves],.018,DARK,INSET,n=5)
                w.plate('Soffit rib',(sign*2.031,1.262,3.804),(.293,1.891,.264),STEEL,EDGE,.033)
        if w.lod:
            for j in range(1,6):
                y,z,r=sail(j/6)
                w.plate('Sweep rail',(0,y,z+.039),(2*r,.092,.101),STEEL,EDGE)
            w.plate('Keel footing',(0,3.99,3.548),(.612,.617,.447),STEEL,EDGE,.048)
        w.move(start,angle=a)


LANDMARKS={'TheDraft':broadcast, 'SilverCrest':crest}

if __name__=='__main__':
    for key in sys.argv[1:] or LANDMARKS:
        for lod in range(3):
            w=Cap(key,lod)
            LANDMARKS[key](w)
            # The four printed faces must point out even at minimum detail.
            for obj, _, slot in w.parts:
                if slot == SIGN:
                    assert all(face.normal.dot(face.center)>3.45 for face in obj.data.polygons)
            w.contact(.687,.461,skip=(GLOW,TRACER,BEACON,SIGN))
            w.export()
