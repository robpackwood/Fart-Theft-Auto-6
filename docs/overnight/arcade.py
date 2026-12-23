"""Build the foreground of the independent stores in orthographic pairs.
These are 2.88 by 1.80 metre bays with matching live parallax in Godot.
"""
from sponsor import (xyz,kit,bpy,scene,block,curve,cord,ring,disc,round_part,poly,bead,Vector,Matrix,
    area,set_finish,BLUE,TEAL,SILVER,IVORY,JET,EBONY,RED,GOLD,BLUSH,AQUA,TAN,BROWN,DARK,WOOD,CLOTH,METAL)
from math import cos,sin,pi,tau
import sys, random
import sponsor as studio
import vendor,delicatessen,travel,tableware,roaster,cellar,tailor,laundrette
from displays import rnd
out=studio.ROOT/'.build-tools/overnight/loading'
out.mkdir(parents=True,exist_ok=True)
rnd.seed(8232)
palette=(GOLD,RED,IVORY,AQUA,'467795','cb6d39','843945')

def speaker():
    block('Walnut enclosure',0,.49,0,.59,.98,.42,BROWN,WOOD,.024)
    block('Shadow gap',0,.49,.208,.557,.935,.038,JET,0,.016)
    for y,r in [(.321,.231),(.759,.103)]:
        for depth,dye,scale in [(.237,SILVER,1.),(.247,JET,.955),(.261,'39434f',.803),(.269,JET,.44),(.283,GOLD,.339)]:
            disc('Driver',0,y,depth,r*scale,.024,dye,METAL if dye in (SILVER,GOLD) else 0)
        for j in range(6):
            a=tau*j/6
            disc('Screw',.918*r*cos(a),y+.918*r*sin(a),.268,.008,.006,SILVER,METAL)
    block('Maker mark',.206,.882,.239,.073,.022,.014,GOLD,METAL)

def receiver():
    for y in (.08,.259):
        block('19 inch deck',0,y,0,.649,.164,.431,JET,2,.016)
        block('Brushed plate',0,y,.217,.64,.155,.009,SILVER,METAL)
        for x in (-.17,-.036):
            block('VU meter',x,y,.229,.116,.073,.024,JET)
            block('Backlight',x,y,.242,.092,.051,.005,GOLD,3)
        for k in range(4):disc('Preset',.054+.047*k,y,.248,.019,.044,EBONY)
        disc('Volume',.247,y,.253,.055,.054,GOLD,METAL)
    disc('Turntable',0,.362,.015,.174,.043,SILVER,METAL,'y')
    disc('Vinyl',0,.386,.015,.17,.009,JET,2,'y')
    disc('Label',0,.392,.015,.062,.003,RED,0,'y')
    cord('Arm',(.245,.419,-.157),(.119,.412,.082),.009,SILVER,METAL)

def clock():
    disc('Anniversary case',0,0,0,.55,.236,DARK,WOOD)
    disc('Bezel',0,0,.116,.512,.051,GOLD,METAL)
    disc('Dial',0,0,.152,.46,.021,IVORY)
    for i in range(60):
        a=tau*i/60
        size=.078 if i%5==0 else .033
        r=.436-.5*size
        o=block('Hour' if i%5==0 else 'Minute',0,0,0,.023 if i%5==0 else .007,size,.012,BLUE)
        o.location=xyz(r*sin(a),r*cos(a),.171)
        o.rotation_euler.y=a
    for rotation,length,r,tone in [(-.945,.218,.038,BLUE),(1.03,.339,.018,JET),(3.3,.404,.008,RED)]:
        cord('Hand',(0,0,.184),(length*sin(rotation),length*cos(rotation),.184),r,tone)
    disc('Collet',0,0,.207,.033,.023,GOLD,METAL)

def camera():
    block('Camera body',0,0,0,.839,.498,.308,JET,17,.051)
    for y in [-.233,.217]:block('Case',0,y,0,.849,.073,.325,SILVER,METAL,.019)
    block('Prism',0,.266,0,.353,.201,.273,JET,2,.05)
    block('Shoe',0,.352,-.03,.192,.042,.145,SILVER,METAL)
    for x in [-.312,.312]:
        disc('Dial',x,.282,0,.071,.059,SILVER,METAL,'y')
    for j in range(7):
        disc('Helicoid',0,0,.211+.031*j,.22,.044,SILVER if j in [1,5] else JET,2)
    disc('Glass',0,0,.438,.167,.033,TEAL)
    disc('Coating',0,0,.449,.129,.037,BLUE)
    disc('Aperture',0,0,.476,.072,.029,JET)
    disc('Glint',.057,.071,.474,.034,.013,AQUA)
    disc('Shutter',-.286,.127,.179,.041,.034,RED)

def ventilator():
    disc('Base',0,-.529,0,.318,.061,TEAL,2,'y')
    block('Pivot',0,-.278,-.111,.093,.51,.106,SILVER,METAL)
    disc('Motor',0,0,-.128,.16,.352,TEAL)
    for k in range(4):
        a=tau*k/4
        o=bead('Blade',.231*sin(a),.231*cos(a),.026,(.124,.198,.044),AQUA)
        o.rotation_euler.y=a+.51
    for r in [.144,.236,.323,.421,.443]:
        curve('Cage',[(r*cos(a),r*sin(a),.149-.053*r*r) for a in (tau*i/60 for i in range(61))],.01,SILVER,METAL)
    for k in range(16):
        a=tau*k/16
        cord('Spoke',(0,0,.163),(.44*cos(a),.44*sin(a),.139),.006,SILVER,METAL)
    disc('Hub',0,0,.167,.086,.043,GOLD,METAL)
    disc('Seal',0,0,.196,.056,.021,RED)

def vessel(color=TEAL,pattern=0):
    def radius(y):
        return (.133+.142*sin(.51+pi*y))*((1.-.61*y) if pattern else 1.-.26*cos(2.*pi*(y+.31)))
    shape=[(j/40,radius(j/40)) for j in range(41)]
    round_part('Thrown ceramic',0,0,0,shape,color,12)
    disc('Opening',0,1.001,0,radius(1.)*.76,.003,DARK,0,'y')
    for q in [.053,.351,.373,.485,.947,1.]:ring(0,q,0,radius(q),.012,GOLD)

def flask(hue):
    round_part('Bottle',0,0,0,[(.0,.102),(.017,.145),(.055,.151),(.463,.151),(.51,.137),(.55,.077),(.668,.056)],hue,2)
    for y,r,h,col in [(.681,.071,.074,GOLD),(.611,.062,.027,SILVER),(.29,.154,.19,IVORY)]:
        disc('Wrap',0,y,0,r,h,col,METAL if col!=IVORY else 0,'y')
    disc('Mark',0,.29,.147,.067,.032,hue)

def balloons():
    for j,(x,y,z) in enumerate([(-.283,.709,0),(.289,.737,.031),(.13,1.13,-.07),(-.183,.999,.196),(.058,.643,.213)]):
        curve('Ribbon',[(0,0,0),(x*.58,y*.37,z*.66),(x,y-.138,z)],.006,IVORY)
        bead('Balloon',x,y,z,(.198,.25,.198),palette[j],2)
        bead('Knot',x,y-.258,z,(.019,.026,.018),palette[j])
    disc('Weight',0,.022,0,.086,.056,GOLD,METAL,'y')

def ball():
    bead('Ball',0,0,0,(.364,.364,.364),TAN,17)
    for axis in range(3):
        curve('Seam',[tuple([0.,.364*sin(a),.364*cos(a)][(i+axis)%3] for i in range(3))
            for a in (j*tau/64 for j in range(65))],.009,JET)

def guitar():
    for x,y,rx,ry in [(0,.263,.238,.224),(0,.496,.178,.171)]:bead('Cherry body',x,y,0,(rx,ry,.068),RED)
    block('Fingerboard',0,.826,.031,.081,.808,.061,DARK,WOOD,.014)
    block('Head',0,1.267,.014,.119,.211,.041,GOLD,WOOD,.019)
    block('Bridge',0,.271,.068,.112,.043,.018,IVORY)
    for i in range(17):block('Fret',0,.549+i*.037,.067,.087,.005,.009,SILVER,METAL)
    for i in range(3):
        for f in [-1,1]:
            bead('Key',.074*f,1.225+i*.043,.023,(.022,.014,.01),SILVER,METAL)
            x=.011*f*(i+.51)
            cord('String',(x,.27,.082),(x,1.306,.061),.002,SILVER,METAL)

def board(color):
    bead('Board',0,.716,0,(.219,.717,.052),color)
    bead('Pinstripe',0,.716,.033,(.038,.515,.023),IVORY)
    disc('Logo',0,1.136,.061,.073,.023,RED)

def art():
    block('Oak frame',0,.5,0,.77,.976,.061,TAN,WOOD,.017)
    block('Mount',0,.5,.034,.701,.922,.029,IVORY)
    block('Sky',0,.5,.054,.559,.77,.019,TEAL)
    disc('Sun',.105,.682,.074,.126,.019,GOLD)
    poly('Mountains',[(-.28,.127,.106),(-.28,.314,.106),(-.123,.612,.106),(.109,.353,.106),(.28,.391,.106),(.28,.127,.106)],RED)
    block('Water',0,.214,.119,.551,.147,.019,BLUE)
    for j in range(4):block('Ripple',.074+.013*j,.158+.035*j,.132,.221-j*.035,.01,.007,IVORY)

def duplicate(func,*args):
    return lambda:func(*args)

def parcel():
    for i,x in enumerate([-.215,.243,.032]):
        vendor.carton(x,.0 if i<2 else .247,.0,.447,.248,.334,[TAN,TEAL,BROWN][i],True)

def pantry():
    for j in range(4):
        for i in range(4-j):delicatessen.preserve((i-1.5+j*.5)*.16,j*.239,0,i+j)

def counter():
    for dx in [-.161,.16]:
        for i in range(2):delicatessen.cheese(dx,i*.131,.03,(i+round(dx*12))%3)
    for x in [-.157,.136]:delicatessen.loaf(x,.265,.03,.724)

def library():
    for j in range(13):
        h=.31+.13*(.5+.5*cos(4.187*j))
        x=.054*(j-6)
        block('Cloth binding',x,h*.5,0,.053,h,.235,palette[j%7],CLOTH,.006)
        for y in [.025,h-.037,h-.049,.117]:block('Gilt',x,y,.117,.048,.008,.004,GOLD,METAL)

def toy():
    for s in [-1.,1.]:
        bead('Ear',s*.207,.933,.009,(.12,.128,.108),TAN,16)
        bead('Arm',s*.248,.428,.009,(.114,.201,.129),TAN,16).rotation_euler.y=-.37*s
        bead('Foot',s*.188,.136,.17,(.153,.139,.163),BROWN,16)
        bead('Eye',s*.118,.829,.252,(.033,.033,.022),JET)
    bead('Head',0,.791,0,(.303,.265,.273),TAN,16)
    bead('Body',0,.36,0,(.275,.336,.223),TAN,16)
    bead('Snout',0,.715,.202,(.157,.117,.124),IVORY,16)
    bead('Nose',0,.748,.318,(.063,.042,.028),JET)
    ring(0,.56,0,.205,.033,RED)

def still(fn,x,y,z,high,across,angle=0.):
    first=len(kit.group.objects)
    fn()
    bpy.context.view_layer.update()
    objs=list(kit.group.objects)[first:]
    turn=Matrix.Rotation(angle,4,'Z')
    positions=[turn@ob.matrix_world@Vector(v) for ob in objs if ob.type=='MESH' for v in ob.bound_box]
    lo=Vector(min(p[i] for p in positions) for i in range(3))
    hi=Vector(max(p[i] for p in positions) for i in range(3))
    factor=min(high/(hi.z-lo.z),across/(hi.x-lo.x))
    foot=(lo+hi)*.5
    foot.z=lo.z
    pose=Matrix.Translation(xyz(x,y,z))@Matrix.Scale(factor,4)@Matrix.Translation(-foot)@turn
    for ob in objs:ob.matrix_world=pose@ob.matrix_world

def plant():vendor.houseplant(0,0,0,1.11,AQUA)
def trip():travel.suitcase(0,0,0,BROWN,1.,.21)
def register():vendor.till(0,0,0,TEAL)
def coffee():roaster.machine(0,0,0)
def grinder():roaster.grinder(0,0,0)
def package():roaster.bag(0,0,0,TAN,TEAL)
def cream():laundrette.soap(0,0,0,BLUSH)
def linen():laundrette.towels(0,0,0,4)
def shirt():tailor.jacket(0,0,0,BLUE,TAN,RED,.0)
def kettle():tableware.urn(0,0,0)

# Each side has a main product and two smaller samples, all grounded on
# the same tiered plinth. There is clearance for the mullions on both ends.
COLLECTIONS=[
    ('Audio',(speaker,receiver,speaker),(studio.broadcast,speaker,receiver)),
    ('Bakery',(studio.cupcake,studio.coffee,studio.cupcake),(coffee,studio.cupcake,studio.coffee)),
    ('Pantry',(pantry,studio.beans,studio.beans),(counter,pantry,flask)),
    ('Party',(balloons,toy,parcel),(toy,parcel,balloons)),
    ('Grooming',(flask,cream,linen),(linen,flask,plant)),
    ('Workshop',(ventilator,parcel,ventilator),(studio.muffler,studio.wheel,studio.wheel)),
    ('Transport',(studio.bus,trip,clock),(studio.taxi,clock,trip)),
    ('Books',(library,plant,register),(parcel,library,library)),
    ('Timepieces',(clock,vessel,clock),(register,clock,vessel)),
    ('Sport',(shirt,ball,ball),(ball,shirt,trip)),
    ('Glass',(vessel,flask,vessel),(flask,vessel,flask)),
    ('Fine art',(art,vessel,plant),(vessel,art,flask)),
    ('Travel',(studio.jet,trip,clock),(trip,studio.duster,trip)),
    ('Apparel',(shirt,trip,plant),(trip,shirt,linen)),
    ('Deli',(counter,pantry,register),(pantry,flask,counter)),
    ('Studio',(camera,art,camera),(art,library,plant)),
    ('Brew',(coffee,grinder,studio.coffee),(grinder,package,package)),
    ('Marine',(board,board,board),(studio.duster,board,trip)),
    ('Garden',(plant,vessel,plant),(vessel,plant,plant)),
    ('Music',(guitar,speaker,guitar),(speaker,studio.broadcast,receiver)),
    ('Cash',(register,clock,library),(studio.piggy,library,clock)),
    ('Lounge',(studio.club,plant,trip),(plant,studio.bell,studio.club)),
    ('Toys',(toy,studio.taxi,studio.bus),(studio.duster,toy,studio.bus)),
    ('Kitchen',(kettle,studio.coffee,counter),(counter,flask,studio.coffee))
]

def bay(index,side,items):
    x=1.44*side
    rnd.seed(index*781+side)
    studio.rng.seed(773*index+side)
    color=(DARK,TEAL,EBONY,BLUE)[index%4]
    block('Stage',x,-.073,0.,2.878,.144,.69,color,WOOD,.009)
    block('Brass skirting',x,-.031,.345,2.871,.013,.009,GOLD,METAL,.002)
    for j,(off,h,w,turn) in enumerate([(0.,.865,.815,.12*side),(-.787,.57,.647,.34),(.784,.65,.645,-.36)]):
        fn=items[j]
        if fn in (flask,board):fn=duplicate(fn,palette[(index+j+side)%7])
        lip=.089 if j==0 else .061
        sx=x+off
        block('Dais',sx,lip*.5,0.,w+.069,lip,.556,color,2,.013)
        block('Veneer',sx,lip+.007,0.,w+.088,.018,.578,'bc8d51',WOOD,.004)
        still(fn,sx,lip+.014,0,h,w,turn)
        if j:
            block('Ticket',sx,.054,.304,.19,.081,.007,IVORY,0,.003,-.19)
            block('Brand',sx,.059,.309,.107,.009,.003,RED)
            block('Price',sx,.039,.314,.065,.005,.003,BLUE)
    area(x-.815,1.446,.629,46.,1.58,.292,(1.,.782,.57),(x,.381,.0))
    area(x+.931,1.162,-.417,42.,.591,.352,(.774,.856,1.),(x,.37,.01))
    area(x,.34,1.529,15.,1.82,1.01,(.917,.949,1.),(x,.39,.0))

def shoot(ids):
    scene.render.resolution_x=1024
    scene.render.resolution_y=320
    scene.render.threads=10
    scene.cycles.samples=24
    scene.cycles.seed=571
    scene.cycles.glossy_bounces=3
    scene.world.color=(.103,.128,.163)
    lens=bpy.data.cameras.new('Paired bays')
    lens.type='ORTHO'
    lens.ortho_scale=5.76
    eye=bpy.data.objects.new(lens.name,lens)
    scene.collection.objects.link(eye)
    eye.location=(0.,-5.75,1.097)
    eye.rotation_euler.x=pi*.5-.087
    scene.camera=eye
    scenes={}
    for i in ids:
        name,left,right=COLLECTIONS[i]
        kit.start('%02d '%i+name)
        scenes[i]=kit.group
        bay(i,-1,left)
        bay(i,1,right)
        kit.group.hide_render=kit.group.hide_viewport=True
        print('DISPLAY',name,len(kit.group.objects),flush=True)
    set_finish()
    for i,group in scenes.items():
        group.hide_render=group.hide_viewport=False
        scene.render.filepath=str(out/('shelf%02d.png'%i))
        bpy.ops.render.render(write_still=True)
        group.hide_render=group.hide_viewport=True
    if len(ids)==len(COLLECTIONS):
        scenes[0].hide_render=scenes[0].hide_viewport=False
        scene.render.filepath='//shelf00.png'
        file=str(out/'Independent Shops.blend')
        bpy.ops.wm.save_as_mainfile(filepath=file,compress=True)
        bpy.ops.wm.open_mainfile(filepath=file,load_ui=False)
        assert len(bpy.data.collections)==len(ids)
    print('PASS',len(ids),'shop displays',flush=True)

if __name__=='__main__':
    shoot([int(i) for i in sys.argv[1:]] or list(range(len(COLLECTIONS))))
