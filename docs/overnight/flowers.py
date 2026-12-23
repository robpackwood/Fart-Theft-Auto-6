"""Three courtyard plantings and three labelled plaza species for Gas City.

Run with the same Blender Python environment as trees.py. The petal surface
is opaque and two-sided. UV2 carries surface class and ribbon width.
"""
from math import cos, pi, sin, tau
from pathlib import Path
from random import Random
import bpy
from mathutils import Vector
from botany import Organ, rgb

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
root=Path(__file__).resolve().parents[2]
out=root/'.build-tools/overnight/flowers'
out.mkdir(exist_ok=True,parents=True)
up=Vector((0,1,0))
names=['Scarlet rosettes','Golden rosettes','Rose rosettes','Duck Marigold','Bureaucratic Lavender','Appeal Poppy']
mat=bpy.data.materials.new("Foliage and petals")
mat.use_nodes=True
graph=mat.node_tree
pigment=graph.nodes.new("ShaderNodeVertexColor")
pigment.layer_name="Tissue"
pigment.location=(-455,320)
shader=graph.nodes.get("Principled BSDF")
shader.inputs['Roughness'].default_value=.62
graph.links.new(pigment.outputs[0],shader.inputs['Base Color'])

def ray(a):
    return Vector((cos(a),0,-sin(a)))

class Flower(Organ):
    def __init__(self,k,detail):
        super().__init__()
        self.level=detail
        self.kind=k
        self.rng=Random(281+k*136)
        if k<3:self.border()
        else:self.plaza()

    def spire(self,base,end,profile,sides,color,part=2):
        axis=(end-base).normalized()
        a=axis.cross(ray(.75)).normalized()
        b=axis.cross(a)
        previous=None
        for t,r in profile:
            p=base.lerp(end,t)
            ring=[]
            for i in range(sides+1):
                angle=tau*i/sides
                offset=(a*cos(angle)+b*sin(angle))*r
                ring.append(self.vertex(p+offset,(i/sides,1-t),color*(.68+.32*t),(part,0)))
            if previous:self.bridge(previous,ring)
            previous=ring

    def ribbon(self,p,a,reach,high,arch,width,color,steps,petal=False,flute=.18,twist=.0,ruffle=.0):
        # Sweep a curved midrib, flare the mouth of each flower, roll edges
        # toward the light and turn the tips of older outer leaves down.
        axis=ray(a)
        side=up.cross(axis)
        slices=4 if petal and self.level==3 else 2 if self.level>=2 else 1
        previous=None
        for j in range(steps+1):
            t=j/steps
            q=t*.96+.018
            extent=sin(pi*q)**(.56 if petal else .71)
            if petal:
                # Round off the last row as it turns away from the viewer.
                # A distant single quad still needs a broad end.
                if steps==1:extent=.34+.45*t
                else:
                    t=1.-(1.-t)**1.22
                    extent=.131+.915*sin(pi*t**1.32)**.51
                    if steps==2:extent+=.167*t
            center=p+axis*reach*t+up*(t*high+sin(pi*t)*arch)+side*(twist*reach*t*t)
            slope=axis*reach+up*(high+cos(pi*t)*pi*arch)
            normal=slope.cross(side).normalized()
            roll=twist*t*2.9
            across=side*cos(roll)+normal*sin(roll)
            row=[]
            for i in range(slices+1):
                u=i/slices
                edge=2*u-1
                f=width*extent
                rib=flute*edge*edge
                wave=sin(a*3.57+edge*5.34+t*5.74)*ruffle*t*t
                tip=(abs(edge)**2*.25+wave*.18)*width*t**3*extent if petal else 0.
                point=center+(across*edge+normal*(rib+wave))*f-axis*tip
                if petal:point+=up*ruffle*width*.55*sin(13*a+7*edge+5*t)*t*t
                tint=color*(.64+.31*t+.055*abs(edge))
                if petal:
                    throat=rgb("fbb74e") if self.kind!=4 else rgb("774ba5")
                    if self.kind==5:throat=rgb("381c37")
                    tint=throat.lerp(color,min(1.,t*1.87))*(.85+.147*t+.041*edge)
                row.append(self.vertex(point,(u,t),tint,(int(petal),min(1.,extent))))
            if previous:self.bridge(previous,row,True)
            previous=row

    def pollen(self,at,r,h,color):
        profile=[(.0,.69*r),(.61,r),(1.,r*.11)] if self.level>1 else [(.0,r),(1.,r*.14)]
        self.spire(at,at+up*h,profile,[4,5,8,12][self.level],color,3)

    def border(self):
        # Leave a central opening for palm and street-tree roots. Each
        # of the six rosettes has a separate centre, throat and stem.
        lv=self.level
        k=self.kind
        tint=rgb(['da323e','f79c22','eb638c'][k])
        for j in range(6):
            a=tau*j/6+.18*k+.103*sin(j*13.5)
            rng=Random(385+k*104+j*7)
            root=ray(a)*rng.uniform(.224,.283)-up*.014
            end=root+ray(a+.26)*rng.uniform(.07,.178)+up*rng.uniform(.364,.523)
            for i in range([5,8,12,15][lv]):
                r=Random(i*524+94*j+k)
                angle=a+i*2.4+r.uniform(-.12,.12)
                age=((i*7+j*13)%15)/14
                d=ray(angle).dot(ray(a))
                reach=r.uniform(.23,.32)*(.64+.74*age)*(.61+.39*max(-.38,d))
                height=.36-.268*age+r.uniform(-.063,.043)
                blade=rgb("95c74d").lerp(rgb("276347"),age)*r.uniform(.82,1.03)
                self.ribbon(root,angle,reach,height,.082+.077*age,r.uniform(.034,.061),
                            blade,[2,3,5,8][lv],False,.27,r.uniform(-.23,.23))
            self.spire(root,end,[(0,.009),(1,.0056)],[3,3,5,7][lv],rgb('609445'))
            for i in range([1,2,4,6][lv]):
                base=root.lerp(end,.42+.084*i)
                self.ribbon(base,a+i*2.4,.083,.095,.041,.024,rgb('76a544'),[1,2,3,5][lv])
            petals=[5,6,7][k]
            for i in range(petals):
                angle=a+i*tau/petals
                bend=.042+.044*cos(angle*3.4)
                self.ribbon(end,angle,.093+.011*cos(a-i*3.1),bend,-.009,.046,
                            tint*(.953+.12*sin(i*4.14+j)),[1,2,4,6][lv],True,.24,.125,.084)
                if lv>=1:
                    self.ribbon(end,angle+.33,.049,.065,-.012,.024,
                                tint.lerp(rgb('fff1ac'),.28),[1,2,3,5][lv],True,.22,-.14,.061)
            self.pollen(end,.024,.045,rgb('ffc253'))
            if lv==3:
                for i in range(7):
                    foot=end+ray(i*tau/7)*.013+up*.023
                    tip=foot+up*(.038+.008*cos(i*2.2))+ray(i*tau/7)*.007
                    self.spire(foot,tip,[(0,.0016),(1,.0012)],4,rgb('fff0bd'))
                    self.pollen(tip,.0043,.007,rgb('ffbd1d'))

    def plaza(self):
        lv=self.level
        marigold=self.kind==3
        lavender=self.kind==4
        end=Vector((.022,.317 if lavender else .154,.014))
        base=-up*.014
        green=rgb('59835a' if lavender else '59853b')
        self.spire(base,end,[(0,.0053),(1,.0029)],[3,3,4,6][lv],green)
        for i in range([4,6,9,12][lv]):
            a=i*2.4
            t=.12+.071*((i*5)%11)
            root=base.lerp(end,t*(.636 if lavender else 1.))
            length=(1.-.61*t)*(.099 if lavender else .094)
            width=.009 if lavender else .017
            self.ribbon(root,a,length,.023+.028*cos(a),.026,width,green*(.98+.17*sin(i*5.73)),
                        [1,2,3,5][lv],False,.34,.24)
            if lv>1 and not lavender and i%2==0:
                for side in [-1,1]:
                    foot=root+ray(a)*length*.45+up*(.036+.012*cos(a))+up.cross(ray(a))*length*.0486
                    self.ribbon(foot,a+side*.78,length*.51,.001,.012,width*.61,green,2)
        if lavender:
            for j in range(7):
                tint=rgb('705394').lerp(rgb('ccb0ff'),j*.134)
                at=end-up*(.023*(6-j))
                r=.027-.0022*j
                self.pollen(at,r*.58,.024,tint*.9)
                for i in range([2,3,4,5][lv]):
                    a=tau*i/[2,3,4,5][lv]+j*2.4+.15*cos(i*3.16+j)
                    self.ribbon(at,a,r,.023+.007*cos(a*4.1),-.003,.012,tint*(.98+.119*cos(i*2.7-j)),[1,2,3,4][lv],True,.32,.18,.073)
        elif marigold:
            for j in range([1,2,2,3][lv]):
                n=[11,9,7][j]
                for i in range(n):
                    a=i*tau/n+j*.366
                    gold=rgb(["f4b230","ea8320","d46711"][j])*(1.+.074*cos(3.81*i))
                    self.ribbon(end,a,.067-j*.019,.013+j*.019+.011*cos(a*2.),.012,.023,
                                gold,[1,2,4,5][lv],True,.29,.14,.199)
            self.pollen(end,.024,.043,rgb("ff8e1d"))
        else:
            for i in range(5):
                a=i*tau/5
                self.ribbon(end,a,.069-.007*(i%2),.038+.015*cos(a*3.),-.013,.047,
                            rgb("d5252a")*(.968+.107*cos(a*3.)),[2,3,4,7][lv],True,.21,.11,.16)
            self.pollen(end,.018,.024,rgb("382634"))
        if not lavender and lv>=2:
            for i in range(13):
                a=i*tau/13
                p=end+ray(a)*.018+up*((.04 if marigold else .014)+.004*sin(a*3.14))
                self.pollen(p,.004,.008,rgb("ffcc37" if marigold else "eca03d"))

for lod,title in enumerate(['Horizon','Promenade','Path','Botanical']):
    coll=bpy.data.collections.new(title)
    bpy.context.scene.collection.children.link(coll)
    for k,name in enumerate(names):
        plant=Flower(k,lod)
        data=plant.finish(name,mat,coll)
        data.tofile(out/f'flower{k}-{lod}.bin')
        coll.objects[-1].location=((k%3-1)*(1.63 if k<3 else .58),0 if k<3 else -1.18,0)
        print(name,lod,len(data)//3,data[:,:3].min(axis=0).round(3),data[:,:3].max(axis=0).round(3))
    coll.hide_render=coll.hide_viewport=lod!=3
bpy.context.scene.unit_settings.system='METRIC'
scene=str(out/'City Gardens.blend')
bpy.ops.wm.save_as_mainfile(filepath=scene,compress=True)
bpy.ops.wm.open_mainfile(filepath=scene,load_ui=False)
assert len(bpy.data.collections['Botanical'].objects)==6
assert sum(o.type=='MESH' for o in bpy.data.objects)==24
print("PASS editable flowers")
