"""Gas City Nuclear. Blender parts for the offshore plant, in metres."""
import sys
from math import cos, sin, tau, pi
from metalwork import Machine, X, Y, Z, COAT, DARK, BARE, RUBBER, PAPER, AMBER, RED, WHITE
from metalwork import RIM, STEEL, SOOT, BLACK, TIRE, IRON, STRIPE, CREAM, SEA
CLAD, STRIP, VISION, RADIO, CAST, FAN, STRIPE_PLATE = range(14,21)
CONCRETE, STONE = 'a19b89', 'd8d3bc'
COLD, NAVY, HOT, FOG = '8eb6c4', '193644', 'cb4721', 'c3c9c2'
DULL, GLASS, LEAD = '5a6260', '4c6871', '262b2a'
AQUA, PINE, JADE = '21ad95','135458','126b64'
BULB, BRASS, CHROME, SAFETY = 'ffedc9','c6914b','b9b9ad','ffbb34'


class Plant(Machine):
    def block(self,name,p,size,c,slot=DARK,r=.0,rot=.0,axis=Y):
        self.plate(name,p,size,c,slot,r if self.lod==2 else 0.,rot,axis)

    def bolt_circle(self,center,r,number,size):
        x,y,z=center
        if self.lod==2:
            for a in self.loop(number):
                self.rivet((x+r*cos(a),y+r*sin(a),z),size,Z,CHROME)

    def handwheel(self,x,y,z,r):
        n=self.count(8,12,20)
        self.flange('Spindle',(x,y,z-.093),.342,r*.25,BRASS,BARE,Z,n=n)
        self.bead('Shut off',(x,y,z),r,.153*r,HOT,COAT,Z,n=n,m=self.count(4,5,7))
        for a in self.loop(4):
            self.tube('Spoke',[(x,y,z-.042),(x+cos(a)*r,y+sin(a)*r,z)],r*.081,HOT,COAT,n=5)
        self.rivet((x,y,z+.059),r*.126,Z,CHROME)

    def service(self):
        # The floor is at -4.825, the upper lintel at +4.835. The deepest
        # wheel sits clear of the existing mission console and its rotors.
        self.block('Frame',(0,-.042,0),(11.776,9.581,.419),NAVY,CLAD,.032)
        self.block('Reveal',(0,-.607,.247),(7.778,8.27,.366),LEAD,DARK,.036)
        for s in (-1,1):
            x=s*1.697
            self.block('Door slide',(s*3.588,-.831,.426),(.318,7.954,.512),DULL,BARE,.036)
            self.block('Pressure seal',(s*3.41,-1.,.694),(.124,7.418,.113),BLACK,RUBBER,.018)
            self.block('Pressure door',(x,-1.012,.504),(3.322,7.553,.41),JADE,COAT,.052)
            self.block('Weather strip',(x,-4.468,.723),(3.296,.535,.054),STEEL,BARE,.036)
            self.block('Safety panel',(x,1.692,.713),(3.286,.425,.056),SAFETY,STRIPE_PLATE)
            self.block('Rubber stop',(.04*s,-.937,.741),(.078,7.597,.128),BLACK,RUBBER)
            self.flange('Retaining flange',(x,-.018,.751),.154,1.218,BLACK,RUBBER,Z,n=self.count(12,24,40))
            self.flange('Glass',(x,-.018,.835),.119,1.061,GLASS,VISION,Z,n=self.count(12,24,40))
            self.bead('Collar',(x,-.018,.866),1.121,.113,CHROME,BARE,Z,n=self.count(12,24,40),m=self.count(4,6,8))
            self.bolt_circle((x,-.018,.971),1.121,16,.044)
            if self.lod:
                for t in (-1,1):
                    self.block('Grab rail socket',(.452*s,-2.274+t*.619,.827),(.168,.152,.227),LEAD,DARK,.014)
                self.flange('Grab rail',(.452*s,-2.274,.968),1.431,.054,CHROME,BARE,Y,n=8)
                for k in range(3):
                    self.block('Pressed rib',(x,-2.636+k*.413,.728),(1.753,.189,.128),PINE,COAT,.019)
            # A different pipe colour for supply and return.
            x=4.72*s
            hue=SAFETY if s==1 else HOT
            self.flange('Fire main',(x,-.362,.51),8.817,.223,hue,COAT,Y,n=self.count(6,10,16))
            for yy in (-3.714,.839,3.077):
                self.flange('Compression ring',(x,yy,.51),.201,.326,IRON,BARE,Y,n=self.count(6,10,12))
            if self.lod:
                self.handwheel(x,-1.387,.957,.369)
                for k in range(7):
                    self.block('Conduit bracket',(s*5.296,-4.321+1.35*k,.279),(.416,.077,.226),BULB,BARE,.011)
                for t in (-1,1):
                    self.flange('Conduit',(s*5.296+t*.107,-.047,.323),9.177,.049,STEEL,BARE,Y,n=6)
            self.block('Emergency lamp',(s*3.954,2.728,.634),(.254,.593,.219),HOT,RADIO,.057)
        self.block('Lintel',(0,2.889,.542),(7.596,.481,.449),NAVY,DARK,.025)
        self.block('Steel threshold',(0,-4.764,.623),(7.684,.121,1.217),STEEL,BARE,.019)
        self.block('Gate sign',(0,3.847,.495),(8.536,1.324,.557),BLACK,COAT,.043)
        self.stencil('TURBINE HALL',(0,3.845,.793),6.848,.79,CREAM,slot=WHITE)
        self.block('Emergency lighting',(0,2.633,.724),(3.27,.126,.216),BULB,WHITE,.015)
        if self.lod:
            for s in (-1,1):
                self.block('Trim',(0,3.842+s*.559,.782),(8.347,.043,.018),SAFETY,PAPER)
                self.block('Sign bolt',(s*4.029,3.841,.795),(.148,.201,.095),STEEL,BARE,.016)
            self.block('Lockout',(1.856,-3.556,.746),(2.121,.617,.073),BLACK,COAT,.02)
            self.stencil('KEEP CLEAR',(1.856,-3.566,.791),1.762,.314,CREAM)


    def hall(self):
        # Fifteen metres of wall around an insulated roller shutter. The
        # top two rows are set behind the existing station nameplate.
        self.block('Subframe',(0,.06,.078),(13.924,15.284,.26),FOG,CLAD,.046)
        self.block('Coping',(0,7.976,.279),(13.961,.317,1.079),STEEL,BARE,.041)
        self.block('Spandrel',(0,3.861,.188),(13.88,2.34,.24),PINE,COAT)
        self.block('Shutter rim',(0,-4.031,.238),(8.178,7.116,.303),BLACK,DARK,.038)
        self.block('Roller shutter',(0,-4.162,.34),(7.591,6.687,.245),FOG,CLAD)
        self.block('Threshold',(0,-7.432,.496),(7.595,.283,.294),HOT,COAT,.017)
        self.block('Barrel',(0,-.542,.48),(8.03,.636,.707),NAVY,COAT,.036)
        self.block('Canopy',(0,-.195,.866),(9.371,.218,1.932),DULL,BARE,.036)
        self.block('Lintel lamp',(0,-.329,1.532),(4.157,.109,.272),BULB,WHITE)
        for y in (1.437,6.127):
            self.block('Glazing rebate',(0,y,.247),(12.888,2.063,.281),NAVY,DARK)
            self.block('Windows',(0,y,.408),(12.489,1.637,.078),GLASS,STRIP)
            self.block('Angled sill',(0,y-.944,.374),(12.944,.193,.629),STONE,CAST,.014,-.13,X)
            for i in range(-4,5):
                self.block('Mullion',(1.249*i,y,.489),(.127,1.794,.218),NAVY,COAT,.014)
            if self.lod:
                self.block('Transom',(0,y+.316,.516),(12.512,.067,.213),NAVY,COAT)
                self.block('Sun hood',(0,y+.973,.572),(12.716,.089,.828),STEEL,BARE,.009)
        for side in (-1,1):
            x=side*6.668
            self.block('Column',(x,.048,.25),(.55,15.311,.726),CONCRETE,CAST,.044)
            self.block('Track',(side*3.964,-4.09,.413),(.341,7.05,.443),DULL,BARE,.021)
            self.block('Strike guard',(side*3.994,-6.693,.573),(.366,1.767,.405),SAFETY,STRIPE_PLATE,.024)
            self.flange('Bollard',(side*4.255,-6.943,1.134),1.307,.151,SAFETY,COAT,Y,n=self.count(6,10,14))
            if self.lod:
                for y in (-7.432,-6.717,-6.416):
                    self.flange('Band',(side*4.255,y,1.134),.11,.169,BLACK,RUBBER,Y,n=8)
                self.block('Column edge',(x,.039,.608),(.295,15.144,.128),DULL,BARE,.009)
                self.flange('Waste pipe',(side*6.036,-3.777,.366),7.688,.166,JADE,COAT,Y,n=8)
                for y in (-7.31,-4.871,-2.073):
                    self.flange('Strap',(side*6.036,y,.366),.192,.215,CHROME,BARE,Y,n=8)
        for j in range(self.count(6,12,24)):
            y=-7.21+j*6.42/self.count(6,12,24)
            self.block('Roller slat',(0,y,.473),(7.599,self.count(.078,.068,.048),.089),DULL,BARE,.006)
        if self.lod:
            self.block('Man door',(5.045,-6.113,.315),(1.489,2.977,.339),PINE,COAT,.019)
            self.block('Sight glass',(5.045,-5.612,.511),(.869,.779,.105),GLASS,VISION)
            self.block('Bar',(5.047,-6.352,.552),(1.021,.071,.07),CHROME,BARE,.012)
            self.block('Inlet',(-5.058,-4.014,.271),(1.395,3.22,.228),NAVY,DARK)
            for j in range(self.count(0,6,12)):
                self.block('Inlet blade',(-5.058,-5.315+2.729*j/self.count(1,6,12),.461),
                           (1.249,.1,.194),STEEL,BARE,.008,.387,X)
        # One plate per bay in the same batch. Use the original Barlow
        # face at all three distances and select the last digit in the shader.
        self.block('Authority plate',(0,-3.219,.565),(3.893,1.419,.123),NAVY,COAT,.036)
        self.stencil('BAY',(-.815,-3.209,.647),1.631,.824,CREAM)
        self.stencil('0',(.644,-3.209,.647),.557,.824,STRIPE)
        for i in range(8):
            self.stencil(str(i+1),(1.302,-3.209,.647),.346 if i==0 else .566,.824,STRIPE,slot=21+i)
        if self.lod==2:
            for side in (-1,1):
                for s in (-1,1):
                    self.rivet((1.8*side,-3.218+.535*s,.634),.048,Z,CHROME)
            self.stencil('DANGER',(0,-7.416,.66),1.629,.16,CREAM)

    def cooler(self):
        # Roof heat exchanger, with two separate six-bladed fans. All
        # rotating faces are in their own slot with one pivot per duct.
        n=self.count(10,18,32)
        for side in (-1,1):
            self.block('Shoe',(side*2.819,.287,0),(.474,.562,9.183),DULL,BARE)
        self.block('Heat exchanger',(0,1.693,0),(6.764,2.456,9.337),STEEL,CLAD,.071)
        self.block('Capping',(0,2.916,0),(6.868,.233,9.44),RIM,BARE,.016)
        for side in (-1,1):
            self.block('Intake',(0,1.663,side*4.68),(6.153,1.942,.121),SOOT,DARK)
            self.block('Intake',(side*3.385,1.683,0),(.105,1.919,8.857),SOOT,DARK)
            if self.lod:
                for j in range(self.count(0,5,9)):
                    y=.869+j*1.803/self.count(1,5,9)
                    self.block('Weather blade',(0,y,side*4.773),(6.163,.086,.164),STEEL,BARE,.01,side*.371,X)
                    self.block('Weather blade',(side*3.477,y,0),(.176,.104,8.847),STEEL,BARE,.01,-side*.371,Z)
            z=side*2.251
            self.flange('Plenum',(0,3.051,z),.157,2.088,BLACK,DARK,Y,n=n)
            self.bead('Cowling',(0,3.323,z),1.967,.218,DULL,BARE,Y,n=n,m=self.count(4,6,8))
            self.flange('Spinner',(0,3.319,z),.352,.387,STEEL,BARE,Y,n=n)
            for k in range(6):
                a=k*tau/6
                index=len(self.parts)
                self.block('Rotor',(1.005,3.27,0),(1.499,.085,.476),FOG,FAN,.022,.251,X)
                self.move(index,(0,0,z),Y,a)
            if self.lod:
                for r in (1.03,1.647):
                    self.bead('Guard',(0,3.577,z),r,.036,IRON,BARE,Y,n=n,m=4)
                for j in range(3):
                    self.block('Fan guard',(0,3.622,z),(4.058,.068,.083),STEEL,BARE,.0,j*pi/3)
            self.pipe('Feed',[(3.172,1.149,z),(3.739,1.149,z),(4.335,.94,z),(4.412,-.111,z)],.209,
                      HOT if side<0 else JADE,COAT,n=self.count(6,10,14))
            self.flange('Collar',(4.402,.101,z),.229,.308,DULL,BARE,Y,n=10)

    def walkway(self):
        n=self.count(16,28,44)
        # The existing stack has a ledge of radius 3.73 m. Leave the
        # inner edge open for the different flue diameters.
        for y in (.067,1.178):
            self.lathe('Catwalk edge',[(y-.063,3.707),(y-.063,3.793),(y+.061,3.793),
                                     (y+.061,3.707),(y-.061,3.707)],SAFETY,COAT,sides=n)
        if self.lod:self.bead('Knee rail',(0,.612,0),3.743,.036,STEEL,BARE,Y,n=n,m=4)
        for a in self.loop(12):
            start=len(self.parts)
            self.block('Stanchion',(3.733,.592,0),(.082,1.193,.087),IRON,BARE)
            if self.lod:
                self.block('Foot',(3.696,.156,0),(.218,.175,.176),DULL,BARE)
                self.block('Brace',(3.038,-.855,0),(1.682,.106,.159),STEEL,BARE,.008,.551,Z)
            if self.lod==2:
                self.rivet((3.802,.168,0),.056,X,CHROME)
            self.move(start,axis=Y,angle=a)
        for sign in (-1,1):
            self.flange('Warning lamp',(3.745*sign,1.343,0),.301,.129,HOT,RED,Y,n=8)

    def cage(self):
        # One 18 m ladder. The plant scales Y for the shorter flights.
        for s in (-1,1):
            self.block('Stringer',(s*.395,0,0),(.079,18.,.127),SAFETY,COAT,.009)
        for j in range(self.count(13,29,51)):
            y=-8.97+17.94*(.5+j)/self.count(13,29,51)
            self.block('Rung',(0,y,.032),(.812,.049,.047),CHROME,BARE)
        for j in range(5):
            a=j*pi/4.
            self.block('Cage strap',(.515*cos(a),0,.036+.756*sin(a)),(.047,18.,.036),IRON,BARE)
        for j in range(9):
            y=-8.+j*2.
            path=[(.514*cos(k*pi/10),y,.036+.756*sin(k*pi/10)) for k in range(11)]
            if self.lod:self.tube('Basket hoop',path,.048,SAFETY,COAT,n=self.count(3,4,6))
            if j%2:continue
            for s in (-1,1):
                self.block('Wall support',(s*.378,y,-.841),(.068,.092,1.79),IRON,BARE)

    def beacon(self):
        # The original quay pile and its yellow cap remain the datum.
        n=self.count(8,14,24)
        self.block('Anchor',(0,.071,0),(.763,.157,.696),IRON,BARE,.036)
        self.lathe('Column',[(.115,.277),(.446,.248),(.597,.182),(3.459,.125)],DULL,BARE,sides=n)
        self.flange('Shoulder',(0,3.449,0),.297,.329,SAFETY,COAT,Y,n=n)
        self.flange('Housing',(0,3.653,0),.167,.421,NAVY,COAT,Y,n=n)
        self.lathe('Channel light',[(3.724,.356),(4.271,.356),(4.46,.268)],BULB,WHITE,sides=n)
        self.lathe('Cap',[(4.379,.391),(4.489,.394),(4.663,.14)],NAVY,COAT,sides=n)
        if self.lod:
            for a in self.loop(6):
                self.block('Globe cage',(.356*cos(a),4.076,.356*sin(a)),(.059,.739,.059),DULL,BARE)
            for y in (3.883,4.173):
                self.bead('Guard hoop',(0,y,0),.361,.025,DULL,BARE,Y,n=n,m=4)
            for y in (.796,1.184,3.101):
                self.flange('Reflective band',(0,y,0),.176,.192,SAFETY,COAT,Y,n=n)
            if self.lod==2:
                for s in (-1,1):
                    for t in (-1,1):
                        self.rivet((s*.295,.157,t*.255),.046,Y,CHROME)

    def rack(self):
        for i in range(4):
            z=(i-1.5)*.977
            hue=[JADE,STEEL,HOT,JADE][i]
            self.flange('Steam header',(0,1.279,z),13.918,.343,hue,COAT,X,n=self.count(6,10,16))
            for s in (-1,1):
                self.flange('Blank flange',(s*6.918,1.279,z),.14,.408,DULL,BARE,X,n=self.count(6,8,12))
                self.flange('Face plate',(s*6.985,1.279,z),.028,.383,CHROME,BARE,X,n=self.count(6,8,12))
            if self.lod:
                for x in (-4.26,4.26):
                    self.flange('Coupling',(x,1.279,z),.158,.428,DULL,BARE,X,n=10)
                    if self.lod==2:
                        for a in self.loop(6):
                            self.rivet((x+.074,1.279+.382*cos(a),z+.382*sin(a)),.029,X,CHROME)
        for x in (-5.491,0.,5.491):
            self.block('Beam',(x,.846,0),(.196,.196,4.519),DULL,BARE,.014)
            for s in (-1,1):
                self.block('Support',(x,.449,s*1.768),(.196,.963,.211),STEEL,BARE,.014)
                self.block('Casting',(x,.134,s*1.768),(.691,.287,.513),CONCRETE,CAST,.021)


PARTS={'ControlGate':'service','GeneratingHall':'hall','AirCooler':'cooler',
       'FlueRail':'walkway','StackCage':'cage','SteamRack':'rack','JettyBeacon':'beacon'}

if __name__=='__main__':
    for name in sys.argv[1:] or PARTS:
        for lod in range(3):
            w=Plant(name,lod)
            getattr(w,PARTS[name])()
            w.contact(.271,.479,skip=(WHITE,RED,PAPER,RADIO,STRIP,FAN,VISION,*range(21,29)))
            w.export()
