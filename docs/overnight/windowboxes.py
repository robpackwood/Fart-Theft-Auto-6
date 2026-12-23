"""Street-facing pelargoniums, trailing ivy and cast window boxes.
Build all three sight distances from the same rooted planting plan.
"""
from math import sin,cos,tau,pi,sqrt
from pathlib import Path
import random,sys
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

root=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(root/'docs/detail'))
import parts as kit
from parts import begin,box,solid,lathe,bmesh,np
out=kit.out=root/'.build-tools/overnight/windowboxes'
out.mkdir(parents=True,exist_ok=True)
V=Vector
UP=V((0,1,0))
FRONT=V((0,0,1))
CLAY='a35b41'
RIDGE='ba7453'
GROOVE='6c3727'
CHALK='ceae83'
STEEL='374240'
RIVET='b98d56'
EARTH='43372c'
STEM='507038'
HEART='ffc068'
foliage=['3c622e','4e763e','658337','477034','688c4a','37623a','2d512e','6e9141']
varieties=[('Coral',2.08,['db473b','f26654','ca2834','ee5042','e0323f']),
           ('Rose',1.41,['b02452','d42c60','ed7490','cb3451','e3577e']),
           ('Ivory',1.77,['efe1bf','e6bd95','f5e6c4','ec9875','ecbd87'])]
finish={CLAY:0,RIDGE:0,GROOVE:0,CHALK:0,STEEL:1,RIVET:1,EARTH:2,STEM:3,HEART:6}
finish.update({c:4 for c in foliage})
for _,_,pigments in varieties:finish.update({c:5 for c in pigments})

def ceramic(span):
    # Watertight stepped extrusion with a tapered base and rolled top.
    w=span*.5
    section=[(.00,-.062,.137),(.214,.009,.184),(.254,.014,.193),(.266,.016,.181)]
    if lod:
        section=[(.0,-.062,.14),(.014,-.058,.146),(.029,-.058,.146),(.031,-.05,.15),
                 (.186,-.012,.175),(.194,-.012,.176),(.207,.007,.189),
                 (.248,.012,.191),(.263,.008,.187),(.267,-.018,.165),
                 (.25,-.024,.158),(.215,-.026,.154)]
    lip=[CLAY,CLAY,CLAY,RIDGE,CLAY,GROOVE,RIDGE,CLAY,RIDGE,RIDGE,GROOVE,GROOVE]
    rings=[]
    for h,d,z in section:
        corner=.028 if lod else 0
        around=[(w+d,z),(-w-d,z),(-w-d,-z),(w+d,-z)]
        if corner:
            around=[]
            for a,b in [(1,1),(-1,1),(-1,-1),(1,-1)]:
                pair=[((w+d-corner)*a,z*b),((w+d)*a,(z-corner)*b)]
                around.extend(pair if a*b<0 else reversed(pair))
        rings.append([kit.v3((x,h,y)) for x,y in around])
    for row,(a,b) in enumerate(zip(rings,rings[1:])):
        for j in range(len(a)):
            f=kit.mesh.faces.new([a[j-1],a[j],b[j],b[j-1]])
            f.material_index=kit.tint(lip[row+1] if lod else CLAY)
    for ring,col in [(rings[0],GROOVE),(rings[-1],EARTH)]:
        kit.mesh.faces.new(ring).material_index=kit.tint(col)
    if not lod:return
    for s in (-1,1):
        x=w*.674*s
        box((x,-.012,-.049),(.057,.028,.439),STEEL,.004 if lod==2 else 0.)
        box((x,.06,-.254),(.056,.235,.024),STEEL)
        if lod==2:
            box((x,.039,.163),(.056,.116,.018),STEEL,.004)
            lathe([(0,.0,''),(.0,.012,RIVET),(.006,.012,RIVET),(.01,.008,RIVET),(.011,0,RIVET)],8,(x,.057,.171),'z')
    if lod<2:return
    for sign in (-1,1):
        box((0,.226,sign*.19),(span-.052,.012,.005),CHALK)
    # Pressed flutes turn outward just under the belted lip.
    n=round(span/.099)
    for i in range(n):
        x=(i-(n-1)*.5)*(span-.214)/n
        ribs=[(x+u+(y-.1)*.014*x,y,z) for y,z in [(.051,.151),(.168,.171)]
              for u,z in [(-.014,z),(.0,z+.011),(.014,z)]]
        solid(ribs,[(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2),(0,2,5,3)],RIDGE)

def patch(rows,material,smooth=True):
    # Store local leaf/petal coordinates for midribs and veins in game.
    paint=kit.tint(material)
    last=None
    for points in rows:
        current=[(kit.v3(pos),uv) for pos,uv in points]
        if last:
            size=max(len(last),len(current))-1
            for j in range(size):
                quad=[]
                for row,k in [(last,j),(last,j+1),(current,j+1),(current,j)]:
                    item=row[k] if len(row)>1 else row[0]
                    if item not in quad:quad.append(item)
                face=kit.mesh.faces.new([v for v,_ in quad])
                face.smooth=smooth
                face.material_index=paint
                for loop,(_,uv) in zip(face.loops,quad):loop[uv_layer].uv=uv
        last=current

def stalk(a,b,r):
    if not lod:return
    axis=(b-a).normalized()
    side=axis.orthogonal().normalized()*r
    fwd=axis.cross(side)
    if lod==1:
        patch([[(p+side,(0,t)),(p-side,(1,t))] for t,p in enumerate((a,b))],STEM)
        return
    rims=[[kit.v3(p+side*cos(i*tau/3)+fwd*sin(i*tau/3)) for i in range(3)] for p in (a,b)]
    for k in range(3):
        kit.mesh.faces.new([rims[0][k-1],rims[0][k],rims[1][k],rims[1][k-1]]).material_index=kit.tint(STEM)

def blade(origin,offset,width,green,tilt):
    axis=offset.normalized()
    wing=axis.cross(FRONT if abs(axis.y)>.75 else UP).normalized()
    rise=wing.cross(axis)
    if rise.z<0 and abs(rise.z)>.57:
        rise=-rise
        wing=-wing
    wing=wing*cos(tilt)+rise*sin(tilt)
    rise=wing.cross(axis)
    grid=[[(origin,(.5,0.))]]
    slices=[(.22,.91),(.439,1.),(.684,.689),(.803,.472)] if lod==2 else [(.39,1.)]
    for t,w in slices:
        q=origin+t*offset+rise*(sin(pi*t)*width*.367)
        grid.append([(q+wing*(w*width*s)+rise*(s*s*width*.222)+offset*.039*s,(.5+s*w*.5,t))
                    for s in ((-1,0,1) if lod==2 else (-1,1))])
    grid.append([(origin+offset,(.5,1.))])
    patch(grid,green)

def flower(center,normal,r,angle,pigment):
    a=normal.orthogonal().normalized()
    b=normal.cross(a)
    def ray(t):return a*cos(t)+b*sin(t)
    if lod<2:
        n=7 if lod==1 else 5
        petals=[kit.v3(center+ray(angle+j*tau/n)*r+normal*.007) for j in range(n)]
        hub=kit.v3(center)
        for i in range(n):
            kit.mesh.faces.new([hub,petals[i-1],petals[i]]).material_index=kit.tint(pigment)
        return
    for i in range(5):
        phi=angle+i*tau/5
        d=ray(phi)*r*(1+.09*cos(phi*3+angle))
        e=ray(phi+pi/2)*r
        cup=normal*(.32+.103*sin(2*phi))*r
        grid=[[(center,(.5,0.))]]
        for t,w,h in [(.62,.456,.52),(.912,.341,1.)]:
            grid.append([(center+d*(t+.096*s)+e*w*s+cup*(h+.21*s*s),(.5+s*w,t))
                           for s in (-1,0,1)])
        grid.append([(center+d*1.049+cup*.91,(.5,1.))])
        patch(grid,pigment)
    # Raised pollen disc.
    top=kit.v3(center+normal*(.289*r))
    ring=[kit.v3(center+normal*(.113*r)+ray(angle+tau*i/5)*(.192*r)) for i in range(5)]
    for i in range(5):kit.mesh.faces.new([top,ring[i-1],ring[i]]).material_index=kit.tint(HEART)

def cultivar(idx,span,blooms):
    # Consume the same random numbers regardless of mesh detail.
    rng=random.Random(63637+idx*439)
    uniform=rng.uniform
    n=round(span/.249)
    for i in range(n):
        x=((i+.5)/n-.5)*(span-.057)
        base=V((x,.212,uniform(-.063,.062)))
        crown=V((x+uniform(-.046,.046),uniform(.314,.398),uniform(-.039,.076)))
        stalk(base,crown,.005)
        for k in range(18):
            phi=tau*k/18+uniform(-.3,.3)
            direction=V((sin(phi),0,cos(phi)))
            age=k%3
            leafbase=base.lerp(crown,.51+.22*age)
            elbow=leafbase+direction*uniform(.032,.104)+UP*uniform(.014,.083)
            flight=direction*uniform(.085,.177)+UP*(uniform(-.109,.048)+age*.029)
            args=(elbow,flight,uniform(.046,.071),rng.choice(foliage),uniform(-.47,.47))
            if lod==2 or (lod==1 and k%3!=1) or (not lod and k%3==0):
                if lod==2:stalk(leafbase,elbow,.0027)
                blade(*args)
        # Pendulous runners with alternating heart-shaped blades.
        for j in range(2):
            a=V((x+.107*j-.043,uniform(.31,.343),.124))
            b=a+V((uniform(-.107,.115),uniform(-.008,.051),uniform(.106,.181)))
            c=b+V((uniform(-.104,.089),-uniform(.084,.312),uniform(.032,.118)))
            stalk(base,a,.004)
            stalk(a,b,.003)
            stalk(b,c,.003)
            for k in range(7):
                start=a.lerp(b,k*.45) if k<2 else b.lerp(c,(k-2)/5.)
                delta=V(((-1)**k*uniform(.055,.127),uniform(-.102,.011),uniform(.013,.086)))
                args=(start,delta,uniform(.042,.063),rng.choice(foliage),uniform(-.52,.69))
                if lod==2 or (lod==1 and k%2==0) or (not lod and k in (2,5)):blade(*args)
        for group in range(2):
            at=crown+V((uniform(-.041,.065)+(.041 if group else -.058),
                        uniform(.109,.198) if group==0 else uniform(.019,.122),
                        uniform(.117,.23) if group else uniform(-.049,.111)))
            stalk(crown,at,.004)
            palette=rng.choice(blooms)
            for k in range(7):
                a=2.39996*k+i+group
                normal=V((sin(a)*.81,cos(a)*.75+.27,uniform(.31,.811))).normalized() if k else FRONT
                center=at+normal*uniform(.038,.068)
                pigment=rng.choice(blooms) if k%3==2 else palette
                size=uniform(.03,.049)
                if lod==2 or (lod==1 and k<5) or (not lod and k==0):
                    if lod==2:stalk(at,center,.0025)
                    flower(center,normal,size*(1.67 if not lod else 1.151 if lod==1 else 1),a,pigment)

def bake(label,idx):
    # Trace proximity to the other leaves and underside of the rim in Blender.
    # Thin faces use a two-sided sky-facing normal to avoid dark inverted blades.
    bmesh.ops.recalc_face_normals(kit.mesh,faces=list(kit.mesh.faces))
    kit.mesh.normal_update()
    tree=BVHTree.FromBMesh(kit.mesh)
    obj=kit.export(label,(0.,0.,(2-idx)*.91))
    data=obj.data
    palette=list(kit.colors)
    cache={}
    def ambient(p,n,kind):
        if not lod:return .833
        if kind==2:return .635
        if kind==3:return .74
        if kind>=4:
            if n.z<0:n=-n
            n=(n+Vector((0,-.41,.68))).normalized()
        tangent=n.orthogonal().normalized()
        other=n.cross(tangent)
        occ=0.
        origin=p+n*.0012
        for i in range(8):
            theta=i*2.399963
            q=(i+.5)/8
            ray=n*sqrt(1.-q)+(tangent*cos(theta)+other*sin(theta))*sqrt(q)
            hit=tree.ray_cast(origin,ray,.183)
            if hit[0] is not None:occ+=max(0.,1.-hit[3]/.183)
        return max(.344,1.-occ*(.091 if kind>=4 else .106))
    points=[]
    for tri in data.loop_triangles:
        pigment=palette[tri.material_index]
        tint=kit.rgb(pigment)
        kind=finish[pigment]
        for k in reversed(tri.loops[:]):
            vert=data.loops[k].vertex_index
            p=data.vertices[vert].co
            n=data.corner_normals[k].vector
            uv=data.uv_layers.active.data[k].uv
            key=(vert,tuple(n))
            if key not in cache:cache[key]=ambient(p,n,kind)
            points.append((p.x,p.z,-p.y,n.x,n.z,-n.y,*tint,uv.x,uv.y,kind,cache[key]))
    raw=np.asarray(points,dtype='<f4')
    assert np.isfinite(raw).all()
    raw.tofile(out/(label+'.garden'))
    obj.hide_render=lod!=2
    obj.hide_set(lod!=2)
    obj['range']=['distant','street','near'][lod]
    obj['cultivar']=varieties[idx][0]

if __name__=='__main__':
    for lod in range(3):
        for idx,(label,span,blooms) in enumerate(varieties):
            begin()
            uv_layer=kit.mesh.loops.layers.uv.new("Petal coordinates")
            ceramic(span)
            cultivar(idx,span,blooms)
            bake(label+str(lod),idx)
    for pigment,mat in kit.colors.items():
        mat.metallic=.67 if finish[pigment]==1 else 0.
        mat.roughness=[.734,.342,.968,.645,.493,.724,.5][finish[pigment]]
    bpy.ops.wm.save_as_mainfile(filepath=str(out/'Window Boxes.blend'),compress=True)
    print('PASS window boxes')
