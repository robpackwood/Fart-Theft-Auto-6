"""Bake raised details from high-poly Blender meshes onto a flat receiver.

The red and green channels hold signed slopes in the local plane. Blue
holds the actual height, used for parallax, grime masks and distant shading.
"""
import math
import sys
from pathlib import Path

import bpy
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
TILES = ROOT/'.build-tools'/'detail'/'tiles'
TILES.mkdir(exist_ok=True,parents=True)
TAU = math.tau


def setup():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 4
    scene.cycles.seed = 218
    scene.render.threads_mode = 'FIXED'
    scene.render.threads = 8
    scene.render.bake.margin = 0


def mesh(name, points, faces):
    data = bpy.data.meshes.new(name)
    data.from_pydata(points,[],faces)
    data.update()
    obj = bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(obj)
    return obj


def plane(z):
    return mesh('Backing',[(-1.05,-1.05,z),(1.05,-1.05,z),(1.05,1.05,z),(-1.05,1.05,z)],[(0,1,2,3)])


def relief(name, height, size):
    scene = bpy.context.scene
    src = bpy.data.materials.new('World normal XY • height')
    src.use_nodes = True
    tree = src.node_tree
    nodes,link = tree.nodes,tree.links.new
    nodes.clear()
    def node(kind,x,y):
        n=nodes.new('ShaderNode'+kind)
        n.location=(x,y)
        return n
    info = node('NewGeometry',-1040,0)
    direction = node('SeparateXYZ',-786,0)
    position = node('SeparateXYZ',-786,-211)
    link(info.outputs['Normal'],direction.inputs[0])
    link(info.outputs['Position'],position.inputs[0])
    output = node('CombineXYZ',-263,0)
    for axis in range(3):
        scale = node('Math',-525,-231*axis)
        scale.operation='MULTIPLY_ADD'
        if axis==2:
            link(position.outputs[2],scale.inputs[0])
            scale.inputs[1].default_value=1./height
            scale.inputs[2].default_value=0.
        else:
            link(direction.outputs[axis],scale.inputs[0])
            scale.inputs[1].default_value=.5
            scale.inputs[2].default_value=.5
        link(scale.outputs[0],output.inputs[axis])
    emit = node('Emission',0,0)
    link(output.outputs[0],emit.inputs[0])
    link(emit.outputs[0],node('OutputMaterial',250,0).inputs[0])
    for obj in list(scene.objects):
        obj.select_set(True)
        obj.data.materials.clear()
        obj.data.materials.append(src)
    bpy.ops.mesh.primitive_plane_add()
    low = bpy.context.object
    low.name='Receiver'
    target = bpy.data.materials.new(name)
    target.use_nodes = True
    low.data.materials.append(target)
    img = bpy.data.images.new(name,size,size,float_buffer=True,alpha=False,is_data=True)
    tex = target.node_tree.nodes.new('ShaderNodeTexImage')
    tex.image=img
    target.node_tree.nodes.active=tex
    for obj in scene.objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active=low
    bpy.ops.object.bake(type='EMIT',use_selected_to_active=True,cage_extrusion=.18,
                        max_ray_distance=.24,margin=0,use_clear=True)
    values = np.empty((size,size,4),dtype='<f4')
    img.pixels.foreach_get(values.ravel())
    data = values[::-1,:,:3]
    assert np.isfinite(data).all() and (data.std((0,1))>.009).all()
    assert np.mean(np.max(data,axis=2)<.001)<.001, 'missed projection'
    np.rint(np.clip(data,0.,1.)*255).astype('u1').tofile(TILES/(name+'.rgb'))
    print(name,size,'mean',data.mean((0,1)),'std',data.std((0,1)),flush=True)
    img.pack()
    low.hide_render=True
    low.hide_set(True)
    bpy.ops.wm.save_as_mainfile(filepath=str(TILES/(name+'.blend')),compress=True)


def sidewall():
    plane(.001)
    # Moulded letters on a spinning tyre. Place individual glyphs on an
    # arc. Bevel the edges so a moving light travels across each letter.
    for word,offset,spacing,scale in [('GAS CITY',0.,.132,.153),('RADIAL',math.pi,.124,.135),
                                       ('GT',math.pi/2,.121,.136),('GT',-math.pi/2,.121,.136)]:
        for i,glyph in enumerate(word):
            if glyph==' ':continue
            angle = offset+(i-.5*(len(word)-1))*spacing
            curve = bpy.data.curves.new(glyph,'FONT')
            curve.body = glyph
            curve.align_x = 'CENTER'
            curve.align_y = 'CENTER'
            curve.size = scale
            curve.extrude = .0045
            curve.bevel_depth = .0035
            curve.bevel_resolution = 3
            curve.offset = .0017
            obj = bpy.data.objects.new(word+' '+glyph,curve)
            bpy.context.collection.objects.link(obj)
            obj.rotation_euler.z = -angle
            obj.location=(.806*math.sin(angle),.806*math.cos(angle),.0045)
            obj.select_set(True)
            bpy.context.view_layer.objects.active=obj
    bpy.ops.object.convert(target='MESH')
    for r in [.697,.716,.888,.931]:
        bpy.ops.mesh.primitive_torus_add(major_radius=r,minor_radius=.006,
            major_segments=384,minor_segments=10,location=(0.,0.,.001))
    for i in range(120):
        angle = i*TAU/120
        if abs(math.sin(angle))<.532 or abs(math.cos(angle))<.168:continue
        bpy.ops.mesh.primitive_cube_add(size=1.,location=(.803*math.sin(angle),.803*math.cos(angle),.003))
        lug=bpy.context.object
        lug.scale=(.018,.088+.016*(i%2),.008)
        bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
        lug.rotation_euler.z=-angle+.39
        bevel=lug.modifiers.new('Rolled rib','BEVEL')
        bevel.width=.0035
        bevel.segments=3
    relief('sidewall',.014,1024)


def lenticular():
    # A diamond reflector array with bevels on the shoulders and a rounded
    # centre. All four boundary rows repeat perfectly in UV.
    plane(.001)
    pts,faces=[],[]
    for y in range(-1,10):
        for x in range(-1,9):
            cx=-1.+(x+.5*(y%2))*.25
            cy=-1.+y*.25
            for j,(r,z) in enumerate([(.124,.001),(.111,.014),(.075,.028),(.032,.036),(.001,.038)]):
                start=len(pts)
                for k in range(12):
                    a=TAU*k/12
                    pts.append((cx+r*math.cos(a),cy+r*math.sin(a),z))
                    if j:
                        a,b=start+k,start+(k+1)%12
                        faces.append((a-12,b-12,b,a))
                if j==4:faces.append(tuple(range(start,start+12)))
    mesh('Catadioptric lens array',pts,faces)
    relief('lenticular',.039,512)


def vented():
    # Recessed perforations in the centre of each seat insert. Build a
    # square around each hole to project a continuous rolled leather lip.
    pts,faces=[],[]
    for y in range(12):
        for x in range(12):
            cx=-1.+(x+.5)/6
            cy=-1.+(y+.5)/6
            for j,(r,z) in enumerate([(1./12,.023),(.045,.023),(.029,.024),(.022,.021),(.018,.011),(.015,.001)]):
                start=len(pts)
                for k in range(16):
                    a=TAU*k/16
                    u,v=math.cos(a),math.sin(a)
                    size=r/max(abs(u),abs(v)) if j==0 else r
                    pts.append((cx+size*u,cy+size*v,z))
                    if j:
                        a,b=start+k,start+(k+1)%16
                        faces.append((a-16,b-16,b,a))
                if j==5:faces.append(tuple(range(start,start+16)))
    mesh('Turned edges',pts,faces)
    relief('vented',.025,512)


def scatter_tile(name, count, sprigs):
    """Model entire sprigs and chips. Carry crossing geometry onto both sides."""
    rng = np.random.default_rng(823 if sprigs else 864)
    pts,faces=[],[]
    plane(.002)
    for _ in range(count):
        x,y=rng.uniform(-1.,1.,2)
        angle=rng.uniform(-math.pi,math.pi)
        dx,dy=math.cos(angle),math.sin(angle)
        width=rng.uniform(.003,.012) if sprigs else rng.uniform(.008,.037)
        length=rng.uniform(.068,.198) if sprigs else rng.uniform(.021,.142)
        twist=rng.uniform(-.036,.036)
        lift=rng.uniform(.015,.087)
        if sprigs:
            # V-fold, taper and curl over a four-section blade.
            profile=[(.0,.63,.05),(.26,1.,.53),(.59,.73,.91),(.81,.39,1.),(1.,.013,.76)]
        else:
            profile=[(-.48,.62,.51),(-.33,1.,.87),(.29,.86,1.),(.51,.37,.63)]
        rows=[]
        for t,s,h in profile:
            row=[]
            for lane in (-1.,.0,1.):
                a=t*length
                if not sprigs:a+=rng.uniform(-.0025,.0025)
                b=lane*width*s+twist*t*t
                z=.003+lift*h+width*(.87 if lane==0 else .0)*s
                row.append((x+dx*a-dy*b,y+dy*a+dx*b,z))
            rows.extend(row)
        xmin,ymin,_=np.min(rows,axis=0)
        xmax,ymax,_=np.max(rows,axis=0)
        for u in ([0.,2.] if xmin< -1. else [0.,-2.] if xmax>1. else [0.]):
            for v in ([0.,2.] if ymin< -1. else [0.,-2.] if ymax>1. else [0.]):
                start=len(pts)
                pts.extend((a+u,b+v,z) for a,b,z in rows)
                for j in range(len(profile)-1):
                    for k in (0,1):
                        a=start+j*3+k
                        faces.append((a,a+3,a+4,a+1))
    mesh(name+' • Foreground and seam copies',pts,faces)
    relief(name,.112,1024)


def cutgrass():
    scatter_tile('cutgrass',10900,True)


def woodchips():
    scatter_tile('woodchips',3850,False)


def leaf_ribs():
    """The same central vascular structure can dress leaves and flower petals."""
    plane(.001)
    pts,faces=[],[]
    def vein(x0,y0,x1,y1,width,height,bow):
        for i in range(17):
            t=i/16.
            bend=math.sin(math.pi*t)
            dx=x1-x0
            dy=y1-y0+bow*math.pi*math.cos(math.pi*t)
            length=math.hypot(dx,dy)
            for j in range(7):
                a=(j/6.-.5)*math.pi
                r=math.sin(a)*width*(1.-.86*t)
                x=x0+(x1-x0)*t-dy*r/length
                y=y0+(y1-y0)*t+bow*bend+dx*r/length
                pts.append((x,y,.0016+height*math.cos(a)*(1.-.85*t)))
                v=len(pts)-1
                if i and j:faces.append((v-8,v-1,v,v-7))
    vein(0.,-1.1,0.,1.07,.051,.054,.0)
    for side in [-1.,1.]:
        for j in range(14):
            y=-1.16+j*.149+side*.014
            vein(0.,y,side*1.08,y+.41,.018,.024,-.065)
            for k in range(1,5):
                x=k*.193
                base=y+x*.38-.065*math.sin(math.pi*x/1.08)
                vein(side*x,base,side*(x+.194),base+.225,.008,.011,.012)
    mesh('Midrib, lateral and minor veins',pts,faces)
    relief('leaf_ribs',.058,512)


def scallops():
    """Corrugated shells in current-shaped sand. All lengths in metres."""
    pts,faces=[],[]
    n=256
    for j in range(n+1):
        y=j/n
        for i in range(n+1):
            x=i/n
            phase=TAU*(y*11+x)+1.27*math.sin(x*TAU+math.sin(y*2*TAU))+.32*math.sin((x*4-y)*TAU)
            z=.012+.006*math.cos(phase)+.002*math.sin(phase*2)
            a=len(pts)
            pts.append((2*x-1,2*y-1,z))
            if i*j:faces.append((a-n-2,a-n-1,a,a-1))
    bed=mesh('Asymmetric sand ripples',pts,faces)
    for poly in bed.data.polygons:poly.use_smooth=True
    rng=np.random.default_rng(1728)
    pts,faces=[],[]
    for _ in range(680):
        x,y=rng.uniform(-1.,1.,2)
        length=rng.uniform(.011,.066)
        burial=rng.uniform(.001,.015)
        spin=rng.uniform(-math.pi,math.pi)
        flutes=rng.integers(5,9)
        for u in ([0.,2.] if x< -.92 else [0.,-2.] if x>.92 else [0.]):
            for v in ([0.,2.] if y< -.92 else [0.,-2.] if y>.92 else [0.]):
                for j in range(8):
                    t=(j+.1)/7.1
                    for i in range(29):
                        angle=(i-14)/14.
                        ripple=math.cos(angle*math.pi*flutes)
                        radius=t*length*(1.-.38*angle**2+.034*ripple)
                        z=burial+length*(.37*math.sin(t*2.7)*(1.-angle**2)+.046*t*ripple)
                        a=len(pts)
                        pts.append((x+u+radius*math.cos(spin+angle),y+v+radius*math.sin(spin+angle),z))
                        if i*j:faces.append((a-30,a-1,a,a-29))
    mesh('Shell banks',pts,faces)
    relief('scallops',.048,1024)


def crimped():
    """Weave wires over and under each other on the metro air intakes."""
    plane(.001)
    pts,faces=[],[]
    spacing=2./12
    for axis in (0,1):
        for row in range(-1,13):
            for i in range(-2,243):
                x=i/120.
                y=spacing*(row+.5)
                phase=math.pi*(x/spacing+row-.5+axis)
                amp=.019*math.cos(phase)
                slope=-.019*math.sin(phase)*math.pi/spacing
                for k in range(12):
                    theta=TAU*k/12
                    h=.0168*math.cos(theta)/math.sqrt(1.+slope**2)
                    a,b=x-h*slope-1.,y+.0168*math.sin(theta)-1.
                    j=len(pts)
                    pts.append((b if axis else a,a if axis else b,.043+amp+h))
                    if i>-2:
                        nxt=j+1 if k!=11 else j-11
                        face=(j-12,j,nxt,nxt-12)
                        faces.append(face[::-1] if axis else face)
    screen=mesh('Paired steel wires',pts,faces)
    for poly in screen.data.polygons:poly.use_smooth=True
    relief('crimped',.085,512)


def wire_rope():
    """Six linked helical wires per group, projected on a periodic patch."""
    plane(.002)
    pts,faces=[],[]
    for strand in range(-3,11):
        for wire in range(6):
            for i in range(-1,162):
                t=i/160.
                phase=TAU*(3*t+wire/6.)
                x=(strand+.5+t)*.25-1.+.071*math.sin(phase)
                y=2.*t-1.
                z=.072+.052*math.cos(phase)
                for k in range(10):
                    a=TAU*k/10.
                    j=len(pts)
                    pts.append((x+.038*math.sin(a),y,z+.034*math.cos(a)))
                    if i>=0:
                        nxt=j+1 if k!=9 else j-9
                        faces.append((j-10,nxt-10,nxt,j))
    rope=mesh('Tension cable',pts,faces)
    for poly in rope.data.polygons:poly.use_smooth=True
    relief('wire_rope',.164,512)


def diode_array():
    # Truncated domes over a hexagonal array of individual silver cups.
    # The base is opaque, so even the gap between LEDs is a clean hit.
    plane(.002)
    points, faces = [], []
    for row in range(-9,10):
        for col in range(-9,10):
            x,y=(col+.5*(row%2))*.103,row*.0892
            if math.hypot(x,y)>.833:continue
            start=len(points)
            n=20
            for i,(rad,height) in enumerate([(.049,.003),(.045,.014),(.041,.015),(.035,.009),
                                             (.029,.013),(.022,.029),(.011,.036),(.002,.037)]):
                for j in range(n):
                    angle=j*TAU/n
                    points.append((x+rad*math.cos(angle),y+rad*math.sin(angle),height))
                    if i:
                        a=start+(i-1)*n+j
                        b=start+(i-1)*n+(j+1)%n
                        faces.append((a,b,b+n,a+n))
            faces.append(tuple(range(len(points)-n,len(points))))
    cups=mesh('Optical cells',points,faces)
    for poly in cups.data.polygons:poly.use_smooth=True
    for radius in [.863,.88,.907,.929,.966]:
        bpy.ops.mesh.primitive_torus_add(major_radius=radius,minor_radius=.008,
            major_segments=256,minor_segments=8,location=(0.,0.,.006))
    relief('diode_array',.038,512)


def lockstitch():
    # Three twisted plies bend through the same needle holes. Bake four
    # complete stitches, with the needle entry visible between the knots.
    plane(.002)
    points,faces=[],[]
    for stitch in range(4):
        x=-1.+.5*stitch
        for strand in range(3):
            start=len(points)
            samples=96
            for i in range(samples+1):
                u=i/samples
                twist=TAU*(3.*u+strand/3.)
                curve=max(0., math.sin(u*math.pi))
                h=.071*(1.-(1.-curve)**4)-.008
                for j in range(12):
                    angle=j*TAU/12.
                    points.append((x+.5*u, .069*math.cos(twist)+.075*math.cos(angle),
                                   h+.018*math.sin(twist)+.022*math.sin(angle)))
                    if i:
                        a=start+(i-1)*12+j
                        b=start+(i-1)*12+(j+1)%12
                        faces.append((a,b,b+12,a+12))
    thread=mesh('Twisted plies',points,faces)
    for p in thread.data.polygons:p.use_smooth=True
    relief('lockstitch',.11,512)


def emboss(name,x,y,w,d,h,angle=0.,bevel=.007):
    bpy.ops.mesh.primitive_cube_add(size=1.,location=(x,y,h*.5))
    obj=bpy.context.object
    obj.name=name
    obj.scale=(w,d,h)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    obj.rotation_euler.z=angle
    edge=obj.modifiers.new('Rolled edge','BEVEL')
    edge.width=bevel
    edge.segments=3
    return obj


def outsole():
    # Two repeating chevrons, siped pads and edge lugs per heel.
    plane(.009)
    for i in range(-2,4):
        for side in (-1,1):
            y=i*.5-.762
            for row in (-1,1):
                emboss('Chevron',side*.283,y+.238+row*.093,.575,.137,.091,side*.382,.031)
                emboss('Lug',side*.731,y+.301+row*.103,.304,.172,.101,-side*.211,.033)
                emboss('Rim',side*.955,y+.308+row*.113,.09,.171,.077,0.,.021)
    relief('outsole',.103,512)


def timepiece():
    # Machined minute rail, faceted indices, numerals and a sunburst dial.
    # The live hour, minute and second hands remain independent of the face.
    plane(.006)
    for i in range(60):
        t=i*TAU/60
        x,y=math.sin(t),math.cos(t)
        emboss('Minute',.935*x,.935*y,.014,.058,.029,-t,.005)
        if i%5:continue
        h=.063 if i%15 else .094
        emboss('Baton',.784*x,.784*y,.048,.167,h,-t,.011)
        if i%15:continue
        label=str(i//5 or 12)
        curve=bpy.data.curves.new(label,'FONT')
        curve.body=label
        curve.align_x=curve.align_y='CENTER'
        curve.size=.247
        curve.extrude=.017
        curve.bevel_depth=.0046
        curve.bevel_resolution=2
        obj=bpy.data.objects.new(label,curve)
        bpy.context.collection.objects.link(obj)
        obj.location=(.551*x,.548*y,.038)
        bpy.context.view_layer.objects.active=obj
        obj.select_set(True)
        bpy.ops.object.convert(target='MESH')
    for rad in (.973,.987,.651,.336,.322,.301,.086):
        bpy.ops.mesh.primitive_torus_add(major_radius=rad,minor_radius=.008,
            major_segments=256,minor_segments=8,location=(0.,0.,.017))
    relief('timepiece',.094,512)


def capillary_wave():
    # Sample the same expanding impact at 36 instants. The outer ring
    # travels faster than the trailing waves. A short crown with uneven
    # lobes collapses into the rising centre of the drop.
    count=103
    yy,xx=np.mgrid[1:-1:complex(count),-1:1:complex(count)]
    grid=np.arange(count*count).reshape(count,count)[:-1,:-1].ravel()
    triangles=np.stack([grid,grid+count,grid+count+1,grid+1],axis=1)
    blocks=[]
    a=np.arctan2(yy,xx)
    r=np.hypot(xx,yy)
    def pulse(t,width):
        return np.exp(-np.square(t/width))
    for k in range(36):
        t=k/35
        radius=r+.009*np.sin(8*a+7*t)*np.clip(r/.18,0.,1.)
        front=radius-(.046+t*.801)
        lip=.059+.252*t
        crown=pulse(radius-lip,.036)*pulse(t-.092,.129)
        curvature=.73+.22*np.cos(9.*a+3*t)+.16*np.sin(14.*a-2.3*t)
        jet=.0128*pulse(t-.184,.058)-.0121*pulse(t-.052,.066)
        mound=.0067*pulse(front,.041)-.0049*pulse(front+.061,.038)
        inner=radius-.512*t
        reverse=pulse(inner,.032)-.82*pulse(inner+.052,.033)
        flow=.019*crown*curvature+jet*pulse(r,.055)+mound*(1.-.51*t)+.0037*reverse
        fade=np.clip(9.*t,0.,1.)*np.clip(5.*(1.-t),0.,1.)*np.clip(16.*(.936-r),0.,1.)
        h=.032+fade*flow
        u=(xx+2*(k%6)-5)/6
        v=(yy-2*(k//6)+5)/6
        blocks.append(np.stack([u,v,h],axis=-1).reshape(-1,3))
    points=np.concatenate(blocks)
    faces=np.concatenate([triangles+k*count*count for k in range(len(blocks))])
    water=mesh('36 phases of one rain impact',points.tolist(),faces.tolist())
    water.data.polygons.foreach_set('use_smooth',np.ones(len(faces),bool))
    relief('capillary_wave',.064,1024)


def beads():
    # A patch of water on wax. Reject close neighbours, include the
    # opposite copies of drops crossing a tile edge and vary contact angle.
    plane(.0001)
    rnd=np.random.default_rng(2035)
    centres=[]
    points,faces=[],[]
    for size in [.047,.023,.011,.005]:
        for i in range(int(6./size)):
            radius=size*rnd.uniform(.68,1.25)
            x,y=rnd.uniform(-1.,1.,2)
            if any(((x-a+1.)%2.-1.)**2+((y-b+1.)%2.-1.)**2<(r+radius*1.102)**2 for a,b,r in centres):
                continue
            centres.append((x,y,radius))
            h=radius*rnd.uniform(.26,.577)
            squish=rnd.uniform(.73,1.117)
            for dx in [-2,0,2]:
                if abs(x+dx)>1.+radius:continue
                for dy in [-2,0,2]:
                    if abs(y+dy)>1.+2*radius:continue
                    start=len(points)
                    steps=14 if radius<.02 else 24
                    for j in range(6):
                        s=j/5.
                        for i in range(steps):
                            angle=TAU*i/steps
                            r0=radius*(1.-.992*s)
                            points.append((x+dx+r0*math.cos(angle),y+dy+r0*math.sin(angle)*squish,
                                           .00011+h*(s*(2-s))**.8))
                            if j:
                                a=start+(j-1)*steps+i
                                b=start+(j-1)*steps+(i+1)%steps
                                faces.append((a,b,b+steps,a+steps))
                    faces.append(tuple(range(len(points)-steps,len(points))))
    drops=mesh('Surface tension',points,faces)
    for poly in drops.data.polygons:poly.use_smooth=True
    relief('beads',.034,1024)


if __name__=='__main__':
    jobs={'beads':beads,'capillary_wave':capillary_wave,
          'lockstitch':lockstitch,'outsole':outsole,'timepiece':timepiece,
          'diode_array':diode_array,
          'crimped':crimped,'wire_rope':wire_rope,
          'scallops':scallops,
          'cutgrass':cutgrass,'woodchips':woodchips,'leaf_ribs':leaf_ribs,
          'sidewall':sidewall,'lenticular':lenticular,'vented':vented}
    for job in sys.argv[1:] or jobs:
        setup()
        jobs[job]()
