"""Fit tapered wisps to the actual forehead and comb from resident_hair.cjs.

Called by hairshade.py. All points and distances are in head-local metres.
"""
import numpy as np
from mathutils.bvhtree import BVHTree
from throats import unit

CUTS = {'sailor': -1, 'reporter': -1, 'mayor': 1, 'clerk': 1, 'baker': 1, 'coach': -1}
STEPS = 7


def strands(name,head,tris):
    # Both the original comb and forehead have already passed through the
    # cast fit. Use the fitted shell at the part and the actual skin at
    # the exposed end, independent of changes to jaw and brow proportions.
    v = head[head[:,8]==3][:31*97]
    assert len(v)==31*97
    grid = v.reshape(31,97,10)
    assert np.allclose(grid[0,:,6],np.linspace(0.,1.,97))
    skin = head[:,8]==0
    tree = BVHTree.FromPolygons(head[:,:3].tolist(),tris[skin[tris].all(axis=1),::-1].tolist(),all_triangles=True)
    rng = np.random.default_rng(3839+sum(map(ord,name)))
    hand = CUTS[name]
    tied = name in ('baker','coach')
    cropped = name=='clerk'
    fringe = not (tied or cropped)
    groups = 144 if fringe else 110
    per = 5
    count = groups*per
    def group(values):
        return np.repeat(values,per,axis=0)
    # One patch starts at each temple. Redistribute the rest along the
    # front at an irregular pitch, with 5 related hairs per lock.
    pitch = np.linspace(-.216,.216,groups)+rng.uniform(-.0016,.0016,groups)
    roots = group(.5+pitch)+rng.normal(0.,.00135,count)
    length = group(rng.uniform(.033,.146,groups))+rng.normal(0.,.009,count)
    length = np.clip(length,.027,.177)
    sweep = (hand*(.003 if tied else .007 if cropped else .016)
             +group(.006*np.sin(pitch*66.)+rng.uniform(-.004,.004,groups))
             +rng.normal(0.,.0019,count))
    spread = group(rng.uniform(.002,.010,groups))+rng.uniform(-.001,.0023,count)
    if fringe:
        spread *= 1.12
    elif cropped:
        spread *= .65

    def edge(u,t):
        x = u*96.
        y = t*30.
        i,j = x.astype(int),y.astype(int)
        a,b = (x-i)[:,None],(y-j)[:,None]
        return ((1.-a)*(1.-b)*grid[j,i,:6]+a*(1.-b)*grid[j,i+1,:6]+
                (1.-a)*b*grid[j+1,i,:6]+a*b*grid[j+1,i+1,:6])

    def scalp(p):
        # Ray from outside the head. The first hit includes the actual
        # curvature of the brow all the way around to the sideburns.
        centre = np.array([0.,.117,.003])
        rays = unit(p-centre)
        hits = [tree.ray_cast(centre+.181*d,-d,.145) for d in rays]
        assert all(h[0] is not None for h in hits)
        q = np.array([h[0] for h in hits])
        n = np.array([h[1] for h in hits])
        return q, n*np.where((n*rays).sum(axis=1)>0.,1.,-1.)[:,None]

    tail = edge(roots-sweep,0.*length)
    start = edge(roots,length)
    direction = unit(tail[:,:3]-start[:,:3])
    # Follow the skin downwards and across the comb. A few very short
    # loose ends sit above the surface and break the side silhouette.
    end,n = scalp(tail[:,:3]+direction*spread[:,None])
    cap = end[:,1]<.137
    end[cap], n[cap] = scalp(tail[cap,:3]+direction[cap]*spread[cap,None]*.47)
    seed = rng.random(count)
    lift = (rng.random(count)**3*.0042+.00045)*(.8 if tied else 1.)
    tip = rng.uniform(.00011,.00084,count)+(seed**7)*.0032
    # Roots are inside the persistent hair, tips turn up or return to
    # the forehead. Alternate the slant around the tangent to avoid
    # a band of parallel ribbons at grazing incidence.
    p0 = start[:,:3]-start[:,3:]*rng.uniform(.0007,.0022,(count,1))
    p1 = end+n*tip[:,None]
    path,normals = [],[]
    sample = np.linspace(0.,1.,STEPS)
    bow = rng.uniform(-.003,.003,count)
    for t in sample:
        s = t*t*(3.-2.*t)
        u = roots-sweep*(t**1.44)
        row = edge(u,length*(1.-t))
        r = np.minimum(1.,2.1*t)
        blend = r*r*(3.-2.*r)
        basic = p0*(1.-t)+p1*t
        track = row[:,:3] + s*(p1-tail[:,:3])
        norm = unit((1.-s)*row[:,3:]+s*n)
        side = unit(np.cross(direction,norm))
        p = basic+(track-basic)*(.64*blend*(1.-s))
        p += np.sin(t*np.pi)*(norm*lift[:,None]+side*bow[:,None])
        path.append(p)
        normals.append(norm)

    paths = np.array(path).transpose(1,0,2)
    norm = np.array(normals).transpose(1,0,2)
    # Reproject the middle section if it falls through a convex temple.
    for i in range(2,STEPS-1):
        q,n = scalp(paths[:,i])
        correction = np.maximum(0.,.00034-((paths[:,i]-q)*n).sum(axis=1))
        paths[:,i] += correction[:,None]*n
    axis = np.gradient(paths,axis=1)
    def normalise(a):
        return a/np.maximum(1.e-12,np.linalg.norm(a,axis=-1,keepdims=True))
    axis = normalise(axis)
    across = normalise(np.cross(axis,norm))
    tilt = np.sin(seed[:,None]*19.+2.*sample)*.31
    across = normalise(across+norm*tilt[:,:,None])
    width = rng.uniform(.000113,.00041,(count,1))
    width = width*(.046+.954*(1.-sample)**.64)
    offset = across*width[:,:,None]
    out = np.zeros((count,STEPS,2,10),'<f4')
    field = np.zeros((count,STEPS,2,4),'<f4')
    for side,sign in enumerate((-1.,1.)):
        out[:,:,side,:3] = paths+offset*sign
        out[:,:,side,3:6] = normalise(norm+sign*across*.175)
        out[:,:,side,6] = side
        out[:,:,side,7] = sample
        out[:,:,side,8] = 8
        out[:,:,side,9] = seed[:,None]
        field[:,:,side,:3] = axis
        field[:,:,side,3] = 3.
    base = np.arange(count*STEPS*2).reshape(count,STEPS,2)[:,:-1,:1]
    faces = (base+np.array([0,1,2,1,3,2])).reshape(-1,3)
    assert np.isfinite(out).all() and np.isfinite(field).all()
    assert np.allclose(np.linalg.norm(axis,axis=2),1.)
    assert np.max(np.linalg.norm(np.diff(paths,axis=1),axis=2))<.034
    return out.reshape(-1,10),faces,field.reshape(-1,4)


def build(name,head,tris,source,vertices,faces,out):
    fringe,triangles,field = strands(name,head,tris)
    prefix = name+'_groom.'
    merged = np.vstack((vertices,fringe))
    links = np.vstack((faces,len(vertices)+triangles)).astype('<i4')
    merged.tofile(out/(prefix+'vertices'))
    links.tofile(out/(prefix+'elements'))
    for k in range(3):
        part = prefix+'channel'+str(k)
        raw = np.fromfile(source/part,'<f4').reshape(-1,4)
        assert len(raw)==len(vertices)
        extra = field if k==0 else np.zeros_like(field)
        np.vstack((raw,extra)).tofile(out/part)
    print(name,len(fringe)//(2*STEPS),'tapered guides',len(triangles),'triangles',flush=True)
    return merged,links
