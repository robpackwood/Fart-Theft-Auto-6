"""BEAN-01. Generate both levels in Blender 4.5, with separate animated parts.
All dimensions in game metres, +X passenger side, +Y up, -Z forward.
Run with the bpy Python environment from the project root.
"""
import sys
from pathlib import Path
from contextlib import contextmanager
from math import cos, sin, pi, tau, exp, sqrt, copysign
import numpy as np

root = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(root / 'docs/overnight'))
import coach
import optics
import coach_cavity
from coach import kit, bpy, bmesh, Vector, loft, beam, mix, ease
from parts import box, lathe, tint, v3, rgb

out = root / '.build-tools/graphics/bean'
out.mkdir(exist_ok=True, parents=True)
paint, glass, trim, lamps, tails = range(5)
blue, black, grille, rubber, nickel, smoke = '1166ea', '121822', '090d12', '222733', 'b7c6d7', '404a59'
drl, bulb, reverse, signal = 'ff0000', '00ff00', '0000ff', 'cd7622'
# These three lenses have the touring car's stepped cut-off and red light pipes.
PROJECTOR, PIPE, TILE = 11, 12, 13
coach.BASE = blue
sides = (-1, 1)
# Upright at the middle of the front seat tracks. The shirt rests against
# the lumbar pad. Keep the head restraint behind the driver’s hair.
FRONT_BACK = -.126


def begin():
    kit.begin()
    normals.clear()


# Orient open body panels explicitly. Closed, bevelled details can use
# Blender's volume test. Store the index order clockwise for the game.
normals = {}


def sheet(rows, direction, colour):
    prev = []
    aim = Vector((direction[0], -direction[2], direction[1]))
    for row in rows:
        vs = [v3(p) for p in row]
        if prev:
            for a, b, c, d in zip(prev, prev[1:], vs[1:], vs):
                f = kit.mesh.faces.new((a, b, c, d))
                f.material_index = tint(colour)
                normals[f] = aim
        prev = vs


def finish(name, hide=False):
    m = kit.mesh
    # Ends of the A-pillars converge at the cowl. Collapse duplicate
    # corners before shading so both the workshop and game have clean caps.
    bmesh.ops.dissolve_degenerate(m, dist=1e-7, edges=list(m.edges))
    bmesh.ops.recalc_face_normals(m, faces=list(m.faces))
    m.normal_update()
    for f, axis in normals.items():
        if f.is_valid and f.normal.dot(axis) < 0:
            f.normal_flip()
    m.normal_update()
    for f in m.faces:
        f.smooth = True
    for e in m.edges:
        if e.is_manifold and e.calc_face_angle() > .64:
            e.smooth = False
    data = bpy.data.meshes.new(name)
    for mat in kit.colors.values():
        data.materials.append(mat)
    m.to_mesh(data)
    m.free()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.hide_set(hide)
    obj.hide_render = hide
    data.update()
    data.calc_loop_triangles()
    colours = list(kit.colors)
    raw = []
    uv = []
    layer = data.uv_layers.active
    for tri in data.loop_triangles:
        if tri.area <= 5e-11:
            continue
        colour = rgb(colours[tri.material_index])
        for i in reversed(tri.loops[:]):
            x, y, z = data.vertices[data.loops[i].vertex_index].co
            normal = data.corner_normals[i].vector
            a, b, c = normal if normal.length_squared > .98 else tri.normal
            raw.append((x, z, -y, a, c, -b, *colour))
            if layer:
                uv.append(layer.data[i].uv[:])
    array = np.array(raw, dtype='<f4')
    assert len(raw) and np.isfinite(array).all()
    array.tofile(out / (name + '.tri'))
    if layer:
        coords = np.asarray(uv, dtype='<f4')
        assert len(coords) == len(raw) and np.isfinite(coords).all()
        assert (coords[:, 0] >= 3.).all(), name + ' has an unmapped lamp'
        coords.tofile(out / (name + '.tri.uv'))
    if name.endswith(('Rim0','Rim1')):
        from wheel_finish import bake
        bake(out / (name + '.tri'))
    print(name, len(raw)//3)
    return obj


def run(points, width, colour, height=None):
    for a, b in zip(points, points[1:]):
        beam(a, b, width, height or width, colour)


def steps(a, b, count):
    return [mix(a, b, i/count) for i in range(count+1)]


def width(z):
    return .959 + .035*exp(-((abs(z)-1.318)/.49)**2) - .076*ease(1.81, 2.28, abs(z))


def belt(z):
    return .894 - .174*(1-ease(-2.28, -1.09, z)) + .093*ease(-.1, 2.12, z)


def arch(z):
    d = abs(abs(z)-1.318)
    if d <= .38:
        return .332+sqrt(max(0, .38**2-d*d))
    return mix(.332, .148, ease(.38, .447, d))


def skin(x, y, z):
    # Continuous return from bumper to front quarter and rear haunch.
    u = abs(x)/width(z)
    wrap = .156*u**3+.043*u**8
    chin = .034*exp(-((y-.369)/.106)**2)-.064*(1-ease(.145, .285, y))
    return Vector((x, y, z+copysign(1, z)*(chin-wrap)*ease(1.79, 2.28, abs(z))))


def registration_panel(x, y):
    # Clear the entire 514 x 180 mm bracket. The lower bumper is pressed
    # out from under the plate, with a soft swage flowing into each wing.
    side = abs(x)
    pocket = (1-ease(.258, .365, side)) * ease(.468, .55, y) * (1-ease(.716, .792, y))
    sill = .039*exp(-((y-.462-.054*side)/.079)**2)*(1-ease(.45,.76,side))
    shoulder = .019*exp(-((y-.673+.073*side)/.088)**2)*ease(.273,.436,side)*(1-ease(.698,.88,side))
    return sill + shoulder - .027*pocket


def end(d, x, y, relief=0):
    if d > 0:
        relief += registration_panel(x, y)
    return skin(x, y, d*2.28)+Vector((0, 0, d*relief))


def flank(s, z, y, offset=0):
    w = width(z)
    fold = y-.69-.04*z
    dip = .032*exp(-((y-.423-.053*z)/.105)**2)
    arc = .014*exp(-((sqrt((abs(z)-1.318)**2+(y-.332)**2)-.402)/.023)**2)
    depth = .013+.017*exp(-((fold-.032)/.042)**2)-.06*(1-ease(.145,.345,y))
    x = w + (depth+arc-dip)*(1-ease(1.88,2.28,abs(z)))
    return skin(s*(x+offset),y,z)


def hood(x, z):
    # Paired power creases flow out of the cowl. The cut at the bottom
    # of the windshield meets this surface and the belt at both corners.
    t = abs(x)/.79
    line = .61+.2*ease(-2.28,-1.16,z)
    ridge = .028*exp(-((t-line)/.087)**2)*ease(-2.28,-2.04,z)*(1-ease(-1.39,-1.16,z))
    return skin(x, belt(z)+.036*(1-t*t)+ridge, z)


def section(s, z, n):
    h = belt(z)
    y = h-.062+.043*exp(-((abs(z)-1.318)/.54)**2)
    rows = [flank(s,z,t) for t in steps(arch(z),y,n)]
    p = rows[-1]
    for u in steps(0, pi/2, max(3,n//2))[1:]:
        x = mix(abs(p.x),.79,1-cos(u))
        rows.append(skin(s*x,mix(y,h,sin(u))+.007*sin(u*2),z))
    return rows


def arch_stations(n):
    sections = [-2.28,-1.16,0,1.68,2.28]
    for s in sides:
        sections.extend(s*(1.318+.38*cos(a)) for a in steps(0,pi,n))
        for d in sides:
            sections.extend(s*(1.318+d*t) for t in (.401,.427,.448))
    sections.extend(t for t in steps(-2.28,2.28,n*2) if abs(abs(t)-1.318)>.452)
    return sorted(set(round(x,6) for x in sections))


def pull_handle(s, z, lod):
    # A cupped dark backing and a gently arched, two-ended handle.
    # Follow the beltline all the way to the rear quarter panel.
    def at(u, v, depth):
        y = .716 + .045*(z+u) + v
        return flank(s, z+u, y, depth)

    base = [(-.097,.004),(-.082,.026),(-.042,.034),(.042,.034),(.082,.025),(.097,.004)]
    cup = [[at(u,-h,.002), at(u,-h*.8,.009), at(u,h*.8,.009), at(u,h,.002)]
           for u,h in base]
    loft(cup,black)
    # The grip rises off the back plate between the two feet.
    stations = [(-.09,.008),(-.077,.021),(-.054,.032),(.047,.034),(.072,.026),(.089,.009)]
    if lod:
        stations = stations[::2]+stations[-1:]
    profile = [(-.01,-.009),(-.014,-.004),(-.011,.005),(.005,.008),(.013,.004),(.013,-.006)]
    loft([[at(u,y+.005,depth+dx) for y,dx in profile] for u,depth in stations],smoke)
    if not lod:
        sheet([[at(u,.01,depth+.0085),at(u,.015,depth+.0065)]
               for u,depth in stations[1:-1]],(s,.35,0),nickel)


def body(lod, role):
    n = 5 if lod else 15
    zz = arch_stations(10 if lod else 24)
    if role == paint:
        for s in sides:
            sheet([section(s,z,n) for z in zz], (s,.85,0), blue)
        xx=steps(-.79,.79,n*2)
        for d in sides:
            zs = [z for z in zz if z>=1.68] if d>0 else [z for z in zz if z<=-1.16]
            sheet([[hood(x,z) for x in xx] for z in zs],(0,1,0),blue)
            z = d*2.28
            # Close the ends against exactly the same hood and side profiles.
            edge = section(-1,z,n)[n:]+[hood(x,z) for x in xx[1:-1]]+list(reversed(section(1,z,n)[n:]))
            levels = steps(0,1,n)
            if d>0:
                # The coarser mesh still follows the shoulder of the recess.
                levels = sorted(set(levels+[.36,.43,.48,.666,.70,.735,.766]))
            sheet([[end(d,p.x,mix(.148,p.y,t)) for p in edge] for t in levels],(0,0,d),blue)
    if role == trim:
        box((0,.152,0),(1.62,.055,4.24),black)
        for s in sides:
            lip = [flank(s,z,arch(z)) for z in zz]
            sheet([[p, p-Vector((s*.337,0,0)), Vector((p.x-s*.337,.132,p.z))] for p in lip],(s,-1,0),black)
            run(lip,.009,black)
            box((s*.933,.166,0),(.151,.082,1.756),black,.014)
            for z in (-.021,.729):
                pull_handle(s,z,lod)
            if lod:continue
            run([(s*1.004,.187,-.84),(s*1.009,.176,.44),(s*1.006,.201,.843)],.006,nickel)
            for z in (-.876,.122,.882):
                shoulder=section(s,z,15)[15:]
                line=[flank(s,z,y,.003) for y in steps(.253,shoulder[0].y,18)]
                line.extend(p+Vector((s*.003,.002,0)) for p in shoulder[1:])
                run(line,.0038,grille)
            run([flank(s,z,.253,.003) for z in steps(-.876,.882,18)],.004,grille)
            for z in (-.793,-.753,-.713):
                run([flank(s,z+.03*t,.651-.105*t,.006) for t in steps(0,1,4)],.01,black)
            for d in sides:
                run([flank(s,z,arch(z)+.012,.003) for z in zz if abs(z-1.318*d)<.38],.006,rubber)
            if s>0:
                pts=[flank(s,1.706+.089*cos(a),.797+.079*sin(a),.002) for a in steps(0,tau,32)]
                run(pts,.003,rubber)
        if not lod:
            for s in sides:
                run([hood(s*(.62+.144*t),mix(-2.255,-1.165,t))+Vector((0,.003,0)) for t in steps(0,1,24)],.004,black)

def roof(u,z):
    # A single tangent through the A pillar, a shallow arch over the
    # passengers and a raked backlight ending in a short deck.
    q=min(1,max(0,min((z+1.16)/.68,(1.68-z)/1.09)))
    q*=1+.22*(1-q)
    rise=max(0,1-((z-.055)/.535)**2)
    p=hood(.79*u,z)
    return Vector((p.x-.161*q*u,mix(p.y,1.391+.046*rise-.042*u*u,q),
                   z+.046*(1-u*u)*q*max(-1,min(1,(z-.055)/.535))))


def pane(s,z,t):
    a,b=hood(s*.79,z),roof(s,z)
    return a.lerp(b,t)+Vector((s*.034*(b.y-a.y)*sin(pi*t),0,0))


def cabin_shell(lod, role):
    bounds=[-1.16,-1.106,-.536,-.48,.085,.162,.59,.65,1.32,1.626,1.68]
    zs=sorted(set(bounds+[z for z in steps(-1.16,1.68,16 if lod else 47)
                          if min(abs(z-b) for b in bounds)>.01]))
    for a,b in zip(bounds,bounds[1:]):
        zlist=[z for z in zs if a<=z<=b]
        mat=glass if a in (-1.106,.65,1.32) else paint
        if role==mat:
            sheet([[roof(t,z) for t in steps(-1,1,8 if lod else 24)] for z in zlist],
                  (0,1,0),blue if role==paint else '415370')
        for s in sides:
            for lo,hi in ((0,.047),(.047,.902),(.902,1)):
                side=paint if hi==1 or a>=1.32 or b<=-1.106 else trim if a==.085 or lo==0 else glass
                if role==side:
                    sheet([[pane(s,z,t) for t in steps(lo,hi,3 if hi==.902 and not lod else 1)]
                           for z in zlist],(s,0,0),[blue,'415370',black][side])
    for s in sides:
        if role in (paint,trim):
            coach.mirror(s,(1.011*s,1.032,-.795),pane(s,-.81,.25),role)
        if role==trim:
            span=[z for z in zs if -1.106<=z<=1.32]
            for t in (.047,.9):
                edge=[pane(s,z,t)+Vector((.004*s,0,0)) for z in span]
                run(edge,.011,black)
                if not lod and t<.5:
                    run([p+Vector((.009*s,.003,0)) for p in edge],.004,nickel)
            run([pane(s,1.32,t) for t in steps(.04,.91,6)],.012,black)
            if not lod:
                for z in (-1.104,-.537,.65,1.62):
                    run([roof(s*t,z) for t in steps(0,1,12)],.008,rubber)
    if role==trim:
        loft([[(-w,h,z),(w,h,z),(w*.82,h+t,z),(-w*.82,h+t,z)]
              for z,h,w,t in [(.314,1.397,.009,.034),(.403,1.394,.038,.059),(.517,1.379,.028,.109)]],black)


def strip(d, row, colour, depth, lip=.006):
    # Paired flanges on a lamp housing, wrapped across the bumper.
    rings=[]
    # Tall intakes must follow the full curvature of the bumper between
    # their upper and lower edges, especially over the central impact bar.
    full=max(h for _,_,h in row)
    if street:
        # Below a pixel on the street model. Keep the visible contour
        # and omit the hidden back of each lamp or grille.
        sample=row[::3]+[row[-1]] if len(row)>6 else row
        if sample[-2]==sample[-1]:
            sample.pop()
        sheet([[end(d,x,y+t*h,depth) for t in steps(-.5,.5,1+int(full/.071))]
               for x,y,h in sample],(0,0,d),colour)
        return
    count=1+int(full/.026)
    for x,y,h in row:
        r=min(h*.21,.005)
        edge=[(-h/2,-lip),(-h/2,-.002)]
        edge.extend((v,0) for v in steps(-h/2+r,h/2-r,count))
        edge.extend([(h/2,-.002),(h/2,-lip)])
        rings.append([end(d,x,y+v,depth+w) for v,w in edge])
    loft(rings,colour)


@contextmanager
def lens(kind, mapping):
    # Each insert has a separate island in the same UV layout as the
    # fleet. Use signed local coordinates on both sides of the car.
    mesh = kit.mesh
    layer = mesh.loops.layers.uv.verify()
    first = len(mesh.faces)
    yield
    mesh.faces.ensure_lookup_table()
    for face in mesh.faces[first:]:
        for loop in face.loops:
            co = loop.vert.co
            u, v = mapping(abs(co.x), co.z)
            loop[layer].uv = (kind * 4. + u, v)


def light_strip(kind, d, row, colour, depth, lip):
    # Normalise across the taper, including the lip around each insert.
    x0, y0, h0 = row[0]
    x1, y1, h1 = row[-1]

    def local(x, y):
        t = (x - abs(x0)) / (abs(x1) - abs(x0))
        return 2*t-1, (y-mix(y0, y1, t))*2/mix(h0, h1, t)

    with lens(kind, local):
        strip(d, row, colour, depth, lip)


def badge(d, y, lift):
    # The enamel roundel has a low-relief six on the face.
    p=end(d,0,y,lift)
    lathe([(-d*.018,0,''),(-d*.018,.045,black),(0,.045,smoke),(d*.002,.041,nickel),
           (d*.002,.038,nickel),(d*.001,.036,black),(d*.001,0,black)],24,p,'z')
    pts=[(.012,.024),(.002,.024),(-.014,.004),(-.014,-.016),(-.007,-.023),
         (.009,-.023),(.015,-.017),(.015,-.006),(.009,0),(-.012,0)]
    run([p+Vector((x*d,h,d*.004)) for x,h in pts],.003,nickel)


def nose(lod,role):
    if role==trim:
        # Framed central intake with folded lips, an inner screen and
        # alternating rows of chamfered, open hexagonal cells.
        strip(-1,[(x,.397,.31-.08*(abs(x)/.56)**5) for x in steps(-.56,.56,22)],grille,.014,.018)
        for k in sides:
            strip(-1,[(x,.397+k*(.153-.04*(abs(x)/.56)**5),.022) for x in steps(-.56,.56,24)],smoke,.033,.021)
        if not lod:
            for j in range(-3,4):
                for i in range(-12,13):
                    x=(i+.5*(j%2))*.044
                    h=.397+.0377*j
                    if abs(x)>.536 or abs(h-.397)>.122-.034*(abs(x)/.56)**5:continue
                    # Join one top half of each cell to the next row.
                    run([end(-1,x+.025*cos(a),h+.025*sin(a),.026)
                         for a in steps(pi/6,7*pi/6,3)],.00155,smoke)
        strip(-1,[(x,.614,.082-.041*(abs(x)/.45)**2) for x in steps(-.45,.45,16)],black,.018,.021)
        badge(-1,.617,.038)
        strip(-1,[(x,.172+.036*(abs(x)/.86)**4,.058) for x in steps(-.86,.86,32)],black,.082,.154)
    for s in sides:
        def sweep(xa,xb,base,rise,depth,tip,n=10):
            return [(s*mix(xa,xb,t),base+t*rise,mix(depth,tip,t)) for t in steps(0,1,n)]
        if role==trim:
            strip(-1,sweep(.402,.88,.599,.033,.105,.137),black,.021,.027)
            strip(-1,sweep(.833,.873,.629,.003,.079,.071),smoke,.03,.012)
            strip(-1,sweep(.623,.834,.365,.028,.198,.274),grille,.035,.044)
            strip(-1,sweep(.574,.605,.392,.002,.237,.176),rubber,.035,.036)
            if not lod:
                for y in (.317,.371,.425):
                    strip(-1,sweep(.625,.834,y,.014,.013,.017),smoke,.051,.025)
                strip(-1,sweep(.63,.84,.223,.026,.015,.011),nickel,.04,.015)
        if role==lamps:
            light_strip(optics.GUIDE,-1,sweep(.407,.869,.638,.043,.012,.017),drl,.036,.014)
            light_strip(optics.GUIDE,-1,sweep(.414,.449,.634,-.066,.014,.012,3),drl,.036,.018)
            light_strip(optics.GUIDE,-1,sweep(.449,.469,.568,.001,.012,.009,2),drl,.036,.015)
            light_strip(optics.INDICATOR,-1,sweep(.813,.866,.615,.005,.045,.057,4),signal,.042,.019)
        for k,x in enumerate((.527,.646,.759)):
            y=.592+.008*k
            if role==trim and not lod:
                rings=[]
                for r,depth in [(.046,.009),(.046,.031),(.041,.037),(.035,.036),(.031,.022)]:
                    rings.append([end(-1,s*x+r*cos(a),y+r*sin(a),depth) for a in steps(0,tau,24)[:-1]])
                loft(rings,smoke,False)
                run(rings[2]+[rings[2][0]],.0017,nickel)
            if role==lamps:
                with lens(PROJECTOR, lambda X, Y: ((X-x)/.034,(Y-y)/.034)):
                    loft([[end(-1,s*x+r*cos(a),y+r*sin(a),depth) for a in steps(0,tau,12 if lod else 28)[:-1]]
                          for r,depth in [(.034,.015),(.031,.027),(.028,.034),(.021,.038),(.012,.040)]],bulb)


def tail(lod, role):
    if role==trim:
        strip(1,[(x,.811+.03*x*x,.139) for x in steps(-.87,.87,30)],black,.023,.03)
        badge(1,.808,.041)
        strip(1,[(x,.237,.218-.047*abs(x)) for x in steps(-.862,.862,28)],black,.051,.12)
        # Low kick-up spoiler, kept clear of the rear windscreen.
        loft([[(x,.98-.04*x*x,2.182-.14*x*x),(x,.96-.04*x*x,2.244-.14*x*x),
               (x,1.043-.027*x*x,2.272-.14*x*x),(x,1.05-.027*x*x,2.252-.14*x*x),
               (x,1.026-.027*x*x,2.157-.14*x*x)] for x in steps(-.823,.823,24)],rubber)
        if not lod:
            for x in (-.46,-.326,-.163,0,.163,.326,.46):
                box((x,.202,2.308),(.016,.172,.119),smoke,.006)
            for x in (-.78,-.39,.39,.78):
                lathe([(0,0,''),(0,.014,rubber),(.005,.014,smoke),(.006,0,black)],14,end(1,x,.445,.002),'z')
    for s in sides:
        if role==trim:
            strip(1,[(x*s,.4+.025*x,.025) for x in steps(.594,.856,9)],'a91a2b',.015,.021)
            for x in (.602,.758):
                p=end(1,x*s,.246,.094)
                lathe([(-.17,.069,''),(-.006,.069,smoke),(0,.065,nickel),(.001,.058,nickel),
                       (-.012,.054,rubber),(-.08,.051,black),(-.08,0,grille)],18 if lod else 32,p,'z')
            if not lod:
                strip(1,[(s*x,.523+.051*x,.012) for x in steps(.36,.822,15)],rubber,.013)
        if role==tails:
            with lens(PIPE, lambda x,y: ((x-.4565)/.4005,(y-.84-.052*x*x)/(.009+.004*x))):
                strip(1,[(s*x,.84+.052*x*x,.018+.008*x) for x in steps(.056,.857,23)],drl,.036,.012)
            for i in range(4):
                x=.436+.097*i
                light_strip(TILE,1,[(s*x,.78+.011*i,.021),(s*(x+.076),.788+.011*i,.032)],drl,.038,.017)
            # Third brake light in the lower backlight.
            with lens(optics.BAR, lambda x,y: (x/.222,0.)):
                run([roof(s*t,1.449)+Vector((0,.005,.008)) for t in steps(0,.222,5)],.009,drl)
        if role==lamps:
            light_strip(optics.BACKUP,1,[(s*x,.772,.017) for x in steps(.224,.393,4)],reverse,.031,.014)
            light_strip(optics.INDICATOR,1,[(s*.814,.824,.031),(s*.858,.831,.034)],signal,.038,.017)

def rim(lod):
    begin()
    n=32 if lod else 72
    lathe([(-.074,.215,''),(-.069,.221,black),(.094,.221,smoke),(.105,.218,nickel),
           (.108,.214,'ecf1fb'),(.103,.209,smoke),(.103,.201,black),(.099,.197,nickel),
           (-.074,.197,rubber),(-.074,.215,black)],n)
    lathe([(.013,0,''),(.014,.17,black),(.03,.17,rubber),(.034,.164,'555a63'),
           (.034,.158,'868c96'),(.034,.123,'767c87'),(.035,.103,'959ba4'),
           (.036,.09,black),(.046,.085,smoke),(.047,0,black)],n)
    lathe([(.051,0,''),(.06,.073,black),(.081,.07,smoke),(.095,.055,rubber),
           (.103,.032,nickel),(.106,.03,'173b7d'),(.106,0,'0e4174')],n)
    for i in range(10):
        a=tau*i/10
        if not lod:
            for j in range(4):
                r=.156-.012*j
                t=a-.071*j
                lathe([(.033,0,''),(.035,.0042,rubber),(.0355,0,black)],6,(0,r*cos(t),r*sin(t)))
        if i%2==1:
            lathe([(.082,0,''),(.094,.012,black),(.108,.008,nickel),(.109,0,smoke)],
                  6,(0,.048*cos(a),.048*sin(a)))
            continue
        for side in sides:
            # Forked spokes with a dark pocket and a milled front edge.
            for face in ([False] if lod else [False,True]):
                blade=[]
                for r,t,w,d in [(.047,.083,.014,.093),(.093,.091,.016,.111),
                                (.15,.17,.011,.117),(.204,.254,.014,.102)]:
                    angle=a+side*t
                    if face:
                        w*=.59
                        d+=.002
                    blade.append([(x,r*cos(angle)-k*sin(angle),r*sin(angle)+k*cos(angle)) for x,k in
                                  [(d,w),(d,-w),(d-.004,-w*1.18),(d-(.006 if face else .029),-w),
                                   (d-(.006 if face else .029),w),(d-.004,w*1.18)]])
                loft(blade,'d1d8df' if face else '566073')
    if not lod:
        lathe([(.079,0,''),(.122,.005,rubber),(.124,0,nickel)],8,(0,.167,.096))
    return finish('Rim'+str(lod),bool(lod))


def cushion(x,z,sections,colour):
    # Superelliptic foam sections, height, half-width, depth and recline.
    rings=[]
    for y,w,d,sweep in sections:
        ring=[]
        for j in range(24):
            a=tau*j/24
            dx=copysign(abs(cos(a))**.63,cos(a))
            dz=copysign(abs(sin(a))**.68,sin(a))
            ring.append((x+w*dx,y,z+sweep+d*dz))
        rings.append(ring)
    loft(rings,colour)


def interior():
    begin()
    hide='222938'
    mesh='394254'
    thread='80b9ec'
    for s in sides:
        x=.434*s
        for z in (FRONT_BACK,.795):
            # A continuous inset with raised shoulder and thigh bolsters.
            cushion(x,z,[(.454,.181,.155,-.188),(.47,.218,.215,-.18),(.513,.244,.245,-.194),
                          (.552,.24,.25,-.198),(.578,.202,.232,-.201),(.584,.165,.221,-.2)],hide)
            cushion(x,z,[(.56,.161,.204,-.2),(.579,.159,.218,-.204),(.598,.133,.206,-.196),
                          (.604,.108,.177,-.189)],mesh)
            cushion(x,z,[(.529,.16,.07,-.042),(.627,.204,.08,-.036),(.819,.216,.083,-.003),
                          (.956,.216,.077,.01),(1.026,.184,.069,.023),(1.06,.131,.06,.032),
                          (1.071,.11,.042,.036)],hide)
            cushion(x,z,[(.609,.103,.04,-.088),(.652,.132,.035,-.093),(.829,.142,.029,-.066),
                          (.952,.127,.03,-.049),(1.012,.084,.016,-.031)],mesh)
            for side in sides:
                cushion(x+side*.17,z,[(.546,.035,.081,-.064),(.675,.065,.124,-.067),
                        (.791,.063,.115,-.038),(.918,.055,.102,-.013),(.991,.04,.073,.016),
                        (1.029,.023,.039,.031)],hide)
                cushion(x+side*.177,z,[(.538,.048,.195,-.194),(.576,.055,.213,-.21),
                        (.617,.051,.192,-.195),(.637,.035,.159,-.19),(.649,.016,.098,-.17)],hide)
                line=[(x+side*w,h,z+depth) for w,h,depth in
                      [(.161,.61,-.183),(.167,.675,-.192),(.17,.791,-.154),(.17,.918,-.117),
                       (.158,.99,-.059),(.128,1.036,-.014)]]
                run(line,.0031,thread)
                beam((x+side*.058,1.038,z+.038),(x+side*.058,1.151,z+.035),.006,.006,nickel)
            cushion(x,z,[(1.09,.083,.042,.033),(1.098,.121,.059,.031),(1.13,.139,.073,.021),
                          (1.198,.133,.073,.014),(1.226,.116,.057,.004),(1.235,.086,.039,.003)],hide)
            box((x-s*.221,.661,z-.116),(.039,.084,.042),black,.006)
            box((x-s*.221,.702,z-.116),(.031,.011,.031),'c33527',.004)
        box((s*.767,.661,.618),(.102,.457,1.006),hide,.041,segments=3)
        box((s*.711,.788,.649),(.02,.024,.843),nickel,.009)
        box((s*.708,.73,.616),(.037,.041,.753),'1b5091',.008)
    box((0,.405,.123),(1.546,.053,1.798),hide,.018)
    box((0,.742,.787),(.465,.476,.195),hide,.071,segments=3)
    box((0,.586,-.273),(.294,.177,.63),hide,.035,segments=3)
    box((0,.693,-.19),(.263,.073,.386),mesh,.034,segments=4)
    box((0,.704,-.557),(.232,.036,.161),nickel,.012)
    box((0,.721,-.557),(.209,.024,.144),rubber,.011)
    beam((-.034,.721,-.553),(-.034,.793,-.54),.015,.015,smoke)
    cushion(-.034,-.54,[(.775,.024,.024,0),(.818,.031,.047,0),(.827,.026,.038,0)],hide)
    for i in range(4):
        box((.043,.736,-.602+i*.029),(.024,.005,.009),thread if i==0 else nickel)
    box((0,.783,-1.013),(1.54,.142,.225),hide,.047,segments=3)
    box((-.426,.884,-.884),(.054,.068,.194),black,.025,segments=2)
    finish('Touring')

    # Local origin and axis match the animated hand grips in rider_clothes.
    begin()
    rings=[]
    for a in steps(0,tau,56):
        rings.append([((.15+.015*cos(b))*cos(a),(.138+.015*cos(b))*sin(a),.016*sin(b))
                      for b in steps(0,tau,12)[:-1]])
    loft(rings,hide,False)
    for a in (0,pi,-pi/2):
        beam((0,0,0),(.144*cos(a),.133*sin(a),0),.016,.018,smoke)
        beam((0,0,.016),(.129*cos(a),.12*sin(a),.016),.01,.003,nickel)
    lathe([(-.026,0,''),(-.018,.054,black),(.016,.057,hide),
           (.023,.047,hide),(.023,.02,nickel),(.024,.017,blue),(.024,0,black)],32,axis='z')
    box((0,.139,0),(.016,.029,.032),'548bda',.006)
    wheel=finish('Steering')
    wheel.location=(-.4256,.755,.9185)
    wheel.rotation_euler.x=-.362


if __name__=='__main__':
    for lod in (0,1):
        street=bool(lod)
        for role, name in enumerate(('Enamel','Glazing','Fittings','Projectors','Stop')):
            begin()
            body(lod,role)
            cabin_shell(lod,role)
            nose(lod,role)
            tail(lod,role)
            finish(name+str(lod),bool(lod))
        casting=rim(lod)
        if not lod:
            for i,(s,d) in enumerate([(1,-1),(1,1),(-1,-1),(-1,1)]):
                part=casting if not i else casting.copy()
                if i:bpy.context.collection.objects.link(part)
                part.location=(s*.85,d*1.318,.332)
                part.scale=(s*1.23,1.065,1.065)
    coach_cavity.workshop(out, '')
    interior()
    # The game uses vertex colour as a control code for the lights.
    # Show their daytime physical appearance in the Blender source.
    for obj in bpy.context.scene.objects:
        if obj.name.startswith('Projectors'):
            for c in (drl,bulb,reverse):
                slot=obj.material_slots[tint(c)]
                slot.link='OBJECT'
                lens=kit.colors[c].copy()
                lens.diffuse_color=(.15,.23,.32,1) if c==bulb else (.75,.86,.96,1)
                slot.material=lens
    for c,mat in kit.colors.items():
        mat.metallic=.74 if c in (nickel,blue,smoke) else .12
        mat.roughness=.195 if c in (nickel,blue) else .4
    bpy.ops.wm.save_as_mainfile(filepath=str(root/'docs/graphics/sources/Bean01.blend'),compress=True)
