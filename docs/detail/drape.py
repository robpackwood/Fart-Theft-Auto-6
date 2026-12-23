"""Drape the two in-game shirt panels over the rib cage in Blender.
Input and output coordinates stay in the torso bone's local frame (metres).
"""
from pathlib import Path
import bpy
import numpy as np

work = Path(__file__).resolve().parents[2]/'.build-tools'/'detail'/'pattern'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
scene.render.fps = 30
scene.frame_end = 22
scene.render.threads_mode = 'FIXED'
scene.render.threads = 6


def smooth(lo, hi, value):
    t = np.clip((value-lo)/(hi-lo),0,1)
    return t*t*(3-2*t)


def piece(label, p, x):
    mesh = bpy.data.meshes.new(label)
    faces = [(i, j, j+80, i+80) for i in range(len(p)-80)
             for j in (i+1 if i%80<79 else i-79,)]
    mesh.from_pydata(p.tolist(), [], faces)
    mesh.polygons.foreach_set('use_smooth', np.ones(len(faces),bool))
    mesh.update()
    obj = bpy.data.objects.new(label,mesh)
    scene.collection.objects.link(obj)
    obj.location.x = x
    return obj


def waistband(name, p, t):
    # Wrap each ring on the convex envelope of that actor's denim. Cloth
    # bridges the fly and centre seam instead of tracing the gap between legs.
    from scipy.spatial import ConvexHull
    from scipy.ndimage import gaussian_filter1d
    xyz = np.fromfile(work/(name+'.denim'),'<f4').reshape(-1,3)
    seat = np.column_stack((xyz[:,0],-xyz[:,2],xyz[:,1]))
    layer = np.arange(-.081,.191,.008)
    axes = p[:,:2]/np.linalg.norm(p[:,:2],axis=1,keepdims=True).clip(.00001)
    radius = []
    for z in layer:
        points = seat[abs(seat[:,2]-z)<.014,:2]
        hull = ConvexHull(points)
        dot = axes@hull.equations[:,:2].T
        radius.append(np.min(-hull.equations[:,2]/np.maximum(dot,1.e-6),axis=1))
    distances = gaussian_filter1d(radius,1.1,axis=0)
    # Keep the rounded binding in contact with the hips. Leave room for
    # small diagonal gathers above it. Take up the excess at the side seams.
    i = np.arange(len(p))
    row = i//80
    phase = np.sin(t)
    front = np.maximum(-np.cos(t),0.)
    # Seat the shortened binding on the upper hip. Preserve its small
    # side rise and front drop, measuring clearance at the new height.
    z0 = (.023 if name=='finger' else .022) - .008*front + .008*phase**2
    z0 += .005*phase + .002*np.cos(t*4) + .0015*np.sin(t*7)
    z = p[:,2]
    end = np.repeat(z[:80].reshape(1,80),len(p)//80,axis=0).ravel()
    hem = z0 + np.maximum(.0028*row,z-end)
    z = z + (hem-z)*(1.-smooth(2.,16.,row))
    pos = np.clip((z-layer[0])/.008,0,len(layer)-1.001)
    h = pos.astype(int)
    r = distances[h,i]+(distances[h+1,i]-distances[h,i])*(pos-h)
    gather = smooth(1.,10.,row)
    ease = .006 + .004*front + .005*gather
    ease += .0023*np.sin(5.*t+z*45.)*gather+.0017*np.sin(3*t-1.3)
    ease += .0027*np.cos(89.*z+2.7*phase)*gather
    # Keep the binding close as it rolls out from the lining. Reduce
    # the first few rings of excess that would flare after shortening.
    binding = .0039 if name=='finger' else .0019
    ease -= binding*(1.-smooth(2.,8.,row))
    ease[row>0] = np.maximum(ease[row>0],.0017)
    ease[row==0] = -.002
    ease[row==1] *= .7
    target = axes*(r+ease)[:,None]
    blend = 1.-smooth(.001,.162,z)
    p[:,:2] += (target-p[:,:2])*blend[:,None]
    p[:,2] = z
    if name == "finger":
        # A fitted tee follows the waist between the waistband and the chest.
        # Shape that whole span. Taking in the binding alone leaves a shelf
        # above it. Keep the print's vertical registration and soft bias folds.
        from scipy.interpolate import PchipInterpolator
        heights = [-.045,-.015,.024,.085,.15,.225,.29,.362]
        def profile(values):
            return PchipInterpolator(heights,values)(np.clip(z,heights[0],heights[-1]))*.001
        side = profile([186,184,181,175,174,181,193,207])
        depth = profile([144,146,148,146,143,145,153,164])
        rear = profile([117,126,132,130,126,131,140,150])
        axes_y = np.where(axes[:,1]>0.,depth,rear)
        fitted = 1./np.sqrt((axes[:,0]/side)**2+(axes[:,1]/axes_y)**2)
        draped = np.linalg.norm(p[:,:2],axis=1)
        rings = draped.reshape(-1,80)
        wrinkle = draped-gaussian_filter1d(rings,2.45,axis=0,mode='nearest').ravel()
        # Cut clearance at the belt, carry the tension up the seams, and
        # retain the small diagonal creases from the simulated cotton.
        contact = r + .003 + .002*front
        blend = smooth(1.,6.,row)*(1.-smooth(.209,.355,z))
        goal = np.maximum(fitted + np.clip(wrinkle,-.003,.003)*.72,
                          contact-.027*smooth(.009,.133,z))
        goal = np.minimum(goal, draped)
        p[:,:2] += axes*((goal-draped)*blend)[:,None]
        assert np.max(np.abs(p[(z>.076)&(z<.17),0]))<.183
        assert p[(z>.08)&(z<.17),1].max()<.152
    print(name, 'hem offset in mm', np.percentile((np.linalg.norm(p[160:400,:2],axis=1)-r[160:400])*1000,[0,50,100]))
    assert np.all(np.diff(z.reshape(-1,80)[:6],axis=0)>0)


def drape(name, side):
    with open(work/(name+'.bin'),'rb') as f:
        n = int(np.fromfile(f,'<i4',1)[0])
        godot = np.fromfile(f,'<f4',n*3).reshape(-1,3).astype(float)
    # Z up, front +Y. Use a smooth elliptical collision form under the panel.
    p = np.column_stack((godot[:,0],-godot[:,2],godot[:,1]))
    x,y,z = p.T
    t = np.arange(n)%80*(np.pi/40)
    r = np.column_stack((np.sin(t),-np.cos(t),t*0))
    smooth_shell = p.reshape(-1,80,3)
    from scipy.ndimage import gaussian_filter1d
    shell = gaussian_filter1d(smooth_shell, 2.4, axis=0, mode='nearest').reshape(-1,3)
    shell -= r * (.010+.005*smooth(-.01,.17,z))[:,None]
    form = piece(name+' • torso',shell[:-6*80],side)
    form.modifiers.new('Torso clearance','COLLISION')
    form.collision.thickness_outer = .004
    form.display_type = 'WIRE'
    form.hide_render = True
    # Pin the armholes and yoke. Gather surplus material over the waistband
    # using a short animated upward tug on the doubled hem at the hip seams.
    obj = piece(name+' • cotton',p,side)
    obj.shape_key_add(name='Pattern')
    target = obj.shape_key_add(name='Hip tension',from_mix=False)
    hip = np.sin(t)**2
    lift = (1.-smooth(.028,.24,z))*(.004+.022*hip+.008*np.sin(t))
    q = p.copy()
    q[:,2] += lift
    q[:,:2] += (.0025*np.cos(t*3)+.002)[:,None]*r[:,:2]
    target.data.foreach_set('co',q.astype('<f4').ravel())
    for frame,value in [(1,0.),(14,1.)]:
        target.value=value
        target.keyframe_insert('value',frame=frame)
    pin = obj.vertex_groups.new(name='Neck, armholes and hem')
    weights = np.maximum(smooth(.294,.421,z),1.-smooth(.028,.064,z))
    weights = np.maximum(weights,.32*np.maximum(-np.cos(t),0)*smooth(.12,.22,z))
    weights = np.maximum(weights,(1.-smooth(.052,.125,z))*(.13+.19*hip))
    for w in range(1,41):
        ids = np.where(np.rint(weights*40)==w)[0].tolist()
        if ids: pin.add(ids,w/40,'REPLACE')
    mod = obj.modifiers.new('Cotton under gravity','CLOTH')
    mod.point_cache.frame_end = scene.frame_end
    s = mod.settings
    s.quality=6
    s.mass=.165
    s.air_damping=3.
    s.tension_stiffness=29.
    s.compression_stiffness=23.
    s.shear_stiffness=11.
    s.bending_stiffness=.125
    s.vertex_group_mass=pin.name
    s.pin_stiffness=1.
    mod.collision_settings.distance_min=.002
    mod.collision_settings.collision_quality=3
    mod.collision_settings.use_self_collision=False
    return obj,p,t


shirts = {name:drape(name,offset) for name,offset in [('finger',-.28),('singer',.28)]}
for frame in range(1,scene.frame_end+1):
    scene.frame_set(frame)
    deps = bpy.context.evaluated_depsgraph_get()
    if frame%5==0: print('Cloth frame',frame,flush=True)
for name,(obj,p,t) in shirts.items():
    raw = np.empty_like(p,dtype='<f4')
    obj.evaluated_get(deps).data.vertices.foreach_get('co',raw.ravel())
    assert np.isfinite(raw).all()
    # Constrain differences to the clearance available on the moving rig.
    # Filter the displacement across ring boundaries, never across the print.
    from scipy.ndimage import gaussian_filter
    delta = gaussian_filter((raw-p).reshape(-1,80,3),(.78,.65,0),mode=('nearest','wrap','nearest')).reshape(-1,3)
    z = p[:,2]
    rad = np.column_stack((np.sin(t),-np.cos(t),t*0))
    d = np.sum(delta*rad,axis=1)
    fall = 1.-smooth(.23,.404,z)
    loosen = .003+.006*(1.-smooth(.04,.245,z))
    push = np.clip(d,-.006,.011)*.76 + loosen
    base = p + rad*(fall*push)[:,None]
    base[:,2] += fall*np.clip(delta[:,2],-.014,.019)*.6
    if name=='singer':
        # Blend across the rings at the shoulder and bust. Keep the
        # simulation's smaller wrinkles as the knit meets the rib cage.
        rounded = gaussian_filter(base.reshape(-1,80,3),(1.65,.89,0),
                                  mode=('nearest','wrap','nearest')).reshape(-1,3)
        zone = smooth(.204,.278,z)*smooth(.467,.402,z)*smooth(-.04,.103,base[:,1])
        base += (rounded-base)*zone[:,None]*.86
    waistband(name,base,t)
    output = np.column_stack((base[:,0],base[:,2],-base[:,1]))
    output.astype('<f4').tofile(work/(name+'.drape'))
    baked = piece(name+' • game fit',base,obj.location.x)
    baked.location.y = .48
    print(name,'simulation RMS / peak (mm)',np.sqrt(np.mean((raw-p)**2))*1000,abs(raw-p).max()*1000)
bpy.ops.wm.save_as_mainfile(filepath=str(work/'Cotton.blend'),compress=True)
