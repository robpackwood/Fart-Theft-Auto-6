"""Original Gas City props. Woven grip at the origin, Y up, front +Z."""
from sculpt import *
from math import atan2
PLUM='522454'
VIOLET='8d3988'
ORCHID='ad49a4'
SUN='ffb928'
HONEY='e3941d'
DARK='241d2b'
GRAPHITE='302c36'
INK='1b2539'
CREAM='fff0c8'
GOLD='d89039'
SILVER='bcc4c5'
ALLOY='89969e'
RUBY='b11d2e'
RED='db3230'

class Prop(Workshop):
    def lathe(self,name,profile,c,slot,p=(0,0,0),axis=(0,1,0),sides=None,**params):
        axis=Vector(axis).normalized()
        right,fwd=normal_frame(axis,Vector((0,0,1)))
        rings=[ring(Vector(p)+axis*t,right*r,fwd*r,sides or [20,44,84][self.lod]) for t,r in profile]
        self.loft(name,rings,c,slot,**params)
    def slab(self,name,sections,c,slot,side=1,y=0.,axis='z',x=0.):
        # Stepped rounded rectangles. Each station is a complete profile.
        rows=[]
        for depth,width,height,r in sections:
            row=[]
            for i in range(4):
                cx=(width/2-r)*(1 if i==0 or i==3 else -1)
                cy=(height/2-r)*(1 if i<2 else -1)
                for a in np.linspace(i*pi/2,(i+1)*pi/2,[2,4,7][self.lod]):
                    u,v=cx+r*cos(a),cy+r*sin(a)
                    row.append((u+x,v+y,depth*side) if axis=='z' else (u+x,depth,v))
            rows.append(row)
        self.loft(name,rows,c,slot)
    def stamp(self,text,center,width,height,thick,c,side=1,curve=0,slot=7,bold=.025):
        # Bevel the built-in Blender type. Condense it onto the original
        # mould or wrap the individual triangles around a can.
        font=bpy.data.curves.new('Stamp',type='FONT')
        font.body=text
        font.space_character=1.115
        font.align_x='CENTER';font.align_y='CENTER'
        font.resolution_u=[2,4,7][self.lod]
        font.offset=bold
        font.extrude=.01
        font.bevel_depth=.004 if self.lod else 0.
        font.bevel_resolution=0
        obj=bpy.data.objects.new('Stamp',font)
        bpy.context.collection.objects.link(obj)
        bpy.context.view_layer.update()
        mesh=bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        points=np.array([tuple(v.co) for v in mesh.vertices])
        pts=(points-points.min(axis=0))/np.ptp(points,axis=0)-.5
        world=[]
        for u,v,d in pts:
            x,y,z=u*width+center[0],v*height+center[1],d*thick+center[2]
            if curve: x,z=z*sin(x/curve),z*cos(x/curve)
            world.append((side*x,y,side*z))
        self.add('Stamp '+text,world,[list(f.vertices) for f in mesh.polygons],c,slot,flat=True)
        bpy.data.objects.remove(obj,do_unlink=True)
        bpy.data.meshes.remove(mesh)
        bpy.data.curves.remove(font)
    def bead(self,name,origin,r,wire,c,slot,scale=1.):
        path=ring(origin,(r,0,0),(0,0,r*scale),[18,36,72][self.lod])
        self.tube(name,path,wire,c,slot,loop=True,ref=(0,1,0),n=[5,7,10][self.lod])

def jug(lod):
    w=Prop('Fuel',lod)
    w.slab('Blow moulded HDPE',[
        (-.516,.368,.182,.039),(-.51,.402,.201,.043),(-.494,.436,.221,.051),
        (-.471,.444,.226,.053),(-.437,.439,.221,.051),(-.204,.437,.218,.054),
        (-.164,.428,.218,.051),(-.132,.405,.209,.048),(-.112,.351,.184,.046),
        (-.103,.258,.147,.043),(-.101,.199,.111,.035)],VIOLET,4,axis='y')
    # Deep raised lip enclosing a recessed navy face, with a safety keyline.
    for s in [-1,1]:
        def panel(name,z,width,height,r,c,slot=4,y=-.315):
            w.slab(name,[(z-.005,width,height,r),(z,width,height,r),
                        (z+.002,width-.006,height-.006,r-.003)],c,slot,s,y)
        panel('Recess shoulder',.112,.358,.206,.039,PLUM)
        panel('Safety keyline',.115,.329,.167,.029,SUN)
        panel('Recess insert',.118,.317,.154,.025,INK)
        w.stamp('GAS',(0,-.314,.122),.255,.096,.007,SUN,s,bold=.032)
        for y,sign in [(-.155,-1),(-.475,1)]:
            path=[(x,y+sign*d,.108*s) for x,d in [(-.167,.041),(-.14,.01),(-.111,.005),(.111,.005),(.14,.01),(.167,.041)]]
            w.tube('Compression rib',path,.0088,ORCHID,4)
        if lod:
            for x in (-1,1):
                for y in (-.182,-.449):
                    path=[(x*.116,y,s*.107),(x*.155,y+(1 if y>-.3 else -1)*.005,s*.108)]
                    w.tube('Mould return',path,.0045,PLUM,4)
            w.stamp('5 L    /    EMPTY',(0,-.451,.111),.182,.021,.0029,CREAM,s,bold=.011)
        if lod==2:
            w.stamp('GAS CITY  +  FILM CO.',(0,-.184,.111),.226,.016,.0025,CREAM,s,bold=.009)
            for k in range(12):
                p=(.216*s,-.232-.016*k,0)
                w.tube('Sight gauge',[(p[0],p[1],-.023),(p[0],p[1],.025 if k%3==0 else .006)],.0024,PLUM,4,n=6)
    w.slab('Standing seam',[(-.506,.412,.216,.04),(-.497,.441,.225,.045),(-.487,.448,.231,.05),
                            (-.478,.447,.231,.05),(-.474,.442,.223,.047)],PLUM,4,axis='y')
    # Actual opening at the top. Both pillars blend into a swept grip.
    grip=[(-.105,-.134,0),(-.094,-.081,0),(-.083,-.041,0),(-.07,-.013,0),
          (-.05,0.,0),(.054,0.,0),(.079,-.004,0),(.094,-.022,0),(.116,-.073,0),(.13,-.137,0)]
    w.tube('Carry loop',samples(grip,1+lod),.019,PLUM,4,n=[10,18,24][lod])
    w.lathe('Rubber grip',[(-.067,.017),(-.064,.021),(-.06,.022),(.06,.022),(.064,.021),(.067,.017)],GRAPHITE,5,axis=(1,0,0))
    if lod:
        for x in np.linspace(-.058,.058,13):
            w.lathe('Grip texture',[(-.0018,.0215),(0,.0235),(.0018,.0215)],DARK,5,(x,0,0),(1,0,0),18)
    # Angled threaded filler neck, tamper ring, scalloped cap and closed nozzle.
    p=Vector((-.155,-.147,0))
    axis=Vector((-.359,.934,0)).normalized()
    def sleeve(name,profile,c,slot=4):
        w.lathe(name,profile,c,slot,p,axis,[16,32,48][lod])
    sleeve('Neck',[(0,.057),(.041,.056),(.079,.044),(.094,.044)],PLUM)
    sleeve('Seal',[(.043,.051),(.047,.055),(.052,.055),(.054,.049)],DARK,5)
    if lod:
        a,b=normal_frame(axis,Vector((0,0,1)))
        thread=[p+axis*(.05+.02*t/(4*pi))+.048*(a*cos(t)+b*sin(t)) for t in np.linspace(0,4*pi,60)]
        w.tube('Thread',thread,.0029,ORCHID,4,ref=axis,n=6)
    sleeve('Knurled cap',[(.067,.049),(.071,.056),(.097,.056),(.102,.051),(.104,.023)],SUN)
    sleeve('Top collar',[(.102,.03),(.106,.029),(.108,.023)],HONEY)
    if lod:
        for offset in ring(p,(.052,.020,0),(0,0,.056),24):
            w.tube('Cap flute',[offset+axis*.072,offset+axis*.097],.0035,HONEY,4,n=6)
    sleeve('Nozzle',[(.103,.023),(.112,.023),(.154,.016),(.169,.015)],DARK,5)
    for t in range(4 if lod else 1):
        u=.115+t*.008
        sleeve('Nozzle bellows',[(u,.019),(u+.003,.023),(u+.008,.018)],GRAPHITE,5)
    sleeve('Stopper',[(.154,.017),(.157,.02),(.177,.02),(.181,.016)],SUN)
    w.export()


if __name__=="__main__":
    for lod in range(3):jug(lod)
