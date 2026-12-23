"""Gas City office district. Dimensions in metres, Y up, street at +Z.
An address is a set of instanced bays, one continuous roof and one beacon.
"""
import sys
from pathlib import Path
from math import cos, sin, tau, pi, sqrt
import bpy, bmesh
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
import numpy as np

root = Path(__file__).resolve().parents[2]
sys.path.insert(0,str(root/'docs/detail'))
import parts as kit
from parts import begin, solid, box, v3, tint
out=kit.out=root/'.build-tools/overnight/offices'
out.mkdir(parents=True,exist_ok=True)

# Name, crown profile, number of bays, storeys, stone, enamel, metal cap.
# The width and height match each of the panes in city._stepped_tower.
district=[
    ('Quay',0,4,5,'bcad8c','295451','a48251'),
    ('Terminal',1,2,5,'b9a184','564335','9c7051'),
    ('Arcade',2,3,5,'c3b5a3','5d4139','9f7259'),
    ('Exchange',0,3,5,'8d979f','2a4355','9da6ab'),
    ('Marine',2,2,5,'c4c5b7','355255','769491'),
    ('Plaza',1,4,3,'b69278','56332c','af7344')]
JAMB='35393b'
BRONZE='8e7048'
ZINC='909998'
PITCH='222527'
MEMBRANE='585555'
BASE='636669'
VENT='52595b'
FOIL='b4b9b4'
STEEL='75797a'
TAR='343534'
CEMENT='858786'
WHITE='d1d1c8'
BLADE='696e6c'
MOTOR='363d3e'
RED='9e372b'
BUZZ='e19b55'
PATINA='3e6663'
labels={JAMB:1,BRONZE:3,ZINC:2,PITCH:5,MEMBRANE:4,BASE:0,VENT:1,
        FOIL:2,STEEL:2,TAR:4,CEMENT:0,WHITE:1,BLADE:6,MOTOR:2,RED:1,BUZZ:3,PATINA:3}
for site in district:
    labels.update(zip(site[4:],(0,1,3)))

def rail(at,sz,hue,bevel=.003):
    # Fold the outside corners along the extrusion. Long straight trim has
    # no micro-bevels at the ends concealed by the adjacent stonework.
    if not bevel or detail<2:
        box(at,sz,hue)
        return
    x,y,z=at
    w,h,d=(s*.5 for s in sz)
    up=h>w
    a,b=(w,h) if up else (h,w)
    r=min(a*.671,d*.762,bevel)
    outline=[(-a,-d),(-a,d-r),(-a+r,d),(a-r,d),(a,d-r),(a,-d)]
    vertices=[(x+u,y+s*b,z+v) if up else (x+s*b,y+u,z+v)
              for s in (-1,1) for u,v in outline]
    n=len(outline)
    faces=[tuple(reversed(range(n))),tuple(range(n,2*n))]
    faces.extend((i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n))
    solid(vertices,faces,hue)

def section(x,y,w,outline,hue):
    # A zero width specifies a 45 degree mitre for continuous cornices.
    verts=[(x+s*(w*.5 if w else z),y+dy,z) for s in (-1,1) for dy,z in outline]
    n=len(outline)
    ends=[tuple(reversed(range(n))),tuple(range(n,2*n))]
    solid(verts,ends+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],hue)

def sash(w,h):
    # Glass projects 81 mm from the shaft. The aluminium drip projects
    # beyond this plane. A hard rubber seal sits just inside the frame.
    for s in (-1,1):
        rail(((w*.5+.021)*s,0,.047),(.071,h+.111,.115),paint,.007)
        rail((0,s*(h*.5+.023),.047),(w+.047,.068,.115),paint,.007)
        if detail:
            rail(((w*.5+.032)*s,0,.104),(.021,h+.115,.031),trim)
            rail((0,(h*.5+.016)*s,.105),(w+.039,.016,.026),trim)
            if detail==2:
                rail(((w*.5-.019)*s,0,.081),(.013,h-.009,.017),PITCH,0.)
                rail((0,(h*.5-.017)*s,.084),(w-.038,.011,.014),PITCH,0.)
    if crown==0:
        rail((0,.24,.103),(w,.048,.053),paint)
        if detail:
            rail((0,.251,.131),(w,.013,.009),trim)
            if label=='Quay':rail((0,-.164,.101),(.028,.831,.047),paint)
            else:
                for s in (-1,1):
                    rail((s*w*.261,0,.107),(.031,h,.058),paint)
            section(0,-h*.5-.021,w+.126,[(-.061,.005),(-.061,.137),(-.052,.173),
                    (-.021,.173),(.005,.131),(.005,.006)],stone)
            if detail==2:
                rail((0,-h*.5-.069,.158),(w+.124,.011,.024),ZINC)
    elif crown==1:
        # Heritage masonry has a dressed stone lintel and sloping sill.
        rail((0,h*.5+.128,.071),(w+.227,.144,.158),stone,.013)
        rail((0,-h*.5-.113,.099),(w+.243,.105,.204),stone,.009)
        cols=[0.] if bays==4 else [-w/6,w/6]
        for col in cols:
            rail((col,0,.103),(.05,h,.066),paint)
            if detail:rail((col,0,.139),(.019,h,.011),trim)
        if detail:
            rail((0,.212,.116),(w,.039,.053),paint)
            rail((0,h*.5+.066,.14),(w+.198,.035,.067),trim)
            rail((0,h*.5+.198,.089),(w+.255,.046,.174),stone)
            for s in (-1,1):
                rail((s*(w*.5+.085),-.003,.06),(.064,h+.1,.133),stone)
            if detail==2:
                for i in range(1,bays+2):
                    v=(i/(bays+2)-.5)*(w+.184)
                    rail((v,h*.5+.124,.152),(.008,.111,.009),BASE,0.)
                rail((0,h*.5+.131,.172),(.167,.169,.068),stone,.011)
                rail((0,h*.5+.131,.213),(.104,.105,.022),trim,.006)
                rail((0,-h*.5-.084,.209),(w+.257,.032,.022),trim)
    else:
        # The suspended glass is set into a horizontal band of precast
        # panels. One narrow vent lights the room above the sunshade.
        blades=3 if bays==2 else 2
        for i in range(1,blades):
            v=(i/blades-.5)*w
            rail((v,0,.102),(.055,h,.051),paint)
            if detail:rail((v,0,.132),(.021,h,.011),ZINC)
        if detail:
            rail((0,.277,.091),(w,.033,.043),paint)
            rail((0,h*.5+.084,.111),(w+.114,.059,.221),paint)
            if detail==2:
                for s in (-1,1):
                    rail((s*(w*.5-.059),.336,.132),(.029,.094,.019),FOIL)
                rail((0,h*.5+.077,.225),(w+.119,.019,.034),trim)
                rail((0,-h*.5-.054,.132),(w+.11,.025,.11),ZINC)

def cylinder(x,y,z,profile,steps=12):
    # Lathe a profile around a vertical shaft. Reuse the start ring on
    # hollow parts so the outside and the inside share a manifold edge.
    rings={}
    prev=None
    for h,r,c in profile:
        key=(round(h,6),round(r,6))
        if key not in rings:
            rings[key]=[v3((x+r*cos(tau*j/steps),y+h,z+r*sin(tau*j/steps))) for j in range(steps)] if r else [v3((x,y+h,z))]*steps
        ring=rings[key]
        if prev:
            for j in range(steps):
                face=kit.mesh.faces.new(list(dict.fromkeys((prev[j-1],prev[j],ring[j],ring[j-1]))))
                face.material_index=tint(c)
        prev=ring

def post(a,b,r,metal,n=6):
    axis=(Vector(b)-Vector(a)).normalized()
    u=axis.orthogonal().normalized()*r
    v=axis.cross(u)
    vertices=[Vector(point)+u*cos(tau*i/n)+v*sin(tau*i/n) for point in (a,b) for i in range(n)]
    sides=[(j,(j+1)%n,(j+1)%n+n,j+n) for j in range(n)]
    solid(vertices,[tuple(reversed(range(n))),tuple(range(n,2*n))]+sides,metal)

def housing(x,y,z,w,h,d,hue):
    box((x,y+h*.5,z),(w,h,d),hue,.011 if detail==2 else 0.)
    if detail:
        box((x,y+h+.012,z),(w+.052,.037,d+.056),ZINC,.006 if detail==2 else 0.)
        box((x,y+.02,z),(w+.031,.048,d+.041),TAR)

def exhaust(x,y,z,size):
    # A pair of low-volume condenser units with louvred cabinets, swept
    # rotors and rolled guards. The revolving face has its own UV2 origin.
    w=.956*size
    h=.414*size
    r=.371*size
    if not detail:
        box((x,y+h*.5,z),(w,h,w),STEEL)
        return
    housing(x,y,z,w,h,w,STEEL)
    for s in (-1,1):
        rail((x,y+h*.544,z+w*.51*s),(w*.909,h*.681,.027),PITCH)
        rail((x+w*.51*s,y+h*.544,z),(.027,h*.681,w*.909),VENT)
        if detail==2:
            for i in range(5):
                rail((x,y+h*(.274+.131*i),z+(w*.51+.018)*s),(w*.897,.022,.031),ZINC)
                rail((x+(w*.51+.018)*s,y+h*(.274+.131*i),z),(.031,.022,w*.897),ZINC)
    y+=h
    n=24 if detail==2 else 12
    cylinder(x,y,z,[(.024,0,''),(.024,r,PITCH),(.048,r,PITCH),(.048,0,PITCH)],n)
    cylinder(x,y,z,[(.03,r,''),(.116,r,BASE),(.131,r-.013,ZINC),(.126,r-.04,FOIL),(.029,r-.045,JAMB),(.03,r,BASE)],n)
    cylinder(x,y,z,[(.05,0,''),(.05,r*.214,MOTOR),(.102,r*.214,MOTOR),(.118,r*.144,STEEL),(.118,0,STEEL)],n//2)
    for k in range(6):
        phi=k*tau/6
        vertices=[]
        for d,sweep,span,high in [(.162,.0,.348,.0),(.495,.143,.359,.006),(.85,.442,.193,-.007)]:
            for off,rise in [(-span,0.),(span,.011),(span,.02),(-span,.009)]:
                vertices.append((x+d*r*cos(phi+sweep+off),y+.068+high+rise,z+d*r*sin(phi+sweep+off)))
        faces=[(0,1,2,3),(8,11,10,9)]
        for j in (0,4):
            for i in range(4):
                a=j+i
                b=j+(i+1)%4
                faces.append((a,b,b+4,a+4))
        solid(vertices,faces,BLADE)
    rotors.append((x,z))
    if detail==2:
        for d in (.28,.474,.661,.823):
            t=r*d
            cylinder(x,y,z,[(.135,t,''),(.142,t,STEEL),(.142,t-.006,ZINC),(.135,t-.006,STEEL),(.135,t,STEEL)],20)
        for k in range(4):
            a=k*pi*.25
            edge=Vector((r*cos(a),.0,r*sin(a)))
            mid=Vector((x,y+.149,z))
            post(mid-edge,mid+edge,.0062,VENT,4)

def spin_four(fn,*args):
    # Rotate the preceding side and form the next in the front plane.
    for i in range(4):
        if i:bmesh.ops.rotate(kit.mesh,cent=(0,0,0),matrix=Matrix.Rotation(pi*.5,3,'Z'),verts=list(kit.mesh.verts))
        fn(*args)

def elevation(height,pitch):
    # Cap height = 0. Front of the shaft is at 3.075 m. The independently
    # powered border occupies 3.235 to 3.273 m at each outer edge.
    bottom=-height-.06
    rail((0,.001,3.181),(6.464,.237,.122),stone,.011)
    if detail:
        rail((0,.142,3.211),(6.494,.057,.104),trim,.009)
        rail((0,.196,3.139),(6.339,.094,.13),stone)
        rail((0,.253,3.143),(6.408,.043,.182),ZINC,.01)
        rail((0,-.112,3.162),(6.417,.069,.182),paint)
        if detail==2:
            rail((0,.053,3.242),(6.46,.01,.021),JAMB)
            rail((0,-.068,3.242),(6.46,.011,.021),JAMB)
            for i in range(5):
                rail((1.188*(i-2),.197,3.205),(.013,.097,.011),BASE,0.)
    if crown==0:
        for j in range(bays+1):
            x=(j-bays/2)*pitch
            # The pier cap steps back into two shallow flutes. Preserve
            # the outline of the luminous channel at the outside piers.
            edge=j==0 or j==bays
            rail((x,bottom*.5+.19,3.137),(.169,-bottom+.346,.142),stone,.011)
            if detail:
                for s in (-1,1):
                    rail((x+s*.071,bottom*.5+.161,3.2),(.034,-bottom+.293,.049),trim,.006)
                if not edge:rail((x,bottom*.5+.162,3.211),(.084,-bottom+.287,.013),paint)
                rail((x,.355,3.151),(.211,.083,.211),trim)
                if detail==2:
                    for u in (-1,1):
                        rail((x+u*.043,bottom*.5+.164,3.214),(.009,-bottom+.25,.016),JAMB)
                    rail((x,.272,3.158),(.19,.046,.178),paint)
                    rail((x,.419,3.146),(.122,.057,.117),stone)
        for u in range(floors):
            y=bottom+u*1.34
            rail((0,y+.028,3.104),(6.132,.079,.074),paint)
            if detail==2:
                for j in range(bays):
                    rail(((j+.5-bays*.5)*pitch,y+.016,3.141),(pitch-.24,.027,.011),trim)
        # Wrap the external corner. Keep the vertical light inset visible.
        rail((3.051,bottom*.5,3.061),(.122,-bottom,.141),paint)
    elif crown==1:
        for s in (-1,1):
            rail((s*2.973,bottom*.5,3.117),(.183,-bottom,.154),stone,.013)
            if detail:
                rail((s*2.932,bottom*.5,3.201),(.031,-bottom,.021),trim)
                for i in range(floors*3):
                    rail((s*3.005,bottom+.199+i*1.34/3,3.159),(.159,.366,.109),stone,.01)
        if detail:
            for i in range(23):
                rail(((i-11)*.274,-.175,3.128),(.153,.124,.164),stone)
    else:
        for level in range(floors):
            y=bottom+level*1.34+.079
            if not detail:
                section(0,y,0,[(-.091,3.041),(-.091,3.269),(.092,3.269),(.092,3.041)],stone)
            else:
                section(0,y,0,[(-.082,3.01),(-.082,3.131),(-.061,3.169),(-.061,3.246),
                        (-.036,3.298),(.01,3.298),(.048,3.24),(.078,3.129),(.078,3.01)],stone)
                section(0,y,0,[(-.059,3.259),(-.059,3.295),(-.055,3.303),(-.037,3.303),(-.036,3.26)],trim)
                if detail==2:
                    section(0,y,0,[(-.085,3.154),(-.085,3.233),(-.064,3.233),(-.064,3.154)],paint)
                    for j in range(1,bays*2):
                        rail(((j-bays)*pitch*.5,y,3.298),(.009,.072,.008),BASE)
        rail((3.101,bottom*.5,3.101),(.094,-bottom,.094),paint,.012)
        for s in (-1,1):
            rail((s*3.017,bottom*.5,3.095),(.103,-bottom,.126),paint)
            if detail:rail((s*3.043,bottom*.5,3.161),(.031,-bottom,.014),trim)
    if detail:
        # Low service walkway, flashing and expansion joint at the podium.
        rail((0,bottom+.044,3.144),(6.281,.071,.167),TAR)
        rail((0,bottom+.021,3.316),(6.612,.037,.322),BASE)
        if detail==2:
            for u in range(9):
                rail(((u-4)*.719,bottom+.053,3.311),(.711,.036,.311),CEMENT)

def grille(x,y,z,w,h):
    rail((x,y,z),(w,h,.061),JAMB)
    if detail:
        for s in (-1,1):
            rail((x+s*w*.5,y,z+.048),(.063,h+.032,.062),trim)
        blades=7 if detail==2 else 4
        for k in range(blades):
            dy=(k-(blades-1)*.5)*(h-.057)/blades
            if detail==2:
                section(x,y+dy,w-.06,[(-.014,z+.044),(-.014,z+.085),(.003,z+.085),(.026,z+.041),(.025,z+.032)],VENT)
            else:box((x,y+dy,z+.059),(w-.059,.036,.046),VENT)
        if detail==2:
            for k in range(1,4):
                rail((x+(k-2)*w*.244,y,z+.079),(.016,h,.02),STEEL)

def rooftop_wall():
    if crown==1:
        for i in range(3):
            # Step backs at the three original strips of neon tubing.
            w=4.7-1.15*i
            y=.208+i*.21
            d=w*.5
            rail((0,y,d-.061),(w,.206,.113),paint if i!=1 else stone)
            if detail:
                rail((0,y+.081,d-.028),(w+.047,.041,.11),trim)
                rail((0,y-.073,d-.032),(w,.022,.094),JAMB)
                if detail==2:
                    for j in range(7):
                        rail(((j-3)*w*.14,y+.061,d+.014),(.015,.033,.022),ZINC)
    elif crown==2:
        grille(0,.4,1.569,2.953,.378)
        if detail:
            # Pair of seated metal housings for the amber indicators.
            for s in (-1,1):
                rail((s*2.43,.783,1.865),(.108,.32,.034),paint)
                rail((s*2.43,.948,1.899),(.122,.027,.143),STEEL)
                if detail==2:
                    for j in range(4):
                        rail((s*(1.62+j*.276),.49,1.649),(.111,.24,.951),paint)
    else:
        grille(0,.379,1.538,2.928,.434)
        if detail:
            rail((0,.621,1.591),(3.232,.061,.094),trim)
            rail((0,.668,1.587),(3.28,.044,.141),ZINC)
            rail((0,.189,1.64),(3.398,.082,.185),paint)
            if detail==2:
                for j in (-1,1):
                    rail((1.449*j,.409,1.613),(.067,.594,.113),paint)

def antenna(h):
    # Clear the beacon lens from y=1.545 to 1.695 by a 2 mm seat.
    height=1.544-h
    n=12 if detail==2 else 8
    cylinder(0,h,0,[(.0,0,''),(.0,.147,STEEL),(.069,.147,STEEL),
                    (.106,.087,ZINC),(height-.064,.042,STEEL),(height-.056,.118,VENT),
                    (height-.017,.118,STEEL),(height,.101,JAMB),(height,0,PITCH)],n)
    if not detail:return
    for k in range(4):
        a=k*pi*.5+.56
        x,z=.354*cos(a),.354*sin(a)
        post((x,h+.012,z),(.039*cos(a),h+.396,.039*sin(a)),.018,STEEL)
        if detail==2:
            box((x,h+.016,z),(.097,.04,.098),TAR,.008)
            post((.038*cos(a),h+.517,.038*sin(a)),(.19*cos(a),h+.52,.19*sin(a)),.012,VENT)
            post((.19*cos(a),h+.52,.19*sin(a)),(.212*cos(a),h+min(.767,height-.057),.212*sin(a)),.018,WHITE)
    for y in (height-.19,.31,.448):
        cylinder(0,h,0,[(y,.059,''),(y,.081,JAMB),(y+.033,.081,FOIL),(y+.034,.059,VENT),(y,.059,VENT)],n)

def roof():
    # Perimeter flashing, warm fascia and a grey sheet membrane.
    box((0,.0,0),(6.324,.206,6.324),BASE)
    box((0,.108,0),(6.217,.036,6.217),MEMBRANE)
    if detail:
        for s in (-1,1):
            box((s*3.01,.149,0),(.118,.057,6.073),TAR)
            box((0,.149,s*3.01),(5.947,.057,.118),TAR)
        if detail==2:
            for j in range(-3,4):
                box((j*.826,.13,0),(.031,.013,5.968),VENT)
    if crown==0:
        box((0,.379,0),(3.084,.501,3.084),paint)
        box((0,.642,0),(3.216,.07,3.216),MEMBRANE)
        top=.682
    elif crown==1:
        for j in range(3):
            span=4.61-1.15*j
            box((0,.211+j*.21,0),(span,.212,span),MEMBRANE)
        top=.741
    else:
        box((0,.379,0),(3.092,.525,3.092),paint)
        # Clipped corners and a deep shadow line beneath the sun hood.
        for h,w,r,d,coat in ((.604,2.547,.379,.048,paint),(.641,2.53,.351,.083,BASE),
                             (.704,2.571,.432,.097,stone),(.749,2.592,.451,.034,trim),
                             (.763,2.448,.422,.044,MEMBRANE)):
            ring=[(w-r,w),(-w+r,w),(-w,w-r),(-w,-w+r),(-w+r,-w),(w-r,-w),(w,-w+r),(w,w-r)]
            verts=[(x,h+s*d*.5,z) for s in (-1,1) for x,z in ring]
            solid(verts,[tuple(range(7,-1,-1)),tuple(range(8,16))]+[(i,(i+1)%8,(i+1)%8+8,i+8) for i in range(8)],coat,.009 if detail==2 else 0.)
        top=.786
    antenna(top)
    # The paired ventilators are seated on the exposed roof. They cannot
    # protrude through an upper window, even on the narrow terraced roof.
    fan_x=(.854,.711,1.232)[crown]
    fan_z=(.728,.555,1.044)[crown]
    for s in (-1,1):
        exhaust(s*fan_x,top-.014,fan_z,(.932,.631,.893)[crown])
        if detail:
            x=s*fan_x
            post((x,top+.084,fan_z-.192),(x,top+.084,-.411),.028,PATINA)
            post((x,top+.084,-.411),(s*.069,top+.084,-.411),.028,PATINA)
            for d in (-.223,.22):box((x,top+.033,d),(.116,.079,.069),TAR)
            if detail==2:
                post((x+.053,top+.053,fan_z-.17),(x+.053,top+.053,-.318),.017,FOIL)
    if detail:
        housing(-.314,top-.007,-.664,.679,.139,.477,paint)
        if crown!=1:
            housing(.717,top-.011,-.849,.611,.214,.593,BASE)
        if detail==2:
            for k in range(4):
                box((-.573+.17*k,top+.169,-.664),(.016,.016,.409),TAR)
        for s in (-1,1):
            if crown==1:continue
            # Deck pavers and drainage, omitted beyond the roofline.
            for i in range(8):
                box((s*2.548,.152,(i-3.5)*.507),(.434,.043,.497),BASE)
            housing(s*1.809,.129,-2.187,.648,.201,.551,VENT)
            if detail==2:
                for i in range(6):
                    rail((s*1.809+(i-2.5)*.093,.371,-2.187),(.047,.018,.498),FOIL)
                for i in range(2):
                    x=1.807*s
                    post((x+.11*i,.211,-2.022),(x+.11*i,.211,-1.246),.033,ZINC,8)

def emit(part,offset):
    name=label+part+str(detail)
    bmesh.ops.recalc_face_normals(kit.mesh,faces=list(kit.mesh.faces))
    kit.mesh.normal_update()
    tree=BVHTree.FromBMesh(kit.mesh)
    obj=kit.export(name,offset)
    geom=obj.data
    palette=list(kit.colors)
    cache={}
    directions=[]
    for k in range(10):
        u=(k+.5)/10
        a=k*2.399963
        directions.append((sqrt(1.-u),sqrt(u)*cos(a),sqrt(u)*sin(a)))
    def exposure(p,n):
        if detail==0:return .87
        t=n.orthogonal().normalized()
        b=n.cross(t)
        q=p+n*.0011
        occlusion=0.
        distance=.34 if part=='Roof' else .168
        for normal,side,lift in directions:
            hit=tree.ray_cast(q,normal*n+side*t+lift*b,distance)
            if hit[0] is not None:occlusion+=1.-hit[3]/distance
        return (1.-occlusion*.069)*(.74 if n.z<-.49 else 1.)
    rows=[]
    for tri in geom.loop_triangles:
        dye=palette[tri.material_index]
        code=labels[dye]
        rgb=kit.rgb(dye)
        for i in reversed(tri.loops[:]):
            vert=geom.loops[i].vertex_index
            p=geom.vertices[vert].co
            n=geom.corner_normals[i].vector
            key=(vert,tuple(n))
            if key not in cache:cache[key]=exposure(p,n)
            rotor=(0.,0.)
            if code==6:
                rotor=min(rotors,key=lambda at:(at[0]-p.x)**2+(at[1]+p.y)**2)
            rows.append((p.x,p.z,-p.y,n.x,n.z,-n.y,*rgb,code,cache[key],*rotor))
    data=np.array(rows,dtype='<f4')
    assert np.isfinite(data).all()
    data.tofile(out/(name+'.office'))
    obj['storeys']=floors
    obj['bays']=bays
    obj['roof_profile']=crown
    obj['range']=['distant','street','near'][detail]
    obj.hide_render=detail!=2
    obj.hide_set(detail!=2)
    return obj

def stage_preview(panel,assembly,width,height):
    # Linked repeats in the editable scene correspond to the game's single
    # MultiMesh. The muted panes and wall core are preview-only geometry.
    offset=assembly.location
    outer=Vector((6.15,6.15,1.34*floors))
    def standin(title,size,at,colour):
        bpy.ops.mesh.primitive_cube_add(size=1)
        obj=bpy.context.object
        obj.name=title
        obj.dimensions=size
        obj.location=at
        if colour not in kit.colors:tint(colour)
        obj.data.materials.append(kit.colors[colour])
        return obj
    standin(label+' backing',outer,offset-Vector((0,0,.06+outer.z*.5)),stone if crown==1 else paint)
    pane=standin(label+' glazing',(width,.036,height),(0,0,0),'365671')
    for k in range(4):
        turn=k*tau*.25
        rotation=Matrix.Rotation(turn,3,'Z')
        for j in range(floors):
            for i in range(bays):
                x=(i+.5-bays*.5)*5.76/bays
                y=-.06-1.34*(j+.5)
                for src,z in ((panel,3.075),(pane,3.138)):
                    piece=src
                    if i or j or k:
                        piece=src.copy()
                        bpy.context.collection.objects.link(piece)
                    piece.location=offset+rotation@Vector((x,-z,y))
                    piece.rotation_euler.z=turn

if __name__=='__main__':
    for detail in (0,1,2):
        for index,(label,crown,bays,floors,stone,paint,trim) in enumerate(district):
            rotors=[]
            pitch=5.76/bays
            w=pitch*(.69,.77,.90)[crown]
            h=(1.16,.85,.94)[crown]
            offset=((index%3-1)*8.72,(index//3-.5)*9.62,floors*1.34+.06)
            begin()
            sash(w,h)
            panel=emit('Bay',offset)
            begin()
            def side():
                elevation(floors*1.34,pitch)
                rooftop_wall()
            spin_four(side)
            roof()
            assembly=emit('Roof',offset)
            if detail==2:stage_preview(panel,assembly,w,h)
    # The high point light is driven by the city's existing beacon material.
    label=''
    for detail in (0,1,2):
        begin()
        profile=[(-.075,0,''),(-.075,.105,RED)]
        if detail==2:
            for i in range(4):
                y=-.065+i*.026
                profile.extend([(y,.106,RED),(y+.009,.11,RED),(y+.018,.104,RED)])
        profile.extend([(.046,.102,RED),(.063,.085,RED),(.074,.049,RED),(.078,0,RED)])
        cylinder(0,0,0,profile,(6,10,18)[detail])
        lens=emit('Marker',(0.,0.,0.))
        if detail==2:
            for i,site in enumerate(district):
                instance=lens
                if i:
                    instance=lens.copy()
                    bpy.context.collection.objects.link(instance)
                instance.location=((i%3-1)*8.72,(i//3-.5)*9.62,site[3]*1.34+.06+1.62)
    for color,mat in kit.colors.items():
        tag=labels.get(color,-1)
        mat.metallic=.646 if tag in (2,3,6) else .231 if tag==1 else 0.
        mat.roughness=.189 if tag==-1 else .681 if tag in (0,4) else .372
    bpy.ops.wm.save_as_mainfile(filepath=str(out/'Offices.blend'),compress=True)
    print("PASS offices")
