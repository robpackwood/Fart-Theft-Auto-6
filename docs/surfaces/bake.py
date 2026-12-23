"""Bake the seamless surface library with Blender Cycles, in linear data space."""
from pathlib import Path
import sys
import bpy
import numpy as np
import math

ROOT = Path(__file__).resolve().parents[2]
WORK = ROOT / '.build-tools' / 'surfaces'
WORK.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 1
scene.render.bake.margin = 0
scene.render.threads_mode = 'FIXED'
scene.render.threads = 8
bpy.ops.mesh.primitive_plane_add()
plane = bpy.context.object


def node(kind, label, x, y):
    n = nodes.new('ShaderNode' + kind)
    n.label, n.location = label, (x, y)
    return n


def wire(value, socket):
    if isinstance(value, (int, float)):
        socket.default_value = value
    else:
        graph.links.new(value, socket)


def op(kind, a, b=0., label=''):
    x = max((s.node.location.x for s in (a,b) if hasattr(s,'node')), default=-500)
    m = node('Math', label, x+193, -186*(len(nodes)%9))
    m.operation = kind
    wire(a,m.inputs[0])
    wire(b,m.inputs[1])
    return m.outputs[0]


def level(source, gain, pivot=.5):
    return op('ADD',op('MULTIPLY',op('SUBTRACT',source,pivot),gain),.5)


def noise(label, scale, detail=3., roughness=.53, distortion=.0, stretch=(1.,1.)):
    n = node('TexNoise',label,-248,-360*(len(fields)))
    n.noise_dimensions='4D'
    xyz, w = coords, fourth
    if stretch != (1.,1.):
        # Adjust both radii independently. Long streaks and brushed
        # fibres still have perfect seams and a circular noise domain.
        vector = node('CombineXYZ','Grain direction',-509,n.location.y)
        for i in range(3):
            wire(op('MULTIPLY',circles[i],stretch[i//2]),vector.inputs[i])
        xyz,w = vector.outputs[0],op('MULTIPLY',fourth,stretch[1])
    wire(xyz,n.inputs['Vector'])
    wire(w,n.inputs['W'])
    for name,value in [('Scale',scale),('Detail',detail),('Roughness',roughness),('Distortion',distortion)]:
        n.inputs[name].default_value=value
    fields.append(n)
    return n.outputs['Fac']


def material(title):
    global graph, nodes, coords, fourth, fields, circles, axes
    mat = bpy.data.materials.new(title)
    mat.use_nodes = True
    mat.use_fake_user = True
    graph = mat.node_tree
    nodes = graph.nodes
    nodes.clear()
    fields = []
    plane.data.materials.clear()
    plane.data.materials.append(mat)
    uv = node('TexCoord','Seamless tile',-1610,0)
    axes = node('SeparateXYZ','Plane UV',-1390,0)
    wire(uv.outputs['UV'],axes.inputs[0])
    # A pair of circles gives the noise exact matching values and slopes
    # across both seams. Multiplying the scale changes grain, not tiling.
    torus = node('CombineXYZ','Periodic XYZ',-575,0)
    circles = []
    for axis in (0,1):
        phase = op('MULTIPLY',axes.outputs[axis],2*np.pi)
        circles += [op('COSINE',phase),op('SINE',phase)]
    for i in range(3): wire(circles[i],torus.inputs[i])
    coords, fourth = torus.outputs[0], circles[3]


def weight(a, b, amount):
    return op('ADD',op('MULTIPLY',a,1.-amount),op('MULTIPLY',b,amount))


def mask(signal, threshold, width):
    result = level(signal,1./width,threshold)
    result.node.use_clamp=True
    return result


def cycle(axis, periods, bend):
    phase = op('MULTIPLY',axes.outputs[axis],math.tau*periods)
    return op('SINE',op('ADD',phase,bend))


def arrange():
    # Lay the shader out by dependency depth so every artist can trace a
    # packed channel back to its source without untangling stacks of nodes.
    cache, rows = {}, {}
    def depth(n):
        if n not in cache:
            cache[n] = 1+max((depth(l.from_node) for s in n.inputs for l in s.links),default=-1)
        return cache[n]
    for n in nodes:
        layer = depth(n)
        top = rows.get(layer,0)
        n.location=(layer*258,top)
        rows[layer]=top-(550 if n.type in ('TEX_NOISE','TEX_IMAGE') else 258)


def bake(name, channels, size):
    img = bpy.data.images.new(name, size, size, alpha=False, float_buffer=True, is_data=True)
    target = node('TexImage', 'Baked linear tile', 1480, 480)
    target.image = img
    rgb = node('CombineXYZ','Packed channels',1480,0)
    for k,ch in enumerate(channels): wire(ch,rgb.inputs[k])
    emit = node('Emission','Unlit data',1690,0)
    wire(rgb.outputs[0],emit.inputs[0])
    out = node('OutputMaterial','Bake output',1920,0)
    wire(emit.outputs[0],out.inputs[0])
    arrange()
    nodes.active = target
    # Keep the editable node network alongside the baked tile.
    bpy.ops.object.bake(type='EMIT',use_clear=True)
    rgba = np.empty(size*size*4,dtype=np.float32)
    img.pixels.foreach_get(rgba)
    data = rgba.reshape(size,size,4)[::-1,:,:3]
    assert np.isfinite(data).all() and (data.std((0,1))>.012).all()
    values = np.rint(np.clip(data,0.,1.)*255).astype('u1')
    values.tofile(WORK/(name+'.rgb'))
    print(name,size,'mean',values.mean((0,1)),'std',values.std((0,1)))
    img.pack()
    bpy.ops.wm.save_as_mainfile(filepath=str(WORK/(name+'.blend')),compress=True)


def complexion():
    material('Pigment and capillaries')
    # 160 mm in the material. Red holds broad warmth, green the small
    # irregular pigment clusters, blue the relief of pores and follicles.
    blood = noise('Blood supply',1.67,4.7,.59,.29)
    blush = noise('Local flush',5.31,3.3,.54,.14)
    warmth = level(op('ADD',op('MULTIPLY',blood,.67),op('MULTIPLY',blush,.33)),2.25)
    dots = noise('Freckles',16.35,1.68,.52,.18)
    clusters = noise('Uneven sun exposure',2.56,3.12,.55,.38)
    spots = level(op('ADD',dots,op('MULTIPLY',clusters,.38)),14.,.945)
    spots.node.use_clamp = True
    pores = noise('Follicles',48.41,2.47,.61,.075)
    wrinkles = noise('Fine skin relief',25.32,3.28,.63,.32)
    relief = level(op('ADD',op('MULTIPLY',pores,.68),op('MULTIPLY',wrinkles,.32)),2.17)
    bake('complexion_field',[warmth,spots,relief],1536)


def jersey():
    material('Ring spun cotton • dye, loops and raised nap')
    # 16 cm square of yarn. A row of knitted loops bends around the
    # return of the previous row. Vary tension along the warp direction.
    dyed=noise('Heather yarn',7.4,4.2,.64,.16,(.38,2.9))
    tension=noise('Uneven pull',3.27,2.5,.5,.13,(2.,.68))
    variation=level(weight(dyed,tension,.24),2.7)
    row=cycle(1,92,level(tension,3.1))
    loop=cycle(0,128,op('ADD',op('MULTIPLY',row,1.56),level(dyed,1.86)))
    return_yarn=cycle(0,256,op('MULTIPLY',row,-.8))
    nap=noise('Raised fibres',58.,1.8,.56,.04,(.49,1.85))
    knit=level(weight(loop,return_yarn,.29),.412,0.)
    bake('jersey',[variation,weight(knit,nap,.19),level(nap,2.7)],1536)


def weathering():
    material('Masonry • runoff, salts and exposed substrate')
    gutter=noise('Runoff across the lintel',4.92,4.6,.56,.33,(4.8,.28))
    trails=noise('Water paths',10.7,2.3,.63,.115,(4.6,.27))
    streak=mask(weight(gutter,trails,.38),.584,.281)
    bloom=noise('Lime transport',1.67,5.8,.64,.61)
    efflorescence=noise('Crystals at the drying front',19.3,3.8,.58,.32)
    salt=mask(weight(bloom,efflorescence,.24),.616,.163)
    eroded=noise('Erosion',6.2,6.5,.69,.14)
    scale=noise('Peeling finish',2.7,4.2,.61,.49)
    loss=mask(weight(scale,eroded,.47),.599,.039)
    bake('weathering',[streak,salt,loss],2048)


def mineral():
    material('Stone • inclusions, pits and fractured edges')
    grit=noise('Graded sand',42.,2.8,.63,.25)
    chip=noise('Granite chips',15.7,3.6,.46,.09)
    rock=noise('Irregular matrix',2.9,4.33,.67,.39)
    inclusion=level(weight(grit,chip,.46),2.89)
    holes=mask(weight(grit,rock,.25),.672,.123)
    marble=noise('Calcite',3.6,5.67,.59,1.47,(.83,1.42))
    ridge=op('ABSOLUTE',op('SUBTRACT',weight(marble,chip,.16),.502))
    vein=mask(ridge,.026,-.041)
    bake('mineral',[inclusion,holes,vein],2048)


def walnut():
    material('Black walnut • cathedrals, growth rings and vessels')
    sweep=noise('Long sawn figure',1.41,3.,.48,.17,(.53,1.8))
    pore=noise('Split vessels',15.64,2.5,.59,.19,(.59,8.14))
    flow=noise('Fibrous streaks',6.17,3.48,.63,.081,(.43,7.4))
    ripple=noise('Medullary rays',13.,2.,.59,.17,(1.8,3.98))
    latewood=cycle(1,24,op('ADD',level(sweep,66.),level(flow,3.1)))
    ridge=mask(latewood,.43,.89)
    rays=mask(weight(pore,ripple,.32),.631,.099)
    shade=op('SUBTRACT',level(weight(sweep,flow,.43),1.98,.445),op('MULTIPLY',ridge,.29))
    open_grain=mask(weight(pore,flow,.32),.614,.118)
    bake('walnut',[shade,weight(ridge,rays,.4),open_grain],2048)


def chips(label, scale):
    vor=node('TexVoronoi',label,380,90)
    vor.voronoi_dimensions='4D'
    vor.feature='F1'
    wire(coords,vor.inputs['Vector'])
    wire(fourth,vor.inputs['W'])
    wire(scale,vor.inputs['Scale'])
    split=node('SeparateXYZ','Piece value',620,90)
    wire(vor.outputs['Color'],split.inputs[0])
    return vor.outputs['Distance'],split.outputs[0]


def terrazzo():
    material('Hand poured terrazzo • embedded stone, shell, polished cement')
    distance,value=chips('Limestone fragments',7.3)
    dust,tint=chips('Crushed shells',18.7)
    grit=noise('Cement fines',46.,2.9,.61,.093)
    defect=noise('Tumbled edges',21.,2.2,.59,.21)
    white=mask(weight(distance,defect,.25),.496,-.067)
    dark=mask(weight(dust,grit,.23),.441,-.046)
    stone=op('MULTIPLY',white,level(value,.70,.18))
    shell=op('MULTIPLY',dark,level(tint,.69,.21))
    bake('terrazzo',[stone,shell,level(weight(grit,defect,.36),2.8)],2048)


def boucle():
    material('Handwoven upholstery • thick slubs, loops, split yarn')
    twist=noise('Yarn thickness',17.,3.8,.58,.13,(1.,2.8))
    tension=noise('Uneven tension',4.2,3.1,.57,.19,(1.1,.79))
    nap=noise('Nap',57.,2.1,.67,.12)
    thick=cycle(0,76,level(twist,2.71))
    cross=cycle(1,59,op('ADD',level(tension,3.7),op('MULTIPLY',thick,.87)))
    loop=op('MAXIMUM',thick,cross)
    shade=level(weight(twist,tension,.37),2.64)
    relief=level(loop,.47,.29)
    bake('boucle',[shade,weight(relief,nap,.23),level(nap,2.87)],1536)


def slate():
    material('Split slate • cleaved beds, lichen and mica')
    split=noise('Laminated fracture',6.36,5.8,.57,.38,(.69,1.68))
    steps=op('FLOOR',op('MULTIPLY',split,15.))
    grain=noise('Grit',34.7,2.4,.55,.22)
    phyllite=weight(level(steps,.134,7.),level(grain,2.8),.44)
    host=noise('Moisture retained',3.4,4.9,.69,.36)
    growth=noise('Crustose lichen',19.2,3.1,.61,.12)
    moss=mask(weight(host,growth,.29),.626,.092)
    fleck=mask(weight(grain,growth,.24),.661,.12)
    bake('slate',[phyllite,moss,fleck],1536)


def glazing():
    material('Glazing • water trails, dust and rolled glass')
    wind=noise('Pressure ripple',1.149,3.9,.41,.18,(1.52,.88))
    gravity=noise('Falling drops',4.8,2.7,.59,.097,(6.,.29))
    drips=mask(gravity,.659,.19)
    scale=noise('Scale at the sill',12.78,5.7,.68,.25)
    film=noise('Dust in suspension',43.,2.49,.59,.38)
    dust=mask(weight(film,scale,.62),.55,.231)
    bake('glazing',[level(wind,2.43),drips,dust],1536)


def lawn():
    material('Garden • thatch, soft worn areas and blade clusters')
    clumps=noise('Clover and grass',14.63,4.5,.61,.37)
    moisture=noise('Irrigation',2.137,4.84,.63,.52)
    tip=noise('Bent tips',47.3,1.91,.52,.11,(2.1,.83))
    cut=noise('Mown blades',21.3,1.9,.55,.12,(.84,3.21))
    thatch=mask(weight(moisture,clumps,.31),.583,.176)
    lengths=level(weight(tip,cut,.43),3.27)
    bake('lawn',[level(clumps,2.99),thatch,lengths],1536)


def macadam():
    material('Road metal • crushed stone, binder and open pores')
    d1,c1=chips('Graded 8–14 mm gravel',10.61)
    d2,c2=chips('Fine chips',24.3)
    binder=noise('Bitumen',19.84,3.29,.59,.22)
    sand=noise('Stone dust',62.4,1.72,.57,.068)
    rock=mask(weight(d1,binder,.24),.526,-.154)
    fines=mask(weight(d2,sand,.34),.507,-.142)
    exposed=op('MULTIPLY',level(c1,.723,.33),rock)
    quartz=op('MULTIPLY',level(c2,.711,.362),fines)
    pore=mask(weight(d1,binder,.58),.662,.117)
    crushed=op('ADD',weight(exposed,quartz,.36),op('MULTIPLY',sand,.42))
    height=level(weight(weight(rock,fines,.45),sand,.265),.829,.405)
    bake('macadam',[crushed,pore,height],2048)


def fissures():
    material('Street distress • wandering cracks, joints and oxidation')
    # Bend the periodic cell domain itself. Both F1 and F2 use the same
    # warped 4D coordinates so their difference reaches zero at the joints.
    bend=noise('Shear',3.6,5.7,.62,.43)
    warp=noise('Transverse stress',8.2,4.9,.66,.18)
    move=node('CombineXYZ','Crack displacement',467,-317)
    for axis,target in enumerate([bend,warp,bend]):
        wire(level(target,[.241,.143,-.138][axis]),move.inputs[axis])
    vector=node('VectorMath','Warped domain',621,285)
    vector.operation='ADD'
    wire(coords,vector.inputs[0])
    wire(move.outputs[0],vector.inputs[1])
    distances=[]
    for feature in ['F1','F2']:
        v=node('TexVoronoi','Stress propagation '+feature,810,140)
        v.voronoi_dimensions='4D'
        v.feature=feature
        wire(vector.outputs[0],v.inputs['Vector'])
        wire(fourth,v.inputs['W'])
        wire(1.56,v.inputs['Scale'])
        distances.append(v.outputs['Distance'])
    edge=op('SUBTRACT',distances[1],distances[0])
    stress=noise('Crazed patches',1.889,4.8,.59,.34)
    split=op('MULTIPLY',mask(edge,.019,-.024),mask(stress,.498,.184))
    shoulder=op('MULTIPLY',mask(edge,.087,-.128),mask(stress,.512,.17))
    damage=noise('Oxide discolouration',4.381,5.8,.614,.38)
    bake('fissures',[split,shoulder,level(weight(stress,damage,.563),2.671)],2048)


def concrete():
    material('Sidewalk • broomed finish, entrained air, loose laitance')
    stroke=noise('Broom fibres',17.24,2.1,.62,.06,(.18,6.8))
    wobble=noise('Displaced slurry',3.27,3.5,.58,.34,(.36,2.9))
    lines=cycle(1,282,op('ADD',level(wobble,9.71),level(stroke,2.4)))
    brush=level(weight(stroke,level(lines,.389,.0),.47),1.63)
    pores,value=chips('Air pockets',22.138)
    fines=noise('Fines at the edge',45.,2.2,.61,.34)
    void=mask(weight(pores,fines,.19),.331,-.096)
    trowel=noise('Trowel marks',2.137,6.17,.677,.627)
    powder=noise('Loose laitance',29.1,2.791,.533,.07)
    patina=level(weight(trowel,powder,.444),2.89)
    bake('concrete',[brush,void,patina],1536)


def enamel():
    material('Struck metal • blisters, abrasion and oxidised seams')
    fleck=noise('Pinholes',23.,4.1,.642,.11)
    lift=noise('Blisters',4.9,5.174,.64,.291)
    chip=mask(weight(fleck,lift,.56),.607,.087)
    rub=noise('Abrasion',11.652,2.175,.542,.15,(.31,8.57))
    scratch=mask(weight(rub,lift,.17),.648,.061)
    trail=noise('Iron oxide',3.9,4.2,.62,.28,(4.73,.57))
    alloy=noise('Orange peel',56.7,2.1,.581,.03)
    oxide=level(weight(trail,alloy,.317),2.818)
    bake('enamel',[chip,scratch,oxide],1536)


def patina():
    material('Living metal • brass, verdigris and hand polish')
    pits, tint = chips('Casting pores',24.91)
    grit = noise('Rouge',55.3,2.57,.58,.275)
    pinholes = mask(weight(pits,grit,.24),.36,-.129)
    band = noise('Tangential strokes',12.53,3.27,.58,.118,(.21,7.48))
    curl = noise('Hand polishing',2.71,4.23,.529,.44,(.378,1.9))
    tooth = cycle(1,327,op('ADD',level(curl,12.7),level(grit,2.3)))
    polish = level(weight(band,level(tooth,.356,.0),.409),2.3)
    islands = noise('Verdigris',2.317,5.432,.698,.44)
    stain = noise('Deep oxidation',8.23,3.73,.673,.09)
    oxide = mask(weight(islands,stain,.33),.538,.178)
    bake('patina',[pinholes,polish,oxide],1536)


def linoleum():
    material('Linoleum • compressed cork, marbling and shoe scuffs')
    seed,hue = chips('Ground cork',18.22)
    mottle = noise('Marble through the backing',1.721,6.448,.648,1.338,(.57,1.82))
    oil = noise('Oil stain',9.5,4.14,.67,.39,(.253,3.51))
    marbled = level(weight(mottle,oil,.312),3.644)
    scatter = mask(weight(seed,oil,.214),.438,-.113)
    flake = op('MULTIPLY',scatter,hue)
    scratch = noise('Dragging furniture',8.6,3.1,.554,.076,(.14,7.81))
    scuff = noise('Wear through the polish',2.512,4.21,.573,.27)
    abrasion = mask(weight(scratch,scuff,.388),.574,.143)
    bake('linoleum',[marbled,flake,abrasion],1536)


def spindrift():
    material('Spindrift • bubble rafts, capillaries and wind streaks')
    water = noise('Flattened streaks',3.11,4.36,.642,.639,(2.79,.772))
    air = noise('Burst bubbles',39.75,3.326,.593,.131)
    pocket, hue = chips('Sea froth',10.31)
    small, mix = chips('Salt foam',29.096)
    variation = noise('Current',.931,5.61,.719,.95)
    rim = mask(weight(pocket,water,.175),.496,.142)
    cell = mask(weight(small,air,.126),.468,.157)
    bubbles = weight(op('MULTIPLY',rim,op('ADD',.49,hue)),cell,.512)
    wind = level(weight(water,variation,.268),3.245)
    stain = level(weight(air,mix,.31),2.57)
    bake('spindrift',[bubbles,wind,stain],1536)


def tideline():
    material('Tideline • salt blooms, streaks and tide pools')
    mineral = noise('Salt veins',7.431,4.33,.691,.91)
    coral = noise('Marine growth',1.684,6.226,.721,.529)
    spray = noise('Dried brine',33.834,3.31,.69,.062)
    scale = mask(weight(mineral,coral,.42),.576,.088)
    salt = weight(scale,mask(spray,.637,.075),.349)
    drip = noise('Runs down the steel',7.323,3.811,.64,.62,(3.912,.293))
    vertical = noise('Wash from the scuppers',2.763,3.937,.612,.31,(2.91,.27))
    streak = level(weight(drip,vertical,.537),3.19)
    sea, rock = chips('Barnacle footprints',10.71)
    edge = mask(weight(sea,mineral,.231),.498,-.066)
    centre = mask(sea,.249,-.085)
    colony = op('MULTIPLY',op('MULTIPLY',edge,op('SUBTRACT',1.,centre)),rock)
    bake('tideline',[salt,streak,colony],1536)


def shoal():
    material('Shoal • moving light caustics, sand bars and suspended plankton')
    bend = noise('Long refraction', 1.127, 3.173, .411, .538, (1.42, .53))
    edge = node('TexVoronoi', 'Focus curves', 330, 0)
    edge.voronoi_dimensions = '4D'
    edge.feature = 'DISTANCE_TO_EDGE'
    wire(coords, edge.inputs['Vector'])
    wire(fourth, edge.inputs['W'])
    wire(2.71, edge.inputs['Scale'])
    distance = edge.outputs['Distance']
    beam = op('POWER', math.e, op('MULTIPLY',distance,-22.638))
    focus = op('MULTIPLY',beam,op('ADD',.34,level(bend,2.12)))
    waves = cycle(1,19,op('MULTIPLY',bend,15.71))
    rough = noise('Fine tidal sand',67.784,2.42,.512,.18)
    ripples = weight(op('ADD',.5,op('MULTIPLY',waves,.335)),level(rough,2.677),.421)
    fleck, tone = chips('Floating plankton', 27.69)
    flecks = op('MULTIPLY',mask(fleck,.213,-.172),op('ADD',.24,tone))
    bake('shoal',[focus,ripples,flecks],1536)


def rumple():
    material('Rumple • jersey compression, worn prints and twill scuffs')
    # 560 mm of washed fabric. Rain, movement and seam tension are
    # supplied by the rig. Troughs have a narrow edge and a soft return.
    wave = noise('Tension across the grain',1.39,2.3,.469,.29,(.47,2.036))
    pull = noise('Draw at the seam',2.235,2.73,.489,.46,(.32,2.49))
    turn = noise('Short folds',8.91,2.46,.495,.22,(.29,1.97))
    wrung = op('ABSOLUTE',op('SUBTRACT',weight(pull,wave,.362),.511))
    valley = mask(wrung,.043,.079)
    crease = weight(weight(level(pull,2.93),valley,.45),level(turn,2.681),.213)
    splits = noise('Split ink',18.169,3.44,.681,.46,(.41,2.23))
    flakes = noise('Loose pigment',64.,1.13,.574,.146)
    ink = mask(weight(splits,flakes,.42),.611,.072)
    wool = noise('Individual scuffs',19.15,3.82,.67,.173,(.15,5.21))
    twill = cycle(0,419,op('MULTIPLY',wave,4.73))
    grain = op('ADD',op('MULTIPLY',twill,.084),level(wool,2.53))
    bake('rumple',[crease,ink,grain],1536)


def griddle():
    material('Griddle • blistered crust, pickle skin and cracked pepper')
    # A warm crust, cured meat, wind-dried greens and the speckled bodies
    # of the enamel restaurant mascots all use different parts of this tile.
    bloom = noise('Toast gradients',1.27,4.168,.571,.33)
    rings, tone = chips('Leavening',17.23)
    blisters = noise('Bubbles',35.13,2.8,.61,.17)
    mottled = weight(level(bloom,2.7),level(blisters,2.5),.23)
    pit = mask(weight(rings,blisters,.21),.256,-.217)
    pore = op('MULTIPLY',pit,op('ADD',.48,tone))
    mustard = noise('Condiment seeds',48.32,2.991,.536,.37)
    zest = noise('Flaked spice',12.7,3.7,.65,.72)
    spice = mask(weight(mustard,zest,.59),.597,.091)
    bake('griddle',[mottled,pore,spice],1536)


def awning():
    material('Awning • sailcloth, pulled seams and salt bleaching')
    knot = noise('Canvas knots',26.377,2.51,.59,.071,(.62,1.49))
    wiggle = noise('Warp tension',4.44,3.11,.536,.17,(3.1,.45))
    weft = cycle(0,284,op('ADD',level(wiggle,3.47),level(knot,1.62)))
    warp = cycle(1,193,level(knot,2.92))
    yarn = level(weight(op('MULTIPLY',weft,warp),knot,.16),.394,.08)
    sag = noise('Salt and sun',1.871,4.77,.58,.18,(1.77,.71))
    dye = noise('Cotton dye wear',9.91,3.64,.71,.21,(2.67,.81))
    scatter = level(weight(sag,dye,.37),2.697)
    sway = noise('Pleating',1.354,2.83,.52,.32,(3.377,.49))
    fold = level(weight(sway,wiggle,.31),2.81)
    bake('awning',[yarn,scatter,fold],1536)


def clinker():
    material('Fire clay • clinker, quartz bloom and pointing sand')
    # Broad colour changes from firing, intermittent vitrified patches
    # and compressed striations in wire-cut brick and stone lintels.
    firing = noise('Kiln shadow',1.32,5.17,.58,.49,(.57,1.728))
    shard = noise('Crushed grog',17.15,3.31,.592,.65)
    clay = level(weight(firing,shard,.372),2.768)
    quartz, sand = chips('Pointing',32.666)
    flux = noise('Alkali glaze',4.781,4.117,.576,.821)
    glaze = mask(weight(flux,sand,.245),.608,.188)
    rough = noise('Unsorted grains',61.274,2.26,.56,.057)
    wirecut = noise('Wire drag',19.12,2.041,.48,.23,(.21,4.52))
    cut = weight(level(rough,2.91),level(wirecut,2.43),.38)
    height = weight(cut,mask(quartz,.242,.25),.327)
    bake('clinker',[clay,glaze,height],1536)


def pressed():
    material('Roll formed • brushed steel, wipe marks and dimpled aluminium')
    stroke = noise('Polishing belt',14.127,1.84,.54,.083,(.061,8.94))
    grit = noise('Abrasive grain',48.139,2.28,.64,.021,(.28,1.981))
    finish = level(weight(stroke,grit,.45),2.896)
    splash = noise('Lifted edges',9.41,5.917,.601,.93)
    grease = noise('Wiped oil',1.217,4.841,.667,.217,(.82,2.068))
    patches = level(weight(grease,splash,.373),2.86)
    press = noise('Small dents',2.357,2.883,.47,.477)
    waves = cycle(0,14,op('MULTIPLY',press,8.3))
    distortion = level(weight(press,level(waves,.29,.0),.419),1.83)
    bake('pressed',[finish,patches,distortion],1536)


def catseye():
    material('Cats eyes • broadcast glass, extruded stripes and loose edges')
    # Approx. 720 mm of thermoplastic. The bead field changes reflectivity
    # alone. Keep it independent of the much broader break in the coating.
    particles, prism = chips('Glass bead scatter',116.3)
    glass = op('MULTIPLY',mask(particles,.243,-.186),op('ADD',.73,prism))
    melt = noise('Curing binder',13.36,2.57,.49,.287,(2.82,.67))
    rake = noise('Applicator streaks',25.73,2.37,.532,.141,(3.7,.18))
    coating = level(weight(melt,rake,.523),2.817)
    voids = noise('Void around stones',31.77,3.614,.62,.183)
    pull = noise('Cold seams',2.33,3.78,.567,.39,(1.63,.84))
    clumps = weight(voids,pull,.593)
    chips_out = mask(clumps,.582,.108)
    bake('catseye',[glass,coating,chips_out],1536)


def down():
    material('Down • rachis, soft barbs and the curl of natal down')
    # Eight tracts of feathers. Sample the natal and adult channels at
    # different physical sizes; the sheen follows each bent vane.
    curl = noise('Frizz',8.661,3.21,.593,.368,(2.37,.91))
    soft = noise('Undercoat',41.765,2.52,.618,.57,(2.63,.423))
    nap = level(weight(curl,soft,.56),2.783)
    wobble = noise('Bend',2.81,3.04,.51,.234,(2.4,.68))
    turn = op('MULTIPLY',wobble,2.371)
    centre = cycle(0,8,turn)
    shaft = mask(centre,.982,.052)
    vane = op('ADD',op('MULTIPLY',centre,5.715),op('MULTIPLY',curl,5.17))
    barbs = cycle(1,153,vane)
    feather = level(weight(barbs,level(soft,2.39),.352),.389,.0)
    ridge = level(weight(shaft,level(centre,.48,.0),.64),.731,.2)
    bake('down',[nap,feather,ridge],1536)


def vapor():
    material('Backdraft • turbulent smoke, curling edges and suspended dust')
    cloud = noise('Billow',1.31,4.78,.619,.735,(1.322,.938))
    eddy = noise('Breakup',4.43,4.65,.625,.813,(.727,1.12))
    core = level(weight(cloud,eddy,.383),2.68)
    arc = noise('Turning front',2.17,4.44,.643,1.137)
    thin = noise('Fraying plume',9.13,3.371,.678,.673)
    ridge = op('ABSOLUTE',op('SUBTRACT',weight(arc,thin,.281),.49))
    curl = mask(ridge,.067,-.082)
    grit = noise('Suspended solids',41.169,2.131,.593,.124)
    dust = level(weight(thin,grit,.32),3.62)
    bake('vapor',[core,curl,dust],1536)


RECIPES={'vapor':vapor,'down':down,'catseye':catseye,'pressed':pressed,'clinker':clinker,'awning':awning,'griddle':griddle,'rumple':rumple,'shoal':shoal,'spindrift':spindrift,'tideline':tideline,'linoleum':linoleum,'patina':patina,'concrete':concrete,'enamel':enamel,'macadam':macadam,'fissures':fissures,'slate':slate,'glazing':glazing,'lawn':lawn,'walnut':walnut,'terrazzo':terrazzo,'boucle':boucle,'complexion':complexion,'jersey':jersey,'weathering':weathering,'mineral':mineral}

if __name__ == '__main__':
    for recipe in sys.argv[1:] or RECIPES:
        RECIPES[recipe]()
