"""Blender body panels for the eight modern civilian silhouettes.

The street body supplies hard points on the sill, cabin, wheel openings
and bumper corners. The top of each panel meets the actual window and
lamp geometry. Units are metres in the builder's right/up/aft system.
"""
from math import cos, sin, exp, pi, sqrt, copysign, tau
import numpy as np
from mathutils import Vector
import parts as kit

SIDES = (-1,1)
UP = Vector((0,1,0))
AFT = Vector((0,0,1))
PAINT = 'ffffff'
SEAL, SHADOW, BLACK = '11141b', '090c10', '1e242c'
STEEL, SATIN, PEWTER = '8594a1', '4b5660', '333e49'
CHROME, PLATE, LENS = 'c7d2d5', 'a9b3be', '841624'
RUBBER, DARK = '242a32', '151922'
TYRE = '191d22'
# Height of the permanent number plate, including the spare wheel carrier.
PLATE_Y = [.636,.496,.49,0.,0.,.71,.548,.781,.644,.755]
STEPS = [0.,.066,.16,.22,.308,.415,.558,.672,.744,.786,.822,.914,1.]
BENDS = [.0,.229,.424,.62,.765,.893,1.]
LID = [.0,.117,.249,.34,.421,.509,.571,.629,.697,.765,.847,.922,1.]
RING = [0.,.075,.167,.25,.34,.397,.45,.547,.62,.694,.782,.91,1.]


def mix(a,b,t):
    return a+(b-a)*t


def ease(a,b,x):
    v=min(1.,max(0.,(x-a)/(b-a)))
    return v*v*(3.-2.*v)


def fall(x,scale):
    return exp(-(x/scale)**2)


def steps(a,b,n):
    return [mix(a,b,k/n) for k in range(n+1)]


def series(q, data):
    """Sample a section or edge with the same interpolation as its faces."""
    i = max(0,min(len(q)-2, np.searchsorted(q,data)-1))
    return i,max(0.,min(1.,(data-q[i])/(q[i+1]-q[i])))


class Shop:
    def __init__(self, body):
        self.body = body
        m = body.model
        self.id = body.car
        self.sport = self.id in (1,2)
        self.truck = self.id in (6,9)
        self.suv = self.id in (5,6,7,8,9)
        self.sill, self.base = m['sill'], m['belt']
        self.width, self.radius, self.inside = m['width'],m['envelope'][2],m['space']
        self.front, self.rear = -m['ends'][0][0], m['ends'][1][0]
        self.rear_y, self.lip = m['ends'][1][2], m['lip']
        self.start, _, _, self.end = m['slope']
        self.axle = 1.318*m['pitch']
        self.arch_radius = self.radius+(.068 if m['tall'] else .049)
        self.first = -self.axle+self.radius+.11
        self.pillar = .416 if self.sport else .122
        self.bottom = (.384 if self.id in (6,7,9) else .322 if self.id==5
                       else .219 if self.sport else .253)
        self.plate = PLATE_Y[self.id]
        self.axes = {}
        self.rows = np.array(m['stations'])
        self.z = self.rows[:,0]
        self.station = list(self.z)
        # Add support on both sides of the long cut lines to give a
        # controlled highlight on the trailing side of each reveal.
        cuts = [self.first, self.pillar]
        if not self.sport:
            cuts.append(-self.first)
        self.cuts = cuts
        for seam in cuts:
            for dz in (-.015,0.,.015):
                if min(abs(self.z-(seam+dz)))>.004:
                    self.station.append(seam+dz)
        self.station.sort()
        self.skins={}

    def sheet(self, rows, aim, colour):
        """Hold the facing of an open pressing through the normal pass."""
        normal = Vector((aim[0],-aim[2],aim[1]))
        prev=[]
        for row in rows:
            vertices=[kit.v3(p) for p in row]
            if prev:
                for a,b,c,d in zip(prev,prev[1:],vertices[1:],vertices):
                    face=kit.mesh.faces.new([a,b,c,d])
                    face.material_index=kit.tint(colour)
                    self.axes[face]=normal
            prev=vertices

    def channel(self, curve, depth, height, colour, normal=None):
        """Triangular reveal or rolled bead along a continuous line."""
        run = [Vector(p) for p in curve]
        sections = []
        for i,p in enumerate(run):
            axis = normal or UP
            tangent = (run[min(len(run)-1,i+1)]-run[max(0,i-1)]).normalized()
            side = tangent.cross(axis)
            if side.length<.014:
                side = tangent.cross(AFT)
            side.normalize()
            axis = side.cross(tangent).normalized()
            sections.append([p-side*height-axis*depth*.74,
                             p-side*height*.86+axis*depth,
                             p+side*height*.86+axis*depth,
                             p+side*height-axis*depth*.74])
        self.body.loft(sections,colour)

    def row(self,z):
        i,f=series(self.z,z)
        return mix(self.rows[i],self.rows[i+1],f)

    def wrap(self,x,y,row):
        z,_,_,_,w,_ = row
        d=1 if z>=0 else -1
        reach=self.rear if d>0 else self.front
        if abs(z)<reach-.54:
            return Vector((x,y,z))
        # Use the same radius and elevation as the bumper fittings.
        u=abs(x)/w
        radius=(.089 if self.body.model['square'] else .161)*u**3+.035*u**8
        point=self.body.face(d,x,y,0.)[2]
        x0=abs(x)/self.body.model['ends'][int(d>0)][1]
        arc=(.089 if self.body.model['square'] else .161)*x0**3+.035*x0**8
        offset=d*point-reach+arc
        bend=offset*ease(reach-.338,reach,abs(z))-radius*ease(reach-.54,reach,abs(z))
        return Vector((x,y,z+d*bend))

    def flank(self,s,z,u):
        row=self.row(z)
        _, low, high, belt, width, _ = row
        y=mix(low,high,u)
        falloff=1.-ease(.0,.358,u)
        lower=falloff*(1.-ease(.17,.48,low))
        w=width+.013+.019*sin(pi*u)-.073*lower
        inset=.079 if self.id==2 else .025 if self.sport else .016
        sculpt=ease(-self.front+.13,-self.front+.45,z)*(1.-ease(self.rear-.53,self.rear-.19,z))
        # A wheel lip, shoulder and rocker with distinct reflection lines.
        # A continuation of the wing across the door would balloon the
        # midsection, so fade out the flare between the wheel openings.
        d=abs(z)-self.axle
        arch=sqrt(d*d+(y-self.radius)**2)-self.arch_radius
        shoulder=.022 if self.truck else .019 if self.sport else .015
        crease=(shoulder*fall(u-.788,.097)-.019*fall(u-.622,.136))
        crease+=.013*fall(u-.226,.082)-.015*fall(u-.309,.104)
        channel=.076*z if not self.truck else .011
        hollow=.016*fall(u-.38-channel,.146)
        intake=inset*ease(self.first+.19,.43,z)*(1.-ease(.50,.79,z))*sin(pi*u)
        if self.id==1:
            intake+=.019*fall(z+.38,.355)*fall(u-.42,.23)
        reveal=0.
        for joint in self.cuts:
            reveal+=.0035*fall(z-joint,.012)*ease(.079,.157,u)
        w+=sculpt*((crease-hollow)*ease(.05,.32,high-low)
                    +.016*fall(arch-.026,.031)-intake-reveal)
        return self.wrap(s*w,y,row)

    def curve(self,s,z,t):
        row=self.row(z)
        _, _, _, belt, _, span=row
        edge=self.flank(s,z,1.)
        lip=self.lid(s,z,1.)
        roll=sin(t*pi/2)
        x=mix(lip.x,edge.x,roll)
        # A narrow upper bevel catches the sky at grazing angles.
        haunch=fall(abs(z)-self.axle,.475)
        rise=(.009 if self.truck else .013)+haunch*(.024 if self.sport else .014)
        y=mix(lip.y,edge.y,1.-cos(t*pi/2))+rise*sin(pi*t)
        return self.wrap(x,y,row)

    def lid(self,s,z,u):
        row=self.row(z)
        x=s*row[5]*u
        y=row[3]+.033*(1.-u*u)
        t=ease(-self.front,self.start,z)
        bulge=sin(pi*t)
        sweep=.486+t*(.232 if self.sport else .283)
        y+=(.043 if self.sport else .026)*fall(u-sweep,.097)*bulge
        y-=(.027 if self.truck else .018)*fall(u-sweep-.137,.101)*bulge
        if self.id in (1,2,9):
            y+=(.047 if self.sport else .037)*(1.-ease(.28,.518,u))*bulge
        if z>self.end and self.id!=9:
            y+=.017*ease(self.rear-.32,self.rear,z)*(1.-u**3)
        return self.wrap(x,y,row)

    def finish(self,d,x,y):
        q=Vector(self.body.face(d,x,y,0.))
        # Push in the number plate opening and form a recessed blend
        # under the shoulder. Leave the optical chambers at full depth.
        t=abs(x)
        edge=1.-ease(.68,.847,t)
        if d>0:
            centre=self.plate
            vertical=y-centre
            span=.36+.042*ease(.064,-.101,vertical)
            recess=(1.-ease(span-.065,span+.066,t))*(1.-ease(.061,.17,abs(vertical)))
            step=.013*fall(vertical-.153,.033)-.011*fall(vertical+.155,.044)
            q.z+=edge*(step-(.026 if self.truck else .038)*recess)
        else:
            mark=(y-self.lip+.205 if not self.truck else y-.642)
            nose=.016*fall(mark-.04*t,.068)
            q.z+=nose*edge
        return q

    def section(self,s,z):
        key=(s,z)
        if key not in self.skins:
            result=[self.flank(s,z,u) for u in STEPS]
            result.extend(self.curve(s,z,t) for t in reversed(BENDS[:-1]))
            self.skins[key]=result
        return self.skins[key]

    def surface(self,s,z,u):
        """Follow the triangulation when a seam crosses a wheel opening."""
        i,t=series(self.station,z)
        j,v=series(STEPS,u)
        a,b=self.section(s,self.station[i]),self.section(s,self.station[i+1])
        return a[j].lerp(a[j+1],v).lerp(b[j].lerp(b[j+1],v),t)

    def point(self,s,z,y,extra=0.):
        row=self.row(z)
        return self.surface(s,z,(y-row[1])/(row[2]-row[1]))+Vector((s*extra,0,0))

    def panels(self):
        for s in SIDES:
            self.sheet([self.section(s,z) for z in self.station],(s,.95,0.),PAINT)
        for d in SIDES:
            zz=[z for z in self.station if z<=self.start+.0001] if d<0 else [
                z for z in self.station if z>=self.end-.0001]
            lid=[]
            for z in zz:
                row=[self.lid(-1,z,u) for u in reversed(LID)]+[self.lid(1,z,u) for u in LID[1:]]
                lid.append(row)
            self.sheet(lid, (0,1,0), PAINT)
            # The end shares the last row of the hood and both shoulders.
            # Sample nonuniformly at the changes of curvature.
            z=zz[0] if d<0 else zz[-1]
            edge=self.section(-1,z)[len(STEPS)-1:-1]+lid[0 if d<0 else -1]
            edge+=list(reversed(self.section(1,z)[len(STEPS)-1:-1]))
            rows=[]
            for ring_index,t in enumerate(STEPS):
                line=[]
                for i,q in enumerate(edge):
                    if t==1.:
                        line.append(q)
                    elif i in (0,len(edge)-1):
                        line.append(self.flank(-1 if not i else 1,z,t))
                    else:
                        y=mix(self.sill,q.y,t)
                        weight=1.-ease(.61,.825,abs(q.x))
                        if d>0:
                            step=mix(self.sill,q.y,RING[ring_index])
                            y=mix(y,step,weight)
                        # Ease the face into the narrower sill at the
                        # corner to avoid a fold below the bumper.
                        limit=abs(edge[0].x)
                        foot=abs(self.flank(1,z,t).x)
                        x=q.x+copysign(1.,q.x)*(foot-limit)*ease(.56,limit,abs(q.x))
                        line.append(self.finish(d,x,y))
                rows.append(line)
            self.sheet(rows,(0.,0.,d),PAINT)

    def jambs(self,s):
        normal=Vector((s,0,0))
        # Continue to the base of the glass. Each seam has its own
        # contour for the reveal around the rear wheel opening.
        for j,z in enumerate(self.cuts):
            edge=[]
            aft=j==2
            for i,u in enumerate(STEPS):
                y=mix(self.bottom,self.row(z)[2],u)
                cut=z+(.165*ease(.51,.97,u) if aft else .0)
                if i==0 and not aft:
                    cut+=.018 if j==0 else -.018
                if aft:
                    # Stay outside the front of the arch on the way up.
                    y=mix(self.bottom,self.row(cut)[2],u)
                edge.append(self.point(s,cut,y,.0041))
            x=max(self.cuts)+.165 if aft else z
            edge[-1]=self.flank(s,x,1.)+normal*.0024
            edge.extend(self.curve(s,x,t)+UP*.004+normal*.002 for t in reversed(BENDS[:-1]))
            self.channel(edge,.0029,.0036,SEAL,AFT)
        for a,b in zip(self.cuts,self.cuts[1:]):
            at=[self.point(s,z,self.bottom,.0022) for z in steps(a+.01,b-.01,14)]
            self.channel(at,.002,.003,SEAL,normal)
        # Fuel or charge inlet with a flush surround. Place it high on
        # one rear quarter, away from the moving front door.
        if s<0:
            z=self.axle+.429
            y=self.base-(.041 if self.sport else .133)
            if self.truck:y=self.base-.176
            r=.063 if self.sport else .081
            path=[]
            for t in steps(0,tau,25):
                u,v=cos(t),sin(t)
                slope=.58 if self.suv else 1.
                path.append(self.point(s,z+r*copysign(abs(u)**slope,u),
                                       y+r*.879*copysign(abs(v)**slope,v),.0029))
            self.channel(path,.0022,.0026,SEAL,normal)

    def pull(self,s,z,y,paint):
        # A dished release behind the lever, rounded caps, a small
        # capacitive unlock contact and a dark undercut behind the grip.
        normal=Vector((s,0,0))
        handle=PAINT if self.id in (1,2,5,8) else PLATE if self.id in (0,7) else DARK
        if not paint:
            rings=[]
            for h,w,r in [(-.008,.081,.029),(.004,.075,.032),(.006,.052,.027)]:
                loop=[]
                for j in range(16):
                    u=tau*j/16
                    loop.append(self.point(s,z+w*cos(u),y-.005+r*sin(u),h))
                rings.append(loop)
            self.body.loft(rings,SEAL)
            # Foot of the grip and fixed lock cylinder.
            for d in SIDES:
                where=self.point(s,z+d*.068,y,.01)
                kit.box(where,(.03,.023,.029),BLACK,.005)
            pos=self.point(s,z+.08,y,.017)
            kit.box(pos,(.025,.034,.042),SATIN if handle==PLATE else DARK,.006)
            kit.box(self.point(s,z+.072,y,.0305),(.003,.006,.014),BLACK,.0007)
        if (handle==PAINT)!=paint:
            return
        profile=[(-.096,.006,.006),(-.091,.014,.012),(-.078,.016,.018),
                 (-.061,.016,.023),(-.021,.015,.026),(.036,.014,.025),
                 (.052,.013,.023),(.058,.012,.021)]
        rows=[]
        for dz,r,h in profile:
            q=self.point(s,z+dz,y,h)
            rows.append([q+normal*(r*dx)+UP*(r*dy) for dx,dy in [
                (-.47,-.93),(.38,-.97),(.69,-.7),(.74,.54),(.47,.86),(-.34,.96),(-.63,.51),(-.68,-.51)]])
        self.body.loft(rows,handle)

    def handles(self,s,paint):
        for i,z in enumerate(self.cuts[1:]):
            x=z+(.013 if i else -.148)
            y=self.bottom*.239+self.base*.761-.012+.03*x
            self.pull(s,x,y,paint)

    def rocker(self,s,paint):
        # Rolled sill, with track steps on the pickup and off-roader.
        if not paint or not self.truck:
            rings=[]
            for t in steps(0.,1.,12):
                z=mix(self.first-.018,-self.first+.018,t)
                y=self.sill+.012+.032*t
                fold=ease(.0,.074,min(t,1.-t))
                w=self.width+.014+.007*fold
                if paint:
                    contour=[(-.073,-.009),(.002,-.011),(.008,.011),(-.006,.032),
                             (-.017,.061),(-.114,.096)]
                else:
                    contour=[(-.148,-.04),(-.019,-.04),(.021,-.019),(.022,.002),(-.025,.007),(-.125,.041)]
                rings.append([Vector((s*(w+dx),y+dy,z)) for dx,dy in contour])
            self.body.loft(rings,PAINT if paint else BLACK)
        if paint:return
        if self.truck:
            span=self.axle*.715
            kit.box((s*(self.width+.053),self.sill-.028,-.038),(.149,.069,2.*span),DARK,.016,segments=2)
            kit.box((s*(self.width+.126),self.sill-.029,-.038),(.01,.026,2.*span-.05),STEEL,.004)
            for t in steps(-span+.043,span-.092,19):
                kit.box((s*(self.width+.052),self.sill+.005,t),(.096,.01,.028),RUBBER)
        else:
            self.channel([(s*(self.width+.041),self.sill+.003+.026*u,mix(self.first,-self.first,u))
                          for u in steps(0,1,5)],.0033,.0034,PLATE if self.id in (0,5,7) else SATIN,Vector((s,0,0)))

    def well(self,s):
        normal=Vector((s,0,0))
        # Continuous black return underneath the arches. The flare on
        # the utilities is a separate extrusion following the tyre arc.
        lip=[self.flank(s,z,0.) for z in self.station]
        self.sheet([[q, q-normal*.324] for q in lip],(0.,-1.,0.),SEAL)
        for d in SIDES:
            zz=[z for z in self.station if z*d>.0 and abs(z-d*self.axle)<self.arch_radius+.076]
            edge=[self.flank(s,z,0.) for z in zz]
            self.sheet([[q-normal*.324,Vector((q.x-s*.324,self.sill-.001,q.z))]
                        for q in edge],(s,.0,.0),SHADOW)
            crown=[]
            for z,p in zip(zz,edge):
                a=Vector((0,max(0,p.y-self.radius),z-d*self.axle)).normalized()
                if self.truck:
                    dims=[(-.016,-.006),(.039,-.006),(.048,.009),(.049,.046),(.041,.059),(-.019,.067)]
                elif self.suv:
                    dims=[(-.019,-.002),(.023,-.002),(.029,.012),(.022,.031),(-.013,.034)]
                else:
                    dims=[(-.006,-.004),(.01,-.004),(.012,.005),(-.013,.018)]
                crown.append([p+normal*u+a*v for u,v in dims])
            self.body.loft(crown,BLACK if self.suv else SEAL)
            if self.truck:
                for k,row in enumerate(crown):
                    if k%5!=2:continue
                    at=mix(row[2],row[3],.5)
                    kit.lathe([(-.003,.0,''),(-.003,.009,BLACK),(.001,.009,STEEL),
                               (.003,.005,SATIN),(.003,.0,BLACK)],8,at+normal*.002)
            # Flaps turn away from the tread on the trailing edge.
            foot=self.flank(s,d*self.axle+self.arch_radius+.065,.0)
            kit.box(foot-normal*.069+UP*.016,(.153,.158 if self.suv else .083,.021),RUBBER,.006)

    def window_trim(self,s,paint):
        _,runs,posts=next(m for m in self.body.model['windows'] if m[0]==s)
        normal=Vector((s,0,0))
        tail=runs[2]
        # Close the trailing pane with an angled sail panel. Keep the
        # actual glass under the edge for the open-window animation.
        limit=12 if self.truck or self.id==7 else 7 if self.sport else 10
        rear=[]
        joint=[]
        for j in range(limit,len(tail)):
            cap,inner,outer,floor=(Vector(v) for v in tail[j])
            t=(j-limit)/(len(tail)-limit-1)
            base=floor+normal*.028
            high=outer+normal*.029
            mid=base.lerp(high,.59)+normal*.015
            if j==limit:joint=[base,mid,high]
            rear.append([base,mid,high,cap+normal*.012+UP*.01])
        if paint:
            self.sheet(rear,(s,.72,.09),PAINT)
            return
        self.channel(joint,.014,.017,BLACK,normal)
        # Make each upright a continuation of the pane seal and the
        # roofline. End caps sit inside the overlying moulding.
        roof,floor=[],[]
        for k,group in enumerate(runs):
            for j,(_,_,p,q) in enumerate(group):
                if k==2 and j>limit:break
                high=Vector(p)+normal*.018
                low=Vector(q)+normal*.02
                if not roof or (high-roof[-1]).length>.002:
                    roof.append(high)
                    floor.append(low)
        self.channel(roof,.011,.011,SEAL,normal)
        self.channel(floor,.009,.014,BLACK,normal)
        if self.id in (0,5,7,9):
            self.channel([p+normal*.008+UP*.006 for p in floor],
                         .003,.0041,PLATE,normal)
        for post in posts:
            points=[Vector(p)+normal*.024 for p in post]
            points[0]-=UP*.009
            points[-1]-=UP*.012
            self.channel(points,.008,.036,SEAL,normal)
            self.channel([p+normal*.009 for p in points],.002,.0026,SATIN,normal)

    def top_kit(self,paint):
        # Form the GT spoiler or low lip around the rear deck. A slender
        # rubber gasket separates the mount from the painted steel.
        if not paint and self.id in (1,2):
            high=self.id==2
            rows=[]
            for t in steps(-1.,1.,26):
                at=self.rear-(.215 if high else .128)-.076*t*t
                p=self.lid(1,at,.0)
                y=self.rear_y+(.167+.034*t*t if high else .069-.014*t*t)
                length=.198 if high else .115
                chord=[(.0,-.008),(.19,-.013),(.88,-.002),(1.,.009),
                       (.94,.016),(.54,.018),(.14,.016),(.0,.006)]
                rows.append([(t*(.914 if high else .84), y+dy, p.z+(k-.5)*length)
                             for k,dy in chord])
            self.body.loft(rows,DARK if high else BLACK)
            for s in SIDES:
                if high:
                    kit.box((s*.911,self.rear_y+.203,self.rear-.29),(.018,.089,.222),DARK,.008)
                for x in ([.579] if high else [.4,.716]):
                    p=self.lid(s,self.rear-(.24 if high else .162),x/self.inside)
                    q=Vector((s*x, self.rear_y+(.19 if high else .067),
                              self.rear-(.239 if high else .169)))
                    self.body.beam(p-UP*.03,q,.049 if high else .035,.014,DARK)
                    kit.box(p,(.088,.023,.095),BLACK,.006)
        if not paint and self.id in (5,6,7):
            for s in SIDES:
                p=[Vector((s*x,y,z)) for x,y,z in self.body.model['rails']]
                for idx in [1,9,17]:
                    self.body.beam(p[idx]-UP*.011,p[idx]+UP*.054,.036,.026,BLACK)
                run=[q+UP*(.057-.018*t*t) for q,t in zip(p,steps(-1,1,len(p)-1))]
                self.channel(run,.015,.026,DARK)
                if self.id!=6:
                    self.channel([p+UP*.015 for p in run],.006,.018,STEEL)
        if self.id==9:
            if paint:
                # Pickup tailgate and the caps of the bed sides.
                for s in SIDES:
                    kit.box((s*.883,self.rear_y+.026,(self.end+self.rear)*.5-.106),
                            (.131,.079,self.rear-self.end-.119),PAINT,.023,segments=2)
            else:
                length=self.rear-self.end-.134
                y=self.rear_y+.033
                middle=self.rear-.055-.5*length
                kit.box((0,y,middle),(1.741,.055,length),BLACK,.009)
                for j in range(16):
                    kit.box((0,y+.031,middle+length*(j/16.-.464)),(1.718,.016,.023),DARK)
                for s in SIDES:
                    kit.box((s*.89,y+.032,middle-.056),(.118,.024,length-.1),RUBBER,.009)
                    for z in (self.end+.118,self.rear-.242):
                        kit.box((s*.88,y+.04,z),(.063,.016,.131),BLACK,.004)
                self.channel([self.finish(1,x,self.base-.035)+AFT*.024 for x in steps(-.165,.165,6)],
                             .021,.054,SEAL,AFT)
                kit.box((0,self.base-.029,self.rear+.046),(.234,.043,.031),SATIN,.009)
        if paint:return
        # Follow the hood crease instead of the base of the windscreen.
        for s in SIDES:
            run=[]
            for t in steps(0,1,23):
                z=mix(-self.front+.024,self.start-.014,t)
                run.append(self.lid(s,z,.836+.143*ease(.27,1.,t))+UP*.0025)
            self.channel(run,.0027,.0032,SEAL)
        mouth=[self.lid(1,self.start-.032,abs(t))+UP*.004 for t in steps(-1,1,26)]
        for i,p in enumerate(mouth):
            if i<13:p.x*=-1
        self.channel(mouth,.009,.023,BLACK)
        # Parked wipers. Both blades sit slightly under the cowl edge.
        for s in SIDES:
            arm=[self.lid(s,self.start-.051,t)+UP*.021 for t in steps(.079,.812,9)]
            self.channel(arm,.005,.006,SEAL)
            self.body.beam(arm[5],arm[-1]+AFT*.045,.012,.007,DARK)
        if self.id in (1,2):
            # Thermal vents on the sports bonnets. Blades fall away
            # individually at the rear, letting the shadow show through.
            for s in SIDES:
                start=-self.front+.33
                edge=[]
                for t in steps(0,1,8):
                    z=start+.272*t
                    width=.086+.039*ease(.0,.433,t)-.016*ease(.65,1.,t)
                    edge.append([self.lid(s,z,.44+width*v)+UP*h for v,h in
                                 [(-1.,-.012),(-1.,.007),(.0,.01),(1.,.007),(1.,-.012)]])
                self.body.loft(edge,SHADOW)
                for i in range(6):
                    a,b=edge[i+1][1],edge[i+1][3]
                    self.body.beam(a.lerp(b,.098)+UP*.003,b.lerp(a,.098)+UP*.003,
                                   .008,.005,SATIN)

    def intake(self,s):
        if self.truck:return
        # Sweep a deep trapezoidal pocket into the bumper with a
        # return, metal blade and smaller brake duct on the sports cars.
        x0=.559 if self.id!=2 else .434
        x1=self.width-.131
        bottom=self.sill+(.055 if self.sport else .084)
        high=self.lip-(.223 if self.id in (0,1,2,5,8) else .437)
        if self.id==2:high=.311
        if self.id==5:high=.566
        if self.id==7:high=.553
        if self.id==8:high=.535
        lead=SATIN if self.id in (0,5,7) else BLACK
        def point(t,v,h):
            u=t+.053*v*(.5-t)
            x=mix(x0,x1,u)
            low=bottom+.028*t
            y=mix(low,high-(1.-t)**2*.058,v)
            return Vector(self.body.face(-1,s*x,y,h+.009))
        stations=[]
        for t in steps(.0,1.,10):
            edge=.069*ease(.8,1.,abs(t*2.-1.))
            stations.append([point(t,u,h) for u,h in [
                (edge,.0),(edge,.016),(.078+edge,.026),(.22,.018),
                (.63,.016),(.886-edge,.019),(.983-edge,.021),(1.-edge,.0)]])
        self.body.loft(stations,'080b11')
        for v in [.1,.912]:
            self.channel([point(t,v,.025) for t in steps(.025,.976,10)],
                         .0032,.006,lead,-AFT)
        for i in range(3):
            v=.275+i*.223
            line=[point(t,v,.024+.004*i) for t in steps(.066,.937,8)]
            self.channel(line,.008,.005,STEEL if self.id==0 and i==1 else PEWTER,-AFT)
        if self.id in (0,1,5,7,8):
            self.channel([point(.951,t,.023) for t in steps(.12,.89,7)],
                         .007,.015,lead,-AFT)

    def air_dam(self,d):
        # A real lower return blends into the side skirt. Keep the
        # lowest member inside the suspension and tyre travel limits.
        for s in SIDES:
            forward=d<0
            electric=self.id in (7,8)
            y=self.sill+(.111 if forward else .17)
            if self.truck:y=self.sill+.143
            if self.id==6 and d>0:y=self.sill+.162
            edge=self.body.model['ends'][int(d>0)][1]-.065
            rows=[]
            for t in steps(0,1,17):
                x=mix(.0,edge,t)
                sweep=.049*ease(.42,1.,t)
                bottom=self.sill-.018+sweep*.37
                ceiling=y+sweep
                profile=[(.0,-.016),(.0,.016),(.112,.025),(.21,.02),
                         (.52,.013),(.894,.024),(1.,.023),(1.,-.012)]
                rows.append([Vector(self.body.face(d,s*x,mix(bottom,ceiling,q),h))
                             for q,h in profile])
            # Return the strip around the corner on a continuous radius.
            # The truck carries a higher crash bar above its skid plate.
            if self.truck:
                edge=self.width-.158
                profile=[(.0,-.008),(.0,.02),(.07,.028),(.93,.028),(1.,.02),(1.,-.008)]
                bottom=self.sill+.157
                ceiling=self.sill+.301
                rows=[[Vector(self.body.face(d,s*edge,mix(bottom,ceiling,q),h))
                       for q,h in profile]]
            end=-self.front if forward else self.rear
            seam=rows[-1]
            for t in steps(.0,1.,13)[1:]:
                angle=ease(0.,.289,t)
                z=end-d*((.256 if self.sport else .361)*t)
                fade=ease(.47,1.,t)
                pts=[]
                for (q,h),p in zip(profile,seam):
                    k=mix(bottom,ceiling,q)
                    k=mix(k,self.sill+(.189 if self.truck else .059),fade*.79)
                    r=self.point(s,z,k,h+.016-.016*fade)
                    corner=Vector((r.x,k,p.z-d*.013))
                    if not self.truck:
                        r.y=k
                        r.x+=s*(1.-angle)*.007
                    pts.append(p.lerp(corner,angle).lerp(corner.lerp(r,angle),angle))
                rows.append(pts)
            self.body.loft(rows,'242833' if self.truck else DARK)
            if not self.truck:
                self.channel([c[6] for c in rows],.0041,.0052,
                             STEEL if self.id in (0,5,7) else BLACK,AFT*d)
            if not forward:
                way=[self.body.face(1,s*x,y+.029+.009*(x-.65),.033)
                     for x in steps(.637,edge*.96,6)]
                self.channel(way,.005,.014,LENS,AFT)
                if not electric and self.id!=6:
                    # Rolled wall, black return pipe and blue hot lip.
                    r=.061 if self.sport else .053
                    for i in range(2 if self.sport else 1):
                        x=s*(.681-i*.139)
                        point=self.body.face(1,x,self.sill+.092,.043)
                        kit.lathe([(-.069,r,''),(.004,r,PEWTER),(.012,r-.001,STEEL),
                            (.016,r-.005,CHROME),(.013,r-.009,PLATE),
                            (-.004,r-.009,SATIN),(-.021,r-.009,SEAL),(-.023,0.,SHADOW)],
                            24,point,'z')
                if self.sport or electric:
                    for x in (.095,.235,.374):
                        p=Vector(self.body.face(1,s*x,self.sill+.046,.008))
                        kit.box(p,(.012,.107,.096),SEAL,.003)

    def trunk(self):
        # Independent boot skin, separate lower bumper and a rolled
        # recess for the illuminated number plate.
        if self.id==6:
            z=self.rear+.036
            p=(0.,1.112,z)
            kit.lathe([(-.051,.0,''),(-.042,.266,BLACK),(.0,.372,SHADOW),
                       (.033,.397,TYRE),(.147,.397,TYRE),(.188,.373,RUBBER),
                       (.205,.339,BLACK),(.196,.314,PEWTER),(.191,.308,SATIN),
                       (.188,.288,DARK),(.191,.164,BLACK),(.199,.153,SATIN),
                       (.194,.147,SEAL),(.194,0.,DARK)],48,p,'z')
            for t in steps(0.,tau,42)[:-1]:
                kit.box((.398*cos(t),1.112+.398*sin(t),z+.091),
                        (.011,.038,.135),RUBBER,angle=t)
            for t in steps(.0,tau,6)[:-1]:
                kit.lathe([(.192,.012,''),(.208,.012,STEEL),(.21,.0,DARK)],6,
                          (.109*cos(t),1.112+.109*sin(t),z),'z')
            return
        at=self.plate
        width=.57 if self.sport else .619
        low=self.sill+(.236 if self.truck else .201)
        bottom=at-.134
        for s in SIDES:
            corner=[]
            lower=low+.055
            y1=self.rear_y-(.029 if self.id in (7,9) else .156)
            for y in steps(y1,lower+.06,9):
                x=width-.093*ease(y1,lower,y)
                corner.append(self.finish(1,s*x,y)+AFT*.005)
            for x in steps(width-.096,.0,11):
                y=lower+.052*(x/(width-.096))**3
                corner.append(self.finish(1,s*x,y)+AFT*.005)
            self.channel(corner,.0038,.0039,SEAL,AFT)
            # Ultrasonic sensors in a thin dark seal.
            for x in (.399,.749):
                p=self.finish(1,s*x,low+.024)
                kit.lathe([(-.019,.0,''),(-.012,.017,BLACK),(.006,.017,BLACK),
                           (.008,.014,SATIN),(.007,.011,SEAL),(.007,.0,PEWTER)],10,p,'z')
            w=.294
            q=[self.finish(1,s*x,at+.138-.017*(x/w)**3)+AFT*.013 for x in steps(.0,w,8)]
            self.channel(q,.007,.012,STEEL if self.id in (0,5,7) else DARK,AFT)
        if not self.truck:
            self.channel([self.finish(1,x,self.rear_y-.029-.01*x*x)+AFT*.003
                          for x in steps(-.708,.708,38)],.0025,.0036,SEAL,AFT)

    def build(self,slot):
        paint=slot==0
        self.axes={}
        if paint:self.panels()
        for s in SIDES:
            self.rocker(s,paint)
            self.handles(s,paint)
            self.window_trim(s,paint)
            if not paint:
                self.body_details(s)
                self.jambs(s)
                self.well(s)
                self.intake(s)
        self.top_kit(paint)
        if not paint:
            kit.box((0.,self.sill+.001,.018),(1.556,.052,self.front+self.rear-.557),SHADOW)
            for d in SIDES:self.air_dam(d)
            self.trunk()
            self.insignia()
        return self.axes

    def word(self, text, width, height, location, direction, *, sport=False, dark=False, rise=.003):
        """Cast the model name into the return. Fit the feet of the
        letters to the actual curvature under them, then free the font."""
        bpy=kit.bpy
        font=bpy.data.curves.new('Cast '+text,type='FONT')
        face='BarlowCondensed-BlackItalic' if sport else 'Barlow-Bold'
        font.font=bpy.data.fonts.load(str(self.body.root/'assets/type'/(face+'.ttf')),check_existing=True)
        font.body=text
        font.space_character=1.17 if sport else 1.28
        font.resolution_u=2
        obj=bpy.data.objects.new('Form',font)
        bpy.context.collection.objects.link(obj)
        bpy.context.view_layer.update()
        geo=bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        p=np.array([tuple(v.co)[:2] for v in geo.vertices])
        p=((p-p.min(axis=0))/np.ptp(p,axis=0)-.5)*(width,height)
        # Wrap each glyph in the local tangent frame. The open back is
        # sealed by the car body. Only the visible casting needs geometry.
        top=[kit.v3(location(x,y)+direction*rise) for x,y in p]
        base=[kit.v3(location(x,y)-direction*.002) for x,y in p]
        counts={}
        aim=Vector((direction[0],-direction[2],direction[1]))
        for polygon in geo.polygons:
            poly=list(polygon.vertices)
            f=kit.mesh.faces.new([top[i] for i in poly])
            f.material_index=kit.tint(BLACK if dark else 'c2c9ca')
            self.axes[f]=aim
            for a,b in zip(poly,poly[1:]+poly[:1]):
                key=tuple(sorted([a,b]))
                counts[key]=None if key in counts else (a,b)
        for edge in counts.values():
            if edge:
                a,b=edge
                f=kit.mesh.faces.new([top[b],top[a],base[a],base[b]])
                f.material_index=kit.tint(SEAL if dark else PEWTER)
        bpy.data.objects.remove(obj,do_unlink=True)
        bpy.data.meshes.remove(geo)
        source=font.font
        bpy.data.curves.remove(font)
        if not source.users:bpy.data.fonts.remove(source)

    def insignia(self):
        # Individual model and trim marks at normal production sizes.
        # The heaviest truck has a full-width tailgate pressing.
        if self.id==9:
            self.word('HAUL ASS',.946,.087,
                      lambda x,y:self.finish(1,x,1.015+y)+AFT*.007,
                      AFT,dark=True,rise=.007)
            for s in SIDES:
                self.channel([self.finish(1,s*x,1.094)+AFT*.006 for x in steps(.021,.608,9)],
                             .005,.005,DARK,AFT)
        elif self.id==6:
            self.word('4x4',.153,.052,lambda x,y:Vector((x,1.112+y,self.rear+.233)),
                      AFT,sport=True)
            for s in SIDES:
                x=.609*s
                self.channel([self.finish(1,x,y)+AFT*.011 for y in steps(.676,1.212,8)],
                             .006,.004,SEAL,AFT)
                for y in (.796,1.121):
                    p=self.finish(1,x,y)+AFT*.018
                    kit.box(p,(.119,.053,.037),DARK,.006)
                    kit.box(p+AFT*.017,(.071,.036,.023),SATIN,.004)
        else:
            label={0:'CITY',1:'GT',2:'V12',5:'WHIFF GT',7:'CIRRUS XL',8:'LIL RIP'}[self.id]
            wide={0:.155,1:.094,2:.135,5:.211,7:.294,8:.187}[self.id]
            y=self.plate+.047
            dx=.431
            if self.id==7:
                y=self.plate+.181
                dx=0.
            self.word(label,wide,.044 if self.sport else .031,
                      lambda x,h:self.finish(1,x+dx,y+h)+AFT*.008,AFT,sport=self.id in (1,2,5))
            if self.id in (1,2,5,8):
                kit.lathe([(.008,0,''),(.016,.051,BLACK),(.019,.047,CHROME),(.021,.042,STEEL),
                           (.022,.039,SEAL),(.022,0.,DARK)],24,(0.,self.rear_y-.129,self.rear+.006),'z')
                # A raised wing in the badge. This only covers the
                # unilluminated centre of the plastic rear carrier.
                for s in SIDES:
                    self.body.beam((0.,self.rear_y-.11,self.rear+.03),
                                   (s*.029,self.rear_y-.144,self.rear+.03),.002,.005,CHROME)

    def body_details(self,s):
        normal=Vector((s,0,0))
        # Recessed intake scoops and a rolled fender crease distinguish
        # the low two-door bodies from the tall vehicles.
        if self.sport:
            if self.id==2:
                # Coaming inset on the V12, just aft of the moving door.
                strip=[]
                for t in steps(0.,1.,12):
                    z=.472+.131*t
                    limit=(1.-.82*t)
                    a=self.surface(s,z,.525-.305*limit)+normal*.009
                    b=self.surface(s,z,.525+.316*limit)+normal*.009
                    strip.append([a-normal*.021,a,b,b-normal*.021])
                self.body.loft(strip,SHADOW)
                self.channel([line[2]+normal*.002 for line in strip],.007,.008,PEWTER,normal)
                for j in range(3):
                    self.channel([a[1].lerp(a[2],.25+j*.23)+normal*.002 for a in strip],
                                 .007,.005,SATIN,normal)
            else:
                for j in range(3):
                    self.channel([self.point(s,self.first-.108+j*.03+t*.017,
                                             .621-.083*t,.008) for t in steps(0,1,5)],
                                 .004,.008,SEAL,normal)
        elif self.truck:
            x=self.first+.165
            upper=self.base-.17
            kit.box(self.point(s,x,upper,.005),(.022,.062,.194),DARK,.008)
            self.word('4x4',.117,.031,lambda a,b:self.point(s,x-s*a,upper+b,.021),
                      normal,sport=True)
        else:
            # A shallow metal toe at the base of the side skirt and a
            # running strip across the low leading edge of the bumper.
            p=[self.point(s,z,self.bottom+.061+.028*t,.004) for t,z in
               zip(steps(0.,1.,17),steps(self.first+.102,-self.first-.104,17))]
            self.channel(p,.003,.004,SATIN,normal)
