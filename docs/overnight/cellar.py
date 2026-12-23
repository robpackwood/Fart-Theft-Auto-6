"""Backlit shelves and coloured glass, in screwcap and long-neck profiles."""
from displays import *
from vendor import till,wall_unit,houseplant,KRAFT,PAPER,PINE,WINE,COGNAC,COBALT,BRICK,CANE,BOTTLE

def bottle(x,y,z,style,color,label,top,size=1.,emblem=True):
    s=size
    base=[(0,.038),(.004,.045),(.012,.049)]
    if style==0:
        profile=[(.196,.049),(.219,.047),(.242,.033),(.253,.021),(.27,.017)]
    elif style==1:
        profile=[(.152,.05),(.212,.043),(.244,.021),(.264,.016)]
    else:
        profile=[(.188,.055),(.199,.051),(.211,.024),(.229,.023),(.245,.018)]
    neck=[(.295,.016),(.307,.021),(.313,.019),(.337,.018)]
    lathe('Bottle',x,y,z,[(a*s,b*s) for a,b in base+profile+neck],color,2)
    lathe('Foil',x,y+.281*s,z,[(0,.019*s),(.038*s,.021*s),(.064*s,.021*s),(.065*s,.012*s)],top,METAL)
    radius=(.051,.051,.056)[style]*s
    lathe('Label',x,y+.062*s,z,[(0,radius),(.105*s,radius)],label,0)
    if emblem:
        bead('Company seal',x,y+.128*s,z+radius,(.017*s,.021*s,.006*s),top,METAL)
        for k in range(2):
            block('Engraving',x,y+(.081+.009*k)*s,z+radius,.035*s,.004*s,.002*s,top)
        lathe('Neck tie',x,y+.254*s,z,[(0,.023*s),(.016*s,.021*s)],PAPER)
    if style==2:
        ring(x,y+.187*s,z,.055*s,.003*s,GOLD)

def crate(x,y,z,rows):
    block('Base',x,y+.014,z,.632,.029,.363,KRAFT,WOOD)
    for s in (-1,1):
        block('End grain',x+s*.304,y+.121,z,.027,.248,.369,TEAK,WOOD)
        for k in range(2):
            block('Lath',x,y+.072+.093*k,z+s*.18,.63,.082,.018,'ad7041',WOOD)
            for side in (-.302,.302):
                bolt(x+side,y+.071+.093*k,z+.193,.006,STEEL)
    for i in range(4):
        for j in range(rows):
            bottle(x+(i-1.5)*.136,y+.03,z+(j-.5)*.127,0,BOTTLE,PAPER,GOLD,.917,False)

def cellar():
    shell('Cellar',9,'3e3029')
    wall_unit(.764)
    # Warm diffusers break up the reflections in the back of the cabinet.
    shades=[BOTTLE,COGNAC,COBALT,WINE,'703626','354c2a']
    papers=[PAPER,'a28355','a99071',PAPER,'f0d7a8','eeead9']
    foils=[BRICK,GOLD,'343129','455848',GOLD,'aa433f']
    for k in range(4):
        x=(k-1.5)*.929
        for j in range(3):
            y=.792+j*.482
            block('Milk glass',x,y+.217,-1.34,.848,.425,.019,'9b6227',GLOW)
            for i in range(6):
                shape=(k+j)%3
                tint=(j+k*2+i//3)%6
                s=1.+.083*sin(j*11+k*5+i//3)
                bottle(x+(i-2.5)*.128+rnd.uniform(-.006,.006),y,-1.112+rnd.uniform(-.034,.026),
                       shape,shades[tint],papers[tint],foils[tint],s)
    w.plane=1
    counter(.852,.631)
    crate(-1.232,.879,.692,2)
    for x in (-.568,.518):
        block('Display riser',x,.956,.748,.569,.15,.393,WALNUT,WOOD,.009)
        block('Front edge',x,1.015,.943,.567,.016,.012,GOLD,METAL)
        for i in range(3):
            palette=(i+(0 if x<0 else 3))
            bottle(x+(i-1)*.177,1.032,.751,i,shades[palette],papers[palette],foils[palette],1.32 if i==1 else 1.067)
    houseplant(1.309,.88,.711,.942,'745634')
    for x in (-1.352,.0,1.352):
        pendant(x,1.884,.441,'695648',.811)
    area(-.185,1.622,2.234,12.,2.54,.257,(1.,.891,.694),(.04,1.12,.62))

if __name__=='__main__':shoot({9:cellar})
