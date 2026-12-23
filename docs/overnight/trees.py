"""Connected street trees, garden trees and border plants. Run using Blender Python.

Each branch has its own seed. The silhouette, forks, canopy centres and
attachment points stay in place when thinner growth drops out at distance.
Both surfaces use the same local pivot and wind weights.
"""
from math import tau, cos, sin
from pathlib import Path
from random import Random
import bpy
from mathutils import Vector
import numpy as np
from botany import Organ

root=Path(__file__).resolve().parents[2]
dest=root/'.build-tools/overnight/trees'
dest.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
up=Vector((0,1,0))
names=['Laurel','Pachira','Jacaranda','Garden pachira','Laurel border','Fern border']
species=[0,1,2,1,0,2]
families=['island_tree_01_leaves','pachira_aquatica_01_leaves','jacaranda_tree_leaves']
laurel=[(2,4,78,212,46,204),(81,6,174,206,140,196),(181,11,251,190,210,175),
        (259,19,342,190,304,181),(344,6,423,213,385,207),(106,292,185,512,145,509)]

def material(label,path,alpha):
    m=bpy.data.materials.new(label)
    m.use_nodes=True
    g=m.node_tree
    shader=g.nodes.get('Principled BSDF')
    shader.inputs['Roughness'].default_value=.65 if alpha else .86
    for i,kind in enumerate(['diff','nor_gl']+(['alpha'] if alpha else [])):
        image=g.nodes.new('ShaderNodeTexImage')
        image.image=bpy.data.images.load(str(root/'assets/materials'/f'{path}_{kind}.jpg'),check_existing=True)
        if i:image.image.colorspace_settings.name='Non-Color'
        image.image.pack()
        image.location=(-770,520-i*340)
        node=image
        if i==1:
            node=g.nodes.new('ShaderNodeNormalMap')
            node.location=(-435,170)
            g.links.new(image.outputs[0],node.inputs['Color'])
        g.links.new(node.outputs[0],shader.inputs[['Base Color','Normal','Alpha'][i]])
    return m

def ray(a):
    return Vector((cos(a),0,-sin(a)))

class Plant:
    def __init__(self,kind,lod,collection):
        self.kind=kind
        self.sp=species[kind]
        self.bush=kind>=4
        self.lod=lod
        self.collection=collection
        self.wood=Organ()
        self.green=Organ()
        self.scale=Vector([(1,1,1),(.79,1.26,.8),(1.21,.93,1.14),(1.64,1.51,1.64),
                           (.51,.416,.51),(.49,.387,.49)][kind])
        self.lean=ray(kind*2.67+.45)

    def bend(self,p):
        y=p.y/self.scale.y
        r=(p.x*p.x+p.z*p.z)**.5/self.scale.x
        if self.bush:return min(1,max(0,.92*(y+.55)))
        return min(1,max(0,.41*(y-1.16)+.49*r))

    def axis(self,h):
        return self.scale*(up*h+self.lean*(.038*sin(h*3.5)+.062*(h/2.85)**2)
                           +up.cross(self.lean)*(.039*sin(h*2.87)))

    def branch(self,path,radii,n,seed,fluted=False):
        # Parallel transport the rings along bent and forked wood. The UV
        # length follows the centreline, so grain wraps around each elbow.
        if not n:return
        a=None
        v=seed*.619
        prev=None
        for j,(p,r) in enumerate(zip(path,radii)):
            axis=(path[min(len(path)-1,j+1)]-path[max(0,j-1)]).normalized()
            if a is None:a=axis.cross(ray(seed+.84) if abs(axis.y)>.33 else up)
            else:v-=(p-path[j-1]).length*1.08
            a=(a-axis*a.dot(axis)).normalized()
            b=axis.cross(a)
            ring=[]
            for i in range(n+1):
                t=tau*i/n
                collar=max(0.,1.-p.y/self.scale.y*2.08)**2 if fluted else 0.
                groove=cos(7*t+1.43*p.y)*.155+.08*sin(4*t-.75*p.y)
                width=r*(1.+groove*(collar+.158))
                tone=(.94+.045*cos(3.*t+p.y)+.15*collar*groove)
                shade=Vector((tone,tone*.976,tone*.948))
                if j==0 and not fluted:shade*=.72
                ring.append(self.wood.vertex(p+(a*cos(t)+b*sin(t))*width,
                            (seed*.549+i/n*max(.125,min(.81,radii[0]*4.98)),v),shade,(self.bend(p),0)))
            if prev:self.wood.bridge(prev,ring)
            prev=ring

    def trunk(self):
        lv=self.lod
        seed=self.kind+4
        heights=[-.062,.02,.113,.235,.42,.77,.94,1.18,1.475,1.72,2.02,2.31,2.49,2.78]
        widths=[.186,.174,.143,.118,.102,.093,.09,.086,.072,.055,.049,.034,.027,.009]
        keep=[[0,4,8,11,13],[0,2,4,6,8,10,11,13],list(range(14)),list(range(14))][lv]
        thick=self.scale.x**.69
        self.branch([self.axis(heights[i]) for i in keep],[widths[i]*thick for i in keep],
                    [5,7,12,21][lv],seed,True)
        if lv<2:return
        for i in range(7):
            d=ray(i*tau/7+.4*seed+.11*cos(i*4.12))
            reach=(.366+.064*cos(5.75*i))*thick
            side=up.cross(d)*.038
            root=[self.axis(.28)+d*.046*thick,self.axis(.127)+d*.105*thick,
                  self.axis(.052)+d*reach*.61+side,d*reach-up*.032]
            self.branch(root,[w*thick for w in (.044,.059,.047,.016)],5 if lv==2 else 9,i)

    def scaffold(self,points,radius,i):
        widths=[.063,.046,.029,.011]
        lv=self.lod
        if lv<=1:
            keep=[0,3] if lv==0 else [0,2,3]
            self.branch([points[k] for k in keep],[widths[k]*radius for k in keep],3+lv,i+1)
            return
        # Interpolate through the actual fork, including the point where
        # both outer branches start. The root collar swells under load.
        path=[]
        radii=[]
        for k in range(3):
            a,b,c,d=(points[max(0,min(3,j))] for j in range(k-1,k+3))
            for t in ([0.,.33,.67] if lv==3 else [0.,.5]):
                path.append(b+.5*t*(c-a+t*((2*a-5*b+4*c-d)+t*(3*(b-c)+d-a))))
                r=widths[k]*(1-t)+widths[k+1]*t
                collar=.009 if k==0 and 0<t<=.5 else .0
                radii.append((r+collar)*radius)
        self.branch(path+[points[-1]],radii+[widths[-1]*radius],9 if lv==3 else 6,i+1)

    def leaf(self,p,d,w,size,rng):
        # Place the petiole at its scanned origin. The pachira has a central
        # attachment, while jacaranda grows horizontally through the atlas.
        sp=self.sp
        x0,y0,x1,y1,ax,ay=rng.choice(laurel) if sp==0 else (
            (246,17,462,234,379,159) if sp==1 else (150,6,509,245,158,135))
        s=(ax-x0)/(x1-x0)
        t=(ay-y0)/(y1-y0)
        u0,v0=(t,s) if sp==2 else (s,1-t)
        width=size*[.43,.968,.66][sp]
        lift=d.cross(w).normalized()
        if lift.y<0:w=-w;lift=-lift
        shade=rng.uniform(.75,1.)
        sun=min(1.,.46+.64*self.bend(p))
        tint=Vector((.79+.21*sun,.92+.08*sun,rng.uniform(.71,.98)))*shade
        curve=rng.uniform(.13,.32)
        fold=rng.uniform(.05,.146)
        rows=[0.,v0,1.] if self.lod==3 and sp else [0.,1.]
        cols=[0.,u0,1.] if self.lod>=2 else [0.,1.]
        prev=None
        for y in rows:
            row=[]
            for x in cols:
                a,b=x-u0,y-v0
                pos=p+d*size*b+w*width*a-up*(size*curve*b*b)-lift*width*abs(a)*fold
                u,v=(y,x) if sp==2 else (x,1-y)
                row.append(self.green.vertex(pos,((x0+u*(x1-x0))/512,(y0+v*(y1-y0))/512),
                         tint,(self.bend(p),min(1.,abs(b)+.26*abs(a)))))
            if prev:self.green.bridge(prev,row,True)
            prev=row

    def shoots(self,start,angle,seed):
        lv,sp=self.lod,self.sp
        # Coarser meshes keep the outer tips and use slightly larger blades
        # to compensate for lost pairs. Every texture contains a whole leaf.
        for j in range(5 if self.kind in (0,3,4) else 4):
            if lv==0 and j>=(3 if sp==0 else 2):continue
            if lv==1 and j>=3:continue
            rng=Random(2877+seed*53+j)
            a=angle+j*2.4+rng.uniform(-.23,.23)
            direction=(ray(a)+up*rng.uniform(-.43,1.02)).normalized()
            end=start+(direction*rng.uniform(.246,.451)+up*.074)*self.scale
            if lv>=2:
                self.branch([start,end],[.012,.004],3,seed+j)
            n=[10,4,3][sp]
            for k in range(n):
                if lv==0 and k<n-2 or lv==1 and k%3==0:continue
                r=Random(274*seed+j*41+k)
                t=.13+.87*k/(n-1)
                pivot=start.lerp(end,t)
                sign=1 if k%2==0 else -1
                turn=a+sign*r.uniform(.52,1.54)*(1.1-.55*t)
                d=(ray(turn)+up*r.uniform(-.58,.99)).normalized()
                across=up.cross(d).normalized()
                roll=r.uniform(-.98,.98)
                size=r.uniform(.77,1.14)*[.218,.396,.493][sp]
                size*=[1.66,1.27,1.,1.][lv]
                if self.bush:size*=.804 if sp==0 else .659
                elif self.kind==3:size*=1.32
                self.leaf(pivot,d,across*cos(roll)+d.cross(across)*sin(roll),size,r)

    def grow(self):
        lv=self.lod
        if self.bush:
            for i in range(9):
                a=i*2.4
                top=(ray(a)*(.63-.22*i/8)+up*(-.34+.111*i))*self.scale
                self.branch([-up*.314,top],[.013,.008],3,i+4)
                self.shoots(top,a,i+5)
            return
        self.trunk()
        # Three smaller forks per scaffold. Stagger whorls on the trunk to
        # remove straight seams and keep openings between groups of leaves.
        for i in range(11):
            rng=Random(self.kind*15+528+i)
            a=i*2.39996+self.kind*1.526+rng.uniform(-.26,.26)
            d=ray(a)
            side=up.cross(d)
            h=1.05+.123*i
            radial=rng.uniform(.56,.848)*(1.-.47*max(0.,(i-6)/4))
            origin=self.axis(h)
            target=self.axis(1.72+.097*i+rng.uniform(-.128,.154))+d*radial*self.scale
            joint=origin.lerp(target,.367)+self.scale*(side*.074-up*.093)
            elbow=origin.lerp(target,.71)-self.scale*up*.116
            points=[origin,joint,elbow,target]
            radius=(1.-.519*i/10)*self.scale.x**.68
            self.scaffold(points,radius,i)
            if i<6 and self.sp!=2:
                self.shoots(elbow,a-1.1,i+118)
            for j in range(3):
                if j<2:
                    tip=elbow+((up*rng.uniform(.16,.51)+d*rng.uniform(-.15,.25)
                                +side*(.35 if j==0 else -.35))*self.scale)
                    if lv>=2:
                        knee=elbow.lerp(tip,.5)+self.scale*(d*.042-up*.048)
                        self.branch([elbow,knee,tip],[.024*radius,.016*radius,.009*radius],4 if lv==2 else 6,i+j)
                    else:self.branch([elbow,tip],[.023*radius,.009*radius],3*lv,i+j)
                else:tip=target
                self.shoots(tip,a+j*.93,i*3+j+1)

    def write(self):
        self.grow()
        label=names[self.kind]
        wood=self.wood.finish(label+' · scaffold',bark,self.collection)
        blades=self.green.finish(label+' · crown',foliage[self.sp],self.collection)
        if self.bush:
            # Border stems share the foliage pass. Flag them outside the
            # photo atlas, preserving the same one draw per neighbourhood.
            wood[:,13]=2.
            blades=np.concatenate((blades,wood))
        else:wood.tofile(dest/f'trunk{self.kind}-{self.lod}.bin')
        blades.tofile(dest/f'crown{self.kind}-{self.lod}.bin')
        print(label,self.lod,len(wood)//3,len(blades)//3,
              blades[:,:3].min(axis=0).round(2),blades[:,:3].max(axis=0).round(2))

bark=material('Furrowed bark','bark_brown_02',False)
foliage=[material(names[i]+' · leaves',name,True) for i,name in enumerate(families)]
for lod,level in enumerate(['Horizon','Block','Sidewalk','Botanical']):
    collection=bpy.data.collections.new(level)
    bpy.context.scene.collection.children.link(collection)
    for kind,x in enumerate([-4,0,4,9,-1,1]):
        plant=Plant(kind,lod,collection)
        plant.write()
        for obj in list(collection.objects)[-2:]:
            obj.location=(x,-2.25 if kind>=4 else 0,0)
    collection.hide_viewport=collection.hide_render=lod!=3
bpy.context.scene.unit_settings.system='METRIC'
scene=str(dest/'Street Trees.blend')
bpy.ops.wm.save_as_mainfile(filepath=scene,compress=True)
bpy.ops.wm.open_mainfile(filepath=scene,load_ui=False)
assert len(bpy.data.collections['Botanical'].objects)==12
assert sum(o.type=='MESH' for o in bpy.data.objects)==48
assert sum(bool(i.packed_file) for i in bpy.data.images)==11
print('PASS editable trees')
