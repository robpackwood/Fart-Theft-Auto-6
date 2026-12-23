"""Build editable Blender surfaces and export Y-up corner streams for Godot."""
import bpy
from mathutils import Vector
import numpy as np

def rgb(code):
    return Vector([int(code[i:i+2],16)/255. for i in (0,2,4)])

def linear(channel):
    return channel/12.92 if channel<.04045 else ((channel+.055)/1.055)**2.4

def xyz(v):
    return v.x,-v.z,v.y

class Organ:
    def __init__(self):
        self.points=[]
        self.uv=[]
        self.faces=[]
        self.tints=[]
        self.effect=[]

    def vertex(self,p,uv,tint,fx=(0.,0.)):
        self.uv.append(uv)
        self.points.append(xyz(p))
        self.tints.append(tuple(max(0,min(1,v)) for v in tint))
        self.effect.append(fx)
        return len(self.points)-1

    def bridge(self,a,b,reverse=False):
        assert len(a)==len(b)
        for lo,hi,other,back in zip(a,a[1:],b[1:],b):
            face=(lo,hi,other,back)
            self.faces.append(face[::-1] if reverse else face)

    def finish(self,name,mat,collection):
        m=bpy.data.meshes.new(name)
        m.from_pydata(self.points,[],self.faces)
        m.materials.append(mat)
        assert not m.validate(verbose=True)
        m.polygons.foreach_set("use_smooth",np.ones(len(m.polygons),dtype=bool))
        tissue=m.color_attributes.new(name="Tissue",type='FLOAT_COLOR',domain='POINT')
        colors=np.float32([[linear(c) for c in col]+[1] for col in self.tints])
        tissue.data.foreach_set("color",colors.ravel())
        verts=np.empty(len(m.loops),dtype=np.int32)
        m.loops.foreach_get('vertex_index',verts)
        for label,values in [('Detail',self.uv),('Flex',self.effect)]:
            layer=m.uv_layers.new(name=label)
            coords=np.float32(values)[verts]
            # Detail follows the same horizontal bands in Blender and Godot.
            if label=='Detail':coords[:,1]=1.-coords[:,1]
            layer.data.foreach_set('uv',coords.ravel())
        m.uv_layers.active_index=0
        m.update()
        obj=bpy.data.objects.new(name,m)
        collection.objects.link(obj)
        m.calc_loop_triangles()
        m.calc_tangents(uvmap='Detail')
        # Loop triangles are counterclockwise in Blender. Map to Godot Y-up.
        raw=[]
        for tri in m.loop_triangles:
            assert tri.area>1.e-10,name
            for idx in reversed(tri.loops[:]):
                corner=m.loops[idx]
                vid=corner.vertex_index
                x,y,z=m.vertices[vid].co
                i,j,k=corner.normal
                # The UVs meet at the poles of each fruit. Project the
                # averaged tangent back onto the plane of this vertex.
                a,b,c=(corner.tangent-corner.normal*corner.normal.dot(corner.tangent)).normalized()
                raw.append((x,z,-y,i,k,-j,a,c,-b,-corner.bitangent_sign,
                            *self.tints[vid],*self.uv[vid],*self.effect[vid]))
        m.free_tangents()
        surface=np.asarray(raw,dtype='<f4')
        assert np.isfinite(surface).all()
        assert np.min(np.linalg.norm(surface[:,6:9],axis=1))>.999
        return surface
