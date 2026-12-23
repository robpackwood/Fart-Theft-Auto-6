"""Trowelled sidewalk profiles, parking divider and wheel blocks in Blender."""
from pathlib import Path
from math import cos,sin,pi,tau
from foundry import kit,export,begin,slab,bolt,bpy,root
out=kit.out=root/'.build-tools'/'overnight'/'curbs'
out.mkdir(exist_ok=True,parents=True)

def form(center,profile,facets):
    # Closed loft. One shared outline around the four corners keeps the
    # normals continuous across all the horizontal joints in the casting.
    last=[]
    for y,x,z,r,color in profile:
        ring=[]
        for n,(sx,sz) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))):
            for j in range(facets+1):
                a=pi*.5*(n+j/facets)
                ring.append(kit.v3((center[0]+sx*(x-r)+r*cos(a),center[1]+y,center[2]+sz*(z-r)+r*sin(a))))
        if not last:
            kit.mesh.faces.new(ring).material_index=kit.tint(color)
        else:
            for i in range(len(ring)):
                kit.mesh.faces.new((last[i-1],last[i],ring[i],ring[i-1])).material_index=kit.tint(color)
        last=ring
    kit.mesh.faces.new(last).material_index=kit.tint(color)

def pavement():
    begin()
    # 33 cm returns leave clearance at the signal. The edge rolls over the
    # final 22 mm. The meeting of curb and slab has a shallow cast V joint.
    cross=[(-.075,0.),(-.048,.002),(.042,.005),(.059,.009),(.070,.018),(.075,.029),
           (.075,.246),(.073,.255),(.068,.260),(.071,.266),(.075,.273)]
    form((0,0,0),[(y,7.-d,7.-d,.33-d,'aba79b') for y,d in cross],6)
    obj=export('pavement')
    obj['module']='14 m square, 150 mm high, 330 mm turn'
    return obj

concrete,dust,edge,red,flint,paint='b8af9f','7b7265','d0c7b7','e99f31','454446','ede8db'

def divider():
    begin()
    length=10.70/7
    for n in range(-3,4):
        c=length*n
        span=(length-.011)/2
        tint=['bbb3a1','b0a998','b8afa1','b9b3a6'][n%4]
        form((0.,0.,c),[
            (-.125,.226,span-.009,.028,dust),
            (-.094,.239,span,.033,dust),
            (-.049,.239,span,.033,concrete),
            (.086,.203,span,.034,tint),
            (.137,.187,span,.036,tint),
            (.16,.167,span-.013,.032,edge),
            (.170,.142,span-.027,.020,tint)],4)
        # Embedded reflector panels at the ends and at alternating bays.
        if n%2:
            for sign in (-1,1):
                kit.box((sign*.225,.025,c),(.013,.103,.35),flint,.004,angle=sign*.258)
                kit.box((sign*.231,.026,c),(.012,.078,.319),red,.003,angle=sign*.258)
                for i in (-1,1):
                    kit.box((sign*.238,.027,c+i*.091),(.004,.079,.021),paint,.001,angle=sign*.258)
        for z in (-.52,.52):
            bolt(0.,c+z,.17,.021)
    export('divider',(8.,0.,0.))

def stop():
    begin()
    form((0,0,0),[(-.098,.879,.141,.025,dust),
                     (-.079,.89,.15,.034,dust),
                     (-.016,.882,.13,.031,concrete),
                     (.069,.864,.089,.031,concrete),
                     (.092,.842,.068,.024,edge),
                     (.095,.824,.063,.021,concrete)],4)
    for side in (-1,1):
        for x in (-.651,.651):
            # Use a common front and back casting, with inset amber lenses.
            tilt=-side*.451
            # Rotate the slab's local front around world X.
            for depth,len_x,len_y,hue in ((.119,.234,.076,flint),(.124,.212,.056,red),(.128,.119,.047,paint)):
                first=len(kit.mesh.verts)
                slab(x,0,len_y/2,len_x,.011,len_y,hue,.002)
                kit.mesh.verts.ensure_lookup_table()
                for k in range(first,len(kit.mesh.verts)):
                    v=kit.mesh.verts[k]
                    y,z=v.co.z,-v.co.y
                    v.co.z=.019+y*cos(tilt)-z*sin(tilt)
                    v.co.y=-(depth*side+y*sin(tilt)+z*cos(tilt))
    for x in (-.548,.548):
        bolt(x,0.,.095,.021)
    export('wheel_stop',(0,-8.,0.))

pavement()
divider()
stop()
bpy.context.scene.unit_settings.system='METRIC'
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Pavement.blend'),compress=True)
