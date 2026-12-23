"""Gas City Public Works. Blender master castings and shallow road meshes, in metres."""
from pathlib import Path
import sys
from math import sin, cos, pi, tau, radians, hypot
sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'detail'))
import parts as kit
from parts import begin, solid, box, export, bpy, bmesh
from mathutils import Vector

root=Path(__file__).resolve().parents[2]
out=kit.out=root/'.build-tools'/'overnight'/'foundry'
out.mkdir(parents=True,exist_ok=True)
# sRGB, prior to pitting, occlusion, tire polishing and rain.
gap,oxide,base,grey,edge,rub='0e1013','4c392d','424246','595754','8c8880','a6a39a'
gold,bronze='cf9d56','8c5b31'
char,glint,amber,ochre='342722','eeb763','ce8c36','a26525'

def turn(profile,count,at=(0.,0.),phi=0.):
    last=None
    for h,r,pigment in profile:
        ring=[kit.v3((at[0]+r*cos(tau*i/count+phi),h,at[1]+r*sin(tau*i/count+phi)))
              for i in range(count)] if r else [kit.v3((at[0],h,at[1]))]*count
        if last:
            for i in range(count):
                face=kit.mesh.faces.new(list(dict.fromkeys([last[i-1],last[i],ring[i],ring[i-1]])))
                face.material_index=kit.tint(pigment)
        last=ring

def slab(x,z,h,w,d,rise,paint,chamfer=0.,angle=0.,steps=1):
    vs=[]
    for y in (h-rise,h):
        for a,b in [(-1,-1),(1,-1),(1,1),(-1,1)]:
            vs.append((x+.5*(w*a*cos(angle)-d*b*sin(angle)),y,
                       z+.5*(w*a*sin(angle)+d*b*cos(angle))))
    solid(vs,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],
          paint,chamfer,steps)

def legend(caption,h,x,z,width,pigment,angle=0.,rise=.002):
    # Convert every glyph to actual extruded polygons before packing the source.
    curve=bpy.data.curves.new('Foundry stamp','FONT')
    curve.body=caption
    curve.align_x='CENTER'
    curve.align_y='CENTER'
    font=bpy.data.fonts.load(str(root/'assets/type/BarlowCondensed-ExtraBold.ttf'))
    curve.font=font
    curve.space_character=1.12
    curve.resolution_u=4
    obj=bpy.data.objects.new(caption,curve)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.update()
    scale=width/obj.dimensions.x
    curve.extrude=rise*.65/scale
    curve.bevel_depth=min(.00057/scale,.013)
    curve.bevel_resolution=1
    bpy.context.view_layer.update()
    geo=obj.to_mesh()
    material=kit.tint(pigment)
    vv=[]
    for v in geo.vertices:
        a,b,c=v.co*scale
        vv.append(kit.v3((x+a*cos(angle)+b*sin(angle),h+.5*rise+c,z+a*sin(angle)-b*cos(angle))))
    for tri in geo.polygons:
        f=kit.mesh.faces.new([vv[i] for i in tri.vertices])
        f.material_index=material
    obj.to_mesh_clear()
    bpy.data.objects.remove(obj,do_unlink=True)
    bpy.data.curves.remove(curve)
    # The lettering is now geometry. Do not leave a project-local font link
    # in this casting or in any of the other scenes importing this module.
    if not font.users:
        bpy.data.fonts.remove(font)

def bolt(x,z,h,s=.015):
    turn([(h-.003,0,''),(h-.003,s*1.28,base),(h+.0007,s*1.28,base),
          (h+.0013,s*1.14,edge),(h+.0013,0,oxide)],16,(x,z))
    turn([(h,0,''),(h,s,base),(h+.0027,s,grey),(h+.004,s*.86,rub),
          (h+.004,s*.42,edge),(h+.002,s*.32,base),(h+.002,0,gap)],6,(x,z),.132+x+z)

def grate(master):
    begin()
    slab(0,0,.002,.54,.71,.005,gap)
    # Stock bars at the road surface. Clear slots expose the dark catch basin
    # and the flanks of the bars even when viewed at grazing incidence.
    for side in (-1,1):
        slab(.241*side,0,.015,.052,.698,.014,grey,.004 if master else 0.,steps=2)
        slab(0,.321*side,.015,.428,.056,.014,grey,.004 if master else 0.,steps=2)
        if master:
            slab(.266*side,0,.011,.008,.704,.010,oxide,.001)
            slab(0,.351*side,.011,.516,.008,.010,oxide,.001)
            slab(.249*side,0,.017,.005,.52,.004,edge,.0015)
            slab(.226*side,0,.016,.005,.51,.003,base,.001)
            for z in (-.316,.316):
                bolt(side*.239,z,.015)
            for x in (-.17,.17):
                slab(x,.322*side,.0165,.042,.006,.004,rub,.001)
    for i in range(8):
        z=(i-3.5)*.073
        slab(0,z,.014,.43,.038,.013,grey,.004 if master else 0.,steps=2)
        if master:
            for side in (-1,1):
                slab(0,z+.0125*side,.0148,.436,.0034,.004,edge,.0012)
            for x in (-.177,-.128,-.079,.079,.128,.177):
                slab(x,z,.016,.022,.009,.003,edge,.001,angle=.36)
    slab(0,0,.0143,.036,.59,.013,base,.004 if master else 0.)
    if master:
        slab(0,0,.0156,.016,.584,.004,edge,.0014)
        legend("GAS CITY",.015,0,-.32,.177,rub)
        legend("STORM  •  08",.015,0,.322,.229,edge)
    return export('inlet'+('_master' if master else ''),(-1.,0 if master else -1.,0))

def hatch(master):
    begin()
    count=112 if master else 40
    if not master:
        turn([(-.001,0,''),(-.001,.422,base),(.003,.422,base),(.012,.400,base),
              (.012,.362,base),(.008,.353,base),(.008,0,base)],count)
    else:
        turn([(-.003,0,''),(-.003,.422,base),(.004,.422,oxide),(.006,.417,base),
              (.006,.405,oxide),(.011,.399,grey),(.012,.395,edge),(.012,.38,grey),
              (.013,.378,edge),(.013,.373,rub),(.012,.369,edge),(.009,.366,base),
              (.006,.362,gap),(.005,.355,gap),(.010,.351,grey),(.013,.348,edge),
              (.013,.341,rub),(.011,.338,grey),(.008,.335,base),(.008,0,base)],count)
        for i in range(48):
            a=tau*i/48
            if i%6==0:
                bolt(.384*cos(a),.384*sin(a),.012,.0098)
            else:
                slab(.385*cos(a),.385*sin(a),.013,.009,.014,.003,edge,.001,angle=a)
        # Break the diagonal tread at the lifting pockets, legend and seal.
        for row in range(-7,8):
            for col in range(-7,8):
                x=.042*col
                z=.042*row
                rad=hypot(x,z)
                if not .138<rad<.312: continue
                if (abs(z)<.066 and abs(x)>.209) or (.166<abs(z)<.265 and abs(x)<.184):continue
                slab(x,z,.0137,.024,.024,.0061,edge,.0028,angle=.7854)
        for side in (-1,1):
            x=side*.267
            slab(x,0,.011,.054,.127,.006,grey,.0025)
            slab(x,0,.0117,.035,.097,.004,gap,.0018)
            slab(x,0,.015,.041,.012,.007,edge,.002)
            slab(0,side*.211,.010,.319,.071,.005,grey,.002)
            for d in (-1,1):
                slab(0,side*.211+d*.031,.011,.302,.003,.002,edge,.0006)
        legend("GAS CITY",.010,0,-.210,.235,rub,.0,.0031)
        legend("PUBLIC WORKS",.010,0,.213,.261,rub,.0,.0031)
        turn([(.006,0,''),(.006,.108,base),(.012,.108,grey),(.014,.104,edge),
              (.014,.097,rub),(.012,.093,grey),(.010,.09,base),(.013,.087,bronze),
              (.014,.084,gold),(.014,.079,gold),(.012,.075,bronze),(.012,0,bronze)],64)
        legend('GC',.012,0,-.008,.100,gold,.0,.003)
        legend('19  •  86',.012,0,.044,.067,gold)
    return export('hatch'+('_master' if master else ''),(0,0 if master else -1.,0))

def tactile(master):
    begin()
    slab(0,0,.000,.87,.68,.006,char,.002 if master else 0.)
    slab(0,0,.004,.862,.672,.007,amber,.003 if master else 0.,steps=2)
    if master:
        for side in (-1,1):
            for n in (0.,.006):
                slab(0,side*(.312+n),.005,.791,.003,.004,ochre,.001)
                slab(side*(.406+n),0,.005,.003,.598,.004,ochre,.001)
            for z in (-.305,0.,.305):
                bolt(side*.403,z,.004,.008)
        for col in range(12):
            for row in range(9):
                x=(col-5.5)*.065
                z=(row-4)*.066
                turn([(.002,0,''),(.002,.024,ochre),(.0048,.024,ochre),(.0055,.022,ochre),
                      (.0118,.0163,amber),(.0126,.014,glint),(.0126,.009,glint),
                      (.0121,.008,amber),(.0121,0,amber)],16,(x,z))
    return export('tactile'+('_master' if master else ''),(1.,0 if master else -1.,0))

if __name__=='__main__':
    for model in (grate,hatch,tactile):
        for master in (True,False):
            obj=model(master)
            obj['purpose']='Reference casting for surface bake' if master else 'Street mesh'
    bpy.context.scene.unit_settings.system='METRIC'
    bpy.ops.wm.save_as_mainfile(filepath=str(out/'Foundry.blend'),compress=True)
