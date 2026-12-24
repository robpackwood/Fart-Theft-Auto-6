"""Rear view assembly and die cut Gas City air freshener, metres, Y up.

The mirror centre is the origin. The paper and its cord share a hinge
under the shell. Keep the stamped graphics on both sides of the card.
"""
from math import sin,cos,tau
import bean
from bean import bpy,Vector,begin,finish,box,beam,lathe,kit
from motor_body import band,INK,SEAL,STEEL,SILVER
from parts import solid,v3,tint

ROOT = bean.root
BRASS='c6a467'
PULP='e5dbb8'
PRINT='124239'
GREEN='326455'
SHADOW='0d2c29'
LETTER='fff3c7'
PIVOT=-.037


def prism(p,z,w,colour):
    n=len(p)
    v=[(x,y,z+d) for d in (-w*.5,w*.5) for x,y in p]
    faces=[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]
    for i in range(n):
        j=(i+1)%n
        faces.append((i,i+n,j+n,j))
    solid(v,faces,colour)


def lettering(text,size,y,z,front,colour):
    # Blender's bundled outline font. Apply a very small shear before
    # tessellating into the shared print surface. No runtime text labels.
    font=bpy.data.curves.new(text,'FONT')
    font.body=text
    font.align_x='CENTER'
    font.align_y='CENTER'
    font.size=size
    font.space_character=1.08
    font.resolution_u=2
    font.shear=.076
    obj=bpy.data.objects.new('Print',font)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.update()
    mesh=obj.to_mesh()
    pts=[v3((p.co.x*front,p.co.y+y,z*front)) for p in mesh.vertices]
    for poly in mesh.polygons:
        f=kit.mesh.faces.new([pts[i] for i in poly.vertices])
        f.material_index=tint(colour)
        bean.normals[f]=Vector((0,-front,0))
    obj.to_mesh_clear()
    bpy.data.objects.remove(obj,do_unlink=True)
    bpy.data.curves.remove(font)


def casing():
    begin()
    box((0,0,0),(.277,.081,.032),SEAL,.015,segments=4)
    box((0,.001,.013),(.271,.075,.013),INK,.006,segments=3)
    box((0,.001,.018),(.262,.069,.007),STEEL,.003,segments=2)
    box((0,.001,.020),(.259,.066,.005),SEAL,.002)
    # Mount, pivot, cable shroud and a mechanical day/night lever.
    beam((0,.019,-.016),(0,.065,-.011),.01,.01,INK)
    beam((0,.065,-.011),(0,.085,.067),.013,.012,INK)
    box((0,.065,-.011),(.036,.033,.032),SEAL,.007)
    box((0,.083,.069),(.072,.027,.067),SEAL,.011,segments=2)
    lathe([(-.021,0,INK),(-.018,.014,INK),(.019,.014,STEEL),(.021,0,INK)],12,(0,.024,-.015))
    box((.028,-.045,-.001),(.044,.019,.024),INK,.005,segments=2)
    box((.028,-.047,.010),(.044,.008,.006),STEEL,.002)
    for i in range(5):
        box((.016+i*.006,-.048,.013),(.001,.005,.0005),INK)
    for s in (-1,1):
        for i in range(4):
            x=s*(.093-i*.0064)
            box((x,0,-.016),(.0025,.022,.0015),'090b0f',.0005)
    box((-.085,-.034,.014),(.008,.005,.009),'59967a',.002)
    finish('MirrorHead')
    begin()
    box((0.,0.,0.),(.277,.081,.032),INK,.012)
    box((0.,.001,.016),(.254,.063,.01),'608098')
    beam((0,.019,-.016),(0,.065,-.011),.01,.01,INK)
    beam((0,.065,-.011),(0,.085,.067),.013,.012,INK)
    finish('MirrorFar',True)


def glass():
    begin()
    # A shallow convex face. The silvering sits 1 mm above the gasket
    # on both the standard traffic mirror and the adjustable frame.
    for j in range(6):
        row=[]
        for k in (j,j+1):
            y=(k/6.-.5)*.060
            points=[]
            for i in range(17):
                x=(i/16.-.5)*(.251-.008*(abs(y)/.03)**5)
                z=.026-.0025*(x/.126)**2-.00022*(y/.03)**2
                points.append((x,.001+y,z))
            row.append(points)
        bean.sheet(row,(0,0,1),'889cac')
    return finish('Silvering')


def cord(low):
    begin()
    for side in [-1,1]:
        points=[(side*.004,PIVOT+.003,-.001),
                (side*.0045,-.046,.0015),(side*.0021,-.063,.0012),
                (side*.0013,-.074,.0006),(side*.00057,-.078,.001)]
        band(points,.00046,'af9a79',4 if low else 6)
        if not low:
            # Two contrasting threads around the elastic loop.
            path=[]
            for i in range(29):
                phase=tau*i*.285
                k=i/28.
                path.append((side*(.0046-.00294*k)+.00033*sin(phase),
                             -.046-.027*k,.0015-.0009*k+.00033*cos(phase)))
            band(path,.000202,PULP,4)
    if not low:
        box((0,-.043,.0008),(.012,.004,.004),INK,.001)
        box((0,-.045,.001),(.009,.001,.003),STEEL)
        band([(.0006,-.077,.001),(.0012,-.076,.0022),(.0003,-.075,.0024),
              (-.001,-.076,.0018),(-.0006,-.077,.001)],.00059,PULP,5)
    return finish('CordFar' if low else 'Cord',low)


def tag(low):
    begin()
    # A punched top, staggered branch tips and square perfume tab.
    right=[(1.68,0),(3,1.9),(3,5),(8,12),(7,12.5),(9.7,16.1),
           (5.6,15.5),(13.1,23.1),(9.8,22.6),(16.3,30.2),(11.,29.6),
           (19.6,39.1),(14.,38.8),(22.1,48.2),(15.1,47.7),(24.6,56.8),
           (14.,56.),(14.,62.),(6.,62.),(6.,66.),(4.,67.)]
    if low:right=[(1.7,0),(10,16),(6,15.5),(16,30),(11,29.6),(22,48),(15,47.7),(25,57),(14,56),(14,62),(6,62),(6,67)]
    profile=right+[(-x,y) for x,y in right[::-1]]
    def shape(f):
        return [(x*.001*f,-.107+(.034-y*.001)*f) for x,y in profile]
    prism(shape(1.),0.,.00156,'bda775' if not low else PRINT)
    if not low:
        for s in (-1,1):
            prism(shape(.989),s*.000791,.00003,PULP)
            prism(shape(.964),s*.000822,.000024,PRINT)
            # Offset spot colours disappear into the green at a distance.
            for k,(h,r) in enumerate(((16,6.5),(23,9.),(30,11.9),(39,14.),(48,16.4))):
                y=-.073-h*.001
                x=r*.001
                prism([(-x,y),(-.0006,y+.0075),(.0001,y+.0031),(x,y),
                       (0.,y+.0013)],s*.000861,.00002,GREEN if k%2==0 else SHADOW)
            box((0,-.1197,s*.000914),(.029,.0092,.000036),PULP)
            box((0,-.1197,s*.000952),(.028,.0083,.000026),SHADOW)
            lettering('GAS CITY',.00556,-.1197,.000984,s,LETTER)
            lettering('ALPINE',.00456,-.1307,.000984,s,PULP)
        lathe([(-.00121,.0007,BRASS),(-.00121,.00158,BRASS),(-.00079,.00149,BRASS),
               (.00079,.00149,STEEL),(.00121,.00158,BRASS),(.00121,.0007,BRASS)],
              12,(0.,-.077,0.),'z')
        lathe([(-.00122,0.,INK),(-.00122,.00074,INK),(.00122,.00074,INK),(.00122,0.,INK)],
              10,(0.,-.077,0.),'z')
    return finish('AlpineFar' if low else 'Alpine',low)


if __name__=='__main__':
    bean.out=ROOT/'.build-tools/graphics/rearview'
    bean.out.mkdir(parents=True,exist_ok=True)
    casing()
    glass()
    for far in [False,True]:
        cord(far)
        tag(far)
    for key,mat in kit.colors.items():
        if key in (BRASS,STEEL,SILVER,'889cac'):
            mat.metallic=.864
            mat.roughness=.125 if key=='889cac' else .37
        else:
            mat.roughness=.71
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'docs/graphics/sources/Rearview.blend'),compress=True)
