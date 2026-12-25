"""Small architectural and service details for the Gas City streets.
Sources stay Y-up in game metres. Each panel is a single packed draw.
"""
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from districts import (Panel, X, Y, Z, PAINT, IRON, ZINC, STONE, BRASS,
                       GLASS, LIGHT, WOOD, TERRA, LEAF, BLUE, WEB, RIM,
                       BLACK, RUST, YELLOW, ECRU, OAK, BOLT, MINT, COPPER,
                       MODELS, build)
from math import sin, cos, pi, atan2, hypot


def portal(w, bright=False):
    # Preserve a full 1.62 m between the reveals. A pair of flared
    # bronze-lined wings project forward under the existing sign beam.
    trim='babfc1' if bright else 'c59957'
    body='26313b' if bright else '263733'
    stone='8e9598' if bright else 'a39278'
    metal=ZINC if bright else BRASS
    w.panel('Recessed sill',(0,.129,.344),(1.832,.049,.71),stone,STONE,.007)
    w.panel('Door sweep',(0,.152,.13),(1.66,.011,.126),RIM,ZINC,.002)
    w.panel('Boot scraper',(0,.155,.403),(1.601,.008,.348),BLACK,IRON)
    w.panel('Drip channel',(0,.139,.699),(1.883,.04,.035),trim,metal,.004)
    if w.lod:
        for j in range(w.count(0,6,12)):
            z=.245+.321*(j+.5)/w.count(1,6,12)
            w.panel('Abraded rib',(0,.16,z),(1.577,.004,.007),BOLT,ZINC)
    for side in (-1,1):
        def strip(name,x,y,z,dim,c,slot,edge=.0):
            w.panel(name,(side*x,y,z),dim,c,slot,edge)
        # Angle around a common origin so the trim fits the same
        # frame at all three levels. Leave the upper transom unblocked.
        start=len(w.parts)
        strip('Flared reveal',.0,1.106,.0,(.095,1.91,.432),body,PAINT,.009)
        strip('Kick plate',-.004,.298,.0,(.107,.289,.437),stone,STONE,.006)
        strip('Stainless corner',.0,1.153,.21,(.097,1.83,.041),trim,metal,.005)
        strip('Enamel edge',.0,1.19,.235,(.06,1.536,.016),body,PAINT,.005)
        if w.lod:
            strip('Recessed light well',-.048,1.246,-.012,(.012,1.465,.29),WEB,IRON,.003)
            strip('Acid-etched flutes',-.056,1.246,-.012,(.012,1.412,.257),'637b7b',GLASS,.003)
            strip('Edge lighting',-.064,1.246,-.116,(.011,1.393,.014),'ffdda2',LIGHT,.002)
            strip('Aluminium nosing',-.005,.457,.0,(.116,.029,.441),trim,metal,.003)
            for y in (.578,1.913):
                strip('Divider rail',-.061,y,-.011,(.021,.046,.276),trim,metal,.003)
            if w.lod==2:
                for z in (-.06,-.011,.04,.091):
                    strip('Bronze bead',-.062,1.243,z,(.011,1.325,.009),trim,metal,.002)
                for y in (.502,.582,1.907,1.975):
                    w.rivet((.0,y,.244),.01,Z,trim,metal,True)
        w.move(start,(side*.956,.0,.362),Y,side*.34)


MODELS.update({'BrassRecess':portal,'ChromeRecess':lambda w:portal(w,True)})

if __name__=='__main__':
    build(sys.argv[1:])
