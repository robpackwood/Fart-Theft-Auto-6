"""Blender tooling for the North Pier municipal vehicle and mechanical fittings."""
from math import cos, sin
import bpy
import bmesh
from mathutils import Matrix, Vector
from fixtures import Fitting
from sculpt import bl, game, normal_frame, ring

# Blender finish numbers double as the runtime materials in motor_pool.gdshader.
COAT, DARK, BARE, RUBBER, BRASS, CHROME, PAPER, AMBER, RED, WHITE, FABRIC, LENS, GAUGE = range(1,14)
SEA, AQUA, SHADE, DEEP = '17796e', '298e7b', '1a504c', '162f32'
STRIPE, OCHRE, CREAM = 'ffba35', 'b76616', 'f7f0c9'
IRON, STEEL, RIM, GILT, GOLD = '485055', '788082', 'b3c2bf', 'd48b2f', 'ffcf6a'
SOOT, BLACK, TIRE, TREAD = '151c20', '0e1417', '2f3335', '3f3e39'
X, Y, Z = (1,0,0), (0,1,0), (0,0,1)


class Machine(Fitting):
    def finish(self, color, slot):
        mat = super().finish(color, slot)
        mat.metallic = {COAT:.33,DARK:.69,BARE:.81,BRASS:.82,CHROME:.83}.get(slot,0.)
        mat.roughness = {COAT:.32,DARK:.57,BARE:.48,BRASS:.19,CHROME:.224,RUBBER:.81}.get(slot,.47)
        return mat

    def move(self, start, xyz=(0,0,0), axis=Y, angle=0., pivot=(0,0,0)):
        # Bake the rigid placement into model coordinates, retaining separate
        # named Blender parts and the vertices' pigment layer.
        p = Vector(bl(pivot))
        rot = Matrix.Rotation(angle, 4, Vector(bl(axis)))
        mat = Matrix.Translation(Vector(bl(xyz))+p) @ rot @ Matrix.Translation(-p)
        for ob, _, _ in self.parts[start:]:
            ob.data.transform(mat)
            ob.data.update()

    def plate(self, name, pos, size, color, slot=COAT, radius=.0, rot=0., axis=Y, segments=1):
        """Bevel in physical space so even thin panels have a real edge glint."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm,size=1.)
        for v in bm.verts:
            v.co = (v.co.x*size[0], v.co.y*size[2], v.co.z*size[1])
        rad = min(radius, .47*min(size))
        if rad>0 and self.lod:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=rad, segments=segments if self.lod==2 else 1,
                            affect='EDGES', profile=.5, loop_slide=True, clamp_overlap=True)
        bm.verts.index_update()
        transform = Matrix.Translation(Vector(bl(pos))) @ Matrix.Rotation(rot, 4, Vector(bl(axis)))
        points = [game(transform @ v.co) for v in bm.verts]
        faces = [tuple(v.index for v in f.verts) for f in bm.faces]
        bm.free()
        self.add(name,points,faces,color,slot,flat=True)

    def stencil(self, word, center, width, height, color=CREAM, turn=0., curve=0., slot=PAPER, face='front'):
        first = len(self.parts)
        self.print_type(word,(0.,0.,0.),width,height,color,slot,face,curve)
        self.move(first,center,Y,turn)

    def rivet(self,p,r=.02,axis=Y,c=RIM,slot=BARE,cap=False):
        profile = [(0,r),(r*.55,r),(r*.68,r*.74)] if self.lod else [(0,r),(r*.6,r)]
        self.lathe('Socket',profile,c,slot,p,axis,sides=6,flat=True)
        if cap and self.lod==2:
            self.lathe('Hex recess',[(.65*r,.38*r),(.72*r,.32*r)],SOOT,DARK,p,axis,sides=6,flat=True)

    def bead(self,name,p,major,minor,c,slot,direction=Y,n=None,m=None):
        n = n or self.count(12,24,44)
        border = [(minor*sin(a),major+minor*cos(a)) for a in self.loop(m or self.count(4,6,9))]
        # Link the last ring to the first instead of overlapping end caps.
        y = Vector(direction).normalized()
        x,z = normal_frame(y,Vector(Z))
        rings = [ring(Vector(p)+y*v,x*r,z*r,n) for v,r in border]
        self.loft(name,rings,c,slot,loop=True)

    def pipe(self,name,guide,r,c=STEEL,slot=BARE,points=None,**kw):
        """Interpolate the control polygon with Catmull-Rom splines."""
        rows = list(map(Vector,guide))
        t = [rows[0],*rows,rows[-1]]
        line = []
        steps = points or self.count(1,3,6)
        for i in range(len(rows)-1):
            a,b,e,f = t[i:i+4]
            for k in range(steps):
                x = k/steps
                line.append(b+.5*x*((e-a)+x*(2*a-5*b+4*e-f+x*(3*(b-e)+f-a))))
        line.append(rows[-1])
        self.tube(name,line,r,c,slot,**kw)

    def flange(self,label,center,width,r,color,slot=BARE,ax=X,n=None):
        profile = [(-width*.5,r*.961),(-width*.41,r),(width*.41,r),(width*.5,r*.959)]
        if self.lod==0:profile=[(-width*.5,r),(width*.5,r)]
        self.lathe(label,profile,color,slot,center,ax,sides=n or self.count(10,18,28))

    def exports(self, distance=.126, amount=.42):
        # Baked contacts apply only inside each rigid component. Face details
        # that emit light or sit flush like vinyl lettering retain full colour.
        self.contact(distance, amount, skip=(PAPER, AMBER, WHITE, RED, GAUGE, LENS, FABRIC))
        self.export()
