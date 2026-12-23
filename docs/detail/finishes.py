"""Repeatable Cycles data tiles. Run with a collection or one or more tile names."""
from pathlib import Path
import sys
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'surfaces'))
import bake as b
from bake import op, mask, noise, weight, cycle, level, material

b.WORK = b.ROOT/'.build-tools'/'detail'/'tiles'
b.WORK.mkdir(exist_ok=True,parents=True)
b.scene.cycles.seed = 3825


def mul(a,c):
    return op('MULTIPLY',a,c)


def add(a,c):
    return op('ADD',a,c)


def diff(a,c):
    return op('SUBTRACT',a,c)


def absval(a):
    return op('ABSOLUTE',a)


def cells(label,scale,aspect=1.,randomness=.9,second=False):
    """Periodic Voronoi on paired circles, matching both derivatives at the edges."""
    xyz = b.node('CombineXYZ','Cell spacing',-580,0)
    for k in range(3):
        b.wire(mul(b.circles[k],aspect if k==2 else 1.),xyz.inputs[k])
    v = b.node('TexVoronoi',label,-240,0)
    v.voronoi_dimensions = '4D'
    v.feature = 'F2' if second else 'F1'
    v.distance = 'EUCLIDEAN'
    b.wire(xyz.outputs[0],v.inputs['Vector'])
    b.wire(mul(b.fourth,aspect),v.inputs['W'])
    v.inputs['Scale'].default_value = scale
    v.inputs['Randomness'].default_value = randomness
    return v.outputs['Distance']


def finish(name,channels,size=1024):
    b.bake(name,channels,size)
    # Store one self-contained, editable material per .blend, even when
    # rendering the whole collection in one invocation.
    mat = b.plane.data.materials[0]
    b.plane.data.materials.clear()
    bpy.data.materials.remove(mat)
    bpy.data.images.remove(bpy.data.images[name])


def cuticle():
    material('Hair • fibre groups / cuticle normal / colour along the shaft')
    wave = noise('Comb travel',2.3,2.7,.39,.16,(.63,.27))
    bundle = noise('Neighbouring locks',6.1,2.1,.52,.21,(1.62,.18))
    drift = add(mul(wave,16.),mul(bundle,2.4))
    shafts = cycle(0,158,drift)
    sheen = cycle(0,158,add(drift,1.5708))
    kink = cycle(0,71,add(mul(wave,8.),mul(bundle,5.7)))
    streak = noise('Cortex pigment',23.,2.3,.39,.18,(1.25,.076))
    polish = noise('Broken reflections',9.,2.8,.43,.29,(.54,.89))
    finish('cuticle',[level(weight(streak,bundle,.54),3.33),
        add(.5,mul(weight(sheen,kink,.39),.49)),
        weight(level(polish,2.5),add(.5,mul(shafts,.48)),.42)])


def vermilion():
    material('Lip • furrows / moisture beads / pigment variation')
    arcs = noise('Converging grooves',3.2,2.7,.46,.44,(2.38,.54))
    ridges = noise('Branching',9.8,2.32,.37,.56,(2.55,.42))
    part = absval(diff(weight(arcs,ridges,.56),.509))
    lines = mask(part,.031,-.05)
    film = noise('Wet patches',6.2,3.3,.55,.48,(.91,1.74))
    fine = cells('Droplets',11.7,1.14)
    blood = noise('Capillaries',3.1,3.2,.58,.42)
    finish('vermilion',[lines,weight(mask(fine,.38,-.26),level(film,2.2),.68),
        level(weight(arcs,blood,.81),2.48)],512)


def stroma():
    material('Iris • radial fibres / crypts / stromal pigment')
    ray = noise('Iris fibres',10.9,2.7,.57,.16,(2.02,.23))
    broad = noise('Collarette',3.72,2.4,.42,.25,(1.7,.36))
    crypts = cells('Crypts',7.1,.44,.98)
    rim = cycle(0,87,add(mul(ray,4.9),mul(broad,6.)))
    finish('stroma',[weight(level(ray,3.2),add(.5,mul(rim,.48)),.36),
        mask(crypts,.46,-.29),level(broad,2.89)],512)


def vellus():
    material('Skin • hair follicles / fine furrows / capillary beds')
    seeds = cells('Pores',8.7,1.12,.93)
    patches = noise('Pore size',6.4,3.,.47,.44)
    pore = mask(add(seeds,mul(patches,.23)),.437,-.25)
    lines = noise('Langer lines',18.7,2.36,.4,.76,(.66,1.47))
    fine = mask(absval(diff(lines,.486)),.029,-.054)
    tone = noise('Warmth',2.84,3.05,.48,.52)
    pigment = noise('Subsurface colour',8.,4.2,.57,.2)
    finish('vellus',[pore,fine,level(weight(tone,pigment,.37),3.46)])


def indigo():
    material('Selvedge • right hand twill / abrasion / indigo depth')
    blank = noise('Faded stripe',4.4,3.5,.52,.35,(1.68,.33))
    nap = noise('Raised ends',31.5,1.9,.38,.16,(1.31,.79))
    warp = cycle(0,115,mul(blank,2.7))
    fill = cycle(1,91,mul(nap,1.35))
    seam = cycle(0,77,add(mul(b.axes.outputs[1],6.283185307*57),mul(blank,3.4)))
    lift = add(.5,mul(weight(seam,weight(warp,fill,.38),.41),.45))
    wash = noise('Friction',5.82,3.47,.56,.61,(.52,1.63))
    tip = mask(weight(wash,nap,.41),.583,.186)
    finish('indigo',[lift,tip,level(weight(blank,wash,.29),3.47)])


def nappa():
    material('Leather • pebbled grain / glazed areas / bend marks')
    pits = cells('Grain',12.8,.81)
    neighbor = cells('Grain rim',12.8,.81,second=True)
    groove = mask(diff(neighbor,pits),.058,.136)
    fleck = noise('Wear',19.4,2.41,.43,.33)
    oil = noise('Rubbed smooth',3.22,3.74,.52,.39)
    bend = noise('Soft creases',5.43,2.66,.44,.42,(.46,1.52))
    line = mask(absval(diff(bend,.48)),.021,-.041)
    finish('nappa',[weight(groove,fleck,.25),level(oil,2.69),line])


def slub():
    material('Jersey • loop relief / running thread / uneven dye')
    dye = noise('Pigment',2.47,3.74,.58,.24)
    wash = noise('Drape',4.37,2.8,.42,.57,(.62,1.24))
    pulled = noise('Slubs',13.6,2.8,.46,.48,(.22,2.15))
    columns = cycle(0,68,mul(wash,4.16))
    hooks = cycle(1,91,add(mul(columns,2.71),mul(dye,2.5)))
    chain = mul(hooks,cycle(0,136,mul(wash,8.32)))
    lint = mask(pulled,.646,.164)
    finish('slub',[add(.5,mul(chain,.48)),lint,level(weight(dye,wash,.38),3.1)])


def plastisol():
    material('Screen print • missing flakes / ink thickness / fabric grain')
    warp = noise('Print distortion',8.8,3.7,.62,.26)
    flakes = cells('Flex',5.68,1.27)
    cracks = diff(cells('Flex rim',5.68,1.27,second=True),flakes)
    breaks = mask(add(cracks,mul(warp,.098)),.067,-.034)
    worn = noise('Washed print',6.62,3.83,.63,.69)
    damage = mul(breaks,mask(worn,.576,.21))
    bubbles = mask(noise('Pinholes',41.3,1.51,.49,.16),.696,.121)
    thickness = noise('Rubber ink',5.42,3.25,.53,.49,(.37,1.67))
    finish('plastisol',[op('MAXIMUM',damage,bubbles),level(thickness,2.87),level(warp,3.25)])


def chipseal():
    material('Chip seal • crushed stone / open pores / tar flecks')
    gravel = cells('Washed aggregate',7.62,.89)
    other = cells('Adjacent chips',7.62,.89,second=True)
    tooth = noise('Broken edges',29.9,2.5,.52,.49)
    gap = mask(add(diff(other,gravel),mul(tooth,.119)),.149,.17)
    exposed = noise('Fresh fractures',10.2,4.1,.59,.45)
    voids = mul(diff(1.,gap),mask(exposed,.501,.21))
    resin = noise('Binder',2.74,3.91,.56,.69)
    fleck = mask(weight(resin,tooth,.47),.55,.22)
    finish('chipseal',[weight(gap,level(tooth,2.74),.47),voids,fleck])


def squeegee():
    material('Street • brushed sealer / oxidised patches / water retention')
    pull = noise('Scraped pitch',6.51,3.24,.61,.56,(2.81,.23))
    rain = noise('Low spots',2.26,3.3,.64,.38,(1.3,.81))
    ties = noise('Patch perimeter',1.87,3.71,.57,.33)
    clear = mask(ties,.592,.056)
    rubber = noise('Rolling marks',2.7,4.22,.51,.46,(4.91,.11))
    old = weight(clear,level(rubber,2.71),.68)
    finish('squeegee',[level(pull,3.16),old,level(weight(rain,ties,.29),3.11)])


def stripe():
    material('Thermoplastic • glass spheres / torn edges / roller striae')
    beads = mask(cells('Retroreflectors',24.,1.06),.387,-.28)
    chip = noise('Lost paint',7.8,3.,.58,.56)
    tear = cells('Worn through',4.41,.79)
    under = mask(add(tear,mul(chip,1.52)),1.024,-.221)
    drag = noise('Extrusion lines',13.9,3.1,.48,.31,(1.94,.11))
    finish('stripe',[beads,under,level(drag,3.16)])


def spall():
    material('Formed concrete • chipped edges / silica / cement paste')
    edge = cells('Gravel',6.91,.93)
    wear = noise('Blowholes',16.24,3.04,.52,.42)
    grain = mask(add(edge,mul(wear,.42)),.527,-.25)
    bubbles = noise('Trapped air',12.1,1.93,.42,.55)
    air = mask(weight(bubbles,wear,.27),.68,.119)
    surface = noise('Efflorescence',2.71,4.44,.61,.37)
    sand = noise('Fines',33.,2.21,.51,.35)
    finish('spall',[grain,air,level(weight(surface,sand,.42),3.62)])


def rainwash():
    material('Runoff • broken film / splash halos / ripples')
    lens = cells('Water beads',7.27,1.28,.97)
    weight_map = noise('Depth',3.93,3.47,.53,.38)
    soft = mask(add(lens,mul(weight_map,.28)),.561,-.31)
    ring = mask(absval(diff(lens,.426)),.052,-.08)
    drips = noise('Wipe',8.87,3.2,.42,.37,(2.14,.24))
    finish('rainwash',[soft,mul(ring,weight_map),level(drips,2.72)])


def fireclay():
    material('Clay masonry • extrusion / vitrification / spalled face')
    iron = noise('Firing',2.37,4.24,.52,.31,(.66,1.75))
    brush = noise('Drag cut',8.43,3.62,.52,.44,(.27,3.88))
    pocks = cells('Air cavities',11.56,.88)
    burn = mask(weight(iron,brush,.47),.581,.21)
    pits = mask(add(pocks,mul(iron,.41)),.562,-.219)
    shard = noise('Exposed shard',16.76,3.24,.52,.67)
    finish('fireclay',[level(weight(iron,brush,.42),3.36),burn,
        weight(pits,mask(shard,.589,.17),.37)])


def travertine():
    material('Cut stone • sediment / hollow veins / crystals')
    mineral = noise('Sediment',3.63,3.5,.45,.68,(.42,2.03))
    bend = noise('Strata',1.69,3.18,.49,.58)
    band = cycle(1,18,add(mul(bend,25.),mul(mineral,5.)))
    fissure = mask(absval(diff(mineral,.54)),.029,-.052)
    pores = cells('Weathered surface',8.27,1.73)
    hollows = mul(mask(pores,.495,-.247),add(.43,mul(fissure,.57)))
    spark = noise('Calcite',36.,1.69,.47,.28)
    finish('travertine',[weight(level(mineral,2.89),add(.5,mul(band,.47)),.42),
        hollows,level(spark,2.42)])


def leaching():
    material('Wall • runnels / lee side deposits / long term bleaching')
    wash = noise('Water paths',4.52,3.52,.52,.21,(3.86,.24))
    thin = noise('Narrow paths',11.41,2.43,.51,.27,(1.91,.081))
    bloom = noise('Ground salts',2.81,4.67,.63,.41)
    dry = noise('Sun bleaching',1.48,4.01,.56,.68)
    vertical = level(weight(wash,thin,.38),3.76)
    salt = mask(weight(bloom,wash,.36),.597,.141)
    finish('leaching',[vertical,salt,level(weight(dry,bloom,.23),3.45)])


def lichen():
    material('Slate • lichen fronts / sun-bleached edges / slate splits')
    ecology = noise('Colonies',2.78,4.27,.61,.41)
    wicking = noise('Roof moisture',4.71,3.16,.53,.61,(1.96,.36))
    spotted = cells('Patches',7.27,1.14)
    moss = mask(add(weight(ecology,wicking,.37),mul(spotted,-.144)),.528,.114)
    attack = mask(absval(diff(wicking,.477)),.046,-.073)
    edge = mul(attack,level(ecology,2.25))
    fissile = noise('Natural cleavage',7.9,3.74,.53,.46,(.35,2.76))
    finish('lichen',[moss,edge,level(fissile,3.06)])


def gravelroof():
    material('Tar roof • gravel ballast / patches / bedding')
    stones = cells('Ballast',19.63,.92)
    lip = cells('Ballast edge',19.63,.92,second=True)
    rounded = mask(diff(lip,stones),.118,.213)
    pitch = noise('Poured tar',1.81,3.76,.61,.73)
    patch = mask(pitch,.628,.126)
    chippings = noise('Crushed rock',25.24,2.26,.46,.26)
    finish('gravelroof',[rounded,patch,level(weight(pitch,chippings,.67),3.26)])


def lacquer():
    material('Two stage paint • clearcoat orange peel / mica / polishing haze')
    peel = noise('Orange peel',16.3,2.37,.45,.22)
    metal = cells('Embedded mica',29.4,.93)
    pigment = noise('Flake azimuth',38.87,1.42,.48,.31)
    flecks = mul(mask(metal,.42,-.234),level(pigment,2.03))
    wax = noise('Surface bloom',3.47,3.81,.52,.35)
    buff = noise('Polish',11.3,2.93,.55,.42,(.18,2.86))
    finish('lacquer',[level(peel,2.66),flecks,level(weight(wax,buff,.41),3.1)])


def burnish():
    material('Machined wheel • turning lines / pitting / brake dust')
    skim = noise('Machining feed',13.7,2.73,.44,.41,(.09,2.19))
    rings = cycle(1,123,mul(skim,1.64))
    grit = mask(cells('Specks',13.45),.35,-.216)
    rust = noise('Speckled rim',8.71,3.6,.54,.31)
    blur = noise('Brake deposits',2.8,3.63,.51,.49)
    finish('burnish',[weight(level(skim,2.72),add(.5,mul(rings,.47)),.38),
        mul(grit,add(.33,rust)),level(weight(blur,rust,.31),3.41)])


def silt():
    material('Road spray • grit / dried splash rings / salt')
    bead = cells('Splashes',5.59,1.37)
    fine = noise('Dried edges',14.42,2.5,.51,.32)
    wet = noise('Spray',3.17,3.64,.54,.53,(.43,1.17))
    rim = mask(absval(diff(add(bead,mul(fine,.22)),.565)),.071,-.141)
    salt = noise('Chalk',8.79,3.73,.61,.73)
    grit = cells('Dust',27.25)
    finish('silt',[mask(grit,.387,-.219),mul(rim,level(wet,2.31)),
        mask(weight(salt,wet,.43),.564,.224)])


def wipers():
    material('Automotive glass • beads / windblown residue / buff marks')
    beads = cells('Larger beads',8.68,1.13)
    fine = cells('Mist',29.94,1.01)
    run = noise('Water film',6.25,3.22,.51,.62,(2.33,.45))
    drops = mask(add(beads,mul(run,.3)),.513,-.25)
    spots = mask(fine,.336,-.172)
    haze = noise('Wash marks',4.58,3.73,.48,.52,(.24,2.79))
    finish('wipers',[drops,spots,level(weight(haze,run,.42),3.52)])


def scale_rust():
    material('Metal • exposed primer / iron oxide / steel pitting')
    scale = noise('Scale',3.21,5.46,.59,.62)
    freckles = noise('Pits',16.8,2.21,.53,.36)
    rim = mask(absval(diff(scale,.535)),.019,-.037)
    primer = weight(rim,mask(scale,.55,.093),.52)
    rust = noise('Iron oxide',7.4,2.69,.49,.57,(1.33,.41))
    pits = mask(weight(freckles,scale,.33),.601,.181)
    finish('scale_rust',[primer,level(rust,3.37),pits])


def bark_scales():
    material('Trunk • splitting bark / sap wood / lichen')
    old = noise('Bark',3.67,3.2,.46,.68,(1.81,.39))
    rim = cells('Scale',3.89,.27,.94)
    rim2 = cells('Scale edge',3.89,.27,.94,True)
    cracking = mask(add(diff(rim2,rim),mul(old,.22)),.213,-.172)
    fibre = noise('Fissures',8.37,3.46,.59,.34,(1.94,.24))
    green = noise('Lichen',4.85,4.56,.59,.42)
    finish('bark_scales',[cracking,level(weight(fibre,old,.31),2.97),mask(green,.58,.092)])


def lamella():
    material('Leaf • chlorophyll / margins / translucent cells')
    sun = noise('Drying',2.16,3.46,.58,.48,(1.68,.76))
    spots = mask(noise('Scars',7.67,2.98,.54,.91),.644,.131)
    stain = cells('Leaf cells',15.62,.57,.85)
    light = mask(stain,.536,.32)
    finish('lamella',[level(sun,2.63),spots,light],512)


def pollen():
    material('Petal • fine radial striae / pollen / pigment')
    red = noise('Veining',5.36,2.86,.52,.37,(2.48,.34))
    fine = cycle(0,43,mul(red,5.2))
    seed = cells('Grains',18.1)
    pollen = mask(seed,.346,-.279)
    dye = noise('Petal pigment',2.49,2.8,.42,.55)
    finish('pollen',[weight(level(red,3.11),add(.5,mul(fine,.47)),.37),
        pollen,level(weight(red,dye,.62),2.96)],512)


def countershade():
    material('Bottlenose • ventral pigment / fine skin ridges / mottling')
    patches = noise('Patchy pigmentation',2.13,4.1,.51,.47,(.82,1.56))
    mottles = noise('Fine mottling',9.,3.28,.46,.13,(.8,2.12))
    flex = noise('Flex skin',4.1,2.77,.52,.49,(.87,2.58))
    ridges = cycle(0,132,mul(flex,12.4))
    specks = cells('Pigment loss',12.3,1.16)
    finish('countershade',[level(weight(patches,mottles,.47),2.87),
        add(.5,mul(ridges,.49)),mul(mask(specks,.295,-.23),mask(mottles,.502,.191))])


def sea_lace():
    material('Swash • bubble edges / cells / clusters')
    large = cells('Bubbles',4.3,1.24)
    rim = diff(cells('Pressed edges',4.3,1.24,second=True),large)
    small = cells('Micro bubbles',13.6,.94)
    edge = mask(absval(diff(small,.405)),.036,-.065)
    foam = noise('Foam streaks',3.1,3.7,.58,.46,(.53,1.4))
    finish('sea_lace',[mask(rim,.036,-.081),weight(mask(large,.387,-.21),edge,.46),
        level(foam,3.04)])


def sun_pool():
    material('Shoal • crossing light / focus / caustic fringe')
    jitter = noise('Refraction',2.33,2.2,.54,.53)
    trough = cells('Surface trough',1.54,1.19)
    contour = diff(cells('Convergence',1.54,1.19,second=True),trough)
    band = mask(contour,.049,-.109)
    pin = mask(contour,.013,-.055)
    fringe = mask(absval(diff(contour,.093)),.023,-.067)
    finish('sun_pool',[mul(weight(band,pin,.49),add(.34,mul(jitter,1.12))),
        level(jitter,2.78),fringe])


def tidemark():
    material('Tide • clusters of limpets / calcite / marine algae')
    colony = noise('Attachment',2.7,3.27,.51,.49,(.8,1.36))
    cluster = mask(colony,.52,.16)
    seed = cells('Barnacles',8.4,1.03)
    rim = mask(absval(diff(seed,.257)),.106,-.138)
    algae = noise('Filament growth',6.3,3.92,.52,.37,(1.71,.81))
    finish('tidemark',[mul(cluster,rim),mul(cluster,mask(seed,.388,-.14)),
        level(weight(algae,colony,.43),3.73)])


def moulded():
    material('Blow-moulded plastic • orange peel / flow marks / scuffed patches')
    pores = cells('Textured die',25.,1.03)
    hills = noise('Plastic grain',36.,1.87,.54,.23)
    flow = noise('Flow marking',2.8,3.9,.52,.38,(.25,3.54))
    scuff = noise('Repeated handling',4.81,3.14,.53,.33,(1.29,.95))
    finish('moulded',[weight(mask(pores,.466,-.368),level(hills,2.7),.76),
        level(flow,2.66),mask(scuff,.625,.099)])


def letterpress():
    material('Print stock • fibres / cracked ink / uncoated patches')
    fibre = noise('Paper tooth',26.,2.34,.54,.68,(.41,1.72))
    bleach = noise('Scuffed surface',3.6,4.04,.57,.89,(.94,1.35))
    scratch = noise('Uncoated fibres',15.4,2.89,.53,.88,(1.89,.43))
    split = mask(absval(diff(scratch,.5)),.025,-.056)
    finish('letterpress',[level(fibre,2.98),mul(mask(bleach,.583,.13),split),level(bleach,2.92)])


def baked_crust():
    material('Sourdough • blister walls / toasted crust / flour')
    blisters = cells('Hollow bubbles',4.7,1.52,.97)
    steam = cells('Steam pores',14.5,1.13,.95)
    crust = noise('Golden crust',2.7,4.17,.59,.781,(.63,1.34))
    bloom = noise('Dusting',12.93,3.07,.46,.26)
    heat = noise('Oven',1.5,2.52,.5,.89)
    finish('baked_crust',[weight(mask(blisters,.33,-.36),mask(steam,.428,-.21),.48),
        level(weight(crust,heat,.32),3.96),
        mul(mask(bloom,.558,.171),mask(crust,.52,-.21))])


def relish():
    material('Deli • condensation / chopped herbs / marbling')
    juice = cells('Oil beads',6.03,1.41,.92)
    seeds = cells('Herbs',11.38,.83)
    fat = noise('Cut surface',5.28,3.9,.57,.976)
    sheen = noise('Oily film',2.64,3.2,.46,.49,(1.24,.96))
    finish('relish',[mul(mask(juice,.431,-.26),mask(sheen,.48,.28)),
        mask(seeds,.345,-.239),level(fat,3.18)],512)


def tinplate():
    material('Tinplate • drawing lines / dings / speckled oxide')
    grain = noise('Rolled steel',17.6,2.3,.52,.14,(.146,2.63))
    crush = noise('Work hardening',2.63,2.5,.54,.23,(1.54,.43))
    oxidation = noise('Spots',13.,3.28,.57,.46)
    marks = cells('Early pits',5.65,1.29)
    finish('tinplate',[level(grain,2.96),level(crush,3.1),
        mul(mask(oxidation,.537,.23),mask(marks,.451,-.25))])


def quartersawn():
    material('Quartersawn oak • medullary rays / varnish / latewood')
    rays = cells('Wood rays',6.39,4.39,.83)
    fibres = noise('Open pores',8.5,3.11,.48,.56,(.41,3.7))
    knot = noise('Knot turns',2.09,3.27,.5,.63,(.63,2.17))
    bands = cycle(1,48,add(mul(knot,17.3),mul(fibres,2.51)))
    end = noise('Finish rubbed back',3.44,3.6,.58,.36,(.45,1.34))
    finish('quartersawn',[mul(mask(rays,.413,-.29),mask(fibres,.43,.216)),level(end,3.3),
        weight(add(.5,mul(bands,.49)),level(fibres,2.71),.59)])


def crazing():
    material('Glazed stoneware • hairlines / crazing / stippled glaze')
    wide = diff(cells('Fired tension',2.21,1.13,second=True),cells('Glaze',2.21,1.13))
    fine = diff(cells('Crazing',7.26,1.15,second=True),cells('Glaze cells',7.26,1.15))
    glass = noise('Thickness',1.93,4.2,.52,.34)
    spots = noise('Porcelain surface',18.,3.29,.52,.28)
    finish('crazing',[mask(wide,.0141,-.031),mul(mask(fine,.021,-.046),mask(glass,.49,.229)),
        level(weight(spots,glass,.5),3.57)])


def calcite():
    material('Recrystallised limestone • main vein / translucent halo / mineral seams')
    folded = noise('Folded beds',1.04,5.11,.57,1.83,(.56,1.22))
    split = noise('Calcite crystals',9.7,3.33,.51,.47)
    branch = noise('Calcite inclusions',3.1,3.71,.61,1.26,(.58,1.26))
    fault = absval(diff(weight(folded,split,.14),.478))
    finish('calcite',[mask(fault,.009,-.02),mask(fault,.045,-.085),
        level(weight(branch,split,.37),3.24)])


def woven_cane():
    material('Seat covers • interlaced yarn / fibre / cushion wear')
    clump = noise('Warp wander',3.26,2.78,.49,.27)
    warp = cycle(0,49,mul(clump,2.97))
    weft = cycle(1,53,mul(clump,2.41))
    crossing = mul(warp,weft)
    rib = add(mul(op('MAXIMUM',absval(warp),absval(weft)),.6),mul(crossing,.29))
    fuzz = noise('Stray fibre',23.7,2.27,.57,.54,(1.38,.59))
    wear = noise('Polished fibres',2.1,3.32,.52,.68)
    finish('woven_cane',[rib,level(fuzz,2.61),level(wear,2.68)])


def acoustic():
    material('Acoustic plaster • pinholes / plaster fibre / trowel')
    puncture = cells('Air pockets',16.6,1.26,.97)
    streak = noise('Mineral fibre',16.8,2.57,.54,.45,(.78,1.41))
    plaster = noise('Uneven trowel',3.8,3.7,.61,.37)
    finish('acoustic',[mask(puncture,.296,-.21),level(streak,2.96),level(plaster,2.99)],512)


def creosote():
    material('Sleepers • checks / creosote / end grain')
    fibre = noise('Checking',5.9,3.4,.41,.97,(.52,3.26))
    line = absval(diff(fibre,.519))
    crack = mask(line,.016,-.034)
    aging = noise('Crack depth',2.47,3.6,.57,.42,(.62,1.93))
    stain = noise('Tar',2.1,4.3,.59,.47,(.55,1.53))
    saw = noise('Saw cuts',14.34,2.16,.52,.26,(2.51,.23))
    finish('creosote',[mul(crack,mask(aging,.493,.214)),level(stain,3.16),level(saw,2.89)])


def mill_scale():
    material('Girder • oxide flakes / hot rolled steel / paint bloom')
    flaky = noise('Blister',6.37,4.05,.58,.73)
    raw = noise('Exposed steel',11.36,3.87,.57,1.02,(.63,1.83))
    patches = noise('Paint wear',2.94,3.46,.61,.61,(.76,1.34))
    outer = mask(weight(patches,flaky,.43),.592,.064)
    inner = mask(weight(patches,flaky,.43),.613,.034)
    finish('mill_scale',[outer,level(raw,3.49),inner])


def brake_dust():
    material('Metro • iron dust / rinsed-off streaks / traffic film')
    plume = noise('Oxide powder',5.03,4.,.66,.41,(.82,1.19))
    lines = noise('Wash',7.4,2.93,.57,.17,(3.84,.29))
    rinse = noise('Drips',2.6,3.27,.58,.27,(3.41,.57))
    grit = cells('Trapped flecks',18.3,.93)
    finish('brake_dust',[level(plume,3.12),level(weight(lines,rinse,.63),3.43),
        mask(grit,.322,-.235)])


def grained_glass():
    material('Train window • etched edge / hand marks / wash streaks')
    wipe = noise('Wiped arcs',4.43,3.56,.42,.83,(.86,.57))
    band = cycle(1,121,mul(wipe,51.3))
    wipe_mask = noise('Interrupted streak',2.8,3.71,.51,.42)
    scuff = noise('Wind scratches',19.7,2.61,.56,.25,(.12,1.86))
    finish('grained_glass',[mul(mask(scuff,.652,.16),mask(wipe_mask,.5,.31)),
        level(wipe_mask,3.37),weight(level(wipe,2.81),add(.5,mul(band,.49)),.29)])


def mould_sand():
    material('Sand casting • pitting, silica, iron oxide and rubbed edges')
    pits = cells('Lost sand',16.,1.4)
    spar = noise('Spalling edges',7.5,3.2,.57,.21)
    cut = noise('Sanded face',12.4,2.6,.46,.13,(.23,1.82))
    rust = noise('Iron inclusions',1.49,4.1,.61,.23)
    finish('mould_sand',[mask(weight(pits,spar,.42),.755,.21),level(weight(spar,cut,.54),3.18),
        mask(weight(rust,spar,.21),.564,.224)],512)


def spar_varnish():
    material('Bench slats • earlywood grain, fissures, chipped marine varnish')
    flow = noise('Long cracks',1.76,3.7,.46,.19,(.32,1.83))
    ring = cycle(1,30,mul(flow,17.))
    streaks = noise('Sanded fibres',5.1,2.7,.46,.33,(.24,3.6))
    bleached = noise('Weathered varnish',3.17,4.1,.53,.18,(.36,1.72))
    grain = weight(streaks,add(.5,mul(ring,.317)),.31)
    finish('spar_varnish',[level(grain,2.8),mask(weight(bleached,streaks,.33),.585,.187),
        mul(mask(flow,.536,.16),mask(grain,.332,.129))],512)


def retroreflector():
    material('Sign film • cube corners, adhesive grid, faded print')
    top = cycle(1,29,0.)
    left = cycle(0,29,0.)
    dye = noise('Colour drift',2.18,4.,.54,.25)
    edge = noise('Split adhesive',12.,2.2,.56,.26)
    split = op('MAXIMUM',top,left)
    finish('retroreflector',[level(dye,3.7),mask(split,.92,.15),
        weight(level(edge,2.76),add(.5,mul(mul(left,top),.5)),.57)],512)


def verdigris():
    material('Shop brass • age bloom, suspended dust and fine scouring lines')
    copper = noise('Green copper salts',2.43,4.8,.62,.22)
    spray = noise('Pits at a seam',14.75,3.1,.57,.21)
    wipe = noise('Buffing passes',6.8,2.6,.44,.27,(.17,3.51))
    finish('verdigris',[mask(weight(copper,spray,.21),.545,.15),
        mask(spray,.596,.238),level(weight(wipe,spray,.22),3.61)],512)


def suncloth():
    material('Canopy • dip dyed canvas, dry patches and puckered seams')
    warp = cycle(0,117,mul(2.36,noise('Loom',3.14,2.63,.52,.38)))
    weft = cycle(1,109,mul(1.61,noise('Tension',2.23,2.92,.58,.23)))
    chalk = noise('Sun and wash',2.44,4.33,.52,.17,(1.27,.47))
    wax = noise('Rainproof coating',8.27,3.23,.335,.24,(1.19,.26))
    finish('suncloth',[level(chalk,3.),add(.5,mul(weight(warp,weft,.48),.49)),
        level(weight(wax,chalk,.18),3.1)],512)


def incisor():
    material('Enamel • scalloped optical depth, fine ridges and transmission')
    # UV follows the crown from the biting edge to the gum. The narrow
    # lower margin transmits more light between the three rounded lobes.
    u,v=b.axes.outputs[0],b.axes.outputs[1]
    edge=mul(2.,absval(diff(u,.5)))
    body=diff(1.,mul(.46,op('POWER',edge,3.)))
    ridges=noise('Growth bands',5.74,2.12,.46,.03,(.14,4.23))
    flutes=noise('Enamel rods',6.43,2.4,.39,.1,(1.62,.08))
    scallop=cycle(0,3,add(1.48,mul(flutes,.69)))
    tip=diff(1.,mask(add(v,mul(scallop,.049)),.106,.158))
    depth=mul(body,add(.63,mul(.37,mask(v,.181,.36))))
    finish('incisor',[mul(depth,level(flutes,.47,.12)),level(weight(ridges,flutes,.43),3.2),tip],512)


def laminate():
    material('Aviator • dye gradient, deposited coating and edge thickness')
    u,v=b.axes.outputs[0],b.axes.outputs[1]
    x=diff(u,.5)
    y=diff(v,.5)
    radial=mul(4.,add(mul(x,x),mul(y,y)))
    film=noise('Oxide deposition',2.5,2.42,.374,.21,(.91,.48))
    top=mask(add(v,mul(.12,radial)),.574,.76)
    rim=mask(radial,.694,.47)
    finish('laminate',[top,level(film,2.74),rim],512)


def gilding():
    material('Rolled gold • buffing marks, polish and plating')
    brush=noise('Drawn wire',15.,3.39,.48,.22,(.039,2.23))
    wisps=cycle(1,174,mul(3.,noise('Buffing wheel',2.44,2.64,.54,.4)))
    body=noise('Gold fill',3.61,3.21,.41,.15,(.56,.98))
    finish('gilding',[level(brush,2.82),mask(add(brush,mul(wisps,.043)),.61,.121),level(body,2.91)],512)


def velour():
    material('Velvet • brushed nap, raised pile and crushed yarn')
    nap=noise('Raking light',2.01,3.83,.54,.25,(1.06,.355))
    tuft=cells('Tufts',21.65,1.16)
    wear=noise('Crushed pile',12.1,3.27,.46,.26,(1.24,.49))
    finish('velour',[level(nap,3.55),mask(tuft,.492,.598),mask(wear,.602,.213)],512)


def ripstop():
    material('Race banner • double yarn, tension and weave')
    drift=mul(noise('Wind tension',2.94,3.14,.43,.18),1.28)
    warp=mask(cycle(0,9,drift),.924,.117)
    weft=mask(cycle(1,9,drift),.924,.117)
    threads=add(cycle(0,127,drift),cycle(1,109,drift))
    finish('ripstop',[op('MAXIMUM',warp,weft),mul(drift,.831),add(.5,mul(.235,threads))],512)


def mitt():
    material('Boxing glove • dyed cowhide, compressed grain and sweat')
    fold=cells('Pull',5.3,1.94)
    grain=cells('Small grain',24.8,.894)
    damp=noise('Worn knuckles',2.43,3.6,.44,.14)
    finish('mitt',[mask(fold,.503,.81),mask(grain,.475,.61),level(damp,2.76)],512)


def brightwork():
    material('Coach • extruded aluminium, road dust and buffing haze')
    cut=noise('Extruded grooves',13.5,2.37,.46,.23,(.036,2.69))
    dust=cells('Road dust',15.45,.847)
    haze=noise('Rolling polish',4.1,3.07,.52,.21,(.294,1.633))
    finish('brightwork',[level(cut,3.55),mask(dust,.247,.262),level(haze,3.13)],512)


def solar_cells():
    material('Polycrystalline cell • growth boundaries, silver lines and anti-glare film')
    mosaic=cells('Growth',5.94,.9,.713)
    neighbour=cells('Adjacent facet',5.94,.9,.713,True)
    border=diff(1.,mask(diff(neighbour,mosaic),.041,.073))
    finger=mask(cycle(1,69,0.),.859,.237)
    silicon=noise('Wafer finish',4.5,2.35,.38,.08)
    finish('solar_cells',[border,finger,level(weight(silicon,mosaic,.18),2.83)],512)


def mill_finish():
    material('Anodised frames • longitudinal grain, polishing haze and washed edges')
    polish=noise('Polish',4.47,3.07,.38,.24,(.491,1.992))
    brush=noise('Die lines',16.4,2.61,.44,.34,(.062,2.27))
    drops=noise('Water path',6.74,3.85,.46,.33,(1.33,.274))
    finish('mill_finish',[level(brush,2.77),level(polish,2.98),mask(drops,.589,.247)],512)


def cooling_fins():
    material('Heat exchanger • folded fins, protective mesh and trapped dirt')
    dust=noise('Clogging',5.15,3.44,.56,.263)
    flute=cycle(0,43,mul(dust,1.103))
    ribs=cycle(1,11,mul(.45,dust))
    finish('cooling_fins',[add(.5,mul(.48,flute)),mask(ribs,.823,.219),mask(dust,.541,.297)],512)


def terracotta():
    material('Planter • unglazed clay, wheel marks and lime bloom')
    tone=noise('Clay body',7.32,3.46,.57,.18)
    ripple=cycle(1,63,mul(7.23,noise('Wheel runout',2.98,2.6,.43,.39,(.328,1.51))))
    salt=noise('Efflorescence',3.65,4.28,.51,.375)
    finish('terracotta',[level(tone,3.92),add(.5,mul(ripple,.479)),mask(salt,.611,.144)],512)


def sash():
    material('Wood sash • old layers, checked paint and exposed grain')
    layer=noise('Primer',2.6,4.6,.617,.214)
    cracks=absval(diff(noise('Crazing',7.47,2.6,.47,.356,(.299,1.887)),.5))
    brush=noise('Brush',16.24,3.11,.51,.197,(.042,2.86))
    finish('sash',[mask(layer,.58,.167),diff(1.,mask(cracks,.011,.021)),level(brush,3.37)],512)


def calcification():
    material('Fountain walls • lime, runoff under coping and polished glaze')
    water=noise('Trickles',5.33,4.8,.63,.19,(2.47,.39))
    scale=noise('Calcium deposits',2.48,4.77,.57,.59)
    glaze=noise('Oxide glaze',9.14,3.37,.45,.38)
    finish('calcification',[mask(weight(scale,water,.249),.539,.157),level(water,3.42),level(glaze,3.62)],512)


def basin_light():
    material('Wishing pool • wind ripples, jet ripples and converging rays')
    r=noise('Wave from spillway',3.18,3.87,.391,.469,(.54,1.317))
    g=noise('Wave from bank',2.87,3.02,.45,.271,(1.114,.71))
    fold=absval(diff(cells('Wave',3.66,1.062),cells('Return',3.66,1.062,.9,True)))
    finish('basin_light',[level(r,3.21),level(g,3.72),diff(1.,mask(fold,.094,.192))],512)


def die_strike():
    material('Brass • radial metal flow, burnish and oxide')
    u,v=b.axes.outputs[0],b.axes.outputs[1]
    angle=op('ARCTAN2',diff(u,.5),diff(v,.5))
    polish=noise('Handling',11.1,3.48,.411,.32)
    radial=op('SINE',add(mul(169.,angle),mul(7.83,polish)))
    oxide=noise('Tarnish',3.42,3.89,.521,.217)
    finish('die_strike',[add(.5,mul(radial,.414)),level(polish,3.69),mask(oxide,.585,.175)],512)


def wingcase():
    material('Exterminator • wing veins, shell stippling and chitin')
    streak=noise('Vein curve',3.21,2.45,.418,.22,(.74,.327))
    veins=mask(cycle(0,28,mul(11.,streak)),.87,.21)
    shell=noise('Tortoiseshell',3.65,4.11,.59,.33,(1.428,.576))
    dots=cells('Pores',23.73,.81)
    finish('wingcase',[veins,level(shell,3.83),mask(dots,.342,.332)],512)


def latex():
    material('Dash balloons • stretched neck, redipped rubber and bloom')
    pull=cycle(0,43,mul(6.57,noise('Pull',3.281,2.63,.48,.375)))
    thin=noise('Film thickness',4.25,3.62,.391,.143,(.93,.264))
    bloom=noise('Surface talc',18.69,3.45,.42,.123)
    finish('latex',[add(.5,mul(pull,.48)),level(thin,3.22),mask(bloom,.562,.216)],512)


def polished_floor():
    material('Motor pool • buffing arcs, inclusions and rubber transfer')
    scratch=noise('Polisher',17.3,3.11,.458,.441,(.067,1.86))
    chip=cells('Fine aggregate',14.33,.97)
    drag=noise('Transfer',7.23,4.28,.52,.214,(1.76,.343))
    finish('polished_floor',[level(scratch,3.35),mask(chip,.284,.327),mask(drag,.585,.188)],512)


def duck_canvas():
    material('Rooftop ring • crossed fibres, knops and burnished high spots')
    drift=mul(2.2,noise('Thread tension',2.34,3.01,.477,.31))
    x=cycle(0,139,drift)
    y=cycle(1,111,mul(drift,1.31))
    wax=noise('Wax',4.56,2.92,.434,.34)
    pilling=cells('Knops',21.47,.763)
    finish('duck_canvas',[add(.5,mul(.24,add(x,y))),level(wax,3.52),mask(pilling,.224,.195)],512)


COLLECTIONS = {
    'architecture': [solar_cells,mill_finish,cooling_fins,terracotta,sash],
    'plaza': [calcification,basin_light,die_strike],
    'missions': [wingcase,latex,polished_floor,duck_canvas],
    'closeup': [incisor,laminate,gilding],
    'events': [velour,ripstop,mitt,brightwork],
    'curbside': [mould_sand,spar_varnish,retroreflector,verdigris,suncloth],
    'transit': [creosote,mill_scale,brake_dust,grained_glass],
    'interiors': [quartersawn,crazing,calcite,woven_cane,acoustic],
    'props': [moulded,letterpress,baked_crust,relish,tinplate],
    'coast': [countershade,sea_lace,sun_pool,tidemark],
    'greenery': [bark_scales,lamella,pollen],
    'motors': [lacquer,burnish,silt,wipers,scale_rust],
    'facades': [fireclay,travertine,leaching,lichen,gravelroof],
    'street': [chipseal,squeegee,stripe,spall,rainwash],
    'wardrobe': [indigo,nappa,slub,plastisol],
    'cast': [cuticle,vermilion,stroma,vellus],
}


if __name__=='__main__':
    tiles = {f.__name__:f for group in COLLECTIONS.values() for f in group}
    for name in sys.argv[1:] or COLLECTIONS:
        if name in COLLECTIONS:
            for job in COLLECTIONS[name]:
                job()
        else:
            tiles[name]()
