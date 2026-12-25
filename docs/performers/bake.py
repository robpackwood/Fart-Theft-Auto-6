"""Build the dressed, rigged bodies in Blender. Geometry in millimetres, Y up.

Right is X and forward is Z until the final conversion to Blender/Godot.
The original face, hands and shoes are separate actors with their own rigs.
Only export the body between their attachment rings.
"""
from pathlib import Path
import json
import bpy
import numpy as np
from mathutils import Matrix, Vector
from scipy.sparse import csr_matrix

ROOT = Path(__file__).resolve().parents[2]
WORK = ROOT / '.build-tools' / 'performers'
BUNDLE = WORK.parent / 'portraits' / 'human_base_meshes_bundle.blend'
RIG = json.loads((WORK / 'rig.json').read_text())


def smooth(a, b, x):
    t = np.clip((x-a)/(b-a), 0., 1.)
    return t*t*(3-2*t)


def profile(t, knots, values):
    return np.interp(t, knots, values)


def source(female):
    name = 'GEO-body_' + ('female' if female else 'male') + '_realistic'
    with bpy.data.libraries.load(str(BUNDLE), link=False) as (_, data):
        data.objects = [name]
    obj = data.objects[0]
    bpy.context.scene.collection.objects.link(obj)
    obj.modifiers['Multires'].levels = 1
    mesh = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
    points = np.empty((len(mesh.vertices), 3), 'f')
    mesh.vertices.foreach_get('co', points.ravel())
    mesh.calc_loop_triangles()
    faces = np.empty((len(mesh.loop_triangles), 3), 'i')
    mesh.loop_triangles.foreach_get('vertices', faces.ravel())
    bpy.data.objects.remove(obj, do_unlink=True)
    return points[:, [0, 2, 1]] * [1000, 1000, -1000], faces


def relax(points, faces, strength, steps):
    a, b = faces.ravel(), np.roll(faces, 1, axis=1).ravel()
    degree = np.bincount(a, minlength=len(points))
    graph = csr_matrix((1./degree[a], (a,b)), shape=(len(points),)*2)
    field = points.copy()
    for _ in range(steps):
        field += strength[:,None]*(graph @ field-field)
    return field


def dress(points, faces, female, hero):
    # Straighten each arm into the bind plane about its own clavicle.
    # The same mesh crosses the shoulder, armpit, chest and waist.
    x, y, z = points.T
    s = np.sign(x)
    u = np.abs(x)
    shoulder = (153 if female else 178) if hero else 194
    height = 1318 if hero else 1348
    hip = 874 if hero else 845
    sy = 1324 if female else 1351
    sx = 166 if female else 191
    a = .34 if female else .354
    b = np.sqrt(1.-a*a)
    along = a*(u-sx) + b*(sy-y)
    across = b*(u-sx) + a*(y-sy)
    armpit = 151 if female else 182
    margin = u-armpit-.40*np.maximum(1160-y,0)
    root = smooth(1160,1320,y)
    arm = smooth(-3-35*root, 6+52*root, margin+root*12)*smooth(1490,1350,y)
    arm *= smooth(584,680,y)
    stations = [-90,0,90,165,230,280,345,412,477,530,618]
    center = ([0,0,-17,-25,-26,-25,-22,-10,5,21,43] if female else
              [-9,-12,-12,-10,-9,0,13,32,51,67,91])
    axis = profile(along,stations,center)
    length = 512 if female else 520
    distance = along*(526 if hero else 558)/length
    wrist = smooth(420,515,along)
    radial = across - profile(along,stations,[0,0,-4,-7,-8,-8,-7,-6,-3,-1,0])
    depth = z-axis
    # Ease around the deltoid, taper at the wrist, leave elbow shape intact.
    sleeve = 82 if female else 170
    cuff = smooth(sleeve+7, sleeve-5,distance)
    radius = np.maximum(1,np.hypot(radial,depth))
    radial = radial*(.99+.06*wrist)
    ar = 1.+cuff*(.065+5./radius)
    radial *= ar
    depth *= ar
    t = smooth(420,526,distance)
    radial = radial*(1.-t)+radial/np.maximum(radius,1.)*26*t
    depth = depth*(1.-t)+depth/np.maximum(radius,1.)*30*t
    # Centre each sculpt's elbow and wrist over the animation hinge.
    # Preserve the asymmetric muscle profile around those centres.
    band = [0,106,157,214,262,293,338,391,455,487,519]
    radial -= profile(along,band,([0,-18,-13,-14,-21,-19,-13,-5,3,3,0] if female else
                                   [0,-19,-7,3,6,8,9,11,12,6,0]))
    depth -= profile(along,band,([0,0,0,-1,-4,-6,-1,6,7,4,0] if female else
                                  [0,-5,-4,2,-2,-4,-3,-3,-5,-2,0]))
    ax = np.column_stack((s*(shoulder+distance),height+radial,depth))
    if not hero:
        ax[:,1] -= profile(distance, [0,274,558],[0,48,77])
        ax[:,2] -= profile(distance, [0,274,558],[16,37,40])
    # Fit knees and ankles independently of pelvis width. Preserve the
    # sculpted muscle contours beneath the denim and add slack at the knee.
    knots = [0,95,182,297,410,490,580,660,728,810,900]
    shin = ([130,125,119,118,108,96,89,84,82,82,82] if female else
            [169,166,160,149,131,122,107,98,94,92,92])
    axis = ([-5,-38,-39,-41,-20,-1,7,10,4,-8,3] if female else
            [-15,-50,-56,-55,-31,-5,12,21,23,15,15])
    leg_y = profile(y,[0,90,410,700,800,890],[0,96 if hero else 84,478 if hero else 453,
                                             hip-126,hip-20,hip+66])
    centerline = 92 if hero else profile(leg_y,[60,453,845],[112,101,81])
    calf = u-profile(y,knots,shin)
    front = z-profile(y,knots,axis)
    ease = smooth(760,583,leg_y)
    boot = smooth(276,188,leg_y) if female and hero else 0.
    hem = 1.-.37*boot
    breadth = (1.+(.095 if female else .123)*ease)*hem
    fold = (np.sin(leg_y*.084+front*.044)*2.8+np.cos(leg_y*.19-.057*calf)*1.6)
    fold *= np.exp(-((leg_y-452.)/64.)**2)+.76*np.exp(-((leg_y-170.)/60.)**2)
    depth_scale = (1.+ease*(.076 if female else .16)+fold*.012)*hem
    leg = np.column_stack((s*(centerline+calf*breadth),leg_y,front*depth_scale))
    if not hero:
        leg[:,2]+=profile(leg_y,[85,300,453,620,845],[-26,-22,3,9,-7])
    # Drape the cloth across the front of the torso. Bridge close folds
    # underneath the print and retain the broad contours of the back.
    torso_y = profile(y,[590,747,826,979,1140,sy,sy+78,sy+145],
                      [hip-256,hip-104,hip,hip+137,hip+261,height,height+70,height+143])
    row = [700,800,894,980,1065,1150,1220,1290,1350,1420]
    shift = profile(torso_y,row,[0,-3,3,21,30,32,26,12,-3,-13])
    coat = smooth(770,860,torso_y)*smooth(1410,1350,torso_y)
    wide = profile(torso_y,row,([1.,1.,1.,1.06,1.12,1.04,1.02,1.02,1.,1.] if female
                               else [1.,1.,1.08,1.16,1.21,1.14,1.11,1.03,1.,1.]))
    torso = np.column_stack((x*wide,torso_y,(z-shift)*(1.+coat*(.17 if female else .22))))
    # A small raised welt and tension folds at the hem of the shirt.
    level = torso_y-841-4*np.sin(.022*x)
    ridge = np.exp(-(level/9.)**2)*.039 + .016*np.sin(level*.095+x*.027)*np.exp(-((level-65)/94)**2)
    torso[:,[0,2]] *= (1.+ridge[:,None])
    blend = smooth(686,807,y)
    torso = leg*(1-blend[:,None])+torso*blend[:,None]
    result = torso+(ax-torso)*arm[:,None]
    keep = (y<sy+101) & (y>58) & ((arm<.5)|(distance<(536 if hero else 551)))
    # Remove the head and the insides of the face below the seam.
    keep &= ~((y>sy+55) & (z>89))
    tris = faces[keep[faces].all(axis=1)]
    idx,rev = np.unique(tris,return_inverse=True)
    f = rev.reshape(-1,3)
    p = result[idx]
    joint = arm[idx]
    # Smooth only the areas that moved across regions of the fit.
    softness = .89*np.exp(-((joint-.5)/.40)**2)
    softness += .33*np.exp(-((p[:,1]-hip+90)/83.)**2)
    p = relax(p,f,np.minimum(.78,softness),9)
    bridge = smooth(794,943,p[:,1])*smooth(1370,1280,p[:,1])*(1.-joint)
    target = relax(p,f,bridge*.68,5)
    p[:,2] = target[:,2]
    # Fill the hollow left by straightening the shoulder. The top seam
    # follows the trapezius to the acromion, with extra cloth for arm lift.
    reach = np.abs(p[:,0])-shoulder
    cap = smooth(-111,-24,reach)*smooth(119,34,reach)
    cap *= smooth(height-22,height+38,p[:,1])*smooth(109,32,np.abs(p[:,2]))
    roof = height+(59 if female else 65)-.0013*reach**2-.0038*p[:,2]**2
    p[:,1]+=cap*(roof-p[:,1])*.90
    p = relax(p,f,.72*smooth(-129,-65,reach)*smooth(161,89,reach)*smooth(1080,1240,p[:,1]),10)
    if hero:
        # Turn the knit in under the animated portrait's throat ring. The
        # collar drops in front, leaving the entire exposed neck on one skin.
        drop = 26*smooth(-9,61,p[:,2])
        neck = smooth(1350,1395,p[:,1]+drop)*smooth(121,80,np.abs(p[:,0]))
        p[:,[0,2]] *= (1.-.65*neck[:,None])
        p[:,2]+=10*neck
    # Position the turned sleeve edge perpendicular to the new arm axis.
    station = distance[idx]
    level = smooth(31,72,station)*smooth(165,113,station-sleeve)
    station += level*(reach-station)
    return p, f, joint, station


def bind(p, arm, along, female, hero):
    """Weights on the dressed surface. Rig indices also identify the sockets."""
    x, y, z = p.T
    span = np.abs(x)
    w = np.zeros((len(p),len(RIG)))
    bone = {row[0]:i for i,row in enumerate(RIG)}
    hip = 874 if hero else 845
    knee = 478 if hero else 453
    thigh = smooth(hip+9,hip-124,y)*smooth(1,0,arm)
    # Keep the saddle between the thighs on the pelvis.
    thigh *= 1.-smooth(60,0,span)*smooth(hip-169,hip-74,y)
    lower = smooth(knee+69,knee-65,y+z*.22)
    sole = smooth(148,56,y)
    clavicle = smooth(112 if hero else 129,218 if hero else 232,span)*smooth(1160,1280,y)
    influence = np.maximum(clavicle,arm)
    if not hero:
        # The underside of a straight arm can sit below the shoulder mask.
        # Its vertices must follow the arm even when the elbow is raised.
        influence = np.maximum(influence,smooth(230,322,span)*smooth(980,1140,y))
    core = (1.-thigh)*(1.-influence)
    spine = [np.ones(len(p)),smooth(hip-30,hip+158,y),smooth(997,1141,y),
             smooth(1114,1286,y),smooth(1345,1444,y),np.zeros(len(p))]
    for k in range(5):
        w[:,k]=core*(spine[k]-spine[k+1])
    for side,label in [(-1,'Left'),(1,'Right')]:
        here = (x*side>=0) if side>0 else (x<0)
        def set_weight(name, v):
            w[:,bone[label+name]]=v*here
        set_weight('UpLeg',thigh*(1-lower))
        set_weight('Leg',thigh*(lower-sole))
        set_weight('Foot',thigh*sole)
        shoulder = (153 if female else 178) if hero else 194
        elbow = 289 if hero else 274
        fore = smooth(elbow-65,elbow+65,along+.27*z)
        hand = smooth(482 if hero else 515,520 if hero else 575,along)
        if not hero:
            # Blend across more rings at the inner elbow. Use the final
            # stretched station on the posed arm, centred on the actual hinge.
            fore = smooth(370.,566.,span+.13*(z+37.))*smooth(282.,363.,span)
            hand = np.zeros_like(fore)
        upper = smooth(shoulder-48,shoulder+96,span+np.clip((1318-y)*.26,-19,40))
        upper = np.maximum(upper,fore)
        set_weight('Shoulder',influence*(1.-upper))
        set_weight('Arm',influence*(upper-fore))
        set_weight('ForeArm',influence*(fore-hand))
        set_weight('Hand',influence*hand)
    w = np.maximum(w,0.)
    idx = np.argsort(-w,axis=1)[:,:4]
    weight = np.take_along_axis(w,idx,axis=1)
    weight /= weight.sum(axis=1,keepdims=True)
    assert np.isfinite(weight).all()
    return idx,weight


def skeleton(female,hero):
    result={}
    for name,parent,loc,cols in RIG:
        pos = np.array(loc)[[2,1,0]]*1000
        if hero:
            side = -1 if name.startswith('Left') else 1
            span = 153 if female else 178
            if name=='Hips':pos=[0,874,0]
            elif name=='Spine':pos=[0,991,0]
            elif name=='Spine1':pos=[0,1111,0]
            elif name=='Spine2':pos=[0,1237,0]
            elif name=='Neck':pos=[0,1360,0]
            elif name=='Head':pos=[0,1417,14]
            elif name=='HeadTop_End':pos=[0,1652,14]
            elif name.endswith('Shoulder'):pos=[68*side,1337,0]
            elif name.endswith('ForeArm'):pos=[(span+289)*side,1318,0]
            elif name.endswith('Arm'):pos=[span*side,1318,0]
            elif 'Hand' in name:
                pos += [(span+526-752)*side,47,39]
                if name.endswith('Hand'):pos=[side*(span+526),1318,0]
            elif name.endswith('UpLeg'):pos=[92*side,874,0]
            elif name.endswith('Leg'):pos=[92*side,478,0]
            elif name.endswith('Foot'):pos=[92*side,82,0]
            elif 'Toe' in name:pos=[92*side,7,135 if name.endswith('Base') else 183]
        result[name]=(parent,np.array(pos)*.001)
    return result


def armature(label,layout,hero):
    # Reuse animation names on the crowd rigs. Round-trip the bone axes
    # through Blender so the same deformation matrices can be used in Godot.
    data=bpy.data.armatures.new(label)
    obj=bpy.data.objects.new(label,data)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    obj.show_in_front=True
    data.display_type='STICK'
    bpy.ops.object.mode_set(mode='EDIT')
    for name,parent,_,cols in RIG:
        bone=data.edit_bones.new(name)
        bone.head=Vector(layout[name][1][[0,2,1]])
        child=next((key for key,(up,_) in layout.items() if up==name),None)
        if hero:
            bone.tail=Vector(layout[child][1][[0,2,1]]) if child else bone.head+Vector((.0,0,.027))
        else:
            # Godot's crowd bind is +X forward, +Z right. Cyclic axis
            # permutation into Blender preserves its existing bone rolls.
            to_dcc=Matrix(((0,0,1),(1,0,0),(0,1,0)))
            axes=to_dcc @ Matrix(np.array(cols).reshape(3,3).T)
            length=np.linalg.norm(layout[child][1]-layout[name][1]) if child else .026
            bone.tail=bone.head+axes.col[1].normalized()*length
            bone.align_roll(axes.col[2])
        if parent:
            bone.parent=data.edit_bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    basis=Matrix(((1,0,0),(0,0,1),(0,-1,0))) if hero else Matrix(((0,1,0),(0,0,1),(1,0,0)))
    matrices=[]
    for name,parent,*_ in RIG:
        transform=basis.to_4x4() @ data.bones[name].matrix_local
        matrices.append([name,parent,list(transform.translation),list(np.array(transform.to_3x3()).T.flatten())])
    return obj,matrices


def tailor(p, triangles, arm, along, female, hero):
    """Shape the cloth in bind space, without moving any joint or socket."""
    x, y, z = p.T
    side = np.sign(x)
    outer = np.abs(x) - (92 if hero else profile(y,[60,453,845],[112,101,81]))
    fore = z if hero else z-profile(y,[85,300,453,620,845],[-26,-22,3,9,-7])
    # Smooth the tight hollows of the anatomical source at the fitted thigh
    # and let the cloth bridge the back of the knee. Residents also wear
    # shorts so leave their lower legs bare for the runtime tailor.
    start = (232 if female else 111) if hero else 553
    cloth = smooth(start,start+57,y)*smooth(835,744,y)
    back = smooth(14,-46,fore)
    knee = np.exp(-((y-454)/83)**2)
    pressure = (.28+.45*knee*back)*cloth
    bridged = relax(p,triangles,pressure,4)
    p[:,[0,2]] = bridged[:,[0,2]]

    def crease(t, width):
        return np.exp(-(t/width)**2) - .57*np.exp(-((t+1.42*width)/width)**2)

    # Each seam draws the fabric up at a different angle. Raised ridges
    # and their thinner shadow folds trail towards the inner thigh.
    line = y-.42*outer+.13*fore+side*8
    ridges = (4.6*crease(line-704,18)+3.2*crease(line-745+.64*outer,14))
    ridges *= smooth(-22,57,fore)
    bend = y+.21*outer+.27*fore+side*6
    ridges += (4.8*crease(bend-446,15)+3.2*crease(bend-488-.44*outer,18))*(.34+.66*back)
    if hero:
        ridges += 3.7*crease(y+.26*outer-.25*fore-start-62,16)
    # Leave the inner legs clear of one another when crossing in a walk.
    slack = cloth*(.56 if female else .93)*(ridges+3.5+2.1*back*knee)
    radius = np.maximum(28,np.hypot(outer,fore))
    p[:,0] += side*slack*outer/radius*smooth(-69,-17,outer)
    p[:,2] += slack*fore/radius

    # Soften the biceps-to-elbow transition shared by short sleeves and
    # rolled cuffs. Preserve the tips of the elbow and the wrist socket.
    weight = arm*smooth(108,169,along)*smooth(445,341,along)
    weight *= 1.-.72*np.exp(-((along-279)/23)**2)
    relaxed = relax(p,triangles,.38*weight,3)
    p[:,1:] = relaxed[:,1:]


def fit_wrists(p, along, arm, female):
    # Estimate the changing centre of each forearm without assuming that
    # equally spaced samples of the scan occupy equal angular intervals.
    # The last section shares the section and pivot of hand.gdshader.
    scale = .993 if female else 1.058
    for side in (-1,1):
        mask = (p[:,0]*side>0)&(along>410)&(arm>.5)
        q = p[mask,1:] - [1318.,0.]
        t = along[mask]
        stations = np.arange(410.,537.,5.)
        centers = []
        for k in stations:
            a,b = q[np.abs(t-k)<9.].T
            design = np.stack([2.*a,2.*b,np.ones(len(a))],axis=1)
            centers.append(np.linalg.lstsq(design,a*a+b*b*.61,rcond=None)[0][:2]/[1.,.61])
        center = np.stack([np.interp(t,stations,c) for c in np.array(centers).T],axis=1)
        unit = (q-center)/[22.,29.]
        unit /= np.maximum(np.linalg.norm(unit,axis=1,keepdims=True),.001)
        # Distal radius narrows into the joint. The last 9 mm of the
        # socket turn inside the palm even when the wrist bends.
        base = unit*[22.4,29.]*scale
        radius = (1.+.103*smooth(512,452,t)-.48*smooth(526,535,t))
        amount = smooth(410,485,t)[:,None]
        p[mask,1:] += amount*(base*radius[:,None]-q)


def street_arms(p, triangles, arm, prefix):
    # Preserve the underlying sculpt through the forearm. Ease the cuff
    # toward the scanned palm's 60 x 44 mm opening. Stop 20 mm short of
    # the hand ring so the irregular open edge never crosses the wrist.
    for side in [-1,1]:
        span=p[:,0]*side
        mask=(arm>.5)&(span>532.)
        x=span[mask].copy()
        d=p[mask,2]
        h=p[mask,1]
        # Depth and height of the moving wrist centre, in millimetres.
        u=smooth(555.,722.,x)
        a=(d+34+7*smooth(595.,718.,x))/30.
        b=(h-1295+22*smooth(549.,725.,x))/22.
        size=np.maximum(.01,np.hypot(a,b))
        a/=size
        b/=size
        w=(1.05+.12*smooth(715.,575.,x))
        p[mask,2]=d*(1-u)+(-42.+30.*a*w)*u
        p[mask,1]=h*(1-u)+(1274.+22.*b*w)*u
        p[mask,0]=side*(x-34.*smooth(563.,736.,x))
        # Sort along the directed boundary. Godot preserves open edges
        # in both lower-detail index buffers. Negative values stand for
        # the forty vertices added by CitizenTailor after fitting the hand.
        edges=np.vstack([triangles[:,[k,(k+1)%3]] for k in range(3)])
        pairs,first,count=np.unique(np.sort(edges,axis=1),axis=0,return_index=True,return_counts=True)
        boundary=edges[first[(count==1)&(span[pairs[:,0]]>630.)]]
        links=dict(boundary)
        ring=[boundary[0,0]]
        for _ in range(len(boundary)-1):ring.append(links[ring[-1]])
        assert links[ring[-1]]==ring[0] and len(set(ring))==len(ring)
        angle=side*np.arctan2((p[ring,1]-1274.)/22.,(p[ring,2]+42.)/30.)
        start=np.argmin(np.abs(angle))
        ring=np.roll(ring,-start)
        phase=np.unwrap(np.roll(angle,-start))/(2.*np.pi)
        assert np.diff(phase).min()>-.001
        faces=[]
        i=j=0
        while i<len(ring) or j<40:
            faces.extend([ring[i%len(ring)],-1-j%40])
            if j==40 or i<len(ring) and phase[(i+1)%len(ring)]+(i+1==len(ring))<(j+1)/40.:
                i+=1
                faces.append(ring[i%len(ring)])
            else:
                j+=1
                faces.append(-1-j%40)
        np.array(faces,dtype='<i4').tofile(prefix.with_suffix('.left' if side<0 else '.right'))


def build(female, hero, base):
    label=('player_' if hero else 'resident_')+('woman' if female else 'man')
    p,triangles,arm,along=dress(*base,female,hero)
    joints,weights=bind(p,arm,along,female,hero)
    tailor(p,triangles,arm,along,female,hero)
    if not hero:
        street_arms(p,triangles,arm,WORK/label)
    if hero:
        fit_wrists(p,along,arm,female)
        # Rebuild the denim profile below the high waistband. The pockets
        # follow the two main volumes as they roll into the upper thigh.
        # Keep the perineal seam on the pelvis and the front fly in place.
        x,y,z=p.T.copy()
        span=np.abs(x)
        rear=smooth(4,-62,z)*(1.-arm)
        peak=819. if female else 824.
        height=np.exp(-((y-peak)/ (68. if female else 73.))**2)
        breadth=np.exp(-((span-86.)/85.)**2)
        arc=(.46+.54*breadth)*smooth(192.,120.,span)
        seam=.73+.27*smooth(0.,44.,span)
        # A second, broader falloff eases into the hamstring below the
        # pockets, so the lower edge never ends in a hard horizontal shelf.
        lower=np.exp(-((y-752.)/70.)**2)*smooth(840.,800.,y)
        depth=(49. if female else 31.)*height+(14. if female else 7.)*lower
        p[:,2]-=depth*arc*seam*rear
        # Ease the side seam out around the trochanter and back in at
        # the belt. No change to joint anchors, cuffs or knee weights.
        hip=np.exp(-((y-818.)/103.)**2)*smooth(72.,161.,span)
        hip*=smooth(980.,902.,y)*(1.-arm)
        p[:,0]+=np.sign(x)*hip*(17. if female else 5.5)*(.78+.22*rear)
        if female:
            # Pull the lower back in above the belt under the fitted tee.
            waist=np.exp(-((y-1017.)/88.)**2)*(1.-arm)
            p[:,0]-=x*.044*waist
            p[:,2]-=z*.062*waist
    if female and hero:
        # Shape the front of Heartbreaker's rib cage after binding so
        # the shoulder weights and the arm sockets remain unchanged.
        x,y,z=p.T
        chest=smooth(1080,1202,y)*smooth(1340,1208,y)
        chest*=smooth(35,115,z)*smooth(162,102,np.abs(x))*(1.-arm)
        p[:,2]+=chest*(6.+9.*np.exp(-((np.abs(x)-68.)/51.)**2-((y-1195.)/68.)**2))
        p[:,0]+=chest*2.*np.tanh(x/62.)
    # This is a clothed avatar, with the separate animated head, hands
    # and footwear attached at runtime to the matching socket transforms.
    vertices=p*.001
    mesh=bpy.data.meshes.new(label)
    mesh.from_pydata(vertices[:,[0,2,1]].tolist(),[],triangles[:,::-1].tolist())
    mesh.update()
    obj=bpy.data.objects.new(label,mesh)
    bpy.context.collection.objects.link(obj)
    for name,color in [('Indigo',(.035,.062,.116)),('Cotton',(.022,.026,.031)),('Arms',(.61,.39,.26))]:
        mat=bpy.data.materials.new(label+' '+name)
        mat.diffuse_color=(*color,1.)
        mesh.materials.append(mat)
    station=np.where(arm>.5,along,-200)
    sleeve=82 if female else 170
    parts=np.where(p[:,1]<(984 if hero else 842),0,np.where(station>sleeve,2,1))
    mesh.polygons.foreach_set('material_index',np.rint(parts[triangles].mean(axis=1)).astype('i'))
    mesh.polygons.foreach_set('use_smooth',np.ones(len(triangles),dtype=bool))
    rig,matrices=armature(label+' Rig',skeleton(female,hero),hero)
    obj.parent=rig
    rig.location.x=(1.13 if female else -1.13)
    rig.location.y=0. if hero else 2.3
    for i,(name,*_) in enumerate(RIG):
        group=obj.vertex_groups.new(name=name)
        for v,k in zip(*np.where((joints==i)&(weights>0.))):
            group.add([int(v)],float(weights[v,k]),'REPLACE')
    mod=obj.modifiers.new('Deform','ARMATURE')
    mod.object=rig
    # Y-up game positions. Both conversions reverse the winding, matching
    # the clockwise front faces expected by Godot.
    vertex=vertices*[1,1,-1] if hero else vertices[:,[2,1,0]]
    prefix=WORK/label
    np.column_stack([vertex,station*.001]).astype('<f4').tofile(prefix.with_suffix('.verts'))
    triangles.astype('<i4').tofile(prefix.with_suffix('.indices'))
    joints.astype('<i4').tofile(prefix.with_suffix('.bones'))
    weights.astype('<f4').tofile(prefix.with_suffix('.weights'))
    prefix.with_suffix('.rest').write_text(json.dumps(matrices))
    print(label,len(p),len(triangles),'vertices and triangles, bounds',p.min(0).round(),p.max(0).round(),flush=True)


if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for female in [False,True]:
        base=source(female)
        for hero in [True,False]:
            build(female,hero,base)
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(WORK/'Gas City - Body Rigs.blend'), compress=True)
