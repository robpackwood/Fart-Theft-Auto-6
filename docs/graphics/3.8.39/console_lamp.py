"""Twin reading lamps and courtesy switches. Outer datum is the headlining."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
from districts import (X,Y,Z,PAINT,IRON,ZINC,GLASS,LIGHT,BLUE,BLACK,
                       RIM,ECRU,WEB,MODELS,build)
from math import pi

def console(w):
    w.panel('Lower roof flange',(0,.008,0),(.268,.025,.145),'3b4047',PAINT,.009)
    w.panel('Shadow reveal',(0,-.004,0),(.254,.012,.133),BLACK,PAINT,.004)
    w.panel('Switch panel',(0,-.009,0),(.247,.013,.127),'636569',IRON,.004)
    for side in (-1,1):
        x=.071*side
        if w.lod:
            w.panel('Aluminium ferrule',(x,-.0155,.011),(.094,.006,.081),RIM,ZINC,.002)
            w.panel('Recess gasket',(x,-.017,.011),(.091,.005,.078),WEB,PAINT,.0016)
        w.panel('Opal lens',(x,-.019,.011),(.086,.007,.072),'d6d4c6',LIGHT,.003)
        if w.lod==2:
            for i in range(-7,8):
                w.panel('Fresnel rib',(x+i*.0053,-.0227,.011),(.0015,.0012,.063),'a69d84',GLASS)
            for i in range(6):
                w.panel('Mic grille',(x+side*(.017+i*.004),-.016,-.04),
                        (.0017,.0016,.015),BLACK)
    if w.lod:
        for k in (-1,0,1):
            w.panel('Tilt key',(0,-.018,k*.031),(.029,.008,.027),'252831',PAINT,.002,-.065*k,X)
            if w.lod==2:
                w.panel('Inlay',(0,-.0226,k*.031),(.011,.0015,.002),ECRU,ZINC)
        w.panel('Emergency call',(0,-.017,-.048),(.031,.007,.012),'a3342c',PAINT,.002)

MODELS['MapLamp']=console
if __name__=='__main__':
    build(sys.argv[1:])
