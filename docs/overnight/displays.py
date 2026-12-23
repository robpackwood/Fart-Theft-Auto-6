"""Cycles shop bays. Dimensions are in metres with the pavement at y=0.
Keep the existing 32-layer texture and the distant windows' sampler budget.
"""
from math import sin, cos, pi, tau, exp, sqrt, atan2
from pathlib import Path
import sys
import random

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'docs/surfaces'))
import window_sets as w
from window_sets import block,cord,lathe,area,lamp,kit,bpy,scene,component

out=ROOT/'.build-tools/overnight/shops'
out.mkdir(parents=True,exist_ok=True)
w.WORK=out
INK='191e28'
WALNUT='492920'
TEAK='93562e'
GOLD='e7b170'
WHITE='f9f4e3'
DOVE='a6b3b6'
STEEL='afb8bf'
TILE='d7ddd5'
LIGHT='ffdda1'
SAGE='466359'
RED='9c2423'
LEATHER='73331f'
SILVER='c0c6cd'
PATINA='4f766a'
METAL=11
GLOW=3
CLOTH=16
WOOD=4
PORCELAIN=12
CUT=17
rnd=random.Random(2861)

def curve(name,path,r,tint,finish=0):
    kit.tube(name,path,[r]*len(path),10,tint,finish)
    return component(kit.group.objects[-1])

def grid(name,fun,u,v,col,tag=0,thickness=.003):
    return component(kit.grid(name,fun,u,v,col,tag,thickness=thickness,rounded=True))

def poly(name,points,col,tag=0,thickness=.004):
    return component(kit.piece(name,points,[tuple(range(len(points)))],col,tag,thickness=thickness,bevel=.0014))

def bead(name,x,y,z,sizes,col,finish=0):
    rx,ry,rz=sizes
    p=lathe(name,0,0,0,[(ry*cos(pi*(1-j/14)),rx*max(.005,sin(pi*j/14))) for j in range(15)],col,finish)
    p.location=(x,-z,y)
    p.scale.y=rz/rx
    return p

def rail(a,b,r,col=GOLD):
    cord('Polished tubing',a,b,r,col,METAL)

def ring(x,y,z,r,t,col=STEEL):
    curve('Beaded rim',[(x+r*sin(i*tau/40),y,z+r*cos(i*tau/40)) for i in range(41)],t,col,METAL)

def turn_group(first,x,z,angle):
    for obj in list(kit.group.objects)[first:]:
        dx=obj.location.x-x
        dy=obj.location.y+z
        obj.location.x=x+cos(angle)*dx-sin(angle)*dy
        obj.location.y=-z+sin(angle)*dx+cos(angle)*dy
        obj.rotation_euler.z+=angle

def pendant(x,y,z,col,size=1.,tone=LIGHT):
    r=size
    rail((x,y+.117*r,z),(x,3.04,z),.008*r,INK)
    lathe('Twisted socket',x,y+.12*r,z,[(s*r,d*r) for s,d in [(0.,.049),(.046,.056),(.083,.027),(.114,.021)]],GOLD,METAL)
    lathe('Spun shade',x,y,z,[(s*r,d*r) for s,d in [(0,.197),(.019,.196),(.032,.173),(.087,.136),(.132,.081),(.161,.026)]],col,2)
    ring(x,y+.004*r,z,.194*r,.008*r,GOLD)
    lathe('Opaline glass',x,y-.039*r,z,[(s*r,d*r) for s,d in [(0,.071),(.009,.119),(.034,.18),(.049,.186)]],tone,GLOW)
    lamp(x,y-.107*r,z,18*r*r,.129*r,(1.,.692,.382))

def shell(label,index,paint):
    rnd.seed(6102+index)
    w.open_set(label,index,paint)
    for x in (-1.935,1.935):
        block('Corner',x,1.51,-1.41,.127,2.98,.24,WALNUT,WOOD)
        block('Corner detail',x,1.51,-1.28,.057,2.97,.024,TEAK,WOOD)
    block('Oak chair rail',0,1.098,-1.47,3.97,.073,.084,WALNUT,WOOD)
    block('Shadow line',0,1.057,-1.46,3.97,.027,.12,GOLD,METAL)

def tiling(lo=1.,hi=2.81,colors=(TILE,'f3eddf','dae1de','d9e6df'),size=.226):
    row=0
    while lo<hi-.03:
        for i in range(-int(1.95/size)-1,int(1.95/size)+2):
            x=(i+.5*(row%2))*size
            if abs(x)>2.:continue
            block('Glazed brick',x,lo+size*.25,-1.451,size-.004,size*.5-.004,.044+rnd.random()*.004,rnd.choice(colors),PORCELAIN,.0055)
        row+=1
        lo+=size*.5

def shelf(x,y,width,depth=.403):
    frame=-1.5+depth*.5
    block('Joinery',x,y,frame,width,.056,depth,TEAK,WOOD)
    block('Edge band',x,y,frame+depth*.5,width,.018,.005,GOLD,METAL)
    block('Recessed lighting',x,y-.03,frame+depth*.396,width-.09,.012,.028,LIGHT,GLOW)
    area(x,y-.064,frame+depth*.42,8.2*width,width,.07,(1.,.668,.368),(x,y-.394,-1.32))

def counter(y,z,wid=3.91):
    block('Counter face',0,y*.5,z,wid,y,.62,WALNUT,WOOD,.019)
    for i in range(58):
        x=wid*((i+.5)/58-.5)
        block('Slatted ash',x,y*.505,z+.313,wid/61,y*.89,.043,TEAK if i%3 else '784125',WOOD)
    block('Quartz worktop',0,y,z,wid+.075,.056,.737,'d8c3a3',PORCELAIN,.013)
    block('Counter edge',0,y-.042,z+.344,wid+.024,.027,.027,GOLD,METAL)
    block('Counter reveal',0,y-.095,z+.343,wid-.09,.012,.018,LIGHT,GLOW)

def bolt(x,y,z,r,col):
    bead('Shank',x,y,z,(r,r,r*.39),col,METAL)

def set_finish():
    w.surfaces()
    for (col,tag,role),mat in kit.materials.items():
        p=mat.node_tree.nodes.get('Principled BSDF')
        if tag==CLOTH:
            p.inputs['Sheen Weight'].default_value=.184
            p.inputs['Roughness'].default_value=.77
        if tag==METAL:
            p.inputs['Roughness'].default_value=.246
        if tag==GLOW:
            p.inputs['Emission Strength'].default_value=3.42

def shoot(sets,selected=None):
    chosen=selected or [int(arg) for arg in sys.argv[1:] if arg.isdecimal()] or list(sets)
    for key in chosen:
        sets[key]()
        kit.group.hide_render=kit.group.hide_viewport=True
    set_finish()
    eye=bpy.data.cameras.new('Window projection')
    eye.type='ORTHO'
    eye.ortho_scale=4.
    unit=bpy.data.objects.new(eye.name,eye)
    scene.collection.objects.link(unit)
    unit.location=(0.,-6.,1.5)
    unit.rotation_euler.x=pi*.5
    scene.camera=unit
    scene.render.resolution_x=768
    scene.render.resolution_y=576
    scene.cycles.samples=32
    scene.cycles.adaptive_threshold=.022
    scene.cycles.use_denoising=True
    scene.cycles.max_bounces=6
    scene.cycles.diffuse_bounces=3
    scene.cycles.glossy_bounces=3
    scene.cycles.seed=423
    scene.cycles.use_adaptive_sampling=True
    scene.render.threads=10
    for idx,key in enumerate(chosen):
        group=w.sets[idx]
        group.hide_render=group.hide_viewport=False
        print('SET',key,group.name,len(group.objects),flush=True)
        if len(chosen)==1:
            bpy.ops.wm.save_as_mainfile(filepath=str(out/(group.name+'.blend')),compress=True)
        for layer in (0,1):
            for obj in group.objects:
                if obj.type=='MESH':obj.visible_camera=obj['plane']==layer
            scene.render.filepath=str(out/('%02d-%d.png'%(key,layer)))
            bpy.ops.render.render(write_still=True)
        for obj in group.objects:
            if obj.type=='MESH':obj.visible_camera=True
        group.hide_render=group.hide_viewport=True
    if len(chosen)>1:
        w.sets[0].hide_render=w.sets[0].hide_viewport=False
        bpy.ops.wm.save_as_mainfile(filepath=str(out/'Displays.blend'),compress=True)
    print('PASS',chosen,flush=True)
