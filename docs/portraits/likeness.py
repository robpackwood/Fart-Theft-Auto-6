"""Build the two players after style.py and sweep.py --cover. Units inside the fit are mm.

The Blender key stack and UVs are also kept as an editable work file. The
original loop order is the animation contract with portrait.gdshader.
"""
import bpy
import numpy as np
from scipy.interpolate import RBFInterpolator
from sculpt import RAW, smooth, pose_normals, unit

OUT = RAW/'likeness'
OUT.mkdir(exist_ok=True)


def registration(points, woman):
    # Anchor rows are (height, horizontal pixel, vertical pixel), paired
    # landmarks are (half-width, height, left pixel, right pixel, row).
    if woman:
        axis = [(195,1160,95),(165,1162,233),(130,1163,386),(110,1165,465),
                (99,1166,520),(78,1171,625),(70,1171,660),(61,1171,700),
                (50,1173,748),(40,1172,794),(25,1171,857),(10,1170,920),(5,1170,937)]
        pairs = [(45,165,970,1353,245),(32,129,1033,1294,389),(15,126,1096,1230,403),
                 (49,124,948,1376,404),(14,110,1094,1231,479),(29.7,111,1031,1295,465),
                 (45,110,962,1361,473),(54,101,925,1399,511),(15,71,1093,1249,645),
                 (40,79,980,1357,608),(60,70,912,1425,649),(22,49,1044,1304,735),
                 (33,57,1011,1338,704),(42,35,979,1365,812),(27,18,1054,1285,884)]
    else:
        axis = [(195,400,106),(160,400,256),(134,400,373),(124,400,406),
                (110,400,466),(100,400,508),(82,399,581),(71,398,612),(64,398,654),
                (56,399,685),(45,400,722),(35,400,755),(20,401,824),(6,401,886),(-2,401,916)]
        pairs = [(46,163,201,599,244),(15,124,338,462,414),(32,125,270,530,405),
                 (52,123,181,620,425),(15,110,334,466,474),(31,111,267,531,465),
                 (46,110,194,600,478),(55,108,156,641,486),(14,69,343,454,632),
                 (18,70,319,481,620),(46,76,200,600,604),(67,86,118,682,558),
                 (26,46,279,521,715),(37,53,237,565,697),(36,16,235,564,839),
                 (55,31,162,641,783)]
    pins = [(0, *a) for a in axis]
    for x, y, left, right, row in pairs:
        pins.extend([(-x,y,left,row),(x,y,right,row)])
    table = np.asarray(pins, dtype=float)
    fit = RBFInterpolator(table[:,:2], table[:,2:], smoothing=1.2)
    assert np.max(np.abs(fit(table[:,:2])-table[:,2:])) < 1.
    return np.clip(fit(points[:,:2]*1000)/[1536,1024], 0, 1)


def fit(p, part, woman):
    x, y, z = p.T*1000
    side = np.tanh(x/5.)
    u = np.abs(x)
    face = np.isin(part, [0,2,7])*smooth(25,83,z)
    eye = np.isin(part, [0,1,2,4])*smooth(48,79,z)
    hair = np.isin(part, [3,6,8,9])
    def pad(a,b,w,h):
        return np.exp(-((u-a)/w)**2 - ((y-b)/h)**2)
    if woman:
        # Fit the resting face first. The smile key already raises the
        # malar fat pads. Preserve their volume at the corner of the lip
        # and let the jaw taper continuously from the ear to the chin.
        jaw = np.isin(part,[0,7])*smooth(6,35,z)*smooth(12,34,u)
        dx = -side*jaw*(1.11*pad(60,47,24,30)+2.59*pad(34,17,14,17))
        dx += side*face*(1.24*pad(49,76,26,20)+1.42*pad(24,49,14,12))
        # Shorten the lower third with a continuous sweep into the
        # masseter. Leave the center of the chin slightly lower.
        dy = face*(1.41*pad(0,11,31,17)+3.61*pad(30,16,22,21)+.36*pad(24,50,12,13))
        dz = face*(1.18*pad(41,83,21,15)+6.94*pad(42,55,22,25)
                   +1.93*pad(29,52,15,17)-2.13*pad(0,20,25,20))
        # Round the tip into the bridge. Keep some breadth across the
        # two alae, with their rim just above the base of the septum.
        nose = face*smooth(92,110,z)
        dy -= nose*(3.81*pad(0,79,13,14)+1.72*pad(12,75,7,7))
        dx -= side*nose*(-.09*pad(14,77,7,10)+1.11*pad(9,96,7,14))
        dz -= nose*(7.41*pad(0,83,16,16)+4.93*pad(0,98,12,19))
        dz += nose*(4.47*pad(0,76,9,8)+1.21*pad(14,75,5,7))
        # Follow the same field on the cornea, lid and lash roots.
        orbit = eye*pad(31,111,21,15)
        dx -= side*(u-31)*.118*orbit
        dy -= orbit*(u-31)*.11
        dy += orbit*1.37*pad(31,115,9,4)
        # Soften the plane beneath the eye without narrowing the opening.
        dz += face*(1.41*pad(35,99,20,6)-1.5*pad(29,123,21,9))
        dz -= orbit*1.22
        # Taper the heavy outer mass, preserve the interior roots and
        # separate the long waves on opposite sides of the part.
        fall = smooth(133,-118,y)
        wave = np.sin(.036*y+.025*z+side*1.48)+.38*np.sin(.093*y-.038*z)
        outer = hair*smooth(63,124,u)
        dx += side*outer*(-7.2+fall*(4.9*wave-2.7))
        dz += hair*fall*(4.7*np.cos(.039*y+.028*x)-6.7*smooth(40,-53,z))
        # The shoulder supports the long ends. Keep them inside the
        # half-metre head envelope used by the in-game hair LOD.
        dy -= hair*fall*(4.5+3.4*np.sin(.071*x+.038*z))
        dy += hair*smooth(-174,-252,y)*10.
        dy -= hair*smooth(165,242,y)*(5+3*np.sin(x*.068+z*.052))
    else:
        # Taper the lower face from the cheekbone to the jaw angle.
        # Wrap this field around the sides, fading before the ears and
        # the lip corners. Carry the beard roots through the same fit.
        jaw = np.isin(part, [0,7])*smooth(12,54,z)*smooth(24,48,u)*smooth(103,85,y)
        dx = side*face*(1.05*pad(10,73,8,9)-.57*pad(28,45,9,10))
        dx -= side*jaw*(4.45*pad(64,58,30,33)+1.8*pad(49,31,26,21))
        # Follow the lower edge of the mandible back towards the ear.
        # Keep the angle of the bone, recess the throat immediately under
        # it and leave the collar ring fixed when the head turns.
        height = y-(30.-.34*z)
        angle = np.exp(-((z-42)/29)**2-((height-5)/13)**2)
        throat = np.exp(-((z-27)/33)**2-((height+15)/17)**2)
        edge = np.isin(part,[0,7])*smooth(25,49,u)*smooth(-42,-14,y)
        dx += side*edge*(1.6*angle-2.7*throat)
        dy = face*(-.65*pad(0,12,38,19)+.47*pad(41,75,24,19)
                   -1.45*pad(0,73,10,9)+.39*pad(26,46,10,9))
        dz = face*(-.85*pad(39,74,21,20)-1.85*pad(48,53,21,20)
                   -5.4*pad(0,74,12,13)-1.7*pad(0,91,9,19)
                   +1.1*pad(14,70,6,7)+1.08*pad(32,100,16,5)
                   -.74*pad(30-.63*(y-50),55,3.7,13)-.98*pad(0,40,24,8))
        # Flatten the bottom of the chin into a short plane. Carry its
        # corners back along the jaw, clear of the moving lower lip.
        chin = np.isin(part,[0,7])*smooth(48,88,z)*smooth(28,14,y)
        dy += chin*(1.0*pad(0,5,15,14)-1.65*pad(24,7,14,16))
        dz += chin*(1.55*pad(22,12,13,13)-.52*pad(0,10,14,13))
        dx += edge*side*1.15*angle
        dy -= edge*1.6*angle
        # Loft above the front roll. Keep the shell, roots and strands
        # under one continuous deformation, including the distant cut.
        crest = hair*smooth(181,229,y)*smooth(-24,87,z)
        front = hair*smooth(49,98,z)*smooth(171,195,y)
        dx += -4.3*crest+1.4*front*np.sin(.127*x)
        dy += crest*(-.82+2.07*np.sin(.094*x+.022*z))+front*(2.8*np.sin(.078*x)-.9)
        dz += crest*3.6+front*(1.5*np.cos(.095*x+.043*y))
    # Carry the canthi, lashes and corneas through the same soft tilt.
    orbital = eye*pad(31,111,26,13)
    dy -= orbital*(u-31)*(.043 if woman else .067)
    dz += orbital*(1.24 if woman else 1.04)
    return p + np.stack([dx,dy,dz],axis=1)*.001


def keys(name, p, faces, uv, shaped, actions):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(p.tolist(), [], faces[:,::-1].tolist())
    obj = bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    obj.location.x = -.14 if name.startswith('finger') else .14
    obj.rotation_euler.x = np.pi/2
    obj.shape_key_add(name='Basis')
    def add(label, coords):
        key = obj.shape_key_add(name=label,from_mix=False)
        key.data.foreach_set('co',np.ascontiguousarray(coords,'<f4').ravel())
        return key
    likeness = add('Cover sculpt',shaped)
    likeness.value = 1.
    for label, delta in zip(['Blink','Smile','Speech'],actions):
        add(label,shaped+delta).relative_key = likeness
    if uv is not None:
        layer = mesh.uv_layers.new(name='Portrait')
        coords = uv[faces[:,::-1]].reshape(-1,2)
        coords[:,1] = 1.-coords[:,1]
        layer.data.foreach_set('uv',coords.astype('<f4').ravel())
    mesh.polygons.foreach_set('use_smooth',np.ones(len(faces),bool))
    mesh.update()
    bpy.context.view_layer.update()
    result = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
    out = np.empty_like(p,dtype='<f4')
    result.vertices.foreach_get('co',out.ravel())
    assert np.allclose(out,shaped,atol=1e-7)
    return out


def build(actor, groom, shape=fit, comb=None, hairline=None, polish=None, arrange_hair=None):
    name = actor + ('_groom' if groom else '')
    woman = actor=='singer'
    src = RAW/('style' if woman and not groom else 'cover')
    def read(suffix, width, dtype='<f4'):
        return np.fromfile(src/(name+'.'+suffix),dtype).reshape(-1,width)
    v, faces = read('vertices',10), read('elements',3,'<i4')
    channels = [read('channel'+str(i),4) for i in range(3)]
    p, part = v[:,:3].astype(float), v[:,8]
    skin = part==0
    shaped = shape(p,part,woman)
    jac = np.stack([(shape(p+h,part,woman)-shape(p-h,part,woman))/.00002
                    for h in np.eye(3)*.00001],axis=1)
    det = np.linalg.det(jac)
    worst = det.argmin()
    assert det[worst] > .1, (name, det[worst], part[worst], p[worst])
    v[:,3:6] = unit(np.linalg.solve(jac,v[:,3:6,None])[:,:,0])
    strands = np.isin(part,[3,6,8,9])
    channels[0][strands,:3] = unit(np.einsum('ni,nij->nj',channels[0][strands,:3],jac[strands]))
    active = np.isin(part,[0,2,7])
    actions = []
    for ch in channels:
        delta = np.zeros_like(p)
        delta[active] = shape(p[active]+ch[active,:3],part[active],woman)-shaped[active]
        ch[active,:3] = delta[active]
        if not groom:
            actions.append(delta)
    uv = None
    if not groom:
        uv = np.zeros((len(v),2))
        uv[skin] = registration(p[skin],woman)
        # Two bytes per axis, with an exact linear decode in the vertex shader.
        xy = np.rint(uv*65025).astype(int)
        encoded = np.column_stack((xy//255,xy%255))/255.
        assert np.max(np.abs(uv-encoded[:,:2]-encoded[:,2:]/255.)) < 1./65025
        encoded.astype('<f4').tofile(OUT/(name+'.projection'))
        _, first, index = np.unique(p[skin].round(7),axis=0,return_index=True,return_inverse=True)
        welded = np.full(len(v),-1)
        welded[skin] = index
        tris = welded[faces[skin[faces].all(axis=1)]]
        if polish is not None:
            # Work on a welded copy so UV splits cannot pull apart. Match
            # the shape keys in the .blend and the packed animation channels.
            base, normals, poses = polish(shaped[skin][first], v[skin,3:6][first], tris,
                                           [a[skin][first] for a in actions])
            shaped[skin] = base[index]
            v[skin,3:6] = normals[index]
            for action, channel, pose in zip(actions, channels, poses):
                action[skin] = pose[index]
                channel[skin,:3] = action[skin]
        changes = pose_normals(shaped[skin][first],tris,[a[skin][first] for a in actions])
        extra = read('channel3',4)
        extra[skin] = changes[index]
        channels.append(extra)
    if groom and comb is not None:
        comb(shaped,v,channels,woman)
    if arrange_hair is not None:
        arrange_hair(shaped,v,channels[0],groom)
    if groom and hairline is not None:
        # Hairline guides are grown on the fitted skull, in the same
        # coordinate space as the evaluated comb. Preserve old indices.
        extra, tris, tangents = hairline(actor)
        faces = np.vstack((faces, tris+len(v))).astype('<i4')
        v = np.vstack((v,extra)).astype('<f4')
        p = np.vstack((p,extra[:,:3]))
        shaped = np.vstack((shaped,extra[:,:3]))
        channels = [np.vstack((ch,tangents if i==0 else np.zeros_like(tangents))).astype('<f4')
                    for i,ch in enumerate(channels)]
    v[:,:3] = keys(name,p,faces,uv,shaped,actions)
    assert np.isfinite(v).all() and np.isfinite(channels).all()
    v.tofile(OUT/(name+'.vertices'))
    faces.tofile(OUT/(name+'.elements'))
    for i,ch in enumerate(channels):
        ch.tofile(OUT/(name+'.channel'+str(i)))
    print(name,len(v),'vertices',len(faces),'faces',flush=True)


if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    print('Blender',bpy.app.version_string,flush=True)
    for actor in ['finger','singer']:
        build(actor,False)
        build(actor,True)
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'players.blend'),compress=True)
