"""Two Gulf street palms, Y-up metres. Five matched crowns per species."""
from pathlib import Path
from math import cos, sin, tau, pi
import sys
import bpy
import numpy as np
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[3]
sys.path.insert(0,str(ROOT/'docs/overnight'))
from botany import Organ, rgb, linear

folder=ROOT/'.build-tools/overnight/palms'
folder.mkdir(parents=True,exist_ok=True)
UP=Vector((0,1,0))
HEAD=Vector((.19,4.70,0))
GOLDEN=2.399963229728653

def radial(angle):
    return Vector((cos(angle),0,-sin(angle)))

def paint(title,shade,wood=False):
    mat=bpy.data.materials.new(title)
    mat.diffuse_color=tuple(linear(x) for x in rgb(shade))+(1.,)
    mat.use_nodes=True
    node=mat.node_tree.nodes
    shader=node.get('Principled BSDF')
    shader.inputs['Roughness'].default_value=.81 if wood else .48
    if wood:
        tex=node.new('ShaderNodeTexImage')
        tex.image=bpy.data.images.load(str(ROOT/'assets/materials/palm_tree_bark_diff.jpg'))
        tex.image.pack()
    else:
        tex=node.new('ShaderNodeVertexColor')
        tex.layer_name='Tissue'
    tex.location=(-450,260)
    mat.node_tree.links.new(tex.outputs['Color'],shader.inputs['Base Color'])
    return mat

def stem(h):
    # An almost straight ornamental date palm and a bowed cabbage palm.
    f=h/4.7
    return HEAD*f+radial(1.31)*sin(pi*f)*(.068 if date else -.14)

def girth(h):
    u=h/4.7
    return ((.208 if date else .15)-.017*u+(.103 if date else .052)*u**4+
            .083*(1.-u)**16+.005*sin(31.*u))

def trunk():
    tree=Organ()
    sides=[6,8,11,16,22][lod]
    steps=[4,7,12,23,46][lod]
    prev=None
    for i in range(steps+1):
        u=i/steps
        h=4.70*u
        row=[]
        for k in range(sides+1):
            a=k*tau/sides
            y=h+min(1.,u*16,(1-u)*13)*(.034*sin(a+u*9)+.016*sin(a*3.3+h*5))
            r=girth(y)+.004*cos(a*5+y)+.025*max(0.,1.-y)**3*sin(7*a)
            value=(.855+.082*cos(h*15)) if date else (.917+.078*cos(h*11))
            row.append(tree.vertex(stem(y)+radial(a)*r,(k/sides,2.64*u),(value,.985*value,.95*value)))
        if prev:tree.bridge(prev,row)
        prev=row
    streams.append(tree.finish('Root crown and trunk',wood,collection))

def boots():
    # Staggered, clipped petioles. Sabal sheds the lower boots, retaining
    # interwoven split stalks immediately below the crown.
    if lod<2:return
    model=Organ()
    steps=[0,0,9,17,22][lod] if date else [0,0,5,8,11][lod]
    sides=[0,0,6,8,9][lod]
    for j in range(steps):
        h=4.59-(4.18 if date else 1.78)*j/steps
        for k in range(sides):
            a=(k+.49*j+.02*sin(j*7+k))*tau/sides
            d=radial(a)
            along=UP.cross(d)
            v=.965+.14*cos(a*3+3.51*j)+.066*sin(k*4.3+1.36*j)
            shade=rgb('926946' if date else 'a17e59')*v
            w=.129 if date else .093
            for sign in ([1] if date else [-1,1]):
                prev=None
                bulge=(.049 if date else .082)*(.878+.13*sin(k*2.3+j))
                for t in ([0,.65,1] if lod<4 else [0,.52,.85,1]):
                    row=[]
                    for b in [-1,0,1]:
                        x=(b*w*(1.-abs(t-.53)*1.55) if date else
                           (b*.045+sign*(.146*t-.053)))
                        y=h-.176+t*.307+.021*sin(a*5+j)-abs(b)*.025
                        r=girth(y)+bulge*t-.021*abs(b)-(.021 if t==0 or t==1 else 0)
                        p=stem(y)+d*r+along*x
                        row.append(model.vertex(p,(6.5+.5*b,t),shade*(.63+.46*t-.172*abs(b))))
                    if prev:model.bridge(prev,row)
                    prev=row
    streams.append(model.finish('Cut diamonds' if date else 'Split boots',skin,collection))

def tube(model,path,start,end,sides,color,phase,band=4.,flex=1.):
    prev=None
    for j,p in enumerate(path):
        t=j/(len(path)-1)
        d=(path[min(j+1,len(path)-1)]-path[max(j-1,0)]).normalized()
        if not j:axis=d.orthogonal().normalized()
        normal=d.cross(axis).normalized()
        axis=normal.cross(d)
        row=[]
        for k in range(sides+1):
            a=k*tau/sides
            r=start+(end-start)*t
            q=p+(cos(a)*axis+sin(a)*normal)*r
            row.append(model.vertex(q,(band+k/sides,t),color*(.78+.18*t),(flex*t,phase)))
        if prev:model.bridge(prev,row)
        prev=row

def racemes():
    if lod<3:return
    fruit=Organ()
    for i in range(6):
        a=i*GOLDEN
        d=radial(a)
        b=UP.cross(d)
        q=HEAD+d*.565-UP*(.41+.138*sin(i*4))
        tube(fruit,[HEAD,HEAD+d*.405+UP*.03,q],.032,.016,5,rgb('bf8222'),.0,6.)
        for strand in range(8 if lod==4 else 4):
            v=radial(strand*GOLDEN)
            L=.29+.121*sin(strand*5.41+i)
            end=q+v*.148-UP*L
            tube(fruit,[q,end],.008,.004,3,rgb('d88427'),.0,6.)
            for j in range(5 if lod==4 else 2):
                t=(j+.88)/(5 if lod==4 else 2)
                p=q.lerp(end,t)+b*.012*cos(j*4+i)
                pigment=rgb('e8871c' if date else '806943')*(.87+.193*sin(i*8+j*3))
                r=.023 if date else .014
                prev=None
                n=5 if lod==4 else 3
                for u in [0,.5,1]:
                    row=[]
                    for k in range(n+1):
                        pos=p+UP*((u-.5)*3.08*r)+radial(k*tau/n)*(r*(1. if u==.5 else .28))
                        row.append(fruit.vertex(pos,(8+k/n,u),pigment))
                    if prev:fruit.bridge(prev,row)
                    prev=row
    streams.append(fruit.finish('Fruit trusses',skin,collection))

class Crown:
    def __init__(self,i,count):
        self.i=i
        self.age=u=i/(count-1)
        a=i*GOLDEN+.15*sin(1.69*i)
        self.d=radial(a)
        self.b=self.d.cross(UP)
        self.phase=(.053+i*.6180339887)%1.
        self.jitter=.195*cos(7.03*i)
        self.tone=rgb('57734a' if date else '597646').lerp(rgb('9bb553' if date else '95a954'),u**2*.92)
        self.tone*=.985+.085*sin(5.44*i)
        if u<.155:self.tone=self.tone.lerp(rgb('aa7946'),.86-u*5)
        self.geom=Organ()

    def petiole(self,path,radius,flex):
        count=[1,2,4,7,13][lod]
        color=self.tone.lerp(rgb('baba57'),.54)
        if lod<3:
            prev=None
            for i in range(count+1):
                t=i/count
                row=[]
                r=radius*(1.-.68*t)
                for s in [-1,1]:
                    row.append(self.geom.vertex(path(t)+self.b*r*s,(4.5+.5*s,t),color,(t*flex,self.phase)))
                if prev:self.geom.bridge(prev,row)
                prev=row
        else:
            tube(self.geom,[path(i/count) for i in range(count+1)],radius,.013,3 if lod==3 else 5,
                 color,self.phase,4.,flex)

    def fan(self):
        # With age the blade hangs below the costa. The ribs form a
        # continuous accordion until individual outer lobes begin to split.
        u=self.age
        pitch=-.79+2.24*u+.08*cos(self.i*4)
        v=self.d*cos(pitch)+UP*sin(pitch)
        n=self.b.cross(v)
        lean=.19*sin(self.i*4.89)
        def path(t):
            return HEAD+v*((1.26+self.jitter)*t)+n*(.172*sin(pi*t))+self.b*(lean*t*t)
        self.petiole(path,.055,.42)
        joint=path(1.)
        count=[3,6,12,19,29][lod]
        for j in range(count):
            prev=None
            age=6.87*j+self.i*2.23
            length=1.245+self.jitter*.63+.078*cos(age*4.41)+.067*sin(age)
            drop=(.417+.117*sin(age*2.515)+.064*cos(age*7.76))*(1.-u*.54)
            split=(.69+.104*sin(age)) if lod>=3 else .58
            steps=([1] if lod==0 else [split,1] if lod<3 else
                   [.29,split,.855,1] if lod==3 else [.24,.48,split,.84,.92,1])
            for t in [.016]+steps:
                row=[]
                for vtx in ([0,1] if lod<3 else [0,.5,1]):
                    x=(j+vtx)/count*2-1
                    # Draw split lobes out to a point. Twist and dry only
                    # the free tip so the pleats stay joined in the wind.
                    w=max(0.,(t-split)/(1.-split))
                    taper=(.292*w+.67*w**4) if lod>=2 else .345*w
                    x+=(.5-vtx)*taper*2/count
                    a=(1.26-.68*u**5)*x+w*w*.043*sin(age*4.3)
                    L=(1.245+self.jitter*.63+(length-1.245-self.jitter*.63)*w)*(1.-.284*x*x)
                    blade=v*cos(a)+self.b*sin(a)
                    fold=.041*(1.-abs(vtx*2-1))*min(1.,t*4)*(1.-w)
                    p=joint+blade*L*t+n*(fold-.24*t*t+.223*x*x*t+lean*x*t)
                    p-=UP*(drop*w**1.7)
                    tint=self.tone*(.828+.193*t+.118*sin(age)-.085*abs(vtx*2-1))
                    tint=tint.lerp(rgb('c19556'),max(0.,cos(age*4.72))*.83*w**5)
                    row.append(self.geom.vertex(p,(2.+vtx,.25*t+.75*w),tint,(.42+.58*t,self.phase)))
                if prev:self.geom.bridge(prev,row)
                prev=row

    def feather(self):
        u=self.age
        pitch=.16+u*1.39+.058*cos(self.i*5.34)
        lean=.216*sin(self.i*4.89)
        def path(t):
            L=2.83+self.jitter-.46*u**4
            a=pitch-.71*(1.-.56*u)*t
            return HEAD+(self.d*cos(a)+UP*sin(a))*L*t+self.b*lean*t*t
        if lod>=2:self.petiole(path,.063,1.)
        if lod<=1:
            old=None
            count=4 if lod==0 else 8
            for j in range(count+1):
                t=j/count
                wide=.042+.393*sin(pi*t)**.75
                row=[]
                for x in ([-1,1] if not lod else [-1,0,1]):
                    p=path(t)+self.b*wide*x-UP*(.274*abs(x)*wide)
                    row.append(self.geom.vertex(p,(2.5+.5*x,t),self.tone*(.86+.16*t),(t,self.phase)))
                if old:self.geom.bridge(old,row)
                old=row
            return
        count=[0,0,9,24,40][lod]
        for side in [-1,1]:
            for j in range(count):
                seed=j*7.51+side*29+self.i*11.342
                t=.091+.891*(j+.5+side*.145)/count
                tangent=(path(t+.005)-path(t-.005)).normalized()
                normal=self.b.cross(tangent)
                length=(.65+.097*cos(seed*3)+.055*sin(seed*5.4))*sin(pi*t)**.49
                width=.528/count*(.936+.133*sin(seed))*(1. if lod==4 else 1.16)
                droop=.39+.214*cos(seed*4)+.132*t
                tilt=.43+.47*t+.19*cos(seed*2.16)+.106*sin(seed*.74)
                tint=self.tone*(.912+.137*sin(seed*3.47))
                if u<.24:tint=tint.lerp(rgb('ae8b46'),.22+.19*sin(seed*3.62))
                prev=None
                for s in ([0.,.41,.786,1.] if lod==4 else [0.,.365,.71,1.] if lod==3 else [0.,1.]):
                    row=[]
                    for x in ([-1,0,1] if lod==4 else [-1,1]):
                        p=path(t+x*width*(1.-.966*s*s))
                        p+=(self.b*(side*(.91-.281*t))+tangent*tilt)*length*s
                        fold=(1.-abs(x))*.014*(1.-s*s)
                        p+=normal*(length*(.247*sin(pi*.87*s)+s*(.313*cos(seed*2.7)+.079*sin(seed*5)))+fold)
                        p-=UP*(droop*length*s*s)
                        row.append(self.geom.vertex(p,(2.5+.5*x,s),tint*(.91+.072*s+.126*(1.-abs(x))),(t,self.phase)))
                    if prev:self.geom.bridge(prev,row,side==1)
                    prev=row

    def grow(self):
        if date:self.feather()
        else:self.fan()
        streams.append(self.geom.finish(('Rachis' if date else 'Pleated fan')+' %02d'%self.i,skin,collection))

for date,key in [(False,'sabal'),(True,'phoenix')]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    wood=paint('Trunk','806440',True)
    skin=paint('Foliage','78844c')
    count=31 if date else 29
    for lod,label in enumerate(['Horizon','Avenue','Grove','Street','Botanical']):
        collection=bpy.data.collections.new(label)
        bpy.context.scene.collection.children.link(collection)
        streams=[]
        trunk()
        boots()
        racemes()
        for i in range(count):
            Crown(i,count).grow()
        if lod!=4:
            collection.hide_viewport=True
            collection.hide_render=True
        mesh=np.concatenate(streams)
        mesh.tofile(folder/(key+'%d.bin'%lod))
        print(key,label,len(mesh)//3,'triangles',mesh[:,:3].min(axis=0),mesh[:,:3].max(axis=0))
    bpy.context.scene.unit_settings.system='METRIC'
    source=ROOT/'docs/graphics/sources'/(key.title()+'.blend')
    bpy.ops.wm.save_as_mainfile(filepath=str(source),compress=True)
    bpy.ops.wm.open_mainfile(filepath=str(source),load_ui=False)
    assert len(bpy.data.collections['Botanical'].objects)==count+3
    assert sum(bool(i.packed_file) for i in bpy.data.images)==1
    print('PASS editable',key)
