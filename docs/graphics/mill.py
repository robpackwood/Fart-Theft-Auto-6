"""North Pier, PU Pay. One structural unit per existing demolition pivot."""
import sys
from math import pi
from metalwork import Machine, X, Y, Z, COAT, DARK, BARE, PAPER, AMBER, WHITE
from metalwork import RIM, STEEL, SOOT, IRON, STRIPE, CREAM, OCHRE
from sculpt import game

MASONRY, LIMESTONE, ROOM, END, ROOF = range(14, 19)
RED, FIRE, BUFF = '993f2c', 'd64024', 'bfac91'
CHALK, BRONZE, COPPER = 'e2d5b4', '443331', '9c6742'
GLASS, BLACK, PATINA, PINE = '415c6c', '19252a', '395450', '165659'
CITRUS, BULB = 'ff6a21', 'ffedbf'


class Mill(Machine):
    def cut(self, label, center, size, color, slot=DARK, edge=.0, angle=.0, ax=Y):
        self.plate(label,center,size,color,slot,edge if self.lod==2 else 0.,angle,ax)

    def sash(self):
        # Recessed single sheet, with the two planes of the room behind it
        # addressed continuously through the whole steel sash.
        self.cut('Lintel',(0,2.837,4.445),(3.984,.244,.316),BUFF,LIMESTONE,.014)
        self.cut('Drip sill',(0,.552,4.476),(3.954,.14,.483),CHALK,LIMESTONE,.015,-.037,X)
        self.cut('Shadow rebate',(0,1.664,4.326),(3.717,2.171,.103),BLACK)
        self.cut('Ribbed float glass',(0,1.667,4.39),(3.564,1.982,.05),GLASS,ROOM)
        for i in (-1,1):
            self.cut('Sash jamb',(1.817*i,1.678,4.425),(.105,2.139,.155),PATINA,COAT,.008)
            self.cut('Channel',(0,1.667+1.028*i,4.423),(3.67,.099,.139),PATINA,COAT,.006)
        for x in (-1.18,0.,1.18):
            self.cut('Steel T',(x,1.659,4.433),(.058 if x else .089,2.048,.134),BLACK,DARK,.006)
        self.cut('Transom',(0,2.026,4.442),(3.557,.066,.133),BLACK,DARK,.004)
        if self.lod:
            for x in (-1.475,-.885,-.295,.295,.885,1.475):
                self.cut('Putty bars',(x,1.665,4.426),(.023,2.016,.051),PATINA,COAT)
            self.cut('Putty bars',(0,1.324,4.439),(3.557,.031,.056),PATINA,COAT)
            self.cut('Back flashing',(0,.654,4.562),(3.693,.074,.152),PATINA,COAT,.006)
            for s in (-1,1):
                self.cut('Lintel end',(s*1.82,2.852,4.605),(.317,.307,.147),CHALK,LIMESTONE,.012)
            if self.lod==2:
                for i in range(-4,5):
                    self.cut('Soldier course',(i*.348,2.833,4.601),(.336,.187,.023),CHALK,LIMESTONE,.006)
                for s in (-1,1):
                    self.cut('Drain slot',(s*1.183,.642,4.641),(.093,.023,.009),BLACK)

    def entrance(self):
        self.cut('Cut stone threshold',(0,.047,4.46),(3.993,.094,.681),BUFF,LIMESTONE,.01)
        self.cut('Loading door casing',(0,1.29,4.39),(3.716,2.534,.322),BLACK,DARK,.032)
        first = len(self.parts)
        self.sash()
        # The fanlight has a separate address up inside the service desk.
        for ob, _, _ in self.parts[first:]:
            for v in ob.data.vertices:
                v.co.z=2.53+(v.co.z-1.667)*.318
            ob.data.update()
        for s in (-1,1):
            x=s*.888
            self.cut('Payroll leaf',(x,1.155,4.547),(1.751,2.134,.17),PINE,COAT,.012)
            self.cut('Wired light frame',(x,1.56,4.638),(1.464,.915,.074),BLACK,DARK,.016)
            self.cut('Wired light',(x,1.56,4.679),(1.372,.826,.029),GLASS,END)
            self.cut('Kick plate',(x,.275,4.641),(1.612,.286,.047),STEEL,BARE,.012)
            self.cut('Push bar',(x,.985,4.682),(1.356,.082,.093),RIM,BARE,.023)
            if self.lod:
                for i in (-1,0,1):
                    self.cut('Wire bar',(x+i*.34,1.56,4.701),(.029,.868,.036),BLACK)
                for j in (.32,1.05,1.857):
                    self.flange('Hinge',(s*1.77,j,4.634),.161,.041,COPPER,BARE,Y,n=8)
                for i in (-1,1):
                    self.cut('Bar pivot',(x+i*.667,.985,4.661),(.093,.119,.148),IRON,BARE,.014)
        self.cut('Canopy',(0,2.243,4.652),(4.,.158,.781),PATINA,COAT,.035)
        self.cut('Porcelain plate',(0,2.358,5.022),(3.249,.481,.079),BLACK,DARK,.021)
        self.stencil('PAYROLL',(0,2.346,5.073),1.918,.286,CREAM,slot=WHITE)
        self.cut('Strip lamp',(0,2.155,4.894),(2.43,.057,.118),BULB,WHITE)
        if self.lod:
            for i in (-1,1):
                self.cut('Rule',(i*1.272,2.346,5.069),(.353,.044,.017),CITRUS,AMBER)
                self.cut('Post',(i*1.927,1.121,4.531),(.166,2.251,.342),BUFF,LIMESTONE,.01)

    def shell(self,door,roof):
        # All four sides travel with the chunk. Set the side windows into the
        # volume so there are no coplanar faces between adjoining bays.
        self.cut('Load wall',(0,1.537,0),(4.28,3.073,8.54),RED,MASONRY)
        for s in (-1,1):
            self.cut('Return',(s*2.204,1.537,0),(.162,3.071,8.997),RED,MASONRY)
            self.cut('Side beam',(s*2.228,2.938,0),(.153,.193,9.09),BUFF,LIMESTONE)
            for j in (-1,0,1):
                at=len(self.parts)
                self.cut('Side light',(0,1.663,0),(2.278,1.966,.017),GLASS,END)
                self.cut('Sash',(0,1.663,.009),(.076,1.96,.024),BLACK)
                self.cut('Transom',(0,2.016,.011),(2.275,.068,.023),BLACK)
                if self.lod:
                    for i in (-1,1):
                        self.cut('Side jamb',(i*1.155,1.663,.003),(.07,2.058,.023),PATINA,COAT)
                        self.cut('Side rail',(0,1.663+i*.996,.003),(2.281,.096,.019),PATINA,COAT)
                        self.cut('Light bar',(i*.569,1.663,.007),(.033,1.971,.016),PATINA,COAT)
                self.move(at,(s*2.286,0,j*2.92),Y,s*pi/2)
            at=len(self.parts)
            self.cut('Head course',(0,2.888,4.371),(4.614,.366,.378),RED,MASONRY)
            if not door or s<0:
                self.cut('Knee wall',(0,.288,4.363),(4.61,.575,.348),RED,MASONRY)
                self.sash()
            else:self.entrance()
            for side in (-1,1):
                self.cut('Brick buttress',(side*2.095,1.53,4.435),(.421,3.061,.412),RED,MASONRY,.009)
                self.cut('Quoin',(side*2.132,.196,4.47),(.349,.387,.438),BUFF,LIMESTONE,.009)
            self.cut('Belt course',(0,3.,4.494),(4.614,.133,.443),CHALK,LIMESTONE,.006)
            if self.lod:
                self.flange('Downpipe',(-2.193,1.537,4.758),3.068,.083,COPPER,BARE,Y,n=self.count(6,8,12))
                for y in (.163,2.46):
                    self.cut('Clamp',(-2.193,y,4.677),(.182,.085,.215),BRONZE)
                    self.flange('Ferrule',(-2.193,y,4.753),.102,.101,IRON,BARE,Y,n=8)
            if s<0:self.move(at,axis=Y,angle=pi)
        if roof:self.attic()


    def attic(self):
        self.cut('Roof felt',(0,3.168,0),(4.615,.188,9.357),IRON,ROOF)
        for s in (-1,1):
            self.cut('Cornice',(0,3.242,4.541*s),(4.615,.277,.468),PATINA,COAT,.018)
            self.cut('Coping',(0,3.424,4.546*s),(4.617,.121,.625),CHALK,LIMESTONE,.011)
            if self.lod:
                for i in range(10):
                    self.cut('Dentil',((i-4.5)*.462,3.129,4.728*s),(.192,.17,.189),BUFF,LIMESTONE,.007)
        # North-light sawtooth lantern. Slope and glazing retain their
        # silhouette even with the far mesh.
        self.cut('Roof curb',(0,3.346,0),(3.912,.26,5.356),BLACK)
        self.cut('Sawtooth',(0,4.135,.589),(3.733,.137,3.472),PATINA,ROOF,.011,-.372,X)
        self.cut('Clerestory',(0,4.054,2.117),(3.557,1.294,.116),GLASS,END)
        for side in (-1,1):
            # A return on both ends of the roof monitor.
            section=[(-1.031,3.436),(2.149,3.436),(2.149,4.722)]
            points=[(x*side,y,z) for x in (1.714,1.846) for z,y in section]
            self.add('Gable',points,[(0,1,2),(3,4,5),(0,1,4,3),(1,2,5,4),(2,0,3,5)],IRON,ROOF,flat=True)
        self.cut('Ridge cap',(0,4.786,2.176),(3.804,.121,.182),STEEL,BARE,.011)
        for i in range(-3,4):
            self.cut('Vertical light',(i*.586,4.084,2.181),(.077,1.278,.078),PATINA,COAT)
            if self.lod:
                self.cut('Standing seam',(i*.586,4.207,.579),(.046,.097,3.395),STEEL,BARE,.004,-.372,X)
        self.cut('Vent stack',(-.785,3.949,-2.056),(1.49,1.042,1.018),IRON,ROOF,.036)
        self.cut('Vent cap',(-.785,4.527,-2.056),(1.579,.146,1.132),STEEL,BARE,.011)
        if self.lod:
            for j in range(8):
                self.cut('Vent blade',(-.785,3.546+.115*j,-1.512),(1.346,.059,.107),RIM,BARE,.006,.38,X)

    def letter(self, text, x, width, height, color, slot):
        self.stencil(text,(x,0,.338),width,height,color,slot=slot)
        if not self.lod:return
        # Extrude boundary edges of the outlined Barlow glyphs. The
        # galvanised returns cast shadows, only the faces are lit.
        mesh=self.parts[-1][0].data
        pts=[game(v.co) for v in mesh.vertices]
        rim={}
        for face in mesh.polygons:
            for a,b in face.edge_keys:
                rim[(a,b)]=rim.get((a,b),0)+1
        n=len(pts)
        pts.extend((x,y,.189) for x,y,z in pts[:n])
        sides=[(i,j,j+n,i+n) for (i,j),count in rim.items() if count==1]
        self.add('Letter returns',pts,sides,BRONZE,BARE,flat=True)

    def marquee(self):
        for x in (-6.7,-2.31,2.31,6.7):
            self.cut('Box strut',(x,0,-.388),(.181,1.941,.608),IRON,BARE,.021)
            if self.lod:
                self.cut('Ledger',(x,.244,-.65),(.486,1.821,.219),STEEL,BARE,.016)
        self.bevel('Coach case',(0,0,0),(15.732,2.364,.342),BLACK,COAT,.212,.017,True)
        self.bevel('Rolled edge',(0,0,.154),(15.64,2.321,.076),BRONZE,BARE,.142,.018,True)
        self.bevel('Lacquer',(0,0,.187),(15.422,2.106,.045),'113137',COAT,.097,.012,True)
        self.bevel('Cashier red',(-5.416,0,.205),(4.362,2.067,.062),'971F1A',COAT,.081,.008,True)
        self.letter('PU PAY',-5.324,3.546,1.254,BULB,WHITE)
        self.letter('/',-2.881,.522,1.496,CITRUS,AMBER)
        self.letter('INVOICE MILL',2.422,9.368,1.294,CREAM,WHITE)
        for s in (-1,1):
            self.cut('Neon',(0,s*1.082,.233),(15.387,.061,.071),CITRUS,AMBER,.021)
            if self.lod:
                self.cut('Return',(s*7.725,0,.213),(.054,2.076,.066),CITRUS,AMBER,.018)
                for i in range(7):
                    y=(i-3)*.284
                    self.flange('Marquee bulb',(s*7.458,y,.246),.132,.06,BULB,WHITE,Z,n=8)
                    if self.lod==2:
                        self.flange('Socket',(s*7.458,y,.222),.072,.086,BRONZE,BARE,Z,n=10)
            if self.lod==2:
                for i in range(17):
                    self.rivet(((i-8)*.908,s*.917,.242),.029,Z,STEEL)


if __name__=='__main__':
    for name in sys.argv[1:] or ['MillBay','MillDoor','MillAttic','MillSign']:
        for lod in range(3):
            model=Mill(name,lod)
            if name=='MillSign':model.marquee()
            else:model.shell(name=='MillDoor',name=='MillAttic')
            model.contact(.203,.467,skip=(PAPER,ROOM,END,WHITE,AMBER))
            model.export()
