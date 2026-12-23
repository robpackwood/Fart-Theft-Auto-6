"""Stage Gas City window displays in Blender and render two parallax planes per bay."""
import bpy
from pathlib import Path
from math import pi, sin, cos
import random
import sys
from mathutils import Vector
import fittings as kit

scene = bpy.context.scene
WORK = kit.WORK / 'windows'
WORK.mkdir(parents=True, exist_ok=True)
scene.render.engine='CYCLES'
scene.cycles.device='CPU'
scene.cycles.samples=12
scene.cycles.max_bounces=4
scene.cycles.diffuse_bounces=2
scene.cycles.glossy_bounces=2
scene.cycles.use_denoising=True
scene.cycles.sample_clamp_indirect=3.
scene.render.threads_mode='FIXED'
scene.render.threads=8
scene.render.resolution_x=768
scene.render.resolution_y=576
scene.render.resolution_percentage=100
scene.render.film_transparent=True
scene.render.image_settings.file_format='PNG'
scene.render.image_settings.color_mode='RGBA'
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
scene.world=bpy.data.worlds.new('Ambient skylight')
scene.world.color=(.067,.098,.157)

# Props, millwork and lighting are modelled in metres. +Z points towards
# the viewer in the helpers. Blender stores the geometry in Z-up space.
OAK='a8754d'
NUT='57382c'
CREAM='eadac1'
BRASS='c2904c'
SALMON='bc5544'
TEAL='2a635f'
BLUE='25445a'
JET='192129'
PEARL='f0e9dd'
LIGHT='ffe1a0'
METAL='909fa6'
ICE='9ee5ff'
INK='112c37'
DYES=['bb6447','5e8288','dfbd72','304357','924948','3b604a','ce8450','535162','92a6a2']
sets=[]
paints={}
counter=0


def component(obj):
    obj['plane']=plane
    return obj


def block(name,x,y,z,w,h,d,tint,tag=0,b=.008,tilt=0.):
    return component(kit.box(name,(x,y,z),(w,h,d),tint,tag,tilt=tilt,bevel=min(b,min(w,h,d)*.44),bevel_steps=3))


def lathe(name,x,y,z,profile,tint,tag=0):
    return component(kit.turned(name,(x,y,z),profile,24,tint,tag,rounded=True))


def cord(name,a,b,r,tint,tag=0):
    kit.tube(name,[a,b],[r,r],10,tint,tag)
    return component(kit.group.objects[-1])


def lamp(x,y,z,energy,radius,color):
    data=bpy.data.lights.new('Practical','POINT')
    data.color=color
    data.energy=energy
    data.shadow_soft_size=radius
    bulb=bpy.data.objects.new('Practical',data)
    kit.group.objects.link(bulb)
    bulb.location=(x,-z,y)


def area(x,y,z,power,width,height,color,target):
    data=bpy.data.lights.new('Diffuse bounce','AREA')
    data.color=color
    data.energy=power
    data.shape='RECTANGLE'
    data.size=width
    data.size_y=height
    lamp=bpy.data.objects.new('Luminous panel',data)
    kit.group.objects.link(lamp)
    lamp.location=(x,-z,y)
    lamp.rotation_euler=(Vector((target[0],-target[2],target[1]))-lamp.location).to_track_quat('-Z','Y').to_euler()


def open_set(name,index,tint,office=False):
    global plane,randomizer
    randomizer=random.Random(8300+index)
    plane=0
    kit.start(name)
    sets.append(kit.group)
    block('Plaster',0,1.5,-1.6,4.4,3.4,.127,tint,17)
    block('Parquet',0,-.067,0,4.25,.136,3.15,NUT,4)
    block('Ceiling',0,3.061,0,4.25,.128,3.15,CREAM)
    for side in [-1,1]:
        block('Return',side*2.074,1.51,0,.101,3.09,3.156,tint,17)
    block('Skirting',0,.086,-1.521,4.07,.172,.054,NUT,4)
    block('Crown',0,2.918,-1.492,4.07,.129,.177,OAK,4)
    block('Cove strip',0,2.853,-1.465,3.977,.019,.061,LIGHT,3)
    area(-.35,2.77,2.71,118.,3.99,2.17,(.74,.85,1.),(0.,1.43,-.47))
    area(.063,2.84,-.43,91.,3.39,1.26,(.83,.914,1.) if office else (1.,.78,.56),(0.,.14,-1.17))
    area(-.5,2.76,-1.31,37.,2.78,.19,(1.,.657,.37),(-.13,1.69,-1.55))


def prop(label,x,y,z,scale=1.,angle=0.):
    for obj in kit.groups[label].objects:
        copy=obj.copy()
        kit.group.objects.link(copy)
        component(copy)
        copy.location=(x,-z,y)
        copy.scale=(scale,scale,scale)
        copy.rotation_euler.z=angle


def picture(x,y,w,h,theme):
    # A small original screen print with cut-paper silhouettes.
    block('Gallery frame',x,y,-1.443,w,h,.065,NUT,4)
    block('Mat',x,y,-1.405,w-.059,h-.059,.018,PEARL)
    block('Print',x,y,-1.393,w-.17,h-.17,.012,theme)
    block('Horizon',x,y-h*.171,-1.383,w-.17,h*.318,.008,BLUE)
    for k in range(13):
        height=randomizer.uniform(.071,.364)*h
        block('Skyline',x+(k-6)*(w-.203)/13.,y-h*.27+height*.5,-1.374,(w-.194)/13.2,height,.009,randomizer.choice([INK,TEAL,BLUE]))
    disc=lathe('Sun',0,0,0,[(.0,w*.081),(.012,w*.081)],LIGHT)
    disc.location=(x+.16*w,1.37,y+.14*h)
    disc.rotation_euler.x=pi*.5


def cabinet(x,w,y,z=-1.207):
    block('Buffet',x,y*.5,z,w,y,.576,NUT,4,.028)
    block('Slab',x,y+.024,z,w+.054,.06,.605,CREAM,12)
    for j in [-1,1]:
        block('Cupboard',x+j*w*.244,y*.524,z+.286,w*.47,y*.807,.036,OAK,4)
        block('Handle',x+j*.071,y*.69,z+.328,.022,.097,.036,BRASS,11)


def library(x,width):
    block('Cabinet back',x,1.287,-1.455,width,2.574,.035,NUT,4)
    for j in [-1,1]:block('Upright',x+j*width*.5,1.287,-1.31,.045,2.574,.388,OAK,4)
    for j in range(7):
        y=.099+j*.41
        block('Shelf',x,y,-1.294,width+.065,.044,.418,OAK,4)
        if j==6:break
        slot=x-width*.5+.047
        while slot<x+width*.5-.087:
            w=randomizer.uniform(.038,.095)
            height=randomizer.uniform(.218,.359)
            depth=-1.147+randomizer.uniform(-.018,.028)
            block('Book',slot+w*.5,y+.024+height*.5,depth,w-.002,height,.174,randomizer.choice(DYES),6,.004)
            if randomizer.random()<.51:
                block('Foil',slot+w*.5,y+.072,depth+.087,w-.009,.011,.004,CREAM,11,.001)
            slot+=w


def standing_lamp(x,y,z):
    lathe('Weighted base',x,y,z,[(0,.161),(.034,.174),(.065,.098)],BRASS,11)
    cord('Reading light',(x,y+.044,z),(x,y+1.603,z),.016,BRASS,11)
    lathe('Shade',x,y+1.242,z,[(0,.306),(.014,.298),(.315,.188),(.321,.182)],LIGHT,3)
    lamp(x,y+1.166,z,24.,.153,(1.,.596,.255))


def display(x,y,z,code=0):
    block('Pedestal',x,y+.018,z,.26,.028,.198,METAL,11)
    block('Arm',x,y+.162,z,.063,.297,.065,METAL,11)
    block('Casing',x,y+.364,z,.709,.416,.052,JET,0,.022)
    block('Screen',x,y+.366,z+.027,.681,.386,.012,INK,0)
    block('Sidebar',x-.279,y+.366,z+.036,.105,.373,.004,TEAL)
    for r in range(10):
        w=randomizer.uniform(.17,.431)
        block('Row',x-.184+w*.5,y+.504-r*.032,z+.037,w,.009,.003,ICE if (r+code)%3 else LIGHT,3)
    block('Keyboard',x,y+.018,z+.279,.479,.034,.137,JET)


def desk(x,y,z,w):
    block('Desk',x,y,z,w,.078,.798,OAK,4,.027)
    for k in [-1,1]:
        block('Leg',x+(w*.5-.089)*k,y*.5,z,.079,y,.677,JET,11)
        block('Foot',x+(w*.5-.089)*k,.042,z,.105,.081,.733,BRASS,11)


def apartment(i):
    global plane
    open_set(['Reading room','Seaside suite','Record loft','Conservatory'][i],i,[TEAL,'af7b57','917171','bfaf8e'][i])
    if i==0:
        library(-1.368,1.177)
        picture(.497,1.835,1.656,1.086,SALMON)
        cabinet(.472,1.962,.726)
        prop('palm',1.572,0,-.811,.91)
    elif i==1:
        block('Bed',-.31,.218,-.396,1.804,.39,2.13,NUT,4,.081)
        block('Headboard',-.31,.666,-1.411,1.929,1.131,.136,BLUE,16,.052)
        block('Down',-.31,.494,-.393,1.791,.201,2.14,PEARL,16,.076)
        prop('quilt',-.31,.631,-.039,1.2)
        for j in [-1,1]:prop('pillow',-.31+j*.403,.657,-1.054,1.12)
        picture(-.31,2.004,1.558,1.076,TEAL)
        standing_lamp(1.321,0,-.771)
    elif i==2:
        cabinet(-.371,2.761,.848)
        for j in [-1,1]:
            block('Speaker',-.371+1.067*j,1.196,-1.19,.381,.569,.296,JET)
            for k in range(3):
                block('Bass port',-.371+1.067*j,1.067+k*.144,-1.013,.283,.024,.07,BRASS,11)
        picture(-.381,1.899,1.373,1.273,'cc914e')
        library(1.531,.771)
    else:
        for k in [-1,1]:
            picture(.883*k,1.953,1.175,1.275,TEAL if k==1 else BLUE)
            prop('palm',k*1.536,0,-.572,1.16,.641*k)
    plane=1
    if i==1:
        prop('palm',-1.42,.0,.705,1.27)
        return
    for side in [-1,1]:
        block('Foot',.691*side,.103,.381,.088,.201,.387,NUT,4)
    block('Sofa',0,.301,.433,1.889,.368,.711,BLUE if i==3 else SALMON,16,.144)
    for side in [-1,1]:
        block('Seat',side*.421,.492,.521,.829,.21,.53,'cc784c' if i==0 else BLUE,16,.087)
        block('Arm',side*.898,.506,.492,.139,.491,.71,NUT,16,.056)
        block('Back',side*.412,.739,.209,.829,.677,.233,TEAL if i==3 else SALMON,16,.105,-.138)
        block('Throw pillow',side*.521,.789,.418,.364,.347,.147,CREAM if side<0 else 'eca23c',16,.073,-.172)
    standing_lamp(-1.239 if i==2 else 1.221,0,.312)


def office(i):
    global plane
    open_set(['Accounts','Studio','Library','Broadcast'][i],4+i,['9ca6ad','38636a','b7916d','355065'][i],True)
    if i==0:
        library(1.261,1.294)
        block('Board',-.654,1.649,-1.426,2.115,1.131,.093,PEARL)
        for k in range(15):
            h=randomizer.uniform(.117,.642)
            block('Chart',-1.481+k*.118,1.246+h*.5,-1.354,.072,h,.032,TEAL if k%3 else SALMON)
    elif i==1:
        picture(-.43,1.921,1.596,1.11,'cb8150')
        prop('palm',1.321,.0,-.911,1.29)
        cabinet(-.518,1.992,.899)
    elif i==2:
        for side in [-1,1]:library(side*.972,1.874)
    else:
        for k in range(5):
            block('Sound panel',k*.81-1.62,1.682,-1.411,.705,1.951,.067,JET,16)
            for j in range(4):
                block('Diffuser',k*.81-1.888+j*.177,1.682,-1.367,.063,1.899,.047,OAK,4)
        desk(.0,.771,-.68,2.47)
        for side in [-1,1]:display(side*.429,.814,-.813)
    plane=1
    shift=[.062,.484,-.219,.111][i]
    desk(shift,.767,.477,2.349 if i!=2 else 1.811)
    if i!=3:
        for k in range([2,1,1][i]):
            display(shift+k*.781-.359,.812,.29,k)
    else:
        for j in range(24):
            h=randomizer.uniform(.021,.109)
            block('Fader',-.842+j*.076,.802+h*.5,.62,.057,h,.092,ICE if j%7==0 else METAL,11)
    prop('chair',shift+.37,.498,1.024,1.07,.31)
    if i==1:standing_lamp(-1.342,.0,.564)
    if i==0 or i==2:prop('palm',-1.426 if i==0 else 1.431,.0,.35,1.054,.738)


def shop(i):
    global plane
    open_set(['Corner market','Bottle shop','Wash and fold','Supper club'][i],8+i,[TEAL,NUT,'89a4ac','572d24'][i])
    if i==3:
        for side in [-1,1]:
            picture(side*1.098,1.913,1.248,1.171,TEAL if side>0 else SALMON)
            for j in range(5):
                block('Booth',side*(.171+.314*j),.739,-.758,.314,1.407,.278,'8c362e',16,.094)
        standing_lamp(0,0,-1.023)
    else:
        for side in [-1,0,1]:
            block('Shelf upright',1.947*side,1.326,-1.115,.051,2.629,.624,JET,11)
        for row in range(5):
            y=.116+row*.516
            block('Stock shelf',.0,y,-1.089,3.969,.053,.659,OAK,4)
            block('Shelf strip',.0,y+.008,-.748,3.942,.018,.029,BRASS,11)
            for j in range(14):
                x=(j-6.5)*.263
                z=-.966+randomizer.uniform(-.06,.038)
                tint=randomizer.choice(DYES)
                h=randomizer.uniform(.239,.432)
                if i==1:
                    lathe('Bottle',x,y+.028,z,[(0,.071),(.028,.083),(h*.65,.083),(h*.781,.032),(h,.032)],randomizer.choice([TEAL,'543b22','52322f','423f15']),2)
                    lathe('Label',x,y+.086,z,[(.0,.084),(.105,.084)],CREAM if j%3 else tint)
                    lathe('Cap',x,y+h,z,[(.0,.034),(.049,.034)],BRASS,11)
                elif i==2:
                    for k in range(3):
                        block('Towels',x,y+.091+k*.123,z,.243,.123,.312,CREAM if k%2 else tint,16,.044)
                else:
                    block('Carton',x,y+.026+h*.5,z,.195,h,.211,tint)
                    block('Wrap',x,y+.08+h*.412,z+.105,.184,.087,.007,CREAM)
                    block('Label',x,y+.091+h*.412,z+.111,.133,.017,.005,BLUE)
    plane=1
    if i==2:
        # Pendant shades give the upper shelf its own parallax. Keep the
        # bottom three quarters clear for the animated washing machines.
        for x in [-1.267, .0, 1.267]:
            y=2.353+.063*abs(x)
            cord('Braided flex',(x,3.044,.767),(x,y+.176,.767),.013,JET)
            lathe('Rose',x,2.943,.767,[(0,.054),(.034,.086),(.056,.086)],METAL,11)
            lathe('Enamel',x,y,.767,[(0,.217),(.022,.22),(.115,.12),(.138,.073),(.18,.048),(.212,.048)],TEAL,11)
            lathe('Copper lip',x,y-.009,.767,[(.0,.222),(.016,.222)],BRASS,11)
            lathe('Diffuser',x,y-.051,.767,[(0,.027),(.021,.149),(.047,.202)],LIGHT,3)
            lamp(x,y-.116,.767,11.,.113,(1.,.788,.533))
        return
    if i==3:
        for side in [-1,1]:
            desk(side*1.017,.812,.416,1.732)
            prop('chair',side*1.127,.48,1.175,1.03,-side*.24)
            for p in [-1,1]:
                lathe('Plate',side*1.017+p*.42,.862,.549,[(0,.126),(.036,.18),(.038,.192)],CREAM,12)
            lamp(side*1.017,1.161,.535,8.,.078,(1.,.541,.223))
            lathe('Candle',side*1.017,.864,.513,[(0,.044),(.196,.044)],LIGHT,3)
    else:
        cabinet(.0,4.036,.817,.697)
        for j in range(9):
            x=(j-4)*.423
            h=randomizer.uniform(.221,.384)
            if i:
                lathe('Beverage',x,.871,.841,[(0,.074),(.027,.081),(h*.7,.081),(h*.83,.034),(h,.034)],randomizer.choice([TEAL,'664622','461820']),2)
                lathe('Paper',x,.937,.841,[(0,.082),(.115,.082)],randomizer.choice(DYES))
            else:
                block('Parcel',x,.878+h*.5,.836,.299,h,.313,randomizer.choice(DYES),6,.023)
                block('Paper band',x,.879+h*.5,.836,.092,h+.009,.322,CREAM)


def specialty(i):
    global plane
    open_set(['Coffee roaster','Tailor','Travel desk','Delicatessen'][i],12+i,[TEAL,BLUE,'365776','924330'][i])
    if i==0:
        for row in range(3):
            y=.784+row*.534
            block('Oak shelf',0,y,-1.247,3.863,.043,.468,OAK,4)
            block('Lamp',0,y-.017,-1.117,3.81,.014,.051,LIGHT,3)
            for j in range(12):
                x=(j-5.5)*.307
                tint=[NUT,CREAM,OAK,SALMON][(j//3+row)%4]
                block('Coffee bag',x,y+.188,-1.162,.211,.318,.169,tint,6,.024)
                block('Fold',x,y+.367,-1.162,.219,.041,.043,BRASS,11)
                block('Bean label',x,y+.175,-1.075,.144,.131,.022,TEAL if tint!=NUT else OAK)
        plane=1
        cabinet(0,4.134,.803,.677)
        x=-.534
        block('Drip tray',x,.922,.898,1.183,.071,.533,METAL,11)
        block('Body',x,1.166,.655,1.16,.53,.18,SALMON,11,.067)
        block('Espresso machine',x,1.431,.88,1.214,.22,.517,'ae3929',11,.057)
        block('Cup warmer',x,1.531,.884,1.245,.045,.526,METAL,11)
        for shift in [-.347,0,.347]:
            lathe('Group',x+shift,1.185,.968,[(0,.042),(.051,.05),(.081,.096),(.148,.096)],METAL,11)
            cord('Lever',(x+shift,1.278,1.03),(x+shift+.103,1.277,1.284),.022,JET)
            for h in [1.553,1.648,1.744,.958]:
                lathe('Cup',x+shift,h,.972,[(0,.056),(.061,.083),(.101,.08)],PEARL)
            for l in [-1,0,1]:
                block('Switch',x+shift+l*.074,1.423,1.143,.031,.046,.011,LIGHT,3)
        for j in range(4):
            x=.372+j*.298
            lathe('Plate',x,.858,.901,[(.0,.093),(.031,.148)],PEARL)
            lathe('Muffin',x,.892,.902,[(0,.081),(.083,.108),(.12,.139),(.176,.097),(.194,.027)],OAK)
    elif i==1:
        for y in [.86,1.829]:
            cord('Hanging rail',(-1.934,y,-1.141),(1.929,y,-1.141),.028,BRASS,11)
            for j in range(15):
                x=(j-7)*.247
                color=DYES[(j//3+int(y))%len(DYES)]
                cord('Hook',(x,y+.021,-1.136),(x,y-.115,-1.136),.008,BRASS,11)
                block('Sleeve',x,y-.483,-1.117,.229,.758,.476,color,16,.074)
                block('Lapels',x+.058,y-.286,-.888,.081,.299,.058,CREAM,16,.023)
        plane=1
        for side in [-1,1]:
            x=side*.714
            lathe('Tailor form',x,.073,.572,[(0,.224),(.036,.216),(.061,.042),(.713,.023),(.744,.234),(1.147,.188),(1.581,.278),(1.657,.216),(1.706,.083),(1.803,.069)],SALMON if side==1 else TEAL,16)
            lathe('Collar',x,1.678,.572,[(0,.16),(.071,.1)],CREAM,16)
            for k in range(4):
                block('Button',x,1.312+k*.082,.792+.014*k,.026,.026,.04,BRASS,11)
    elif i==2:
        for j in [-1,0,1]:picture(j*1.217,1.863,1.127,1.33,[TEAL,'bd7336','c88270'][j+1])
        prop('palm',-1.43,0,-.491,1.23)
        plane=1
        desk(-.09,.807,.722,2.477)
        display(.471,.851,.694)
        prop('chair',-.641,.49,1.061,1.03,-.31)
        for j in range(5):
            block('Ticket wallet',-.473,.87+j*.05,.715,.299,.047,.184,DYES[j],6)
    else:
        for row in range(4):
            y=.424+row*.519
            block('Shelf',0,y,-1.149,3.83,.044,.492,NUT,4)
            for j in range(13):
                x=(j-6)*.283
                lathe('Preserves',x,y+.027,-1.069,[(0,.107),(.027,.119),(.244,.116),(.295,.084)],randomizer.choice([SALMON,TEAL,OAK]),2)
                lathe('Paper band',x,y+.074,-1.069,[(0,.121),(.115,.121)],PEARL)
                lathe('Cap',x,y+.318,-1.069,[(0,.084),(.041,.084)],BRASS,11)
        plane=1
        cabinet(0,4.124,.827,.597)
        for j in range(9):
            x=(j-4)*.398
            block('Bread',x,.949,.626,.361,.148,.393,'e19d57',0,.061)
            for k in range(3):
                block('Filling',x,1.027+k*.031,.619,.357,.029,.385,[CREAM,SALMON,TEAL][k],0,.012)
            block('Crust',x,1.178,.629,.364,.129,.391,'c78338',0,.061)
        for side in [-1,1]:
            block('Display case',side*1.872,1.279,.891,.041,.84,.057,METAL,11)
        block('Trim',0,1.677,.891,3.82,.047,.091,BRASS,11)
        block('Display light',0,1.648,.891,3.77,.011,.053,LIGHT,3)


def surfaces():
    for (hexcode,tag,role),material in kit.materials.items():
        material.use_nodes=True
        graph=material.node_tree
        p=graph.nodes.get('Principled BSDF')
        color=material.diffuse_color[:]
        p.inputs['Base Color'].default_value=color
        p.inputs['Roughness'].default_value={2:.174,3:.3,11:.276,12:.237,4:.44}.get(tag,.651)
        p.inputs['Metallic'].default_value=.77 if tag==11 else .0
        if tag==3:
            p.inputs['Emission Color'].default_value=color
            p.inputs['Emission Strength'].default_value=1.742
        if tag in [4,16,17,12]:
            texture=graph.nodes.new('ShaderNodeTexNoise')
            texture.location=(-691,-141)
            texture.inputs['Scale'].default_value={4:6.,16:113.,17:76.,12:9.}[tag]
            texture.inputs['Detail'].default_value=4.1
            if tag==4:
                uv=graph.nodes.new('ShaderNodeTexCoord')
                uv.location=(-1176,-173)
                scale=graph.nodes.new('ShaderNodeVectorMath')
                scale.location=(-934,-177)
                scale.operation='MULTIPLY'
                scale.inputs[1].default_value=(1.,3.,17.)
                graph.links.new(uv.outputs['Object'],scale.inputs[0])
                graph.links.new(scale.outputs[0],texture.inputs[0])
            bump=graph.nodes.new('ShaderNodeBump')
            bump.inputs['Strength'].default_value=.418
            bump.inputs['Distance'].default_value=.007
            bump.location=(-346,-194)
            graph.links.new(texture.outputs['Fac'],bump.inputs['Height'])
            graph.links.new(bump.outputs[0],p.inputs['Normal'])
        if tag==16:
            p.inputs['Sheen Weight'].default_value=.249


def stage():
    kit.quilt()
    kit.cushion()
    kit.bentwood()
    kit.palm()
    for source in kit.groups.values():
        source.hide_render=source.hide_viewport=True
    for fn in [apartment,office,shop,specialty]:
        for i in range(4):
            fn(i)
    surfaces()
    camera=bpy.data.cameras.new('Bay projection')
    camera.type='ORTHO'
    camera.ortho_scale=4.
    lens=bpy.data.objects.new(camera.name,camera)
    scene.collection.objects.link(lens)
    lens.location=(0.,-6.,1.5)
    lens.rotation_euler.x=pi*.5
    scene.camera=lens
    for i,collection in enumerate(sets):
        collection.hide_render=collection.hide_viewport=i!=0
    bpy.ops.wm.save_as_mainfile(filepath=str(kit.WORK/'window_sets.blend'),compress=True)


def render(index):
    group=sets[index]
    group.hide_render=group.hide_viewport=False
    for layer in [0,1]:
        # The hidden layer still bounces light and casts contact shadows.
        for obj in group.objects:
            if obj.type=='MESH':obj.visible_camera=(obj['plane']==layer)
        print('Rendering',index,layer,group.name,flush=True)
        scene.render.filepath=str(WORK/('%02d-%d.png'%(index,layer)))
        bpy.ops.render.render(write_still=True)
    group.hide_render=group.hide_viewport=True


if __name__=='__main__':
    stage()
    sets[0].hide_render=sets[0].hide_viewport=True
    for i in ([int(x) for x in sys.argv[1:]] or range(16)):
        render(i)
