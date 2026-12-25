"""Tropical corner planters with four independent meshes per species."""
import sys
from math import pi,tau,sin,cos
from pathlib import Path
import bpy
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[3]
sys.path.insert(0,str(ROOT/'docs/overnight'))
from botany import Organ,rgb

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
out=ROOT/'.build-tools/overnight/borders'
out.mkdir(parents=True,exist_ok=True)
up=Vector((0,1,0))
names=['Century plant','Bird of paradise','Coral hibiscus']
mat=bpy.data.materials.new("Pigment and bloom")
mat.use_nodes=True
graph=mat.node_tree
paint=graph.nodes.new('ShaderNodeVertexColor')
paint.layer_name='Tissue'
paint.location=(-420,255)
shader=graph.nodes.get('Principled BSDF')
shader.inputs['Roughness'].default_value=.6
graph.links.new(paint.outputs[0],shader.inputs['Base Color'])

def ray(a):
    return Vector((cos(a),0,-sin(a)))

class Border(Organ):
    def shoot(self,start,end,radius,shade,width=.58,kind=2):
        axis=(end-start).normalized()
        x=axis.orthogonal().normalized()
        y=axis.cross(x)
        previous=None
        sides=[3,3,4,6][lod]
        for p,t in [(start,0),(end,1)]:
            row=[]
            for k in range(sides+1):
                a=tau*k/sides
                offset=(x*cos(a)+y*sin(a))*radius*(width if t else 1.)
                row.append(self.vertex(p+offset,(k/sides,t),shade*(.761+t*.22),(kind,0.)))
            if previous:self.bridge(previous,row)
            previous=row

    def blade(self,root,a,reach,rise,bow,tint,width,lean=0.,kind=0):
        # Trough-shaped leaves. The large blades on Strelitzia split away
        # from the midrib where the lamina is weathered.
        agave=kind<0
        axis=ray(a)
        side=up.cross(axis)
        n=[2,3,5,9][lod]
        cuts=[1,2,3,6][lod] if agave else [1,2,2,4][lod]
        prev=None
        for j in range(n+1):
            t=j/n
            curve=sin(pi*t)
            deep=rise+bow*pi*cos(pi*t)
            slope=axis*reach+up*deep
            normal=slope.cross(side).normalized()
            # A glaucous midrib and a pale border on the succulent.
            extent=.024+(.164*(1.-t) if agave else .012)+curve**(.69 if agave else .586)
            center=root+axis*reach*t+up*(rise*t+bow*curve)+side*lean*t*t
            row=[]
            for k in range(cuts+1):
                h=2*k/cuts-1.
                w=extent*width
                flute=(.50 if agave else .14)+.06*sin(a+3*t)
                turn=.247*sin(a*7.48+4*t)
                p=center+(side*h+normal*(h*h*flute+h*turn))*w
                pigment=tint*(.69+.28*t+.12*curve+.073*cos(h*5.))
                if agave:
                    if abs(h)>.97 and cuts>1:
                        pigment=pigment.lerp(rgb('dcd184'),.71)
                    if j==n:pigment=rgb('77382d')
                else:
                    p+=normal*abs(h)*.008*sin(j*5.28+h*4.26)*curve
                row.append(self.vertex(p,(k/cuts,t),pigment,(kind,min(1.,extent))))
            if prev:
                # Skip parts of an outer edge, never a central rib.
                if cuts==4 and kind==0 and 2<=j<n-1 and sin(j*7.9+a*11.)>.935:
                    self.bridge(prev[:4],row[:4],True)
                else:self.bridge(prev,row,True)
            prev=row

    def agave(self,a,root,i):
        for k in range([6,9,13,19][lod]):
            u=(k*7%19)/18
            direction=a+2.399963*k+.17*sin(i*4)
            outward=.715+.285*cos(direction-a)
            reach=(.044+.319*u)*outward
            height=.489-.398*u+.033*sin(k*2.45+i*1.34)
            tint=rgb('8eaa70').lerp(rgb('437a69'),u)*(.92+.124*sin(k*3.37+i))
            self.blade(root,direction,reach,height,.075*u,tint,.047+.022*u,.039*sin(k*9),-1)
            if lod==3:
                tip=root+ray(direction)*reach+up*height+up.cross(ray(direction))*.039*sin(k*9)
                needle=(ray(direction)*reach+up*(height-.075*u*pi)).normalized()
                self.shoot(tip,tip+.019*needle,.0025,rgb('743d28'),.06)

    def ground(self,i):
        # Five patches of low mondo grass break up the earth between
        # the larger plants. Keep the centre open for a flared tree root.
        a=(i+.51)*tau/5
        p=ray(a)*.392-up*.009
        for j in range([3,6,11,15][lod]):
            b=a+j*2.4+.28*sin(i*2.36)
            r=(.098+.06*cos(i+j*3.826))
            tint=rgb('758b43').lerp(rgb('b4a756'),.32+.27*sin(i*3.3+j*2.17))
            if j%6==3:tint=rgb('996735')
            root=p+ray(j*17.12)*.045
            h=.05+.048*cos(j*7.9+i*4.74)
            prev=None
            n=[2,2,3,5][lod]
            for t in range(n+1):
                v=t/n
                y=h*v+.106*sin(pi*v)
                q=root+ray(b)*(r*v)+up*y
                across=up.cross(ray(b))
                row=[]
                for s in [-1,1]:
                    pt=q+across*(.0095*(1.-.95*v**4)*s)+up*(.004*s*v)
                    row.append(self.vertex(pt,(.5+.5*s,v),tint*(.711+.24*v),(0,.3)))
                if prev:self.bridge(prev,row,True)
                prev=row

    def boat(self,base,axis):
        # Curl the boat margins upward at the sides and taper to a beak.
        x=up.cross(axis)
        prev=None
        steps=[3,5,7,11][lod]
        count=[3,4,6,9][lod]
        for i in range(steps+1):
            t=i/steps
            r=.034*(.046+sin(pi*t)**.67)*(1.-.421*t)
            q=base+axis*(t*.269-.064)+up*(.09*t**2.7-.01)
            row=[]
            for j in range(count+1):
                a=j*tau/count
                point=q+r*(x*cos(a)+up*sin(a)*1.26)
                tone=rgb('a94138').lerp(rgb('53834e'),.5+.42*sin(a))
                tone=tone.lerp(rgb('532b24'),t*t*t)
                row.append(self.vertex(point,(j/count,t),tone,(2,.2)))
            if prev:self.bridge(prev,row)
            prev=row

    def crane(self,a,root,i):
        for j in range([3,4,6,9][lod]):
            theta=a+2.4*j+.3*sin(i*12.33)
            older=(j*5%9)/8
            lean=.409+.583*max(.0,cos(theta-a))
            neck=root+ray(theta)*lean*(.062+.061*older)+up*(.35-.24*older+.031*sin(theta*6))
            self.shoot(root,neck,.011,rgb('5e8a4c'))
            tint=rgb('648347').lerp(rgb('3e6758'),older)
            self.blade(neck,theta,(.115+.186*older)*lean,.365-.311*older,.095,tint,.069,.06*sin(theta*7))
        # One to two boats carry the contrasting orange sepals and blue tongues.
        for j in range(1+i%2):
            b=a+.41+.5*sin(i*7.21)-j*1.19
            boat=root+ray(b)*(.122+j*.043)+up*(.702+.111*sin(a*5.47)-.256*j)
            self.shoot(root,boat,.013,rgb('84ab47'))
            d=ray(b)
            across=up.cross(d)
            self.boat(boat,d)
            for k in range(3):
                seat=boat+up*.017+d*(.089-.043*k)
                scale=.953+.13*sin(i*7.12+k)
                # The three blades turn away from each other.
                self.blade(seat,b+.9*k,(.084-.027*k)*scale,.124*scale,.002,
                           rgb(['fa7020','ff9211','ed4b11'][k]),.021,(k-1)*.041,1)
                if k<2:
                    tip=seat+up*(.042+k*.018)-d*(.101+k*.046)+across*(k*2-1)*.032
                    self.shoot(seat,tip,.014,rgb('6441be'),.15,1)

    def mallow(self,a,root,i):
        for j in range(3):
            theta=a+.85*(j-1)
            branch=root+ray(theta)*(.087+.046*sin(i+j*2.35))+up*(.463+.132*cos(i+j*2.62))
            self.shoot(root,branch,.009,rgb('6b6b39'))
            for k in range([3,5,8,10][lod]):
                off=theta+k*2.4
                neck=root.lerp(branch,.193+.713*((k*3%10)/9))
                reach=.183+.063*cos(a-off)
                self.blade(neck,off,reach,.068+.081*sin(k*8.48+i),.04,
                           rgb('476b3c')*(1.+.154*sin(k*3+j)),.067,.026*cos(k*3.69))
            if j==1 and i%2:continue
            # Five overlapping, rolled petals and a protruding staminal column.
            axis=(ray(theta)+up*(.393+.2*cos(i+j))).normalized()
            side=axis.cross(up).normalized()
            high=side.cross(axis)
            mouth=branch+axis*.045
            self.shoot(branch,mouth,.013,rgb('79843f'),.48)
            n=[2,3,5,7][lod]
            cuts=[1,2,3,5][lod]
            for k in range(5):
                beta=k*tau/5+.61*sin(float(i))
                prev=None
                for step in range(n+1):
                    t=step/n
                    tint=rgb('671331').lerp(rgb('f4766a'),min(1.,t*1.22))
                    row=[]
                    for m in range(cuts+1):
                        u=m/cuts
                        e=u*2.-1.
                        angle=beta+e*(.71+.136*sin(pi*t))-.428*t
                        r=.006+t*.081*(1.-.198*e*e*t)
                        r+=.003*t*t*sin(8.26*e+6.33*k)
                        depth=.033*t+.026*sin(pi*t)+.016*e*t+.006*sin(12.7*e)*t*t
                        p=mouth+axis*depth+(side*cos(angle)+high*sin(angle))*r
                        row.append(self.vertex(p,(u,t),tint*(.919+.08*cos(e*3.26)),(1,1.)))
                    if prev:self.bridge(prev,row)
                    prev=row
            tip=mouth+axis*.116
            self.shoot(mouth,tip,.0045,rgb('f97348'),.55,2)
            if lod>0:
                for k in range([0,3,7,10][lod]):
                    v=side*cos(k*2.4)+high*sin(k*2.4)
                    p=tip-axis*(.003*k)
                    self.shoot(p,p+v*.012+axis*.007,.0022,rgb('ffcb2d'),1.46,2)

for lod in range(4):
    label=['Corner','Sidewalk','Street','Specimen'][lod]
    collection=bpy.data.collections.new(label)
    bpy.context.scene.collection.children.link(collection)
    for k,title in enumerate(names):
        model=Border()
        for i in range(5):
            a=tau*i/5+.131*sin(i*6.78)
            root=ray(a)*(.382+.011*cos(i*3))-up*.017
            model.ground(i)
            [model.agave,model.crane,model.mallow][k](a,root,i)
        mesh=model.finish(title,mat,collection)
        mesh.tofile(out/('bed%d-%d.bin'%(k,lod)))
        print(title,lod,len(mesh)//3,mesh[:,:3].min(axis=0),mesh[:,:3].max(axis=0))
    if lod!=3:
        collection.hide_viewport=True
        collection.hide_render=True
bpy.context.scene.unit_settings.system='METRIC'
target=ROOT/'docs/graphics/sources/Borders.blend'
bpy.ops.wm.save_as_mainfile(filepath=str(target),compress=True)
bpy.ops.wm.open_mainfile(filepath=str(target),load_ui=False)
assert len(bpy.data.objects)==12
print('PASS borders')
