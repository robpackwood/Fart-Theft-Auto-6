"""Freight yard and mission containers. The short case fits the city
collision proxy and has a clear centre door for its changing manifest.
"""
import sys
from math import pi
from metalwork import Machine, X, Y, Z, COAT, DARK, BARE, RUBBER, PAPER
from metalwork import CREAM, IRON, BLACK, STEEL, RIM, SOOT, STRIPE

PANEL, BORDER, DIM, WORK = 'edeeed', 'c8ccd1', 'a0a3ae', 'e8e6dd'
WINCH, PLATE, ALLOY = '8f9384', '26303c', 'b7bcb5'
INK = 14


class Freight(Machine):
    def bar(self, name, p, size, c=PANEL, slot=COAT, r=0., **kwargs):
        self.plate(name, p, size, c, slot, r if self.lod==2 else 0., **kwargs)

    def pressed(self, name, center, width, height, waves, depth, angle=0., axis=Y):
        """Brake-formed sheet. Retain the ends of every fold in the middle mesh."""
        start = len(self.parts)
        # The side walls fill much of the chase camera even in the lowest
        # mesh. Preserve the folded profile there to avoid a flat flash.
        if not self.lod and name!='Folded steel':
            self.bar(name, (0,0,-depth*.47), (width,height,depth), BORDER)
        else:
            profile = []
            pitch = width / waves
            for i in range(waves):
                for u, z in ((.0,0.),(.19,0.),(.32,-1.),(.68,-1.),(.81,0.)):
                    if u==0. and i: continue
                    x = (i+u)*pitch-width*.5
                    if self.lod==2 and u>0.:
                        # A small bevel returns a narrow highlight along the fold.
                        sign = -1. if u in (.19,.32) else 1.
                        profile.append((x-.008,depth*z-(.004*sign if u in (.32,.81) else 0.)))
                        profile.append((x+.008,depth*z+(.004*sign if u in (.19,.68) else 0.)))
                    else:
                        profile.append((x,z*depth))
            profile += [(width*.5,0.), (width*.5,-depth-.014),(-width*.5,-depth-.014)]
            n = len(profile)
            points = [(x,y*height,z) for y in (-.5,.5) for x,z in profile]
            faces = [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
            faces += [list(range(n)), list(range(n,n*2))]
            self.add(name,points,faces,PANEL,COAT,flat=True)
        self.move(start,center,axis,angle)

    def corner(self, x, y, z):
        self.bar('Cast corner',(x,y,z),(.188,.157,.198),DIM,COAT,.016)
        side, top, end = (1. if n>0 else -1. for n in (x,y,z))
        if self.lod:
            self.bar('Side eye',(x+.095*side,y,z),(.012,.065,.097),SOOT,DARK,.005)
            self.bar('Lashing point',(x,y,z+end*.102),(.091,.067,.013),BLACK,DARK,.005)
            self.bar('Twist lock',(x,y+top*.078,z),(.076,.003,.123),SOOT,DARK,.002)
        if self.lod==2:
            self.bar('Recess rim',(x+side*.096,y-.041,z),(.009,.008,.099),ALLOY,BARE)
            self.bar('Recess rim',(x,y-.039,z+end*.104),(.093,.007,.005),ALLOY,BARE)

    def case(self, width, height, length, large):
        a,b,c = width*.5, height*.5, length*.5
        count = 19 if large else 12
        self.bar('Core',(0,0,-.028),(width-.207,height-.162,length-.205),DIM)
        for sign in (-1,1):
            self.pressed('Folded steel',(sign*(a-.027),0,0),length-.263,height-.225,
                         count,.068,sign*pi/2)
            for top in (-1,1):
                y = top*(b-.066)
                self.bar('Longitudinal',(sign*(a-.061),y,0),(.107,.132,length-.328),BORDER,COAT,.007)
                self.bar('Header',(0,y,sign*(c-.061)),(width-.276,.132,.107),BORDER,COAT,.007)
                for end in (-1,1):
                    self.corner(sign*(a-.094),top*(b-.079),end*(c-.099))
                    if self.lod:
                        self.bar('Reflective tape',(sign*(a-.005),y,end*(c-.547)),
                                 (.008,.059,.51),STRIPE if top==1 else 'fdecdb',PAPER)
            for end in (-1,1):
                self.bar('Corner post',(sign*(a-.085),0,end*(c-.088)),
                         (.153,height-.206,.164),BORDER,COAT,.011)
                if self.lod:
                    self.bar('Fold',(sign*(a-.034),0,end*(c-.163)),(.079,height-.294,.048),PANEL,COAT,.009)
                    self.bar('Fork pocket',(sign*(a-.052),-b+.064,end*(.956 if large else .731)),
                             (.1,.077,.27),SOOT,DARK)
            if self.lod:
                for end in (-1,1):
                    p = (sign*(a-.014),b-.282,end*(c-.411))
                    self.bar('Vent',p,(.041,.235,.332),DIM,COAT,.011)
                    if self.lod==2:
                        for i in range(4):
                            self.bar('Slit',(p[0]+sign*.024,p[1]+.069-i*.046,p[2]),(.016,.021,.255),SOOT,DARK)
        roof = len(self.parts)
        self.pressed('Reinforced roof',(0,b-.021,0),length-.22,width-.186,count,.041,-pi/2,X)
        # Align the roof corrugations across the short span.
        self.move(roof,axis=Y,angle=pi/2)
        self.pressed('End wall',(0,0,-c+.025),width-.29,height-.215,7,.054,pi)
        self.doors(a,b,c,large)
        if large:self.shipping_line(a,b,c)

    def doors(self, a, b, c, large):
        self.bar('Rubber gasket',(0.,0,c-.065),(a*2-.273,b*2-.241,.097),SOOT,RUBBER)
        for side in (-1,1):
            x = side*(a-.142)*.5
            self.bar('Door leaf',(x,0,c-.037),(a-.185,2*b-.305,.059),PANEL,COAT,.01)
            for j in range(5):
                y = (j-2)*((2*b-.359)/5)
                self.bar('Deep drawing',(x,y,c-.009),(a-.247,(2*b-.361)*.146,.04),
                         BORDER,COAT,.018)
            # A clear 0.82 m zone between the lock bars for the existing
            # cargo number, manifest and animated inspection stamp.
            for rod in (.456,a-(.377 if large else .30)):
                at = side*rod
                if self.lod:
                    self.flange('Lock rod',(at,0,c+.041),2*b-.242,.025,ALLOY,BARE,Y,n=self.count(4,6,10))
                else:
                    self.bar('Lock rod',(at,0,c+.044),(.054,2*b-.262,.056),ALLOY,BARE)
                for y in (-b+.219,b-.219):
                    self.bar('Keeper',(at,y,c+.046),(.126,.137,.083),WINCH,BARE,.01)
                if not self.lod:continue
                reach = .219 if rod<.5 else -.219
                y = -.237
                self.bar('Lock housing',(at,y,c+.044),(.095,.116,.098),WINCH,BARE,.018)
                self.bar('Operator handle',(at+reach*side*.51,y,c+.087),
                         (.233,.041,.037),ALLOY,BARE,.009)
                self.bar('Hasp',(at+reach*side*.816,y,c+.079),(.047,.127,.055),IRON,BARE,.011)
                for k in [-1,0,1]:
                    y = k*(b-.512)+.084
                    self.bar('Bearing',(at,y,c+.058),(.105,.06,.067),STEEL,BARE,.011)
                    if self.lod==2:
                        for s in (-1,1):
                            self.rivet((at+s*.034,y,c+.09),.012,Z,WORK)
            for y in (-b+.391, .012, b-.391):
                at = side*(a-.152)
                self.bar('Hinge plate',(at,y,c+.014),(.265,.139,.032),STEEL,BARE,.011)
                if self.lod:
                    self.flange('Hinge pin',(at,y,c+.034),.193,.031,WINCH,BARE,Y,n=self.count(5,6,8))
                    if self.lod==2:
                        for k in (-1,1):
                            self.rivet((at-side*.092,y+k*.038,c+.031),.016,Z,RIM)
            self.bar('Seal strip',(side*.033,0,c+.019),(.017,2*b-.281,.032),IRON,RUBBER)
        self.bar('Cargo mount',(0.,.519,c+.028),(.789,.473,.043),PLATE,DARK,.021)
        if not large:
            self.bar('Weight plate',(.747,-.503,c+.021),(.458,.254,.039),PLATE,DARK,.012)
            if self.lod:
                for side in (-1,1):
                    for t in (-1,1):
                        self.rivet((side*.368,.52+.203*t,c+.05),.011,Z,STEEL)
            return
        self.bar('Lift point',(.821,-.722,c+.027),(.422,.422,.027),STRIPE,PAPER,.021,axis=Z,rot=pi*.25)
        self.bar('Stencil',(-.818,.977,c+.026),(.469,.285,.022),WORK,PAPER)
        if self.lod:
            self.stencil('GCF',(0.,.557,c+.055),.583,.221,WORK)
            self.stencil('97.3',(-.817,.982,c+.041),.362,.125,PLATE)
            self.stencil('!',(.821,-.726,c+.048),.077,.282,PLATE)
            for j in range(5):
                self.bar('Barcode',(-.878,.714-.038*j,c+.03),(.283+.121*(j%2),.014,.013),CREAM,PAPER)
        if self.lod==2:
            self.stencil('CITY FREIGHT',(0.,.37,c+.056),.614,.057,STRIPE)
            self.stencil('INSPECTED',(-.808,-.62,c+.032),.442,.073,WORK)
        for side in (-1,1):
            self.bar('Door reflector',(side*(a-.275),b-.073,c+.001),(.274,.067,.008),STRIPE,PAPER)

    def shipping_line(self, a, b, c):
        for side in (-1,1):
            first = len(self.parts)
            self.bar('Company panel',(0.,.12,.007),(3.613,1.197,.072),PLATE,DARK,.028)
            self.bar('Enamel sign',(0.,.12,.045),(3.496,1.089,.018),'174552',INK,.009)
            for sign in (-1,1):
                self.bar('Pinstripe',(0.,.121+sign*.429,.058),(3.29,.028,.009),STRIPE,PAPER)
            # Keep the bright wordmark at distance. The low-resolution
            # curves already reduce to a handful of edges per letter.
            self.stencil('GAS CITY',(-.045,.167,.069),2.842,.553,CREAM)
            if self.lod:
                self.stencil('FREIGHT',(.063,-.215,.069),1.24,.126,STRIPE)
                for sign in (-1,1):
                    for y in (-.364,.621):
                        self.rivet((sign*1.704,y,.053),.024,Z,ALLOY)
            if self.lod==2:
                for i in range(6):
                    self.bar('Reflector',(-2.944+1.169*i,-b+.304,.006),
                             (.573,.092,.086),STRIPE if i%2 else CREAM,PAPER)
            self.move(first,(side*a,.0,.0),Y,side*pi/2)


def build(name, large):
    for lod in range(3):
        w = Freight(name,lod)
        size = (3.11,3.458,8.) if large else (2.72,2.29,4.25)
        w.case(*size,large)
        w.contact(.144,.456,skip=(INK,PAPER))
        w.export()


if __name__ == '__main__':
    for key in sys.argv[1:] or ['CargoShort','CargoLong']:
        build(key,key=='CargoLong')
