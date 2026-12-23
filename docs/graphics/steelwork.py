"""Extruded curtain-wall assemblies for the island offices. Blender 4.5.

Column anchor is the actual +X, +Z corner of the facade. The belt surrounds
an eight metre square. The brace spans four storeys with Z toward the street.
"""
from math import pi, sin, cos, atan2, hypot
import sys
from metalwork import Machine, X, Y, Z

PIER, CHANNEL, BRUSHED, BRONZE, GLASS, COVE, SLOT, SCREEN, STONE, COPPER = range(1, 11)
ZINC, COAL, GREY, IRON = '91a0b4', '1b2938', '455363', '283444'
BRASS, IVORY, PALE, BLUE = 'd8ab69', 'e3d7b9', 'c2c4bf', '385166'
BRIGHT, LENS = 'fff2cc', 'a9ecff'


class Framing(Machine):
    def finish(self, color, slot):
        mat = super().finish(color, slot)
        mat.metallic = {CHANNEL:.51, BRUSHED:.76, BRONZE:.72, COPPER:.78,
                        GLASS:.45, SCREEN:.53, PIER:.18}.get(slot, .04)
        mat.roughness = {BRUSHED:.285, BRONZE:.267, GLASS:.162,
                         PIER:.641, STONE:.781}.get(slot, .398)
        return mat

    def box(self, name, pos, size, color, slot, bevel=0., **kwargs):
        self.plate(name, pos, size, color, slot, bevel if self.lod == 2 else 0., **kwargs)

    def web(self, name, a, b, z, width, depth, color, slot, edge=0.):
        x, y = b[0]-a[0], b[1]-a[1]
        at = ((a[0]+b[0])*.5, (a[1]+b[1])*.5, z)
        self.box(name, at, (hypot(x,y), width, depth), color, slot, edge, axis=Z, rot=atan2(y,x))

    def rim(self, name, outer, inner, height, y, color, slot):
        """A closed folded square section. The four corners are mitred."""
        corners = [(-1,-1),(1,-1),(1,1),(-1,1)]
        profile = [(inner, -.5), (outer, -.5), (outer, .5), (inner, .5)]
        pts = [(i*r, y+t*height, j*r) for r,t in profile for i,j in corners]
        faces = []
        for i in range(4):
            for j in range(4):
                a, b, k = i*4, ((i+1)%4)*4, (j+1)%4
                faces.append((a+j, a+k, b+k, b+j))
        self.add(name, pts, faces, color, slot, flat=True)


def pier(w):
    """Stepped limestone arris with a cut-back bronze light well."""
    w.box('Corner column', (-.026,0,-.026), (.757,12.,.757), PALE, PIER, .033)
    for side in (0, 1):
        first = len(w.parts)
        w.box('Bronze valley', (.059,0,.374), (.269,11.96,.069), COAL, CHANNEL)
        w.box('Wash lens', (.055,0,.417), (.126,11.89,.039), BRIGHT, SLOT, .007)
        if w.lod:
            for x in (-.075, .184):
                w.box('Bronze blade', (x,0,.451), (.039,11.98,.203), BRASS, BRONZE, .008)
            for i in range(2):
                w.box('Flute', (-.327+i*.11,0,.377), (.084,11.946,.146), IVORY, STONE, .023)
            for sign in (-1, 1):
                w.box('Collar', (.051,sign*5.727,.441), (.371,.218,.185), GREY, BRUSHED)
        if w.lod == 2:
            for x in (-.231,.25):
                w.box('Reveal', (x,0,.36), (.02,11.91,.028), IRON, CHANNEL)
            for sign in (-1,1):
                for i in range(5):
                    w.box('Fan', (-.005,sign*(5.473-.163*i),.475),
                          (.307,.027,.122), BRASS, BRONZE)
        if side:
            # The opposite wing faces the adjacent elevation.
            w.move(first, axis=Y, angle=pi/2)
    w.box('Bullnose', (.339,0,.339), (.129,11.995,.129), IVORY, STONE, .041)


def blade(w):
    """A V-shaped anodised aluminium return and fins at the glass corner."""
    w.box('Mullion', (-.058,0,-.058), (.512,12.,.512), COAL, CHANNEL, .027)
    w.box('Keel', (.21,0,.21), (.49,11.987,.166), ZINC, BRUSHED, .023, axis=Y, rot=-pi/4)
    w.box('Recessed spine', (.342,0,.342), (.208,11.96,.218), BLUE, GLASS, .017, axis=Y, rot=pi/4)
    w.box('Edge light', (.439,0,.439), (.127,11.932,.063), LENS, SLOT, .009, axis=Y, rot=pi/4)
    if w.lod:
        for x in (-1.,1.):
            w.box('Wing', (.311+x*.163,0,.311-x*.163), (.066,11.98,.424),
                  GREY, BRUSHED, .013, axis=Y, rot=(.25+.107*x)*pi)
            for i in range(2):
                a = .21-.24*i
                p = (-.232,0,a) if x>0 else (a,0,-.232)
                w.box('Heat break',p,(.082,11.91,.326), GREY, CHANNEL, .013, axis=Y, rot=0 if x>0 else pi/2)
        for i in (-1.,1.):
            w.box('Capping', (.217,i*5.922,.217), (.697,.137,.658), IRON, CHANNEL, .022, axis=Y, rot=pi/4)
    if w.lod == 2:
        for i in range(12):
            y = -5.5+i
            w.box('Cable stay',(.331,y,.331),(.414,.049,.139), GREY, BRUSHED, .009, axis=Y, rot=pi/4)
        for x,z in ((-.235,.374),(.374,-.235)):
            w.box('Brushed arris',(x,0,z),(.048,11.9,.047),ZINC,BRUSHED,.012)


def belt(w):
    """Unitised spandrel beam with a recessed lamp and vented soffit."""
    w.rim('Soffit', 4.366, 3.73, .314, .019, GREY, PIER)
    w.rim('Shadow recess', 4.432, 4.345, .197, .004, IRON, CHANNEL)
    w.rim('Continuous cove', 4.464, 4.408, .099, .033, BRIGHT, COVE)
    w.rim('Parapet cap', 4.517, 3.94, .093, .179, PALE, BRUSHED)
    if w.lod:
        w.rim('Nose', 4.504, 4.284, .081, -.104, ZINC, BRUSHED)
        w.rim('Inlet', 4.436, 4.02, .088, -.168, COAL, SCREEN)
        w.rim('Drain channel', 4.471, 4.359, .048, -.227, GREY, CHANNEL)
        w.rim('Skirting', 4.186, 3.91, .081, -.239, GREY, BRUSHED)
    if w.lod == 2:
        w.rim('Drip edge',4.526,4.419,.026,.139,BRASS,BRONZE)
        w.rim('Fall',4.447,3.963,.033,.239,PALE,STONE)
        for i in range(3):
            w.rim('Vent detail',4.221+.063*i,4.191+.063*i,.048,-.222,ZINC,BRUSHED)
        for side in range(4):
            first = len(w.parts)
            for x in (-3.892,-2.097,0.,2.097,3.892):
                w.box('Pressure plate',(x,-.025,4.492),(.068,.393,.116),GREY,CHANNEL)
                w.box('Uplight',(x,-.23,4.206),(.193,.057,.351),BRIGHT,COVE)
            w.move(first, axis=Y, angle=side*pi*.5)

def lattice(w):
    """A four-storey diamond. Both knees tie back into the slab edge."""
    for x in (-1.,1.):
        for y in (-1.,1.):
            a = (0., y*6.068)
            b = (3.809*x, 0.)
            w.web('Diagonal',a,b,.214,.226,.409,PALE,PIER,.017)
            if w.lod:
                w.web('Web',a,b,.422,.156,.048,BLUE,CHANNEL)
                w.web('Flange',a,b,.469,.084,.056,ZINC,BRUSHED)
            if w.lod == 2:
                for k in (.229, .48, .777):
                    px, py = a[0]*(1.-k)+k*b[0], a[1]*(1.-k)+k*b[1]
                    w.box('Backstay', (px,py,.027), (.389,.061,.198), GREY, BRUSHED)
        w.box('Gusset',(x*3.833,0.,.259),(.341,.859,.533),GREY,CHANNEL,.025)
        w.box('Knee lens',(x*3.833,0.,.532),(.218,.183,.087),BRIGHT,COVE,.011)
        if w.lod:
            w.box('Bearing',(0.,x*6.056,.223),(.923,.171,.474),ZINC,BRUSHED,.036)
            for y in (-.266,.266):
                w.box('Cover',(x*3.833,y,.537),(.287,.151,.065),PALE,BRUSHED)
        if w.lod == 2:
            for y in (-.267,.267):
                for d in (-.076,.076):
                    w.rivet((x*3.833+d,y,.569),.039,Z,BRASS,BRONZE)


def spine(w):
    """Outboard lift shaft and illuminated louvre screen."""
    w.box('Service shaft',(0,0,-.57),(2.134,12.,1.813),IRON,CHANNEL,.06)
    w.box('Bronze bezel',(0,0,.343),(1.88,11.945,.146),GREY,BRUSHED,.044)
    w.box('Intake',(0,0,.439),(1.581,11.882,.113),COAL,SCREEN,.014)
    for x in (-1.,1.):
        w.box('Edge channel',(x*.937,0,.393),(.257,12.,.386),GREY,PIER,.027)
        w.box('Light well',(x*.942,0,.595),(.128,11.931,.041),BRIGHT,SLOT,.012)
        if w.lod:
            w.box('Gutter',(x*1.053,0,.146),(.148,11.973,.126),BRASS,COPPER)
            w.box('Glazed return',(x*.614,0,.515),(.216,11.847,.056),BLUE,GLASS)
            w.box('Rib',(x*.493,0,.533),(.053,11.976,.145),ZINC,BRUSHED)
            w.box('Brake',(x*.801,0,.451),(.061,11.892,.283),BRASS,BRONZE)
    if w.lod:
        for y in range(-5, 6):
            w.box('Access bracket',(0.,y,.548),(.941,.086,.224),ZINC,BRUSHED)
    if w.lod == 2:
        for y in range(-5, 6):
            for i in (1,2,3,4):
                w.box('Louvre',(0.,y+(i-.5)*.225,.533),(.923,.061,.124),GREY,BRUSHED,axis=X,rot=-.36)
            for x in (-.402,.402):
                w.box('Clamp',(x,y,.616),(.082,.216,.119),IRON,CHANNEL,.009)


KITS = {'FlutedPier':pier, 'SteelWing':blade, 'Spandrel':belt,
        'Diagrid':lattice, 'LiftSpine':spine}

if __name__ == '__main__':
    for key in sys.argv[1:] or KITS:
        for lod in range(3):
            w = Framing(key,lod)
            KITS[key](w)
            w.contact(.264,.429,skip=(SLOT,COVE))
            w.export()
