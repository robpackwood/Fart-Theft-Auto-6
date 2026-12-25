"""Small interiors inside the two working Gas City boats."""
from math import pi, sin, cos
from pathlib import Path
import struct

import bpy
import numpy as np

# Extra finishes for the bridge and lower passenger deck.
GLAZED, WALL, BENCH, BULB, PERSON, LOOK, DIAL = range(12, 19)
NAVY, SEAL, OAK, CLOTH = '2b4665', '17232b', '9f6240', 'e1bb8f'


def operator(w, key, pivot):
    """Reduce the fitted in-game driving pose with Blender's quadric solver."""
    from sculpt import bl, game

    path = Path('.build-tools/graphics/models') / (key+'.crew')
    with path.open('rb') as src:
        for head in [False, True]:
            n,m=struct.unpack('<II',src.read(8))
            points=np.fromfile(src,dtype='<f4',count=n*6).reshape(n,6)
            indices=np.fromfile(src,dtype='<i4',count=m).reshape(-1,3)
            mesh=bpy.data.meshes.new('Pose')
            mesh.from_pydata([bl(p) for p in points],[],indices[:,::-1].tolist())
            mesh.update()
            ob=bpy.data.objects.new('Visitor',mesh)
            bpy.context.collection.objects.link(ob)
            col=mesh.color_attributes.new(name='Dye',type='FLOAT_COLOR',domain='POINT')
            paint=np.ones((n,4),dtype=np.float32)
            paint[:,:3]=points[:,3:]
            col.data.foreach_set('color',paint.ravel())
            bpy.context.view_layer.objects.active=ob
            mod=ob.modifiers.new('Cabin reduction','DECIMATE')
            mod.ratio=(w.count(249,864,2240) if head else w.count(218,643,1500))/len(indices)
            mod.use_collapse_triangulate=True
            bpy.ops.object.modifier_apply(modifier=mod.name)
            final=ob.data
            layer=final.color_attributes['Dye']
            coords=[tuple(a+b for a,b in zip(pivot,game(v.co))) for v in final.vertices]
            dye=[tuple(layer.data[i].color)[:3] for i in range(len(coords))]
            triangles=[tuple(f.vertices) for f in final.polygons]
            bpy.data.objects.remove(ob,do_unlink=True)
            w.add('Helmsman' if head else 'Deck uniform',coords,triangles,'8d604e' if head else NAVY,
                  LOOK if head else PERSON)
            obj,inks,_=w.parts[-1]
            assert len(inks)==len(dye)
            inks[:]=dye
            layer=obj.data.color_attributes['Pigment']
            for i,c in enumerate(dye):
                layer.data[i].color=(*[max(0.,x)**2.2 for x in c],1.)


def helm(w):
    from districts import X,Y,Z
    x,y,z=(3.82,5.413,.02) if w.big else (1.284,2.386,-.357)
    operator(w,'clerk' if w.big else 'driver',(x,y,z))
    w.plate('Skipper back',(x-.211,y-.124,z),(.148,.773,.571),NAVY,BENCH,.061,.122,Z)
    w.plate('Head rest',(x-.179,y+.111,z),(.148,.236,.39),NAVY,BENCH,.051)
    w.panel('Bridge floor',((1.811 if w.big else -.561),y-(1.239 if w.big else .961),0.),
            (5.725 if w.big else 6.882,.037,3.473 if w.big else 2.549),SEAL,BENCH)
    w.panel('Pilot seat',(x+.046,y-.572,z),(.546,.136,.614),NAVY,BENCH)
    w.panel('Pilot pedestal',(x,y-.86,z),(.31,.811,.319),SEAL,WALL)
    w.panel('Instrument rack',(x+.737,y-.801,z),(.416,.917,1.141),NAVY,BENCH)
    for side in [-1,1]:
        w.panel('Lower leg',(x+.334,y-.69,z+side*.127),(.163,.509,.147),'2a3044',BENCH,.0,-.102,Z)
    w.panel('Controls',(x+.794,y-.321,z),(.524,.533,1.478),SEAL,WALL,.064)
    w.panel('Fascia',(x+.586,y-.202,z),(.143,.311,1.511),OAK,WALL,.053,-.19,Z)
    if w.lod:
        # The angle and centre follow rider_clothes.gd. Local -Z is bow.
        start=len(w.parts)
        w.bead('Helm',(0,0,0),.196,.021,'333136',BENCH,X,n=20,m=5)
        w.flange('Helm boss',(.093,0,0),.186,.066,SEAL,WALL,X,n=9)
        for i in [-1,1]:
            w.panel('Spoke',(0,0,i*.107),(.027,.034,.174),'9b9e97',WALL)
        w.move(start,(x+.4545,y-.1045,z),Z,-.362)
        for i in [-1,1]:
            w.panel('Plotter',(x+.796,y+.064,z+.47*i),(.113,.31,.453),'272725',WALL,.016,-.111,Z)
            w.panel('Plotter LCD',(x+.735,y+.064,z+.47*i),(.009,.256,.386),'46c2b7',DIAL,.0,-.111,Z)
    left,right,high,radius=(-1.41,5.33,5.966,1.826) if w.big else (-4.39,2.46,2.841,1.331)
    if w.lod:
        # Brushed handles, chart table and bulkhead.
        w.panel('Chart locker',(left+.366,y-.354,.06),(.472,.398,radius*1.364),OAK,WALL,.028)
        w.panel('Counter',(left+.358,y-.115,.06),(.573,.081,radius*1.424),CLOTH,WALL,.024)
        w.panel('Navigation locker',(left+1.551,y-.084,radius*.731),(.36,.917,.411),NAVY,BENCH,.032)
    w.panel('Storage',(left+.416,y-.856,0.),(.462,.79,radius*1.277),OAK,WALL)
    # Visible light baffles under the bridge roof.
    for j in [-1,1]:
        w.panel('Luminous ceiling strip',((left+right)/2,high,j*radius*.59),
                (right-left-1.42,.065,.109),'ffd8a5',BULB,.01)
        w.panel('Perimeter bolster',((left+right)/2,y-.513,j*(radius-.089)),
                (right-left-1.239,.123,.125),OAK,WALL)
    for j in [-1,1]:
        x0=left+.831+j*.074
        zz=j*.563*radius
        w.plate('Companion chair',(x0,y-.149,zz),(.199,.68,.592),NAVY,BENCH,.049,.177,Z)
        w.panel('Foot box',(x0+.162,y-.756,zz),(.413,.964,.491),SEAL,BENCH)
        w.panel('Armrest',(x0+.211,y-.28,zz),(.541,.107,.644),NAVY,BENCH)


def lower(w):
    from districts import Z
    # Ring of lower and upper beams with a recessed reveal in each bay.
    w.panel('Floor',(-1.983,2.013,0.),(13.991,.038,3.922),SEAL,BENCH)
    w.panel('Non-skid aisle',(-1.983,2.036,0.),(13.986,.02,1.088),'7f544a',WALL)
    for side in [-1,1]:
        x=-1.977
        z=side*2.076
        w.panel('Lintel',(x,3.858,z),(14.089,.152,.115),'ede6da',1)
        for j in range(12):
            col=-8.312+1.267*(j-.5)
            w.panel('Mullion',(col,3.212,z),(.136,1.204,.113),'f2eedf',1,.006)
            if w.lod:
                w.panel('Drop post',(col,3.236,side*1.972),(.077,1.276,.146),NAVY,WALL,.014)
        # The locker and galley are closed at both ends. Fixed panes
        # fitted to those partitions have a darker privacy coating.
        for end,x in [(-1,-9.21),(1,5.22)]:
            w.panel('Quarter post',(x,3.255,side*1.921),(.409,1.426,.381),'efeadd',1,.07)
        zz=side*.735
        for x in [-5.917,.837]:
            w.panel('Tube lamp',(x,3.897,zz),(5.942,.054,.139),'ffdfac',BULB,.014)
        for i in range(9):
            x=-7.942+i*1.469
            z=side*1.291
            start=len(w.parts)
            w.plate('Twin seat backs',(x,2.855,z),(.171,.704,1.182),NAVY,BENCH,.077,.127,Z)
            if w.lod:
                w.panel('Seat cushion',(x+.181,2.502,z),(.58,.152,1.15),'354657',BENCH)
                w.panel('Support',(x+.118,2.252,z),(.347,.474,.737),'333944',WALL)
                for s in [-1,1]:
                    w.plate('Headrest',(x-.047,3.172,z+s*.311),(.179,.186,.398),'547684',BENCH,.061)
                    w.panel('Antimacassar',(x-.038,3.12,z+s*.311),(.198,.118,.292),'f9daa5',WALL)
                w.panel('Pull rail',(x+.032,2.94,z),(.057,.032,1.215),'8e9189',WALL)
            if i<2:
                w.move(start,(0,0,0),(0,1,0),pi,(x,2.876,z))
        for j in range(3):
            w.panel('Hand pole',(-5.118+j*3.719,2.947,side*.627),(.046,1.93,.046),OAK,WALL)
        if w.lod:
            w.panel('Stowage rack',(-2.024,3.677,side*1.734),(13.752,.066,.532),OAK,WALL)
            w.panel('Retaining lip',(-2.024,3.737,side*1.502),(13.712,.107,.056),CLOTH,WALL)
    for x in [-9.208,5.24]:
        w.panel('Bulkhead',(x,3.247,0),(.328,1.371,3.851),'ede6da',1,.036)
        w.panel('Fire door',(x+(.206 if x<0. else -.206),3.185,0),(.138,1.21,1.371),OAK,WALL)
    for x in [-8.288,-1.202,3.768]:
        w.panel('Air duct',(x,3.884,0.),(.691,.09,3.99),'c3bdac',WALL)
