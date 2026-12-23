"""Blender crown library for Gas City's tall buildings.

One rigid assembly per style. Eight metres square at the parapet, height
measured from the finished roof slab. All LODs retain skyline and lit edges.
"""
import sys
from math import sin, cos, pi, atan2, sqrt
from metalwork import Machine, X, Y, Z

CLAD, INSET, EDGE, GLASS, GLOW, TRACER, BEACON, GRILLE, SPIRE, WASH = range(1,11)
RETURN_GLASS=15
STONE, DARK, SLATE, SILL = 'd1d0c1','222f42','515964','8e948f'
CREAM = 'fff0c9'
STEEL, GOLD, LIGHT, TEAL, JADE = 'a5b8c1','cfa768','f6f4d6','436978','33696b'


class Cap(Machine):
    def add_band(self, y, w, h, depth, c, finish, name='Cornice', r=.0, x=0., z=0.):
        self.plate(name,(x,y,z),(w,h,depth),c,finish,r if self.lod==2 else 0.)

    def finish(self, color, slot):
        mat = super().finish(color, slot)
        mat.metallic = {EDGE:.79, CLAD:.28, INSET:.44, GRILLE:.62, GLASS:.48, SPIRE:.71}.get(slot,.09)
        mat.roughness = {GLASS:.21, EDGE:.31, GRILLE:.67, INSET:.58}.get(slot,.44)
        return mat

    def parapet(self):
        self.add_band(.127,7.97,.26,7.97,DARK,INSET,'Shadow reveal',.068)
        self.add_band(.263,7.982,.085,7.982,STEEL,EDGE,'Aluminium coping',.02)
        if self.lod:
            self.add_band(.343,7.807,.088,7.807,SLATE,CLAD,'Standing seam',.025)
            for i in (-1,1):
                for j in (-1,1):
                    self.add_band(.39,.273,.13,.273,STEEL,EDGE,'Tie-off',x=i*3.713,z=j*3.713)

    def radio(self, base, end, x=0., z=0.):
        # Flat side and cap normals keep the thin silhouette at a distance.
        self.lathe('Radio mast',[(base,.189),(base+.26,.167),(end-.162,.061)],
                   STEEL,SPIRE,(x,0,z),sides=self.count(4,6,10),flat=True)
        self.flange('Red obstruction light',(x,end-.092,z),.241,.147,'ff3831',BEACON,Y,n=self.count(4,6,9))
        if self.lod:
            for f in (.24,.58):
                self.flange('Antenna collar',(x,base+(end-base)*f,z),.167,.19,DARK,INSET,Y,n=7)
        if self.lod==2:
            for side in (-1,1):
                self.plate('Antenna bracket',(x+side*.284,base+.4,z),(.439,.073,.093),SLATE,EDGE)
                self.plate('Whip',(x+side*.481,base+.812,z),(.055,.912,.073),STEEL,EDGE)

    def slope(self,label,p,q,width,depth,c,slot):
        x,y,z=p
        dx,dy=q[0]-x,q[1]-y
        self.plate(label,(x+dx*.5,y+dy*.5,z),(sqrt(dx*dx+dy*dy),width,depth),c,slot,
                   0.,atan2(dy,dx),Z)

    def segment(self,label,across,half,c,slot):
        # Front-to-back sweep of the x/y profile.
        self.loft(label,[[(x,y,z) for x,y in across] for z in (-half,half)],c,slot,flat=True)


def summit(w):
    """Stepped, fluted stone lantern around a recessed brass spine."""
    w.parapet()
    w.add_band(.862,7.546,1.083,7.546,SLATE,GRILLE,'Air intakes')
    w.add_band(1.483,7.767,.235,7.767,STONE,EDGE,r=.032)
    w.add_band(1.626,7.54,.116,7.54,LIGHT,TRACER)
    w.add_band(2.547,6.776,1.735,6.776,STONE,CLAD,'Attic')
    w.add_band(3.531,6.943,.252,6.943,GOLD,EDGE)
    w.add_band(4.371,4.987,1.52,4.987,DARK,INSET,'Clock stage')
    w.add_band(5.128,5.21,.199,5.21,LIGHT,TRACER)
    w.add_band(6.14,3.437,2.21,3.437,GOLD,WASH,'Beacon tower')
    w.add_band(7.601,1.996,1.177,1.996,DARK,GRILLE,'Radio room')
    w.add_band(8.272,2.173,.249,2.173,LIGHT,GLOW,r=.065)
    for i in range(4):
        start=len(w.parts)
        w.plate('Lantern recess',(0,3.294,3.197),(2.796,3.648,.656),TEAL,GLASS)
        w.plate('Centre pier',(0,4.103,3.452),(.471,5.37,.444),GOLD,WASH)
        w.plate('Gilded flute',(0,4.08,3.702),(.122,4.883,.068),LIGHT,GLOW)
        for s in (-1,1):
            w.plate('Outer pier',(s*1.449,3.279,3.424),(.382,3.971,.439),STONE,CLAD)
            if w.lod:
                w.plate('Fluted reveal',(s*.795,3.522,3.572),(.103,3.593,.122),GOLD,EDGE)
                w.plate('Inner fillet',(s*1.446,3.357,3.651),(.098,3.625,.051),LIGHT,TRACER)
                w.plate('Fin',(s*2.867,2.433,3.41),(.232,2.137,.298),STONE,CLAD)
                w.plate('Lantern rib',(s*1.524,6.192,1.764),(.273,2.127,.222),SLATE,EDGE)
            if w.lod==2:
                for j in (-1,1):
                    w.plate('Serration',(s*2.237+j*.201,2.486,3.42),(.146,1.55,.162),GOLD,EDGE)
                w.plate('Lightning rod',(s*.811,8.661,.796),(.104,1.923,.104),GOLD,SPIRE)
        if w.lod:
            w.plate('Crown rib',(0,6.316,1.779),(.238,2.468,.214),SLATE,EDGE)
        w.move(start,angle=i*pi/2)
    w.radio(8.32,11.17)


def wedge(w):
    """A pair of split raked glass screens with a gap across the roof."""
    w.parapet()
    w.add_band(.784,7.69,.937,7.65,SLATE,GRILLE,'Roof intake')
    w.add_band(1.339,7.872,.188,7.744,STEEL,EDGE)
    w.add_band(2.441,6.396,2.071,6.54,TEAL,GLASS,'Executive floor')
    w.add_band(3.458,6.679,.154,6.722,DARK,INSET)
    for k in (-1,1):
        start = len(w.parts)
        profile=[(-3.571,1.328),(3.572,1.328),(3.572,4.081),(-3.571,9.148)]
        w.segment('Raked screen',profile,1.542,TEAL,RETURN_GLASS)
        w.slope('Raked capping',(-3.619,9.21,0),(3.68,4.037,0),.21,3.352,STEEL,EDGE)
        w.slope('Light slot',(-3.557,9.096,1.679),(3.631,3.999,1.679),.166,.087,LIGHT,GLOW)
        # From the side this used to be a single 26 m² diffuser. Keep a
        # recessed return at each end and light the open edges of the fins.
        w.add_band(8.716,.192,.642,3.142,SLATE,GRILLE,'Extract',x=-3.598)
        for side in (-1,1):
            z=side*1.516
            w.add_band(5.25,.358,7.918,.278,STEEL,EDGE,'Cantilever',x=-3.559,z=z)
            w.add_band(5.182,.095,7.604,.118,LIGHT,TRACER,'Return LED',x=-3.76,z=z)
            w.add_band(2.685,.254,2.757,.294,SLATE,CLAD,'Blade tip',x=3.558,z=z)
            if w.lod:
                w.add_band(2.617,.049,2.276,.071,LIGHT,TRACER,'Deck lamp',x=3.69,z=z)
                w.slope('Standing seam',(-3.539,9.286,.9*side),(3.643,4.201,.9*side),.061,.087,SLATE,EDGE)
        for y in (3.74,6.055,8.37):
            w.add_band(y,.211,.146,3.276,STEEL,EDGE,'Transom',x=-3.594)
        w.add_band(2.653,.147,2.421,.154,STEEL,EDGE,'Tip mullion',x=3.586)
        w.add_band(3.744,.161,.269,3.157,SLATE,GRILLE,'Short return',x=3.59)
        if w.lod:
            for i in range(1,7):
                x=-3.5+i
                y=6.603-x*.709
                w.plate('Mullion',(x,(1.325+y)*.5,1.569),(.092,y-1.336,.137),STEEL,EDGE)
            w.add_band(3.74,7.072,.112,.158,DARK,INSET,'Spandrel',z=1.606)
            w.add_band(6.055,4.213,.112,.158,DARK,INSET,'Spandrel',x=-1.371,z=1.606)
            w.add_band(8.37,1.086,.112,.158,DARK,INSET,'Spandrel',x=-2.937,z=1.606)
            for z in (-.519,.519):
                w.add_band(4.898,.121,7.108,.082,SLATE,EDGE,'Side mullion',x=-3.599,z=z)
            for n in range(3):
                w.plate('Louvre',(-3.715,8.552+.157*n,0),(.133,.057,2.962),STEEL,EDGE,.0,.41,Z)
        if w.lod==2:
            w.slope('Exposed diagonal',(-3.377,1.41,1.613),(.819,5.916,1.613),.174,.22,SLATE,EDGE)
            for y in (1.477,3.74,6.055,8.37):
                for side in (-1,1):
                    w.plate('Anchor cover',(-3.799,y,side*1.514),(.096,.167,.243),STEEL,EDGE,.023)
                    w.rivet((-3.844,y,side*1.514),.053,(-1,0,0),GOLD,EDGE)
            for i in range(5):
                x=1.001+i*.395
                w.plate('Heat exchanger blade',(x,6.78-x*.709,0),(.143,.097,1.481),DARK,INSET,.015,-.617,Z)
            for j in range(6):
                w.add_band(1.54,.187,.466,.236,GOLD,EDGE,'Fin anchor',x=j-2.5,z=1.689)
        w.move(start,(0,0,k*1.989),Y,pi if k<0 else .0)
    w.radio(8.575,10.71,-3.163,2.817)


def belvedere(w):
    """Circular glazed instrument deck with a projecting ribbed canopy."""
    w.parapet()
    n=w.count(10,16,32)
    layers=[
        (.883,1.128,3.887,SLATE,GRILLE), (1.524,.202,3.951,STEEL,EDGE),
        (2.866,2.541,3.359,TEAL,GLASS), (3.922,.128,3.582,LIGHT,TRACER),
        (4.146,.327,3.874,STEEL,EDGE),(4.39,.114,3.807,LIGHT,GLOW),
        (4.674,.479,3.577,DARK,GRILLE),(5.321,.864,2.289,SLATE,GRILLE)]
    for y,h,r,c,f in layers:
        w.lathe('Rotunda',[(y-h*.5,r),(y+h*.5,r)],c,f,sides=n,flat=True)
    w.lathe('Copper dome',[(5.743,2.44),(6.271,2.241),(7.129,1.407),(7.81,.436),(8.23,.242)],
            GOLD,WASH,sides=n)
    for a in w.loop(w.count(5,8,16)):
        x,z=sin(a),cos(a)
        w.tube('Raking rib',[(x*3.346,1.496,z*3.346),(x*3.742,4.058,z*3.742)],
               .091,STEEL,EDGE,n=w.count(4,5,6),ref=X)
        if w.lod:
            w.tube('Cupola seam',[(x*r,y,z*r) for y,r in
                    [(5.76,2.442),(6.291,2.257),(7.132,1.419),(7.861,.453)]],
                   .057,LIGHT if cos(4*a)>.8 else SLATE,TRACER if cos(4*a)>.8 else EDGE,n=5,ref=Y)
    if w.lod==2:
        for h in (1.771,3.649,4.756,5.423):
            w.bead('Brass fillet',(0,h,0),3.37 if h<4. else (3.608 if h<5. else 2.303),
                   .041,GOLD,EDGE,n=32,m=4)
    w.radio(7.85,10.769)


def twins(w):
    """Paired plant housings with industrial louvres and a glazed bridge."""
    w.parapet()
    w.add_band(.93,7.441,1.221,7.61,SLATE,GRILLE,'Plant platform')
    w.add_band(1.588,7.605,.165,7.732,STEEL,EDGE)
    w.add_band(2.155,6.339,1.054,5.834,DARK,INSET,'Screen')
    for s in (-1,1):
        h=6.804+1.099*s
        x=s*2.294
        w.add_band((h+1.635)*.5,2.307,h-1.63,5.76,TEAL,GRILLE,'Air stack',x=x)
        w.add_band(h,2.502,.262,6.061,GOLD,EDGE,'Projecting sill',.035,x=x)
        w.add_band(h+.238,2.461,.257,5.97,LIGHT,GLOW,'Frieze',x=x)
        w.add_band(h+.573,2.113,.45,5.482,SLATE,INSET,'Rain cover',x=x)
        for end in (-1,1):
            w.add_band((h+1.693)*.5,1.214,h-1.825,.127,DARK,GLASS,'Stair window',x=x,z=2.919*end)
            w.add_band((h+1.693)*.5,.121,h-1.827,.121,CREAM,TRACER,'Stair light',x=x+s*.638,z=2.93*end)
            if w.lod:
                for sign in (-1,1):
                    w.add_band((h+1.628)*.5,.15,h-1.549,.212,STEEL,EDGE,
                               'Full-height pier',x=x+sign*1.113,z=2.859*end)
        if w.lod:
            w.add_band((h+1.654)*.5,.211,h-1.69,1.119,STONE,WASH,'Fin',x=x+s*1.217)
        if w.lod==2:
            for k in range(4):
                w.add_band(2.454+k*.754,2.42,.069,5.903,STEEL,EDGE,'Air intake trim',x=x)
    w.add_band(4.68,2.493,.94,1.863,TEAL,GLASS,'Sky bridge')
    w.add_band(4.178,2.544,.117,2.127,LIGHT,TRACER)
    w.add_band(5.205,2.54,.15,2.021,STEEL,EDGE)
    if w.lod:
        for s in (-1,1):
            w.slope('Bridge truss',(-s*1.222,4.216,s*1.026),(s*1.222,5.174,s*1.026),.11,.138,SLATE,EDGE)
    w.radio(8.595,10.657,2.266,1.529)


def club(w):
    """Setback penthouse with brass awnings, sun blades and a roof terrace."""
    w.parapet()
    w.add_band(.716,7.629,.834,7.622,DARK,GRILLE)
    w.add_band(1.212,7.884,.217,7.845,SILL,EDGE)
    w.add_band(2.644,6.784,2.73,6.459,JADE,GLASS,'Panorama')
    w.add_band(3.96,7.531,.138,7.187,CREAM,GLOW)
    w.add_band(4.127,7.613,.228,7.25,GOLD,EDGE,r=.037)
    w.add_band(5.353,4.421,2.321,5.147,TEAL,GLASS,'Terrace',x=-.911,z=-.324)
    w.add_band(6.571,5.096,.211,5.876,STEEL,EDGE,r=.044,x=-.911,z=-.324)
    w.add_band(6.736,4.987,.119,5.789,LIGHT,TRACER,x=-.911,z=-.324)
    w.add_band(6.989,2.241,.46,3.076,DARK,GRILLE,'Chiller',x=-.894,z=-.347)
    for s in (-1,1):
        w.add_band(4.12,.428,6.691,.352,SLATE,CLAD,'Service spine',x=-2.929,z=2.612*s)
        for i in range(w.count(3,5,9)):
            u = (i/(w.count(3,5,9)-1)-.5)
            w.add_band(2.628,.077,2.629,.314,SILL,EDGE,'Sun blade',x=u*6.574,z=s*3.34)
            if w.lod:
                w.add_band(2.628,.291,2.629,.079,SILL,EDGE,'Side return',x=3.486*s,z=u*6.414)
    if w.lod:
        w.add_band(4.648,.123,.753,6.062,TEAL,GLASS,'Terrace rail',x=3.5)
        w.add_band(5.04,.152,.081,6.16,GOLD,EDGE,'Handrail',x=3.501)
        for s in (-1,1):
            w.add_band(4.648,2.444,.753,.122,TEAL,GLASS,'Terrace rail',x=2.278,z=s*2.964)
            w.add_band(5.04,2.535,.081,.168,GOLD,EDGE,'Handrail',x=2.28,z=s*2.964)
            w.add_band(5.324,.124,2.331,.136,GOLD,EDGE,'Mullion',x=-1.052,z=s*2.596-.324)
    if w.lod==2:
        for side in (-1,1):
            for j in range(3):
                w.add_band(4.523,.411,.608,.517,SILL,CLAD,'Planter',x=2.858,z=(1.058+.59*j)*side)
                w.oval('Topiary',(2.857,5.031,(1.058+.59*j)*side),(.391,.568,.38),'396047',INSET,n=7)
    w.flange('Obstruction light',(-.911,7.264,-.351),.15,.159,'ff3328',BEACON,Y,n=w.count(5,7,9))


ROOFS={'Summit':summit, 'FoldedGlass':wedge, 'Belvedere':belvedere, 'Stacks':twins, 'Terrace':club}

if __name__=='__main__':
    for key in sys.argv[1:] or ROOFS:
        for lod in range(3):
            w=Cap(key,lod)
            ROOFS[key](w)
            w.contact(.957,.454,skip=(GLOW,TRACER,BEACON))
            w.export()
