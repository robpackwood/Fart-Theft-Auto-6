"""Blender shape keys and comb pass for the two playable heads."""
from pathlib import Path
import sys
import bpy
import numpy as np
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'portraits'))
import likeness
from sculpt import smooth, unit

def sculpt(controls, part, woman):
    p = likeness.fit(controls,part,woman)
    x,y,z = p.T*1000.
    u = np.abs(x)
    side = np.tanh(.18*x)
    def area(a,b,w,h):
        return np.exp(-((u-a)/w)**2 - ((y-b)/h)**2)
    face = smooth(22,78,z)*np.isin(part,[0,7])
    # Move the eyelid, globe, iris and lashes together. Pull back the inner
    # corner and lower the outside of his brow to follow the painted pose.
    eyes = smooth(42,73,z)*np.isin(part,[0,1,2,4])
    eye = area(31,112,21,12)*eyes
    brow = area(33,128,25,10)*eyes
    dy = eye*(.45 if woman else -.4) + brow*(.63 if woman else -.91)
    dx = eye*side*(.27 if woman else .72)
    dz = -.8*eye + brow*(.54 if woman else 1.14)
    # Keep the expression deltas in the new space. The two cheeks do not
    # lift by exactly the same amount when the mouth corners turn upward.
    corner = area(26,46,12,12)
    dimple = area(31,49,4.8,7.3)
    lip = area(0,43,22,7)
    arch = area(43,80,22,18)
    hollow = area(50,52,16,18)
    tip = area(0,74,13,10)
    if woman:
        # Keep the cheeks soft and the jaw continuous. The grin key
        # supplies the lift, so the bind shape rests with relaxed corners.
        # The underlying likeness includes the forward bulge and inward
        # turn of the cheek in the smiling cover pose. Relax the lower
        # part in the bind shape. The live smile can now lift it once.
        dx += side*face*(.88*arch + .64*area(51,39,24,27) - 1.62*corner)
        dz -= face*(4.22*area(39,56,24,24)+1.86*area(31,78,24,18))
        dy += face*(.52*arch + .27*side*corner + .67*area(0,10,29,16))
        dz += face*(.48*arch + .95*hollow + .65*dimple + .62*lip
                    - 1.21*area(2,12,20,12))
    else:
        # Open the transition from temple to zygoma and give the chin a
        # flatter bottom edge. Keep the mouth closed on the relaxed key.
        dx += side*face*(.96*arch-1.32*hollow+1.48*corner+.64*area(10,71,9,10))
        dy += face*(1.33*arch + (1.39+.36*side)*corner-.55*lip
                    +1.54*area(0,10,24,15)-.5*area(27,14,14,11)+.67*tip)
        dz += face*(1.11*arch-.77*hollow-.97*dimple+.63*lip-1.74*tip
                    +1.26*area(7,69,8,6)+1.22*area(18,17,16,14))
    # Light-catching turn under the lower lip and soft crease beside the nose.
    dz += face*(-.67*area(0,31,16,4.8) + .42*area(0,37,17,3.4)
                - .47*area(18+.50*(68-y),59,3.2,12))
    # Register the middle third against the front study. Bring the mouth
    # and upper and lower teeth along together so speech stays articulated.
    mouth = smooth(29,72,z)*np.isin(part,[0,5,7])
    if woman:
        # Separate the philtrum and nasal base. A broad transition
        # through the bridge avoids a hard shelf above the lip.
        dx += side*face*(-1.14*area(13,73,8,13) - 1.4*area(37,21,12,16))
        dy -= mouth*(1.17*area(0,46,38,17) + .55*corner)
        dy += face*(1.73*area(44,29,25,19) + 3.18*area(4,74,17,14))
        dz += face*(-4.63*area(1,79,14,14) - 1.2*area(9,89,13,14)
                    + .82*area(20,49,16,14) - 1.15*area(41,59,16,17))
        dy += eyes*(.35*area(20,129,13,7) + 1.52*area(41,129,14,8)
                   + .76*area(42,113,13,12))
        # Bring the upper neck in behind the mandible, blending into
        # the original collar ring so it follows the existing armature.
        throat = (part==0)*smooth(-84,-26,y)*smooth(34,-3,y)*smooth(55,30,z)
        dx -= .105*x*throat
        dz -= .095*z*throat
    else:
        # A slightly shorter nose, relaxed lids, and the cheek rising into
        # the outer lid. Keep the flat plane at the underside of the jaw.
        dy += mouth*(3.8*area(0,43,54,25) + .53*side*corner)
        dy += face*(3.26*area(0,74,22,15)+2.24*area(0,8,34,15))
        dx += side*face*(2.8*area(48,65,25,30) + 1.68*area(58,88,21,23)
                         - 1.37*area(36,21,15,15) - 1.55*area(27,42,15,9))
        dz += face*(3.22*area(41,61,22,22) + 1.46*area(32,91,18,9)
                    - 1.45*area(0,78,12,16) - .83*dimple + .89*area(3,39,19,5))
        dy += eyes*(-2.31*area(33,128,27,9) - .63*area(48,109,9,11))
        dz += eyes*1.52*area(37,100,19,8)
    # Refine the profile as well as the frontal landmarks. Carry the
    # nose from bridge to tip, leaving the wings behind it. The same
    # continuous field is sampled for each key and its normal Jacobian.
    if woman:
        dz += face*(5.9*area(1,79,11.7,12) + 1.55*area(13,76,7,8)
                    + 1.83*area(3,93,10,18) - 1.77*area(7,61,17,10))
        dx += face*side*(1.01*area(10,74,9,12) + 1.52*area(28,46,13,13))
        dy -= face*(1.46*area(1,75,12,10) + .66*area(14,74,8,9))
        # Narrow the wings and taper their transition into the bridge.
        # Leave the eye sockets, upper lip and glasses supports in place.
        nasal = face*smooth(77,95,z)
        dx -= nasal*side*(2.41*area(12,74,9.8,10.1)+.88*area(7,88,8.8,13))
        dz += nasal*(.54*area(3,78,6,9)-.66*area(15,76,7,9))
        dy += nasal*(.46*area(12,72,7,7)-.35*area(2,74,7,10))
        # Let the cheeks turn gradually into the jaw. Bring the point
        # of the chin under the lower lip in the three-quarter view.
        dx += face*side*(1.68*area(51,50,18,26) + .8*area(25,20,14,12))
        dz += face*(3.51*area(0,16,24,15) + 2.61*area(37,41,22,18)
                    + 1.98*area(43,75,22,18))
        dy += mouth*(1.32*area(25,46,17,13) - .28*area(0,44,15,10))
        # Follow the cheekbones into a softer oval below the mouth.
        # Round the point of the chin without moving the jaw hinge.
        jaw = (part==0)*smooth(7,54,z)*smooth(15,37,u)
        dx -= jaw*side*(1.54*area(49,37,22,26)+.41*area(34,22,15,20))
        # Roll the chin from its centre under the lower lip up into the
        # jaw. Spread the turn over the underside as well as the front.
        dy += face*(-.48*area(0,11,21,14)+.87*area(30,15,20,21))
        dz += face*(3.01*area(0,30,21,10)-.68*area(21,20,15,11))
        dz += face*(1.4*area(34,57,23,16)+1.22*area(45,83,20,16))
        # The upper cheek supports the lower lid. Shape the two together
        # to keep the lid margin touching the eye as it closes.
        dz += face*(.71*area(24,98,16,10)+.34*area(41,101,15,8))
        orbit = eyes*area(31,111,21,11)
        dx += side*orbit*(-.62+.088*(u-31))
        dy += orbit*(.094*(u-31)+.62) + eyes*.97*area(40,128,14,9)
        # Lift both mouth corners gently through to the cheek in neutral.
        # The jaw key remains free to lower the centre on a vowel.
        dy += mouth*(1.84*corner+.64*area(14,47,21,11))
        dx += mouth*side*.93*corner
        dz += face*(.63*area(4,53,16,5)+.57*area(8,42,16,5))
    else:
        dz += face*(6.6*area(0,77,10,11) + 1.71*area(0,92,10,19)
                    - 3.1*area(13,73,6.8,9) - 1.43*area(8,55,22,12))
        dx -= face*side*(1.58*area(11,74,10,11) + .6*area(19,77,8,14))
        dy += face*(1.63*area(0,74,11,11) - .77*area(14,72,7,9))
        # Lift the inner rim of the alae and round the two nasal domes.
        # Keep the opening distinct from the groove above the upper lip.
        dy += face*(1.47*area(10,69,5.2,6.1) - 1.05*area(0,67,6.4,7.8))
        dz += face*(1.83*area(4,75,7.4,7.4) - 1.12*area(10,69,5.4,5.2))
        # Broaden the jaw at its angle, with a flat chin and a soft
        # turn below the cheek. Keep his stubble attached throughout.
        jaw = np.isin(part,[0,7])*smooth(-9,33,z)
        dx += side*jaw*(3.79*area(55,38,21,24) + 1.48*area(47,62,18,24))
        dz += face*(2.76*area(53,45,18,19) + 1.53*area(13,17,21,14))
        dy += face*(2.58*area(0,9,38,17) + 1.26*area(24,12,18,14))
        dy -= mouth*(1.17*area(27,46,15,12) + .84*side*corner)
        dz += face*(1.11*dimple+.45*area(32,53,10,12))
        dy += eyes*(1.74*area(19,129,18,9) + .83*area(32,111,19,7)
                    - 1.37*area(47,116,13,10))
    # Follow the orbital rim from the inner tear trough to the cheek.
    # No displacement at the lid margin or across the moving lashes.
    malar = area(37,94,18,8.4)
    trough = area(23,100-.35*(u-23),11,4.8)
    dz += face*((.34 if woman else .84)*malar - (.11 if woman else .37)*trough)
    # Turn the outer tails down toward the temples and blend the roots
    # into the brow ridge. Keep the raised arch off centre.
    brows = (part==2)*smooth(41,79,z)
    dy -= brows*(1.42*smooth(38,55,u)+.91*smooth(27,14,u))
    dz -= brows*(.34+.35*smooth(30,51,u))
    # Keep the skin, stubble and expressions attached as the cheek
    # rolls into the jaw. Distances are millimetres in bind space.
    socket = eyes*area(31,112,17,10)
    if woman:
        dy += socket*(.095*(y-112) - .046*(u-31))
        dx += side*socket*(.043*(u-31))
        dy -= eyes*(.91*area(26,130,17,8)+.43*area(43,131,10,7))
        dy += mouth*(.74*corner+.08*lip+.22*corner*side)
        dx += side*mouth*(.64*corner+.16*lip)
        dz += face*(.34*area(6,51,9,4)+.41*area(1,41,11,5)
                    +.91*area(0,62,5.4,7)-.21*dimple+1.17*arch)
        dx -= side*face*(.76*area(51,51,19,21)+.72*area(45,33,17,16))
        dy -= face*(.18*area(3,75,12,9)+.25*area(12,73,9,9))
        dz -= face*(1.82*area(2,78,9,11)+.63*area(42,48,16,16))
    else:
        dx -= side*face*(2.24*area(50,43,19,20)+1.12*area(29,22,16,12))
        dz += face*(1.61*area(3,18,24,13)-1.63*area(47,53,20,20)
                    -1.27*area(15,76,8,7)+1.05*area(9,67,6,5))
        dy += eyes*(1.29*area(40,128,16,8)+.081*(y-112)*area(32,112,19,9))
        dy -= eyes*.78*area(31,103,14,6)
        dy += mouth*(.72*side*corner-.48*area(8,48,17,7))
        dy -= face*(1.53*area(0,11,24,12)+1.03*area(6,76,13,9))
        dx += side*mouth*1.04*corner
    # Refine the lid fold, infraorbital rim and central lip groove in the
    # same continuous field as the action keys. Keep the lash roots seated.
    rim = eyes*area(32,102,18,6)
    fold = eyes*area(32,120,18,4.4)
    dz += (.61 if woman else .85)*rim - .48*fold
    dz += face*(.46*area(4.1,57,2.7,5.8)-.31*area(0,58,2.6,5.6))
    if woman:
        # Round the turn under the eyes and move the chin back under the
        # lips. Break the mirrored upward hook at the mouth corners.
        dx += side*face*(1.36*area(42,47,20,23)-.47*area(10,74,6.7,10))
        dy += mouth*((-.21+.07*side)*corner+.12*area(1,45,13,8))
        dz += face*(1.49*area(41,84,20,18)+1.24*area(32,60,18,18)
                    -1.61*area(0,19,24,15)-.66*area(4,77,9,11))
        dy += face*(.72*area(0,71,10,8)-1.41*area(8,18,23,15))
        dy += eyes*(.88*area(42,111,13,10)-.51*area(20,111,10,9))
        dz -= .79*eyes*area(28,127,24,9)
    else:
        dx -= side*face*(1.43*area(48,45,17,22)+.55*area(14,76,8,10))
        dy += mouth*((.68*side-.43)*corner+.23*lip)
        dy -= eyes*(.65*area(27,132,19,10)+.37*side*brow)
        dz += face*(.93*area(34,86,19,13)-1.13*area(52,46,20,16)
                    +.87*area(0,72,10,11)+.75*area(7,19,19,11))
    # Shape the visible arc as one field over the globe, moving eyelids
    # and lashes. Round the lower lid into the cheek instead of carving
    # a sharp trough. Relax the resting corners before applying the grin.
    mid = area(30,112,19,9)
    lower_lid = area(31,105,15,4.9)
    outer_lid = area(44,112,10,8)
    if woman:
        dy += eyes*(.53*lower_lid - .81*outer_lid + .26*mid)
        dz += eyes*(.74*lower_lid - .33*area(30,118,15,4))
        dy += mouth*(.67*area(15,47,10,9) - (.35+.52*side)*corner)
        dx -= side*mouth*.92*corner
        dz += face*(.65*area(29,48,8,7)+.74*area(39,90,20,10))
    else:
        dy += eyes*(.69*outer_lid + .24*mid)
        dz += face*(.87*area(34,94,20,5) - .83*area(31,100,17,4.5))
        dy += mouth*((.14-.82*side)*corner+.38*area(13,45,11,7))
        dx -= side*mouth*.61*corner
        dz += face*(.74*area(30,49,8,10)+.57*area(8,44,13,6))
    # Work on both base volume and guide mesh so the style holds at distance.
    hair = np.isin(part,[3,6,8,9])
    crown = smooth(153,222,y)*hair
    if woman:
        ends = smooth(32,-176,y)*hair
        flow = .042*y + .034*z + .018*x
        dx += 3.*side*crown + ends*(5.3*np.sin(flow)+3.1*side)
        # Part the sweep off centre and vary the lift above the ear.
        sweep = smooth(35,92,z)*smooth(124,183,y)*hair
        dx += sweep*(7.1 + 2.1*np.sin(.079*y))
        dy += sweep*(-1.79 + 1.19*np.sin(.088*x+.027*z))
        # Bring the heavier sweep across the parting, keeping the looser
        # section behind the far temple and out of the eye opening.
        fringe = hair*smooth(51,83,z)*smooth(121,162,y)*smooth(225,188,y)
        dx -= fringe*(5.3+2.7*np.sin(.067*y))
        # Roll a wave over the part instead of lifting all the temple
        # hairs at once. Keep the hairline behind the raised eyebrow.
        parting = np.exp(-((x-21)/19)**2 - ((y-181)/25)**2)
        dx += fringe*parting*4.7
        dy -= fringe*parting*4.4
        dy += fringe*(3.1*smooth(-32,19,x)-5.4*area(39,156,26,30)*smooth(0,-34,x))
        dz += fringe*(3.74+1.16*np.sin(.16*x+.081*y))
        # Vary the depth of the waves from temple to shoulder. Move
        # both the solid underlayer and the narrow ribbons together.
        fall = hair*smooth(130,38,y)*smooth(51,91,u)
        turn = y*.054+z*.031+side*1.9
        dx += fall*(4.38*np.sin(turn) + 2.13*np.cos(turn*1.86))
        dz += fall*(3.25*np.cos(turn) - 3.2*side)
        dy += 3.3*crown - ends*(5.+4.*np.sin(.071*x+.022*z))
        dz += ends*4.*np.sin(flow+.9) - 1.45*crown
    else:
        pompadour = crown*smooth(-45,76,z)
        # Fit the crest to the temple on the part side. The shell and
        # the groom share this field down to their roots.
        temple = hair*smooth(27,67,z)*smooth(135,174,y)*smooth(207,186,y)*smooth(-27,-56,x)
        dx += pompadour*9.7 + 4.1*temple
        dy -= temple*5.3
        # Lift small groups along the part rather than a uniform crest.
        roll = pompadour*smooth(170,220,y)
        dy += roll*(2.82*np.sin(.132*x+.056*z)+1.47*np.sin(.237*x+.11*z))
        dz += roll*1.36*np.cos(.121*x+.07*z)
        dy += pompadour*(.78+3.05*np.sin(.075*x+.034*z+.48)) - crown*4.6
        dz += pompadour*(3.8+1.59*np.cos(.113*x))
        # Compress the sides below his part and open the sweep at the crest.
        taper = hair*smooth(47,85,u)*smooth(199,148,y)
        dx -= side*4.28*taper
        dx += 4.7*roll
        dy += roll*(3.53+1.9*np.sin(.084*x-.013*z))
        dz -= roll*5.1
    if woman:
        # A high, asymmetric part and a broad S bend on the heavy side.
        # Fan out behind the neck so the long ends clear the collar.
        curtain = hair*smooth(165,64,y)*smooth(46,80,u)
        heavy = smooth(0,-50,x)
        dx += curtain*side*(1.34+3.44*heavy+3.81*np.sin(.031*y+side))
        dz += curtain*(3.7*heavy-4.06*side+4.27*np.cos(.032*y))
        # Slope the part into the forehead and loosen the short sections
        # that used to end in one horizontal row above the shoulder.
        fringe_end = hair*smooth(57,3,y)*smooth(-128,-48,z)*smooth(36,72,u)
        dy -= fringe_end*(24.4 + 7.2*np.sin(.091*x+.046*z))
        dz -= fringe_end*(12.+3.*np.sin(.072*y))
        dy -= fringe*(3.74+3.13*heavy)*smooth(207,175,y)
        dy -= ends*(7.8+3.6*heavy+4.*np.cos(.083*x))
        # Keep the long rear section inside the half-metre portrait bounds.
        dy += 21.0*hair*smooth(-134,-238,y)
        dz -= ends*10.5*smooth(20,-34,z)
        dx -= 4.7*crown*heavy
        dy += crown*(2.75+3.75*heavy)
        # The dense shoulder cut used to end in a straight line. Taper its
        # outer locks toward the back, retaining a shorter face framing layer.
        layers = hair*smooth(62,-51,y)*smooth(-155,-63,z)*smooth(91,35,z)*smooth(34,77,u)
        ribbon = np.sin(.079*x+.041*z+.42*np.sin(.055*z))
        dy -= layers*(10.1+3.8*ribbon+3.1*heavy)
        dz -= layers*(10.7+2.7*ribbon)
        dx += side*layers*(5.6+2.3*ribbon)
        # Ease the crest through the off-centre part.
        dy -= 3.1*crown*smooth(-60,35,z)
        dz += fringe*1.85*np.cos(.093*x)
    return p + np.column_stack((dx,dy,dz))*.001


def finish_singer(base, normals, tris, keys):
    """Relax the lower face in mesh space, preserving the lip and eyelid rims."""
    from scipy.sparse import csr_matrix
    x, y, z = base.T*1000.
    u = abs(x)
    def patch(a,b,w,h):
        return np.exp(-((u-a)/w)**2 - ((y-b)/h)**2)
    # Separate adjacent folds by walking along the actual mesh. A spatial
    # blur here would weld the two lips and pull the lower lid into the eye.
    i, j = tris.ravel(), np.roll(tris,-1,axis=1).ravel()
    weight = 1./np.maximum(.00025,np.linalg.norm(base[i]-base[j],axis=1))
    graph = csr_matrix((weight,(i,j)),shape=(len(base),len(base)))
    graph = graph+graph.T
    density = np.asarray(graph.sum(axis=1))
    def mean(a):
        return (graph@a)/np.maximum(1.,density)
    jaw = smooth(18.,67.,z)*smooth(-2.,15.,y)*smooth(73.,31.,y)
    cheeks = patch(39,57,25,30)*smooth(43.,79.,z)
    tip = patch(4,79,14,10)*smooth(103.,113.,z)
    protect = smooth(18.,36.,u)+smooth(7.,16.,abs(y-48))
    mask = np.maximum(.81*jaw,.71*cheeks)*np.minimum(1.,protect)
    mask *= smooth(95.,82.,y)*(1.-patch(8,70,12,7))
    mask = np.maximum(mask,.48*tip)
    def relax(points):
        out = points.copy()
        for _ in range(20):
            out += .48*mask[:,None]*(mean(out)-out)
        return out
    finished = relax(base)
    actions = [relax(base+delta)-finished for delta in keys]
    # Round the corners of the resting mouth along the cheek. Use the
    # same displacement for the two lip rims so speech can still close.
    side = np.tanh(x/12.)
    lips = smooth(83.,99.,z)
    outer = lips*patch(25,51,10,11)
    roll = lips*patch(8,55,13,4)
    cheek_pad = patch(39,55,18,19)*smooth(48.,87.,z)
    finished[:,0] -= .00162*side*outer
    finished[:,1] += .00054*roll - (.00068+.00039*side)*outer
    finished[:,2] += .00091*outer + .00038*roll + .00086*cheek_pad
    # The alar wings turn in just below the glasses. Soften the dark
    # turn on their underside while leaving the bridge intact.
    wing = patch(12,76,6,7)*smooth(97.,104.,z)
    finished[:,0] -= .00057*wing*side
    finished[:,2] += .00028*wing
    mask = np.maximum(mask,np.maximum.reduce((roll,outer,wing,cheek_pad)))
    # A smile changes the shape of the pad under the cheekbone as well
    # as the corners. The lip centre and lower jaw retain their seal.
    grin = actions[1]
    lift = patch(36,65,19,18)*smooth(58.,91.,z)
    corner = patch(27,49,12,12)*smooth(85.,98.,z)
    grin[:,0] -= .00029*side*corner
    grin[:,1] += .00245*lift+(.00216+.00034*side)*corner
    grin[:,2] += .00131*lift-.00049*corner
    # Re-evaluate the normal at the polished surface, using the same
    # winding as the packed normal offsets for blink, smile and speech.
    a,b,c = finished[tris].transpose(1,0,2)
    area = np.cross(c-a,b-a)
    n = np.zeros_like(base)
    for index in tris.T:
        np.add.at(n,index,area)
    n = unit(n)
    n = unit(.67*n+.33*mean(n))
    blend = np.clip(mask*1.76,0.,1.)[:,None]
    normal = unit(normals*(1.-blend)+n*blend)
    assert np.isfinite(normal).all() and np.max(abs(finished-base)) < .004
    return finished, normal, actions


def hairline(actor):
    """Short, fine ribbons. Project their roots onto the final forehead."""
    from scipy.interpolate import LinearNDInterpolator
    woman = actor == 'singer'
    data = np.fromfile(likeness.OUT/(actor+'.vertices'),'<f4').reshape(-1,10)
    scalp = data[(data[:,8]==0)&(data[:,1]>.118)&(data[:,2]>.024),:6].astype(float)
    scalp[:,:3] *= 1000.
    surface = LinearNDInterpolator(scalp[:,:2],scalp[:,2:])
    rng = np.random.default_rng(721 if woman else 376)
    # A few close strands share a growth direction. The fine hairs
    # nearest the brows are shorter, with a smaller radius at both ends.
    groups, steps = (253 if woman else 173), 9
    count = groups*3
    def cluster(lo,hi):
        return rng.uniform(lo,hi,(groups,1)).repeat(3,axis=0)
    def spread(lo,hi):
        return rng.uniform(lo,hi,(count,1))
    root = np.linspace(-55.,55.,groups).repeat(3)[:,None]+spread(-.52,.52)
    if woman:
        height = np.interp(root, np.arange(-60.,61.,10.),
            [129,140,149,157,162,166,169,170,168,164,156,144,130])
        # Small locks depart from the hairline at different heights
        # and follow a single asymmetrical parting.
        height += 1.53*np.sin(.154*root+.48) + .56*np.cos(.33*root)
        direction = np.tanh((root-15.)*.41)
        sweep = direction*cluster(4.,12.)
        lift = cluster(6.,14.)
    else:
        height = 188.+2.7*np.sin(.081*root+.2)+.65*np.cos(.216*root)
        height += 4.*smooth(17.,42.,abs(root))-42.*smooth(36.,79.,abs(root))
        direction = np.tanh((root+26.)*.38)
        sweep = direction*cluster(1.,8.)
        lift = cluster(8.,17.)
    t = np.broadcast_to(np.linspace(0.,1.,steps),(count,steps))
    fine = spread(0.,1.)**3
    offset = cluster(-2.4,1.9)+spread(-1.6,1.4)-2.1*fine
    if woman:
        # Soften the short edge with finer, low-running wisps. Keep the
        # centre part a little higher than the sweeping sides.
        feather = np.minimum(1.,abs(root-15.)/16.)
        offset += cluster(-1.92,1.12)-fine*(.89+2.42*feather)
        offset += 1.21*np.sin(.288*root+1.7)+.84*np.cos(.79*root)
        sweep += fine*feather*direction*6.8
        sweep *= .81+.61*spread(0.,1.)
    bend = np.sin(np.pi*t)
    x = root + (sweep+spread(-1.5,1.5))*t**1.35 + bend*cluster(-1.1,1.3)
    y = height + offset + lift*(1.-.34*fine)*t + bend*cluster(.0,2.4)
    hit = surface(x,y)
    valid = np.isfinite(hit).all(axis=(1,2))
    assert valid.mean()>.93
    n = unit(hit[valid,:,1:].reshape(-1,3)).reshape(-1,steps,3)
    line = np.stack((x,y,hit[:,:,0]),axis=2)[valid]
    # Start below the skin, arch over the temple and disappear inside the
    # dense comb. Use surface normals so profiles stay attached, too.
    height = -.24 + bend*spread(.89,2.58) + t*t*spread(.0,2.6)
    line += height[valid,:,None]*n
    axis = unit(np.gradient(line,axis=1).reshape(-1,3))
    normal = n.reshape(-1,3)
    lateral = unit(np.cross(normal,axis))
    radius = spread(.056,.179)*(1.-.42*fine)*(.38+.62*bend**.46)*(1.-.96*t**4)
    if woman: radius *= .74-.21*fine
    ends = line.reshape(-1,1,3) + (radius[valid].reshape(-1,1)*lateral)[:,None,:]*np.array([-1.,1.])[None,:,None]
    shade = spread(.0,1.)+.0*t
    v = np.zeros((len(axis)*2,10),dtype='<f4')
    v[:,:3] = ends.reshape(-1,3)*.001
    v[:,3:6] = normal.repeat(2,axis=0)
    v[1::2,6] = 1.
    v[:,7] = t[valid].ravel().repeat(2)
    v[:,8] = 8 if woman else 9
    v[:,9] = shade[valid].ravel().repeat(2)
    # CUSTOM0.w == 2 distinguishes fine roots from the full-length comb.
    tangents = np.column_stack((axis,np.full(len(axis),2.))).repeat(2,axis=0)
    base = np.arange(0,len(v),2).reshape(-1,steps)[:,:-1].ravel()
    tris = (base[:,None]+np.array([0,2,1,1,2,3])).reshape(-1,3)
    print(actor,'hairline',valid.sum(),'root guides')
    return v,tris,tangents


def arrange_singer(p, v, field, groom):
    """Part the thirteen swept guide sections at the shoulder."""
    # Each solid lock has 51 rings of 11 points. The groom follows the
    # same order with 11 two-sided ribbons per lock. Move whole sections.
    section = (field[:,3]<0) & (v[:,8]==(8 if groom else 3))
    shape = (13,11,51,2) if groom else (13,1,51,11)
    ids = np.flatnonzero(section).reshape(shape)
    assert np.allclose(v[ids,7],np.linspace(0.,1.,51)[None,None,:,None])
    # The five middle locks are rooted in front of the ear. Their tips
    # lie on the shirt. Keep the other eight on the rear shoulder.
    front = ids[5:10]
    field[front,3] = -2.
    t = v[front,7]
    wave = np.sin(14.*t+np.arange(5)[:,None,None,None]*.41)
    contact = smooth(.34,.82,t)
    ends = smooth(.63,1.,t)
    path = p[front].copy()
    path[...,0] += .013*wave*smooth(.17,.49,t)-.005*contact
    path[...,1] += (.019+.013*wave)*ends
    path[...,2] += contact*(.019+.006*wave)
    # Taper the outer third of each section around its moving centreline.
    mid = path.mean((1,3),keepdims=True)
    path = mid + (path-mid)*(1.-.58*ends[...,None])
    tangent = unit(np.gradient(path,axis=2))
    reverse = np.sum(field[front,:3]*tangent,axis=-1)<0
    tangent[reverse]*=-1
    field[front,:3] = tangent
    p[front] = path


def comb(p, v, channels, woman):
    # Each sampled ribbon has a constant strand id and two sides. Use one
    # bend per guide, tapered at the root. Lift sparse flyaways, varying
    # their widths and tips without breaking up the mass of the haircut.
    select = v[:,8] == (8 if woman else 9)
    pairs = p[select].reshape(-1,2,3)
    center = pairs.mean(axis=1)
    t = v[select,7][::2].astype(float)
    ids = np.cumsum(t==0)-1
    assert ids[0]==0 and np.allclose(t,v[select,7][1::2])
    rng = np.random.default_rng(381+int(woman))
    seed = rng.uniform(-1,1,(ids[-1]+1,5))[ids]
    stray = seed[:,0]>.77
    n = unit(v[select,3:6].reshape(-1,2,3).mean(axis=1))
    tangent = channels[0][select,:3][::2]
    lateral = unit(np.cross(n,tangent))
    curve = np.sin(np.pi*t)
    high = smooth(.04,.27,t)
    wave = np.sin(9.*t+seed[:,2]*3.)
    lift = (1.2+seed[:,3]+stray*3.2)*curve + high*wave*.6
    sway = (seed[:,4]*1.41+wave*(.71+1.86*stray))*high
    if woman:
        sway += seed[:,1]*smooth(.25,1.,t)*6.2
        lift += stray*3.7*t + 2.6*curve*np.sin(.071*center[:,0]*1000+4.*t)
    # Comb small groups together, varying only individual tips. A
    # tapered offset along the tangent breaks up the cut at the ends.
    varying = np.sin(t*(8.8+2.9*seed[:,0])+seed[:,4]*4.3)
    lift += (1.38 if woman else 1.04)*curve*varying + 1.58*stray*curve
    sway += (2.36 if woman else 1.55)*high*seed[:,3]*varying
    tip = smooth(.52,1.,t)*seed[:,2]*(11.4 if woman else 3.1)
    if woman:
        side_lock = smooth(.034,-.074,center[:,1])*smooth(-.182,-.073,center[:,2])
        sway += 3.4*side_lock*np.sin(6.*t+seed[:,1]*2.9)
        tip += side_lock*smooth(.42,1.,t)*(7.3+10.8*seed[:,3])
    else:
        # Small groups following the brushed crest, finer at the temples.
        crest = smooth(.143,.206,center[:,1])*smooth(-.063,.046,center[:,2])
        lift += crest*curve*(1.1+2.1*np.sin(75.*center[:,0]+3.*t))
        sway += crest*high*2.6*np.sin(59.*center[:,2]+seed[:,3]+4.2*t)
    shift = (lift[:,None]*n + sway[:,None]*lateral + tip[:,None]*tangent)*.001
    width = (.84+.15*seed[:,2]-.275*stray)*(1.-.59*smooth(.64,1.,t))
    p[select] = ((center+shift)[:,None,:]+(pairs-center[:,None,:])*width[:,None,None]).reshape(-1,3)
    # Recompute the tangent from the styled centreline for anisotropic hair.
    line = center+shift
    diff = np.diff(line,axis=0)
    diff[ids[1:]!=ids[:-1]]=0
    axis = unit(np.vstack((diff,[0,0,0]))+np.vstack(([0,0,0],diff)))
    axis[np.sum(axis*tangent,axis=1)<0]*=-1
    channels[0][select,:3] = np.repeat(axis,2,axis=0)
    print('Groom',ids[-1]+1,'guides',len(np.unique(ids[stray])),'flyaways')


if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    likeness.OUT=likeness.RAW.parent/'detail'/'players'
    likeness.OUT.mkdir(exist_ok=True,parents=True)
    for name in ('finger','singer'):
        for groom in (False,True):
            likeness.build(name,groom,sculpt,comb,hairline,
                           polish=finish_singer if name=='singer' else None,
                           arrange_hair=arrange_singer if name=='singer' else None)
    bpy.ops.wm.save_as_mainfile(filepath=str(likeness.OUT/'Leads.blend'),compress=True)
