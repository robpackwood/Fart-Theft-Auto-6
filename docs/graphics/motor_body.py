"""Common forming tools for the Gas City motor pool. Units are metres.

The dimensions mark hard points shared with DoorCut, the running gear,
the glass shader, the lidar shell used for rolling and the mounted plate.
Body panels are formed from continuous sections in Blender. The street
mesh samples the same curves with fewer stations.
"""
from dataclasses import dataclass
from math import pi, tau, cos, sin, sqrt, exp, copysign

import bean
from bean import (coach, Vector, mix, ease, steps, loft, sheet, box, run,
                  black, rubber, smoke, nickel, grille, paint, glass, trim)

UP = Vector((0, 1, 0))
INK = '161c26'
SEAL = '0e1119'
ALLOY = 'a1adb7'
SILVER = 'd2dce1'
STEEL = '465364'
PANE = '465269'
WHITE = 'e8ebf1'


def band(path, radius, colour, segments=6):
    """A bevelled extrusion with a transported frame. Avoid box joints."""
    p = [Vector(value) for value in path]
    loop = (p[-1]-p[0]).length < .00001
    across = None
    rings = []
    for i, origin in enumerate(p):
        a = p[i-1] if i else p[-2] if loop else origin
        b = p[i+1] if i < len(p)-1 else p[1] if loop else origin
        tangent = (b-a).normalized()
        if across is None:
            across = UP if abs(tangent.y) < .94 else Vector((0, 0, 1))
        normal = tangent.cross(across).normalized()
        across = normal.cross(tangent).normalized()
        rings.append([origin+radius*(across*cos(tau*j/segments)+normal*sin(tau*j/segments))
                      for j in range(segments)])
    if loop:
        rings[-1] = rings[0]
    loft(rings, colour, not loop)


@dataclass(frozen=True)
class Profile:
    name: str
    series: int
    ratio: float
    width: float
    inner: float
    height: float
    belt: float
    front: float
    header: float
    tail: float
    back: float
    peak: float
    sill: float
    low: float
    tyre: float
    shoulder: float
    pillar: float
    taper: float
    rear_post: float
    running: float
    deck: float


class Form:
    def __init__(self, profile, street):
        self.p = p = profile
        self.street = street
        self.axle = 1.318*p.ratio
        self.arch = p.tyre + (.065 if p.series == 7 else .047)
        self.span = 2.28*p.ratio
        self.suv = p.series == 7
        self.fast = p.series == 1
        self.first = -self.axle+p.tyre+.11
        self.coupe_end = .416 if self.fast else .122
        self.n = 4 if street else 13
        self.bends = 2 if street else 7

    def width(self, z):
        p = self.p
        flare = exp(-((abs(z)-self.axle)/.515)**2)
        corner = ease(self.span-.5, self.span, abs(z))
        return p.width+p.shoulder*flare-(.043 if self.suv else .071)*corner

    def belt(self, z):
        p = self.p
        nose = (p.peak-p.belt)*(1-ease(-self.span, p.front, z))
        return p.belt+nose+(p.deck-p.belt)*ease(-.13, self.span, z)

    def edge(self, z):
        d = abs(abs(z)-self.axle)
        if d <= self.arch:
            return self.p.tyre+sqrt(max(0., self.arch**2-d*d))
        return mix(self.p.tyre, self.p.sill, ease(self.arch, self.arch+.066, d))

    def wrap(self, x, y, z):
        u = abs(x/self.width(z))
        # Bumper crowns turn into the quarter panels. Keep the upper
        # surface clear of the permanent license plate and its frame.
        radius = (.111 if self.suv else .204 if self.fast else .164)*u**3+.034*u**8
        guard = .031*exp(-((y-self.p.running)/.082)**2)
        chin = -.061*(1-ease(self.p.sill, self.p.sill+.13, y))
        reach = (guard+chin-radius)*ease(self.span-.458, self.span, abs(z))
        return Vector((x, y, z+copysign(1., z)*reach))

    def end(self, d, x, y, depth=0.):
        return self.wrap(x, y, d*self.span)+Vector((0, 0, d*depth))

    def flank(self, s, z, y, depth=0.):
        p = self.p
        relief = 1-ease(self.span-.375, self.span, abs(z))
        above = self.belt(z)-y
        arch = sqrt((abs(z)-self.axle)**2+(y-p.tyre)**2)-self.arch
        ridge = .021*exp(-((above-.13+.018*z)/.041)**2)
        hollow = .026*exp(-((above-.39+.047*z)/.113)**2)
        muscle = .016*exp(-((arch-.026)/.03)**2)
        undercut = .065*(1-ease(p.sill, p.sill+.2, y))
        if self.fast:
            hollow += .03*exp(-((z-.72)/.36)**2)*ease(.09, .25, above)
        if self.suv:
            ridge += .019*exp(-((y-.485)/.023)**2)
        width = self.width(z)+(.012+muscle+ridge-undercut-hollow)*relief
        return self.wrap(s*(width+depth), y, z)

    def lid(self, x, z):
        p = self.p
        t = abs(x)/p.inner
        cowl = ease(-self.span, p.front, z)
        ridge = exp(-((t-.58-.22*cowl)/.094)**2)
        rise = .046 if self.suv else .036
        profile = rise*(1-t*t)
        if z <= p.front:
            bulge = (.053 if self.fast else .026)*(1-ease(.32, .55, t))
            profile += (bulge+.035*ridge)*sin(pi*cowl)
        else:
            profile += .012*ease(self.span-.34, self.span, z)*(1-t*t)
        return self.wrap(x, self.belt(z)+profile, z)

    def section(self, s, z):
        p = self.p
        top = self.belt(z)
        y = top-(.084 if self.suv else .061)+.044*exp(-((abs(z)-self.axle)/.469)**2)
        column = [self.flank(s, z, t) for t in steps(self.edge(z), y, self.n)]
        outer = abs(column[-1].x)
        for t in steps(0., pi/2, self.bends)[1:]:
            x = mix(outer, p.inner, 1-cos(t))
            column.append(self.wrap(x*s, mix(y, top, sin(t))+.007*sin(2*t), z))
        return column

    def stations(self):
        marks = [-self.span, self.p.front, 0., self.p.back, self.span]
        for s in (-1, 1):
            marks.extend(s*(self.axle+self.arch*cos(t)) for t in steps(0, pi, 9 if self.street else 28))
            for d in (-1, 1):
                marks.extend(s*(self.axle+d*(self.arch+t)) for t in (.016, .044, .066))
        marks.extend(z for z in steps(-self.span, self.span, self.n*3)
                     if abs(abs(z)-self.axle)>self.arch+.067)
        stations = []
        for z in sorted(marks):
            if not stations or z-stations[-1]>.0001:
                stations.append(z)
        return stations

    def panels(self, role):
        p = self.p
        zz = self.stations()
        if role == paint:
            for s in (-1, 1):
                sheet([self.section(s, z) for z in zz], (s, .96, 0), WHITE)
            xx = steps(-p.inner, p.inner, 2*self.n)
            for d in (-1, 1):
                zs = [z for z in zz if z >= p.back] if d>0 else [z for z in zz if z <= p.front]
                sheet([[self.lid(x, z) for x in xx] for z in zs], (0, 1, 0), WHITE)
                z = d*self.span
                edge = self.section(-1, z)[self.n:]+[self.lid(x,z) for x in xx[1:-1]]
                edge += list(reversed(self.section(1, z)[self.n:]))
                sheet([[self.end(d, point.x, mix(p.sill, point.y, t)) for point in edge]
                       for t in steps(0, 1, self.n)], (0, 0, d), WHITE)
        elif role == trim:
            box((0, p.sill, 0), (p.inner*2, .056, 2*self.span-.348), black)
            for s in (-1, 1):
                lip = [self.flank(s, z, self.edge(z)) for z in zz]
                sheet([[q, q-Vector((s*.33,0,0)), Vector((q.x-s*.33,p.sill,q.z))]
                       for q in lip], (s,-1,0), SEAL)
                if self.suv or not self.street:
                    band(lip, .022 if self.suv else .009, rubber, 4 if self.street else 7)
                box((s*(p.width-.042), p.sill+.016, 0), (.148, .078, -self.first*2+.012),
                    INK, 0 if self.street else .017)
                if not self.street:
                    self.joints(s)
            if not self.street:
                for s in (-1, 1):
                    band([self.lid(s*p.inner*(.57+.197*t),
                                   mix(-self.span+.033,p.front-.017,t))+UP*.003
                          for t in steps(0,1,23)], .0028, SEAL)
                    band([self.lid(s*(p.inner-.018), z)+UP*.002
                          for z in steps(p.back, self.span-.025, 16)], .0026, SEAL)

    def joints(self, s):
        p = self.p
        back = self.coupe_end if self.fast else -self.first
        for z in sorted(set([self.first, self.coupe_end, back])):
            crown = self.section(s, z)[self.n:]
            gap = [self.flank(s, z, y, .0025) for y in steps(p.low, crown[0].y, 19)]
            gap.extend(v+Vector((s*.002, .002, 0)) for v in crown[1:])
            band(gap, .003, SEAL)
        band([self.flank(s, z, p.low, .003) for z in steps(self.first, back, 27)], .003, SEAL)
        for z in sorted(set([self.coupe_end, back])):
            y = p.belt*.761+p.low*.239-.024
            handle = self.flank(s, z-.142, y, .015)
            box(handle, (.038,.045,.197), SEAL, .013, segments=3)
            box(handle+Vector((s*.017,.007,0)), (.023,.029,.162), STEEL, .009, segments=2)
            if z == self.coupe_end:
                bean.lathe([(-.006,.008,''),(.006,.008,nickel),(.007,0,black)],
                           12, handle+Vector((s*.028,0,.055)))
        if s < 0:
            fuel = [self.flank(s, self.axle+.268+.083*cos(t), self.belt(self.axle)-.123+.069*sin(t), .001)
                    for t in steps(0, tau, 28)]
            band(fuel, .0028, SEAL)

    def crown(self, u, z):
        p = self.p
        rise = min((z-p.front)/(p.header-p.front), (p.back-z)/(p.back-p.tail))
        q = max(0., min(1., rise))
        q *= 1+p.taper*(1-q)
        middle = .5*(p.header+p.tail)
        along = max(-1., min(1., (z-middle)/(.5*(p.tail-p.header))))
        roof = p.height-(.028 if self.suv else .042)*along**2-(.029 if self.suv else .047)*u*u
        base = self.lid(p.inner*u, z)
        return Vector((base.x-p.pillar*q*u, mix(base.y,roof,q),
                       base.z+.053*(1-u*u)*q*along))

    def side(self, s, z, t):
        base = self.lid(s*self.p.inner,z)
        top = self.crown(s,z)
        return base.lerp(top,t)+Vector((s*.043*(top.y-base.y)*sin(t*pi),0,0))

    def cabin(self, role):
        p = self.p
        b = self.coupe_end
        borders = [p.front,p.front+.062,p.header-.052,p.header,b-.044,b+.044,p.tail,
                   p.tail+.071,p.back-.048,p.back,p.rear_post]
        if self.suv:
            borders.extend((.93, 1.009))
        borders.sort()
        zz = sorted(borders+[z for z in steps(p.front,p.back,15 if self.street else 45)
                             if min(abs(z-x) for x in borders)>.014])
        # Keep the A pillar and roof strips solid. The glass has its own
        # normal field so it doesn't pick up specular seams from the trim.
        for a,z in zip(borders,borders[1:]):
            section = [t for t in zz if a<=t<=z]
            window = a>=p.front+.062 and z<=p.header-.052 or a>=p.tail+.071 and z<=p.back-.048
            if role == (glass if window else paint):
                end = -1 if z<=p.header else 1 if a>=p.tail else 0
                sheet([[self.crown(u,t) for u in steps(-1,1,8 if self.street else 26)]
                       for t in section],(0,1,end),PANE if window else WHITE)
            for s in (-1,1):
                for low,high in ((0.,.05),(.05,.921),(.921,1.)):
                    if high==1 or a>=p.rear_post or z<=p.front+.062:
                        layer = paint
                    elif low==0 or a==b-.044 or self.suv and a==.93:
                        layer = trim
                    else:
                        layer = glass
                    if role!=layer:
                        continue
                    rows = steps(low,high,3 if layer==glass and not self.street else 1)
                    sec = [[self.side(s,t,y) for y in rows] for t in section]
                    sheet(sec,(s,0,0),[WHITE,PANE,SEAL][layer])
        for s in (-1,1):
            mount = self.first+.067
            arm = self.side(s, mount, .235)
            if not self.street and role in (trim,paint):
                # Reinforced black mirrors on service vehicles, with the
                # same replaceable glass and joint as the road mirror.
                coach.BASE=INK
                if role==trim:
                    for part in (paint,trim):
                        coach.mirror(s, (s*(p.width+.057),p.belt+.121,mount), arm, part)
            elif self.street and role==trim:
                box((s*(p.width+.032),p.belt+.121,mount),(.295,.116,.125),black)
            if role==trim:
                edge = [z for z in zz if p.front+.062<=z<=p.rear_post]
                for t in (.05,.921):
                    path = [self.side(s,z,t)+Vector((s*.004,0,0)) for z in edge]
                    band(path,.01,SEAL,4 if self.street else 7)
                    if not self.street and t<.5:
                        band([v+Vector((s*.006,.004,0)) for v in path], .004, STEEL)
                if not self.street:
                    for z in (b,p.rear_post):
                        band([self.side(s,z,t)+Vector((s*.003,0,0))
                              for t in steps(.04,.927,8)], .004, SEAL)
                    band([self.crown(s*.993,t)+UP*.002 for t in zz[1:-1]],.008,INK)
                    for z in (p.front+.062,p.header-.052,p.tail+.071,p.back-.048):
                        band([self.crown(s*t,z)+UP*.002 for t in steps(0,1,12)],.008,rubber)

    def strip(self, d, line, colour, depth, lip=.008):
        # Form a strip along the actual bumper contour. Slightly bevel
        # the cut edges and keep depth on the return at each end.
        if self.street:
            row = line[::3]+[line[-1]] if len(line)>5 else line
            if row[-1]==row[-2]:
                row.pop()
            cuts = 1+int(max(h for x,y,h in row)/.127)
            sheet([[self.end(d,x,y+t*h,depth) for t in steps(-.5,.5,cuts)]
                   for x,y,h in row], (0,0,d), colour)
            return
        cuts = 1+int(max(h for x,y,h in line)/.041)
        rings = []
        for x,y,h in line:
            r = min(h*.245,.004)
            points = [(-h/2,-lip),(-h/2,-r)]
            points.extend((v,0) for v in steps(-h/2+r,h/2-r,cuts))
            points.extend([(h/2,-r),(h/2,-lip)])
            rings.append([self.end(d,x,y+v,depth+w) for v,w in points])
        loft(rings,colour)
