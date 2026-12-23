"""Cafe china, dispensers, table settings and coffee service."""
from displays import *

def plate(x,y,z,s=1.,color=WHITE):
    lathe('Plate',x,y,z,[(h*s,r*s) for h,r in [
        (0,.072),(.003,.072),(.006,.091),(.017,.128),(.023,.128),(.021,.119),
        (.012,.087),(.012,.006)]],color,PORCELAIN)
    ring(x,y+.022*s,z,.123*s,.0018*s,PATINA)

def cup(x,y,z,c=WHITE,side=1):
    lathe('Porcelain',x,y,z,[(0,.028),(.003,.033),(.012,.035),(.035,.041),(.088,.044),
        (.091,.045),(.093,.042),(.091,.04),(.028,.036),(.01,.022)],c,PORCELAIN)
    lathe('Crema',x,y+.081,z,[(0,.041),(.002,.04)],'512716')
    curve('Handle',[(x+side*(.039+.024*sin(j*pi/12)),y+.051+.028*cos(j*pi/12),z)
                    for j in range(13)],.006,c,PORCELAIN)
    ring(x,y+.085,z,.044,.0017,TEAK)

def cruet(x,y,z,c):
    lathe('Squeeze bottle',x,y,z,[(0,.031),(.005,.036),(.017,.037),(.104,.037),
        (.137,.034),(.164,.036),(.17,.035),(.178,.026),(.193,.026)],c,0)
    lathe('Spout',x,y+.179,z,[(0,.028),(.018,.028),(.021,.013),
        (.053,.005),(.057,.004)],c,2)
    for i in range(4): ring(x,y+.181+.004*i,z,.028,.001,c)

def napkins(x,y,z):
    block('Pressed steel',x,y+.097,z,.118,.191,.121,STEEL,METAL,.017)
    block('Tissues',x,y+.111,z+.057,.093,.139,.013,WHITE,0,.006)
    block('Lower lip',x,y+.064,z+.066,.114,.082,.007,SILVER,METAL)
    poly('Raised fold',[(x-.043,y+.115,z+.067),(x-.029,y+.175,z+.074),
        (x+.037,y+.192,z+.099),(x+.029,y+.154,z+.084)],WHITE)

def shakers(x,y,z):
    for i,c in enumerate((WHITE,'5b4231')):
        u=x+i*.051
        lathe('Cellar',u,y,z,[(0,.018),(.004,.023),(.013,.022),(.077,.016)],c,PORCELAIN)
        lathe('Perforated cap',u,y+.074,z,[(0,.019),(.011,.019),(.017,.015),(.02,.004)],STEEL,METAL)

def urn(x,y,z,c=STEEL):
    block('Drip tray',x,y+.012,z+.062,.281,.025,.383,INK,2,.014)
    for i in (-1,1):
        for j in (-1,1):
            rail((x+i*.09,y+.011,z+j*.074),(x+i*.09,y+.194,z+j*.074),.012,STEEL)
    lathe('Water boiler',x,y+.161,z,[(.0,.093),(.011,.118),(.041,.129),(.423,.129),
        (.423,.136),(.443,.13),(.455,.125),(.48,.106),(.502,.031)],c,METAL)
    for h in (.223,.571):
        ring(x,y+h,z,.13,.007,INK)
    bead('Knob',x,y+.682,z,(.031,.021,.031),INK,2)
    for s in (-1,1):
        block('Insulating grip',x+s*.137,y+.534,z,.071,.035,.033,INK,2)
    rail((x,y+.24,z+.103),(x,y+.24,z+.208),.013,STEEL)
    rail((x,y+.215,z+.198),(x,y+.302,z+.198),.013,STEEL)
    block('Tap',x,y+.291,z+.199,.036,.059,.028,RED,2)
    lathe('Gauge',x+.042,y+.252,z+.134,[(0,.014),(.291,.014)],'e0ddcd',PORCELAIN)
    cup(x,y+.026,z+.189)
