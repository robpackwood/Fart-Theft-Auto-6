"""Gas City coachwork. Build the glass surrounds, lamps and hardware as
formed volumes on the sampled Godot chassis. Blender 4.5, metre units.
"""
from pathlib import Path
from math import sin, cos, tau, pi, exp, ceil, copysign
import json, sys
import numpy as np

root=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(root/'docs/detail'))
import parts as kit
from parts import bpy,bmesh,solid,lathe
from mathutils import Vector

out=root/'.build-tools/overnight/coach'
kit.out=out
MODELS={0:'City Sedan',1:'Breeze GT',2:'Vortex V12',5:'Whiff GT',
        6:'Wind Breaker',7:'Cirrus XL',8:'Lil Rip',9:'Haul Ass'}
TRIM,HEAD,TAIL=2,3,4
INK='090d14'
GASKET='151820'
ALLOY='bbc3cc'
EDGE='737e8c'
CHROME='c7d2d8'
SILK='414854'
BLUE='242e40'
RUBY='9a101c'
BASE='ffffff'
BULB='00ff00'
LIGHT='ff0000'

def ease(a,b,x):
    t=min(1,max(0,(x-a)/(b-a)))
    return t*t*(3-2*t)

def mix(a,b,t):
    return a+(b-a)*t

def face(direction,x,y,push):
    z,w,top=model['ends'][int(direction>0)]
    u=abs(x)/w
    square=model['square']
    arc=(.089 if square else .161)*u**3+.035*u**8
    h=min(1,max(0,(y-model['sill'])/(top-model['sill'])))
    lift=.174 if car in (6,9) else .059 if car in (1,2) else .116
    ledge=.066 if square else .037
    nose=-lift*(1-h)**4+ledge*exp(-((h-.394)*6)**2)-.025*ease(.82,.994,h)
    return x,y,z+direction*(nose-arc+push)

def loft(sections,color,cap=True):
    # Successive, closed contours along the part. Leave the split normals
    # at the highlights and weld adjacent stations along the crown.
    n=len(sections[0])
    verts=[p for row in sections for p in row]
    quads=[]
    if cap:
        quads+=[tuple(range(n-1,-1,-1)),tuple(range(len(verts)-n,len(verts)))]
    for k in range(0,len(verts)-n,n):
        for i in range(n):
            p=k+i
            q=k+(i+1)%n
            quads.append((p,q,q+n,p+n))
    solid(verts,quads,color)

def band(d,x,x2,y,y2,h,h2,color,push,role):
    # A rounded reveal with tapered ends. Form the longer run along the
    # body, with intermediate stations on the bumper's return.
    width=abs(x2-x)
    height=max(h,h2)
    horizontal=width>=height
    n=max(1,ceil((width if horizontal else height)*16))
    across=max(1,ceil((height if horizontal else width)*10))
    led=role in (HEAD,TAIL)
    slat=height<=.018 and color in ('363d48','687184','b6c2ca')
    plated=color in ('b6c2ca','687184')
    corner=min(.0026 if led or slat else .0075,min(h,h2,width)*.19)
    small=min(width,h,h2)
    arc=min(.012,small*.33)
    depth=min(.021,push+.002) if not led else .009
    if slat:depth=.010
    front=push+(.008 if led else .005 if plated or slat else .001)
    # A wider gap lets the light fall behind the upper grille and intakes.
    if d<0 and color=='080b11':front=max(.011,push+.0015)
    stations=[]
    steps=[0.]+[k/n for k in range(1,n)]+[1.]
    if small>.024:
        t=min(.18,arc/(width if horizontal else height))
        steps=sorted(set([0.,t*.26,t,1-t,1-t*.26,1.]+[q for q in steps if t<q<1-t]))
    for t in steps:
        length=width if horizontal else height
        offset=arc*(1-ease(0,arc,min(t,1-t)*length)) if small>.024 else 0.
        # Central split bands have a straight butt joint at x=0.
        if horizontal and (x==0 and t<.5 or x2==0 and t>.5):offset=0.
        size=mix(h,h2,t) if horizontal else width
        b=min(.22,corner/size)
        a=offset/size
        edge=.57*corner
        contour=[(a,front-depth),(a,front-edge),(a+b,front)]
        if across>1:
            contour.extend((a+b+(1-2*(a+b))*j/across,front+min(.002,corner*.63)*sin(pi*j/across)) for j in range(1,across))
        contour.extend([(1-a-b,front),(1-a,front-edge),(1-a,front-depth)])
        # When the upper edge is lit it should catch the sky independent
        # of the painted face below it.
        ring=[]
        for q,p in contour:
            u,v=(t,q) if horizontal else (q,t)
            xx=mix(x,x2,u)
            yy=mix(y,y2,u)+(v-.5)*mix(h,h2,u)
            if car==2 and role==HEAD and d<0 and abs(x2)>.8:
                # Mate to the shoulder lamp built into the body, whose
                # first 18 mm lens sits 67 mm below the leading edge.
                end=ease(.749,1.,u)
                xx+=end*(copysign(model['width']-.152,x2)-x2)
                yy+=end*(model['lip']-.067-y2+(v-.5)*(.018-h2))
                p+=.006*end
            if slat:p+=.003*(v-.5)
            ring.append(face(d,xx,yy,p))
        stations.append(ring)
    loft(stations,color)

def lens(d,x,y,outer,inner,color,push,role):
    # The circular apertures have a turned metal shoulder, a conical
    # reflector, and an independently lit convex dome.
    scale=outer-inner
    rim=min(.0027,.20*scale)
    depth=min(push,.012)
    n=12 if outer<.01 else 20 if outer<.05 else 36
    led=role in (HEAD,TAIL)
    h=push+(.014 if led else .006)
    profile=[(outer,h-depth),(outer,h-rim),(outer-rim,h)]
    if inner>.0:
        profile.extend([(inner+rim,h),(inner,h-rim),(inner,h-depth)])
    else:
        if led:profile.extend([(.69*outer,h+outer*.14),(.34*outer,h+outer*.23)])
        profile.extend([(.0002,h+(outer*.267 if led else 0)),(.0002,h-depth)])
    # Reuse the first contour on the seam so the bevel normals join.
    strips=[]
    for i in range(n):
        c,s=cos(i*tau/n),sin(i*tau/n)
        strips.append([face(d,x+r*c,y+r*s,p) for r,p in profile])
    m=len(profile)
    verts=[v for row in strips for v in row]
    quads=[]
    for i in range(n):
        k=i*m
        j=((i+1)%n)*m
        for q in range(m):
            w=(q+1)%m
            quads.append((k+q,k+w,j+w,j+q))
    solid(verts,quads,color)

def grille():
    # A continuous rounded trapezoid follows the compound curvature of
    # the nose. The blacked-out backing, lip, and blades sit at separate
    # depths so the edge never exposes body paint between the fins.
    truck=car in (6,9)
    sport=car in (1,2)
    bottom=model['sill']+(.268 if truck else .084)
    top=model['lip']-(.060 if truck else .35 if model['square'] else .158)
    if car in (5,7,8):top=mix(bottom,top,.56)
    if truck:top+=.021
    half={0:.503,1:.506,2:.341,5:.507,6:.521,7:.534,8:.516,9:.534}[car]
    height=top-bottom
    trim=CHROME if car in (0,6,9) else '596477' if car in (5,7) else '292f3c'
    radius=min(height*.265,.061)
    def point(u,v,forward):
        track=abs(u)
        span=half*(1+(.018 if truck else .145 if sport else -.096)*(v-.5))
        x=u*span
        rise=(.006 if truck else .034 if sport else .021)*track**2
        y=bottom+v*height+rise-(.0 if truck else .019)*track**4*v
        # The V12's short nose has a shallow grille pocket. Scale all
        # its ribs together to retain their gaps inside the bumper line.
        relief=forward+.003*(1-track*track)
        return face(-1,x,y,relief*(.65 if car==2 else 1.))

    def outline(inset):
        w=half-inset
        h=height*.5-inset
        r=max(.006,radius-inset)
        points=[]
        # Preserve regular stations on long edges to avoid bridging the bumper.
        for i,(sx,sy) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]):
            cx=(w-r)*sx
            cy=(h-r)*sy
            for j in range(5):
                a=(i+j*.25)*pi*.5
                points.append(((cx+cos(a)*r)/half,.5+(cy+sin(a)*r)/height))
            n=15 if i%2==0 else 8
            for j in range(1,n):
                a=1-2*j/n
                x,y=(cx*a,h*sy) if i%2==0 else (w*sx,cy*a)
                points.append((x/half,.5+y/height))
        return points

    border=.022 if truck else .017
    contour=[(0,.001,GASKET),(0,.028,GASKET),(.003,.034,trim),
             (.007,.037,trim),(border-.005,.037,trim),
             (border,.032,EDGE if truck else SILK),(border,.011,INK)]
    prev=None
    for inset,z,color in contour:
        ring=[kit.v3(point(u,v,z)) for u,v in outline(inset)]
        if prev is not None:
            for j in range(len(ring)):
                f=kit.mesh.faces.new([prev[j-1],prev[j],ring[j],ring[j-1]])
                f.material_index=kit.tint(color)
        prev=ring
    # Quad grid across the back of the aperture. Face orientation is
    # fixed by the closed edge of the returned backing.
    n=24
    m=max(4,ceil(height*23))
    grid=[]
    for j in range(m+1):
        y=(height-.005)*(j/m-.5)
        dy=max(0.,abs(y)-(height*.5-radius))
        w=half-radius+max(0.,(radius-.002)**2-dy**2)**.5
        row=[kit.v3(point((2*i/n-1)*w/half,.5+y/height,.014)) for i in range(n+1)]
        if grid:
            last=grid[-1]
            for i in range(n):
                f=kit.mesh.faces.new([last[i],row[i],row[i+1],last[i+1]])
                f.material_index=kit.tint('080b11')
        grid.append(row)
    # Left and right blades are one continuous stamping.
    ribs={0:5,1:3,2:2,5:3,6:4,7:3,8:2,9:5}[car]
    for i in range(ribs):
        v=(i+1)/(ribs+1)
        if truck:v=.067+(i*.39/(ribs-1))
        if not truck and height<.20:v=mix(.09,.91,v)
        if truck and i==0:continue
        length=.963 if .2<v<.8 else .928
        shade='465365' if car in (0,7) else '282e37'
        dh=min(.007,height*.038)/height
        sections=[]
        for j in range(15):
            u=length*(j/7-1)
            sections.append([point(u,v+dy*dh,z) for dy,z in
                ((-1,.012),(-.94,.024),(.21,.031),(.91,.030),(1,.012))])
        loft(sections,shade)
    if truck:
        # Vertical waterfall bars and a recessed emblem on the off-roader.
        n=12 if car==9 else 8
        for j in range(-n,n+1):
            u=j*(.927/n)
            half_w=.011 if car==9 else .016
            start=.49
            strips=[]
            for k in range(8):
                v=mix(start,.94,k/7)
                strips.append([point(u+dx*half_w,v,z) for dx,z in
                   ((-1,.012),(-.85,.030),(-.41,.034),(.35,.034),(.96,.025),(1,.012))])
            loft(strips,EDGE if car==9 else '495363')
        band(-1,-.505,.505,bottom+height*.488,bottom+height*.488,.016,.016,ALLOY,.033,TRIM)
        if car==6:
            h=bottom+.73*height
            lens(-1,0,h,.056,0,GASKET,.040,TRIM)
            lens(-1,0,h,.055,.048,CHROME,.049,TRIM)
            for d in (-1,1):band(-1,0,.036*d,h+.021,h-.012,.011,.011,ALLOY,.055,TRIM)

def v12_guide(side, slot):
    # The V12 light follows the compound return of the bumper. Its long
    # near-vertical stroke used to be extruded vertically too, leaving only
    # a sliver of visible glass. Sweep the lens across the local normal.
    def point(t):
        u=1.-t
        x=(model['width']-.154)*u**3+3*.802*u*u*t+3*.793*u*t*t+.768*t**3
        y=(model['lip']-.067)*u**3+3*.465*u*u*t+3*.413*u*t*t+.285*t**3
        return x,y

    def strip(color,radius,depth,front,rounding):
        stations=[]
        for t in (0.,.019,.061,.147,.252,.353,.447,.543,.634,.711,.783,.85,.914,.966,.985,1.):
            x,y=point(t)
            xa,ya=point(t-.001)
            xb,yb=point(t+.001)
            nx,ny=ya-yb,xb-xa
            length=(nx*nx+ny*ny)**.5
            nx,ny=nx/length,ny/length
            taper=(1.-.28*t)*(.58+.42*ease(.0,.045,1.-t))
            w=radius*taper
            section=[]
            for q,z in ((-1.,-depth),(-1.,-rounding),(-.77,0.),(0.,rounding*.38),
                        (.77,0.),(1.,-rounding),(1.,-depth)):
                section.append(face(-1.,side*(x+q*w*nx),y+q*w*ny,
                                    front+z+.005*(1.-ease(.0,.35,t))))
            stations.append(section)
        loft(stations,color)

    if slot==TRIM:
        strip(INK,.022,.024,.021,.004)
        strip(EDGE,.017,.007,.024,.0025)
        strip(GASKET,.014,.006,.026,.002)
    elif slot==HEAD:
        strip(LIGHT,.0097,.007,.031,.0028)

def lamps(slot):
    if slot==TRIM:grille()
    if car==2 and slot in (HEAD,TRIM):
        for side in (-1,1):v12_guide(side,slot)
    for a in model['bands']:
        if a[-1]!=slot:continue
        # Keep the horizontal running light, replace the two diagonal
        # segments in its detailed mesh. The street LOD keeps its outline.
        if car==2 and slot==HEAD and a[0]<0 and abs(a[1])>.75:continue
        band(*a)
    for a in model['discs']:
        d,x,y,outer,inner,color,push,role=a
        if role!=slot:continue
        if d>0 and x!=0 and y<.42:
            # Keep the outlet cylindrical through the curve of the bumper.
            if color=='687184':
                z=face(d,x,y,.046)[2]
                lathe([(-.062,outer,''),(.014,outer,EDGE),(.019,outer-.004,CHROME),
                       (.018,outer-.008,ALLOY),(.012,outer-.011,SILK),(-.017,outer-.011,INK),
                       (-.018,0,INK)],26,(x,y,z),'z')
            continue
        if d<0 and outer==.004:
            continue
        if slot==TRIM and color=='b6c2ca' and outer==.035:
            push+=.007
        if slot==TRIM and outer==.024:
            push+=.01
        if x==0 and car==9 and d<0:push+=.019
        lens(d,x,y,outer,inner,color,push,role)

def mirror(side,center,socket,slot):
    # Rounded housing, undercut foot, reflecting lens and lower lip.
    x,y,z=center
    def section(a,lift,w,h):
        row=[]
        for i in range(20):
            t=tau*i/20
            u=copysign(abs(cos(t))**.82,cos(t))
            v=copysign(abs(sin(t))**.82,sin(t))
            row.append((x+side*u*w,y+lift+v*h+.007*u,z+a+.021*u))
        return row
    if slot==0:
        loft([section(*r) for r in [(-.085,.009,.052,.022),(-.077,.009,.095,.042),
            (-.050,.009,.126,.055),(-.008,.007,.139,.063),(.028,.006,.14,.063),
            (.043,.004,.137,.062)]],BASE)
    elif slot==TRIM:
        p=Vector(socket)
        q=Vector(center)+Vector((-.031*side,-.047,-.006))
        beam(p,q,.029,.021,GASKET)
        loft([section(*r) for r in [(-.072,-.015,.086,.032),(-.046,-.015,.121,.049),
            (-.014,-.017,.138,.057),(.041,-.009,.141,.069),(.055,-.004,.137,.065),
            (.060,-.003,.133,.063)]],GASKET)
        loft([section(*r) for r in [(.059,-.003,.123,.055),(.064,-.003,.12,.053),
                                    (.065,-.003,.117,.051)]],'98aec0')
        guide=[(-.077,.00),(-.064,.056),(-.051,.11),(-.021,.139),(.011,.141)]
        for a,b in zip(guide,guide[1:]):
            p=(x+side*a[1],y-.014,z+a[0]+.018*a[1]/.14)
            q=(x+side*b[1],y-.014,z+b[0]+.018*b[1]/.14)
            beam(p,q,.006,.005,ALLOY)

def beam(p,q,w,h,color):
    p,q=Vector(p),Vector(q)
    direction=(q-p).normalized()
    if direction.length<.5:return
    side=direction.cross(Vector((0,1,0)) if abs(direction.y)<.95 else Vector((0,0,1))).normalized()
    up=side.cross(direction).normalized()
    loft([[v+side*w*a+up*h*b for a,b in [(-1,-1),(1,-1),(1,1),(-1,1)]]
          for v in (p,q)],color)

def mouldings(side,runs,posts,slot):
    # Sweep the A and C pillars along the sampled windshield rather than
    # using vertical posts on the sloping glass.
    for i,run in enumerate(runs):
        section=[]
        seal=[]
        for a,b,c,e in run:
            corner=Vector(a)
            inboard=Vector(b)
            outer=Vector(c)
            dy=Vector((0,.005,0))
            flank=Vector((side*.009,0,0))
            cap=dy*2.4+flank*.77
            if i==1:inboard=corner.lerp(inboard,.45)
            if slot==0:
                section.append([inboard-dy,inboard+dy*1.26,corner+cap,outer+flank,outer-flank,corner-dy])
            else:
                seal.append([inboard+dy,inboard+dy*1.4-flank*.82,inboard-flank*.9-dy,inboard-dy])
        if section:loft(section,BASE)
        if seal:loft(seal,GASKET)
    if slot!=TRIM:return
    chrome=ALLOY if car in (0,5,7) else SILK
    for run in runs:
        points=[Vector(v[-1])+Vector((side*.017,.004,0)) for v in run]
        for p,q in zip(points,points[1:]):beam(p,q,.0035,.004,chrome)
    for post in posts:
        v=Vector((0,0,.038))
        n=Vector((side*.011,0,0))
        loft([[Vector(p)+v-n,Vector(p)+v+n,Vector(p)+n*1.45,
               Vector(p)-v+n,Vector(p)-v-n] for p in post],GASKET)

def preview(path,slot,offset):
    # Include the original panels as a fit reference in the editable file.
    values=np.fromfile(str(path)+'.body',dtype='<f4').reshape(-1,9)
    if not len(values):return
    verts,index=np.unique(values[:,:3],axis=0,return_inverse=True)
    verts=verts[:,[0,2,1]].copy()
    verts[:,1]*=-1
    mesh=bpy.data.meshes.new(path.stem+' guide')
    mesh.from_pydata(verts.tolist(),[],index.reshape(-1,3)[:,::-1].tolist())
    mesh.update()
    mesh.validate()
    obj=bpy.data.objects.new(f'{car:02d}  '+['Shell','Glass','Trim','Running lights','Tail lights'][slot],mesh)
    bpy.context.collection.objects.link(obj)
    obj.location=offset
    color=['456697','1a2838','303238','dcf2ff','9d1b18'][slot]
    key=kit.tint(color)
    mesh.materials.append(list(kit.colors.values())[key])
    obj['reference']=True

def build():
    for i,(idx,name) in enumerate(MODELS.items()):
        global car,model
        car=idx
        model=json.loads((out/f'{car:02d}.json').read_text())
        offset=((i%4)*2.87,-(i//4)*6.32,0.)
        for slot in range(5):
            path=out/f'{car:02d}_{slot}'
            preview(path,slot,offset)
            if slot==1:continue
            kit.begin()
            if slot in (0,TRIM):
                for args in model['mirrors']:mirror(*args,slot)
                for args in model['windows']:mouldings(*args,slot)
            if slot!=0:lamps(slot)
            m=kit.mesh
            bmesh.ops.recalc_face_normals(m,faces=list(m.faces))
            m.normal_update()
            for f in m.faces:f.smooth=True
            for e in m.edges:
                if e.is_manifold and e.calc_face_angle()>.63:e.smooth=False
            obj=kit.export(path.stem,offset)
            obj.name=f'{car:02d}  {name}  '+['Enamel','Glass','Fittings','Optics','Brake lights'][slot]
            obj['series']=car
            obj['surface']=slot
    bpy.ops.wm.save_as_mainfile(filepath=str(out/'Coachwork.blend'),compress=True)

if __name__=='__main__':build()
