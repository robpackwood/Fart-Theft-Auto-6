"""Gas City marked pursuit vehicles.

Run from the checkout using Blender's bpy module. This creates a workshop
file with all three assemblies and the triangle streams for pack_patrol.gd.
"""
from math import pi, tau, sin, cos

import bean
from bean import (begin, finish, bpy, kit, tint, box, beam, lathe, sheet, loft, run,
                  mix, steps, Vector, grille, drl, bulb, reverse, black, rubber,
                  smoke, nickel, paint, glass, trim, lamps, tails, sides)
from motor_body import Form, Profile, band, UP, SEAL, INK, WHITE, STEEL, SILVER, ALLOY

PROFILES = [
    Profile('Cruiser',0,1.,.958,.79,1.437,.898,-1.16,-.48,.59,1.68,.793,.152,.253,.332,
            .034,.148,.176,1.281,.407,.987),
    Profile('Utility',7,1.10,1.02,.88,1.786,1.142,-1.23,-.651,1.913,2.398,1.086,.238,.384,.376,
            .028,.103,.106,1.938,.503,1.166),
    Profile('Interceptor',1,.849,.983,.761,1.243,.773,-.985,-.32,.483,1.481,.662,.111,.219,.332,
            .044,.137,.215,1.066,.299,.886),
]
RED = 'b71927'
LENS = '353b46'
GRAPHITE = '272e39'
WARM = 'ae5620'
EDGE = '697680'


class Patrol(Form):
    def __init__(self, profile, street):
        super().__init__(profile,street)
        self.unit = PROFILES.index(profile)
        self.lamp = (.636,.893,.528)[self.unit]
        self.marker = (.539,.536,.395)[self.unit]
        self.boot = (.81,.978,.693)[self.unit]

    def sweep(self, s, left, right, y, rise, depth, tip, count=11):
        return [(s*mix(left,right,t), y+rise*t, mix(depth,tip,t)) for t in steps(0,1,count)]

    def nose(self, role):
        y = self.lamp
        u = self.unit
        if role==trim:
            # Split air intakes. A raised upper rim and dark backing put
            # the optical modules and twin strobes inside the grille.
            w = (.489,.527,.545)[u]
            base = (.596,.794,.415)[u]
            h = (.274,.409,.313)[u]
            for lift,dy,edge,colour in ((.009,.029,.018,EDGE),(.016,.018,.011,INK),(.021,0,0,grille)):
                if self.street and dy==.018:
                    continue
                row = [(x,base+(.012 if self.suv else .04)*(x/w)**2,
                        (h+dy)*(1.-.22*(x/w)**6)) for x in steps(-w-edge,w+edge,28)]
                self.strip(-1,row,colour,lift)
            # Recessed vanes and vertical bars, different tooling per shop.
            if not self.street:
                rows = 7 if self.suv else 4 if not self.fast else 5
                for j in range(rows):
                    span = w*(.88 if j in (0,rows-1) else .987)
                    z = (j/(rows-1)-.5)*h*.815
                    self.strip(-1,[(x,base+z+.024*(x/w)**2,.015 if self.suv else .008)
                                   for x in steps(-span,span,17)],STEEL if self.suv else GRAPHITE,.028)
                for j in range(-6,7):
                    x = j*w/6.9
                    a = base+.031*(x/w)**2
                    run([self.end(-1,x,a+t,.023) for t in steps(-.424*h,.424*h,6)],
                        .009,black)
                # Winged shield at the center of the mesh.
                badge = self.end(-1,0,base+.018,.046)
                for r,c,d in ((.062,SILVER,0),(.053,SEAL,-.005),(.036,EDGE,-.008)):
                    lathe([(-.006,r,''),(-.011,r*.86,c),(-.012,0,c)],6,
                          badge+Vector((0,0,d)),axis='z')
                for s in sides:
                    self.strip(-1,self.sweep(s,.061,.19,base+.019,.014,.021,.005),EDGE,.046)
            if not self.fast:
                low = .389 if self.suv else .324
                self.strip(-1,[(x,low,.131-.043*(x/.63)**4) for x in steps(-.64,.64,21)],grille,.022)
                for v in (-.03,.027):
                    self.strip(-1,[(x,low+v,.013) for x in steps(-.61,.61,20)],GRAPHITE,.034)
            self.strip(-1,[(x,self.p.sill+.027+.041*(x/.87)**6,.058)
                           for x in steps(-.865,.865,31)],INK,.084,.143)
            self.push_bar()
        for s in sides:
            self.headlight(role,s)
            if role==trim:
                h = (.326,.466,.281)[u]
                self.strip(-1,self.sweep(s,.65,.86,h,.036,.159,.204),grille,.018)
                if not self.street:
                    for i in (-1,0,1):
                        self.strip(-1,self.sweep(s,.65,.839,h+.041*i,.041,.013,.015),GRAPHITE,.032)
                    self.strip(-1,self.sweep(s,.851,.869,y-.026,.0,.083,.068),WARM,.037)
            if role==lamps and self.suv:
                self.strip(-1,self.sweep(s,.702,.811,.484,.015,.036,.036),bulb,.046)

    def push_bar(self):
        # Protective boots, rubber impact faces, frame mounts and through
        # bolts. Keep the clear area between .22 and .39 for the flash pods.
        z = -self.span
        foot = self.p.sill+.106
        top = self.p.peak+(.048 if self.suv else .019)
        if self.fast:
            top = .565
        half = .431 if self.fast else .462
        for s in sides:
            x = s*half
            w = .062 if self.fast else .084
            rings = []
            for h,t,f in [(foot-.041,.61,-.074),(foot,.9,-.129),
                          (self.marker,1.,-.14),(top-.046,.87,-.134),(top,.65,-.105)]:
                rings.append([(x+.5*w*a*t,h,z+f+b*t) for a,b in
                              [(-1,.014),(-.77,0),(.77,0),(1,.014),(1,.101),(-1,.101)]])
            loft(rings,INK)
            band([(x,foot,z-.128),(x,self.marker,z-.141),(x,top-.04,z-.136)],
                 .014,SEAL,6)
            for y in (foot+.058,top-.114):
                box((x,y,z-.046),(.043,.048,.19),black)
                if not self.street:
                    lathe([(0,.009,''),(.01*s,.011,EDGE),(.013*s,0,STEEL)],6,(x+s*w/2,y,z-.088))
        # The lower tube passes below the strobes on all three chassis.
        for y in (foot+.018,top-.056):
            band([(-half,y,z-.087),(0,y,z-.104),(half,y,z-.087)],.024 if self.fast else .031,
                 GRAPHITE,6 if self.street else 14)
        if not self.fast:
            box((0,foot+.022,z-.107),(.35,.085,.061),INK,.009)
            if not self.street:
                for x in (-.133,.133):
                    box((x,foot+.024,z-.138),(.022,.014,.006),SILVER,.002)

    def headlight(self, role, s):
        y = self.lamp
        u = self.unit
        start, end = (.474,.521,.514)[u], (.871,.934,.884)[u]
        height = (.141,.232,.086)[u]
        rise = (.035,.033,.065)[u]
        if role==trim:
            self.strip(-1,self.sweep(s,start-.013,end,y,rise,height+.038,height+.012),SEAL,.018,.029)
            if not self.street:
                self.strip(-1,self.sweep(s,start-.004,end-.013,y,rise,height+.012,height),STEEL,.024)
                self.strip(-1,self.sweep(s,start,end-.019,y,rise,height,height-.014),black,.029)
        if self.suv:
            if role==lamps:
                # Vertical signature around a stack of four wide optics.
                for d in sides:
                    self.strip(-1,self.sweep(s,.554,.917,y+d*.103,.031,.021,.028),drl,.048)
                self.strip(-1,self.sweep(s,.893,.917,y+.03,.002,.218,.21,3),drl,.046)
                for x in (.615,.741):
                    for d in sides:
                        self.strip(-1,self.sweep(s,x-.05,x+.05,y+.014+d*.044,.01,.057,.057),bulb,.05)
            elif role==trim and not self.street:
                for t in range(5):
                    self.strip(-1,self.sweep(s,.811+t*.014,.818+t*.014,y+.033,0,.152,.143,2),EDGE,.036)
        elif self.fast:
            if role==lamps:
                self.strip(-1,self.sweep(s,.506,.869,y+.034,.063,.012,.025),drl,.047)
                for t in range(3):
                    x = .576+t*.094
                    self.strip(-1,self.sweep(s,x-.025,x+.042,y-.004+t*.016,
                                             .018,.039,.042,4),bulb,.052)
                self.strip(-1,self.sweep(s,.853,.876,y+.029,.021,.098,.07,4),drl,.044)
        else:
            # Recessed spherical projector lenses inside scalloped bezels.
            if role==lamps:
                for d in sides:
                    self.strip(-1,self.sweep(s,.484,.842,y+.062*d,.034,.013,.011),drl,.046)
                self.strip(-1,self.sweep(s,.483,.497,y+.002,.003,.135,.121,3),drl,.045)
            for i in (0,1):
                x, h = s*(.586+.139*i), y+.012+.012*i
                def ring(radius, depth):
                    return [self.end(-1,x+radius*cos(a),h+radius*sin(a),depth)
                            for a in steps(0,tau,8 if self.street else 24)[:-1]]
                if role==trim and not self.street:
                    loft([ring(r,d) for r,d in [(.056,.017),(.056,.042),(.05,.05),
                                                (.043,.048),(.04,.032)]],STEEL,False)
                    edge = ring(.049,.05)
                    band(edge+[edge[0]],.0027,ALLOY,5)
                if role==lamps:
                    loft([ring(.042,.027),ring(.041,.041),ring(.023,.052),ring(.009,.055)],bulb)

    def rear(self, role):
        y = self.boot
        u = self.unit
        p = self.p
        if role==trim:
            # Recessed surround, trunk edge and an undercut rear valance.
            self.strip(1,[(x,y+.01*(x/.8)**2,.178-.067*(x/.8)**2)
                          for x in steps(-.872,.872,31)],SEAL,.019)
            plate = (.636,.781,.496)[u]
            self.strip(1,[(x,plate,.195+.015*(x/.32)**2) for x in steps(-.32,.32,15)],INK,.008)
            self.strip(1,[(x,plate+.108,.018) for x in steps(-.315,.315,12)],EDGE,.023)
            self.strip(1,[(x,p.sill+.075+.028*(x/.87)**4,.164)
                          for x in steps(-.856,.856,30)],INK,.039,.064)
            if not self.street:
                for s in sides:
                    self.strip(1,self.sweep(s,.652,.822,p.sill+.183,.025,.018,.031),RED,.03)
                    band([self.end(1,s*.558,t,.003) for t in steps(plate-.134,y+.145,15)],.003,SEAL)
                for j in range(-2,3):
                    box((j*.175,p.sill+.036,self.span-.036),(.017,.074,.196),GRAPHITE,.006)
                h = p.deck+.018
                self.strip(1,[(x,h-.052*x*x,.021) for x in steps(-.713,.713,21)],GRAPHITE,.035)
        for s in sides:
            if role==trim:
                # Stainless double-wall exhaust sleeves with deep bores.
                for dx in ((0.,-.109) if self.fast else (0.,)):
                    # Follow the wrap of the valance at each outlet.
                    at = self.end(1,s*(.677+dx),.218 if self.fast else .293,.069)
                    pos = tuple(at)
                    lathe([(-.135,.056,''),(-.01,.056,STEEL),(.004,.054,ALLOY),
                           (.004,.049,SILVER),(-.041,.047,black),(-.048,0,SEAL)],
                          9 if self.street else 24,pos,axis='z')
            if role==lamps:
                self.strip(1,self.sweep(s,.354,.532,y-.046,.002,.029,.028),reverse,.041)
            if self.suv:
                z = p.back
                if role==trim:
                    self.strip(1,self.sweep(s,.679,.928,y,.026,.195,.226),SEAL,.025)
                    # The D-pillar return follows the liftgate glass. Its
                    # end meets the upper lens recess on the tail panel.
                    edge = [self.crown(s*.962,t)+Vector((s*.008,.0,.003))
                            for t in steps(p.tail+.055,p.back-.024,12)]
                    band(edge,.018,SEAL,6)
                if role==tails:
                    for d in sides:
                        self.strip(1,self.sweep(s,.57,.91,y+.059*d,.019,.038,.036),RED,.054)
                    self.strip(1,self.sweep(s,.876,.911,y+.016,.004,.152,.149),RED,.046)
                    # Tall side markers follow the liftgate rake.
                    pts = [self.crown(s*.958,t)+Vector((s*.016,.002,.019))
                           for t in steps(p.tail+.126,p.back-.053,12)]
                    band(pts,.013,RED,6)
            elif self.fast:
                if role==tails:
                    for j in range(3):
                        a = .542+j*.104
                        self.strip(1,self.sweep(s,a,a+.079,y-.022,.066,.096,.098,5),RED,.052)
                    self.strip(1,self.sweep(s,.042,.51,y+.015,.004,.017,.029),RED,.038)
            elif role==tails:
                for d in sides:
                    a = .558 if d<0 else .047
                    self.strip(1,self.sweep(s,a,.843,y+.041*d,.011,.021,.034),RED,.045)
                for x in (.55,.825):
                    self.strip(1,self.sweep(s,x,x+.027,y+.011,.004,.085,.086,3),RED,.044)
        # Top brake strip sits just under the wing or upper glass gasket.
        c = self.crown(0,p.tail+.088)
        if role==trim:
            box(c+Vector((0,-.027,.008)),(.37,.041,.091),black,.008)
        if role==tails:
            box(c+Vector((0,-.026,.056)),(.315,.019,.015),RED)

    def equipment(self):
        # Two low-profile comms antennas on an aluminium mounting plate.
        p = self.p
        for s in sides:
            pt = self.crown(s*.41,p.tail-.129)
            box(pt+UP*.008,(.076,.028,.099),GRAPHITE,.01 if not self.street else 0.)
            height = .163 if s<0 else .091
            tip = pt+Vector((.002*s,height,.031))
            if self.street:
                beam(pt,tip,.009,.009,SEAL)
            else:
                band([pt,pt+UP*.043,tip], .005, SEAL)
            if self.suv:
                # Roof rack extrusions and the four supported tread pads.
                line = [self.crown(s*.852,t)+UP*.074 for t in steps(p.header+.072,p.tail-.064,14)]
                band(line,.021,GRAPHITE)
                for i in (0,5,9,14):
                    box(line[i]-UP*.041,(.065,.098,.122),INK,.012 if not self.street else 0.)
                box((s*1.036,.248,0),(.152,.062,1.863),INK,.011 if not self.street else 0.)
                if not self.street:
                    band([(s*1.103,.251,-.855),(s*1.103,.251,.855)],.012,STEEL)
                    for j in range(-15,16):
                        box((s*1.041,.281,.053*j),(.116,.006,.023),GRAPHITE)
                for z in (-.712,.712):
                    box((s*.943,.225,z),(.258,.041,.067),black)
            if self.fast:
                # Paired bonnet cooling outlets with rear-facing vanes.
                for j in range(6 if not self.street else 2):
                    t = j/(1 if self.street else 5)
                    z = mix(-1.609,-1.286,t)
                    x = s*(.315+.077*t)
                    path = [self.lid(x+dx,z)+UP*.002 for dx in steps(-.082,.082,5)]
                    run(path,.012 if not self.street else .027,grille,.011)
                    if not self.street:
                        band([v+UP*.004 for v in path],.0028,STEEL,4)
                for i in range(3):
                    band([self.flank(s,-.862+.124*v+i*.04,.368+.23*v,.01)
                          for v in steps(0.,1.,4)],.013,GRAPHITE)
            if not self.street:
                # Tucked running lamp in the mirror and exposed reinforcement.
                z = self.first+.067
                box((s*(p.width+.164),p.belt+.11,z-.037),(.014,.011,.036),ALLOY,.005)
                for t in (-1,1):
                    band([self.flank(s,z,self.edge(z)+.026,.008)
                          for z in self.stations() if abs(z-self.axle*t)<self.arch],
                         .006,INK)
        if self.suv:
            # Squared tailgate kick plate and rear screen wiper spindle.
            self.strip(1,[(x,.557,.072) for x in steps(-.872,.872,22)],INK,.049)
            box((0,.317,self.span+.025),(.127,.103,.18),STEEL,.02)
            band([(0,.317,self.span+.104),(0,.351,self.span+.151),(0,.403,self.span+.151)],
                 .023,GRAPHITE)
            a = self.crown(.074,p.back-.112)
            b = self.crown(.798,p.back-.112)
            beam(a,b,.016,.016,SEAL)
            box(a,(.053,.032,.052),black,.012)
        if not self.fast:
            # A-pillar alley lamp, independent of the door and mirror.
            x = -.906 if self.suv else -.85
            y = p.belt+.239
            z = self.first-.092
            center = Vector((x,y,z))
            beam(self.side(-1,z+.014,.26),center,.029,.031,INK)
            lathe([(.087,0,''),(.078,.038,GRAPHITE),(.032,.082,black),
                   (-.017,.083,INK),(-.033,.078,EDGE),(-.039,.067,SILVER),
                   (-.043,.043,STEEL),(-.047,0,ALLOY)],12 if self.street else 32,center,'z')
            if not self.street:
                box(center+Vector((0,.081,.008)),(.035,.015,.063),black,.006)
                for i in range(7):
                    a = tau*i/7
                    lathe([(0,.012,''),(-.006,0,SILVER)],8,center+Vector((.038*cos(a),.038*sin(a),-.042)),'z')
        # Ducktail or a raised glass-fibre airfoil above the rear glass.
        if self.suv:
            z,h,w = p.tail+.048,p.height-.042,.816
        else:
            z = self.span-.147
            h,w = p.deck+(.118 if self.fast else .053),.829
        wing = []
        for x in steps(-w,w,7 if self.street else 21):
            y = h-.031*(x/w)**2
            back = z-.072*(x/w)**4
            wing.append([(x,y+a,back+b) for a,b in
                         [(-.015,-.084),(0,-.106),(.021,-.021),(.032,.075),
                          (.021,.093),(.004,.087),(-.01,-.021)]])
        loft(wing,GRAPHITE)
        if not self.suv:
            for s in sides:
                footing = self.lid(s*.53,z-.025)
                beam(footing,(s*.54,h-.009,z),.105,.039,black)

    def casting(self):
        # Ventilated black stamped steel and a polished center cap on the
        # standard units, reinforced forged Y spokes on the interceptor.
        begin()
        n = 28 if self.street else 72
        face = GRAPHITE if not self.fast else STEEL
        lathe([(-.069,.214,''),(-.064,.22,INK),(.094,.22,GRAPHITE),
               (.111,.216,face),(.113,.211,EDGE),(.104,.205,face),
               (.099,.198,INK),(-.071,.196,black),(-.069,.214,INK)],n)
        lathe([(.014,0,''),(.015,.17,black),(.033,.169,EDGE),
               (.037,.161,ALLOY),(.037,.096,STEEL),(.044,.085,black),(.047,0,black)],n)
        lathe([(.044,0,''),(.046,.081,black),(.082,.095,INK),(.097,.078,face),
               (.102,.063,GRAPHITE),(.112,.052,ALLOY),(.114,.045,SILVER),
               (.121,.039,EDGE),(.123,.027,STEEL),(.124,.026,SILVER),
               (.124,.022,GRAPHITE),(.125,0,INK)],n)
        spokes = 6 if self.fast else 10 if self.suv else 14
        if not self.fast:
            lathe([(.069,.086,''),(.061,.134,INK),(.085,.133,face),
                   (.101,.11,GRAPHITE),(.094,.088,face)],n)
            lathe([(.061,.174,''),(.068,.201,INK),(.097,.204,GRAPHITE),
                   (.092,.182,face),(.071,.174,face)],n)
        for j in range(spokes):
            a = tau*j/spokes
            levels = [(.065,.096,.169),(.099,.114,.159),(.156,.104,.062),
                      (.208,.097,.092)] if self.fast else [
                          (.107,.098,.49),(.145,.082,.244),(.162,.077,.262),(.202,.094,.48)]
            for s in (sides if self.fast else (0,)):
                rings = []
                for r,d,w in levels:
                    centre = a+s*mix(.058,.237,(r-.065)/.143)
                    w = w if self.fast else w*tau/spokes
                    rings.append([(depth,r*cos(centre+t*w),r*sin(centre+t*w))
                                  for t,depth in [(-1,d-.021),(-1,d-.004),(-.76,d),
                                                  (.76,d),(1,d-.004),(1,d-.021)]])
                loft(rings,face)
                if self.fast and not self.street:
                    band([ring[2] for ring in rings],.002,ALLOY,4)
        if not self.street:
            for j in range(6 if self.suv else 5):
                a = tau*j/(6 if self.suv else 5)
                lathe([(.089,.013,''),(.1,.013,black),(.104,.011,STEEL),
                       (.113,.009,ALLOY),(.115,0,EDGE)],6,(0,.068*cos(a),.068*sin(a)))
            lathe([(.078,0,''),(.117,.004,black),(.119,0,STEEL)],8,(0,.188,.065))
        return finish(self.p.name+'Rim'+str(int(self.street)),self.street)

    def interior(self):
        from cabins import base_cabin, wheel
        begin()
        colours = [(INK,'36404a','556572'),('1b2128','3d454e','73777a'),
                   ('171f2a','263342','8f9dac')][self.unit]
        base_cabin(colours,self.fast,self.suv,True)
        if not self.fast:
            # Perforated steel partition behind the front seatbacks.
            box((0,.683,.086),(1.385,.549,.046),INK,.017)
            band([(-.678,.719,.082),(-.638,1.223,.082),(-.563,1.283,.082),
                  (.563,1.283,.082),(.638,1.223,.082),(.678,.719,.082)],.021,GRAPHITE)
            for i in range(-14,15):
                box((.041*i,1.111,.087),(.006,.319,.007),GRAPHITE)
            for i in range(1,7):
                box((0,.949+i*.044,.086),(1.239,.006,.008),GRAPHITE)
            for s in sides:
                box((s*.335,.833,.038),(.506,.102,.056),GRAPHITE,.012)
                box((s*.335,.86,.007),(.383,.013,.009),STEEL)
            if self.suv:
                for s in sides:
                    box((s*.367,.77,1.49),(.62,.241,.392),GRAPHITE,.024)
                    box((s*.367,.91,1.49),(.636,.058,.416),SEAL,.014)
                    for k in sides:
                        box((s*.367+.168*k,.859,1.707),(.063,.071,.019),STEEL,.006)
        # Radio stack and the sprung clip for the handset.
        box((0,.698,-.51),(.255,.146,.278),INK,.021,segments=2)
        box((0,.772,-.533),(.229,.01,.16),SEAL)
        for i in range(-3,4):
            for row in range(3):
                colour = ('94302a','35699a','7a8891')[row]
                box((i*.029,.781,-.571+.037*row),(.02,.009,.021),colour,.002)
        box((-.121,.798,-.399),(.054,.114,.049),GRAPHITE,.012,segments=2)
        for j in range(5):
            box((-.121,.79+.009*j,-.374),(.034,.004,.003),SEAL)
        coil = [(-.115+.009*cos(t*18*tau),.744-.071*sin(t*pi),-.384+.141*t+.008*sin(t*18*tau))
                for t in steps(0,1,89)]
        band(coil,.0023,black,4)
        # A dash-mounted incident terminal with a recessed street grid.
        if not self.fast:
            center = Vector((.135,.939,-.714))
            beam((.135,.691,-.6),center,.034,.038,GRAPHITE)
            box(center,(.292,.196,.036),INK,.013,segments=2)
            box(center+Vector((0,0,.019)),(.254,.164,.009),'244054')
            for j in range(5):
                box(center+Vector((0,j*.029-.058,.025)),(.231,.002,.002),'718997')
            for j in range(7):
                box(center+Vector((j*.032-.096,0,.025)),(.002,.135,.002),'677c8b')
            band([center+Vector((x,y,.029)) for x,y in
                  [(-.092,-.016),(-.029,-.016),(-.029,.043),(.053,.043),(.053,.058)]],.0029,'77dfcf',4)
            box(center+Vector((-.046,.068,.026)),(.119,.009,.004),'78b9dd')
            box(center+Vector((.054,.058,.027)),(.012,.012,.008),'ffc344')
        # Dash camera and two screws at the base of the windshield.
        box((.281,.861,-.992),(.101,.06,.089),SEAL,.009)
        lathe([(.012,.021,''),(-.015,.022,STEEL),(-.02,.018,SEAL),(-.02,0,LENS)],
              12,(.281,.868,-1.039),'z')
        seats = finish(self.p.name+'Cabin')
        rim = wheel(self.p.name,INK,EDGE,self.fast)
        return seats,rim


def build(profile,index):
    # Group the editable Blender parts in a full-size inspection row.
    collection = bpy.data.collections.new(profile.name)
    bpy.context.scene.collection.children.link(collection)
    def mount(part, position=(0.,0.,0.), scale=(1.,1.,1.)):
        if part.name in bpy.context.scene.collection.objects:
            bpy.context.scene.collection.objects.unlink(part)
        collection.objects.link(part)
        part.location = (position[0]+(index-1)*3.5,-position[2],position[1])
        part.scale = (scale[0],scale[2],scale[1])
    for lod in (0,1):
        body = Patrol(profile,bool(lod))
        for role,name in enumerate(('Enamel','Glazing','Fittings','Projectors','Stop')):
            begin()
            body.panels(role)
            body.cabin(role)
            body.nose(role)
            body.rear(role)
            if role==trim:
                body.equipment()
            part = finish(profile.name+name+str(lod),bool(lod))
            if role==lamps:
                for code in (drl,bulb,reverse):
                    slot = part.material_slots[tint(code)]
                    slot.link = 'OBJECT'
                    optical = kit.colors[code].copy()
                    optical.diffuse_color = (.13,.21,.29,1) if code==bulb else (.71,.82,.94,1)
                    slot.material = optical
            mount(part)
        rim = body.casting()
        if lod:
            mount(rim)
        else:
            for i,(s,d) in enumerate(((-1,-1),(1,-1),(-1,1),(1,1))):
                width = .761*(1.112 if not index else 1.164)
                r = profile.tyre/.332*1.065
                mount(rim.copy() if i else rim,(s*width,profile.tyre,d*body.axle),
                      (s*(1.32 if body.fast else 1.23),r,r))
            mouth = body.end(1,.677,.218 if body.fast else .293,.069)
            (bean.out/(profile.name+'.pipe')).write_text(' '.join(map(str,mouth)))
            cabin,steering = body.interior()
            offset = [(0,0,0),(0,.255,.067),(0,-.11,.123)][index]
            size = Vector((1,.918,.849) if body.fast else (1,1,1))
            mount(cabin,offset,size)
            mount(steering,Vector(offset)+Vector((-.4256,.9185,-.755))*size,size)
            steering.rotation_euler.x=-.362


if __name__=='__main__':
    bean.out = bean.root/'.build-tools/graphics/patrol'
    bean.out.mkdir(parents=True,exist_ok=True)
    for i,profile in enumerate(PROFILES):
        build(profile,i)
        bean.coach_cavity.workshop(bean.out, profile.name)
    for c,mat in kit.colors.items():
        mat.metallic = .73 if c in (nickel,SILVER,STEEL,WHITE) else .16
        mat.roughness = .208 if c in (SILVER,WHITE) else .415
    bpy.ops.wm.save_as_mainfile(filepath=str(bean.root/'docs/graphics/sources/MotorPool.blend'),compress=True)
