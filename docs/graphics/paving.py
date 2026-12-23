"""Build the street surface masters, then project them with Blender Cycles.

Each orthographic plate is a separate mesh. Lighting, liquid, day and night
remain live. The linear renders store material information, never sun angles.
Run with the bpy Python environment from the repository root.
"""
from pathlib import Path
from math import sin, cos, tau, hypot, atan2

import bpy
import numpy as np
from scipy.spatial import Voronoi
from scipy.ndimage import gaussian_filter as blur

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / '.build-tools/graphics/paving'
OUT.mkdir(parents=True, exist_ok=True)
SIZE = 1536
rng = np.random.default_rng(7331)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.render.threads_mode = 'FIXED'
scene.render.threads = 8
scene.cycles.device = 'CPU'
scene.cycles.samples = 12
scene.cycles.max_bounces = 0
scene.cycles.use_denoising = False
scene.cycles.use_adaptive_sampling = False
scene.render.film_transparent = True
scene.render.resolution_percentage = 100
scene.render.resolution_x = scene.render.resolution_y = SIZE
scene.render.image_settings.file_format = 'OPEN_EXR'
scene.render.image_settings.color_depth = '32'
scene.view_settings.view_transform = 'Raw'
bpy.ops.object.camera_add(location=(0,0,2))
camera = scene.camera = bpy.context.object
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 1.
camera.data.clip_start = .01
camera.data.clip_end = 4.
camera.name = 'Linear material camera'

material = bpy.data.materials.new('Data • orthographic surface sample')
material.use_nodes = True
nodes = material.node_tree.nodes
links = material.node_tree.links
nodes.clear()
data = nodes.new('ShaderNodeAttribute')
data.attribute_name = 'Surface'
data.label = 'Vertex data in linear space'
data.location = (-360,0)
emit = nodes.new('ShaderNodeEmission')
output = nodes.new('ShaderNodeOutputMaterial')
output.location = (280,0)
links.new(data.outputs['Color'],emit.inputs[0])
links.new(emit.outputs[0],output.inputs['Surface'])


class Plate:
    def __init__(self,name):
        self.name = name
        self.verts = []
        self.faces = []
        self.colours = []

    def point(self,x,y,z,c):
        k = len(self.verts)
        self.verts.append((x-.5,y-.5,z))
        self.colours.append((*c,1.))
        return k

    def disc(self,x,y,r,z,c,n=7):
        self.faces.append(tuple(self.point(x+r*cos(tau*j/n),y+r*sin(tau*j/n),z,c) for j in range(n)))

    def join(self,a,b,loop=True):
        for i in range(0 if loop else 1,len(a)):
            self.faces.append((a[i-1],a[i],b[i],b[i-1]))

    def render(self,number):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.verts,[],self.faces)
        attr = mesh.color_attributes.new(name='Surface',type='FLOAT_COLOR',domain='POINT')
        attr.data.foreach_set('color',np.asarray(self.colours,dtype=np.float32).ravel())
        mesh.materials.append(material)
        mesh.update()
        obj = bpy.data.objects.new(self.name,mesh)
        scene.collection.objects.link(obj)
        obj.location.x = number*1.24
        camera.location.x = obj.location.x
        file = OUT/(self.name+'.exr')
        scene.render.filepath = str(file)
        bpy.ops.render.render(write_still=True)
        image = bpy.data.images.load(str(file),check_existing=False)
        pixels = np.empty(SIZE*SIZE*4,dtype=np.float32)
        image.pixels.foreach_get(pixels)
        bpy.data.images.remove(image)
        # A positive Y in the workshop becomes a positive V in lane space.
        raw = pixels.reshape(SIZE,SIZE,4)
        assert np.isfinite(raw).all() and raw[:,:,:3].max()>.3
        print('Plate',self.name,len(self.faces),'faces',raw.mean(axis=(0,1)),flush=True)
        return raw


def store(name,*layers):
    image = np.stack(layers,axis=-1)
    assert image.shape[:2] == (SIZE,SIZE) and np.isfinite(image).all()
    q = np.clip(np.rint(image*255),0,255).astype('u1')
    q.tofile(OUT/(name+'.bin'))
    print('Bake',name,'mean',q.mean((0,1)),'spread',q.std((0,1)),flush=True)


def stone():
    # Jitter the distribution twice, independent of the final mesh.
    # Neighbours just over a tile edge also own faces on this tile.
    field = Plate('Basalt and quartz')
    centres = rng.random((8300,2))
    near = []
    ids = []
    for x in (-1,0,1):
        for y in (-1,0,1):
            q = centres + [x,y]
            index = np.where(np.all((q>-.048)&(q<1.048),axis=1))[0]
            near.append(q[index])
            ids.extend(index)
    cells = Voronoi(np.concatenate(near))
    settings = rng.random((len(centres),8))
    for k,(x,y) in enumerate(cells.points):
        if x<-.023 or y<-.023 or x>1.023 or y>1.023:
            continue
        region = cells.regions[cells.point_region[k]]
        if -1 in region or len(region)<3:
            continue
        a,b,c,d,e,f,g,h = settings[ids[k]]
        # Vary the amount of exposed binder, chip brightness, depth and tilt.
        if h<.054:
            continue
        ring = cells.vertices[region]-(x,y)
        if np.linalg.det(ring[:2])<0:
            ring = ring[::-1]
        high = .219+.59*b
        radius = .728+.236*a
        light = .31+.28*e+.26*(g>.921)
        vec = (c-.5)*.9,(d-.5)*.9
        crest = field.point(x,y,.00287*high,(high,light,1.))
        last = None
        for size,up,tint,cover in ((radius,.075,.328,.173),(radius*.86,.69,.829,.819),
                                   (radius*(.36+.32*f),.96,1.,1.)):
            row = []
            for dx,dy in ring:
                change = np.clip((dx*vec[0]+dy*vec[1])*36.,-.163,.154)
                level = max(.021,high*up+change*up)
                row.append(field.point(x+dx*size,y+dy*size,level*.00287,
                                       (level,light*tint,cover)))
            if last:
                field.join(last,row)
            last = row
        for j in range(len(row)):
            field.faces.append((row[j-1],row[j],crest))
    rgb = field.render(0)
    level = blur(rgb[:,:,0],.65,mode='wrap')
    # 1.04 m sample. Clip steep discontinuities before packing slopes.
    dz = .00287*SIZE/1.04*.5
    dx = (np.roll(level,-1,axis=1)-np.roll(level,1,axis=1))*dz
    dy = (np.roll(level,-1,axis=0)-np.roll(level,1,axis=0))*dz
    length = np.sqrt(dx*dx+dy*dy+1.)
    hollow = np.clip(blur(level,6.,mode='wrap')-level,0.,.22)
    brightness = .348+.57*rgb[:,:,1]-.091*rgb[:,:,2]-.264*hollow
    store('stone',.5-.5*dx/length,.5+.5*dy/length,brightness,level)

def trace(a,b,rough=.119,minimum=.002):
    # Displace the midpoints in the local normal of each segment. Start
    # straight at a saw cut, branch and taper at a load-induced fracture.
    dx,dy = b[0]-a[0],b[1]-a[1]
    if hypot(dx,dy)<minimum:
        return [a,b]
    j = rng.uniform(-rough,rough)
    t = rng.uniform(.415,.585)
    mid = (a[0]+dx*t-dy*j,a[1]+dy*t+dx*j)
    return trace(a,mid,rough,minimum)[:-1]+trace(mid,b,rough,minimum)


def fracture(plate,start,end,width,order=0,tar=False):
    points = trace(start,end,.158 if order==0 else .132)
    count = len(points)-1
    last = None
    seed = rng.random()*tau
    for i,(x,y) in enumerate(points):
        before = points[max(0,i-1)]
        after = points[min(count,i+1)]
        turn = atan2(after[1]-before[1],after[0]-before[0])
        nx,ny = -sin(turn),cos(turn)
        t = i/count
        if order:
            taper = 1.-t**1.66
        else:
            taper = min(1.,t*12.,(1-t)*12.)
        scale = width*(.83+.21*sin(t*38.+seed)+rng.uniform(-.21,.23))*(.05+.95*taper)
        if tar:
            # Broad fluid repairs feather out as the squeegee lifts.
            span = .336+.764*(.5+.5*sin(t*5.+seed))**.486
            levels = [(-3.2*span,.0),(-2.9*span,.49),(-2.15*span,.75),
                      (-1.07,.27),(0.,1.),(.91,.24),(2.2*span,.82),(3.*span,.63),(3.19*span,0.)]
        else:
            levels = [(-1.81,.0),(-.67,.573),(-.21,1.),(.38,.8),(1.17,.17),(1.72,.0)]
        row = [plate.point(x+nx*scale*offset,y+ny*scale*offset,
                           .00031*signal+.00041*order,(signal*taper,0.,0.)) for offset,signal in levels]
        if last:
            plate.join(last,row,False)
        last = row
        if rng.random()<.127:
            r = scale*rng.uniform(.41,.91)
            v = scale*rng.uniform(-1.85,1.91)
            plate.disc(x+nx*v,y+ny*v,r,.00013,(.35*taper,0,0),5)
        if order<2 and i>4 and i<count-4 and rng.random()<min(.063,3.8/count):
            angle = turn+rng.choice((-1,1))*rng.uniform(.61,1.43)
            length = rng.uniform(.037,.188)*(.47 if order else 1.)
            target = (x+cos(angle)*length,y+sin(angle)*length)
            fracture(plate,(x,y),target,width*rng.uniform(.37,.74),order+1,tar and rng.random()<.26)


def damage():
    global rng
    rng = np.random.default_rng(2143)
    plate = Plate('Fault and secondary cracks')
    fracture(plate,(.083,.342),(.939,.708),.0039)
    fracture(plate,(.383,.472),(.329,.116),.00227)
    fracture(plate,(.519,.528),(.727,.224),.00215)
    cold = plate.render(1)[:,:,0]
    plate = Plate('Fatigue web')
    # Irregular patches of alligator cracking on the loaded shoulder.
    pts = rng.random((419,2))
    cells = Voronoi(pts)
    for a,b in cells.ridge_vertices:
        if min(a,b)<0:
            continue
        p,q = cells.vertices[a],cells.vertices[b]
        if not np.all((np.array([p,q])>.047)&(np.array([p,q])<.953)):
            continue
        x,y = (p+q)*.5
        bow = .068*sin(7.*y)+.054*sin(13.*y)
        main = hypot((x-.566-bow)*1.69,(y-.5)*.85)
        minor = hypot((x-.222)*1.5,y-.61)
        if main>.263 and minor>.131 or rng.random()<.113:
            continue
        rough = rng.uniform(.0013,.0034)
        fracture(plate,p,q,rough,2)
        if rng.random()<.22:
            plate.disc(x,y,.00223,.00002,(.27,0,0))
    web = plate.render(2)[:,:,0]
    plate = Plate('Opened joints')
    fracture(plate,(.417,.07),(.672,.921),.0049)
    fracture(plate,(.573,.676),(.193,.87),.0032)
    fracture(plate,(.483,.32),(.749,.157),.0024)
    longitudinal = plate.render(3)[:,:,0]
    plate = Plate('Bitumen seal')
    fracture(plate,(.186,.112),(.789,.791),.0067,tar=True)
    fracture(plate,(.417,.46),(.71,.127),.0044,tar=True)
    sealed = plate.render(4)[:,:,0]
    store('damage',cold,web,longitudinal,sealed)


def milling():
    global rng
    rng = np.random.default_rng(6028)
    plate = Plate('Milled repairs and oxidised edges')
    outlines = [
        [(-1,-.96),(.76,-.96),(.95,-.85),(.95,.8),(.64,.8),(.64,1.),(-1.,1.)],
        [(-.9,-.97),(.97,-.97),(.97,.97),(-.9,.97)],
        [(-.92,-.91),(.361,-.911),(.361,-.483),(.954,-.483),(.954,.911),
         (-.435,.911),(-.435,.652),(-.925,.652)],
        [(-.86,-.713),(-.144,-.713),(-.144,-.913),(.737,-.913),
         (.94,-.679),(.916,.762),(.49,.951),(-.782,.911),(-.929,.379)],
    ]
    for index,outline in enumerate(outlines):
        def uv(x,y):
            return .25+.5*(index%2)+x*.179,.25+.5*(index//2)+y*.179
        path = []
        for i,pt in enumerate(outline):
            path += trace(uv(*outline[i-1]),uv(*pt),.012+index*.004,.00186)[:-1]
        # The fill ends at a continuous ring of crumbled binder. Independent
        # bands represent the lip, tar, oxidised bed and loose grit.
        plane = []
        rings = [[] for n in range(7)]
        for i,(x,y) in enumerate(path):
            a,b = path[i-2],path[(i+2)%len(path)]
            angle = atan2(b[1]-a[1],b[0]-a[0])
            nx,ny = sin(angle),-cos(angle)
            fault = 1.+rng.uniform(-.273,.296)
            chipping = rng.uniform(.48,1.)
            plane.append(plate.point(x,y,.00006,(1,0,0)))
            levels = [(-.0063,.00013,(1.,0.,0.)),(-.003,.00041,(1.,.24,.05)),
                      (-.0011,.00173,(.88,1.,0.)),(.0018,.00138,(.211,.87,0.)),
                      (.003,.00064,(0.,.5,.46)),(.0051,.00021,(0.,.02,chipping)),
                      (.01,.00013,(0.,0.,0.))]
            for row,(offset,h,c) in zip(rings,levels):
                d = offset*fault
                row.append(plate.point(x+nx*d,y+ny*d,h,c))
            if rng.random()<.373:
                d = .006+rng.exponential(.0057)
                if d<.038:
                    plate.disc(x+nx*d,y+ny*d,rng.uniform(.00046,.00192),.00032,
                               (0,.193,chipping),6)
        plate.faces.append(tuple(plane))
        for a,b in zip(rings,rings[1:]):
            plate.join(a,b)
    frame = plate.render(5)
    cut = frame[:,:,0]
    mill = blur(cut,7.)-blur(cut,18.)
    store('patch',cut,frame[:,:,1],frame[:,:,2],np.clip(.5+mill*1.7,0.,1.))

def contact():
    global rng
    rng = np.random.default_rng(72485)
    plate = Plate('Four rubber contact strips')
    # Across 264 mm by 1056 mm of road, repeat at a whole number of
    # grooves. Keep two millimetres free around the capillary cuts.
    for slot,stage in enumerate([(5,18,.43),(4,14,.69),(6,19,.32),(5,15,.93)]):
        ribs,period,sweep = stage
        for lane in range(ribs):
            sign = -1 if lane*2<ribs-1 else 1
            border = lane==0 or lane==ribs-1
            shoulder = .094 if border else .063
            w = .208/ribs
            u0 = .25*slot+.021+lane*w+w*shoulder
            u1 = u0+w*(1.-2.*shoulder)
            weights = rng.uniform(.69,.98,period)
            for k in range(-2,period+2):
                pressure = weights[k%period]
                tread_length = .84 if border else .937
                bias = .17*(lane%3)+.13*slot
                steps = 2 if slot==2 else 4
                last = None
                for j in range(steps+1):
                    ratio = j/steps
                    x = u0+(u1-u0)*ratio
                    v0 = (k+bias+sign*sweep*(ratio*.86+ratio*ratio*.14))/period
                    depth = (.16 if j in (0,steps) else .26)/period
                    values = [(.0,.51),(.037,.93),(.391,.87),(.403,.18),(.44,.71),(.68,.95),(.954,.89),(1.,.48)]
                    row = []
                    for v,density in values:
                        edge = (.68 if j in (0,steps) else 1.)*density*pressure
                        row.append(plate.point(x,v0+v*tread_length/period,depth*edge,(edge,.0,.0)))
                    if last:
                        plate.join(last,row,False)
                    last=row
    tread = plate.render(6)[:,:,0]
    store('contact',tread)


if __name__=='__main__':
    stone()
    damage()
    milling()
    contact()
    camera.location.x=0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'docs/graphics/sources/Paving.blend'),compress=True)
