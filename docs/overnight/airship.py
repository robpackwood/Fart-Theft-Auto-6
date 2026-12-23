"""The Draft. A fabric envelope and broadcast gondola in flight coordinates.

X points forward. Keep the propellers in the same indexed surface as their
ducts and give them a material ID that rotates around the drive shaft.
"""
from math import sin, cos, pi, tau, atan2, sqrt
import bpy, bmesh
import offices as site
from offices import kit, begin, solid, v3, box, post, tint, cylinder, root

out=site.out=kit.out=root/'.build-tools/overnight/airship'
out.mkdir(parents=True,exist_ok=True)
site.label=''
site.floors=site.bays=site.crown=0
FABRIC='db324f'
CLOTH='222741'
TAPE='f2d29d'
CREAM='f1e6cf'
CORAL='bb2139'
NAVY='172238'
GOLD='e69438'
INK='111b26'
RUBBER='161b1e'
STEEL='798489'
NICKEL='c9c4b8'
SLATE='4e575d'
GLASS='1e4458'
STRIP='8ff3da'
RED='ff4029'
GREEN='23f5b0'
STROBE='ffd6a5'
ROTOR='24303c'
WARNING='f9b73d'
site.labels.update({FABRIC:0,CLOTH:0,TAPE:0,CREAM:1,CORAL:1,NAVY:1,GOLD:1,INK:1,RUBBER:1,
                   STEEL:2,NICKEL:2,SLATE:2,GLASS:3,STRIP:4,STROBE:5,
                   RED:7,GREEN:7,ROTOR:8,WARNING:8})
R=7.86
CENTER=.57
Y=-3.31
Z=1.739

def radius(x):
    p=x/R
    return 3.08*sqrt(max(0.,1-p*p))*(1.+.197*p)

def envelope():
    # Slightly fuller nose than tail. The seam bands are shared by
    # all three meshes to prevent the livery jumping at the transitions.
    samples=[15,28,46][lod]
    sides=[16,32,96][lod]
    cuts={-R,R}
    cuts.update(R*sin(pi*(j/samples-.5)) for j in range(1,samples))
    for s in [-1.,1.]:
        band=CENTER+s*3.433
        trim=CENTER+s*3.76
        cuts={v for v in cuts if abs(v-band)>.105 and abs(v-trim)>.105}
        cuts.update((band,trim))
    last=None
    for x in sorted(cuts):
        r=radius(x)
        ring=[]
        if not r:ring=[v3((x,0,0))]*sides
        else:
            for j in range(sides):
                a=tau*j/sides
                # Twenty-four lightly scalloped gores, with a shallow seam.
                p=r*(1.-(.00485 if j%4==0 and lod==2 else 0.))
                ring.append(v3((x,p*cos(a),p*sin(a))))
        if last:
            d=abs((before+x)*.5-CENTER)
            dye=CLOTH if d<3.433 else TAPE if d<3.76 else FABRIC
            for i in range(sides):
                vertices=list(dict.fromkeys((last[i-1],last[i],ring[i],ring[i-1])))
                kit.mesh.faces.new(vertices).material_index=tint(dye)
        last=ring
        before=x
    kit.lathe([(7.812,0,''),(7.812,.418,NAVY),(7.863,.298,CREAM),(7.879,.182,STEEL),
               (7.993,.117,NICKEL),(8.047,0,STROBE)],[8,12,24][lod])
    if not lod:return
    kit.lathe([(-7.982,0,''),(-7.938,.129,STROBE),(-7.885,.147,STEEL),
               (-7.737,.452,CREAM),(-7.711,0,NAVY)],14)
    if lod==2:
        for i in range(12):
            a=tau*i/12
            y,z=cos(a),sin(a)
            post((7.849,.31*y,.31*z),(7.867,.317*y,.317*z),.014,SLATE)
        for x in [-3.86,4.61]:
            cylinder(x,radius(x),0,[(-.131,0,''),(-.072,.228,NAVY),(.043,.147,NAVY),
                      (.072,.109,STEEL),(.111,.089,RED),(.127,0,RED)],16)

def fins():
    for j in range(4):
        sign=1 if j<2 else -1
        vertical=j%2==0
        def coord(x,h,w):
            return (x,sign*h,w) if vertical else (x,w,sign*h)
        rings=[]
        # Tapered aerofoil, a separate trailing rudder and a curved tip.
        sections=[(.8,-7.61,-4.26,.134,NAVY),(1.81,-7.83,-5.19,.119,CORAL),
                  (2.398,-7.974,-5.8,.097,CORAL),(2.509,-8.,-5.935,.094,CREAM),
                  (2.826,-8.079,-6.23,.085,GOLD),(3.423,-8.224,-6.827,.06,NAVY),
                  (3.536,-8.242,-7.012,.051,NAVY),(3.583,-8.149,-7.208,.038,CREAM)]
        if lod==0:sections=[sections[i] for i in (0,2,4,7)]
        outline=[(.0,0),(.035,.32),(.398,.86),(.771,1.),(.921,.72),(.994,.27),(1.,0),
                 (.994,-.27),(.921,-.72),(.771,-1.),(.398,-.86),(.035,-.32)]
        if lod<2:outline=[outline[i] for i in (0,3,6,9)]
        for h,a,b,d,color in sections:
            ring=[v3(coord(a+(b-a)*x,h,d*w)) for x,w in outline]
            if rings:
                for n in range(len(ring)):
                    kit.mesh.faces.new((rings[-1][n-1],rings[-1][n],ring[n],ring[n-1])).material_index=tint(color)
            rings.append(ring)
        for ring in [rings[0],rings[-1]]:kit.mesh.faces.new(ring).material_index=tint(NAVY)
        if not lod:continue
        lamp=STROBE if vertical else GREEN if sign>0 else RED
        post(coord(-8.062,3.568,0),coord(-7.663,3.568,0),.053,lamp,8)
        if lod==2:
            for side in [-1.,1.]:
                post(coord(-6.937,1.291,.086*side),coord(-7.839,3.459,.049*side),.019,INK,6)
                post(coord(-6.17,1.732,.12*side),coord(-6.87,1.548,.042*side),.029,NICKEL,6)
                post(coord(-6.86,1.56,.049*side),coord(-5.496,1.148,.685*side),.014,SLATE,6)

def cabin():
    # Pressurised shell. Increasing X goes towards the raked windscreen.
    sections=[(-2.63,-3.094,-2.669,.108),(-2.128,-3.66,-2.674,.624),
               (-1.596,-3.91,-2.68,.833),(1.663,-3.91,-2.68,.833),
               (2.246,-3.84,-2.857,.731),(2.695,-3.68,-3.273,.539),
               (2.79,-3.556,-3.428,.335)]
    rings=[]
    paints=[NAVY,NAVY,CREAM,CORAL,GLASS,CREAM,NAVY,NAVY,CREAM,GLASS,CORAL,CREAM,NAVY]
    for x,b,t,d in sections:
        ring=[]
        for f,w in [(0,-.72),(0,.72),(.094,.981),(.279,1.),(.373,1.),(.809,.958),
                    (.922,.901),(1.,0),(.922,-.901),(.809,-.958),(.373,-1.),(.279,-1.),(.094,-.981)]:
            ring.append(v3((x,b+(t-b)*f,d*w)))
        if rings:
            for i in range(len(ring)):
                kit.mesh.faces.new((rings[-1][i-1],rings[-1][i],ring[i],ring[i-1])).material_index=tint(paints[i-1])
        rings.append(ring)
    for ring in (rings[0],rings[-1]):kit.mesh.faces.new(ring).material_index=tint(CREAM)
    for s in [-1.,1.]:
        for x in [-1.572,-.837,-.109,.62,1.591]:
            post((x,-3.506,s*.835),(x-.043,-2.897,s*.797),.046,CREAM,6 if lod else 4)
        if not lod:continue
        post((-1.639,-2.968,.812*s),(1.72,-2.968,.812*s),.032,NAVY,8)
        post((-1.624,-3.447,.836*s),(1.711,-3.447,.836*s),.025,INK,8)
        post((1.59,-3.51,.835*s),(2.501,-3.391,.653*s),.043,CREAM)
        post((2.32,-3.477,.721*s),(2.024,-2.972,.756*s),.035,CREAM)
        post((-1.618,-3.518,.838*s),(1.637,-3.518,.838*s),.028,STRIP)
        post((-1.643,-3.691,.853*s),(1.65,-3.691,.853*s),.032,STEEL)
        if lod==1:continue
        for x in [-1.538,-.798,-.062,.666,1.536]:
            box((x,-3.685,s*.829),(.018,.386,.017),INK)
        for x in [-1.572,-.837,-.109,.62,1.591]:
            for shift in (-.049,.049):
                post((x+shift,-3.443,.836*s),(x+shift-.033,-2.967,.811*s),.011,INK,6)
            for y in (-3.421,-3.024):
                box((x-.038*(y+3.44)*2.2,y,s*(.883-(y+3.44)*.065)),(.017,.017,.009),NICKEL,.003)
        for x in [-1.393,.794]:
            box((x,-3.589,s*.854),(.118,.032,.042),NICKEL,.011)
        for x in [-1.233,1.281]:
            post((x,-3.75,.69*s),(x-.152,-4.009,.551*s),.028,SLATE)
            post((x-.153,-4.009,.551*s),(x-.379,-3.865,.471*s),.02,NICKEL)
        post((-1.802,-4.013,.551*s),(1.519,-4.013,.551*s),.039,STEEL)
        post((1.519,-4.013,.551*s),(1.769,-3.852,.551*s),.039,STEEL)
        box((-.4,-3.919,s*.356),(1.988,.047,.19),STEEL,.011)
        for j in range(8):box((-.997+.11*j,-3.947,s*.357),(.053,.019,.14),INK)
        for x in [-2.18,-1.852,1.816,2.087]:
            post((x*.795,-3.135,.709*s),(x,-1.828,sqrt((radius(x)-.039)**2-1.828**2)*s),.018,SLATE)
    if lod:
        box((2.729,-3.452,0),(.137,.146,.542),NAVY,.043)
        for z in (-.109,.109):kit.lathe([(.0,.063,''),(.07,.073,NICKEL),(.096,0,STROBE)],10,(2.747,-3.43,z))
        cylinder(.936,-3.9,0,[(-.231,0,''),(-.223,.096,GLASS),(-.103,.152,GLASS),(-.052,.172,STEEL),(.031,.092,CREAM)],12)

def jets():
    for s in [-1,1]:
        center=(-1.275,Y,Z*s)
        # Twin shrouds, engine core, stators and a pair of counter-rotating
        # five-blade propellers. Blades are clipped short of the shroud.
        n=[9,16,32][lod]
        shape=[(-.242,.643,''),(-.252,.695,NAVY),(-.204,.699,CREAM),(.124,.699,CORAL),
               (.218,.677,CREAM),(.254,.638,NICKEL),(.215,.608,SLATE),(-.251,.608,INK),(-.242,.643,STEEL)]
        if not lod:shape=[shape[i] for i in (0,2,4,6,7,8)]
        kit.lathe(shape,n,center)
        post((-1.275,Y,.77*s),(-1.275,Y,1.084*s),.089,STEEL,[4,6,9][lod])
        if lod==0:continue
        post((-.449,-3.657,.771*s),(-1.143,Y-.305,1.147*s),.043,SLATE)
        post((-1.545,-2.467,1.154*s),(-1.275,Y+.603,1.68*s),.064,NAVY)
        kit.lathe([(-.397,0,''),(-.226,.113,NAVY),(.108,.151,STEEL),(.251,.158,CREAM),
                   (.333,.078,CORAL),(.356,0,NICKEL)],n,center)
        for j in range(5):
            a=j*tau/5
            post((-1.146,Y,Z*s),(-1.146,Y+.639*cos(a),Z*s+.639*sin(a)),.016,STEEL,5)
            prev=None
            for r,twist,chord,depth in [(.102,0,.052,.058),(.292,.092,.085,.032),
                                        (.522,.252,.062,.022),(.588,.303,.047,.018)]:
                ca=cos(a+twist*s)
                sa=sin(a+twist*s)
                ring=[v3((-1.419+u*depth,Y+r*ca-u*chord*sa,Z*s+r*sa+u*chord*ca)) for u in (-1.,1.)]
                if prev:
                    # The engine shader lights either side of the airfoil.
                    face=kit.mesh.faces.new((prev[0],prev[1],ring[1],ring[0]))
                    face.material_index=tint(WARNING if r>.55 else ROTOR)
                prev=ring
        if lod<2:continue
        for j in range(16):
            a=tau*j/16
            y=Y+.661*cos(a)
            z=Z*s+.661*sin(a)
            post((-1.528,y,z),(-1.538,y,z),.0117,NICKEL,6)
        post((-1.367,Y,Z*s+s*.698),(-1.133,Y,Z*s+s*.698),.033,GREEN if s>0 else RED,8)

def smooth():
    mesh=kit.mesh
    bmesh.ops.recalc_face_normals(mesh,faces=list(mesh.faces))
    mesh.normal_update()
    surface={tint(v) for v in (CLOTH,TAPE,FABRIC)}
    for face in mesh.faces:face.smooth=len(face.verts)<=4
    for edge in mesh.edges:
        sides=edge.link_faces
        edge.smooth=(len(sides)==2 and edge.calc_face_angle(1.22)<.773 and
                     (sides[0].material_index==sides[1].material_index or
                      all(f.material_index in surface for f in sides)))

def artwork(obj):
    # Provide the source artist with the print in material preview too.
    data=obj.data
    layer=data.uv_layers.new(name='Call sign')
    for poly in data.polygons:
        if data.materials[poly.material_index]!=kit.colors[CLOTH]:continue
        side=1 if poly.center.y<0 else -1
        for j in poly.loop_indices:
            x,y,z=data.vertices[data.loops[j].vertex_index].co
            layer.data[j].uv=(.5+side*(x-CENTER)/8.,.5+atan2(z,abs(y))*3.05/4.)
    data.update()

for lod in range(3):
    site.detail=lod
    begin()
    envelope()
    fins()
    cabin()
    jets()
    smooth()
    obj=site.emit('Airship',(0,0,0))
    for tag in ['storeys','bays','roof_profile']:del obj[tag]
    artwork(obj)
    obj['service']='97.3 The Draft'
    obj['propeller_y']=Y
    obj['propeller_z']=Z

m=kit.colors[CLOTH]
m.use_nodes=True
graph=m.node_tree
shader=graph.nodes.get("Principled BSDF")
image=graph.nodes.new('ShaderNodeTexImage')
image.image=bpy.data.images.load(str(out/'frequency.png'))
image.image.pack()
image.extension='CLIP'
image.location=(-735,400)
mix=graph.nodes.new('ShaderNodeMixRGB')
mix.location=(-401,308)
mix.inputs[1].default_value=m.diffuse_color
mix.inputs[2].default_value=(1.,.859,.65,1.)
graph.links.new(image.outputs[1],mix.inputs[0])
graph.links.new(mix.outputs[0],shader.inputs['Base Color'])
bpy.context.scene.unit_settings.system='METRIC'
file=out/'Broadcast Airship.blend'
bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False)
assert sum(o.type=='MESH' for o in bpy.data.objects)==3
assert bpy.data.objects['Airship2'].data.uv_layers.get('Call sign')
assert bpy.data.images['frequency.png'].packed_file
print("PASS broadcast airship")
