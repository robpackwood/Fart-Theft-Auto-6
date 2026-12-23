"""Corner sign cabinets and diner roof sculptures, in street coordinates.
Make each sign a single indexed surface including the illuminated glass.
"""
from math import cos, sin, pi, tau, atan2, sqrt
import bpy, bmesh
from mathutils import Vector
import offices as site
from offices import kit, begin, solid, v3, box, post, tint, cylinder, root

out=site.out=kit.out=root/'.build-tools/overnight/advertising'
out.mkdir(parents=True,exist_ok=True)
site.label=''
site.floors=site.bays=site.crown=0

INK='171c27'
BLUE='172b40'
RIM='35465a'
SEAM='101316'
STEEL='8b9395'
NICKEL='cbc6ad'
BRASS='c99148'
OXIDE='886142'
BLACK='333639'
GLASS='184b71'
STRIP='ffbc47'
SUN='ffb239'
ICE='68f3ee'
IVORY='ffeecc'
ROSE='fa526b'
SOAP='e4fffb'
site.labels.update({INK:0,BLUE:0,RIM:0,SEAM:0,BLACK:0,STEEL:1,NICKEL:1,BRASS:1,OXIDE:1,
                    STRIP:2,SUN:3,ICE:3,IVORY:3,ROSE:3,GLASS:4,SOAP:5})

def finish(name,offset):
    mesh=kit.mesh
    bmesh.ops.recalc_face_normals(mesh,faces=list(mesh.faces))
    mesh.normal_update()
    for face in mesh.faces:face.smooth=len(face.verts)<=4
    for edge in mesh.edges:
        faces=edge.link_faces
        edge.smooth=(len(faces)==2 and edge.calc_face_angle(1.48)<.895 and
                     faces[0].material_index==faces[1].material_index)
    obj=site.emit(name,offset)
    for tag in ['storeys','bays','roof_profile']:del obj[tag]
    return obj

def rim(y,depth,radius,tube,hue,segments,sides=6):
    kit.lathe([(depth+tube*sin(i*tau/sides),radius+tube*cos(i*tau/sides),hue)
               for i in range(sides+1)],segments,(0,y,0),axis='z')

def wire(path,dye,depth=.419,thick=.024,closed=False):
    # A continuous length of glass with mitred bends and capped ends.
    pts=[Vector((x,y)) for x,y in path]
    n=len(pts)
    div=[3,5,8][lod]
    rings=[]
    for i,v in enumerate(pts):
        before=(v-pts[i-1]).normalized()
        after=(pts[(i+1)%n]-v).normalized()
        if not closed and i==0:before=after
        if not closed and i==n-1:after=before
        axis=(before+after).normalized()
        tangent=Vector((axis.y,-axis.x))/max(.58,axis.dot(after))
        ring=[]
        for k in range(div):
            a=tau*k/div
            x,y=v+tangent*(cos(a)*thick)
            ring.append(v3((x,y+badge,depth+thick*sin(a))))
        rings.append(ring)
    for i in range(0 if closed else 1,n):
        a,b=rings[i-1],rings[i]
        for k in range(div):
            kit.mesh.faces.new((a[k-1],a[k],b[k],b[k-1])).material_index=tint(dye)
    if not closed:
        for ring in [rings[0],rings[-1]]:
            kit.mesh.faces.new(ring).material_index=tint(dye)
    if lod==2:
        for x,y in path[::max(2,n//3)]:
            post((x,y+badge,.323),(x,y+badge,depth-thick*.51),.014,BLACK,5)

def medallion(word):
    y=badge
    steps=[12,24,48][lod]
    if not lod:
        kit.lathe([(-.15,0,''),(-.15,.763,INK),(.321,.763,RIM),(.359,.628,STRIP),
                   (.359,0,INK)],steps,(0,y,0),'z')
    else:
        kit.lathe([(-.17,0,''),(-.17,.713,RIM),(-.132,.745,SEAM),(-.116,.764,NICKEL),
                   (.167,.764,RIM),(.191,.784,BRASS),(.303,.784,BLUE),(.326,.767,BRASS),
                   (.331,.629,BLUE),(.364,.615,BRASS),(.364,.598,NICKEL),
                   (.321,.585,SEAM),(.321,0,INK)],steps,(0,y,0),'z')
        rim(y,.367,.688,.025,STRIP,steps)
        if lod==2:
            for z in [-.115,.071,.23]:rim(y,z,.771,.012,STEEL,steps,4)
            for i in range(20):
                a=tau*(i+.5)/20
                x=.741*cos(a)
                yy=y+.741*sin(a)
                post((x,yy,.319),(x,yy,.349),.012,BRASS,6)
                if i%4==0:
                    box((.689*cos(a),y+.689*sin(a),.353),(.087,.018,.055),NICKEL,0.,a)
    if word=='SPIN':
        kit.lathe([(.316,0,''),(.316,.523,SEAM),(.423,.519,STEEL),(.444,.496,NICKEL),
                   (.444,.386,BLUE),(.439,.367,SEAM),(.458,.229,GLASS),
                   (.465,0,GLASS)],steps,(0,y,0),'z')
        rim(y,.451,.436,.033,ICE,steps,4 if not lod else 7)
        for i in range(5):
            a=i*.448
            r=.079-.011*i
            kit.lathe([(.451,0,''),(.455,r,SOAP),(.482,r*.855,SOAP),(.497,0,SOAP)],
                      [5,8,14][lod],(.248*cos(a),y+.248*sin(a),0),'z')
    elif word=='BEAN':
        wire([(-.379,.04),(-.323,-.122),(-.213,-.237),(.072,-.237),
              (.185,-.112),(.24,.04)],ICE,closed=True)
        wire([(.244,.013),(.369,.013),(.403,-.063),(.331,-.141),(.173,-.141)],ICE)
        wire([(-.364,-.307),(.287,-.307)],IVORY)
        for j in range(3):
            wire([(-.203+j*.15+.035*sin(i*1.06),.123+i*.043) for i in range(7)],SUN,.43,.019)
    elif word=='FLY':
        # Passenger jet in a banking climb.
        line=[(.0,.473),(.06,.397),(.061,.144),(.377,-.069),(.37,-.148),(.061,-.054),
              (.047,-.31),(.147,-.399),(.145,-.435),(.0,-.384)]
        line+= [(-x,h) for x,h in reversed(line[1:-1])]
        wire([(.846*x+.533*h,.846*h-.533*x) for x,h in line],IVORY,.424,.024,True)
        wire([(-.455,-.162),(-.314,-.049)],ICE)
        wire([(-.056,-.468),(.081,-.336)],ICE)
    elif word=='PLAY':
        wire([(-.292,.097),(-.389,-.043),(-.434,-.241),(-.342,-.306),(-.181,-.167),
              (.181,-.167),(.342,-.306),(.434,-.241),(.389,-.043),(.292,.097)],ICE,closed=True)
        wire([(-.285,-.032),(-.107,-.032)],IVORY,.437,.019)
        wire([(-.198,.056),(-.198,-.121)],IVORY,.438,.019)
        for x,h,dye in [(.174,-.07,ROSE),(.266,.013,SUN)]:
            post((x,y+h,.34),(x,y+h,.451),.047,dye,9 if lod else 5)
        wire([(.0,.108),(0.,.219),(.144,.219),(.218,.313),(.218,.414)],ROSE)
    elif word=='GLASS':
        wire([(-.321,-.277),(.321,-.277),(.321,.322),(-.321,.322)],IVORY,closed=True)
        wire([(0.,-.27),(0.,.311)],ICE)
        wire([(-.317,.026),(.317,.026)],ICE)
        wire([(-.39,-.355),(.39,-.355)],SUN)
        for i in [-.24,.085]:wire([(i,.101),(i+.12,.21)],IVORY,.427,.014)
    elif word=='TRADE':
        for i,height in enumerate([-.078,.031,-.047,.093,.215]):
            x=-.298+i*.148
            wire([(x,-.301),(x,height)],ICE,.408,.037)
        wire([(-.371,.073),(-.151,.204),(.0,.131),(.318,.39)],SUN,.445,.027)
        wire([(.164,.39),(.318,.39),(.318,.223)],SUN,.442,.027)
    else:raise ValueError(word)

def housing(h):
    top=h-.086
    near=lod==2
    b=.027 if near else 0.
    box((0,top*.5,-.022),(1.286,top,.372),BLUE,b,segments=3)
    box((0,top*.5,.187),(1.242,top-.074,.063),BRASS,b*.49)
    box((0,top*.5,.228),(1.208,top-.12,.044),INK,b*.57)
    # Tube return at the bottom, radiused through both bends.
    path=[(-.551,h-.172-badge)]
    for x,a in [(-.474,pi),(.474,1.5*pi)]:
        for j in range(5):
            t=a+j*pi/8
            path.append((x+.077*cos(t),.226-badge+.077*sin(t)))
    path.append((.551,h-.172-badge))
    wire(path,STRIP,.278,.022 if lod else .037)
    for t in [-1,1]:
        x=.642*t
        if lod:
            for z,dye in [(0.,NICKEL),(.122,BRASS),(-.137,STEEL)]:
                box((x,top*.5,z),(.033,top-.104,.028),dye,.007 if near else 0.)
        if near:
            count=round(top/.28)
            for i in range(count):
                y=.137+(top-.274)*i/(count-1)
                post((x,y,.066),(x*1.031,y,.066),.014,STEEL)
                if i==0 or i==count-1:continue
                post((.612*t,y,.179),(.612*t,y,.23),.019,BLACK)
                kit.lathe([(.223,.015,''),(.242,.015,IVORY),(.253,0,IVORY)],7,(.612*t,y,0),'z')
            # Retaining clips and an access door in the base.
            for i in range(4):
                y=.281+i*(h-.59)/3
                box((.552*t,y,.27),(.079,.019,.046),NICKEL,.004)
            box((.354*t,-.006,0.),(.202,.021,.243),STEEL,.005)
            for i in range(4):
                box((t*(.292+.042*i),-.018,0.),(.022,.014,.182),SEAM,.002)
    if not lod:return
    # Two braced brackets meet the masonry or curved glass at the corner.
    # Rounded bays have a 1.55 m pitch. Fix both arms to the solid
    # courses between the windows, not through the glazing.
    spin=abs(h-3.08)<.001
    lower=.61 if spin else 1.03
    upper=2.16 if spin else min(h-.267,2.58 if h<5. else 4.13)
    for y in [lower,upper]:
        box((0,y,-.692),(.146,.117,1.036),BLACK,.011 if near else 0.)
        box((0,y,-.219),(.317,.265,.064),STEEL,.009 if near else 0.)
        stop=-.341 if spin and y==lower else -.598 if spin else -.867
        post((0.,y+.224,-.197),(0.,y,stop),.032,STEEL,8 if near else 4)
        if spin:
            box((0,y,stop+.019),(.382,.146,.058),STEEL,.009 if near else 0.)
            if near:
                for side in (-.142,.142):post((side,y,stop+.041),(side,y,stop+.078),.018,NICKEL)
        for s in (-1.,1.):
            post((.129*s,y,-.198),(.129*s,y,-.268),.022,NICKEL)
            post((.034*s,y,-.719),(.325*s,y,-1.313),.047,BLACK)
        if near and not spin:
            for s in (-1.,1.):
                post((.079*s,y,-.341),(.078*s,y,-.991),.014,OXIDE,6)
    if near:
        # Stranded conduit with a slack return below the lower bracket.
        for j in range(10):
            def point(i):
                return (.112,lower-(.061 if spin else .227)*sin(i*pi/10),
                        -.204-(.138 if spin else .976)*i/10)
            post(point(j),point(j+1),.016,SEAM)

signs=[('SPIN',308),('BEAN',279),('BEAN',434),('BEAN',510),('FLY',434),
       ('TRADE',510),('PLAY',510),('GLASS',279),('GLASS',510)]

def make_signs():
    global lod,badge
    for index,(word,size) in enumerate(signs):
        h=size*.01
        badge=h+.56
        for lod in range(3):
            site.detail=lod
            begin()
            housing(h)
            medallion(word)
            part=finish(word+str(size),((index-4)*2.22,0,0))
            part['word']=word
            part['panel_height']=h

def save(name,expected):
    bpy.context.scene.unit_settings.system='METRIC'
    file=out/(name+'.blend')
    bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
    bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False)
    assert sum(o.type=='MESH' for o in bpy.data.objects)==expected
    print('PASS',name)

if __name__=='__main__':
    make_signs()
    save('Corner Neons',3*len(signs))
