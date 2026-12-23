"""Five upper window systems sharing the Gas City rough openings.
Coordinates are metres from the masonry plane, Z facing the street.
"""
from pathlib import Path
import sys
from math import sin,cos,pi,tau,sqrt
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

root=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(root/'docs/detail'))
import parts as kit
from parts import begin,box,solid,bmesh,np
out=kit.out=root/'.build-tools/overnight/casements'
out.mkdir(parents=True,exist_ok=True)
STONE='cfbfa5'
LIGHT='e1d5bd'
SHALE='887f74'
LIME='c9b8a1'
GRANITE='777d7c'
CONCRETE='a3a09a'
GASKET='232227'
JOINT='2c2624'
BRONZE='96704b'
TRIM='b69969'
PATINA='385859'
TEAL='244548'
IRON='363637'
STEEL='45474a'
CREAM='dbd7c6'
COPPER='7d613d'
ZINC='717878'
SHUTTER='344b46'
TIMBER='503429'
BRICK='985339'
COAL='343434'
# 0 limestone, 1 painted metal, 2 anodised metal, 3 bronze, 4 wood, 5 seal.
finishes=({STONE,LIGHT,SHALE,LIME,GRANITE,CONCRETE,BRICK},
          {PATINA,TEAL,IRON,STEEL,CREAM},{ZINC,COAL},{BRONZE,TRIM,COPPER},
          {SHUTTER,TIMBER},{GASKET,JOINT})
names=['Brownstone','Mansard','Seaside','Factory','Civic']

def extrusion(x,y,half,section,dye,vertical=False):
    # Recesses, drip grooves and rolled edges use one continuous extrusion.
    verts=[]
    for sign in (-1,1):
        for v,z in section:
            verts.append((x+v,y+half*sign,z) if vertical else (x+half*sign,y+v,z))
    n=len(section)
    ends=[tuple(reversed(range(n))),tuple(range(n,2*n))]
    sides=[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    solid(verts,ends+sides,dye)

def bar(x,y,length,width,z,depth,tint,vertical=False,bevel=.003):
    if detail<2 or not bevel:
        box((x,y,z-depth*.5),(width,length,depth) if vertical else (length,width,depth),tint)
        return
    w=width*.5
    t=min(w*.56,bevel)
    extrusion(x,y,length*.5,[(-w,z-depth),(-w,z-t),(-w+t,z),(w-t,z),(w,z-t),(w,z-depth)],tint,vertical)

def arch():
    # Tapered voussoirs with a projecting key about a 2.98 m radius.
    n=9
    for i in range(n):
        key=i==4
        th=(i-4)*.0748
        d=.0363
        end=2.9+(.163 if key else .109)
        inner=2.894 if key else 2.911
        p=[(sin(t)*r,-2.286+cos(t)*r,z) for z in (.013,.207 if key else .169)
            for t,r in ((th-d,inner),(th+d,inner),(th+d,end),(th-d,end))]
        solid(p,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],
            LIGHT if key else STONE if i%3 else LIME,.004 if detail==2 else 0.)
        if key and detail==2:
            box((0,.688,.212),(.133,.076,.031),STONE,.007)
    if detail==2:
        for side in (-1,1):
            bar(.851*side,.528,.231,.05,.196,.187,STONE)

def shutter(x,side):
    box((x,0,.081),(.289,1.178,.116),TEAL)
    if detail==0:return
    for s in (-1,1):
        bar(x+s*.126,0,1.164,.038,.163,.051,SHUTTER,True)
    for h in (-.551,0,.551):
        bar(x,h,.244,.054,.164,.042,SHUTTER)
    for h in (-.384,.384):
        bar(x-side*.14,h,.092,.034,.178,.027,IRON)
    if detail==2:
        for i in range(-8,9):
            if i==0:continue
            extrusion(x,i*.0603,.109,[(-.028,.141),(-.027,.164),(.026,.147),(.028,.137)],SHUTTER)
        for s in (-1,1):
            for u in (-1,1):
                box((x+u*.116,s*.381,.176),(.041,.041,.023),BRONZE,.0,pi/4)

def stone_sill(width,hue,cap):
    if detail==0:
        box((0,-.599,.116),(width,.128,.365),hue)
        return
    # Flared nose, water stop, sloping weathering, underside drip.
    section=[(-.684,.007),(-.684,.184),(-.664,.204),(-.664,.259),(-.642,.259),
             (-.642,.273),(-.661,.273),(-.661,.295),(-.645,.318),
             (-.571,.318),(-.562,.302),(-.539,.114),(-.538,.006)]
    extrusion(0,0,width*.5,section,hue)
    if detail==2:
        bar(0,-.576,width+.009,.018,.322,.039,cap)
        for s in (-1,1):
            extrusion((width*.5-.212)*s,-.675,.068,[(-.089,.005),(-.089,.085),(-.073,.11),(-.021,.18),(.027,.194),(.027,.01)],hue)
            bar((width*.5-.212)*s,-.692,.155,.036,.196,.132,cap)

def bronze_jamb(x,side):
    # Shadow gap against the granite pilaster, hollow pressed channel.
    bar(x,0,1.184,.091,.143,.141,COAL,True,.006)
    if detail>0:
        bar(x+.027*side,0,1.174,.022,.165,.042,BRONZE,True)
        bar(x-.036*side,0,1.169,.017,.158,.042,ZINC,True)
        if detail==2:
            bar(x+.106*side,0,1.36,.049,.112,.111,GRANITE,True)
            for y in (-.548,.548):
                bar(x+.107*side,y,.065,.064,.117,.031,BRONZE)

def casement(style):
    old=style in (0,1)
    office=style==4
    mill=style==3
    resort=style==2
    clear=2.01 if office else 1.60
    sash=(CREAM,CREAM,PATINA,STEEL,COAL)[style]
    outer=(STONE,STONE,PATINA,IRON,GRANITE)[style]
    for s in (-1,1):
        x=s*(clear*.5+.044)
        if office:bronze_jamb(x,s)
        else:
            bar(x,.0,1.205,.114,.163,.158,outer,True,.01)
            if detail:
                bar(x-s*.051,0,1.112,.028,.177,.049,sash,True)
                if detail==2:bar(x+s*.037,0,1.085,.024,.172,.027,LIGHT if old else STEEL,True)
        if style==1:shutter(1.078*s,s)
        if mill or office:
            bar(clear*s*.25,0,1.094,.033 if mill else .049,.156,.065,sash,True,.006)
            if detail==2:bar(clear*s*.25,0,1.084,.011,.16,.025,ZINC if mill else COPPER,True)
        if detail==2:
            bar((clear*.5-.028)*s,0,1.079,.018,.115,.024,GASKET,True)
            for h in (-.523,.524):
                bar(s*clear*.251,h,clear*.506,.018,.112,.019,GASKET)
    bar(0,0,1.089,.079,.152,.061,sash,True,.006)
    transom=.209 if mill else .244 if resort else .191 if office else .041
    bar(0,transom,clear,.053 if not mill else .041,.159,.071,sash)
    if mill:bar(0,-.164,clear,.039,.159,.067,sash)
    if detail:
        bar(0,-.521,clear+.022,.043,.158,.052,sash)
        bar(0,.529,clear+.022,.046,.16,.059,sash)
        if detail==2:
            bar(0,transom-.028,clear,.014,.138,.042,GASKET)
            bar(0,.0,1.077,.019,.167,.033,BRONZE if office else sash,True)
    if old:
        stone_sill(1.966,STONE,LIGHT)
        bar(0,.584,1.932,.096,.181,.182,LIME)
        if style==0:
            if detail:arch()
        elif detail:
            extrusion(0,.631,.997,[(0,.01),(.0,.172),(.041,.214),(.057,.249),(.081,.249),(.094,.225),(.094,.006)],LIGHT)
    elif office:
        stone_sill(2.252,GRANITE,ZINC)
        bar(0,.61,2.286,.146,.153,.17,GRANITE)
        if detail:
            bar(0,.544,2.158,.017,.165,.054,BRONZE)
            bar(0,.678,2.285,.026,.171,.072,ZINC)
            if detail==2:
                for i in range(7):
                    bar((i-3)*.281,.612,.237,.035,.161,.032,COAL)
                    bar((i-3)*.281,.61,.185,.012,.17,.029,BRONZE)
    elif mill:
        stone_sill(1.988,CONCRETE,GRANITE)
        bar(0,.602,1.981,.147,.159,.157,CONCRETE)
        if detail:
            bar(0,.657,2.01,.048,.191,.075,ZINC)
            if detail==2:
                for s in (-1,1):
                    bar(s*.4,-.102,.127,.047,.184,.053,IRON,True)
                    bar(s*.439,-.091,.118,.019,.2,.027,BRONZE)
    else:
        stone_sill(1.966,CONCRETE,CREAM)
        bar(0,.587,1.839,.109,.191,.186,CREAM)
        if detail:
            extrusion(0,.64,.991,[(0.,.01),(-.032,.165),(-.032,.239),(.018,.276),(.041,.251),(.04,.007)],PATINA)
            if detail==2:
                for s in (-1,1):
                    for h in (-.318,-.106,.106):
                        bar(s*.779,h,.041,.083,.196,.066,BRONZE,True)

def bake(name,offset):
    # Store an occlusion estimate alongside the finish index. Only raycast
    # the nearby mesh. The farthest stage keeps the broad reveals.
    bmesh.ops.recalc_face_normals(kit.mesh,faces=list(kit.mesh.faces))
    kit.mesh.normal_update()
    tree=BVHTree.FromBMesh(kit.mesh)
    obj=kit.export(name,offset)
    geometry=obj.data
    cache={}
    def ao(p,n):
        if detail==0:return .88 if n.z>-.5 else .736
        t=n.orthogonal().normalized()
        b=n.cross(t)
        occ=0.
        q=p+.0006*n
        for i in range(16):
            u=(i+.5)/16.
            a=i*2.3999632
            d=n*sqrt(1.-u)+(t*cos(a)+b*sin(a))*sqrt(u)
            hit=tree.ray_cast(q,d,.153)
            if hit[0] is not None:occ+=max(0.,1.-hit[3]/.153)
        return (1.-occ*.043)*(.78 if n.z<-.45 else .922 if abs(n.z)>.53 else 1.)
    data=[]
    for tri in geometry.loop_triangles:
        pigment=list(kit.colors)[tri.material_index]
        finish=next(k for k,group in enumerate(finishes) if pigment in group)
        for loop in reversed(tri.loops[:]):
            vert=geometry.loops[loop].vertex_index
            p=geometry.vertices[vert].co
            n=geometry.corner_normals[loop].vector
            key=(vert,tuple(n))
            if key not in cache:cache[key]=ao(p,n)
            data.append((p.x,p.z,-p.y,n.x,n.z,-n.y,*kit.rgb(pigment),finish,cache[key]))
    array=np.array(data,dtype='<f4')
    assert np.isfinite(array).all() and array[:,10].min()>.18
    array.tofile(out/(name+'.frame'))
    obj.hide_render=detail!=2
    obj.hide_set(detail!=2)
    obj['range']=['distant','street','near'][detail]

if __name__=='__main__':
    for detail in range(3):
        for i,label in enumerate(names):
            begin()
            casement(i)
            bake(label+str(detail),((i-2)*2.752,0.,1.743))
    for color,m in kit.colors.items():
        if color in finishes[2] or color in finishes[3]:
            m.metallic=.746
            m.roughness=.319
        elif color in finishes[0]:
            m.roughness=.721
    bpy.ops.wm.save_as_mainfile(filepath=str(out/'Casements.blend'),compress=True)
    print('PASS casements')
