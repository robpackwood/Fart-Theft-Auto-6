"""Coconut palms, authored in metres. Build the entire grove from one tree.

Keep each leaf's attachment and tip at the same coordinates in each version.
Model the folded near blades, mid-distance paired blades and distant silhouette
separately. The exporter uses Blender's triangle, normal and tangent data.
"""
from pathlib import Path
from math import sin, cos, pi, tau
import bpy
from mathutils import Vector
import numpy as np
from botany import Organ, rgb, linear

root = Path(__file__).resolve().parents[2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
folder = root/'.build-tools/overnight/palms'
folder.mkdir(exist_ok=True, parents=True)
up=Vector((0,1,0))
base=Vector((.19,4.7,0))

def paint(name,shade,bark=False):
    m=bpy.data.materials.new(name)
    m.diffuse_color=tuple(linear(x) for x in rgb(shade))+(1.,)
    m.use_nodes=True
    nodes=m.node_tree.nodes
    shader=nodes.get('Principled BSDF')
    shader.inputs['Roughness'].default_value=.8 if bark else .49
    if bark:
        albedo=nodes.new('ShaderNodeTexImage')
        albedo.image=bpy.data.images.load(str(root/'assets/materials/palm_tree_bark_diff.jpg'))
        albedo.image.pack()
        albedo.location=(-630,310)
        m.node_tree.links.new(albedo.outputs['Color'],shader.inputs['Base Color'])
    else:
        leaves=nodes.new('ShaderNodeVertexColor')
        leaves.layer_name="Tissue"
        leaves.location=(-420,220)
        m.node_tree.links.new(leaves.outputs['Color'],shader.inputs['Base Color'])
    return m

bark=paint("Scored bark","938171",True)
green=paint("Fronds and petioles","668644")

def stem(h):
    u=h/4.7
    return Vector((.19*u*u+.154*sin(pi*u),h,.112*sin(pi*u)))

def bole():
    # Raised, slightly oblique bands left behind as the old fronds drop.
    # The root collar has a few shallow vertical flutes. Keep the original
    # camera, collision and shadow centreline and the 4.70 m leaf joint.
    model=Organ()
    sides=[6,8,11,16,25][lod]
    n=27
    rows=[]
    scars=[(i+.148*sin(i*2.69)+.12*cos(i*1.714))*4.7/n for i in range(n)]
    scars[0]=0
    for j,h in enumerate(scars):
        if j==0:rows.extend([(0.,0.,.72),(.045,.013,.78)])
        elif lod==4:
            rows.extend([(h-.032,.003,.97),(h-.011,.008,1.10),
                         (h+.002,-.002,.71),(h+.018,0.,.96)])
        elif lod==3:rows.extend([(h-.013,.006,1.),(h+.008,-.002,.85)])
        elif j%[5,4,2][lod]==1:rows.append((h,0.,.98))
    rows.append((4.7,0.,.9))
    prev=None
    for h,bump,value in rows:
        u=h/4.7
        r=.165-.055*u+.123*pow(1.-u,18)+.005*cos(u*32.)+.078*pow(u,14)
        row=[]
        for j in range(sides+1):
            a=j*tau/sides
            root=(.5+.32*sin(7*a-.46*h)+.18*sin(5*a+h))*max(0,1.-h*1.36)**3
            radial=r+bump*(.86+.166*cos(a*5.+h))+.057*root+.003*cos(a*3.0-1.336*h)
            y=h+min(1.,u*11.,(1-u)*15.)*(.014*sin(2*a-h)+.021*cos(a-h*1.8)+.005*cos(4*a+2*h))
            point=stem(y)+Vector((cos(a)*radial,0,-sin(a)*radial))
            tone=value*(1.-.145*root)
            row.append(model.vertex(point,(j/sides,2.33*u),(tone,.99*tone,.97*tone)))
        if prev:model.bridge(prev,row)
        prev=row
    streams.append(model.finish("Root collar and scar rings",bark,collection))

# Rachis follows a continuous curve through the rising spear, a soft arch and
# the weight of its tip. Older fronds hang lower and lose a few blades.
class Frond:
    def __init__(self,i):
        self.i=i
        self.age=q=i/22.
        angle=i*2.399963+.155*sin(i*3.32)
        self.d=Vector((cos(angle),0,sin(angle)))
        self.axis=self.d.cross(up)
        self.reach=2.584-1.923*q**3+.176*cos(1.37*i)
        self.rise=1.68+2.05*q+.168*sin(i*7.84)
        self.drop=3.156-1.604*q+.159*cos(3.35*i)
        self.twist=.265*sin(3.591*i)
        self.phase=(.073+i*.6180339887)%1.
        self.color=rgb("426238").lerp(rgb("95ad49"),q*q)*(.982+.09*sin(i*13.66))
        if i<3:
            self.color=rgb(["867142","928651","7d863e"][i])
            self.reach*=.71+.08*i
            self.rise*=.68+.093*i
            self.drop*=.918
        self.geom=Organ()

    def centre(self,t):
        x=self.reach*t*(.838+.162*t)
        h=self.rise*t-self.drop*t*t+.081*sin(pi*t)
        return base+self.d*x+up*h+self.axis*self.twist*t*t

    def frame(self,t):
        tangent=(self.centre(t+.0008)-self.centre(t-.0008)).normalized()
        side=(self.axis+up*(.083*sin(2.13*self.i)+.218*sin(5.*t+self.i)*t))
        side=(side-tangent*side.dot(tangent)).normalized()
        normal=side.cross(tangent)
        return tangent,side,normal

    def stalk(self):
        # A folded boat section at the crown that narrows to a round rib.
        count=[0,0,7,13,19][lod]
        if not count:return
        last=None
        for j in range(count+1):
            t=j/count
            centre=self.centre(t)
            axis,side,bend=self.frame(t)
            r=.004+.035*(1.-t)**1.25+.056*(1.-t)**11
            tint=self.color.lerp(rgb("cdb16d"),.51-.19*t)
            outline=[(-1.,0.),(1.,0.)]
            if lod==4:
                outline=[(-1.,.23),(0.,.53),(1.,.23),(.51,-.63),(-.51,-.63),(-1.,.23)]
            elif lod==3:
                outline=[(-1.,0.),(0.,.41),(1.,0.)]
            row=[self.geom.vertex(centre+(side*a+bend*b)*r,
                  (4.+k/(len(outline)-1),t),tint*(.877+b*.25),(t,self.phase))
                  for k,(a,b) in enumerate(outline)]
            if last:self.geom.bridge(last,row)
            last=row

    def leaflet(self,t,width,edge,j):
        # The paired pinnae clasp the central rib. Weight the tips down,
        # stagger them alternately on each edge and add a shallow V section.
        seed=31.449*self.i+5.37*j+edge*17.78
        old=self.age<.254
        if old and sin(seed*7.17)>.83:return
        axis,side,normal=self.frame(t)
        span=pow(max(.0,sin(pi*(.96*t+.031))),.563)
        length=span*(.644+.063*sin(seed)+.044*sin(seed*2.8))*(1.-.25*self.age**7)
        if old and cos(seed*4.1)>.51:length*=.68
        forward=.214+.539*t*t+.082*sin(seed*2.18)+.32*self.age**6
        along=side*edge*(.966-.195*t)+axis*forward
        fold=.15*sin(1.53*seed)+.076
        point=self.centre(t)
        wide=width*(.99+.16*sin(seed))
        tone=self.color*(.854+.093*cos(seed*3.7)+.066*sin(seed))
        if old:tone=tone.lerp(rgb("be9849"),.215*(1.+sin(seed*4.3)))
        start=self.centre(t-.51*wide)
        end=self.centre(t+.51*wide)
        arc=normal*(.123+.123*sin(seed*2.19))
        sag=.666+.293*t+.181*cos(seed*.919)-.32*self.age**3
        coords=[(0.,1.),(.347,.916),(.695,.681),(1.,.038)]
        if lod==4:coords=[(0.,1.),(.279,.95),(.64,.72),(.889,.34),(1.,.024)]
        elif lod==2:coords=[(0.,1.),(.53,.946),(1.,.11)]
        prev=None
        for f,thickness in coords:
            curl=length*(along*(1.33*f-.33*f*f)+arc*sin(pi*f)-up*(sag*f*f+.071*f))
            mid=point+curl+axis*(.051*sin(seed*.411)*length*f*f)
            across=(end-start)*.5*thickness
            across+=normal*(across.length*f*fold*3.25)
            across-=side*edge*(across.length*forward*.59*f)
            row=[]
            for s in ([-1,0,1] if lod==4 else [-1,1]):
                keel=.0089*(1.-abs(s))*thickness*min(1.,f*8.)
                tint=tone*(.786+.231*min(1.,f*3.4)+.055*(1.-abs(s)))
                if f>.88:tint=tint.lerp(rgb("ba9854"),(.079+.219*old)*(.6+.38*sin(seed)))
                row.append(self.geom.vertex(mid+across*s+normal*keel,(2.5+.5*s,f),tint,(t,self.phase)))
            if prev:self.geom.bridge(prev,row,edge>0)
            prev=row

    def fan(self,edge):
        # Preserve the same arc at the 104 m changeover. The longer
        # triangular gaps preserve the light passing between the fronds.
        count=5 if lod==1 else 3
        for j in range(count):
            lo=.094+.905*j/count
            hi=lo+.907/count
            rows=[[],[]]
            for k,t in enumerate([lo,hi]):
                axis,side,normal=self.frame(t)
                length=pow(max(.0,sin(pi*(.96*t+.031))),.563)*.6
                point=self.centre(t)
                furthest=t+(.33 if k==0 else -.38)/count
                tip=self.centre(furthest)+length*(side*edge*(.967-.194*t)+axis*(.17+.59*t*t)
                              -up*(.733+.29*t-.319*self.age**3))
                tint=self.color*(.851+.091*cos(2.41*j+self.i))
                rows[0].append(self.geom.vertex(point,(2.+k,.0),tint*.788,(t,self.phase)))
                rows[1].append(self.geom.vertex(tip,(2.+k,1.),tint,(furthest,self.phase)))
            self.geom.bridge(*rows,edge>0)

    def grow(self):
        self.stalk()
        for edge in [-1,1]:
            if lod<=1:
                self.fan(edge)
                continue
            n=39+(self.i*7)%5 if lod>=3 else 16
            gap=.882/n
            for j in range(n):
                t=.112+gap*(j+.52+edge*.196+.125*sin(j*2.5+self.i))
                self.leaflet(t,gap*(1.079 if lod>=3 else 1.019),edge,j)
        streams.append(self.geom.finish("Frond %02d"%(self.i+1),green,collection))


def skirt():
    # Folded petiole bases wrap the upper trunk. Older husks run down the
    # stem, split into fibres at their ends and leave room for the drupes.
    bases=Organ()
    fruit=Organ()
    fibre=Organ()
    fine=lod==4
    for i in range(24 if fine else 14):
        a=i*2.399963
        d=Vector((cos(a),0,sin(a)))
        b=d.cross(up)
        h=4.129+(.023 if fine else .039)*i
        seat=stem(h)
        color=rgb(["9a663f","847744","705937","937147"][i%4]).lerp(rgb("75923f"),(i/24.)**2)
        prev=None
        curve=[(.0,.101,.109),(.36,.171,.154),(.75,.203,.142),(1.,.244,.086)]
        if not fine:curve=curve[::2]
        for v,r,w in curve:
            row=[]
            for s in ([-1,-.46,0,.46,1.] if fine else [-1,0,1.]):
                p=seat+d*(r-.054*s*s+.025*sin(i*.83)*v)+b*(w*s+.061*v)
                p+=up*(v*(.193+.042*cos(i*1.57))+.023*sin(5*s+i)*v*v)
                shade=(.664+.32*v)*(.94+.072*sin(s*5.7+i))
                row.append(bases.vertex(p,(6.5+.5*s,v),color*shade))
            if prev:bases.bridge(prev,row,True)
            prev=row
    streams.append(bases.finish("Overlapping leaf boots",green,collection))
    # Multiple stems sprout from a common fruiting branch. Point the nuts
    # down and away from the trunk, with small angled caps at the top.
    for i in range(3):
        a=2.34+i*tau/3
        d=Vector((cos(a),0,sin(a)))
        b=d.cross(up)
        node=base+d*.316-up*.159
        color=rgb("908447")
        twig(fruit,base-up*.13,node,.03,color,6 if fine else 3)
        for j,(x,y,z) in enumerate([(-.119,.03,.101),(.075,.054,.076),(-.062,.204,-.045),
                                     (.132,.236,.047),(.026,.143,.22)]):
            p=node+b*x-up*(y+.094)+d*z
            longaxis=(-up+d*(.32+.15*sin(j))+b*(x*2.5)).normalized()
            across=longaxis.cross(d).normalized()
            normal=longaxis.cross(across)
            col=rgb(["b3ae5a","8c9d3d","b79949","9da345","9a9943"][(i+j)%5])
            stem_end=p-longaxis*.09
            twig(fruit,node,stem_end,.011,color,5 if fine else 3)
            n=16 if fine else 6
            outline=[(-.103,.008,.43),(-.092,.041,.58),(-.079,.063,.87),(-.054,.079,.94),
                     (-.005,.092,1.),(.049,.086,.976),(.083,.066,.93),(.108,.038,.82),
                     (.123,.013,.65),(.121,.006,.4)]
            if not fine:outline=outline[::2]+outline[-1:]
            prev=None
            for index,(h,r,value) in enumerate(outline):
                row=[]
                for k in range(n+1):
                    theta=k*tau/n
                    radius=r*(.977+.058*cos(theta*3.))
                    xyz=p+longaxis*h+radius*(across*cos(theta)+normal*sin(theta))
                    row.append(fruit.vertex(xyz,(8.+k/n,index/(len(outline)-1)),col*value))
                if prev:fruit.bridge(prev,row)
                if index in (0,len(outline)-1):
                    end=index>0
                    cap=fruit.vertex(p+longaxis*(h-.002),(8.5,1.03 if end else -.03),col*.28)
                    for k in range(n):
                        face=(cap,row[k],row[k+1])
                        fruit.faces.append(face if end else face[::-1])
                prev=row
    streams.append(fruit.finish("Three clusters of green coconuts",green,collection))
    # The last spent leaves retain their axis and occasional curled strips.
    # These have matching anchor points in the street and close versions.
    for i in range(9):
        a=2.34+(i%3+.5)*tau/3+(i//3-1)*.354
        d=Vector((cos(a),0,sin(a)))
        b=d.cross(up)
        origin=base-up*(.121+.091*sin(2.13*i))
        reach=.579+.161*cos(i*7.04)
        hang=.738+.215*sin(i*3.31)
        def axis(t):
            return origin+reach*d*(1.-(1.-t)**2)+up*(.219*t-hang*t*t)+.068*b*t*t
        nodes=7 if fine else 4
        prev=None
        for j in range(nodes+1):
            t=j/nodes
            size=.036-.029*t
            row=[fibre.vertex(axis(t)+b*s*size,(4.5+s*.5,t),rgb("ad8041"),(t*.28,i/9)) for s in (-1,1)]
            if prev:fibre.bridge(prev,row)
            prev=row
        for j in range(15 if fine else 8):
            t=.452+j*(.523/(15 if fine else 8))
            edge=(-1 if j%2 else 1)
            wave=sin(38.516*j+1.778*i)
            span=(.189+.124*abs(wave))*(1.16-.313*t)
            tint=rgb("af8848").lerp(rgb("7d592b"),wave*.44+.5)
            delta=.012 if fine else .021
            prev=None
            for u,w in ([(0.,1.),(.35,.91),(.71,.62),(1.,.03)] if fine else [(0.,1.),(.57,.87),(1.,.07)]):
                row=[]
                for s in (-1.,1.):
                    p=axis(t+s*delta*w)
                    p+=b*edge*span*(.48*u+.31*sin(pi*u))
                    p+=d*span*(.24*sin(2.47*u)+.14*wave*u)+up*span*(-1.49*u+.18*sin(4*u)*wave)
                    p+=s*w*(.012*d+.008*b)*u
                    row.append(fibre.vertex(p,(2.5+s*.5,u),tint*(.76+.19*u),(t*.28,i/9)))
                if prev:fibre.bridge(prev,row,edge>0)
                prev=row
    streams.append(fibre.finish("Spent fronds",green,collection))

def twig(mesh,a,b,r,tint,n):
    axis=(b-a).normalized()
    along=Vector((0,0,1)) if abs(axis.z)<.95 else up
    x=axis.cross(along).normalized()
    y=axis.cross(x)
    last=None
    for j,p in enumerate((a,b)):
        row=[]
        for k in range(n+1):
            angle=k*tau/n
            off=x*cos(angle)+y*sin(angle)
            row.append(mesh.vertex(p+off*r*(1.-j*.21),(6.+k/n,j),tint))
        if last:mesh.bridge(last,row)
        last=row

for lod,key in enumerate(['Horizon','Avenue','Grove','Street','Botanical']):
    collection=bpy.data.collections.new(key)
    bpy.context.scene.collection.children.link(collection)
    streams=[]
    bole()
    for i in range(23):
        Frond(i).grow()
    if lod>=3:skirt()
    if lod!=4:
        collection.hide_viewport=True
        collection.hide_render=True
    mesh=np.concatenate(streams)
    mesh.tofile(folder/('palm%d.bin'%lod))
    print(key,len(mesh)//3,'triangles',mesh[:,:3].min(axis=0),mesh[:,:3].max(axis=0))
bpy.context.scene.unit_settings.system='METRIC'
bpy.ops.wm.save_as_mainfile(filepath=str(folder/'Coconut Palm.blend'),compress=True)
bpy.ops.wm.open_mainfile(filepath=str(folder/'Coconut Palm.blend'),load_ui=False)
assert sum(o.type=='MESH' for o in bpy.data.objects)==126
assert len(bpy.data.collections['Botanical'].objects)==27
assert sum(bool(i.packed_file) for i in bpy.data.images)==1
print('PASS editable coconut palm')
