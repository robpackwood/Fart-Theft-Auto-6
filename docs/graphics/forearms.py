"""Sample the player's Blender arm surface in the seated rig's bind pose.

The on-foot model already uses the realistic Human Base Meshes sculpt.
Keep the same shoulder proportions, elbow creases and asymmetric forearm
when transferring it to the steering wheel. The hand weld needs forty
vertices in a stable order, so resample on sections normal to the arm.
"""
from pathlib import Path
import sys
import json
import bpy
import numpy as np
from math import sin, cos, tau, exp
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'docs'/'performers'))
from bake import source, dress

OUT=ROOT/'.build-tools/graphics/forearms'
STATIONS=[98,108,115,124,134,144,158,169,174,181,187,194,203,
          216,230,241,250,258,266,272,278,284,289,294,300,307,315,
          324,337,348,360,372,387,401,414,428,442,455,469,482,491,498,505]
SEGMENTS=40


def sections(woman):
    v,f,_,_=dress(*source(woman),woman,True)
    tree=BVHTree.FromPolygons(v.tolist(),f.tolist(),all_triangles=True)
    x=153 if woman else 178
    result=[]
    for length in STATIONS:
        row=[]
        for j in range(SEGMENTS):
            t=tau*j/SEGMENTS
            ray=Vector((0,sin(t),cos(t)))
            samples=[]
            for s in (-1,1):
                start=Vector((s*(x+length),1318,0))
                r=tree.ray_cast(start,ray,101.)[3]
                if r is not None:samples.append(r)
            assert samples,(woman,length,j)
            row.append(np.mean(samples))
        result.append(row)
    samples=np.array(result)*.001
    # Preserve the ulnar ridge. Avoid bumps from duplicate subdivision
    # edges as the section crosses from the forearm into the hand chart.
    filtered=(np.roll(samples,1,axis=1)+np.roll(samples,-1,axis=1)+samples*2)*.25
    filtered[1:-1]=(filtered[2:]+2*filtered[1:-1]+filtered[:-2])*.25
    return filtered


SKIN, JERSEY, SLEEVE, BAND = 13,16,17,18


def ease(a,b,x):
    f=min(1.,max(0.,(x-a)/(b-a)))
    return f*f*(3.-2.*f)


def groove(distance,width):
    t=distance/width
    return exp(-t*t)-.54*exp(-(t+1.31)**2)


def frame(joints,length):
    shoulder,elbow,wrist=joints
    up=(elbow-shoulder).normalized()
    fore=(wrist-elbow).normalized()
    # A rounded bend keeps the olecranon at the outside of the elbow.
    # The inside uses a smaller radius and the two tangent zones blend.
    t=length-.282
    width=.072
    u=min(1.,max(0.,(t+width)/(2.*width)))
    direction=up.lerp(fore,u).normalized()
    p=elbow+up*min(0.,t)+fore*max(0.,t)
    p+=(fore-up)*max(0.,width-abs(t))**2/(4.*width)
    out=Vector((1,0,0)).project(direction)
    x=(Vector((1,0,0))-out).normalized()
    h=x.cross(direction).normalized()
    return p,x,h,direction


def skin(joints,side,female,surface):
    # Keep the anatomical section asymmetry. Under the turned sleeve,
    # taper to a smaller radius before the hidden end of the upper arm.
    rings=[]
    for i,mm in enumerate(STATIONS):
        if not female and mm<144:continue
        length=.001*mm
        p,x,h,_=frame(joints,length)
        roll=.31*ease(.29,.458,length)
        row=[]
        for j in range(SEGMENTS):
            t=tau*j/SEGMENTS
            theta=t+roll*side
            lateral=side*sin(theta)
            anterior=cos(theta)
            r=surface[i,(side*j)%SEGMENTS]
            target=.027 if female else .029
            r+=(target-r)*ease(.444,.528,length)*.67
            r*=1.-.32*ease(.135 if female else .184,.095 if female else .144,length)
            outer=1.-ease(-.85,.061,anterior)
            inner=ease(.01,.966,anterior)
            r+=.0066*outer*exp(-((length-.285)/.037)**2)
            r-=.0037*inner*groove(length-.278-.009*lateral,.009)
            r+=.0028*max(.0,lateral)*exp(-((length-.334)/.049)**2)
            r+=.0012*groove(length-.436+.015*lateral,.041)
            # A slight hollow at the elbow prevents the inner rings
            # from folding through each other in a bent-arm pose.
            r-=inner*ease(.074,.0,abs(length-.282))*.004
            pnt=p+(x*sin(theta)+h*anterior)*r
            ao=1.-.32*inner*ease(.069,.0,abs(length-.282))
            row.append((pnt,SKIN,length,side*sin(t),cos(t),ao))
        rings.append(row)
    return rings


def cuff(joints,side):
    # Carry the wrist up inside the jacket cuff to seal the opening.
    rings=[]
    for length,r in [(.452,.025),(.479,.031),(.491,.029),(.499,.028),(.505,.027)]:
        p,x,h,_=frame(joints,length)
        row=[]
        for j in range(SEGMENTS):
            t=tau*j/SEGMENTS
            u=sin(t)
            v=cos(t)
            ao=.62+.38*ease(.47,.505,length)
            row.append((p+(x*u+h*v)*r,SKIN,length,side*u,v,ao))
        rings.append(row)
    return rings


def fabric(joints,side,style):
    short=style!='jacket'
    female=style=='singer'
    n=48 if short else 28
    hem=.136 if female else .188 if short else .464
    # Truncated sleeve against a curved opening at the shoulder. The
    # cuff has an inner wall and a recessed double row of stitches.
    stations=[(-.072,.009),(-.067,.032),(-.061,.048),(-.048,.063),(-.024,.074),
              (0.,.081),(.022,.081),(.046,.079),(.063,.078),(.084,.077)]
    if not female:stations.extend([(.105,.075),(.128,.074)])
    if short:
        stations.extend([(hem-d,r) for d,r in [(.032,.072),(.022,.071),(.016,.07),
            (.012,.069),(.008,.071),(.003,.072),(.001,.071),(0.,.069),(.001,.062),
            (.007,.061),(.017,.054),(.026,.042),(.03,.021),(.032,.0002)]])
    else:
        stations.extend([(.163,.073),(.191,.07),(.216,.066),(.241,.064),(.257,.062),
                         (.269,.06),(.283,.059),(.295,.059),(.31,.062),(.331,.064),
                         (.355,.063),(.374,.06),(.392,.058),(.413,.054),(.429,.053),
                         (.438,.055),(.446,.05),(.456,.051),(.464,.042),(.466,.041),
                         (.47,.041),(.486,.038),(.492,.037),(.495,.034),(.496,.028),(.492,.022)])
    rings=[]
    for i,(length,radius) in enumerate(stations):
        p,x,h,d=frame(joints,length)
        scope=ease(-.036,.061,length)
        crown=1.-ease(-.075,.039,length)
        row=[]
        for j in range(n):
            t=tau*j/n
            lateral=side*sin(t)
            anterior=cos(t)
            free=1.-ease(.0,.07,abs(hem-length))
            tuck=1.-ease(-.56,.6,lateral)
            f=length+.024*anterior-.012*lateral+.006*sin(2.*t+side)
            fold=groove(f-.063,.012)*.0036+groove(f-.102,.011)*.003
            fold+=.004*groove(f-.023,.014)*tuck
            fold+=.0015*cos(4.*t-.7*side+length*12.)
            if short:
                fold+=.002*groove(f-hem+.031,.007)
                fold*=scope*(1.-free*.68)
            else:
                elbow=ease(.133,.021,abs(length-.284))
                fold+=elbow*(.0044*sin(f*131.)+.003*cos(63.*f+2.4*side))
                fold+=.004*groove(f-.401,.016)-.005*groove(f-.425,.009)
                fold-=.014*ease(.03,.81,anterior)*elbow
                fold*=scope*ease(.46,.428,length)
            r=radius*((.813 if female else .938) if short else .958)+fold
            tip=.014*tuck+.004*anterior+.003*cos(3.*t+side)
            pnt=p+x*(sin(t)*r-.025*side*crown)+h*(anterior*r*1.074)
            pnt-=d*(free*tip)
            # The crown catches the shoulder rather than bulging into
            # the seatback. Shift the ridge up around the clavicle.
            pnt.y+=.008*crown+.002*max(0.,lateral)*scope
            ao=1.+fold*17.-.148*tuck-.139*max(0.,-anterior)
            if short and i>=len(stations)-6:ao*=.42
            if short:part=JERSEY
            else:part=BAND if length>.464 else SLEEVE
            row.append((pnt,part,length,side*sin(t),cos(t),ao))
        rings.append(row)
    return rings


def output(name,data,offset):
    points=[]
    faces=[]
    values=[]
    for rings in data:
        start=len(points)
        n=len(rings[0])
        for i,row in enumerate(rings):
            for j,(p,role,y,u,v,ao) in enumerate(row):
                points.append((p.x,-p.z,p.y))
                values.append((role,y,u,v,ao))
                if i:
                    a=start+(i-1)*n+j
                    b=start+(i-1)*n+(j+1)%n
                    faces.append((a,b,b+n,a+n))
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(points,[],faces)
    mesh.update()
    mesh.calc_loop_triangles()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    obj.location=offset
    obj['origin']='Driver collar frame'
    for label,colour in [('Skin',(.48,.258,.16,1.)),('Cotton',(.012,.016,.035,1.)),
                         ('Jacket',(.062,.096,.127,1.)),('Cuff',(.016,.021,.032,1.))]:
        if label not in bpy.data.materials:
            m=bpy.data.materials.new(label)
            m.diffuse_color=colour
            m.roughness=.69
        mesh.materials.append(bpy.data.materials[label])
    for face in mesh.polygons:
        face.use_smooth=True
        face.material_index=(SKIN,JERSEY,SLEEVE,BAND).index(values[face.vertices[0]][0])
    coords=np.array(points)
    normals=np.empty_like(coords,dtype='f')
    mesh.vertices.foreach_get('normal',normals.ravel())
    attr=np.array(values)
    # Blender maps game forward to +Y. Godot's winding is clockwise.
    def export(field):
        return field[:,[0,2,1]]*[1.,1.,-1.]
    data=np.column_stack([export(coords),export(normals),attr])
    assert np.isfinite(data).all()
    assert np.min(np.linalg.norm(normals,axis=1))>.99
    indices=np.array([t.vertices[:] for t in mesh.loop_triangles],dtype='<i4')
    indices[:,[0,2,1]].tofile(OUT/(name+'.index'))
    data.astype('<f4').tofile(OUT/(name+'.mesh'))
    print(name,len(points),'vertices',len(indices),'faces')


if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    OUT.mkdir(exist_ok=True,parents=True)
    poses=json.loads((OUT/'driver.json').read_text())
    for index,style in enumerate(['finger','singer','jacket']):
        female=style=='singer'
        if style!='jacket':
            sleeve=sections(female)
        for side in [-1,1]:
            name=style+('_left' if side<0 else '_right')
            joints=list(map(Vector,poses[name]))
            rings=[fabric(joints,side,style)]
            if style!='jacket':
                rings.append(skin(joints,side,female,sleeve))
            else:
                rings.append(cuff(joints,side))
            output(name,rings,(index*.86,0,1.023))
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'docs/graphics/sources/Drivers.blend'),compress=True)
