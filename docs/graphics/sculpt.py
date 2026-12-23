"""Build editable Blender sources, then export evaluated triangles in game metres.

Artists work Z-up in Blender. Geometry helpers accept Y-up coordinates. Source
objects stay separate. Godot indexes one surface per asset with two extra LODs.
"""
from pathlib import Path
from math import pi,tau,cos,sin,sqrt
from functools import lru_cache
from array import array
import json
import bpy,bmesh
import numpy as np
from mathutils import Vector
from scipy.interpolate import PchipInterpolator

root=Path(__file__).resolve().parents[2]
out=root/'.build-tools/graphics/models'
source=root/'docs/graphics/sources'
for d in (source,out):d.mkdir(exist_ok=True,parents=True)
def bl(p):return (p[0],-p[2],p[1])
def game(p):return (p[0],p[2],-p[1])
@lru_cache(None)
def rgb(s):return tuple(int(s[i:i+2],16)/255 for i in (0,2,4))
def linear(c):return tuple(((x+.055)/1.055)**2.4 if x>.04045 else x/12.92 for x in c)
def mix(a,b,t):return tuple(x+(y-x)*t for x,y in zip(a,b))
def smooth(a,b,t):
    u=min(1,max(0,(t-a)/(b-a)))
    return u*u*(3-2*u)
def ring(center,u,v,count):
    p=Vector(center)
    x,y=Vector(u),Vector(v)
    return [p+x*cos(a*tau/count)+y*sin(a*tau/count) for a in range(count)]
def samples(stations,density):
    # Preserve each sculpted station. Avoid overshoot in the narrow beak.
    a=np.array(stations)
    ts=np.arange(len(a))
    return PchipInterpolator(ts,a)(np.linspace(0,len(a)-1,density*(len(a)-1)+1))
def normal_frame(v,ref):
    n=Vector(v).normalized()
    if abs(n.dot(ref))>.99:ref=Vector((1,0,0)) if abs(n.x)<.98 else Vector((0,1,0))
    x=n.cross(ref).normalized()
    return x,n.cross(x).normalized()

class Workshop:
    def __init__(self,name,lod,bones=None):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.name,self.lod=name,lod
        self.parts=[]
        self.bones=bones or []
        self.armature=None
        self.materials={}
        bpy.context.scene.unit_settings.system='METRIC'
        if bones:self.rig()
    def rig(self):
        arm=bpy.data.armatures.new('Bottlenose skeleton')
        self.armature=ob=bpy.data.objects.new('Swim rig',arm)
        bpy.context.collection.objects.link(ob)
        bpy.context.view_layer.objects.active=ob
        ob.show_in_front=True
        arm.display_type='STICK'
        bpy.ops.object.mode_set(mode='EDIT')
        for name,parent,p,q in self.bones:
            b=arm.edit_bones.new(name)
            b.head=bl(p); b.tail=bl(q)
            if parent!=-1:b.parent=arm.edit_bones[self.bones[parent][0]]
        bpy.ops.object.mode_set(mode='OBJECT')
    def finish(self,color,slot):
        key=(color,slot)
        if key not in self.materials:
            mat=bpy.data.materials.new('Finish %02d %s'%(slot,color))
            mat.diffuse_color=(*linear(rgb(color)),1)
            mat.metallic=.82 if slot==3 else 0.
            mat.roughness={1:.24,2:.13,3:.28,4:.46,5:.57,6:.36}.get(slot,.4)
            self.materials[key]=mat
        return self.materials[key]
    def add(self,name,points,faces,color,slot,weight=None,shade=None,flat=False,uv=None):
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata([bl(p) for p in points],[],faces)
        mesh.validate()
        bm=bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
        obj=bpy.data.objects.new(name,mesh)
        bpy.context.collection.objects.link(obj)
        obj.data.materials.append(self.finish(color,slot))
        obj['surface_code']=slot
        if not flat:mesh.polygons.foreach_set("use_smooth",np.ones(len(mesh.polygons),dtype=bool))
        tint=mesh.color_attributes.new(name='Pigment',type='FLOAT_COLOR',domain='POINT')
        paint=[]
        for i,v in enumerate(mesh.vertices):
            p=game(v.co)
            c=shade(p) if shade else rgb(color)
            paint.append(c)
            tint.data[i].color=(*linear(c),1.)
        if shade:
            mat=obj.data.materials[0]
            mat.use_nodes=True
            tree=mat.node_tree
            node=tree.nodes.new('ShaderNodeVertexColor')
            node.layer_name=tint.name
            tree.links.new(node.outputs['Color'],tree.nodes.get('Principled BSDF').inputs['Base Color'])
        if self.bones:
            groups=[obj.vertex_groups.new(name=b[0]) for b in self.bones]
            for i,v in enumerate(mesh.vertices):
                for j,w in (weight(game(v.co)) if weight else [(0,1.)]):
                    if w>0:groups[j].add([i],float(w),'REPLACE')
            obj.parent=self.armature
            obj.modifiers.new("Swim rig",'ARMATURE').object=self.armature
        if uv:
            coords=mesh.uv_layers.new(name="Print")
            for poly in mesh.polygons:
                ids=list(poly.loop_indices)
                values=[uv(game(mesh.vertices[mesh.loops[i].vertex_index].co)) for i in ids]
                seam=max(p[0] for p in values)-min(p[0] for p in values)>.5
                for i,(u,v) in zip(ids,values):
                    coords.data[i].uv=(u+1 if seam and u<.5 else u,v)
        self.parts.append((obj,paint,slot))
    def loft(self,name,rings,color,slot,loop=False,**data):
        n=len(rings[0])
        faces=[]
        for j in range(len(rings) if loop else len(rings)-1):
            a,b=j*n,(j+1)%len(rings)*n
            for i in range(n):
                k=(i+1)%n
                faces.append([a+i,a+k,b+k,b+i])
        if not loop:
            faces.extend([list(reversed(range(n))),list(range(n*(len(rings)-1),n*len(rings)))])
        self.add(name,[p for row in rings for p in row],faces,color,slot,**data)
    def oval(self,name,center,size,color,slot,n=None,**data):
        n=n or [8,14,24][self.lod]
        x,y,z=size
        p=Vector(center)
        self.loft(name,[ring(p+Vector((0,y*sin(a),0)),(x*cos(a),0,0),(0,0,z*cos(a)),n)
                        for a in np.linspace(-1.55,1.55,n//2+1)],color,slot,**data)
    def tube(self,name,path,radius,color,slot,loop=False,n=None,ref=(0,0,1),**data):
        pts=list(map(Vector,path))
        rows=[]
        n=n or [5,8,12][self.lod]
        for i,p in enumerate(pts):
            v=pts[(i+1)%len(pts) if loop else min(len(pts)-1,i+1)]-pts[i-1 if i or loop else 0]
            a,b=normal_frame(v,Vector(ref))
            r=radius if isinstance(radius,(int,float)) else radius[i]
            rows.append(ring(p,a*r,b*r,n))
        self.loft(name,rows,color,slot,loop=loop,**data)
    def export(self):
        if self.lod==2:
            bpy.context.preferences.filepaths.save_version=0
            bpy.ops.wm.save_as_mainfile(filepath=str(source/(self.name+'.blend')),compress=True)
            (out/(self.name+'.json')).write_text(json.dumps(self.bones))
        data=array('f')
        for ob,paint,slot in self.parts:
            mesh=ob.data
            mesh.calc_loop_triangles()
            normals=mesh.corner_normals
            coords=mesh.uv_layers.active
            for tri in mesh.loop_triangles:
                # Blender is CCW. Godot's front faces use the reverse winding.
                for k in reversed(tri.loops):
                    idx=mesh.loops[k].vertex_index
                    v=mesh.vertices[idx]
                    xyz=game(v.co)
                    normal=game(normals[k].vector)
                    uv=tuple(coords.data[k].uv) if coords else (0.,0.)
                    weights=[(g.group,g.weight) for g in v.groups] if self.bones else [(0,1.)]
                    assert 0<len(weights)<=4 and abs(sum(x[1] for x in weights)-1)<.001
                    weights.extend([(0,0.)]*(4-len(weights)))
                    data.extend((*xyz,*normal,*paint[idx],slot,*uv,*(x[0] for x in weights),*(x[1] for x in weights)))
        with (out/(self.name+str(self.lod)+'.tri')).open('wb') as fd:data.tofile(fd)
        print(self.name,self.lod,len(data)//60,'triangles',flush=True)
