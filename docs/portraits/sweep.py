"""Fit the Finger's side part to the final head, in local millimetres."""
from pathlib import Path
import sys
import numpy as np
from scipy.spatial import cKDTree
from scipy.interpolate import CubicSpline

RAW = Path(__file__).resolve().parents[2]/'.build-tools'/'portraits'
cover = '--cover' in sys.argv
DEST = RAW/('cover' if cover else 'sweep')
DEST.mkdir(exist_ok=True)
rng = np.random.default_rng(614)
rand = rng.uniform
center = np.array([0,127,7])
radius = np.array([79,106,105])


def unit(v):
    return v/np.maximum(1.e-9,np.linalg.norm(v,axis=-1,keepdims=True))


def ramp(a,b,x):
    t = np.clip((x-a)/(b-a),0.,1.)
    return t*t*(3.-2.*t)


class Surface:
    def __init__(self, name, channels, source_dir='sculpt'):
        self.name = name
        source = str(RAW/source_dir/name)
        data = np.fromfile(source+'.vertices','<f4').reshape(-1,10)
        faces = np.fromfile(source+'.elements','<i4').reshape(-1,3)
        # Keep the original face, eyebrows, dental surfaces and beard.
        keep = data[:,8]!=9
        remap = np.cumsum(keep)-1
        self.points = [data[keep]]
        self.faces = [remap[faces[keep[faces].all(1)]]]
        self.first = keep.sum()
        self.channels = [np.fromfile(source+'.channel'+str(i),'<f4').reshape(-1,4)[keep]
                         for i in range(channels)]
        self.growth = []

    def add(self, xyz, normals, tangents, u, v, tint, kind):
        rows, cols, _ = xyz.shape
        i = np.arange(rows*cols).reshape(rows,cols)[:-1,:-1].ravel()+self.first
        self.faces.extend([np.stack((i,i+1,i+cols),1),np.stack((i+1,i+cols+1,i+cols),1)])
        uv = np.stack(np.broadcast_arrays(u,v,kind,tint,xyz[:,:,0])[:4],-1)
        self.points.append(np.concatenate((xyz*.001,normals,uv),-1).reshape(-1,10))
        self.growth.append(np.broadcast_to(tangents[:,None,:],xyz.shape).reshape(-1,3))
        self.first += rows*cols

    def save(self):
        target = str(DEST/self.name)
        np.vstack(self.points).astype('<f4').tofile(target+'.vertices')
        np.vstack(self.faces).astype('<i4').tofile(target+'.elements')
        extra = np.zeros((self.first-len(self.points[0]),4),'f')
        for slot, original in enumerate(self.channels):
            if not slot:
                extra[:,:3] = np.vstack(self.growth)
                extra[:,3] = 1.
            np.vstack((original,extra)).astype('<f4').tofile(target+'.channel'+str(slot))
            extra.fill(0)
        print(self.name,self.first)


main = Surface('finger',4)
fine = Surface('finger_groom',3)
skin = main.points[0]
skin = skin[(skin[:,8]==0) & (skin[:,1]>.11)]
cloud = (skin[:,:3]*1000-center)/radius
distance = np.linalg.norm(cloud,axis=1)
tree = cKDTree(unit(cloud))


def scalp(d):
    # Blend ray lengths locally. Query in ellipsoid space so the samples
    # stay well distributed as each guide sweeps over the pole.
    d = unit(d)
    gap, indices = tree.query(d,k=12)
    w = 1./(.00032+gap**2)**1.5
    depth = (distance[indices]*w).sum(-1)/w.sum(-1)
    return center+d*radius*depth[...,None]


def direction(theta,phi):
    return np.stack((np.cos(phi)*np.sin(theta),np.sin(phi),np.cos(phi)*np.cos(theta)),-1)


def hairline(p):
    x,y,z = p.T
    a = abs(x)
    arch = 188 + 1.7*np.sin(.081*x+.2)+.65*np.cos(.216*x)
    arch += 4*ramp(17,42,a)-42*ramp(36,79,a)
    return y-(122+(arch-122)*ramp(37,68,z))


def edge(azimuth):
    lo = np.full(len(azimuth),-.06)
    hi = np.full(len(azimuth),1.18)
    for _ in range(14):
        mid = (lo+hi)*.5
        above = hairline(scalp(direction(azimuth,mid)))>=0
        hi[above] = mid[above]
        lo[~above] = mid[~above]
    return hi


def lock(control, loft, breadth, tint, count):
    t = np.linspace(0,1,29)
    raw = CubicSpline([0,.2,.52,.81,1],control)(t)
    root = scalp(raw)
    up = unit(raw/radius)
    arch = np.sin(np.pi*t**.79)**.82
    centerline = root+up*((loft+2.3)*arch-2.57)[:,None]
    axis = unit(np.gradient(centerline,axis=0))
    across = unit(np.cross(axis,up))
    normal = unit(np.cross(across,axis))
    v = t[:,None]
    s = np.linspace(-1,1,7)[None,:]
    envelope = (.28+.79*ramp(.0,.26,v))*(1-.92*ramp(.60,1,v))
    width = envelope*breadth
    ridge = (.11+1.38*arch[:,None])*(1.-s*s)*envelope
    surface = (centerline[:,None,:]+across[:,None,:]*(s*width)[:,:,None]
               +normal[:,None,:]*ridge[:,:,None])
    n = unit(normal[:,None,:]+across[:,None,:]*(.54*s)[:,:,None])
    main.add(surface,n,axis,rand(-.45,.45)+.00162*s*breadth,v,tint,3)
    # Tapered hairs project just beyond the outline. The broad layer
    # remains on the face LOD when the fine strips fade at street distance.
    for j in range(count):
        loose = j==0
        split = rand(-1.,1.)
        bend = split+.19*np.sin(6*t+rand(0,6))+.09*np.sin(11*t)
        crest = (1.-split**2)*1.38+rand(.04,.97)
        if loose:
            crest += rand(.4,2.2)
        path = (centerline+across*(bend*width[:,0])[:,None]
                +normal*(crest*arch+.38*np.sin(3*t+split))[:,None])
        path += normal*(.52*np.sin(13*t+split*10)*arch)[:,None]
        fin = unit(normal+across*bend[:,None]*.5)
        ribbon = unit(np.cross(axis,fin)+fin*rand(-.4,.4))
        reach = (.05+.95*(1-v)**.71)*rand(.093,.325)*np.array([[-1.,1.]])
        points = path[:,None,:]+ribbon[:,None,:]*reach[:,:,None]
        fine.add(points,np.broadcast_to(fin[:,None,:],points.shape),axis,
                 np.array([[0,1]]),v,tint*.67+rand(.01,.32),9)


# Roll the long side upward first, then diagonally across the crown.
# Split the shorter temple section away from the part and over the ear.
az = np.linspace(-1.29,1.32,52)+rand(-.015,.015,52)
for a,b in zip(az,edge(az)):
    side = -1 if a<-.56 else 1
    q = ramp(-.63,-.32,a)*(1-ramp(.38,1.15,a))
    kick = (.55+.67*q)*side
    b += rand(-.026,.042)
    sweep = rand(.86,1.12)*kick
    rise = .31+.31*q
    guide = [direction(a,b),direction(a+sweep*(.14+.081*q),b+.37*rise),
             direction(a+.70*sweep,b+.87*rise),direction(a+sweep,b+.71*rise),
             direction(a+1.29*sweep,b+.33*rise)]
    if cover:
        # Curl at the root then comb across the crown, spreading the
        # central peak over a wider arc. Shorter guides break up the line.
        curl = q*(.5+.5*np.cos(14*a))
        lift = .33+.17*q+rand(-.03,.033)
        b += .024*np.cos(9*a)+rand(-.052,.028)
        turn = sweep*(1.+.11*np.sin(17*a))
        guide = [direction(a,b),direction(a+.266*turn,b+.46*lift),
                 direction(a+.79*turn,b+.77*lift),
                 direction(a+1.17*turn,b+.61*lift),direction(a+1.37*turn,b+.29*lift)]
        lock(guide,rand(3.,5.)+7.5*q+3.4*curl,rand(3.6,5.3),rand(.18,.89),15)
        continue
    lock(guide,rand(2.5,4.5)+11.6*q,rand(3.4,5.1),rand(.25,.82),13)

# Follow the curved part from the temple up and behind the crest.
for depth in np.linspace(0,1,30):
    root = np.array([-.5-.11*depth,.65+.22*np.sin(depth*3),.56-1.33*depth])
    for sign in [-1,1]:
        control = []
        for t in [0,.2,.52,.81,1]:
            w = .2 if sign<0 else 1.
            control.append(root+[sign*t*(.89+.52*w),
                                .19*np.sin(t*np.pi)-t*t*(.61-.24*w),
                                -.53*t+.126*w*np.sin(t*np.pi)])
        lock(control,rand(2.9,4.7)+(6.6 if sign>0 else .8)*(1-depth),rand(4.,6.),rand(.31,.8),9)


def wisps(mesh, points, group, quantity, spread, tint, part):
    # Pencil-thin curves cross the larger locks at the hairline. Place
    # their two ends below the surface to avoid cut ends over the brow.
    t = np.linspace(0,1,24)
    v = t[:,None]
    guide = CubicSpline(np.linspace(0,1,len(points)),points)(t)
    normal = unit((guide-center)/radius**2)
    along = unit(np.gradient(guide,axis=0))
    across = unit(np.cross(along,normal))
    for i in range(group):
        offset = rand(-spread,spread)
        angle = rand(0.,6.)
        drift = np.sin(t*6.3+angle)*spread*.23
        bow = rand(-1.4,2.6)
        for k in range(quantity):
            track = offset+drift+rand(-1.6,1.6)+rand(.14,.59)*np.sin(t*9.+angle)
            fly = bow+rand(-.42,1.1)+(.7 if k==0 else 0.)
            p = guide+across*track[:,None]+normal*(fly*np.sin(t*np.pi))[:,None]
            tangent = unit(np.gradient(p,axis=0))
            roll = rand(-.35,.35)
            up = unit(normal+roll*across)
            width = rand(.083,.30)*(.025+np.sin(np.pi*v)**.73)
            tips = p[:,None,:]+across[:,None,:]*(width*np.array([[-1.,1.]]))[:,:,None]
            mesh.add(tips,np.broadcast_to(up[:,None,:],tips.shape),tangent,np.array([[0.,1.]]),
                     v,rand(tint-.18,tint+.18),part)


wisps(fine,[[-46,187,72],[-35,204,91],[-16,219,96],[13,226,90],
            [38,220,84],[56,207,73],[68,183,41]],12,9,5.7,.56,9)
wisps(fine,[[-28,190,90],[-21,208,99],[-4,223,95],[21,233,76],
            [35,230,52],[48,212,38]],9,10,4,.62,9)
wisps(fine,[[-49,187,72],[-61,192,76],[-74,179,61],[-77,159,36],
            [-77,145,14],[-76,136,-19]],9,9,4,.59,9)
if cover:
    # A second, lighter group crosses the part and lifts out from the
    # outline. Vary the strands at the temple independently of the quiff.
    for x in np.arange(-32,30,7):
        wisps(fine,[[x,180,98-.006*x*x],[x+4,194,105-.006*x*x],
                    [x+16,207,100-.006*x*x],[x+27,213,89-.009*x*x],
                    [x+35,206,68-.009*x*x]],4,6,3.,.66,9)
    wisps(fine,[[-47,181,77],[-39,201,96],[-20,214,96],[8,224,93],
                [42,221,81],[67,190,45]],8,8,3.1,.68,9)
    wisps(fine,[[-34,190,80],[-14,217,91],[15,228,82],[49,210,77],
                [65,190,56],[72,174,34]],7,7,3.6,.57,9)
    for d in [-1,1]:
        wisps(fine,[[d*48,179,72],[d*65,178,67],[d*75,153,53],
                    [d*76,133,29],[d*71,126,12]],6,6,3.7,.59,9)


def cover_wave():
    # The lower layer lies against the skull. The forelock leaves the
    # scalp, curls forward, then turns back above the right temple.
    # A separate seed keeps the other player's fine hairs reproducible.
    sample = np.random.default_rng(284).uniform
    guides = np.array([
        [[-39,188,87],[-45,205,94],[-33,225,84],[-7,235,68],[25,231,57],[49,213,41],[61,196,8]],
        [[-32,187,92],[-37,207,101],[-21,227,94],[9,233,80],[42,221,69],[66,198,47],[68,184,6]],
        [[-20,185,97],[-23,206,108],[-5,224,101],[24,225,91],[51,211,77],[72,191,59],[68,178,10]],
        [[-8,183,99],[-8,202,110],[10,217,105],[36,216,97],[59,198,86],[74,187,56],[67,178,12]],
        [[9,184,99],[10,201,107],[29,211,102],[48,207,95],[65,191,78],[75,185,51],[68,176,14]],
        [[24,186,95],[29,201,103],[45,203,98],[60,193,89],[70,183,74],[76,179,50],[69,165,14]],
        [[39,184,92],[48,195,97],[60,192,90],[70,180,79],[75,174,64],[78,170,40],[71,155,9]],
        [[52,174,87],[61,183,90],[69,177,81],[75,167,68],[79,161,51],[79,157,28],[73,148,5]],
    ],float)
    t = np.linspace(0.,1.,33)
    v = t[:,None]
    s = np.linspace(-1.,1.,9)[None,:]
    fan = CubicSpline(np.arange(len(guides)), guides)
    def tuft(points, width, shade):
        knots = np.r_[0,np.linalg.norm(np.diff(points,axis=0),axis=1).cumsum()]
        path = CubicSpline(knots/knots[-1],points)(t)
        axis = unit(np.gradient(path,axis=0))
        outward = (path-center)/radius**2
        transverse = unit(np.cross(axis,outward))
        normal = unit(np.cross(transverse,axis))
        length = (.18+.82*ramp(0,.18,v))*(1.-.97*ramp(.55,1.,v))
        spread = width*length
        depth = 2.6*length
        strand = (path[:,None,:]+transverse[:,None,:]*(spread*s)[:,:,None]
                  -normal[:,None,:]*(depth*s*s)[:,:,None])
        n = unit(normal[:,None,:]+transverse[:,None,:]*(s*.86)[:,:,None])
        main.add(strand,n,axis,sample(-.45,.45)+s*width*.0022,v,shade,3)
        # Loose ribbons follow each curl with their own fine taper.
        for i in range(8):
            a = sample(-.94,.94)+.14*np.sin(sample(6,11)*v+sample(0.,6.))
            lift = sample(.05,1.15) if i else sample(2.,5.6)
            rise = (lift+.53*np.cos(9*v+sample(0.,6.)))*np.sin(v*np.pi)
            p = path+transverse*spread*a+normal*(rise-depth*a*a)
            tangent = unit(np.gradient(p,axis=0))
            out = unit(normal+transverse*a*.73)
            half = sample(.12,.26)*(.045+np.sin(v*np.pi)**.68)
            edge = p[:,None,:]+transverse[:,None,:]*(half*np.array([[-1.,1.]]))[:,:,None]
            fine.add(edge,np.broadcast_to(out[:,None,:],edge.shape),tangent,
                     np.array([[0.,1.]]),v,sample(.40,.95),9)

    # The far side of the part is also seen in profile. Set a lower
    # layer between the curl and forehead to close the underside.
    for f in np.linspace(0.,1.,7):
        base = np.array([[-40,185,85],[-38,202,92],[-32,216,87],[-12,228,75],
                         [22,225,62],[40,214,38],[50,188,13]],float)
        base[:4,0] += f*22.
        base[:4,2] += f*7.
        tuft(base+sample(-1.,1.,base.shape),6.8,sample(.12,.39))
    for f in np.linspace(0.,7.,24):
        control = fan(f)
        # Roll out of the scalp at the part. The first two guides would
        # otherwise leave a sliver of daylight from the far side.
        part = ramp(3.,0.,f)
        control[0] += [5.*part,0.,-4.]
        control[1] += [4.*part,-1.,-4.5-4.*part]
        control[2] += [0.,-1.,-1.-part*3.]
        # Offset consecutive arcs to avoid an even comb along the crest.
        control[2:5,1] += 2.2*np.cos(5.5*f)*np.array([.68,1.,.65])
        control[1:-1] += sample(-1.35,1.35,(5,3))
        control[1:-1,2] += 2.25*np.cos(6.2*f)
        tuft(control,sample(5.7,7.8),sample(.16,.86))
    # Part the shorter side away from the forehead, softening the join
    # between the receding hairline and the swept-back sides.
    for sign in [-1.,1.]:
        for f in np.linspace(0.,1.,10):
            height = f*34.
            shape = np.array([[43+16*f,188-height,83-7*f],[54+11*f,199-height,87-6*f],
                              [67+4*f,194-height,75-10*f],[77+f,182-height,49-10*f],
                              [80,173-height,20],[68,160-height,-23]])
            if sign>0:
                shape[:,1]-=10.
                shape[:,2]-=4.
                shape[0,0]+=6.
            # Sweep toward the nape, allowing the lower tips to sink
            # into the base coat well before they touch the ear.
            shape[3:,0] -= f*f*np.array([3.2,5.,7.])
            shape[3:,1] += np.array([1.,-3.,-6.])
            shape[:,0]*=sign
            tuft(shape+sample(-1.5,1.5,shape.shape),4.45,sample(.19,.61))


if cover:
    cover_wave()
main.save()
fine.save()
waves = Surface('singer_groom',3,'style')
wisps(waves,[[17,181,95],[-9,188,111],[-38,168,105],[-58,137,94],
             [-68,95,78],[-70,67,70],[-83,18,35]],10,11,4,.58,8)
wisps(waves,[[15,183,96],[1,202,103],[-37,199,99],[-64,166,96],
             [-81,122,82],[-86,78,72],[-96,36,48]],12,10,6,.6,8)
wisps(waves,[[23,183,89],[40,177,97],[58,151,91],[64,120,79],
             [63,88,72],[67,53,54],[84,18,24]],9,10,3,.53,8)
if cover:
    wisps(waves,[[18,172,92],[-9,182,111],[-41,151,108],[-61,116,97],
                 [-64,72,91],[-81,20,94],[-95,-29,90]],7,6,2.7,.68,8)
    wisps(waves,[[21,177,93],[40,165,107],[62,129,96],[68,94,86],
                 [74,51,83],[81,11,52],[75,-41,23]],6,6,2.6,.63,8)
    wisps(waves,[[16,185,93],[6,212,106],[-21,229,95],[-57,205,87],
                 [-84,145,72],[-89,84,41],[-109,27,26]],7,8,4.,.64,8)
    wisps(waves,[[22,174,94],[18,204,107],[38,222,88],[74,189,59],
                 [84,123,36],[88,86,16]],5,6,3.7,.52,8)
waves.save()
