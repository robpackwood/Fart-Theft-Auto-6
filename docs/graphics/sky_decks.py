"""Four secondary rooflines for Gas City's middle-distance towers.

Metres above the datum of each existing 8 m square roof. Shapes, fascia
and light strips remain across all three distances. Original Blender 4.5.
"""
import sys
from math import sin, cos, pi, sqrt
from rooftops import (Cap, Y, Z, CLAD, INSET, EDGE, GLOW, TRACER, BEACON,
                      GRILLE, SPIRE, WASH, STONE, DARK, SLATE, SILL, CREAM,
                      STEEL, GOLD, LIGHT, TEAL)

PATINA, DINING, GARDEN, GLAZE, DRUM = range(16, 21)
COPPER, BRONZE, ZINC, CERAMIC = '528779', '876540', '748692', 'e7e2ce'
PANE = '364453'


def verdigris(w):
    """Ribbed copper cupola on a glazed drum, lantern and ball finial."""
    w.parapet()
    sides = w.count(12,24,48)
    w.add_band(.85,6.61,1.16,6.61,'8e9591',CLAD,'Dressed stone plinth',.082)
    w.add_band(1.398,6.93,.211,6.93,STONE,EDGE,'Drip course',.045)
    w.flange('Drum sill',(0,1.557,0),.208,3.048,BRONZE,EDGE,Y,n=sides)
    w.flange('Lantern glass',(0,2.457,0),1.70,2.771,PANE,DRUM,Y,n=sides)
    w.flange('Coffer',(0,3.312,0),.225,3.001,STONE,CLAD,Y,n=sides)
    w.flange('Warm cornice',(0,3.463,0),.115,3.039,LIGHT,TRACER,Y,n=sides)
    w.flange('Copper eave',(0,3.597,0),.186,3.16,COPPER,PATINA,Y,n=sides)
    # Raise the springing slightly above the drip course.
    def dome(t):
        return 3.647+2.639*sin(t*1.407), 2.929*cos(t*1.407)
    count=w.count(4,8,16)
    curve=[dome(j/count) for j in range(count+1)]
    w.lathe('Hammered copper panels',curve,COPPER,PATINA,sides=sides)
    w.flange('Oculus',(0,6.316,0),.313,.687,BRONZE,EDGE,Y,n=w.count(6,14,24))
    w.flange('Light well',(0,6.677,0),.437,.469,LIGHT,GLOW,Y,n=w.count(6,12,24))
    w.lathe('Finial',[(6.891,.684),(7.411,.142),(8.091,.036)],GOLD,EDGE,sides=w.count(6,14,24))
    if w.lod:
        w.oval('Gilt ball',(0,7.489,0),(.173,.19,.173),GOLD,EDGE,n=w.count(5,10,16))
        for a in w.loop(12):
            start=len(w.parts)
            w.plate('Stone pilaster',(0,2.45,2.748),(.192,1.706,.269),STONE,CLAD,.021)
            w.tube('Standing seam',[(0,y,r+.021) for y,r in curve],.043,'92b8a4',EDGE,n=w.count(4,5,8))
            if w.lod==2:
                w.plate('Pier base',(0,1.771,2.812),(.319,.28,.338),STONE,EDGE,.026)
                w.plate('Pier cap',(0,3.072,2.789),(.292,.24,.368),STONE,EDGE,.032)
                w.plate('Oculus grille',(0,6.693,.464),(.072,.479,.073),BRONZE,EDGE)
                w.plate('Sash',(0,2.47,2.778),(.044,1.639,.069),GOLD,EDGE)
                w.move(len(w.parts)-1,angle=pi/12)
            w.move(start,angle=a)
        for a in w.loop(4):
            start=len(w.parts)
            w.plate('Recessed vent',(0,.913,3.324),(4.359,.571,.105),DARK,GRILLE)
            if w.lod==2:
                for k in range(-3,4):
                    w.plate('Limestone reveal',(k*.636,.91,3.377),(.107,.673,.073),SILL,CLAD)
            w.move(start,angle=a)


def sky_table(w):
    """A glazed rooftop supper club with a single cantilevered wing."""
    w.parapet()
    w.add_band(.998,6.811,1.35,6.614,SLATE,GRILLE,'Plant screen',.093)
    w.add_band(1.73,7.218,.245,6.844,STEEL,EDGE,'Terrace',.042)
    w.add_band(2.99,6.61,2.33,5.92,PANE,DINING,'Dining room',.032)
    w.add_band(4.189,6.992,.164,6.367,BRONZE,EDGE,'Lintel',.031)
    w.add_band(4.368,6.85,.219,6.197,TEAL,INSET,'Clerestory')
    def wing(t):
        return (-3.818+7.636*t,4.519+1.15*(t-.254)**2+1.04*t**3,.217+.211*sin(pi*t))
    segments=w.count(6,12,22)
    roof=[wing(i/segments) for i in range(segments+1)]
    # Cut the upper service floor on the same curve as the underside.
    w.loft('Screened extract', [[(x,4.33,z) for z in (-2.913,2.913)]
        + [(x,y+.051,z) for z in (2.913,-2.913)]
        for x,y,_ in [wing(.51+.411*i/segments) for i in range(segments+1)]],
        SLATE,GRILLE,flat=True)
    # A closed section with a deep leading edge and an inset diffuser.
    w.loft('Swept canopy',[[(x,y,z) for z in (-3.67,3.67)]
        +[(x,y+h,z) for z in (3.67,-3.67)] for x,y,h in roof],CERAMIC,EDGE)
    for sign in (-1.,1.):
        z=3.701*sign
        w.loft('Light reveal',[[(x,y+h*.35,z-.043),(x,y+h*.35,z+.043),
            (x,y+h*.35+.114,z+.043),(x,y+h*.35+.114,z-.043)] for x,y,h in roof],LIGHT,TRACER)
        w.slope('Flying strut',(1.853,4.203,sign*2.795),(3.406,5.678),.156,.178,STEEL,EDGE)
        w.plate('Edge column',(-2.848,3.131,sign*3.042),(.225,2.916,.223),BRONZE,WASH,.024)
        w.plate('Edge column',(2.593,3.397,sign*3.042),(.297,3.441,.213),BRONZE,WASH,.032)
        if w.lod:
            for k in range(-3,4):
                w.plate('Restaurant mullion',(k*1.084,2.991,2.987*sign),(.077,2.359,.097),DARK,EDGE)
            for k in range(-3,4):
                w.plate('Restaurant return',(3.322*sign,2.991,k*.979),(.095,2.359,.074),DARK,EDGE)
            w.plate('Glass guard',(0,2.185,sign*3.339),(6.957,.614,.049),TEAL,14)
            w.plate('Rail',(0,2.519,sign*3.339),(6.962,.054,.083),GOLD,EDGE)
            if w.lod==2:
                for j in range(-5,6):
                    w.plate('Screen fin',(j*.57,.999,3.322*sign),(.087,1.218,.224),ZINC,EDGE,.017)
                    w.plate('Balcony post',(j*.68,2.185,3.337*sign),(.042,.667,.109),STEEL,EDGE)
                w.plate('Transom',(0,3.718,sign*3.024),(6.67,.061,.062),GOLD,EDGE)
                w.plate('Return transom',(3.369*sign,3.718,0),(.061,.064,5.983),GOLD,EDGE)
    if w.lod:
        for j in range(-4,5):
            w.tube('Roof rib',[(x,y+h,j*.814) for x,y,h in roof],.042,ZINC,EDGE,n=w.count(4,4,7))
        for j in range(-2,3):
            x,y,_=wing(.719+(j+2)*.06)
            w.plate('Clerestory blade',(x,(4.27+y)*.5,0),(.099,y-4.26,6.015),TEAL,EDGE)


def relay(w):
    """Rooftop microwave relay with spandrel screens and service catwalk."""
    w.parapet()
    w.add_band(1.49,5.329,2.259,5.715,SLATE,GRILLE,'Equipment room',.047,x=-.784)
    w.add_band(2.683,5.546,.216,5.932,SILL,EDGE,'Concrete pad',.038,x=-.784)
    w.add_band(2.503,5.451,.133,5.806,LIGHT,TRACER,'Maintenance lights',x=-.784)
    w.add_band(1.872,1.491,3.077,2.684,TEAL,CLAD,'Lift override',x=2.648)
    w.add_band(3.45,1.676,.18,2.767,STEEL,EDGE,'Lift coping',x=2.648)
    centre=-1.208
    # Four raked legs carry two independent arrays.
    def span(y):
        return 1.354-.163*(y-2.73)
    def foot(y,i,j):
        return centre+span(y)*i, y, span(y)*j
    for i in (-1,1):
        for j in (-1,1):
            w.tube('Theodolite post',[foot(2.73,i,j),foot(9.,i,j)],.124,STEEL,EDGE,n=w.count(4,6,10))
            if w.lod:
                for k in range(4):
                    y=2.836+k*1.51
                    a=foot(y,i,j)
                    b=foot(y+1.51,-i,j) if i*j==1 else foot(y+1.51,i,-j)
                    w.tube('Lattice',[a,b],.061,STEEL,EDGE,n=w.count(4,4,6))
                    if w.lod==2:
                        alt=foot(y,-i,j) if i*j==1 else foot(y,i,-j)
                        w.tube('Lattice return',[alt,foot(y+1.51,i,j)],.051,ZINC,EDGE,n=5)
                w.flange('Anchor plate',foot(2.856,i,j),.21,.24,DARK,INSET,Y,n=8)
    for y in (4.346,5.856,7.366,8.876):
        width=span(y)*2.+.327
        w.add_band(y,width,.178,width,STEEL,EDGE,'Relay platform',x=centre)
    w.radio(8.9,11.1,centre,0.)
    # The focus and the dish axis track together when tilted.
    for index,(height,angle,radius) in enumerate(((4.846,.297,1.061),(6.618,-1.87,.934),(7.969,2.61,.82))):
        start=len(w.parts)
        z=span(height)+.413
        w.plate('Trunnion',(0,height,z-.459),(.23,.549,1.07),ZINC,EDGE,.063)
        pivot=(0,height,z)
        dish=len(w.parts)
        profile=[(-.151,.19),(.25,1.),(.36,.989),(-.039,.129)]
        if w.lod:
            profile=[(-.148,.13),(-.093,.494),(.036,.735),(.269,1.),
                     (.343,1.),(.339,.931),(.129,.714),(.012,.442),(-.063,.104)]
        w.lathe('Microwave dish',[(a*radius,r*radius) for a,r in profile],
                'b1b9b8',CLAD,p=pivot,axis=Z,sides=w.count(7,14,26))
        if w.lod:
            w.flange('Feed horn',(0,height,z+.571*radius),.269,.168,DARK,INSET,Z,n=9)
            for a in w.loop(3):
                w.tube('Feed stay',[(cos(a)*radius*.969,height+sin(a)*radius*.969,z+.29*radius),
                                      (0,height,z+.637*radius)],.033,STEEL,EDGE,n=5)
        w.move(dish,axis=(1.,0.,0.),angle=-.158,pivot=pivot)
        w.move(start,xyz=(centre,0,0),angle=angle)
    if w.lod:
        # Accessible service doors, safety cage and cable runs.
        w.plate('Door',(2.65,1.44,1.372),(1.014,2.138,.108),SLATE,EDGE)
        w.plate('Cabin light',(2.65,2.706,1.427),(.591,.173,.187),LIGHT,GLOW)
        for sign in (-1,1):
            w.plate('Ladder stile',(.531+sign*.234,1.929,2.985),(.059,3.129,.117),STEEL,EDGE)
            w.plate('Guardrail',(-.784,3.559,sign*2.678),(4.85,.069,.064),GOLD,EDGE)
            for j in range(-3,4):
                w.plate('Guardrail post',(-.784+j*.801,3.172,sign*2.678),(.047,.779,.053),STEEL,EDGE)
        for j in range(11):
            w.plate('Tread',(.531,.568+j*.279,3.009),(.456,.052,.046),STEEL,EDGE)
        if w.lod==2:
            for j in range(4):
                w.tube('Conduit',[(1.67,2.111+j*.115,2.156),(2.021,2.111+j*.115,2.156),
                                  (2.028,2.111+j*.115,1.348)],.048,ZINC,EDGE,n=6)
            for i in (-1,1):
                for j in range(7):
                    w.plate('Baffle',(-3.178+j*.69,1.413,2.884*i),(.115,1.926,.187),ZINC,EDGE,.027)
            w.plate('Handle',(2.961,1.42,1.448),(.209,.041,.056),STEEL,EDGE)


def orangery(w):
    """Steel-framed winter garden with a vaulted roof and metal ridge vent."""
    w.parapet()
    w.add_band(.786,7.274,.94,6.551,'718387',GRILLE,'Air inlets',.047)
    w.add_band(1.243,7.55,.205,6.746,ZINC,EDGE,'Stone balustrade',.039)
    w.add_band(1.414,7.483,.147,6.561,LIGHT,TRACER,'Garden sill')
    w.add_band(2.608,6.94,2.348,6.149,PANE,GARDEN,'Planted veranda',.021)
    w.add_band(3.739,7.284,.22,6.476,TEAL,EDGE,'Cornice',.041)
    # Smoothly curved glass with a separate load-bearing steel lattice.
    n=w.count(8,14,24)
    points=[(3.407*cos(pi*i/n),3.81+2.281*sin(pi*i/n)) for i in range(n+1)]
    w.segment('Insulated roof',points,3.059,'527880',GLAZE)
    w.add_band(6.227,.913,.279,6.437,DARK,GRILLE,'Ridge ventilator')
    w.add_band(6.399,1.177,.159,6.582,COPPER,EDGE,'Copper flashing',.03)
    for sign in (-1,1):
        z=sign*3.112
        w.tube('End arch',[(x,y,z) for x,y in points],.146,STEEL,EDGE,n=w.count(4,6,9))
        w.plate('King post',(0,4.931,z),(.137,2.349,.134),STEEL,EDGE)
        for i in (-1,1):
            w.plate('Corner pier',(i*3.445,2.621,z),(.225,2.414,.253),ZINC,EDGE,.041)
        if w.lod:
            for j in range(1,6):
                a=pi*j/6
                w.tube('Fanlight',[(0,3.82,z),(3.409*cos(a),3.82+2.284*sin(a),z)],
                       .062 if j!=3 else .088,STEEL,EDGE,n=5)
            for j in range(-3,4):
                w.plate('Stanchion',(j*.881,2.621,z),(.086,2.319,.153),TEAL,EDGE)
                w.plate('Return post',(sign*3.503,2.621,j*.781),(.105,2.319,.084),TEAL,EDGE)
            w.plate('Gutter',(sign*3.617,3.708,0),(.144,.186,6.641),COPPER,EDGE,.044)
            if w.lod==2:
                for j in (-1,1):
                    w.tube('Downpipe',[(sign*3.607,3.664,2.581*j),
                                      (sign*3.607,1.623,2.581*j),
                                      (sign*3.847,1.329,2.581*j),
                                      (sign*3.847,.347,2.581*j)],.056,COPPER,EDGE,n=8)
                w.plate('Brass sash',(0,3.249,z), (6.78,.066,.13),GOLD,EDGE)
                w.plate('Return sash',(sign*3.516,3.249,0),(.098,.064,6.015),GOLD,EDGE)
    if w.lod:
        for j in range(-3,4):
            w.tube('Glazing rib',[(x,y,j*.769) for x,y in points],.054,ZINC,EDGE,n=w.count(4,4,7))
        if w.lod==2:
            for j in range(1,8):
                a=pi*j/8
                w.plate('Purlin',(3.411*cos(a),3.812+2.295*sin(a),0),(.047,.044,6.063),STEEL,EDGE)


LIBRARY={'CopperLantern':verdigris, 'SkyTable':sky_table, 'RelayHouse':relay, 'Orangery':orangery}

if __name__=='__main__':
    for name in sys.argv[1:] or LIBRARY:
        for lod in range(3):
            w=Cap(name,lod)
            LIBRARY[name](w)
            w.contact(.634,.469,skip=(GLOW,TRACER,BEACON,DRUM,DINING,GARDEN,GLAZE))
            w.export()
