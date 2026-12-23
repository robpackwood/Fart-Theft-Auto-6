"""Sheer curtains, tied drapes and slatted blinds for apartments and offices.
Cycles plates are 4.24 m wide and 2.827 m tall. The stock room remains live
in the gap and between slats. Normalized cloth coordinates run top to hem.
"""
from displays import kit, w, scene, ROOT, bpy, block, curve, bead, grid, set_finish, area, METAL, CLOTH, WOOD
from math import pi, sin, cos, tau, exp
from sponsor import disc
out=ROOT/'.build-tools/overnight/curtains'
out.mkdir(parents=True,exist_ok=True)
FLAX='f4dfb8'
GOLD='bd8e54'
COTTON='e3ddd3'
JADE='387774'
TERRA='ac553e'
CEDAR='91512d'
TITANIUM='9fa9af'
FOLDS=[('Reading room',JADE,FLAX,.84,.29),('Seaside',COTTON,'98b3b2',1.18,.13),
       ('Loft',TERRA,'f8ce8d',.772,.59),('Conservatory',FLAX,COTTON,.988,.45)]
w.plane=0

def curtain(style):
    name,tint,trim,width,pinch=FOLDS[style]
    block('Cornice',0.,2.602,.104,4.21,.081,.17,CEDAR,WOOD,.013)
    curve('Brass track',[(-2.066,2.541,.171),(2.066,2.541,.171)],.019,GOLD,METAL)
    for sign in [-1.,1.]:
        phase=style*.691+sign*.571
        def pleats(u,v):
            gather=exp(-((v-.647)/.193)**2)
            corner=1.52*(v**3)*(1.-v)
            reach=width*(1.-pinch*gather+.076*v)
            x=sign*(2.077-u*reach+.015*sin(tau*v+phase)*u)
            y=2.516-v*2.14+.021*sin(u*tau*6.5+phase)*v**3
            y+=.039*cos(2.43*u+phase)*v**4-.034*sin(pi*u)*v**3
            f=u*6.5*tau+sin(u*7.+phase)*corner+v*.64
            z=.145+(.05+.021*v-.026*gather)*sin(f)+.009*cos(2.*f+phase)+u*u*.031
            z+=.012*cos(8.*v+phase)
            return (x,y,z)
        grid(name+' folds',pleats,112,46,tint,CLOTH,.005)
        curve('Piping',[(x,y,z+.004) for x,y,z in (pleats(.996,j/45) for j in range(46))],.009,trim,CLOTH)
        for v in [.04,.963]:
            curve('Hem',[(x,y,z+.004) for x,y,z in (pleats(j/120,v) for j in range(121))],.007,trim,CLOTH)
        for j in range(8):
            x,y,z=pleats(j/7,0.)
            disc('Eyelet',x,y+.008,.184,.022,.022,GOLD,METAL)
        if pinch>.24:
            x,y,z=pleats(1.,.647)
            reach=2.065-abs(x)
            def tie(u,v):
                return sign*(2.065-u*reach),y+.058*(v-.5)-.074*sin(pi*u),.218+.032*sin(pi*u)
            grid('Tie back',tie,32,3,trim,CLOTH,.007)
            curve('Tie cord',[(x,y,.22),(x-.018*sign,y-.16,.219),(x-.007*sign,y-.19,.225)],.008,GOLD,CLOTH)
            bead('Tassel',x-.007*sign,y-.209,.225,(.022,.064,.025),trim,CLOTH)
    # No texture behind the open section. A few loose folds remain at the top.
    def valance(u,v):
        return ((u-.5)*4.173,2.55-(.137+.141*abs(sin(u*pi*3.)))*v,
                .266+.017*sin(68.*pi*u)+.019*cos(6.*pi*u))
    if style in (0,3):grid('Scalloped valance',valance,256,9,tint,CLOTH)

def blinds(style):
    tint=[FLAX,COTTON,'ccb699','93abb4'][style]
    shade=CEDAR if style==2 else TITANIUM
    for side in [-1,1]:
        x=side*1.043
        block('Head rail',x,2.566,.102,2.031,.117,.104,shade,METAL,.012)
        n=[13,9,18,6][style]+int(side)*(style+1)
        for j in range(n):
            y=2.467-j*.071
            def slat(u,v):
                return x+(u-.5)*2.007,y-(v-.5)*.046-.0048*sin(pi*v)-.012*sin(u*pi),.104+v*.072
            grid('Venetian slat',slat,18,4,tint,WOOD if style==2 else 0,.006)
        base=2.446-n*.071
        block('Bottom rail',x,base,.131,2.017,.052,.064,shade,METAL,.008)
        for dx in [-.718,.718]:
            block('Ladder tape',x+dx,(2.513+base)*.5,.178,.019,2.513-base,.006,tint,CLOTH,.001)
        xx=x+.887
        curve('Pull',[(xx,2.526,.203),(xx+.009,base-.213,.217),(xx+.037,base-.191,.215),
              (xx+.036,2.526,.19)],.006,COTTON,CLOTH)
        bead('Pull weight',xx+.021,base-.22,.216,(.018,.041,.018),GOLD,METAL)

def render():
    scene.render.resolution_x=768
    scene.render.resolution_y=512
    scene.render.threads=9
    scene.cycles.samples=22
    scene.cycles.seed=347
    scene.world.color=(.178,.174,.159)
    lens=bpy.data.cameras.new('Street view')
    lens.type='ORTHO'
    lens.ortho_scale=4.24
    eye=bpy.data.objects.new(lens.name,lens)
    scene.collection.objects.link(eye)
    eye.location=(0,-5.71,4.24/3.)
    eye.rotation_euler.x=pi*.5
    scene.camera=eye
    sets=[]
    for i in range(8):
        kit.start('%d '%i+(FOLDS[i][0] if i<4 else ['Accounts','Design studio','Office library','Broadcast'][i-4]))
        sets.append(kit.group)
        if i<4:curtain(i)
        else:blinds(i-4)
        area(-2.013,2.991,1.019,116.,1.82,1.336,(1.,.89,.72),(-.311,1.045,.0))
        area(1.783,2.449,1.443,76.,1.174,1.428,(.68,.795,1.),(.671,1.244,.0))
        area(.0,.977,-1.713,165.,2.477,1.611,(1.,.729,.45),(.0,1.4,.0))
        kit.group.hide_viewport=kit.group.hide_render=True
    set_finish()
    for i,pair in enumerate(sets):
        pair.hide_render=pair.hide_viewport=False
        scene.render.filepath=str(out/('shade%d.png'%i))
        bpy.ops.render.render(write_still=True)
        pair.hide_render=pair.hide_viewport=True
    sets[0].hide_render=sets[0].hide_viewport=False
    scene.render.filepath='//shade0.png'
    file=str(out/'Curtains and Blinds.blend')
    bpy.ops.wm.save_as_mainfile(filepath=file,compress=True)
    bpy.ops.wm.open_mainfile(filepath=file,load_ui=False)
    assert len(bpy.data.collections)==8
    print('PASS eight sets of window treatments')

if __name__=='__main__':render()
