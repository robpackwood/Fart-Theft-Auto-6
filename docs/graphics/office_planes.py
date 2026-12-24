"""Return walls and ceilings seen from an oblique or street-level view.

Render the wall pairs as elevations. Each 3 m square is a different
return wall. Ceiling plans are 6 m by 3 m with the glazing at the top.
"""
from math import pi
from tower_rooms import (ROOT,HERE,w,bpy,kit,scene,block,lathe,area,disc,set_finish,rail,pendant,
    WHITE,TILE,LIGHT,TEAK,GOLD,STEEL,INK,METAL,WOOD,WALNUT,GLOW,CLOTH,CUT,
    CANVAS,JADE,COPPER,CHROME,GRAPHITE,SHELL,BRASS,COOL,WARM,paneled)

OUT=HERE/'envelope'
OUT.mkdir(parents=True,exist_ok=True)


def begin(label):
    kit.start(label)
    w.sets.append(kit.group)
    w.plane=0


def end():
    kit.group.hide_render=kit.group.hide_viewport=True


def walls(index):
    begin(['Office suite','Studio','Hospitality','Winter garden'][index])
    paint=['b2b4a7','333a45','a6917b','686e65'][index]
    front=['59616a','24262a',WALNUT,JADE][index]
    tone=(.961,.956,.876) if index==0 else (COOL if index==1 else WARM)
    block('Plaster',0.,1.5,-1.599,6.36,3.36,.12,paint,CUT)
    block('Skirting',0.,.086,-1.512,6.31,.166,.121,INK)
    block('Top rail',0.,2.896,-1.506,6.31,.176,.14,front)
    block('Wall return',.0,1.5,-1.487,.05,3.2,.136,INK)
    for s in [-1,1]:
        block('Window post',s*2.928,1.5,-1.457,.142,3.2,.221,front,METAL)
        block('Recess',s*2.838,1.5,-1.434,.051,3.2,.248,INK)
        rail((s*2.762,.14,-1.421),(s*2.762,2.912,-1.421),.019,BRASS)
        block('Cove',1.47*s,2.797,-1.38,2.507,.036,.099,LIGHT,GLOW)
        area(1.47*s,2.706,-1.247,48.,2.103,.133,tone,(s*1.51,1.791,-1.526))
        area(1.47*s,1.72,-.129,64.,1.466,1.731,tone,(s*1.51,1.383,-1.521))
        if index==1:
            for k in range(8):
                u=s*(.197+.331*k)
                block('Baffle',u,1.432,-1.466,.275,2.391,.127,front if k%2 else GRAPHITE,CLOTH,.029)
        if index==2:
            paneled(s*1.412,2.756,.16,2.763,TEAK,spacing=.117)
        if index==3:
            for k in range(4):
                u=s*(.387+.702*k)
                block('Recessed light',u,1.512,-1.446,.644,2.492,.127,'435867',METAL)
                for y in (.283,1.955,2.722):
                    block('Frame',u,y,-1.373,.672,.039,.048,CHROME,METAL)
                block('Safety stripe',u,1.173,-1.375,.661,.069,.015,WHITE)
    # A full-height doorway on one side and a facing architectural
    # detail on the other. All hardware projects into the room.
    block('Door lining',-1.139,1.224,-1.307,1.248,2.448,.133,INK)
    block('Leaf',-1.139,1.18,-1.214,1.137,2.344,.06,front,WOOD)
    block('Vision panel',-1.037,1.537,-1.166,.456,1.034,.046,STEEL,METAL)
    block('Reeded glass',-1.037,1.537,-1.137,.41,.982,.018,'4c697a',METAL)
    for i in range(9):
        block('Reed',-1.207+.041*i,1.537,-1.126,.007,.955,.014,'97afbd',METAL)
    disc(-1.538,1.029,-1.179,.052,BRASS,METAL,.091)
    rail((-1.538,1.029,-1.071),(-1.381,1.029,-1.071),.021,GOLD)
    block('Switchplate',-1.913,1.087,-1.313,.131,.188,.022,WHITE)
    block('Dimmer',-1.913,1.087,-1.292,.084,.119,.022,CHROME,METAL)
    for x in [-2.29,.472,2.421]:
        block('Sconce mount',x,1.829,-1.294,.197,.447,.096,INK,METAL,.022)
        block('Diffuser',x,1.829,-1.193,.137,.395,.114,LIGHT,GLOW,.037)
        area(x,1.821,-1.142,7.,.16,.431,tone,(x+.193,1.946,-1.442))
    if index==0:
        block('Pinboard',1.447,1.68,-1.431,1.364,.879,.127,BRASS,METAL)
        block('Fabric',1.447,1.68,-1.359,1.297,.807,.032,'7d6e61',CLOTH)
        for j in range(4):
            block('Schedule',.996+j*.307,1.676+.049*(j%3),-1.333,.264,.439,.012,CANVAS if j%2 else 'bfcfd0')
    end()


def ceiling(i):
    begin(['Panel','Walnut','Lattice','Downlights','Black box','Track','Skylight','Oak'][i])
    tone=COOL if i in [0,2,4,6] else WARM
    color=[TILE,WALNUT,'858681',SHELL,'343c45','b5afaa',JADE,TEAK][i]
    block('Plenum',.0,1.5,-1.63,6.21,3.16,.128,INK)
    if i in [1,4,7]:
        count=44 if i==4 else 29
        for k in range(count):
            block('Suspended fin',6.*((k+.5)/count-.5),1.5,-1.518,5.58/count,3.22,.135,color,WOOD)
    else:
        for x in range(6):
            for j in range(5):
                u=x-2.5
                y=.3+j*.60
                block('Acoustic tile',u,y,-1.535,.979,.584,.069,color,CLOTH,.014)
    # Slim supply and return grilles at opposite ends of the room.
    for s in [-1,1]:
        u=s*2.687
        block('Return frame',u,1.48,-1.396,.308,1.433,.139,CHROME,METAL)
        block('Recess',u,1.48,-1.314,.269,1.397,.047,INK)
        for j in range(16):
            block('Louver',u,.861+j*.081,-1.276,.231,.023,.032,STEEL,METAL)
        block('Track',.0,1.5+s*1.431,-1.422,6.2,.094,.073,INK,METAL)
        if i in [0,1,2,5]:
            width=[1.835,1.641,1.967,0.,0.,2.453][i]
            y=1.438+.304*s if i in [1,2] else 1.46
            d=[.449,.091,.277,0.,0.,.077][i]
            x=s*(1.297 if i!=5 else 1.236)
            block('Suspended frame',x,y,-1.288,width+.088,d+.091,.168,GRAPHITE,METAL)
            block('Light box',x,y,-1.191,width,d,.045,WHITE,GLOW)
            if i==0:
                for j in range(8):
                    block('Diffuser seam',x+(j-3.5)*width/8.,y,-1.163,.012,d,.007,CHROME)
            area(x,y,-1.078,48.,width,.168,tone,(x,y+.19*s,-1.521))
        elif i==6:
            block('Skylight',1.193*s,1.487,-1.273,2.167,1.349,.101,'acd6e6',GLOW)
            for k in [-1,0,1]:
                block('Glazing bar',1.193*s+k*.521,1.487,-1.193,.039,1.396,.081,INK,METAL)
        else:
            for j in range(4):
                x=(j-1.5)*1.281
                y=1.433+s*.741
                disc(x,y,-1.417,.179,STEEL,METAL,.14)
                disc(x,y,-1.266,.127,LIGHT,GLOW)
                area(x,y,-1.139,6.,.27,.27,tone,(x,y,-1.498))
        disc(s*.719,1.051,-1.459,.066,STEEL,METAL,.063)
        disc(s*.719,1.051,-1.395,.029,INK)
        area(1.481*s,1.74,-.216,95.,2.871,2.316,tone,(1.481*s,1.5,-1.63))
    end()


def stage():
    for i in range(4):
        walls(i)
    for i in range(8):
        ceiling(i)
    set_finish()
    camera=bpy.data.cameras.new('Architectural elevations')
    camera.type='ORTHO'
    camera.ortho_scale=6.
    lens=bpy.data.objects.new(camera.name,camera)
    scene.collection.objects.link(lens)
    lens.location=(0.,-6.,1.5)
    lens.rotation_euler.x=pi*.5
    scene.camera=lens
    scene.cycles.samples=32
    scene.view_settings.exposure=.17
    bpy.context.preferences.filepaths.save_version=0
    w.sets[0].hide_render=w.sets[0].hide_viewport=False
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'docs/graphics/sources/Envelope.blend'), compress=True)
    for i,group in enumerate(w.sets):
        group.hide_render=group.hide_viewport=False
        scene.render.resolution_x = 768 if i<4 else 384
        scene.render.resolution_y = 384 if i<4 else 192
        scene.render.filepath=str(OUT/('%02d.png'%i))
        bpy.ops.render.render(write_still=True)
        group.hide_render=group.hide_viewport=True
    print('PASS',len(w.sets),'walls and ceilings')


if __name__=='__main__':
    stage()
