"""Roof plant, riveted cistern, exhaust hood and north lights for Gas City.
Origins align with the existing roof slab, joke signs and camera targets.
"""
from pathlib import Path
from shutil import copyfile
from math import sin,cos,pi,tau
import bpy
from mathutils import Vector
import offices as site
from offices import (kit,box,rail,section,post,cylinder,exhaust,begin,solid,
                     JAMB,BRONZE,ZINC,PITCH,MEMBRANE,BASE,VENT,FOIL,STEEL,TAR,
                     CEMENT,WHITE,BLADE,MOTOR,RED,BUZZ,PATINA)
out=site.out=kit.out=site.root/'.build-tools/overnight/mechanical'
out.mkdir(exist_ok=True,parents=True)
GLASS='506572'
ENAMEL='54646a'
PAN='849093'
GREY='535963'
TANK='918678'
SLATE='414651'
TUBE='bd7954'
FELT='5d6263'
site.labels.update({GLASS:7,ENAMEL:1,PAN:1,GREY:1,TANK:8,SLATE:1,TUBE:3,FELT:4})
site.label=''
site.floors=0
site.bays=0
site.crown=-1

def seam(x,y,z,w,h,hue):
    rail((x,y,z),(w,h,.018),hue)

def rivet(at,r):
    x,y,z=at
    kit.lathe([(-.005,0,''),(-.005,r,JAMB),(.003,r,STEEL),
               (.007,.79*r,FOIL),(.008,0,ZINC)],6,(x,y,z),'z')

def distant_fan(x,y,z,size):
    # The 0.6 m rotor is still legible from the elevated line. Keep the
    # motor, six blades and rolled lip on the lightest housing as well.
    w=.956*size
    h=.414*size
    r=.371*size
    box((x,y+h*.5,z),(w,h,w),VENT)
    box((x,y+h+.012,z),(w+.052,.037,w+.056),ZINC)
    y+=h
    cylinder(x,y,z,[(.026,0,''),(.026,r,BASE),(.116,r,BASE),
                    (.131,r-.017,ZINC),(.131,r-.047,FOIL),
                    (.051,r-.047,JAMB),(.051,0,PITCH)],10)
    cylinder(x,y,z,[(.044,0,''),(.044,r*.195,MOTOR),(.112,r*.195,MOTOR),
                    (.112,0,STEEL)],6)
    for k in range(6):
        phi=k*tau/6
        blade=[]
        for d,angle,tip in ((.154,-.288,0.),(.154,.328,.012),
                            (.798,.634,.015),(.807,.229,0.)):
            a=phi+angle
            blade.append((x+d*r*cos(a),y+.069+tip,z+d*r*sin(a)))
        # A single folded vane with thickness. Avoid a two-sided material
        # on the entire roof, especially in the directional shadow pass.
        solid(blade+[(u,v+.008,w) for u,v,w in blade],
              [(3,2,1,0),(4,5,6,7)]+[(j,(j+1)%4,(j+1)%4+4,j+4) for j in range(4)],BLADE)
    site.rotors.append((x,z))


def skid(x,z):
    # Dielectric mount, ribbed base and dual coils.
    box((x,.044,z),(1.796,.092,1.254),TAR,.012 if lod==2 else 0.)
    box((x,.179,z),(1.754,.218,1.193),ENAMEL,.014 if lod==2 else 0.)
    for s in (-1,1):
        fan=exhaust if lod else distant_fan
        fan(x+s*.426,.217,z-.071,.809)
    if not lod:
        for s in (-1,1):
            box((x,.295,z+.531*s),(1.773,.251,.152),PAN)
            box((x,.415,z+.527*s),(1.79,.041,.199),FOIL)
        rail((x,.28,z+.613),(1.61,.164,.022),JAMB)
        return
    for s in (-1,1):
        box((x,.121,z+.582*s),(1.775,.051,.091),ZINC)
        box((x,.297,z+.531*s),(1.737,.199,.146),PAN,.015 if lod==2 else 0.)
        box((x,.414,z+.527*s),(1.79,.046,.199),FOIL,.009 if lod==2 else 0.)
        box((x+.844*s,.29,z),(.054,.293,1.126),VENT)
        if lod==2:
            for i in range(9):
                box((x+s*.884,.273,z-.427+i*.104),(.043,.182,.044),STEEL)
    rail((x,.282,z+.61),(1.61,.201,.022),JAMB)
    for i in range(4 if lod==2 else 2):
        y=.217+i*(.043 if lod==2 else .112)
        rail((x,y,z+.631),(1.579,.021,.04),ZINC)
    if lod==2:
        for s in (-1,0,1):
            rail((x+s*.734,.28,z+.654),(.08,.23,.027),ENAMEL)
            for y in (.219,.337):rivet((x+s*.734,y,z+.674),.012)
        # Service cover, hinges, conduit and warning decal.
        seam(x+.37,.278,z+.668,.444,.219,PAN)
        seam(x+.273,.284,z+.683,.129,.053,BUZZ)
        seam(x+.435,.296,z+.685,.119,.077,WHITE)
        for i in range(3):seam(x+.439,.278+i*.021,z+.698,.091,.006,VENT)
        for s in (-1,1):seam(x+.179,.272+s*.066,z+.687,.034,.047,STEEL)

def banks():
    for s in (-1,1):skid(1.72*s,-1.32)
    box((-2.8,.34,2.35),(.372,.68,.374),VENT)
    box((-2.8,.712,2.35),(.527,.089,.53),STEEL,.014 if lod==2 else 0.)
    if not lod:
        # The central return is visible between the two pairs of fans.
        box((0,.134,-2.301),(.684,.269,.568),VENT)
        for s in (-1,1):
            rail((.934*s,.147,-2.256),(1.303,.065,.064),TUBE)
            rail((1.557*s,.147,-2.056),(.066,.066,.427),TUBE)
        return
    box((-2.8,.038,2.35),(.601,.097,.61),TAR)
    box((-2.8,.102,2.35),(.497,.105,.491),ZINC)
    box((-2.8,.623,2.35),(.41,.126,.408),JAMB)
    if lod==2:
        for i in range(3):
            box((-2.8,.578+i*.038,2.35),(.431,.018,.435),ZINC)
        for s in (-1,1):rail((-2.8+s*.17,.361,2.539),(.018,.421,.023),FOIL)
    box((0,.041,-2.301),(.739,.084,.608),TAR)
    box((0,.147,-2.301),(.621,.199,.521),VENT)
    box((0,.261,-2.301),(.698,.045,.587),ZINC)
    for s in (-1,1):
        x=s*1.533
        for k in range(2):
            r=.032-k*.011
            height=.127+.061*k
            z=-2.256-k*.101
            # Copper elbows and insulated returns into the equipment curb.
            pipe=TUBE if k else JAMB
            post((.281*s,height,z),(x,height,z),r,pipe)
            post((x,height,z),(x+.106*s,height,z+.1),r,pipe)
            post((x+.106*s,height,z+.1),(x+.106*s,height,-1.87),r,pipe)
        if lod==2:
            for k in range(3):
                x=s*(.54+.394*k)
                box((x,.053,-2.312),(.074,.099,.287),TAR)
                box((x,.132,-2.289),(.041,.178,.178),STEEL)

def cistern():
    n=(12,24,44)[lod]
    for x in (-.53,.53):
        for z in (-.53,.53):
            box((x,.24,z),(.106,.48,.106),VENT)
            if lod:
                box((x,.019,z),(.225,.049,.221),TAR)
                box((x,.046,z),(.188,.033,.18),STEEL)
        box((x,.401,0),(.127,.132,1.287),STEEL)
        if lod:
            post((x,.084,-.506),(x,.38,.494),.027,STEEL)
            post((x,.084,.506),(x,.38,-.494),.027,STEEL)
    cylinder(0,0,0,[(.444,0,''),(.444,.656,STEEL),(.487,.687,TANK),(1.456,.687,TANK),
                    (1.497,.651,STEEL),(1.499,0,STEEL)],n)
    for y in (.514,.779,1.217,1.433):
        if not lod and y in (.779,1.217):continue
        cylinder(0,0,0,[(y-.028,.678,''),(y-.027,.703,JAMB),(y-.019,.712,ZINC),
                        (y+.024,.712,VENT),(y+.031,.703,STEEL),(y+.031,.678,VENT),(y-.028,.678,JAMB)],n)
    cylinder(0,0,0,[(1.454,0,''),(1.454,.729,JAMB),(1.497,.736,ZINC),
                    (1.653,.316,ENAMEL),(1.658,0,VENT)],n)
    # Warning placard. The text is still a real Label3D in the game.
    rail((0,1.02,.701),(.78,.23,.018),VENT)
    if not lod:return
    cylinder(0,0,0,[(1.623,0,''),(1.623,.286,JAMB),(1.671,.286,STEEL),
                    (1.702,.276,ZINC),(1.708,0,ENAMEL)],n)
    for x in (-.263,.263):
        rail((x,1.02,.640),(.064,.207,.114),STEEL)
    for i in range(12):
        a=i*tau/12
        if lod==2:
            post((.726*cos(a),1.494,.726*sin(a)),(.311*cos(a),1.658,.311*sin(a)),.01,STEEL,5)
            if i%2:
                post((.686*cos(a),.501,.686*sin(a)),(.686*cos(a),1.451,.686*sin(a)),.009,ZINC,5)
            for y in (.517,.78,1.22,1.436):
                d=Vector((cos(a),0.,sin(a)))
                post(Vector((0,y,0))+.705*d,Vector((0,y,0))+.72*d,.014,FOIL)
    # Service ladder, drain riser and copper overflow bend.
    for z in (-.169,.169):
        post((.766,.074,z),(.766,1.598,z),.019,STEEL)
        for y in (.514,1.438):post((.621,y,z),(.766,y,z),.021,STEEL)
    for i in range(7):post((.766,.192+.203*i,-.169),(.766,.192+.203*i,.169),.015,ZINC)
    x,z=-.829,.136
    post((x,.039,z),(x,1.277,z),.054,TUBE,10)
    post((x,1.277,z),(-.729,1.392,z),.054,TUBE,10)
    post((-.729,1.392,z),(-.598,1.392,z),.054,TUBE,10)
    for y in (.023,.823,1.19):
        cylinder(x,y,z,[(-.021,.0,''),(-.021,.08,STEEL),(.021,.08,ZINC),(.021,.0,VENT)],10)
    box((x,.024,z),(.241,.072,.239),TAR)
    if lod==2:
        for x in (-.353,.353):
            for y in (.938,1.091):rivet((x,y,.708),.014)
        box((0,1.719,0),(.21,.039,.04),ZINC,.005)

def extractor():
    box((0,.068,0),(1.413,.147,1.176),TAR)
    box((0,.449,0),(1.178,.631,.938),ENAMEL,.009 if lod==2 else 0.)
    box((0,.79,0),(1.366,.189,1.11),GREY,.018 if lod==2 else 0.)
    if not lod:return
    box((0,.89,0),(1.409,.059,1.158),ZINC,.013 if lod==2 else 0.)
    box((0,.167,0),(1.294,.092,1.038),STEEL)
    rail((0,.8,.561),(1.048,.173,.017),VENT)
    for s in (-1,1):
        rail((0,.451,s*.489),(.97,.404,.061),PITCH)
        rail((s*.592,.451,0),(.033,.398,.792),JAMB)
        for i in range(6):
            y=.267+.071*i
            x=s*.62
            if s==1 and lod==2:
                section(0,y,.992,[(-.032,.515),(-.032,.573),(-.019,.594),(.02,.537),(.021,.511)],PAN)
            else:rail((0,y,.544*s),(.979,.043,.051),PAN)
            box((x,y,0),(.047,.038,.794),PAN)
        if lod==2:
            rail((s*.52,.451,.492),(.051,.514,.068),STEEL)
            for y in (.318,.603):rivet((s*.518,y,.527),.015)
            for i in range(3):box((s*.207*(i+1),.918,0),(.041,.024,1.107),FOIL)

def north_lights():
    # The three north-light ridges span 7.65 m. Their lower edges drain
    # onto the surrounding 9.60 m roof. No plant sits under this profile.
    slope=.273
    for j in (-1,0,1):
        x=2.55*j
        box((x,.362,0),(2.611,.069,8.402),SLATE,.0,slope)
        rail((x+1.224,.342,0),(.067,.641,8.353),GLASS if lod else ENAMEL)
        rail((x+1.249,.715,0),(.124,.074,8.508),ZINC)
        rail((x-1.212,.041,0),(.122,.082,8.478),VENT)
        for s in (-1,1):
            ends=[(x+u,v,s*(4.182+d)) for d in (-.019,.019)
                  for u,v in [(-1.26,.0),(1.271,.0),(1.271,.732)]]
            solid(ends,[(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2),(0,2,5,3)],ENAMEL)
            rail((x,.057,s*4.223),(2.547,.085,.063),VENT)
            box((x,.373,s*4.226),(2.615,.077,.084),ZINC,.0,slope)
            if lod:
                rail((x+1.211,.363,s*4.24),(.061,.719,.078),STEEL)
                for k in range(5):
                    t=(k+.6)/5.4
                    rail((x-1.241+t*2.51,.05+t*.311,s*4.207),(.043,.616*t,.039),STEEL)
            if lod==2:
                box((x,.381,s*4.268),(2.62,.014,.009),BUZZ,.0,slope)
                for k in range(17):
                    t=(k+.5)/17.
                    if s==1:rivet((x-1.26+2.52*t,.039+.704*t,4.271),.01)
        if not lod:continue
        for u in range(-5,6):
            t=u*.226
            box((x+t,.405+t*.28,.0),(.028,.042,8.423),VENT,.0,slope)
            if lod==2:
                box((x+t-.006,.426+t*.28,.0),(.013,.012,8.423),STEEL,.0,slope)
        for k in range(-7,8):
            rail((x+1.264,.359,k*.593),(.069,.706,.036),ENAMEL)
            if lod==2:
                box((x+1.294,.352,k*.593),(.021,.679,.009),ZINC)
                for y in (.127,.583):box((x+1.309,y,k*.593),(.025,.046,.051),STEEL)
        rail((x+1.268,.342,0),(.031,.033,8.282),ENAMEL)
        if lod==2:
            for k in range(-2,3):
                box((x,.407,k*1.734),(2.595,.016,.029),JAMB,.0,slope)
            for s in (-1,1):
                post((x-1.128,.078,s*4.231),(x-1.128,.078,s*4.407),.059,STEEL,10)

if __name__=='__main__':
    parts=[('Chillers',banks,(0.,-5.,0.)),('Tank',cistern,(-1.15,-5.913,0.)),
           ('Extractor',extractor,(1.19,-5.921,.0)),('NorthLights',north_lights,(.0,1.47,.0))]
    for lod in range(3):
        site.detail=lod
        for label,fn,offset in parts:
            site.rotors=[]
            begin()
            fn()
            site.emit(label,offset)
    for c,mat in kit.colors.items():
        tag=site.labels[c]
        mat.roughness=.234 if tag==7 else .334 if tag in (2,3,6) else .747 if tag==4 else .51
        mat.metallic=.62 if tag in (2,3,6) else .284 if tag in (1,8) else .0
    bpy.ops.wm.save_as_mainfile(filepath=str(out/'Roof Plant.blend'),compress=True)
    copyfile(out/'Roof Plant.blend',site.root/'docs/graphics/sources/Roof Plant.blend')
    print('PASS plant')
