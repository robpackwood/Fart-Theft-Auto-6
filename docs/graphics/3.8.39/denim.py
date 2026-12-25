"""Cut and fit five-pocket jeans on both of the live Blender bind meshes."""
from math import pi, sin, cos, exp
from pathlib import Path

import bpy
from mathutils.bvhtree import BVHTree
import numpy as np

ROOT = Path(__file__).resolve().parents[3]
BODY = ROOT/'.build-tools/performers'
OUT = ROOT/'.build-tools/graphics/denim'


def display(name, coords, faces, material, shift):
    mesh = bpy.data.meshes.new(name)
    # Godot is right handed, Y up. Its mesh indices face clockwise.
    mesh.from_pydata([(x,-z,y) for x,y,z in coords], [], faces[:,::-1].tolist())
    mesh.update()
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(ob)
    ob.location.x = shift
    ob.data.materials.append(material)
    for f in mesh.polygons:
        f.use_smooth = True
    return ob


def fabric(name, rgb):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb,1.)
    mat.roughness = .65
    return mat


class Tailor:
    def __init__(self, name):
        self.name = name
        self.shift = .35 if name=='player_woman' else -.35
        self.cloth = fabric(name, (.023,.031,.061) if self.shift<0 else (.014,.016,.022))
        self.thread = fabric('Copper', (.34,.163,.078))
        self.parts = []
        self.indices = []
        self.records = []
        self.used = set()
        def read(ext,n,dtype='<f4'):
            return np.fromfile(BODY/(name+'.'+ext),dtype).reshape(-1,n)
        v = read('verts',4)[:,:3].astype(float)
        b = read('bones',4,'<i4')
        w = read('weights',4)
        f = read('indices',3,'<i4')
        self.v = v
        self.w = np.zeros((len(v),41))
        np.add.at(self.w,(np.arange(len(v))[:,None],b),w)
        # Only the waistband, seat and upper thigh.
        self.f = f[(v[f,1].max(axis=1)>.68)&(v[f,1].min(axis=1)<.96)]
        self.tree = BVHTree.FromPolygons(v,self.f[:,::-1].tolist(),all_triangles=True)
        n = np.zeros_like(v)
        a = v[self.f]
        face = np.cross(a[:,2]-a[:,0],a[:,1]-a[:,0])
        for i in range(3):
            np.add.at(n,self.f[:,i],face)
        self.n = n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1.e-9)
        display(name+' fit',v,self.f,self.cloth,self.shift)

    def fit(self,x,y,height,side):
        """Transfer only local bone influences, never those of the other leg."""
        hit,normal,t,_ = self.tree.ray_cast((x,y,.33*side),(0,0,-side))
        assert t is not None and hit.z*side>0 and normal.z*side>0,(x,y,side,hit,normal)
        tri = self.f[t]
        face = self.v[tri]
        uv = np.linalg.solve((face[1:,:2]-face[0,:2]).T,(x,y)-face[0,:2])
        abc = np.maximum(0.,np.r_[1.-uv.sum(),uv])
        abc /= abc.sum()
        n = abc @ self.n[tri]
        p = abc @ face + n/np.linalg.norm(n)*height
        weights = abc @ self.w[tri]
        bones = weights.argsort()[::-1][:4]
        values = weights[bones]
        assert abs(values.sum()-1)<.0001
        self.used.update(bones[values>0])
        return [*p,*np.where(values>0,bones,0),*values/values.sum()]

    def panel(self,label,style,side,us,vs,locate):
        start = len(self.records)
        rows = []
        for v in vs:
            for u in us:
                x,y,lift,dye = locate(u,v)
                rows.append(self.fit(x,y,lift,side)+[style,dye,u,v])
        faces = []
        m = len(us)
        for r in range(len(vs)-1):
            for c in range(m-1):
                i = r*m+c
                faces.extend([(i,i+m,i+1),(i+1,i+m,i+m+1)])
        xyz = np.array(rows)[:,:3]
        faces = np.array(faces)
        tris = xyz[faces]
        orient = np.cross(tris[:,2]-tris[:,0],tris[:,1]-tris[:,0])[:,2].sum()
        if orient*side<0:
            faces = faces[:,::-1]
        ob = display(self.name+' '+label,xyz,faces,
                     self.thread if style==85 else self.cloth,self.shift)
        # Store the material coordinates and rig influences in the editable source.
        layer = ob.data.uv_layers.new(name='Needle')
        for loop in ob.data.loops:
            layer.data[loop.index].uv = rows[loop.vertex_index][-2:]
        groups = {j:ob.vertex_groups.new(name='Bone %02d'%j) for j in self.used}
        for i,row in enumerate(rows):
            for b,w in zip(row[3:7],row[7:11]):
                if w>0:
                    groups[b].add([i],float(w),'REPLACE')
        self.records.extend(rows)
        self.indices.extend(faces+start)

    def sew(self):
        # The mouth rolls over towards the body. Side returns tuck below
        # the denim so that a raised knee never reveals a floating edge.
        wide = [0.,.014,.035,.076,.15,.24,.33,.42,.5,.58,.67,.76,.85,.924,.965,.986,1.]
        tall = [0.,.014,.033,.071,.139,.23,.32,.41,.5,.59,.68,.77,.85,.903,.956,.979,.995,1.]
        folded = [0.,.081,.221,.44,.63,.81,.93,1.]
        def edge(u):
            return min(u,1.-u)
        for s in (-1,1):
            def pocket(u,v):
                h = 2.*u-1.
                x = .097+h*(.047+.007*v)-.005*(1.-v)
                base = .724+.016*abs(h)+.002*h
                y = base+(.85+.005*h-.003*(1.-h*h)-base)*v
                edge_mm = min(edge(u)*102.,edge(v)*119.)
                turn = min(1.,edge_mm/3.)
                bulge = .0013*sin(pi*v)*sin(pi*u)
                roll = .0021*exp(-((v-.959)*27.)**2)*sin(pi*u)
                return s*x,y,-.0019+turn*.0051+bulge+roll,.89+.097*turn
            self.panel('rear %d'%s,81,1,wide,tall,pocket)
            def opening(u,v):
                x = .071+.101*u
                y = .864-.016*u-.061*u*u-.015*(1.-v)
                return s*x,y
            def welt(u,v):
                turn = min(1.,edge(v)*4.,edge(u)*19.)
                x,y = opening(u,v)
                return x,y,-.0017+.0057*turn+.0014*sin(pi*v),.85+.147*turn
            self.panel('front %d'%s,82,-1,wide,folded,welt)
            if s==1:
                def watch(u,v):
                    x = .105+.044*u
                    y = .863-.018*u-.006*u*u-.022*(1.-v)
                    turn = min(1.,edge(u)*12.,edge(v)*6.)
                    return s*x,y,-.0011+turn*.0039,.78+.17*turn
                self.panel('watch pocket',83,-1,wide[::2],folded,watch)
            for at in (.084,.884):
                def button(u,v):
                    x,y = opening(at,.57)
                    r = .0042*(1.-.998*v)
                    lift = .0034 if v==0 else .0066+.0007*sin(pi*v)
                    return x+cos(2.*pi*u)*r,y+sin(2.*pi*u)*r,lift,1.
                self.panel('rivet',85,-1,np.linspace(0.,1.,13),
                           [0.,.13,.32,.6,1.],button)
        def fly(u,v):
            x = -.003+(.006+.021*min(1.,v*4.)**.5)*u
            y = .817+.098*v
            turn = min(1.,edge(v)*23.,edge(u)*6.)
            return x,y,-.0011+.0047*turn,.85+.13*turn
        self.panel('fly',84,-1,folded,tall,fly)
        np.array(self.records,dtype='<f4').tofile(OUT/(self.name+'.cut'))
        np.array(self.indices,dtype='<i4').tofile(OUT/(self.name+'.tri'))
        print(self.name,len(self.records),'verts',len(self.indices),'triangles, bones',self.used)


if __name__=='__main__':
    OUT.mkdir(exist_ok=True,parents=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for label in ['player_man','player_woman']:
        Tailor(label).sew()
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'docs/graphics/sources/Denim.blend'),compress=True)
