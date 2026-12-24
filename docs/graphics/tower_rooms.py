"""Eight late-night suites for the high-rise districts, in metres.

The camera looks down a six-metre frontage. Work at the back and at the
window has separate visibility passes with indirect light and contact
shadows from the complete scene. The central passage stays clear for
the two animated residents from shift.py.
"""
import sys
from math import pi, tau, cos, sin, atan2
from night_floors import (ROOT, HERE, shell, swivel, plan, pilaster, COOL, WARM,
                          w, bpy, kit, scene, block, cord, lathe, area, lamp,
                          rail, pendant, set_finish, rnd, WHITE, TILE, LIGHT,
                          TEAK, GOLD, STEEL, INK, METAL, WOOD, WALNUT, GLOW,
                          CLOTH, CUT, seat, houseplant, cup)
from displays import curve, poly, bead, ring, turn_group, PORCELAIN
from tableware import plate

w.WORK = HERE / 'annex'
w.WORK.mkdir(parents=True, exist_ok=True)
JADE = '1f4848'
COPPER = 'b6603a'
CHROME = '83919a'
GRAPHITE = '29313b'
SHELL = 'd4c2a5'
DEEP = '132631'
CORAL = 'd83724'
PULSE = 'a3effc'
BRASS = 'a87d4a'
BOTTLE = '18382e'
CANVAS = 'ece6d6'


def disc(x, y, z, radius, finish, material=0, depth=.026):
    obj = lathe('Disc', 0., 0., 0., [(0., radius*.94), (.18*depth, radius),
                (.87*depth, radius), (depth, radius*.91)], finish, material)
    obj.location = (x, -z, y)
    obj.rotation_euler.x = pi*.5
    return obj


def paneled(x, wid, y, top, tint, z=-1.461, spacing=.116):
    block('Shadow gap', x, (y+top)*.5, z-.032, wid, top-y, .056, INK)
    n = max(2, round(wid/spacing))
    for i in range(n):
        block('Slat', x+wid*((i+.5)/n-.5), (y+top)*.5, z+.007, wid*.8/n,
              top-y, .058, tint, WOOD, .004)


def hanging(x, y, z, radius=.21, warm=True):
    rail((x, y+radius, z), (x, 3.04, z), .008, INK)
    lathe('Cap', x, y+radius*.84, z, [(0., .054), (.07, .054), (.072, .022), (.097, .019)], BRASS, METAL)
    bead('Diffuser', x, y, z, (radius, radius, radius), LIGHT if warm else PULSE, GLOW)
    lamp(x, y-.18, z, 9., radius, WARM if warm else COOL)


def clock(x, y, z, radius, hour, minute):
    disc(x, y, z, radius, GOLD, METAL, .069)
    disc(x, y, z+.064, radius*.93, WHITE)
    for k in range(12):
        a = tau*k/12
        cord('Second marks', (x+sin(a)*radius*.75, y+cos(a)*radius*.75, z+.093),
             (x+sin(a)*radius*.878, y+cos(a)*radius*.878, z+.093), .007, INK)
    for time, size in ((hour/12+minute/720, .53), (minute/60, .76)):
        cord('Clock hand', (x, y, z+.093), (x+sin(time*tau)*radius*size,
             y+cos(time*tau)*radius*size, z+.093), .013, INK, METAL)
    disc(x, y, z+.093, radius*.065, CORAL)


def console(x, y, z, channels=14):
    block('Control surface', x, y+.046, z, channels*.051+.04, .104, .442, GRAPHITE, 0, .014, -.131)
    for k in range(channels):
        a = x+(k-(channels-1)/2)*.051
        pos = rnd.uniform(.0, .133)
        block('Track', a, y+.088, z+.07, .011, .014, .195, INK, 0, .001, -.131)
        block('Fader', a, y+.112-pos*.132, z+pos, .039, .019, .035,
              WHITE if k%4 else 'd85826', 0, .003, -.131)
        block('Meter', a, y+.128, z-.151, .034, .009, .052,
              '44cfac' if k%5 else 'ff5847', GLOW)
        lathe('Rotary knob', a, y+.107, z-.079, [(0., .016), (.032, .014)], STEEL, METAL)


def broadcast():
    shell('Live recording', '263644', (.766, .846, 1.), [(-1.77, 1.73), (1.77, 1.73)])
    for x in [-2.03, 2.03]:
        paneled(x, 1.94, .12, 2.81, WALNUT, spacing=.085)
        for j in range(3):
            block('Sound absorber', x, .625+j*.828, -1.343, 1.329, .752, .151,
                  '323544' if j%2 else '495361', CLOTH, .041)
        hanging(x, 2.29, -.652, .125)
    block('Waveform panel', 0, 1.78, -1.353, 1.772, .916, .164, INK, METAL)
    for j in range(47):
        u = (j-23)/47.
        h = .076+.394*abs(cos(14*u+.23))**1.56*rnd.uniform(.33, 1.27)
        block('Signal', u*1.61, 1.786, -1.264, .019, h, .013, 'fe5632' if j<17 else 'ffcc75', GLOW)
    area(.0, 1.746, -1.121, 12., 1.88, .62, (1., .216, .057), (0, 1.39, .261))
    for s in [-1, 1]:
        block('Cabinet', s*1.673, .664, -1.055, .527, 1.268, .492, INK, METAL, .042)
        block('Monitor', s*1.673, 1.658, -1.055, .472, .733, .391, GRAPHITE, 0, .036)
        for y, r in [(1.526, .178), (1.856, .083)]:
            disc(s*1.673, y, -.864, r*1.11, INK)
            disc(s*1.673, y, -.841, r, SHELL)
            disc(s*1.673, y, -.819, r*.4, INK)
    swivel(0., -.931)
    w.plane = 1
    w.desk(0, .763, .868, 4.794)
    console(-.182, .808, .953, 22)
    for s in [-1, 1]:
        a, b, c = (s*1.743, .84, .831), (s*1.367, 1.577, .942), (s*.765, 1.322, .978)
        for start, end in [(a,b),(b,c)]:
            for d in [-.031,.031]:
                rail((start[0]+d,*start[1:]), (end[0]+d,*end[1:]), .016, INK)
            disc(*end, .062, STEEL, METAL)
        lathe('Microphone', c[0], c[1]-.224, c[2], [(0., .044),(.085, .052),(.086,.041),(.211,.043)], INK)
        curve('Cable', [a, (a[0], .92,.91), (s*1.44,1.325,.92),b,(s*.993,1.295,.98),c], .008, INK)
        w.display(s*1.971, .808, .848)
        cup(s*1.48, .805, 1.072, TEAK)
    houseplant(2.667, .0, .898, 1.913, INK)


def architect():
    shell('Model shop', 'b6b4a6', (.936, .932, 1.), [(-2.131, 1.287), (1.566, 2.456)])
    paneled(-2.171, 1.652, .1, 2.83, TEAK)
    clock(-2.166, 1.979, -1.379, .406, 10, 25)
    # A pin board of plans and a scaled elevation.
    block('Cork', .823, 1.822, -1.49, 3.981, 1.542, .084, '92715d', CLOTH)
    for n in range(5):
        u = .821+(n-2)*.736
        block('Draft', u, 1.824, -1.437, .678, 1.243, .005, '184471', 0, .001)
        for i in range(3):
            x = u+.182*(i-1)
            h = .46+.507*rnd.random()
            for side in [-.072, .072]:
                block('Facade', x+side, 1.393+h*.5, -1.431, .007, h, .004, CANVAS)
            for j in range(round(h/.066)):
                block('Floor', x, 1.391+j*.066, -1.43, .149, .006, .004, '9ed4ed')
        block('Title block', u+.149, 1.285, -1.432, .283, .051, .004, CANVAS)
    w.cabinet(-.012, 5.726, .82)
    for j in range(3):
        u = -1.47+j*1.24
        for k in range(3):
            cord('Drawing roll', (u, .855+k*.041, -.883), (u+.81, .855+k*.041, -.902), .023, WHITE)
        lathe('Pencils', u-.19, .826, -.964, [(0,.059),(.127,.062)], STEEL, METAL)
        for k in range(4):
            rail((u-.20, .93, -.963), (u-.215+rnd.uniform(-.069,.061),1.07,-.963+k*.016), .008, COPPER)
    houseplant(2.59, .821, -1.174, 1.169, WHITE)
    w.plane = 1
    w.desk(0., .774, .996, 5.406)
    block('Estuary', 0., .851, .996, 5.069, .071, .757, JADE)
    for sign in [-1,1]:
        block('Waterfront', sign*1.551, .91, .996, 1.96, .059, .757, WHITE)
        for j in range(13):
            x = sign*(.669+j*.144)
            y = .061+.528*rnd.random()**1.61
            block('City block', x, .94+y*.5, .788, .131, y, .317, SHELL)
            block('Parapet', x, .949+y, .788, .106, .036, .28, TILE)
            if j%4 == 1:
                block('Lantern', x, .99+y, .788, .063, .093, .226, WHITE)
            block('Warehouse', x, .981, 1.235, .125, .09, .136, LIGHT)
        for i in [-1,1]:
            u = i*.376
            for z in [.98, 1.15]:
                block('Bridge tower', u, 1.151, z, .024, .513, .037, COPPER, METAL)
                for j in range(1,9):
                    rail((u,1.39,z),(u+sign*j*.046,1.071,z), .0028, GOLD)
    block('Bridge deck', 0., 1.054, 1.062, 1.929, .034, .204, INK)
    for x in [-1.26,1.26]:
        for s in [-.781,.781]:
            rail((x+s,2.281,.915),(x+s,3.,.915),.007,INK)
        block('Draft light', x,2.299,.915,2.166,.056,.168,INK,METAL)
        block('Light strip', x,2.265,.915,2.116,.015,.148,WHITE,GLOW)
        area(x,2.23,.915,52.,2.121,.163,COOL,(x,.94,.941))


def executive():
    shell('Partner office', '765c47', WARM, [(-1.572,1.527),(1.59,1.527)])
    paneled(0., 3.276, .07, 2.839, WALNUT)
    # Framed city watercolour behind the chair.
    block('Walnut frame', 0., 1.879, -1.338, 2.364, 1.351, .076, BRASS, METAL)
    block('Mat', 0., 1.879, -1.293, 2.312, 1.309, .027, CANVAS)
    block('Paper', 0., 1.879, -1.271, 2.075, 1.104, .021, 'bfa182')
    disc(.557,2.121,-1.261,.187,'ae4634')
    for j in range(18):
        h = rnd.uniform(.166,.643)
        u = (j-8.5)*.111
        block('Silhouette', u, 1.431+h*.5, -1.217, .114, h, .016,
              [GRAPHITE,'445653','6f6154'][j%3])
    for s in [-1,1]:
        x = s*2.323
        block('Recess', x,1.458,-1.421,1.287,2.691,.148,INK)
        for j in range(5):
            y=.164+j*.543
            block('Shelf', x,y,-1.193,1.308,.054,.504,TEAK,WOOD)
            block('Shelf light',x,y-.031,-1.022,1.242,.009,.029,LIGHT,GLOW)
            if j==3:
                houseplant(x+.146*s,y+.027,-1.224,.493,STEEL)
                continue
            for k in range(11-j%2*3):
                a=x-.501+.09*k
                h=rnd.uniform(.281,.437)
                body=rnd.choice([COPPER,JADE,DEEP,'513728','4b5e56'])
                block('Volume',a,y+.027+h*.5,-1.144,.082,h,.334,body)
                block('Gilt spine',a,y+.099,-.974,.071,.012,.009,BRASS,METAL)
        area(x,2.653,-.827,36.,1.084,.286,WARM,(x,.889,-1.479))
    swivel(0.,-.806,'6d3122')
    w.plane=1
    block('Slab',-.08,.813,.716,3.465,.092,.784,WALNUT,WOOD,.035)
    for x in [-1.348,1.182]:
        block('Pedestal',x,.394,.716,.597,.788,.739,TEAK,WOOD,.027)
        for y in [.28,.533]:
            block('Recessed joint',x,y,1.086,.584,.009,.007,INK)
    block('Modesty panel',-.08,.572,.956,2.412,.469,.074,WALNUT,WOOD)
    block('Writing pad',0.,.867,.668,1.039,.016,.527,BOTTLE)
    cup(.651,.871,.693)
    lathe('Lamp foot',-1.211,.865,.709,[(0.,.167),(.032,.154),(.065,.061),(.445,.023)],GOLD,METAL)
    block('Banker shade',-1.211,1.331,.709,.461,.142,.206,'16664d',0,.068)
    lamp(-1.211,1.219,.709,7.2,.111,WARM)
    for j in range(4):
        block('Letter',.076+j*.022,.879+j*.004,.683,.309,.005,.382,WHITE)
    for x in (-2.36,2.34):
        houseplant(x,.0,.737,1.78,INK)



def gym():
    shell('Training floor', '778089', (.9, .915, 1.), [(-2.,1.433),(.0,1.433),(2.,1.433)])
    block('Matting', 0., .004, 0., 6., .014, 3.18, GRAPHITE)
    paneled(.0, 1.526, .16, 2.847, INK)
    clock(.0,2.173,-1.376,.337,7,46)
    for s in [-1,1]:
        for j in range(5):
            x=s*(1.053+.401*j)
            block('Locker', x, 1.391, -1.253, .394, 2.521, .48,
                  '484f57' if s<0 else '254351', METAL, .023)
            block('Vented door', x,1.39,-1.007,.349,2.412,.031,'af5934' if j in [0,4] else 'aab3aa',0,.011)
            for k in range(6):
                block('Vent',x,2.14+.039*k,-.988,.231,.014,.012,INK)
            block('Lock',x+.101,1.409,-.978,.057,.143,.021,INK,METAL)
        x=s*1.864
        for y in (.417,.727,1.023):
            block('Rubber rack',x,y,-.668,2.163,.046,.412,GRAPHITE,METAL,.007)
            for k in range(6):
                a=x-.885+.354*k
                r=(.091+.006*k)*(1.048-.163*y)
                cord('Bar', (a-.127,y+r+.026,-.55), (a+.127,y+r+.026,-.55),.021,STEEL,METAL)
                for j in [-1,1]:
                    cord('Free weight', (a+j*.073,y+r+.026,-.55), (a+j*.139,y+r+.026,-.55),r, INK)
        for j in [-.996,.996]:
            rail((x+j, .0,-.573),(x+j,1.083,-.573),.036,STEEL)
    w.plane=1
    for j in range(3):
        x=(j-1)*1.94
        first=len(kit.group.objects)
        block('Deck',x,.139,.72,.767,.131,1.688,GRAPHITE,0,.051)
        block('Tread',x,.194,.72,.628,.041,1.591,INK)
        for s in [-1,1]:
            a=x+.323*s
            cord('Column',(a,.18,.047),(a,1.208,.211),.043,CHROME,METAL)
            cord('Hand rail',(a,.962,.173),(a,.914,.757),.034,INK)
            block('Runner',a,.22,.705,.047,.018,1.54,COPPER)
        block('Display',x,1.192,.237,.757,.337,.101,INK,0,.043,-.261)
        block('Pace',x,1.211,.294,.54,.116,.011,DEEP,0,.004,-.261)
        for k in range(8):
            block('Level',x+(k-3.5)*.051,1.211,.305,.041,.027+rnd.random()*.048,.008,
                  CORAL if k==7 else PULSE,GLOW)
        turn_group(first,x,.72,-.452)
    houseplant(2.708,.0,1.133,1.466,INK)


def chair(x,z,color,angle):
    first=len(kit.group.objects)
    for a in [-1,1]:
        for b in [-1,1]:
            rail((x+.336*a,.0,z+.306*b),(x+.296*a,.279,z+.266*b),.022,BRASS)
        block('Armrest',x+a*.38,.491,z,.145,.497,.68,color,CLOTH,.062)
    block('Upholstery',x,.353,z,.74,.232,.732,color,CLOTH,.093)
    block('Back',x,.63,z-.258,.753,.649,.157,color,CLOTH,.072,.134)
    block('Cushion',x+.074,.609,z-.126,.413,.319,.139,SHELL,CLOTH,.061,.08)
    turn_group(first,x,z,angle)


def foliage(x,y,z,size,mode):
    if mode==0:
        houseplant(x,y,z,size,rnd.choice([BOTTLE,'214740','603720']))
        return
    lathe('Planter',x,y,z,[(0.,.102),(.024,.108),(.126,.141),(.166,.136)],BOTTLE if mode==1 else TEAK,PORCELAIN)
    if mode==1:
        # A climbing pothos spills over the edge and softens the shelf.
        for trail in range(4):
            phase=tau*rnd.random()
            side=1 if trail%2 else -1
            n=rnd.randrange(8,16)
            def node(u):
                return (x+side*.116+u*.112*side+.064*sin(phase+u*8.7),
                        y+.148+.164*sin(u*pi*1.6)-u*u*size*.476,
                        z+.253*min(1.,4.*u)+.071*sin(phase+3.*u))
            curve('Shoot',[node(j/n) for j in range(n+1)],.004,'40632e')
            for i in range(n):
                cx,cy,cz=node((i+.41)/n)
                d=.075 if i%2 else -.064
                tint=rnd.choice(['2c4b24','405c2a','6e792e','56783e','5c832b'])
                poly('Leaf',[(cx,cy,cz),(cx-d*.122,cy-.036,cz+.022),
                     (cx+d*.35,cy-.073,cz+.046),(cx+d*1.152,cy-.129,cz+.047),
                     (cx+d*1.21,cy-.041,cz+.024),(cx+d*.79,cy+.026,cz+.018)],tint,2)
        return
    for i in range(11):
        h=size*rnd.uniform(.216,.604)
        r=.232*rnd.random()
        angle=2.391*i
        start=(x+.022*sin(angle),y+.109,z)
        end=(x+r*sin(angle),y+.166+h,z+r*cos(angle))
        cord('Stem',start,end,.007,'3b6132')
        if i%4==0:
            bead('Bloom',*end,(.047,.038,.043),'d88b38' if mode==2 else 'bb4332')
        else:
            bead('Leaf',*end,(.066,.137,.034),rnd.choice(['204627','304d3d','427539']),2)


def conservatory():
    shell('Sky garden','182d2b',(.84,1.,.879), [(-1.289,1.827),(1.29,1.827)])
    for i in range(11):
        u=(i-5)*.552
        for j in range(3):
            block('Green wall tray',u,.311+j*.756,-1.324,.545,.141,.362,JADE)
            foliage(u+rnd.uniform(-.091,.091),.383+j*.756,-1.268,
                    rnd.uniform(.497,.923),rnd.choice([0,0,1,1,2,3]) if j else rnd.choice([0,0,2]))
        rail((u,.12,-1.456),(u,2.571,-1.456),.017,TEAK)
    for i in range(5):
        u=(i-2)*1.203
        block('Uplight',u,.15,-.98,.888,.043,.102,LIGHT,GLOW)
        area(u,.235,-.973,41.,.727,.097,(.814,1.,.588),(u,2.19,-1.39))
        hanging(u,2.37+.177*cos(4.32*i),-.558,.169+.034*sin(i*1.4))
    w.plane=1
    for u in [-1.402,1.402]:
        chair(u-.65, .828, '987455', -.29)
        chair(u+.65, .828, '28555b', .29)
        lathe('Pedestal',u,.0,1.145,[(.0,.24),(.043,.23),(.066,.046),(.488,.046)],BRASS,METAL)
        lathe('Table',u,.468,1.145,[(0.,.314),(.014,.331),(.044,.329)],WALNUT,WOOD)
        cup(u+.117,.515,1.174,WHITE)
        houseplant(u-.092,.516,1.068,.297,TEAK)
    houseplant(.0,.0,.464,1.376,TEAK)
    pilaster(-2.872,.737,.174)
    pilaster(2.872,.737,.174)



def screening():
    shell('Color grading', '1c252b', (.651,.771,1.), [(-2.476,.747),(2.476,.747)])
    for s in [-1,1]:
        for j in range(5):
            x = s*(1.907+j*.235)
            block('Bass trap', x, 1.41,-1.367,.22,2.61,.292,'262d39',CLOTH,.028)
        for y in [.824,1.723]:
            x=s*2.292
            block('Studio monitor',x,y,-1.041,.495,.674,.436,INK,0,.041)
            disc(x,y-.068,-.825,.188,GRAPHITE)
            disc(x,y-.068,-.803,.086,STEEL,METAL)
            disc(x,y+.224,-.81,.057,STEEL,METAL)
    # An in-game view from downtown on the grading display.
    block('Cinema display',.0,1.784,-1.317,3.554,1.733,.12,INK,METAL,.037)
    block('Letterbox',.0,1.784,-1.245,3.442,1.612,.018,'071219')
    screen=block('Downtown',.0,1.784,-1.224,2.731,1.536,.026,GRAPHITE)
    mat=bpy.data.materials.new('Night exterior playback')
    mat.use_nodes=True
    screen.data.materials[0]=mat
    nodes=mat.node_tree.nodes
    link=mat.node_tree.links.new
    xyz=nodes.new('ShaderNodeTexCoord')
    sep=nodes.new('ShaderNodeSeparateXYZ')
    uv=nodes.new('ShaderNodeCombineXYZ')
    film=nodes.new('ShaderNodeTexImage')
    film.image=bpy.data.images.load(str(ROOT/'docs/graphics/3.8.30/night-downtown-30.jpg'))
    film.image.pack()
    link(xyz.outputs['Generated'],sep.inputs[0])
    link(sep.outputs['X'],uv.inputs[0])
    link(sep.outputs['Z'],uv.inputs[1])
    link(uv.outputs[0],film.inputs[0])
    model=nodes.get('Principled BSDF')
    link(film.outputs[0],model.inputs['Base Color'])
    link(film.outputs[0],model.inputs['Emission Color'])
    model.inputs['Emission Strength'].default_value=2.36
    for j in range(2):
        for i,tone in enumerate(['dbddd8','d5b96b','50bbc0','71b568','b668a7','d85745','718ac3','242d46']):
            block('Patch',(j*2-1)*1.548,2.388-i*.172,-1.224,.211,.141,.027,tone,GLOW)
    area(.0,1.834,-1.13,69.,3.047,1.067,(.347,.416,1.),(0,.74,1.))
    for x in (-1.365,1.365):
        swivel(x,-.83,'262934')
    w.plane=1
    w.desk(-.174,.736,.909,4.956)
    for x in (-1.798,-.858,.624,1.493):
        w.display(x,.781,.817,4)
    for x in [-1.398,.976]:
        console(x,.779,1.132,16)
    cup(-.267,.785,.988)
    pilaster(2.476,1.212,.223)


def dining():
    shell('Reservations', '554235', WARM, [(-1.872,1.846),(1.87,1.846)])
    w.cabinet(0.,5.814,.913,-1.103)
    for u in range(5):
        x=(u-2)*1.17
        block('Reeded glass',x,1.88,-1.459,1.096,1.738,.092,'955d32',GLOW)
        block('Back bar',x,1.929,-1.418,.986,1.571,.067,DEEP)
        for j in range(3):
            y=1.017+j*.493
            block('Shelf',x,y,-1.235,1.106,.042,.426,TEAK,WOOD)
            block('Bottle light',x,y+.022,-1.304,.922,.01,.039,'ffc363',GLOW)
            for i in range(8):
                if rnd.random()<.137: continue
                r=.044+.012*rnd.random()
                h=.305+rnd.random()*.124
                a=x+(i-3.5)*.126
                body=rnd.choice([BOTTLE,'481b24','5a3017','20473a'])
                lathe('Vintage',a,y+.024,-1.214,[(0.,r*.87),(.022,r),(.59*h,r),(.718*h,.018),(h,.016)],body,2)
                lathe('Paper',a,y+.095,-1.214,[(0.,r+.002),(.098,r+.002)],rnd.choice([SHELL,TEAK,WHITE]))
                lathe('Foil',a,y+h-.012,-1.214,[(0.,.019),(.045,.018)],COPPER,METAL)
        area(x,2.59,-1.,12.,.83,.061,WARM,(x,1.189,-1.5))
    w.plane=1
    for i in [-1,0,1]:
        u=i*1.957
        lathe('Cast base',u,0.,.769,[(0.,.284),(.047,.266),(.129,.066),(.737,.036)],INK,METAL)
        lathe('Round top',u,.724,.769,[(.0,.574),(.056,.581)],WALNUT,WOOD)
        for s in [-1,1]:
            x=u+.673*s
            start=len(kit.group.objects)
            seat(x,.861,'763328')
            turn_group(start,x,.861,-s*pi*.426)
            plate(u+s*.381,.782,.769,1.17)
            a=u+s*.232
            lathe('Stem glass',a,.788,.547,[(0.,.047),(.004,.047),(.009,.003),(.121,.003),
                (.136,.034),(.166,.037),(.204,.034)],'b5cad3',METAL)
            rail((u+s*.31,.793,.959),(u+s*.496,.793,.959),.005,STEEL)
        lathe('Wax',u,.79,.807,[(0.,.031),(.178,.031)],SHELL)
        bead('Flame',u,.986,.807,(.013,.025,.014),'ffe2aa',GLOW)
        lamp(u,1.019,.806,.86,.041,(1.,.469,.131))
        hanging(u,2.149,.626,.222)
    for u in (-.996,.996):
        pilaster(u,1.192,.115)


def photo_studio():
    shell('Photographers', '798893', (.923,.945,1.), [(-2.183,1.072),(1.95,1.129)])
    for j in range(3):
        cord('Backdrop roll',(-2.774,2.264+.158*j,-1.121),(1.326,2.264+.158*j,-1.121),
             .068,[WHITE,COPPER,JADE][j])
    block('Sweep',-.717,1.189,-1.128,3.954,2.186,.032,'9ea5ad',CUT)
    block('Sweep floor',-.717,.019,-.762,3.954,.021,.786,WHITE,CUT)
    for u in [-2.849,1.422]:
        rail((u,.0,-1.111),(u,2.661,-1.111),.026,INK)
    block('Plinth',-.663,.485,-.747,.699,.926,.598,'c7b398',CUT,.041)
    lathe('Ceramic vase',-.661,.95,-.735,[(0.,.116),(.032,.134),(.21,.193),(.317,.151),
          (.425,.074),(.449,.091)],COPPER,PORCELAIN)
    for i in range(13):
        a=i*2.371
        end=(-.66+.374*cos(a),1.63+rnd.random()*.323,-.76+.143*sin(a))
        cord('Stem',(-.661,1.32,-.735),end,.006,JADE)
        bead('Bloom',*end,(.061,.052,.056),rnd.choice([CORAL,'ecb27d','b44e5c']))
    w.library(2.22,1.314)
    w.plane=1
    for s in [-1,1]:
        x=1.864*s
        rail((x,.048,.691),(x,2.167,.691),.022,INK)
        for i in range(3):
            a=i*tau/3
            rail((x,.573,.691),(x+.472*cos(a),.012,.691+.392*sin(a)),.018,INK)
        start=len(kit.group.objects)
        block('Octabox',x,1.92,.639,.846,1.253,.28,GRAPHITE,0,.129)
        block('Diffuser',x,1.92,.483,.783,1.169,.042,WHITE,GLOW,.018)
        turn_group(start,x,.621,s*1.136)
        area(x,1.898,.377,43.,.767,1.128,COOL,(-.67,1.33,-.713))
    for i in range(3):
        a=i*tau/3
        rail((.166,1.1,1.003),(.166+.386*cos(a),.023,1.003+.381*sin(a)),.021,INK)
    block('Camera',.166,1.161,1.,.226,.173,.153,INK,.0,.031)
    disc(.166,1.161,.784,.077,CHROME,METAL,.151)
    block('LCD',.166,1.16,1.082,.126,.09,.013,'457da3',GLOW)
    hanging(2.504,2.26,.794,.141)


ROOMS = [broadcast, architect, executive, gym, conservatory, screening, dining, photo_studio]


def build():
    for make in ROOMS:
        make()
        print('Room', kit.group.name, len(kit.group.objects), flush=True)
        kit.group.hide_render = kit.group.hide_viewport = True
    set_finish()
    camera = bpy.data.cameras.new('Suite')
    camera.type = 'ORTHO'
    camera.ortho_scale = 6.
    lens = bpy.data.objects.new(camera.name, camera)
    scene.collection.objects.link(lens)
    lens.location = (0., -6., 1.5)
    lens.rotation_euler.x = pi*.5
    scene.camera = lens
    scene.render.resolution_x = 768
    scene.render.resolution_y = 384
    scene.cycles.samples = 48
    scene.view_settings.exposure = .42
    w.sets[0].hide_render = w.sets[0].hide_viewport = False
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'docs/graphics/sources/Annex.blend'), compress=True)
    w.sets[0].hide_render = w.sets[0].hide_viewport = True
    for index in [int(value) for value in sys.argv[1:]] or range(len(w.sets)):
        w.render(index)
    print('PASS', len(w.sets), 'office interiors')


if __name__ == '__main__':
    build()
