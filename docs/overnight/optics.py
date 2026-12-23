"""Form sealed headlamp and tail clusters on the civilian bumper returns.

All dimensions are metres. Each insert has a local map for its optics as
well as its chassis position for damage, dirt and distance filtering. The
projector, stop and turn chambers share draws with the other working lamps.
"""
from math import pi, tau, sin, cos, ceil
import numpy as np
from mathutils import Vector
import parts as kit

# Four units between islands leave a guard strip on both sides. Local
# coordinates span -1..1 on each axis. See scripts/coach_led.gdshader.
GUIDE, PROJECTOR, INDICATOR, RED, STOP, BACKUP, CELL, RING, HALO, BAR = range(1, 11)
BLACK = '10151b'
DARK = '181f2a'
SATIN = '343d49'
SILVER = '949fa9'
BEAD = 'c6d0d9'
GUNMETAL = '526176'
WINE = '57131d'
GARNET = '761425'
TINT = {GUIDE:'dfe6ed',PROJECTOR:'526d88',INDICATOR:'d58326',RED:'951327',
        STOP:'c01218',BACKUP:'a6afb7',CELL:'b4c9d5',RING:'b21420',HALO:'c6d8e9',BAR:'9c0a12'}


def write_uv(obj, path):
    mesh = obj.data
    layer = mesh.uv_layers.active
    indices = [k for tri in mesh.loop_triangles for k in reversed(tri.loops[:])]
    uv = np.asarray([p.uv[:] for p in layer.data], dtype='<f4')[indices]
    # The curved V12 guide comes from the original continuous sweep
    # in coach.py. It belongs to the daylight circuit in both directions.
    if path.stem=='02_3':
        uv[(uv==0.).all(axis=1),0]=4.*GUIDE
    assert len(uv) and np.isfinite(uv).all()
    uv.tofile(str(path)+'.uv')


def quad(points, tint, optical=0):
    f = kit.mesh.faces.new([v[0] for v in points])
    f.material_index = kit.tint(tint)
    if optical:
        layer = kit.mesh.loops.layers.uv.active
        for loop, (_, u, v) in zip(f.loops, points):
            loop[layer].uv = (4.*optical+u, v)


def connect(a, b, tint, role=0, closed=False):
    for k in range(0 if closed else 1, len(a)):
        quad([a[k-1], a[k], b[k], b[k-1]], tint, role)


class Lights:
    def __init__(self, body, slot):
        self.body, self.slot = body, slot
        self.series = body.car
        self.top = body.model['ends'][1][2]
        self.lip = body.model['lip']
        self.width = body.model['width']

    def mount(self, side, d):
        self.side, self.d = side, d

    def xyz(self, x, y, depth):
        return self.body.face(self.d, self.side*x, y, depth)

    def draw(self, code):
        return self.slot == (self.body.TRIM if not code else
                             self.body.TAIL if code in (RED, STOP, RING, BAR) else self.body.HEAD)

    def panel(self, x, y, width, height, depth, kind=0, *, tilt=0., flare=0.,
              crown=0., angle=0., corner=.29, shade=DARK, lip=SATIN):
        """Roll the edge, then dish the reflector or bow the clear cover.
        The cut line follows the corner, including under the outer cells.
        """
        if not self.draw(kind):
            return
        a, b = width*.5, height*.5
        radius = min(a,b)*corner
        bevel = min(.002 if kind else .0044, .28*min(a,b))
        # Sample across the middle too. A face across only the outline
        # cuts through the bumper on a square truck or long curved guide.
        steps = max(2, ceil(height/.061))
        yy = [-b, -b+radius*.27]+[-b+radius+(height-2*radius)*i/steps for i in range(steps+1)]+[b-radius*.27,b]
        across = max(2, ceil(width/.054))
        def grid(sign):
            last, left, right = [], [], []
            for dy in yy:
                cut = max(0., abs(dy)-b+radius)
                w = a-radius+(max(0.,radius**2-cut**2))**.5
                row = []
                for i in range(across+1):
                    dx = w*(2*i/across-1)
                    u, v = dx/a, dy/b
                    band = tilt*u + crown*(1.-u*u)
                    x0 = x+dx+dy*angle
                    y0 = y+band+dy*(1.+flare*u)
                    face = (1.-u*u)*(1.-v*v)
                    p = depth+bevel*(.84*face if kind else -.7*face)
                    if sign<0:
                        p = depth - (.006 if kind else .021)
                    row.append((kit.v3(self.xyz(x0,y0,p)),u,v))
                if last:
                    if sign>0:connect(last, row, TINT[kind] if kind else shade, kind)
                else:
                    bottom = row
                left.append(row[0])
                right.append(row[-1])
                last = row
            return bottom[:-1]+right[:-1]+last[:0:-1]+left[:0:-1]
        edge = grid(1)
        rear = grid(-1)
        # The return faces the painted shell. Close at the perimeter
        # without keeping a second copy of the optical surface.
        quad(rear,TINT.get(kind,BLACK),kind)
        chamfer = []
        for _,u,v in edge:
            x0 = x+u*(a+bevel)+b*v*angle
            y0 = y+tilt*u+crown*(1.-u*u)+v*(b+bevel)*(1.+flare*u)
            chamfer.append((kit.v3(self.xyz(x0,y0,depth-.67*bevel)),u,v))
        connect(edge, chamfer, TINT.get(kind, lip), kind, True)
        connect(chamfer, rear, TINT.get(kind, BLACK), kind, True)

    def radial(self, x, y, radius, profile, code=0, *, aspect=1., segments=24):
        if not self.draw(code):
            return
        rings = []
        for r, depth, _tint in profile:
            # The ring vertices are on the local curved bumper, including
            # the ring at the back of the recess.
            row = []
            for i in range(segments):
                t = i*tau/segments
                u,v = r*cos(t),r*sin(t)
                row.append((kit.v3(self.xyz(x+u*radius,y+v*radius*aspect,depth)), u,v))
            rings.append(row)
        for i,row in enumerate(rings):
            connect(rings[i-1],row,TINT.get(code,profile[i][2]),code,True)

    def spot(self, x, y, radius, base, aspect=1., halo=False, shape=PROJECTOR):
        """Nested ferrule, satin black return, polished lip and a convex
        aspheric insert. Keep the metal and glass physically separate.
        """
        n = 28 if radius>.042 else 20
        high = min(.014,radius*.32)
        self.radial(x,y,radius,[
            (1.,base-.01, BLACK), (1.,base+.56*high,DARK),(.94,base+.8*high,SATIN),
            (.86,base+.82*high,BEAD),(.78,base+.64*high,GUNMETAL),(.69,base+.21*high,BLACK),
            (.635,base+.32*high,SILVER),(.45,base-.012,SATIN)],aspect=aspect,segments=n)
        if halo:
            self.radial(x,y,radius,[(.898,base+.68*high,''),(.882,base+.9*high,''),
                (.772,base+.92*high,''),(.77,base+.43*high,'')],HALO,aspect=aspect,segments=n)
        self.radial(x,y,radius*.672,[(1.,base-.006,''),(.99,base+.35*high,''),
                    (.83,base+.665*high,''),(.596,base+.93*high,''),
                    (.34,base+1.066*high,''),(.003,base+1.12*high,''),
                    (.003,base-.007,'')],shape,aspect=aspect,segments=n)

    def arm(self, path, normals, depth, h, role=0, shade=BLACK):
        # A closed strip swept in a vertical plane along the curved corner.
        if not self.draw(role):
            return
        rows = []
        lengths = [0.]
        for p,q in zip(path, path[1:]):
            lengths.append(lengths[-1]+(p-q).length)
        for i,(p,n) in enumerate(zip(path,normals)):
            u = lengths[i]/lengths[-1]
            crown = h*(1.-.48*u)
            section = []
            for v,w in [(-1.,-.002),(-1.,depth*.75),(-.71,depth),(0.,depth+.0014),
                        (.71,depth),(1.,depth*.75),(1.,-.002)]:
                vtx = p+n*w+Vector((0.,crown*v,0.))
                section.append((kit.v3(vtx),u*2.-1.,v))
            if rows:connect(rows[-1],section,TINT.get(role,shade),role,True)
            rows.append(section)
        quad(rows[0],TINT.get(role,shade),role)
        quad(rows[-1],TINT.get(role,shade),role)

    def returns(self):
        for d,points in self.body.model['returns']:
            self.mount(self.side,d)
            nose = d<0.
            y = self.lip-.067 if nose else self.top-.105
            anchor = self.width-(.165 if nose else .122)
            if nose and self.series==8:anchor=self.width-.13
            # Follow the rail to its end, including the brake bar above
            # the centre line of the rear housing.
            lift = (.028 if self.series in (0,1,5) else .0) if not nose else .003
            path, normals = [], []
            for i in range(5):
                t = i/5
                x = anchor*(1.-t)+t*points[0][0]
                y0 = y+lift*(1.-t*t)
                path.append(Vector(self.xyz(x, y0, .021*(1.-t*t))))
                normals.append(Vector((self.side*t,0.,d*(1.-t))).normalized())
            for x,y,z in points:
                path.append(Vector((self.side*x,y,z)))
                normals.append(Vector((self.side,0.,0.)))
            self.arm(path,normals,.011,.014 if nose else .017,shade=DARK)
            self.arm(path,normals,.017,.007 if nose else .009,GUIDE if nose else RED)

    def repeater(self):
        side, xyz, _ = next(v for v in self.body.model['mirrors'] if v[0]==self.side)
        x,y,z = xyz
        line, normals = [], []
        for u,along,dy,theta in [(-.051,-.082,-.001,.0),(-.017,-.085,-.001,.0),
                                 (.023,-.085,.0,.1),(.065,-.082,.001,.21),(.095,-.075,.003,.39),
                                 (.122,-.054,.006,.89),(.137,-.027,.008,1.28),
                                 (.139,.0,.011,1.57),(.139,.034,.014,1.57)]:
            line.append(Vector((x+side*u,y-.013+dy,z+along+.15*u)))
            normals.append(Vector((side*sin(theta),0.,-cos(theta))))
        self.arm(line,normals,.005,.010,shade=BLACK)
        self.arm(line,normals,.007,.0069,INDICATOR)

    def nose(self):
        p = self.panel
        car = self.series
        x = self.width-(.143 if car in (1,2) else .113)
        y = self.lip-(.136 if car in (6,7,9) else .084)
        if car == 6:
            # Circular LED headlight with a shield over the upper beam
            # and the small position lights set into each half moon.
            y -= .058
            p(.704,y,.341,.341,.014,corner=.22,shade=BLACK)
            self.radial(.695,y,.153,[(1.,.003,DARK),(1.,.015,SATIN),(.975,.027,BEAD),
                (.946,.028,SILVER),(.918,.023,BLACK),(.854,.023,DARK),
                (.751,.025,SATIN),(.732,.02,BEAD),(.716,.015,GUNMETAL),(.713,.002,DARK)],segments=44)
            self.radial(.695,y,.137,[(1.,.022,''),(.984,.029,''),(.873,.033,''),
                (.845,.029,''),(.82,.023,'')],HALO,segments=44)
            for s in (-1,1):
                p(.695+s*.079,y-.005,.036,.027,.027,CELL,corner=.62)
            self.spot(.695,y+.014,.064,.022,.89)
            p(.695,y-.067,.126,.021,.021,lip=GUNMETAL,shade=BLACK)
            p(.695,y-.067,.103,.013,.026,GUIDE)
            p(.695,y-.203,.288,.048,.013,lip=SATIN)
            p(.695,y-.203,.257,.029,.018,INDICATOR)
        elif car in (7,9):
            # The van has a bridge across the front. The pickup carries
            # two deep stacked optics under a three-sided light guide.
            van = car==7
            outer = .863 if van else .878
            p(.731,y-.061,.369,.353,.014,tilt=.005,lip=GUNMETAL,shade=BLACK,corner=.23)
            p(.737,y-.062,.332,.321,.02,lip=SATIN,shade=DARK)
            for j in range(2):
                h = y-.012-j*.119
                if van:
                    p(.692,h,.167,.079,.025,lip=SILVER)
                    for dx in (-.045,.0,.045):
                        p(.692+dx,h,.037,.056,.032,PROJECTOR,corner=.49,tilt=.001)
                else:
                    self.spot(.696,h,.073,.024,.728,halo=(j==0))
                for dx in (-1,1):
                    p(.695,h+dx*.048,.145,.004,.027,shade=GUNMETAL)
            if van:
                p(.169,y+.063,.335,.016,.023,GUIDE)
                p(.449,y+.063,.238,.016,.023,GUIDE)
                p(.414,y+.009,.224,.032,.014,lip=SATIN)
                p(.418,y+.012,.208,.022,.02,INDICATOR)
            p((outer+.565)*.5,y+.064,outer-.533,.019,.03,GUIDE,tilt=.002,flare=.23)
            p(outer,y-.056,.035,.261,.031,GUIDE,corner=.86,angle=.031)
            if van:
                p(.705,y-.187,.186,.021,.027,CELL)
            else:
                p(.732,y-.185,.319,.016,.029,GUIDE,tilt=-.002)
                p(.803,y-.059,.025,.201,.029,INDICATOR)
        elif car == 8:
            # Each optical tile has its own bevel. The lower row
            # contains real dipped beams and a separate outboard flasher.
            p(.422,y-.03,.849,.181,.018,corner=.29,shade=BLACK)
            for i in range(6):
                h = .407+i*.076
                p(h,y+.006,.061,.049,.027,CELL,corner=.43)
                if i in (0,5):
                    p(h,y-.068,.057,.045,.026,INDICATOR if i else CELL)
                else:
                    p(h,y-.065,.062,.055,.028,PROJECTOR,corner=.51)
            p(.579,y+.039,.467,.005,.024,shade=GUNMETAL)
        else:
            # Low leading edge on the sports cars, gently rising into the
            # fender. The V12 waterfall guide mates to the outer end.
            inner = .482 if car==5 else .338
            offset = {0:.046,1:.066,2:.093,5:.04}[car]
            mid = (x+inner)*.5
            height = y-.5*offset-.012
            p(mid,height,x-inner+.015,.119,.014,tilt=offset*.5,flare=.183,corner=.42,
              shade=BLACK,lip=GUNMETAL,angle=.16)
            p(mid+.003,height+.001,x-inner-.004,.099,.018,tilt=offset*.5,
              flare=.195,shade=DARK,lip=SATIN,angle=.16)
            p(mid,y-.5*offset+.019,x-inner-.014,.014,.033,GUIDE,tilt=.5*offset,
              flare=.35,angle=.21,crown=.004)
            if car in (0,1,2):
                if car == 0:
                    self.spot(.644,y-.039,.046,.02,.84)
                    self.spot(.749,y-.03,.049,.02,.85,True)
                    for j in range(4):
                        p(.468+.033*j,y-.057+j*.003,.022,.031,.024,CELL,angle=.22)
                elif car == 1:
                    for j in range(3):
                        h=y-.044+.012*j
                        self.spot(.583+j*.087,h,.039,.021,.845,j==2)
                    for j in range(3):
                        p(.468+.031*j,y-.054+.006*j,.013,.021,.031,GUIDE,angle=.48)
                else:
                    for j in range(3):
                        p(.523+j*.055,y-.068+.01*j,.044,.04,.028,PROJECTOR,angle=.22)
                    self.spot(.733,y-.038,.052,.024,.845,True)
                    self.body.v12_guide(self.side,self.slot)
                p(.658 if car!=2 else .573,y-.082 if car!=2 else y-.11,.173,.009,.027,
                  INDICATOR,tilt=.01 if car!=2 else .016,flare=.19)
            else:
                for j in range(2):
                    h=y-.054+j*.015
                    self.spot(.577+j*.139,h,.051,.022,.656)
                    p(.632+j*.142,h,.021,.035,.027,CELL)
                p(.816,y-.021,.038,.061,.026,INDICATOR,angle=.275)
                p(.685,y-.224,.173,.035,.029,PROJECTOR,tilt=.005,corner=.71)
            if car in (0,1,5):
                # A small lens in the fascia return just below the guide.
                p(x-.044,y-.065,.069,.006,.02,shade=SILVER,tilt=.003)

    def tail(self):
        p, car = self.panel, self.series
        outer = self.width-.088
        y = self.top-(.187 if car in (6,7,9) else .118)
        if car in (6,7,9):
            x0 = .677 if car==9 else .717
            mid, w = (outer+x0)*.5, outer-x0
            p(mid,y-.106,w+.014,.487,.012,lip=BLACK,shade=WINE)
            p(mid,y-.106,w-.004,.468,.016,lip=GARNET,shade=BLACK)
            p(outer-.028,y-.108,.024,.416,.03,RED,angle=.028,corner=.77)
            for j in range(2):
                h = y+.042-j*.183
                p(mid-.019,h,w-.072,.138,.022,lip=SATIN,shade=WINE)
                p(mid-.019,h,w-.085,.106,.027,STOP,corner=.27)
            p(mid-.023,y-.048,w-.075,.033,.028,INDICATOR)
            p(mid-.023,y-.267,w-.073,.04,.028,BACKUP)
            if car==7:
                p(.498,y+.073,.779,.052,.018,tilt=.014,flare=.3,lip=BLACK,shade=WINE)
                p(.511,y+.073,.774,.019,.03,RED,tilt=.014,flare=.42)
        elif car==2:
            p(.446,y-.015,.894,.197,.014,tilt=.015,flare=.047,shade=BLACK,lip=SATIN)
            for j in range(2):
                cx = .61+j*.187
                self.radial(cx,y,.085,[(1.,.009,BLACK),(1.,.021,DARK),(.958,.025,SATIN),
                        (.909,.026,WINE),(.533,.026,WINE),(.5,.021,GARNET),(.493,.012,BLACK)],segments=32)
                self.radial(cx,y,.076,[(1.,.022,''),(.973,.031,''),(.883,.034,''),
                        (.68,.034,''),(.64,.031,''),(.617,.022,'')],RING,segments=36)
                self.radial(cx,y,.036,[(1.,.015,''),(.92,.023,''),(.7,.025,''),
                        (.002,.029,''),(.002,.013,'')],STOP,segments=20)
            p(.415,y-.003,.159,.021,.021,INDICATOR)
            p(.417,y-.053,.132,.026,.024,BACKUP)
        else:
            zero = 0. if car in (1,5,8) else .324
            x = (outer+zero)*.5
            p(x,y-.012,outer-zero+.01,.147,.012,tilt=.018,flare=.245,shade=BLACK,lip=DARK,
              angle=-.078)
            p(x,y-.012,outer-zero-.015,.121,.017,tilt=.018,flare=.249,
              lip=GUNMETAL,shade=DARK,angle=-.078)
            if car==8:
                for j in range(7):
                    cx = .402+j*.072
                    p(cx,y+.006*j-.034,.059,.06,.027,STOP,corner=.42)
                p(.739,y-.055,.176,.018,.024,INDICATOR,tilt=.004)
                p(.522,y-.068,.142,.014,.022,BACKUP,tilt=.004)
            else:
                p(x,y+.02,outer-zero-.018,.016,.028,RED,tilt=.022,flare=.32,crown=-.006)
                if car==1:
                    for j in range(3):
                        p(.641+j*.092,y+j*.006-.014,.045,.064,.031,STOP,angle=.43)
                    p(.51,y-.026,.117,.016,.025,INDICATOR,tilt=.004)
                elif car==5:
                    p(.72,y-.004,.267,.032,.027,STOP,tilt=.008,flare=.39)
                    p(.728,y-.042,.253,.016,.028,INDICATOR,tilt=.01,flare=.26)
                else:
                    p(.725,y-.014,.233,.033,.029,STOP,tilt=.013,flare=.18)
                    p(.72,y-.054,.24,.013,.023,INDICATOR,tilt=.009)
                p(.494,y-.055,.131,.018,.021,BACKUP,tilt=.004)

    def build(self):
        for s in (-1.,1.):
            self.mount(s,-1.)
            self.nose()
            self.mount(s,1.)
            self.tail()
            self.returns()
            self.repeater()
