"""Package air handler and exhaust stack scaled to the actual top slab."""
import bpy
import offices as site
from offices import (kit,box,rail,section,post,cylinder,exhaust,begin,
                     JAMB,ZINC,PITCH,BASE,VENT,FOIL,STEEL,TAR,
                     WHITE,BUZZ,PATINA)
out=site.out=kit.out=site.root/'.build-tools/overnight/airhandler'
out.mkdir(exist_ok=True,parents=True)
site.label=''
site.floors=0
site.bays=0
site.crown=-1
PAN='647779'
COIL='39474c'
TUBE='ce8d66'
RUBBER='333331'
site.labels.update({PAN:1,COIL:1,TUBE:3,RUBBER:5})

def main_unit():
    # Dimensions match the footprint on an 8m slab. Keep the central
    # axis (0,0) free of fans for the air navigation mast.
    x,z=.704,-.672
    box((x,.785,z),(2.88,1.572,3.28),PAN,.044 if lod==2 else 0.)
    box((x,1.594,z),(2.951,.097,3.374),ZINC,.022 if lod==2 else 0.)
    if not lod:return
    box((x,.059,z),(3.028,.14,3.446),TAR)
    box((x,.172,z),(2.971,.091,3.365),STEEL)
    box((x,1.476,z),(2.928,.103,3.343),VENT)
    for s in (-1,1):
        side=x+s*1.449
        face=z+s*1.651
        box((side,.824,z),(.041,1.164,3.052),COIL)
        box((x,.824,face),(2.608,1.164,.035),COIL)
        box((side,.849,z),(.074,1.27,.093),STEEL)
        box((x,.848,face),(.099,1.291,.081),STEEL)
        for corner in (-1,1):
            box((side,.841,z+corner*1.571),(.081,1.392,.119),ZINC)
            box((x+corner*1.353,.851,face),(.093,1.434,.083),ZINC)
        if lod==1:
            for k in range(4):
                y=.416+.236*k
                box((side,y,z),(.069,.065,2.981),STEEL)
                box((x,y,face),(2.556,.065,.063),STEEL)
            # Recessed circular fan wells remain visible at mid distance.
            for t in (-1,1):
                if s<0 and t>0:
                    box((0,1.695,0),(.956,.145,.956),VENT)
                    continue
                cylinder(x+.697*s,1.642,z+.785*t,[(.0,0,''),(.0,.491,VENT),
                      (.124,.491,STEEL),(.127,.442,FOIL),(.082,.422,JAMB),(.082,0,PITCH)],10)
            continue
        for i in range(12):
            y=.325+i*.091
            box((side+s*.045,y,z),(.071,.034,3.041),STEEL)
            for t in (-1,1):
                # Folded blades face outwards on each of the two grilles.
                profile=[(-.024,.03),(-.021,.091),(-.004,.091),(.032,.027),(.032,.016)]
                section(x+t*.666,y,1.226,[(dy,face+s*q) for dy,q in profile],STEEL)
        for t in (-1,1):
            x0=x+.697*s
            z0=z+.785*t
            if s<0 and t>0:
                box((0.,1.699,0.),(.954,.141,.954),VENT,.013)
                box((0.,1.788,0.),(1.018,.063,1.018),ZINC,.009)
                box((0.,1.827,0.),(.47,.027,.47),JAMB)
                for a in (-.391,.391):
                    for b in (-.391,.391):
                        box((a,1.835,b),(.052,.039,.052),STEEL)
            else:exhaust(x0,1.318,z0,.941)
            rail((x0,1.668,z0+.631),(1.176,.047,.044),FOIL)
            for y in (.324,1.36):
                box((x+t*1.361,y,face+s*.046),(.045,.041,.024),RUBBER)
    box((x-.912,.739,z+1.746),(.535,.817,.149),PAN,.024)
    box((x-.914,.739,z+1.834),(.489,.76,.044),ZINC,.01)
    box((x-1.049,.917,z+1.863),(.114,.126,.017),BUZZ)
    box((x-.838,.916,z+1.861),(.224,.114,.017),WHITE)
    for i in range(4):
        box((x-.838,.883+.022*i,z+1.874),(.189,.008,.006),VENT)
    rail((x-.756,.692,z+1.885),(.032,.196,.062),JAMB)
    for i in range(2):
        v=z+1.761+i*.108
        q=x-.873+.09*i
        post((q,.418,v),(q,.132,v),.029,JAMB)
        post((q,.132,v),(-1.179,.132,v),.029,JAMB)

def stack():
    x,z=-1.52,1.12
    box((x,.462,z),(1.28,.93,1.74),STEEL,.028 if lod==2 else 0.)
    box((x,.94,z),(1.382,.101,1.83),ZINC)
    if not lod:
        box((x,1.293,z),(.481,.624,.488),VENT)
        return
    box((x,.021,z),(1.421,.072,1.893),TAR)
    box((x,.501,z+.876),(.946,.592,.051),PITCH)
    for k in range(6):
        box((x,.27+k*.091,z+.923),(.971,.039,.077),PAN)
    cylinder(x,.962,z,[(.0,0,''),(.0,.371,JAMB),(.106,.364,STEEL),(.111,.277,FOIL),
            (.403,.263,STEEL),(.516,.237,JAMB),(.519,0,PITCH)],18 if lod==2 else 8)
    cylinder(x,1.421,z,[(.02,.0,''),(.02,.392,VENT),(.082,.39,ZINC),
            (.129,.266,STEEL),(.138,.0,FOIL)],18 if lod==2 else 8)
    if lod==2:
        for s in (-1,1):
            box((x,.43,z+s*.859),(.089,.773,.165),ZINC)
            box((x+s*.606,.481,z+.869),(.085,.834,.057),FOIL)
            for k in range(6):
                box((x+s*.64,.475,z-.586+.226*k),(.037,.725,.049),PAN)
        for h in (1.104,1.297):
            cylinder(x,h,z,[(.0,.259,''),(.0,.296,VENT),(.04,.296,ZINC),(.04,.25,FOIL)],20)
        post((x,.142,z-.704),(x,.142,-.913),.049,TUBE)
        post((x,.142,-.913),(-.699,.142,-.913),.049,TUBE)
        post((x,.236,z-.704),(x,.236,-1.146),.055,RUBBER)
        post((x,.236,-1.146),(-.699,.236,-1.146),.055,RUBBER)
        for k in range(3):
            box((x,.084,-.794+.456*k),(.242,.181,.097),JAMB)

for lod in range(3):
    site.detail=lod
    site.rotors=[]
    begin()
    main_unit()
    stack()
    site.emit('Handling',(0,0,0))
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Air Handler.blend'),compress=True)
print('PASS plant')
